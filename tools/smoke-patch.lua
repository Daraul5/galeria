--[[--
Smoke test for desktop KOReader. tools/smoke.sh copies it into a throwaway profile as
patches/2-galeria-smoke.lua ("2" = after UIManager is ready, koreader/frontend/userpatch.lua:13)
and runs KOReader once per phase, with the same profile:

- phase "wall": opens the gallery with nine sample pictures (tools/sample-pictures.sh), turns its
  pages, opens a picture large, edits its text, goes round the pictures, turns night mode on and
  off, chooses two wallpapers, turns the screen and closes the gallery;
- phase "restart": a new KOReader must remember the wallpaper and the edited text; then the text
  is restored, and "No wallpaper" chosen;
- phase "empty": with no pictures, the empty wall.

Each step logs what is on screen ("Galeria smoke: …", checked in order by tools/smoke.sh) and
takes a screenshot to .koreader-smoke/shots/. Never shipped.
--]]

local Device = require("device")
local Event = require("ui/event")
local FileManager = require("apps/filemanager/filemanager")
local Geom = require("ui/geometry")
local InputDialog = require("ui/widget/inputdialog")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local time = require("ui/time")

local shots_dir = assert(os.getenv("GALERIA_SMOKE_SHOTS"), "GALERIA_SMOKE_SHOTS is not set")
local phase = os.getenv("GALERIA_SMOKE_PHASE") or "wall"
local Screen = Device.screen

-- The patch runs before KOReader loads its plugins (koreader/reader.lua:190), so Galería's
-- folder goes into the module path here, for its translations.
package.path = os.getenv("KO_HOME") .. "/plugins/galeria.koplugin/?.lua;" .. package.path
local _ = require("galeria/i18n").gettext

local function say(...)
    logger.info("Galeria smoke:", ...)
end

local function shot(name)
    -- koreader/base/ffi/framebuffer.lua:566
    Screen:shot(shots_dir .. "/" .. name .. ".png")
    say("screenshot", name)
end

-- koreader/frontend/ui/uimanager.lua:780
local function top()
    return UIManager:getTopmostVisibleWidget()
end

local function topName()
    local widget = top()
    if widget and widget == FileManager.instance then
        return "filemanager"
    end
    if widget and widget.ok_callback then
        return "confirm box" -- koreader/frontend/ui/widget/confirmbox.lua, which has no name
    end
    return widget and (widget.name or tostring(widget)) or "nothing"
end

-- A fresh profile shows one-time notices; an action goes to the top widget, so close them first.
local function closeNotices()
    for _ = 1, 5 do
        local widget = top()
        if not widget or widget == FileManager.instance then
            return
        end
        say("closing notice", widget.name or tostring(widget))
        UIManager:close(widget)
    end
end

-- A gesture as the input layer delivers it (koreader/frontend/ui/uimanager.lua:53, then
-- InputContainer:onGesture, koreader/frontend/ui/widget/container/inputcontainer.lua:259).
local function gesture(ges)
    ges.time = time.now()
    UIManager:sendEvent(Event:new("Gesture", ges))
end

local function swipe(direction, y)
    local pos =
        Geom:new { x = Screen:getWidth() / 2, y = y or Screen:getHeight() / 3, w = 0, h = 0 }
    gesture { ges = "swipe", direction = direction, distance = Screen:getWidth() / 3, pos = pos }
end

-- The size of the screen and of the gallery's screen on top.
local function logSize(label)
    local widget = top()
    say(
        "size " .. label .. ":",
        Screen:getWidth() .. "x" .. Screen:getHeight(),
        "gallery",
        widget.dimen.w .. "x" .. widget.dimen.h
    )
end

-- Galería's tap areas carry a label (galeria/widgets.lua TapArea). Walks the widget tree for one.
local function findLabel(root, label)
    local function walk(widget)
        if type(widget) ~= "table" then
            return nil
        end
        if widget.label == label and widget.ges_events and widget.ges_events.TapArea then
            return widget
        end
        for _, child in ipairs(widget) do
            local found = walk(child)
            if found then
                return found
            end
        end
        return nil
    end
    return walk(root)
end

-- How many tap areas of `root` have a label starting with `prefix`.
local function countLabels(root, prefix)
    local count = 0
    local function walk(widget)
        if type(widget) ~= "table" then
            return
        end
        if type(widget.label) == "string" and widget.label:sub(1, #prefix) == prefix then
            count = count + 1
        end
        for _, child in ipairs(widget) do
            walk(child)
        end
    end
    walk(root)
    return count
end

-- Taps the middle of the tap area labeled `label` of the top widget.
local function tap(label)
    local area = findLabel(top(), label)
    say("found " .. label .. ":", area and area.dimen and "yes" or "no")
    if area and area.dimen then
        local d = area.dimen
        local pos = Geom:new { x = d.x + d.w / 2, y = d.y + d.h / 2, w = 0, h = 0 }
        gesture { ges = "tap", pos = pos }
    end
end

local function tapAt(x, y)
    gesture { ges = "tap", pos = Geom:new { x = x, y = y, w = 0, h = 0 } }
end

-- The last text input shown: its keyboard is on top of it, so the test presses its buttons
-- directly.
local last_dialog = nil
local showKeyboard = InputDialog.onShowKeyboard
function InputDialog:onShowKeyboard(...)
    last_dialog = self
    return showKeyboard(self, ...)
end

-- Logs every refresh Galería asks for, with the screen and the refresh type, to check that the
-- pictures changing get a flashing one (galeria/refresh.lua). UIManager:show goes through
-- setDirty (koreader/frontend/ui/uimanager.lua:184, 581); UIManager:close does not
-- (uimanager.lua:215).
local function galeriaName(widget)
    if widget == "all" then
        return "all"
    end
    local name = type(widget) == "table" and widget.name
    return type(name) == "string" and name:find("^galeria") and name or nil
end
local setDirty = UIManager.setDirty
function UIManager:setDirty(widget, refreshtype, ...)
    local name = galeriaName(widget)
    if name and type(refreshtype) == "string" then
        say("refresh", name, refreshtype)
    end
    return setDirty(self, widget, refreshtype, ...)
end
local closeWidget = UIManager.close
function UIManager:close(widget, refreshtype, ...)
    local name = galeriaName(widget)
    if name and type(refreshtype) == "string" then
        say("refresh on closing", name, refreshtype)
    end
    return closeWidget(self, widget, refreshtype, ...)
end

-- Runs the callback of the KOReader Button labeled `label` inside `root`
-- (koreader/frontend/ui/widget/button.lua:450).
local function pressButton(root, label)
    local function walk(widget)
        if type(widget) ~= "table" then
            return nil
        end
        if widget.text == label and widget.callback then
            return widget
        end
        for _, child in ipairs(widget) do
            local found = walk(child)
            if found then
                return found
            end
        end
        return nil
    end
    local button = walk(root)
    say("dialog button " .. label .. ":", button and "yes" or "no")
    if button then
        button.callback()
    end
end

-- What the wall shows: its page and how many pictures hang on it.
local function logWall(label)
    local wall = top()
    if not wall or wall.name ~= "galeria_wall" then
        say("wall " .. label .. ": not on top (" .. topName() .. ")")
        return
    end
    say(
        string.format(
            "wall %s: page %d of %d, %d pictures, wallpaper %s",
            label,
            wall.page,
            wall:pageCount(),
            countLabels(wall, "picture "),
            wall.store:wallpaper()
        )
    )
end

-- What the enlarged view shows: which picture, its title, whether it was edited, whether the
-- description card is on screen, and how big the picture is.
local function logZoom(label)
    local zoom = top()
    if not zoom or zoom.name ~= "galeria_zoom" then
        say("zoom " .. label .. ": not on top (" .. topName() .. ")")
        return
    end
    local shown = zoom:shown()
    say(
        string.format(
            "zoom %s: %d / %d %s edited=%s description=%s clear=%s picture %dx%d",
            label,
            zoom.index,
            #zoom.wall.pictures,
            shown.title,
            tostring(shown.edited),
            zoom._card and "shown" or "hidden",
            tostring(zoom.clear),
            zoom._geometry.picture_w,
            zoom._geometry.picture_h
        )
    )
end

local function open()
    closeNotices()
    -- Same delivery as a gesture bound to the action (koreader/frontend/dispatcher.lua:1523).
    UIManager:sendEvent(Event:new("GaleriaShow"))
end

local function close()
    -- The Back key's event (galeria/wall_screen.lua key_events).
    UIManager:sendEvent(Event:new("Close"))
end

local NEW_TEXT = "Valle con niebla\nEditado en la prueba de humo."

local STEPS = {
    wall = {
        open,
        function()
            say("on top after opening:", topName())
            logWall("after opening")
            shot("01-pared")
            -- From the top edge: the file browser's menu, under the gallery, opens over it.
            swipe("south", 20)
        end,
        function()
            local menu = FileManager.instance.menu
            say("KOReader's menu over the gallery:", menu.menu_container == top() and "yes" or "no")
            shot("01b-menu-de-koreader")
            menu:onCloseFileManagerMenu()
        end,
        function()
            say("on top after closing KOReader's menu:", topName())
            swipe("west")
        end,
        function()
            logWall("after swipe west")
            shot("02-pared-pagina-2")
            swipe("west")
        end,
        function()
            logWall("after swipe west at the end")
            swipe("east")
        end,
        function()
            logWall("after swipe east")
            tap("picture 2")
        end,
        function()
            say("on top after the picture:", topName())
            logZoom("after opening")
            shot("03-ampliada")
            tap("description")
        end,
        function()
            logZoom("after hiding the description")
            shot("03b-ampliada-sin-descripcion")
            tap("picture")
        end,
        function()
            logZoom("after tapping the picture")
            tap("clear")
        end,
        function()
            logZoom("after clearing")
            say("buttons on the cleared screen:", findLabel(top(), "close") and "yes" or "no")
            shot("03c-despejada")
            swipe("west")
        end,
        function()
            logZoom("after swipe west on the cleared screen")
            swipe("east")
        end,
        function()
            logZoom("after swipe east on the cleared screen")
            tap("picture")
        end,
        function()
            logZoom("after tapping the cleared picture")
            tap("clear")
        end,
        function()
            -- The Back key's event: brings everything back, without closing the view.
            close()
        end,
        function()
            logZoom("after Back on the cleared screen")
            tap("edit")
        end,
        function()
            say("text input open:", last_dialog and "yes" or "no")
            if last_dialog then
                say("text to edit:", (last_dialog:getInputText():gsub("\n.*", "")))
                last_dialog:setInputText(NEW_TEXT)
                pressButton(last_dialog, _("Save"))
            end
        end,
        function()
            logZoom("after Save")
            shot("04-editada")
            swipe("west")
        end,
        function()
            logZoom("after swipe west")
            tap("previous")
        end,
        function()
            logZoom("after previous")
            tap("previous")
        end,
        function()
            logZoom("after previous")
            tap("previous")
        end,
        function()
            logZoom("after previous at the first")
            shot("05-solo-titulo")
            -- Hidden, to check after the restart that it is remembered.
            tap("description")
        end,
        function()
            logZoom("hidden for the restart")
            -- On the wall beside the frame: closes the view.
            tapAt(Screen:getWidth() - 10, Screen:getHeight() / 2)
        end,
        function()
            say("on top after a tap outside the card:", topName())
            logWall("after the enlarged view")
            UIManager:sendEvent(Event:new("ToggleNightMode"))
        end,
        function()
            say("night mode:", tostring(G_reader_settings:isTrue("night_mode")))
            shot("06-noche")
            UIManager:sendEvent(Event:new("ToggleNightMode"))
        end,
        function()
            say("night mode:", tostring(G_reader_settings:isTrue("night_mode")))
            tap("wallpaper")
        end,
        function()
            say("on top after the wallpaper button:", topName())
            local ids = {}
            for _, entry in ipairs(top().catalog or {}) do
                ids[#ids + 1] = entry.id
            end
            say("wallpapers:", table.concat(ids, " "))
            shot("07-fondos")
            tap("wallpaper builtin:ladrillo")
        end,
        function()
            say("wallpaper chosen:", top().wall.store:wallpaper())
            shot("08-fondos-ladrillo")
            -- The ninth wallpaper is on the sheet's second page.
            tap("next")
        end,
        function()
            tap("wallpaper user:suelto.png")
        end,
        function()
            say("wallpaper chosen:", top().wall.store:wallpaper())
            shot("08b-fondo-suelto")
            tap("previous")
        end,
        function()
            tap("wallpaper user:prueba.png")
        end,
        function()
            say("wallpaper chosen:", top().wall.store:wallpaper())
            tap("close")
        end,
        function()
            say("on top after closing the sheet:", topName())
            shot("09-fondo-propio")
            UIManager:sendEvent(Event:new("SwapRotation"))
        end,
        function()
            local wall = top()
            say(
                "size after rotating:",
                Screen:getWidth() .. "x" .. Screen:getHeight(),
                "wall",
                wall.dimen.w .. "x" .. wall.dimen.h
            )
            logWall("after rotating")
            shot("10-girada")
            UIManager:sendEvent(Event:new("SwapRotation"))
        end,
        function()
            local wall = top()
            say(
                "size after rotating back:",
                Screen:getWidth() .. "x" .. Screen:getHeight(),
                "wall",
                wall.dimen.w .. "x" .. wall.dimen.h
            )
            -- Turned from elsewhere, as another plugin's menu does: KOReader only repaints
            -- (koreader/frontend/device/input.lua:1346, ui/uimanager.lua:1560).
            Screen:setRotationMode(1)
            UIManager:onRotation()
        end,
        function()
            logSize("after turning from elsewhere")
            shot("10b-girada-desde-fuera")
            Screen:setRotationMode(0)
            UIManager:onRotation()
        end,
        function()
            logSize("after turning back from elsewhere")
            close()
        end,
        function()
            say("on top after closing:", topName())
        end,
    },
    restart = {
        open,
        function()
            logWall("after the restart")
            tap("picture 2")
        end,
        function()
            logZoom("after the restart")
            tap("description")
        end,
        function()
            logZoom("after showing the description")
            shot("11-editada-tras-reiniciar")
            tap("restore")
        end,
        function()
            say("on top after Restore:", topName())
            pressButton(top(), _("Restore"))
        end,
        function()
            logZoom("after restoring")
            shot("12-restaurada")
            close()
        end,
        function()
            say("on top after closing the zoom:", topName())
            tap("wallpaper")
        end,
        function()
            tap("wallpaper none")
        end,
        function()
            say("wallpaper chosen:", top().wall.store:wallpaper())
            shot("13-sin-fondo-hoja")
            -- Above the sheet: closes it.
            tapAt(Screen:getWidth() / 2, 300)
        end,
        function()
            say("on top after a tap above the sheet:", topName())
            shot("14-sin-fondo")
            close()
        end,
        function()
            say("on top after closing:", topName())
        end,
    },
    empty = {
        open,
        function()
            logWall("empty")
            shot("15-vacia")
            close()
        end,
        function()
            say("on top after closing:", topName())
        end,
    },
}

local steps = assert(STEPS[phase], "unknown GALERIA_SMOKE_PHASE")

local function run(i)
    if i > #steps then
        say("done")
        UIManager:quit()
        return
    end
    steps[i]()
    UIManager:scheduleIn(1.5, function()
        run(i + 1)
    end)
end

UIManager:scheduleIn(3, function()
    run(1)
end)

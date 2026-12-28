--[[--
The wall: the gallery's full-screen page of framed pictures over the chosen wallpaper.

Seven pictures a page in staggered rows (galeria/layout.lua); a swipe or a page dot turns the
page, a tap on a picture opens it large (galeria/zoom_screen.lua), and the header has the
wallpaper sheet (galeria/wallpaper_sheet.lua) and the close button. Built as KOReader's own
full-screen views are (plugins/statistics.koplugin/calendarview.lua:1121-1150): covers the
screen, and its swipes are read over the whole of it.

The gallery does not take over the screen it opened over: KOReader's own gestures for the light,
night mode and rotation reach it (PASSED_ON), and a swipe down from the top edge, which the
gallery does not use, opens the top menu of the screen under it, whichever it is: KOReader's
file browser or reader, or another plugin's home screen (passTopSwipe).
--]]

local BD = require("ui/bidi")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local Event = require("ui/event")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local InputContainer = require("ui/widget/container/inputcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local TextBoxWidget = require("ui/widget/textboxwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Widget = require("ui/widget/widget")
local logger = require("logger")
local time = require("ui/time")
local Files = require("galeria/files")
local Frame = require("galeria/frame")
local Images = require("galeria/images")
local Layout = require("galeria/layout")
local Pictures = require("galeria/pictures")
local Refresh = require("galeria/refresh")
local Store = require("galeria/store")
local Theme = require("galeria/theme")
local Wallpapers = require("galeria/wallpapers")
local WallpaperSheet = require("galeria/wallpaper_sheet")
local Widgets = require("galeria/widgets")
local ZoomScreen = require("galeria/zoom_screen")
local _ = require("galeria/i18n").gettext

local Screen = Device.screen

-- More pages than this show "3 / 20" instead of a row of dots.
local MAX_DOTS = 12

-- Events of KOReader's own gestures (koreader/frontend/dispatcher.lua:110-132) that reach the
-- gallery because it is on top (koreader/frontend/ui/uimanager.lua:884). They are passed on to
-- the file browser or the reader, whose DeviceListener knows what to do with them
-- (koreader/frontend/device/devicelistener.lua), so light, night mode and rotation keep
-- working while the gallery is open.
local PASSED_ON = {
    onSwapRotation = true,
    onSetRotationMode = true,
    onToggleNightMode = true,
    onSetNightMode = true,
    onToggleFrontlight = true,
    onIncreaseFlIntensity = true,
    onDecreaseFlIntensity = true,
    onShowFlDialog = true,
}

local WallScreen = InputContainer:extend {
    name = "galeria_wall",
    covers_fullscreen = true,
    ui = nil, -- the file browser or the reader under the gallery
    page = 1,
}

-- A page dot: a filled circle for the page on screen, a ring for the others.
local Dot = Widget:extend {
    size = 0,
    filled = false,
}

function Dot:getSize()
    return Geom:new { w = self.size, h = self.size }
end

function Dot:paintTo(bb, x, y)
    local r = math.floor(self.size / 2)
    local ring = not self.filled and Theme.px(Theme.size.dot_line) or nil
    bb:paintCircle(x + r, y + r, r, Theme.color.ink, ring)
end

function WallScreen:init()
    self._opened_at = time.now()
    self.dimen = Geom:new { x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    -- Keys on devices that have them (koreader/frontend/device/input.lua:117-119).
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
        self.key_events.NextPage = { { Device.input.group.PgFwd } }
        self.key_events.PrevPage = { { Device.input.group.PgBack } }
    end
    if Device:isTouchDevice() then
        self.ges_events.Swipe = { GestureRange:new { ges = "swipe", range = self.dimen } }
    end
    self.store = Store.open()
    -- The pictures of the page on screen, freed at each page turn, and the wallpaper, kept
    -- until it changes; the enlarged view hangs on the same one.
    self.images = Images.new()
    self.backdrop = Images.new()
    Files.makeFolders()
    self.pictures = Pictures.list(Files.names(Files.picturesFolder()))
    self[1] = self:build()
    -- The goal is under 1 s on the Kindle (koreader/frontend/ui/time.lua:149,164,300).
    logger.dbg("Galeria: wall built in", time.to_ms(time.since(self._opened_at)), "ms")
end

--- How long the gallery took to open, up to the end of its first paint: what the reader waits
--- for, before the e-ink refresh itself.
function WallScreen:paintTo(bb, x, y)
    self:fitScreen()
    InputContainer.paintTo(self, bb, x, y)
    if self._opened_at then
        logger.dbg("Galeria: wall painted in", time.to_ms(time.since(self._opened_at)), "ms")
        self._opened_at = nil
    end
end

--- The chosen wallpaper's entry (galeria/wallpapers.lua).
---@return table
function WallScreen:wallpaper()
    return Wallpapers.find(Files.wallpaperCatalog(), self.store:wallpaper())
end

--- The wall behind everything: the chosen wallpaper, or the plain wall color without one, or
--- when it cannot be read. The enlarged view hangs on it too.
---@param w integer
---@param h integer
---@return table widget
function WallScreen:background(w, h)
    local entry = self:wallpaper()
    local bb = entry.path and self.backdrop:cover(entry.path, w, h)
    if bb then
        return Images.widget(bb, w, h, false)
    end
    return Widgets.fill(w, h, Theme.color.bg)
end

function WallScreen:build()
    local w, h = self.dimen.w, self.dimen.h
    local children = { self:background(w, h) }
    if #self.pictures == 0 then
        self:addEmpty(children)
    else
        self:addFrames(children)
        self:addDots(children)
    end
    self:addHeader(children)
    local group = { dimen = Geom:new { w = w, h = h }, allow_mirroring = false }
    for i, child in ipairs(children) do
        group[i] = child
    end
    return OverlapGroup:new(group)
end

--- Builds the wall again: after a page turn, a new wallpaper or a rotation.
function WallScreen:rebuild()
    self[1]:free()
    self[1] = self:build()
end

-- The pictures of the page on screen, each in its slot.
function WallScreen:addFrames(children)
    local w, h = self.dimen.w, self.dimen.h
    local margin, top = Theme.px(Theme.size.margin), Theme.px(Theme.size.top)
    local area =
        { x = margin, y = top, w = w - 2 * margin, h = h - top - Theme.px(Theme.size.bottom) }
    local first, held = Layout.pageRange(#self.pictures, self.page)
    local pad_x, slot_top = Theme.px(Theme.size.slot_pad_x), Theme.px(Theme.size.slot_top)
    local shapes = {}
    for i, slot in ipairs(Layout.slots(held, area)) do
        local index = first + i - 1
        local path = Files.picturesFolder() .. "/" .. self.pictures[index]
        local box_h = slot.h - slot_top - Theme.px(Theme.size.slot_pad_y)
        local hanger = math.floor(slot.h * Theme.size.hanger)
        local widget, frame = Frame.build(self.images, path, slot.w - 2 * pad_x, box_h, hanger)
        local open = function()
            self:openZoom(index)
        end
        local tap = Widgets.tapArea(widget, "picture " .. index, open)
        children[#children + 1] = Widgets.at(tap, slot.x + pad_x, slot.y + slot_top)
        shapes[#shapes + 1] = frame.shape or "unreadable"
    end
    logger.dbg(
        "Galeria: page",
        self.page,
        "of",
        self:pageCount(),
        "shapes",
        table.concat(shapes, " ")
    )
end

-- The title on the left, the wallpaper and close buttons on the right.
function WallScreen:addHeader(children)
    local margin, top = Theme.px(Theme.size.margin), Theme.px(Theme.size.header_top)
    local size, gap = Theme.px(Theme.size.button), Theme.px(Theme.size.button_gap)
    local right = self.dimen.w - margin
    children[#children + 1] = Widgets.at(Widgets.pill(_("Gallery"), "title"), margin, top)
    local close = Widgets.tapArea(Widgets.roundButton("close"), "close", function()
        self:onClose()
    end)
    local wallpaper = Widgets.tapArea(Widgets.roundButton("image"), "wallpaper", function()
        self:openWallpapers()
    end)
    children[#children + 1] = Widgets.at(close, right - size, top)
    children[#children + 1] = Widgets.at(wallpaper, right - 2 * size - gap, top)
end

-- The page dots, in a pill at the bottom; a tap on a dot goes to its page.
function WallScreen:addDots(children)
    local pages = self:pageCount()
    if pages < 2 then
        return
    end
    local pill_h = Theme.px(Theme.size.dots_h)
    local pill
    if pages > MAX_DOTS then
        pill = Widgets.pill(string.format("%d / %d", self.page, pages), "title", pill_h)
    else
        local slot, dot = Theme.px(Theme.size.dot_slot), Theme.px(Theme.size.dot)
        local row = HorizontalGroup:new {}
        for p = 1, pages do
            local holder = CenterContainer:new {
                dimen = Geom:new { w = slot, h = pill_h - 2 * Theme.px(Theme.size.border) },
                Dot:new { size = dot, filled = p == self.page },
            }
            row[p] = Widgets.tapArea(holder, "dot " .. p, function()
                self:goToPage(p)
            end)
        end
        pill = Widgets.pillAround(row, pill_h, 0)
    end
    local x = math.floor((self.dimen.w - pill:getSize().w) / 2)
    local y = self.dimen.h - Theme.px(Theme.size.dots_bottom) - pill_h
    children[#children + 1] = Widgets.at(pill, x, y)
end

-- How the .txt files work, for the empty wall. A sentence too long for one line of code.
-- luacheck: push no max line length
local function howToDescribe()
    return _(
        "To give one a title and a description, add a .txt file with the same name: its first line is the title, and the rest is the description."
    )
end
-- luacheck: pop

-- An empty frame, and a card saying where pictures go and how to describe them.
function WallScreen:addEmpty(children)
    local w = self.dimen.w
    local frame_w, frame_h = Theme.px(Theme.size.empty_frame_w), Theme.px(Theme.size.empty_frame_h)
    local hanger = Theme.px(Theme.size.zoom_hanger)
    local frame = Frame.build(self.images, nil, frame_w, frame_h, hanger)
    local frame_y = Theme.fromTop(Theme.size.empty_frame_top)
    children[#children + 1] = Widgets.at(frame, (w - frame_w) / 2, frame_y)
    local card_w = w - 2 * Theme.px(Theme.size.empty_card_margin)
    local inner_w = card_w - 2 * Theme.px(Theme.size.card_pad + Theme.size.border)
    local gap = Theme.px(Theme.size.card_gap)
    local text = function(str, style)
        return TextBoxWidget:new {
            text = str,
            face = Theme.face(style),
            fgcolor = Theme.color.ink,
            width = inner_w,
            alignment = "center",
        }
    end
    local content = VerticalGroup:new {
        Widgets.text(_("Your gallery is empty"), "empty_title"),
        VerticalSpan:new { width = gap },
        text(_("Copy PNG, JPG or WebP pictures to"), "body"),
        text("koreader/settings/galeria/pictures/", "path"),
        VerticalSpan:new { width = 2 * gap },
        text(howToDescribe(), "body"),
    }
    local card_h = content:getSize().h + 2 * Theme.px(Theme.size.card_pad + Theme.size.border)
    local card = Widgets.card(content, card_w, card_h)
    children[#children + 1] = Widgets.at(card, (w - card_w) / 2, frame_y + frame_h + 2 * gap)
end

---@return integer
function WallScreen:pageCount()
    return Layout.pageCount(#self.pictures)
end

--- Shows another page. Nothing happens past the first or the last one.
---@param page integer
function WallScreen:goToPage(page)
    if page < 1 or page > self:pageCount() or page == self.page then
        return
    end
    self.page = page
    -- Only the page on screen keeps its pictures decoded.
    self.images:free()
    self:rebuild()
    Refresh.pictures(self)
end

function WallScreen:onSwipe(_, ges)
    if self:passTopSwipe(ges) then
        return true
    end
    local direction = BD.flipDirectionIfMirroredUILayout(ges.direction)
    if direction == "west" then
        self:goToPage(self.page + 1)
    elseif direction == "east" then
        self:goToPage(self.page - 1)
    else
        return false
    end
    return true
end

function WallScreen:onNextPage()
    self:goToPage(self.page + 1)
    return true
end

function WallScreen:onPrevPage()
    self:goToPage(self.page - 1)
    return true
end

--- Opens a picture large. When the enlarged view closes, the wall shows the page of the last
--- picture seen there.
---@param index integer
function WallScreen:openZoom(index)
    Refresh.open(ZoomScreen:new { wall = self, index = index })
end

--- The enlarged view closed on picture `index`.
---@param index integer
function WallScreen:zoomClosed(index)
    local page = math.ceil(index / Layout.PER_PAGE)
    if page ~= self.page then
        self.page = page
        self.images:free()
        self:rebuild()
    end
end

function WallScreen:openWallpapers()
    local sheet = WallpaperSheet:new { wall = self }
    Refresh.openSheet(sheet, sheet.region)
end

--- Hangs the gallery on another wallpaper, and remembers it.
---@param id string (galeria/wallpapers.lua)
function WallScreen:setWallpaper(id)
    self.store:setWallpaper(id)
    self.store:flush()
    self.backdrop:free()
    self:rebuild()
    Refresh.all()
end

--- Lays the wall out again if the screen turned (koreader/base/ffi/framebuffer.lua:428).
function WallScreen:resize()
    if self:fitScreen() then
        Refresh.pictures(self)
    end
end

--- Lays the wall out again for the screen's size, if it changed. Also checked before each
--- paint: the screen can turn from another plugin's menu opened over the gallery, and KOReader
--- then only repaints (koreader/frontend/ui/uimanager.lua:1560, device/input.lua:1346).
---@return boolean whether it changed
function WallScreen:fitScreen()
    local w, h = Screen:getWidth(), Screen:getHeight()
    if w == self.dimen.w and h == self.dimen.h then
        return false
    end
    self.dimen.w, self.dimen.h = w, h
    self.images:free()
    self.backdrop:free()
    self:rebuild()
    return true
end

--- The window right under the gallery: the screen it was opened from
--- (koreader/frontend/ui/uimanager.lua:768). Toasts are skipped, as KOReader does
--- (uimanager.lua:888).
---@return table|nil
function WallScreen:windowUnder()
    local seen = false
    for widget in UIManager:topdown_widgets_iter() do
        if seen and not widget.toast then
            return widget
        end
        if widget == self then
            seen = true
        end
    end
    return nil
end

--- Gives a swipe down from the top edge to the screen under the gallery, where it opens its top
--- menu (koreader/frontend/apps/filemanager/filemanagermenu.lua:101-123, 1106-1108, and the
--- reader's readermenu.lua:96-104), or another plugin's. The menu opens over the gallery.
---@param ges table KOReader gesture (koreader/frontend/device/gesturedetector.lua)
---@return boolean whether it was one
function WallScreen:passTopSwipe(ges)
    if ges.direction ~= "south" or ges.pos.y >= Theme.px(Theme.size.menu_swipe_from) then
        return false
    end
    local under = self:windowUnder()
    if under then
        under:handleEvent(Event:new("Gesture", ges))
    end
    return true
end

--- Passes one of KOReader's own gestures (PASSED_ON) on to the file browser or the reader.
---@param event table
---@return boolean whether it was one of them
function WallScreen:passOn(event)
    if not (PASSED_ON[event.handler] and self.ui) then
        return false
    end
    self.ui:handleEvent(event)
    return true
end

function WallScreen:handleEvent(event)
    if InputContainer.handleEvent(self, event) then
        return true
    end
    if self:passOn(event) then
        self:resize()
        return true
    end
    return false
end

function WallScreen:onClose()
    Refresh.close(self)
    return true
end

--- Closing does not free anything by itself (koreader/frontend/ui/uimanager.lua:223-225).
function WallScreen:onCloseWidget()
    self.images:free()
    self.backdrop:free()
    self.store:flush()
end

return WallScreen

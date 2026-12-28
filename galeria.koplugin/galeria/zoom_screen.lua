--[[--
A picture large, with its title and description: the gallery's enlarged view.

The frame hangs on the same wallpaper as the wall, as big as the screen lets it, and a card under
it holds the title, the description (scrolling when it is long,
koreader/frontend/ui/widget/scrolltextwidget.lua) and the Edit and Restore buttons. The card is
only as tall as its text needs, so a short description leaves more room to the picture. The
button of the header, or a tap on the picture, hides the card, and the frame then takes the
whole screen; the choice is remembered (galeria/store.lua).

The arrows of the header, a swipe to the side or the page keys go to the previous or next
picture, around the gallery; the close button, the Back key or a tap on the wall around goes
back to the wall.

The clear button leaves only the picture, as big as the whole screen: no header and no card.
Swipes still go from picture to picture; a tap anywhere, or the Back key, brings everything back.
It lasts until then, and is not remembered.
--]]

local BD = require("ui/bidi")
local ConfirmBox = require("ui/widget/confirmbox")
local Device = require("device")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local InputDialog = require("ui/widget/inputdialog")
local OverlapGroup = require("ui/widget/overlapgroup")
local ScrollTextWidget = require("ui/widget/scrolltextwidget")
local TextBoxWidget = require("ui/widget/textboxwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Files = require("galeria/files")
local Frame = require("galeria/frame")
local Images = require("galeria/images")
local Pictures = require("galeria/pictures")
local Refresh = require("galeria/refresh")
local Theme = require("galeria/theme")
local Widgets = require("galeria/widgets")
local _ = require("galeria/i18n").gettext

local Screen = Device.screen

local ZoomScreen = InputContainer:extend {
    name = "galeria_zoom",
    covers_fullscreen = true,
    wall = nil, -- the wall it opened from (galeria/wall_screen.lua)
    index = 1, -- the picture shown, in the gallery's order
    clear = false, -- only the picture on screen, until a tap
}

function ZoomScreen:init()
    self.dimen = Geom:new { x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
        self.key_events.Next = { { Device.input.group.PgFwd } }
        self.key_events.Prev = { { Device.input.group.PgBack } }
    end
    if Device:isTouchDevice() then
        self.ges_events.Swipe = { GestureRange:new { ges = "swipe", range = self.dimen } }
        self.ges_events.TapOutside = { GestureRange:new { ges = "tap", range = self.dimen } }
    end
    -- The large picture is decoded here; the wallpaper comes from the wall's own cache.
    self.images = Images.new()
    self[1] = self:build()
end

--- The file name of the picture shown.
---@return string
function ZoomScreen:pictureName()
    return self.wall.pictures[self.index]
end

--- What the card shows of the picture shown (galeria/pictures.lua describe).
---@return table
function ZoomScreen:shown()
    local name = self:pictureName()
    return Pictures.describe(name, Files.readText(name), self.wall.store:edit(name))
end

function ZoomScreen:build()
    local w, h = self.dimen.w, self.dimen.h
    local margin = Theme.px(Theme.size.margin)
    local children = { self.wall:background(w, h) }
    -- The card first, at the bottom: its height decides the room left to the picture.
    local bottom = h - margin
    local card = nil
    if not self.clear and self.wall.store:showDescription() then
        local card_w = w - 2 * margin
        local inset = Theme.px(Theme.size.card_pad + Theme.size.border)
        local max_h = bottom - Theme.fromTop(Theme.size.zoom_card_top)
        local content = self:buildCardContent(card_w - 2 * inset, max_h - 2 * inset)
        local card_h = content:getSize().h + 2 * inset
        card = Widgets.at(Widgets.card(content, card_w, card_h), margin, bottom - card_h)
        bottom = bottom - card_h - Theme.px(Theme.size.zoom_gap)
    end
    self._card = card
    -- The frame, as big as fits between the header and the card, in the middle of that room. A
    -- tap on it hides or shows the card, or brings everything back on a cleared screen.
    local top = self.clear and margin or Theme.px(Theme.size.zoom_top)
    local box_w, box_h = w - 2 * margin, bottom - top
    local hanger = Theme.px(Theme.size.zoom_hanger)
    local path = Files.picturesFolder() .. "/" .. self:pictureName()
    local frame, geometry = Frame.build(self.images, path, box_w, box_h, hanger, true)
    self._geometry = geometry
    local tap = Widgets.tapArea(frame, "picture", function()
        if self.clear then
            self:setClear(false)
        else
            self:toggleDescription()
        end
    end)
    local y = top + math.floor((box_h - hanger - geometry.h) / 2)
    children[#children + 1] = Widgets.at(tap, (w - geometry.w) / 2, y)
    children[#children + 1] = card
    if not self.clear then
        self:addHeader(children)
    end
    local group = { dimen = Geom:new { w = w, h = h }, allow_mirroring = false }
    for i, child in ipairs(children) do
        group[i] = child
    end
    return OverlapGroup:new(group)
end

-- ‹  1 / 7  ›   on the left; the clear and description buttons and × on the right.
function ZoomScreen:addHeader(children)
    local margin, top = Theme.px(Theme.size.margin), Theme.px(Theme.size.header_top)
    local size, gap = Theme.px(Theme.size.button), Theme.px(Theme.size.button_gap)
    local prev = Widgets.tapArea(Widgets.roundButton("chevron-left"), "previous", function()
        self:show(self.index - 1)
    end)
    local count = string.format("%d / %d", self.index, #self.wall.pictures)
    local counter = Widgets.pill(count, "title")
    local next_one = Widgets.tapArea(Widgets.roundButton("chevron-right"), "next", function()
        self:show(self.index + 1)
    end)
    local close = Widgets.tapArea(Widgets.roundButton("close"), "close", function()
        self:onClose()
    end)
    -- It shows what a tap does: hide the card when it is on screen, show it when it is not.
    local icon = self._card and "description-off" or "description"
    local description = Widgets.tapArea(Widgets.roundButton(icon), "description", function()
        self:toggleDescription()
    end)
    local clear = Widgets.tapArea(Widgets.roundButton("fullscreen"), "clear", function()
        self:setClear(true)
    end)
    local x = margin
    children[#children + 1] = Widgets.at(prev, x, top)
    x = x + size + gap
    children[#children + 1] = Widgets.at(counter, x, top)
    x = x + counter:getSize().w + gap
    children[#children + 1] = Widgets.at(next_one, x, top)
    local right = self.dimen.w - margin
    children[#children + 1] = Widgets.at(close, right - size, top)
    children[#children + 1] = Widgets.at(description, right - 2 * size - gap, top)
    children[#children + 1] = Widgets.at(clear, right - 3 * size - 2 * gap, top)
end

-- Title, description, a line, and the row with the note and the buttons, `inner_w` wide and at
-- most `max_h` tall: a long description scrolls.
function ZoomScreen:buildCardContent(inner_w, max_h)
    local gap = Theme.px(Theme.size.card_gap)
    local shown = self:shown()
    local title = Widgets.text(shown.title, "picture_title", { max_width = inner_w })
    local row = self:buildButtonRow(shown, inner_w)
    local line = Theme.px(2)
    local description = shown.description
    local color = Theme.color.ink
    if description == "" then
        description = _("No description yet. Tap Edit to write one.")
        color = Theme.color.muted
    end
    -- The text's own height: a TextBoxWidget with no height holds every line
    -- (koreader/frontend/ui/widget/textboxwidget.lua:248-250), as wide as the text of a
    -- ScrollTextWidget, next to its scroll bar (scrolltextwidget.lua:33-44).
    local text_w = inner_w - ScrollTextWidget.scroll_bar_width - ScrollTextWidget.text_scroll_span
    local probe = TextBoxWidget:new {
        text = description,
        face = Theme.face("body"),
        width = text_w,
        for_measurement_only = true,
    }
    local text_h, line_h = probe:getTextHeight(), probe:getLineHeight()
    probe:free(true)
    -- No taller than the room in the card, in whole lines.
    local room = max_h - title:getSize().h - row:getSize().h - 3 * gap - line
    text_h = math.min(text_h, math.max(line_h, math.floor(room / line_h) * line_h))
    self._text = ScrollTextWidget:new {
        text = description,
        face = Theme.face("body"),
        fgcolor = color,
        width = inner_w,
        height = text_h,
        dialog = self,
    }
    return VerticalGroup:new {
        align = "left",
        title,
        VerticalSpan:new { width = gap },
        self._text,
        VerticalSpan:new { width = gap },
        Widgets.fill(inner_w, line, Theme.color.divider),
        VerticalSpan:new { width = gap },
        row,
    }
end

-- "Edited on this device" on the left when it was, and Edit (and Restore) on the right.
function ZoomScreen:buildButtonRow(shown, inner_w)
    local h = Theme.px(Theme.size.small_button_h)
    local gap = Theme.px(Theme.size.button_gap)
    local children = {}
    local x = inner_w
    if shown.edited then
        local restore = Widgets.tapArea(
            Widgets.pill(_("Restore"), "button", h),
            "restore",
            function()
                self:restore()
            end
        )
        x = x - restore:getSize().w
        children[#children + 1] = Widgets.at(restore, x, 0)
        x = x - gap
    end
    local edit = Widgets.tapArea(Widgets.pill(_("Edit"), "button", h), "edit", function()
        self:edit()
    end)
    x = x - edit:getSize().w
    children[#children + 1] = Widgets.at(edit, x, 0)
    if shown.edited then
        local note = Widgets.text(_("Edited on this device"), "note", {
            color = Theme.color.muted,
            max_width = x - gap,
        })
        children[#children + 1] = Widgets.at(note, 0, (h - note:getSize().h) / 2)
    end
    local group = { dimen = Geom:new { w = inner_w, h = h }, allow_mirroring = false }
    for i, child in ipairs(children) do
        group[i] = child
    end
    return OverlapGroup:new(group)
end

--- Hides the description card, or shows it again, for every picture from now on.
function ZoomScreen:toggleDescription()
    local store = self.wall.store
    store:setShowDescription(not store:showDescription())
    store:flush()
    self:rebuild()
    Refresh.pictures(self)
end

--- Clears the screen down to the picture, or brings the header and the card back.
---@param clear boolean
function ZoomScreen:setClear(clear)
    self.clear = clear
    self:rebuild()
    Refresh.pictures(self)
end

--- Builds the view again: another picture, a new text, the card hidden or shown, or the screen
--- cleared.
function ZoomScreen:rebuild()
    self[1]:free()
    self[1] = self:build()
end

--- Shows another picture, going round the gallery from the last one to the first.
---@param index integer
function ZoomScreen:show(index)
    local count = #self.wall.pictures
    self.index = (index - 1) % count + 1
    -- Only the picture on screen stays decoded.
    self.images:free()
    self:rebuild()
    Refresh.pictures(self)
end

-- The text dialog of KOReader, as it edits the note of a highlight
-- (koreader/frontend/apps/reader/modules/readerbookmark.lua:1394-1401). The text starts with the
-- title, so that the first line stays the title.
function ZoomScreen:edit()
    local name, shown = self:pictureName(), self:shown()
    local start = shown.text ~= "" and shown.text or shown.title
    local dialog
    dialog = InputDialog:new {
        title = _("Edit description"),
        description = _("The first line is the title; the rest, the description."),
        input = start,
        allow_newline = true,
        add_scroll_buttons = true,
        use_available_height = true,
        buttons = {
            {
                {
                    text = _("Cancel"),
                    id = "close",
                    callback = function()
                        UIManager:close(dialog)
                    end,
                },
                {
                    text = _("Save"),
                    callback = function()
                        local text = dialog:getInputText()
                        UIManager:close(dialog)
                        if Pictures.normalize(text) ~= Pictures.normalize(start) then
                            self:saveEdit(name, Pictures.editToKeep(text, Files.readText(name)))
                        end
                    end,
                },
            },
        },
    }
    UIManager:show(dialog)
    dialog:onShowKeyboard()
end

-- Keeps (or forgets) a picture's edited text, and shows it.
function ZoomScreen:saveEdit(name, text)
    self.wall.store:setEdit(name, text)
    self.wall.store:flush()
    self:rebuild()
    Refresh.pictures(self)
end

function ZoomScreen:restore()
    local name = self:pictureName()
    UIManager:show(ConfirmBox:new {
        text = _("Go back to the original text?"),
        ok_text = _("Restore"),
        ok_callback = function()
            self:saveEdit(name, nil)
        end,
    })
end

function ZoomScreen:onSwipe(_, ges)
    -- The top menu of the screen under the gallery, as on the wall.
    if self.wall:passTopSwipe(ges) then
        return true
    end
    local direction = BD.flipDirectionIfMirroredUILayout(ges.direction)
    if direction == "west" then
        self:show(self.index + 1)
    elseif direction == "east" then
        self:show(self.index - 1)
    else
        return false
    end
    return true
end

-- Taps on the buttons, the picture and the text are taken before this (their own handlers come
-- first, koreader/frontend/ui/widget/container/widgetcontainer.lua:80-107); a tap elsewhere on
-- the card does nothing, and one on the wall around closes the view. On a cleared screen, any
-- tap brings everything back.
function ZoomScreen:onTapOutside(_, ges)
    if self.clear then
        self:setClear(false)
        return true
    end
    if self._card and self._card.dimen and self._card.dimen:contains(ges.pos) then
        return true
    end
    return self:onClose()
end

function ZoomScreen:onNext()
    self:show(self.index + 1)
    return true
end

function ZoomScreen:onPrev()
    self:show(self.index - 1)
    return true
end

function ZoomScreen:handleEvent(event)
    if InputContainer.handleEvent(self, event) then
        return true
    end
    -- Light, night mode and rotation, as on the wall (galeria/wall_screen.lua PASSED_ON).
    if self.wall:passOn(event) then
        self.wall:resize()
        self:resize()
        return true
    end
    return false
end

--- Lays the view out again if the screen turned.
function ZoomScreen:resize()
    if self:fitScreen() then
        Refresh.pictures(self)
    end
end

--- Lays the view out again for the screen's size, if it changed; also checked before each paint,
--- as the wall does (galeria/wall_screen.lua fitScreen).
---@return boolean whether it changed
function ZoomScreen:fitScreen()
    local w, h = Screen:getWidth(), Screen:getHeight()
    if w == self.dimen.w and h == self.dimen.h then
        return false
    end
    self.dimen.w, self.dimen.h = w, h
    self.images:free()
    self:rebuild()
    return true
end

function ZoomScreen:paintTo(bb, x, y)
    self:fitScreen()
    InputContainer.paintTo(self, bb, x, y)
end

--- The Back key, or the close button. On a cleared screen, Back brings everything back first.
function ZoomScreen:onClose()
    if self.clear then
        self:setClear(false)
        return true
    end
    self.wall:zoomClosed(self.index)
    Refresh.close(self)
    return true
end

function ZoomScreen:onCloseWidget()
    self.images:free()
end

return ZoomScreen

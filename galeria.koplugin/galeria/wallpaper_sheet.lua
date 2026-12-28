--[[--
The wallpaper sheet: a card over the bottom of the wall with a thumbnail of each wallpaper,
eight a page, the chosen one marked. A tap on one hangs the gallery on it at once, and the sheet
stays open to try others; the close button, the Back key or a tap above the sheet closes it.

The sheet covers only part of the screen, so KOReader paints the wall under it first
(koreader/frontend/ui/uimanager.lua:1220-1258).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local IconWidget = require("ui/widget/iconwidget")
local InputContainer = require("ui/widget/container/inputcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Widget = require("ui/widget/widget")
local Files = require("galeria/files")
local Images = require("galeria/images")
local Refresh = require("galeria/refresh")
local Theme = require("galeria/theme")
local Widgets = require("galeria/widgets")
local _ = require("galeria/i18n").gettext
local T = require("ffi/util").template

local Screen = Device.screen

local PER_PAGE = 8
local COLUMNS = 4

-- Names of Galería's own wallpapers (galeria/wallpapers.lua BUILTIN).
local function builtinName(key)
    local names = {
        yeso = _("Plaster"),
        ladrillo = _("Brick"),
        madera = _("Wood"),
        lino = _("Linen"),
        rayas = _("Stripes"),
        damasco = _("Damask"),
    }
    return names[key] or key
end

-- The name shown under a thumbnail.
local function entryName(entry)
    if entry.builtin then
        return builtinName(entry.key)
    end
    return entry.name or _("No wallpaper")
end

-- A thumbnail: the wallpaper's middle (or the plain wall), a border, and a check mark on the
-- chosen one.
local Thumb = Widget:extend {
    width = 0,
    height = 0,
    image = nil, -- ImageWidget, or nil for the plain wall
    selected = false,
    check = nil, -- IconWidget of the check mark
}

function Thumb:getSize()
    return Geom:new { w = self.width, h = self.height }
end

function Thumb:paintTo(bb, x, y)
    if self.image then
        self.image:paintTo(bb, x, y)
    else
        bb:paintRect(x, y, self.width, self.height, Theme.color.bg)
    end
    local line = Theme.px(self.selected and Theme.size.thumb_selected or Theme.size.thumb_line)
    bb:paintBorder(x, y, self.width, self.height, line, Theme.color.ink)
    if self.selected then
        local size = Theme.px(Theme.size.thumb_check)
        local r = math.floor(size / 2)
        local cx, cy = x + self.width - line - Theme.px(8) - r, y + line + Theme.px(8) + r
        bb:paintCircle(cx, cy, r, Theme.color.card)
        bb:paintCircle(cx, cy, r, Theme.color.ink, Theme.px(Theme.size.border))
        local icon = self.check:getSize()
        self.check:paintTo(bb, cx - math.floor(icon.w / 2), cy - math.floor(icon.h / 2))
    end
end

local WallpaperSheet = InputContainer:extend {
    name = "galeria_wallpapers",
    wall = nil, -- the wall it opened from (galeria/wall_screen.lua)
    page = 1,
}

function WallpaperSheet:init()
    local w, h = Screen:getWidth(), Screen:getHeight()
    -- Taps are read over the whole screen, to close the sheet from above it.
    self.dimen = Geom:new { x = 0, y = 0, w = w, h = h }
    local top = Theme.fromTop(Theme.size.sheet_top)
    self.region = Geom:new { x = 0, y = top, w = w, h = h - top }
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
    if Device:isTouchDevice() then
        self.ges_events.TapOutside = { GestureRange:new { ges = "tap", range = self.dimen } }
    end
    self.catalog = Files.wallpaperCatalog()
    self.images = Images.new()
    local check_size = math.floor(Theme.px(Theme.size.thumb_check) * 0.6)
    self.check = IconWidget:new {
        file = Theme.assetPath("icons/check.svg"),
        width = check_size,
        height = check_size,
    }
    -- Open on the page of the chosen wallpaper.
    local chosen = self.wall.store:wallpaper()
    for i, entry in ipairs(self.catalog) do
        if entry.id == chosen then
            self.page = math.ceil(i / PER_PAGE)
        end
    end
    self[1] = self:build()
end

---@return integer
function WallpaperSheet:pageCount()
    return math.max(1, math.ceil(#self.catalog / PER_PAGE))
end

function WallpaperSheet:build()
    local w = self.region.w
    local radius = Theme.px(Theme.size.sheet_radius)
    local inset = Theme.px(Theme.size.card_pad + Theme.size.border)
    -- The card goes past the bottom of the screen, so that only its top corners are rounded.
    local card_h = self.region.h + radius
    local inner = Geom:new { w = w - 2 * inset, h = card_h - 2 * inset }
    local content = OverlapGroup:new {
        dimen = inner,
        allow_mirroring = false,
        Widgets.at(self:buildHeader(inner.w), 0, 0),
        Widgets.at(self:buildGrid(inner.w), 0, Theme.px(Theme.size.button + Theme.size.card_gap)),
        Widgets.at(self:buildFooter(inner.w), 0, self.region.h - inset - Theme.px(50)),
    }
    local card = Widgets.card(content, w, card_h, radius)
    return OverlapGroup:new {
        dimen = Geom:new { w = w, h = self.dimen.h },
        allow_mirroring = false,
        Widgets.at(card, 0, self.region.y),
    }
end

-- The title, the page arrows when there is more than one page, and the close button.
function WallpaperSheet:buildHeader(inner_w)
    local size, gap = Theme.px(Theme.size.button), Theme.px(Theme.size.button_gap)
    local title = Widgets.text(_("Wallpaper"), "sheet_title")
    local children = { Widgets.at(title, 0, (size - title:getSize().h) / 2) }
    local x = inner_w - size
    children[#children + 1] = Widgets.at(
        Widgets.tapArea(Widgets.roundButton("close"), "close", function()
            self:onClose()
        end),
        x,
        0
    )
    if self:pageCount() > 1 then
        local turn = function(step)
            return function()
                self.page = (self.page - 1 + step) % self:pageCount() + 1
                self:rebuild()
            end
        end
        x = x - size - gap
        local next_page = Widgets.tapArea(Widgets.roundButton("chevron-right"), "next", turn(1))
        children[#children + 1] = Widgets.at(next_page, x, 0)
        x = x - size - gap
        local prev_page = Widgets.tapArea(Widgets.roundButton("chevron-left"), "previous", turn(-1))
        children[#children + 1] = Widgets.at(prev_page, x, 0)
    end
    local group = { dimen = Geom:new { w = inner_w, h = size }, allow_mirroring = false }
    for i, child in ipairs(children) do
        group[i] = child
    end
    return OverlapGroup:new(group)
end

-- Up to eight thumbnails, four a row.
function WallpaperSheet:buildGrid(inner_w)
    local tw, th = Theme.px(Theme.size.thumb_w), Theme.px(Theme.size.thumb_h)
    local label_h = Theme.px(Theme.size.thumb_label)
    local step_x = math.floor((inner_w - tw) / (COLUMNS - 1))
    local chosen = self.wall.store:wallpaper()
    local first = (self.page - 1) * PER_PAGE + 1
    local children = {}
    for i = first, math.min(#self.catalog, first + PER_PAGE - 1) do
        local entry = self.catalog[i]
        local slot = i - first
        local bb = entry.path and self.images:cover(entry.path, tw, th)
        local thumb = Thumb:new {
            width = tw,
            height = th,
            image = bb and Images.widget(bb, tw, th, false),
            selected = entry.id == chosen,
            check = self.check,
        }
        local cell = VerticalGroup:new {
            thumb,
            VerticalSpan:new { width = Theme.px(12) },
            CenterContainer:new {
                dimen = Geom:new { w = tw, h = label_h - Theme.px(12) },
                Widgets.text(entryName(entry), "label", { max_width = tw }),
            },
        }
        local tap = Widgets.tapArea(cell, "wallpaper " .. entry.id, function()
            self:choose(entry)
        end)
        local x = (slot % COLUMNS) * step_x
        local y = math.floor(slot / COLUMNS) * (th + label_h)
        children[#children + 1] = Widgets.at(tap, x, y)
    end
    local group = {
        dimen = Geom:new { w = inner_w, h = 2 * (th + label_h) },
        allow_mirroring = false,
    }
    for i, child in ipairs(children) do
        group[i] = child
    end
    return OverlapGroup:new(group)
end

-- Where the reader's own wallpapers go.
function WallpaperSheet:buildFooter(inner_w)
    local text = T(_("Your wallpapers: %1"), "koreader/settings/galeria/wallpapers/")
    return CenterContainer:new {
        dimen = Geom:new { w = inner_w, h = Theme.px(40) },
        Widgets.text(text, "note", { color = Theme.color.muted, max_width = inner_w }),
    }
end

function WallpaperSheet:rebuild()
    self[1]:free()
    self[1] = self:build()
    Refresh.sheet(self, self.region)
end

--- Hangs the gallery on a wallpaper; the sheet stays open, with its mark moved. The wall's own
--- refresh (galeria/wall_screen.lua setWallpaper) covers the sheet too.
---@param entry table (galeria/wallpapers.lua catalog)
function WallpaperSheet:choose(entry)
    self.wall:setWallpaper(entry.id)
    self:rebuild()
end

function WallpaperSheet:onTapOutside(_, ges)
    if ges.pos.y < self.region.y then
        return self:onClose()
    end
    return true
end

function WallpaperSheet:onClose()
    Refresh.closeSheet(self, self.region)
    return true
end

function WallpaperSheet:onCloseWidget()
    self.images:free()
end

return WallpaperSheet

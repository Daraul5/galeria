--[[--
Small pieces the screens are made of: a filled rectangle, text, a pill, a round button with an
icon, a card and a tap area, all in Galería's look (galeria/theme.lua).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local IconWidget = require("ui/widget/iconwidget")
local InputContainer = require("ui/widget/container/inputcontainer")
local TextWidget = require("ui/widget/textwidget")
local Widget = require("ui/widget/widget")
local Theme = require("galeria/theme")

local Widgets = {}

-- A plain rectangle of one color: the wall when there is no wallpaper.
local Fill = Widget:extend {
    width = 0,
    height = 0,
    color = nil,
}

function Fill:getSize()
    return Geom:new { w = self.width, h = self.height }
end

function Fill:paintTo(bb, x, y)
    bb:paintRect(x, y, self.width, self.height, self.color)
end

---@param w integer
---@param h integer
---@param color table Blitbuffer color
---@return table
function Widgets.fill(w, h, color)
    return Fill:new { width = w, height = h, color = color }
end

--- A line of text in a style of the theme, with no padding of its own
--- (koreader/frontend/ui/widget/textwidget.lua:34).
---@param text string
---@param style string
---@param opts table|nil `{ color, max_width }`
---@return table
function Widgets.text(text, style, opts)
    opts = opts or {}
    return TextWidget:new {
        text = text,
        face = Theme.face(style),
        fgcolor = opts.color or Theme.color.ink,
        max_width = opts.max_width,
        padding = 0,
    }
end

--- A rounded pill around `content`, which is centered in it: `height` tall, and as wide as the
--- content plus `pad` on each side.
---@param content table
---@param height integer
---@param pad integer
---@return table
function Widgets.pillAround(content, height, pad)
    local border = Theme.px(Theme.size.border)
    return FrameContainer:new {
        bordersize = border,
        color = Theme.color.ink,
        background = Theme.color.card,
        radius = math.floor(height / 2),
        padding = 0,
        padding_left = pad,
        padding_right = pad,
        CenterContainer:new {
            dimen = Geom:new { w = content:getSize().w, h = height - 2 * border },
            content,
        },
    }
end

--- A rounded pill holding a text: the title of the header, Edit, Restore.
---@param text string
---@param style string text style
---@param height integer|nil total height; the header's button size by default
---@return table
function Widgets.pill(text, style, height)
    height = height or Theme.px(Theme.size.button)
    return Widgets.pillAround(Widgets.text(text, style), height, Theme.px(Theme.size.pill_pad))
end

--- A round button with one of Galería's icons (assets/icons/<name>.svg), drawn by KOReader as
--- an ImageWidget (koreader/frontend/ui/widget/iconwidget.lua).
---@param icon string
---@return table
function Widgets.roundButton(icon)
    local size = Theme.px(Theme.size.button)
    local border = Theme.px(Theme.size.border)
    local icon_size = Theme.px(Theme.size.icon)
    return FrameContainer:new {
        bordersize = border,
        color = Theme.color.ink,
        background = Theme.color.card,
        radius = math.floor(size / 2),
        padding = 0,
        CenterContainer:new {
            dimen = Geom:new { w = size - 2 * border, h = size - 2 * border },
            IconWidget:new {
                file = Theme.assetPath("icons/" .. icon .. ".svg"),
                width = icon_size,
                height = icon_size,
            },
        },
    }
end

--- A white card of a fixed size with rounded corners. FrameContainer takes its size from its
--- content (koreader/frontend/ui/widget/container/framecontainer.lua:54-66), so the content is
--- placed in a container of the card's inner size.
---@param content table
---@param w integer
---@param h integer
---@param radius integer|nil
---@return table
function Widgets.card(content, w, h, radius)
    local border = Theme.px(Theme.size.border)
    local pad = Theme.px(Theme.size.card_pad)
    return FrameContainer:new {
        bordersize = border,
        color = Theme.color.ink,
        background = Theme.color.card,
        radius = radius or Theme.px(Theme.size.radius),
        padding = pad,
        CenterContainer:new {
            dimen = Geom:new { w = w - 2 * (border + pad), h = h - 2 * (border + pad) },
            content,
        },
    }
end

-- Something that runs `callback` when tapped. It learns where it is when painted
-- (koreader/frontend/ui/widget/container/inputcontainer.lua:66-82); `label` names it for the
-- smoke test (tools/smoke-patch.lua).
local TapArea = InputContainer:extend {
    callback = nil,
    label = nil,
}

function TapArea:init()
    local size = self[1]:getSize()
    self.dimen = Geom:new { x = 0, y = 0, w = size.w, h = size.h }
    self.ges_events.TapArea = {
        GestureRange:new {
            ges = "tap",
            range = function()
                return self.dimen
            end,
        },
    }
end

function TapArea:onTapArea()
    self.callback()
    return true
end

---@param widget table what is shown
---@param label string
---@param callback function
---@return table
function Widgets.tapArea(widget, label, callback)
    return TapArea:new { label = label, callback = callback, widget }
end

--- Places a widget in an OverlapGroup (koreader/frontend/ui/widget/overlapgroup.lua:58).
---@param widget table
---@param x integer
---@param y integer
---@return table the same widget
function Widgets.at(widget, x, y)
    widget.overlap_offset = { math.floor(x), math.floor(y) }
    return widget
end

return Widgets

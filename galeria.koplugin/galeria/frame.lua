--[[--
A framed picture hanging from a nail, painted with KOReader's blitbuffer: a hard shadow, the
wire, the nail, the frame with its bevel, the white mat with its cut, and the picture
(koreader/base/ffi/blitbuffer.lua:1704 paintRect, 1948 paintCircle, 2096 paintBorder).

Only flat greys: no gradients and no soft shadows, which e-ink shows badly. KOReader draws no
slanted lines, so the wire is a row of small squares. In night mode the frame is inverted with
the rest of the screen and the picture keeps its colors (galeria/images.lua).
--]]

local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")
local Images = require("galeria/images")
local Layout = require("galeria/layout")
local Theme = require("galeria/theme")

local FramedPicture = Widget:extend {
    width = 0, -- the box it hangs in, wire included
    height = 0,
    hanger = 0, -- room above the frame for the wire and the nail
    frame = nil, -- its geometry (galeria/layout.lua frame)
    image = nil, -- ImageWidget of the picture, or nil for an empty frame
}

-- A straight line `width` pixels thick, as a row of squares.
local function paintLine(bb, x0, y0, x1, y1, width, color)
    local dx, dy = x1 - x0, y1 - y0
    local steps = math.max(math.abs(dx), math.abs(dy), 1)
    local half = width / 2
    for i = 0, steps do
        local t = i / steps
        bb:paintRect(
            math.floor(x0 + dx * t - half),
            math.floor(y0 + dy * t - half),
            width,
            width,
            color
        )
    end
end

function FramedPicture:getSize()
    return Geom:new { w = self.width, h = self.height }
end

-- The wire from two points of the frame's top to the nail, and the nail over it.
function FramedPicture:paintHanger(bb, x, y, fx, fy)
    local f = self.frame
    local short = math.min(f.picture_w, f.picture_h)
    local nail_x = fx + math.floor(f.w / 2)
    local nail_y = y + math.max(Theme.px(8), math.floor(self.hanger * 0.12))
    local wire = math.max(2, math.floor(short * 0.012 + 0.5))
    local hook_y = fy + math.floor(f.border / 2)
    paintLine(bb, fx + f.w * 0.2, hook_y, nail_x, nail_y, wire, Theme.color.wire)
    paintLine(bb, fx + f.w * 0.8, hook_y, nail_x, nail_y, wire, Theme.color.wire)
    local radius = math.max(4, math.floor(short * 0.028 + 0.5))
    bb:paintCircle(nail_x, nail_y, radius, Theme.color.wire)
    bb:paintCircle(nail_x, nail_y, math.max(1, math.floor(radius / 3)), Theme.color.nail_shine)
end

function FramedPicture:paintTo(bb, x, y)
    self.dimen = Geom:new { x = x, y = y, w = self.width, h = self.height }
    local f = self.frame
    local fx = x + math.floor((self.width - f.w) / 2)
    local fy = y + self.hanger
    local shadow = math.max(2, math.floor(f.border * 0.6))
    bb:paintRect(fx + shadow, fy + shadow, f.w, f.h, Theme.color.shadow)
    if self.hanger > 0 then
        self:paintHanger(bb, x, y, fx, fy)
    end
    -- The frame, a thin lighter bevel on its inner edge, and the mat inside it.
    local b = f.border
    local bevel = math.max(1, math.floor(b * 0.18))
    bb:paintRect(fx, fy, f.w, f.h, Theme.color.frame)
    bb:paintRect(
        fx + b - bevel,
        fy + b - bevel,
        f.w - 2 * (b - bevel),
        f.h - 2 * (b - bevel),
        Theme.color.bevel
    )
    bb:paintRect(fx + b, fy + b, f.w - 2 * b, f.h - 2 * b, Theme.color.card)
    -- The cut of the mat, just around the picture.
    local px, py = fx + b + f.mat, fy + b + f.mat
    local cut = math.max(1, Theme.px(2))
    bb:paintBorder(
        px - cut,
        py - cut,
        f.picture_w + 2 * cut,
        f.picture_h + 2 * cut,
        cut,
        Theme.color.mat_cut
    )
    if self.image then
        self.image:paintTo(bb, px, py)
    end
end

local Frame = {}

--- A picture of the gallery in a frame as big as fits in `box_w` × `box_h`, wire included.
--- The widget fills the box, so that a tap anywhere in its slot of the wall opens it; with `tight`
--- it is only as big as the frame and its wire, for the enlarged view.
---@param images table the screen's cache (galeria/images.lua)
---@param path string|nil the picture, or nil for an empty frame
---@param box_w integer
---@param box_h integer
---@param hanger integer room for the wire, out of box_h
---@param tight boolean|nil
---@return table widget, table frame geometry (with `shape` for a picture that could be read)
function Frame.build(images, path, box_w, box_h, hanger, tight)
    local frame, bb
    if path then
        frame, bb = images:framed(path, box_w, box_h - hanger)
    else
        frame = Layout.frame(1, 1, box_w, box_h - hanger)
    end
    local widget = FramedPicture:new {
        width = tight and frame.w or box_w,
        height = tight and hanger + frame.h or box_h,
        hanger = hanger,
        frame = frame,
        image = bb and Images.widget(bb, frame.picture_w, frame.picture_h, true),
    }
    return widget, frame
end

return Frame

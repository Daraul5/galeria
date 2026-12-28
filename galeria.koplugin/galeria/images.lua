--[[--
Pictures decoded for the screen, and kept while a screen is open.

Each picture is decoded once at its full size to learn its shape, then scaled to the size its
frame gives it, which frees the full-size one (koreader/frontend/ui/renderimage.lua:28,302-327):
only one big picture is in memory at a time. The screen that asked for them
frees them all with `free()` when it closes. The ImageWidgets that show them never free them
(`image_disposable = false`, koreader/frontend/ui/widget/imagewidget.lua:62,127-131).
--]]

local ImageWidget = require("ui/widget/imagewidget")
local RenderImage = require("ui/renderimage")
local logger = require("logger")
local Layout = require("galeria/layout")
local Wallpapers = require("galeria/wallpapers")

local Images = {}
Images.__index = Images

--- A new, empty cache.
---@return table
function Images.new()
    return setmetatable({ _kept = {} }, Images)
end

-- Decodes a picture at its full size, or nil when it cannot be read.
local function decode(path)
    local bb = RenderImage:renderImageFile(path, false)
    if not bb then
        logger.warn("Galeria: cannot read picture", path)
    end
    return bb
end

--- A picture in a frame as big as fits in `box_w` × `box_h`: its frame (galeria/layout.lua) and
--- the picture scaled to its place in it. A picture that cannot be read gets a square frame
--- with nothing in it.
---@param path string
---@param box_w integer
---@param box_h integer
---@return table frame, table|nil blitbuffer
function Images:framed(path, box_w, box_h)
    local key = table.concat({ "framed", path, box_w, box_h }, "|")
    local kept = self._kept[key]
    if not kept then
        local bb = decode(path)
        local frame
        if bb then
            frame = Layout.frame(bb:getWidth(), bb:getHeight(), box_w, box_h)
            frame.shape = Layout.shape(bb:getWidth(), bb:getHeight())
            bb = RenderImage:scaleBlitBuffer(bb, frame.picture_w, frame.picture_h)
        else
            frame = Layout.frame(1, 1, box_w, box_h)
        end
        kept = { frame = frame, bb = bb }
        self._kept[key] = kept
    end
    return kept.frame, kept.bb
end

--- A picture scaled to cover `w` × `h` (a wallpaper, or its thumbnail), or nil when it cannot be
--- read. When its shape is not the box's, it is bigger than the box on one side.
---@param path string
---@param w integer
---@param h integer
---@return table|nil blitbuffer
function Images:cover(path, w, h)
    local key = table.concat({ "cover", path, w, h }, "|")
    if self._kept[key] == nil then
        local bb = decode(path)
        if bb then
            local scaled_w, scaled_h = Wallpapers.coverSize(bb:getWidth(), bb:getHeight(), w, h)
            bb = RenderImage:scaleBlitBuffer(bb, scaled_w, scaled_h)
        end
        self._kept[key] = { bb = bb }
    end
    return self._kept[key].bb
end

--- An ImageWidget showing a decoded picture at `w` × `h`; a bigger one shows its middle
--- (imagewidget.lua:330-366). A picture of the reader's keeps its own colors in night mode,
--- and a wallpaper is inverted with the rest of the screen (imagewidget.lua:591).
---@param bb table blitbuffer from framed() or cover()
---@param w integer
---@param h integer
---@param keep_colors boolean
---@return table
function Images.widget(bb, w, h, keep_colors)
    return ImageWidget:new {
        image = bb,
        image_disposable = false,
        width = w,
        height = h,
        scale_factor = 1,
        alpha = true,
        original_in_nightmode = keep_colors,
    }
end

--- Frees every picture of the cache.
function Images:free()
    for _, kept in pairs(self._kept) do
        if kept.bb then
            kept.bb:free()
        end
    end
    self._kept = {}
end

return Images

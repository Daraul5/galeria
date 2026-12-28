--[[--
The only place where Galería asks the e-ink screen to refresh.

Galería's screens are mostly large pictures, many of them dark album covers. A refresh without a
flash ("ui") leaves a ghost of a dark picture behind when it changes, so every change of the
pictures on screen is a "full" refresh: the flashing, high-fidelity one KOReader keeps for large
images (koreader/frontend/ui/uimanager.lua:478-480), as its own image viewer does when it opens
(ui/widget/imageviewer.lua:466-470). The user setting that avoids flashing UI refreshes does not
change these (uimanager.lua:1141-1151).

The wallpaper sheet, a white card over part of the screen, flashes only its own region when it
opens and closes ("flashui", uimanager.lua:500-501), and turns its pages with "ui".

Each refresh asks for dithering, as KOReader's image viewer does: devices that dither in hardware
then show the pictures' greys smoother (uimanager.lua:153). The others ignore it.
--]]

local UIManager = require("ui/uimanager")

local Refresh = {}

local DITHER = true

--- Shows a full-screen Galería widget (koreader/frontend/ui/uimanager.lua:156).
---@param widget table
function Refresh.open(widget)
    UIManager:show(widget, "full", nil, nil, nil, DITHER)
end

--- Closes a full-screen widget and fully refreshes what was under it (uimanager.lua:215).
---@param widget table
function Refresh.close(widget)
    UIManager:close(widget, "full", nil, DITHER)
end

--- Repaints a screen whose pictures changed: another page or picture, the description hidden or
--- shown, an edited text that resized the card, the screen cleared or turned
--- (uimanager.lua:581).
---@param widget table
function Refresh.pictures(widget)
    UIManager:setDirty(widget, "full", nil, DITHER)
end

--- Repaints every window, the ones under a sheet first (uimanager.lua:581,1220): after the
--- wallpaper changes behind an open sheet.
function Refresh.all()
    UIManager:setDirty("all", "full", nil, DITHER)
end

--- Shows a sheet over part of the screen, flashing only `region` (uimanager.lua:156).
---@param widget table
---@param region table Geom
function Refresh.openSheet(widget, region)
    UIManager:show(widget, "flashui", region, nil, nil, DITHER)
end

--- Repaints a sheet whose own content changed, such as its page of thumbnails.
---@param widget table
---@param region table Geom
function Refresh.sheet(widget, region)
    UIManager:setDirty(widget, "ui", region, DITHER)
end

--- Closes a sheet and repaints what it covered, flashing `region` only (uimanager.lua:215).
---@param widget table
---@param region table Geom
function Refresh.closeSheet(widget, region)
    UIManager:close(widget, "flashui", region, DITHER)
end

return Refresh

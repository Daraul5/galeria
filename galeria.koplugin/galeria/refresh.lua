--[[--
The only place where Galería asks the e-ink screen to refresh.

"ui" when a screen opens or its content changes; "full" when a screen goes away and every few
page turns, to clear the ghosting e-ink leaves behind.
--]]

local UIManager = require("ui/uimanager")

local Refresh = {}

-- A full refresh every this many page turns.
local FULL_EVERY = 6
local turns = 0

--- Shows a full-screen Galería widget (koreader/frontend/ui/uimanager.lua:156).
---@param widget table
function Refresh.open(widget)
    UIManager:show(widget, "ui")
end

--- Closes a full-screen widget and fully refreshes what was under it (uimanager.lua:215).
---@param widget table
function Refresh.close(widget)
    UIManager:close(widget, "full")
end

--- Repaints a screen whose page or picture changed: "ui", and "full" now and then
--- (uimanager.lua:581).
---@param widget table
function Refresh.turned(widget)
    turns = turns + 1
    UIManager:setDirty(widget, turns % FULL_EVERY == 0 and "full" or "ui")
end

--- Repaints a screen whose content changed in place, such as an edited text.
---@param widget table
function Refresh.changed(widget)
    UIManager:setDirty(widget, "ui")
end

--- Repaints a whole screen with a full refresh: after the screen turns.
---@param widget table
function Refresh.full(widget)
    UIManager:setDirty(widget, "full")
end

--- Shows a sheet over part of the screen, refreshing only `region` (uimanager.lua:156).
---@param widget table
---@param region table Geom
function Refresh.openSheet(widget, region)
    UIManager:show(widget, "ui", region)
end

--- Repaints every window, the ones under a sheet first (uimanager.lua:581,1220): after the
--- wallpaper changes behind an open sheet.
function Refresh.all()
    UIManager:setDirty("all", "ui")
end

--- Closes a sheet and repaints what it covered, on `region` only (uimanager.lua:215).
---@param widget table
---@param region table Geom
function Refresh.closeSheet(widget, region)
    UIManager:close(widget, "ui", region)
end

return Refresh

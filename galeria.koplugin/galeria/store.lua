--[[--
Galería's settings, in their own file: koreader/settings/galeria.lua. It keeps the chosen
wallpaper, whether the enlarged view shows the descriptions, and the texts edited on the device,
by picture file name:

    { wallpaper = "builtin:ladrillo", edits = { ["1994-verano.png"] = "Title\n…" } }

KOReader's LuaSettings writes it (koreader/frontend/luasettings.lua:21,89,102,108,134,270) and reads
its ".old" copy if the file is damaged.
--]]

local DataStorage = require("datastorage")
local LuaSettings = require("luasettings")
local Wallpapers = require("galeria/wallpapers")

local Store = {}
Store.__index = Store

--- Opens the settings file (koreader/frontend/datastorage.lua:60).
---@return table store
function Store.open()
    local store = setmetatable({}, Store)
    store._settings = LuaSettings:open(DataStorage:getSettingsDir() .. "/galeria.lua")
    return store
end

--- The id of the chosen wallpaper (galeria/wallpapers.lua).
---@return string
function Store:wallpaper()
    return self._settings:readSetting("wallpaper") or Wallpapers.DEFAULT
end

---@param id string
function Store:setWallpaper(id)
    self._settings:saveSetting("wallpaper", id)
end

--- The text edited on the device for a picture, or nil.
---@param name string the picture's file name
---@return string|nil
function Store:edit(name)
    local edits = self._settings:readSetting("edits")
    return edits and edits[name]
end

--- Keeps a picture's edited text, or forgets it with nil (restore).
---@param name string
---@param text string|nil
function Store:setEdit(name, text)
    local edits = self._settings:readSetting("edits") or {}
    edits[name] = text
    if next(edits) then
        self._settings:saveSetting("edits", edits)
    else
        self._settings:delSetting("edits")
    end
end

--- Whether the enlarged view shows the description card. Shown unless the reader hid it.
---@return boolean
function Store:showDescription()
    return self._settings:nilOrTrue("show_description")
end

---@param show boolean
function Store:setShowDescription(show)
    self._settings:saveSetting("show_description", show)
end

--- Writes the file.
function Store:flush()
    self._settings:flush()
end

return Store

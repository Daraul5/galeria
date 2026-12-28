--[[--
Galería's folders on the device, and reading them. Everything the reader adds lives in
koreader/settings/galeria/, never in the plugin's folder, which an update replaces:

- pictures/: the pictures to hang, and their .txt files;
- wallpapers/: the reader's own wallpapers.

Both are read again each time the gallery opens, so a picture copied there shows up without
restarting KOReader.
--]]

local DataStorage = require("datastorage")
local lfs = require("libs/libkoreader-lfs")
local logger = require("logger")
local util = require("util")
local Pictures = require("galeria/pictures")
local Theme = require("galeria/theme")
local Wallpapers = require("galeria/wallpapers")

local Files = {}

--- Galería's folder in KOReader's settings folder (koreader/frontend/datastorage.lua:60).
---@return string
function Files.root()
    return DataStorage:getSettingsDir() .. "/galeria"
end

---@return string
function Files.picturesFolder()
    return Files.root() .. "/pictures"
end

---@return string
function Files.wallpapersFolder()
    return Files.root() .. "/wallpapers"
end

--- Creates both folders if they are not there yet, so that they can be found over USB
--- (koreader/frontend/util.lua:855).
function Files.makeFolders()
    util.makePath(Files.picturesFolder())
    util.makePath(Files.wallpapersFolder())
end

--- The files of a folder: `{ name, size }` for each one, folders left out. A folder that cannot
--- be read holds nothing: `lfs.dir` raises an error for it, and KOReader's file browser reads it
--- the same way (koreader/frontend/ui/widget/filechooser.lua:114-116).
---@param folder string
---@return table[]
function Files.list(folder)
    local files = {}
    local ok, iter, dir_obj = pcall(lfs.dir, folder)
    if not ok then
        return files
    end
    for name in iter, dir_obj do
        local attr = lfs.attributes(folder .. "/" .. name)
        if attr and attr.mode == "file" then
            files[#files + 1] = { name = name, size = attr.size }
        end
    end
    return files
end

--- The file names of a folder.
---@param folder string
---@return string[]
function Files.names(folder)
    local names = {}
    for _, file in ipairs(Files.list(folder)) do
        names[#names + 1] = file.name
    end
    return names
end

--- The text of a picture's .txt file, or nil when it has none (or one too big to be a text).
---@param picture_name string
---@return string|nil
function Files.readText(picture_name)
    local path = Files.picturesFolder() .. "/" .. Pictures.textName(picture_name)
    local size = lfs.attributes(path, "size")
    if not size then
        return nil
    end
    if size > Pictures.MAX_TEXT_BYTES then
        logger.warn("Galeria: text file too big, not read:", path, size)
        return nil
    end
    local f = io.open(path, "rb")
    if not f then
        return nil
    end
    local text = f:read("*a")
    f:close()
    return text
end

--- Every wallpaper to choose from (galeria/wallpapers.lua catalog): Galería's own, in its
--- assets, and the reader's, from their folder and from next to Galería's own, read again each
--- time. Pictures too big to use are logged.
---@return table[]
function Files.wallpaperCatalog()
    local folder = Files.wallpapersFolder()
    local builtin = Theme.assetPath("wallpapers")
    local catalog, skipped =
        Wallpapers.catalog(builtin, folder, Files.list(folder), Files.list(builtin))
    for _, file in ipairs(skipped) do
        logger.warn("Galeria: wallpaper over 4 MB, left out:", file.name, file.size)
    end
    return catalog
end

return Files

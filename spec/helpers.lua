--[[--
Shared helpers for the specs: list and read the plugin's Lua files without KOReader.
--]]

local Helpers = {}

Helpers.PLUGIN_DIR = "galeria.koplugin"
Helpers.KOREADER_DIR = "koreader"

--- Lists every .lua file of the plugin, sorted.
---@return string[]
function Helpers.pluginFiles()
    local files = {}
    local pipe = assert(io.popen("find " .. Helpers.PLUGIN_DIR .. " -name '*.lua' | sort"))
    for path in pipe:lines() do
        files[#files + 1] = path
    end
    pipe:close()
    return files
end

---@param path string
---@return string
function Helpers.read(path)
    local f = assert(io.open(path, "rb"))
    local text = f:read("*a")
    f:close()
    return text
end

---@param path string
---@return boolean
function Helpers.exists(path)
    local f = io.open(path, "rb")
    if f then
        f:close()
        return true
    end
    return false
end

return Helpers

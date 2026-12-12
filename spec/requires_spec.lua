-- Galería modules live under "galeria/", and every KOReader
-- module Galería requires exists in the KOReader checkout the project is pinned to.
local Helpers = require("helpers")

-- Modules built into LuaJIT or compiled into KOReader, with no .lua file to find.
local BUILTIN = { ffi = true, bit = true, jit = true, ["libs/libkoreader-lfs"] = true }

-- Where a module's file is in the source tree. Third-party Lua libraries KOReader ships, such
-- as lua-ljsqlite3, are in base/thirdparty/ there.
local function koreaderHas(name)
    for _, root in ipairs { "frontend/", "base/", "base/thirdparty/", "" } do
        if Helpers.exists(Helpers.KOREADER_DIR .. "/" .. root .. name .. ".lua") then
            return true
        end
    end
    return false
end

describe("require()", function()
    local has_koreader = Helpers.exists(Helpers.KOREADER_DIR .. "/frontend/dispatcher.lua")

    it("only uses Galería modules that exist", function()
        for _, path in ipairs(Helpers.pluginFiles()) do
            for name in Helpers.read(path):gmatch('require%("(galeria/[^"]+)"%)') do
                assert(
                    Helpers.exists(Helpers.PLUGIN_DIR .. "/" .. name .. ".lua"),
                    path .. " requires a missing module: " .. name
                )
            end
        end
    end)

    it("only uses KOReader modules that exist in the pinned version", function()
        if not has_koreader then
            pending("run: git submodule update --init --depth 1 koreader")
            return
        end
        for _, path in ipairs(Helpers.pluginFiles()) do
            for name in Helpers.read(path):gmatch('require%("([^"]+)"%)') do
                if not name:find("^galeria/") and not BUILTIN[name] then
                    local msg = path .. " requires an unknown KOReader module: " .. name
                    assert(koreaderHas(name), msg)
                end
            end
        end
    end)
end)

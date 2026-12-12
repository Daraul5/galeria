-- Every string passed to _() or N_() has its Spanish translation, and nothing is left
-- over. Plurals are tables with the forms `one` and `other`.
local Helpers = require("helpers")

local function sourceStrings()
    local found, plurals = {}, {}
    for _, path in ipairs(Helpers.pluginFiles()) do
        if not path:find("/locale/", 1, true) then
            local text = Helpers.read(path)
            for msgid in text:gmatch('[^%w_]_%(%s*"(.-)"%s*%)') do
                found[msgid] = path
            end
            for msgid in text:gmatch("[^%w_]_%(%s*%[%[(.-)%]%]%s*%)") do
                found[msgid] = path
            end
            for msgid in text:gmatch('[^%w_]N_%(%s*"(.-)"%s*,') do
                found[msgid] = path
                plurals[msgid] = true
            end
        end
    end
    return found, plurals
end

describe("Spanish catalog", function()
    local catalog = dofile(Helpers.PLUGIN_DIR .. "/galeria/locale/es.lua")
    local strings, plurals = sourceStrings()

    it("translates every string used in the code", function()
        for msgid, path in pairs(strings) do
            assert(catalog[msgid], 'missing in es.lua: "' .. msgid .. '" (' .. path .. ")")
        end
    end)

    it("gives plurals both forms, and only plurals", function()
        for msgid, msgstr in pairs(catalog) do
            if plurals[msgid] then
                assert(
                    type(msgstr) == "table" and msgstr.one and msgstr.other,
                    'needs one/other: "' .. msgid .. '"'
                )
            else
                assert(type(msgstr) == "string", 'not a plural, needs a string: "' .. msgid .. '"')
            end
        end
    end)

    it("has no translations for strings the code no longer uses", function()
        for msgid in pairs(catalog) do
            assert(strings[msgid], 'unused in es.lua: "' .. msgid .. '"')
        end
    end)
end)

--[[--
Galería's translations: a gettext-like `_()` backed by the plugin's own Lua catalogs.

KOReader's gettext only loads its own catalog (koreader/frontend/gettext.lua:177), so a string is
looked up in galeria/locale/<lang>.lua first, then in KOReader's catalog, and falls back to the
English source string. Catalogs are plain tables: they need no tools on the device, and a spec
checks that every string of the code is translated.
--]]

local GetText = require("gettext")

local I18n = {}

-- Languages with a catalog in galeria/locale/. English is the source language.
local AVAILABLE = { es = true }

local catalog = {}
local catalog_lang = nil

--- The catalog for a KOReader language code such as "es", "es_MX" or "C".
---@param lang string
---@return table
local function catalogFor(lang)
    if AVAILABLE[lang] then
        return require("galeria/locale/" .. lang)
    end
    local base = lang:match("^(%a+)_")
    if base and AVAILABLE[base] then
        return require("galeria/locale/" .. base)
    end
    return {}
end

--- The catalog for the current language (koreader/frontend/gettext.lua:34,182).
---@return table
local function currentCatalog()
    local lang = GetText.current_lang or "C"
    if lang ~= catalog_lang then
        catalog = catalogFor(lang)
        catalog_lang = lang
    end
    return catalog
end

--- Translates a string.
---@param msgid string English source text
---@return string
function I18n.gettext(msgid)
    local msgstr = currentCatalog()[msgid]
    if type(msgstr) == "string" then
        return msgstr
    end
    return GetText(msgid)
end

return I18n

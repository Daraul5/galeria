--[[--
Galería's metadata for KOReader's plugin manager.

There is no `name` field: the plugin name comes from the folder (`galeria.koplugin`), and
KOReader ignores a `name` here with a warning (koreader/frontend/pluginloader.lua:249,259).

VERSION is the only place the version is written: KOReader copies every field here into the
plugin (pluginloader.lua:254-257), its plugin manager shows the description
(pluginloader.lua:104-114,467), and tools/release.sh reads it.
--]]

local T = require("ffi/util").template
local _ = require("galeria/i18n").gettext

local VERSION = "0.1.0"

return {
    fullname = _("Gallery"),
    description = _([[A quiet corner to look at your pictures, framed and hung on a wall.]])
        .. "\n\n"
        .. T(_("Version %1"), VERSION),
    version = VERSION,
}

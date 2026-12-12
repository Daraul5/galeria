--[[--
Galería: a quiet corner to look at pictures, framed and hung on a wall.

Entry point. Adds "Gallery" to the Tools menu and the "galeria_show" Dispatcher action, for a
gesture; both open the wall (galeria/wall_screen.lua). One menu entry with a callback can also be
opened from another plugin's shortcut to it.

@module koplugin.Galeria
--]]

local Dispatcher = require("dispatcher")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local Refresh = require("galeria/refresh")
local WallScreen = require("galeria/wall_screen")
local _ = require("galeria/i18n").gettext

local Galeria = WidgetContainer:extend {
    -- Overwritten by PluginLoader with the folder name (koreader/frontend/pluginloader.lua:249).
    name = "galeria",
    -- Load in the file browser too, not only with a document open (filemanager.lua:419).
    is_doc_only = false,
}

function Galeria:init()
    self:onDispatcherRegisterActions()
    self.ui.menu:registerToMainMenu(self)
end

--- The action a gesture can open the gallery with (koreader/frontend/dispatcher.lua:20-60).
function Galeria:onDispatcherRegisterActions()
    Dispatcher:registerAction("galeria_show", {
        category = "none",
        event = "GaleriaShow",
        title = _("Open gallery"),
        general = true,
    })
end

--- "Gallery" in the Tools menu (koreader/frontend/ui/elements/filemanager_menu_order.lua and
--- reader_menu_order.lua).
function Galeria:addToMainMenu(menu_items)
    menu_items.galeria = {
        text = _("Gallery"),
        sorting_hint = "tools",
        callback = function()
            self:onGaleriaShow()
        end,
    }
end

--- Opens the wall, unless it is already open (koreader/frontend/ui/uimanager.lua:803).
function Galeria:onGaleriaShow()
    if self._wall and UIManager:isWidgetShown(self._wall) then
        return true
    end
    self._wall = WallScreen:new { ui = self.ui }
    Refresh.open(self._wall)
    return true
end

return Galeria

-- Galería stands on its own: it never names another plugin it could lean on, home screens
-- included, so it keeps working whatever else is installed.
local Helpers = require("helpers")

local FORBIDDEN = { "hearth", "simpleui", "simple_ui", "bookshelf", "kindle%-cozy", "kindlecozy" }

describe("independence", function()
    it("never mentions other plugins", function()
        for _, path in ipairs(Helpers.pluginFiles()) do
            local text = Helpers.read(path):lower()
            for _, word in ipairs(FORBIDDEN) do
                assert(not text:find(word), path .. " mentions " .. word)
            end
        end
    end)
end)

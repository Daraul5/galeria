local Helpers = require("helpers")
local Wallpapers = require("galeria/wallpapers")

local function ids(catalog)
    local list = {}
    for _, entry in ipairs(catalog) do
        list[#list + 1] = entry.id
    end
    return list
end

describe("the wallpaper catalog", function()
    it("starts with no wallpaper, then Galería's own, then the reader's by name", function()
        local catalog = Wallpapers.catalog("/assets", "/mine", {
            { name = "zorro.jpg", size = 1000 },
            { name = "Abeto.png", size = 1000 },
            { name = "notes.txt", size = 10 },
            { name = "._Abeto.png", size = 10 },
        })
        assert.are.same({
            "none",
            "builtin:yeso",
            "builtin:ladrillo",
            "builtin:madera",
            "builtin:lino",
            "builtin:rayas",
            "builtin:damasco",
            "user:Abeto.png",
            "user:zorro.jpg",
        }, ids(catalog))
        assert.are.equal("/assets/ladrillo.png", catalog[3].path)
        assert.are.equal("/mine/Abeto.png", catalog[8].path)
        assert.are.equal("Abeto", catalog[8].name)
    end)

    it("takes other pictures next to Galería's own as the reader's", function()
        local catalog = Wallpapers.catalog("/assets", "/mine", {
            { name = "marmol.png", size = 1000 },
        }, {
            { name = "yeso.png", size = 7000 },
            { name = "ladrillo.png", size = 7000 },
            { name = "botanica.png", size = 500000 },
            { name = "marmol.png", size = 900 },
            { name = "._botanica.png", size = 10 },
            { name = "leeme.txt", size = 10 },
        })
        local list = ids(catalog)
        assert.are.same({ "user:botanica.png", "user:marmol.png" }, { list[8], list[9] })
        assert.are.equal(9, #list)
        assert.are.equal("/assets/botanica.png", catalog[8].path)
        -- The same name in the reader's folder wins.
        assert.are.equal("/mine/marmol.png", catalog[9].path)
    end)

    it("leaves out pictures too big to decode quickly", function()
        local catalog, skipped = Wallpapers.catalog("/a", "/m", {
            { name = "huge.jpg", size = Wallpapers.MAX_BYTES + 1 },
        })
        assert.are.equal(1 + #Wallpapers.BUILTIN, #catalog)
        assert.are.equal("huge.jpg", skipped[1].name)
    end)

    it("falls back on no wallpaper when the chosen one is gone", function()
        local catalog = Wallpapers.catalog("/a", "/m", {})
        assert.are.equal("builtin:rayas", Wallpapers.find(catalog, "builtin:rayas").id)
        assert.are.equal("none", Wallpapers.find(catalog, "user:deleted.png").id)
        assert.are.equal("none", Wallpapers.find(catalog, nil).id)
    end)

    it("has every built-in wallpaper drawn and converted", function()
        for _, key in ipairs(Wallpapers.BUILTIN) do
            assert(Helpers.exists("tools/wallpapers/" .. key .. ".svg"), key .. ".svg is missing")
            local png = Helpers.PLUGIN_DIR .. "/assets/wallpapers/" .. key .. ".png"
            assert(Helpers.exists(png), key .. ".png is missing: run make wallpapers")
        end
    end)
end)

describe("covering the screen", function()
    it("scales a picture up or down to cover the box, keeping its shape", function()
        assert.are.same({ 1072, 1448 }, { Wallpapers.coverSize(1072, 1448, 1072, 1448) })
        assert.are.same({ 1448, 1956 }, { Wallpapers.coverSize(1072, 1448, 1448, 1072) })
        local w, h = Wallpapers.coverSize(4000, 3000, 1072, 1448)
        assert.are.equal(1448, h)
        assert.is_true(w >= 1072)
    end)
end)

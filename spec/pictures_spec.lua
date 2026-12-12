local Pictures = require("galeria/pictures")

describe("the pictures of a folder", function()
    it("are PNG, JPG and WebP files, not hidden ones", function()
        assert.is_true(Pictures.isPicture("a.png"))
        assert.is_true(Pictures.isPicture("b.JPG"))
        assert.is_true(Pictures.isPicture("c.jpeg"))
        assert.is_true(Pictures.isPicture("d.webp"))
        assert.is_false(Pictures.isPicture("a.txt"))
        assert.is_false(Pictures.isPicture("._a.png"))
        assert.is_false(Pictures.isPicture(".hidden.png"))
        assert.is_false(Pictures.isPicture("no-extension"))
        assert.is_false(Pictures.isPicture("anim.gif"))
    end)

    it("hang by name, ignoring case, with their texts left out", function()
        local names = {
            "2008-dig-out-your-soul.png",
            "1994-verano.png",
            "1994-verano.txt",
            "._1995-morning-glory.png",
            "Faro.jpg",
            "1995-morning-glory.png",
            "acuarela.webp",
        }
        assert.are.same({
            "1994-verano.png",
            "1995-morning-glory.png",
            "2008-dig-out-your-soul.png",
            "acuarela.webp",
            "Faro.jpg",
        }, Pictures.list(names))
    end)

    it("find their text by the same name", function()
        assert.are.equal("1994-verano.txt", Pictures.textName("1994-verano.png"))
        assert.are.equal("a.b.txt", Pictures.textName("a.b.jpeg"))
    end)
end)

describe("a picture's text", function()
    it("has its title on the first line and the description after it", function()
        local title, description = Pictures.parse("Definitely Maybe\n\nFirst album.\nSecond line.")
        assert.are.equal("Definitely Maybe", title)
        assert.are.equal("First album.\nSecond line.", description)
    end)

    it("may be only a title", function()
        assert.are.same({ "Faro", "" }, { Pictures.parse("Faro\n") })
        assert.are.same({ "", "" }, { Pictures.parse("") })
    end)

    it("is read from Windows and from files with a byte order mark", function()
        local title, description = Pictures.parse("\239\187\191Title\r\nText\r\n")
        assert.are.equal("Title", title)
        assert.are.equal("Text", description)
    end)

    it("falls back on a title made from the file name", function()
        assert.are.equal("1994 verano", Pictures.titleFromName("1994-verano.png"))
        assert.are.equal("Faro del norte", Pictures.titleFromName("faro_del__norte.jpg"))
        local shown = Pictures.describe("faro.jpg", nil, nil)
        assert.are.same({
            title = "Faro",
            description = "",
            text = "",
            edited = false,
            has_file = false,
        }, shown)
    end)

    it("shows the edited text over the file's, until it is restored", function()
        local file = "Definitely Maybe\nFrom the file."
        local shown = Pictures.describe("a.png", file, "My title\nMine.")
        assert.are.equal("My title", shown.title)
        assert.are.equal("Mine.", shown.description)
        assert.is_true(shown.edited)
        assert.is_true(shown.has_file)
        shown = Pictures.describe("a.png", file, nil)
        assert.are.equal("Definitely Maybe", shown.title)
        assert.is_false(shown.edited)
    end)

    it("keeps an edit only when it differs from the file", function()
        local file = "Title\nText"
        assert.is_nil(Pictures.editToKeep("Title\nText\n", file))
        assert.is_nil(Pictures.editToKeep("  ", nil))
        assert.are.equal("Title\nNew text", Pictures.editToKeep("Title\nNew text", file))
        assert.are.equal("", Pictures.editToKeep("", file))
    end)
end)

local Layout = require("galeria/layout")

local AREA = { x = 40, y = 140, w = 992, h = 1188 }

local function inside(rect, area)
    return rect.x >= area.x
        and rect.y >= area.y
        and rect.x + rect.w <= area.x + area.w
        and rect.y + rect.h <= area.y + area.h
end

describe("pages", function()
    it("hold seven pictures each", function()
        assert.are.equal(1, Layout.pageCount(0))
        assert.are.equal(1, Layout.pageCount(7))
        assert.are.equal(2, Layout.pageCount(8))
        assert.are.equal(2, Layout.pageCount(14))
        assert.are.equal(3, Layout.pageCount(15))
    end)

    it("give each page its pictures", function()
        assert.are.same({ 1, 7 }, { Layout.pageRange(9, 1) })
        assert.are.same({ 8, 2 }, { Layout.pageRange(9, 2) })
        assert.are.same({ 1, 0 }, { Layout.pageRange(0, 1) })
    end)
end)

describe("slots", function()
    it("follow the 2-3-2 pattern of the mockup with seven pictures", function()
        assert.are.same({ 2, 3, 2 }, Layout.pattern(7))
        local slots = Layout.slots(7, AREA)
        assert.are.equal(7, #slots)
        -- The two of the top row sit between the three of the middle row.
        assert.are.equal(slots[1].y, slots[2].y)
        assert.is_true(slots[3].y > slots[1].y)
        assert.is_true(slots[1].x > slots[3].x and slots[1].x < slots[4].x)
        assert.is_true(slots[2].x > slots[4].x and slots[2].x < slots[5].x)
    end)

    it("stay on the wall, the same size, for one to seven pictures", function()
        for held = 1, 7 do
            local slots = Layout.slots(held, AREA)
            assert.are.equal(held, #slots)
            for _, slot in ipairs(slots) do
                assert.is_true(inside(slot, AREA), held .. " pictures: a slot is off the wall")
                assert.are.equal(math.floor(AREA.w / 3), slot.w)
                assert.are.equal(math.floor(AREA.h / 3), slot.h)
            end
        end
    end)

    it("center a lone picture", function()
        local slot = Layout.slots(1, AREA)[1]
        assert.is_true(math.abs(slot.x + slot.w / 2 - (AREA.x + AREA.w / 2)) <= 1)
        assert.is_true(math.abs(slot.y + slot.h / 2 - (AREA.y + AREA.h / 2)) <= 1)
    end)

    it("refuse an empty or overfull page", function()
        assert.has_error(function()
            Layout.pattern(0)
        end)
        assert.has_error(function()
            Layout.pattern(8)
        end)
    end)
end)

describe("frames", function()
    local cases = {
        { name = "square", w = 1000, h = 1000 },
        { name = "landscape", w = 1500, h = 1000 },
        { name = "portrait", w = 900, h = 1300 },
        { name = "panorama", w = 4000, h = 800 },
    }

    for _, case in ipairs(cases) do
        it("fit a " .. case.name .. " picture and keep its shape", function()
            for _, box in ipairs { { 300, 330 }, { 800, 730 }, { 120, 90 } } do
                local f = Layout.frame(case.w, case.h, box[1], box[2])
                assert.is_true(f.w <= box[1] and f.h <= box[2], "frame bigger than its box")
                assert.are.equal(f.picture_w + 2 * (f.border + f.mat), f.w)
                assert.are.equal(f.picture_h + 2 * (f.border + f.mat), f.h)
                local ratio, framed = case.w / case.h, f.picture_w / f.picture_h
                assert.is_true(math.abs(framed - ratio) / ratio < 0.03, "picture out of shape")
                -- It fills its box on one side at least: rounding the picture's height down
                -- costs up to `ratio` pixels of its width.
                local slack = 3 + math.ceil(ratio)
                assert.is_true(
                    box[1] - f.w <= slack or box[2] - f.h <= 3,
                    "frame smaller than it can be"
                )
            end
        end)
    end

    it("measure the border and the mat on the short side", function()
        local f = Layout.frame(1000, 1000, 600, 600)
        local short = math.min(f.picture_w, f.picture_h)
        assert.is_true(math.abs(f.border - Layout.BORDER * short) <= 1)
        assert.is_true(math.abs(f.mat - Layout.MAT * short) <= 1)
    end)

    it("tell squares, landscapes and portraits apart", function()
        assert.are.equal("square", Layout.shape(300, 296))
        assert.are.equal("square", Layout.shape(1000, 950))
        assert.are.equal("landscape", Layout.shape(1500, 1000))
        assert.are.equal("portrait", Layout.shape(900, 1300))
    end)
end)

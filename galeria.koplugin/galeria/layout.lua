--[[--
Where the pictures hang: pure geometry, with no KOReader module, so busted can test it.

A page holds up to seven pictures in staggered rows, 2-3-2, as on the approved mockup. A page
with fewer uses its own pattern (1; 2; 1-2; 2-2; 2-1-2; 3-3). Every slot is a third of the
wall's width and of its height, whatever the page holds, so pictures keep one size across pages.

A frame follows its picture's shape (square, landscape or portrait): a dark border, then a white
mat, both measured on the picture's short side, around the picture at its own proportions.
--]]

local Layout = {}

Layout.PER_PAGE = 7

-- Pictures per row, top to bottom, for each number of pictures on a page.
local PATTERNS = {
    { 1 },
    { 2 },
    { 1, 2 },
    { 2, 2 },
    { 2, 1, 2 },
    { 3, 3 },
    { 2, 3, 2 },
}

-- Share of the picture's short side taken by the frame's border and by the mat.
Layout.BORDER = 0.055
Layout.MAT = 0.10

-- A picture this close to square (width / height) gets a square frame's look.
local SQUARE_MIN, SQUARE_MAX = 0.9, 1.1

--- How many pages `count` pictures fill.
---@param count integer
---@return integer
function Layout.pageCount(count)
    return math.max(1, math.ceil(count / Layout.PER_PAGE))
end

--- The pictures of a page: the index of its first one and how many it holds.
---@param count integer pictures in the gallery
---@param page integer from 1
---@return integer first, integer held
function Layout.pageRange(count, page)
    local first = (page - 1) * Layout.PER_PAGE + 1
    return first, math.max(0, math.min(Layout.PER_PAGE, count - first + 1))
end

--- Pictures per row for `held` pictures on a page.
---@param held integer 1 to 7
---@return integer[]
function Layout.pattern(held)
    return assert(PATTERNS[held], "Galeria: a page holds 1 to 7 pictures")
end

--- The slot of each picture of a page, in reading order: rectangles `{ x, y, w, h }` inside the
--- wall's `area`, centered on it.
---@param held integer pictures on the page, 1 to 7
---@param area table `{ x, y, w, h }`
---@return table[]
function Layout.slots(held, area)
    local rows = Layout.pattern(held)
    local slot_w = math.floor(area.w / 3)
    local slot_h = math.floor(area.h / math.max(3, #rows))
    local top = area.y + math.floor((area.h - slot_h * #rows) / 2)
    local center = area.x + area.w / 2
    local slots = {}
    for r, in_row in ipairs(rows) do
        for c = 1, in_row do
            local cx = center + (c - (in_row + 1) / 2) * slot_w
            slots[#slots + 1] = {
                x = math.floor(cx - slot_w / 2),
                y = top + (r - 1) * slot_h,
                w = slot_w,
                h = slot_h,
            }
        end
    end
    return slots
end

--- The frame of a `pic_w` × `pic_h` picture, as big as fits in `box_w` × `box_h`.
---@param pic_w number the picture's own size, any unit
---@param pic_h number
---@param box_w integer room for the frame, in pixels
---@param box_h integer
---@return table `{ w, h, border, mat, picture_w, picture_h }`, in pixels
function Layout.frame(pic_w, pic_h, box_w, box_h)
    local ratio = pic_w / pic_h
    -- The frame adds 2 × (border + mat) × short side around the picture, on both axes.
    local k = 2 * (Layout.BORDER + Layout.MAT)
    local short_of_h = math.min(ratio, 1) -- the short side, as a share of the picture's height
    local height = math.min(box_w / (ratio + k * short_of_h), box_h / (1 + k * short_of_h))
    local short = height * short_of_h
    local border = math.max(1, math.floor(Layout.BORDER * short))
    local mat = math.floor(Layout.MAT * short)
    -- Border and mat are rounded down, so the picture takes back what that leaves.
    local edge = 2 * (border + mat)
    local picture_h = math.max(1, math.floor(math.min((box_w - edge) / ratio, box_h - edge)))
    local picture_w = math.max(1, math.min(box_w - edge, math.floor(picture_h * ratio + 0.5)))
    return {
        w = picture_w + 2 * (border + mat),
        h = picture_h + 2 * (border + mat),
        border = border,
        mat = mat,
        picture_w = picture_w,
        picture_h = picture_h,
    }
end

--- The shape of a picture: "square", "landscape" or "portrait".
---@param w number
---@param h number
---@return string
function Layout.shape(w, h)
    local ratio = w / h
    if ratio >= SQUARE_MIN and ratio <= SQUARE_MAX then
        return "square"
    end
    return ratio > SQUARE_MAX and "landscape" or "portrait"
end

return Layout

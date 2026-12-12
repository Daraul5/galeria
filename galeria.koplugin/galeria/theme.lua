--[[--
Galería's look: the only source of colors, sizes and fonts.

Sizes are written in pixels of the approved mockups, drawn for a Kindle Basic 2024 in portrait
(1072 px wide); `Theme.px()` turns them into pixels of the current screen. Colors are the 16
greys of e-ink (koreader/base/ffi/blitbuffer.lua:2709-2725), named by their use: KOReader's
night mode inverts all of them.
--]]

local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local Font = require("ui/font")
local FontList = require("fontlist")
local ffiUtil = require("ffi/util")
local logger = require("logger")

local Screen = Device.screen

-- Width of the screen the mockups were drawn for.
local DESIGN_WIDTH = 1072
-- Screen:scaleBySize() treats 600 px as its reference (koreader/base/ffi/framebuffer.lua:414).
local SCALE_REFERENCE = 600

local Theme = {}

Theme.color = {
    bg = Blitbuffer.COLOR_GRAY_E, -- the wall with no wallpaper
    card = Blitbuffer.COLOR_WHITE, -- cards, pills, buttons and the frames' mat
    ink = Blitbuffer.COLOR_GRAY_2, -- text, icons and borders
    muted = Blitbuffer.COLOR_GRAY_5, -- secondary text
    divider = Blitbuffer.COLOR_LIGHT_GRAY, -- line above the buttons of a card
    frame = Blitbuffer.COLOR_GRAY_2, -- the wooden frame
    bevel = Blitbuffer.COLOR_GRAY_6, -- the frame's inner edge
    mat_cut = Blitbuffer.COLOR_LIGHT_GRAY, -- the cut of the mat around the picture
    shadow = Blitbuffer.COLOR_GRAY, -- hard shadow of a frame on the wall
    wire = Blitbuffer.COLOR_GRAY_2, -- the hanging wire and the nail
    nail_shine = Blitbuffer.COLOR_GRAY_9, -- the nail's head
}

-- Sizes in design pixels. Use them through Theme.px().
Theme.size = {
    margin = 40, -- screen side margin
    header_top = 36, -- top of the header row
    button = 76, -- round buttons and pills of the header (touch target, about 6.5 mm)
    pill_pad = 30, -- side padding of a pill
    button_gap = 16, -- between header buttons
    icon = 34, -- icon inside a round button
    border = 3, -- card, pill and button border
    radius = 28, -- card corners
    top = 140, -- top band: the header
    bottom = 120, -- bottom band: the page dots
    dots_h = 60, -- the pill holding the page dots
    dots_bottom = 32, -- from the bottom of the screen to that pill
    dot = 20, -- page dot diameter
    dot_slot = 44, -- room of each dot (its touch target is the whole pill)
    dot_line = 3, -- border of an empty dot
    slot_pad_x = 28, -- free space on each side of a frame within its slot
    slot_pad_y = 24, -- below it
    slot_top = 6, -- above the nail
    hanger = 0.17, -- room above a frame for its wire and nail, as a share of the slot
    -- A swipe down that starts above this is not the gallery's: it goes to the screen under it,
    -- whose top menu opens with one (KOReader's takes the top 1/8, koreader/defaults.lua:59).
    menu_swipe_from = 240,
    zoom_top = 140, -- top of the enlarged frame
    zoom_hanger = 80, -- its wire
    zoom_gap = 30, -- between it and the card
    zoom_card_top = 1010, -- the highest the description card goes, measured on a 1448 px screen
    card_pad = 34, -- inner padding of a card
    card_gap = 16, -- between blocks of a card
    small_button_h = 64, -- Edit and Restore
    sheet_top = 560, -- top of the wallpaper sheet, measured on a 1448 px screen
    sheet_radius = 28, -- its top corners
    thumb_w = 180, -- a wallpaper thumbnail
    thumb_h = 243,
    thumb_line = 2, -- its border
    thumb_selected = 6, -- the border of the chosen one
    thumb_check = 36, -- the check mark on it
    thumb_label = 74, -- room for the name under a thumbnail
    empty_frame_w = 420, -- the empty frame of an empty gallery
    empty_frame_h = 520,
    empty_frame_top = 230, -- its top, measured on a 1448 px screen
    empty_card_margin = 70, -- side margin of the card under it
}

-- Text styles: the font file (Caveat comes with Galería, the others with KOReader) and its
-- size in design pixels.
local STYLES = {
    title = { caveat = true, size = 50 }, -- "Galería", "1 / 7" in the header
    sheet_title = { caveat = true, size = 56 }, -- title of the wallpaper sheet
    picture_title = { caveat = true, size = 64 }, -- title of a picture in the enlarged view
    empty_title = { caveat = true, size = 60 }, -- "Your gallery is empty"
    body = { file = "NotoSerif-Regular.ttf", size = 28 }, -- a description
    note = { file = "NotoSerif-Italic.ttf", size = 24 }, -- "Edited on the Kindle", hints
    button = { file = "NotoSans-Bold.ttf", size = 26 }, -- Edit, Restore
    label = { file = "NotoSans-Regular.ttf", size = 26 }, -- name under a thumbnail
    path = { file = "NotoSans-Bold.ttf", size = 26 }, -- a folder to copy pictures to
}

local CAVEAT_FILE = "Caveat-Regular.ttf"
-- Ships with KOReader, as the reader's default font (koreader/frontend/document/credocument.lua).
local CAVEAT_FALLBACK = "NotoSerif-Bold.ttf"

--- Turns design pixels into pixels of the current screen.
---@param design_px number
---@return integer
function Theme.px(design_px)
    return Screen:scaleBySize(design_px * SCALE_REFERENCE / DESIGN_WIDTH)
end

--- A design measure taken on a 1448 px tall screen, as a share of the current screen's height:
--- for places that depend on the screen's shape, such as the top of a card.
---@param design_px number
---@return integer
function Theme.fromTop(design_px)
    return math.floor(Screen:getHeight() * design_px / 1448)
end

--- Folder of the plugin, wherever it is installed.
---@return string
function Theme.pluginDir()
    local source = debug.getinfo(1, "S").source:gsub("^@", "")
    local dir = source:gsub("/galeria/theme%.lua$", "")
    return ffiUtil.realpath(dir) or dir
end

--- Absolute path of a file of the plugin's assets folder.
---@param relative string such as "icons/close.svg"
---@return string
function Theme.assetPath(relative)
    return Theme.pluginDir() .. "/assets/" .. relative
end

-- KOReader only opens fonts as FontList.fontdir .. "/" .. name, or by searching its own font
-- folders (koreader/frontend/ui/font.lua getFace, koreader/frontend/fontlist.lua:11). A name
-- that climbs from fontdir up to the root and back down reaches Caveat in our assets.
local caveat_name = nil
local function caveatName()
    if caveat_name == nil then
        local font = ffiUtil.realpath(Theme.assetPath("fonts/" .. CAVEAT_FILE))
        local fontdir = ffiUtil.realpath(FontList.fontdir)
        if font and fontdir then
            local _, depth = fontdir:gsub("/[^/]+", "")
            caveat_name = string.rep("../", depth) .. font:sub(2)
        else
            logger.warn("Galeria: cannot locate font", CAVEAT_FILE)
            caveat_name = false
        end
    end
    return caveat_name or CAVEAT_FALLBACK
end

--- KOReader font face of a text style. Font:getFace() scales the size again by itself
--- (koreader/frontend/ui/font.lua:276), so it gets the size at the 600 px reference.
---@param style string one of the keys of STYLES
---@return table face
function Theme.face(style)
    local spec = assert(STYLES[style], "Galeria: unknown text style")
    local size = spec.size * SCALE_REFERENCE / DESIGN_WIDTH
    local name = spec.caveat and caveatName() or spec.file
    return Font:getFace(name, size) or Font:getFace(CAVEAT_FALLBACK, size)
end

return Theme

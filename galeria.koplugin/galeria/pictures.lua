--[[--
The pictures of the gallery and their texts: pure logic, with no KOReader module, so busted can
test it.

A picture is a PNG, JPG or WebP file of the pictures folder; they hang in the order of their file
names, so "1994-…" and "1995-…" hang by year. Its text comes from a .txt file of the same name,
written on the computer: the first line is the title and the rest, the description. Text edited
on the device is kept apart (galeria/store.lua) and shown instead, until it is restored.
--]]

local Pictures = {}

local EXTENSIONS = { png = true, jpg = true, jpeg = true, webp = true }

-- Text files over this size are not a description: they are not read.
Pictures.MAX_TEXT_BYTES = 64 * 1024

local function trim(text)
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

--- Whether a file name is a picture to hang: a known extension, and not hidden (macOS leaves
--- "._name" files next to the ones it copies).
---@param name string
---@return boolean
function Pictures.isPicture(name)
    if name:sub(1, 1) == "." then
        return false
    end
    local ext = name:match("%.([^.]+)$")
    return ext ~= nil and EXTENSIONS[ext:lower()] == true
end

--- The file name without its extension.
---@param name string
---@return string
function Pictures.stem(name)
    return (name:gsub("%.[^.]+$", ""))
end

--- The name of a picture's text file.
---@param name string such as "1994-verano.png"
---@return string such as "1994-verano.txt"
function Pictures.textName(name)
    return Pictures.stem(name) .. ".txt"
end

--- The pictures among a folder's file names, in the order they hang: by name, ignoring case.
---@param names string[]
---@return string[]
function Pictures.list(names)
    local pictures = {}
    for _, name in ipairs(names) do
        if Pictures.isPicture(name) then
            pictures[#pictures + 1] = name
        end
    end
    table.sort(pictures, function(a, b)
        local la, lb = a:lower(), b:lower()
        if la == lb then
            return a < b
        end
        return la < lb
    end)
    return pictures
end

--- A text as it is kept: Unix line ends, no byte order mark, no blank space around it.
---@param text string
---@return string
function Pictures.normalize(text)
    text = text:gsub("^\239\187\191", ""):gsub("\r\n?", "\n")
    return trim(text)
end

--- Splits a text into its title (the first line) and its description (the rest).
---@param text string
---@return string title, string description; both may be empty
function Pictures.parse(text)
    text = Pictures.normalize(text)
    local title, rest = text:match("^([^\n]*)\n(.*)$")
    if not title then
        return text, ""
    end
    return trim(title), trim(rest)
end

--- A title made from a file name, for a picture with no text: "1994-verano.png" gives
--- "1994 verano", and a first letter in plain ASCII is capitalized.
---@param name string
---@return string
function Pictures.titleFromName(name)
    local title = trim(Pictures.stem(name):gsub("[-_]+", " "):gsub("%s+", " "))
    return (title:gsub("^%l", string.upper))
end

--- What the enlarged view shows of a picture.
---@param name string the picture's file name
---@param file_text string|nil the text of its .txt file, if there is one
---@param edited_text string|nil the text edited on the device, if any
---@return table `{ title, description, text, edited, has_file }`: `text` is the whole text, as
--- the edit dialog shows it
function Pictures.describe(name, file_text, edited_text)
    local text = edited_text or file_text or ""
    local title, description = Pictures.parse(text)
    if title == "" then
        title = Pictures.titleFromName(name)
    end
    return {
        title = title,
        description = description,
        text = Pictures.normalize(text),
        edited = edited_text ~= nil,
        has_file = file_text ~= nil,
    }
end

--- What to keep after the user edits a picture's text: nil when the edit gives back the file's
--- own text (or no text when there is no file), so the picture is not marked as edited.
---@param new_text string
---@param file_text string|nil
---@return string|nil
function Pictures.editToKeep(new_text, file_text)
    local kept = Pictures.normalize(new_text)
    if kept == Pictures.normalize(file_text or "") then
        return nil
    end
    return kept
end

return Pictures

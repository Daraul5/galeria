--[[--
The wallpapers there are, and which one is chosen: pure logic, with no KOReader module, so busted
can test it.

Galería brings six, drawn as SVG in tools/wallpapers/ and turned into PNG by `make wallpapers`.
The reader's own are the PNG and JPG files copied to koreader/settings/galeria/wallpapers/. Any
other picture found next to Galería's own, in its assets/wallpapers/ folder, is the reader's too:
that is the folder a reader finds first when looking for where the wallpapers go. The choice is
kept as an id: "none", "builtin:<name>" or "user:<file name>". A chosen picture of the reader's
that is no longer there means no wallpaper.
--]]

local Wallpapers = {}

Wallpapers.NONE = "none"
-- What a new gallery hangs on.
Wallpapers.DEFAULT = "builtin:yeso"
-- Galería's own, in the order the sheet shows them.
Wallpapers.BUILTIN = { "yeso", "ladrillo", "madera", "lino", "rayas", "damasco" }
-- Pictures over this size are left out: decoding them would take too long on an e-reader.
Wallpapers.MAX_BYTES = 4 * 1024 * 1024

local EXTENSIONS = { png = true, jpg = true, jpeg = true }

--- Whether a file name is a wallpaper: PNG or JPG, and not hidden ("._name" from macOS).
---@param name string
---@return boolean
function Wallpapers.isImage(name)
    if name:sub(1, 1) == "." then
        return false
    end
    local ext = name:match("%.([^.]+)$")
    return ext ~= nil and EXTENSIONS[ext:lower()] == true
end

--- Every choice, in the order the sheet shows them: no wallpaper, Galería's own, the reader's.
---@param builtin_dir string folder of Galería's PNG
---@param user_dir string the reader's folder
---@param user_files table[] its files: `{ name, size }`
---@param stray_files table[]|nil the files of `builtin_dir`; those that are not Galería's own
--- are the reader's too, after the ones of `user_dir` with the same name
---@return table[] entries `{ id, path, builtin, key, name }`; `key` names a built-in one, `name`
--- is a reader's file name without its extension
---@return table[] skipped the reader's files too big to use
function Wallpapers.catalog(builtin_dir, user_dir, user_files, stray_files)
    local catalog = { { id = Wallpapers.NONE } }
    local own = {}
    for _, key in ipairs(Wallpapers.BUILTIN) do
        own[key .. ".png"] = true
        catalog[#catalog + 1] = {
            id = "builtin:" .. key,
            path = builtin_dir .. "/" .. key .. ".png",
            builtin = true,
            key = key,
        }
    end
    -- The reader's pictures by file name, with the folder each one is in.
    local mine, folder_of, skipped = {}, {}, {}
    local function add(files, folder)
        for _, file in ipairs(files or {}) do
            if Wallpapers.isImage(file.name) and not folder_of[file.name] then
                if (file.size or 0) > Wallpapers.MAX_BYTES then
                    skipped[#skipped + 1] = file
                else
                    mine[#mine + 1] = file.name
                    folder_of[file.name] = folder
                end
            end
        end
    end
    add(user_files, user_dir)
    local strays = {}
    for _, file in ipairs(stray_files or {}) do
        if not own[file.name] then
            strays[#strays + 1] = file
        end
    end
    add(strays, builtin_dir)
    table.sort(mine, function(a, b)
        return a:lower() < b:lower()
    end)
    for _, file_name in ipairs(mine) do
        catalog[#catalog + 1] = {
            id = "user:" .. file_name,
            path = folder_of[file_name] .. "/" .. file_name,
            name = (file_name:gsub("%.[^.]+$", "")),
        }
    end
    return catalog, skipped
end

--- The entry of a chosen id, or "no wallpaper" when it is not in the catalog any more.
---@param catalog table[]
---@param id string|nil
---@return table entry
function Wallpapers.find(catalog, id)
    for _, entry in ipairs(catalog) do
        if entry.id == id then
            return entry
        end
    end
    return catalog[1]
end

--- The size to scale a `w` × `h` picture to so that it covers `box_w` × `box_h`, keeping its
--- proportions; what goes past the box is cut off evenly on both sides.
---@return integer scaled_w, integer scaled_h
function Wallpapers.coverSize(w, h, box_w, box_h)
    local scale = math.max(box_w / w, box_h / h)
    return math.max(box_w, math.ceil(w * scale)), math.max(box_h, math.ceil(h * scale))
end

return Wallpapers

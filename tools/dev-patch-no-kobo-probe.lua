--[[--
Development-only fix for desktop KOReader on CachyOS. tools/run.sh and tools/smoke.sh copy it
into their throwaway profiles as patches/1-galeria-dev-no-kobo-probe.lua. Never shipped.

CachyOS ships /usr/bin/hwdetect, which KOReader takes as proof of running on a Kobo
(koreader/frontend/device.lua:15) and then crashes. Early patches ("1") run before the
device probe (koreader/reader.lua:27,157), so this hides that one path from the probe.
--]]

local lfs = require("libs/libkoreader-lfs")

local HIDDEN = { ["/usr/bin/hwdetect"] = true }
local attributes = lfs.attributes

lfs.attributes = function(path, ...)
    if HIDDEN[path] then
        return nil
    end
    return attributes(path, ...)
end

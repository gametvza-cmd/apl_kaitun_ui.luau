-- language: Luau, file: loader.lua, target: Roblox Executor (Naree DIWA Zero-Cache Loader)
local HttpService = game:GetService("HttpService")
local ref = "main"
pcall(function()
    local meta = HttpService:JSONDecode(game:HttpGet("https://api.github.com/repos/gametvza-cmd/apl_kaitun_ui.luau/commits/main"))
    if type(meta) == "table" and type(meta.sha) == "string" and #meta.sha >= 7 then
        ref = meta.sha
    end
end)

local url = "https://raw.githubusercontent.com/gametvza-cmd/apl_kaitun_ui.luau/" .. ref .. "/Anime%20Pixel%20Legends.lua"
local ok, src = pcall(function()
    return game:HttpGet(url)
end)
if not ok or type(src) ~= "string" or #src == 0 then
    warn("[Naree DIWA] Failed to fetch script: " .. tostring(src))
    return
end
local fn, err = loadstring(src)
if not fn then
    warn("[Naree DIWA] Compile error: " .. tostring(err))
    return
end
return fn()

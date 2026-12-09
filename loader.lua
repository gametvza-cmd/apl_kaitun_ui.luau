-- language: Luau, file: loader.lua, target: Roblox Executor (Naree DIWA Loader)
local url = "https://raw.githubusercontent.com/gametvza-cmd/apl_kaitun_ui.luau/main/Anime%20Pixel%20Legends.lua?t=" .. tostring(os.time())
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

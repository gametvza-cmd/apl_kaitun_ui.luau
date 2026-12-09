-- language: Luau, file: naree_diwa.luau, target: Roblox Executor (Anime Pixel Legends)
repeat task.wait() until game:IsLoaded()

local DEFAULT_CONFIG = {
    -- 1. จัดทีม 2 Fighter, 1 Support, 1 Healer (Focus: flamemask, tempest, watergod, braid)
    AUTO_TEAM = true,

    -- 2. อัป XP ด้วยม้วนอัตโนมัติให้ทีมปัจจุบัน
    AUTO_SCROLL = true,

    -- 3. เลเวลถึงแล้ว Awaken ทันที
    AUTO_AWAKEN = true,

    -- 4. ได้ตัวซ้ำอัปเกรดดาว (Dupe) ทันที
    AUTO_DUPE = true,

    -- 5. สุ่มเพชรหา Mythic (เพชรห้ามต่ำกว่า 20,000 + เลือกจำนวน Mythic เป้าหมายได้)
    AUTO_ROLL_MYTHIC = true,
    MIN_GEMS_KEEP = 20000,
    TARGET_MYTHICS = 4,

    -- 6. ลง Story อัตโนมัติ <-> Infinite ตาม Recommended Power (หรือเลือกฟาร์มแต่ Infinite / ปิดเลือกเอง)
    FARM_MODE = "STORY_LOOP", -- "STORY_LOOP" | "INFINITE_ONLY" | "MANUAL"

    -- 7. โหมด Raid แยกต่างหาก (ไม่ทับกับข้อ 6)
    RAID_MODE = false,
    RAID_BOSS = "raid_gun",   -- raid_gun | rb_golem | rb_twin | rb_void | rb_skull | rb_flame | rb_frost | sb_gold
    RAID_DIFF = 1,            -- 1 = NORMAL, 2 = NIGHTMARE, 3 = ABYSS

    -- 8. ใส่ Gear ดีที่สุดให้ทีมเสมอ + อัปเกรด Gear ในทีม
    AUTO_GEAR = true,
    AUTO_GEAR_UPGRADE = true,
}

getgenv().NAREE_CONFIG = getgenv().NAREE_CONFIG or {}
local cfg = getgenv().NAREE_CONFIG
for k, v in pairs(DEFAULT_CONFIG) do
    if cfg[k] == nil then cfg[k] = v end
end

if getgenv()._NAREE_DIWA_STOP then
    pcall(getgenv()._NAREE_DIWA_STOP)
    task.wait(0.15)
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
repeat task.wait() until LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer:FindFirstChild("PlayerScripts")

local Shared = ReplicatedStorage:WaitForChild("Shared", 15)
local Client = ReplicatedStorage:WaitForChild("Client", 15)

local Net = require(Shared:WaitForChild("Net"))
local Defs = require(Shared:WaitForChild("Defs"))
local Meta = require(Shared:WaitForChild("Meta"))
local Equip = require(Shared:WaitForChild("Equip"))
local Pets = require(Shared:WaitForChild("Pets"))
local Story = require(Shared:WaitForChild("Story"))
local Raid = require(Shared:WaitForChild("Raid"))
local Ramen = require(Shared:WaitForChild("Ramen"))
local Balance = require(Shared:WaitForChild("Balance"))
local UI = require(Client:WaitForChild("UI"))
local StoryUI = require(Client:WaitForChild("StoryUI"))
local Assets = require(Client:WaitForChild("Assets"))
local UIKit = require(Client:WaitForChild("UIKit"))
local PetsUI = require(Client:WaitForChild("PetsUI"))

-- Save / Load Config per account
local SAVE_FILE = "naree_diwa_cfg_" .. tostring(LocalPlayer.UserId) .. ".json"
pcall(function()
    if isfile and readfile and isfile(SAVE_FILE) then
        local decoded = HttpService:JSONDecode(readfile(SAVE_FILE))
        if type(decoded) == "table" then
            for k, v in pairs(decoded) do
                if DEFAULT_CONFIG[k] ~= nil and type(v) == type(DEFAULT_CONFIG[k]) then
                    cfg[k] = v
                end
            end
        end
    end
end)

local function saveConfig()
    pcall(function()
        if writefile then
            local out = {}
            for k in pairs(DEFAULT_CONFIG) do out[k] = cfg[k] end
            writefile(SAVE_FILE, HttpService:JSONEncode(out))
        end
    end)
end

-- ============================================================================
-- Runtime State & Game Helpers
-- ============================================================================
local running = true
local connections = {}

local state = {
    startTime = os.clock(),
    runStartTime = os.clock(),
    startGems = nil,
    wins = 0,
    losses = 0,
    nowDoing = "starting Naree DIWA...",
    nowDoingAt = os.clock(),
    battleMode = "infinite", -- "infinite" | "story" | "raid" | "other"
    battleActive = false,
    currentStage = nil,
    currentDiff = 1,
    lastClearedStage = {},   -- [diff] = highest stage won this session
    blockedStage = nil,
    blockedDiff = nil,
    blockedPower = 0,
    lastStoryStartAt = 0,
    lastRollAt = 0,
    page = "main",           -- "main" | "items" | "settings"
    invTab = "ITEMS",        -- "ITEMS" | "CHARS" | "GEAR" | "PETS"
    minimized = false,
}

local function setDoing(msg)
    if state.nowDoing ~= msg then
        state.nowDoing = msg
        state.nowDoingAt = os.clock()
    end
end

local function getData()
    local ok, d = pcall(UI.Data)
    return (ok and type(d) == "table") and d or {}
end

local function invoke(remoteName, ...)
    local args = table.pack(...)
    local ok, res = pcall(function()
        return Net.Func(remoteName):InvokeServer(table.unpack(args, 1, args.n))
    end)
    if ok and type(res) == "table" then
        return res
    end
    return nil
end

local function fire(remoteName, ...)
    local args = table.pack(...)
    pcall(function()
        Net.Event(remoteName):FireServer(table.unpack(args, 1, args.n))
    end)
end

local function fmtShort(n)
    n = tonumber(n) or 0
    if n >= 1e9 then return string.format("%.2fB", n / 1e9)
    elseif n >= 1e6 then return string.format("%.2fM", n / 1e6)
    elseif n >= 1e4 then return string.format("%.1fK", n / 1e3)
    end
    return tostring(math.floor(n))
end

local function fmtClock(sec)
    sec = math.max(0, math.floor(sec))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end

-- Anti-AFK
table.insert(connections, LocalPlayer.Idled:Connect(function()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end))

local function setStoryAutoNext(enabled)
    pcall(function()
        if StoryUI and type(StoryUI.SetAuto) == "function" then
            local d = getData()
            local want = enabled and true or false
            if (d.storyAuto == true) ~= want or (enabled and d.storyAuto == "repeat") then
                StoryUI.SetAuto(want)
            end
        end
    end)
end

local findNextStoryTarget

-- Listen to Battle events for accurate mode, W/L, Auto-Next Story, and Defeat fallback
table.insert(connections, Net.Event("Battle").OnClientEvent:Connect(function(kind, payload)
    if type(payload) ~= "table" then return end
    if kind == "state" then
        if payload.raid then
            state.battleMode = "raid"
            state.battleActive = (payload.state ~= "end" and payload.state ~= "over" and payload.state ~= "lobby")
        elseif payload.story then
            state.battleMode = "story"
            state.battleActive = (payload.state ~= "end" and payload.state ~= "over")
            if tonumber(payload.stage) then
                state.currentStage = tonumber(payload.stage)
            elseif type(payload.story) == "table" and tonumber(payload.story.stage) then
                state.currentStage = tonumber(payload.story.stage)
            end
            if tonumber(payload.diff) then
                state.currentDiff = tonumber(payload.diff)
            elseif type(payload.story) == "table" and tonumber(payload.story.diff) then
                state.currentDiff = tonumber(payload.story.diff)
            end
        elseif payload.rush or payload.dg or payload.duel or payload.arena or payload.gboss or payload.erush then
            state.battleMode = "other"
            state.battleActive = true
        else
            state.battleMode = "infinite"
            state.battleActive = false
        end
    elseif kind == "storyend" then
        state.battleActive = false
        local stg = tonumber(payload.stage) or state.currentStage or 1
        local diff = (Story.DiffId and Story.DiffId(payload.diff)) or tonumber(payload.diff) or state.currentDiff or 1

        if payload.win then
            state.wins += 1
            state.lastClearedStage[diff] = math.max(state.lastClearedStage[diff] or 0, stg)
            if state.blockedStage == stg and state.blockedDiff == diff then
                state.blockedStage = nil
                state.blockedDiff = nil
                state.blockedPower = 0
            end

            -- Auto-Next immediately on win if still in STORY_LOOP and not in RAID_MODE
            if running and not cfg.PAUSED and not cfg.RAID_MODE and cfg.FARM_MODE == "STORY_LOOP" then
                task.spawn(function()
                    task.wait(0.6)
                    if not running or cfg.PAUSED or cfg.RAID_MODE or cfg.FARM_MODE ~= "STORY_LOOP" then return end
                    local d = getData()
                    local myPwr = Meta.TeamPower(d) or 0
                    local nextStg, nextDiff = findNextStoryTarget(d)

                    if nextStg and nextDiff then
                        local okRec, recPwr = pcall(Story.RecPower, nextStg, nextDiff)
                        recPwr = (okRec and tonumber(recPwr)) or 0
                        if myPwr >= recPwr then
                            setDoing(string.format("Story Auto-Next -> #%d (PWR %s >= REC %s)", nextStg, fmtShort(myPwr), fmtShort(recPwr)))
                            setStoryAutoNext(true)
                            state.lastStoryStartAt = os.clock()
                            local res = invoke("Story", "start", nextStg, nextDiff)
                            if res and res.ok then
                                state.battleMode = "story"
                                state.battleActive = true
                                state.currentStage = nextStg
                                state.currentDiff = nextDiff
                                return
                            end
                        else
                            -- Next stage RecPower is higher than current TeamPower -> return to Infinite (Rule 6)
                            setDoing(string.format("next Story #%d needs %s PWR (have %s) -> Infinite", nextStg, fmtShort(recPwr), fmtShort(myPwr)))
                            setStoryAutoNext(false)
                            invoke("Story", "leave")
                            pcall(UI.EnterInfinite)
                            state.battleMode = "infinite"
                            return
                        end
                    else
                        setStoryAutoNext(false)
                        invoke("Story", "leave")
                        pcall(UI.EnterInfinite)
                        state.battleMode = "infinite"
                    end
                end)
            end
        else
            -- Lost Story stage -> record blocked power & return to Infinite immediately (Rule 6)
            state.losses += 1
            local d = getData()
            state.blockedStage = stg
            state.blockedDiff = diff
            state.blockedPower = Meta.TeamPower(d) or 0

            if running and not cfg.PAUSED and not cfg.RAID_MODE and cfg.FARM_MODE ~= "MANUAL" then
                task.spawn(function()
                    setDoing(string.format("lost Story #%d at PWR %s -> farming Infinite", stg, fmtShort(state.blockedPower)))
                    setStoryAutoNext(false)
                    task.wait(0.4)
                    invoke("Story", "leave")
                    pcall(UI.EnterInfinite)
                    state.battleMode = "infinite"
                end)
            end
        end
    elseif kind == "cleared" then
        if not payload.story and not payload.rush then
            state.wins += 1
        end
    elseif kind == "defeat" then
        state.battleActive = false
        state.losses += 1
    end
end))

-- ============================================================================
-- Raid Boss & Difficulty Catalog
-- ============================================================================
local RAID_BOSS_LIST = {
    { id = "raid_gun", name = "Gun Devil" },
    { id = "rb_golem", name = "Siege Golem" },
    { id = "rb_twin",  name = "Twin Devils" },
    { id = "rb_void",  name = "Void" },
    { id = "rb_skull", name = "Skeleton Knight" },
    { id = "rb_flame", name = "Flame Devil" },
    { id = "rb_frost", name = "Frost Devil" },
    { id = "sb_gold",  name = "Golden Sky Emperor" },
}

local RAID_DIFF_NAMES = {
    [1] = "NORMAL",
    [2] = "NIGHTMARE",
    [3] = "ABYSS",
}

local function getRaidBossIndex(id)
    for i, b in ipairs(RAID_BOSS_LIST) do
        if b.id == id then return i end
    end
    return 1
end

local function getRaidBossName(id)
    local def = Raid.Bosses and Raid.Bosses[id]
    if def and def.name then return def.name end
    for _, b in ipairs(RAID_BOSS_LIST) do
        if b.id == id then return b.name end
    end
    return tostring(id)
end

-- ============================================================================
-- 1. Team Builder (2 Fighter, 1 Support, 1 Healer + Focus Priority + Higher Rarity)
-- ============================================================================
local FOCUS_FIGHTERS = { flamemask = 2, tempest = 1 } -- Masked Flame Swordswoman, Tempest Slime
local FOCUS_SUPPORT  = { watergod = 1 }               -- Water Goddess
local FOCUS_HEALER   = { braid = 1 }                  -- Braided Captain

local function effectiveRarity(id, def)
    if Defs.LiveDivines and Defs.LiveDivines[id] then return 6 end
    if Defs.IsSecret and Defs.IsSecret(id) then return 5 end
    return tonumber(def and def.rarity) or 1
end

local function unitRankScore(d, id, focusMap)
    local def = Defs.Chars[id]
    if not def then return -1 end
    local focusBonus = (focusMap and focusMap[id]) and (focusMap[id] * 1e9) or 0
    local rar = effectiveRarity(id, def)
    local evo = (d.evo and d.evo[id] == true) and 1 or 0
    local stars = tonumber(d.owned and d.owned[id]) or 0
    local lv = Defs.LevelOf(d, id) or 1
    return focusBonus + (rar * 1e6) + (evo * 1e5) + (stars * 1e3) + lv
end

local function pickBestForRole(d, roleClass, count, focusMap, used)
    local candidates = {}
    for id in pairs(d.owned or {}) do
        if not used[id] then
            local def = Defs.Chars[id]
            if def and def.class == roleClass then
                table.insert(candidates, { id = id, score = unitRankScore(d, id, focusMap) })
            end
        end
    end
    table.sort(candidates, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.id < b.id
    end)
    local picked = {}
    for i = 1, math.min(count, #candidates) do
        local id = candidates[i].id
        used[id] = true
        table.insert(picked, id)
    end
    return picked
end

local function stepAutoTeam()
    if not cfg.AUTO_TEAM then return end
    local d = getData()
    if type(d.owned) ~= "table" then return end

    local used = {}
    local desired = {}

    -- 2 Fighters
    for _, id in ipairs(pickBestForRole(d, "fighter", 2, FOCUS_FIGHTERS, used)) do
        table.insert(desired, id)
    end
    -- 1 Support
    for _, id in ipairs(pickBestForRole(d, "support", 1, FOCUS_SUPPORT, used)) do
        table.insert(desired, id)
    end
    -- 1 Healer
    for _, id in ipairs(pickBestForRole(d, "healer", 1, FOCUS_HEALER, used)) do
        table.insert(desired, id)
    end

    -- Fallback if account doesn't own enough units of a specific class yet
    if #desired < (Defs.TeamSize or 4) then
        local extras = {}
        for id in pairs(d.owned) do
            if not used[id] and Defs.Chars[id] then
                table.insert(extras, { id = id, score = unitRankScore(d, id, nil) })
            end
        end
        table.sort(extras, function(a, b) return a.score > b.score end)
        for _, item in ipairs(extras) do
            table.insert(desired, item.id)
            used[item.id] = true
            if #desired >= (Defs.TeamSize or 4) then break end
        end
    end

    if #desired == 0 then return end

    local cur = d.team or {}
    local same = (#cur == #desired)
    if same then
        local curSet = {}
        for _, id in ipairs(cur) do curSet[id] = true end
        for _, id in ipairs(desired) do
            if not curSet[id] then same = false break end
        end
        -- Keep slot order consistent too
        if same then
            for i = 1, #desired do
                if cur[i] ~= desired[i] then same = false break end
            end
        end
    end

    if not same then
        setDoing("updating team (2F/1S/1H): " .. table.concat(desired, ", "))
        fire("SetTeam", desired)
        task.wait(0.3)
    end
end

-- ============================================================================
-- 2. Auto XP Scrolls on Current Team
-- ============================================================================
local SCROLL_ORDER = {
    { id = "l", xp = 6000 },
    { id = "m", xp = 1500 },
    { id = "s", xp = 300 },
}

local function maxLevelOf(d, id)
    if d.evo and d.evo[id] == true then
        return Balance.AwakenedMaxLevel or 80
    end
    return Balance.MaxLevel or 60
end

local function stepAutoScrolls()
    if not cfg.AUTO_SCROLL then return end
    local d = getData()
    local team = d.team or {}
    local scrolls = d.scrolls or {}

    for _, fid in ipairs(team) do
        if d.owned and d.owned[fid] ~= nil then
            local lv = Defs.LevelOf(d, fid) or 1
            local cap = maxLevelOf(d, fid)
            if lv < cap then
                for _, sc in ipairs(SCROLL_ORDER) do
                    local have = tonumber(scrolls[sc.id]) or 0
                    if have > 0 then
                        -- Estimate XP needed for at least the next level, or use batch cleanly
                        local useQty = math.clamp(have, 1, 25)
                        setDoing(string.format("using scroll %s x%d on %s (LV %d/%d)", string.upper(sc.id), useQty, fid, lv, cap))
                        local res = invoke("Level", "scroll", fid, sc.id, useQty)
                        if res and res.ok then
                            d = getData()
                            scrolls = d.scrolls or {}
                            lv = Defs.LevelOf(d, fid) or lv
                        end
                        if lv >= cap then break end
                    end
                end
            end
        end
    end
end

-- ============================================================================
-- 3. Auto Awaken Immediately When Level / Requirements Reached
-- ============================================================================
local function stepAutoAwaken()
    if not cfg.AUTO_AWAKEN then return end
    local d = getData()
    if type(d.owned) ~= "table" then return end

    -- Prioritize active team first, then other owned units
    local order, seen = {}, {}
    for _, fid in ipairs(d.team or {}) do
        if d.owned[fid] ~= nil then
            table.insert(order, fid)
            seen[fid] = true
        end
    end
    for fid in pairs(d.owned) do
        if not seen[fid] then table.insert(order, fid) end
    end

    for _, fid in ipairs(order) do
        if not (d.evo and d.evo[fid] == true) then
            local ok, canAwk = pcall(Defs.CanAwaken, d, fid)
            if ok and canAwk == true then
                setDoing("awakening " .. tostring(Defs.Chars[fid] and Defs.Chars[fid].name or fid))
                local res = invoke("Evolve", fid)
                if res and res.ok then
                    task.wait(0.3)
                    d = getData()
                end
            end
        end
    end
end

-- ============================================================================
-- 4. Auto Duplicate Upgrade (Star / Grade Upgrade) Immediately
-- ============================================================================
local function stepAutoDupe()
    if not cfg.AUTO_DUPE then return end
    local d = getData()
    local dupes = d.dupes
    if type(dupes) ~= "table" or type(d.owned) ~= "table" then return end
    local maxGrade = Balance.MaxGrade or 5

    for fid, cnt in pairs(dupes) do
        local left = tonumber(cnt) or 0
        local curStars = tonumber(d.owned[fid]) or 0
        while running and cfg.AUTO_DUPE and left > 0 and curStars < maxGrade do
            setDoing(string.format("upgrading dupe: %s (+%d -> +%d)", fid, curStars, curStars + 1))
            local res = invoke("Level", "dupe", fid)
            if res and res.ok then
                curStars = tonumber(res.stars) or (curStars + 1)
                left = tonumber(res.left) or 0
                task.wait(0.15)
            else
                break
            end
        end
    end
end

-- ============================================================================
-- 5. Auto Roll Gems for Mythic (Gems never < 20,000 + Stop at Target Mythics)
-- ============================================================================
local function countOwnedMythics(d)
    local count = 0
    for id in pairs(d.owned or {}) do
        local def = Defs.Chars[id]
        if def and (tonumber(def.rarity) or 0) >= 4 then
            count += 1
        end
    end
    return count
end

local function stepAutoRollMythic()
    if not cfg.AUTO_ROLL_MYTHIC then return end
    local d = getData()
    local ownedMythics = countOwnedMythics(d)
    local target = tonumber(cfg.TARGET_MYTHICS) or 4
    if ownedMythics >= target then return end

    local gems = tonumber(d.gems) or 0
    local minKeep = math.max(20000, tonumber(cfg.MIN_GEMS_KEEP) or 20000)
    local cost10 = Defs.Roll10Cost or 1000
    local cost1 = Defs.RollCost or 100

    local batch, cost = nil, nil
    if gems - cost10 >= minKeep then
        batch, cost = 10, cost10
    elseif gems - cost1 >= minKeep then
        batch, cost = 1, cost1
    end

    if not batch then return end

    local waitGap = (Defs.SummonWait and Defs.SummonWait(batch)) or 1.1
    if os.clock() - state.lastRollAt < waitGap then return end

    setDoing(string.format("rolling x%d for Mythic (%d/%d)", batch, ownedMythics, target))
    state.lastRollAt = os.clock()
    local res = invoke("Roll", batch, nil, nil, nil, nil)
    if res and res.ok then
        task.wait(0.25)
    end
end

-- ============================================================================
-- 8. Auto Equip Best Gear on Team + Auto Upgrade Team Gear
-- ============================================================================
local function scoreGear(piece)
    if type(piece) ~= "table" then return -1 end
    local okP, pwr = pcall(Equip.Power, piece)
    local okQ, qual = pcall(Equip.Quality, piece)
    local r = tonumber(piece.r) or 1
    local l = tonumber(piece.l) or 0
    return (r * 1e6) + ((okP and tonumber(pwr) or 0) * 1e3) + ((okQ and tonumber(qual) or 0) * 10) + l
end

local function stepAutoGear()
    local d = getData()
    local team = d.team or {}
    local gearBag = d.gear
    if #team == 0 or type(gearBag) ~= "table" then return end

    if cfg.AUTO_GEAR then
        local allPieces = {}
        for gid, g in pairs(gearBag) do
            if type(g) == "table" and g.t then
                table.insert(allPieces, { id = gid, g = g, t = g.t, score = scoreGear(g) })
            end
        end
        table.sort(allPieces, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            return tostring(a.id) < tostring(b.id)
        end)

        local claimed = {}
        local slotsPerFighter = Meta.GearSlots or 2

        for _, fid in ipairs(team) do
            if d.owned and d.owned[fid] ~= nil then
                local usedTypes = {}
                local curWorn = (d.equip and d.equip[fid]) or {}

                for slot = 1, slotsPerFighter do
                    -- Find best unclaimed piece whose type isn't already used on this fighter
                    local best = nil
                    for _, cand in ipairs(allPieces) do
                        if not claimed[cand.id] and not usedTypes[cand.t] then
                            best = cand
                            break
                        end
                    end

                    if best then
                        claimed[best.id] = true
                        usedTypes[best.t] = true
                        local curId = curWorn[slot]
                        local curPiece = curId and gearBag[curId]
                        local curScore = curPiece and scoreGear(curPiece) or -1

                        -- Only swap if empty, different & strictly better, or duplicate type conflict
                        if curId ~= best.id and best.score > curScore then
                            setDoing(string.format("equipping best gear on %s (slot %d)", fid, slot))
                            local res = invoke("Gear", "equip", fid, slot, best.id)
                            if res and res.ok then
                                task.wait(0.15)
                                d = getData()
                                gearBag = d.gear or gearBag
                                curWorn = (d.equip and d.equip[fid]) or {}
                            end
                        end
                    end
                end
            end
        end
    end

    if cfg.AUTO_GEAR_UPGRADE then
        d = getData()
        gearBag = d.gear or {}
        local maxLv = Meta.GearMaxLevel or 5
        local minGemFloor = (cfg.AUTO_ROLL_MYTHIC and countOwnedMythics(d) < (tonumber(cfg.TARGET_MYTHICS) or 4))
            and math.max(20000, tonumber(cfg.MIN_GEMS_KEEP) or 20000)
            or 0

        for _, fid in ipairs(d.team or {}) do
            local worn = d.equip and d.equip[fid]
            if type(worn) == "table" then
                for slot = 1, (Meta.GearSlots or 2) do
                    local gid = worn[slot]
                    local piece = gid and gearBag[gid]
                    while running and cfg.AUTO_GEAR_UPGRADE and piece and (tonumber(piece.l) or 0) < maxLv do
                        local okC, cost = pcall(Meta.UpgradeCost, piece)
                        local gems = tonumber(d.gems) or 0
                        if not okC or not cost or (gems - cost) < minGemFloor then
                            break
                        end
                        setDoing(string.format("upgrading gear %s (+%d -> +%d)", tostring(piece.t), piece.l or 0, (piece.l or 0) + 1))
                        local res = invoke("Gear", "upgrade", gid)
                        if res and res.ok then
                            task.wait(0.15)
                            d = getData()
                            gearBag = d.gear or {}
                            piece = gearBag[gid]
                        else
                            break
                        end
                    end
                end
            end
        end
    end
end

-- ============================================================================
-- 6 & 7. Battle Mode Controller: Standalone Raid OR Story <-> Infinite Loop
-- ============================================================================
local DIFF_PROG_KEYS = {
    [1] = "story",
    [2] = "storyHard",
    [3] = "storyNight",
    [4] = "storyAbyss",
}

local function getStoryProgTable(d, diff)
    if Story.Prog then
        local ok, t = pcall(Story.Prog, d, diff)
        if ok and type(t) == "table" then return t end
    end
    local key = DIFF_PROG_KEYS[diff] or "story"
    return type(d[key]) == "table" and d[key] or {}
end

findNextStoryTarget = function(d)
    local maxStages = #(Story.Stages or {})
    if maxStages == 0 then maxStages = 65 end
    local maxDiffs = #(Story.Diffs or { 1 })
    if maxDiffs == 0 then maxDiffs = 4 end

    for diff = 1, maxDiffs do
        local okUnl, unlocked = pcall(Story.DiffUnlocked, d, diff)
        if diff == 1 or (okUnl and unlocked == true) then
            local prog = getStoryProgTable(d, diff)
            local sessionCleared = state.lastClearedStage[diff] or 0
            for stg = 1, maxStages do
                local stars = tonumber(prog[stg]) or tonumber(prog[tostring(stg)]) or 0
                if stars <= 0 and stg > sessionCleared then
                    return stg, diff
                end
            end
        end
    end
    return nil, nil
end

local function stepBattleModes()
    local d = getData()
    if #(d.team or {}) == 0 then return end

    -- 7. Standalone Raid Option: When RAID_MODE is ON, Point 6 (FARM_MODE) is 100% stopped!
    if cfg.RAID_MODE then
        setStoryAutoNext(false)
        if state.battleMode == "story" then
            invoke("Story", "leave")
            state.battleMode = "infinite"
            state.battleActive = false
            task.wait(0.3)
        end
        if state.battleMode == "raid" and state.battleActive then
            setDoing(string.format("in raid: %s (%s)", getRaidBossName(cfg.RAID_BOSS), RAID_DIFF_NAMES[cfg.RAID_DIFF] or "NORMAL"))
            return
        end

        local diff = math.clamp(tonumber(cfg.RAID_DIFF) or 1, 1, 3)
        local bossId = cfg.RAID_BOSS or "raid_gun"
        setDoing(string.format("starting raid: %s (%s)", getRaidBossName(bossId), RAID_DIFF_NAMES[diff]))
        local cr = invoke("Raid", "create", diff, bossId)
        if cr and cr.ok then
            task.wait(0.25)
            local st = invoke("Raid", "start")
            if st and st.ok then
                state.battleMode = "raid"
                state.battleActive = true
            end
        else
            local st = invoke("Raid", "start")
            if st and st.ok then
                state.battleMode = "raid"
                state.battleActive = true
            else
                invoke("Raid", "leave")
            end
        end
        return
    end

    -- If Raid mode was just turned OFF while sitting in Raid lobby, leave Raid cleanly
    if state.battleMode == "raid" and not state.battleActive then
        invoke("Raid", "leave")
        state.battleMode = "infinite"
        task.wait(0.3)
    end

    -- 6A. Manual Mode (หยุดระบบสลับโหมดข้อ 6 ให้ผู้เล่นเลือกฟาร์มเอง)
    if cfg.FARM_MODE == "MANUAL" then
        setStoryAutoNext(false)
        setDoing("manual farm mode (เลือกโหมดเล่นเอง)")
        return
    end

    -- 6B. Infinite Only Option
    if cfg.FARM_MODE == "INFINITE_ONLY" then
        setStoryAutoNext(false)
        if state.battleMode == "story" then
            setDoing("returning to Infinite Mode")
            invoke("Story", "leave")
            pcall(UI.EnterInfinite)
            state.battleMode = "infinite"
            state.battleActive = false
        else
            setDoing("farming Infinite Mode")
        end
        return
    end

    -- 6C. Story Auto-Next <-> Infinite Loop by Recommended Power
    if state.battleMode == "story" and state.battleActive then
        setStoryAutoNext(true)
        setDoing(string.format("fighting Story #%s (Auto-Next ON)", tostring(state.currentStage or "?")))
        return
    end

    -- Debounce right after starting a stage so we never restart the same stage mid-load
    if os.clock() - (state.lastStoryStartAt or 0) < 4 then
        return
    end

    local nextStage, diff = findNextStoryTarget(d)
    if not nextStage then
        setStoryAutoNext(false)
        if state.battleMode == "story" then
            invoke("Story", "leave")
            pcall(UI.EnterInfinite)
            state.battleMode = "infinite"
        end
        setDoing("all unlocked Story cleared -> farming Infinite")
        return
    end

    local myPower = Meta.TeamPower(d) or 0
    local okRec, recPower = pcall(Story.RecPower, nextStage, diff)
    recPower = (okRec and tonumber(recPower)) or 0

    local blockedByDefeat = (state.blockedStage == nextStage and state.blockedDiff == diff)
        and (myPower <= (state.blockedPower or 0))

    if myPower >= recPower and not blockedByDefeat then
        setDoing(string.format("entering Story #%d (PWR %s >= REC %s)", nextStage, fmtShort(myPower), fmtShort(recPower)))
        setStoryAutoNext(true)
        state.lastStoryStartAt = os.clock()
        local res = invoke("Story", "start", nextStage, diff)
        if res and res.ok then
            state.battleMode = "story"
            state.battleActive = true
            state.currentStage = nextStage
            state.currentDiff = diff
        else
            if state.battleMode == "story" then
                setStoryAutoNext(false)
                invoke("Story", "leave")
                pcall(UI.EnterInfinite)
                state.battleMode = "infinite"
            end
        end
    else
        setStoryAutoNext(false)
        if state.battleMode == "story" then
            setDoing(string.format("PWR %s < need -> back to Infinite", fmtShort(myPower)))
            invoke("Story", "leave")
            pcall(UI.EnterInfinite)
            state.battleMode = "infinite"
        else
            local needPwr = blockedByDefeat and math.max(recPower, (state.blockedPower or 0) + 1) or recPower
            setDoing(string.format("Infinite farm (PWR %s / need %s for Story #%d)", fmtShort(myPower), fmtShort(needPwr), nextStage))
        end
    end
end

-- ============================================================================
-- 9. NAREE DIWA Pixel UI (Matching Reference Layout & Real In-Game Sprites)
-- ============================================================================
local PIXEL_FONT = (typeof(UIKit.FONT) == "EnumItem" and UIKit.FONT) or Enum.Font.Arcade
local COL = {
    bg     = Color3.fromRGB(16, 17, 22),
    panel  = Color3.fromRGB(24, 25, 32),
    card   = Color3.fromRGB(18, 19, 25),
    header = Color3.fromRGB(54, 32, 20),
    border = Color3.fromRGB(62, 65, 80),
    gold   = Color3.fromRGB(255, 205, 65),
    cyan   = Color3.fromRGB(85, 225, 255),
    green  = Color3.fromRGB(85, 235, 110),
    orange = Color3.fromRGB(255, 155, 45),
    purple = Color3.fromRGB(175, 80, 255),
    pink   = Color3.fromRGB(255, 110, 195),
    red    = Color3.fromRGB(210, 60, 65),
    blue   = Color3.fromRGB(65, 110, 190),
    grey   = Color3.fromRGB(72, 74, 86),
    dim    = Color3.fromRGB(150, 155, 172),
    white  = Color3.fromRGB(244, 245, 250),
}

local CHAR_RARITY_COL = {
    [1] = Color3.fromRGB(95, 165, 255),  -- Rare
    [2] = Color3.fromRGB(180, 85, 255),  -- Epic
    [3] = Color3.fromRGB(245, 190, 55),  -- Legendary
    [4] = Color3.fromRGB(255, 85, 105),  -- Mythic
    [5] = Color3.fromRGB(85, 235, 255),  -- Secret
    [6] = Color3.fromRGB(255, 130, 225), -- Divine
}

local GEAR_RARITY_COL = {
    [1] = Color3.fromRGB(140, 145, 160), -- Common
    [2] = Color3.fromRGB(90, 200, 120),  -- Rare
    [3] = Color3.fromRGB(175, 85, 255),  -- Epic
    [4] = Color3.fromRGB(230, 175, 55),  -- Legendary
    [5] = Color3.fromRGB(245, 80, 95),   -- Mythic
    [6] = Color3.fromRGB(255, 145, 50),  -- Limited
    [7] = Color3.fromRGB(85, 235, 255),  -- Secret
    [8] = Color3.fromRGB(255, 130, 225), -- Divine
}

local PET_RARITY_COL = {
    [1] = Color3.fromRGB(85, 155, 235),  -- Rare
    [2] = Color3.fromRGB(175, 85, 255),  -- Epic
    [3] = Color3.fromRGB(245, 195, 55),  -- Legendary
    [4] = Color3.fromRGB(235, 70, 95),   -- Mythic
    [5] = Color3.fromRGB(85, 235, 255),  -- Secret
    [6] = Color3.fromRGB(255, 130, 225), -- Divine
}

-- Destroy any old stuck HamsterDiwaUI / NareeDiwaUI across PlayerGui, CoreGui, RobloxGui, and gethui()
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local function purgeOldGuis()
    local roots = { playerGui }
    pcall(function() table.insert(roots, game:GetService("CoreGui")) end)
    pcall(function()
        local rg = game:GetService("CoreGui"):FindFirstChild("RobloxGui")
        if rg then table.insert(roots, rg) end
    end)
    pcall(function()
        if gethui then
            local h = gethui()
            if h then table.insert(roots, h) end
        end
    end)
    for _, container in ipairs(roots) do
        pcall(function()
            for _, targetName in ipairs({ "HamsterDiwaUI", "NareeDiwaUI" }) do
                local found = container:FindFirstChild(targetName)
                while found do
                    found:Destroy()
                    found = container:FindFirstChild(targetName)
                end
            end
        end)
    end
end
purgeOldGuis()

local gui = Instance.new("ScreenGui")
gui.Name = "NareeDiwaUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 950
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function mk(cls, props, parent)
    local obj = Instance.new(cls)
    if obj:IsA("GuiObject") and props and props.ZIndex == nil then
        obj.ZIndex = parent and parent:IsA("GuiObject") and (parent.ZIndex + 1) or 20
    end
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then
            pcall(function() obj[k] = v end)
        end
    end
    if parent then obj.Parent = parent end
    return obj
end

local function addStroke(parent, color, thickness)
    return mk("UIStroke", {
        Color = color or COL.border,
        Thickness = thickness or 2,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function mkLabel(parent, text, size, color, xAlign)
    local baseZ = (parent and parent:IsA("GuiObject") and parent.ZIndex or 20) + 2
    local lbl = mk("TextLabel", {
        BackgroundTransparency = 1,
        Text = text or "",
        Font = PIXEL_FONT,
        TextSize = size or 13,
        TextColor3 = color or COL.white,
        TextXAlignment = xAlign or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = baseZ,
    }, parent)
    mk("UIStroke", { Color = Color3.fromRGB(8, 8, 12), Thickness = 1.5 }, lbl)
    return lbl
end

local function mkButton(parent, props)
    local baseZ = (parent and parent:IsA("GuiObject") and parent.ZIndex or 20) + 2
    props.Font = PIXEL_FONT
    props.AutoButtonColor = true
    if props.ZIndex == nil then props.ZIndex = baseZ end
    local b = mk("TextButton", props, parent)
    mk("UIStroke", { Color = Color3.fromRGB(8, 8, 12), Thickness = 1.2 }, b)
    return b
end

local function putGameIcon(parent, iconKey, sizePx, posUDim2, zIdx)
    local useZ = zIdx or ((parent and parent:IsA("GuiObject") and parent.ZIndex or 20) + 2)
    local ok, res = pcall(function()
        local id = Assets.Id(iconKey)
        if type(id) == "string" and #id > 0 then
            return mk("ImageLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(sizePx, sizePx),
                Position = posUDim2,
                Image = id,
                ScaleType = Enum.ScaleType.Fit,
                ResampleMode = Enum.ResamplerMode.Pixelated,
                ZIndex = useZ,
            }, parent)
        end
        return UIKit.icon(iconKey, parent, sizePx, posUDim2, useZ)
    end)
    return ok and res or nil
end

-- Main Draggable Window
local win = mk("Frame", {
    Name = "Window",
    Size = UDim2.fromOffset(472, 628),
    Position = UDim2.new(0.5, -236, 0.5, -314),
    BackgroundColor3 = COL.bg,
    BorderSizePixel = 0,
    Active = true,
}, gui)
addStroke(win, Color3.fromRGB(8, 8, 12), 3)

local innerBorder = mk("Frame", {
    Size = UDim2.new(1, -4, 1, -4),
    Position = UDim2.fromOffset(2, 2),
    BackgroundTransparency = 1,
}, win)
addStroke(innerBorder, COL.border, 1)

-- Drag logic via Header
local header = mk("Frame", {
    Name = "Header",
    Size = UDim2.new(1, -6, 0, 38),
    Position = UDim2.fromOffset(3, 3),
    BackgroundColor3 = COL.header,
    BorderSizePixel = 0,
    Active = true,
}, win)
addStroke(header, COL.border, 1)

do
    local UserInputService = game:GetService("UserInputService")
    local dragging, dragStart, startPos = false, nil, nil
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = win.Position
        end
    end)
    header.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    table.insert(connections, UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
end

-- Header Icon + "NAREE DIWA" + "APL FARM" + Minimize "-"
local hdrSpriteHolder = mk("Frame", {
    Size = UDim2.fromOffset(26, 26),
    Position = UDim2.fromOffset(8, 6),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
}, header)
pcall(function()
    PetsUI.Image(hdrSpriteHolder, "pet_fox", { Size = UDim2.fromScale(1, 1), ZIndex = hdrSpriteHolder.ZIndex + 2 })
end)

local titleLbl = mkLabel(header, "NAREE DIWA", 17, COL.gold, Enum.TextXAlignment.Left)
titleLbl.Size = UDim2.fromOffset(220, 38)
titleLbl.Position = UDim2.fromOffset(40, 0)

local subTitleLbl = mkLabel(header, "APL FARM", 13, COL.cyan, Enum.TextXAlignment.Right)
subTitleLbl.Size = UDim2.fromOffset(120, 38)
subTitleLbl.Position = UDim2.new(1, -162, 0, 0)

local minBtn = mkButton(header, {
    Size = UDim2.fromOffset(28, 26),
    Position = UDim2.new(1, -34, 0, 6),
    BackgroundColor3 = COL.panel,
    Text = "-",
    TextSize = 18,
    TextColor3 = COL.white,
    BorderSizePixel = 0,
})
addStroke(minBtn, COL.border, 1)

local body = mk("Frame", {
    Name = "Body",
    Size = UDim2.new(1, -20, 1, -52),
    Position = UDim2.fromOffset(10, 46),
    BackgroundTransparency = 1,
}, win)

minBtn.Activated:Connect(function()
    state.minimized = not state.minimized
    body.Visible = not state.minimized
    win.Size = state.minimized and UDim2.fromOffset(472, 44) or UDim2.fromOffset(472, 628)
    minBtn.Text = state.minimized and "+" or "-"
end)

-- ============================================================================
-- PAGE 1: MAIN DASHBOARD
-- ============================================================================
local mainPage = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, body)

local plrNameLbl = mkLabel(mainPage, LocalPlayer.Name, 15, COL.white, Enum.TextXAlignment.Left)
plrNameLbl.Size = UDim2.new(0.65, 0, 0, 20)
plrNameLbl.Position = UDim2.fromOffset(2, 0)

local plrLvLbl = mkLabel(mainPage, "LV 1", 15, COL.green, Enum.TextXAlignment.Right)
plrLvLbl.Size = UDim2.new(0.35, -2, 0, 20)
plrLvLbl.Position = UDim2.new(0.65, 0, 0, 0)

local xpBarBg = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 14),
    Position = UDim2.fromOffset(0, 23),
    BackgroundColor3 = Color3.fromRGB(14, 16, 14),
    BorderSizePixel = 0,
}, mainPage)
addStroke(xpBarBg, Color3.fromRGB(10, 10, 12), 2)

local xpSegs = {}
for i = 1, 18 do
    xpSegs[i] = mk("Frame", {
        Size = UDim2.new(1 / 18, -2, 1, -4),
        Position = UDim2.new((i - 1) / 18, 1, 0, 2),
        BackgroundColor3 = Color3.fromRGB(45, 58, 36),
        BorderSizePixel = 0,
    }, xpBarBg)
end

local xpValLbl = mkLabel(mainPage, "0 / 0 XP", 12, COL.green, Enum.TextXAlignment.Center)
xpValLbl.Size = UDim2.new(1, 0, 0, 16)
xpValLbl.Position = UDim2.fromOffset(0, 40)

-- 6 Resource Cards (GEMS, ORE, CREST, SCROLL, EGGS, RED GUN)
local resRow = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 86),
    Position = UDim2.fromOffset(0, 60),
    BackgroundTransparency = 1,
}, mainPage)

local RES_DEFS = {
    { key = "gems",   label = "GEMS",    icon = "i_gem",     color = COL.cyan },
    { key = "ore",    label = "ORE",     icon = "h_ore",     color = COL.orange },
    { key = "crest",  label = "CREST",   icon = "i_token",   color = COL.gold },
    { key = "scroll", label = "SCROLL",  icon = "xs_medium", color = COL.dim },
    { key = "eggs",   label = "EGGS",    icon = "i_pets",    color = COL.green },
    { key = "redgun", label = "RED GUN", icon = "eq_rd_maw", color = COL.red },
}
local resValueLabels = {}
for i, rd in ipairs(RES_DEFS) do
    local card = mk("Frame", {
        Size = UDim2.new(1 / 6, -4, 1, 0),
        Position = UDim2.new((i - 1) / 6, 2, 0, 0),
        BackgroundColor3 = COL.panel,
        BorderSizePixel = 0,
    }, resRow)
    addStroke(card, COL.border, 1)

    putGameIcon(card, rd.icon, 28, UDim2.new(0.5, -14, 0, 7), card.ZIndex + 2)

    local vLbl = mkLabel(card, "0", 13, COL.white, Enum.TextXAlignment.Center)
    vLbl.Size = UDim2.new(1, -4, 0, 18)
    vLbl.Position = UDim2.fromOffset(2, 43)

    local nLbl = mkLabel(card, rd.label, 10, rd.color, Enum.TextXAlignment.Center)
    nLbl.Size = UDim2.new(1, -4, 0, 14)
    nLbl.Position = UDim2.fromOffset(2, 65)

    resValueLabels[rd.key] = vLbl
end

-- Mode & 13 Chapter Progress Box
local modeBox = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 100),
    Position = UDim2.fromOffset(0, 154),
    BackgroundColor3 = COL.card,
    BorderSizePixel = 0,
}, mainPage)
addStroke(modeBox, COL.border, 1)

local modeTitleLbl = mkLabel(modeBox, "INFINITE MODE", 15, COL.cyan, Enum.TextXAlignment.Left)
modeTitleLbl.Size = UDim2.new(1, -16, 0, 22)
modeTitleLbl.Position = UDim2.fromOffset(8, 6)

local bestWaveLbl = mkLabel(modeBox, "BEST WAVE 1", 12, COL.white, Enum.TextXAlignment.Left)
bestWaveLbl.Size = UDim2.new(0.6, 0, 0, 18)
bestWaveLbl.Position = UDim2.fromOffset(8, 28)

local curWaveLbl = mkLabel(modeBox, "WAVE 1", 13, COL.cyan, Enum.TextXAlignment.Left)
curWaveLbl.Size = UDim2.new(0.55, 0, 0, 18)
curWaveLbl.Position = UDim2.fromOffset(8, 48)

local teamPwrLbl = mkLabel(modeBox, "PWR 0", 13, COL.orange, Enum.TextXAlignment.Right)
teamPwrLbl.Size = UDim2.new(0.45, -8, 0, 18)
teamPwrLbl.Position = UDim2.new(0.55, 0, 0, 48)

local chapRow = mk("Frame", {
    Size = UDim2.new(1, -16, 0, 18),
    Position = UDim2.fromOffset(8, 73),
    BackgroundTransparency = 1,
}, modeBox)

local chapBlocks = {}
for i = 1, 13 do
    local blk = mk("Frame", {
        Size = UDim2.new(1 / 13, -3, 1, 0),
        Position = UDim2.new((i - 1) / 13, 1, 0, 0),
        BackgroundColor3 = Color3.fromRGB(52, 54, 66),
        BorderSizePixel = 0,
    }, chapRow)
    local num = mkLabel(blk, tostring(i), 10, COL.white, Enum.TextXAlignment.Center)
    num.Size = UDim2.fromScale(1, 1)
    chapBlocks[i] = blk
end

-- TEAM Section (4 Fighters + 1 Pet)
local teamHdrLbl = mkLabel(mainPage, "TEAM", 13, COL.gold, Enum.TextXAlignment.Left)
teamHdrLbl.Size = UDim2.fromOffset(120, 18)
teamHdrLbl.Position = UDim2.fromOffset(2, 262)

local mythicStatusLbl = mkLabel(mainPage, "MYTHIC 0/4", 12, COL.pink, Enum.TextXAlignment.Right)
mythicStatusLbl.Size = UDim2.fromOffset(180, 18)
mythicStatusLbl.Position = UDim2.new(1, -182, 0, 262)

local teamRow = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 74),
    Position = UDim2.fromOffset(0, 283),
    BackgroundTransparency = 1,
}, mainPage)

local teamCards = {}
for i = 1, 5 do
    local c = mk("Frame", {
        Size = UDim2.new(0.2, -4, 1, 0),
        Position = UDim2.new((i - 1) * 0.2, 2, 0, 0),
        BackgroundColor3 = COL.panel,
        BorderSizePixel = 0,
    }, teamRow)
    addStroke(c, COL.border, 1)

    local topL = mkLabel(c, "-", 10, COL.white, Enum.TextXAlignment.Center)
    topL.Size = UDim2.new(1, -6, 0, 18)
    topL.Position = UDim2.fromOffset(3, 6)

    local midL = mkLabel(c, i == 5 and "PET" or "0/60", 13, i == 5 and COL.pink or COL.green, Enum.TextXAlignment.Center)
    midL.Size = UDim2.new(1, -6, 0, 20)
    midL.Position = UDim2.fromOffset(3, 27)

    local botL = mkLabel(c, "S0", 11, COL.green, Enum.TextXAlignment.Center)
    botL.Size = UDim2.new(1, -6, 0, 16)
    botL.Position = UDim2.fromOffset(3, 50)

    teamCards[i] = { name = topL, mid = midL, bot = botL }
end

-- NOW DOING Purple Box
local doingCard = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 74),
    Position = UDim2.fromOffset(0, 365),
    BackgroundColor3 = Color3.fromRGB(16, 4, 24),
    BorderSizePixel = 0,
}, mainPage)
addStroke(doingCard, Color3.fromRGB(120, 45, 220), 2)

local doingTitle = mkLabel(doingCard, "NOW DOING", 11, COL.pink, Enum.TextXAlignment.Left)
doingTitle.Size = UDim2.fromOffset(140, 16)
doingTitle.Position = UDim2.fromOffset(10, 6)

local doingValLbl = mkLabel(doingCard, "initializing...", 13, COL.white, Enum.TextXAlignment.Left)
doingValLbl.Size = UDim2.new(1, -20, 0, 22)
doingValLbl.Position = UDim2.fromOffset(10, 25)

local doingTimeLbl = mkLabel(doingCard, "for 0s", 11, COL.dim, Enum.TextXAlignment.Left)
doingTimeLbl.Size = UDim2.fromOffset(140, 16)
doingTimeLbl.Position = UDim2.fromOffset(10, 50)

-- Session Stats Footer
local statsCard = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 76),
    Position = UDim2.fromOffset(0, 447),
    BackgroundColor3 = COL.card,
    BorderSizePixel = 0,
}, mainPage)
addStroke(statsCard, COL.border, 1)

local timeValLbl = mkLabel(statsCard, "TIME 00:00:00", 12, COL.white, Enum.TextXAlignment.Left)
timeValLbl.Size = UDim2.new(0.55, 0, 0, 18)
timeValLbl.Position = UDim2.fromOffset(10, 7)

local gemDiffLbl = mkLabel(statsCard, "+0 GEM", 12, COL.cyan, Enum.TextXAlignment.Right)
gemDiffLbl.Size = UDim2.new(0.45, -10, 0, 18)
gemDiffLbl.Position = UDim2.new(0.55, 0, 0, 7)

local wlValLbl = mkLabel(statsCard, "W 0   L 0", 12, COL.green, Enum.TextXAlignment.Left)
wlValLbl.Size = UDim2.new(0.55, 0, 0, 18)
wlValLbl.Position = UDim2.fromOffset(10, 29)

local bestWShortLbl = mkLabel(statsCard, "BEST W1", 12, COL.orange, Enum.TextXAlignment.Right)
bestWShortLbl.Size = UDim2.new(0.45, -10, 0, 18)
bestWShortLbl.Position = UDim2.new(0.55, 0, 0, 29)

local gemRateLbl = mkLabel(statsCard, "0 gem/hr  -  run 00:00:00", 11, COL.dim, Enum.TextXAlignment.Left)
gemRateLbl.Size = UDim2.new(1, -20, 0, 16)
gemRateLbl.Position = UDim2.fromOffset(10, 52)

-- Bottom 3 Buttons: ตั้งค่า | ไอเท็ม | หยุดสคริปต์
local btnOpenSettings = mkButton(mainPage, {
    Size = UDim2.new(1 / 3, -4, 0, 40),
    Position = UDim2.new(0, 0, 1, -40),
    BackgroundColor3 = COL.grey,
    Text = "ตั้งค่า",
    TextSize = 15,
    TextColor3 = COL.white,
    BorderSizePixel = 0,
})
addStroke(btnOpenSettings, COL.border, 1)

local btnOpenItems = mkButton(mainPage, {
    Size = UDim2.new(1 / 3, -4, 0, 40),
    Position = UDim2.new(1 / 3, 2, 1, -40),
    BackgroundColor3 = COL.blue,
    Text = "ไอเท็ม",
    TextSize = 15,
    TextColor3 = COL.white,
    BorderSizePixel = 0,
})
addStroke(btnOpenItems, COL.border, 1)

local btnStopScript = mkButton(mainPage, {
    Size = UDim2.new(1 / 3, -4, 0, 40),
    Position = UDim2.new(2 / 3, 4, 1, -40),
    BackgroundColor3 = COL.red,
    Text = "หยุดสคริปต์",
    TextSize = 15,
    TextColor3 = COL.white,
    BorderSizePixel = 0,
})
addStroke(btnStopScript, COL.border, 1)

-- ============================================================================
-- PAGE 2: INVENTORY VIEWER (ITEMS / CHARS / GEAR / PETS)
-- ============================================================================
local itemsPage = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)

local invCountTitle = mkLabel(itemsPage, "ITEMS  (0)", 15, COL.gold, Enum.TextXAlignment.Left)
invCountTitle.Size = UDim2.fromOffset(260, 26)
invCountTitle.Position = UDim2.fromOffset(2, 0)

local btnBackFromItems = mkButton(itemsPage, {
    Size = UDim2.fromOffset(92, 26),
    Position = UDim2.new(1, -92, 0, 0),
    BackgroundColor3 = COL.red,
    Text = "กลับ",
    TextSize = 14,
    TextColor3 = COL.white,
    BorderSizePixel = 0,
})
addStroke(btnBackFromItems, COL.border, 1)

local invTabs = {}
for idx, tabName in ipairs({ "ITEMS", "CHARS", "GEAR", "PETS" }) do
    local b = mkButton(itemsPage, {
        Size = UDim2.new(0.25, -4, 0, 30),
        Position = UDim2.new((idx - 1) * 0.25, 2, 0, 32),
        BackgroundColor3 = tabName == "ITEMS" and Color3.fromRGB(150, 120, 36) or COL.grey,
        Text = tabName,
        TextSize = 13,
        TextColor3 = COL.white,
        BorderSizePixel = 0,
    })
    addStroke(b, COL.border, 1)
    invTabs[tabName] = b
end

local searchInput = mk("TextBox", {
    Size = UDim2.new(1, -4, 0, 28),
    Position = UDim2.fromOffset(2, 68),
    BackgroundColor3 = COL.card,
    PlaceholderText = "ค้นหาไอเท็ม / ตัวละคร / gear / pet ...",
    PlaceholderColor3 = COL.dim,
    Text = "",
    Font = PIXEL_FONT,
    TextSize = 12,
    TextColor3 = COL.white,
    TextXAlignment = Enum.TextXAlignment.Left,
    ClearTextOnFocus = false,
    BorderSizePixel = 0,
}, itemsPage)
addStroke(searchInput, COL.border, 1)
mk("UIPadding", { PaddingLeft = UDim.new(0, 10) }, searchInput)

local invGridScroll = mk("ScrollingFrame", {
    Size = UDim2.new(1, -4, 1, -104),
    Position = UDim2.fromOffset(2, 102),
    BackgroundColor3 = Color3.fromRGB(10, 11, 15),
    BorderSizePixel = 0,
    ScrollBarThickness = 5,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
}, itemsPage)
addStroke(invGridScroll, COL.border, 1)

mk("UIGridLayout", {
    CellSize = UDim2.fromOffset(82, 108),
    CellPadding = UDim2.fromOffset(6, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, invGridScroll)
mk("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, invGridScroll)

local function populateInventoryGrid()
    for _, ch in ipairs(invGridScroll:GetChildren()) do
        if ch:IsA("Frame") then ch:Destroy() end
    end

    local d = getData()
    local q = string.lower(searchInput.Text or "")
    local list = {}

    if state.invTab == "ITEMS" then
        table.insert(list, { kind = "icon", icon = "i_gem",   name = "GEMS",        sub = "", qty = fmtShort(d.gems or 0), col = COL.cyan, order = 1 })
        table.insert(list, { kind = "icon", icon = "h_ore",   name = "ORE",         sub = "", qty = fmtShort(d.ore or 0), col = COL.orange, order = 2 })
        table.insert(list, { kind = "icon", icon = "i_token", name = "CREST TOKEN", sub = "", qty = tostring(d.crestTokens or 0), col = COL.gold, order = 3 })

        local sc = d.scrolls or {}
        table.insert(list, { kind = "icon", icon = "xs_small",  name = "SCROLL S", sub = "SMALL XP",  qty = tostring(sc.s or 0), col = COL.dim, order = 4 })
        table.insert(list, { kind = "icon", icon = "xs_medium", name = "SCROLL M", sub = "MEDIUM XP", qty = tostring(sc.m or 0), col = COL.dim, order = 5 })
        table.insert(list, { kind = "icon", icon = "xs_large",  name = "SCROLL L", sub = "LARGE XP",  qty = tostring(sc.l or 0), col = COL.gold, order = 6 })

        if (tonumber(d.elemKeys) or 0) > 0 then
            table.insert(list, { kind = "icon", icon = "i_ekey", name = "ELEM KEY", sub = "", qty = tostring(d.elemKeys), col = COL.purple, order = 7 })
        end

        -- Map Fragments
        local maps = {}
        for _, mKey in ipairs(Equip.MapOrder or {}) do
            table.insert(maps, mKey)
        end
        table.sort(maps)
        for idx, mKey in ipairs(maps) do
            local fCnt = (d.frags and tonumber(d.frags[mKey])) or 0
            if fCnt > 0 then
                table.insert(list, {
                    kind = "map",
                    icon = "map_" .. mKey,
                    name = string.upper(mKey),
                    sub = "MAP FRAGMENT",
                    qty = tostring(fCnt),
                    col = COL.dim,
                    order = 10 + idx,
                })
            end
        end

        -- Ramen Ingredients
        local ingKeys = {}
        for k, v in pairs(d.ingr or {}) do
            if (tonumber(v) or 0) > 0 then table.insert(ingKeys, k) end
        end
        table.sort(ingKeys)
        for idx, k in ipairs(ingKeys) do
            table.insert(list, {
                kind = "icon",
                icon = "ing_" .. k,
                name = string.upper(k),
                sub = "",
                qty = tostring(d.ingr[k]),
                col = COL.gold,
                order = 100 + idx,
            })
        end

    elseif state.invTab == "CHARS" then
        local teamSet = {}
        for _, tid in ipairs(d.team or {}) do teamSet[tid] = true end

        for cid, stars in pairs(d.owned or {}) do
            local def = Defs.Chars[cid]
            if def then
                local rar = effectiveRarity(cid, def)
                local evo = (d.evo and d.evo[cid] == true)
                local lv = Defs.LevelOf(d, cid) or 1
                local prefix = teamSet[cid] and "* " or ""
                table.insert(list, {
                    kind = "char",
                    charId = cid,
                    evo = evo,
                    name = prefix .. string.upper(def.name or cid),
                    sub = string.format("LV%d  S%d%s", lv, tonumber(stars) or 0, evo and " EVO" or ""),
                    qty = "",
                    col = CHAR_RARITY_COL[rar] or COL.white,
                    order = -(rar * 10000 + (teamSet[cid] and 5000 or 0) + lv * 10 + (tonumber(stars) or 0)),
                })
            end
        end
        table.sort(list, function(a, b)
            if a.order ~= b.order then return a.order < b.order end
            return a.name < b.name
        end)

    elseif state.invTab == "GEAR" then
        -- Group identical (t, r, l) gear pieces for clean xCount display
        local grouped = {}
        for _, g in pairs(d.gear or {}) do
            if type(g) == "table" and g.t then
                local gkey = string.format("%s_%d_%d", tostring(g.t), tonumber(g.r) or 1, tonumber(g.l) or 0)
                if not grouped[gkey] then
                    local gdef = Equip.Def and Equip.Def(g.t)
                    local rar = tonumber(g.r) or 1
                    local lv = tonumber(g.l) or 0
                    grouped[gkey] = {
                        kind = "icon",
                        icon = g.t,
                        name = string.upper((gdef and gdef.name) or Meta.GearName(g) or g.t),
                        sub = lv > 0 and ("+" .. tostring(lv)) or "",
                        count = 0,
                        col = GEAR_RARITY_COL[rar] or COL.border,
                        order = -(rar * 1000 + lv * 10),
                    }
                end
                grouped[gkey].count += 1
            end
        end
        for _, item in pairs(grouped) do
            item.qty = tostring(item.count)
            table.insert(list, item)
        end
        table.sort(list, function(a, b)
            if a.order ~= b.order then return a.order < b.order end
            return a.name < b.name
        end)

    elseif state.invTab == "PETS" then
        local grouped = {}
        for pid, p in pairs(d.petBag or {}) do
            if type(p) == "table" and p.k then
                local st = tonumber(p.st) or 0
                local isEq = (pid == d.petId)
                local pkey = string.format("%s_%d_%s", p.k, st, isEq and "1" or "0")
                if not grouped[pkey] then
                    local pdef = Pets.Defs and Pets.Defs[p.k]
                    local rar = (pdef and tonumber(pdef.rarity)) or 1
                    grouped[pkey] = {
                        kind = "pet",
                        petKey = p.k,
                        name = (isEq and "* " or "") .. string.upper((pdef and pdef.name) or p.k),
                        sub = "S" .. tostring(st),
                        count = 0,
                        col = PET_RARITY_COL[rar] or COL.border,
                        order = -(rar * 1000 + (isEq and 500 or 0) + st * 10),
                    }
                end
                grouped[pkey].count += 1
            end
        end
        for _, item in pairs(grouped) do
            item.qty = tostring(item.count)
            table.insert(list, item)
        end
        table.sort(list, function(a, b)
            if a.order ~= b.order then return a.order < b.order end
            return a.name < b.name
        end)
    end

    local shown = 0
    for idx, item in ipairs(list) do
        if q == "" or string.find(string.lower(item.name), q, 1, true) or string.find(string.lower(item.sub), q, 1, true) then
            shown += 1
            local cell = mk("Frame", {
                BackgroundColor3 = COL.card,
                BorderSizePixel = 0,
                LayoutOrder = idx,
            }, invGridScroll)
            addStroke(cell, item.col, 1.8)

            local artBox = mk("Frame", {
                Size = UDim2.new(1, -8, 0, 52),
                Position = UDim2.fromOffset(4, 4),
                BackgroundColor3 = Color3.fromRGB(34, 34, 42),
                BorderSizePixel = 0,
                ClipsDescendants = true,
            }, cell)

            if item.kind == "char" then
                pcall(UIKit.Sprite, artBox, item.charId, item.evo, {
                    Size = UDim2.fromOffset(48, 48),
                    Position = UDim2.new(0.5, -24, 0, 2),
                    ZIndex = artBox.ZIndex + 2,
                })
            elseif item.kind == "pet" then
                pcall(PetsUI.Image, artBox, item.petKey, {
                    Size = UDim2.fromOffset(46, 46),
                    Position = UDim2.new(0.5, -23, 0, 3),
                    ZIndex = artBox.ZIndex + 2,
                })
            elseif item.kind == "map" then
                mk("ImageLabel", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Image = Assets.Id(item.icon),
                    ScaleType = Enum.ScaleType.Crop,
                    ResampleMode = Enum.ResamplerMode.Pixelated,
                    ZIndex = artBox.ZIndex + 1,
                }, artBox)
            else
                putGameIcon(artBox, item.icon, 42, UDim2.new(0.5, -21, 0.5, -21), artBox.ZIndex + 2)
            end

            if item.qty and item.qty ~= "" then
                local qLbl = mkLabel(artBox, "x" .. item.qty, 11, COL.gold, Enum.TextXAlignment.Right)
                qLbl.Size = UDim2.new(1, -4, 0, 14)
                qLbl.Position = UDim2.new(0, 2, 1, -15)
                qLbl.ZIndex = artBox.ZIndex + 5
            end

            local nameL = mkLabel(cell, item.name, 9, item.col, Enum.TextXAlignment.Center)
            nameL.Size = UDim2.new(1, -6, 0, 26)
            nameL.Position = UDim2.fromOffset(3, 58)
            nameL.TextWrapped = true

            if item.sub and item.sub ~= "" then
                local subL = mkLabel(cell, item.sub, 9, COL.dim, Enum.TextXAlignment.Center)
                subL.Size = UDim2.new(1, -6, 0, 14)
                subL.Position = UDim2.fromOffset(3, 88)
            end
        end
    end

    invCountTitle.Text = string.format("%s  (%d)", state.invTab, shown)
end

for tabName, b in pairs(invTabs) do
    b.Activated:Connect(function()
        state.invTab = tabName
        for k, btnObj in pairs(invTabs) do
            btnObj.BackgroundColor3 = (k == tabName) and Color3.fromRGB(150, 120, 36) or COL.grey
        end
        populateInventoryGrid()
    end)
end
searchInput:GetPropertyChangedSignal("Text"):Connect(populateInventoryGrid)

-- ============================================================================
-- PAGE 3: SETTINGS (All 8 Mechanics + Standalone Raid Selector)
-- ============================================================================
local settingsPage = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)

local setPageTitle = mkLabel(settingsPage, "SETTINGS  (NAREE DIWA)", 15, COL.gold, Enum.TextXAlignment.Left)
setPageTitle.Size = UDim2.fromOffset(280, 26)
setPageTitle.Position = UDim2.fromOffset(2, 0)

local btnBackFromSet = mkButton(settingsPage, {
    Size = UDim2.fromOffset(92, 26),
    Position = UDim2.new(1, -92, 0, 0),
    BackgroundColor3 = COL.red,
    Text = "กลับ",
    TextSize = 14,
    TextColor3 = COL.white,
    BorderSizePixel = 0,
})
addStroke(btnBackFromSet, COL.border, 1)

local setListScroll = mk("ScrollingFrame", {
    Size = UDim2.new(1, -4, 1, -34),
    Position = UDim2.fromOffset(2, 32),
    BackgroundColor3 = COL.card,
    BorderSizePixel = 0,
    ScrollBarThickness = 5,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
}, settingsPage)
addStroke(setListScroll, COL.border, 1)
mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, setListScroll)
mk("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, setListScroll)

local orderCounter = 0
local function nextOrder() orderCounter += 1 return orderCounter end

local function addSectionHeader(text, col)
    local h = mkLabel(setListScroll, text, 12, col or COL.cyan, Enum.TextXAlignment.Left)
    h.Size = UDim2.new(1, -6, 0, 20)
    h.LayoutOrder = nextOrder()
end

local function addToggleRow(cfgKey, labelText, onChange)
    local row = mkButton(setListScroll, {
        Size = UDim2.new(1, -6, 0, 32),
        BackgroundColor3 = COL.panel,
        Text = "",
        BorderSizePixel = 0,
        LayoutOrder = nextOrder(),
    })
    addStroke(row, COL.border, 1)

    local lbl = mkLabel(row, labelText, 12, COL.white, Enum.TextXAlignment.Left)
    lbl.Size = UDim2.new(0.76, 0, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)

    local val = mkLabel(row, cfg[cfgKey] and "ON" or "OFF", 13, cfg[cfgKey] and COL.green or COL.red, Enum.TextXAlignment.Right)
    val.Size = UDim2.new(0.24, -10, 1, 0)
    val.Position = UDim2.new(0.76, 0, 0, 0)

    local function refresh()
        val.Text = cfg[cfgKey] and "ON" or "OFF"
        val.TextColor3 = cfg[cfgKey] and COL.green or COL.red
    end

    row.Activated:Connect(function()
        cfg[cfgKey] = not cfg[cfgKey]
        refresh()
        if onChange then onChange(cfg[cfgKey]) end
        saveConfig()
    end)

    return { row = row, val = val, refresh = refresh }
end

-- Section: Team, Progression & Gear (1-4, 8)
addSectionHeader("TEAM / UPGRADE / GEAR (ข้อ 1-4, 8)", COL.gold)
addToggleRow("AUTO_TEAM", "1. จัดทีม 2F / 1S / 1H + ตัว Focus")
addToggleRow("AUTO_SCROLL", "2. ใช้ม้วน XP อัปเลเวลทีมอัตโนมัติ")
addToggleRow("AUTO_AWAKEN", "3. เลเวลถึงแล้ว Awaken ทันที")
addToggleRow("AUTO_DUPE", "4. ได้ตัวซ้ำอัปดาว (Dupe) ทันที")
addToggleRow("AUTO_GEAR", "8. ใส่ Gear ดีที่สุดให้ทีมเสมอ")
addToggleRow("AUTO_GEAR_UPGRADE", "8. อัปเกรด Gear ตัวในทีมอัตโนมัติ")

-- Section: Mythic Summon (5)
addSectionHeader("MYTHIC SUMMON - เก็บเพชร >= 20,000 (ข้อ 5)", COL.pink)
addToggleRow("AUTO_ROLL_MYTHIC", "5. สุ่มหาตัว Mythic (ห้ามเพชรต่ำกว่า 20K)")

do
    local row = mk("Frame", {
        Size = UDim2.new(1, -6, 0, 34),
        BackgroundColor3 = COL.panel,
        BorderSizePixel = 0,
        LayoutOrder = nextOrder(),
    }, setListScroll)
    addStroke(row, COL.border, 1)

    local lbl = mkLabel(row, "จำนวน Mythic ที่ต้องการแล้วหยุดสุ่ม:", 12, COL.white, Enum.TextXAlignment.Left)
    lbl.Size = UDim2.new(0.65, 0, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)

    local bMinus = mkButton(row, {
        Size = UDim2.fromOffset(28, 24),
        Position = UDim2.new(1, -108, 0.5, -12),
        BackgroundColor3 = COL.grey,
        Text = "-",
        TextSize = 15,
        TextColor3 = COL.white,
        BorderSizePixel = 0,
    })
    local numL = mkLabel(row, tostring(cfg.TARGET_MYTHICS), 14, COL.gold, Enum.TextXAlignment.Center)
    numL.Size = UDim2.fromOffset(42, 24)
    numL.Position = UDim2.new(1, -78, 0.5, -12)

    local bPlus = mkButton(row, {
        Size = UDim2.fromOffset(28, 24),
        Position = UDim2.new(1, -34, 0.5, -12),
        BackgroundColor3 = COL.grey,
        Text = "+",
        TextSize = 15,
        TextColor3 = COL.white,
        BorderSizePixel = 0,
    })

    bMinus.Activated:Connect(function()
        cfg.TARGET_MYTHICS = math.max(1, (tonumber(cfg.TARGET_MYTHICS) or 4) - 1)
        numL.Text = tostring(cfg.TARGET_MYTHICS)
        saveConfig()
    end)
    bPlus.Activated:Connect(function()
        cfg.TARGET_MYTHICS = math.min(50, (tonumber(cfg.TARGET_MYTHICS) or 4) + 1)
        numL.Text = tostring(cfg.TARGET_MYTHICS)
        saveConfig()
    end)
end

-- Section: Story / Infinite Loop (6)
addSectionHeader("STORY <-> INFINITE MODE (ข้อ 6)", COL.cyan)
local refreshFarmModeUI
local raidToggleCtrl
do
    local row = mkButton(setListScroll, {
        Size = UDim2.new(1, -6, 0, 34),
        BackgroundColor3 = COL.panel,
        Text = "",
        BorderSizePixel = 0,
        LayoutOrder = nextOrder(),
    })
    addStroke(row, COL.border, 1)

    local lbl = mkLabel(row, "โหมดฟาร์มหลัก:", 12, COL.white, Enum.TextXAlignment.Left)
    lbl.Size = UDim2.new(0.40, 0, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)

    local modeVal = mkLabel(row, "", 12, COL.cyan, Enum.TextXAlignment.Right)
    modeVal.Size = UDim2.new(0.60, -10, 1, 0)
    modeVal.Position = UDim2.new(0.40, 0, 0, 0)

    local FARM_MODE_TEXT = {
        STORY_LOOP    = "STORY AUTO-NEXT <-> INF",
        INFINITE_ONLY = "INFINITE ONLY",
        MANUAL        = "OFF (เลือกฟาร์มเอง)",
    }
    local FARM_MODE_COLOR = {
        STORY_LOOP    = COL.cyan,
        INFINITE_ONLY = COL.green,
        MANUAL        = COL.dim,
    }

    refreshFarmModeUI = function()
        if cfg.RAID_MODE then
            modeVal.Text = "PAUSED (RAID ON)"
            modeVal.TextColor3 = COL.orange
        else
            local m = cfg.FARM_MODE or "STORY_LOOP"
            modeVal.Text = FARM_MODE_TEXT[m] or FARM_MODE_TEXT.STORY_LOOP
            modeVal.TextColor3 = FARM_MODE_COLOR[m] or COL.cyan
        end
    end
    refreshFarmModeUI()

    row.Activated:Connect(function()
        if cfg.RAID_MODE then
            -- Clicking Farm Mode while Raid is ON turns off Raid so Point 6 resumes cleanly
            cfg.RAID_MODE = false
            if raidToggleCtrl then raidToggleCtrl.refresh() end
        else
            if cfg.FARM_MODE == "STORY_LOOP" then
                cfg.FARM_MODE = "INFINITE_ONLY"
            elseif cfg.FARM_MODE == "INFINITE_ONLY" then
                cfg.FARM_MODE = "MANUAL"
            else
                cfg.FARM_MODE = "STORY_LOOP"
            end
        end
        if cfg.FARM_MODE ~= "STORY_LOOP" then
            setStoryAutoNext(false)
        end
        refreshFarmModeUI()
        saveConfig()
    end)
end

-- Section: Standalone Raid Option (7)
addSectionHeader("STANDALONE RAID OPTION - แยกโหมด (ข้อ 7)", COL.orange)
raidToggleCtrl = addToggleRow("RAID_MODE", "7. เปิดโหมดฟาร์ม Raid แยก (หยุดข้อ 6 ทันที)", function(isOn)
    if isOn then
        setStoryAutoNext(false)
    end
    if refreshFarmModeUI then refreshFarmModeUI() end
end)

do
    -- Boss selector
    local bossRow = mkButton(setListScroll, {
        Size = UDim2.new(1, -6, 0, 34),
        BackgroundColor3 = COL.panel,
        Text = "",
        BorderSizePixel = 0,
        LayoutOrder = nextOrder(),
    })
    addStroke(bossRow, COL.border, 1)

    local bLbl = mkLabel(bossRow, "บอส Raid (คลิกเปลี่ยน):", 12, COL.white, Enum.TextXAlignment.Left)
    bLbl.Size = UDim2.new(0.48, 0, 1, 0)
    bLbl.Position = UDim2.fromOffset(10, 0)

    local bVal = mkLabel(bossRow, string.upper(getRaidBossName(cfg.RAID_BOSS)), 12, COL.gold, Enum.TextXAlignment.Right)
    bVal.Size = UDim2.new(0.52, -10, 1, 0)
    bVal.Position = UDim2.new(0.48, 0, 0, 0)

    bossRow.Activated:Connect(function()
        local idx = (getRaidBossIndex(cfg.RAID_BOSS) % #RAID_BOSS_LIST) + 1
        cfg.RAID_BOSS = RAID_BOSS_LIST[idx].id
        bVal.Text = string.upper(RAID_BOSS_LIST[idx].name)
        saveConfig()
    end)

    -- Difficulty selector (NORMAL / NIGHTMARE / ABYSS)
    local diffRow = mk("Frame", {
        Size = UDim2.new(1, -6, 0, 36),
        BackgroundColor3 = COL.panel,
        BorderSizePixel = 0,
        LayoutOrder = nextOrder(),
    }, setListScroll)
    addStroke(diffRow, COL.border, 1)

    local diffBtns = {}
    local diffColors = { [1] = COL.green, [2] = COL.red, [3] = COL.purple }
    for dIdx = 1, 3 do
        local db = mkButton(diffRow, {
            Size = UDim2.new(1 / 3, -6, 0, 26),
            Position = UDim2.new((dIdx - 1) / 3, 3, 0.5, -13),
            BackgroundColor3 = (cfg.RAID_DIFF == dIdx) and diffColors[dIdx] or COL.grey,
            Text = RAID_DIFF_NAMES[dIdx],
            TextSize = 12,
            TextColor3 = COL.white,
            BorderSizePixel = 0,
        })
        addStroke(db, COL.border, 1)
        diffBtns[dIdx] = db
        db.Activated:Connect(function()
            cfg.RAID_DIFF = dIdx
            for k, btnObj in pairs(diffBtns) do
                btnObj.BackgroundColor3 = (k == dIdx) and diffColors[k] or COL.grey
            end
            saveConfig()
        end)
    end
end

-- Navigation Wiring
local function showPage(p)
    state.page = p
    mainPage.Visible = (p == "main")
    itemsPage.Visible = (p == "items")
    settingsPage.Visible = (p == "settings")
    if p == "items" then populateInventoryGrid() end
end

btnOpenItems.Activated:Connect(function() showPage("items") end)
btnOpenSettings.Activated:Connect(function() showPage("settings") end)
btnBackFromItems.Activated:Connect(function() showPage("main") end)
btnBackFromSet.Activated:Connect(function() showPage("main") end)

local telemetryWs = nil

local function stopAll()
    running = false
    if telemetryWs then
        pcall(function() telemetryWs:Close() end)
        telemetryWs = nil
    end
    for _, conn in ipairs(connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(connections)
    if gui and gui.Parent then gui:Destroy() end
end

getgenv()._NAREE_DIWA_STOP = stopAll
btnStopScript.Activated:Connect(stopAll)

-- ============================================================================
-- Live Dashboard Refresh Loop (1s)
-- ============================================================================
task.spawn(function()
    while running and gui.Parent do
        pcall(function()
            local d = getData()
            local gems = tonumber(d.gems) or 0
            if state.startGems == nil then state.startGems = gems end

            local lv = tonumber(d.level) or 1
            local xp = tonumber(d.xp) or 0
            local okNext, xpNeed = pcall(Meta.XpToNext, lv)
            xpNeed = (okNext and tonumber(xpNeed) and xpNeed > 0) and xpNeed or math.max(100, lv * 350)

            plrLvLbl.Text = "LV " .. tostring(lv)
            xpValLbl.Text = string.format("%s / %s XP", tostring(math.floor(xp)), fmtShort(xpNeed))
            local lit = math.clamp(math.floor((xp / xpNeed) * 18 + 0.5), 0, 18)
            for i = 1, 18 do
                xpSegs[i].BackgroundColor3 = (i <= lit) and COL.green or Color3.fromRGB(45, 58, 36)
            end

            local sc = d.scrolls or {}
            local totalScrolls = (tonumber(sc.s) or 0) + (tonumber(sc.m) or 0) + (tonumber(sc.l) or 0)
            local redGunCount = 0
            for _, g in pairs(d.gear or {}) do
                if type(g) == "table" and g.t == "eq_rd_maw" then redGunCount += 1 end
            end

            resValueLabels.gems.Text   = fmtShort(gems)
            resValueLabels.ore.Text    = fmtShort(d.ore or 0)
            resValueLabels.crest.Text  = fmtShort(d.crestTokens or 0)
            resValueLabels.scroll.Text = tostring(totalScrolls)
            resValueLabels.eggs.Text   = tostring(d.petEggs or 0)
            resValueLabels.redgun.Text = tostring(redGunCount)

            local bestW = tonumber(d.best) or 1
            local curW = tonumber(d.wave) or 1
            local pwr = Meta.TeamPower(d) or 0

            if cfg.RAID_MODE then
                modeTitleLbl.Text = string.format("RAID: %s (%s)", string.upper(getRaidBossName(cfg.RAID_BOSS)), RAID_DIFF_NAMES[cfg.RAID_DIFF] or "NORMAL")
            elseif cfg.FARM_MODE == "MANUAL" then
                modeTitleLbl.Text = "MANUAL MODE (เลือกฟาร์มเอง)"
            elseif state.battleMode == "story" then
                modeTitleLbl.Text = "STORY AUTO-NEXT (STAGE " .. tostring(state.currentStage or "?") .. ")"
            else
                modeTitleLbl.Text = "INFINITE MODE"
            end

            bestWaveLbl.Text = "BEST WAVE " .. tostring(bestW)
            curWaveLbl.Text  = "WAVE " .. tostring(curW)
            teamPwrLbl.Text  = "PWR " .. fmtShort(pwr)
            bestWShortLbl.Text = "BEST W" .. tostring(bestW)

            -- 13 Story Chapters bar
            local nextStg = Story.Next(d, 1) or 1
            local curChap = math.clamp(math.ceil(nextStg / (Story.PerChapter or 5)), 1, 13)
            for i = 1, 13 do
                local firstOfChap = (i - 1) * (Story.PerChapter or 5) + 1
                local lastOfChap = i * (Story.PerChapter or 5)
                local chapDone = (tonumber(d.story and d.story[lastOfChap]) or 0) > 0
                local chapStarted = (tonumber(d.story and d.story[firstOfChap]) or 0) > 0 or i == curChap
                chapBlocks[i].BackgroundColor3 = chapDone and COL.green or (chapStarted and COL.orange or Color3.fromRGB(52, 54, 66))
            end

            -- Mythic counter
            mythicStatusLbl.Text = string.format("MYTHIC %d/%d", countOwnedMythics(d), tonumber(cfg.TARGET_MYTHICS) or 4)

            -- Team 4 Fighters + 1 Pet
            local team = d.team or {}
            for i = 1, 4 do
                local fid = team[i]
                local def = fid and Defs.Chars[fid]
                if fid and def then
                    local uLv = Defs.LevelOf(d, fid) or 1
                    local uCap = maxLevelOf(d, fid)
                    local stars = tonumber(d.owned and d.owned[fid]) or 0
                    local isEvo = (d.evo and d.evo[fid] == true)
                    teamCards[i].name.Text = string.upper(def.name or fid)
                    teamCards[i].mid.Text  = string.format("%d/%d", uLv, uCap)
                    teamCards[i].bot.Text  = string.format("S%d%s", stars, isEvo and " EVO" or "")
                else
                    teamCards[i].name.Text = "-"
                    teamCards[i].mid.Text  = "0/60"
                    teamCards[i].bot.Text  = "S0"
                end
            end

            local eqPet = d.petId and d.petBag and d.petBag[d.petId]
            if eqPet and Pets.Defs and Pets.Defs[eqPet.k] then
                teamCards[5].name.Text = string.upper(Pets.Defs[eqPet.k].name)
                teamCards[5].mid.Text  = "PET"
                teamCards[5].bot.Text  = "S" .. tostring(eqPet.st or 0)
            else
                teamCards[5].name.Text = "NO PET"
                teamCards[5].mid.Text  = "PET"
                teamCards[5].bot.Text  = "S0"
            end

            doingValLbl.Text  = state.nowDoing
            doingTimeLbl.Text = "for " .. tostring(math.floor(os.clock() - state.nowDoingAt)) .. "s"

            local elapsed = math.max(1, os.clock() - state.startTime)
            local gained = math.max(0, gems - (state.startGems or gems))
            local perHr = (gained / elapsed) * 3600
            timeValLbl.Text = "TIME " .. fmtClock(elapsed)
            gemDiffLbl.Text = "+" .. fmtShort(gained) .. " GEM"
            wlValLbl.Text   = string.format("W %d   L %d", state.wins, state.losses)
            gemRateLbl.Text = string.format("%s gem/hr  -  run %s", fmtShort(perHr), fmtClock(os.clock() - state.runStartTime))
        end)
        task.wait(1)
    end
end)

-- ============================================================================
-- MyRam Multi-Instance Dashboard Telemetry Reporter (127.0.0.1:27968)
-- ============================================================================
local httpReq = request or http_request or (syn and syn.request) or (http and http.request)
local function collectRareUnitsForTelemetry(d)
    local out = {}
    local seen = {}
    local keys = Defs.CharKeys or {}
    local function checkChar(id)
        if not id or seen[id] then return end
        local def = Defs.Chars and Defs.Chars[id]
        local stack = Pets.SecretStack and Pets.SecretStack(id)
        local rar = Defs.RarityOf and Defs.RarityOf(id)
        local rName = tostring(rar and rar.name or "")
        local isDivine = (Defs.Divine and Defs.Divine.keys and table.find(Defs.Divine.keys, id) ~= nil)
            or (Defs.LiveDivines and Defs.LiveDivines[id] == true)
            or string.lower(rName) == "divine"
        local isSecret = (Defs.Secret and Defs.Secret.keys and table.find(Defs.Secret.keys, id) ~= nil)
            or (Defs.IsSecret and Defs.IsSecret(id) == true)
            or string.lower(rName) == "secret"
            or (stack ~= nil and not isDivine)
        if not isDivine and not isSecret then return end

        seen[id] = true
        local tradeCount = (stack and Pets.Eggs and tonumber(Pets.Eggs(d, stack.key))) or 0
        local isOwned = (d.owned and d.owned[id] ~= nil)
        local stars = isOwned and (tonumber(d.owned[id]) or 0) or 0
        local isEvo = (d.evo and d.evo[id] == true) or false
        local dispName = string.upper(tostring((stack and stack.name) or (def and def.name) or id))
        local assetStr = Assets.Id((def and def.sprite) or id) or ""

        table.insert(out, {
            id = id,
            name = dispName,
            tier = isDivine and "DIVINE" or "SECRET",
            assetId = assetStr,
            tradeable = tradeCount,
            owned = isOwned and 1 or 0,
            stars = stars,
            evo = isEvo,
        })
    end

    for _, id in ipairs(keys) do checkChar(id) end
    for id in pairs(Defs.Chars or {}) do checkChar(id) end
    return out
end

local wsConnect = (type(WebSocket) == "table" and WebSocket.connect)
    or (type(syn) == "table" and type(syn.websocket) == "table" and syn.websocket.connect)

if type(wsConnect) == "function" or type(httpReq) == "function" then
    task.spawn(function()
        while running do
            pcall(function()
                local d = getData()
                local gems = tonumber(d.gems) or 0
                if state.startGems == nil then state.startGems = gems end
                local elapsed = math.max(1, os.clock() - state.startTime)
                local gained = math.max(0, gems - (state.startGems or gems))
                local perHr = math.floor((gained / elapsed) * 3600)

                local act
                if cfg.RAID_MODE then
                    act = string.format("RAID: %s (%s)", getRaidBossName(cfg.RAID_BOSS), RAID_DIFF_NAMES[cfg.RAID_DIFF] or "NORMAL")
                elseif state.battleMode == "story" then
                    act = "STORY #" .. tostring(state.currentStage or "?")
                else
                    act = "INFINITE W" .. tostring(tonumber(d.wave) or 1)
                end

                local body = HttpService:JSONEncode({
                    gameKey = "anime_pixel_legends",
                    gameName = "Anime Pixel Legends",
                    placeId = game.PlaceId,
                    userId = LocalPlayer.UserId,
                    username = LocalPlayer.Name,
                    currency = gems,
                    currencyName = "เพชร (Gems)",
                    currencyPerHour = perHr,
                    level = tonumber(d.level) or 1,
                    activity = act,
                    units = collectRareUnitsForTelemetry(d),
                })

                if type(wsConnect) == "function" then
                    if not telemetryWs then
                        local okWs, sock = pcall(wsConnect, "ws://localhost:27968/ws")
                        if okWs and sock then
                            telemetryWs = sock
                            pcall(function()
                                sock.OnClose:Connect(function()
                                    if telemetryWs == sock then telemetryWs = nil end
                                end)
                            end)
                        end
                    end
                    if telemetryWs then
                        local okSend = pcall(function() telemetryWs:Send(body) end)
                        if not okSend then
                            pcall(function() telemetryWs:Close() end)
                            telemetryWs = nil
                        end
                    elseif type(httpReq) == "function" then
                        httpReq({
                            Url = "http://localhost:27968/api/telemetry",
                            Method = "POST",
                            Headers = { ["Content-Type"] = "application/json" },
                            Body = body,
                        })
                    end
                elseif type(httpReq) == "function" then
                    httpReq({
                        Url = "http://localhost:27968/api/telemetry",
                        Method = "POST",
                        Headers = { ["Content-Type"] = "application/json" },
                        Body = body,
                    })
                end
            end)
            task.wait(5)
        end
    end)
end

-- ============================================================================
-- Main Automation Loop (Steps 1 -> 8)
-- ============================================================================
task.spawn(function()
    while running do
        if not cfg.PAUSED then
            pcall(stepAutoRollMythic) -- 5. Roll Mythic (keep >= 20,000 gems)
            pcall(stepAutoDupe)       -- 4. Upgrade duplicates immediately
            pcall(stepAutoTeam)       -- 1. Build 2F / 1S / 1H team (focus + highest rarity)
            pcall(stepAutoScrolls)    -- 2. Use XP scrolls on active team
            pcall(stepAutoAwaken)     -- 3. Awaken immediately when ready
            pcall(stepAutoGear)       -- 8. Equip best gear + upgrade team gear
            pcall(stepBattleModes)    -- 6 & 7. Standalone Raid OR Story <-> Infinite loop
        end
        task.wait(1.5)
    end
end)

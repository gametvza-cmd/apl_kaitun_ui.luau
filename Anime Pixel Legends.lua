-- language: Luau, file: naree_diwa.luau, target: Roblox Executor (Anime Pixel Legends)
repeat task.wait() until game:IsLoaded()
local DEFAULT_CONFIG = {
    -- ระบบเริ่มต้น / ความเร็วเกม / โค้ด / เคลมรางวัลอัตโนมัติ
    AUTO_SPEED = true,             -- ปรับความเร็วเกม 2x อัตโนมัติ (ถ้ามี Gamepass 3x จะปรับเป็น 3x)
    AUTO_SKIP_TUTORIAL = true, AUTO_REDEEM_CODES = true, CUSTOM_CODES = "",
    AUTO_CLAIM_DAILY = true, AUTO_CLAIM_QUESTS = true, AUTO_CLAIM_ACHIEVEMENTS = true, AUTO_CLAIM_INDEX = true,
    -- ปิด Pop-up อัตโนมัติ (Welcome Back / ของดรอปชนะ Raid / ตอนได้รับตัวละคร)
    CLOSE_POPUP_WELCOME = true, CLOSE_POPUP_RAID_DROP = true, CLOSE_POPUP_CHAR_GOT = true,
    -- Secret Boss (Golden Sky Emperor)
    SECRET_BOSS_ENABLED = false,
    SECRET_BOSS_MODE = "FIGHT_REC", -- "FIGHT_REC" (พลัง >= แนะนำ) | "FIGHT_ALWAYS" (ตีทุกครั้ง) | "IGNORE" (ไม่ตี)
    -- การแสดงผล UI (รองรับทั้ง PC / มือถือ / MuMu12 / LDPlayer)
    UI_LAYOUT = "AUTO",            -- "AUTO" | "LANDSCAPE" (แนวนอน) | "PORTRAIT" (แนวตั้ง)
    UI_SCALE = 100,                -- ซูมขนาด UI (65 - 140%)
    -- 1. จัดทีม 2 Fighter, 1 Support, 1 Healer (Focus: flamemask, tempest, watergod, braid)
    AUTO_TEAM = true,
    -- 2. อัป XP ด้วยม้วนอัตโนมัติให้ทีมปัจจุบัน
    AUTO_SCROLL = true,
    -- 3. เลเวลถึงแล้ว Awaken ทันที + คราฟต์ Medal ด้วย Ore อัตโนมัติ
    AUTO_AWAKEN = true, AUTO_AWAKEN_CRAFT_ORE = true,
    -- 4. ได้ตัวซ้ำอัปเกรดดาว (Dupe) ทันที
    AUTO_DUPE = true,
    -- 5. ระบบสุ่มตัวละคร (เลือก 10x / 50x + Mythic + Snipe Banner + Soul King / Divine)
    ROLL_BATCH = 10,               -- 10 หรือ 50 (10x / 50x)
    AUTO_ROLL_MYTHIC = true,
    MIN_GEMS_KEEP = 20000,         -- เพชรขั้นต่ำที่เก็บไว้ (เลือกใส่จำนวนได้เอง)
    MYTHIC_CONTINUE_GEMS = 21000,  -- มีเพชรเกินจำนวนนี้ให้สุ่ม Mythic ต่อ
    TARGET_MYTHICS = 4,            -- ได้ Mythic กี่ตัวแล้วหยุดสุ่ม
    SNIPE_MYTHIC_ENABLED = false,  -- เปิด/ปิด Snipe ตู้ Mythic (ครบ +5 แล้วปิด OFF อัตโนมัติ)
    SNIPE_MIN_GEMS = 0,            -- เพชรขั้นต่ำที่ต้องเหลือตอน Snipe ตู้
    SNIPE_TARGETS = {},            -- [mythicId] = true/false
    AUTO_ROLL_SOULKING = false,    -- เปิด/ปิด สุ่มหา Soul King (Divine)
    SOULKING_START_GEMS = 100000,  -- ต้องมีเพชรถึงเท่าไหร่ถึงเริ่มสุ่ม Soul King
    SOULKING_CONTINUE_GEMS = 20000,-- มีเพชรเกินจำนวนนี้ให้สุ่มต่อ (เก็บขั้นต่ำ)
    TARGET_SOULKING = 1,           -- สุ่มได้ Soul King กี่ตัวแล้วหยุด
    -- Auto Crests (สุ่ม Crest ให้ทีมหลัก 4 ตัว ครบแล้วปิด OFF อัตโนมัติ)
    AUTO_CREST = false,
    CREST_TARGET_RARITY = 3,       -- 1=Common, 2=Epic, 3=Legendary, 4=Mythic, 5=Secret
    -- 6. ลง Story อัตโนมัติ <-> Infinite ตาม Recommended Power (หรือเลือกฟาร์มแต่ Infinite / ปิดเลือกเอง)
    FARM_MODE = "STORY_LOOP", -- "STORY_LOOP" | "INFINITE_ONLY" | "MANUAL"
    -- 7. โหมด Raid แยกต่างหาก (ไม่ทับกับข้อ 6)
    RAID_MODE = false,
    RAID_BOSS = "raid_gun",   -- raid_gun | rb_golem | rb_twin | rb_void | rb_skull | rb_flame | rb_frost | sb_gold
    RAID_DIFF = 1,            -- 1 = NORMAL, 2 = NIGHTMARE, 3 = ABYSS
    -- 8. ใส่ Gear ดีที่สุดให้ทีมเสมอ + อัปเกรด Gear + ขาย Gear อัตโนมัติตาม Rarity & Grade
    AUTO_GEAR = true, AUTO_GEAR_UPGRADE = true, AUTO_SELL_GEAR = false,
    SELL_RARITIES = { ["1"] = true, ["2"] = true, ["3"] = true, ["4"] = false, ["5"] = false, ["6"] = false },
    SELL_GRADES = { D = true, C = true, B = true, A = false, S = false, X = false },
    -- อาหาร Taiyaki (+10% Gems) สะสมบัฟสูงสุด 5 ชั่วโมง (หมด/ลดแล้วทำเพิ่มอัตโนมัติ)
    AUTO_TAIYAKI = true, }
local function cloneTable(t)
    local c = {}
    for k, v in pairs(t) do
        c[k] = type(v) == "table" and cloneTable(v) or v
    end
    return c
end
getgenv().NAREE_CONFIG = getgenv().NAREE_CONFIG or {}
local cfg = getgenv().NAREE_CONFIG
for k, v in pairs(DEFAULT_CONFIG) do
    if cfg[k] == nil then
        cfg[k] = type(v) == "table" and cloneTable(v) or v
    elseif type(v) == "table" and type(cfg[k]) == "table" then
        for sk, sv in pairs(v) do
            if cfg[k][sk] == nil then cfg[k][sk] = sv end
        end
    end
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
local Crests = require(Shared:WaitForChild("Crests"))
local UI = require(Client:WaitForChild("UI"))
local StoryUI = require(Client:WaitForChild("StoryUI"))
local BannerUI = require(Client:WaitForChild("BannerUI"))
local TutorialUI = require(Client:WaitForChild("TutorialUI"))
local Assets = require(Client:WaitForChild("Assets"))
local UIKit = require(Client:WaitForChild("UIKit"))
local PetsUI = require(Client:WaitForChild("PetsUI"))
local Menus = require(Client:WaitForChild("Menus"))
local RaidUI = require(Client:WaitForChild("RaidUI"))
local SecretUI = require(Client:WaitForChild("SecretUI"))
-- Save / Load Config per account
local SAVE_FILE = "naree_diwa_cfg_" .. tostring(LocalPlayer.UserId) .. ".json"
pcall(function()
    if isfile and readfile and isfile(SAVE_FILE) then
        local decoded = HttpService:JSONDecode(readfile(SAVE_FILE))
        if type(decoded) == "table" then
            for k, v in pairs(decoded) do
                if DEFAULT_CONFIG[k] ~= nil and type(v) == type(DEFAULT_CONFIG[k]) then
                    if type(v) == "table" then
                        cfg[k] = cfg[k] or {}
                        for sk, sv in pairs(DEFAULT_CONFIG[k]) do
                            if type(v[sk]) == type(sv) then cfg[k][sk] = v[sk]
                            elseif cfg[k][sk] == nil then cfg[k][sk] = sv end
                        end
                        for sk, sv in pairs(v) do
                            if DEFAULT_CONFIG[k][sk] == nil and type(sv) == "boolean" then cfg[k][sk] = sv end
                        end
                    else
                        cfg[k] = v
                    end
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
-- Runtime State & Game Helpers
local running = true
local connections = {}
local state = { startTime = os.clock(), runStartTime = os.clock(), startGems = nil, wins = 0, losses = 0, nowDoing = "starting Naree DIWA...",
    nowDoingAt = os.clock(),
    battleMode = "infinite", -- "infinite" | "story" | "raid" | "other"
    battleActive = false, currentStage = nil, currentDiff = 1,
    lastClearedStage = {},   -- [diff] = highest stage won this session
    blockedStage = nil, blockedDiff = nil, blockedPower = 0, lastStoryStartAt = 0, lastRollAt = 0, rollingMythicBurst = false,
    rollingSoulKingBurst = false, lastClaimAt = 0, lastCodeCheckAt = 0,
    lastTaiyakiAt = 0, lastSellGearAt = 0, lastRaidWinAt = 0, lastSecretRec = 500, lastSecretOptSyncAt = 0, groupClaimTried = false,
    doneCodes = {}, codeTriedLevel = {},
    page = "main",           -- "main" | "items" | "settings"
    invTab = "ITEMS",        -- "ITEMS" | "CHARS" | "GEAR" | "PETS"
    minimized = false, }
local uiSyncCallbacks = {} -- callbacks to refresh UI toggles when automation auto-switches ON -> OFF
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
    if ok and type(res) == "table" then return res end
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
-- Anti-AFK (disable Roblox 20-minute idle disconnect + VirtualUser fallback)
pcall(function()
    local gc = getconnections or get_signal_cons
    if type(gc) == "function" then
        for _, c in pairs(gc(LocalPlayer.Idled)) do
            if c.Disable then c:Disable() elseif c.Disconnect then c:Disconnect() end
        end
    end
end)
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
            if (d.storyAuto == true) ~= want or (enabled and d.storyAuto == "repeat") then StoryUI.SetAuto(want) end
        end
    end)
end
local findNextStoryTarget
local function getGameHud()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local rb = pg and pg:FindFirstChild("RollBrawl")
    return rb and rb:FindFirstChild("HUD") or nil
end
-- Auto Popup Closer (Welcome Back / Raid Win Drops / Character Obtained) & Safe Module Hooks
local origHooks = {}
local function installPopupHooks()
    pcall(function()
        if Menus and type(Menus.Offline) == "function" and not origHooks.MenusOffline then
            origHooks.MenusOffline = Menus.Offline
            Menus.Offline = function(...)
                if running and not cfg.PAUSED and cfg.CLOSE_POPUP_WELCOME then
                    task.spawn(function() invoke("Claim", "offline") end)
                    return
                end
                return origHooks.MenusOffline(...)
            end
        end
        if RaidUI and type(RaidUI.OnEnd) == "function" and not origHooks.RaidOnEnd then
            origHooks.RaidOnEnd = RaidUI.OnEnd
            RaidUI.OnEnd = function(a1, ...)
                local r = origHooks.RaidOnEnd(a1, ...)
                if running and not cfg.PAUSED and cfg.CLOSE_POPUP_RAID_DROP then
                    state.lastRaidWinAt = os.clock()
                    local hud = getGameHud()
                    local rr = hud and hud:FindFirstChild("RaidResult")
                    if rr and rr:IsA("GuiObject") then rr.Visible = false end
                end
                return r
            end
        end
        if Menus and type(Menus.Loot) == "function" and not origHooks.MenusLoot then
            origHooks.MenusLoot = Menus.Loot
            Menus.Loot = function(items, isBoss, ...)
                if running and not cfg.PAUSED and cfg.CLOSE_POPUP_RAID_DROP then
                    if isBoss or state.battleMode == "raid" or (SecretUI and SecretUI.InFight and SecretUI.InFight()) or (os.clock() - state.lastRaidWinAt < 10) then
                        return
                    end
                end
                return origHooks.MenusLoot(items, isBoss, ...)
            end
        end
        if Menus and type(Menus.DropCard) == "function" and not origHooks.MenusDropCard then
            origHooks.MenusDropCard = Menus.DropCard
            Menus.DropCard = function(item, ...)
                if running and not cfg.PAUSED and cfg.CLOSE_POPUP_RAID_DROP then
                    if state.battleMode == "raid" or (SecretUI and SecretUI.InFight and SecretUI.InFight()) or (os.clock() - state.lastRaidWinAt < 10) then
                        return
                    end
                end
                return origHooks.MenusDropCard(item, ...)
            end
        end
        if UI and type(UI.SecretGot) == "function" and not origHooks.UISecretGot then
            origHooks.UISecretGot = UI.SecretGot
            UI.SecretGot = function(key, n, ...)
                if running and not cfg.PAUSED and cfg.CLOSE_POPUP_CHAR_GOT then
                    if key then fire("SecretTold", key) end
                    return
                end
                return origHooks.UISecretGot(key, n, ...)
            end
        end
        if UI and type(UI.PreviewReveal) == "function" and not origHooks.UIPreviewReveal then
            origHooks.UIPreviewReveal = UI.PreviewReveal
            UI.PreviewReveal = function(key, cb, ...)
                if running and not cfg.PAUSED and cfg.CLOSE_POPUP_CHAR_GOT then
                    if type(cb) == "function" then task.defer(cb) end
                    return
                end
                return origHooks.UIPreviewReveal(key, cb, ...)
            end
        end
    end)
end
local function restorePopupHooks()
    pcall(function()
        if origHooks.MenusOffline then Menus.Offline = origHooks.MenusOffline end
        if origHooks.RaidOnEnd then RaidUI.OnEnd = origHooks.RaidOnEnd end
        if origHooks.MenusLoot then Menus.Loot = origHooks.MenusLoot end
        if origHooks.MenusDropCard then Menus.DropCard = origHooks.MenusDropCard end
        if origHooks.UISecretGot then UI.SecretGot = origHooks.UISecretGot end
        if origHooks.UIPreviewReveal then UI.PreviewReveal = origHooks.UIPreviewReveal end
        table.clear(origHooks)
    end)
end
installPopupHooks()
local function stepClosePopups()
    local hud = getGameHud()
    local d = getData()
    if cfg.CLOSE_POPUP_WELCOME then
        if d.offline ~= nil then
            invoke("Claim", "offline")
            d.offline = nil
        end
        if hud then
            local offWin = hud:FindFirstChild("Offline")
            if offWin and offWin:IsA("GuiObject") and offWin.Visible then offWin.Visible = false end
            local lootF = hud:FindFirstChild("Loot")
            local bagC = lootF and lootF:FindFirstChild("GemBagCard")
            if bagC then bagC:Destroy() end
        end
    end
    if cfg.CLOSE_POPUP_RAID_DROP and hud then
        local rr = hud:FindFirstChild("RaidResult")
        if rr and rr:IsA("GuiObject") and rr.Visible then rr.Visible = false end
        if state.battleMode == "raid" or (SecretUI and SecretUI.InFight and SecretUI.InFight()) or (os.clock() - state.lastRaidWinAt < 10) then
            local lootF = hud:FindFirstChild("Loot")
            if lootF then
                for _, ch in ipairs(lootF:GetChildren()) do
                    if ch:IsA("GuiObject") and ch.Name ~= "GemBagCard" then ch:Destroy() end
                end
            end
        end
    end
    if cfg.CLOSE_POPUP_CHAR_GOT then
        if Defs.HasPass and Defs.HasPass(d, "autoskip") then
            local opts = type(d.opts) == "table" and d.opts or {}
            if opts.skipSummon ~= true then
                opts.skipSummon = true
                fire("Setting", "opt", { "skipSummon", true })
            end
            if opts.hideSummon ~= true then
                opts.hideSummon = true
                fire("Setting", "opt", { "hideSummon", true })
            end
        end
        if hud then
            local sg = hud:FindFirstChild("SecretGot")
            if sg and sg:IsA("GuiObject") and sg.Visible then sg.Visible = false end
            for _, ch in ipairs(hud:GetChildren()) do
                if ch:IsA("TextButton") and ch.Name == "TextButton" and ch.ZIndex == 60 then
                    pcall(function()
                        if type(firesignal) == "function" then firesignal(ch.Activated) end
                        ch:Destroy()
                    end)
                end
            end
        end
    end
end
do
    local hud = getGameHud()
    if hud then
        table.insert(connections, hud.ChildAdded:Connect(function()
            if running and not cfg.PAUSED then task.defer(pcall, stepClosePopups) end
        end))
    end
end
-- Secret Boss (Golden Sky Emperor / sb_gold) Handler
local function parseOfferRecFromHud(hud)
    local ov = hud and hud:FindFirstChild("SecretOffer")
    if not ov then return nil end
    for _, desc in ipairs(ov:GetDescendants()) do
        if desc:IsA("TextLabel") and desc.Name == "SecretRec" then
            local digits = tostring(desc.Text or ""):gsub("[^%d]", "")
            local n = tonumber(digits)
            if n and n > 0 then return n end
        end
    end
    return nil
end
local function handleSecretBossOffer(recOverride)
    if not running or cfg.PAUSED or not cfg.SECRET_BOSS_ENABLED then return end
    local d = getData()
    local hud = getGameHud()
    local myPwr = Meta.TeamPower(d) or 0
    local rec = tonumber(recOverride) or parseOfferRecFromHud(hud) or state.lastSecretRec or (Raid.Secret and Raid.Secret.minRec) or 500
    local mode = tostring(cfg.SECRET_BOSS_MODE or "FIGHT_REC")
    local wantFight = false
    if mode == "FIGHT_ALWAYS" then
        wantFight = true
    elseif mode == "FIGHT_REC" then
        wantFight = (myPwr >= rec)
    end
    if wantFight then
        setDoing(string.format("fighting Golden Sky Emperor (PWR %s / REC %s)", fmtShort(myPwr), fmtShort(rec)))
        invoke("Secret", "fight")
    else
        setDoing(string.format("skipping Golden Sky Emperor (PWR %s < REC %s)", fmtShort(myPwr), fmtShort(rec)))
        invoke("Secret", "ignore")
    end
    pcall(function()
        if not wantFight and SecretUI and type(SecretUI.OnEvent) == "function" then SecretUI.OnEvent({ op = "ignore" }) end
        local ov = hud and hud:FindFirstChild("SecretOffer")
        if ov then ov:Destroy() end
    end)
end
local function stepSecretBoss()
    if not cfg.SECRET_BOSS_ENABLED then return end
    local d = getData()
    local opts = type(d.opts) == "table" and d.opts or {}
    local mode = tostring(cfg.SECRET_BOSS_MODE or "FIGHT_REC")
    local wantAuto = (mode == "FIGHT_ALWAYS")
    local wantIgnore = (mode == "IGNORE")
    if os.clock() - state.lastSecretOptSyncAt >= 4 then
        if (opts.sbAuto == true) ~= wantAuto then
            opts.sbAuto = wantAuto
            fire("Setting", "opt", { "sbAuto", wantAuto })
            state.lastSecretOptSyncAt = os.clock()
        end
        if (opts.sbIgnore == true) ~= wantIgnore then
            opts.sbIgnore = wantIgnore
            fire("Setting", "opt", { "sbIgnore", wantIgnore })
            state.lastSecretOptSyncAt = os.clock()
        end
    end
    local hud = getGameHud()
    if hud and hud:FindFirstChild("SecretOffer") then handleSecretBossOffer(nil) end
end
-- Listen to Battle events for accurate mode, W/L, Auto-Next Story, Raid Drops, and Secret Boss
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
    elseif kind == "raidend" then
        state.battleActive = false
        state.lastRaidWinAt = os.clock()
        if payload.result == "win" then state.wins += 1 else state.losses += 1 end
        if running and not cfg.PAUSED and cfg.CLOSE_POPUP_RAID_DROP then task.defer(pcall, stepClosePopups) end
    elseif kind == "secret" then
        if payload.op == "offer" then
            state.lastSecretRec = tonumber(payload.rec) or (Raid.Secret and Raid.Secret.minRec) or 500
            if running and not cfg.PAUSED and cfg.SECRET_BOSS_ENABLED then task.spawn(handleSecretBossOffer, state.lastSecretRec) end
        end
    elseif kind == "secretend" then
        state.lastRaidWinAt = os.clock()
        if payload.win then state.wins += 1 else state.losses += 1 end
        if running and not cfg.PAUSED and cfg.CLOSE_POPUP_RAID_DROP then task.defer(pcall, stepClosePopups) end
    elseif kind == "cleared" then
        if not payload.story and not payload.rush then state.wins += 1 end
    elseif kind == "defeat" then
        state.battleActive = false
        state.losses += 1
    end
end))
-- Raid Boss & Difficulty Catalog
local RAID_BOSS_LIST = {
    { id = "raid_gun", name = "Gun Devil" }, { id = "rb_golem", name = "Siege Golem" }, { id = "rb_twin",  name = "Twin Devils" },
    { id = "rb_void",  name = "Void" }, { id = "rb_skull", name = "Skeleton Knight" }, { id = "rb_flame", name = "Flame Devil" },
    { id = "rb_frost", name = "Frost Devil" }, { id = "sb_gold",  name = "Golden Sky Emperor" }, }
local RAID_DIFF_NAMES = { [1] = "NORMAL", [2] = "NIGHTMARE", [3] = "ABYSS", }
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
-- 1. Team Builder (2 Fighter, 1 Support, 1 Healer + Focus Priority + Higher Rarity)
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
            if def and def.class == roleClass then table.insert(candidates, { id = id, score = unitRankScore(d, id, focusMap) }) end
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
            if not used[id] and Defs.Chars[id] then table.insert(extras, { id = id, score = unitRankScore(d, id, nil) }) end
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
-- 2. Auto XP Scrolls on Current Team
local SCROLL_ORDER = { { id = "l", xp = 6000 }, { id = "m", xp = 1500 }, { id = "s", xp = 300 }, }
local function maxLevelOf(d, id)
    if d.evo and d.evo[id] == true then return Balance.AwakenedMaxLevel or 80 end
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
-- 3. Auto Awaken Immediately When Level / Requirements Reached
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
            local uName = tostring(Defs.Chars[fid] and Defs.Chars[fid].name or fid)
            local ok, canAwk = pcall(Defs.CanAwaken, d, fid)
            if ok and canAwk == true then
                setDoing("awakening " .. uName)
                local res = invoke("Evolve", fid)
                if res and res.ok then
                    task.wait(0.3)
                    d = getData()
                end
            elseif cfg.AUTO_AWAKEN_CRAFT_ORE and Defs.AwakenReq and Defs.MedalCraftCost then
                local req = Defs.AwakenReq(fid)
                local lv = Defs.LevelOf(d, fid) or 1
                local haveMedal = (d.medals and tonumber(d.medals[fid])) or 0
                local oreCost = tonumber(Defs.MedalCraftCost(fid))
                if req and req.medal and lv >= (tonumber(req.level) or 60) and haveMedal < req.medal and oreCost and (tonumber(d.ore) or 0) >= oreCost then
                    setDoing(string.format("crafting %s medal (%d Ore) -> Awaken", uName, oreCost))
                    local cr = invoke("Evolve", fid, "craftmedal")
                    if cr and cr.ok then
                        task.wait(0.25)
                        d = getData()
                        local ev = invoke("Evolve", fid)
                        if ev and ev.ok then
                            task.wait(0.25)
                            d = getData()
                        end
                    end
                end
            end
        end
    end
end
-- 4. Auto Duplicate Upgrade (Star / Grade Upgrade) Immediately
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
-- 5. Auto Roll Gems for Mythic (Gems never < 20,000 + Stop at Target Mythics)
-- 0A. Skip Tutorial, Auto Redeem Codes & Auto Claim (Daily / Quests / Achievements / Index)
local BUILTIN_CODES = { "40KCCU", "50KCCU", "100KCCU", "150KCCU", "200KCCU", "250KCCU", "300KCCU", "310KCCU", "350KCCU", "400KCCU", }
local function stepAutoSpeed()
    if not cfg.AUTO_SPEED then return end
    local d = getData()
    local okMax, maxSpd = pcall(Defs.MaxSpeed, d)
    local want = (okMax and tonumber(maxSpd) and maxSpd >= 2) and math.floor(maxSpd) or (tonumber(Defs.FreeSpeed) or 2)
    if (tonumber(d.speed) or 1) ~= want then
        d.speed = want
        fire("Setting", "speed", want)
    end
end
local function stepSkipTutorial()
    if not cfg.AUTO_SKIP_TUTORIAL then return end
    local d = getData()
    local tut = tonumber(d.tut)
    if tut == nil or tut >= 2 then return end
    if tut == 0 then
        setDoing("skipping tutorial (claiming free x10)")
        invoke("Tutorial", "pull")
        task.wait(0.3)
    end
    setDoing("finishing tutorial (+500 bonus gems)")
    invoke("Tutorial", "done")
    pcall(function()
        if TutorialUI and type(TutorialUI.Skip) == "function" then TutorialUI.Skip() end
        if TutorialUI and type(TutorialUI.OnData) == "function" then TutorialUI.OnData(getData()) end
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            for _, desc in ipairs(pg:GetDescendants()) do
                if desc.Name == "Tutorial" and desc:IsA("GuiObject") then desc.Visible = false end
            end
        end
    end)
    task.wait(0.25)
end
local function buildCodeList()
    local list = {}
    local seen = {}
    local function addCode(raw)
        local c = string.upper((tostring(raw or ""):gsub("%s+", "")))
        if #c >= 2 and not seen[c] then
            seen[c] = true
            table.insert(list, c)
        end
    end
    for _, c in ipairs(BUILTIN_CODES) do addCode(c) end
    for token in tostring(cfg.CUSTOM_CODES or ""):gmatch("[^,%s;]+") do
        addCode(token)
    end
    return list
end
local function stepAutoCodes(forceRetry)
    if not cfg.AUTO_REDEEM_CODES and not forceRetry then return end
    if not forceRetry and (os.clock() - state.lastCodeCheckAt < 10) then return end
    state.lastCodeCheckAt = os.clock()
    local d = getData()
    local lv = tonumber(d.level) or 1
    local usedTable = type(d.codes) == "table" and d.codes or (type(d.usedCodes) == "table" and d.usedCodes or nil)
    for _, code in ipairs(buildCodeList()) do
        if usedTable and (usedTable[code] or usedTable[string.lower(code)]) then state.doneCodes[code] = true end
        local prevTriedLv = state.codeTriedLevel[code]
        if not state.doneCodes[code] and (forceRetry or prevTriedLv == nil or lv > prevTriedLv) then
            state.codeTriedLevel[code] = lv
            setDoing("redeeming code: " .. code)
            local res = invoke("Code", code)
            if res then
                if res.ok then
                    state.doneCodes[code] = true
                else
                    local msg = string.lower(tostring(res.msg or ""))
                    -- Keep retrying later only if gated by player level; otherwise mark done
                    if not msg:find("level", 1, true) and not msg:find("lv", 1, true) then state.doneCodes[code] = true end
                end
            end
            task.wait(0.2)
        end
    end
end
local function stepAutoClaims()
    if os.clock() - state.lastClaimAt < 8 then return end
    state.lastClaimAt = os.clock()
    local d = getData()
    -- 1. Daily Login + Group Gift + Free Daily x10 Roll
    if cfg.AUTO_CLAIM_DAILY then
        local okCl, claimable = pcall(Meta.Claimable, d)
        if okCl and type(claimable) == "table" and claimable.daily then
            setDoing("claiming daily login gift")
            invoke("Claim", "daily")
            task.wait(0.2)
            d = getData()
        end
        if not state.groupClaimTried and not d.groupGift then
            state.groupClaimTried = true
            invoke("Claim", "group")
            task.wait(0.15)
            d = getData()
        end
        pcall(function()
            if Defs.FreeLeft and BannerUI and BannerUI.Now then
                if Defs.FreeLeft(d, BannerUI.Now()) <= 0 then
                    setDoing("claiming free daily x10 summon")
                    local feat = BannerUI.FeaturedNow and BannerUI.FeaturedNow() or nil
                    invoke("Roll", 10, nil, "free", feat, nil)
                    task.wait(0.25)
                    d = getData()
                end
            end
        end)
    end
    -- 2. Daily Quests (Meta.Missions + Bonus)
    if cfg.AUTO_CLAIM_QUESTS and type(Meta.Missions) == "table" then
        local quest = type(d.quest) == "table" and d.quest or {}
        local prog = type(quest.prog) == "table" and quest.prog or {}
        local done = type(quest.done) == "table" and quest.done or {}
        local allDone = (#Meta.Missions > 0)
        for _, m in ipairs(Meta.Missions) do
            local isDone = (done[m.id] == true)
            if not isDone then
                local cur = tonumber(prog[m.stat]) or 0
                if cur >= (tonumber(m.goal) or math.huge) then
                    setDoing("claiming daily quest: " .. tostring(m.id))
                    local res = invoke("Claim", "mission", m.id)
                    if res and res.ok then
                        isDone = true
                        task.wait(0.15)
                    end
                end
            end
            if not isDone then allDone = false end
        end
        if allDone and not quest.bonus then
            setDoing("claiming daily quest bonus")
            invoke("Claim", "bonus")
            task.wait(0.15)
        end
        d = getData()
    end
    -- 3. Achievements (Meta.Achievements)
    if cfg.AUTO_CLAIM_ACHIEVEMENTS and type(Meta.Achievements) == "table" then
        local ms = type(d.ms) == "table" and d.ms or {}
        for _, ach in ipairs(Meta.Achievements) do
            if not ms[ach.id] then
                local okP, have = pcall(Meta.MilestoneProgress, d, ach)
                if okP and (tonumber(have) or 0) >= (tonumber(ach.goal) or math.huge) then
                    setDoing("claiming achievement: " .. tostring(ach.id))
                    local res = invoke("Claim", "milestone", ach.id)
                    if res and res.ok then
                        ms[ach.id] = true
                        task.wait(0.12)
                    end
                end
            end
        end
        d = getData()
    end
    -- 4. Fighter Collection Index Rewards (Meta.IndexRewards)
    if cfg.AUTO_CLAIM_INDEX and type(Meta.IndexRewards) == "table" then
        local ms = type(d.ms) == "table" and d.ms or {}
        for _, idxReward in ipairs(Meta.IndexRewards) do
            if not ms[idxReward.id] then
                local okP, have = pcall(Meta.MilestoneProgress, d, idxReward)
                if okP and (tonumber(have) or 0) >= (tonumber(idxReward.goal) or math.huge) then
                    setDoing("claiming index reward: " .. tostring(idxReward.id))
                    local res = invoke("Claim", "milestone", idxReward.id)
                    if res and res.ok then
                        ms[idxReward.id] = true
                        task.wait(0.12)
                    end
                end
            end
        end
    end
end
-- 5. Summon System (10x / 50x + Custom Gem Thresholds + Mythic & Soul King)
local function countOwnedMythics(d)
    local count = 0
    for id in pairs(d.owned or {}) do
        local def = Defs.Chars[id]
        if def and (tonumber(def.rarity) or 0) >= 4 then count += 1 end
    end
    return count
end
local function countTotalSoulKings(d)
    local stack = Pets.SecretStack and Pets.SecretStack("soulking")
    local tradeCount = (stack and Pets.Eggs and tonumber(Pets.Eggs(d, stack.key))) or 0
    local ownedCount = (d.owned and d.owned["soulking"] ~= nil) and 1 or 0
    local dupeCount = tonumber(d.dupes and d.dupes["soulking"]) or 0
    return tradeCount + ownedCount + dupeCount
end
local function getRollCost(d, count)
    if Defs.SummonCost then
        local ok, c = pcall(Defs.SummonCost, d, count)
        if ok and tonumber(c) and c > 0 then return tonumber(c) end
    end
    return (count == 50) and 5000 or ((count == 10) and (Defs.Roll10Cost or 1000) or (Defs.RollCost or 100))
end
local function chooseRollBatch(d, gems, minKeepFloor)
    local preferred = (tonumber(cfg.ROLL_BATCH) == 50) and 50 or 10
    local prefCost = getRollCost(d, preferred)
    if gems - prefCost >= minKeepFloor then return preferred, prefCost end
    if preferred == 50 then
        local c10 = getRollCost(d, 10)
        if gems - c10 >= minKeepFloor then return 10, c10 end
    end
    return nil, nil
end
local function executeSummonRoll(batch, reasonText, bannerId, featOverride)
    local waitGap = (Defs.SummonWait and Defs.SummonWait(batch)) or (batch == 50 and 2.05 or 1.05)
    if os.clock() - state.lastRollAt < waitGap then return false end
    setDoing(reasonText)
    state.lastRollAt = os.clock()
    local feat = nil
    if bannerId == nil then feat = featOverride or (BannerUI and BannerUI.FeaturedNow and BannerUI.FeaturedNow()) or nil end
    local tierId = (BannerUI and BannerUI.TierId and BannerUI.TierId()) or nil
    local res = invoke("Roll", batch, bannerId, nil, feat, tierId)
    if res and res.ok then
        task.wait(0.2)
        return true
    elseif batch == 50 then
        local res10 = invoke("Roll", 10, bannerId, nil, feat, tierId)
        if res10 and res10.ok then
            task.wait(0.2)
            return true
        end
    end
    return false
end
local function getSnipeMythicCatalog()
    local list, seen = {}, {}
    local function addId(fid)
        if type(fid) ~= "string" or seen[fid] then return end
        local c = Defs.Chars and Defs.Chars[fid]
        if not c or (tonumber(c.rarity) or 0) ~= 4 or c.born or c.test or (Defs.NotMade and Defs.NotMade[fid]) then return end
        seen[fid] = true
        table.insert(list, { id = fid, name = tostring(c.name or fid) })
    end
    for _, fid in ipairs((Defs.MythicList and Defs.MythicList()) or {}) do addId(fid) end
    for _, fid in ipairs((Defs.FeaturedPool and Defs.FeaturedPool.keys) or {}) do addId(fid) end
    for _, b in ipairs((BannerUI and BannerUI.Live and BannerUI.Live()) or {}) do
        for _, fid in ipairs(b.featured or {}) do addId(fid) end
    end
    return list
end
local function describeLiveBanners()
    local parts = {}
    local featNow = BannerUI and BannerUI.FeaturedNow and BannerUI.FeaturedNow()
    if featNow and Defs.Chars[featNow] then table.insert(parts, "ตู้หมุนเวียน: " .. string.upper(Defs.Chars[featNow].name)) end
    for _, b in ipairs((BannerUI and BannerUI.Live and BannerUI.Live()) or {}) do
        local names = {}
        for _, fid in ipairs(b.featured or {}) do
            if Defs.Chars[fid] then table.insert(names, string.upper(Defs.Chars[fid].name)) end
        end
        if #names > 0 then table.insert(parts, tostring(b.name or b.id) .. ": " .. table.concat(names, ", ")) end
    end
    return #parts > 0 and table.concat(parts, "  |  ") or "กำลังเช็กตู้..."
end
local function upgradeUnitDupesNow(d, fid)
    local maxGrade = tonumber(Balance.MaxGrade) or 5
    if type(d.owned) ~= "table" or d.owned[fid] == nil then return d end
    local curStars = tonumber(d.owned[fid]) or 0
    local left = tonumber(d.dupes and d.dupes[fid]) or 0
    while running and left > 0 and curStars < maxGrade do
        local res = invoke("Level", "dupe", fid)
        if res and res.ok then
            curStars = tonumber(res.stars) or (curStars + 1)
            left = tonumber(res.left) or 0
            task.wait(0.12)
        else
            break
        end
    end
    return getData()
end
local function checkAndDisableMaxedSnipeTargets(d)
    cfg.SNIPE_TARGETS = type(cfg.SNIPE_TARGETS) == "table" and cfg.SNIPE_TARGETS or {}
    local maxGrade = tonumber(Balance.MaxGrade) or 5
    local anyTurnedOff, changed = false, false
    for fid, isOn in pairs(cfg.SNIPE_TARGETS) do
        if isOn == true and type(d.owned) == "table" and d.owned[fid] ~= nil then
            if (tonumber(d.dupes and d.dupes[fid]) or 0) > 0 and (tonumber(d.owned[fid]) or 0) < maxGrade then
                d = upgradeUnitDupesNow(d, fid)
            end
            local stars = tonumber(d.owned and d.owned[fid]) or 0
            if stars >= maxGrade then
                cfg.SNIPE_TARGETS[fid] = false
                anyTurnedOff = true
                changed = true
                local uName = tostring(Defs.Chars[fid] and Defs.Chars[fid].name or fid)
                setDoing(string.format("Snipe target %s reached +%d -> OFF", uName, maxGrade))
            end
        end
    end
    local remainingOn = 0
    for _, isOn in pairs(cfg.SNIPE_TARGETS) do
        if isOn == true then remainingOn += 1 end
    end
    if cfg.SNIPE_MYTHIC_ENABLED and anyTurnedOff and remainingOn == 0 then
        cfg.SNIPE_MYTHIC_ENABLED = false
        changed = true
        setDoing(string.format("Snipe Mythic complete (+%d) -> AUTO OFF", maxGrade))
    end
    if changed then
        if uiSyncCallbacks.refreshSnipeUI then pcall(uiSyncCallbacks.refreshSnipeUI) end
        saveConfig()
    end
    return d, remainingOn
end
local function findActiveSnipeBannerMatch()
    local targets = type(cfg.SNIPE_TARGETS) == "table" and cfg.SNIPE_TARGETS or {}
    local featNow = BannerUI and BannerUI.FeaturedNow and BannerUI.FeaturedNow()
    if featNow and targets[featNow] == true and Defs.Chars[featNow] then
        return { unitId = featNow, unitName = Defs.Chars[featNow].name, bannerId = nil, feat = featNow }
    end
    for _, b in ipairs((BannerUI and BannerUI.Live and BannerUI.Live()) or {}) do
        for _, fid in ipairs(b.featured or {}) do
            if targets[fid] == true and Defs.Chars[fid] then
                return { unitId = fid, unitName = Defs.Chars[fid].name, bannerId = b.id, feat = nil }
            end
        end
    end
    return nil
end
local function stepAutoSummon()
    local d = getData()
    d = checkAndDisableMaxedSnipeTargets(d)
    local gems = tonumber(d.gems) or 0
    -- 0. Snipe Banner Mythic Summon (rolls ONLY when active banner matches selected unit; auto ON->OFF at +5)
    if cfg.SNIPE_MYTHIC_ENABLED then
        local match = findActiveSnipeBannerMatch()
        if match then
            local keepFloor = math.max(0, tonumber(cfg.SNIPE_MIN_GEMS) or 0)
            local batch = chooseRollBatch(d, gems, keepFloor)
            if batch and gems > keepFloor then
                local curS = (d.owned and d.owned[match.unitId] ~= nil) and ("+" .. tostring(tonumber(d.owned[match.unitId]) or 0)) or "NEW"
                local okRoll = executeSummonRoll(
                    batch, string.format("Sniping %dx %s (%s -> +5)", batch, match.unitName, curS), match.bannerId,
                    match.feat
                )
                if okRoll then checkAndDisableMaxedSnipeTargets(getData()) end
                return
            end
        end
    end
    -- A. Mythic Summon (custom MIN_GEMS_KEEP + MYTHIC_CONTINUE_GEMS + TARGET_MYTHICS)
    if cfg.AUTO_ROLL_MYTHIC then
        local ownedMythics = countOwnedMythics(d)
        local targetM = math.max(1, tonumber(cfg.TARGET_MYTHICS) or 4)
        if ownedMythics < targetM then
            local keepFloor = math.max(0, tonumber(cfg.MIN_GEMS_KEEP) or 0)
            local startAbove = math.max(keepFloor, tonumber(cfg.MYTHIC_CONTINUE_GEMS) or keepFloor)
            if not state.rollingMythicBurst and gems >= startAbove then state.rollingMythicBurst = true end
            if state.rollingMythicBurst then
                local batch = chooseRollBatch(d, gems, keepFloor)
                if batch and gems > keepFloor then
                    executeSummonRoll(batch, string.format("rolling %dx Mythic (%d/%d | keep %s)", batch, ownedMythics, targetM, fmtShort(keepFloor)))
                    return
                else
                    state.rollingMythicBurst = false
                end
            end
        else
            state.rollingMythicBurst = false
        end
    else
        state.rollingMythicBurst = false
    end
    -- B. Soul King / Divine Summon (custom SOULKING_START_GEMS + SOULKING_CONTINUE_GEMS + TARGET_SOULKING)
    if cfg.AUTO_ROLL_SOULKING then
        local skCount = countTotalSoulKings(d)
        local targetSK = math.max(1, tonumber(cfg.TARGET_SOULKING) or 1)
        if skCount < targetSK then
            local keepFloor = math.max(0, tonumber(cfg.SOULKING_CONTINUE_GEMS) or 0)
            local startGems = math.max(keepFloor, tonumber(cfg.SOULKING_START_GEMS) or keepFloor)
            if not state.rollingSoulKingBurst and gems >= startGems then state.rollingSoulKingBurst = true end
            if state.rollingSoulKingBurst then
                local batch = chooseRollBatch(d, gems, keepFloor)
                if batch and gems > keepFloor then
                    executeSummonRoll(batch, string.format("rolling %dx Soul King (%d/%d | >%s)", batch, skCount, targetSK, fmtShort(keepFloor)))
                    return
                else
                    state.rollingSoulKingBurst = false
                end
            end
        else
            state.rollingSoulKingBurst = false
        end
    else
        state.rollingSoulKingBurst = false
    end
end
-- 8. Auto Equip Best Gear + Auto Upgrade Team Gear + Auto Sell Gear + 5h Taiyaki
local function scoreGear(piece)
    if type(piece) ~= "table" then return -1 end
    local okP, pwr = pcall(Equip.Power, piece)
    local okQ, qual = pcall(Equip.Quality, piece)
    local r = tonumber(piece.r) or 1
    local l = tonumber(piece.l) or 0
    return (r * 1e6) + ((okP and tonumber(pwr) or 0) * 1e3) + ((okQ and tonumber(qual) or 0) * 10) + l
end
local function activeGemKeepFloor(d)
    local floorVal = 0
    if cfg.SNIPE_MYTHIC_ENABLED then floorVal = math.max(floorVal, tonumber(cfg.SNIPE_MIN_GEMS) or 0) end
    if cfg.AUTO_ROLL_MYTHIC and countOwnedMythics(d) < (tonumber(cfg.TARGET_MYTHICS) or 4) then
        floorVal = math.max(floorVal, tonumber(cfg.MIN_GEMS_KEEP) or 0)
    end
    if cfg.AUTO_ROLL_SOULKING and countTotalSoulKings(d) < (tonumber(cfg.TARGET_SOULKING) or 1) then
        floorVal = math.max(floorVal, tonumber(cfg.SOULKING_CONTINUE_GEMS) or 0)
    end
    return floorVal
end
-- Auto Crests (Roll all 4 main team fighters to selected tier -> auto ON to OFF when 4/4 done)
local CREST_RARITY_NAMES = { [1] = "COMMON", [2] = "EPIC", [3] = "LEGENDARY", [4] = "MYTHIC", [5] = "SECRET" }
local function crestRarityOf(cid)
    local cdef = cid and Crests.Defs and Crests.Defs[cid]
    return (cdef and tonumber(cdef.r)) or 0
end
local function closeCrestOverlays()
    local hud = getGameHud()
    if not hud then return end
    for _, nm in ipairs({ "CrestRoll", "CrestResult" }) do
        local ov = hud:FindFirstChild(nm)
        if ov then ov:Destroy() end
    end
end
local function resolvePendingCrest(d, targetR)
    local pend = d.crestPending
    if type(pend) == "table" and pend.k and pend.c then
        local newR = crestRarityOf(pend.c)
        local oldR = crestRarityOf(Crests.Of and Crests.Of(d, pend.k))
        local act = (newR > oldR or (newR >= targetR and oldR < targetR)) and "replace" or "keep"
        local r = invoke("Crest", act)
        if r and r.ok then d.crestPending = nil end
        closeCrestOverlays()
        task.wait(0.12)
        return getData()
    end
    return d
end
local function getTeamCrestProgress(d, targetR)
    local team = d.team or {}
    local countSlots = math.min(4, #team)
    local doneSlots = 0
    for i = 1, countSlots do
        local fid = team[i]
        local cid = fid and Crests.Of and Crests.Of(d, fid)
        if crestRarityOf(cid) >= targetR then doneSlots += 1 end
    end
    return doneSlots, countSlots
end
local function stepAutoCrests()
    if not cfg.AUTO_CREST then return end
    local targetR = math.clamp(math.floor(tonumber(cfg.CREST_TARGET_RARITY) or 3), 1, 5)
    local d = resolvePendingCrest(getData(), targetR)
    local doneSlots, countSlots = getTeamCrestProgress(d, targetR)
    if countSlots >= 4 and doneSlots >= 4 then
        cfg.AUTO_CREST = false
        if uiSyncCallbacks.refreshCrestUI then pcall(uiSyncCallbacks.refreshCrestUI) end
        saveConfig()
        setDoing(string.format("Auto Crests ครบ 4/4 (%s+) -> AUTO OFF", CREST_RARITY_NAMES[targetR] or "TARGET"))
        return
    end
    local cost = tonumber(Crests.RollCost) or 1
    if (tonumber(d.crestTokens) or 0) < cost then return end
    local team = d.team or {}
    for i = 1, math.min(4, #team) do
        local fid = team[i]
        local curR = crestRarityOf(fid and Crests.Of and Crests.Of(d, fid))
        if fid and curR < targetR then
            local uName = string.upper(tostring((Defs.Chars[fid] and Defs.Chars[fid].name) or fid))
            for _ = 1, 12 do
                if not running or cfg.PAUSED or not cfg.AUTO_CREST then return end
                d = resolvePendingCrest(getData(), targetR)
                curR = crestRarityOf(Crests.Of and Crests.Of(d, fid))
                if curR >= targetR or (tonumber(d.crestTokens) or 0) < cost then break end
                setDoing(string.format("rolling Crest %s -> %s+ (%d tokens)", uName, CREST_RARITY_NAMES[targetR], tonumber(d.crestTokens) or 0))
                local res = (targetR >= 2) and invoke("Crest", "auto", { fid, targetR }) or invoke("Crest", "roll", fid)
                if res and res.ok and type(res.res) == "table" then
                    local rr = res.res
                    if rr.pending then
                        local rolledR = crestRarityOf(rr.crest)
                        invoke("Crest", (rolledR >= targetR or rolledR > curR) and "replace" or "keep")
                    end
                    closeCrestOverlays()
                    task.wait(0.18)
                    if rr.hit or rr.out then break end
                else
                    d = resolvePendingCrest(getData(), targetR)
                    break
                end
            end
            break
        end
    end
    d = resolvePendingCrest(getData(), targetR)
    doneSlots, countSlots = getTeamCrestProgress(d, targetR)
    if countSlots >= 4 and doneSlots >= 4 then
        cfg.AUTO_CREST = false
        if uiSyncCallbacks.refreshCrestUI then pcall(uiSyncCallbacks.refreshCrestUI) end
        saveConfig()
        setDoing(string.format("Auto Crests ครบ 4/4 (%s+) -> AUTO OFF", CREST_RARITY_NAMES[targetR] or "TARGET"))
    end
end
local function stepAutoGear()
    local d = getData()
    local team = d.team or {}
    local gearBag = d.gear
    if #team == 0 or type(gearBag) ~= "table" then return end
    if cfg.AUTO_GEAR then
        local allPieces = {}
        for gid, g in pairs(gearBag) do
            if type(g) == "table" and g.t then table.insert(allPieces, { id = gid, g = g, t = g.t, score = scoreGear(g) }) end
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
        local minGemFloor = activeGemKeepFloor(d)
        for _, fid in ipairs(d.team or {}) do
            local worn = d.equip and d.equip[fid]
            if type(worn) == "table" then
                for slot = 1, (Meta.GearSlots or 2) do
                    local gid = worn[slot]
                    local piece = gid and gearBag[gid]
                    while running and cfg.AUTO_GEAR_UPGRADE and piece and (tonumber(piece.l) or 0) < maxLv do
                        local okC, cost = pcall(Meta.UpgradeCost, piece)
                        local gems = tonumber(d.gems) or 0
                        if not okC or not cost or (gems - cost) < minGemFloor then break end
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
local function stepAutoSellGear()
    if not cfg.AUTO_SELL_GEAR then return end
    if os.clock() - state.lastSellGearAt < 4 then return end
    state.lastSellGearAt = os.clock()
    local d = getData()
    local gearBag = d.gear
    if type(gearBag) ~= "table" then return end
    local rarMap = type(cfg.SELL_RARITIES) == "table" and cfg.SELL_RARITIES or {}
    local grdMap = type(cfg.SELL_GRADES) == "table" and cfg.SELL_GRADES or {}
    local toSell = {}
    for gid, piece in pairs(gearBag) do
        if type(piece) == "table" and not piece.lk then
            local okW, wearer = pcall(Meta.Wearer, d, gid)
            local isWorn = okW and wearer ~= nil
            if not isWorn then
                local rKey = tostring(tonumber(piece.r) or 1)
                if rarMap[rKey] == true then
                    local okG, gInfo = pcall(Equip.Grade, piece)
                    local gId = tostring((okG and gInfo and gInfo.id) or "D")
                    if grdMap[gId] == true then table.insert(toSell, gid) end
                end
            end
        end
    end
    if #toSell > 0 then
        setDoing(string.format("auto selling %d gear pieces", #toSell))
        invoke("Gear", "salvagemany", toSell)
        task.wait(0.2)
    end
end
local function stepAutoTaiyaki()
    if not cfg.AUTO_TAIYAKI then return end
    if os.clock() - state.lastTaiyakiAt < 6 then return end
    state.lastTaiyakiAt = os.clock()
    local d = getData()
    local maxTime = tonumber(Ramen.MaxTime) or 18000 -- 5 hours (18,000s)
    local dur = tonumber(Ramen.Duration) or 3600     -- 1 hour per Taiyaki (3,600s)
    local topUpThreshold = maxTime - dur             -- 14,400s (4h): whenever <= 4h, +1 Taiyaki stacks cleanly up to 5h!
    local okM, curMeal, leftSec = pcall(Ramen.Meal, d)
    if not okM then curMeal, leftSec = nil, 0 end
    leftSec = tonumber(leftSec) or 0
    local isTaiyaki = (type(curMeal) == "table" and curMeal.id == "taiyaki")
    -- If Cosmic Parfait (+25% gems) is currently active, let it run until it finishes rather than overwriting a stronger gem buff
    if type(curMeal) == "table" and curMeal.id == "parfait" and leftSec > 0 then return end
    if isTaiyaki and leftSec > topUpThreshold then
        return -- Already stacked > 4h (up to 5h)
    end
    local slotsNeeded = isTaiyaki and math.max(1, math.floor((maxTime - leftSec) / dur)) or math.floor(maxTime / dur)
    local inBag = (Ramen.Food and Ramen.Food(d, "taiyaki")) or 0
    if inBag < slotsNeeded and Ramen.MaxCook then
        local canCook = tonumber(Ramen.MaxCook(d, "taiyaki")) or 0
        if canCook > 0 then
            local cookQty = math.min(canCook, slotsNeeded - inBag)
            if cookQty > 0 then
                setDoing(string.format("cooking %dx Taiyaki (+10%% gems)", cookQty))
                local res = invoke("Ramen", "cook", "taiyaki", cookQty)
                if res and res.ok then
                    task.wait(0.25)
                    d = getData()
                    inBag = (Ramen.Food and Ramen.Food(d, "taiyaki")) or 0
                end
            end
        end
    end
    -- Eat Taiyaki repeatedly until stacked to 5 hours (or bag runs out)
    local guard = 0
    while running and cfg.AUTO_TAIYAKI and inBag > 0 and guard < 6 do
        guard += 1
        okM, curMeal, leftSec = pcall(Ramen.Meal, d)
        leftSec = (okM and tonumber(leftSec)) or 0
        isTaiyaki = (okM and type(curMeal) == "table" and curMeal.id == "taiyaki")
        if isTaiyaki and leftSec > topUpThreshold then break end
        local needReplace = (okM and type(curMeal) == "table" and curMeal.id ~= "taiyaki" and leftSec > 0)
        setDoing(string.format("eating Taiyaki -> stack 5h (%s)", Ramen.TimeText and Ramen.TimeText(leftSec) or tostring(leftSec)))
        local res = invoke("Ramen", "eat", "taiyaki", needReplace)
        if res and res.ok then
            task.wait(0.25)
            d = getData()
            inBag = (Ramen.Food and Ramen.Food(d, "taiyaki")) or 0
        else
            break
        end
    end
end
-- 6 & 7. Battle Mode Controller: Standalone Raid OR Story <-> Infinite Loop
local DIFF_PROG_KEYS = { [1] = "story", [2] = "storyHard", [3] = "storyNight", [4] = "storyAbyss", }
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
                if stars <= 0 and stg > sessionCleared then return stg, diff end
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
    if os.clock() - (state.lastStoryStartAt or 0) < 4 then return end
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
-- 9. NAREE DIWA Pixel UI (Matching Reference Layout & Real In-Game Sprites)
local PIXEL_FONT = (typeof(UIKit.FONT) == "EnumItem" and UIKit.FONT) or Enum.Font.Arcade
local COL = { bg     = Color3.fromRGB(16, 17, 22), panel  = Color3.fromRGB(24, 25, 32), card   = Color3.fromRGB(18, 19, 25),
    header = Color3.fromRGB(54, 32, 20), border = Color3.fromRGB(62, 65, 80), gold   = Color3.fromRGB(255, 205, 65),
    cyan   = Color3.fromRGB(85, 225, 255), green  = Color3.fromRGB(85, 235, 110), orange = Color3.fromRGB(255, 155, 45),
    purple = Color3.fromRGB(175, 80, 255), pink   = Color3.fromRGB(255, 110, 195), red    = Color3.fromRGB(210, 60, 65),
    blue   = Color3.fromRGB(65, 110, 190), grey   = Color3.fromRGB(72, 74, 86), dim    = Color3.fromRGB(150, 155, 172),
    white  = Color3.fromRGB(244, 245, 250), }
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
    return mk("UIStroke", { Color = color or COL.border, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, }, parent)
end
local THAI_FONT = Enum.Font.GothamBold
local function hasThaiText(s)
    return type(s) == "string" and string.find(s, "\224\184") ~= nil or (type(s) == "string" and string.find(s, "\224\185") ~= nil)
end
local function mkLabel(parent, text, size, color, xAlign)
    local baseZ = (parent and parent:IsA("GuiObject") and parent.ZIndex or 20) + 2
    local isThai = hasThaiText(text)
    local lbl = mk("TextLabel", { BackgroundTransparency = 1, Text = text or "", Font = isThai and THAI_FONT or PIXEL_FONT,
        TextSize = (size or 13) + (isThai and 4 or 2), TextColor3 = color or COL.white,
        TextXAlignment = xAlign or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = baseZ, }, parent)
    mk("UIStroke", { Color = Color3.fromRGB(8, 8, 12), Thickness = 1.6 }, lbl)
    -- Auto-switch font if .Text is dynamically changed to Thai later
    lbl:GetPropertyChangedSignal("Text"):Connect(function()
        local nowThai = hasThaiText(lbl.Text)
        local targetFont = nowThai and THAI_FONT or PIXEL_FONT
        if lbl.Font ~= targetFont then lbl.Font = targetFont end
    end)
    return lbl
end
local function mkButton(parent, props)
    local baseZ = (parent and parent:IsA("GuiObject") and parent.ZIndex or 20) + 2
    local isThai = hasThaiText(props.Text)
    props.Font = isThai and THAI_FONT or PIXEL_FONT
    props.AutoButtonColor = true
    if props.TextSize then props.TextSize = props.TextSize + (isThai and 4 or 2) end
    if props.ZIndex == nil then props.ZIndex = baseZ end
    local b = mk("TextButton", props, parent)
    mk("UIStroke", { Color = Color3.fromRGB(8, 8, 12), Thickness = 1.3 }, b)
    return b
end
local function putGameIcon(parent, iconKey, sizePx, posUDim2, zIdx)
    local useZ = zIdx or ((parent and parent:IsA("GuiObject") and parent.ZIndex or 20) + 2)
    local ok, res = pcall(function()
        local id = Assets.Id(iconKey)
        if type(id) == "string" and #id > 0 then
            return mk("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(sizePx, sizePx), Position = posUDim2,
                Image = id, ScaleType = Enum.ScaleType.Fit, ResampleMode = Enum.ResamplerMode.Pixelated, ZIndex = useZ, }, parent)
        end
        return UIKit.icon(iconKey, parent, sizePx, posUDim2, useZ)
    end)
    return ok and res or nil
end
-- Responsive Window + UIScale + Floating Mini Pill (PC / Mobile / MuMu12 / LDPlayer)
local UserInputService = game:GetService("UserInputService")
local PORTRAIT_W, PORTRAIT_H = 516, 656
local LANDSCAPE_W, LANDSCAPE_H = 840, 444
local function isLandscapeActive()
    if cfg.UI_LAYOUT == "LANDSCAPE" then return true end
    if cfg.UI_LAYOUT == "PORTRAIT" then return false end
    -- AUTO: use Landscape automatically on touch devices or low-height emulator screens (MuMu12 / LDPlayer)
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    return UserInputService.TouchEnabled or (vp.Y <= 740 and vp.X > vp.Y)
end
local win = mk("Frame", { Name = "Window", Size = UDim2.fromOffset(PORTRAIT_W, PORTRAIT_H), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = COL.bg, BorderSizePixel = 0, Active = true, }, gui)
addStroke(win, Color3.fromRGB(8, 8, 12), 3)
local winScale = mk("UIScale", { Scale = 1 }, win)
-- Floating Mini Pill when minimized (super convenient on Mobile / Emulator)
local miniPill = mkButton(gui, {
    Name = "MiniPill", Size = UDim2.fromOffset(186, 38), Position = UDim2.new(0.5, -93, 0, 10), BackgroundColor3 = COL.header,
    Text = "NAREE DIWA [เปิด]", TextSize = 13, TextColor3 = COL.gold, BorderSizePixel = 0, Visible = false, })
addStroke(miniPill, COL.gold, 2)
local function attachDrag(handleObj, targetObj, getScaleFn)
    local dragging, dragStart, startPos = false, nil, nil
    handleObj.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = targetObj.Position
        end
    end)
    handleObj.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    table.insert(connections, UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            targetObj.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end))
end
attachDrag(miniPill, miniPill)
local innerBorder = mk("Frame", { Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, }, win)
addStroke(innerBorder, COL.border, 1)
-- Drag logic via Header
local header = mk("Frame", { Name = "Header", Size = UDim2.new(1, -6, 0, 40),
    Position = UDim2.fromOffset(3, 3), BackgroundColor3 = COL.header, BorderSizePixel = 0, Active = true, }, win)
addStroke(header, COL.border, 1)
attachDrag(header, win)
-- Header Icon + "NAREE DIWA" + Layout Toggle + Zoom (- / % / +) + Minimize
local hdrSpriteHolder = mk("Frame", {
    Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(8, 7), BackgroundTransparency = 1, ClipsDescendants = true, }, header)
pcall(function()
    PetsUI.Image(hdrSpriteHolder, "pet_fox", { Size = UDim2.fromScale(1, 1), ZIndex = hdrSpriteHolder.ZIndex + 2 })
end)
local titleLbl = mkLabel(header, "NAREE DIWA", 16, COL.gold, Enum.TextXAlignment.Left)
titleLbl.Size, titleLbl.Position = UDim2.fromOffset(180, 40), UDim2.fromOffset(38, 0)
local layoutToggleBtn = mkButton(header, { Size = UDim2.fromOffset(82, 28), Position = UDim2.new(1, -222, 0.5, -14),
    BackgroundColor3 = COL.blue, Text = "แนวนอน", TextSize = 11, TextColor3 = COL.white, BorderSizePixel = 0, })
addStroke(layoutToggleBtn, COL.border, 1)
local zoomMinusBtn = mkButton(header, {
    Size = UDim2.fromOffset(26, 28), Position = UDim2.new(1, -134, 0.5, -14), BackgroundColor3 = COL.panel, Text = "-",
    TextSize = 14, TextColor3 = COL.white, BorderSizePixel = 0, })
addStroke(zoomMinusBtn, COL.border, 1)
local zoomValLbl = mkLabel(header, "100%", 11, COL.cyan, Enum.TextXAlignment.Center)
zoomValLbl.Size, zoomValLbl.Position = UDim2.fromOffset(44, 28), UDim2.new(1, -107, 0.5, -14)
local zoomPlusBtn = mkButton(header, {
    Size = UDim2.fromOffset(26, 28), Position = UDim2.new(1, -62, 0.5, -14), BackgroundColor3 = COL.panel, Text = "+", TextSize = 14,
    TextColor3 = COL.white, BorderSizePixel = 0, })
addStroke(zoomPlusBtn, COL.border, 1)
local minBtn = mkButton(header, {
    Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -32, 0.5, -14), BackgroundColor3 = COL.panel, Text = "_", TextSize = 14,
    TextColor3 = COL.gold, BorderSizePixel = 0, })
addStroke(minBtn, COL.border, 1)
local body = mk("Frame", { Name = "Body", Size = UDim2.new(1, -20, 1, -54), Position = UDim2.fromOffset(10, 48), BackgroundTransparency = 1,
}, win)
local function setMinimized(isMin)
    state.minimized = isMin
    win.Visible = not isMin
    miniPill.Visible = isMin
end
minBtn.Activated:Connect(function() setMinimized(true) end)
miniPill.Activated:Connect(function() setMinimized(false) end)
-- PAGE 1: MAIN DASHBOARD
local mainPage = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, body)
local plrNameLbl = mkLabel(mainPage, LocalPlayer.Name, 15, COL.white, Enum.TextXAlignment.Left)
plrNameLbl.Size, plrNameLbl.Position = UDim2.new(0.65, 0, 0, 20), UDim2.fromOffset(2, 0)
local plrLvLbl = mkLabel(mainPage, "LV 1", 15, COL.green, Enum.TextXAlignment.Right)
plrLvLbl.Size, plrLvLbl.Position = UDim2.new(0.35, -2, 0, 20), UDim2.new(0.65, 0, 0, 0)
local xpBarBg = mk("Frame", { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 23), BackgroundColor3 = Color3.fromRGB(14, 16, 14),
    BorderSizePixel = 0, }, mainPage)
addStroke(xpBarBg, Color3.fromRGB(10, 10, 12), 2)
local xpSegs = {}
for i = 1, 18 do
    xpSegs[i] = mk("Frame", { Size = UDim2.new(1 / 18, -2, 1, -4), Position = UDim2.new((i - 1) / 18, 1, 0, 2),
        BackgroundColor3 = Color3.fromRGB(45, 58, 36), BorderSizePixel = 0, }, xpBarBg)
end
local xpValLbl = mkLabel(mainPage, "0 / 0 XP", 12, COL.green, Enum.TextXAlignment.Center)
xpValLbl.Size, xpValLbl.Position = UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 40)
-- 6 Resource Cards (GEMS, ORE, CREST, SCROLL, EGGS, RED GUN)
local resRow = mk("Frame", { Size = UDim2.new(1, 0, 0, 86), Position = UDim2.fromOffset(0, 60), BackgroundTransparency = 1, }, mainPage)
local RES_DEFS = { { key = "gems",   label = "GEMS",    icon = "i_gem",     color = COL.cyan },
    { key = "ore",    label = "ORE",     icon = "h_ore",     color = COL.orange },
    { key = "crest",  label = "CREST",   icon = "i_token",   color = COL.gold },
    { key = "scroll", label = "SCROLL",  icon = "xs_medium", color = COL.dim },
    { key = "eggs",   label = "EGGS",    icon = "i_pets",    color = COL.green },
    { key = "redgun", label = "RED GUN", icon = "eq_rd_maw", color = COL.red }, }
local resValueLabels = {}
for i, rd in ipairs(RES_DEFS) do
    local card = mk("Frame", { Size = UDim2.new(1 / 6, -4, 1, 0), Position = UDim2.new((i - 1) / 6, 2, 0, 0),
        BackgroundColor3 = COL.panel, BorderSizePixel = 0, }, resRow)
    addStroke(card, COL.border, 1)
    putGameIcon(card, rd.icon, 28, UDim2.new(0.5, -14, 0, 7), card.ZIndex + 2)
    local vLbl = mkLabel(card, "0", 13, COL.white, Enum.TextXAlignment.Center)
    vLbl.Size, vLbl.Position = UDim2.new(1, -4, 0, 18), UDim2.fromOffset(2, 43)
    local nLbl = mkLabel(card, rd.label, 10, rd.color, Enum.TextXAlignment.Center)
    nLbl.Size, nLbl.Position = UDim2.new(1, -4, 0, 14), UDim2.fromOffset(2, 65)
    resValueLabels[rd.key] = vLbl
end
-- Mode & 13 Chapter Progress Box
local modeBox = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 100), Position = UDim2.fromOffset(0, 154), BackgroundColor3 = COL.card, BorderSizePixel = 0, }, mainPage)
addStroke(modeBox, COL.border, 1)
local modeTitleLbl = mkLabel(modeBox, "INFINITE MODE", 15, COL.cyan, Enum.TextXAlignment.Left)
modeTitleLbl.Size, modeTitleLbl.Position = UDim2.new(1, -16, 0, 22), UDim2.fromOffset(8, 6)
local bestWaveLbl = mkLabel(modeBox, "BEST WAVE 1", 12, COL.white, Enum.TextXAlignment.Left)
bestWaveLbl.Size, bestWaveLbl.Position = UDim2.new(0.6, 0, 0, 18), UDim2.fromOffset(8, 28)
local curWaveLbl = mkLabel(modeBox, "WAVE 1", 13, COL.cyan, Enum.TextXAlignment.Left)
curWaveLbl.Size, curWaveLbl.Position = UDim2.new(0.55, 0, 0, 18), UDim2.fromOffset(8, 48)
local teamPwrLbl = mkLabel(modeBox, "PWR 0", 13, COL.orange, Enum.TextXAlignment.Right)
teamPwrLbl.Size, teamPwrLbl.Position = UDim2.new(0.45, -8, 0, 18), UDim2.new(0.55, 0, 0, 48)
local chapRow = mk("Frame", { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 73), BackgroundTransparency = 1, }, modeBox)
local chapBlocks = {}
for i = 1, 13 do
    local blk = mk("Frame", { Size = UDim2.new(1 / 13, -3, 1, 0), Position = UDim2.new((i - 1) / 13, 1, 0, 0),
        BackgroundColor3 = Color3.fromRGB(52, 54, 66), BorderSizePixel = 0, }, chapRow)
    local num = mkLabel(blk, tostring(i), 10, COL.white, Enum.TextXAlignment.Center)
    num.Size = UDim2.fromScale(1, 1)
    chapBlocks[i] = blk
end
-- TEAM Section (4 Fighters + 1 Pet)
local teamHdrLbl = mkLabel(mainPage, "TEAM", 13, COL.gold, Enum.TextXAlignment.Left)
teamHdrLbl.Size, teamHdrLbl.Position = UDim2.fromOffset(120, 18), UDim2.fromOffset(2, 262)
local mythicStatusLbl = mkLabel(mainPage, "MYTHIC 0/4", 11, COL.pink, Enum.TextXAlignment.Right)
mythicStatusLbl.Size, mythicStatusLbl.Position = UDim2.fromOffset(360, 18), UDim2.new(1, -362, 0, 262)
local teamRow = mk("Frame", { Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromOffset(0, 283), BackgroundTransparency = 1, }, mainPage)
local teamCards = {}
for i = 1, 5 do
    local c = mk("Frame", { Size = UDim2.new(0.2, -4, 1, 0), Position = UDim2.new((i - 1) * 0.2, 2, 0, 0),
        BackgroundColor3 = COL.panel, BorderSizePixel = 0, }, teamRow)
    addStroke(c, COL.border, 1)
    local topL = mkLabel(c, "-", 10, COL.white, Enum.TextXAlignment.Center)
    topL.Size, topL.Position = UDim2.new(1, -6, 0, 18), UDim2.fromOffset(3, 6)
    local midL = mkLabel(c, i == 5 and "PET" or "0/60", 13, i == 5 and COL.pink or COL.green, Enum.TextXAlignment.Center)
    midL.Size, midL.Position = UDim2.new(1, -6, 0, 20), UDim2.fromOffset(3, 27)
    local botL = mkLabel(c, "S0", 11, COL.green, Enum.TextXAlignment.Center)
    botL.Size, botL.Position = UDim2.new(1, -6, 0, 16), UDim2.fromOffset(3, 50)
    teamCards[i] = { name = topL, mid = midL, bot = botL }
end
-- NOW DOING Purple Box
local doingCard = mk("Frame", { Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromOffset(0, 365), BackgroundColor3 = Color3.fromRGB(16, 4, 24),
    BorderSizePixel = 0, }, mainPage)
addStroke(doingCard, Color3.fromRGB(120, 45, 220), 2)
local doingTitle = mkLabel(doingCard, "NOW DOING", 11, COL.pink, Enum.TextXAlignment.Left)
doingTitle.Size, doingTitle.Position = UDim2.fromOffset(140, 16), UDim2.fromOffset(10, 6)
local doingValLbl = mkLabel(doingCard, "initializing...", 13, COL.white, Enum.TextXAlignment.Left)
doingValLbl.Size, doingValLbl.Position = UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 25)
local doingTimeLbl = mkLabel(doingCard, "for 0s", 11, COL.dim, Enum.TextXAlignment.Left)
doingTimeLbl.Size, doingTimeLbl.Position = UDim2.fromOffset(140, 16), UDim2.fromOffset(10, 50)
-- Session Stats Footer
local statsCard = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 76), Position = UDim2.fromOffset(0, 447), BackgroundColor3 = COL.card, BorderSizePixel = 0, }, mainPage)
addStroke(statsCard, COL.border, 1)
local timeValLbl = mkLabel(statsCard, "TIME 00:00:00", 12, COL.white, Enum.TextXAlignment.Left)
timeValLbl.Size, timeValLbl.Position = UDim2.new(0.55, 0, 0, 18), UDim2.fromOffset(10, 7)
local gemDiffLbl = mkLabel(statsCard, "+0 GEM", 12, COL.cyan, Enum.TextXAlignment.Right)
gemDiffLbl.Size, gemDiffLbl.Position = UDim2.new(0.45, -10, 0, 18), UDim2.new(0.55, 0, 0, 7)
local wlValLbl = mkLabel(statsCard, "W 0   L 0", 12, COL.green, Enum.TextXAlignment.Left)
wlValLbl.Size, wlValLbl.Position = UDim2.new(0.55, 0, 0, 18), UDim2.fromOffset(10, 29)
local bestWShortLbl = mkLabel(statsCard, "BEST W1", 12, COL.orange, Enum.TextXAlignment.Right)
bestWShortLbl.Size, bestWShortLbl.Position = UDim2.new(0.45, -10, 0, 18), UDim2.new(0.55, 0, 0, 29)
local gemRateLbl = mkLabel(statsCard, "0 gem/hr  -  run 00:00:00", 11, COL.dim, Enum.TextXAlignment.Left)
gemRateLbl.Size, gemRateLbl.Position = UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 52)
-- Bottom 3 Buttons Container: ตั้งค่า | ไอเท็ม | หยุดสคริปต์
local bottomBtnRow = mk("Frame", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 1, -44), BackgroundTransparency = 1, }, mainPage)
local btnOpenSettings = mkButton(bottomBtnRow, {
    Size = UDim2.new(1 / 3, -4, 1, 0), Position = UDim2.new(0, 0, 0, 0), BackgroundColor3 = COL.grey, Text = "ตั้งค่า",
    TextSize = 15, TextColor3 = COL.white, BorderSizePixel = 0, })
addStroke(btnOpenSettings, COL.border, 1)
local btnOpenItems = mkButton(bottomBtnRow, {
    Size = UDim2.new(1 / 3, -4, 1, 0), Position = UDim2.new(1 / 3, 2, 0, 0), BackgroundColor3 = COL.blue, Text = "ไอเท็ม",
    TextSize = 15, TextColor3 = COL.white, BorderSizePixel = 0, })
addStroke(btnOpenItems, COL.border, 1)
local btnStopScript = mkButton(bottomBtnRow, {
    Size = UDim2.new(1 / 3, -4, 1, 0), Position = UDim2.new(2 / 3, 4, 0, 0), BackgroundColor3 = COL.red, Text = "หยุดสคริปต์",
    TextSize = 15, TextColor3 = COL.white, BorderSizePixel = 0, })
addStroke(btnStopScript, COL.border, 1)
-- Landscape Right-Side Quick Info & Shortcut Box (Mobile / Emulator Friendly)
local quickBox = mk("Frame", { Size = UDim2.new(0.495, 0, 0, 138), Position = UDim2.new(0.505, 0, 0, 248), BackgroundColor3 = COL.card,
    BorderSizePixel = 0, Visible = false, }, mainPage)
addStroke(quickBox, COL.border, 1)
local quickInfoLbl = mkLabel(quickBox, "SPEED 2X  |  ROLL 10X", 13, COL.gold, Enum.TextXAlignment.Left)
quickInfoLbl.Size, quickInfoLbl.Position = UDim2.new(1, -16, 0, 24), UDim2.fromOffset(10, 6)
local qBtnFarm = mkButton(quickBox, {
    Size = UDim2.new(0.5, -10, 0, 44), Position = UDim2.new(0, 8, 0, 36), BackgroundColor3 = COL.panel, Text = "สลับโหมดฟาร์ม",
    TextSize = 13, TextColor3 = COL.cyan, BorderSizePixel = 0, })
addStroke(qBtnFarm, COL.border, 1)
local qBtnRaid = mkButton(quickBox, {
    Size = UDim2.new(0.5, -10, 0, 44), Position = UDim2.new(0.5, 2, 0, 36), BackgroundColor3 = COL.panel, Text = "RAID: OFF",
    TextSize = 13, TextColor3 = COL.orange, BorderSizePixel = 0, })
addStroke(qBtnRaid, COL.border, 1)
local qBtnRollBatch = mkButton(quickBox, {
    Size = UDim2.new(0.5, -10, 0, 44), Position = UDim2.new(0, 8, 0, 86), BackgroundColor3 = COL.panel, Text = "สุ่ม: 10x",
    TextSize = 13, TextColor3 = COL.pink, BorderSizePixel = 0, })
addStroke(qBtnRollBatch, COL.border, 1)
local qBtnHide = mkButton(quickBox, {
    Size = UDim2.new(0.5, -10, 0, 44), Position = UDim2.new(0.5, 2, 0, 86), BackgroundColor3 = COL.header, Text = "พับเก็บหน้าต่าง",
    TextSize = 13, TextColor3 = COL.gold, BorderSizePixel = 0, })
addStroke(qBtnHide, COL.gold, 1)
qBtnHide.Activated:Connect(function() setMinimized(true) end)
-- Dynamic Layout Engine: switches seamlessly between LANDSCAPE (แนวนอน) & PORTRAIT (แนวตั้ง) + Auto Fit Screen
local function applyWindowScaleAndLayout()
    local land = isLandscapeActive()
    local targetW = land and LANDSCAPE_W or PORTRAIT_W
    local targetH = land and LANDSCAPE_H or PORTRAIT_H
    win.Size = UDim2.fromOffset(targetW, targetH)
    layoutToggleBtn.Text = land and "แนวตั้ง" or "แนวนอน"
    layoutToggleBtn.BackgroundColor3 = land and COL.purple or COL.blue
    local userPct = math.clamp(tonumber(cfg.UI_SCALE) or 100, 65, 140)
    cfg.UI_SCALE = userPct
    zoomValLbl.Text = tostring(math.floor(userPct)) .. "%"
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local fitX = (vp.X * 0.95) / targetW
    local fitY = (vp.Y * 0.92) / targetH
    local autoFit = math.min(1, fitX, fitY)
    winScale.Scale = math.clamp(autoFit * (userPct / 100), 0.42, 1.45)
    if land then
        -- 2-Column Horizontal Layout (ideal for Mobile / MuMu12 / LDPlayer)
        plrNameLbl.Size, plrNameLbl.Position = UDim2.new(0.32, 0, 0, 22), UDim2.fromOffset(2, 0)
        plrLvLbl.Size, plrLvLbl.Position = UDim2.new(0.165, -2, 0, 22), UDim2.new(0.32, 0, 0, 0)
        xpBarBg.Size, xpBarBg.Position = UDim2.new(0.485, 0, 0, 14), UDim2.fromOffset(0, 24)
        xpValLbl.Size, xpValLbl.Position = UDim2.new(0.485, 0, 0, 16), UDim2.fromOffset(0, 40)
        resRow.Size, resRow.Position = UDim2.new(0.485, 0, 0, 86), UDim2.fromOffset(0, 60)
        doingCard.Size, doingCard.Position = UDim2.new(0.485, 0, 0, 84), UDim2.fromOffset(0, 152)
        statsCard.Size, statsCard.Position = UDim2.new(0.485, 0, 0, 84), UDim2.fromOffset(0, 242)
        bottomBtnRow.Size, bottomBtnRow.Position = UDim2.new(0.485, 0, 0, 46), UDim2.new(0, 0, 1, -46)
        modeBox.Size, modeBox.Position = UDim2.new(0.495, 0, 0, 108), UDim2.new(0.505, 0, 0, 0)
        teamHdrLbl.Position = UDim2.new(0.505, 2, 0, 116)
        mythicStatusLbl.Size, mythicStatusLbl.Position = UDim2.new(0.495, -62, 0, 20), UDim2.new(0.505, 60, 0, 116)
        teamRow.Size, teamRow.Position = UDim2.new(0.495, 0, 0, 96), UDim2.new(0.505, 0, 0, 140)
        quickBox.Visible = true
    else
        -- Classic Portrait Layout
        plrNameLbl.Size, plrNameLbl.Position = UDim2.new(0.65, 0, 0, 22), UDim2.fromOffset(2, 0)
        plrLvLbl.Size, plrLvLbl.Position = UDim2.new(0.35, -2, 0, 22), UDim2.new(0.65, 0, 0, 0)
        xpBarBg.Size, xpBarBg.Position = UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 24)
        xpValLbl.Size, xpValLbl.Position = UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 41)
        resRow.Size, resRow.Position = UDim2.new(1, 0, 0, 88), UDim2.fromOffset(0, 62)
        modeBox.Size, modeBox.Position = UDim2.new(1, 0, 0, 104), UDim2.fromOffset(0, 158)
        teamHdrLbl.Position = UDim2.fromOffset(2, 270)
        mythicStatusLbl.Size, mythicStatusLbl.Position = UDim2.new(1, -68, 0, 20), UDim2.fromOffset(66, 270)
        teamRow.Size, teamRow.Position = UDim2.new(1, 0, 0, 82), UDim2.fromOffset(0, 294)
        doingCard.Size, doingCard.Position = UDim2.new(1, 0, 0, 80), UDim2.fromOffset(0, 384)
        statsCard.Size, statsCard.Position = UDim2.new(1, 0, 0, 82), UDim2.fromOffset(0, 472)
        bottomBtnRow.Size, bottomBtnRow.Position = UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 1, -44)
        quickBox.Visible = false
    end
end
layoutToggleBtn.Activated:Connect(function()
    cfg.UI_LAYOUT = isLandscapeActive() and "PORTRAIT" or "LANDSCAPE"
    applyWindowScaleAndLayout()
    saveConfig()
end)
zoomMinusBtn.Activated:Connect(function()
    cfg.UI_SCALE = math.max(65, (tonumber(cfg.UI_SCALE) or 100) - 10)
    applyWindowScaleAndLayout()
    saveConfig()
end)
zoomPlusBtn.Activated:Connect(function()
    cfg.UI_SCALE = math.min(140, (tonumber(cfg.UI_SCALE) or 100) + 10)
    applyWindowScaleAndLayout()
    saveConfig()
end)
if workspace.CurrentCamera then
    table.insert(connections, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyWindowScaleAndLayout))
end
applyWindowScaleAndLayout()
-- PAGE 2: INVENTORY VIEWER (ITEMS / CHARS / GEAR / PETS)
local itemsPage = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)
local invCountTitle = mkLabel(itemsPage, "ITEMS  (0)", 15, COL.gold, Enum.TextXAlignment.Left)
invCountTitle.Size, invCountTitle.Position = UDim2.fromOffset(260, 26), UDim2.fromOffset(2, 0)
local btnBackFromItems = mkButton(itemsPage, {
    Size = UDim2.fromOffset(92, 26), Position = UDim2.new(1, -92, 0, 0), BackgroundColor3 = COL.red, Text = "กลับ", TextSize = 14,
    TextColor3 = COL.white, BorderSizePixel = 0, })
addStroke(btnBackFromItems, COL.border, 1)
local invTabs = {}
for idx, tabName in ipairs({ "ITEMS", "CHARS", "GEAR", "PETS" }) do
    local b = mkButton(itemsPage, { Size = UDim2.new(0.25, -4, 0, 30), Position = UDim2.new((idx - 1) * 0.25, 2, 0, 32),
        BackgroundColor3 = tabName == "ITEMS" and Color3.fromRGB(150, 120, 36) or COL.grey, Text = tabName,
        TextSize = 13, TextColor3 = COL.white, BorderSizePixel = 0, })
    addStroke(b, COL.border, 1)
    invTabs[tabName] = b
end
local searchInput = mk("TextBox", { Size = UDim2.new(1, -4, 0, 28), Position = UDim2.fromOffset(2, 68), BackgroundColor3 = COL.card,
    PlaceholderText = "ค้นหาไอเท็ม / ตัวละคร / gear / pet ...", PlaceholderColor3 = COL.dim, Text = "",
    Font = PIXEL_FONT, TextSize = 12, TextColor3 = COL.white,
    TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, BorderSizePixel = 0, }, itemsPage)
addStroke(searchInput, COL.border, 1)
mk("UIPadding", { PaddingLeft = UDim.new(0, 10) }, searchInput)
local invGridScroll = mk("ScrollingFrame", { Size = UDim2.new(1, -4, 1, -104),
    Position = UDim2.fromOffset(2, 102), BackgroundColor3 = Color3.fromRGB(10, 11, 15), BorderSizePixel = 0,
    ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0), }, itemsPage)
addStroke(invGridScroll, COL.border, 1)
mk("UIGridLayout", { CellSize = UDim2.fromOffset(92, 118), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder,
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
                table.insert(list, { kind = "map", icon = "map_" .. mKey, name = string.upper(mKey),
                    sub = "MAP FRAGMENT", qty = tostring(fCnt), col = COL.dim, order = 10 + idx, })
            end
        end
        -- Ramen Ingredients
        local ingKeys = {}
        for k, v in pairs(d.ingr or {}) do
            if (tonumber(v) or 0) > 0 then table.insert(ingKeys, k) end
        end
        table.sort(ingKeys)
        for idx, k in ipairs(ingKeys) do
            table.insert(list, { kind = "icon", icon = "ing_" .. k, name = string.upper(k), sub = "", qty = tostring(d.ingr[k]),
                col = COL.gold, order = 100 + idx, })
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
                table.insert(list, { kind = "char", charId = cid, evo = evo, name = prefix .. string.upper(def.name or cid),
                    sub = string.format("LV%d  S%d%s", lv, tonumber(stars) or 0, evo and " EVO" or ""), qty = "",
                    col = CHAR_RARITY_COL[rar] or COL.white,
                    order = -(rar * 10000 + (teamSet[cid] and 5000 or 0) + lv * 10 + (tonumber(stars) or 0)), })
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
                    grouped[gkey] = { kind = "icon", icon = g.t, name = string.upper((gdef and gdef.name) or Meta.GearName(g) or g.t),
                        sub = lv > 0 and ("+" .. tostring(lv)) or "", count = 0, col = GEAR_RARITY_COL[rar] or COL.border,
                        order = -(rar * 1000 + lv * 10), }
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
                    grouped[pkey] = { kind = "pet", petKey = p.k, name = (isEq and "* " or "") .. string.upper((pdef and pdef.name) or p.k),
                        sub = "S" .. tostring(st), count = 0, col = PET_RARITY_COL[rar] or COL.border,
                        order = -(rar * 1000 + (isEq and 500 or 0) + st * 10), }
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
            local cell = mk("Frame", { BackgroundColor3 = COL.card, BorderSizePixel = 0, LayoutOrder = idx, }, invGridScroll)
            addStroke(cell, item.col, 1.8)
            local artBox = mk("Frame", { Size = UDim2.new(1, -8, 0, 52),
                Position = UDim2.fromOffset(4, 4), BackgroundColor3 = Color3.fromRGB(34, 34, 42), BorderSizePixel = 0, ClipsDescendants = true,
            }, cell)
            if item.kind == "char" then
                pcall(UIKit.Sprite, artBox, item.charId, item.evo, {
                    Size = UDim2.fromOffset(48, 48), Position = UDim2.new(0.5, -24, 0, 2), ZIndex = artBox.ZIndex + 2, })
            elseif item.kind == "pet" then
                pcall(PetsUI.Image, artBox, item.petKey, {
                    Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0.5, -23, 0, 3), ZIndex = artBox.ZIndex + 2, })
            elseif item.kind == "map" then
                mk("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Assets.Id(item.icon),
                    ScaleType = Enum.ScaleType.Crop, ResampleMode = Enum.ResamplerMode.Pixelated, ZIndex = artBox.ZIndex + 1, }, artBox)
            else
                putGameIcon(artBox, item.icon, 42, UDim2.new(0.5, -21, 0.5, -21), artBox.ZIndex + 2)
            end
            if item.qty and item.qty ~= "" then
                local qLbl = mkLabel(artBox, "x" .. item.qty, 11, COL.gold, Enum.TextXAlignment.Right)
                qLbl.Size, qLbl.Position = UDim2.new(1, -4, 0, 14), UDim2.new(0, 2, 1, -15)
                qLbl.ZIndex = artBox.ZIndex + 5
            end
            local nameL = mkLabel(cell, item.name, 9, item.col, Enum.TextXAlignment.Center)
            nameL.Size, nameL.Position = UDim2.new(1, -6, 0, 26), UDim2.fromOffset(3, 58)
            nameL.TextWrapped = true
            if item.sub and item.sub ~= "" then
                local subL = mkLabel(cell, item.sub, 9, COL.dim, Enum.TextXAlignment.Center)
                subL.Size, subL.Position = UDim2.new(1, -6, 0, 14), UDim2.fromOffset(3, 88)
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
-- PAGE 3: SETTINGS (All 8 Mechanics + Standalone Raid Selector)
local settingsPage = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)
local setPageTitle = mkLabel(settingsPage, "SETTINGS  (NAREE DIWA)", 15, COL.gold, Enum.TextXAlignment.Left)
setPageTitle.Size, setPageTitle.Position = UDim2.fromOffset(280, 26), UDim2.fromOffset(2, 0)
local btnBackFromSet = mkButton(settingsPage, {
    Size = UDim2.fromOffset(92, 26), Position = UDim2.new(1, -92, 0, 0), BackgroundColor3 = COL.red, Text = "กลับ", TextSize = 14,
    TextColor3 = COL.white, BorderSizePixel = 0, })
addStroke(btnBackFromSet, COL.border, 1)
local setListScroll = mk("ScrollingFrame", {
    Size = UDim2.new(1, -4, 1, -34), Position = UDim2.fromOffset(2, 32), BackgroundColor3 = COL.card, BorderSizePixel = 0,
    ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0), }, settingsPage)
addStroke(setListScroll, COL.border, 1)
mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, setListScroll)
mk("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, setListScroll)
local orderCounter = 0
local function nextOrder() orderCounter += 1 return orderCounter end
local function addSectionHeader(text, col)
    local h = mkLabel(setListScroll, text, 13, col or COL.cyan, Enum.TextXAlignment.Left)
    h.Size = UDim2.new(1, -6, 0, 24)
    h.LayoutOrder = nextOrder()
end
local function addToggleRow(cfgKey, labelText, onChange)
    local row = mkButton(setListScroll, {
        Size = UDim2.new(1, -6, 0, 38), BackgroundColor3 = COL.panel, Text = "", BorderSizePixel = 0, LayoutOrder = nextOrder(), })
    addStroke(row, COL.border, 1)
    local lbl = mkLabel(row, labelText, 12, COL.white, Enum.TextXAlignment.Left)
    lbl.Size, lbl.Position = UDim2.new(0.78, 0, 1, 0), UDim2.fromOffset(10, 0)
    local val = mkLabel(row, cfg[cfgKey] and "ON" or "OFF", 13, cfg[cfgKey] and COL.green or COL.red, Enum.TextXAlignment.Right)
    val.Size, val.Position = UDim2.new(0.22, -10, 1, 0), UDim2.new(0.78, 0, 0, 0)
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
local function addNumberInputRow(cfgKey, labelText, minVal, maxVal, accentCol)
    local row = mk("Frame", { Size = UDim2.new(1, -6, 0, 38), BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = nextOrder(),
    }, setListScroll)
    addStroke(row, COL.border, 1)
    local lbl = mkLabel(row, labelText, 12, COL.white, Enum.TextXAlignment.Left)
    lbl.Size, lbl.Position = UDim2.new(1, -146, 1, 0), UDim2.fromOffset(10, 0)
    local boxBg = mk("Frame", {
        Size = UDim2.fromOffset(126, 28), Position = UDim2.new(1, -132, 0.5, -14), BackgroundColor3 = COL.bg, BorderSizePixel = 0, }, row)
    addStroke(boxBg, accentCol or COL.gold, 1)
    local tb = mk("TextBox", { Size = UDim2.new(1, -10, 1, 0), Position = UDim2.fromOffset(5, 0), BackgroundTransparency = 1,
        Text = tostring(math.floor(tonumber(cfg[cfgKey]) or 0)), PlaceholderText = "พิมพ์ตัวเลข...", ClearTextOnFocus = false, Font = PIXEL_FONT,
        TextSize = 15, TextColor3 = accentCol or COL.gold, PlaceholderColor3 = COL.dim,
        TextXAlignment = Enum.TextXAlignment.Right, ZIndex = boxBg.ZIndex + 2, }, boxBg)
    tb.FocusLost:Connect(function()
        local raw = tostring(tb.Text or ""):gsub("[^%d]", "")
        local n = tonumber(raw)
        if n == nil then n = tonumber(cfg[cfgKey]) or minVal end
        n = math.clamp(math.floor(n), minVal, maxVal)
        cfg[cfgKey] = n
        tb.Text = tostring(n)
        saveConfig()
    end)
    return tb
end
local function addStepperInputRow(cfgKey, labelText, minVal, maxVal, accentCol)
    local row = mk("Frame", { Size = UDim2.new(1, -6, 0, 38), BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = nextOrder(),
    }, setListScroll)
    addStroke(row, COL.border, 1)
    local lbl = mkLabel(row, labelText, 12, COL.white, Enum.TextXAlignment.Left)
    lbl.Size, lbl.Position = UDim2.new(1, -150, 1, 0), UDim2.fromOffset(10, 0)
    local bMinus = mkButton(row, {
        Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -134, 0.5, -14), BackgroundColor3 = COL.grey, Text = "-",
        TextSize = 15, TextColor3 = COL.white, BorderSizePixel = 0, })
    local boxBg = mk("Frame", {
        Size = UDim2.fromOffset(64, 28), Position = UDim2.new(1, -102, 0.5, -14), BackgroundColor3 = COL.bg, BorderSizePixel = 0, }, row)
    addStroke(boxBg, COL.border, 1)
    local tb = mk("TextBox", { Size = UDim2.new(1, -6, 1, 0), Position = UDim2.fromOffset(3, 0), BackgroundTransparency = 1,
        Text = tostring(math.floor(tonumber(cfg[cfgKey]) or minVal)), ClearTextOnFocus = false, Font = PIXEL_FONT, TextSize = 15,
        TextColor3 = accentCol or COL.gold, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = boxBg.ZIndex + 2, }, boxBg)
    local bPlus = mkButton(row, { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -34, 0.5, -14),
        BackgroundColor3 = COL.grey, Text = "+", TextSize = 15, TextColor3 = COL.white, BorderSizePixel = 0, })
    local function applyVal(v)
        v = math.clamp(math.floor(tonumber(v) or minVal), minVal, maxVal)
        cfg[cfgKey] = v
        tb.Text = tostring(v)
        saveConfig()
    end
    bMinus.Activated:Connect(function() applyVal((tonumber(cfg[cfgKey]) or minVal) - 1) end)
    bPlus.Activated:Connect(function() applyVal((tonumber(cfg[cfgKey]) or minVal) + 1) end)
    tb.FocusLost:Connect(function()
        local raw = tostring(tb.Text or ""):gsub("[^%d]", "")
        applyVal(tonumber(raw) or cfg[cfgKey])
    end)
end
-- Section 0: Speed, Tutorial, Codes, Claims & Taiyaki 5h Buff
addSectionHeader("SPEED / TUTORIAL / CODES / AUTO CLAIM / TAIYAKI", COL.green)
addToggleRow("AUTO_SPEED", "ปรับความเร็วเกม 2x อัตโนมัติ (มีพาสเปิด 3x)")
addToggleRow("AUTO_SKIP_TUTORIAL", "ข้าม Tutorial + รับฟรี 10 โรลแรก")
addToggleRow("AUTO_REDEEM_CODES", "ใส่ Code อัตโนมัติ (เช็กซ้ำเมื่อเลเวลถึง)")
do
    local row = mk("Frame", { Size = UDim2.new(1, -6, 0, 36), BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = nextOrder(),
    }, setListScroll)
    addStroke(row, COL.border, 1)
    local boxBg = mk("Frame", {
        Size = UDim2.new(1, -104, 0, 26), Position = UDim2.fromOffset(8, 5), BackgroundColor3 = COL.bg, BorderSizePixel = 0, }, row)
    addStroke(boxBg, COL.border, 1)
    local codeTb = mk("TextBox", { Size = UDim2.new(1, -12, 1, 0),
        Position = UDim2.fromOffset(6, 0), BackgroundTransparency = 1, Text = tostring(cfg.CUSTOM_CODES or ""),
        PlaceholderText = "ใส่โค้ดเพิ่มเอง (คั่นด้วย , ) ...", ClearTextOnFocus = false, Font = PIXEL_FONT,
        TextSize = 11, TextColor3 = COL.white, PlaceholderColor3 = COL.dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = boxBg.ZIndex + 2,
    }, boxBg)
    local btnRedeemNow = mkButton(row, { Size = UDim2.fromOffset(84, 26), Position = UDim2.new(1, -90, 0, 5),
        BackgroundColor3 = COL.green, Text = "ใส่โค้ดเลย", TextSize = 11, TextColor3 = COL.white, BorderSizePixel = 0, })
    addStroke(btnRedeemNow, COL.border, 1)
    codeTb.FocusLost:Connect(function()
        cfg.CUSTOM_CODES = tostring(codeTb.Text or "")
        saveConfig()
    end)
    btnRedeemNow.Activated:Connect(function()
        cfg.CUSTOM_CODES = tostring(codeTb.Text or "")
        saveConfig()
        task.spawn(function() pcall(stepAutoCodes, true) end)
    end)
end
addToggleRow("AUTO_CLAIM_DAILY", "เคลม Daily Login + สุ่มฟรีรายวัน")
addToggleRow("AUTO_CLAIM_QUESTS", "เคลม Daily Quests + โบนัสเควสต์")
addToggleRow("AUTO_CLAIM_ACHIEVEMENTS", "เคลม Achievements อัตโนมัติ")
addToggleRow("AUTO_CLAIM_INDEX", "เคลมรางวัลสะสมตัวละคร (Index)")
addToggleRow("AUTO_TAIYAKI", "ทำ + กิน Taiyaki (+10% เพชร) สะสมบัฟ 5 ชม.")
-- Section: Auto Close Popups (Welcome Back / Raid Win Drops / Character Obtained)
addSectionHeader("AUTO CLOSE POP-UP (ปิดป๊อปอัปอัตโนมัติ)", COL.cyan)
addToggleRow("CLOSE_POPUP_WELCOME", "ปิด Welcome Back (พร้อมรับของออฟไลน์อัตโนมัติ)")
addToggleRow("CLOSE_POPUP_RAID_DROP", "ปิดหน้าต่างของ Drop ตอนชนะ Raid")
addToggleRow("CLOSE_POPUP_CHAR_GOT", "ปิดหน้าต่างตอนได้รับตัวละคร")
-- Section: Secret Boss Golden Sky Emperor
addSectionHeader("SECRET BOSS - GOLDEN SKY EMPEROR", COL.gold)
addToggleRow("SECRET_BOSS_ENABLED", "เปิดระบบจัดการ Secret Boss (Golden Sky Emperor)", function(isOn)
    if isOn then task.spawn(pcall, stepSecretBoss) end
end)
do
    local sbPanel = mk("Frame", { Size = UDim2.new(1, -6, 0, 56), BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = nextOrder() }, setListScroll)
    addStroke(sbPanel, COL.border, 1)
    local sbHdr = mkLabel(sbPanel, "เงื่อนไขการตี Golden Sky Emperor (เมื่อเปิด ON):", 11, COL.dim, Enum.TextXAlignment.Left)
    sbHdr.Size, sbHdr.Position = UDim2.new(1, -16, 0, 18), UDim2.fromOffset(8, 3)
    local SB_MODES = { { id = "IGNORE",       text = "ไม่ตี (ข้าม)",         col = COL.red },
        { id = "FIGHT_ALWAYS", text = "ตีทุกครั้ง",           col = COL.orange },
        { id = "FIGHT_REC",    text = "ตีเมื่อ PWR >= แนะนำ", col = COL.green }, }
    local sbBtns = {}
    local function syncSbBtns()
        local cur = tostring(cfg.SECRET_BOSS_MODE or "FIGHT_REC")
        for _, m in ipairs(SB_MODES) do
            sbBtns[m.id].BackgroundColor3 = (cur == m.id) and m.col or COL.grey
        end
    end
    for idx, m in ipairs(SB_MODES) do
        local b = mkButton(sbPanel, { Size = UDim2.new(1 / 3, -6, 0, 26), Position = UDim2.new((idx - 1) / 3, 3, 0, 24),
            BackgroundColor3 = COL.grey, Text = m.text, TextSize = 11, TextColor3 = COL.white, BorderSizePixel = 0, })
        addStroke(b, COL.border, 1)
        sbBtns[m.id] = b
        b.Activated:Connect(function()
            cfg.SECRET_BOSS_MODE = m.id
            syncSbBtns()
            saveConfig()
            if cfg.SECRET_BOSS_ENABLED then task.spawn(pcall, stepSecretBoss) end
        end)
    end
    syncSbBtns()
end
-- Section: Team, Progression & Gear (1-4, 8)
addSectionHeader("TEAM / UPGRADE / AWAKEN ORE / GEAR (ข้อ 1-4, 8)", COL.gold)
addToggleRow("AUTO_TEAM", "1. จัดทีม 2F / 1S / 1H + ตัว Focus")
addToggleRow("AUTO_SCROLL", "2. ใช้ม้วน XP อัปเลเวลทีมอัตโนมัติ")
addToggleRow("AUTO_AWAKEN", "3A. เลเวลถึงแล้ว Awaken ทันที")
addToggleRow("AUTO_AWAKEN_CRAFT_ORE", "3B. ตัวที่ใช้ Ore ให้คราฟต์ Medal แล้ว Awaken อัตโนมัติ")
addToggleRow("AUTO_DUPE", "4. ได้ตัวซ้ำอัปดาว (Dupe) ทันที")
addToggleRow("AUTO_GEAR", "8. ใส่ Gear ดีที่สุดให้ทีมเสมอ")
addToggleRow("AUTO_GEAR_UPGRADE", "8. อัปเกรด Gear ตัวในทีมอัตโนมัติ")
-- Section: Auto Crests (4 Main Team Units -> Auto ON to OFF when 4/4 complete)
addSectionHeader("AUTO CRESTS (สุ่มครบ 4 ตัวหลักในทีมแล้วปิด OFF อัตโนมัติ)", COL.purple)
local crestToggleCtrl = addToggleRow("AUTO_CREST", "เปิดสุ่ม Crest ทั้งทีม (ครบ 4 ตัวหลักปิด OFF เอง)")
local crestLiveStatusLbl
do
    local crPanel = mk("Frame", { Size = UDim2.new(1, -6, 0, 76), BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = nextOrder() }, setListScroll)
    addStroke(crPanel, COL.border, 1)
    crestLiveStatusLbl = mkLabel(crPanel, "เลือกระดับ Crest เป้าหมาย (ได้ระดับนี้หรือสูงกว่าครบ 4 ตัว -> OFF):", 11, COL.cyan, Enum.TextXAlignment.Left)
    crestLiveStatusLbl.Size, crestLiveStatusLbl.Position = UDim2.new(1, -16, 0, 18), UDim2.fromOffset(8, 4)
    local CR_OPTS = { { r = 1, name = "COMMON", col = COL.dim }, { r = 2, name = "EPIC",   col = COL.purple },
        { r = 3, name = "LEGEND", col = COL.gold }, { r = 4, name = "MYTHIC", col = COL.red }, { r = 5, name = "SECRET", col = COL.cyan }, }
    local crBtns = {}
    local function syncCrestBtns()
        local cur = math.clamp(math.floor(tonumber(cfg.CREST_TARGET_RARITY) or 3), 1, 5)
        for _, o in ipairs(CR_OPTS) do
            crBtns[o.r].BackgroundColor3 = (cur == o.r) and o.col or COL.grey
        end
    end
    for idx, o in ipairs(CR_OPTS) do
        local b = mkButton(crPanel, { Size = UDim2.new(0.2, -6, 0, 26), Position = UDim2.new((idx - 1) * 0.2, 3, 0, 26),
            BackgroundColor3 = COL.grey, Text = o.name, TextSize = 10, TextColor3 = COL.white, BorderSizePixel = 0, })
        addStroke(b, o.col, 1)
        crBtns[o.r] = b
        b.Activated:Connect(function()
            cfg.CREST_TARGET_RARITY = o.r
            syncCrestBtns()
            saveConfig()
        end)
    end
    local crHint = mkLabel(crPanel, "* ถ้าสุ่มได้ระดับสูงกว่าที่เลือก ระบบจะเก็บอันที่ดีกว่าให้อัตโนมัติ", 10, COL.dim, Enum.TextXAlignment.Left)
    crHint.Size, crHint.Position = UDim2.new(1, -16, 0, 16), UDim2.fromOffset(8, 56)
    syncCrestBtns()
    uiSyncCallbacks.refreshCrestUI = function()
        crestToggleCtrl.refresh()
        syncCrestBtns()
    end
end
-- Section: Auto Sell Gear by Rarity + Grade
addSectionHeader("AUTO SELL GEAR - เลือกระดับ & GRADE ที่จะขาย", COL.red)
addToggleRow("AUTO_SELL_GEAR", "เปิดขาย Gear อัตโนมัติ (ข้ามตัวที่ล็อก/สวมใส่)")
do
    local rarPanel = mk("Frame", { Size = UDim2.new(1, -6, 0, 82), BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = nextOrder(),
    }, setListScroll)
    addStroke(rarPanel, COL.border, 1)
    local rHdr = mkLabel(rarPanel, "เลือกระดับ (Rarity) ที่อนุญาตให้ขาย (สีเขียว = ขาย):", 11, COL.dim, Enum.TextXAlignment.Left)
    rHdr.Size, rHdr.Position = UDim2.new(1, -16, 0, 18), UDim2.fromOffset(8, 3)
    local RAR_OPTS = { { k = "1", name = "COMMON",    col = GEAR_RARITY_COL[1] }, { k = "2", name = "RARE",      col = GEAR_RARITY_COL[2] },
        { k = "3", name = "EPIC",      col = GEAR_RARITY_COL[3] }, { k = "4", name = "LEGENDARY", col = GEAR_RARITY_COL[4] },
        { k = "5", name = "MYTHIC",    col = GEAR_RARITY_COL[5] }, { k = "6", name = "LIMITED",   col = GEAR_RARITY_COL[6] }, }
    cfg.SELL_RARITIES = type(cfg.SELL_RARITIES) == "table" and cfg.SELL_RARITIES or {}
    for idx, opt in ipairs(RAR_OPTS) do
        local colIdx = (idx - 1) % 3
        local rowIdx = math.floor((idx - 1) / 3)
        local isOn = (cfg.SELL_RARITIES[opt.k] == true)
        local b = mkButton(rarPanel, { Size = UDim2.new(1 / 3, -8, 0, 24), Position = UDim2.new(colIdx / 3, 4, 0, 24 + rowIdx * 28),
            BackgroundColor3 = isOn and COL.green or COL.grey, Text = opt.name, TextSize = 11, TextColor3 = COL.white, BorderSizePixel = 0, })
        addStroke(b, opt.col, 1)
        b.Activated:Connect(function()
            cfg.SELL_RARITIES[opt.k] = not (cfg.SELL_RARITIES[opt.k] == true)
            b.BackgroundColor3 = cfg.SELL_RARITIES[opt.k] and COL.green or COL.grey
            saveConfig()
        end)
    end
    local grdPanel = mk("Frame", { Size = UDim2.new(1, -6, 0, 54), BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = nextOrder(),
    }, setListScroll)
    addStroke(grdPanel, COL.border, 1)
    local gHdr = mkLabel(grdPanel, "เลือก Grade ที่อนุญาตให้ขาย (ต้องตรงทั้ง Rarity และ Grade):", 11, COL.dim, Enum.TextXAlignment.Left)
    gHdr.Size, gHdr.Position = UDim2.new(1, -16, 0, 18), UDim2.fromOffset(8, 3)
    local GRADES_LIST = { "D", "C", "B", "A", "S", "X" }
    cfg.SELL_GRADES = type(cfg.SELL_GRADES) == "table" and cfg.SELL_GRADES or {}
    for idx, gKey in ipairs(GRADES_LIST) do
        local isOn = (cfg.SELL_GRADES[gKey] == true)
        local gb = mkButton(grdPanel, { Size = UDim2.new(1 / 6, -6, 0, 24), Position = UDim2.new((idx - 1) / 6, 3, 0, 24),
            BackgroundColor3 = isOn and COL.green or COL.grey, Text = gKey, TextSize = 12, TextColor3 = COL.white, BorderSizePixel = 0, })
        addStroke(gb, COL.border, 1)
        gb.Activated:Connect(function()
            cfg.SELL_GRADES[gKey] = not (cfg.SELL_GRADES[gKey] == true)
            gb.BackgroundColor3 = cfg.SELL_GRADES[gKey] and COL.green or COL.grey
            saveConfig()
        end)
    end
end
-- Section: Summon Batch (10x / 50x) + Mythic & Soul King (Divine)
addSectionHeader("SUMMON MODE (10x / 50x) + MYTHIC & SOUL KING", COL.pink)
local syncBatchBtnsGlobal
do
    local batchRow = mk("Frame", { Size = UDim2.new(1, -6, 0, 36), BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = nextOrder(),
    }, setListScroll)
    addStroke(batchRow, COL.border, 1)
    local bLbl = mkLabel(batchRow, "จำนวนโรลต่อครั้ง:", 12, COL.white, Enum.TextXAlignment.Left)
    bLbl.Size, bLbl.Position = UDim2.new(0.42, 0, 1, 0), UDim2.fromOffset(10, 0)
    local btn10 = mkButton(batchRow, { Size = UDim2.new(0.28, -6, 0, 26), Position = UDim2.new(0.42, 2, 0.5, -13),
        BackgroundColor3 = (tonumber(cfg.ROLL_BATCH) ~= 50) and COL.cyan or COL.grey, Text = "10x (1,000)",
        TextSize = 12, TextColor3 = COL.white, BorderSizePixel = 0, })
    addStroke(btn10, COL.border, 1)
    local btn50 = mkButton(batchRow, { Size = UDim2.new(0.28, -6, 0, 26), Position = UDim2.new(0.71, 2, 0.5, -13),
        BackgroundColor3 = (tonumber(cfg.ROLL_BATCH) == 50) and COL.purple or COL.grey, Text = "50x (5,000)",
        TextSize = 12, TextColor3 = COL.white, BorderSizePixel = 0, })
    addStroke(btn50, COL.border, 1)
    local function syncBatchBtns()
        local is50 = (tonumber(cfg.ROLL_BATCH) == 50)
        btn10.BackgroundColor3 = (not is50) and COL.cyan or COL.grey
        btn50.BackgroundColor3 = is50 and COL.purple or COL.grey
    end
    syncBatchBtnsGlobal = syncBatchBtns
    btn10.Activated:Connect(function() cfg.ROLL_BATCH = 10 syncBatchBtns() saveConfig() end)
    btn50.Activated:Connect(function() cfg.ROLL_BATCH = 50 syncBatchBtns() saveConfig() end)
end
-- Snipe Banner Mythic Sub-Section
addSectionHeader("SNIPE BANNER MYTHIC (เช็กตู้ + ครบ +5 ปิด OFF อัตโนมัติ)", COL.cyan)
local snipeToggleCtrl = addToggleRow("SNIPE_MYTHIC_ENABLED", "5S. เปิด Snipe ตู้ Mythic (ตัวที่เลือกครบ +5 -> ปิด OFF เอง)")
addNumberInputRow("SNIPE_MIN_GEMS", "เพชรขั้นต่ำที่ต้องเหลือ (Snipe):", 0, 999999999, COL.cyan)
local snipeLiveBannerLbl
local refreshSnipeUnitButtons
do
    local catalog = getSnipeMythicCatalog()
    local rows = math.max(1, math.ceil(#catalog / 2))
    local panelH = 48 + rows * 30
    local snPanel = mk("Frame", { Size = UDim2.new(1, -6, 0, panelH), BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = nextOrder() }, setListScroll)
    addStroke(snPanel, COL.border, 1)
    snipeLiveBannerLbl = mkLabel(snPanel, describeLiveBanners(), 11, COL.gold, Enum.TextXAlignment.Left)
    snipeLiveBannerLbl.Size, snipeLiveBannerLbl.Position = UDim2.new(1, -16, 0, 20), UDim2.fromOffset(8, 4)
    local snSub = mkLabel(snPanel, "เลือกตัวที่จะสุ่มเมื่อเข้าตู้ (สีเขียว = ON | ถึง +5 เปลี่ยนเป็น OFF เอง):", 10, COL.dim, Enum.TextXAlignment.Left)
    snSub.Size, snSub.Position = UDim2.new(1, -16, 0, 16), UDim2.fromOffset(8, 24)
    cfg.SNIPE_TARGETS = type(cfg.SNIPE_TARGETS) == "table" and cfg.SNIPE_TARGETS or {}
    local unitBtns = {}
    for idx, item in ipairs(catalog) do
        local cIdx = (idx - 1) % 2
        local rIdx = math.floor((idx - 1) / 2)
        local b = mkButton(snPanel, { Size = UDim2.new(0.5, -8, 0, 26), Position = UDim2.new(cIdx * 0.5, 4, 0, 44 + rIdx * 30),
            BackgroundColor3 = COL.grey, Text = item.name, TextSize = 10, TextColor3 = COL.white, BorderSizePixel = 0, })
        addStroke(b, CHAR_RARITY_COL[4], 1)
        unitBtns[item.id] = { btn = b, name = item.name }
        b.Activated:Connect(function()
            local d = getData()
            local maxG = tonumber(Balance.MaxGrade) or 5
            local stars = (d.owned and d.owned[item.id] ~= nil) and (tonumber(d.owned[item.id]) or 0) or -1
            if not cfg.SNIPE_TARGETS[item.id] and stars >= maxG then
                setDoing(item.name .. " เป็น +5 อยู่แล้ว (ไม่สามารถเปิดซ้ำ)")
                cfg.SNIPE_TARGETS[item.id] = false
            else
                cfg.SNIPE_TARGETS[item.id] = not (cfg.SNIPE_TARGETS[item.id] == true)
            end
            if refreshSnipeUnitButtons then refreshSnipeUnitButtons(d) end
            saveConfig()
        end)
    end
    refreshSnipeUnitButtons = function(dArg)
        local d = dArg or getData()
        local maxG = tonumber(Balance.MaxGrade) or 5
        local featNow = BannerUI and BannerUI.FeaturedNow and BannerUI.FeaturedNow()
        local liveSet = {}
        if featNow then liveSet[featNow] = true end
        for _, lb in ipairs((BannerUI and BannerUI.Live and BannerUI.Live()) or {}) do
            for _, fid in ipairs(lb.featured or {}) do liveSet[fid] = true end
        end
        for fid, info in pairs(unitBtns) do
            local isOn = (cfg.SNIPE_TARGETS[fid] == true)
            local owned = (d.owned and d.owned[fid] ~= nil)
            local stars = owned and (tonumber(d.owned[fid]) or 0) or 0
            local tag = owned and ("+" .. tostring(stars)) or "NEW"
            local liveMark = liveSet[fid] and "* " or ""
            info.btn.Text = string.format("%s%s [%s] %s", liveMark, string.upper(info.name), tag, isOn and "ON" or "OFF")
            info.btn.BackgroundColor3 = isOn and COL.green or ((owned and stars >= maxG) and Color3.fromRGB(48, 50, 58) or COL.grey)
        end
    end
    refreshSnipeUnitButtons()
    uiSyncCallbacks.refreshSnipeUI = function()
        snipeToggleCtrl.refresh()
        refreshSnipeUnitButtons()
    end
end
-- Mythic Summon Sub-Section
addSectionHeader("MYTHIC SUMMON (สะสมถึงเป้า -> สุ่มรัวลงมาหยุดที่ขั้นต่ำ)", COL.pink)
addToggleRow("AUTO_ROLL_MYTHIC", "5A. เปิดสุ่มหาตัวละคร Mythic")
addNumberInputRow("MYTHIC_CONTINUE_GEMS", "1) สะสมเพชรถึงเท่านี้แล้วเริ่มสุ่ม:", 0, 999999999, COL.cyan)
addNumberInputRow("MIN_GEMS_KEEP", "2) หยุดพักสุ่มเมื่อเพชรเหลือต่ำกว่า:", 0, 999999999, COL.gold)
addStepperInputRow("TARGET_MYTHICS", "ได้ Mythic ครบกี่ตัวแล้วหยุดสุ่ม:", 1, 99, COL.pink)
-- Soul King (Divine) Summon Sub-Section
addSectionHeader("SOUL KING (DIVINE) SUMMON", COL.gold)
addToggleRow("AUTO_ROLL_SOULKING", "5B. เปิดสุ่มหา Soul King (Divine)")
addNumberInputRow("SOULKING_START_GEMS", "1) สะสมเพชรถึงเท่านี้แล้วเริ่มสุ่ม:", 0, 999999999, COL.gold)
addNumberInputRow("SOULKING_CONTINUE_GEMS", "2) หยุดพักสุ่มเมื่อเพชรเหลือต่ำกว่า:", 0, 999999999, COL.cyan)
addStepperInputRow("TARGET_SOULKING", "สุ่มได้ Soul King กี่ตัวแล้วหยุด:", 1, 999, COL.gold)
-- Section: Story / Infinite Loop (6)
addSectionHeader("STORY <-> INFINITE MODE (ข้อ 6)", COL.cyan)
local refreshFarmModeUI
local raidToggleCtrl
do
    local row = mkButton(setListScroll, {
        Size = UDim2.new(1, -6, 0, 34), BackgroundColor3 = COL.panel, Text = "", BorderSizePixel = 0, LayoutOrder = nextOrder(), })
    addStroke(row, COL.border, 1)
    local lbl = mkLabel(row, "โหมดฟาร์มหลัก:", 12, COL.white, Enum.TextXAlignment.Left)
    lbl.Size, lbl.Position = UDim2.new(0.40, 0, 1, 0), UDim2.fromOffset(10, 0)
    local modeVal = mkLabel(row, "", 12, COL.cyan, Enum.TextXAlignment.Right)
    modeVal.Size, modeVal.Position = UDim2.new(0.60, -10, 1, 0), UDim2.new(0.40, 0, 0, 0)
    local FARM_MODE_TEXT = { STORY_LOOP    = "STORY AUTO-NEXT <-> INF", INFINITE_ONLY = "INFINITE ONLY", MANUAL        = "OFF (เลือกฟาร์มเอง)", }
    local FARM_MODE_COLOR = { STORY_LOOP    = COL.cyan, INFINITE_ONLY = COL.green, MANUAL        = COL.dim, }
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
        if cfg.FARM_MODE ~= "STORY_LOOP" then setStoryAutoNext(false) end
        refreshFarmModeUI()
        saveConfig()
    end)
end
-- Section: Standalone Raid Option (7)
addSectionHeader("STANDALONE RAID OPTION - แยกโหมด (ข้อ 7)", COL.orange)
raidToggleCtrl = addToggleRow("RAID_MODE", "7. เปิดโหมดฟาร์ม Raid แยก (หยุดข้อ 6 ทันที)", function(isOn)
    if isOn then setStoryAutoNext(false) end
    if refreshFarmModeUI then refreshFarmModeUI() end
end)
do
    -- Boss selector
    local bossRow = mkButton(setListScroll, {
        Size = UDim2.new(1, -6, 0, 34), BackgroundColor3 = COL.panel, Text = "", BorderSizePixel = 0, LayoutOrder = nextOrder(), })
    addStroke(bossRow, COL.border, 1)
    local bLbl = mkLabel(bossRow, "บอส Raid (คลิกเปลี่ยน):", 12, COL.white, Enum.TextXAlignment.Left)
    bLbl.Size, bLbl.Position = UDim2.new(0.48, 0, 1, 0), UDim2.fromOffset(10, 0)
    local bVal = mkLabel(bossRow, string.upper(getRaidBossName(cfg.RAID_BOSS)), 12, COL.gold, Enum.TextXAlignment.Right)
    bVal.Size, bVal.Position = UDim2.new(0.52, -10, 1, 0), UDim2.new(0.48, 0, 0, 0)
    bossRow.Activated:Connect(function()
        local idx = (getRaidBossIndex(cfg.RAID_BOSS) % #RAID_BOSS_LIST) + 1
        cfg.RAID_BOSS = RAID_BOSS_LIST[idx].id
        bVal.Text = string.upper(RAID_BOSS_LIST[idx].name)
        saveConfig()
    end)
    -- Difficulty selector (NORMAL / NIGHTMARE / ABYSS)
    local diffRow = mk("Frame", { Size = UDim2.new(1, -6, 0, 36), BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = nextOrder(),
    }, setListScroll)
    addStroke(diffRow, COL.border, 1)
    local diffBtns = {}
    local diffColors = { [1] = COL.green, [2] = COL.red, [3] = COL.purple }
    for dIdx = 1, 3 do
        local db = mkButton(diffRow, { Size = UDim2.new(1 / 3, -6, 0, 26), Position = UDim2.new((dIdx - 1) / 3, 3, 0.5, -13),
            BackgroundColor3 = (cfg.RAID_DIFF == dIdx) and diffColors[dIdx] or COL.grey, Text = RAID_DIFF_NAMES[dIdx],
            TextSize = 12, TextColor3 = COL.white, BorderSizePixel = 0, })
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
-- Wire Landscape Quick Buttons to Settings State
qBtnFarm.Activated:Connect(function()
    if cfg.RAID_MODE then
        cfg.RAID_MODE = false
        if raidToggleCtrl then raidToggleCtrl.refresh() end
    else
        if cfg.FARM_MODE == "STORY_LOOP" then cfg.FARM_MODE = "INFINITE_ONLY"
        elseif cfg.FARM_MODE == "INFINITE_ONLY" then cfg.FARM_MODE = "MANUAL"
        else cfg.FARM_MODE = "STORY_LOOP" end
    end
    if cfg.FARM_MODE ~= "STORY_LOOP" then setStoryAutoNext(false) end
    if refreshFarmModeUI then refreshFarmModeUI() end
    saveConfig()
end)
qBtnRaid.Activated:Connect(function()
    cfg.RAID_MODE = not cfg.RAID_MODE
    if cfg.RAID_MODE then setStoryAutoNext(false) end
    if raidToggleCtrl then raidToggleCtrl.refresh() end
    if refreshFarmModeUI then refreshFarmModeUI() end
    saveConfig()
end)
qBtnRollBatch.Activated:Connect(function()
    cfg.ROLL_BATCH = (tonumber(cfg.ROLL_BATCH) == 50) and 10 or 50
    if syncBatchBtnsGlobal then syncBatchBtnsGlobal() end
    saveConfig()
end)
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
    restorePopupHooks()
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
gui.Parent = playerGui
-- Live Dashboard Refresh Loop (1s)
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
            -- Mythic, Soul King & Taiyaki status line
            local okMeal, activeMeal, mealLeft = pcall(Ramen.Meal, d)
            local taiyakiStr = ""
            if okMeal and type(activeMeal) == "table" and (tonumber(mealLeft) or 0) > 0 then
                local tFmt = (Ramen.TimeText and Ramen.TimeText(mealLeft)) or fmtClock(mealLeft)
                taiyakiStr = string.format("%s %s  |  ", string.upper(activeMeal.id == "taiyaki" and "TAIYAKI" or tostring(activeMeal.name or "FOOD")), tFmt)
            end
            local skPart = cfg.AUTO_ROLL_SOULKING
                and string.format("  |  SK %d/%d", countTotalSoulKings(d), tonumber(cfg.TARGET_SOULKING) or 1)
                or ""
            mythicStatusLbl.Text = string.format("%sMYTHIC %d/%d%s", taiyakiStr, countOwnedMythics(d), tonumber(cfg.TARGET_MYTHICS) or 4, skPart)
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
            local curSpd = tonumber(d.speed) or 1
            if snipeLiveBannerLbl then snipeLiveBannerLbl.Text = describeLiveBanners() end
            if refreshSnipeUnitButtons and state.page == "settings" then refreshSnipeUnitButtons(d) end
            if crestLiveStatusLbl then
                local tR = math.clamp(math.floor(tonumber(cfg.CREST_TARGET_RARITY) or 3), 1, 5)
                local doneC, totalC = getTeamCrestProgress(d, tR)
                crestLiveStatusLbl.Text = string.format("ทีมครบเป้า (%s+): %d/%d ตัว  |  Tokens: %s", CREST_RARITY_NAMES[tR] or "?", doneC, math.max(4, totalC), fmtShort(d.crestTokens or 0))
            end
            quickInfoLbl.Text = string.format("SPEED %dX  |  ROLL %dX  |  %s", curSpd, (tonumber(cfg.ROLL_BATCH) == 50) and 50 or 10, fmtShort(gems) .. " GEM")
            qBtnRaid.Text = cfg.RAID_MODE and "RAID: ON" or "RAID: OFF"
            qBtnRaid.TextColor3 = cfg.RAID_MODE and COL.green or COL.orange
            qBtnRollBatch.Text = "สุ่ม: " .. ((tonumber(cfg.ROLL_BATCH) == 50) and "50x" or "10x")
            miniPill.Text = string.format("NAREE • W%d [เปิด]", curW)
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
-- MyRam Multi-Instance Dashboard Telemetry Reporter (127.0.0.1:27968)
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
        table.insert(out, { id = id, name = dispName, tier = isDivine and "DIVINE" or "SECRET",
            assetId = assetStr, tradeable = tradeCount, owned = isOwned and 1 or 0, stars = stars, evo = isEvo, })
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
                local body = HttpService:JSONEncode({ gameKey = "anime_pixel_legends", gameName = "Anime Pixel Legends", placeId = game.PlaceId,
                    userId = LocalPlayer.UserId, username = LocalPlayer.Name, currency = gems,
                    currencyName = "เพชร (Gems)", currencyPerHour = perHr, level = tonumber(d.level) or 1,
                    activity = act, units = collectRareUnitsForTelemetry(d), })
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
                        httpReq({ Url = "http://localhost:27968/api/telemetry", Method = "POST",
                            Headers = { ["Content-Type"] = "application/json" }, Body = body, })
                    end
                elseif type(httpReq) == "function" then
                    httpReq({ Url = "http://localhost:27968/api/telemetry", Method = "POST",
                        Headers = { ["Content-Type"] = "application/json" }, Body = body, })
                end
            end)
            task.wait(5)
        end
    end)
end
-- Main Automation Loop (All Mechanics)
task.spawn(function()
    while running do
        if not cfg.PAUSED then
            pcall(stepClosePopups)    -- 0P. Auto Close Popups (Welcome Back / Raid Drops / Char Obtained)
            pcall(stepAutoSpeed)      -- 00. Auto Game Speed (2x free / 3x if pass owned)
            pcall(stepSkipTutorial)   -- 0A. Skip Tutorial + claim free x10 + bonus gems
            pcall(stepAutoCodes)      -- 0B. Auto Redeem Codes (re-checks when level rises)
            pcall(stepAutoClaims)     -- 0C. Auto Claim Daily / Quests / Achievements / Index
            pcall(stepSecretBoss)     -- 0S. Secret Boss Golden Sky Emperor (Always / RecPower / Ignore)
            pcall(stepAutoTaiyaki)    -- 0D. Auto Cook & Eat Taiyaki (+10% gems) up to 5h stack
            pcall(stepAutoDupe)       -- 4.  Upgrade duplicates immediately (before +5 snipe check)
            pcall(stepAutoSummon)     -- 5.  Snipe Banner Mythic (+5->OFF) + Mythic & Soul King Summon
            pcall(stepAutoDupe)       -- 4B. Upgrade any newly pulled duplicates right away
            pcall(stepAutoTeam)       -- 1.  Build 2F / 1S / 1H team (focus + highest rarity)
            pcall(stepAutoScrolls)    -- 2.  Use XP scrolls on active team
            pcall(stepAutoAwaken)     -- 3.  Craft Ore Medal + Awaken immediately when ready
            pcall(stepAutoCrests)     -- 3C. Roll Crests for 4 main team units -> auto OFF when 4/4 done
            pcall(stepAutoGear)       -- 8A. Equip best gear + upgrade team gear
            pcall(stepAutoSellGear)   -- 8B. Auto sell unequipped/unlocked gear by Rarity + Grade
            pcall(stepBattleModes)    -- 6&7. Standalone Raid OR Story Auto-Next <-> Infinite loop
        end
        task.wait(1.5)
    end
end)
-- [END OF NAREE DIWA]

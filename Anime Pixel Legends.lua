-- language: Luau, file: apl_kaitun_ui.luau, target: Roblox Executor (Anime Pixel Legends)
getgenv().APL_CONFIG = getgenv().APL_CONFIG or {
    STARTER_ROLL = true,
    CODES = { "RELEASE", "UPD1", "UPD2", "UPD3", "SORRY", "PIXEL", "GEMS" },
    MYTHIC_ROLL = true,
    MYTHIC_TARGET_COUNT = 4,
    SOULKING = true,
    ROLL_BATCH = 50,

    FARM_CLAIMS = true,
    FARM_RAMEN = true,
    FARM_BOSSRUSH = true,
    FARM_RAID = true,
    FARM_STORY = true,

    RAID_BOSS = "loop",      -- "gun" | "golem" | "twin" | "loop"
    RAID_LOOP_WINS = 5,
    RAID_FOCUS = true,

    GUILD_AUTO = true,
    GUILD_NAME = "Hamster",

    AUTO_TEAM = true,
    AUTO_GEAR = true,
    AUTO_PET = true,
    AUTO_CREST = true,
    PROTECT_SECRET = true,

    WEBHOOK_URL = "",

    TRADE_PASS = "CHANGE_THIS_SECRET_PASS",
    TRADE_MAIN = "MainAccount1,MainAccount2",
    GEM_SEND = false,
    GEM_SEND_MIN = 5000,
}

local cfg = getgenv().APL_CONFIG
if getgenv()._APL_KAITUN_RUNNING then
    getgenv()._APL_KAITUN_RUNNING = false
    task.wait(0.2)
end
getgenv()._APL_KAITUN_RUNNING = true

repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
repeat task.wait() until LocalPlayer and LocalPlayer:FindFirstChild("PlayerScripts")

local function safeReq(inst)
    if not inst then return nil end
    local ok, mod = pcall(require, inst)
    return ok and mod or nil
end

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Client = ReplicatedStorage:WaitForChild("Client", 10)
local ImagesFolder = ReplicatedStorage:FindFirstChild("Images")

local Net = safeReq(Shared and Shared:FindFirstChild("Net"))
local Defs = safeReq(Shared and Shared:FindFirstChild("Defs")) or {}
local Meta = safeReq(Shared and Shared:FindFirstChild("Meta")) or {}
local Equip = safeReq(Shared and Shared:FindFirstChild("Equip")) or {}
local Pets = safeReq(Shared and Shared:FindFirstChild("Pets")) or {}
local BossRush = safeReq(Shared and Shared:FindFirstChild("BossRush")) or {}
local Ramen = safeReq(Shared and Shared:FindFirstChild("Ramen")) or {}
local Story = safeReq(Shared and Shared:FindFirstChild("Story")) or {}
local AuctionMod = safeReq(Shared and Shared:FindFirstChild("Auction")) or {}
local UI = safeReq(Client and Client:FindFirstChild("UI")) or {}

-- ============================================================================
-- State & Helpers
-- ============================================================================
local state = {
    startTime = os.clock(),
    runStartTime = os.clock(),
    startGems = nil,
    wins = 0,
    losses = 0,
    nowDoing = "initializing...",
    nowDoingAt = os.clock(),
    modeLabel = "STORY MODE",
    teamPower = 0,
    page = "main",
    invTab = "ITEMS",
    minimized = false,
}

local function setDoing(text)
    if state.nowDoing ~= text then
        state.nowDoing = text
        state.nowDoingAt = os.clock()
    end
end

local function fmtNum(n)
    n = tonumber(n) or 0
    if n >= 1e9 then return string.format("%.2fB", n / 1e9)
    elseif n >= 1e6 then return string.format("%.2fM", n / 1e6)
    elseif n >= 1e3 then return string.format("%.1fK", n / 1e3)
    end
    return tostring(math.floor(n))
end

local function fmtTime(sec)
    sec = math.max(0, math.floor(sec))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end

local function imgId(key)
    if type(key) ~= "string" or key == "" or not ImagesFolder then return "" end
    local sv = ImagesFolder:FindFirstChild(key)
    if sv and sv:IsA("StringValue") then return sv.Value end
    return ""
end

local function invoke(name, ...)
    if not Net then return nil end
    local ok, res = pcall(function(...)
        return Net.Func(name):InvokeServer(...)
    end, ...)
    if ok and type(res) == "table" then return res end
    return nil
end

local function fire(name, ...)
    if not Net then return end
    pcall(function(...)
        Net.Event(name):FireServer(...)
    end, ...)
end

local function getData()
    if type(UI.Data) ~= "function" then return {} end
    local ok, d = pcall(UI.Data)
    return (ok and type(d) == "table") and d or {}
end

local function sendWebhook(title, desc, color)
    if not cfg.WEBHOOK_URL or cfg.WEBHOOK_URL == "" then return end
    local req = (syn and syn.request) or http_request or request
    if not req then return end
    pcall(function()
        req({
            Url = cfg.WEBHOOK_URL,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode({
                embeds = {{
                    title = title,
                    description = desc,
                    color = color or 16766720,
                    footer = { text = LocalPlayer.Name .. " | HAMSTER DIWA" }
                }}
            })
        })
    end)
end

local function parseMains()
    local list, set = {}, {}
    for name in string.gmatch(cfg.TRADE_MAIN or "", "[^,%s]+") do
        table.insert(list, name)
        set[string.lower(name)] = true
    end
    return list, set
end

local MAIN_LIST, MAIN_SET = parseMains()
local IS_MAIN = MAIN_SET[string.lower(LocalPlayer.Name)] == true

local function getAssignedMain()
    if #MAIN_LIST == 0 then return nil end
    return MAIN_LIST[(LocalPlayer.UserId % #MAIN_LIST) + 1]
end

local function isSecretRarity(r)
    return (tonumber(r) or 0) >= 5
end

-- ============================================================================
-- HAMSTER DIWA Pixel UI
-- ============================================================================
local PIXEL_FONT = Enum.Font.Arcade
local COL = {
    bg = Color3.fromRGB(16, 17, 22),
    panel = Color3.fromRGB(24, 25, 32),
    card = Color3.fromRGB(18, 19, 25),
    header = Color3.fromRGB(48, 30, 18),
    border = Color3.fromRGB(58, 60, 74),
    gold = Color3.fromRGB(255, 200, 65),
    cyan = Color3.fromRGB(70, 225, 255),
    green = Color3.fromRGB(80, 235, 110),
    orange = Color3.fromRGB(255, 155, 45),
    purple = Color3.fromRGB(165, 75, 255),
    red = Color3.fromRGB(215, 60, 65),
    blue = Color3.fromRGB(65, 110, 190),
    dim = Color3.fromRGB(145, 150, 168),
    white = Color3.fromRGB(242, 244, 250),
}

local RARITY_COL = {
    [1] = Color3.fromRGB(130, 136, 150),
    [2] = Color3.fromRGB(80, 200, 110),
    [3] = Color3.fromRGB(75, 145, 255),
    [4] = Color3.fromRGB(245, 195, 55),
    [5] = Color3.fromRGB(235, 65, 85),
    [6] = Color3.fromRGB(180, 75, 255),
    [7] = Color3.fromRGB(70, 235, 255),
    [8] = Color3.fromRGB(255, 120, 220),
}

local function uiParent()
    local ok, cg = pcall(function() return gethui and gethui() or CoreGui end)
    if ok and cg then return cg end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local existingGui = uiParent():FindFirstChild("HamsterDiwaUI")
if existingGui then existingGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "HamsterDiwaUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = uiParent()

local function mk(cls, props, parent)
    local obj = Instance.new(cls)
    for k, v in pairs(props) do
        pcall(function() obj[k] = v end)
    end
    if parent then obj.Parent = parent end
    return obj
end

local function stroke(parent, color, thick)
    return mk("UIStroke", {
        Color = color or COL.border,
        Thickness = thick or 2,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function txt(parent, text, size, color, align)
    return mk("TextLabel", {
        BackgroundTransparency = 1,
        Text = text or "",
        Font = PIXEL_FONT,
        TextSize = size or 14,
        TextColor3 = color or COL.white,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end

local function btn(parent, props)
    props.Font = PIXEL_FONT
    return mk("TextButton", props, parent)
end

local root = mk("Frame", {
    Size = UDim2.fromOffset(470, 620),
    Position = UDim2.new(0.5, -235, 0.5, -310),
    BackgroundColor3 = COL.bg,
    BorderSizePixel = 0,
    Active = true,
    Draggable = true,
}, gui)
stroke(root, Color3.fromRGB(10, 10, 14), 3)

local lvLbl, xpTextLbl, xpSegs, resCards = nil, nil, {}, {}
local modeLbl, bestLbl, waveLbl, pwrLbl, bestWLbl, chSegs = nil, nil, nil, nil, nil, {}
local teamSlots, doingTxt, doingFor = {}, nil, nil
local timeLbl, gemGainLbl, wlLbl, rateLbl = nil, nil, nil, nil

local uiOk, uiErr = xpcall(function()
    local header = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = COL.header,
        BorderSizePixel = 0,
    }, root)
    stroke(header, COL.border, 1)

    mk("ImageLabel", {
        Size = UDim2.fromOffset(22, 22),
        Position = UDim2.fromOffset(10, 8),
        BackgroundTransparency = 1,
        Image = imgId("pet_hamster") ~= "" and imgId("pet_hamster") or imgId("i_gem"),
        ResamplerMode = Enum.ResamplerMode.Pixelated,
    }, header)

    local titleLbl = txt(header, "HAMSTER DIWA", 17, COL.gold, Enum.TextXAlignment.Left)
    titleLbl.Size = UDim2.fromOffset(210, 38)
    titleLbl.Position = UDim2.fromOffset(38, 0)

    local subLbl = txt(header, "APL FARM", 13, COL.cyan, Enum.TextXAlignment.Right)
    subLbl.Size = UDim2.fromOffset(140, 38)
    subLbl.Position = UDim2.new(1, -182, 0, 0)

    local minBtn = btn(header, {
        Size = UDim2.fromOffset(26, 24),
        Position = UDim2.new(1, -34, 0, 7),
        BackgroundColor3 = COL.panel,
        Text = "-",
        TextSize = 18,
        TextColor3 = COL.white,
        BorderSizePixel = 0,
    })
    stroke(minBtn, COL.border, 1)

    local body = mk("Frame", {
        Size = UDim2.new(1, -16, 1, -46),
        Position = UDim2.fromOffset(8, 42),
        BackgroundTransparency = 1,
    }, root)

    minBtn.Activated:Connect(function()
        state.minimized = not state.minimized
        body.Visible = not state.minimized
        root.Size = state.minimized and UDim2.fromOffset(470, 38) or UDim2.fromOffset(470, 620)
        minBtn.Text = state.minimized and "+" or "-"
    end)

    -- PAGE 1: MAIN DASHBOARD
    local mainPage = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, body)

    local nameLbl = txt(mainPage, LocalPlayer.Name, 14, COL.white, Enum.TextXAlignment.Left)
    nameLbl.Size = UDim2.new(0.65, 0, 0, 20)
    nameLbl.Position = UDim2.fromOffset(2, 2)

    lvLbl = txt(mainPage, "LV 1", 15, COL.green, Enum.TextXAlignment.Right)
    lvLbl.Size = UDim2.new(0.35, -4, 0, 20)
    lvLbl.Position = UDim2.new(0.65, 0, 0, 2)

    local xpFrame = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 14),
        Position = UDim2.fromOffset(0, 24),
        BackgroundColor3 = COL.card,
        BorderSizePixel = 0,
    }, mainPage)
    stroke(xpFrame, COL.border, 1)

    for i = 1, 18 do
        xpSegs[i] = mk("Frame", {
            Size = UDim2.new(1 / 18, -2, 1, -4),
            Position = UDim2.new((i - 1) / 18, 1, 0, 2),
            BackgroundColor3 = Color3.fromRGB(36, 40, 48),
            BorderSizePixel = 0,
        }, xpFrame)
    end

    xpTextLbl = txt(mainPage, "0 / 0 XP", 12, COL.green, Enum.TextXAlignment.Center)
    xpTextLbl.Size = UDim2.new(1, 0, 0, 16)
    xpTextLbl.Position = UDim2.fromOffset(0, 41)

    local resStrip = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 82),
        Position = UDim2.fromOffset(0, 62),
        BackgroundTransparency = 1,
    }, mainPage)

    local resSpecs = {
        { key = "gems", label = "GEMS", icon = "i_gem", col = COL.cyan },
        { key = "ore", label = "ORE", icon = "i_ore", col = COL.orange },
        { key = "crest", label = "CREST", icon = "i_crest", col = COL.gold },
        { key = "scroll", label = "SCROLL", icon = "i_scroll_m", col = COL.white },
        { key = "eggs", label = "EGGS", icon = "i_egg", col = COL.green },
        { key = "secret", label = "SECRET", icon = "eq_rd_maw", col = COL.red },
    }
    for i, sp in ipairs(resSpecs) do
        local c = mk("Frame", {
            Size = UDim2.new(1 / 6, -4, 1, 0),
            Position = UDim2.new((i - 1) / 6, 2, 0, 0),
            BackgroundColor3 = COL.panel,
            BorderSizePixel = 0,
        }, resStrip)
        stroke(c, COL.border, 1)
        mk("ImageLabel", {
            Size = UDim2.fromOffset(30, 30),
            Position = UDim2.new(0.5, -15, 0, 6),
            BackgroundTransparency = 1,
            Image = imgId(sp.icon),
            ResamplerMode = Enum.ResamplerMode.Pixelated,
        }, c)
        local valL = txt(c, "0", 13, COL.white, Enum.TextXAlignment.Center)
        valL.Size = UDim2.new(1, -4, 0, 18); valL.Position = UDim2.fromOffset(2, 42)
        local nameL = txt(c, sp.label, 10, sp.col, Enum.TextXAlignment.Center)
        nameL.Size = UDim2.new(1, -4, 0, 14); nameL.Position = UDim2.fromOffset(2, 62)
        resCards[sp.key] = { val = valL }
    end

    local modeCard = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 96),
        Position = UDim2.fromOffset(0, 152),
        BackgroundColor3 = COL.panel,
        BorderSizePixel = 0,
    }, mainPage)
    stroke(modeCard, COL.border, 1)

    modeLbl = txt(modeCard, "STORY MODE", 15, COL.cyan, Enum.TextXAlignment.Left)
    modeLbl.Size = UDim2.new(1, -16, 0, 22); modeLbl.Position = UDim2.fromOffset(8, 6)

    bestLbl = txt(modeCard, "BEST WAVE 1", 12, COL.white, Enum.TextXAlignment.Left)
    bestLbl.Size = UDim2.new(0.6, 0, 0, 18); bestLbl.Position = UDim2.fromOffset(8, 28)

    waveLbl = txt(modeCard, "WAVE 1", 13, COL.green, Enum.TextXAlignment.Left)
    waveLbl.Size = UDim2.new(0.5, 0, 0, 18); waveLbl.Position = UDim2.fromOffset(8, 48)

    pwrLbl = txt(modeCard, "PWR 0", 13, COL.orange, Enum.TextXAlignment.Right)
    pwrLbl.Size = UDim2.new(0.45, 0, 0, 18); pwrLbl.Position = UDim2.new(0.55, -8, 0, 48)

    local chBar = mk("Frame", {
        Size = UDim2.new(1, -16, 0, 16),
        Position = UDim2.fromOffset(8, 72),
        BackgroundTransparency = 1,
    }, modeCard)

    for i = 1, 13 do
        local b = mk("Frame", {
            Size = UDim2.new(1 / 13, -2, 1, 0),
            Position = UDim2.new((i - 1) / 13, 1, 0, 0),
            BackgroundColor3 = Color3.fromRGB(45, 47, 56),
            BorderSizePixel = 0,
        }, chBar)
        local bl = txt(b, tostring(i), 10, COL.white, Enum.TextXAlignment.Center)
        bl.Size = UDim2.fromScale(1, 1)
        chSegs[i] = b
    end

    local teamTitle = txt(mainPage, "TEAM", 13, COL.gold, Enum.TextXAlignment.Left)
    teamTitle.Size = UDim2.fromOffset(100, 18); teamTitle.Position = UDim2.fromOffset(2, 256)

    local teamRow = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 72),
        Position = UDim2.fromOffset(0, 276),
        BackgroundTransparency = 1,
    }, mainPage)

    for i = 1, 5 do
        local s = mk("Frame", {
            Size = UDim2.new(0.2, -4, 1, 0),
            Position = UDim2.new((i - 1) * 0.2, 2, 0, 0),
            BackgroundColor3 = COL.panel,
            BorderSizePixel = 0,
        }, teamRow)
        stroke(s, COL.border, 1)
        local tName = txt(s, "-", 11, COL.white, Enum.TextXAlignment.Center)
        tName.Size = UDim2.new(1, -6, 0, 18); tName.Position = UDim2.fromOffset(3, 6)
        local tMid = txt(s, i == 5 and "PET" or "S0/S0", 13, i == 5 and COL.purple or COL.green, Enum.TextXAlignment.Center)
        tMid.Size = UDim2.new(1, -6, 0, 20); tMid.Position = UDim2.fromOffset(3, 26)
        local tBot = txt(s, "S0", 11, COL.gold, Enum.TextXAlignment.Center)
        tBot.Size = UDim2.new(1, -6, 0, 16); tBot.Position = UDim2.fromOffset(3, 48)
        teamSlots[i] = { name = tName, mid = tMid, bot = tBot }
    end

    local doingBox = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 74),
        Position = UDim2.fromOffset(0, 356),
        BackgroundColor3 = Color3.fromRGB(16, 6, 26),
        BorderSizePixel = 0,
    }, mainPage)
    stroke(doingBox, COL.purple, 2)

    local doingHdr = txt(doingBox, "NOW DOING", 12, COL.purple, Enum.TextXAlignment.Left)
    doingHdr.Size = UDim2.fromOffset(150, 18); doingHdr.Position = UDim2.fromOffset(10, 6)

    doingTxt = txt(doingBox, "idle", 14, COL.white, Enum.TextXAlignment.Left)
    doingTxt.Size = UDim2.new(1, -20, 0, 22); doingTxt.Position = UDim2.fromOffset(10, 26)

    doingFor = txt(doingBox, "for 0s", 11, COL.dim, Enum.TextXAlignment.Left)
    doingFor.Size = UDim2.fromOffset(150, 16); doingFor.Position = UDim2.fromOffset(10, 50)

    local statBox = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 76),
        Position = UDim2.fromOffset(0, 438),
        BackgroundColor3 = COL.panel,
        BorderSizePixel = 0,
    }, mainPage)
    stroke(statBox, COL.border, 1)

    timeLbl = txt(statBox, "TIME 00:00:00", 13, COL.white, Enum.TextXAlignment.Left)
    timeLbl.Size = UDim2.new(0.5, 0, 0, 20); timeLbl.Position = UDim2.fromOffset(10, 6)

    gemGainLbl = txt(statBox, "+0 GEM", 13, COL.cyan, Enum.TextXAlignment.Right)
    gemGainLbl.Size = UDim2.new(0.45, 0, 0, 20); gemGainLbl.Position = UDim2.new(0.55, -10, 0, 6)

    wlLbl = txt(statBox, "W 0  L 0", 13, COL.green, Enum.TextXAlignment.Left)
    wlLbl.Size = UDim2.new(0.5, 0, 0, 20); wlLbl.Position = UDim2.fromOffset(10, 28)

    bestWLbl = txt(statBox, "BEST W1", 13, COL.orange, Enum.TextXAlignment.Right)
    bestWLbl.Size = UDim2.new(0.45, 0, 0, 20); bestWLbl.Position = UDim2.new(0.55, -10, 0, 28)

    rateLbl = txt(statBox, "0 gem/hr  -  run 00:00:00", 12, COL.dim, Enum.TextXAlignment.Left)
    rateLbl.Size = UDim2.new(1, -20, 0, 18); rateLbl.Position = UDim2.fromOffset(10, 52)

    local btnSettings = btn(mainPage, {
        Size = UDim2.new(1 / 3, -6, 0, 42),
        Position = UDim2.new(0, 2, 1, -44),
        BackgroundColor3 = Color3.fromRGB(72, 74, 84),
        Text = "ตั้งค่า",
        TextSize = 15,
        TextColor3 = COL.white,
        BorderSizePixel = 0,
    })
    stroke(btnSettings, COL.border, 1)

    local btnItems = btn(mainPage, {
        Size = UDim2.new(1 / 3, -6, 0, 42),
        Position = UDim2.new(1 / 3, 3, 1, -44),
        BackgroundColor3 = COL.blue,
        Text = "ไอเท็ม",
        TextSize = 15,
        TextColor3 = COL.white,
        BorderSizePixel = 0,
    })
    stroke(btnItems, COL.border, 1)

    local btnStop = btn(mainPage, {
        Size = UDim2.new(1 / 3, -6, 0, 42),
        Position = UDim2.new(2 / 3, 4, 1, -44),
        BackgroundColor3 = COL.red,
        Text = "หยุดสคริปต์",
        TextSize = 15,
        TextColor3 = COL.white,
        BorderSizePixel = 0,
    })
    stroke(btnStop, COL.border, 1)

    -- PAGE 2: ITEMS BROWSER
    local itemsPage = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)
    local invTitle = txt(itemsPage, "ITEMS (0)", 15, COL.gold, Enum.TextXAlignment.Left)
    invTitle.Size = UDim2.fromOffset(220, 28); invTitle.Position = UDim2.fromOffset(2, 2)

    local btnBackInv = btn(itemsPage, {
        Size = UDim2.fromOffset(92, 26),
        Position = UDim2.new(1, -94, 0, 2),
        BackgroundColor3 = COL.red,
        Text = "กลับ",
        TextSize = 14,
        TextColor3 = COL.white,
        BorderSizePixel = 0,
    })
    stroke(btnBackInv, COL.border, 1)

    local tabBtns = {}
    for i, t in ipairs({ "ITEMS", "CHARS", "GEAR", "PETS" }) do
        local tb = btn(itemsPage, {
            Size = UDim2.new(0.25, -4, 0, 28),
            Position = UDim2.new((i - 1) * 0.25, 2, 0, 34),
            BackgroundColor3 = t == "ITEMS" and Color3.fromRGB(145, 115, 35) or COL.panel,
            Text = t,
            TextSize = 13,
            TextColor3 = COL.white,
            BorderSizePixel = 0,
        })
        stroke(tb, COL.border, 1)
        tabBtns[t] = tb
    end

    local searchBox = mk("TextBox", {
        Size = UDim2.new(1, -4, 0, 28),
        Position = UDim2.fromOffset(2, 68),
        BackgroundColor3 = COL.card,
        PlaceholderText = "ค้นหาไอเท็ม / ตัวละคร / gear / pet ...",
        PlaceholderColor3 = COL.dim,
        Text = "",
        Font = PIXEL_FONT,
        TextSize = 13,
        TextColor3 = COL.white,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        BorderSizePixel = 0,
    }, itemsPage)
    stroke(searchBox, COL.border, 1)
    mk("UIPadding", { PaddingLeft = UDim.new(0, 8) }, searchBox)

    local invScroll = mk("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, -104),
        Position = UDim2.fromOffset(0, 102),
        BackgroundColor3 = Color3.fromRGB(10, 11, 15),
        BorderSizePixel = 0,
        ScrollBarThickness = 6,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
    }, itemsPage)
    stroke(invScroll, COL.border, 1)
    mk("UIGridLayout", {
        CellSize = UDim2.fromOffset(82, 102),
        CellPadding = UDim2.fromOffset(6, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, invScroll)
    mk("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 6) }, invScroll)

    local function renderInventory()
        for _, ch in ipairs(invScroll:GetChildren()) do
            if ch:IsA("Frame") then ch:Destroy() end
        end
        local d = getData()
        local q = string.lower(searchBox.Text or "")
        local entries = {}

        if state.invTab == "ITEMS" then
            table.insert(entries, { name = "GEMS", sub = "", qty = fmtNum(d.gems or 0), icon = "i_gem", r = 7 })
            table.insert(entries, { name = "ORE", sub = "", qty = fmtNum(d.ore or 0), icon = "i_ore", r = 4 })
            table.insert(entries, { name = "CREST TOKEN", sub = "", qty = tostring(d.crestTokens or 0), icon = "i_crest", r = 4 })
            for k, v in pairs(d.scrolls or {}) do
                table.insert(entries, { name = "SCROLL " .. string.upper(k), sub = "XP", qty = tostring(v), icon = "i_scroll_" .. k, r = 1 })
            end
            for k, v in pairs(d.ingr or {}) do
                if (tonumber(v) or 0) > 0 then
                    table.insert(entries, { name = string.upper(k), sub = "INGREDIENT", qty = tostring(v), icon = "ing_" .. k, r = 2 })
                end
            end
        elseif state.invTab == "CHARS" then
            for id in pairs(d.owned or {}) do
                local def = Defs.Chars and Defs.Chars[id]
                local lv = (Defs.LevelOf and Defs.LevelOf(d, id)) or 1
                local evo = (d.evo and d.evo[id]) and " EVO" or ""
                local isTeam = false
                for _, tid in ipairs(d.team or {}) do if tid == id then isTeam = true break end end
                table.insert(entries, {
                    name = (isTeam and "* " or "") .. string.upper(def and def.name or id),
                    sub = "LV" .. lv .. evo,
                    qty = "",
                    icon = id,
                    r = (Defs.LiveDivines and Defs.LiveDivines[id]) and 7 or (def and def.rarity or 1),
                })
            end
        elseif state.invTab == "GEAR" then
            for _, g in pairs(d.gearBag or {}) do
                local def = Equip.ById and Equip.ById[g.k]
                table.insert(entries, {
                    name = string.upper(def and def.name or g.k or "GEAR"),
                    sub = "+" .. tostring(g.l or 0),
                    qty = "1",
                    icon = g.k,
                    r = tonumber(g.r) or 1,
                })
            end
        elseif state.invTab == "PETS" then
            for pid, p in pairs(d.petBag or {}) do
                local def = Pets.Defs and Pets.Defs[p.k]
                local eq = (pid == d.petId) and "* " or ""
                table.insert(entries, {
                    name = eq .. string.upper(def and def.name or p.k),
                    sub = "S" .. tostring(p.st or 0),
                    qty = "1",
                    icon = p.k,
                    r = def and def.rarity or 1,
                })
            end
        end

        table.sort(entries, function(a, b)
            if a.r ~= b.r then return a.r > b.r end
            return a.name < b.name
        end)

        local shown = 0
        for idx, it in ipairs(entries) do
            if q == "" or string.find(string.lower(it.name), q, 1, true) then
                shown = shown + 1
                local card = mk("Frame", { BackgroundColor3 = COL.panel, BorderSizePixel = 0, LayoutOrder = idx }, invScroll)
                local rc = RARITY_COL[it.r] or COL.border
                stroke(card, rc, 2)
                mk("ImageLabel", {
                    Size = UDim2.fromOffset(48, 48),
                    Position = UDim2.new(0.5, -24, 0, 6),
                    BackgroundTransparency = 1,
                    Image = imgId(it.icon),
                    ResamplerMode = Enum.ResamplerMode.Pixelated,
                }, card)
                if it.qty ~= "" then
                    local ql = txt(card, "x" .. it.qty, 11, COL.gold, Enum.TextXAlignment.Right)
                    ql.Size = UDim2.new(1, -6, 0, 14); ql.Position = UDim2.fromOffset(2, 44)
                end
                local nl = txt(card, it.name, 10, rc, Enum.TextXAlignment.Center)
                nl.Size = UDim2.new(1, -6, 0, 22); nl.Position = UDim2.fromOffset(3, 58); nl.TextWrapped = true
                local sl = txt(card, it.sub, 10, COL.dim, Enum.TextXAlignment.Center)
                sl.Size = UDim2.new(1, -6, 0, 14); sl.Position = UDim2.fromOffset(3, 84)
            end
        end
        invTitle.Text = string.format("%s (%d)", state.invTab, shown)
    end

    for t, tb in pairs(tabBtns) do
        tb.Activated:Connect(function()
            state.invTab = t
            for k, b in pairs(tabBtns) do
                b.BackgroundColor3 = (k == t) and Color3.fromRGB(145, 115, 35) or COL.panel
            end
            renderInventory()
        end)
    end
    searchBox:GetPropertyChangedSignal("Text"):Connect(renderInventory)

    -- PAGE 3: SETTINGS
    local setPage = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)
    local setHdr = txt(setPage, "SETTINGS (APL CONFIG)", 15, COL.gold, Enum.TextXAlignment.Left)
    setHdr.Size = UDim2.fromOffset(260, 28); setHdr.Position = UDim2.fromOffset(2, 2)

    local btnBackSet = btn(setPage, {
        Size = UDim2.fromOffset(92, 26),
        Position = UDim2.new(1, -94, 0, 2),
        BackgroundColor3 = COL.red,
        Text = "กลับ",
        TextSize = 14,
        TextColor3 = COL.white,
        BorderSizePixel = 0,
    })
    stroke(btnBackSet, COL.border, 1)

    local setScroll = mk("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, -36),
        Position = UDim2.fromOffset(0, 34),
        BackgroundColor3 = COL.card,
        BorderSizePixel = 0,
        ScrollBarThickness = 6,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
    }, setPage)
    stroke(setScroll, COL.border, 1)
    mk("UIListLayout", { Padding = UDim.new(0, 6) }, setScroll)
    mk("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8) }, setScroll)

    local toggleKeys = {
        { "STARTER_ROLL", "Starter Roll (ไอดีใหม่)" },
        { "FARM_CLAIMS", "Auto Claim รายวัน/เควส" },
        { "FARM_RAMEN", "Auto Ramen" },
        { "FARM_BOSSRUSH", "Auto Boss Rush" },
        { "FARM_RAID", "Auto Raid" },
        { "RAID_FOCUS", "RAID_FOCUS (ความยากสูงสุด)" },
        { "FARM_STORY", "Auto Story" },
        { "GUILD_AUTO", "Auto Guild (Hamster) + Tavern" },
        { "AUTO_TEAM", "Auto Team + Gear + Evolve" },
        { "AUTO_GEAR", "Auto Gear + Upgrade + Salvage" },
        { "AUTO_PET", "Auto Pet Hatch/Equip/Fuse" },
        { "AUTO_CREST", "Auto Crest Roll" },
        { "PROTECT_SECRET", "กันของ Secret (ห้ามผสม/ย่อย)" },
        { "MYTHIC_ROLL", "Mythic Roll" },
        { "SOULKING", "Soul King Roll" },
        { "GEM_SEND", "GEM_SEND (ส่งเพชร Lv50+)" },
    }
    for _, item in ipairs(toggleKeys) do
        local k, label = item[1], item[2]
        local row = btn(setScroll, { Size = UDim2.new(1, -6, 0, 30), BackgroundColor3 = COL.panel, Text = "", BorderSizePixel = 0 })
        stroke(row, COL.border, 1)
        local l = txt(row, label, 13, COL.white, Enum.TextXAlignment.Left)
        l.Size = UDim2.new(0.75, 0, 1, 0); l.Position = UDim2.fromOffset(8, 0)
        local st = txt(row, cfg[k] and "ON" or "OFF", 13, cfg[k] and COL.green or COL.red, Enum.TextXAlignment.Right)
        st.Size = UDim2.new(0.25, -8, 1, 0); st.Position = UDim2.new(0.75, 0, 0, 0)
        row.Activated:Connect(function()
            cfg[k] = not cfg[k]
            st.Text = cfg[k] and "ON" or "OFF"
            st.TextColor3 = cfg[k] and COL.green or COL.red
        end)
    end

    local function switchPage(p)
        state.page = p
        mainPage.Visible = (p == "main")
        itemsPage.Visible = (p == "items")
        setPage.Visible = (p == "settings")
        if p == "items" then renderInventory() end
    end

    btnItems.Activated:Connect(function() switchPage("items") end)
    btnSettings.Activated:Connect(function() switchPage("settings") end)
    btnBackInv.Activated:Connect(function() switchPage("main") end)
    btnBackSet.Activated:Connect(function() switchPage("main") end)
    btnStop.Activated:Connect(function()
        getgenv()._APL_KAITUN_RUNNING = false
        gui:Destroy()
    end)
end, debug.traceback)

if not uiOk then
    local errL = txt(root, "UI ERROR: " .. tostring(uiErr), 12, COL.red, Enum.TextXAlignment.Left)
    errL.Size = UDim2.new(1, -20, 1, -50)
    errL.Position = UDim2.fromOffset(10, 44)
    errL.TextWrapped = true
    return
end

-- ============================================================================
-- Kaitun & Auto-Trade Engine
-- ============================================================================
local seenSecrets = {}
local function scanAndLogSecrets(d)
    if not cfg.PROTECT_SECRET then return end
    for id, p in pairs(d.petBag or {}) do
        local def = Pets.Defs and Pets.Defs[p.k]
        if def and isSecretRarity(def.rarity) and not seenSecrets["pet_" .. tostring(id)] then
            seenSecrets["pet_" .. tostring(id)] = true
            sendWebhook("Secret Pet Drop!", ("Pet: %s (ID: %s)"):format(def.name or p.k, tostring(id)), 16729344)
        end
    end
end

local function runNewAccountSetup()
    local d = getData()
    if (tonumber(d.tut) or 0) < 99 then
        setDoing("completing tutorial")
        invoke("Tutorial", "done")
    end
    if cfg.STARTER_ROLL and (tonumber(d.rolls) or 0) <= 10 then
        setDoing("starter roll x10")
        local b = (Defs.Banners and Defs.Banners[1] and Defs.Banners[1].id) or "goldenage"
        invoke("Roll", 10, b, "free")
        task.wait(0.4)
    end
    for _, code in ipairs(cfg.CODES or {}) do
        invoke("Code", code)
        task.wait(0.1)
    end
end

local function runClaims()
    if not cfg.FARM_CLAIMS then return end
    invoke("Claim", "daily")
    invoke("Claim", "group")
    invoke("Claim", "all")
    local d = getData()
    for id, m in pairs(d.missions or {}) do
        if type(m) == "table" and m.done and not m.claimed then
            invoke("Claim", "mission", id)
        end
    end
end

local function runRamen()
    if not cfg.FARM_RAMEN or not Ramen.Meal then return end
    local d = getData()
    if not Ramen.Meal(d) then
        for i = #(Ramen.Meals or {}), 1, -1 do
            local m = Ramen.Meals[i]
            if Ramen.Food(d, m.id) > 0 then
                setDoing("eating ramen: " .. m.id)
                invoke("Ramen", "eat", m.id, false)
                break
            elseif Ramen.MaxCook(d, m.id) > 0 then
                setDoing("cooking ramen: " .. m.id)
                invoke("Ramen", "cook", m.id, 1)
                task.wait(0.2)
                invoke("Ramen", "eat", m.id, false)
                break
            end
        end
    end
end

local function runGuildAndTavern()
    if not cfg.GUILD_AUTO then return end
    local d = getData()
    local view = invoke("Guild", "view")
    if view and not view.guild and cfg.GUILD_NAME ~= "" then
        setDoing("joining guild: " .. cfg.GUILD_NAME)
        local search = invoke("Guild", "browse", cfg.GUILD_NAME)
        local joined = false
        if search and type(search.list) == "table" then
            for _, g in ipairs(search.list) do
                if string.lower(g.name or "") == string.lower(cfg.GUILD_NAME) then
                    local jr = invoke("Guild", "join", g.id)
                    if jr and jr.ok then joined = true break end
                end
            end
        end
        if not joined then invoke("Guild", "create", cfg.GUILD_NAME, 1, 1, 1) end
    end
    invoke("Guild", "checkin")
    invoke("Guild", "claim")
    invoke("Guild", "openbag")

    local tav = d.tav
    if type(tav) == "table" and type(tav.quests) == "table" then
        for idx, q in ipairs(tav.quests) do
            if q.done and not q.claimed then
                invoke("Tavern", "claim", idx)
            elseif not q.sent and type(d.owned) == "table" then
                local party = {}
                for uid in pairs(d.owned) do
                    table.insert(party, uid)
                    if #party >= (q.size or 2) then break end
                end
                if #party >= (q.size or 2) then invoke("Tavern", "send", idx, party) end
            end
        end
    end
end

local function fighterScore(d, id)
    local def = Defs.Chars and Defs.Chars[id]
    if not def then return 0 end
    local lv = (Defs.LevelOf and Defs.LevelOf(d, id)) or 1
    local evo = (d.evo and d.evo[id]) and 1.35 or 1.0
    local div = (Defs.LiveDivines and Defs.LiveDivines[id]) and 10 or 1
    return ((def.rarity or 1) * 1000 + lv * 10) * evo * div
end

local function runTeamAndProgression()
    local d = getData()
    if type(d.owned) ~= "table" then return end

    if cfg.AUTO_TEAM then
        local pool = {}
        for id in pairs(d.owned) do
            if not (cfg.PROTECT_SECRET and Defs.LiveDivines and Defs.LiveDivines[id]) then
                invoke("Level", "dupe", id)
            end
            invoke("Evolve", id)
            table.insert(pool, { id = id, score = fighterScore(d, id) })
        end
        table.sort(pool, function(a, b) return a.score > b.score end)
        local team, pwr = {}, 0
        for i = 1, math.min(Defs.TeamSize or 4, #pool) do
            table.insert(team, pool[i].id)
            pwr = pwr + pool[i].score
        end
        state.teamPower = math.floor(pwr)
        if #team > 0 then fire("SetTeam", team) end
    end

    d = getData()
    if cfg.AUTO_GEAR and type(d.gearBag) == "table" then
        local activeTeam, bestPerSlot, toSalvage = d.team or {}, {}, {}
        for gid, g in pairs(d.gearBag) do
            local r, slot, lv = tonumber(g.r) or 1, tonumber(g.s) or 1, tonumber(g.l) or 1
            bestPerSlot[slot] = bestPerSlot[slot] or {}
            table.insert(bestPerSlot[slot], { id = gid, score = r * 1000 + lv * 10 })
            if not ((cfg.PROTECT_SECRET and r >= 7) or g.lk or r >= 5) and r <= 3 then
                table.insert(toSalvage, gid)
            end
        end
        for slot, list in pairs(bestPerSlot) do
            table.sort(list, function(a, b) return a.score > b.score end)
            for idx, fid in ipairs(activeTeam) do
                if list[idx] then
                    invoke("Gear", "equip", fid, slot, list[idx].id)
                    invoke("Gear", "upgrade", list[idx].id)
                end
            end
        end
        if #toSalvage > 0 then invoke("Gear", "salvagemany", toSalvage) end
    end

    if cfg.AUTO_PET then
        if (tonumber(d.petEggs) or 0) > 0 then
            setDoing("hatching pet egg")
            invoke("Pet", "hatch", 1)
        end
        d = getData()
        local bestPetId, bestScore, byKind = nil, -1, {}
        for pid, p in pairs(d.petBag or {}) do
            local def = Pets.Defs and Pets.Defs[p.k]
            local r = def and def.rarity or 1
            local sc = r * 1000 + (tonumber(p.st) or 0) * 50
            if sc > bestScore then bestScore, bestPetId = sc, pid end
            if not (cfg.PROTECT_SECRET and isSecretRarity(r)) and not p.lk and pid ~= d.petId then
                if r <= 2 then
                    invoke("Pet", "sell", pid)
                else
                    byKind[p.k] = byKind[p.k] or {}
                    table.insert(byKind[p.k], pid)
                end
            end
        end
        if bestPetId and bestPetId ~= d.petId then invoke("Pet", "equip", bestPetId) end
        for _, list in pairs(byKind) do
            if #list >= 2 then invoke("Pet", "fuse", list[1], list[2]) end
        end
    end

    if cfg.AUTO_CREST and (tonumber(d.crestTokens) or 0) > 0 then
        local lead = d.team and d.team[1]
        if lead then
            setDoing("rolling crest on " .. tostring(lead))
            invoke("Crest", "roll", lead)
        end
    end
end

local function runSummon()
    if IS_MAIN then return end
    local d = getData()
    local gems = tonumber(d.gems) or 0
    if cfg.GEM_SEND and (tonumber(d.level) or 1) >= (AuctionMod.MinLevel or 50) and gems >= cfg.GEM_SEND_MIN then
        return
    end
    local mythics = 0
    for id in pairs(d.owned or {}) do
        local def = Defs.Chars and Defs.Chars[id]
        if def and (def.rarity or 0) >= 4 then mythics = mythics + 1 end
    end
    local hasSK = d.owned and d.owned["soulking"] ~= nil
    local mythicDone = mythics >= (cfg.MYTHIC_TARGET_COUNT or 4)
    if (cfg.MYTHIC_ROLL and not mythicDone) or (cfg.SOULKING and mythicDone and not hasSK) then
        local batch = (cfg.ROLL_BATCH == 50 and gems >= 5000) and 50 or 10
        local cost = batch == 50 and 5000 or 1000
        if gems >= cost then
            setDoing(mythicDone and "summoning Soul King x" .. batch or "summoning Mythic x" .. batch)
            local b = (Defs.Banners and Defs.Banners[1] and Defs.Banners[1].id) or "goldenage"
            invoke("Roll", batch, b, nil, nil, nil)
        end
    end
end

local raidBossMap = { gun = "raid_gun", golem = "rb_golem", twin = "rb_twin" }
local raidLoopList = { "raid_gun", "rb_golem", "rb_twin" }
local raidLoopIdx, raidWinsOnBoss = 1, 0

local function runFarming()
    if cfg.FARM_RAID then
        if cfg.RAID_BOSS == "loop" and raidWinsOnBoss >= (cfg.RAID_LOOP_WINS or 5) then
            raidWinsOnBoss = 0
            raidLoopIdx = (raidLoopIdx % #raidLoopList) + 1
        end
        local bossId = cfg.RAID_BOSS == "loop" and raidLoopList[raidLoopIdx] or (raidBossMap[cfg.RAID_BOSS] or "raid_gun")
        for _, diff in ipairs(cfg.RAID_FOCUS and { 3, 2, 1 } or { 1 }) do
            local res = invoke("Raid", "create", diff, bossId)
            if res and res.ok then
                local st = invoke("Raid", "start")
                if st and st.ok then
                    state.modeLabel = "RAID: " .. string.upper(bossId)
                    setDoing("farming raid " .. bossId .. " (diff " .. diff .. ")")
                    raidWinsOnBoss = raidWinsOnBoss + 1
                    state.wins = state.wins + 1
                    return
                end
            end
        end
    end
    if cfg.FARM_BOSSRUSH then
        for id in pairs(BossRush.Bosses or {}) do
            local res = invoke("Rush", "start", id)
            if res and res.ok then
                state.modeLabel = "BOSS RUSH"
                setDoing("boss rush: " .. id)
                state.wins = state.wins + 1
                return
            end
        end
    end
    if cfg.FARM_STORY then
        local d = getData()
        local best = math.max(1, tonumber(d.best) or 1)
        state.modeLabel = "STORY MODE"
        setDoing("story stage " .. best)
        local r = invoke("Story", "start", best, 1)
        if r and r.ok then state.wins = state.wins + 1 end
    end
end

local activeTradeBusy = false
if Net then
    Net.Event("TradeEv").OnClientEvent:Connect(function(ev, payload)
        if ev == "request" and IS_MAIN and not activeTradeBusy then
            activeTradeBusy = true
            setDoing("accepting trade from " .. tostring(payload.from))
            task.spawn(function()
                invoke("Trade", "accept", payload.fromId)
                task.wait(0.8)
                invoke("Trade", "ready", true)
                task.delay(25, function() activeTradeBusy = false end)
            end)
        elseif ev == "update" and IS_MAIN and payload and payload.otherReady and not payload.youReady then
            invoke("Trade", "ready", true)
        elseif ev == "done" or ev == "closed" then
            activeTradeBusy = false
        end
    end)
end

local function serverHop(preferLowPop)
    local ok, res = pcall(function()
        return HttpService:JSONDecode(game:HttpGet(("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=50"):format(game.PlaceId)))
    end)
    if not ok or type(res) ~= "table" or type(res.data) ~= "table" then return end
    for _, srv in ipairs(res.data) do
        if srv.id ~= game.JobId and srv.playing < (srv.maxPlayers - (preferLowPop and 4 or 2)) then
            TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
            task.wait(8)
            break
        end
    end
end

local function runTradeAndGemSend()
    local d = getData()
    if IS_MAIN then
        setDoing("main receiver idle (waiting trades)")
        local gearCount, junk = 0, {}
        for gid, g in pairs(d.gearBag or {}) do
            gearCount = gearCount + 1
            if (tonumber(g.r) or 1) <= 4 and not g.lk then table.insert(junk, gid) end
        end
        if Meta.MaxGear and gearCount >= (Meta.MaxGear(d) - 10) and #junk > 0 then invoke("Gear", "salvagemany", junk) end
        if #Players:GetPlayers() >= (Players.MaxPlayers - 2) then serverHop(true) end
        return
    end

    local targetMain = getAssignedMain()
    if not targetMain then return end

    if cfg.GEM_SEND and (tonumber(d.level) or 1) >= (AuctionMod.MinLevel or 50) and (tonumber(d.gems) or 0) >= cfg.GEM_SEND_MIN then
        local browse = invoke("Auction", "browse", { cat = "gear", sort = "high" })
        if browse and type(browse.list) == "table" then
            for _, item in ipairs(browse.list) do
                if MAIN_SET[string.lower(item.sellerName or "")] and (item.b or 0) <= (d.gems or 0) then
                    setDoing("sending gems via auction to " .. targetMain)
                    invoke("Auction", "buynow", item.id, item.b)
                    break
                end
            end
        end
    end

    local hasTrade = (tonumber(d.petEggs) or 0) > 0
    if not hasTrade then
        for _, g in pairs(d.gearBag or {}) do if (tonumber(g.r) or 1) >= 4 and not g.lk then hasTrade = true break end end
    end
    if not hasTrade then
        for pid, p in pairs(d.petBag or {}) do
            local def = Pets.Defs and Pets.Defs[p.k]
            if pid ~= d.petId and def and isSecretRarity(def.rarity) and not p.lk then hasTrade = true break end
        end
    end
    if not hasTrade then return end

    local mainPlr = Players:FindFirstChild(targetMain)
    if not mainPlr then
        setDoing("hopping to main: " .. targetMain)
        if #Players:GetPlayers() < (Players.MaxPlayers - 1) then serverHop(false) end
        return
    end

    setDoing("trading items to " .. targetMain)
    local askRes = invoke("Trade", "ask", mainPlr.UserId)
    if not (askRes and askRes.ok) then return end
    task.wait(1)
    for gid, g in pairs(d.gearBag or {}) do
        if (tonumber(g.r) or 1) >= 4 and not g.lk then invoke("Trade", "add", "gear", gid) end
    end
    for pid, p in pairs(d.petBag or {}) do
        local def = Pets.Defs and Pets.Defs[p.k]
        if pid ~= d.petId and def and isSecretRarity(def.rarity) and not p.lk then invoke("Trade", "add", "pet", pid) end
    end
    if (tonumber(d.petEggs) or 0) > 0 then invoke("Trade", "add", "egg", "default", d.petEggs) end
    invoke("Trade", "ready", true)
    task.wait(4)
    serverHop(false)
end

-- Live UI Refresh Loop (1s)
task.spawn(function()
    while getgenv()._APL_KAITUN_RUNNING and gui.Parent do
        pcall(function()
            local d = getData()
            local gems = tonumber(d.gems) or 0
            if not state.startGems then state.startGems = gems end

            local lv = tonumber(d.level) or 1
            local xp = tonumber(d.xp) or 0
            local nextXp = math.max(100, lv * 350)
            lvLbl.Text = "LV " .. lv
            xpTextLbl.Text = fmtNum(xp) .. " / " .. fmtNum(nextXp) .. " XP"
            local filled = math.clamp(math.floor((xp / nextXp) * 18), 0, 18)
            for i = 1, 18 do
                xpSegs[i].BackgroundColor3 = i <= filled and COL.green or Color3.fromRGB(36, 40, 48)
            end

            local scrollTotal = 0
            for _, v in pairs(d.scrolls or {}) do scrollTotal = scrollTotal + (tonumber(v) or 0) end
            local secCount = 0
            for _, g in pairs(d.gearBag or {}) do if (tonumber(g.r) or 1) >= 7 then secCount = secCount + 1 end end

            resCards.gems.val.Text = fmtNum(gems)
            resCards.ore.val.Text = fmtNum(d.ore or 0)
            resCards.crest.val.Text = tostring(d.crestTokens or 0)
            resCards.scroll.val.Text = tostring(scrollTotal)
            resCards.eggs.val.Text = tostring(d.petEggs or 0)
            resCards.secret.val.Text = tostring(secCount)

            local bestW = tonumber(d.best) or 1
            local curW = tonumber(d.wave) or 1
            modeLbl.Text = state.modeLabel
            bestLbl.Text = "BEST WAVE " .. bestW
            waveLbl.Text = "WAVE " .. curW
            pwrLbl.Text = "PWR " .. fmtNum(state.teamPower)
            bestWLbl.Text = "BEST W" .. bestW

            local chCur = math.clamp(math.ceil(bestW / (Story.PerChapter or 5)), 1, 13)
            for i = 1, 13 do
                chSegs[i].BackgroundColor3 = (i < chCur and COL.green) or (i == chCur and COL.orange) or Color3.fromRGB(45, 47, 56)
            end

            local team = d.team or {}
            for i = 1, 4 do
                local fid = team[i]
                if fid and Defs.Chars and Defs.Chars[fid] then
                    local flv = (Defs.LevelOf and Defs.LevelOf(d, fid)) or 1
                    local evo = (d.evo and d.evo[fid]) and " EVO" or ""
                    teamSlots[i].name.Text = string.upper(Defs.Chars[fid].name)
                    teamSlots[i].mid.Text = "LV" .. flv
                    teamSlots[i].bot.Text = "S0" .. evo
                else
                    teamSlots[i].name.Text = "-"
                    teamSlots[i].mid.Text = "S0/S0"
                    teamSlots[i].bot.Text = "-"
                end
            end
            local eqPet = d.petId and d.petBag and d.petBag[d.petId]
            if eqPet and Pets.Defs and Pets.Defs[eqPet.k] then
                teamSlots[5].name.Text = string.upper(Pets.Defs[eqPet.k].name)
                teamSlots[5].bot.Text = "S" .. tostring(eqPet.st or 0)
            end

            doingTxt.Text = state.nowDoing
            doingFor.Text = "for " .. math.floor(os.clock() - state.nowDoingAt) .. "s"

            local elapsed = math.max(1, os.clock() - state.startTime)
            local gained = math.max(0, gems - (state.startGems or gems))
            local perHr = (gained / elapsed) * 3600
            timeLbl.Text = "TIME " .. fmtTime(elapsed)
            gemGainLbl.Text = "+" .. fmtNum(gained) .. " GEM"
            wlLbl.Text = string.format("W %d  L %d", state.wins, state.losses)
            rateLbl.Text = string.format("%s gem/hr  -  run %s", fmtNum(perHr), fmtTime(os.clock() - state.runStartTime))
        end)
        task.wait(1)
    end
end)

-- Main Bot Loop
pcall(runNewAccountSetup)
task.spawn(function()
    while getgenv()._APL_KAITUN_RUNNING do
        local d = getData()
        pcall(scanAndLogSecrets, d)
        pcall(runClaims)
        pcall(runRamen)
        pcall(runGuildAndTavern)
        pcall(runTeamAndProgression)
        pcall(runSummon)
        if not IS_MAIN then
            pcall(runFarming)
        end
        pcall(runTradeAndGemSend)
        task.wait(3)
    end
end)
-- CHOZN DUELS v17.9 | Auto Grab restored from v3.3
print("[DEBUG] Chozn Duels script initializing...")
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui           = game:GetService("CoreGui")
local HttpService       = game:GetService("HttpService")

local Player    = Players.LocalPlayer
local PlayerGui    
pcall(function()
    PlayerGui = Player:WaitForChild("PlayerGui", 5)
end)
if not PlayerGui then
    PlayerGui = Player:FindFirstChild("PlayerGui")
end
if not PlayerGui and Player:FindFirstChild("PlayerScripts") then
    PlayerGui = Player:FindFirstChild("PlayerScripts").Parent:FindFirstChild("PlayerGui")
end
if not PlayerGui then
    warn("Could not find PlayerGui, attempting CoreGui fallback...")
    PlayerGui = CoreGui
end

local Character, Humanoid, HRP, Animator
local function setupChar(char)
    Character = char
    Humanoid  = char:WaitForChild("Humanoid")
    HRP       = char:WaitForChild("HumanoidRootPart")
    Animator  = Humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", Humanoid)
    -- Disable collision on all limbs so scattered pieces never block pathing
    for _, obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
            obj.CanCollide = false
        end
    end
    char.DescendantAdded:Connect(function(obj)
        if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
            obj.CanCollide = false
        end
    end)
end
setupChar(Player.Character or Player.CharacterAdded:Wait())
Player.CharacterAdded:Connect(setupChar)

local PURPLE      = Color3.fromRGB(180, 180, 180)  -- grey accent
local PURPLE_DARK = Color3.fromRGB(120, 120, 120)  -- darker grey
local PURPLE_GLOW = Color3.fromRGB(220, 220, 220)  -- bright grey glow
local BG          = Color3.fromRGB(38,  36,  40)   -- dark grey base
local BG_PANEL    = Color3.fromRGB(52,  50,  55)   -- medium grey panel
local BG_INPUT    = Color3.fromRGB(62,  60,  65)   -- slightly lighter grey
local TEXT        = Color3.fromRGB(220, 220, 220)  -- near white text
local TEXT_DIM    = Color3.fromRGB(155, 155, 155)  -- muted grey text
local FONT        = Enum.Font.GothamBold

local Keybinds = {
    AutoGrab      = "T",
    AntiRagdoll   = "P",
    Unwalk        = "U",
    SpeedBoost    = "V",
    Galaxy        = "G",
    SpeedSteal    = "Z",
    AutoRight     = "C",
    AutoLeft      = "L",
    BatAimbot     = "B",
    Float         = "F",
    AutoMedusa    = "M",
    Optimiser     = "O",
    MeleeAimbot   = "N",
    RagdollTP     = "R",
    Taunt         = "-",
}

local FeatureState = {
    AutoGrab      = false,
    AntiRagdoll   = false,
    Unwalk        = false,
    SpeedBoost    = false,
    Galaxy        = false,
    SpeedSteal    = false,
    AutoRight     = false,
    AutoLeft      = false,
    BatAimbot     = false,
    Float         = false,
    AutoMedusa    = false,
    Optimiser     = false,
    MeleeAimbot   = false,
    Taunt         = false,
    RagdollTP     = false,

}

local FeatureCallbacks = {}

local GRAB_HOLD_TIME    = 0.2
local AUTO_STEAL_RADIUS = 8
local BOOST_SPEED       = 60.2
local STEAL_SPEED       = 29.3
local DEFAULT_GRAVITY   = 196.2
local GALAXY_GRAVITY_PCT= 70
local HOP_POWER         = 35
local HOP_COOLDOWN      = 0.08
local FLOAT_HEIGHT      = 16
local MEDUSA_RANGE      = 15
local BAT_SPEED         = 58
local AntiRagdollMode   = "v1"

local CONFIG_FILE = "ChoznDuelsConfig.json"

-- RAGDOLL TP coordinates (AZC)
local RAGDOLL_COORDS = {
    left = {
        Vector3.new(-464.46, -5.85, 23.38),
        Vector3.new(-486.15, -3.50, 23.85)
    },
    right = {
        Vector3.new(-469.95, -5.85, 90.99),
        Vector3.new(-485.91, -3.55, 96.77)
    }
}

local function buildConfigTable()
    return {
        keybinds = Keybinds,
        states = {
            AutoGrab=FeatureState.AutoGrab, AntiRagdoll=FeatureState.AntiRagdoll,
            Unwalk=FeatureState.Unwalk,
            SpeedBoost=FeatureState.SpeedBoost, Galaxy=FeatureState.Galaxy,
            SpeedSteal=FeatureState.SpeedSteal, BatAimbot=FeatureState.BatAimbot,
            Float=FeatureState.Float, AutoMedusa=FeatureState.AutoMedusa,
            Optimiser=FeatureState.Optimiser, MeleeAimbot=FeatureState.MeleeAimbot,
            RagdollTP=FeatureState.RagdollTP, Taunt=FeatureState.Taunt,
        },
        values = {
            BOOST_SPEED=BOOST_SPEED, STEAL_SPEED=STEAL_SPEED,
            GALAXY_GRAVITY_PCT=GALAXY_GRAVITY_PCT, HOP_POWER=HOP_POWER,
            FLOAT_HEIGHT=FLOAT_HEIGHT, MEDUSA_RANGE=MEDUSA_RANGE,
            GRAB_HOLD_TIME=GRAB_HOLD_TIME, AUTO_STEAL_RADIUS=AUTO_STEAL_RADIUS,
            AntiRagdollMode=AntiRagdollMode,
        },
    }
end

local function saveConfig()
    pcall(function() writefile(CONFIG_FILE, HttpService:JSONEncode(buildConfigTable())) end)
end

local savedData = nil
pcall(function()
    if isfile and isfile(CONFIG_FILE) then savedData = HttpService:JSONDecode(readfile(CONFIG_FILE)) end
end)
if savedData then
    local v = savedData.values or {}
    if v.BOOST_SPEED        then BOOST_SPEED        = math.min(v.BOOST_SPEED, 60.2)        end
    if v.STEAL_SPEED        then STEAL_SPEED        = v.STEAL_SPEED        end
    if v.GALAXY_GRAVITY_PCT then GALAXY_GRAVITY_PCT = v.GALAXY_GRAVITY_PCT end
    if v.HOP_POWER          then HOP_POWER          = v.HOP_POWER          end
    if v.FLOAT_HEIGHT       then FLOAT_HEIGHT       = v.FLOAT_HEIGHT       end
    if v.MEDUSA_RANGE       then MEDUSA_RANGE       = v.MEDUSA_RANGE       end
    if v.GRAB_HOLD_TIME     then GRAB_HOLD_TIME     = v.GRAB_HOLD_TIME     end
    if v.AUTO_STEAL_RADIUS  then AUTO_STEAL_RADIUS  = v.AUTO_STEAL_RADIUS  end
    if v.AntiRagdollMode and (v.AntiRagdollMode == "v1" or v.AntiRagdollMode == "v2") then
        AntiRagdollMode = v.AntiRagdollMode
    end
    if savedData.keybinds then
        for k, v2 in pairs(savedData.keybinds) do
            if Keybinds[k] ~= nil or k == "Taunt" then
                Keybinds[k] = v2
            end
        end
    end
end

pcall(function()
    if CoreGui:FindFirstChild("ChoznDuels")   then CoreGui.ChoznDuels:Destroy()   end
    if PlayerGui:FindFirstChild("ChoznDuels") then PlayerGui.ChoznDuels:Destroy() end
end)

print("[DEBUG] Creating ScreenGui...")
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ChoznDuels"; ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
print("[DEBUG] Attempting to parent ScreenGui to CoreGui...")
pcall(function() ScreenGui.Parent = CoreGui end)
print("[DEBUG] ScreenGui.Parent is now:", ScreenGui.Parent)
if ScreenGui.Parent ~= CoreGui then 
    print("[DEBUG] CoreGui parent failed, trying PlayerGui...")
    ScreenGui.Parent = PlayerGui 
    print("[DEBUG] ScreenGui.Parent is now:", ScreenGui.Parent)
end

local function addStroke(parent, color, thickness)
    local s = Instance.new("UIStroke", parent)
    s.Color = color or PURPLE; s.Thickness = thickness or 1.5
    return s
end

local function makeDraggable(frame, handle)
    handle = handle or frame
    local dragging, dragStart, startPos
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = i.Position; startPos = frame.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

-- TOP PILL
local pill = Instance.new("Frame", ScreenGui)
pill.Size = UDim2.new(0,370,0,36); pill.Position = UDim2.new(0.5,-185,0,6)
pill.BackgroundColor3 = BG
Instance.new("UICorner", pill).CornerRadius = UDim.new(0,18)
local pillStroke = addStroke(pill, PURPLE, 1.5)
local pillGrad = Instance.new("UIGradient")
pillGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,   Color3.fromRGB(180,120,255)),
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(100,60,180)),
    ColorSequenceKeypoint.new(0.8, Color3.fromRGB(210,170,255)),
    ColorSequenceKeypoint.new(1,   Color3.fromRGB(180,120,255)),
})
pillGrad.Parent = pillStroke
task.spawn(function()
    while ScreenGui.Parent do
        TweenService:Create(pillGrad, TweenInfo.new(2,Enum.EasingStyle.Linear), {Rotation=360}):Play()
        task.wait(2); pillGrad.Rotation = 0
    end
end)
local pillText = Instance.new("TextLabel", pill)
pillText.Size = UDim2.new(1,0,1,0); pillText.BackgroundTransparency = 1
pillText.Font = FONT; pillText.TextSize = 13; pillText.TextColor3 = PURPLE_GLOW
pillText.Text = "CHOZN DUELS  |  -- FPS  |  --ms"
RunService.Heartbeat:Connect(function(dt)
    local fps = math.floor(1/dt)
    local ok, ping = pcall(function() return math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) end)
    pillText.Text = string.format("CHOZN DUELS  |  %d FPS  |  %dms", fps, ok and ping or 0)
end)

print("[DEBUG] Pill created successfully, proceeding with UI construction...")

-- LIVE SPEED DISPLAY — BillboardGui above head
local speedBillboard = nil
local speedBillboardLabel = nil

local function setupSpeedBillboard(char)
    if speedBillboard then speedBillboard:Destroy() end
    local head = char:WaitForChild("Head", 5)
    if not head then return end
    speedBillboard = Instance.new("BillboardGui", head)
    speedBillboard.Size = UDim2.new(0, 140, 0, 25)
    speedBillboard.StudsOffset = Vector3.new(0, 3, 0)
    speedBillboard.AlwaysOnTop = true
    speedBillboard.ResetOnSpawn = false
    speedBillboardLabel = Instance.new("TextLabel", speedBillboard)
    speedBillboardLabel.Size = UDim2.new(1, 0, 1, 0)
    speedBillboardLabel.BackgroundTransparency = 1
    speedBillboardLabel.TextColor3 = PURPLE_GLOW
    speedBillboardLabel.Font = FONT
    speedBillboardLabel.TextScaled = true
    speedBillboardLabel.TextStrokeTransparency = 0
    speedBillboardLabel.Text = "Speed: 0"
end

Player.CharacterAdded:Connect(setupSpeedBillboard)
if Player.Character then setupSpeedBillboard(Player.Character) end

RunService.Heartbeat:Connect(function()
    local char = Player.Character
    if not char or not speedBillboardLabel then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local spd = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude
    speedBillboardLabel.Text = string.format("Speed: %.1f", spd)
end)

-- MAIN FRAME — single column scrollable, Void Hub style
local FRAME_W, FRAME_H = 380, 620
local main = Instance.new("Frame", ScreenGui)
main.Name = "Main"
main.Size = UDim2.new(0,FRAME_W,0,FRAME_H)
main.Position = UDim2.new(1,-FRAME_W-10,0,20)
main.BackgroundColor3 = BG; main.Active = true
Instance.new("UICorner", main).CornerRadius = UDim.new(0,18)
local mainStroke = addStroke(main, PURPLE, 2)
local strokeGrad = Instance.new("UIGradient", mainStroke)
strokeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,   Color3.fromRGB(180,120,255)),
    ColorSequenceKeypoint.new(0.25, Color3.fromRGB(0,0,0)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(210,170,255)),
    ColorSequenceKeypoint.new(0.75, Color3.fromRGB(0,0,0)),
    ColorSequenceKeypoint.new(1,   Color3.fromRGB(180,120,255)),
})
task.spawn(function()
    local r = 0
    while ScreenGui.Parent do
        r = (r + 3) % 360; strokeGrad.Rotation = r; task.wait(0.02)
    end
end)
local mainGrad = Instance.new("UIGradient", main)
mainGrad.Color = ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(22,14,40)),ColorSequenceKeypoint.new(1,Color3.fromRGB(8,6,14))})
mainGrad.Rotation = 135

-- Floating dots background
for i = 1, 35 do
    local dot = Instance.new("Frame", main)
    dot.Size = UDim2.new(0,math.random(2,3),0,math.random(2,3))
    dot.Position = UDim2.new(math.random(2,98)/100,0,math.random(2,98)/100,0)
    dot.BackgroundColor3 = Color3.fromRGB(210, 140, 160)  -- soft dusty pink
    dot.BackgroundTransparency = math.random(55,75)/100   -- very faint
    dot.BorderSizePixel = 0; dot.ZIndex = 1
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1,0)
    task.spawn(function()
        local sx,sy = dot.Position.X.Scale, dot.Position.Y.Scale
        local ph = math.random()*math.pi*2
        while dot.Parent do
            local t = tick()+ph
            dot.Position = UDim2.new(math.clamp(sx+math.sin(t*0.4)*0.015,0.01,0.99),0,math.clamp(sy+math.cos(t*0.35)*0.012,0.01,0.99),0)
            dot.BackgroundTransparency = 0.55+math.sin(t*1.2+ph)*0.15
            task.wait(0.04)
        end
    end)
end

-- TITLE BAR
local titleBar = Instance.new("Frame", main)
titleBar.Size = UDim2.new(1,0,0,64); titleBar.BackgroundTransparency = 1; titleBar.BorderSizePixel = 0
makeDraggable(main, titleBar)

local accentLine = Instance.new("Frame", titleBar)
accentLine.Size = UDim2.new(0,3,0.6,0); accentLine.Position = UDim2.new(0,18,0.2,0)
accentLine.BackgroundColor3 = PURPLE; accentLine.BorderSizePixel = 0; accentLine.ZIndex = 5
Instance.new("UICorner", accentLine).CornerRadius = UDim.new(1,0)

local titleLabel = Instance.new("TextLabel", titleBar)
titleLabel.Size = UDim2.new(0.7,0,0,32); titleLabel.Position = UDim2.new(0,30,0,10)
titleLabel.BackgroundTransparency = 1; titleLabel.Font = FONT; titleLabel.TextSize = 26
titleLabel.TextColor3 = PURPLE_GLOW; titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Text = "Chozn Duels"; titleLabel.ZIndex = 5

local subLabel = Instance.new("TextLabel", titleBar)
subLabel.Size = UDim2.new(0.7,0,0,16); subLabel.Position = UDim2.new(0,31,0,42)
subLabel.BackgroundTransparency = 1; subLabel.Font = FONT; subLabel.TextSize = 13
subLabel.TextColor3 = TEXT_DIM; subLabel.TextXAlignment = Enum.TextXAlignment.Left
subLabel.Text = "v17.9  by Chozn"; subLabel.ZIndex = 5

local minBtn = Instance.new("TextButton", titleBar)
minBtn.Size = UDim2.new(0,32,0,32); minBtn.Position = UDim2.new(1,-46,0.5,-16)
minBtn.BackgroundColor3 = Color3.fromRGB(100,40,180); minBtn.Text = "−"
minBtn.Font = FONT; minBtn.TextSize = 20; minBtn.TextColor3 = TEXT; minBtn.BorderSizePixel = 0
minBtn.ZIndex = 5; Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0,8)

local openBtn = Instance.new("TextButton", ScreenGui)
openBtn.Size = UDim2.new(0,46,0,46); openBtn.Position = UDim2.new(0,14,0.5,-23)
openBtn.BackgroundColor3 = PURPLE_DARK; openBtn.Text = "N"; openBtn.Font = FONT
openBtn.TextSize = 22; openBtn.TextColor3 = TEXT; openBtn.Visible = false; openBtn.BorderSizePixel = 0
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(1,0)
addStroke(openBtn, PURPLE_GLOW, 1.5); makeDraggable(openBtn)
minBtn.MouseButton1Click:Connect(function() main.Visible = false; openBtn.Visible = true end)
openBtn.MouseButton1Click:Connect(function() main.Visible = true; openBtn.Visible = false end)

-- SINGLE SCROLLABLE COLUMN — Void Hub style
local scrollFrame = Instance.new("ScrollingFrame", main)
scrollFrame.Size = UDim2.new(1,-12,1,-72)
scrollFrame.Position = UDim2.new(0,6,0,68)
scrollFrame.BackgroundTransparency = 1
scrollFrame.BorderSizePixel = 0
scrollFrame.ScrollBarThickness = 3
scrollFrame.ScrollBarImageColor3 = PURPLE
scrollFrame.CanvasSize = UDim2.new(0,0,0,0)
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.ZIndex = 3

local listLayout = Instance.new("UIListLayout", scrollFrame)
listLayout.Padding = UDim.new(0,4)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
local listPad = Instance.new("UIPadding", scrollFrame)
listPad.PaddingTop = UDim.new(0,6)
listPad.PaddingLeft = UDim.new(0,4)
listPad.PaddingRight = UDim.new(0,4)
listPad.PaddingBottom = UDim.new(0,8)

-- For compatibility keep leftCol/rightCol pointing to scrollFrame
local leftCol  = scrollFrame
local rightCol = scrollFrame

-- ─────────────────────────────────────────────
-- VOID HUB STYLE TOGGLE BUILDER
-- ─────────────────────────────────────────────
local toggleButtons   = {}
local listeningForKey = nil
local inputBoxRefs    = {}
local ROW_H   = 44
local GAP_H   = 0  -- UIListLayout handles gaps
local INPUT_H = 30
local _rowOrder = 0
local function nextOrder() _rowOrder = _rowOrder + 1; return _rowOrder end

-- Section label (small greyed text like "COMBAT", "MOVEMENT")
local function addSectionLabel(txt)
    local lbl = Instance.new("TextLabel", scrollFrame)
    lbl.Size = UDim2.new(1,0,0,18)
    lbl.BackgroundTransparency = 1
    lbl.Font = FONT; lbl.TextSize = 10
    lbl.TextColor3 = TEXT_DIM
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = txt:upper()
    lbl.ZIndex = 4; lbl.LayoutOrder = nextOrder()
end

local function addToggle(parent, label, featureId, callback, inputCfg)
    -- parent ignored — everything goes in scrollFrame
    local row = Instance.new("Frame", scrollFrame)
    row.Size = UDim2.new(1,0,0,ROW_H)
    row.BackgroundColor3 = BG_PANEL
    row.BorderSizePixel = 0; row.ZIndex = 3
    row.LayoutOrder = nextOrder()
    Instance.new("UICorner", row).CornerRadius = UDim.new(0,8)

    -- Keybind box (Void Hub style — right side, fixed size like screenshot)
    local kbBadge = Instance.new("TextButton", row)
    kbBadge.Size = UDim2.new(0,42,0,28)
    kbBadge.Position = UDim2.new(1,-100,0.5,-14)
    kbBadge.BackgroundColor3 = Color3.fromRGB(20,20,28)
    kbBadge.BorderSizePixel = 0
    kbBadge.Font = FONT; kbBadge.TextSize = 11
    kbBadge.TextColor3 = TEXT_DIM
    kbBadge.Text = Keybinds[featureId] or "-"
    kbBadge.ZIndex = 5
    Instance.new("UICorner", kbBadge).CornerRadius = UDim.new(0,6)
    local kbStroke = addStroke(kbBadge, PURPLE_DARK, 1)

    -- Label
    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1,-160,1,0); lbl.Position = UDim2.new(0,14,0,0)
    lbl.BackgroundTransparency = 1; lbl.Font = FONT; lbl.TextSize = 13
    lbl.TextColor3 = TEXT; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 4
    lbl.Text = label

    -- Pill toggle
    local pillBg = Instance.new("Frame", row)
    pillBg.Size = UDim2.new(0,46,0,24); pillBg.Position = UDim2.new(1,-54,0.5,-12)
    pillBg.BackgroundColor3 = Color3.fromRGB(40,38,45); pillBg.BorderSizePixel = 0; pillBg.ZIndex = 4
    Instance.new("UICorner", pillBg).CornerRadius = UDim.new(1,0)
    local pillCircle = Instance.new("Frame", pillBg)
    pillCircle.Size = UDim2.new(0,18,0,18); pillCircle.Position = UDim2.new(0,3,0.5,-9)
    pillCircle.BackgroundColor3 = Color3.fromRGB(120,120,130); pillCircle.BorderSizePixel = 0; pillCircle.ZIndex = 5
    Instance.new("UICorner", pillCircle).CornerRadius = UDim.new(1,0)

    local clickBtn = Instance.new("TextButton", row)
    clickBtn.Size = UDim2.new(1,0,1,0); clickBtn.BackgroundTransparency = 1
    clickBtn.Text = ""; clickBtn.ZIndex = 6

    local function updateVisual(on)
        TweenService:Create(pillBg, TweenInfo.new(0.2), {BackgroundColor3 = on and PURPLE or Color3.fromRGB(40,38,45)}):Play()
        TweenService:Create(pillCircle, TweenInfo.new(0.2, Enum.EasingStyle.Back), {
            Position = on and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9),
            BackgroundColor3 = on and Color3.new(1,1,1) or Color3.fromRGB(120,120,130)
        }):Play()
        lbl.TextColor3 = on and PURPLE_GLOW or TEXT
    end
    updateVisual(false)

    clickBtn.MouseButton1Click:Connect(function()
        if listeningForKey then return end
        FeatureState[featureId] = not FeatureState[featureId]
        updateVisual(FeatureState[featureId])
        if callback then callback(FeatureState[featureId]) end
    end)

    kbBadge.MouseButton1Click:Connect(function()
        listeningForKey = featureId
        kbBadge.Text = "..."; kbBadge.TextColor3 = PURPLE_GLOW; kbStroke.Color = PURPLE
    end)

    FeatureCallbacks[featureId] = function(on)
        FeatureState[featureId] = on; updateVisual(on)
        if callback then callback(on) end
        pcall(function() saveConfig() end)
    end

    toggleButtons[featureId] = {btn=row, badge=kbBadge, stroke=kbStroke}

    if inputCfg then
        local inputRow = Instance.new("Frame", scrollFrame)
        inputRow.Size = UDim2.new(1,0,0,INPUT_H)
        inputRow.BackgroundColor3 = BG_PANEL; inputRow.BorderSizePixel = 0
        inputRow.LayoutOrder = nextOrder()
        Instance.new("UICorner", inputRow).CornerRadius = UDim.new(0,8)
        addStroke(inputRow, PURPLE_DARK, 1)
        local ilbl = Instance.new("TextLabel", inputRow)
        ilbl.Size = UDim2.new(0.55,0,1,0); ilbl.BackgroundTransparency = 1
        ilbl.Font = FONT; ilbl.TextSize = 11; ilbl.TextColor3 = TEXT_DIM
        ilbl.TextXAlignment = Enum.TextXAlignment.Left; ilbl.Position = UDim2.new(0,12,0,0)
        ilbl.Text = inputCfg.label
        local box = Instance.new("TextBox", inputRow)
        box.Size = UDim2.new(0.38,-4,0.72,0); box.Position = UDim2.new(0.62,0,0.14,0)
        box.BackgroundColor3 = BG_INPUT; box.BorderSizePixel = 0
        box.Font = FONT; box.TextSize = 12; box.TextColor3 = PURPLE_GLOW
        box.Text = tostring(inputCfg.default); box.ClearTextOnFocus = false
        Instance.new("UICorner", box).CornerRadius = UDim.new(0,4)
        addStroke(box, PURPLE_DARK, 1)
        box.FocusLost:Connect(function()
            local n = tonumber(box.Text)
            if n and n >= inputCfg.min and n <= inputCfg.max then
                inputCfg.varSetter(n); box.TextColor3 = PURPLE_GLOW
                pcall(function() saveConfig() end)
            else
                box.Text = tostring(inputCfg.varGetter()); box.TextColor3 = Color3.fromRGB(255,80,80)
                task.delay(0.8, function() box.TextColor3 = PURPLE_GLOW end)
            end
        end)
        inputBoxRefs[featureId] = box
    end
end

local function addSliderRow(parent, labelTxt, minV, maxV, defaultV, onChange)
    local container = Instance.new("Frame", scrollFrame)
    container.Size = UDim2.new(1,0,0,44)
    container.BackgroundColor3 = BG_PANEL; container.BorderSizePixel = 0
    container.ZIndex = 3; container.LayoutOrder = nextOrder()
    Instance.new("UICorner", container).CornerRadius = UDim.new(0,8)
    local lbl = Instance.new("TextLabel", container)
    lbl.Size = UDim2.new(0.6,0,0,18); lbl.Position = UDim2.new(0,8,0,2)
    lbl.BackgroundTransparency = 1; lbl.Font = FONT; lbl.TextSize = 12
    lbl.TextColor3 = TEXT_DIM; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 4
    lbl.Text = labelTxt
    local valBox = Instance.new("TextBox", container)
    valBox.Size = UDim2.new(0,46,0,20); valBox.Position = UDim2.new(1,-50,0,2)
    valBox.BackgroundColor3 = BG_INPUT; valBox.BorderSizePixel = 0
    valBox.Font = FONT; valBox.TextSize = 12; valBox.TextColor3 = PURPLE_GLOW
    valBox.Text = tostring(defaultV); valBox.ClearTextOnFocus = false; valBox.ZIndex = 4
    Instance.new("UICorner", valBox).CornerRadius = UDim.new(0,5)
    addStroke(valBox, PURPLE_DARK, 1)
    local trackBg = Instance.new("Frame", container)
    trackBg.Size = UDim2.new(0.92,0,0,8); trackBg.Position = UDim2.new(0.04,0,0,28)
    trackBg.BackgroundColor3 = Color3.fromRGB(20,14,36); trackBg.ZIndex = 4
    Instance.new("UICorner", trackBg).CornerRadius = UDim.new(1,0)
    local fill = Instance.new("Frame", trackBg)
    fill.Size = UDim2.new((defaultV-minV)/(maxV-minV),0,1,0)
    fill.BackgroundColor3 = PURPLE; fill.ZIndex = 5
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1,0)
    local thumb = Instance.new("Frame", trackBg)
    thumb.Size = UDim2.new(0,14,0,14); thumb.BackgroundColor3 = Color3.new(1,1,1); thumb.ZIndex = 6
    Instance.new("UICorner", thumb).CornerRadius = UDim.new(1,0)
    local pct = (defaultV-minV)/(maxV-minV)
    fill.Size = UDim2.new(pct,0,1,0); thumb.Position = UDim2.new(pct,-7,0.5,-7)
    local function applyVal(v)
        v = math.clamp(math.floor(v), minV, maxV)
        local r = (v-minV)/(maxV-minV)
        fill.Size = UDim2.new(r,0,1,0); thumb.Position = UDim2.new(r,-7,0.5,-7)
        valBox.Text = tostring(v); onChange(v)
        pcall(function() saveConfig() end)
    end
    local dragging = false
    local sliderBtn = Instance.new("TextButton", trackBg)
    sliderBtn.Size = UDim2.new(1,0,3,0); sliderBtn.Position = UDim2.new(0,0,-1,0)
    sliderBtn.BackgroundTransparency = 1; sliderBtn.Text = ""; sliderBtn.ZIndex = 7
    sliderBtn.MouseButton1Down:Connect(function() dragging = true end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            local rel = (i.Position.X - trackBg.AbsolutePosition.X) / trackBg.AbsoluteSize.X
            applyVal(minV + (maxV-minV)*math.clamp(rel,0,1))
        end
    end)
    valBox.FocusLost:Connect(function()
        local n = tonumber(valBox.Text)
        if n then applyVal(n) else valBox.Text = tostring(defaultV) end
    end)
end

-- KEYBIND LISTENER
-- NOTE: gpe (gameProcessed) is intentionally NOT used to block our keybinds.
-- Roblox marks inputs as gameProcessed=true when a tool is equipped, which
-- would silently swallow Float/SpeedBoost/etc keybinds while holding an item.
local spaceHeld = false
UserInputService.InputBegan:Connect(function(input, gpe)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local key = tostring(input.KeyCode):gsub("Enum.KeyCode.", "")
    if input.KeyCode == Enum.KeyCode.Space then spaceHeld = true end
    -- Only block if a TextBox is focused (typing), not just tool-equipped
    if gpe and UserInputService:GetFocusedTextBox() then return end
    if listeningForKey then
        Keybinds[listeningForKey] = key
        local tb = toggleButtons[listeningForKey]
        if tb then tb.badge.Text = key; tb.badge.TextColor3 = PURPLE_GLOW; tb.stroke.Color = PURPLE_DARK end
        listeningForKey = nil; return
    end
    for featureId, boundKey in pairs(Keybinds) do
        if key == boundKey and FeatureCallbacks[featureId] then
            FeatureCallbacks[featureId](not FeatureState[featureId])
        end
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.Space then spaceHeld = false end
end)

-- ════════════════════════════════════════════
-- FEATURE LOGIC
-- ════════════════════════════════════════════

local function getMoveDir()
    local hum = Character and Character:FindFirstChildOfClass("Humanoid")
    return hum and hum.MoveDirection or Vector3.zero
end

-- SPEED BOOST
local speedConn = nil
local function startSpeedBoost()
    if speedConn then return end
    speedConn = RunService.Heartbeat:Connect(function()
        if not FeatureState.SpeedBoost then return end
        local hrp = Character and Character:FindFirstChild("HumanoidRootPart"); if not hrp then return end
        local md = getMoveDir()
        if md.Magnitude > 0.1 then
            hrp.AssemblyLinearVelocity = Vector3.new(md.X*BOOST_SPEED, hrp.AssemblyLinearVelocity.Y, md.Z*BOOST_SPEED)
        end
    end)
end
local function stopSpeedBoost()
    if speedConn then speedConn:Disconnect(); speedConn = nil end
end

-- GALAXY
local galaxyVectorForce, galaxyAttachment = nil, nil
local galaxyEnabled, hopsEnabled = false, false
local lastHopTime, originalJumpPower = 0, 50

local function captureJumpPower()
    local c = Player.Character; if not c then return end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if hum and hum.JumpPower > 0 then originalJumpPower = hum.JumpPower end
end
task.spawn(function() task.wait(1); captureJumpPower() end)
Player.CharacterAdded:Connect(function() task.wait(1); captureJumpPower() end)

local function setupGalaxyForce()
    pcall(function()
        local c = Player.Character; if not c then return end
        local h = c:FindFirstChild("HumanoidRootPart"); if not h then return end
        if galaxyVectorForce then galaxyVectorForce:Destroy() end
        if galaxyAttachment  then galaxyAttachment:Destroy()  end
        galaxyAttachment = Instance.new("Attachment"); galaxyAttachment.Parent = h
        galaxyVectorForce = Instance.new("VectorForce")
        galaxyVectorForce.Attachment0 = galaxyAttachment
        galaxyVectorForce.ApplyAtCenterOfMass = true
        galaxyVectorForce.RelativeTo = Enum.ActuatorRelativeTo.World
        galaxyVectorForce.Force = Vector3.new(0,0,0)
        galaxyVectorForce.Parent = h
    end)
end

local function updateGalaxyForce()
    if not galaxyEnabled or not galaxyVectorForce then return end
    local c = Player.Character; if not c then return end
    local mass = 0
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") then mass = mass + p:GetMass() end
    end
    local tg = DEFAULT_GRAVITY * (GALAXY_GRAVITY_PCT/100)
    galaxyVectorForce.Force = Vector3.new(0, mass*(DEFAULT_GRAVITY-tg)*0.95, 0)
end

local function adjustGalaxyJump()
    pcall(function()
        local c = Player.Character; if not c then return end
        local hum = c:FindFirstChildOfClass("Humanoid"); if not hum then return end
        if not galaxyEnabled then hum.JumpPower = originalJumpPower; return end
        local ratio = math.sqrt((DEFAULT_GRAVITY*(GALAXY_GRAVITY_PCT/100))/DEFAULT_GRAVITY)
        hum.JumpPower = originalJumpPower * ratio
    end)
end

local function doMiniHop()
    if not hopsEnabled then return end
    pcall(function()
        local h = Character and Character:FindFirstChild("HumanoidRootPart")
        local hum = Character and Character:FindFirstChildOfClass("Humanoid")
        if not h or not hum then return end
        if tick() - lastHopTime < HOP_COOLDOWN then return end
        lastHopTime = tick()
        if hum.FloorMaterial == Enum.Material.Air then
            h.AssemblyLinearVelocity = Vector3.new(h.AssemblyLinearVelocity.X, HOP_POWER, h.AssemblyLinearVelocity.Z)
        end
    end)
end

local function startGalaxy() galaxyEnabled=true; hopsEnabled=true; setupGalaxyForce(); adjustGalaxyJump() end
local function stopGalaxy()
    galaxyEnabled=false; hopsEnabled=false
    if galaxyVectorForce then galaxyVectorForce:Destroy(); galaxyVectorForce=nil end
    if galaxyAttachment  then galaxyAttachment:Destroy();  galaxyAttachment=nil  end
    adjustGalaxyJump()
end

RunService.Heartbeat:Connect(function()
    if hopsEnabled and spaceHeld then doMiniHop() end
    if galaxyEnabled then updateGalaxyForce() end
end)
Player.CharacterAdded:Connect(function()
    if FeatureState.Galaxy then task.wait(0.5); setupGalaxyForce(); adjustGalaxyJump() end
end)

-- SPEED STEAL
local IsStealing, StealProgress = false, 0
local stealSpeedConn = nil
local function startSpeedWhileStealing()
    if stealSpeedConn then return end
    stealSpeedConn = RunService.Heartbeat:Connect(function()
        if not FeatureState.SpeedSteal then return end
        local stealing = false
        pcall(function() stealing = Player:GetAttribute("Stealing") end)
        if not stealing then stealing = IsStealing end
        if not stealing then return end
        local hrp = Character and Character:FindFirstChild("HumanoidRootPart"); if not hrp then return end
        local md = getMoveDir()
        if md.Magnitude > 0.1 then
            hrp.AssemblyLinearVelocity = Vector3.new(md.X*STEAL_SPEED, hrp.AssemblyLinearVelocity.Y, md.Z*STEAL_SPEED)
        end
    end)
end
local function stopSpeedWhileStealing()
    if stealSpeedConn then stealSpeedConn:Disconnect(); stealSpeedConn = nil end
end

-- ════════════════════════════════════════════
-- AUTO GRAB — direct live prompt scan
-- Scans workspace every tick for the nearest live ProximityPrompt
-- No stale cache layers — always grabs what is actually there
-- ════════════════════════════════════════════

local livePromptCache    = {}  -- {prompt, position} rebuilt every SCAN_INTERVAL
local StealCallbacks     = {}  -- prompt -> {holdFns, triggerFns}
local stealLoopConn      = nil
local lastScanTime       = 0
local SCAN_INTERVAL      = 3   -- full rescan every 3 seconds

local function isMyBase(plotName)
    local plots = workspace:FindFirstChild("Plots"); if not plots then return false end
    local plot = plots:FindFirstChild(plotName); if not plot then return false end
    local sign = plot:FindFirstChild("PlotSign"); if not sign then return false end
    local yb = sign:FindFirstChild("YourBase")
    if yb and yb:IsA("BillboardGui") then return yb.Enabled end
    return false
end

-- Rebuilds livePromptCache by walking every podium right now
local function rebuildPromptCache()
    local newCache = {}
    local plots = workspace:FindFirstChild("Plots"); if not plots then livePromptCache = newCache; return end
    for _, plot in ipairs(plots:GetChildren()) do
        if plot:IsA("Model") and not isMyBase(plot.Name) then
            local podiums = plot:FindFirstChild("AnimalPodiums")
            if podiums then
                for _, podium in ipairs(podiums:GetChildren()) do
                    if podium:IsA("Model") then
                        local base   = podium:FindFirstChild("Base")
                        local spawn  = base and base:FindFirstChild("Spawn")
                        local attach = spawn and spawn:FindFirstChild("PromptAttachment")
                        if attach then
                            for _, p in ipairs(attach:GetChildren()) do
                                if p:IsA("ProximityPrompt") and p.Parent then
                                    -- use attachment world position for accurate distance
                                    table.insert(newCache, {
                                        prompt   = p,
                                        position = attach.WorldPosition,
                                    })
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    -- wipe callbacks for prompts no longer in scene
    for prompt in pairs(StealCallbacks) do
        if not prompt.Parent then StealCallbacks[prompt] = nil end
    end
    livePromptCache = newCache
end

local function buildCallbacks(prompt)
    if StealCallbacks[prompt] then return StealCallbacks[prompt] end
    local data = {holdFns={}, triggerFns={}}
    local ok1, c1 = pcall(getconnections, prompt.PromptButtonHoldBegan)
    if ok1 then for _, c in ipairs(c1) do if type(c.Function)=="function" then table.insert(data.holdFns, c.Function) end end end
    local ok2, c2 = pcall(getconnections, prompt.Triggered)
    if ok2 then for _, c in ipairs(c2) do if type(c.Function)=="function" then table.insert(data.triggerFns, c.Function) end end end
    if #data.holdFns > 0 or #data.triggerFns > 0 then
        StealCallbacks[prompt] = data
    end
    return StealCallbacks[prompt]
end

local function attemptSteal(prompt)
    if not prompt or not prompt.Parent then return end
    local data = buildCallbacks(prompt)
    if not data then return end
    IsStealing = true; StealProgress = 0
    task.spawn(function()
        for _, fn in ipairs(data.holdFns) do task.spawn(fn) end
        local holdTime = math.max(GRAB_HOLD_TIME, 0)
        if holdTime > 0 then
            local t0 = tick()
            while tick()-t0 < holdTime do StealProgress = (tick()-t0)/holdTime; task.wait(0.016) end
        end
        StealProgress = 1
        for _, fn in ipairs(data.triggerFns) do task.spawn(fn) end
        task.wait(0.05)
        -- always clear after steal so next grab rebuilds fresh callbacks
        StealCallbacks[prompt] = nil
        IsStealing = false; StealProgress = 0
    end)
end

local function getNearestPrompt()
    local hrp = Character and Character:FindFirstChild("HumanoidRootPart"); if not hrp then return nil end
    local nearest, minDist = nil, math.huge
    for _, entry in ipairs(livePromptCache) do
        if entry.prompt.Parent then
            local d = (hrp.Position - entry.position).Magnitude
            if d < minDist and d <= AUTO_STEAL_RADIUS then
                nearest = entry.prompt; minDist = d
            end
        end
    end
    return nearest
end

-- Initial scan after 2.5s so game has loaded
task.spawn(function()
    task.wait(2.5)
    rebuildPromptCache()
end)

local function startAutoGrab()
    if stealLoopConn then return end
    stealLoopConn = RunService.Heartbeat:Connect(function()
        if not FeatureState.AutoGrab then return end
        -- Periodic rescan
        local now = tick()
        if now - lastScanTime >= SCAN_INTERVAL then
            lastScanTime = now
            rebuildPromptCache()
        end
        if IsStealing then return end
        local prompt = getNearestPrompt(); if not prompt then return end
        attemptSteal(prompt)
    end)
end
local function stopAutoGrab()
    if stealLoopConn then stealLoopConn:Disconnect(); stealLoopConn = nil end
    IsStealing = false; StealProgress = 0
end

-- AUTO WALK — AZC smooth path system with direction blending + velocity smoothing
local pathActive        = false
local lastFlatVel       = Vector3.zero
local PATH_VELOCITY_SPEED = 60.2
local PATH_SECOND_SPEED   = 29.4
local PATH_BASE_STOP      = 1.35
local PATH_MIN_STOP       = 0.65
local PATH_NEXT_POINT_BIAS= 0.45
local PATH_SMOOTH_FACTOR  = 0.12

local RIGHT_WAYPOINTS = {
    {pos=Vector3.new(-470.6,-5.9, 34.4)},
    {pos=Vector3.new(-484.2,-3.9, 21.4)},
    {pos=Vector3.new(-475.6,-5.8, 29.3)},
    {pos=Vector3.new(-473.4,-5.9,111.0)},
}
local LEFT_WAYPOINTS = {
    {pos=Vector3.new(-474.7,-5.9, 91.0)},
    {pos=Vector3.new(-483.4,-3.9, 97.3)},
    {pos=Vector3.new(-474.7,-5.9, 91.0)},
    {pos=Vector3.new(-476.1,-5.5, 25.4)},
}

local autoWalkFeature = nil

local function pathMoveToPoint(hrp, current, nextPoint, speed)
    local conn
    conn = RunService.Heartbeat:Connect(function()
        if not pathActive then conn:Disconnect(); hrp.AssemblyLinearVelocity = Vector3.zero; return end
        local pos     = hrp.Position
        local target  = Vector3.new(current.X, pos.Y, current.Z)
        local dir     = target - pos
        local dist    = dir.Magnitude
        local stopDist = math.clamp(PATH_BASE_STOP - dist*0.04, PATH_MIN_STOP, PATH_BASE_STOP)
        if dist <= stopDist then conn:Disconnect(); hrp.AssemblyLinearVelocity = Vector3.zero; return end
        local moveDir = dir.Unit
        if nextPoint then
            local nextDir = (Vector3.new(nextPoint.X, pos.Y, nextPoint.Z) - pos).Unit
            moveDir = (moveDir + nextDir * PATH_NEXT_POINT_BIAS).Unit
        end
        if lastFlatVel.Magnitude > 0.1 then
            moveDir = (moveDir*(1-PATH_SMOOTH_FACTOR) + lastFlatVel.Unit*PATH_SMOOTH_FACTOR).Unit
        end
        local vel = Vector3.new(moveDir.X*speed, hrp.AssemblyLinearVelocity.Y, moveDir.Z*speed)
        hrp.AssemblyLinearVelocity = vel
        lastFlatVel = Vector3.new(vel.X, 0, vel.Z)
    end)
    while pathActive and (Vector3.new(hrp.Position.X,0,hrp.Position.Z)-Vector3.new(current.X,0,current.Z)).Magnitude > PATH_BASE_STOP do
        RunService.Heartbeat:Wait()
    end
end

local function runStealPath(path)
    local hrp = (Player.Character or Player.CharacterAdded:Wait()):WaitForChild("HumanoidRootPart")
    for i, p in ipairs(path) do
        if not pathActive then return end
        local speed = i > 2 and PATH_SECOND_SPEED or PATH_VELOCITY_SPEED
        local nextP = path[i+1] and path[i+1].pos
        pathMoveToPoint(hrp, p.pos, nextP, speed)
        task.wait()
    end
end

local phaseConn = nil
local function startPhaseThrough()
    if phaseConn then return end
    phaseConn = RunService.Heartbeat:Connect(function()
        if not pathActive then return end
        -- Disable collision on own HumanoidRootPart
        local char = Player.Character
        if char then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp and hrp.CanCollide then
                hrp.CanCollide = false
            end
        end
        -- Disable collision on other players' characters
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= Player and p.Character then
                for _, obj in ipairs(p.Character:GetDescendants()) do
                    if obj:IsA("BasePart") and obj.CanCollide then
                        obj.CanCollide = false
                    end
                end
            end
        end
    end)
end
local function stopPhaseThrough()
    if phaseConn then phaseConn:Disconnect(); phaseConn = nil end
    -- Re-enable collision on own HumanoidRootPart
    local char = Player.Character
    if char then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp and not hrp.CanCollide then
            hrp.CanCollide = true
        end
    end
    -- Re-enable collision on other players' characters
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= Player and p.Character then
            for _, obj in ipairs(p.Character:GetDescendants()) do
                if obj:IsA("BasePart") then obj.CanCollide = true end
            end
        end
    end
end

local function startStealPath(path, featureKey)
    pathActive = true; lastFlatVel = Vector3.zero
    autoWalkFeature = featureKey
    startPhaseThrough()
    task.spawn(function()
        while pathActive do runStealPath(path); task.wait(0.1) end
    end)
end

local function stopStealPath()
    pathActive = false; autoWalkFeature = nil
    stopPhaseThrough()
    local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
    if hrp then hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0) end
end

-- ANTI RAGDOLL
-- AntiRagdollMode declared at top with constants

-- ANTI RAGDOLL V1 — Motor6D restore, ControlModule re-enable, camera fix
local antiRagdollConn = nil
local function startAntiRagdoll()
    if antiRagdollConn then return end
    -- Disable ragdoll states on humanoid so the game can never put us into them
    local char = Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            pcall(function()
                hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
            end)
        end
    end
    antiRagdollConn = RunService.Heartbeat:Connect(function()
        if not FeatureState.AntiRagdoll then return end
        local char = Character; if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid"); local root = char:FindFirstChild("HumanoidRootPart")
        if hum then
            -- Keep ragdoll states disabled every frame so game can't re-enable them
            pcall(function()
                hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
            end)
            local state = hum:GetState()
            if state == Enum.HumanoidStateType.Physics or state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.FallingDown then
                -- Yield to ragdoll TP so it gets its window to teleport first
                if FeatureState.RagdollTP and ragdollActive then return end
                -- Destroy BallSocketConstraints so limbs can't scatter
                pcall(function()
                    for _, obj in ipairs(char:GetDescendants()) do
                        if obj:IsA("BallSocketConstraint") then obj:Destroy()
                        elseif obj:IsA("Attachment") and obj.Name:find("Ragdoll") then obj:Destroy() end
                    end
                end)
                hum:ChangeState(Enum.HumanoidStateType.Running)
                workspace.CurrentCamera.CameraSubject = hum
                pcall(function()
                    local PlayerModule = Player.PlayerScripts:FindFirstChild("PlayerModule")
                    if PlayerModule then
                        local Controls = require(PlayerModule:FindFirstChild("ControlModule"))
                        Controls:Enable()
                    end
                end)
                if root then
                    -- Preserve XZ momentum so anti ragdoll doesn't freeze movement
                    root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
                    root.AssemblyAngularVelocity = Vector3.zero
                end
            end
        end
        -- Only restore Motor6Ds in V1 mode; V2 handles its own restore timing
        if AntiRagdollMode ~= "v2" then
            for _, obj in ipairs(char:GetDescendants()) do
                if obj:IsA("Motor6D") and not obj.Enabled then obj.Enabled = true end
            end
        end
    end)
end
local function stopAntiRagdoll()
    if antiRagdollConn then antiRagdollConn:Disconnect(); antiRagdollConn = nil end
end
Player.CharacterAdded:Connect(function()
    if FeatureState.AntiRagdoll then task.wait(0.5); stopAntiRagdoll(); startAntiRagdoll() end
end)

-- ANTI RAGDOLL V2 — BallSocketConstraint destruction + Motor6D restore + fixed WalkSpeed + fixed CharacterAdded loop
local antiRagdollV2Conn = nil
local arv2Boosting = false

local function arv2IsRagdolled(hum)
    local state = hum:GetState()
    if state == Enum.HumanoidStateType.Physics
    or state == Enum.HumanoidStateType.Ragdoll
    or state == Enum.HumanoidStateType.FallingDown then
        return true
    end
    return false
end

local arv2ScatterDone = false

local function arv2Scatter(char, hum, root)
    pcall(function()
        -- Destroy constraints so pieces scatter, disable collision so pathing doesn't get stuck on them
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("BallSocketConstraint") then
                obj:Destroy()
            elseif obj:IsA("Attachment") and obj.Name:find("Ragdoll") then
                obj:Destroy()
            elseif obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
                obj.CanCollide = false
            end
        end
    end)
    -- Fire recovery multiple times over 0.3s to make sure it sticks
    -- Game sometimes overrides ChangeState a frame later so we repeat to win the race
    local function recover()
        pcall(function()
            if root then root.Anchored = false end
            if hum and hum.Health > 0 then
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                end)
                hum:ChangeState(Enum.HumanoidStateType.Running)
            end
            if root then
                    root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
                    root.AssemblyAngularVelocity = Vector3.zero
                end
            workspace.CurrentCamera.CameraSubject = hum
            pcall(function()
                local PlayerModule = Player.PlayerScripts:FindFirstChild("PlayerModule")
                if PlayerModule then
                    local ok2, ctrl = pcall(require, PlayerModule:FindFirstChild("ControlModule"))
                    if ok2 and ctrl and ctrl.Enable then pcall(function() ctrl:Enable() end) end
                end
            end)
        end)
    end
    recover()
    task.delay(0.05, recover)
    task.delay(0.1,  recover)
    task.delay(0.2,  recover)
    task.delay(0.3,  recover)
end

local function arv2RestoreMotor6D(char, hum)
    -- Restore Motor6Ds after 1.5s so animations come back
    task.delay(1.5, function()
        if not FeatureState.AntiRagdoll or AntiRagdollMode ~= "v2" then return end
        -- Yield to ragdoll TP so it gets its window to teleport first
        if FeatureState.RagdollTP and ragdollActive then return end
        pcall(function()
            for _, obj in ipairs(char:GetDescendants()) do
                if obj:IsA("Motor6D") and not obj.Enabled then obj.Enabled = true end
            end
        end)
    end)
end

local function startAntiRagdollV2()
    if antiRagdollV2Conn then return end
    arv2Boosting = false
    arv2ScatterDone = false
    antiRagdollV2Conn = RunService.Heartbeat:Connect(function()
        if not FeatureState.AntiRagdoll then return end
        local char = Character; if not char then return end
        local hum  = char:FindFirstChildOfClass("Humanoid"); if not hum then return end
        local root = char:FindFirstChild("HumanoidRootPart"); if not root then return end
        if arv2IsRagdolled(hum) then
            if not arv2ScatterDone then
                -- Instant scatter the moment ragdoll is detected
                arv2ScatterDone = true
                arv2Boosting = true
                arv2Scatter(char, hum, root)
                -- Delayed Motor6D restore so broken pose stays briefly then snaps back
                arv2RestoreMotor6D(char, hum)
            end
        elseif arv2Boosting then
            arv2Boosting = false
            arv2ScatterDone = false
        end
    end)
end

local function stopAntiRagdollV2()
    if antiRagdollV2Conn then antiRagdollV2Conn:Disconnect(); antiRagdollV2Conn = nil end
    arv2Boosting = false
end

Player.CharacterAdded:Connect(function()
    -- Properly restarts loop on respawn
    if FeatureState.AntiRagdoll and AntiRagdollMode == "v2" then
        task.wait(0.5)
        stopAntiRagdollV2()
        startAntiRagdollV2()
    end
end)




-- UNWALK
local animFreezeConn = nil
local function enableUnwalk()
    if not Animator then return end
    for _, t in pairs(Animator:GetPlayingAnimationTracks()) do t:Stop() end
    animFreezeConn = Animator.AnimationPlayed:Connect(function(t) t:Stop() end)
end
local function disableUnwalk()
    if animFreezeConn then animFreezeConn:Disconnect(); animFreezeConn = nil end
end
Player.CharacterAdded:Connect(function(char)
    Animator = char:WaitForChild("Humanoid"):FindFirstChildOfClass("Animator")
        or Instance.new("Animator", char:WaitForChild("Humanoid"))
    if animFreezeConn then
        animFreezeConn:Disconnect()
        animFreezeConn = Animator.AnimationPlayed:Connect(function(t) t:Stop() end)
    end
end)

-- BAT AIMBOT
local SlapList = {"Bat","Slap","Iron Slap","Gold Slap","Diamond Slap","Emerald Slap","Ruby Slap","Dark Matter Slap","Flame Slap","Nuclear Slap","Galaxy Slap","Glitched Slap"}
local BAT_HIT_COOLDOWN = 0.18
local batHittingCooldown = false

local function findBat()
    local char = Character; if not char then return nil end
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, ch in ipairs(char:GetChildren()) do if ch:IsA("Tool") and ch.Name:lower():find("bat") then return ch end end
    if bp then for _, ch in ipairs(bp:GetChildren()) do if ch:IsA("Tool") and ch.Name:lower():find("bat") then return ch end end end
    for _, name in ipairs(SlapList) do
        local t = char:FindFirstChild(name) or (bp and bp:FindFirstChild(name)); if t then return t end
    end
end

local function tryHitBat(bat)
    if batHittingCooldown or not bat then return end
    batHittingCooldown = true
    pcall(function()
        bat:Activate()
        local evt = bat:FindFirstChildWhichIsA("RemoteEvent")
        if evt then evt:FireServer() end
    end)
    task.delay(BAT_HIT_COOLDOWN, function() batHittingCooldown = false end)
end

local function findNearestEnemyForAimbot()
    local hrp = Character and Character:FindFirstChild("HumanoidRootPart"); if not hrp then return nil, nil, math.huge end
    local nearest, nearestTorso, nearestDist = nil, nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= Player and p.Character then
            local eh = p.Character:FindFirstChild("HumanoidRootPart")
            local torso = p.Character:FindFirstChild("UpperTorso") or p.Character:FindFirstChild("Torso")
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if eh and hum and hum.Health > 0 then
                local d = (eh.Position - hrp.Position).Magnitude
                if d < nearestDist then nearestDist = d; nearest = eh; nearestTorso = torso or eh end
            end
        end
    end
    return nearest, nearestTorso, nearestDist
end

local aimbotConn = nil

local function flyToTarget(hrp, targetHRP)
    local forward  = Vector3.new(targetHRP.CFrame.LookVector.X, 0, targetHRP.CFrame.LookVector.Z)
    if forward.Magnitude > 0.01 then forward = forward.Unit else forward = Vector3.new(0,0,1) end
    local frontPos = Vector3.new(
        targetHRP.Position.X + forward.X * 2.2,
        targetHRP.Position.Y,
        targetHRP.Position.Z + forward.Z * 2.2
    )
    local diff    = frontPos - hrp.Position
    local flatDir = Vector3.new(diff.X, 0, diff.Z)
    local horizVel = flatDir.Magnitude > 0.1 and flatDir.Unit * BAT_SPEED or Vector3.zero
    local yDiff    = frontPos.Y - hrp.Position.Y
    local vertVel  = math.abs(yDiff) > 0.5 and math.clamp(yDiff * 10, -50, 50) or targetHRP.AssemblyLinearVelocity.Y
    hrp.AssemblyLinearVelocity = Vector3.new(horizVel.X, vertVel, horizVel.Z)
end

local function startBatAimbot()
    if aimbotConn then return end
    if FeatureState.AutoLeft  then FeatureCallbacks.AutoLeft(false)  end
    if FeatureState.AutoRight then FeatureCallbacks.AutoRight(false) end
    aimbotConn = RunService.Heartbeat:Connect(function()
        if not FeatureState.BatAimbot then return end
        local c   = Character; if not c then return end
        local h   = c:FindFirstChild("HumanoidRootPart"); if not h then return end
        local hum = c:FindFirstChildOfClass("Humanoid");  if not hum then return end
        local bat = findBat()
        if bat and bat.Parent ~= c then pcall(function() hum:EquipTool(bat) end) end
        local target, _, dist = findNearestEnemyForAimbot()
        if not target then return end
        if dist > 3.5 then
            flyToTarget(h, target)
        else
            tryHitBat(bat)
            local tv = target.AssemblyLinearVelocity
            local yDiff = target.Position.Y - h.Position.Y
            local vY = math.abs(yDiff) > 0.5 and math.clamp(yDiff * 10, -50, 50) or tv.Y
            h.AssemblyLinearVelocity = Vector3.new(tv.X, vY, tv.Z)
        end
    end)
end

local function stopBatAimbot()
    if aimbotConn then aimbotConn:Disconnect(); aimbotConn = nil end
    batHittingCooldown = false
end
Player.CharacterAdded:Connect(function()
    if FeatureState.BatAimbot then task.wait(0.5); stopBatAimbot(); startBatAimbot() end
end)

-- ════════════════════════════════════════════
-- DROP BRAINROT — lifts 14 studs using same speed as float, then slams -80
-- ════════════════════════════════════════════
local dropConn = nil
local function dropBrainrot()
    if dropConn then dropConn:Disconnect(); dropConn = nil end
    local c = Player.Character; if not c then return end
    local hrp = c:FindFirstChild("HumanoidRootPart"); if not hrp then return end
    local hum = c:FindFirstChildOfClass("Humanoid"); if not hum then return end
    -- Unequip held tool before drop so brainrot releases naturally
    pcall(function() hum:UnequipTools() end)
    local targetY = hrp.Position.Y + 14
    local done = false
    local attempts = 0
    dropConn = RunService.Heartbeat:Connect(function()
        if done then return end
        local c2 = Player.Character; if not c2 then return end
        local h = c2:FindFirstChild("HumanoidRootPart"); if not h then return end
        local diff = targetY - h.Position.Y
        attempts = attempts + 1
        if diff > 0.3 and attempts < 120 then
            h.AssemblyLinearVelocity = Vector3.new(h.AssemblyLinearVelocity.X, math.clamp(diff*20, 5, 80), h.AssemblyLinearVelocity.Z)
        else
            done = true
            dropConn:Disconnect(); dropConn = nil
            -- Use -80 slam
            h.AssemblyLinearVelocity = Vector3.new(h.AssemblyLinearVelocity.X, -80, h.AssemblyLinearVelocity.Z)
        end
    end)
end

-- ════════════════════════════════════════════
-- MELEE AIMBOT
-- Segment-based radius circle ring + aimbot logic
-- ════════════════════════════════════════════
local MeleeAimbot = { Conn = nil, Parts = {}, Align = nil, Attach = nil }
local MELEE_RANGE  = 6
local MA_SEGMENTS  = 60
local MA_THICKNESS = 0.15
local MA_HEIGHT    = 0.2
local MA_LIFT      = 2.5  -- studs above ground
local MA_COLOR     = Color3.fromRGB(180, 180, 180)

local function buildMeleeRing(hrp)
    -- Destroy old parts
    for _, p in ipairs(MeleeAimbot.Parts) do pcall(function() p:Destroy() end) end
    MeleeAimbot.Parts = {}

    local r = MELEE_RANGE
    local points = {}
    for i = 0, MA_SEGMENTS - 1 do
        local a = math.rad(i * 360 / MA_SEGMENTS)
        table.insert(points, Vector3.new(math.cos(a), 0, math.sin(a)) * r)
    end

    for i = 1, #points do
        local p1 = points[i]
        local p2 = points[i % #points + 1]
        local seg = Instance.new("Part")
        seg.Anchored    = true
        seg.CanCollide  = false
        seg.CastShadow  = false
        seg.Material    = Enum.Material.Neon
        seg.Color       = MA_COLOR
        seg.Transparency = 0.25
        seg.Size        = Vector3.new((p2 - p1).Magnitude, MA_HEIGHT, MA_THICKNESS)
        seg.Parent      = workspace
        table.insert(MeleeAimbot.Parts, seg)
    end
end

local function updateMeleeRing(hrp)
    if #MeleeAimbot.Parts == 0 then return end
    local r = MELEE_RANGE
    local origin = Vector3.new(hrp.Position.X, hrp.Position.Y - (hrp.Size.Y / 2) + MA_LIFT, hrp.Position.Z)
    local points = {}
    for i = 0, MA_SEGMENTS - 1 do
        local a = math.rad(i * 360 / MA_SEGMENTS)
        table.insert(points, Vector3.new(math.cos(a), 0, math.sin(a)) * r)
    end
    for i, seg in ipairs(MeleeAimbot.Parts) do
        local p1 = points[i]
        local p2 = points[i % #points + 1]
        local center = (p1 + p2) / 2 + origin
        seg.CFrame = CFrame.new(center, center + Vector3.new(p2.X - p1.X, 0, p2.Z - p1.Z)) * CFrame.Angles(0, math.pi / 2, 0)
    end
end

local function startMeleeAimbot()
    local char = Character or Player.CharacterAdded:Wait()
    local hrp  = char:WaitForChild("HumanoidRootPart")

    buildMeleeRing(hrp)

    MeleeAimbot.Attach = Instance.new("Attachment", hrp)
    MeleeAimbot.Align  = Instance.new("AlignOrientation", hrp)
    MeleeAimbot.Align.Attachment0     = MeleeAimbot.Attach
    MeleeAimbot.Align.Mode            = Enum.OrientationAlignmentMode.OneAttachment
    MeleeAimbot.Align.RigidityEnabled = true

    MeleeAimbot.Conn = RunService.Heartbeat:Connect(function()
        if not FeatureState.MeleeAimbot then stopMeleeAimbot(); return end

        updateMeleeRing(hrp)

        -- Auto disable when holding a brainrot (any tool that isn't Bat or Medusa)
        local holdingBrainrot = false
        for _, obj in ipairs(char:GetChildren()) do
            if obj:IsA("Tool") then
                local n = obj.Name:lower()
                if not n:find("bat") and not n:find("medusa") then
                    holdingBrainrot = true; break
                end
            end
        end
        if holdingBrainrot or IsStealing then
            MeleeAimbot.Align.Enabled = false
            char.Humanoid.AutoRotate  = true
            return
        end

        local target, dmin = nil, MELEE_RANGE
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= Player and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                local d = (p.Character.HumanoidRootPart.Position - hrp.Position).Magnitude
                if d <= dmin then target, dmin = p.Character.HumanoidRootPart, d end
            end
        end
        if target then
            char.Humanoid.AutoRotate  = false
            MeleeAimbot.Align.Enabled = true
            MeleeAimbot.Align.CFrame  = CFrame.lookAt(hrp.Position, Vector3.new(target.Position.X, hrp.Position.Y, target.Position.Z))
            local tool = char:FindFirstChild("Bat") or char:FindFirstChild("Medusa")
            if tool then pcall(function() tool:Activate() end) end
        else
            MeleeAimbot.Align.Enabled = false
            char.Humanoid.AutoRotate  = true
        end
    end)
end

local function stopMeleeAimbot()
    if MeleeAimbot.Conn   then MeleeAimbot.Conn:Disconnect();   MeleeAimbot.Conn  = nil end
    for _, p in ipairs(MeleeAimbot.Parts) do pcall(function() p:Destroy() end) end
    MeleeAimbot.Parts = {}
    if MeleeAimbot.Align  then MeleeAimbot.Align:Destroy();     MeleeAimbot.Align = nil end
    if MeleeAimbot.Attach then MeleeAimbot.Attach:Destroy();    MeleeAimbot.Attach= nil end
    if Character then
        local hum = Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.AutoRotate = true end
    end
end

Player.CharacterAdded:Connect(function()
    if FeatureState.MeleeAimbot then task.wait(0.5); stopMeleeAimbot(); startMeleeAimbot() end
end)

-- ════════════════════════════════════════════
-- ════════════════════════════════════════════
-- FLOAT — velocity-based, locks to origin Y
-- ════════════════════════════════════════════
local floatConn = nil

local function stopFloat()
    if floatConn then floatConn:Disconnect(); floatConn = nil end
    local c = Player.Character
    local hrp = c and c:FindFirstChild("HumanoidRootPart")
    if hrp then
        -- Only slam down if not in broken/recovering state from V2
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        local st = hum and hum:GetState()
        local isRagdolledNow = st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown
        if not isRagdolledNow then
            hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, -80, hrp.AssemblyLinearVelocity.Z)
        end
    end
    pcall(function()
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        if hum then hum.JumpPower = 50 end
    end)
end

local function startFloat()
    if floatConn then floatConn:Disconnect(); floatConn = nil end
    local c = Player.Character; if not c then return end
    local hrp = c:FindFirstChild("HumanoidRootPart"); if not hrp then return end
    local floatOriginY = hrp.Position.Y + FLOAT_HEIGHT
    local wasRagdolled = false
    floatConn = RunService.Heartbeat:Connect(function()
        if not FeatureState.Float then stopFloat(); return end
        local c2 = Player.Character; if not c2 then return end
        local h    = c2:FindFirstChild("HumanoidRootPart"); if not h then return end
        local hum2 = c2:FindFirstChildOfClass("Humanoid")
        -- Pause float correction during ragdoll, re-snapshot Y on recovery so float doesn't fight the knockback
        if hum2 then
            local st = hum2:GetState()
            local isRagdolledNow = st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown
            if isRagdolledNow then wasRagdolled = true; return end
            if wasRagdolled then
                wasRagdolled = false
                -- Re-snapshot immediately, fall through so float applies this frame already
                floatOriginY = h.Position.Y + FLOAT_HEIGHT
            end
        end
        local moveDir = hum2 and hum2.MoveDirection or Vector3.zero
        local diff = floatOriginY - h.Position.Y
        local vertVel
        if math.abs(diff) > 0.8 then
            -- proportional push toward target, stronger the further away
            vertVel = math.clamp(diff * 5, -40, 40)
        else
            -- inside deadzone — bleed velocity toward zero smoothly instead of snapping
            vertVel = h.AssemblyLinearVelocity.Y * 0.85
        end
        if FeatureState.AutoLeft or FeatureState.AutoRight or FeatureState.BatAimbot or FeatureState.AutoGrab then
            h.AssemblyLinearVelocity = Vector3.new(h.AssemblyLinearVelocity.X, vertVel, h.AssemblyLinearVelocity.Z)
        else
            local horizX = moveDir.Magnitude > 0.1 and moveDir.X * BOOST_SPEED or 0
            local horizZ = moveDir.Magnitude > 0.1 and moveDir.Z * BOOST_SPEED or 0
            h.AssemblyLinearVelocity = Vector3.new(horizX, vertVel, horizZ)
        end
    end)
end

Player.CharacterAdded:Connect(function()
    if FeatureState.Float then task.wait(0.5); stopFloat(); startFloat() end
end)

-- ════════════════════════════════════════════
-- RAGDOLL TP — AZC port: double-teleport on ragdoll detection
-- ════════════════════════════════════════════
-- ════════════════════════════════════════════
-- CHOZN TP PANEL — appears when Ragdoll TP is enabled
-- ════════════════════════════════════════════
local RAGDOLL_TP_MODE = "LEFT"
local choznTPPanel = Instance.new("Frame", ScreenGui)
choznTPPanel.Size = UDim2.new(0,160,0,130)
choznTPPanel.Position = UDim2.new(1,-180,0.5,-65)
choznTPPanel.BackgroundColor3 = Color3.fromRGB(38,36,42)
choznTPPanel.BorderSizePixel = 0; choznTPPanel.ZIndex = 100; choznTPPanel.Visible = false
Instance.new("UICorner", choznTPPanel).CornerRadius = UDim.new(0,12)
addStroke(choznTPPanel, Color3.fromRGB(90,88,95), 2)
makeDraggable(choznTPPanel, choznTPPanel)

choznTPPanel.Size = UDim2.new(0,160,0,105)

local choznTPTitle = Instance.new("TextLabel", choznTPPanel)
choznTPTitle.Size = UDim2.new(1,0,0,28); choznTPTitle.BackgroundTransparency = 1
choznTPTitle.Font = FONT; choznTPTitle.TextSize = 14
choznTPTitle.TextColor3 = Color3.new(1,1,1); choznTPTitle.Text = "CHOZN TP"; choznTPTitle.ZIndex = 101

local tpLeftBtn = Instance.new("TextButton", choznTPPanel)
tpLeftBtn.Size = UDim2.new(0,62,0,30); tpLeftBtn.Position = UDim2.new(0,8,0,32)
tpLeftBtn.BackgroundColor3 = Color3.fromRGB(60,58,65); tpLeftBtn.BorderSizePixel = 0; tpLeftBtn.ZIndex = 101
tpLeftBtn.Font = FONT; tpLeftBtn.TextSize = 12; tpLeftBtn.TextColor3 = Color3.new(1,1,1); tpLeftBtn.Text = "LEFT"
Instance.new("UICorner", tpLeftBtn).CornerRadius = UDim.new(0,8)

local tpRightBtn = Instance.new("TextButton", choznTPPanel)
tpRightBtn.Size = UDim2.new(0,62,0,30); tpRightBtn.Position = UDim2.new(0,82,0,32)
tpRightBtn.BackgroundColor3 = Color3.fromRGB(42,40,48); tpRightBtn.BorderSizePixel = 0; tpRightBtn.ZIndex = 101
tpRightBtn.Font = FONT; tpRightBtn.TextSize = 12; tpRightBtn.TextColor3 = Color3.new(1,1,1); tpRightBtn.Text = "RIGHT"
Instance.new("UICorner", tpRightBtn).CornerRadius = UDim.new(0,8)

local tpDisableBtn = Instance.new("TextButton", choznTPPanel)
tpDisableBtn.Size = UDim2.new(1,-16,0,26); tpDisableBtn.Position = UDim2.new(0,8,0,68)
tpDisableBtn.BackgroundColor3 = Color3.fromRGB(42,40,48); tpDisableBtn.BorderSizePixel = 0; tpDisableBtn.ZIndex = 101
tpDisableBtn.Font = FONT; tpDisableBtn.TextSize = 11
tpDisableBtn.TextColor3 = Color3.fromRGB(180,180,180); tpDisableBtn.Text = "DISABLE TP"
Instance.new("UICorner", tpDisableBtn).CornerRadius = UDim.new(0,8)

local function refreshTPBtns()
    tpLeftBtn.BackgroundColor3  = RAGDOLL_TP_MODE == "LEFT"  and Color3.fromRGB(90,88,100) or Color3.fromRGB(60,58,65)
    tpRightBtn.BackgroundColor3 = RAGDOLL_TP_MODE == "RIGHT" and Color3.fromRGB(90,88,100) or Color3.fromRGB(42,40,48)
end

tpLeftBtn.MouseButton1Click:Connect(function()
    RAGDOLL_TP_MODE = "LEFT"; refreshTPBtns()
end)
tpRightBtn.MouseButton1Click:Connect(function()
    RAGDOLL_TP_MODE = "RIGHT"; refreshTPBtns()
end)
tpDisableBtn.MouseButton1Click:Connect(function()
    if FeatureCallbacks.RagdollTP then FeatureCallbacks.RagdollTP(false) end
    choznTPPanel.Visible = false
end)

local ragdollTPHumanoid  = nil
local ragdollWasStanding = true
local ragdollActive      = false

local function ragdollTeleport(pos)
    local char = Player.Character or Player.CharacterAdded:Wait()
    -- Two instant pivots back to back — silent retry if first gets eaten by lag, no visual difference
    pcall(function() char:PivotTo(CFrame.new(pos)) end)
    pcall(function() char:PivotTo(CFrame.new(pos)) end)
end

local function ragdollPerformTeleport()
    if RAGDOLL_TP_MODE == "LEFT" then
        ragdollTeleport(Vector3.new(-474.7, -5.9, 96.0))
        task.spawn(function()
            IsStealing = false; StealProgress = 0
            if FeatureState.AutoRight then FeatureCallbacks.AutoRight(false) end
            if FeatureState.AutoLeft  then FeatureCallbacks.AutoLeft(false)  end
            task.wait(0.1)
            if not FeatureState.BatAimbot then FeatureCallbacks.AutoLeft(true) end
        end)
    elseif RAGDOLL_TP_MODE == "RIGHT" then
        ragdollTeleport(Vector3.new(-474.7, -5.9, 23.0))
        task.spawn(function()
            IsStealing = false; StealProgress = 0
            if FeatureState.AutoLeft  then FeatureCallbacks.AutoLeft(false)  end
            if FeatureState.AutoRight then FeatureCallbacks.AutoRight(false) end
            task.wait(0.1)
            if not FeatureState.BatAimbot then FeatureCallbacks.AutoRight(true) end
        end)
    end
end

local function startRagdollTP()
    ragdollWasStanding = true
    ragdollActive      = false
    local char = Player.Character or Player.CharacterAdded:Wait()
    ragdollTPHumanoid = char:FindFirstChildOfClass("Humanoid")
    RAGDOLL_TP_MODE = "LEFT"; refreshTPBtns()
    choznTPPanel.Visible = true
end

local function stopRagdollTP()
    ragdollActive = false
    choznTPPanel.Visible = false
end

RunService.Heartbeat:Connect(function()
    if not FeatureState.RagdollTP or not ragdollTPHumanoid then
        ragdollActive = false
        return
    end
    local state = ragdollTPHumanoid:GetState()
    if state == Enum.HumanoidStateType.Physics then
        if ragdollWasStanding then task.spawn(ragdollPerformTeleport) end
        ragdollActive      = true
        ragdollWasStanding = false
    else
        ragdollActive      = false
        ragdollWasStanding = true
    end
end)

Player.CharacterAdded:Connect(function(c)
    ragdollActive      = false
    ragdollWasStanding = true
    if FeatureState.RagdollTP then
        task.wait(0.5)
        ragdollTPHumanoid = c:FindFirstChildOfClass("Humanoid")
    end
end)

-- AUTO MEDUSA
local medusaConn, medusaLastUsed = nil, 0
local function startAutoMedusa()
    if medusaConn then return end
    medusaConn = RunService.Heartbeat:Connect(function()
        if not FeatureState.AutoMedusa then stopAutoMedusa(); return end
        if tick() - medusaLastUsed < 2 then return end
        local char = Character; if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart"); if not hrp then return end
        local medusa = nil
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                local n = tool.Name:lower()
                if n:find("medusa") or n:find("head") or n:find("stone") then medusa=tool; break end
            end
        end
        if not medusa then return end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= Player and p.Character then
                local eh = p.Character:FindFirstChild("HumanoidRootPart")
                local ehum = p.Character:FindFirstChildOfClass("Humanoid")
                if eh and ehum and ehum.Health > 0 and (hrp.Position-eh.Position).Magnitude <= MEDUSA_RANGE then
                    pcall(function() medusa:Activate() end); medusaLastUsed = tick(); break
                end
            end
        end
    end)
end
local function stopAutoMedusa()
    if medusaConn then medusaConn:Disconnect(); medusaConn = nil end
end
Player.CharacterAdded:Connect(function()
    if FeatureState.AutoMedusa then task.wait(0.5); stopAutoMedusa(); startAutoMedusa() end
end)

-- OPTIMISER
local optimizerXrayEnabled = false
local optimizerOriginalTransparency = {}

local function setOptimizer(on)
    if on then
        do local ok, v = pcall(function() return getgenv().OPTIMIZER_ACTIVE end); if ok and v then return end end
        pcall(function() if getgenv then getgenv().OPTIMIZER_ACTIVE = true end end)
        pcall(function()
            pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
            pcall(function() settings().Rendering.AmbientOcclusion = false end)
            pcall(function() settings().Rendering.AntiAliasing = false end)
            game:GetService("Lighting").GlobalShadows = false
            game:GetService("Lighting").Brightness  = 3
            game:GetService("Lighting").FogEnd      = 9e9
        end)
        pcall(function()
            for _, obj in ipairs(workspace:GetDescendants()) do
                pcall(function()
                    if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
                    or obj:IsA("Sparkles") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Explosion") then
                        obj:Destroy()
                    elseif obj:IsA("Animator") then
                        obj:Destroy()
                    elseif obj:IsA("BasePart") then
                        obj.CastShadow = false
                        obj.Material = Enum.Material.Plastic
                    end
                end)
            end
        end)
        optimizerXrayEnabled = true
        pcall(function()
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("BasePart") and obj.Anchored and (obj.Name:lower():find("base") or (obj.Parent and obj.Parent.Name:lower():find("base"))) then
                    optimizerOriginalTransparency[obj] = obj.LocalTransparencyModifier
                    obj.LocalTransparencyModifier = 0.85
                end
            end
        end)
    else
        pcall(function() if getgenv then getgenv().OPTIMIZER_ACTIVE = false end end)
        pcall(function()
            pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end)
            game:GetService("Lighting").GlobalShadows = true
            game:GetService("Lighting").Brightness = 2
        end)
        if optimizerXrayEnabled then
            for part, value in pairs(optimizerOriginalTransparency) do
                if part then part.LocalTransparencyModifier = value end
            end
            optimizerOriginalTransparency = {}
            optimizerXrayEnabled = false
        end
    end
end

-- ════════════════════════════════════════════

-- ════════════════════════════════════════════
-- MOBILE GUI — scrollable list, floating quick buttons
-- ════════════════════════════════════════════

-- Destroy any old GUI
pcall(function()
    if CoreGui:FindFirstChild("ChoznMobile") then CoreGui.ChoznMobile:Destroy() end
    if PlayerGui:FindFirstChild("ChoznMobile") then PlayerGui.ChoznMobile:Destroy() end
end)

local MobGui = Instance.new("ScreenGui")
MobGui.Name = "ChoznMobile"
MobGui.ResetOnSpawn = false
MobGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() MobGui.Parent = CoreGui end)
if MobGui.Parent ~= CoreGui then MobGui.Parent = PlayerGui end

-- Main panel — slides in from right
local panel = Instance.new("Frame", MobGui)
panel.Size = UDim2.new(0, 310, 1, -20)
panel.Position = UDim2.new(1, 10, 0, 10)  -- hidden off screen
panel.BackgroundColor3 = Color3.fromRGB(14, 12, 18)
panel.BorderSizePixel = 0
panel.ZIndex = 20
panel.Visible = false
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local panelStroke = Instance.new("UIStroke", panel)
panelStroke.Color = PURPLE_DARK
panelStroke.Thickness = 1.5

-- Header
local header = Instance.new("Frame", panel)
header.Size = UDim2.new(1, 0, 0, 52)
header.BackgroundColor3 = Color3.fromRGB(22, 20, 28)
header.BorderSizePixel = 0; header.ZIndex = 21
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)
local headerCover = Instance.new("Frame", header)
headerCover.Size = UDim2.new(1, 0, 0, 14)
headerCover.Position = UDim2.new(0, 0, 1, -14)
headerCover.BackgroundColor3 = Color3.fromRGB(22, 20, 28)
headerCover.BorderSizePixel = 0; headerCover.ZIndex = 21

local titleLbl = Instance.new("TextLabel", header)
titleLbl.Size = UDim2.new(1, -60, 1, 0)
titleLbl.Position = UDim2.new(0, 14, 0, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.Font = FONT; titleLbl.TextSize = 18
titleLbl.TextColor3 = PURPLE_GLOW
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Text = "Chozn Duels"; titleLbl.ZIndex = 22

local closeBtn = Instance.new("TextButton", header)
closeBtn.Size = UDim2.new(0, 36, 0, 36)
closeBtn.Position = UDim2.new(1, -44, 0.5, -18)
closeBtn.BackgroundColor3 = Color3.fromRGB(50, 30, 30)
closeBtn.BorderSizePixel = 0; closeBtn.ZIndex = 22
closeBtn.Font = FONT; closeBtn.TextSize = 16
closeBtn.TextColor3 = Color3.fromRGB(220, 100, 100)
closeBtn.Text = "✕"
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)
closeBtn.MouseButton1Click:Connect(function()
    panel.Visible = false
end)

-- Scrollable list
local scroll = Instance.new("ScrollingFrame", panel)
scroll.Size = UDim2.new(1, -8, 1, -60)
scroll.Position = UDim2.new(0, 4, 0, 56)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 3
scroll.ScrollBarImageColor3 = PURPLE_DARK
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ZIndex = 21

local listLayout = Instance.new("UIListLayout", scroll)
listLayout.Padding = UDim.new(0, 5)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
local listPad = Instance.new("UIPadding", scroll)
listPad.PaddingTop = UDim.new(0, 6)
listPad.PaddingLeft = UDim.new(0, 4)
listPad.PaddingRight = UDim.new(0, 4)
listPad.PaddingBottom = UDim.new(0, 8)

local function addStroke(parent, color, thickness)
    local s = Instance.new("UIStroke", parent)
    s.Color = color; s.Thickness = thickness
    return s
end

local toggleButtons = {}
local FeatureCallbacks = {}
local _order = 0
local function nextOrder() _order = _order + 1; return _order end

local function addSectionLabel(txt)
    local lbl = Instance.new("TextLabel", scroll)
    lbl.Size = UDim2.new(1, 0, 0, 18)
    lbl.BackgroundTransparency = 1
    lbl.Font = FONT; lbl.TextSize = 10
    lbl.TextColor3 = TEXT_DIM
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = txt:upper(); lbl.ZIndex = 22
    lbl.LayoutOrder = nextOrder()
end

local function addToggle(parent, label, featureId, callback, inputCfg)
    local row = Instance.new("Frame", scroll)
    row.Size = UDim2.new(1, 0, 0, 52)
    row.BackgroundColor3 = BG_PANEL
    row.BorderSizePixel = 0; row.ZIndex = 22
    row.LayoutOrder = nextOrder()
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1, -70, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = FONT; lbl.TextSize = 14
    lbl.TextColor3 = TEXT
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 23; lbl.Text = label

    local pillBg = Instance.new("Frame", row)
    pillBg.Size = UDim2.new(0, 50, 0, 26)
    pillBg.Position = UDim2.new(1, -58, 0.5, -13)
    pillBg.BackgroundColor3 = Color3.fromRGB(40, 38, 45)
    pillBg.BorderSizePixel = 0; pillBg.ZIndex = 23
    Instance.new("UICorner", pillBg).CornerRadius = UDim.new(1, 0)

    local pillDot = Instance.new("Frame", pillBg)
    pillDot.Size = UDim2.new(0, 20, 0, 20)
    pillDot.Position = UDim2.new(0, 3, 0.5, -10)
    pillDot.BackgroundColor3 = Color3.fromRGB(100, 100, 110)
    pillDot.BorderSizePixel = 0; pillDot.ZIndex = 24
    Instance.new("UICorner", pillDot).CornerRadius = UDim.new(1, 0)

    local clickBtn = Instance.new("TextButton", row)
    clickBtn.Size = UDim2.new(1, 0, 1, 0)
    clickBtn.BackgroundTransparency = 1
    clickBtn.Text = ""; clickBtn.ZIndex = 25

    local function updateVisual(on)
        TweenService:Create(pillBg, TweenInfo.new(0.2), {
            BackgroundColor3 = on and PURPLE or Color3.fromRGB(40, 38, 45)
        }):Play()
        TweenService:Create(pillDot, TweenInfo.new(0.2, Enum.EasingStyle.Back), {
            Position = on and UDim2.new(1, -23, 0.5, -10) or UDim2.new(0, 3, 0.5, -10),
            BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(100, 100, 110)
        }):Play()
        lbl.TextColor3 = on and PURPLE_GLOW or TEXT
    end
    updateVisual(false)

    clickBtn.MouseButton1Click:Connect(function()
        FeatureState[featureId] = not FeatureState[featureId]
        updateVisual(FeatureState[featureId])
        if callback then callback(FeatureState[featureId]) end
    end)

    FeatureCallbacks[featureId] = function(on)
        FeatureState[featureId] = on
        updateVisual(on)
        if callback then callback(on) end
        pcall(function() saveConfig() end)
    end

    toggleButtons[featureId] = {row = row, updateVisual = updateVisual}

    if inputCfg then
        local inputRow = Instance.new("Frame", scroll)
        inputRow.Size = UDim2.new(1, 0, 0, 36)
        inputRow.BackgroundColor3 = Color3.fromRGB(28, 26, 34)
        inputRow.BorderSizePixel = 0; inputRow.LayoutOrder = nextOrder()
        Instance.new("UICorner", inputRow).CornerRadius = UDim.new(0, 8)
        addStroke(inputRow, PURPLE_DARK, 1)
        local ilbl = Instance.new("TextLabel", inputRow)
        ilbl.Size = UDim2.new(0.58, 0, 1, 0); ilbl.BackgroundTransparency = 1
        ilbl.Font = FONT; ilbl.TextSize = 11; ilbl.TextColor3 = TEXT_DIM
        ilbl.TextXAlignment = Enum.TextXAlignment.Left
        ilbl.Position = UDim2.new(0, 12, 0, 0); ilbl.Text = inputCfg.label
        local box = Instance.new("TextBox", inputRow)
        box.Size = UDim2.new(0.38, -4, 0.7, 0)
        box.Position = UDim2.new(0.62, 0, 0.15, 0)
        box.BackgroundColor3 = BG_INPUT; box.BorderSizePixel = 0
        box.Font = FONT; box.TextSize = 13; box.TextColor3 = PURPLE_GLOW
        box.Text = tostring(inputCfg.default); box.ClearTextOnFocus = false
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
        box.FocusLost:Connect(function()
            local n = tonumber(box.Text)
            if n and n >= inputCfg.min and n <= inputCfg.max then
                inputCfg.varSetter(n); box.TextColor3 = PURPLE_GLOW
                pcall(function() saveConfig() end)
            else
                box.Text = tostring(inputCfg.varGetter())
                box.TextColor3 = Color3.fromRGB(255, 80, 80)
                task.delay(0.8, function() box.TextColor3 = PURPLE_GLOW end)
            end
        end)
    end
end

local function addSliderRow(parent, labelTxt, minV, maxV, defaultV, onChange)
    local container = Instance.new("Frame", scroll)
    container.Size = UDim2.new(1, 0, 0, 52)
    container.BackgroundColor3 = BG_PANEL
    container.BorderSizePixel = 0; container.ZIndex = 22
    container.LayoutOrder = nextOrder()
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 10)

    local lbl = Instance.new("TextLabel", container)
    lbl.Size = UDim2.new(0.6, 0, 0, 22); lbl.Position = UDim2.new(0, 12, 0, 4)
    lbl.BackgroundTransparency = 1; lbl.Font = FONT; lbl.TextSize = 12
    lbl.TextColor3 = TEXT_DIM; lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 23; lbl.Text = labelTxt

    local valLbl = Instance.new("TextLabel", container)
    valLbl.Size = UDim2.new(0.35, 0, 0, 22); valLbl.Position = UDim2.new(0.65, 0, 0, 4)
    valLbl.BackgroundTransparency = 1; valLbl.Font = FONT; valLbl.TextSize = 12
    valLbl.TextColor3 = PURPLE_GLOW; valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.ZIndex = 23; valLbl.Text = tostring(defaultV)

    local trackBg = Instance.new("Frame", container)
    trackBg.Size = UDim2.new(1, -24, 0, 8); trackBg.Position = UDim2.new(0, 12, 0, 34)
    trackBg.BackgroundColor3 = Color3.fromRGB(28, 26, 34); trackBg.ZIndex = 23
    Instance.new("UICorner", trackBg).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", trackBg)
    local pct = (defaultV - minV) / (maxV - minV)
    fill.Size = UDim2.new(pct, 0, 1, 0)
    fill.BackgroundColor3 = PURPLE; fill.ZIndex = 24
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local function applyVal(v)
        v = math.clamp(math.floor(v), minV, maxV)
        local r = (v - minV) / (maxV - minV)
        fill.Size = UDim2.new(r, 0, 1, 0)
        valLbl.Text = tostring(v); onChange(v)
        pcall(function() saveConfig() end)
    end

    local dragging = false
    local sliderBtn = Instance.new("TextButton", trackBg)
    sliderBtn.Size = UDim2.new(1, 0, 4, 0); sliderBtn.Position = UDim2.new(0, 0, -1.5, 0)
    sliderBtn.BackgroundTransparency = 1; sliderBtn.Text = ""; sliderBtn.ZIndex = 25

    sliderBtn.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
        end
    end)
    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement) then
            local rel = (inp.Position.X - trackBg.AbsolutePosition.X) / trackBg.AbsoluteSize.X
            applyVal(minV + (maxV - minV) * math.clamp(rel, 0, 1))
        end
    end)
end

-- Refresh anti ragdoll mode (needed for config restore)
local refreshAntiRagdollMode = nil

-- Build all toggles
addSectionLabel("Combat")
addToggle(nil, "Auto Grab",    "AutoGrab",    function(on) if on then startAutoGrab()           else stopAutoGrab()           end end)
addToggle(nil, "Anti Ragdoll", "AntiRagdoll", function(on)
    if on then
        if AntiRagdollMode == "v2" then startAntiRagdollV2() else startAntiRagdoll() end
    else stopAntiRagdoll(); stopAntiRagdollV2() end
end)
do
    local selRow = Instance.new("Frame", scroll)
    selRow.Size = UDim2.new(1, 0, 0, 34); selRow.LayoutOrder = nextOrder()
    selRow.BackgroundColor3 = BG_PANEL; selRow.BorderSizePixel = 0
    Instance.new("UICorner", selRow).CornerRadius = UDim.new(0, 8)
    addStroke(selRow, PURPLE_DARK, 1)
    local selLbl = Instance.new("TextLabel", selRow)
    selLbl.Size = UDim2.new(0.4, 0, 1, 0); selLbl.Position = UDim2.new(0, 12, 0, 0)
    selLbl.BackgroundTransparency = 1; selLbl.Font = FONT; selLbl.TextSize = 11
    selLbl.TextColor3 = TEXT_DIM; selLbl.TextXAlignment = Enum.TextXAlignment.Left
    selLbl.Text = "Mode"
    local v1Btn = Instance.new("TextButton", selRow)
    v1Btn.Size = UDim2.new(0, 44, 0, 24); v1Btn.Position = UDim2.new(1, -98, 0.5, -12)
    v1Btn.Font = FONT; v1Btn.TextSize = 11; v1Btn.Text = "V1"
    v1Btn.BackgroundColor3 = PURPLE; v1Btn.BorderSizePixel = 0
    Instance.new("UICorner", v1Btn).CornerRadius = UDim.new(0, 6)
    local v2Btn = Instance.new("TextButton", selRow)
    v2Btn.Size = UDim2.new(0, 44, 0, 24); v2Btn.Position = UDim2.new(1, -50, 0.5, -12)
    v2Btn.Font = FONT; v2Btn.TextSize = 11; v2Btn.Text = "V2"
    v2Btn.BackgroundColor3 = Color3.fromRGB(28, 26, 34); v2Btn.BorderSizePixel = 0
    Instance.new("UICorner", v2Btn).CornerRadius = UDim.new(0, 6)
    local function refreshModeBtns()
        v1Btn.BackgroundColor3 = AntiRagdollMode == "v1" and PURPLE or Color3.fromRGB(28, 26, 34)
        v1Btn.TextColor3 = AntiRagdollMode == "v1" and Color3.new(1,1,1) or TEXT_DIM
        v2Btn.BackgroundColor3 = AntiRagdollMode == "v2" and PURPLE or Color3.fromRGB(28, 26, 34)
        v2Btn.TextColor3 = AntiRagdollMode == "v2" and Color3.new(1,1,1) or TEXT_DIM
    end
    refreshAntiRagdollMode = refreshModeBtns; refreshModeBtns()
    v1Btn.MouseButton1Click:Connect(function()
        AntiRagdollMode = "v1"; refreshModeBtns()
        if FeatureState.AntiRagdoll then stopAntiRagdollV2(); startAntiRagdoll() end
    end)
    v2Btn.MouseButton1Click:Connect(function()
        AntiRagdollMode = "v2"; refreshModeBtns()
        if FeatureState.AntiRagdoll then stopAntiRagdoll(); startAntiRagdollV2() end
    end)
end
addToggle(nil, "Bat Aimbot",   "BatAimbot",   function(on) if on then startBatAimbot() else stopBatAimbot() end end)
addSectionLabel("Movement")
addToggle(nil, "Auto Right",   "AutoRight",   function(on)
    if on then
        if FeatureState.BatAimbot then FeatureState.AutoRight = false; return end
        if FeatureState.AutoLeft then FeatureCallbacks.AutoLeft(false) end
        startStealPath(RIGHT_WAYPOINTS, "AutoRight")
    else stopStealPath() end
end)
addToggle(nil, "Auto Left",    "AutoLeft",    function(on)
    if on then
        if FeatureState.BatAimbot then FeatureState.AutoLeft = false; return end
        if FeatureState.AutoRight then FeatureCallbacks.AutoRight(false) end
        startStealPath(LEFT_WAYPOINTS, "AutoLeft")
    else stopStealPath() end
end)
addToggle(nil, "Speed Boost",  "SpeedBoost",  function(on) if on then startSpeedBoost()         else stopSpeedBoost()         end end)
addSliderRow(nil, "Boost Speed", 1, 60.2, BOOST_SPEED, function(v) BOOST_SPEED = v end)
addToggle(nil, "Speed Steal",  "SpeedSteal",  function(on) if on then startSpeedWhileStealing() else stopSpeedWhileStealing() end end,
    {label="Steal Speed", default=STEAL_SPEED, min=1, max=200,
     varGetter=function() return STEAL_SPEED end, varSetter=function(v) STEAL_SPEED=v end})
addToggle(nil, "Galaxy Mode",  "Galaxy",      function(on) if on then startGalaxy() else stopGalaxy() end end,
    {label="Gravity %", default=GALAXY_GRAVITY_PCT, min=1, max=99,
     varGetter=function() return GALAXY_GRAVITY_PCT end,
     varSetter=function(v) GALAXY_GRAVITY_PCT=v; if galaxyEnabled then updateGalaxyForce() end end})
addSectionLabel("Utility")
addToggle(nil, "Float",        "Float",       function(on)
    if on then
        if FeatureState.BatAimbot then FeatureState.Float = false; return end
        startFloat()
    else stopFloat() end
end,
    {label="Float Height", default=FLOAT_HEIGHT, min=1, max=50,
     varGetter=function() return FLOAT_HEIGHT end, varSetter=function(v) FLOAT_HEIGHT=v end})
addToggle(nil, "Auto Medusa",  "AutoMedusa",  function(on) if on then startAutoMedusa()  else stopAutoMedusa()  end end,
    {label="Medusa Range", default=MEDUSA_RANGE, min=1, max=60,
     varGetter=function() return MEDUSA_RANGE end, varSetter=function(v) MEDUSA_RANGE=v end})
addToggle(nil, "Melee Aimbot", "MeleeAimbot", function(on) if on then startMeleeAimbot() else stopMeleeAimbot() end end)
addToggle(nil, "Unwalk",       "Unwalk",      function(on) if on then enableUnwalk()     else disableUnwalk()   end end)
addToggle(nil, "Optimiser",    "Optimiser",   function(on) setOptimizer(on) end)
addToggle(nil, "Ragdoll TP",   "RagdollTP",   function(on) if on then startRagdollTP()   else stopRagdollTP()   end end)
addToggle(nil, "Taunt",        "Taunt",       function(on) if on then startTaunt()       else stopTaunt()       end end)
addToggle(nil, "Auto Grab",    "AutoGrab",    function(on) if on then startAutoGrab()    else stopAutoGrab()    end end)
-- Drop Brainrot
do
    local btn = Instance.new("TextButton", scroll)
    btn.Size = UDim2.new(1, 0, 0, 52); btn.BackgroundColor3 = BG_PANEL
    btn.BorderSizePixel = 0; btn.Font = FONT; btn.TextSize = 14
    btn.TextColor3 = PURPLE_GLOW; btn.Text = "Drop Brainrot"; btn.ZIndex = 22
    btn.LayoutOrder = nextOrder()
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
    addStroke(btn, PURPLE_DARK, 1)
    btn.MouseButton1Click:Connect(function()
        dropBrainrot()
        TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = PURPLE}):Play()
        task.delay(0.2, function()
            TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = BG_PANEL}):Play()
        end)
    end)
end
addSectionLabel("Performance")
do
    local btn = Instance.new("TextButton", scroll)
    btn.Size = UDim2.new(1, 0, 0, 52); btn.BackgroundColor3 = BG_PANEL
    btn.BorderSizePixel = 0; btn.Font = FONT; btn.TextSize = 14
    btn.TextColor3 = PURPLE_GLOW; btn.Text = "Anti Lag"; btn.ZIndex = 22
    btn.LayoutOrder = nextOrder()
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
    addStroke(btn, PURPLE_DARK, 1)
    btn.MouseButton1Click:Connect(function()
        btn.Text = "Running..."
        runAntiLag()
        task.delay(1.5, function() btn.Text = "Anti Lag ✓"; task.delay(2, function() btn.Text = "Anti Lag" end) end)
    end)
end
do
    local btn = Instance.new("TextButton", scroll)
    btn.Size = UDim2.new(1, 0, 0, 52); btn.BackgroundColor3 = BG_PANEL
    btn.BorderSizePixel = 0; btn.Font = FONT; btn.TextSize = 14
    btn.TextColor3 = PURPLE_GLOW; btn.Text = "Ultra FPS Boost"; btn.ZIndex = 22
    btn.LayoutOrder = nextOrder()
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
    addStroke(btn, PURPLE_DARK, 1)
    btn.MouseButton1Click:Connect(function()
        btn.Text = "Boosting..."
        runUltraFPS()
        task.delay(1.5, function() btn.Text = "Ultra FPS ✓"; task.delay(2, function() btn.Text = "Ultra FPS Boost" end) end)
    end)
end

-- Save Config
do
    local btn = Instance.new("TextButton", scroll)
    btn.Size = UDim2.new(1, 0, 0, 52); btn.BackgroundColor3 = Color3.fromRGB(30, 26, 50)
    btn.BorderSizePixel = 0; btn.Font = FONT; btn.TextSize = 14
    btn.TextColor3 = PURPLE_GLOW; btn.Text = "SAVE CONFIG"; btn.ZIndex = 22
    btn.LayoutOrder = nextOrder()
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
    addStroke(btn, PURPLE, 1.5)
    btn.MouseButton1Click:Connect(function()
        saveConfig()
        btn.Text = "✓ SAVED!"
        TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(25, 60, 35)}):Play()
        task.delay(1.5, function()
            btn.Text = "SAVE CONFIG"
            TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(30, 26, 50)}):Play()
        end)
    end)
end

-- ════════════════════════════════════════════
-- FLOATING QUICK BUTTONS — draggable, assignable
-- 6 buttons in 2x3 grid, tap & hold to reassign
-- ════════════════════════════════════════════
local QB_FEATURES = {
    {id="AutoLeft",  label="AUTO\nLEFT"},
    {id="AutoRight", label="AUTO\nRIGHT"},
    {id="BatAimbot", label="BAT\nAIMBOT"},
    {id="Float",     label="FLOAT"},
    {id="Drop",      label="DROP\nBROT"},
    {id="RagdollTP", label="RAG\nTP"},
}

-- Which feature each slot is assigned to (slot 1-6)
local slotAssignments = {
    "AutoLeft", "AutoRight", "BatAimbot", "Float", "Drop", "RagdollTP"
}

local qbGui = Instance.new("ScreenGui")
qbGui.Name = "ChoznQB"; qbGui.ResetOnSpawn = false
qbGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() qbGui.Parent = CoreGui end)
if qbGui.Parent ~= CoreGui then qbGui.Parent = PlayerGui end

-- Draggable container
local qbFrame = Instance.new("Frame", qbGui)
qbFrame.Size = UDim2.new(0, 156, 0, 272)
qbFrame.Position = UDim2.new(1, -166, 1, -282)
qbFrame.BackgroundTransparency = 1
qbFrame.ZIndex = 40
qbFrame.Active = true

-- Drag logic for the whole grid
do
    local dragging, dragStart, startPos
    qbFrame.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = inp.Position
            startPos = qbFrame.Position
        end
    end)
    qbFrame.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.Touch then
            local d = inp.Position - dragStart
            qbFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset+d.X, startPos.Y.Scale, startPos.Y.Offset+d.Y)
        end
    end)
    qbFrame.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
end

local BTN_W, BTN_H, GAP = 72, 68, 4
local slotBtns = {}
local reassignMode = false
local reassignSlot = nil

-- All available features for reassignment
local ALL_FEATURES = {
    {id="AutoLeft",  label="AUTO\nLEFT"},
    {id="AutoRight", label="AUTO\nRIGHT"},
    {id="BatAimbot", label="BAT\nAIMBOT"},
    {id="Float",     label="FLOAT"},
    {id="Drop",      label="DROP\nBROT"},
    {id="RagdollTP", label="RAG\nTP"},
    {id="AutoGrab",  label="AUTO\nGRAB"},
    {id="AntiRagdoll", label="ANTI\nRAG"},
    {id="SpeedBoost", label="SPEED\nBOOST"},
    {id="Galaxy",    label="GALAXY"},
    {id="MeleeAimbot", label="MELEE\nAIM"},
    {id="Taunt",     label="TAUNT"},
}

local function getLabel(id)
    for _, f in ipairs(ALL_FEATURES) do
        if f.id == id then return f.label end
    end
    return id
end

local function refreshSlot(slotIdx)
    local btn = slotBtns[slotIdx]
    if not btn then return end
    local id = slotAssignments[slotIdx]
    btn.Text = getLabel(id)
    local on = id ~= "Drop" and FeatureState[id]
    btn.BackgroundColor3 = on and Color3.fromRGB(50,48,58) or Color3.fromRGB(18,16,22)
    btn.TextColor3 = on and PURPLE_GLOW or TEXT_DIM
end

-- Picker panel — shows when reassigning a slot
local pickerPanel = Instance.new("Frame", qbGui)
pickerPanel.Size = UDim2.new(0, 220, 0, 320)
pickerPanel.Position = UDim2.new(0.5, -110, 0.5, -160)
pickerPanel.BackgroundColor3 = Color3.fromRGB(18, 16, 24)
pickerPanel.BorderSizePixel = 0; pickerPanel.ZIndex = 60; pickerPanel.Visible = false
Instance.new("UICorner", pickerPanel).CornerRadius = UDim.new(0, 12)
addStroke(pickerPanel, PURPLE_DARK, 1.5)

local pickerTitle = Instance.new("TextLabel", pickerPanel)
pickerTitle.Size = UDim2.new(1, 0, 0, 32); pickerTitle.BackgroundTransparency = 1
pickerTitle.Font = FONT; pickerTitle.TextSize = 13; pickerTitle.TextColor3 = TEXT_DIM
pickerTitle.Text = "Tap to assign to slot"
pickerTitle.ZIndex = 61

local pickerScroll = Instance.new("ScrollingFrame", pickerPanel)
pickerScroll.Size = UDim2.new(1, -8, 1, -44)
pickerScroll.Position = UDim2.new(0, 4, 0, 36)
pickerScroll.BackgroundTransparency = 1; pickerScroll.BorderSizePixel = 0
pickerScroll.ScrollBarThickness = 2
pickerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
pickerScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
pickerScroll.ZIndex = 61

local pickerLayout = Instance.new("UIListLayout", pickerScroll)
pickerLayout.Padding = UDim.new(0, 4)

for _, feat in ipairs(ALL_FEATURES) do
    local pb = Instance.new("TextButton", pickerScroll)
    pb.Size = UDim2.new(1, 0, 0, 44)
    pb.BackgroundColor3 = BG_PANEL; pb.BorderSizePixel = 0
    pb.Font = FONT; pb.TextSize = 13; pb.TextColor3 = TEXT
    pb.Text = feat.label:gsub("\n", " "); pb.ZIndex = 62
    Instance.new("UICorner", pb).CornerRadius = UDim.new(0, 8)
    pb.MouseButton1Click:Connect(function()
        if reassignSlot then
            slotAssignments[reassignSlot] = feat.id
            refreshSlot(reassignSlot)
            reassignSlot = nil
            pickerPanel.Visible = false
        end
    end)
end

-- Build the 6 grid buttons
for i, slotId in ipairs(slotAssignments) do
    local col = (i-1) % 2
    local row = math.floor((i-1) / 2)

    local btn = Instance.new("TextButton", qbFrame)
    btn.Size = UDim2.new(0, BTN_W, 0, BTN_H)
    btn.Position = UDim2.new(0, col*(BTN_W+GAP), 0, row*(BTN_H+GAP))
    btn.BackgroundColor3 = Color3.fromRGB(18,16,22)
    btn.BorderSizePixel = 0; btn.ZIndex = 41
    btn.Font = FONT; btn.TextSize = 11
    btn.TextColor3 = TEXT_DIM
    btn.Text = getLabel(slotId)
    btn.TextWrapped = true
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 12)
    addStroke(btn, Color3.fromRGB(60,58,65), 1.5)
    slotBtns[i] = btn

    local holdStart = nil
    local HOLD_TIME = 0.6

    btn.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then
            holdStart = tick()
        end
    end)
    btn.InputEnded:Connect(function(inp)
        if inp.UserInputType ~= Enum.UserInputType.Touch then return end
        local elapsed = holdStart and (tick() - holdStart) or 0
        holdStart = nil
        if elapsed >= HOLD_TIME then
            -- Long press = open reassign picker
            reassignSlot = i
            pickerPanel.Visible = true
        else
            -- Tap = toggle the feature
            local id = slotAssignments[i]
            if id == "Drop" then
                dropBrainrot()
            elseif FeatureCallbacks[id] then
                FeatureCallbacks[id](not FeatureState[id])
            end
            refreshSlot(i)
        end
    end)

    -- Sync visual with feature state
    if slotId ~= "Drop" then
        task.spawn(function()
            while btn.Parent do
                task.wait(0.15)
                refreshSlot(i)
            end
        end)
    end
end

-- MENU button
local menuBtn = Instance.new("TextButton", qbGui)
menuBtn.Size = UDim2.new(0, 156, 0, 40)
menuBtn.Position = UDim2.new(1, -166, 1, -46)
menuBtn.BackgroundColor3 = Color3.fromRGB(22, 20, 28)
menuBtn.BorderSizePixel = 0; menuBtn.ZIndex = 41
menuBtn.Font = FONT; menuBtn.TextSize = 13
menuBtn.TextColor3 = TEXT_DIM; menuBtn.Text = "MENU"
Instance.new("UICorner", menuBtn).CornerRadius = UDim.new(0, 10)
addStroke(menuBtn, Color3.fromRGB(80, 78, 88), 1.5)
menuBtn.MouseButton1Click:Connect(function()
    panel.Visible = not panel.Visible
    menuBtn.TextColor3 = panel.Visible and PURPLE_GLOW or TEXT_DIM
end)

if savedData and savedData.states then
    task.spawn(function()
        task.wait(0.5)
        -- Restore AntiRagdollMode visuals after UI is built
        if refreshAntiRagdollMode then refreshAntiRagdollMode() end
        for featureId, state in pairs(savedData.states) do
            -- AutoGrab needs scanner to be ready first (2s init), load it separately
            if featureId == "AutoGrab" then continue end
            if state and FeatureCallbacks[featureId] then FeatureCallbacks[featureId](true) end
        end
        -- Load AutoGrab after scanner has had time to populate
        if savedData.states.AutoGrab then
            task.wait(2.5)
            if FeatureCallbacks.AutoGrab then FeatureCallbacks.AutoGrab(true) end
        end
    end)
end

task.spawn(function()
    local notif = Instance.new("Frame", ScreenGui)
    notif.Size = UDim2.new(0,270,0,44); notif.Position = UDim2.new(0.5,-135,1,10)
    notif.BackgroundColor3 = BG_PANEL; notif.BorderSizePixel = 0
    Instance.new("UICorner", notif).CornerRadius = UDim.new(0,10); addStroke(notif, PURPLE, 1.5)
    local notifText = Instance.new("TextLabel", notif)
    notifText.Size = UDim2.new(1,0,1,0); notifText.BackgroundTransparency = 1
    notifText.Font = FONT; notifText.TextSize = 15; notifText.TextColor3 = PURPLE_GLOW
    notifText.Text = "Chozn Duels v17.9 loaded"
    TweenService:Create(notif, TweenInfo.new(0.4,Enum.EasingStyle.Back,Enum.EasingDirection.Out), {Position=UDim2.new(0.5,-135,1,-54)}):Play()
    task.wait(2.5)
    TweenService:Create(notif, TweenInfo.new(0.3,Enum.EasingStyle.Quad,Enum.EasingDirection.In), {Position=UDim2.new(0.5,-135,1,10)}):Play()
    task.wait(0.4); notif:Destroy()
end)

print("Chozn Duels v17.9 loaded")
print("[DEBUG] Script execution completed successfully!")
print("[DEBUG] ScreenGui parent:", ScreenGui.Parent)
print("[DEBUG] If you don't see the GUI, check if ScreenGui siblings exist")



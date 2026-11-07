-- ============================================================
-- Part Breaker — Resonance 2.9 (Toys → Experimental + Plots)
-- FULLY FIXED & INTEGRATED SCRIPT
-- ============================================================

---- services ----
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

---- players ----
local LocalPlayer = Players.LocalPlayer
local Mouse       = LocalPlayer:GetMouse()
local Camera      = workspace.CurrentCamera
local Inventory   = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
if not Inventory then
    Inventory = workspace:WaitForChild(LocalPlayer.Name .. "SpawnedInToys", 15)
end

---- replicated storage ----
local GrabEvents   = ReplicatedStorage:WaitForChild("GrabEvents")
local SNO          = GrabEvents:WaitForChild("SetNetworkOwner")
local PlayerEvents = ReplicatedStorage:WaitForChild("PlayerEvents")
local SPE          = PlayerEvents:WaitForChild("StickyPartEvent")
local MenuToys     = ReplicatedStorage:WaitForChild("MenuToys")
local STE          = MenuToys:WaitForChild("SpawnToyRemoteFunction")
local DTE          = MenuToys:WaitForChild("DestroyToy")

---- map ----
local map                      = workspace:WaitForChild("Map")
local alwaysHereTweenedObjects = map:WaitForChild("AlwaysHereTweenedObjects")

---- UI ----
local requireModule = ...
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/deividcomsono/Obsidian/fb0b7b22604664ab94bea7c67e2a14ab1a47ec27/Library.lua"))(requireModule)

-- ============================================================
-- Утилиты
-- ============================================================
local function Char()
    local Character = LocalPlayer.Character
    if not Character then return end
    return Character, Character:FindFirstChild("HumanoidRootPart"), Character:FindFirstChild("Humanoid")
end

local SpawnMutex = false

local function SpawnToy(name, timeout)
    timeout = timeout or 1.5
    local _, HRP = Char()
    if not HRP then return end

    while SpawnMutex do task.wait() end
    SpawnMutex = true

    local Toy
    local conn
    conn = Inventory.ChildAdded:Connect(function(child)
        if child:IsA("Model") and child.Name == name then
            Toy = child
            if conn then conn:Disconnect() end
        end
    end)

    if LocalPlayer:FindFirstChild("CanSpawnToy") then
        local t0 = tick()
        while LocalPlayer.CanSpawnToy.Value == false and tick() - t0 < 2 do
            task.wait()
        end
    end

    task.spawn(function()
        STE:InvokeServer(name, CFrame.new(HRP.Position) + Vector3.new(5, 0, 20), Vector3.new())
    end)

    local Start = tick()
    repeat task.wait() until Toy or tick() - Start > timeout

    if conn then conn:Disconnect() end
    SpawnMutex = false
    return Toy
end

local function SpawnToyRetry(name, attempts, timeout)
    attempts = attempts or 3
    for _ = 1, attempts do
        local toy = SpawnToy(name, timeout)
        if toy then return toy end
        task.wait(0.15)
    end
end

local function GetTarget()
    if not Library.IsMobile and Mouse then return Mouse.Target end

    local size = Camera.ViewportSize
    local ray  = Camera:ViewportPointToRay(size.X / 2, size.Y / 2)

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude

    local Char = Char()
    if Char then
        params.FilterDescendantsInstances = { Char }
    end

    local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
    return result and result.Instance
end

local function SNOwner(Part)
    if not Part or not Part:IsA("BasePart") or not Part.Parent then return false end
    local _, HRP, Hum = Char()
    if not (HRP and Hum and Hum.Health > 0) then return false end
    SNO:FireServer(Part, Part.CFrame)
    return true
end

local DGL = GrabEvents:FindFirstChild("DestroyGrabLine")
local function RNO(Part)
    if DGL and Part then
        DGL:FireServer(Part)
    end
end

-- ============================================================
-- HIGHLIGHT & TABLES (в точном оригинальном стиле + исправленные)
-- ============================================================
local tbl8 = {
    HighlightBrokenParts = false,
}

local tbl7 = {
    BrokenParts    = setmetatable({}, { __mode = "k" }),
    BreakPartWelds = setmetatable({}, { __mode = "k" }),
}

local brokenPartHighlight = {
    FillColor           = Color3.fromRGB(0, 170, 255),
    OutlineColor        = Color3.new(1, 1, 1),
    FillTransparency    = 0.7,
    OutlineTransparency = 0.3,
}

local tbl12 = tbl12 or {}

local function fn31(adornee, arg)
    if not adornee or not adornee.Parent then return end

    local existing = adornee:FindFirstChild("BreakPartHighlight")

    if not tbl8.HighlightBrokenParts then
        if existing then existing:Destroy() end
        if arg.Highlight then
            arg.Highlight:Destroy()
            arg.Highlight = nil
        end
        return
    end

    if not existing then
        existing = Instance.new("Highlight")
        existing.Name    = "BreakPartHighlight"
        existing.Adornee = adornee
        existing.Parent  = adornee
    end

    arg.Highlight = existing
    existing.Enabled = true

    local h = brokenPartHighlight
    existing.FillColor           = h.FillColor
    existing.OutlineColor        = h.OutlineColor
    existing.FillTransparency    = h.FillTransparency
    existing.OutlineTransparency = h.OutlineTransparency
end

tbl12.TrackBrokenPart = function(part, weld)
    local data = tbl7.BrokenParts[part]
    if not data then
        data = { Welds = {} }
        tbl7.BrokenParts[part] = data
    end

    data.Welds[weld] = true
    tbl7.BreakPartWelds[weld] = true
    fn31(part, data)
end

tbl12.UntrackBrokenPart = function(part, weld)
    tbl7.BreakPartWelds[weld] = nil
    local data = tbl7.BrokenParts[part]
    
    if not data then 
        if part and part.Parent then
            for _, child in ipairs(part:GetChildren()) do
                if child.Name == "BreakPartHighlight" and child:IsA("Highlight") then
                    child:Destroy()
                end
            end
        end
        return 
    end

    data.Welds[weld] = nil

    local hasActiveWelds = false
    for _, active in pairs(data.Welds) do
        if active then
            hasActiveWelds = true
            break
        end
    end

    if hasActiveWelds then return end

    if data.Highlight then
        data.Highlight:Destroy()
        data.Highlight = nil
    end

    if part and part.Parent then
        for _, child in ipairs(part:GetChildren()) do
            if child.Name == "BreakPartHighlight" and child:IsA("Highlight") then
                child:Destroy()
            end
        end
    end

    tbl7.BrokenParts[part] = nil
end

tbl12.SetBrokenPartHighlights = function(state)
    tbl8.HighlightBrokenParts = state
    for part, data in tbl7.BrokenParts do
        if part and part.Parent then
            fn31(part, data)
        else
            tbl7.BrokenParts[part] = nil
        end
    end
end

tbl12.GetTarget = GetTarget
tbl12.SpawnToy  = SpawnToy
tbl12.DestroyToy = function(toy)
    if toy then DTE:FireServer(toy) end
end
tbl12.SNO = SNOwner

local RuntimeConnections = {}
tbl12.SetRuntimeConnection = function(name, signal, active, callback)
    if RuntimeConnections[name] then
        RuntimeConnections[name]:Disconnect()
        RuntimeConnections[name] = nil
    end
    if active and signal then
        RuntimeConnections[name] = signal:Connect(callback)
    end
end

-- ============================================================
-- BreakPartsRegistry
-- ============================================================
local BreakPartsRegistry = {
    InnerUFO          = function() local o = alwaysHereTweenedObjects.InnerUFO.Object;      return o and o.ObjectModel end,
    OuterUFO          = function() local o = alwaysHereTweenedObjects.OuterUFO.Object;      return o and o.ObjectModel end,
    CaveCart          = function() local o = alwaysHereTweenedObjects.CaveCart.Object;      return o and o.ObjectModel end,
    Train             = function() local o = alwaysHereTweenedObjects.Train.Object;         return o and o.ObjectModel end,
    ["Flying Rock 1"] = function() local o = alwaysHereTweenedObjects.SmlDebris.Object;     return o and o.ObjectModel end,
    ["Flying Rock 2"] = function() local o = alwaysHereTweenedObjects.SmlDebris2.Object;    return o and o.ObjectModel end,
    ["Flying Rock 3"] = function() local o = alwaysHereTweenedObjects.LrgDebris.Object;     return o and o.ObjectModel end,
    ["Flying Rock 4"] = function() local o = alwaysHereTweenedObjects.LrgDebris2.Object;    return o and o.ObjectModel end,
}

-- ============================================================
-- BlackHole
-- ============================================================
local function BlackHole(part, posCFrame)
    local _, HRP, Hum = Char()
    if not (HRP and Hum and Hum.Health > 0 and part) then return end

    local collected = {}

    for i = 1, 10 do
        local toy = SpawnToyRetry("NinjaShuriken", 3, 1.0)
        local sticky = toy and toy:WaitForChild("StickyPart", 0.25)
        local sound  = toy and toy:WaitForChild("SoundPart", 0.25)

        if sticky and sound and SNOwner(sound) then
            sound.CFrame = CFrame.new(0, 1e10, 0)
            table.insert(collected, toy)
        else
            if toy then DTE:FireServer(toy) end
        end
    end

    for _, toy in pairs(collected) do
        if toy.Parent and toy:FindFirstChild("StickyPart") and toy:FindFirstChild("SoundPart") then
            SPE:FireServer(toy.StickyPart, part, posCFrame or CFrame.new(0, 0, 0))
        end
    end
end

-- ============================================================
-- Destroy Train
-- ============================================================
local function DestroyTrain()
    local objectModel = alwaysHereTweenedObjects.Train.Object:FindFirstChild("ObjectModel")
    if not objectModel then return end
    local seat = objectModel:FindFirstChild("Seat")
    if not seat then return end

    local part = objectModel:FindFirstChildWhichIsA("BasePart", true)
    if part then
        BlackHole(part.AssemblyRootPart)
    end

    if objectModel.Parent and objectModel.Parent:FindFirstChild("FollowThisPart") then
        local ftp = objectModel.Parent.FollowThisPart
        if ftp:FindFirstChild("AlignPosition")    then ftp.AlignPosition.Enabled    = false end
        if ftp:FindFirstChild("AlignOrientation") then ftp.AlignOrientation.Enabled = false end
    end
end

-- ============================================================
-- Plots
-- ============================================================
local BrokenPlots = {}

local function WhichPlot(player)
    local plots = workspace:FindFirstChild("Plots")
    if not plots then return end
    for _, child in pairs(plots:GetChildren()) do
        local plotArea = child:FindFirstChild("PlotArea")
        if not plotArea then continue end
        local parts = workspace:GetPartsInPart(plotArea)
        for _, v in pairs(parts) do
            if Players:GetPlayerFromCharacter(v.Parent) == player then
                local inOwned = player:FindFirstChild("InOwnedPlot")
                return child, inOwned and inOwned.Value
            end
        end
    end
end

local function BreakPlot(arg)
    local inPlot2 = nil

    if typeof(arg) == "Instance" and arg:IsA("Player") then
        inPlot2 = arg:FindFirstChild("InPlot")
        if not inPlot2 then return end
        arg = WhichPlot(arg)
        if not arg then return end
    end

    if not (typeof(arg) == "Instance" and arg:IsA("Model")) then return end
    if BrokenPlots[arg.Name] then return true end

    local plotArea = arg:FindFirstChild("PlotArea")
    if not plotArea then return end

    local Shuriken = SpawnToy("NinjaShuriken")
    if not Shuriken then return end

    local stickyPart = Shuriken:WaitForChild("StickyPart", 0.4)
    local stickyWeld = stickyPart and stickyPart:WaitForChild("StickyWeld", 0.4)

    local cframe = CFrame.new(1099511627776, 1099511627776, 1099511627776)
    if arg.Name == "Plot5" then
        cframe = CFrame.new(2147483648, 2147483648, 2147483648)
    end

    if not stickyWeld or not SNOwner(stickyPart) then
        return
    end

    SPE:FireServer(stickyPart, plotArea, cframe)
    local t0 = tick()

    while true do
        task.wait()
        if not (
            stickyWeld.Part1 == plotArea and (not inPlot2 or not inPlot2.Value)
            or not stickyWeld.Parent
            or tick() - t0 > 0.8
        ) then
            continue
        end
        break
    end

    if not stickyWeld.Parent or stickyWeld.Part1 ~= plotArea or (inPlot2 and inPlot2.Value == true) then
        if Shuriken then DTE:FireServer(Shuriken) end
        return false
    end

    BrokenPlots[arg.Name] = Shuriken
    Shuriken.Destroying:Once(function()
        BrokenPlots[arg.Name] = nil
    end)

    return Shuriken
end

local function FixPlot(plotName)
    local shuriken = BrokenPlots[plotName]
    if shuriken then
        DTE:FireServer(shuriken)
    end
end

-- ============================================================
-- DestroyPlot
-- ============================================================
local function DestroyPlot(plotName)
    local plotItems = workspace:FindFirstChild("PlotItems")
    if not plotItems then return end
    local folder = plotItems:FindFirstChild(plotName)
    if not folder or not next(folder:GetChildren()) then return end

    local YouDecoy = SpawnToy("YouDecoy")
    if not YouDecoy then return end
    YouDecoy.Name = "HouseBreakerRSC"

    local HRP = YouDecoy:WaitForChild("HumanoidRootPart", 0.4)
    if not HRP or not SNOwner(HRP) then
        DTE:FireServer(YouDecoy)
        return false
    end

    RNO(HRP)

    local BV = Instance.new("BodyVelocity")
    BV.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    BV.Velocity = Vector3.zero
    BV.Parent   = HRP

    local BAV = Instance.new("BodyAngularVelocity")
    BAV.MaxTorque       = Vector3.new(math.huge, math.huge, math.huge)
    BAV.AngularVelocity = Vector3.new(500000, 500000, 500000)
    BAV.Parent          = HRP

    local Offsets = {
        Head          = CFrame.new(0, 1.5, 0),
        ["Left Arm"]  = CFrame.new(-1.5, 0, 0),
        ["Right Arm"] = CFrame.new(1.5, 0, 0),
        ["Left Leg"]  = CFrame.new(-0.5, -2, 0),
        ["Right Leg"] = CFrame.new(0.5, -2, 0),
        Torso         = CFrame.new(),
    }

    local function RepositionLimbs(char)
        local hrp   = char:FindFirstChild("HumanoidRootPart")
        local torso = char:FindFirstChild("Torso")
        if not hrp or not torso then return end
        local neck = torso:FindFirstChild("Neck")
        if neck and neck.Enabled then return end
        local look = hrp.CFrame.LookVector
        local v = Vector3.new(look.X, 0, look.Z)
        if v.Magnitude < 0.001 then return end
        local base = CFrame.lookAt(hrp.Position, hrp.Position + v.Unit)
        for name, off in pairs(Offsets) do
            local p = char:FindFirstChild(name)
            if p and p:IsA("BasePart") then
                p.CFrame = base * off
                p.AssemblyLinearVelocity  = Vector3.zero
                p.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end

    for _, child in ipairs(folder:GetChildren()) do
        if not YouDecoy.Parent then break end
        if child:IsA("Model") then
            local primary = child.PrimaryPart or child:FindFirstChildWhichIsA("BasePart")
            if primary then
                local t0 = tick()
                repeat
                    HRP.CFrame = primary.CFrame
                    RepositionLimbs(YouDecoy)
                    RunService.Heartbeat:Wait()
                until tick() - t0 > 0.25
            end
        end
    end

    BV:Destroy()
    BAV:Destroy()

    if HRP.Parent then RNO(HRP) end
    DTE:FireServer(YouDecoy)
end

-- ============================================================
-- UI
-- ============================================================
local win = Library:CreateWindow({
    Title = "Part Breaker",
    ToggleKeybind = Enum.KeyCode.RightShift,
    Center = true,
    AutoShow = true,
})

-- ============================================================
-- Tab 1
-- ============================================================
local Tab1 = win:AddTab("Break parts")
local Box1 = Tab1:AddLeftGroupbox("Experimental")

Box1:AddDropdown("BreakMethod", {
    Values = { "Non-collideable part", "Kickable part" },
    Default = 1,
    Multi = false,
    Searchable = true,
    Text = "Break Method",
    Callback = function(arg)
        if arg == "Non-collideable part" then
            n36 = 1
        else
            n36 = 2
        end
    end,
})

Box1:AddToggle("BreakPartAffectsYou", {
    Text = "Affects you",
    Default = false,
    Callback = function(v)
        enabled = v
        for part, data in tbl7.BrokenParts do
            for weld in data.Welds do
                if weld.Parent then
                    weld.Enabled = v
                end
            end
        end
    end,
})

local HighlightBrokenParts = Box1:AddToggle("HighlightBrokenParts", {
    Text = "Highlight Broken Parts",
    Default = false,
    Callback = tbl12.SetBrokenPartHighlights,
})

HighlightBrokenParts:AddColorPicker("BrokenPartFill", {
    Default = brokenPartHighlight.FillColor,
    Transparency = brokenPartHighlight.FillTransparency,
    Title = "Fill Color",
    Callback = function(fillColor)
        local options = Library.Options
        local brokenPartFill = options.BrokenPartFill
        brokenPartHighlight.FillColor = fillColor
        brokenPartHighlight.FillTransparency = brokenPartFill and brokenPartFill.Transparency or brokenPartHighlight.FillTransparency
        tbl12.SetBrokenPartHighlights(tbl8.HighlightBrokenParts)
    end,
})

HighlightBrokenParts:AddColorPicker("BrokenPartOutline", {
    Default = brokenPartHighlight.OutlineColor,
    Transparency = brokenPartHighlight.OutlineTransparency,
    Title = "Outline Color",
    Callback = function(outlineColor)
        local options = Library.Options
        local brokenPartOutline = options.BrokenPartOutline
        brokenPartHighlight.OutlineColor = outlineColor
        brokenPartHighlight.OutlineTransparency = brokenPartOutline and brokenPartOutline.Transparency or brokenPartHighlight.OutlineTransparency
        tbl12.SetBrokenPartHighlights(tbl8.HighlightBrokenParts)
    end,
})

local n36 = 1
local enabled = false
local n37 = 0
local obj = {}

local function fn21(arg)
    local v20 = arg or tbl12.GetTarget()
    if not v20 or not v20:IsA("BasePart") then
        return
    end
    local cframe

    if n36 == 1 then
        cframe = CFrame.new(1e15, 1e15, 1e15)
    else
        cframe = CFrame.new(0, -2.3e9, 0)
    end

    local NinjaShuriken = tbl12.SpawnToy("NinjaShuriken")
    local stickyPart = NinjaShuriken and NinjaShuriken:WaitForChild("StickyPart", 0.5)
    local stickyWeld = stickyPart and stickyPart:WaitForChild("StickyWeld", 0.5)
    if not stickyWeld then
        return tbl12.DestroyToy(NinjaShuriken)
    end

    if not tbl12.SNO(stickyPart) then
        return tbl12.DestroyToy(NinjaShuriken)
    end
    tbl12.TrackBrokenPart(v20, stickyWeld)
    n37 += 1
    local str5 = "BreakPartAffectsYou" + tostring(n37)

    tbl12.SetRuntimeConnection(str5, stickyWeld:GetPropertyChangedSignal("Enabled"), true, function()
        if stickyWeld.Enabled ~= enabled then
            stickyWeld.Enabled = enabled
        end
    end)

    tbl12.SetRuntimeConnection(str5 .. "Cleanup", stickyWeld.Destroying, true, function()
        obj[stickyWeld] = nil
        tbl12.UntrackBrokenPart(v20, stickyWeld)
        tbl12.SetRuntimeConnection(str5, nil, false)
        tbl12.SetRuntimeConnection(str5 .. "Cleanup", nil, false)
    end)

    local v21 = enabled
    obj[stickyWeld] = true
    stickyWeld.Enabled = v21
    SPE:FireServer(stickyPart, v20, cframe)
end

Box1:AddLabel("Decollide Part"):AddKeyPicker("DecollidePart", {
    Text = "Decollide Part",
    Mode = "Press",
    NoUI = true,
    Callback = function()
        fn21()
    end,
})

local draggableButton
Box1:AddButton({
    Text = "Create Button",
    Func = function()
        draggableButton = Library:AddDraggableButton("Break Part", function()
            fn21()
        end)
    end,
}):AddButton({
    Text = "Remove Button",
    Func = function()
        if draggableButton and draggableButton.Button then
            draggableButton:Destroy()
        end
    end,
})

Box1:AddButton({
    Text = "Break Spawn",
    Func = function()
        local spawnPart
        for _, child in map.BaseGround:GetChildren() do
            if child:IsA("BasePart") then
                if (child.Position - Vector3.new(107.5, -101.35, 43.375)).Magnitude <= 0.1 then
                    spawnPart = child
                    break
                else
                    spawnPart = nil
                end
            else
                spawnPart = nil
            end
        end
        if spawnPart then
            fn21(spawnPart)
        end
    end,
})

Box1:AddLabel("Fix part: delete the shuriken that was spawned from your inventory!", true)
Box1:AddDivider("Flying Parts")

Box1:AddDropdown("WhichToBreak", {
    Values = {
        "InnerUFO",
        "OuterUFO",
        "CaveCart",
        "Train",
        "Flying Rock 1",
        "Flying Rock 2",
        "Flying Rock 3",
        "Flying Rock 4",
    },
    Default = nil,
    Multi = false,
    AllowNull = true,
    Searchable = true,
    Text = "Which to Break",
})

Box1:AddButton({
    Text = "Break",
    Func = function()
        local value = Library.Options.WhichToBreak.Value
        local resolver = BreakPartsRegistry[value]

        if resolver then
            local objectModel = resolver()
            if objectModel then
                for _, child in pairs(objectModel:GetChildren()) do
                    if child:IsA("BasePart") then
                        BlackHole(child.AssemblyRootPart)
                        break
                    end
                end

                if objectModel.Parent and objectModel.Parent:FindFirstChild("FollowThisPart") then
                    local ftp = objectModel.Parent.FollowThisPart
                    if ftp:FindFirstChild("AlignPosition")    then ftp.AlignPosition.Enabled    = false end
                    if ftp:FindFirstChild("AlignOrientation") then ftp.AlignOrientation.Enabled = false end
                end
            else
                warn("Part not found for:", value)
            end
        else
            warn("Invalid selection:", value)
        end
    end,
})

Box1:AddDivider("Misc")

Box1:AddButton({
    Text = "Destroy Train",
    Func = function()
        DestroyTrain()
    end,
})

Box1:AddButton({
    Text = "Make Tsunami",
    Func = function()
        local ocean = workspace.Map.AlwaysHereTweenedObjects.Ocean.Object.ObjectModel
        BlackHole(ocean:GetChildren()[22], CFrame.new(4294967296, 2147483648, 2147483648))
    end,
})

-- ============================================================
-- Tab 2: Plots
-- ============================================================
local Tab2 = win:AddTab("Plots")
local Box2 = Tab2:AddLeftGroupbox("Plots")

local SelectedPlot = nil

Box2:AddDropdown("SelectedPlotDropdown", {
    Values = { "Green House", "Yellow House", "Purple House", "Blue House", "Chinese House" },
    Text = "Select Plot",
    Default = nil,
    AllowNull = true,
    Callback = function(arg)
        SelectedPlot = ({
            ["Green House"]   = "Plot1",
            ["Yellow House"]  = "Plot2",
            ["Purple House"]  = "Plot3",
            ["Blue House"]    = "Plot4",
            ["Chinese House"] = "Plot5",
        })[arg]
    end,
})

Box2:AddButton({
    Text = "Break Plot Area",
    Tooltip = "Breaks the plot's area, making the game think that the players inside the plot are outside",
    Func = function()
        local plot = SelectedPlot and workspace.Plots:FindFirstChild(SelectedPlot)
        if plot then
            BreakPlot(plot)
        end
    end,
})

Box2:AddButton({
    Text = "Fix Plot Area",
    Tooltip = "Fixes the plot area that was broken by using the button above",
    Func = function()
        if SelectedPlot then
            FixPlot(SelectedPlot)
        end
    end,
})

Box2:AddButton({
    Text = "Fling all toys in plot",
    Tooltip = "Flings all toys in the selected plot if possible",
    Func = function()
        if SelectedPlot then
            DestroyPlot(SelectedPlot)
        end
    end,
})
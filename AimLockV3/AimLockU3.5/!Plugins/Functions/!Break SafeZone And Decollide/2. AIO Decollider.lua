-- ============================================================
-- Part Breaker — Resonance 2.9 (Toys → Experimental + Plots)
-- ============================================================

---- services ----
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local Debris            = game:GetService("Debris")
local Workspace         = workspace

---- players ----
local LocalPlayer = Players.LocalPlayer
local Mouse       = LocalPlayer:GetMouse()
local Camera      = Workspace.CurrentCamera
local Inventory   = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
if not Inventory then
    Inventory = Workspace:WaitForChild(LocalPlayer.Name .. "SpawnedInToys", 15)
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
local map                       = Workspace:WaitForChild("Map")
local alwaysHereTweenedObjects  = map:WaitForChild("AlwaysHereTweenedObjects")

---- UI ----
local repo    = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()

-- ============================================================
-- Утилиты (как в оригинале / в твоём файле)
-- ============================================================
local function Char()
    local Character = LocalPlayer.Character
    if not Character then return end
    return Character, Character:FindFirstChild("HumanoidRootPart"), Character:FindFirstChild("Humanoid")
end

local function SpawnToy(name)
    local _, HRP = Char()
    if not HRP then return end

    local Toy
    local conn
    conn = Inventory.ChildAdded:Connect(function(child)
        if child:IsA("Model") and child.Name == name then
            Toy = child
            conn:Disconnect()
        end
    end)

    task.spawn(function()
        STE:InvokeServer(name, CFrame.new(HRP.Position) + Vector3.new(5, 0, 20), Vector3.new())
    end)

    local Start = tick()
    repeat task.wait() until Toy or tick() - Start > 1

    if conn then conn:Disconnect() end
    return Toy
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

    local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
    return result and result.Instance
end

-- ============================================================
-- SNO (Silent Network Owner) — как в оригинале tbl12.SNO, упрощённо
-- ============================================================
local function SNOwner(Part)
    if not Part or not Part:IsA("BasePart") or not Part.Parent then return false end
    local _, HRP, Hum = Char()
    if not (HRP and Hum and Hum.Health > 0) then return false end
    SNO:FireServer(Part, Part.CFrame)
    return true
end

-- ============================================================
-- Break part (оригинальный fn21)
-- ============================================================
local BreakMethod = 1  -- 1 = Non-collideable, 2 = Kickable
local BrokenWeldEnabled = false  -- "Affects you"

-- Реестры для TrackBrokenPart (как в оригинале)
local BrokenParts      = setmetatable({}, { __mode = "k" })
local BreakPartWelds   = setmetatable({}, { __mode = "k" })
local BrokenPartHighlight = {
    FillColor           = Color3.fromRGB(0, 170, 255),
    OutlineColor        = Color3.new(1, 1, 1),
    FillTransparency    = 0.7,
    OutlineTransparency = 0.3,
}
local HighlightBrokenPartsEnabled = false

local function UntrackBrokenPart(part, weld)
    BreakPartWelds[weld] = nil
    local data = BrokenParts[part]
    if not data then return end

    data.Welds[weld] = nil
    if next(data.Welds) then return end

    if data.Highlight then
        data.Highlight:Destroy()
    end
    BrokenParts[part] = nil
end

local function MakeBrokenPartHighlight(adornee, data)
    if not HighlightBrokenPartsEnabled or not adornee.Parent then
        if data.Highlight then
            data.Highlight:Destroy()
            data.Highlight = nil
        end
        return
    end

    if not (data.Highlight and data.Highlight.Parent) then
        data.Highlight = Instance.new("Highlight")
        data.Highlight.Name    = "BreakPartHighlight"
        data.Highlight.Adornee = adornee
        data.Highlight.Enabled = true
        data.Highlight.Parent  = adornee
    end

    data.Highlight.FillColor           = BrokenPartHighlight.FillColor
    data.Highlight.OutlineColor        = BrokenPartHighlight.OutlineColor
    data.Highlight.FillTransparency    = BrokenPartHighlight.FillTransparency
    data.Highlight.OutlineTransparency = BrokenPartHighlight.OutlineTransparency
end

local function TrackBrokenPart(part, weld)
    local data = BrokenParts[part]
    if not data then
        data = { Welds = {} }
        BrokenParts[part] = data
    end

    data.Welds[weld] = true
    BreakPartWelds[weld] = true
    MakeBrokenPartHighlight(part, data)
end

local function SetBrokenPartHighlights(state)
    HighlightBrokenPartsEnabled = state
    for part, data in BrokenParts do
        MakeBrokenPartHighlight(part, data)
    end
end

-- ============================================================
-- fn21 — Break part (оригинальный)
-- ============================================================
local breakPartConnCounter = 0

local function BreakPart(part)
    local target = part or GetTarget()
    if not target or not target:IsA("BasePart") then return end

    local cframe
    if BreakMethod == 1 then
        cframe = CFrame.new(1e15, 1e15, 1e15)        -- Non-collideable part
    else
        cframe = CFrame.new(0, -2.3e9, 0)            -- Kickable part
    end

    local Shuriken = SpawnToy("NinjaShuriken")
    local StickyPart = Shuriken and Shuriken:WaitForChild("StickyPart", 0.5)
    local StickyWeld = StickyPart and StickyPart:WaitForChild("StickyWeld", 0.5)

    if not StickyWeld then
        if Shuriken then DTE:FireServer(Shuriken) end
        return
    end

    if not SNOwner(StickyPart) then
        if Shuriken then DTE:FireServer(Shuriken) end
        return
    end

    TrackBrokenPart(target, StickyWeld)

    breakPartConnCounter += 1
    local id = breakPartConnCounter
    local key = "BreakPartAffectsYou" .. id

    local conn1 = StickyWeld:GetPropertyChangedSignal("Enabled"):Connect(function()
        if StickyWeld.Enabled ~= BrokenWeldEnabled then
            StickyWeld.Enabled = BrokenWeldEnabled
        end
    end)

    local conn2 = StickyWeld.Destroying:Connect(function()
        conn1:Disconnect()
        conn2:Disconnect()
        UntrackBrokenPart(target, StickyWeld)
    end)

    StickyWeld.Enabled = BrokenWeldEnabled
    SPE:FireServer(StickyPart, target, cframe)
end

-- ============================================================
-- tbl7.BreakParts (реестр имён → ObjectModel)
-- ============================================================
local BreakPartsRegistry = {
    InnerUFO       = function() local o = alwaysHereTweenedObjects.InnerUFO.Object;       return o and o.ObjectModel end,
    OuterUFO       = function() local o = alwaysHereTweenedObjects.OuterUFO.Object;       return o and o.ObjectModel end,
    CaveCart       = function() local o = alwaysHereTweenedObjects.CaveCart.Object;       return o and o.ObjectModel end,
    Train          = function() local o = alwaysHereTweenedObjects.Train.Object;          return o and o.ObjectModel end,
    ["Flying Rock 1"] = function() local o = alwaysHereTweenedObjects.SmlDebris.Object;   return o and o.ObjectModel end,
    ["Flying Rock 2"] = function() local o = alwaysHereTweenedObjects.SmlDebris2.Object;  return o and o.ObjectModel end,
    ["Flying Rock 3"] = function() local o = alwaysHereTweenedObjects.LrgDebris.Object;   return o and o.ObjectModel end,
    ["Flying Rock 4"] = function() local o = alwaysHereTweenedObjects.LrgDebris2.Object;  return o and o.ObjectModel end,
}

-- ============================================================
-- tbl12.BlackHole (используется в Break для InnerUFO...Flying Rock 4)
-- ============================================================
local function BlackHole(part, posCFrame)
    local Character, HRP, Hum = Char()
    if not (HRP and Hum and Hum.Health > 0 and part) then return end

    local shurikens = {}

    for i = 1, 12 do
        local toy = SpawnToy("NinjaShuriken")
        local sticky = toy and toy:WaitForChild("StickyPart", 0.25)
        local sound  = toy and toy:WaitForChild("SoundPart", 0.25)

        if sticky and sound and SNOwner(sound) then
            sound.CFrame = CFrame.new(0, 1e10, 0)
            table.insert(shurikens, toy)
        end
    end

    for _, toy in pairs(shurikens) do
        if toy.Parent and toy:FindFirstChild("StickyPart") and toy:FindFirstChild("SoundPart") then
            SPE:FireServer(toy.StickyPart, part, posCFrame or CFrame.new(0, 0, 0))
        end
    end
end

-- ============================================================
-- Destroy Train (оригинальный tbl12.DestroyTrain — упрощён)
-- Полная оригинальная логика требует много внутренних функций (Ragdoll, Grab, SNO, TELEPORT, и т.д.);
-- здесь используется версия через BlackHole из кнопки "Break" (Train) и через BlackHole части поезда.
-- ============================================================
local function DestroyTrain()
    local objectModel = alwaysHereTweenedObjects.Train.Object:FindFirstChild("ObjectModel")
    if not objectModel then return end
    local seat = objectModel:FindFirstChild("Seat")
    if not seat then return end

    -- Используем ту же схему, что "Break" в оригинале: BlackHole по части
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
-- Plots: BreakPlot / FixPlot / DestroyPlot
-- ============================================================
local BrokenPlots = {}   -- [name] = shuriken

local function WhichPlot(player)
    local plots = Workspace:FindFirstChild("Plots")
    if not plots then return end
    for _, child in pairs(plots:GetChildren()) do
        local plotArea = child:FindFirstChild("PlotArea")
        if not plotArea then continue end
        local parts = Workspace:GetPartsInPart(plotArea)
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

    if BrokenPlots[arg.Name] then
        return true
    end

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
-- Destroy Plot (Fling all toys in plot)
-- ============================================================
local function DestroyPlot(plotName)
    local plotItems = Workspace:FindFirstChild("PlotItems")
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

    -- RNO (release network owner) — в оригинале tbl12.RNO = DestroyGrabLine:FireServer
    local function RNO(part)
        local DGL = GrabEvents:FindFirstChild("DestroyGrabLine")
        if DGL and part then
            DGL:FireServer(part)
        end
    end
    RNO(HRP)

    local BV = Instance.new("BodyVelocity")
    BV.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    BV.Velocity = Vector3.zero
    BV.Parent   = HRP

    local BAV = Instance.new("BodyAngularVelocity")
    BAV.MaxTorque      = Vector3.new(math.huge, math.huge, math.huge)
    BAV.AngularVelocity = Vector3.new(500000, 500000, 500000)
    BAV.Parent         = HRP

    local function RepositionLimbs(char)
        if not char then return end
        local hrp   = char:FindFirstChild("HumanoidRootPart")
        local torso = char:FindFirstChild("Torso")
        if not hrp or not torso then return end
        local neck = torso:FindFirstChild("Neck")
        if neck and neck.Enabled then return end
        local look = hrp.CFrame.LookVector
        local v = Vector3.new(look.X, 0, look.Z)
        if v.Magnitude < 0.001 then return end
        local base = CFrame.lookAt(hrp.Position, hrp.Position + v.Unit)
        local Offsets = {
            Head       = CFrame.new(0, 1.5, 0),
            ["Left Arm"]  = CFrame.new(-1.5, 0, 0),
            ["Right Arm"] = CFrame.new(1.5, 0, 0),
            ["Left Leg"]  = CFrame.new(-0.5, -2, 0),
            ["Right Leg"] = CFrame.new(0.5, -2, 0),
            Torso      = CFrame.new(),
        }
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
        if not (not child:IsA("Model") or not YouDecoy.Parent) then
            local primary = child.PrimaryPart or child:FindFirstChildWhichIsA("BasePart")
            if primary then
                local t0 = tick()
                repeat
                    HRP.CFrame = primary.CFrame
                    task.spawn(RepositionLimbs, YouDecoy)
                    RunService.Heartbeat:Wait()
                until tick() - t0 > 0.25
            end
        end
    end

    BV:Destroy()
    BAV:Destroy()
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
-- Вкладка 1: Toys → Experimental
-- ============================================================
local Tab1 = win:AddTab("Break parts")
local Box1 = Tab1:AddLeftGroupbox("Experimental")

-- --- Метод ---
Box1:AddDropdown("BreakMethod", {
    Values = { "Non-collideable part", "Kickable part" },
    Default = 1,
    Multi = false,
    Searchable = true,
    Text = "Break Method",
    Callback = function(arg)
        if arg == "Non-collideable part" then
            BreakMethod = 1
        else
            BreakMethod = 2
        end
    end,
})

Box1:AddToggle("BreakPartAffectsYou", {
    Text = "Affects you",
    Default = false,
    Callback = function(v)
        BrokenWeldEnabled = v
    end,
})

local HighlightToggle = Box1:AddToggle("HighlightBrokenParts", {
    Text = "Highlight Broken Parts",
    Default = false,
    Callback = function(v)
        SetBrokenPartHighlights(v)
    end,
})

HighlightToggle:AddColorPicker("BrokenPartFill", {
    Default = BrokenPartHighlight.FillColor,
    Transparency = BrokenPartHighlight.FillTransparency,
    Title = "Fill Color",
    Callback = function(color)
        local opt = Library.Options.BrokenPartFill
        BrokenPartHighlight.FillColor = color
        BrokenPartHighlight.FillTransparency = opt and opt.Transparency or BrokenPartHighlight.FillTransparency
        SetBrokenPartHighlights(HighlightBrokenPartsEnabled)
    end,
})

HighlightToggle:AddColorPicker("BrokenPartOutline", {
    Default = BrokenPartHighlight.OutlineColor,
    Transparency = BrokenPartHighlight.OutlineTransparency,
    Title = "Outline Color",
    Callback = function(color)
        local opt = Library.Options.BrokenPartOutline
        BrokenPartHighlight.OutlineColor = color
        BrokenPartHighlight.OutlineTransparency = opt and opt.Transparency or BrokenPartHighlight.OutlineTransparency
        SetBrokenPartHighlights(HighlightBrokenPartsEnabled)
    end,
})

-- --- Decollide Part hotkey ---
Box1:AddLabel("Decollide Part"):AddKeyPicker("DecollidePart", {
    Text = "Decollide Part",
    Mode = "Press",
    NoUI = true,
    Callback = function()
        BreakPart(nil)
    end,
})

-- --- Draggable Button ---
local draggableButton
Box1:AddButton({
    Text = "Create Button",
    Func = function()
        draggableButton = Library:AddDraggableButton("Break Part", function()
            BreakPart(nil)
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

-- --- Break Spawn ---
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
            BreakPart(spawnPart)
        end
    end,
})

Box1:AddLabel("Fix part: delete the shuriken that was spawned from your inventory!", true)
Box1:AddDivider("Flying Parts")

-- --- Which to Break ---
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
-- Вкладка 2: Plots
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
            ["Green House"]  = "Plot1",
            ["Yellow House"] = "Plot2",
            ["Purple House"] = "Plot3",
            ["Blue House"]   = "Plot4",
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
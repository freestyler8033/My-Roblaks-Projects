-- ============================================================
-- * Mini Resonance *: Trigger Bot + Grabbed Object Info
-- ============================================================



local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

if game.PlaceId ~= 6961824067 then
    return warn("[* MiniResonance *] This script only supports Fling Things and People")
end

-- ============================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================

local function GetChar(player)
    player = player or LocalPlayer
    local char = player.Character
    if not char then return nil end
    local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("realHrp")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if root and hum then return char, root, hum end
    return nil
end

local function FormatPlayer(player, newline)
    if type(player) ~= "string" and not player then return "???" end
    local p = if type(player) == "string" then Players:FindFirstChild(player) else player
    if not p then return "???" end
    if p == LocalPlayer then return "You" end
    return string.format("%s (@%s)", p.DisplayName, p.Name)
end

local Protected = {}
local function IsProtected(player)
    return player == LocalPlayer or Protected[player] == true
end

-- updated!
local State = {
    TriggerbotEnabled = false,
    TriggerBotDebounce = false,
    TriggerDist = 33,
    TriggerDelay = 0.01,
    TriggerCooldown = 0.05,
    TriggerVersion = 0,
    TriggerTricks = false,
    TriggerTrick = "360 Spin",
    TriggerTrickSpeed = 1,
    TriggerSpinning = false,

    -- Состояние захвата / кулдауна
    GrabActive = false,       -- true, пока GrabParts существует
    GrabEverSeen = false,     -- видели ли мы GrabParts после последнего клика
    ReleasedAt = 0,           -- tick() момента, когда GrabParts исчез
    CooldownUntil = 0,        -- tick(), до которого кликать нельзя
}

-- ============================================================
-- Trigger Bot: получение цели по перекрестию
-- ============================================================

local RaycastParams = RaycastParams.new()
RaycastParams.FilterType = Enum.RaycastFilterType.Exclude

-- Возвращает игрока, в hitbox которого смотрит перекрестие камеры,
-- либо nil. Никаких FOV-кругов и TargetPart — только луч по LookVector.
local function GetAimTarget()
    local char, root = GetChar()
    if not root then return nil end

    RaycastParams.FilterDescendantsInstances = { char, workspace.Terrain }
    local hit = workspace:Raycast(
        Camera.CFrame.Position,
        Camera.CFrame.LookVector * 1000,
        RaycastParams
    )
    if not hit or not hit.Instance then return nil end

    -- Ищем модель игрока, которой принадлежит hitbox
    local model = hit.Instance:FindFirstAncestorOfClass("Model")
    if not model then return nil end

    local plr = Players:GetPlayerFromCharacter(model)
    if not plr or plr == LocalPlayer or IsProtected(plr) then return nil end

    local c, r, h = GetChar(plr)
    if not (c and r and h and h.Health > 0) then return nil end

    -- Не трогаем игроков «в домике»
    local inPlot = plr:FindFirstChild("InPlot")
    if inPlot and inPlot.Value then return nil end

    -- Проверка дистанции
    local offset = root.Position - r.Position
    if offset:Dot(offset) > State.TriggerDist * State.TriggerDist then return nil end

    return plr
end

local function GetTriggerTarget()
    if not State.TriggerbotEnabled or UserInputService:GetFocusedTextBox() then return nil end
    if workspace:FindFirstChild("GrabParts") then return nil end

    local _, root, hum = GetChar()
    if not (root and hum and hum.Health > 0) then return nil end

    return GetAimTarget()
end

local function DoClick()
    pcall(function()
        ContextActionService:CallFunction("Grab", Enum.UserInputState.Begin, nil)
        ContextActionService:CallFunction("Grab", Enum.UserInputState.End, nil)
    end)
end

local function PlayTriggerTrick(version, targetPlayer)
    local _, root, hum = GetChar()
    local _, targetRoot, targetHum = GetChar(targetPlayer)
    if not (root and hum and targetHum and targetRoot and targetHum.Health > 0) then return false end

    local camCFrame = Camera.CFrame
    local camType = Camera.CameraType
    local elapsed = 0
    local startPos = root.Position
    local startRot = root.CFrame.Rotation
    local autoRotate = hum.AutoRotate
    local turns = State.TriggerTrick == "720 Spin" and 2 or 1
    local duration = 0.175 * turns / math.clamp(State.TriggerTrickSpeed, 0.75, 2)

    local ok, result = pcall(function()
        State.TriggerSpinning = true
        Camera.CameraType = Enum.CameraType.Scriptable
        hum.AutoRotate = false
        repeat
            elapsed += RunService.RenderStepped:Wait()
            if State.TriggerVersion ~= version or not State.TriggerbotEnabled
                or not State.TriggerTricks or hum.Health <= 0
                or (targetRoot.Position - root.Position).Magnitude > State.TriggerDist then
                return false
            end
            local alpha = math.min(elapsed / duration, 1)
            local camPos = camCFrame.Position + root.Position - startPos
            local lookRot = camCFrame.Rotation:Lerp(CFrame.lookAt(camPos, targetRoot.Position).Rotation, alpha)
            local spin
            if State.TriggerTrick == "180 Flick" then
                spin = math.sin(alpha * math.pi) * math.pi
            else
                spin = alpha * math.pi * 2 * turns
            end
            Camera.CFrame = CFrame.new(camPos) * CFrame.Angles(0, spin, 0) * lookRot
            local look = Camera.CFrame.LookVector * Vector3.new(1, 0, 1)
            if look.Magnitude > 0.001 then
                root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
            end
        until elapsed >= duration
        return true
    end)

    State.TriggerSpinning = false
    if hum.Parent then hum.AutoRotate = autoRotate end
    if not (ok and result) and root.Parent then
        root.CFrame = CFrame.new(root.Position) * startRot
    end
    if Camera.Parent then
        if not (ok and result) then Camera.CFrame = camCFrame + root.Position - startPos end
        Camera.CameraType = camType
    end
    return ok and result
end

-- updated!
local function UpdateTriggerbot()
    if State.TriggerBotDebounce then return end
    if State.GrabActive then return end
    if tick() < State.CooldownUntil then return end

    local target = GetTriggerTarget()
    if not target then return end

    local char = LocalPlayer.Character
    local version = State.TriggerVersion
    State.TriggerBotDebounce = true

    task.spawn(function()
        pcall(function()
            task.wait(State.TriggerDelay)
            if State.TriggerVersion ~= version or LocalPlayer.Character ~= char
                or GetTriggerTarget() ~= target then return end

            if State.TriggerTricks then
                if not PlayTriggerTrick(version, target) then return end
                RunService.Heartbeat:Wait()
            end

            if State.TriggerVersion ~= version or LocalPlayer.Character ~= char
                or GetTriggerTarget() ~= target then return end

            -- Сбрасываем флаг «видели GrabParts» — его выставит Heartbeat-коннект,
            -- когда GrabParts реально появится.
            State.GrabEverSeen = false

            DoClick()

            -- Ждём, пока Heartbeat-коннект зафиксирует появление GrabParts.
            -- Максимум 0.3с — если за это время не появился, значит промах.
            local waitStart = tick()
            while not State.GrabEverSeen and tick() - waitStart < 0.3 do
                RunService.Heartbeat:Wait()
            end

            -- Если захвата не было — кулдаун всё равно отсчитываем от текущего момента,
            -- чтобы не спамить кликами впустую.
            if not State.GrabEverSeen then
                State.CooldownUntil = tick() + State.TriggerCooldown
            end
            -- Если захват состоялся — Heartbeat-коннект сам выставит CooldownUntil
            -- в момент, когда GrabParts исчезнет.
        end)
        State.TriggerBotDebounce = false
    end)
end

-- updated! x2
-- Отслеживаем появление/исчезновение GrabParts И ИМЕННО ИГРОКА независимо от TriggerBot.
-- Это гарантирует, что момент отпускания будет зафиксирован точно.
RunService.Heartbeat:Connect(function()
    local grab = workspace:FindFirstChild("GrabParts")

    if grab then
        if not State.GrabActive then
            State.GrabActive = true
            State.GrabEverSeen = true
        end
    else
        if State.GrabActive then
            State.GrabActive = false
            State.ReleasedAt = tick()
            
            -- Кулдаун активируется СТРОГО если мы отпустили игрока. 
            -- Если это был обычный предмет/той, кулдаун игнорируется (или ставится минимальный).
            if State.GrabbedIsPlayer then
                State.CooldownUntil = State.ReleasedAt + State.TriggerCooldown
            else
                State.CooldownUntil = 0
            end
            
            -- Сбрасываем флаг игрока после завершения захвата
            State.GrabbedIsPlayer = false
        end
    end

    if State.TriggerbotEnabled
        and not State.GrabActive
        and tick() >= State.CooldownUntil then
        UpdateTriggerbot()
    end
end)

-- ============================================================
-- GRABBED OBJECT INFORMATION
-- ============================================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MiniResonance 4.3"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

local InfoLabel = Instance.new("TextLabel")
InfoLabel.Name = "GrabbedInfo"
InfoLabel.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
InfoLabel.BackgroundTransparency = 0.15
InfoLabel.BorderSizePixel = 0
InfoLabel.AnchorPoint = Vector2.new(0.5, 1)
InfoLabel.Position = UDim2.fromOffset(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y * 0.8)
InfoLabel.Size = UDim2.fromOffset(300, 80)
InfoLabel.Font = Enum.Font.Code
InfoLabel.TextSize = 13
InfoLabel.TextColor3 = Color3.new(1, 1, 1)
InfoLabel.TextXAlignment = Enum.TextXAlignment.Left
InfoLabel.TextYAlignment = Enum.TextYAlignment.Top
InfoLabel.TextWrapped = true
InfoLabel.Visible = false
InfoLabel.ZIndex = 10
InfoLabel.Parent = ScreenGui

local InfoStroke = Instance.new("UIStroke")
InfoStroke.Color = Color3.fromRGB(70, 70, 70)
InfoStroke.Parent = InfoLabel

local InfoCorner = Instance.new("UICorner")
InfoCorner.CornerRadius = UDim.new(0, 6)
InfoCorner.Parent = InfoLabel

local InfoPadding = Instance.new("UIPadding")
InfoPadding.PaddingLeft = UDim.new(0, 8)
InfoPadding.PaddingRight = UDim.new(0, 8)
InfoPadding.PaddingTop = UDim.new(0, 6)
InfoPadding.PaddingBottom = UDim.new(0, 6)
InfoPadding.Parent = InfoLabel

local function GetInventory(player)
    local inv = workspace:FindFirstChild(player.Name .. "SpawnedInToys")
    local plotInv = nil
    local plots = workspace:FindFirstChild("Plots")
    local plotItems = workspace:FindFirstChild("PlotItems")
    if plots and plotItems then
        for _, plot in ipairs(plots:GetChildren()) do
            local sign = plot:FindFirstChild("PlotSign")
            local owners = sign and sign:FindFirstChild("ThisPlotsOwners")
            if owners then
                for _, v in ipairs(owners:GetChildren()) do
                    if v:IsA("StringValue") and v.Value == player.Name then
                        plotInv = plotItems:FindFirstChild(plot.Name)
                    end
                end
            end
        end
    end
    return inv, plotInv
end

local function BuildPlayerInfo(player)
    local inv = GetInventory(player)
    local toyCount = 0
    if inv then
        for _, child in ipairs(inv:GetChildren()) do
            if child:IsA("Model") then toyCount += 1 end
        end
    end

    local passes = {}
    if player:FindFirstChild("FartherReach") then table.insert(passes, "Farther Reach") end
    if player:FindFirstChild("LineColors") then table.insert(passes, "Line Colors") end
    local maxHeld = player:FindFirstChild("MaxHeldTimer")
    if maxHeld and maxHeld.Value <= 4 then table.insert(passes, "Escape Faster") end
    if #passes == 0 then passes = {"None"} end

    return string.format(
        "Type: Player\nName: %s\nSpawned Toys: %d\nGamepasses: %s\nEscape Timer: %s",
        FormatPlayer(player),
        toyCount,
        table.concat(passes, ", "),
        maxHeld and maxHeld.Value or "N/A"
    )
end

local function BuildToyInfo(model, part)
    local parentName = model.Parent and model.Parent.Name or "World"
    local spawner = "World"
    local found = Players:FindFirstChild(string.sub(parentName, 1, -14))
    if found then
        spawner = if found == LocalPlayer then "You" else FormatPlayer(found)
    end
    return string.format(
        "Type: Toy/World Part\nName: %s\nWho spawned: %s\nPart you are touching: %s",
        model.Name,
        spawner,
        part.Name
    )
end

-- updated!
workspace.ChildAdded:Connect(function(child)
    if child.Name ~= "GrabParts" then return end

    local dragPart = child:WaitForChild("DragPart", 0.1)
    local grabPart = child:WaitForChild("GrabPart", 0.1)
    local weld = grabPart and grabPart:WaitForChild("WeldConstraint", 0.1)
    local part = weld and weld.Part1
    if not part or not part:IsA("BasePart") then return end

    local targetModel = part.Parent
    local holdingPlayer = targetModel and Players:GetPlayerFromCharacter(targetModel)

    -- Фиксируем, игрок это или нет
    State.GrabbedIsPlayer = (holdingPlayer ~= nil)

    local text
    if holdingPlayer then
        text = BuildPlayerInfo(holdingPlayer)
    elseif targetModel then
        text = BuildToyInfo(targetModel, part)
    end

    if not text then return end

    InfoLabel.Text = text
    InfoLabel.Visible = true

    task.spawn(function()
        while true do
            task.wait()
            if not child.Parent or not part.Parent then break end
            if not State.GOI then break end

            local newText
            if holdingPlayer then
                newText = BuildPlayerInfo(holdingPlayer)
            else
                newText = BuildToyInfo(targetModel, part)
            end
            if newText then InfoLabel.Text = newText end
        end
        InfoLabel.Visible = false
    end)
end)
State.GOI = true

-- ============================================================
-- UI
-- ============================================================

local UI = Instance.new("Frame")
UI.Name = "Main"
UI.AnchorPoint = Vector2.new(0, 0)
UI.Position = UDim2.fromOffset(20, 20)
UI.Size = UDim2.fromOffset(280, 0)
UI.AutomaticSize = Enum.AutomaticSize.Y
UI.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
UI.BorderSizePixel = 0
UI.Active = true
UI.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 8)
UICorner.Parent = UI

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(60, 60, 60)
UIStroke.Parent = UI

local dragging = false
local dragStart, startPos
UI.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = UI.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        UI.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local Title = Instance.new("TextLabel")
Title.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
Title.BorderSizePixel = 0
Title.Size = UDim2.new(1, 0, 0, 32)
Title.Text = "Mini Resonance 4.3"
Title.Font = Enum.Font.Code
Title.TextSize = 15
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Parent = UI

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 8)
TitleCorner.Parent = Title

local List = Instance.new("UIListLayout")
List.Padding = UDim.new(0, 6)
List.SortOrder = Enum.SortOrder.LayoutOrder
List.Parent = UI

local Padding = Instance.new("UIPadding")
Padding.PaddingLeft = UDim.new(0, 10)
Padding.PaddingRight = UDim.new(0, 10)
Padding.PaddingTop = UDim.new(0, 40)
Padding.PaddingBottom = UDim.new(0, 10)
Padding.Parent = UI

local function MakeToggle(text, initial, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 22)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.Code
    btn.TextSize = 13
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Text = string.format("%s: %s", text, initial and "ON" or "OFF")
    btn.AutoButtonColor = true
    btn.Parent = UI
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 4); c.Parent = btn
    local value = initial
    btn.MouseButton1Click:Connect(function()
        value = not value
        btn.Text = string.format("%s: %s", text, value and "ON" or "OFF")
        callback(value)
    end)
    return btn
end

local function MakeSlider(text, min, max, initial, rounding, callback)
    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, 40)
    row.Parent = UI

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, 0, 0, 16)
    label.Font = Enum.Font.Code
    label.TextSize = 12
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Text = string.format("%s: %s", text, tostring(initial))
    label.Parent = row

    local bar = Instance.new("TextButton")
    bar.AnchorPoint = Vector2.new(0, 1)
    bar.Position = UDim2.fromScale(0, 1)
    bar.Size = UDim2.new(1, 0, 0, 18)
    bar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    bar.BorderSizePixel = 0
    bar.Text = ""
    bar.AutoButtonColor = false
    bar.Parent = row

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = Color3.fromRGB(255, 220, 0)
    fill.Size = UDim2.fromScale((initial - min) / (max - min), 1)
    fill.BorderSizePixel = 0
    fill.Parent = bar

    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 4); fc.Parent = fill
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 4); bc.Parent = bar

    local value = initial
    local draggingSlider = false

    local function update(x)
        local scale = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local raw = min + (max - min) * scale

        if rounding > 0 then
            local mult = 10 ^ rounding
            value = math.floor(raw * mult + 0.5) / mult
        else
            value = math.floor(raw + 0.5)
        end

        fill.Size = UDim2.fromScale((value - min) / (max - min), 1)
        label.Text = string.format("%s: %s", text, tostring(value))
        callback(value)
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = true
            update(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            draggingSlider = false
        end
    end)

    return row
end

local function MakeDropdown(text, values, initial, callback)
    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, 24)
    row.Parent = UI

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromScale(1, 1)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.Code
    btn.TextSize = 13
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Text = string.format("%s: %s", text, initial)
    btn.Parent = row
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 4); c.Parent = btn

    local menu = Instance.new("Frame")
    menu.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    menu.BorderSizePixel = 0
    menu.Size = UDim2.fromOffset(btn.AbsoluteSize.X, 0)
    menu.AutomaticSize = Enum.AutomaticSize.Y
    menu.Visible = false
    menu.ZIndex = 10
    menu.Parent = ScreenGui
    local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 4); mc.Parent = menu
    local ms = Instance.new("UIStroke"); ms.Color = Color3.fromRGB(70, 70, 70); ms.Parent = menu

    local mLayout = Instance.new("UIListLayout")
    mLayout.Padding = UDim.new(0, 2)
    mLayout.Parent = menu

    local mPad = Instance.new("UIPadding")
    mPad.PaddingTop = UDim.new(0, 4)
    mPad.PaddingBottom = UDim.new(0, 4)
    mPad.Parent = menu

    btn.MouseButton1Click:Connect(function()
        menu.Visible = not menu.Visible
        menu.Position = UDim2.fromOffset(btn.AbsolutePosition.X, btn.AbsolutePosition.Y + btn.AbsoluteSize.Y + 2)
        menu.Size = UDim2.fromOffset(btn.AbsoluteSize.X, 0)
    end)

    for _, v in ipairs(values) do
        local opt = Instance.new("TextButton")
        opt.Size = UDim2.new(1, 0, 0, 22)
        opt.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        opt.BorderSizePixel = 0
        opt.Font = Enum.Font.Code
        opt.TextSize = 13
        opt.TextColor3 = Color3.new(1, 1, 1)
        opt.Text = v
        opt.ZIndex = 11
        opt.Parent = menu
        local oc = Instance.new("UICorner"); oc.CornerRadius = UDim.new(0, 4); oc.Parent = opt

        opt.MouseButton1Click:Connect(function()
            btn.Text = string.format("%s: %s", text, v)
            menu.Visible = false
            callback(v)
        end)
    end

    return row
end

MakeToggle("Trigger Bot", false, function(v)
    State.TriggerbotEnabled = v
    State.TriggerVersion += 1
end)

MakeToggle("Camera Tricks", false, function(v) State.TriggerTricks = v end)

MakeSlider("Distance (studs)", 1, 40, 33, 0, function(v) State.TriggerDist = v end)
MakeSlider("Delay (sec)", 0, 1, 0.01, 2, function(v) State.TriggerDelay = v end)
MakeSlider("Cooldown (sec)", 0, 2, 0.05, 2, function(v) State.TriggerCooldown = v end)

MakeDropdown("Trick", {"360 Spin", "720 Spin", "180 Flick"}, "360 Spin", function(v) State.TriggerTrick = v end)

MakeToggle("Grab Info", true, function(v)
    State.GOI = v
    if not v then
        -- Плавное растворение перед скрытием
        local tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        TweenService:Create(InfoLabel, tweenInfo, {BackgroundTransparency = 1}):Play()
        TweenService:Create(InfoLabel, tweenInfo, {TextTransparency = 1}):Play()
        TweenService:Create(InfoStroke, tweenInfo, {Transparency = 1}):Play()
        
        task.delay(0.2, function()
            if not State.GOI then
                InfoLabel.Visible = false
            end
        end)
    else
        -- Возвращаем видимость и проверяем, держим ли мы что-то прямо сейчас
        InfoLabel.BackgroundTransparency = 0.15
        InfoLabel.TextTransparency = 0
        InfoStroke.Transparency = 0
        
        local grab = workspace:FindFirstChild("GrabParts")
        if grab then
            local grabPart = grab:FindFirstChild("GrabPart")
            local weld = grabPart and grabPart:FindFirstChild("WeldConstraint")
            local part = weld and weld.Part1
            if part and part:IsA("BasePart") then
                local targetModel = part.Parent
                local holdingPlayer = targetModel and Players:GetPlayerFromCharacter(targetModel)
                local text = holdingPlayer and BuildPlayerInfo(holdingPlayer) or (targetModel and BuildToyInfo(targetModel, part))
                if text then
                    InfoLabel.Text = text
                    InfoLabel.Visible = true
                end
            end
        end
    end
end)
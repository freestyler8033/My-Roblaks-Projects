-- ============================================================
-- Mini Resonance: Trigger Bot + Grabbed Object Info
-- Только для Fling Things and People (PlaceId 6961824067)
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

-- Проверка игры
if game.PlaceId ~= 6961824067 then
    return warn("[MiniResonance] This script only supports Fling Things and People (6961824067)")
end

-- ============================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ (аналоги tbl12 из оригинала)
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

-- Защита от "своих" (в мини-версии просто исключаем себя и друзей по списку)
local Protected = {}
local function IsProtected(player)
    return player == LocalPlayer or Protected[player] == true
end

-- Таблица того, что делается с персонажем (аналог tbl8)
local State = {
    TriggerbotEnabled = false,
    TriggerBotDebounce = false,
    TriggerDist = 33,
    TargetPart = "Head",
    TriggerDelay = 0.05,
    TriggerCooldown = 0.4,
    TriggerVersion = 0,
    TriggerTricks = false,
    TriggerTrick = "360 Spin",
    TriggerTrickSpeed = 1,
    TriggerSpinning = false,
    FOVEnabled = false,
    FOVRadius = 150,
    SilentAimFOV = false,
}

-- ============================================================
-- FOV КОЛЬЦО (аналог tbl6.Frame из оригинала)
-- ============================================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MiniResonance"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

local FovFrame = Instance.new("Frame")
FovFrame.Name = "FOV"
FovFrame.BackgroundTransparency = 1
FovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
FovFrame.Position = UDim2.fromScale(0.5, 0.5)
FovFrame.Visible = false
FovFrame.Parent = ScreenGui

local FovStroke = Instance.new("UIStroke")
FovStroke.Color = Color3.new(1, 1, 1)
FovStroke.Thickness = 1
FovStroke.Transparency = 0.15
FovStroke.Parent = FovFrame

local FovCorner = Instance.new("UICorner")
FovCorner.CornerRadius = UDim.new(1, 0)
FovCorner.Parent = FovFrame

-- ============================================================
-- Trigger Bot: получение цели (аналог tbl12.GetTriggerTarget)
-- ============================================================

local RaycastParams = RaycastParams.new()
RaycastParams.FilterType = Enum.RaycastFilterType.Exclude

local function GetAimTarget()
    local char, root = GetChar()
    if not root then return nil end

    local viewport = Camera.ViewportSize
    local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
    local radiusSq = State.FOVRadius * State.FOVRadius
    local distSq = State.TriggerDist * State.TriggerDist

    local best, bestDist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and not IsProtected(plr) then
            local c, r, h = GetChar(plr)
            if c and r and h and h.Health > 0 then
                local inPlot = plr:FindFirstChild("InPlot")
                if not (inPlot and inPlot.Value) then
                    local part = c:FindFirstChild(State.TargetPart)
                    if part then
                        local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                        if onScreen then
                            local dx = screenPos.X - center.X
                            local dy = screenPos.Y - center.Y
                            if dx * dx + dy * dy <= radiusSq then
                                local offset = root.Position - part.Position
                                local d = offset:Dot(offset)
                                if d < bestDist and d <= distSq then
                                    RaycastParams.FilterDescendantsInstances = { char, c }
                                    local hit = workspace:Raycast(Camera.CFrame.Position, part.Position - Camera.CFrame.Position, RaycastParams)
                                    if not hit then
                                        bestDist = d
                                        best = plr
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

-- КД и перепроверка цели
local function GetTriggerTarget()
    if not State.TriggerbotEnabled or UserInputService:GetFocusedTextBox() then return nil end
    if workspace:FindFirstChild("GrabParts") then return nil end

    local _, root, hum = GetChar()
    if not (root and hum and hum.Health > 0) then return nil end

    local target = GetAimTarget()
    if not target then return nil end

    local _, targetRoot = GetChar(target)
    if not targetRoot then return nil end

    if (targetRoot.Position - root.Position).Magnitude > State.TriggerDist then return nil end
    return target
end

-- Клик (аналог tbl12.Click)
local function DoClick()
    if not UserInputService.TouchEnabled then
        if mouse1click then
            mouse1click()
        else
            mouse1press()
            task.wait()
            if mouse1release then mouse1release() end
        end
    else
        local VirtualInputManager = game:GetService("VirtualInputManager")
        local btn = game:GetService("ContextActionService"):GetButton("Grab")
        if btn and btn.Visible then
            local pos = btn.AbsolutePosition + btn.AbsoluteSize / 2
            VirtualInputManager:SendTouchEvent(1, 0, pos.X, pos.Y)
            RunService.RenderStepped:Wait()
            VirtualInputManager:SendTouchEvent(1, 2, pos.X, pos.Y)
        end
    end
end

-- Камерные трюки (аналог tbl12.PlayTriggerTrick)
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

-- Основной цикл Trigger Bot (аналог tbl12.UpdateTriggerbot)
local function UpdateTriggerbot()
    if State.TriggerBotDebounce then return end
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

            DoClick()
            task.wait(0.2)

            while State.TriggerbotEnabled and State.TriggerVersion == version
                and LocalPlayer.Character == char and workspace:FindFirstChild("GrabParts") do
                task.wait()
            end
            if State.TriggerVersion == version then
                task.wait(State.TriggerCooldown)
            end
        end)
        State.TriggerBotDebounce = false
    end)
end

-- FOV + Trigger Bot в одном цикле (аналог tbl12.UpdateAimAssist)
local function UpdateLoop()
    -- FOV кольцо
    if State.FOVEnabled then
        local size = State.FOVRadius * 2
        FovFrame.Size = UDim2.fromOffset(size, size)
        FovFrame.Position = UDim2.fromOffset(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        FovFrame.Visible = true
    elseif FovFrame.Visible then
        FovFrame.Visible = false
    end

    if State.TriggerbotEnabled and not workspace:FindFirstChild("GrabParts") then
        UpdateTriggerbot()
    end
end

RunService.RenderStepped:Connect(UpdateLoop)

-- ============================================================
-- GRABBED OBJECT INFORMATION
-- (аналог блока tbl8.GOI в workspace.ChildAdded)
-- ============================================================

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

-- Список инвентаря игрока (аналог tbl12.GetInventory)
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

-- Найти "главную" часть игрушки (аналог tbl12.FindNicePart)
local function FindNicePart(model)
    if not model or not model:IsA("Model") then return nil end
    local best = nil
    for _, part in ipairs(model:QueryDescendants("BasePart")) do
        if part.CanQuery and not part.Anchored and part.Name ~= "Button" then
            best = best or part
            if (part.AssemblyRootPart or part) == part then
                return part
            end
        end
    end
    return best
end

-- Формирование текста (аналог блока tbl8.GOI)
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

-- Основной обработчик (аналог workspace.ChildAdded в оригинале)
workspace.ChildAdded:Connect(function(child)
    if child.Name ~= "GrabParts" then return end

    local dragPart = child:WaitForChild("DragPart", 0.1)
    local grabPart = child:WaitForChild("GrabPart", 0.1)
    local weld = grabPart and grabPart:WaitForChild("WeldConstraint", 0.1)
    local part = weld and weld.Part1
    if not part or not part:IsA("BasePart") then return end

    local targetModel = part.Parent
    local holdingPlayer = targetModel and Players:GetPlayerFromCharacter(targetModel)

    local text
    if holdingPlayer then
        text = BuildPlayerInfo(holdingPlayer)
    elseif targetModel then
        text = BuildToyInfo(targetModel, part)
    end

    if not text then return end

    InfoLabel.Text = text
    InfoLabel.Visible = true

    -- Обновление, пока держим
    task.spawn(function()
        while true do
            task.wait()
            if not child.Parent or not part.Parent then break end
            if not State.GOI then break end

            -- Пересобираем инфу (инвентарь/таймер могут меняться)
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

-- В оригинале GOI включается через tbl8.GOI.
-- В мини-версии — пусть будет включён всегда. Если нужен тумблер — см. UI ниже.
State.GOI = true

-- ============================================================
-- ПРОСТОЕ UI (без Obsidian)
-- ============================================================

local UI = Instance.new("Frame")
UI.Name = "Main"
UI.AnchorPoint = Vector2.new(0, 0)
UI.Position = UDim2.fromOffset(20, 20)
UI.Size = UDim2.fromOffset(280, 340)
UI.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
UI.BorderSizePixel = 0
UI.Active = true
UI.Draggable = true
UI.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 8)
UICorner.Parent = UI

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(60, 60, 60)
UIStroke.Parent = UI

local Title = Instance.new("TextLabel")
Title.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
Title.BorderSizePixel = 0
Title.Size = UDim2.new(1, 0, 0, 32)
Title.Text = "Mini Resonance"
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

local function MakeRow()
    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, 22)
    row.Parent = UI
    return row
end

local function MakeButton(text, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 22)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.Code
    btn.TextSize = 13
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Text = text
    btn.AutoButtonColor = true
    btn.Parent = UI
    btn.MouseButton1Click:Connect(callback)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 4); c.Parent = btn
    return btn
end

local function MakeToggle(text, initial, callback)
    local row = MakeRow()
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.Code
    btn.TextSize = 13
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Text = string.format("%s: %s", text, initial and "ON" or "OFF")
    btn.AutoButtonColor = true
    btn.Parent = row
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 4); c.Parent = btn
    local value = initial
    btn.MouseButton1Click:Connect(function()
        value = not value
        btn.Text = string.format("%s: %s", text, value and "ON" or "OFF")
        callback(value)
    end)
    return btn
end

local function MakeSlider(text, min, max, initial, callback)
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
    local dragging = false

    local function update(x)
        local scale = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        value = math.floor(min + (max - min) * scale + 0.5)
        fill.Size = UDim2.fromScale((value - min) / (max - min), 1)
        label.Text = string.format("%s: %s", text, tostring(value))
        callback(value)
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            update(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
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
    menu.Size = UDim2.fromOffset(0, 0)
    menu.AutomaticSize = Enum.AutomaticSize.Y
    menu.Visible = false
    menu.Parent = ScreenGui
    local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 4); mc.Parent = menu
    local ms = Instance.new("UIStroke"); ms.Color = Color3.fromRGB(70, 70, 70); ms.Parent = menu

    local idx = 1
    for i, v in ipairs(values) do
        if v == initial then idx = i; break end
    end

    btn.MouseButton1Click:Connect(function()
        menu.Visible = not menu.Visible
        menu.Position = UDim2.fromOffset(btn.AbsolutePosition.X, btn.AbsolutePosition.Y + btn.AbsoluteSize.Y)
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
        opt.Parent = menu
        opt.MouseButton1Click:Connect(function()
            btn.Text = string.format("%s: %s", text, v)
            menu.Visible = false
            callback(v)
        end)
    end

    return row
end

-- Раздел Trigger Bot
MakeToggle("Trigger Bot", false, function(v)
    State.TriggerbotEnabled = v
    State.TriggerVersion += 1
end)

MakeToggle("FOV Circle", false, function(v)
    State.FOVEnabled = v
end)

MakeToggle("Camera Tricks", false, function(v)
    State.TriggerTricks = v
end)

MakeSlider("FOV Radius", 10, 1000, 150, function(v) State.FOVRadius = v end)
MakeSlider("Distance (studs)", 1, 40, 33, function(v) State.TriggerDist = v end)
MakeSlider("Delay (sec)", 0, 1, 0.05, function(v) State.TriggerDelay = v end)
MakeSlider("Cooldown (sec)", 0, 2, 0.4, function(v) State.TriggerCooldown = v end)

MakeDropdown("Target Part", {"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}, "Head", function(v)
    State.TargetPart = v
end)

MakeDropdown("Trick", {"360 Spin", "720 Spin", "180 Flick"}, "360 Spin", function(v)
    State.TriggerTrick = v
end)

-- Раздел Grab Info
MakeToggle("Grab Info", true, function(v)
    State.GOI = v
    if not v then InfoLabel.Visible = false end
end)
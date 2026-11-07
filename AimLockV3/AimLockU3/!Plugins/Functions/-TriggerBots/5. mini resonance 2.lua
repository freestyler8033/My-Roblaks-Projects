-- ============================================================
-- ПРОСТОЕ UI (ИСПРАВЛЕННОЕ)
-- ============================================================

local UI = Instance.new("Frame")
UI.Name = "Main"
UI.AnchorPoint = Vector2.new(0, 0)
UI.Position = UDim2.fromOffset(20, 20)
UI.Size = UDim2.fromOffset(280, 0)
UI.AutomaticSize = Enum.AutomaticSize.Y -- Меню теперь само подстраивается под высоту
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

-- Делаем перетаскивание вручную, так как стандартный Draggable иногда глючит с AutomaticSize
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

-- Добавлен параметр Rounding (кол-во знаков после запятой)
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
    local dragging = false

    local function update(x)
        local scale = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local raw = min + (max - min) * scale
        
        -- Округление до нужного количества знаков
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
    menu.Size = UDim2.fromOffset(btn.AbsoluteSize.X, 0)
    menu.AutomaticSize = Enum.AutomaticSize.Y
    menu.Visible = false
    menu.ZIndex = 10
    menu.Parent = ScreenGui
    local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 4); mc.Parent = menu
    local ms = Instance.new("UIStroke"); ms.Color = Color3.fromRGB(70, 70, 70); ms.Parent = menu

    -- Добавляем Layout, чтобы кнопки не накладывались друг на друга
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

-- Для FOV и Дистанции rounding = 0 (целые числа)
MakeSlider("FOV Radius", 10, 1000, 150, 0, function(v) State.FOVRadius = v end)
MakeSlider("Distance (studs)", 1, 40, 33, 0, function(v) State.TriggerDist = v end)

-- Для задержек rounding = 2 (сотые)
MakeSlider("Delay (sec)", 0, 1, 0.05, 2, function(v) State.TriggerDelay = v end)
MakeSlider("Cooldown (sec)", 0, 2, 0.4, 2, function(v) State.TriggerCooldown = v end)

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
-- ============================================================
-- Rainbow GUI (Fixed & Fully Working Color Picker)
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Terrain = workspace.Terrain

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ============================================================
-- 1. МЕНЕДЖЕР СОСТОЯНИЙ
-- ============================================================
local Effects = {
    CharacterGlow = { enabled = false, color = Color3.fromRGB(255, 0, 0), rainbow = false, object = nil, original = nil },
    ChinaHat = { enabled = false, color = Color3.fromRGB(255, 100, 0), rainbow = false, object = nil, original = nil },
    Clouds = { enabled = false, color = Color3.fromRGB(0, 255, 255), rainbow = false, object = nil, original = nil },
    CharacterOutline = { enabled = false, color = Color3.fromRGB(255, 255, 255), rainbow = false, object = nil, original = nil },
    ESP = { enabled = false, color = Color3.fromRGB(0, 255, 0), rainbow = false, object = {}, original = {} },
    ESPFill = { enabled = false, color = Color3.fromRGB(255, 0, 255), rainbow = false, object = {}, original = {} },
    NameColor = { enabled = false, color = Color3.fromRGB(255, 255, 0), rainbow = false, object = {}, original = {} },
    NameOutline = { enabled = false, color = Color3.fromRGB(0, 0, 0), rainbow = false, object = {}, original = {} },
    StickyGlow = { enabled = false, color = Color3.fromRGB(255, 0, 0), rainbow = false, object = {}, original = {} },
    Blackhole = { enabled = false, color = Color3.fromRGB(0, 0, 255), rainbow = false, object = {}, original = {} },
    Shuriken = { enabled = false, color = Color3.fromRGB(255, 100, 100), rainbow = false, object = {}, original = {} },
    AuraVisual = { enabled = false, color = Color3.fromRGB(255, 0, 255), rainbow = false, object = nil, original = nil },
    ToyAuraVisual = { enabled = false, color = Color3.fromRGB(0, 255, 255), rainbow = false, object = nil, original = nil },
    FOVCircle = { enabled = false, color = Color3.fromRGB(255, 255, 255), rainbow = false, object = nil, original = nil },
    Crosshair = { enabled = false, color = Color3.fromRGB(255, 255, 255), rainbow = false, object = nil, original = nil },
}

local function GetRainbowColor(speed)
    return Color3.fromHSV((os.clock() * (speed or 1) / 5) % 1, 1, 1)
end

-- ============================================================
-- 2. ИНИЦИАЛИЗАЦИЯ ОБЪЕКТОВ
-- ============================================================
Effects.CharacterGlow.object = Instance.new("Highlight")
Effects.CharacterGlow.object.Name = "Rainbow_Glow"
Effects.CharacterGlow.object.FillTransparency = 0.5
Effects.CharacterGlow.object.OutlineTransparency = 0
Effects.CharacterGlow.object.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
Effects.CharacterGlow.object.Enabled = false
Effects.CharacterGlow.object.Parent = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()

Effects.CharacterOutline.object = Instance.new("Highlight")
Effects.CharacterOutline.object.Name = "Rainbow_Outline"
Effects.CharacterOutline.object.FillTransparency = 1
Effects.CharacterOutline.object.OutlineTransparency = 0
Effects.CharacterOutline.object.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
Effects.CharacterOutline.object.Enabled = false
Effects.CharacterOutline.object.Parent = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()

Effects.ChinaHat.object = Instance.new("MeshPart")
Effects.ChinaHat.object.Name = "Rainbow_Hat"
Effects.ChinaHat.object.MeshId = "rbxassetid://1778999"
Effects.ChinaHat.object.Size = Vector3.new(3, 0.7, 3)
Effects.ChinaHat.object.CanCollide = false
Effects.ChinaHat.object.CanTouch = false
Effects.ChinaHat.object.CanQuery = false
Effects.ChinaHat.object.Massless = true
Effects.ChinaHat.object.CastShadow = false
Effects.ChinaHat.object.Transparency = 1
Effects.ChinaHat.object.Parent = workspace

local function updateHatWeld()
    local head = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")
    if head and Effects.ChinaHat.object then
        local weld = Effects.ChinaHat.object:FindFirstChildOfClass("WeldConstraint") or Instance.new("WeldConstraint")
        weld.Part0 = Effects.ChinaHat.object
        weld.Part1 = head
        weld.Parent = Effects.ChinaHat.object
        Effects.ChinaHat.object.CFrame = head.CFrame * CFrame.new(0, 1, 0)
    end
end

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    if Effects.CharacterGlow.object then Effects.CharacterGlow.object.Parent = LocalPlayer.Character end
    if Effects.CharacterOutline.object then Effects.CharacterOutline.object.Parent = LocalPlayer.Character end
    updateHatWeld()
end)
updateHatWeld()

local clouds = Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds", Terrain)
Effects.Clouds.object = clouds
Effects.Clouds.original = clouds.Color

local auraSphere = Instance.new("Part")
auraSphere.Name = "Rainbow_AuraVisual"
auraSphere.Shape = Enum.PartType.Ball
auraSphere.Size = Vector3.new(50, 50, 50)
auraSphere.Anchored = true
auraSphere.CanCollide = false
auraSphere.Transparency = 1
auraSphere.Material = Enum.Material.ForceField
auraSphere.Parent = workspace
Effects.AuraVisual.object = auraSphere

local toySphere = Instance.new("Part")
toySphere.Name = "Rainbow_ToyAuraVisual"
toySphere.Shape = Enum.PartType.Ball
toySphere.Size = Vector3.new(60, 60, 60)
toySphere.Anchored = true
toySphere.CanCollide = false
toySphere.Transparency = 1
toySphere.Material = Enum.Material.ForceField
toySphere.Parent = workspace
Effects.ToyAuraVisual.object = toySphere

-- ГЛАВНЫЙ SCREENGUI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "RainbowGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

-- FOV Circle
local fovFrame = Instance.new("Frame")
fovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
fovFrame.Position = UDim2.fromScale(0.5, 0.5)
fovFrame.Size = UDim2.fromOffset(150, 150)
fovFrame.BackgroundTransparency = 1
fovFrame.Visible = false
fovFrame.Parent = ScreenGui

local fovStroke = Instance.new("UIStroke")
fovStroke.Thickness = 2
fovStroke.Parent = fovFrame

local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(1, 0)
fovCorner.Parent = fovFrame
Effects.FOVCircle.object = { frame = fovFrame, stroke = fovStroke }

-- Crosshair
local cross = Instance.new("Frame")
cross.AnchorPoint = Vector2.new(0.5, 0.5)
cross.Position = UDim2.fromScale(0.5, 0.5)
cross.Size = UDim2.fromOffset(20, 2)
cross.BackgroundTransparency = 1
cross.Visible = false
cross.Parent = ScreenGui
Effects.Crosshair.object = cross

-- ============================================================
-- 3. ОБНОВЛЕНИЕ ЭФФЕКТОВ
-- ============================================================
RunService.RenderStepped:Connect(function()
    local rainbowColor = GetRainbowColor(1)

    -- Char Glow
    if Effects.CharacterGlow.enabled and Effects.CharacterGlow.object then
        Effects.CharacterGlow.object.FillColor = Effects.CharacterGlow.rainbow and rainbowColor or Effects.CharacterGlow.color
        Effects.CharacterGlow.object.Enabled = true
    elseif Effects.CharacterGlow.object then
        Effects.CharacterGlow.object.Enabled = false
    end

    -- China Hat
    if Effects.ChinaHat.enabled and Effects.ChinaHat.object then
        Effects.ChinaHat.object.Color = Effects.ChinaHat.rainbow and rainbowColor or Effects.ChinaHat.color
        Effects.ChinaHat.object.Transparency = 0.5
    elseif Effects.ChinaHat.object then
        Effects.ChinaHat.object.Transparency = 1
    end

    -- Clouds
    if Effects.Clouds.enabled and Effects.Clouds.object then
        Effects.Clouds.object.Color = Effects.Clouds.rainbow and rainbowColor or Effects.Clouds.color
    elseif Effects.Clouds.original and Effects.Clouds.object then
        Effects.Clouds.object.Color = Effects.Clouds.original
    end

    -- Char Outline
    if Effects.CharacterOutline.enabled and Effects.CharacterOutline.object then
        Effects.CharacterOutline.object.OutlineColor = Effects.CharacterOutline.rainbow and rainbowColor or Effects.CharacterOutline.color
        Effects.CharacterOutline.object.Enabled = true
    elseif Effects.CharacterOutline.object then
        Effects.CharacterOutline.object.Enabled = false
    end

    -- ESP & Name
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local char = p.Character
            
            if Effects.ESP.enabled then
                if not Effects.ESP.object[p] then
                    local hl = Instance.new("Highlight", char)
                    hl.FillTransparency = 0.5
                    hl.OutlineTransparency = 0
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    Effects.ESP.object[p] = hl
                end
                Effects.ESP.object[p].OutlineColor = Effects.ESP.rainbow and rainbowColor or Effects.ESP.color
                Effects.ESP.object[p].Enabled = true
            elseif Effects.ESP.object[p] then
                Effects.ESP.object[p].Enabled = false
            end

            if Effects.ESPFill.enabled then
                if not Effects.ESPFill.object[p] then
                    local hlf = Instance.new("Highlight", char)
                    hlf.FillTransparency = 0.5
                    hlf.OutlineTransparency = 1
                    hlf.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    Effects.ESPFill.object[p] = hlf
                end
                Effects.ESPFill.object[p].FillColor = Effects.ESPFill.rainbow and rainbowColor or Effects.ESPFill.color
                Effects.ESPFill.object[p].Enabled = true
            elseif Effects.ESPFill.object[p] then
                Effects.ESPFill.object[p].Enabled = false
            end

            if Effects.NameColor.enabled then
                if not Effects.NameColor.object[p] then
                    local bb = Instance.new("BillboardGui", char)
                    bb.Adornee = char:FindFirstChild("Head")
                    bb.Size = UDim2.fromOffset(100, 20)
                    bb.StudsOffset = Vector3.new(0, 2.5, 0)
                    bb.AlwaysOnTop = true
                    local lbl = Instance.new("TextLabel", bb)
                    lbl.BackgroundTransparency = 1
                    lbl.Size = UDim2.fromScale(1, 1)
                    lbl.Text = p.DisplayName
                    lbl.TextScaled = true
                    lbl.Font = Enum.Font.Code
                    Effects.NameColor.object[p] = { bb = bb, lbl = lbl }
                end
                Effects.NameColor.object[p].lbl.TextColor3 = Effects.NameColor.rainbow and rainbowColor or Effects.NameColor.color
                Effects.NameColor.object[p].bb.Enabled = true
            elseif Effects.NameColor.object[p] then
                Effects.NameColor.object[p].bb.Enabled = false
            end
        end
    end

    -- Aura Visuals
    if Effects.AuraVisual.enabled and Effects.AuraVisual.object then
        Effects.AuraVisual.object.Color = Effects.AuraVisual.rainbow and rainbowColor or Effects.AuraVisual.color
        Effects.AuraVisual.object.Transparency = 0.8
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            Effects.AuraVisual.object.CFrame = char.HumanoidRootPart.CFrame
        end
    elseif Effects.AuraVisual.object then
        Effects.AuraVisual.object.Transparency = 1
    end

    if Effects.ToyAuraVisual.enabled and Effects.ToyAuraVisual.object then
        Effects.ToyAuraVisual.object.Color = Effects.ToyAuraVisual.rainbow and rainbowColor or Effects.ToyAuraVisual.color
        Effects.ToyAuraVisual.object.Transparency = 0.8
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            Effects.ToyAuraVisual.object.CFrame = char.HumanoidRootPart.CFrame
        end
    elseif Effects.ToyAuraVisual.object then
        Effects.ToyAuraVisual.object.Transparency = 1
    end

    -- FOV Circle
    if Effects.FOVCircle.enabled and Effects.FOVCircle.object then
        Effects.FOVCircle.object.stroke.Color = Effects.FOVCircle.rainbow and rainbowColor or Effects.FOVCircle.color
        Effects.FOVCircle.object.frame.Visible = true
    elseif Effects.FOVCircle.object then
        Effects.FOVCircle.object.frame.Visible = false
    end

    -- Crosshair
    if Effects.Crosshair.enabled and Effects.Crosshair.object then
        Effects.Crosshair.object.BackgroundColor3 = Effects.Crosshair.rainbow and rainbowColor or Effects.Crosshair.color
        Effects.Crosshair.object.Visible = true
    elseif Effects.Crosshair.object then
        Effects.Crosshair.object.Visible = false
    end
end)

-- ============================================================
-- 4. UI ИСПРАВЛЕННОЕ (С ПАЛИТРОЙ ПОВЕРХ ВСЕГО)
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

-- Перетаскивание главного меню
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
Title.Text = "Rainbow Effects"
Title.Font = Enum.Font.Code
Title.TextSize = 15
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Parent = UI

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 8)
TitleCorner.Parent = Title

local List = Instance.new("UIListLayout")
List.Padding = UDim.new(0, 4)
List.SortOrder = Enum.SortOrder.LayoutOrder
List.Parent = UI

local Padding = Instance.new("UIPadding")
Padding.PaddingLeft = UDim.new(0, 10)
Padding.PaddingRight = UDim.new(0, 10)
Padding.PaddingTop = UDim.new(0, 40)
Padding.PaddingBottom = UDim.new(0, 10)
Padding.Parent = UI

-- ============================================================
-- 5. КОМПОНЕНТЫ UI (Палитра теперь в отдельном ScreenGui)
-- ============================================================
-- Создаем отдельный ScreenGui для палитр, чтобы они были ПОВЕРХ всего
local PopupGui = Instance.new("ScreenGui")
PopupGui.Name = "RainbowPopups"
PopupGui.ResetOnSpawn = false
PopupGui.IgnoreGuiInset = true
PopupGui.DisplayOrder = 9999
PopupGui.Parent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

local activePalette = nil

local function CreateColorPicker(parent, effectKey, initialColor, callback)
    local swatch = Instance.new("TextButton")
    swatch.Size = UDim2.fromOffset(24, 24)
    swatch.BackgroundColor3 = initialColor
    swatch.BorderSizePixel = 0
    swatch.Text = ""
    swatch.Parent = parent
    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 4); corner.Parent = swatch
    local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(100, 100, 100); stroke.Parent = swatch

    -- Палитра
    local palette = Instance.new("Frame")
    palette.Size = UDim2.fromOffset(200, 260)
    palette.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    palette.BorderSizePixel = 0
    palette.Visible = false
    palette.Parent = PopupGui
    local pCorner = Instance.new("UICorner"); pCorner.CornerRadius = UDim.new(0, 6); pCorner.Parent = palette
    local pStroke = Instance.new("UIStroke"); pStroke.Color = Color3.fromRGB(70, 70, 70); pStroke.Parent = palette

    -- Квадрат Sat/Vib
    local satVibMap = Instance.new("Frame")
    satVibMap.Size = UDim2.fromOffset(180, 150)
    satVibMap.Position = UDim2.fromOffset(10, 10)
    satVibMap.BackgroundColor3 = initialColor
    satVibMap.BorderSizePixel = 0
    satVibMap.Parent = palette
    local svCorner = Instance.new("UICorner"); svCorner.CornerRadius = UDim.new(0, 4); svCorner.Parent = satVibMap
    
    -- Градиент (Белый слева -> Прозрачный справа)
    local gradSat = Instance.new("UIGradient")
    gradSat.Color = ColorSequence.new(Color3.new(1,1,1), Color3.new(1,1,1))
    gradSat.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),   -- Слева белый
        NumberSequenceKeypoint.new(1, 1)    -- Справа прозрачный
    })
    gradSat.Parent = satVibMap

    -- Градиент (Черный сверху -> Прозрачный снизу) для затемнения
    local gradVib = Instance.new("Frame")
    gradVib.Size = UDim2.fromScale(1, 1)
    gradVib.BackgroundColor3 = Color3.new(0, 0, 0)
    gradVib.BorderSizePixel = 0
    gradVib.Parent = satVibMap
    
    local vibCorner = Instance.new("UICorner"); vibCorner.CornerRadius = UDim.new(0, 4); vibCorner.Parent = gradVib
    
    local vibGrad = Instance.new("UIGradient")
    vibGrad.Color = ColorSequence.new(Color3.new(0,0,0), Color3.new(0,0,0))
    vibGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),   -- Сверху черный
        NumberSequenceKeypoint.new(1, 1)    -- Снизу прозрачный
    })
    vibGrad.Rotation = 90
    vibGrad.Parent = gradVib

    -- Hue Bar
    local hueBar = Instance.new("Frame")
    hueBar.Size = UDim2.fromOffset(180, 20)
    hueBar.Position = UDim2.fromOffset(10, 165)
    hueBar.BackgroundColor3 = Color3.new(1, 1, 1)
    hueBar.BorderSizePixel = 0
    hueBar.Parent = palette
    local hbCorner = Instance.new("UICorner"); hbCorner.CornerRadius = UDim.new(0, 4); hbCorner.Parent = hueBar

    local hueColors = {}
    for i = 0, 10 do table.insert(hueColors, ColorSequenceKeypoint.new(i / 10, Color3.fromHSV(i / 10, 1, 1))) end
    local hueGrad = Instance.new("UIGradient"); hueGrad.Color = ColorSequence.new(hueColors); hueGrad.Parent = hueBar

    -- Курсоры
    local cursor = Instance.new("Frame")
    cursor.Size = UDim2.fromOffset(10, 10); cursor.BackgroundColor3 = Color3.new(1, 1, 1); cursor.BorderSizePixel = 2; cursor.BorderColor3 = Color3.new(0, 0, 0); cursor.AnchorPoint = Vector2.new(0.5, 0.5); cursor.ZIndex = 3; cursor.Parent = satVibMap
    local hueCursor = Instance.new("Frame")
    hueCursor.Size = UDim2.fromOffset(8, 20); hueCursor.BackgroundColor3 = Color3.new(1, 1, 1); hueCursor.BorderSizePixel = 2; hueCursor.BorderColor3 = Color3.new(0, 0, 0); hueCursor.AnchorPoint = Vector2.new(0.5, 0); hueCursor.Parent = hueBar

    -- HEX Box
    local hexBox = Instance.new("TextBox")
    hexBox.Size = UDim2.new(1, -20, 0, 24)
    hexBox.Position = UDim2.fromOffset(10, 195)
    hexBox.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    hexBox.BorderSizePixel = 0
    hexBox.Font = Enum.Font.Code
    hexBox.TextSize = 12
    hexBox.TextColor3 = Color3.new(1, 1, 1)
    hexBox.Text = "#" .. initialColor:ToHex()
    hexBox.Parent = palette
    local hbBoxCorner = Instance.new("UICorner"); hbBoxCorner.CornerRadius = UDim.new(0, 4); hbBoxCorner.Parent = hexBox

    -- Кнопка Rainbow
    local rainbowBtn = Instance.new("TextButton")
    rainbowBtn.Size = UDim2.new(1, -20, 0, 24)
    rainbowBtn.Position = UDim2.fromOffset(10, 225)
    rainbowBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    rainbowBtn.BorderSizePixel = 0
    rainbowBtn.Font = Enum.Font.Code
    rainbowBtn.TextSize = 12
    rainbowBtn.TextColor3 = Color3.new(1, 1, 1)
    rainbowBtn.Text = "Rainbow: OFF"
    rainbowBtn.Parent = palette
    local rbCorner = Instance.new("UICorner"); rbCorner.CornerRadius = UDim.new(0, 4); rbCorner.Parent = rainbowBtn

    -- Логика открытия
    swatch.MouseButton1Click:Connect(function()
        if activePalette and activePalette ~= palette then
            activePalette.Visible = false
        end
        
        palette.Visible = not palette.Visible
        
        if palette.Visible then
            activePalette = palette
            local posX = swatch.AbsolutePosition.X - 150
            local posY = swatch.AbsolutePosition.Y - 100
            
            posX = math.clamp(posX, 10, Camera.ViewportSize.X - 210)
            posY = math.clamp(posY, 10, Camera.ViewportSize.Y - 270)
            
            palette.Position = UDim2.fromOffset(posX, posY)
            palette.ZIndex = 100
        end
    end)

    -- Хранение HSV
    local h, s, v = initialColor:ToHSV()
    
    local function updateColor()
        local newColor = Color3.fromHSV(h, s, v)
        swatch.BackgroundColor3 = newColor
        hexBox.Text = "#" .. newColor:ToHex()
        
        -- Обновляем цвет фона палитры (Hue)
        satVibMap.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        
        cursor.Position = UDim2.fromScale(s, 1 - v)
        hueCursor.Position = UDim2.fromScale(h, 0)
        
        callback(newColor)
    end

    -- Обновление кликов
    satVibMap.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local draggingSV = true
            s = math.clamp((input.Position.X - satVibMap.AbsolutePosition.X) / satVibMap.AbsoluteSize.X, 0, 1)
            v = math.clamp(1 - (input.Position.Y - satVibMap.AbsolutePosition.Y) / satVibMap.AbsoluteSize.Y, 0, 1)
            updateColor()
            local conn
            conn = UserInputService.InputChanged:Connect(function(inp)
                if draggingSV and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                    s = math.clamp((inp.Position.X - satVibMap.AbsolutePosition.X) / satVibMap.AbsoluteSize.X, 0, 1)
                    v = math.clamp(1 - (inp.Position.Y - satVibMap.AbsolutePosition.Y) / satVibMap.AbsoluteSize.Y, 0, 1)
                    updateColor()
                end
            end)
            UserInputService.InputEnded:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    draggingSV = false
                    conn:Disconnect()
                end
            end)
        end
    end)

    hueBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local draggingHue = true
            h = math.clamp((input.Position.X - hueBar.AbsolutePosition.X) / hueBar.AbsoluteSize.X, 0, 1)
            updateColor()
            local conn
            conn = UserInputService.InputChanged:Connect(function(inp)
                if draggingHue and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                    h = math.clamp((inp.Position.X - hueBar.AbsolutePosition.X) / hueBar.AbsoluteSize.X, 0, 1)
                    updateColor()
                end
            end)
            UserInputService.InputEnded:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    draggingHue = false
                    conn:Disconnect()
                end
            end)
        end
    end)

    hexBox.FocusLost:Connect(function()
        local hex = hexBox.Text:gsub("#", "")
        local ok, c = pcall(Color3.fromHex, hex)
        if ok and c then
            h, s, v = c:ToHSV()
            updateColor()
        end
    end)

    -- Переключатель Rainbow (Внутри палитры)
    local isRainbow = Effects[effectKey].rainbow
    rainbowBtn.Text = isRainbow and "Rainbow: ON" or "Rainbow: OFF"
    
    rainbowBtn.MouseButton1Click:Connect(function()
        isRainbow = not isRainbow
        rainbowBtn.Text = isRainbow and "Rainbow: ON" or "Rainbow: OFF"
        Effects[effectKey].rainbow = isRainbow
    end)

    -- Инициализация цвета при создании
    updateColor()

    return swatch
end

local function CreateRow(name, effectKey, label)
    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, 28)
    row.Parent = UI
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.Padding = UDim.new(0, 8)
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Parent = row

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Size = UDim2.fromOffset(200, 24)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    toggleBtn.BorderSizePixel = 0
    toggleBtn.Font = Enum.Font.Code
    toggleBtn.TextSize = 13
    toggleBtn.TextColor3 = Color3.new(1, 1, 1)
    toggleBtn.Text = label .. ": OFF"
    toggleBtn.AutoButtonColor = true
    toggleBtn.Parent = row
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(0, 4); tc.Parent = toggleBtn

    local isEnabled = false
    toggleBtn.MouseButton1Click:Connect(function()
        isEnabled = not isEnabled
        toggleBtn.Text = label .. (isEnabled and ": ON" or ": OFF")
        Effects[effectKey].enabled = isEnabled
    end)

    CreateColorPicker(row, effectKey, Effects[effectKey].color, function(newColor)
        Effects[effectKey].color = newColor
    end)
end

-- ============================================================
-- 6. ИНИЦИАЛИЗАЦИЯ
-- ============================================================
CreateRow("CharacterGlow", "CharacterGlow", "Char Glow")
CreateRow("ChinaHat", "ChinaHat", "China Hat")
CreateRow("Clouds", "Clouds", "Clouds")
CreateRow("CharacterOutline", "CharacterOutline", "Char Outline")
CreateRow("ESP", "ESP", "ESP Outline")
CreateRow("ESPFill", "ESPFill", "ESP Fill")
CreateRow("NameColor", "NameColor", "Name Color")
CreateRow("NameOutline", "NameOutline", "Name Outline")
CreateRow("StickyGlow", "StickyGlow", "Sticky Glow")
CreateRow("Blackhole", "Blackhole", "Blackhole")
CreateRow("Shuriken", "Shuriken", "Shuriken")
CreateRow("AuraVisual", "AuraVisual", "Aura Visual")
CreateRow("ToyAuraVisual", "ToyAuraVisual", "Toy Aura Visual")
CreateRow("FOVCircle", "FOVCircle", "FOV Circle")
CreateRow("Crosshair", "Crosshair", "Crosshair")
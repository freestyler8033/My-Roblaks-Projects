-- ============================================================
-- Универсальный Rainbow & Color Picker GUI (Self-Hosted)
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Terrain = workspace.Terrain

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ============================================================
-- 1. МЕНЕДЖЕР СОСТОЯНИЙ И 15 ЭФФЕКТОВ
-- ============================================================
local Effects = {
    AKFill            = { enabled = false, color = Color3.fromRGB(255, 0, 0),   rainbow = false, object = nil },
    AKOutline         = { enabled = false, color = Color3.fromRGB(255, 255, 255), rainbow = false, object = nil },
    ForcefieldChar    = { enabled = false, color = Color3.fromRGB(0, 255, 255),   rainbow = false, object = nil },
    ChinaHat          = { enabled = false, color = Color3.fromRGB(255, 170, 70),   rainbow = false, object = nil },
    NameEspFill       = { enabled = false, color = Color3.fromRGB(255, 255, 255), rainbow = false, object = {} },
    NameOutline       = { enabled = false, color = Color3.fromRGB(0, 0, 0),       rainbow = false, object = {} },
    HighlightFill     = { enabled = false, color = Color3.fromRGB(255, 0, 0),   rainbow = false, object = nil },
    HighlightOutline  = { enabled = false, color = Color3.fromRGB(255, 255, 255), rainbow = false, object = nil },
    PCLDFill          = { enabled = false, color = Color3.fromRGB(197, 0, 204),   rainbow = false, object = {} },
    PCLDOutline       = { enabled = false, color = Color3.fromRGB(0, 0, 0),       rainbow = false, object = {} },
    PCLDNameFill      = { enabled = false, color = Color3.fromRGB(255, 255, 255), rainbow = false, object = {} },
    PCLDNameOutline   = { enabled = false, color = Color3.fromRGB(0, 0, 0),       rainbow = false, object = {} },
    StickyFill        = { enabled = false, color = Color3.fromRGB(255, 0, 0),   rainbow = false, object = {} },
    StickyOutline     = { enabled = false, color = Color3.fromRGB(0, 0, 0),       rainbow = false, object = {} },
    BlackholeFill     = { enabled = false, color = Color3.fromRGB(0, 255, 255),   rainbow = false, object = nil },
}

local EffectNames = {
    { id = "AKFill", name = "Anti-Kick Fill" },
    { id = "AKOutline", name = "Anti-Kick Outline" },
    { id = "ForcefieldChar", name = "Forcefield Char" },
    { id = "ChinaHat", name = "China Hat" },
    { id = "NameEspFill", name = "Name ESP Fill" },
    { id = "NameOutline", name = "Name Outline" },
    { id = "HighlightFill", name = "Highlight Fill" },
    { id = "HighlightOutline", name = "Highlight Outline" },
    { id = "PCLDFill", name = "PCLD Fill" },
    { id = "PCLDOutline", name = "PCLD Outline" },
    { id = "PCLDNameFill", name = "PCLD Name Fill" },
    { id = "PCLDNameOutline", name = "PCLD Name Outline" },
    { id = "StickyFill", name = "Sticky Fill" },
    { id = "StickyOutline", name = "Sticky Outline" },
    { id = "BlackholeFill", name = "Blackhole Fill" },
}

local function GetRainbowColor(speed)
    return Color3.fromHSV((os.clock() * (speed or 1) / 5) % 1, 1, 1)
end

-- ============================================================
-- 2. ИНИЦИАЛИЗАЦИЯ ИГРОВЫХ ОБЪЕКТОВ ДЛЯ ДЕМОНСТРАЦИИ
-- ============================================================
-- Пример создания объекта для ChinaHat (чтобы скрипт реально менял визуал)
local chinaHatObj = Instance.new("MeshPart")
chinaHatObj.Name = "Rainbow_ChinaHat"
chinaHatObj.MeshId = "rbxassetid://1778999"
chinaHatObj.Size = Vector3.new(3, 0.7, 3)
chinaHatObj.CanCollide = false
chinaHatObj.Transparency = 1
chinaHatObj.Parent = workspace
Effects.ChinaHat.object = chinaHatObj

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
    updateHatWeld()
end)
updateHatWeld()

-- Главный UI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "UniversalHueGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

-- Всплывающий GUI для палитр (поверх всего)
local PopupGui = Instance.new("ScreenGui")
PopupGui.Name = "UniversalHuePopups"
PopupGui.ResetOnSpawn = false
PopupGui.IgnoreGuiInset = true
PopupGui.DisplayOrder = 9999
PopupGui.Parent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

local activePalette = nil

-- ============================================================
-- 3. ГЛАВНОЕ ОКНО (ScrollingFrame для 15 элементов)
-- ============================================================
local MainWindow = Instance.new("Frame")
MainWindow.Name = "Main"
MainWindow.Position = UDim2.fromOffset(40, 40)
MainWindow.Size = UDim2.fromOffset(320, 450)
MainWindow.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
MainWindow.BorderSizePixel = 0
MainWindow.Active = true
MainWindow.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 8)
MainCorner.Parent = MainWindow

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(60, 60, 60)
MainStroke.Parent = MainWindow

-- Шапка (для перетаскивания)
local TitleBar = Instance.new("TextButton")
TitleBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
TitleBar.BorderSizePixel = 0
TitleBar.Size = UDim2.new(1, 0, 0, 35)
TitleBar.Text = "  Obsidian-Style Hue Hub (15 Effects)"
TitleBar.Font = Enum.Font.Code
TitleBar.TextSize = 13
TitleBar.TextColor3 = Color3.new(1, 1, 1)
TitleBar.TextXAlignment = Enum.TextXAlignment.Left
TitleBar.Parent = MainWindow

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 8)
TitleCorner.Parent = TitleBar

-- Логика перетаскивания окна
local dragging, dragStart, startPos = false, nil, nil
TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = MainWindow.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        MainWindow.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- Список с прокруткой для элементов
local ScrollList = Instance.new("ScrollingFrame")
ScrollList.Position = UDim2.fromOffset(0, 40)
ScrollList.Size = UDim2.new(1, 0, 1, -40)
ScrollList.BackgroundTransparency = 1
ScrollList.BorderSizePixel = 0
ScrollList.CanvasSize = UDim2.new(0, 0, 0, #EffectNames * 36 + 10)
ScrollList.ScrollBarThickness = 4
ScrollList.Parent = MainWindow

local UIList = Instance.new("UIListLayout")
UIList.Padding = UDim.new(0, 4)
UIList.HorizontalAlignment = Enum.HorizontalAlignment.Center
UIList.SortOrder = Enum.SortOrder.LayoutOrder
UIList.Parent = ScrollList

-- ============================================================
-- 4. КОМПОНЕНТ КАСТОМНОГО ПИКЕРА ЦВЕТА
-- ============================================================
local function CreateColorPicker(parent, effectKey, initialColor)
    -- Кнопка-свотч (образчик текущего цвета)
    local swatch = Instance.new("TextButton")
    swatch.Size = UDim2.fromOffset(24, 24)
    swatch.BackgroundColor3 = initialColor
    swatch.BorderSizePixel = 0
    swatch.Text = ""
    swatch.Parent = parent
    
    local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 4); sc.Parent = swatch
    local ss = Instance.new("UIStroke"); ss.Color = Color3.fromRGB(100, 100, 100); ss.Parent = swatch

    -- Выпадающее меню палитры (создается в PopupGui)
    local palette = Instance.new("Frame")
    palette.Size = UDim2.fromOffset(200, 255)
    palette.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    palette.BorderSizePixel = 0
    palette.Visible = false
    palette.Parent = PopupGui
    
    local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(0, 6); pc.Parent = palette
    local ps = Instance.new("UIStroke"); ps.Color = Color3.fromRGB(70, 70, 70); ps.Parent = palette

    -- Sat/Vib Градиентный квадрат
    local satVibMap = Instance.new("Frame")
    satVibMap.Size = UDim2.fromOffset(180, 140)
    satVibMap.Position = UDim2.fromOffset(10, 10)
    satVibMap.BackgroundColor3 = initialColor
    satVibMap.BorderSizePixel = 0
    satVibMap.Parent = palette
    Instance.new("UICorner", satVibMap).CornerRadius = UDim.new(0, 4)

    -- Накладные градиенты яркости/насыщения
    local gradSat = Instance.new("UIGradient", satVibMap)
    gradSat.Color = ColorSequence.new(Color3.new(1,1,1), Color3.new(1,1,1))
    gradSat.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})

    local gradVibFrame = Instance.new("Frame", satVibMap)
    gradVibFrame.Size = UDim2.fromScale(1, 1)
    gradVibFrame.BackgroundColor3 = Color3.new(0, 0, 0)
    gradVibFrame.BorderSizePixel = 0
    Instance.new("UICorner", gradVibFrame).CornerRadius = UDim.new(0, 4)

    local gradVib = Instance.new("UIGradient", gradVibFrame)
    gradVib.Color = ColorSequence.new(Color3.new(0,0,0), Color3.new(0,0,0))
    gradVib.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
    gradVib.Rotation = 90

    -- Hue Bar (Полоса выбора оттенка)
    local hueBar = Instance.new("Frame")
    hueBar.Size = UDim2.fromOffset(180, 16)
    hueBar.Position = UDim2.fromOffset(10, 158)
    hueBar.BackgroundColor3 = Color3.new(1, 1, 1)
    hueBar.BorderSizePixel = 0
    hueBar.Parent = palette
    Instance.new("UICorner", hueBar).CornerRadius = UDim.new(0, 4)

    local hueColors = {}
    for i = 0, 10 do table.insert(hueColors, ColorSequenceKeypoint.new(i / 10, Color3.fromHSV(i / 10, 1, 1))) end
    local hueGrad = Instance.new("UIGradient", hueBar)
    hueGrad.Color = ColorSequence.new(hueColors)

    -- Курсоры
    local cursor = Instance.new("Frame")
    cursor.Size = UDim2.fromOffset(8, 8); cursor.BackgroundColor3 = Color3.new(1, 1, 1); cursor.BorderSizePixel = 2; cursor.BorderColor3 = Color3.new(0, 0, 0); cursor.AnchorPoint = Vector2.new(0.5, 0.5); cursor.ZIndex = 3; cursor.Parent = satVibMap
    local hueCursor = Instance.new("Frame")
    hueCursor.Size = UDim2.fromOffset(6, 16); hueCursor.BackgroundColor3 = Color3.new(1, 1, 1); hueCursor.BorderSizePixel = 2; hueCursor.BorderColor3 = Color3.new(0, 0, 0); hueCursor.AnchorPoint = Vector2.new(0.5, 0); hueCursor.Parent = hueBar

    -- HEX Текстовое поле
    local hexBox = Instance.new("TextBox")
    hexBox.Size = UDim2.new(1, -20, 0, 22)
    hexBox.Position = UDim2.fromOffset(10, 182)
    hexBox.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    hexBox.BorderSizePixel = 0
    hexBox.Font = Enum.Font.Code
    hexBox.TextSize = 11
    hexBox.TextColor3 = Color3.new(1, 1, 1)
    hexBox.Text = "#" .. initialColor:ToHex()
    hexBox.Parent = palette
    Instance.new("UICorner", hexBox).CornerRadius = UDim.new(0, 4)

    -- Кнопка Rainbow внутри палитры
    local rainbowBtn = Instance.new("TextButton")
    rainbowBtn.Size = UDim2.new(1, -20, 0, 24)
    rainbowBtn.Position = UDim2.fromOffset(10, 212)
    rainbowBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    rainbowBtn.BorderSizePixel = 0
    rainbowBtn.Font = Enum.Font.Code
    rainbowBtn.TextSize = 11
    rainbowBtn.TextColor3 = Color3.new(1, 1, 1)
    rainbowBtn.Text = "Rainbow: OFF"
    rainbowBtn.Parent = palette
    Instance.new("UICorner", rainbowBtn).CornerRadius = UDim.new(0, 4)

    -- Открытие/закрытие палитры
    swatch.MouseButton1Click:Connect(function()
        if activePalette and activePalette ~= palette then
            activePalette.Visible = false
        end
        palette.Visible = not palette.Visible
        if palette.Visible then
            activePalette = palette
            local absPos = swatch.AbsolutePosition
            local px = math.clamp(absPos.X - 160, 10, Camera.ViewportSize.X - 210)
            local py = math.clamp(absPos.Y - 260, 10, Camera.ViewportSize.Y - 270)
            palette.Position = UDim2.fromOffset(px, py)
        end
    end)

    -- Логика пересчета цветов HSV
    local h, s, v = initialColor:ToHSV()
    local function updateColor()
        local newColor = Color3.fromHSV(h, s, v)
        swatch.BackgroundColor3 = newColor
        hexBox.Text = "#" .. newColor:ToHex()
        satVibMap.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        cursor.Position = UDim2.fromScale(s, 1 - v)
        hueCursor.Position = UDim2.fromScale(h, 0)
        
        Effects[effectKey].color = newColor
    end

    -- Обработка кликов внутри Sat/Vib карты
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
                    if conn then conn:Disconnect() end
                end
            end)
        end
    end)

    -- Обработка кликов по Hue полосе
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
                    if conn then conn:Disconnect() end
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

    -- Кнопка Rainbow режима
    rainbowBtn.MouseButton1Click:Connect(function()
        Effects[effectKey].rainbow = not Effects[effectKey].rainbow
        rainbowBtn.Text = Effects[effectKey].rainbow and "Rainbow: ON" or "Rainbow: OFF"
        rainbowBtn.BackgroundColor3 = Effects[effectKey].rainbow and Color3.fromRGB(80, 40, 120) or Color3.fromRGB(45, 45, 45)
    end)

    updateColor()
end

-- ============================================================
-- 5. ГЕНЕРАЦИЯ СТРОК ДЛЯ ВСЕХ 15 ЭФФЕКТОВ
-- ============================================================
for _, data in ipairs(EffectNames) do
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -16, 0, 32)
    row.BackgroundTransparency = 1
    row.Parent = ScrollList

    local rowLayout = Instance.new("UIListLayout")
    rowLayout.FillDirection = Enum.FillDirection.Horizontal
    rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    rowLayout.Padding = UDim.new(0, 6)
    rowLayout.Parent = row

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Size = UDim2.fromOffset(230, 24)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    toggleBtn.BorderSizePixel = 0
    toggleBtn.Font = Enum.Font.Code
    toggleBtn.TextSize = 12
    toggleBtn.TextColor3 = Color3.new(1, 1, 1)
    toggleBtn.Text = "  " .. data.name .. ": OFF"
    toggleBtn.TextXAlignment = Enum.TextXAlignment.Left
    toggleBtn.Parent = row
    Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 4)

    toggleBtn.MouseButton1Click:Connect(function()
        Effects[data.id].enabled = not Effects[data.id].enabled
        toggleBtn.Text = "  " .. data.name .. (Effects[data.id].enabled and ": ON" or ": OFF")
        toggleBtn.BackgroundColor3 = Effects[data.id].enabled and Color3.fromRGB(45, 75, 45) or Color3.fromRGB(35, 35, 35)
    end)

    CreateColorPicker(row, data.id, Effects[data.id].color)
end

-- ============================================================
-- 6. СВЯЗКА С ИГРОВЫМ ДВИЖКОМ (RENDERSTEPPED)
-- ============================================================
RunService.RenderStepped:Connect(function()
    local rainbowColor = GetRainbowColor(1)

    -- Пример обработки конкретного эффекта (China Hat)
    if Effects.ChinaHat.enabled and Effects.ChinaHat.object then
        Effects.ChinaHat.object.Color = Effects.ChinaHat.rainbow and rainbowColor or Effects.ChinaHat.color
        Effects.ChinaHat.object.Transparency = 0.4
    elseif Effects.ChinaHat.object then
        Effects.ChinaHat.object.Transparency = 1
    end

    -- Сюда можно добавить обработку остальных 14 эффектов по аналогии с массивом Effects:
    -- Наглядный шаблон для кастомной привязки:
    -- if Effects.HighlightFill.enabled and Effects.HighlightFill.object then
    --     Effects.HighlightFill.object.FillColor = Effects.HighlightFill.rainbow and rainbowColor or Effects.HighlightFill.color
    -- end
end)
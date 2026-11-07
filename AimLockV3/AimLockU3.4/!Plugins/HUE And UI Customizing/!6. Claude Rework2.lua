-- ============================================================
-- Универсальный Rainbow & Color Picker GUI (Self-Hosted)
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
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
        if activePalette then activePalette.Visible = false end -- палитра не должна "отставать" от окна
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
-- Раскладка как в Obsidian: слева квадрат Saturation/Value,
-- справа вертикальная полоса Hue, ниже HEX + RGB, Copy/Paste, Rainbow.
-- ============================================================
local PALETTE_W, PALETTE_H = 210, 262
local copiedColor = nil -- внутренний буфер для Copy/Paste (общий для всех пикеров)

local function New(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function Corner(obj, radius)
    return New("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end

-- Невидимый "зонд" в левом верхнем углу экрана. Он нужен, чтобы узнать, как именно
-- в вашем окружении считается AbsolutePosition (с учётом верхней панели Roblox или нет).
-- Если зонд, стоящий в (0,0), сообщает AbsolutePosition.Y = -58, значит система координат
-- GUI сдвинута на высоту панели, и мы прибавляем этот сдвиг к позиции мыши.
-- Так клик попадает ровно под курсор независимо от того, где запущен скрипт.
local PointerProbe = New("Frame", {
    Size = UDim2.fromOffset(0, 0),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
}, PopupGui)

local function GetPointer(input)
    local screenPos
    if input.UserInputType == Enum.UserInputType.Touch then
        screenPos = Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset()
    else
        screenPos = UserInputService:GetMouseLocation()
    end
    return screenPos + PointerProbe.AbsolutePosition
end

local function PointToScale(frame, point)
    local rel = (point - frame.AbsolutePosition) / frame.AbsoluteSize
    return math.clamp(rel.X, 0, 1), math.clamp(rel.Y, 0, 1)
end

-- Универсальное перетаскивание: одно подключение на движение и на отпускание,
-- обе отключаются после отпускания кнопки (раньше InputEnded копился при каждом клике).
local function BindDrag(catcher, onMove)
    catcher.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        onMove(GetPointer(input))

        local moveConn, endConn
        moveConn = UserInputService.InputChanged:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseMovement
                or inp.UserInputType == Enum.UserInputType.Touch then
                onMove(GetPointer(inp))
            end
        end)
        endConn = UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == input.UserInputType then
                moveConn:Disconnect()
                endConn:Disconnect()
            end
        end)
    end)
end

local function CreateColorPicker(parent, effectKey, initialColor)
    local h, s, v = initialColor:ToHSV()

    -- Кнопка-свотч (образчик текущего цвета)
    local swatch = New("TextButton", {
        Size = UDim2.fromOffset(24, 24),
        BackgroundColor3 = initialColor,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, parent)
    Corner(swatch, 4)
    New("UIStroke", { Color = Color3.fromRGB(100, 100, 100) }, swatch)

    -- Окно палитры (живёт в PopupGui, поверх всего)
    local palette = New("Frame", {
        Size = UDim2.fromOffset(PALETTE_W, PALETTE_H),
        BackgroundColor3 = Color3.fromRGB(30, 30, 30),
        BorderSizePixel = 0,
        Visible = false,
        Active = true, -- клики по палитре не уходят в игру
    }, PopupGui)
    Corner(palette, 6)
    New("UIStroke", { Color = Color3.fromRGB(70, 70, 70) }, palette)

    -- ===== Квадрат Saturation / Value (слева) =====
    -- Фон = чистый оттенок. Поверх ДВА отдельных слоя:
    --   белый слой: слева непрозрачный -> справа прозрачный (насыщенность)
    --   чёрный слой: сверху прозрачный -> снизу непрозрачный (яркость)
    local svMap = New("Frame", {
        Position = UDim2.fromOffset(10, 10),
        Size = UDim2.fromOffset(160, 150),
        BackgroundColor3 = Color3.fromHSV(h, 1, 1),
        BorderSizePixel = 0,
    }, palette)
    Corner(svMap, 4)

    local whiteLayer = New("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 2,
    }, svMap)
    Corner(whiteLayer, 4)
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, whiteLayer)

    local blackLayer = New("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 3,
    }, svMap)
    Corner(blackLayer, 4)
    New("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0),
        }),
    }, blackLayer)

    local svCursor = New("Frame", {
        Size = UDim2.fromOffset(10, 10),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 4,
    }, svMap)
    Corner(svCursor, 5)
    New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1 }, svCursor)

    -- Прозрачная кнопка поверх квадрата: ловит ввод
    local svCatcher = New("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5,
    }, svMap)

    -- ===== Вертикальная полоса Hue (справа) =====
    local hueBar = New("Frame", {
        Position = UDim2.fromOffset(178, 10),
        Size = UDim2.fromOffset(22, 150),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, palette)
    Corner(hueBar, 4)

    local hueKeys = {}
    for i = 0, 10 do
        table.insert(hueKeys, ColorSequenceKeypoint.new(i / 10, Color3.fromHSV(i / 10, 1, 1)))
    end
    New("UIGradient", { Rotation = 90, Color = ColorSequence.new(hueKeys) }, hueBar)

    local hueCursor = New("Frame", {
        Size = UDim2.new(1, 6, 0, 4),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 2,
    }, hueBar)
    New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1 }, hueCursor)

    local hueCatcher = New("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 3,
    }, hueBar)

    -- ===== Поля HEX и RGB =====
    local function MakeBox(x, w)
        local box = New("TextBox", {
            Position = UDim2.fromOffset(x, 168),
            Size = UDim2.fromOffset(w, 24),
            BackgroundColor3 = Color3.fromRGB(45, 45, 45),
            BorderSizePixel = 0,
            Font = Enum.Font.Code,
            TextSize = 12,
            TextColor3 = Color3.new(1, 1, 1),
            ClearTextOnFocus = false,
            Text = "",
        }, palette)
        Corner(box, 4)
        return box
    end
    local hexBox = MakeBox(10, 96)
    local rgbBox = MakeBox(114, 86)

    -- ===== Кнопки =====
    local function MakeButton(text, x, y, w)
        local btn = New("TextButton", {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, 24),
            BackgroundColor3 = Color3.fromRGB(45, 45, 45),
            BorderSizePixel = 0,
            Font = Enum.Font.Code,
            TextSize = 11,
            TextColor3 = Color3.new(1, 1, 1),
            Text = text,
            AutoButtonColor = true,
        }, palette)
        Corner(btn, 4)
        return btn
    end
    local copyBtn = MakeButton("Copy color", 10, 198, 96)
    local pasteBtn = MakeButton("Paste color", 114, 198, 86)
    local rainbowBtn = MakeButton("Rainbow: OFF", 10, 228, 190)

    -- ===== Логика =====
    local rainbowConn, savedHSV

    -- Поле, в которое сейчас печатают, не перезаписываем (иначе сбивается ввод)
    local function updateColor()
        local c = Color3.fromHSV(h, s, v)
        swatch.BackgroundColor3 = c
        svMap.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.fromScale(s, 1 - v)
        hueCursor.Position = UDim2.fromScale(0.5, h)
        if not hexBox:IsFocused() then
            hexBox.Text = "#" .. c:ToHex()
        end
        if not rgbBox:IsFocused() then
            rgbBox.Text = string.format("%d, %d, %d",
                math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
        end
        -- В режиме Rainbow реальный цвет эффекта считается в главном цикле, свой цвет не затираем
        if not Effects[effectKey].rainbow then
            Effects[effectKey].color = c
        end
    end

    local function setFromColor(c)
        local nh, ns, nv = c:ToHSV()
        if ns > 0 then h = nh end -- у серых цветов оттенок не определён, оставляем прежний
        s, v = ns, nv
    end

    local function isRainbow()
        return Effects[effectKey].rainbow
    end

    BindDrag(svCatcher, function(point)
        if isRainbow() then return end
        local x, y = PointToScale(svMap, point)
        s, v = x, 1 - y
        updateColor()
    end)

    BindDrag(hueCatcher, function(point)
        if isRainbow() then return end
        local _, y = PointToScale(hueBar, point)
        h = y
        updateColor()
    end)

    -- HEX: применяется сразу, как только набрано 6 символов
    hexBox:GetPropertyChangedSignal("Text"):Connect(function()
        if not hexBox:IsFocused() or isRainbow() then return end
        local txt = hexBox.Text:gsub("#", "")
        if #txt == 6 then
            local ok, c = pcall(Color3.fromHex, txt)
            if ok and c then
                setFromColor(c)
                updateColor()
            end
        end
    end)

    -- RGB: применяется сразу, как только есть три числа
    rgbBox:GetPropertyChangedSignal("Text"):Connect(function()
        if not rgbBox:IsFocused() or isRainbow() then return end
        local r, g, b = rgbBox.Text:match("^%s*(%d+)%D+(%d+)%D+(%d+)%s*$")
        if r then
            setFromColor(Color3.fromRGB(
                math.clamp(tonumber(r), 0, 255), math.clamp(tonumber(g), 0, 255), math.clamp(tonumber(b), 0, 255)))
            updateColor()
        end
    end)

    -- Когда ввод закончен, приводим поля к нормальному виду (и обрабатываем короткий HEX вроде #fff)
    hexBox.FocusLost:Connect(function()
        if not isRainbow() then
            local ok, c = pcall(Color3.fromHex, (hexBox.Text:gsub("#", "")))
            if ok and c then setFromColor(c) end
        end
        updateColor()
    end)
    rgbBox.FocusLost:Connect(function()
        updateColor()
    end)

    copyBtn.MouseButton1Click:Connect(function()
        copiedColor = Color3.fromHSV(h, s, v)
        local clip = setclipboard or toclipboard
        if clip then pcall(clip, "#" .. copiedColor:ToHex()) end
        copyBtn.Text = "Copied!"
        task.delay(1, function() copyBtn.Text = "Copy color" end)
    end)

    pasteBtn.MouseButton1Click:Connect(function()
        if copiedColor and not isRainbow() then
            setFromColor(copiedColor)
            updateColor()
        end
    end)

    -- Rainbow: пока включён, всё меню (квадрат, ползунок Hue, поля, свотч) плавно переливается
    local function setRainbow(on)
        Effects[effectKey].rainbow = on
        rainbowBtn.Text = on and "Rainbow: ON" or "Rainbow: OFF"
        rainbowBtn.BackgroundColor3 = on and Color3.fromRGB(80, 40, 120) or Color3.fromRGB(45, 45, 45)

        if rainbowConn then
            rainbowConn:Disconnect()
            rainbowConn = nil
        end

        if on then
            savedHSV = { h, s, v }
            rainbowConn = RunService.RenderStepped:Connect(function()
                -- та же фаза и скорость, что у GetRainbowColor(1) в главном цикле
                h, s, v = (os.clock() / 5) % 1, 1, 1
                updateColor()
            end)
        else
            if savedHSV then
                h, s, v = savedHSV[1], savedHSV[2], savedHSV[3] -- возвращаем выбранный вручную цвет
            end
            updateColor()
        end
    end

    rainbowBtn.MouseButton1Click:Connect(function()
        setRainbow(not isRainbow())
    end)

    -- Открытие/закрытие палитры: справа от свотча, а если не помещается — слева
    swatch.MouseButton1Click:Connect(function()
        if activePalette and activePalette ~= palette then
            activePalette.Visible = false
        end
        palette.Visible = not palette.Visible
        if palette.Visible then
            activePalette = palette
            local absPos, vp = swatch.AbsolutePosition, Camera.ViewportSize
            local px = absPos.X + swatch.AbsoluteSize.X + 8
            if px + PALETTE_W > vp.X - 10 then
                px = absPos.X - PALETTE_W - 8
            end
            local py = math.clamp(absPos.Y - 10, 10, math.max(10, vp.Y - PALETTE_H - 10))
            palette.Position = UDim2.fromOffset(math.max(px, 10), py)
        end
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
-- ============================================================
-- Name Color + Color Picker (минимальная версия)
-- Одна функция (Name Color) и полноценный пикер цвета:
-- квадрат Saturation/Value, Hue, Transparency, HEX/RGB, Copy/Paste, Rainbow.
-- Чтобы добавить ещё одну функцию: добавьте запись в Effects и вызовите CreateRow(...) внизу.
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ============================================================
-- 1. СОСТОЯНИЕ
-- transparency: 0 = непрозрачно, 1 = невидимо. Если поля нет, слайдера прозрачности в пикере не будет.
-- ============================================================
local Effects = {
    NameColor = {
        enabled = false, color = Color3.fromRGB(255, 255, 0), transparency = 0, object = {},
        rainbow = false,
        rainbowSpeed = 1,        -- множитель скорости (1 = один полный круг за 5 секунд)
        rainbowReverse = false,  -- false: красный -> фиолетовый, true: фиолетовый -> красный
        hue = 0,                 -- текущий оттенок радуги (0..1), общий для меню и эффекта
    },
}

local RAINBOW_SPEED_MIN, RAINBOW_SPEED_MAX = 0.1, 5

-- Оттенок накапливается по кадрам, а не считается от os.clock().
-- Поэтому смена скорости или направления не вызывает скачка цвета: радуга продолжается с текущего места.
RunService.RenderStepped:Connect(function(dt)
    for _, effect in pairs(Effects) do
        local dir = effect.rainbowReverse and -1 or 1
        effect.hue = ((effect.hue or 0) + dir * dt * (effect.rainbowSpeed or 1) / 5) % 1
    end
end)

local function GetRainbowColor(effect)
    return Color3.fromHSV(effect.hue or 0, 1, 1)
end

-- ============================================================
-- 2. ГЛАВНЫЙ SCREENGUI
-- ============================================================
-- ГЛАВНЫЙ SCREENGUI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "RainbowGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

-- ============================================================
-- 3. ЭФФЕКТ: NAME COLOR (имя над головой других игроков)
-- ============================================================
Players.PlayerRemoving:Connect(function(p)
    local entry = Effects.NameColor.object[p]
    if entry then pcall(entry.bb.Destroy, entry.bb) end
    Effects.NameColor.object[p] = nil
end)

RunService.RenderStepped:Connect(function()
    local fx = Effects.NameColor
    local rainbowColor = GetRainbowColor(fx)

    for _, p in ipairs(Players:GetPlayers()) do
        local char = p ~= LocalPlayer and p.Character
        if char then
            local entry = fx.object[p]
            if fx.enabled then
                local head = char:FindFirstChild("Head")
                -- после респавна старая надпись уничтожается вместе с персонажем, создаём заново
                if head and (not entry or entry.bb.Parent ~= char) then
                    if entry then pcall(entry.bb.Destroy, entry.bb) end
                    local bb = Instance.new("BillboardGui")
                    bb.Adornee = head
                    bb.Size = UDim2.fromOffset(100, 20)
                    bb.StudsOffset = Vector3.new(0, 2.5, 0)
                    bb.AlwaysOnTop = true
                    bb.Parent = char
                    local lbl = Instance.new("TextLabel")
                    lbl.BackgroundTransparency = 1
                    lbl.Size = UDim2.fromScale(1, 1)
                    lbl.Text = p.DisplayName
                    lbl.TextScaled = true
                    lbl.Font = Enum.Font.Code
                    lbl.Parent = bb
                    entry = { bb = bb, lbl = lbl }
                    fx.object[p] = entry
                end
                if entry then
                    entry.lbl.TextColor3 = fx.rainbow and rainbowColor or fx.color
                    entry.lbl.TextTransparency = fx.transparency
                    entry.bb.Enabled = true
                end
            elseif entry then
                entry.bb.Enabled = false
            end
        end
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

local activePalette = nil -- открытая сейчас палитра

-- Перетаскивание главного меню
local dragging = false
local dragStart, startPos
UI.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = UI.Position
        if activePalette then activePalette.Visible = false end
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
Title.Text = "Name Color"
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

local PALETTE_W, PALETTE_H = 210, 322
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

-- Шахматный фон под слайдером прозрачности (2 колонки, по одной тёмной клетке в каждой строке)
local function BuildChecker(bar, rows)
    for row = 0, rows - 1 do
        New("Frame", {
            Position = UDim2.fromScale((row % 2 == 0) and 0 or 0.5, row / rows),
            Size = UDim2.fromScale(0.5, 1 / rows),
            BackgroundColor3 = Color3.fromRGB(135, 135, 135),
            BorderSizePixel = 0,
            ZIndex = 2,
        }, bar)
    end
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

local function CreateColorPicker(parent, effectKey, initialColor, callback)
    local h, s, v = initialColor:ToHSV()

    -- Слайдер прозрачности (как Transparency в Obsidian: 0 = непрозрачно, 1 = невидимо).
    -- Показывается только у эффектов, у которых в таблице Effects есть поле transparency.
    local hasAlpha = Effects[effectKey].transparency ~= nil
    local alpha = Effects[effectKey].transparency or 0
    local PW = hasAlpha and (PALETTE_W + 30) or PALETTE_W -- +22 на полосу и +8 на отступ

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
        Size = UDim2.fromOffset(PW, PALETTE_H),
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

    -- ===== Слайдер прозрачности (справа от Hue) =====
    local alphaBar, alphaOverlay, alphaCursor
    if hasAlpha then
        alphaBar = New("Frame", {
            Position = UDim2.fromOffset(208, 10),
            Size = UDim2.fromOffset(22, 150),
            BackgroundColor3 = Color3.fromRGB(205, 205, 205),
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, palette)
        Corner(alphaBar, 4)
        BuildChecker(alphaBar, 14)

        -- Цвет сверху (непрозрачный) плавно исчезает к низу (прозрачный)
        alphaOverlay = New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = initialColor,
            BorderSizePixel = 0,
            ZIndex = 3,
        }, alphaBar)
        New("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
        }, alphaOverlay)

        alphaCursor = New("Frame", {
            Size = UDim2.new(1, 6, 0, 4),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            ZIndex = 4,
        }, alphaBar)
        New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1 }, alphaCursor)
    end
    local alphaCatcher = hasAlpha and New("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5,
    }, alphaBar)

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
    local colW = math.floor((PW - 28) / 2)
    local col2W = PW - 20 - colW - 8
    local col2X = 10 + colW + 8
    local hexBox = MakeBox(10, colW)
    local rgbBox = MakeBox(col2X, col2W)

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
    local copyBtn = MakeButton("Copy color", 10, 198, colW)
    local pasteBtn = MakeButton("Paste color", col2X, 198, col2W)
    local rainbowBtn = MakeButton("Rainbow: OFF", 10, 228, PW - 20)

    -- ===== Скорость и направление Rainbow =====
    local state = Effects[effectKey]
    state.hue = state.hue or 0
    state.rainbowSpeed = state.rainbowSpeed or 1
    state.rainbowReverse = state.rainbowReverse or false

    local speedTrack = New("Frame", {
        Position = UDim2.fromOffset(10, 258),
        Size = UDim2.fromOffset(PW - 20, 24),
        BackgroundColor3 = Color3.fromRGB(45, 45, 45),
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, palette)
    Corner(speedTrack, 4)
    local speedFill = New("Frame", {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = Color3.fromRGB(80, 40, 120),
        BorderSizePixel = 0,
        ZIndex = 2,
    }, speedTrack)
    local speedLabel = New("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Font = Enum.Font.Code,
        TextSize = 11,
        TextColor3 = Color3.new(1, 1, 1),
        Text = "",
        ZIndex = 3,
    }, speedTrack)
    local speedCatcher = New("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 4,
    }, speedTrack)

    local function updateSpeedUI()
        local frac = (state.rainbowSpeed - RAINBOW_SPEED_MIN) / (RAINBOW_SPEED_MAX - RAINBOW_SPEED_MIN)
        speedFill.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1)
        speedLabel.Text = string.format("Rainbow speed: %.2fx", state.rainbowSpeed)
    end

    BindDrag(speedCatcher, function(point)
        local x = PointToScale(speedTrack, point)
        local speed = RAINBOW_SPEED_MIN + x * (RAINBOW_SPEED_MAX - RAINBOW_SPEED_MIN)
        state.rainbowSpeed = math.max(RAINBOW_SPEED_MIN, math.floor(speed / 0.05 + 0.5) * 0.05) -- шаг 0.05
        updateSpeedUI()
    end)
    updateSpeedUI()

    local directionBtn = MakeButton("", 10, 288, PW - 20)
    local function updateDirectionUI()
        directionBtn.Text = state.rainbowReverse and "Direction: Violet -> Red" or "Direction: Red -> Violet"
        directionBtn.BackgroundColor3 = state.rainbowReverse and Color3.fromRGB(80, 40, 120) or Color3.fromRGB(45, 45, 45)
    end
    directionBtn.MouseButton1Click:Connect(function()
        state.rainbowReverse = not state.rainbowReverse
        updateDirectionUI()
    end)
    updateDirectionUI()

    -- ===== Логика =====
    local rainbowConn, savedHSV

    -- Поле, в которое сейчас печатают, не перезаписываем (иначе сбивается ввод)
    local function updateColor()
        local c = Color3.fromHSV(h, s, v)
        swatch.BackgroundColor3 = c
        svMap.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.fromScale(s, 1 - v)
        hueCursor.Position = UDim2.fromScale(0.5, h)
        if hasAlpha then
            alphaOverlay.BackgroundColor3 = c
            alphaCursor.Position = UDim2.fromScale(0.5, alpha)
            Effects[effectKey].transparency = alpha -- прозрачность работает и в режиме Rainbow
        end
        if not hexBox:IsFocused() then
            hexBox.Text = "#" .. c:ToHex()
        end
        if not rgbBox:IsFocused() then
            rgbBox.Text = string.format("%d, %d, %d",
                math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
        end
        -- В режиме Rainbow реальный цвет считается в главном цикле, выбранный вручную не затираем
        if not Effects[effectKey].rainbow then
            callback(c)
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

    if hasAlpha then
        BindDrag(alphaCatcher, function(point)
            local _, y = PointToScale(alphaBar, point)
            alpha = math.floor(y * 100 + 0.5) / 100
            updateColor()
        end)
    end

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
                -- тот же оттенок, скорость и направление, что у эффекта в главном цикле
                h, s, v = Effects[effectKey].hue, 1, 1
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
            if px + PW > vp.X - 10 then
                px = absPos.X - PW - 8
            end
            local py = math.clamp(absPos.Y - 10, 10, math.max(10, vp.Y - PALETTE_H - 10))
            palette.Position = UDim2.fromOffset(math.max(px, 10), py)
        end
    end)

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
CreateRow("NameColor", "NameColor", "Name Color")

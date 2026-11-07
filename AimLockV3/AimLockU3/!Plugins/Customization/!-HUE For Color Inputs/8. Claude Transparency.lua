-- ============================================================
-- Rainbow GUI (рабочие эффекты + исправленный Color Picker)
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Terrain = workspace.Terrain

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ============================================================
-- 1. МЕНЕДЖЕР СОСТОЯНИЙ
-- ============================================================
local Effects = {
    CharacterGlow = { enabled = false, color = Color3.fromRGB(255, 0, 0), rainbow = false, transparency = 0.5, object = nil, original = nil },
    ChinaHat = { enabled = false, color = Color3.fromRGB(255, 100, 0), rainbow = false, transparency = 0.5, object = nil, original = nil },
    Clouds = { enabled = false, color = Color3.fromRGB(0, 255, 255), rainbow = false, object = nil, original = nil },
    CharacterOutline = { enabled = false, color = Color3.fromRGB(255, 255, 255), rainbow = false, transparency = 0, object = nil, original = nil },
    ESP = { enabled = false, color = Color3.fromRGB(0, 255, 0), rainbow = false, transparency = 0, object = {}, original = {} },
    ESPFill = { enabled = false, color = Color3.fromRGB(255, 0, 255), rainbow = false, transparency = 0.5, object = {}, original = {} },
    NameColor = { enabled = false, color = Color3.fromRGB(255, 255, 0), rainbow = false, transparency = 0, object = {}, original = {} },
    NameOutline = { enabled = false, color = Color3.fromRGB(0, 0, 0), rainbow = false, transparency = 0, object = {}, original = {} },
    StickyGlow = { enabled = false, color = Color3.fromRGB(255, 0, 0), rainbow = false, object = {}, original = {} },
    Blackhole = { enabled = false, color = Color3.fromRGB(0, 0, 255), rainbow = false, object = {}, original = {} },
    Shuriken = { enabled = false, color = Color3.fromRGB(255, 100, 100), rainbow = false, object = {}, original = {} },
    AuraVisual = { enabled = false, color = Color3.fromRGB(255, 0, 255), rainbow = false, transparency = 0.8, object = nil, original = nil },
    ToyAuraVisual = { enabled = false, color = Color3.fromRGB(0, 255, 255), rainbow = false, transparency = 0.8, object = nil, original = nil },
    FOVCircle = { enabled = false, color = Color3.fromRGB(255, 255, 255), rainbow = false, transparency = 0, object = nil, original = nil },
    Crosshair = { enabled = false, color = Color3.fromRGB(255, 255, 255), rainbow = false, transparency = 0, object = nil, original = nil },
}

local function GetRainbowColor(speed)
    return Color3.fromHSV((os.clock() * (speed or 1) / 5) % 1, 1, 1)
end

-- ============================================================
-- 2. ИНИЦИАЛИЗАЦИЯ ОБЪЕКТОВ
-- ============================================================
local function AttachCharHighlights(char)
    local specs = {
        { key = "CharacterGlow",    name = "Rainbow_Glow",    fill = 0.5 },
        { key = "CharacterOutline", name = "Rainbow_Outline", fill = 1 },
    }
    for _, spec in ipairs(specs) do
        local old = Effects[spec.key].object
        if old then pcall(old.Destroy, old) end
        local hl = Instance.new("Highlight")
        hl.Name = spec.name
        hl.FillTransparency = spec.fill
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Enabled = false
        hl.Parent = char
        Effects[spec.key].object = hl
    end
end
AttachCharHighlights(LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait())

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

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(1)
    AttachCharHighlights(char)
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
-- Highlight игрока: создаётся заново, если персонаж респавнулся (старый Highlight уничтожается вместе с ним)
local function GetHighlight(store, p, char, fillTransparency, outlineTransparency)
    local hl = store[p]
    if not hl or hl.Parent ~= char then
        if hl then pcall(hl.Destroy, hl) end
        hl = Instance.new("Highlight")
        hl.FillTransparency = fillTransparency
        hl.OutlineTransparency = outlineTransparency
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = char
        store[p] = hl
    end
    return hl
end

Players.PlayerRemoving:Connect(function(p)
    for _, key in ipairs({ "ESP", "ESPFill" }) do
        local hl = Effects[key].object[p]
        if hl then pcall(hl.Destroy, hl) end
        Effects[key].object[p] = nil
    end
    local entry = Effects.NameColor.object[p]
    if entry then pcall(entry.bb.Destroy, entry.bb) end
    Effects.NameColor.object[p] = nil
end)

RunService.RenderStepped:Connect(function()
    local rainbowColor = GetRainbowColor(1)

    -- Char Glow
    if Effects.CharacterGlow.enabled and Effects.CharacterGlow.object then
        Effects.CharacterGlow.object.FillColor = Effects.CharacterGlow.rainbow and rainbowColor or Effects.CharacterGlow.color
        Effects.CharacterGlow.object.FillTransparency = Effects.CharacterGlow.transparency
        Effects.CharacterGlow.object.Enabled = true
    elseif Effects.CharacterGlow.object then
        Effects.CharacterGlow.object.Enabled = false
    end

    -- China Hat
    if Effects.ChinaHat.enabled and Effects.ChinaHat.object then
        Effects.ChinaHat.object.Color = Effects.ChinaHat.rainbow and rainbowColor or Effects.ChinaHat.color
        Effects.ChinaHat.object.Transparency = Effects.ChinaHat.transparency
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
        Effects.CharacterOutline.object.OutlineTransparency = Effects.CharacterOutline.transparency
        Effects.CharacterOutline.object.Enabled = true
    elseif Effects.CharacterOutline.object then
        Effects.CharacterOutline.object.Enabled = false
    end

    -- ESP & Name
    for _, p in ipairs(Players:GetPlayers()) do
        local char = p ~= LocalPlayer and p.Character
        if char then
            -- ESP Outline
            if Effects.ESP.enabled then
                local hl = GetHighlight(Effects.ESP.object, p, char, 0.5, 0)
                hl.OutlineColor = Effects.ESP.rainbow and rainbowColor or Effects.ESP.color
                hl.OutlineTransparency = Effects.ESP.transparency
                hl.Enabled = true
            elseif Effects.ESP.object[p] then
                Effects.ESP.object[p].Enabled = false
            end

            -- ESP Fill
            if Effects.ESPFill.enabled then
                local hlf = GetHighlight(Effects.ESPFill.object, p, char, 0.5, 1)
                hlf.FillColor = Effects.ESPFill.rainbow and rainbowColor or Effects.ESPFill.color
                hlf.FillTransparency = Effects.ESPFill.transparency
                hlf.Enabled = true
            elseif Effects.ESPFill.object[p] then
                Effects.ESPFill.object[p].Enabled = false
            end

            -- Name Color + Name Outline (одна и та же надпись над головой)
            local entry = Effects.NameColor.object[p]
            if Effects.NameColor.enabled or Effects.NameOutline.enabled then
                local head = char:FindFirstChild("Head")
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
                    Effects.NameColor.object[p] = entry
                end
                if entry then
                    if Effects.NameColor.enabled then
                        entry.lbl.TextColor3 = Effects.NameColor.rainbow and rainbowColor or Effects.NameColor.color
                        entry.lbl.TextTransparency = Effects.NameColor.transparency
                    else
                        entry.lbl.TextColor3 = Color3.new(1, 1, 1)
                        entry.lbl.TextTransparency = 0
                    end
                    if Effects.NameOutline.enabled then
                        entry.lbl.TextStrokeTransparency = Effects.NameOutline.transparency
                        entry.lbl.TextStrokeColor3 = Effects.NameOutline.rainbow and rainbowColor or Effects.NameOutline.color
                    else
                        entry.lbl.TextStrokeTransparency = 1
                    end
                    entry.bb.Enabled = true
                end
            elseif entry then
                entry.bb.Enabled = false
            end
        end
    end

    -- Aura Visuals
    if Effects.AuraVisual.enabled and Effects.AuraVisual.object then
        Effects.AuraVisual.object.Color = Effects.AuraVisual.rainbow and rainbowColor or Effects.AuraVisual.color
        Effects.AuraVisual.object.Transparency = Effects.AuraVisual.transparency
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            Effects.AuraVisual.object.CFrame = char.HumanoidRootPart.CFrame
        end
    elseif Effects.AuraVisual.object then
        Effects.AuraVisual.object.Transparency = 1
    end

    if Effects.ToyAuraVisual.enabled and Effects.ToyAuraVisual.object then
        Effects.ToyAuraVisual.object.Color = Effects.ToyAuraVisual.rainbow and rainbowColor or Effects.ToyAuraVisual.color
        Effects.ToyAuraVisual.object.Transparency = Effects.ToyAuraVisual.transparency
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
        Effects.FOVCircle.object.stroke.Transparency = Effects.FOVCircle.transparency
        Effects.FOVCircle.object.frame.Visible = true
    elseif Effects.FOVCircle.object then
        Effects.FOVCircle.object.frame.Visible = false
    end

    -- Crosshair
    if Effects.Crosshair.enabled and Effects.Crosshair.object then
        Effects.Crosshair.object.BackgroundColor3 = Effects.Crosshair.rainbow and rainbowColor or Effects.Crosshair.color
        Effects.Crosshair.object.BackgroundTransparency = Effects.Crosshair.transparency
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
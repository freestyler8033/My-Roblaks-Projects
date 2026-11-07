-- ============================================================
-- Last Grabbed Notifier (standalone)
-- Показывает уведомление "Last grabbed you: <player>"
-- ============================================================
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local gethui      = gethui or get_hidden_gui or function() return game:GetService("CoreGui") end

-- ============================================================
-- Конфиг
-- ============================================================
local CONFIG = {
    ShowTime        = 6,          -- сек, сколько висит после grab
    AccentColor     = Color3.fromRGB(255, 220, 0),
    BackgroundColor = Color3.fromRGB(20, 20, 20),
    OutlineColor    = Color3.fromRGB(70, 70, 70),
    FontColor       = Color3.new(1, 1, 1),
    Font            = Enum.Font.Code,
    TextSize        = 14,
    TitleSize       = 13,
    CornerRadius    = 6,
    Margin          = 12,         -- отступ от края экрана
    Width           = 260,
    SoundId         = 0,          -- 0 = без звука; иначе "rbxassetid://..." или число
    Volume          = 1,
}

-- ============================================================
-- Форматирование игрока: "DisplayName (@Name)"
-- ============================================================
local function FormatPlayer(player)
    if not player then return "???" end
    if player == LocalPlayer then return "You" end
    return string.format("%s (@%s)", player.DisplayName, player.Name)
end

-- ============================================================
-- Резолв источника: Head.PartOwner (StringValue с именем)
-- ============================================================
local function GetGrabberFromHead(head)
    local partOwner = head and head:FindFirstChild("PartOwner")
    if partOwner and partOwner:IsA("StringValue") and partOwner.Value ~= "" then
        return Players:FindFirstChild(partOwner.Value)
    end
    return nil
end

-- ============================================================
-- UI
-- ============================================================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LastGrabbedNotifier"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 9999
pcall(function() screenGui.Parent = gethui() end)
if not screenGui.Parent then
    screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

-- Контейнер снизу-справа
local container = Instance.new("Frame")
container.Name = "Container"
container.AnchorPoint = Vector2.new(1, 1)
container.Position = UDim2.new(1, -CONFIG.Margin, 1, -CONFIG.Margin)
container.Size = UDim2.fromOffset(CONFIG.Width, 0)
container.AutomaticSize = Enum.AutomaticSize.Y
container.BackgroundTransparency = 1
container.Parent = screenGui

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 8)
list.HorizontalAlignment = Enum.HorizontalAlignment.Right
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = container

-- ============================================================
-- Создание уведомления
-- ============================================================
local notifyOrder = 0

local function Notify(grabber)
    notifyOrder += 1

    local holder = Instance.new("Frame")
    holder.Name = "Notify"
    holder.LayoutOrder = notifyOrder
    holder.BackgroundColor3 = CONFIG.BackgroundColor
    holder.BackgroundTransparency = 0.05
    holder.BorderSizePixel = 0
    holder.Size = UDim2.fromOffset(CONFIG.Width, 0)
    holder.AutomaticSize = Enum.AutomaticSize.Y
    holder.ClipsDescendants = true
    holder.Parent = container

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, CONFIG.CornerRadius)
    corner.Parent = holder

    local stroke = Instance.new("UIStroke")
    stroke.Color = CONFIG.OutlineColor
    stroke.Thickness = 1
    stroke.Parent = holder

    -- Акцентная полоска слева
    local accent = Instance.new("Frame")
    accent.BackgroundColor3 = CONFIG.AccentColor
    accent.BorderSizePixel = 0
    accent.Size = UDim2.new(0, 3, 1, 0)
    accent.Parent = holder
    local accentCorner = Instance.new("UICorner")
    accentCorner.CornerRadius = UDim.new(0, CONFIG.CornerRadius)
    accentCorner.Parent = accent

    -- Паддинг
    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 8)
    padding.PaddingBottom = UDim.new(0, 8)
    padding.PaddingLeft = UDim.new(0, 12)
    padding.PaddingRight = UDim.new(0, 10)
    padding.Parent = holder

    -- Заголовок
    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, 0, 0, 16)
    title.Font = CONFIG.Font
    title.TextSize = CONFIG.TitleSize
    title.TextColor3 = CONFIG.AccentColor
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "Last grabbed"
    title.Parent = holder

    -- Тело
    local body = Instance.new("TextLabel")
    body.BackgroundTransparency = 1
    body.Position = UDim2.fromOffset(0, 18)
    body.Size = UDim2.new(1, 0, 0, 0)
    body.AutomaticSize = Enum.AutomaticSize.Y
    body.Font = CONFIG.Font
    body.TextSize = CONFIG.TextSize
    body.TextColor3 = CONFIG.FontColor
    body.TextXAlignment = Enum.TextXAlignment.Left
    body.TextWrapped = true
    body.Text = grabber and FormatPlayer(grabber) or "unknown"
    body.Parent = holder

    -- Прогресс-бар времени (тонкая линия снизу)
    local timerBar = Instance.new("Frame")
    timerBar.AnchorPoint = Vector2.new(0, 1)
    timerBar.Position = UDim2.fromScale(0, 1)
    timerBar.BackgroundColor3 = CONFIG.OutlineColor
    timerBar.BorderSizePixel = 0
    timerBar.Size = UDim2.new(1, 0, 0, 2)
    timerBar.Parent = holder

    local timerFill = Instance.new("Frame")
    timerFill.BackgroundColor3 = CONFIG.AccentColor
    timerFill.BorderSizePixel = 0
    timerFill.Size = UDim2.fromScale(1, 1)
    timerFill.Parent = timerBar

    -- Появление
    holder.BackgroundTransparency = 1
    title.TextTransparency = 1
    body.TextTransparency = 1
    stroke.Transparency = 1
    accent.BackgroundTransparency = 1
    timerBar.BackgroundTransparency = 1
    timerFill.BackgroundTransparency = 1

    local fadeIn = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(holder,     fadeIn, { BackgroundTransparency = 0.05 }):Play()
    TweenService:Create(title,      fadeIn, { TextTransparency = 0 }):Play()
    TweenService:Create(body,       fadeIn, { TextTransparency = 0 }):Play()
    TweenService:Create(stroke,     fadeIn, { Transparency = 0 }):Play()
    TweenService:Create(accent,     fadeIn, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(timerBar,   fadeIn, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(timerFill,  fadeIn, { BackgroundTransparency = 0 }):Play()

    -- Таймер
    TweenService:Create(timerFill, TweenInfo.new(CONFIG.ShowTime, Enum.EasingStyle.Linear), {
        Size = UDim2.fromScale(0, 1)
    }):Play()

    -- Звук
    if CONFIG.SoundId and CONFIG.SoundId ~= 0 then
        local soundId = CONFIG.SoundId
        if typeof(soundId) == "number" then
            soundId = "rbxassetid://" .. soundId
        end
        local sound = Instance.new("Sound")
        sound.SoundId = soundId
        sound.Volume = CONFIG.Volume
        sound.PlayOnRemove = true
        sound.Parent = holder
        sound:Destroy()
    end

    -- Удаление
    task.delay(CONFIG.ShowTime, function()
        if not holder.Parent then return end
        local fadeOut = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        TweenService:Create(holder,    fadeOut, { BackgroundTransparency = 1 }):Play()
        TweenService:Create(title,     fadeOut, { TextTransparency = 1 }):Play()
        TweenService:Create(body,      fadeOut, { TextTransparency = 1 }):Play()
        TweenService:Create(stroke,    fadeOut, { Transparency = 1 }):Play()
        TweenService:Create(accent,    fadeOut, { BackgroundTransparency = 1 }):Play()
        TweenService:Create(timerBar,  fadeOut, { BackgroundTransparency = 1 }):Play()
        TweenService:Create(timerFill, fadeOut, { BackgroundTransparency = 1 }):Play()
        task.wait(0.25)
        if holder.Parent then holder:Destroy() end
    end)

    return holder
end

-- ============================================================
-- Слежение за Head.PartOwner
-- ============================================================
local trackedHead
local headConn

local function StopTrackingHead()
    if headConn then headConn:Disconnect() end
    headConn = nil
    trackedHead = nil
end

local function StartTrackingHead(character)
    StopTrackingHead()
    if not character then return end

    local head = character:FindFirstChild("Head")
    if not head then
        head = character:WaitForChild("Head", 5)
    end
    if not head then return end

    trackedHead = head

    headConn = head.ChildAdded:Connect(function(child)
        if not child:IsA("StringValue") then return end
        if child.Name ~= "PartOwner" then return end
        if child.Value == "" then return end
        if child.Value == LocalPlayer.Name then return end

        local grabber = Players:FindFirstChild(child.Value)
        if grabber then
            Notify(grabber)
        end
    end)
end

-- Персонаж сейчас
StartTrackingHead(LocalPlayer.Character)

-- Смена персонажа
LocalPlayer.CharacterAdded:Connect(function(character)
    task.wait(0.5)
    StartTrackingHead(character)
end)

-- ============================================================
-- Хоткей для скрытия/показа уведомлений: RightShift
-- ============================================================
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        screenGui.Enabled = not screenGui.Enabled
    end
end)
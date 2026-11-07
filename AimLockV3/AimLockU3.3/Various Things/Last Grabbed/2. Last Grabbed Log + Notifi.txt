-- ============================================================
-- Last Grabbed — Notifier + Log (standalone)
-- ============================================================
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local gethui      = gethui or get_hidden_gui or function() return game:GetService("CoreGui") end

-- ============================================================
-- CONFIG
-- ============================================================
local CONFIG = {
    -- Уведомления (идентичны прошлой версии)
    ShowTime        = 6,
    AccentColor     = Color3.fromRGB(255, 220, 0),
    BackgroundColor = Color3.fromRGB(20, 20, 20),
    OutlineColor    = Color3.fromRGB(70, 70, 70),
    FontColor       = Color3.new(1, 1, 1),
    Font            = Enum.Font.Code,
    TextSize        = 14,
    TitleSize       = 13,
    CornerRadius    = 6,
    Margin          = 12,
    Width           = 260,
    SoundId         = 0,
    Volume          = 1,

    -- Лог
    LogWidth        = 340,
    LogHeight       = 320,
    LogMaxEntries   = 500,
    LogX            = 12,   -- отступ слева
    LogY            = 12,   -- отступ сверху
    LogTitleSize    = 15,
    LogEntrySize    = 14,
}

-- ============================================================
-- Утилиты
-- ============================================================
local function FormatPlayer(player)
    if not player then return "???" end
    if player == LocalPlayer then return "You" end
    return string.format("%s (@%s)", player.DisplayName, player.Name)
end

local function NowString()
    return os.date("%H:%M:%S")
end

-- ============================================================
-- ScreenGui (общий для уведомлений и лога)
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

-- ============================================================
-- Контейнер уведомлений (правый нижний угол) — как было
-- ============================================================
local notifyContainer = Instance.new("Frame")
notifyContainer.Name = "NotifyContainer"
notifyContainer.AnchorPoint = Vector2.new(1, 1)
notifyContainer.Position = UDim2.new(1, -CONFIG.Margin, 1, -CONFIG.Margin)
notifyContainer.Size = UDim2.fromOffset(CONFIG.Width, 0)
notifyContainer.AutomaticSize = Enum.AutomaticSize.Y
notifyContainer.BackgroundTransparency = 1
notifyContainer.Parent = screenGui

local notifyList = Instance.new("UIListLayout")
notifyList.Padding = UDim.new(0, 8)
notifyList.HorizontalAlignment = Enum.HorizontalAlignment.Right
notifyList.SortOrder = Enum.SortOrder.LayoutOrder
notifyList.Parent = notifyContainer

local notifyOrder = 0

-- ============================================================
-- Создание уведомления (идентично прошлому)
-- ============================================================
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
    holder.Parent = notifyContainer

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, CONFIG.CornerRadius)
    corner.Parent = holder

    local stroke = Instance.new("UIStroke")
    stroke.Color = CONFIG.OutlineColor
    stroke.Thickness = 1
    stroke.Parent = holder

    local accent = Instance.new("Frame")
    accent.BackgroundColor3 = CONFIG.AccentColor
    accent.BorderSizePixel = 0
    accent.Size = UDim2.new(0, 3, 1, 0)
    accent.Parent = holder
    local accentCorner = Instance.new("UICorner")
    accentCorner.CornerRadius = UDim.new(0, CONFIG.CornerRadius)
    accentCorner.Parent = accent

    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 8)
    padding.PaddingBottom = UDim.new(0, 8)
    padding.PaddingLeft = UDim.new(0, 12)
    padding.PaddingRight = UDim.new(0, 10)
    padding.Parent = holder

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, 0, 0, 16)
    title.Font = CONFIG.Font
    title.TextSize = CONFIG.TitleSize
    title.TextColor3 = CONFIG.AccentColor
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "Last grabbed"
    title.Parent = holder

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

    holder.BackgroundTransparency = 1
    title.TextTransparency = 1
    body.TextTransparency = 1
    stroke.Transparency = 1
    accent.BackgroundTransparency = 1
    timerBar.BackgroundTransparency = 1
    timerFill.BackgroundTransparency = 1

    local fadeIn = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(holder,    fadeIn, { BackgroundTransparency = 0.05 }):Play()
    TweenService:Create(title,     fadeIn, { TextTransparency = 0 }):Play()
    TweenService:Create(body,      fadeIn, { TextTransparency = 0 }):Play()
    TweenService:Create(stroke,    fadeIn, { Transparency = 0 }):Play()
    TweenService:Create(accent,    fadeIn, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(timerBar,  fadeIn, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(timerFill, fadeIn, { BackgroundTransparency = 0 }):Play()

    TweenService:Create(timerFill, TweenInfo.new(CONFIG.ShowTime, Enum.EasingStyle.Linear), {
        Size = UDim2.fromScale(0, 1)
    }):Play()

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
-- LOG WINDOW
-- ============================================================
local logGui = Instance.new("Frame")
logGui.Name = "LastGrabbedLog"
logGui.AnchorPoint = Vector2.new(0, 0)
logGui.Position = UDim2.fromOffset(CONFIG.LogX, CONFIG.LogY)
logGui.Size = UDim2.fromOffset(CONFIG.LogWidth, CONFIG.LogHeight)
logGui.BackgroundColor3 = CONFIG.BackgroundColor
logGui.BackgroundTransparency = 0.05
logGui.BorderSizePixel = 0
logGui.ClipsDescendants = true
logGui.Active = true
logGui.Parent = screenGui

local logCorner = Instance.new("UICorner")
logCorner.CornerRadius = UDim.new(0, CONFIG.CornerRadius)
logCorner.Parent = logGui

local logStroke = Instance.new("UIStroke")
logStroke.Color = CONFIG.OutlineColor
logStroke.Thickness = 1
logStroke.Parent = logGui

-- Header (drag + заголовок + кнопки)
local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundTransparency = 1
header.Size = UDim2.new(1, 0, 0, 34)
header.Parent = logGui

local headerTitle = Instance.new("TextLabel")
headerTitle.BackgroundTransparency = 1
headerTitle.Position = UDim2.fromOffset(12, 0)
headerTitle.Size = UDim2.new(1, -80, 1, 0)
headerTitle.Font = CONFIG.Font
headerTitle.TextSize = CONFIG.LogTitleSize
headerTitle.TextColor3 = CONFIG.AccentColor
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.Text = "Last Grabbed List"
headerTitle.Parent = header

-- Кнопка "Clear"
local clearBtn = Instance.new("TextButton")
clearBtn.AnchorPoint = Vector2.new(1, 0.5)
clearBtn.Position = UDim2.new(1, -40, 0.5, 0)
clearBtn.Size = UDim2.fromOffset(52, 22)
clearBtn.BackgroundColor3 = CONFIG.BackgroundColor
clearBtn.BackgroundTransparency = 0.4
clearBtn.BorderSizePixel = 0
clearBtn.Font = CONFIG.Font
clearBtn.TextSize = 12
clearBtn.TextColor3 = CONFIG.FontColor
clearBtn.Text = "Clear"
clearBtn.AutoButtonColor = false
clearBtn.Parent = header
local clearCorner = Instance.new("UICorner")
clearCorner.CornerRadius = UDim.new(0, 4)
clearCorner.Parent = clearBtn
local clearStroke = Instance.new("UIStroke")
clearStroke.Color = CONFIG.OutlineColor
clearStroke.Thickness = 1
clearStroke.Parent = clearBtn

-- Кнопка "X" (свернуть/развернуть)
local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -8, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(22, 22)
closeBtn.BackgroundColor3 = CONFIG.BackgroundColor
closeBtn.BackgroundTransparency = 0.4
closeBtn.BorderSizePixel = 0
closeBtn.Font = CONFIG.Font
closeBtn.TextSize = 13
closeBtn.TextColor3 = CONFIG.FontColor
closeBtn.Text = "−"
closeBtn.AutoButtonColor = false
closeBtn.Parent = header
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 4)
closeCorner.Parent = closeBtn
local closeStroke = Instance.new("UIStroke")
closeStroke.Color = CONFIG.OutlineColor
closeStroke.Thickness = 1
closeStroke.Parent = closeBtn

-- Разделитель под header
local headerLine = Instance.new("Frame")
headerLine.BackgroundColor3 = CONFIG.OutlineColor
headerLine.BorderSizePixel = 0
headerLine.Position = UDim2.fromOffset(0, 34)
headerLine.Size = UDim2.new(1, 0, 0, 1)
headerLine.Parent = logGui

-- ScrollingFrame со списком
local listFrame = Instance.new("ScrollingFrame")
listFrame.Name = "List"
listFrame.BackgroundTransparency = 1
listFrame.BorderSizePixel = 0
listFrame.Position = UDim2.fromOffset(0, 35)
listFrame.Size = UDim2.new(1, 0, 1, -35)
listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
listFrame.ScrollBarThickness = 4
listFrame.ScrollBarImageColor3 = CONFIG.AccentColor
listFrame.ScrollBarImageTransparency = 0.3
listFrame.ScrollingDirection = Enum.ScrollingDirection.Y
listFrame.Parent = logGui

local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 6)
listPad.PaddingBottom = UDim.new(0, 6)
listPad.PaddingLeft = UDim.new(0, 10)
listPad.PaddingRight = UDim.new(0, 10)
listPad.Parent = listFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 3)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = listFrame

local entryCount = 0
local entries = {}   -- { frame = Frame, ts = number }

-- ============================================================
-- Добавление записи в лог
-- ============================================================
local function AddLogEntry(grabber, timestamp)
    if not grabber then return end
    timestamp = timestamp or NowString()

    entryCount += 1

    local row = Instance.new("TextLabel")
    row.Name = "Entry_" .. entryCount
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.Font = CONFIG.Font
    row.TextSize = CONFIG.LogEntrySize
    row.TextColor3 = CONFIG.FontColor
    row.TextXAlignment = Enum.TextXAlignment.Left
    row.TextWrapped = true
    row.Text = string.format("%s  %s", FormatPlayer(grabber), timestamp)
    row.LayoutOrder = entryCount
    row.Parent = listFrame

    table.insert(entries, { frame = row, ts = os.time() })

    -- Ограничение количества
    while #entries > CONFIG.LogMaxEntries do
        local old = table.remove(entries, 1)
        if old and old.frame and old.frame.Parent then
            old.frame:Destroy()
        end
    end

    -- Автоскролл вниз (к свежей записи)
    task.defer(function()
        if listFrame.Parent then
            local canvasY = listLayout.AbsoluteContentSize.Y
            listFrame.CanvasPosition = Vector2.new(0, canvasY)
        end
    end)
end

-- ============================================================
-- Очистка лога
-- ============================================================
local function ClearLog()
    for _, entry in ipairs(entries) do
        if entry.frame and entry.frame.Parent then
            entry.frame:Destroy()
        end
    end
    table.clear(entries)
    entryCount = 0
    listFrame.CanvasPosition = Vector2.new(0, 0)
end

-- ============================================================
-- Drag для окна лога
-- ============================================================
do
    local dragging = false
    local dragInput, dragStart, startPos

    local function update(input)
        local delta = input.Position - dragStart
        logGui.Position = UDim2.fromOffset(
            math.clamp(startPos.X.Offset + delta.X, 0, workspace.CurrentCamera.ViewportSize.X - logGui.AbsoluteSize.X),
            math.clamp(startPos.Y.Offset + delta.Y, 0, workspace.CurrentCamera.ViewportSize.Y - 40)
        )
    end

    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = logGui.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    header.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            update(input)
        end
    end)
end

-- ============================================================
-- Кнопки лога
-- ============================================================
clearBtn.MouseButton1Click:Connect(ClearLog)

local collapsed = false
local savedHeight = CONFIG.LogHeight
closeBtn.MouseButton1Click:Connect(function()
    collapsed = not collapsed
    if collapsed then
        savedHeight = logGui.Size.Y.Offset
        TweenService:Create(logGui, TweenInfo.new(0.15), {
            Size = UDim2.fromOffset(CONFIG.LogWidth, 35)
        }):Play()
        closeBtn.Text = "+"
    else
        TweenService:Create(logGui, TweenInfo.new(0.15), {
            Size = UDim2.fromOffset(CONFIG.LogWidth, savedHeight)
        }):Play()
        closeBtn.Text = "−"
    end
end)

-- Hover эффект для кнопок
for _, btn in ipairs({ clearBtn, closeBtn }) do
    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0.15 }):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0.4 }):Play()
    end)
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
            local ts = NowString()
            Notify(grabber)         -- идентичное уведомление
            AddLogEntry(grabber, ts) -- + запись в лог
        end
    end)
end

StartTrackingHead(LocalPlayer.Character)

LocalPlayer.CharacterAdded:Connect(function(character)
    task.wait(0.5)
    StartTrackingHead(character)
end)

-- ============================================================
-- Хоткеи
-- ============================================================
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end

    -- RightShift → показать/скрыть лог
    if input.KeyCode == Enum.KeyCode.RightShift then
        logGui.Visible = not logGui.Visible
    end

    -- RightControl → показать/скрыть уведомления
    if input.KeyCode == Enum.KeyCode.RightControl then
        notifyContainer.Visible = not notifyContainer.Visible
    end
end)
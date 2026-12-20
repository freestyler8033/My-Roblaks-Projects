-- Universal AimLock with Advanced Features v14.0
-- Полностью рабочий лок с новым меню

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

-- ========== НАСТРОЙКИ ==========
local Settings = {
    -- Клавиши
    AimLockKey = Enum.KeyCode.Q,
    MenuKey = Enum.KeyCode.X,
    
    -- Основные настройки
    AimSensitivity = 1,
    FieldOfView = 120,
    FOVLoopEnabled = true,
    
    -- Настройки меню
    MenuWidth = 300,
    MenuHeight = 500,
    MenuTransparency = 0.1,
    MenuColor = {20, 20, 20},
    IconSize = 80,
    
    -- Визуал точек
    DotSize = 3,
    DotMinSize = 1,
    DotMaxSize = 15,
    DotTransparency = 0,
    
    -- Цвета
    OutlineColor = {255, 255, 255},
    FillColor = {255, 255, 255},
    HighlightColor = {255, 255, 255},
    CurrentTargetColor = {255, 0, 0},
    
    -- Прозрачность
    OutlineTransparency = 0.5,
    FillTransparency = 0.3,
    
    -- Режимы выделения
    UseOutline = true,
    UseFill = true,
    
    -- Отображение имён
    ShowNames = true,
    NameSize = 10,
    NameColor = {255, 255, 255},
    NameOutline = true,
    
    -- Умное прицеливание
    SmartAiming = true,
    RandomAiming = false,
    
    -- Trigger Bot
    TriggerBot = false,
    TriggerBotRange = 0,  -- 0 = бесконечно, иначе в студах
    TriggerBotDelay = 0.05,  -- задержка в секундах
    TriggerBotTimeout = 0.5,  -- таймаут отключения в секундах
    TriggerBotDisableAimlock = false,
    
    -- Уведомления
    NotificationsEnabled = true,
    NotificationDuration = 5,
}

-- ========== ПЕРЕМЕННЫЕ ==========
local aimLockEnabled = false
local menuVisible = false
local settingsVisible = false
local selectedPlayers = {}
local currentTarget = nil
local aimDots = {}
local nameLabels = {}
local fovConnection = nil
local triggerBotActive = false
local triggerBotTimer = nil

-- GUI элементы
local gui, frame, mainPage, settingsPage, scrollingFrame, gridLayout, statusLabel

-- ========== ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ==========

local function rgbToColor3(rgb)
    return Color3.new(rgb[1]/255, rgb[2]/255, rgb[3]/255)
end

local function parseRGB(str)
    local r, g, b = str:match("(%d+);(%d+);(%d+)")
    if r and g and b then
        return {math.clamp(tonumber(r), 0, 255), math.clamp(tonumber(g), 0, 255), math.clamp(tonumber(b), 0, 255)}
    end
    return {255, 255, 255}
end

local function formatRGB(rgb)
    return rgb[1] .. ";" .. rgb[2] .. ";" .. rgb[3]
end

local function showNotification(text)
    if not Settings.NotificationsEnabled then return end
    
    local playerGui = LocalPlayer:WaitForChild("PlayerGui")
    local notif = Instance.new("Frame")
    notif.Size = UDim2.new(0, 280, 0, 40)
    notif.Position = UDim2.new(1, -290, 0, 10)
    notif.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    notif.BackgroundTransparency = 0.1
    notif.BorderSizePixel = 0
    notif.Parent = playerGui
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = notif
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -15, 1, 0)
    label.Position = UDim2.new(0, 5, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextSize = 13
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = notif
    
    task.delay(Settings.NotificationDuration, function()
        pcall(function() notif:Destroy() end)
    end)
end

-- ========== ЛОГИКА ПРИЦЕЛИВАНИЯ ==========

local function getTargetPart(character)
    if not character then return nil end
    return character:FindFirstChild("HumanoidRootPart") or 
           character:FindFirstChild("UpperTorso") or 
           character:FindFirstChild("Torso") or
           character:FindFirstChild("Head")
end

local function isPlayerAlive(player)
    if not player or not player.Character then return false end
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    return humanoid and humanoid.Health > 0
end

-- Получение дистанции до цели
local function getDistanceToTarget(player)
    if not player or not player.Character then return math.huge end
    local localChar = LocalPlayer.Character
    local localPart = localChar and getTargetPart(localChar)
    local targetPart = getTargetPart(player.Character)
    if not localPart or not targetPart then return math.huge end
    return (localPart.Position - targetPart.Position).Magnitude
end

-- Проверка видимости цели (для Trigger Bot)
local function isTargetVisible(player)
    if not player or not player.Character then return false end
    local targetPart = getTargetPart(player.Character)
    if not targetPart then return false end
    
    local origin = Camera.CFrame.Position
    local direction = (targetPart.Position - origin).Unit
    local ray = Ray.new(origin, direction * 1000)
    local ignoreList = {LocalPlayer.Character, player.Character, Camera}
    local hit = workspace:FindPartOnRayWithIgnoreList(ray, ignoreList)
    
    return hit and (hit:IsDescendantOf(player.Character) or hit == player.Character)
end

-- Получение ближайшей цели
local function getClosestTarget()
    local closestDistance = math.huge
    local closestPlayer = nil
    local localChar = LocalPlayer.Character
    local localPart = localChar and getTargetPart(localChar)
    
    if not localPart then return nil end
    
    local localPos = localPart.Position
    
    -- Определяем список целей
    local targets = {}
    if #selectedPlayers > 0 then
        for _, p in pairs(selectedPlayers) do
            if p ~= LocalPlayer and isPlayerAlive(p) then
                table.insert(targets, p)
            end
        end
    else
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and isPlayerAlive(p) then
                table.insert(targets, p)
            end
        end
    end
    
    for _, player in pairs(targets) do
        local targetPart = getTargetPart(player.Character)
        if targetPart then
            local distance = (localPos - targetPart.Position).Magnitude
            if distance < closestDistance then
                closestDistance = distance
                closestPlayer = player
            end
        end
    end
    
    return closestPlayer
end

-- ОСНОВНАЯ ФУНКЦИЯ ПРИЦЕЛИВАНИЯ (ИСПРАВЛЕНА)
local function aimAtTarget(target)
    if not target or not target.Character then return end
    
    local targetPart = getTargetPart(target.Character)
    if not targetPart then return end
    
    -- Получаем позицию цели на экране
    local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
    
    if onScreen then
        -- Плавное перемещение к цели
        local targetX = screenPos.X
        local targetY = screenPos.Y
        
        local currentX, currentY = UserInputService:GetMouseLocation().X, UserInputService:GetMouseLocation().Y
        
        -- Вычисляем дельту для перемещения мыши
        local deltaX = targetX - currentX
        local deltaY = targetY - currentY
        
        -- Применяем чувствительность
        deltaX = deltaX * Settings.AimSensitivity
        deltaY = deltaY * Settings.AimSensitivity
        
        -- Перемещаем мышь относительно текущей позиции
        if math.abs(deltaX) > 0.1 or math.abs(deltaY) > 0.1 then
            mousemoverel(deltaX, deltaY)
        end
    end
end

-- ========== TRIGGER BOT ==========

local function handleTriggerBot()
    if not Settings.TriggerBot then return end
    if not aimLockEnabled or not currentTarget then return end
    if not isPlayerAlive(currentTarget) then return end
    
    -- Проверка дистанции
    local distance = getDistanceToTarget(currentTarget)
    local inRange = (Settings.TriggerBotRange <= 0) or (distance <= Settings.TriggerBotRange)
    
    -- Проверка видимости
    local visible = isTargetVisible(currentTarget)
    
    if visible and inRange then
        if not triggerBotActive then
            triggerBotActive = true
            
            -- Задержка перед выстрелом
            task.wait(Settings.TriggerBotDelay)
            
            -- Имитация выстрела
            mouse1press()
            task.wait(0.01)
            mouse1release()
            
            showNotification("Trigger Bot сработал!")
            
            if Settings.TriggerBotDisableAimlock then
                aimLockEnabled = false
                currentTarget = nil
                showNotification("Аимлок отключён")
            end
            
            -- Таймаут для следующего срабатывания
            task.delay(0.3, function()
                triggerBotActive = false
            end)
        end
    end
end

-- Таймер отключения Trigger Bot
local function startTriggerBotTimer()
    if triggerBotTimer then
        triggerBotTimer:Disconnect()
    end
    
    triggerBotTimer = task.delay(Settings.TriggerBotTimeout, function()
        if aimLockEnabled and currentTarget then
            aimLockEnabled = false
            currentTarget = nil
            showNotification("Trigger Bot не сработал! Аимлок отключён")
        end
        triggerBotTimer = nil
    end)
end

-- ========== СОХРАНЕНИЕ НАСТРОЕК ==========

local function saveSettings()
    local data = {
        DotSize = Settings.DotSize,
        DotTransparency = Settings.DotTransparency,
        OutlineColor = Settings.OutlineColor,
        FillColor = Settings.FillColor,
        HighlightColor = Settings.HighlightColor,
        CurrentTargetColor = Settings.CurrentTargetColor,
        OutlineTransparency = Settings.OutlineTransparency,
        FillTransparency = Settings.FillTransparency,
        UseOutline = Settings.UseOutline,
        UseFill = Settings.UseFill,
        ShowNames = Settings.ShowNames,
        NameSize = Settings.NameSize,
        NameColor = Settings.NameColor,
        NameOutline = Settings.NameOutline,
        SmartAiming = Settings.SmartAiming,
        RandomAiming = Settings.RandomAiming,
        FieldOfView = Settings.FieldOfView,
        FOVLoopEnabled = Settings.FOVLoopEnabled,
        MenuWidth = Settings.MenuWidth,
        MenuHeight = Settings.MenuHeight,
        MenuTransparency = Settings.MenuTransparency,
        MenuColor = Settings.MenuColor,
        IconSize = Settings.IconSize,
        TriggerBot = Settings.TriggerBot,
        TriggerBotRange = Settings.TriggerBotRange,
        TriggerBotDelay = Settings.TriggerBotDelay,
        TriggerBotTimeout = Settings.TriggerBotTimeout,
        TriggerBotDisableAimlock = Settings.TriggerBotDisableAimlock,
        NotificationsEnabled = Settings.NotificationsEnabled,
        NotificationDuration = Settings.NotificationDuration,
    }
    
    pcall(function()
        writefile("AimLock_Settings.txt", HttpService:JSONEncode(data))
    end)
end

local function loadSettings()
    local success, data = pcall(function()
        return HttpService:JSONDecode(readfile("AimLock_Settings.txt"))
    end)
    
    if success and type(data) == "table" then
        if data.DotSize then Settings.DotSize = math.clamp(data.DotSize, Settings.DotMinSize, Settings.DotMaxSize) end
        if data.DotTransparency then Settings.DotTransparency = data.DotTransparency end
        if data.OutlineColor then Settings.OutlineColor = data.OutlineColor end
        if data.FillColor then Settings.FillColor = data.FillColor end
        if data.HighlightColor then Settings.HighlightColor = data.HighlightColor end
        if data.CurrentTargetColor then Settings.CurrentTargetColor = data.CurrentTargetColor end
        if data.OutlineTransparency then Settings.OutlineTransparency = data.OutlineTransparency end
        if data.FillTransparency then Settings.FillTransparency = data.FillTransparency end
        if data.UseOutline ~= nil then Settings.UseOutline = data.UseOutline end
        if data.UseFill ~= nil then Settings.UseFill = data.UseFill end
        if data.ShowNames ~= nil then Settings.ShowNames = data.ShowNames end
        if data.NameSize then Settings.NameSize = data.NameSize end
        if data.NameColor then Settings.NameColor = data.NameColor end
        if data.NameOutline ~= nil then Settings.NameOutline = data.NameOutline end
        if data.SmartAiming ~= nil then Settings.SmartAiming = data.SmartAiming end
        if data.RandomAiming ~= nil then Settings.RandomAiming = data.RandomAiming end
        if data.FieldOfView then Settings.FieldOfView = math.clamp(data.FieldOfView, 1, 120) end
        if data.FOVLoopEnabled ~= nil then Settings.FOVLoopEnabled = data.FOVLoopEnabled end
        if data.MenuWidth then Settings.MenuWidth = math.clamp(data.MenuWidth, 200, 800) end
        if data.MenuHeight then Settings.MenuHeight = math.clamp(data.MenuHeight, 300, 800) end
        if data.MenuTransparency then Settings.MenuTransparency = math.clamp(data.MenuTransparency, 0, 1) end
        if data.MenuColor then Settings.MenuColor = data.MenuColor end
        if data.IconSize then Settings.IconSize = math.clamp(data.IconSize, 50, 150) end
        if data.TriggerBot ~= nil then Settings.TriggerBot = data.TriggerBot end
        if data.TriggerBotRange then Settings.TriggerBotRange = data.TriggerBotRange end
        if data.TriggerBotDelay then Settings.TriggerBotDelay = data.TriggerBotDelay end
        if data.TriggerBotTimeout then Settings.TriggerBotTimeout = data.TriggerBotTimeout end
        if data.TriggerBotDisableAimlock ~= nil then Settings.TriggerBotDisableAimlock = data.TriggerBotDisableAimlock end
        if data.NotificationsEnabled ~= nil then Settings.NotificationsEnabled = data.NotificationsEnabled end
        if data.NotificationDuration then Settings.NotificationDuration = data.NotificationDuration end
    end
    
    -- Настройка FOV
    if Settings.FOVLoopEnabled then
        if fovConnection then fovConnection:Disconnect() end
        fovConnection = Camera:GetPropertyChangedSignal("FieldOfView"):Connect(function()
            if Camera.FieldOfView ~= Settings.FieldOfView then
                Camera.FieldOfView = Settings.FieldOfView
            end
        end)
        Camera.FieldOfView = Settings.FieldOfView
    end
end

-- Сохранение выбранных игроков
local function saveSelectedPlayers()
    local data = {}
    for _, player in pairs(selectedPlayers) do
        if type(player) == "table" and player.Pending then
            table.insert(data, player)
        elseif type(player) == "userdata" then
            table.insert(data, {Name = player.Name, UserId = player.UserId, Pending = false})
        end
    end
    pcall(function()
        writefile("AimLock_Selected.txt", HttpService:JSONEncode(data))
    end)
end

local function loadSelectedPlayers()
    local success, data = pcall(function()
        return HttpService:JSONDecode(readfile("AimLock_Selected.txt"))
    end)
    
    if success and type(data) == "table" then
        selectedPlayers = {}
        for _, saved in pairs(data) do
            if saved.Pending then
                table.insert(selectedPlayers, saved)
            else
                local player = Players:FindFirstChild(saved.Name)
                if player then
                    table.insert(selectedPlayers, player)
                else
                    table.insert(selectedPlayers, {Name = saved.Name, UserId = saved.UserId, Pending = true})
                end
            end
        end
    end
end

local function isPendingPlayer(entry)
    return type(entry) == "table" and entry.Pending
end

-- ========== ТОЧКИ ПРИЦЕЛА ==========

local function updateAllDotSizes()
    for _, dot in pairs(aimDots) do
        if dot then
            dot.Size = Vector2.new(Settings.DotSize, Settings.DotSize)
        end
    end
end

local function createAimDot(player)
    if aimDots[player] then 
        pcall(function() aimDots[player]:Remove() end)
        aimDots[player] = nil
    end
    
    local dot = Drawing.new("Square")
    dot.Visible = false
    dot.Size = Vector2.new(Settings.DotSize, Settings.DotSize)
    dot.Color = rgbToColor3(Settings.HighlightColor)
    dot.Filled = true
    dot.Transparency = Settings.DotTransparency
    dot.ZIndex = 999
    aimDots[player] = dot
    return dot
end

local function createNameLabel(player)
    if nameLabels[player] then 
        pcall(function() nameLabels[player]:Remove() end)
        nameLabels[player] = nil
    end
    
    local label = Drawing.new("Text")
    label.Visible = false
    label.Text = player.DisplayName or player.Name
    label.Color = rgbToColor3(Settings.NameColor)
    label.Size = Settings.NameSize
    label.Font = 2
    label.Center = true
    label.Outline = Settings.NameOutline
    label.OutlineColor = Color3.new(0, 0, 0)
    label.ZIndex = 1000
    nameLabels[player] = label
    return label
end

local function updateAimDot(player)
    if not player or isPendingPlayer(player) then return end
    if not player.Character then 
        -- Если персонажа нет, прячем точку
        if aimDots[player] then
            aimDots[player].Visible = false
        end
        return 
    end
    
    local dot = aimDots[player]
    if not dot then
        dot = createAimDot(player)
    end
    
    local targetPart = getTargetPart(player.Character)
    
    if targetPart then
        local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
        if onScreen then
            local offset = math.floor(Settings.DotSize / 2)
            dot.Position = Vector2.new(screenPos.X - offset, screenPos.Y - offset)
            dot.Visible = true
            dot.Color = (player == currentTarget and aimLockEnabled) and rgbToColor3(Settings.CurrentTargetColor) or rgbToColor3(Settings.HighlightColor)
            dot.Transparency = Settings.DotTransparency
            dot.Size = Vector2.new(Settings.DotSize, Settings.DotSize)
        else
            dot.Visible = false
        end
    else
        dot.Visible = false
    end
end

local function updateNameLabels()
    for player, label in pairs(nameLabels) do
        if Settings.ShowNames and player and player.Character and not isPendingPlayer(player) then
            local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
            local rootPart = getTargetPart(player.Character)
            
            if humanoid and humanoid.Health > 0 and rootPart then
                local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position + Vector3.new(0, 3, 0))
                if onScreen then
                    label.Position = Vector2.new(screenPos.X, screenPos.Y - 30)
                    label.Visible = true
                    label.Text = player.DisplayName or player.Name
                    label.Color = rgbToColor3(Settings.NameColor)
                    label.Size = Settings.NameSize
                    label.Outline = Settings.NameOutline
                else
                    label.Visible = false
                end
            else
                label.Visible = false
            end
        else
            if label then
                label.Visible = false
            end
        end
    end
end

local function removeAimDot(player)
    if aimDots[player] then
        pcall(function() aimDots[player]:Remove() end)
        aimDots[player] = nil
    end
    if nameLabels[player] then
        pcall(function() nameLabels[player]:Remove() end)
        nameLabels[player] = nil
    end
end

-- ========== ОБНОВЛЕНИЕ СПИСКА ИГРОКОВ ==========

local function refreshPlayerList()
    if not scrollingFrame then return end
    
    for _, v in pairs(scrollingFrame:GetChildren()) do
        if v:IsA("ImageButton") then v:Destroy() end
    end
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local isSelected = false
            for _, selected in pairs(selectedPlayers) do
                if selected == player then isSelected = true; break end
            end
            
            local btn = Instance.new("ImageButton")
            btn.Name = "Player_" .. player.Name
            btn.Size = UDim2.new(0, Settings.IconSize, 0, Settings.IconSize + 10)
            btn.BackgroundColor3 = isSelected and rgbToColor3(Settings.HighlightColor) or Color3.fromRGB(35, 35, 35)
            btn.BackgroundTransparency = 0.2
            btn.BorderSizePixel = 0
            btn.ClipsDescendants = true
            btn.Parent = scrollingFrame
            btn.Image = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. player.UserId .. "&width=150&height=150&format=png"
            
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 8)
            corner.Parent = btn
            
            local name = Instance.new("TextLabel")
            name.Size = UDim2.new(1, 0, 0, 18)
            name.Position = UDim2.new(0, 0, 1, -18)
            name.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            name.BackgroundTransparency = 0.4
            name.Text = player.DisplayName or player.Name
            name.TextColor3 = Color3.fromRGB(255, 255, 255)
            name.TextSize = 10
            name.Font = Enum.Font.GothamBold
            name.TextTruncate = Enum.TextTruncate.AtEnd
            name.Parent = btn
            
            if isSelected then
                local ind = Instance.new("Frame")
                ind.Size = UDim2.new(0, 8, 0, 8)
                ind.Position = UDim2.new(1, -12, 0, 4)
                ind.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
                ind.BorderSizePixel = 0
                ind.Parent = btn
                local indCorner = Instance.new("UICorner")
                indCorner.CornerRadius = UDim.new(1, 0)
                indCorner.Parent = ind
            end
            
            btn.MouseButton1Click:Connect(function()
                local index = nil
                for i, p in pairs(selectedPlayers) do
                    if p == player then index = i; break end
                end
                
                if index then
                    table.remove(selectedPlayers, index)
                    removeAimDot(player)
                    showNotification("Удалён: " .. (player.DisplayName or player.Name))
                else
                    table.insert(selectedPlayers, player)
                    createAimDot(player)
                    createNameLabel(player)
                    showNotification("Добавлен: " .. (player.DisplayName or player.Name))
                end
                
                saveSelectedPlayers()
                refreshPlayerList()
            end)
        end
    end
    
    task.wait()
    if gridLayout then
        gridLayout.CellSize = UDim2.new(0, Settings.IconSize, 0, Settings.IconSize + 10)
        scrollingFrame.CanvasSize = UDim2.new(0, 0, 0, gridLayout.AbsoluteContentSize.Y + 10)
    end
end

-- ========== СОЗДАНИЕ GUI ==========

local function createGUI()
    local playerGui = LocalPlayer:WaitForChild("PlayerGui")
    if playerGui:FindFirstChild("AimLockMenu") then playerGui.AimLockMenu:Destroy() end

    gui = Instance.new("ScreenGui")
    gui.Name = "AimLockMenu"
    gui.ResetOnSpawn = false
    gui.Parent = playerGui

    frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, Settings.MenuWidth, 0, Settings.MenuHeight)
    frame.Position = UDim2.new(1, -(Settings.MenuWidth + 10), 0.5, -Settings.MenuHeight/2)
    frame.BackgroundColor3 = rgbToColor3(Settings.MenuColor)
    frame.BackgroundTransparency = Settings.MenuTransparency
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Visible = menuVisible
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    -- Ресайз-хэндл
    local resizeHandle = Instance.new("TextButton")
    resizeHandle.Size = UDim2.new(0, 10, 0, 10)
    resizeHandle.Position = UDim2.new(1, -10, 1, -10)
    resizeHandle.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
    resizeHandle.BackgroundTransparency = 0.5
    resizeHandle.Text = ""
    resizeHandle.Parent = frame
    
    local dragging = false
    local startPos, startSize
    
    resizeHandle.MouseButton1Down:Connect(function()
        dragging = true
        startPos = UserInputService:GetMouseLocation()
        startSize = Vector2.new(frame.AbsoluteSize.X, frame.AbsoluteSize.Y)
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local mousePos = UserInputService:GetMouseLocation()
            local delta = mousePos - startPos
            local newWidth = math.clamp(startSize.X + delta.X, 200, 800)
            local newHeight = math.clamp(startSize.Y + delta.Y, 300, 800)
            frame.Size = UDim2.new(0, newWidth, 0, newHeight)
            Settings.MenuWidth = newWidth
            Settings.MenuHeight = newHeight
            saveSettings()
            if gridLayout then
                refreshPlayerList()
            end
        end
    end)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -60, 0, 35)
    title.Position = UDim2.new(0, 10, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "AIM LOCK V14.0"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 16
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = frame

    local settingsBtn = Instance.new("TextButton")
    settingsBtn.Size = UDim2.new(0, 30, 0, 30)
    settingsBtn.Position = UDim2.new(1, -70, 0, 2)
    settingsBtn.BackgroundTransparency = 1
    settingsBtn.Text = "⚙"
    settingsBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
    settingsBtn.TextSize = 20
    settingsBtn.Font = Enum.Font.GothamBold
    settingsBtn.Parent = frame

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -35, 0, 2)
    closeBtn.BackgroundTransparency = 1
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.Parent = frame

    closeBtn.MouseButton1Click:Connect(function()
        menuVisible = false
        frame.Visible = false
    end)

    mainPage = Instance.new("Frame")
    mainPage.Size = UDim2.new(1, -20, 1, -60)
    mainPage.Position = UDim2.new(0, 10, 0, 40)
    mainPage.BackgroundTransparency = 1
    mainPage.Visible = true
    mainPage.Parent = frame

    statusLabel = Instance.new("TextLabel")
    statusLabel.Size = UDim2.new(1, 0, 0, 25)
    statusLabel.Position = UDim2.new(0, 0, 0, 0)
    statusLabel.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    statusLabel.BackgroundTransparency = 0.3
    statusLabel.Text = "AIM: OFF | Цель: None | Выбрано: 0"
    statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    statusLabel.TextSize = 13
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.Parent = mainPage

    local statusCorner = Instance.new("UICorner")
    statusCorner.CornerRadius = UDim.new(0, 4)
    statusCorner.Parent = statusLabel

    scrollingFrame = Instance.new("ScrollingFrame")
    scrollingFrame.Position = UDim2.new(0, 0, 0, 30)
    scrollingFrame.Size = UDim2.new(1, 0, 1, -60)
    scrollingFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    scrollingFrame.BackgroundTransparency = 0.5
    scrollingFrame.ScrollBarThickness = 4
    scrollingFrame.BorderSizePixel = 0
    scrollingFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollingFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollingFrame.Parent = mainPage

    gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.new(0, Settings.IconSize, 0, Settings.IconSize + 10)
    gridLayout.CellPadding = UDim2.new(0, 5, 0, 5)
    gridLayout.FillDirection = Enum.FillDirection.Horizontal
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
    gridLayout.Parent = scrollingFrame

    -- СТРАНИЦА НАСТРОЕК
    settingsPage = Instance.new("ScrollingFrame")
    settingsPage.Size = UDim2.new(1, -20, 1, -60)
    settingsPage.Position = UDim2.new(0, 10, 0, 40)
    settingsPage.BackgroundTransparency = 1
    settingsPage.ScrollBarThickness = 4
    settingsPage.CanvasSize = UDim2.new(0, 0, 0, 0)
    settingsPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
    settingsPage.Visible = false
    settingsPage.Parent = frame

    local settingsLayout = Instance.new("UIListLayout")
    settingsLayout.Padding = UDim.new(0, 5)
    settingsLayout.SortOrder = Enum.SortOrder.LayoutOrder
    settingsLayout.Parent = settingsPage

    -- Функции создания элементов GUI
    local function addHeader(text)
        local h = Instance.new("TextLabel")
        h.Size = UDim2.new(1, -10, 0, 25)
        h.BackgroundTransparency = 1
        h.Text = text
        h.TextColor3 = Color3.fromRGB(255, 255, 255)
        h.TextSize = 14
        h.Font = Enum.Font.GothamBold
        h.TextXAlignment = Enum.TextXAlignment.Left
        h.Parent = settingsPage
        return h
    end

    local function addToggle(text, getter, setter)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -10, 0, 25)
        row.BackgroundTransparency = 1
        row.Parent = settingsPage

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0.7, 0, 1, 0)
        label.Position = UDim2.new(0, 5, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = Color3.fromRGB(200, 200, 200)
        label.TextSize = 13
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = row

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 20, 0, 20)
        btn.Position = UDim2.new(1, -25, 0.5, -10)
        btn.BackgroundColor3 = getter() and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(80, 80, 80)
        btn.Text = ""
        btn.Parent = row
        
        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 4)
        btnCorner.Parent = btn

        btn.MouseButton1Click:Connect(function()
            local new = not getter()
            setter(new)
            btn.BackgroundColor3 = new and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(80, 80, 80)
            saveSettings()
        end)
    end

    local function addSlider(text, minVal, maxVal, getter, setter, suffix, isFloat)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -10, 0, 45)
        row.BackgroundTransparency = 1
        row.Parent = settingsPage

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 0, 20)
        label.Position = UDim2.new(0, 5, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = text .. ": " .. (isFloat and string.format("%.2f", getter()) or getter()) .. (suffix or "")
        label.TextColor3 = Color3.fromRGB(200, 200, 200)
        label.TextSize = 12
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = row

        local sliderBg = Instance.new("Frame")
        sliderBg.Size = UDim2.new(1, -20, 0, 10)
        sliderBg.Position = UDim2.new(0, 10, 0, 25)
        sliderBg.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        sliderBg.BorderSizePixel = 0
        sliderBg.Parent = row
        
        local bgCorner = Instance.new("UICorner")
        bgCorner.CornerRadius = UDim.new(1, 0)
        bgCorner.Parent = sliderBg

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new((getter() - minVal) / (maxVal - minVal), 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
        fill.BorderSizePixel = 0
        fill.Parent = sliderBg
        
        local fillCorner = Instance.new("UICorner")
        fillCorner.CornerRadius = UDim.new(1, 0)
        fillCorner.Parent = fill

        local button = Instance.new("TextButton")
        button.Size = UDim2.new(0, 14, 0, 14)
        button.Position = UDim2.new((getter() - minVal) / (maxVal - minVal), -7, 0.5, -7)
        button.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        button.Text = ""
        button.Parent = sliderBg
        
        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(1, 0)
        btnCorner.Parent = button

        local dragging = false
        button.MouseButton1Down:Connect(function() dragging = true end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
        end)

        UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                local mousePos = UserInputService:GetMouseLocation()
                local sliderPos = sliderBg.AbsolutePosition
                local sliderSize = sliderBg.AbsoluteSize.X
                if sliderSize > 0 then
                    local relX = math.clamp(mousePos.X - sliderPos.X, 0, sliderSize)
                    local newVal = minVal + (relX / sliderSize) * (maxVal - minVal)
                    if not isFloat then newVal = math.floor(newVal + 0.5) end
                    newVal = math.clamp(newVal, minVal, maxVal)
                    
                    if math.abs(newVal - getter()) > (isFloat and 0.01 or 0.5) then
                        setter(newVal)
                        fill.Size = UDim2.new((newVal - minVal) / (maxVal - minVal), 0, 1, 0)
                        button.Position = UDim2.new((newVal - minVal) / (maxVal - minVal), -7, 0.5, -7)
                        label.Text = text .. ": " .. (isFloat and string.format("%.2f", newVal) or newVal) .. (suffix or "")
                        saveSettings()
                        
                        -- Обновляем размер точек
                        if text == "Размер точки" then
                            updateAllDotSizes()
                        end
                    end
                end
            end
        end)
    end

    local function addNumberInput(text, getter, setter, suffix)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -10, 0, 35)
        row.BackgroundTransparency = 1
        row.Parent = settingsPage

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0.5, 0, 1, 0)
        label.Position = UDim2.new(0, 5, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = Color3.fromRGB(200, 200, 200)
        label.TextSize = 12
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = row

        local input = Instance.new("TextBox")
        input.Size = UDim2.new(0.4, -10, 0, 25)
        input.Position = UDim2.new(0.6, 0, 0.5, -12.5)
        input.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
        input.TextColor3 = Color3.fromRGB(255, 255, 255)
        input.PlaceholderColor3 = Color3.fromRGB(100, 100, 100)
        input.Text = tostring(getter())
        input.Font = Enum.Font.Gotham
        input.TextSize = 12
        input.Parent = row
        
        local inputCorner = Instance.new("UICorner")
        inputCorner.CornerRadius = UDim.new(0, 4)
        inputCorner.Parent = input

        input.FocusLost:Connect(function()
            local val = tonumber(input.Text)
            if val then
                if text == "Дальность Триггера" then
                    val = math.max(0, val)
                else
                    val = math.max(0, val)
                end
                setter(val)
                input.Text = tostring(val)
                saveSettings()
            else
                input.Text = tostring(getter())
            end
        end)
    end

    local function addRGBInput(text, colorSetting)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -10, 0, 60)
        row.BackgroundTransparency = 1
        row.Parent = settingsPage

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 0, 20)
        label.Position = UDim2.new(0, 5, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = Color3.fromRGB(200, 200, 200)
        label.TextSize = 12
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = row

        local preview = Instance.new("Frame")
        preview.Size = UDim2.new(0, 20, 0, 20)
        preview.Position = UDim2.new(1, -30, 0, 0)
        preview.BackgroundColor3 = rgbToColor3(colorSetting)
        preview.Parent = row
        
        local previewCorner = Instance.new("UICorner")
        previewCorner.CornerRadius = UDim.new(0, 4)
        previewCorner.Parent = preview

        local input = Instance.new("TextBox")
        input.Size = UDim2.new(1, -20, 0, 25)
        input.Position = UDim2.new(0, 10, 0, 25)
        input.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
        input.TextColor3 = Color3.fromRGB(255, 255, 255)
        input.PlaceholderColor3 = Color3.fromRGB(100, 100, 100)
        input.PlaceholderText = "255;255;255"
        input.Text = formatRGB(colorSetting)
        input.Font = Enum.Font.Gotham
        input.TextSize = 12
        input.Parent = row
        
        local inputCorner = Instance.new("UICorner")
        inputCorner.CornerRadius = UDim.new(0, 4)
        inputCorner.Parent = input

        input.FocusLost:Connect(function()
            local newColor = parseRGB(input.Text)
            for i=1,3 do colorSetting[i] = newColor[i] end
            preview.BackgroundColor3 = rgbToColor3(colorSetting)
            saveSettings()
        end)
    end

    -- ЗАПОЛНЕНИЕ НАСТРОЕК
    addHeader("ОСНОВНЫЕ")
    addToggle("Loop FOV", function() return Settings.FOVLoopEnabled end, function(v) Settings.FOVLoopEnabled = v; setupFOVLoop() end)
    addSlider("FOV", 1, 120, function() return Settings.FieldOfView end, function(v) Settings.FieldOfView = v; if Settings.FOVLoopEnabled then Camera.FieldOfView = v end; saveSettings() end, "°")
    addSlider("Чувствительность", 0.1, 1, function() return Settings.AimSensitivity end, function(v) Settings.AimSensitivity = v end, "", true)
    addSlider("Размер иконок", 50, 150, function() return Settings.IconSize end, function(v) Settings.IconSize = v; refreshPlayerList() end, "px")
    addSlider("Прозрачность меню", 0, 1, function() return Settings.MenuTransparency end, function(v) Settings.MenuTransparency = v; frame.BackgroundTransparency = v end, "", true)
    
    addHeader("ВИЗУАЛ")
    addToggle("Показывать имена", function() return Settings.ShowNames end, function(v) Settings.ShowNames = v end)
    addToggle("Обводка имён", function() return Settings.NameOutline end, function(v) Settings.NameOutline = v end)
    addSlider("Размер имён", 8, 20, function() return Settings.NameSize end, function(v) Settings.NameSize = v end, "px")
    addRGBInput("Цвет имён", Settings.NameColor)
    addSlider("Размер точки", Settings.DotMinSize, Settings.DotMaxSize, function() return Settings.DotSize end, function(v) Settings.DotSize = v; updateAllDotSizes() end, "px")
    addSlider("Прозрачность точки", 0, 1, function() return Settings.DotTransparency end, function(v) Settings.DotTransparency = v end, "", true)
    addRGBInput("Цвет точки (выбранные)", Settings.HighlightColor)
    addRGBInput("Цвет точки (цель)", Settings.CurrentTargetColor)
    
    addHeader("HIGHLIGHT")
    addToggle("Использовать обводку", function() return Settings.UseOutline end, function(v) Settings.UseOutline = v end)
    addToggle("Использовать заливку", function() return Settings.UseFill end, function(v) Settings.UseFill = v end)
    addRGBInput("Цвет обводки", Settings.OutlineColor)
    addRGBInput("Цвет заливки", Settings.FillColor)
    addSlider("Прозрачность обводки", 0, 1, function() return Settings.OutlineTransparency end, function(v) Settings.OutlineTransparency = v end, "", true)
    addSlider("Прозрачность заливки", 0, 1, function() return Settings.FillTransparency end, function(v) Settings.FillTransparency = v end, "", true)
    
    addHeader("РЕЖИМЫ ПРИЦЕЛИВАНИЯ")
    addToggle("Умное прицеливание", function() return Settings.SmartAiming end, function(v) Settings.SmartAiming = v end)
    addToggle("Рандомные части тела", function() return Settings.RandomAiming end, function(v) Settings.RandomAiming = v end)
    
    addHeader("TRIGGER BOT")
    addToggle("Trigger Bot", function() return Settings.TriggerBot end, function(v) Settings.TriggerBot = v end)
    addNumberInput("Дальность (студы, 0=беск)", function() return Settings.TriggerBotRange end, function(v) Settings.TriggerBotRange = v end, " studs")
    addNumberInput("Задержка выстрела (сек)", function() return Settings.TriggerBotDelay end, function(v) Settings.TriggerBotDelay = v end, " сек")
    addNumberInput("Таймаут отключения (сек)", function() return Settings.TriggerBotTimeout end, function(v) Settings.TriggerBotTimeout = v end, " сек")
    addToggle("Отключать аим после выстрела", function() return Settings.TriggerBotDisableAimlock end, function(v) Settings.TriggerBotDisableAimlock = v end)
    
    addHeader("УВЕДОМЛЕНИЯ")
    addToggle("Включить уведомления", function() return Settings.NotificationsEnabled end, function(v) Settings.NotificationsEnabled = v end)
    addNumberInput("Длительность (сек)", function() return Settings.NotificationDuration end, function(v) Settings.NotificationDuration = v end, " сек")

    -- Кнопка назад
    local backBtn = Instance.new("TextButton")
    backBtn.Size = UDim2.new(0.5, -10, 0, 30)
    backBtn.Position = UDim2.new(0.25, 0, 0, 0)
    backBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    backBtn.Text = "← Назад"
    backBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    backBtn.TextSize = 14
    backBtn.Font = Enum.Font.Gotham
    backBtn.Parent = settingsPage
    
    local backCorner = Instance.new("UICorner")
    backCorner.CornerRadius = UDim.new(0, 4)
    backCorner.Parent = backBtn

    backBtn.MouseButton1Click:Connect(function()
        settingsPage.Visible = false
        mainPage.Visible = true
        settingsVisible = false
    end)

    settingsBtn.MouseButton1Click:Connect(function()
        if settingsVisible then
            settingsPage.Visible = false
            mainPage.Visible = true
            settingsVisible = false
        else
            mainPage.Visible = false
            settingsPage.Visible = true
            settingsVisible = true
        end
    end)

    print("GUI создан")
end

-- ========== НАСТРОЙКА FOV ==========
local function setupFOVLoop()
    if fovConnection then fovConnection:Disconnect() end
    if Settings.FOVLoopEnabled then
        fovConnection = Camera:GetPropertyChangedSignal("FieldOfView"):Connect(function()
            if Camera.FieldOfView ~= Settings.FieldOfView then
                Camera.FieldOfView = Settings.FieldOfView
            end
        end)
        Camera.FieldOfView = Settings.FieldOfView
    end
end

-- ========== ОБРАБОТЧИКИ КЛАВИШ ==========

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    
    if input.KeyCode == Settings.MenuKey then
        menuVisible = not menuVisible
        frame.Visible = menuVisible
        if menuVisible then refreshPlayerList() end
    end
    
    if input.KeyCode == Settings.AimLockKey then
        aimLockEnabled = not aimLockEnabled
        
        if aimLockEnabled then
            currentTarget = getClosestTarget()
            if currentTarget then
                showNotification("Аимлок включён: " .. (currentTarget.DisplayName or currentTarget.Name))
                -- Запускаем таймер для Trigger Bot
                if Settings.TriggerBot then
                    startTriggerBotTimer()
                end
            else
                aimLockEnabled = false
                showNotification("Нет целей для фиксации")
            end
        else
            currentTarget = nil
            if triggerBotTimer then
                triggerBotTimer:Disconnect()
                triggerBotTimer = nil
            end
            showNotification("Аимлок выключен")
        end
    end
end)

-- ========== СОБЫТИЯ ИГРОКОВ ==========

Players.PlayerAdded:Connect(function(player)
    task.wait(0.1)
    for _, entry in pairs(selectedPlayers) do
        if isPendingPlayer(entry) and entry.UserId == player.UserId then
            showNotification("Игрок зашёл: " .. (player.DisplayName or player.Name))
            break
        end
    end
    refreshPlayerList()
end)

Players.PlayerRemoving:Connect(function(player)
    -- Удаляем точку игрока при выходе
    removeAimDot(player)
    if currentTarget == player then
        currentTarget = nil
    end
    refreshPlayerList()
end)

-- Пересоздаём точки при появлении персонажа
for _, player in pairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        player.CharacterAdded:Connect(function()
            task.wait(0.5)
            for _, selected in pairs(selectedPlayers) do
                if selected == player then
                    createAimDot(player)
                    createNameLabel(player)
                    break
                end
            end
        end)
    end
end

-- ========== ОСНОВНОЙ ЦИКЛ ==========

RunService.RenderStepped:Connect(function()
    -- Обновляем точки для выбранных игроков
    for _, player in pairs(selectedPlayers) do
        if not isPendingPlayer(player) then
            updateAimDot(player)
        end
    end
    
    -- Обновляем имена
    updateNameLabels()
    
    -- Аимлок
    if aimLockEnabled then
        if currentTarget then
            if isPlayerAlive(currentTarget) then
                aimAtTarget(currentTarget)
                
                -- Trigger Bot
                if Settings.TriggerBot then
                    handleTriggerBot()
                end
            else
                -- Цель мертва, ищем новую, но продолжаем наводиться на старую
                local newTarget = getClosestTarget()
                if newTarget then
                    currentTarget = newTarget
                    showNotification("Новая цель: " .. (currentTarget.DisplayName or currentTarget.Name))
                end
            end
        else
            currentTarget = getClosestTarget()
        end
    end
    
    -- Обновляем статус
    if statusLabel then
        local targetName = "None"
        if currentTarget then targetName = currentTarget.DisplayName or currentTarget.Name end
        statusLabel.Text = string.format("AIM: %s | Цель: %s | Выбрано: %d", 
            aimLockEnabled and "ON" or "OFF", targetName, #selectedPlayers)
    end
end)

-- ========== ЗАПУСК ==========
pcall(function()
    loadSettings()
    loadSelectedPlayers()
    createGUI()
    refreshPlayerList()
    setupFOVLoop()
    
    -- Создаём точки для выбранных игроков
    for _, player in pairs(selectedPlayers) do
        if not isPendingPlayer(player) then
            createAimDot(player)
            createNameLabel(player)
        end
    end
end)

print("=== AIM LOCK V14.0 ЗАГРУЖЕН ===")
print("X - открыть/закрыть меню")
print("Q - включить/выключить аимлок")
print("⚙ - открыть/закрыть настройки")
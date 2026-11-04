-- Universal AimLock v15 — финальная версия с выбором места наводки
-- Добавлена вкладка "Место наводки" с выбором частей тела R6
-- При включении AimLock цель фиксируется, а место наводки выбирается случайно из выбранных частей

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ========== НАСТРОЙКИ ==========
local Settings = {
    AimLockKey = Enum.KeyCode.Q,
    MenuKey = Enum.KeyCode.X,
    DotSize = 4,
    DotMinSize = 0,
    DotMaxSize = 10,
    OutlineColor = {255, 255, 255},
    FillColor = {255, 255, 255},
    HighlightColor = {255, 255, 255},
    CurrentTargetColor = {255, 255, 255},
    OutlineTransparency = 0.4,
    FillTransparency = 0.3,
    UseOutline = true,
    UseFill = true,
    FieldOfView = 120,
    FOVEnabled = true,
    DefaultFOV = 70,
    AimSmoothingEnabled = false,
    AimSmoothing = 0.5,
    CustomKeys = {
        AimLockKey = "Q",
        MenuKey = "X"
    },
    -- Выбранная часть тела (одиночная)
    AimPart = "Torso"
}

-- ========== ПЕРЕМЕННЫЕ ==========
local aimLockEnabled = false
local menuVisible = true
local selectedPlayers = {}
local currentTarget = nil
local currentAimPart = nil   -- текущая часть для наводки
local aimDots = {}
local scriptActive = true

local renderConnection = nil
local inputConnections = {}
local characterAddedConnections = {}
local colorPreviews = {}

local updatePlayerList
local updateSelectedInfo

-- ========== ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ==========
local function rgbToColor3(rgbTable)
    return Color3.new(rgbTable[1]/255, rgbTable[2]/255, rgbTable[3]/255)
end

local function color3ToRgb(color3)
    return {math.round(color3.R * 255), math.round(color3.G * 255), math.round(color3.B * 255)}
end

-- ========== СОХРАНЕНИЕ ==========
local function saveSettings()
    local data = {
        DotSize = Settings.DotSize,
        OutlineColor = Settings.OutlineColor,
        FillColor = Settings.FillColor,
        HighlightColor = Settings.HighlightColor,
        CurrentTargetColor = Settings.CurrentTargetColor,
        OutlineTransparency = Settings.OutlineTransparency,
        FillTransparency = Settings.FillTransparency,
        UseOutline = Settings.UseOutline,
        UseFill = Settings.UseFill,
        FieldOfView = Settings.FieldOfView,
        FOVEnabled = Settings.FOVEnabled,
        DefaultFOV = Settings.DefaultFOV,
        AimSmoothingEnabled = Settings.AimSmoothingEnabled,
        AimSmoothing = Settings.AimSmoothing,
        CustomKeys = Settings.CustomKeys,
        AimPart = Settings.AimPart
    }
    pcall(function()
        if writefile then
            writefile("AimLock_Settings_v2.txt", HttpService:JSONEncode(data))
        end
    end)
end

local function loadSettings()
    local success, data = pcall(function()
        if readfile then
            return HttpService:JSONDecode(readfile("AimLock_Settings_v2.txt"))
        end
    end)
    if success and type(data) == "table" then
        if data.DotSize then Settings.DotSize = math.clamp(data.DotSize, 0, 10) end
        if data.OutlineColor then Settings.OutlineColor = data.OutlineColor end
        if data.FillColor then Settings.FillColor = data.FillColor end
        if data.HighlightColor then Settings.HighlightColor = data.HighlightColor end
        if data.CurrentTargetColor then Settings.CurrentTargetColor = data.CurrentTargetColor end
        if data.OutlineTransparency then Settings.OutlineTransparency = data.OutlineTransparency end
        if data.FillTransparency then Settings.FillTransparency = data.FillTransparency end
        if data.UseOutline ~= nil then Settings.UseOutline = data.UseOutline end
        if data.UseFill ~= nil then Settings.UseFill = data.UseFill end
        if data.FieldOfView then Settings.FieldOfView = math.clamp(data.FieldOfView, 60, 120) end
        if data.FOVEnabled ~= nil then Settings.FOVEnabled = data.FOVEnabled end
        if data.DefaultFOV then Settings.DefaultFOV = data.DefaultFOV end
        if data.AimSmoothingEnabled ~= nil then Settings.AimSmoothingEnabled = data.AimSmoothingEnabled end
        if data.AimSmoothing then Settings.AimSmoothing = math.clamp(data.AimSmoothing, 0, 1) end
        if data.CustomKeys and type(data.CustomKeys) == "table" then
            Settings.CustomKeys = data.CustomKeys
            Settings.AimLockKey = Enum.KeyCode[data.CustomKeys.AimLockKey] or Enum.KeyCode.Q
            Settings.MenuKey = Enum.KeyCode[data.CustomKeys.MenuKey] or Enum.KeyCode.X
        end
        if data.AimPart and type(data.AimPart) == "string" then
            Settings.AimPart = data.AimPart
        end
    end
end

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
        if writefile then
            writefile("AimLock_Selected.txt", HttpService:JSONEncode(data))
        end
    end)
end

local function loadSelectedPlayers()
    local success, data = pcall(function()
        if readfile then
            return HttpService:JSONDecode(readfile("AimLock_Selected.txt"))
        end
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

local function resolvePendingPlayers()
    for i, entry in pairs(selectedPlayers) do
        if isPendingPlayer(entry) then
            for _, player in pairs(Players:GetPlayers()) do
                if player.UserId == entry.UserId then
                    selectedPlayers[i] = player
                    break
                end
            end
        end
    end
end

-- ========== ХАЙЛАЙТ ==========
local function updatePlayerHighlight(player)
    if not scriptActive then return end
    if not player or not player.Character then return end
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end

    local highlight = player.Character:FindFirstChildOfClass("Highlight")
    if not highlight then
        highlight = Instance.new("Highlight")
        highlight.Parent = player.Character
    end

    highlight.OutlineColor = rgbToColor3(Settings.OutlineColor)
    highlight.FillColor = rgbToColor3(Settings.FillColor)
    highlight.Enabled = (Settings.UseOutline or Settings.UseFill)
    highlight.OutlineTransparency = Settings.UseOutline and Settings.OutlineTransparency or 1
    highlight.FillTransparency = Settings.UseFill and Settings.FillTransparency or 1
end

local function removePlayerHighlight(player)
    if player and player.Character then
        local highlight = player.Character:FindFirstChildOfClass("Highlight")
        if highlight then highlight:Destroy() end
    end
end

local function refreshAllHighlights()
    for _, entry in pairs(selectedPlayers) do
        if not isPendingPlayer(entry) and entry ~= LocalPlayer then
            local humanoid = entry.Character and entry.Character:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health > 0 then
                updatePlayerHighlight(entry)
            else
                removePlayerHighlight(entry)
            end
        end
    end
end

-- ========== ОБНОВЛЕНИЕ ПРЕВЬЮ ЦВЕТОВ ==========
local function updateColorPreviews()
    if colorPreviews["Outline"] then
        colorPreviews["Outline"].BackgroundColor3 = rgbToColor3(Settings.OutlineColor)
    end
    if colorPreviews["Fill"] then
        colorPreviews["Fill"].BackgroundColor3 = rgbToColor3(Settings.FillColor)
    end
end

-- ========== ОБРАБОТЧИК РЕСПАВНА ==========
local function onCharacterAdded(player)
    if scriptActive and player and not isPendingPlayer(player) and player ~= LocalPlayer then
        local isSelected = false
        for _, p in pairs(selectedPlayers) do
            if p == player then
                isSelected = true
                break
            end
        end
        if isSelected then
            task.wait(0.1)
            updatePlayerHighlight(player)
        end
    end
end

local function setupCharacterAddedListener(player)
    if characterAddedConnections[player] then
        characterAddedConnections[player]:Disconnect()
        characterAddedConnections[player] = nil
    end
    local conn = player.CharacterAdded:Connect(onCharacterAdded)
    characterAddedConnections[player] = conn
    table.insert(inputConnections, conn)
end

-- ========== ТОЧКИ (Drawing) ==========
local function getDotOffset(size)
    return size <= 1 and 0 or math.floor(size / 2)
end

local function createAimDot(player)
    if not Drawing or not scriptActive then return nil end
    if aimDots[player] then return aimDots[player] end
    local dot = Drawing.new("Square")
    dot.Visible = false
    dot.Size = Vector2.new(Settings.DotSize, Settings.DotSize)
    dot.Color = rgbToColor3(Settings.HighlightColor)
    dot.Filled = true
    dot.Transparency = 1
    dot.ZIndex = 999
    aimDots[player] = dot
    return dot
end

local function updateAllDotSizes()
    for _, dot in pairs(aimDots) do
        if dot then dot.Size = Vector2.new(Settings.DotSize, Settings.DotSize) end
    end
end

local function updateAimDot(player)
    if not scriptActive then return end
    if not player or not player.Character then return end
    local dot = aimDots[player]
    if not dot then
        dot = createAimDot(player)
        if not dot then return end
    end

    local targetPart = player.Character:FindFirstChild("HumanoidRootPart") or
                       player.Character:FindFirstChild("Torso") or
                       player.Character:FindFirstChild("UpperTorso") or
                       player.Character:FindFirstChild("Head")
    if targetPart then
        local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
        if onScreen then
            local offset = getDotOffset(Settings.DotSize)
            dot.Position = Vector2.new(screenPos.X - offset, screenPos.Y - offset)
            dot.Visible = true
            dot.Color = (player == currentTarget and aimLockEnabled) and
                        rgbToColor3(Settings.CurrentTargetColor) or
                        rgbToColor3(Settings.HighlightColor)
        else
            dot.Visible = false
        end
    else
        dot.Visible = false
    end
end

local function removeAimDot(player)
    if aimDots[player] then
        pcall(function() aimDots[player]:Remove() end)
        aimDots[player] = nil
    end
end

-- ========== ОСНОВНАЯ ЛОГИКА ВЫБОРА ЦЕЛИ ==========
local function getTargetPart(character)
    return character:FindFirstChild("HumanoidRootPart") or
           character:FindFirstChild("Torso") or
           character:FindFirstChild("UpperTorso") or
           character:FindFirstChild("Head")
end

local function isPlayerAlive(player)
    if not player or not player.Character then return false end
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    return humanoid and humanoid.Health > 0
end

local function selectTarget()
    print("[AIM] selectTarget() вызвана")
    local selectedAlive = {}
    for _, entry in pairs(selectedPlayers) do
        if not isPendingPlayer(entry) and entry ~= LocalPlayer and isPlayerAlive(entry) then
            table.insert(selectedAlive, entry)
        end
    end

    local numSelected = #selectedAlive
    print("[AIM] Количество живых выбранных:", numSelected)
    local target = nil

    if numSelected == 1 then
        target = selectedAlive[1]
        print("[AIM] Сценарий 2: выбран 1 игрок ->", target.Name)
    elseif numSelected >= 2 then
        local localChar = LocalPlayer.Character
        local localHRP = localChar and getTargetPart(localChar)
        if localHRP then
            local localPos = localHRP.Position
            local closestDist = math.huge
            for _, player in pairs(selectedAlive) do
                local targetPart = getTargetPart(player.Character)
                if targetPart then
                    local dist = (localPos - targetPart.Position).Magnitude
                    if dist < closestDist then
                        closestDist = dist
                        target = player
                    end
                end
            end
        else
            target = selectedAlive[1]
            print("[AIM] Не найден HRP локального игрока, взят первый выбранный")
        end
        if target then print("[AIM] Сценарий 3: выбранных", numSelected, ", ближайший ->", target.Name) else print("[AIM] Сценарий 3: не удалось найти ближайшего") end
    else
        print("[AIM] Сценарий 1: никого не выбрано, ищем ближайшего из всех")
        local closestDistance = math.huge
        local closestPlayer = nil
        local localChar = LocalPlayer.Character
        local localHRP = localChar and getTargetPart(localChar)
        if localHRP then
            local localPos = localHRP.Position
            for _, player in pairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and isPlayerAlive(player) then
                    local targetPart = getTargetPart(player.Character)
                    if targetPart then
                        local dist = (localPos - targetPart.Position).Magnitude
                        if dist < closestDistance then
                            closestDistance = dist
                            closestPlayer = player
                        end
                    end
                end
            end
        else
            for _, player in pairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and isPlayerAlive(player) then
                    closestPlayer = player
                    break
                end
            end
            print("[AIM] Не найден HRP локального игрока, взят первый живой игрок")
        end
        target = closestPlayer
        if target then print("[AIM] Сценарий 1: ближайший противник ->", target.Name) else print("[AIM] Сценарий 1: противников не найдено") end
    end

    return target
end

local function getSelectedAimPart()
    return Settings.AimPart or "Torso"
end

local function updateAimPartForTarget()
    currentAimPart = getSelectedAimPart()
    print("[AIM] Выбрана часть тела для наводки:", currentAimPart)
end

local function captureTarget()
    print("[AIM] captureTarget() вызвана")
    local target = selectTarget()
    if target and isPlayerAlive(target) then
        currentTarget = target
        aimLockEnabled = true
        updateAimPartForTarget()
        statusValue.Text = "ВКЛ"
        statusValue.TextColor3 = colors.green
        print("[AIM] Цель захвачена и зафиксирована:", target.Name)
        return true
    else
        aimLockEnabled = false
        currentTarget = nil
        currentAimPart = nil
        statusValue.Text = "ВЫКЛ"
        statusValue.TextColor3 = colors.red
        print("[AIM] Не удалось захватить цель")
        return false
    end
end

local function aimAtTarget(target)
    if not scriptActive then return end
    if not target or not target.Character then return end

    local partName = currentAimPart or "Torso"
    local targetPart = target.Character:FindFirstChild(partName)
    if not targetPart then
        targetPart = target.Character:FindFirstChild("HumanoidRootPart") or
                     target.Character:FindFirstChild("Torso") or
                     target.Character:FindFirstChild("UpperTorso") or
                     target.Character:FindFirstChild("Head")
    end
    if not targetPart then return end

    local targetCFrame = CFrame.new(Camera.CFrame.Position, targetPart.Position)
    if not Settings.AimSmoothingEnabled then
        Camera.CFrame = targetCFrame
    else
        local smoothFactor = 1 - Settings.AimSmoothing * 0.85
        Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, smoothFactor)
    end
end

-- ========== GUI ==========
local playerGui = LocalPlayer:WaitForChild("PlayerGui", 5)
if not playerGui then return end

local oldGui = playerGui:FindFirstChild("AimLockMenu")
if oldGui then oldGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "AimLockMenu"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.DisplayOrder = 999
gui.Parent = playerGui

local function shutdownScript()
    if not scriptActive then return end
    scriptActive = false

    aimLockEnabled = false
    currentTarget = nil
    currentAimPart = nil

    for player, dot in pairs(aimDots) do
        pcall(function() dot:Remove() end)
    end
    aimDots = {}

    for _, entry in pairs(selectedPlayers) do
        if not isPendingPlayer(entry) then
            removePlayerHighlight(entry)
        end
    end

    for _, conn in pairs(characterAddedConnections) do
        conn:Disconnect()
    end
    characterAddedConnections = {}

    if renderConnection then
        renderConnection:Disconnect()
        renderConnection = nil
    end

    for _, conn in pairs(inputConnections) do
        conn:Disconnect()
    end
    inputConnections = {}

    gui:Destroy()
end

-- Цветовая палитра
local colors = {
    bg = Color3.fromRGB(16, 14, 26),
    panel = Color3.fromRGB(24, 20, 38),
    elementBg = Color3.fromRGB(32, 28, 52),
    elementHover = Color3.fromRGB(44, 38, 70),
    accent = Color3.fromRGB(150, 75, 255),
    accentBright = Color3.fromRGB(175, 105, 255),
    accentDark = Color3.fromRGB(80, 40, 140),
    text = Color3.fromRGB(245, 242, 255),
    textDim = Color3.fromRGB(160, 150, 190),
    border = Color3.fromRGB(85, 55, 145),
    borderBright = Color3.fromRGB(125, 85, 205),
    borderSubtle = Color3.fromRGB(48, 40, 75),
    green = Color3.fromRGB(50, 220, 130),
    red = Color3.fromRGB(245, 80, 95)
}

-- Главное окно
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.Size = UDim2.new(0, 320, 0, 470)
frame.Position = UDim2.new(0.5, -160, 0.5, -235)
frame.BackgroundColor3 = colors.bg
frame.BorderSizePixel = 1
frame.BorderColor3 = colors.border
frame.Active = true
frame.Draggable = true
frame.Visible = menuVisible
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 42)
titleBar.BackgroundColor3 = colors.panel
titleBar.BorderSizePixel = 0
titleBar.Parent = frame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 10)
titleCorner.Parent = titleBar

local line = Instance.new("Frame")
line.Size = UDim2.new(1, 0, 0, 1)
line.Position = UDim2.new(0, 0, 0, 42)
line.BackgroundColor3 = colors.border
line.BorderSizePixel = 0
line.Parent = frame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0.6, 0, 1, 0)
titleLabel.Position = UDim2.new(0, 14, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "AIM LOCK"
titleLabel.TextColor3 = colors.accentBright
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 15
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

-- Кнопки в шапке
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -34, 0.5, -14)
closeBtn.BackgroundColor3 = colors.elementBg
closeBtn.BackgroundTransparency = 0.3
closeBtn.Text = "×"
closeBtn.TextColor3 = colors.red
closeBtn.TextSize = 20
closeBtn.Font = Enum.Font.GothamBold
closeBtn.BorderSizePixel = 1
closeBtn.BorderColor3 = colors.border
closeBtn.AutoButtonColor = false
closeBtn.Parent = titleBar

local cBtnCorner = Instance.new("UICorner")
cBtnCorner.CornerRadius = UDim.new(0, 6)
cBtnCorner.Parent = closeBtn
closeBtn.MouseButton1Click:Connect(shutdownScript)

local settingsBtn = Instance.new("TextButton")
settingsBtn.Size = UDim2.new(0, 28, 0, 28)
settingsBtn.Position = UDim2.new(1, -68, 0.5, -14)
settingsBtn.BackgroundColor3 = colors.elementBg
settingsBtn.BackgroundTransparency = 0.3
settingsBtn.Text = "⚙"
settingsBtn.TextColor3 = colors.accentBright
settingsBtn.TextSize = 18
settingsBtn.Font = Enum.Font.GothamBold
settingsBtn.BorderSizePixel = 1
settingsBtn.BorderColor3 = colors.border
settingsBtn.AutoButtonColor = false
settingsBtn.Parent = titleBar

local sBtnCorner = Instance.new("UICorner")
sBtnCorner.CornerRadius = UDim.new(0, 6)
sBtnCorner.Parent = settingsBtn

local contentContainer = Instance.new("Frame")
contentContainer.Name = "ContentContainer"
contentContainer.Size = UDim2.new(1, 0, 1, -43)
contentContainer.Position = UDim2.new(0, 0, 0, 43)
contentContainer.BackgroundTransparency = 1
contentContainer.ClipsDescendants = true
contentContainer.Parent = frame

local mainContent = Instance.new("Frame")
mainContent.Name = "MainContent"
mainContent.Size = UDim2.new(1, 0, 1, 0)
mainContent.BackgroundTransparency = 1
mainContent.Parent = contentContainer

-- Статус
local statusFrame = Instance.new("Frame")
statusFrame.Size = UDim2.new(1, -24, 0, 32)
statusFrame.Position = UDim2.new(0, 12, 0, 10)
statusFrame.BackgroundColor3 = colors.panel
statusFrame.BorderSizePixel = 1
statusFrame.BorderColor3 = colors.borderSubtle
statusFrame.Parent = mainContent

local statusCorner = Instance.new("UICorner")
statusCorner.CornerRadius = UDim.new(0, 6)
statusCorner.Parent = statusFrame

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(0.5, 0, 1, 0)
statusLabel.Position = UDim2.new(0, 10, 0, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Статус AimLock:"
statusLabel.TextColor3 = colors.textDim
statusLabel.TextSize = 12
statusLabel.Font = Enum.Font.GothamMedium
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = statusFrame

local statusValue = Instance.new("TextLabel")
statusValue.Size = UDim2.new(0.5, -10, 1, 0)
statusValue.Position = UDim2.new(0.5, 0, 0, 0)
statusValue.BackgroundTransparency = 1
statusValue.Text = "ВЫКЛ"
statusValue.TextColor3 = colors.red
statusValue.TextSize = 12
statusValue.Font = Enum.Font.GothamBold
statusValue.TextXAlignment = Enum.TextXAlignment.Right
statusValue.Parent = statusFrame

-- Инфо панель
local infoPanel = Instance.new("Frame")
infoPanel.Size = UDim2.new(1, -24, 0, 40)
infoPanel.Position = UDim2.new(0, 12, 0, 48)
infoPanel.BackgroundColor3 = colors.panel
infoPanel.BorderSizePixel = 1
infoPanel.BorderColor3 = colors.borderSubtle
infoPanel.Parent = mainContent

local infoCorner = Instance.new("UICorner")
infoCorner.CornerRadius = UDim.new(0, 6)
infoCorner.Parent = infoPanel

local targetLabel = Instance.new("TextLabel")
targetLabel.Size = UDim2.new(1, -115, 0, 18)
targetLabel.Position = UDim2.new(0, 10, 0, 3)
targetLabel.BackgroundTransparency = 1
targetLabel.Text = "Выбраны: Нет"
targetLabel.TextColor3 = colors.text
targetLabel.TextSize = 11
targetLabel.Font = Enum.Font.Gotham
targetLabel.TextXAlignment = Enum.TextXAlignment.Left
targetLabel.Parent = infoPanel

local selectedLabel = Instance.new("TextLabel")
selectedLabel.Size = UDim2.new(1, -115, 0, 18)
selectedLabel.Position = UDim2.new(0, 10, 0, 19)
selectedLabel.BackgroundTransparency = 1
selectedLabel.Text = "Выбрано игроков: 0"
selectedLabel.TextColor3 = colors.textDim
selectedLabel.TextSize = 11
selectedLabel.Font = Enum.Font.Gotham
selectedLabel.TextXAlignment = Enum.TextXAlignment.Left
selectedLabel.Parent = infoPanel

-- Кнопка "Очистить всех"
local clearAllBtn = Instance.new("TextButton")
clearAllBtn.Name = "ClearAllButton"
clearAllBtn.Size = UDim2.new(0, 95, 0, 26)
clearAllBtn.Position = UDim2.new(1, -103, 0.5, -13)
clearAllBtn.BackgroundColor3 = colors.elementBg
clearAllBtn.BorderSizePixel = 1
clearAllBtn.BorderColor3 = colors.border
clearAllBtn.Text = "Очистить"
clearAllBtn.TextColor3 = colors.red
clearAllBtn.TextSize = 10
clearAllBtn.Font = Enum.Font.GothamBold
clearAllBtn.AutoButtonColor = false
clearAllBtn.Parent = infoPanel

local clearBtnCorner = Instance.new("UICorner")
clearBtnCorner.CornerRadius = UDim.new(0, 6)
clearBtnCorner.Parent = clearAllBtn

clearAllBtn.MouseEnter:Connect(function()
    clearAllBtn.BackgroundColor3 = colors.elementHover
    clearAllBtn.BorderColor3 = colors.red
end)

clearAllBtn.MouseLeave:Connect(function()
    clearAllBtn.BackgroundColor3 = colors.elementBg
    clearAllBtn.BorderColor3 = colors.border
end)

local function clearAllSelectedPlayers()
    for _, entry in pairs(selectedPlayers) do
        if type(entry) == "userdata" or (type(entry) == "table" and not entry.Pending) then
            removePlayerHighlight(entry)
            removeAimDot(entry)
            if characterAddedConnections[entry] then
                characterAddedConnections[entry]:Disconnect()
                characterAddedConnections[entry] = nil
            end
        end
    end
    selectedPlayers = {}
    saveSelectedPlayers()
    if updateSelectedInfo then updateSelectedInfo() end
    if updatePlayerList then updatePlayerList() end
end

clearAllBtn.MouseButton1Click:Connect(clearAllSelectedPlayers)

-- Обновление информации
local function getSelectedNames()
    local names = {}
    for _, entry in pairs(selectedPlayers) do
        if not isPendingPlayer(entry) and entry ~= LocalPlayer then
            table.insert(names, entry.Name)
        end
    end
    return names
end

updateSelectedInfo = function()
    local names = getSelectedNames()
    if #names > 0 then
        targetLabel.Text = "Выбраны: " .. table.concat(names, ", ")
    else
        targetLabel.Text = "Выбраны: Нет"
    end
    selectedLabel.Text = "Выбрано игроков: " .. #names
end

-- Слайдер размера точки
local dotSizeFrame = Instance.new("Frame")
dotSizeFrame.Size = UDim2.new(1, -24, 0, 44)
dotSizeFrame.Position = UDim2.new(0, 12, 0, 94)
dotSizeFrame.BackgroundColor3 = colors.panel
dotSizeFrame.BorderSizePixel = 1
dotSizeFrame.BorderColor3 = colors.borderSubtle
dotSizeFrame.Parent = mainContent

local dotSizeCorner = Instance.new("UICorner")
dotSizeCorner.CornerRadius = UDim.new(0, 6)
dotSizeCorner.Parent = dotSizeFrame

local dotSizeLabel = Instance.new("TextLabel")
dotSizeLabel.Size = UDim2.new(1, -20, 0, 18)
dotSizeLabel.Position = UDim2.new(0, 10, 0, 4)
dotSizeLabel.BackgroundTransparency = 1
dotSizeLabel.Text = "Размер точки: " .. Settings.DotSize .. " px"
dotSizeLabel.TextColor3 = colors.text
dotSizeLabel.TextSize = 11
dotSizeLabel.Font = Enum.Font.GothamMedium
dotSizeLabel.TextXAlignment = Enum.TextXAlignment.Left
dotSizeLabel.Parent = dotSizeFrame

local sliderBg = Instance.new("Frame")
sliderBg.Size = UDim2.new(1, -20, 0, 6)
sliderBg.Position = UDim2.new(0, 10, 0, 28)
sliderBg.BackgroundColor3 = colors.elementBg
sliderBg.BorderSizePixel = 1
sliderBg.BorderColor3 = colors.borderSubtle
sliderBg.Parent = dotSizeFrame

local sliderBgCorner = Instance.new("UICorner")
sliderBgCorner.CornerRadius = UDim.new(1, 0)
sliderBgCorner.Parent = sliderBg

local sliderFill = Instance.new("Frame")
sliderFill.Size = UDim2.new(Settings.DotSize / 10, 0, 1, 0)
sliderFill.BackgroundColor3 = colors.accent
sliderFill.BorderSizePixel = 0
sliderFill.Parent = sliderBg

local sliderFillCorner = Instance.new("UICorner")
sliderFillCorner.CornerRadius = UDim.new(1, 0)
sliderFillCorner.Parent = sliderFill

local sliderButton = Instance.new("TextButton")
sliderButton.Size = UDim2.new(0, 14, 0, 14)
sliderButton.Position = UDim2.new(Settings.DotSize / 10, -7, 0.5, -7)
sliderButton.BackgroundColor3 = colors.text
sliderButton.BorderSizePixel = 1
sliderButton.BorderColor3 = colors.accentBright
sliderButton.Text = ""
sliderButton.Parent = sliderBg

local sliderButtonCorner = Instance.new("UICorner")
sliderButtonCorner.CornerRadius = UDim.new(1, 0)
sliderButtonCorner.Parent = sliderButton

local dragging = false
sliderButton.MouseButton1Down:Connect(function() dragging = true end)
local sliderEnded = UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)
table.insert(inputConnections, sliderEnded)

local sliderChanged = UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local mousePos = UserInputService:GetMouseLocation()
        local sliderPos = sliderBg.AbsolutePosition
        local sliderSize = sliderBg.AbsoluteSize.X
        local relativeX = math.clamp(mousePos.X - sliderPos.X, 0, sliderSize)
        local newSize = math.floor((relativeX / sliderSize) * 10 + 0.5)
        newSize = math.clamp(newSize, 0, 10)
        if newSize ~= Settings.DotSize then
            Settings.DotSize = newSize
            sliderFill.Size = UDim2.new(Settings.DotSize / 10, 0, 1, 0)
            sliderButton.Position = UDim2.new(Settings.DotSize / 10, -7, 0.5, -7)
            dotSizeLabel.Text = "Размер точки: " .. Settings.DotSize .. " px"
            updateAllDotSizes()
            saveSettings()
        end
    end
end)
table.insert(inputConnections, sliderChanged)

-- Список игроков
local scrollingFrame = Instance.new("ScrollingFrame")
scrollingFrame.Name = "PlayerList"
scrollingFrame.Position = UDim2.new(0, 12, 0, 146)
scrollingFrame.Size = UDim2.new(1, -24, 1, -156)
scrollingFrame.BackgroundColor3 = colors.panel
scrollingFrame.BorderSizePixel = 1
scrollingFrame.BorderColor3 = colors.borderSubtle
scrollingFrame.ScrollBarThickness = 4
scrollingFrame.ScrollBarImageColor3 = colors.accent
scrollingFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollingFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollingFrame.Parent = mainContent

local scrollCorner = Instance.new("UICorner")
scrollCorner.CornerRadius = UDim.new(0, 6)
scrollCorner.Parent = scrollingFrame

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellPadding = UDim2.new(0, 6, 0, 6)
gridLayout.FillDirection = Enum.FillDirection.Horizontal
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = scrollingFrame

local gridPadding = Instance.new("UIPadding")
gridPadding.PaddingTop = UDim.new(0, 6)
gridPadding.PaddingLeft = UDim.new(0, 6)
gridPadding.PaddingRight = UDim.new(0, 6)
gridPadding.PaddingBottom = UDim.new(0, 6)
gridPadding.Parent = scrollingFrame

local function updateGridLayout()
    local containerWidth = scrollingFrame.AbsoluteSize.X
    if containerWidth <= 0 then return end
    local paddingLeft = gridPadding.PaddingLeft.Offset
    local paddingRight = gridPadding.PaddingRight.Offset
    local cellPadding = gridLayout.CellPadding.X.Offset
    local availableWidth = containerWidth - paddingLeft - paddingRight
    local minCellWidth = 80
    local maxColumns = math.floor((availableWidth + cellPadding) / (minCellWidth + cellPadding))
    if maxColumns < 3 then maxColumns = 3 end
    local cellWidth = (availableWidth - (maxColumns - 1) * cellPadding) / maxColumns
    cellWidth = math.floor(cellWidth)
    gridLayout.CellSize = UDim2.new(0, cellWidth, 0, 96)
end

frame:GetPropertyChangedSignal("Size"):Connect(updateGridLayout)
scrollingFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateGridLayout)

-- ===== ФУНКЦИЯ ОБНОВЛЕНИЯ РАЗМЕРА СПИСКА =====
local function updateScrollingFrameHeight()
    local frameHeight = frame.Size.Y.Offset
    local topOffset = 146 -- позиция Y scrollingFrame
    local bottomMargin = 12 -- отступ снизу (можно сделать меньше)
    local newHeight = frameHeight - topOffset - bottomMargin
    if newHeight < 50 then newHeight = 50 end
    scrollingFrame.Size = UDim2.new(1, -24, 0, newHeight)
end

-- Вызываем при изменении размера окна
frame:GetPropertyChangedSignal("Size"):Connect(updateScrollingFrameHeight)

-- ===== КНОПКА РЕСАЙЗА =====
local resizeHandle = Instance.new("TextButton")
resizeHandle.Size = UDim2.new(0, 16, 0, 16)
resizeHandle.Position = UDim2.new(1, -18, 1, -18)
resizeHandle.BackgroundColor3 = colors.accent
resizeHandle.BorderSizePixel = 1
resizeHandle.BorderColor3 = colors.borderBright
resizeHandle.Text = "↘"
resizeHandle.TextColor3 = colors.text
resizeHandle.TextSize = 12
resizeHandle.Font = Enum.Font.GothamBold
resizeHandle.AutoButtonColor = false
resizeHandle.Parent = frame

local resizeCorner = Instance.new("UICorner")
resizeCorner.CornerRadius = UDim.new(0, 4)
resizeCorner.Parent = resizeHandle

-- Переменные для ресайза
local isResizing = false
local resizeStartMouse = nil
local resizeStartSize = nil

resizeHandle.MouseButton1Down:Connect(function(x, y)
    isResizing = true
    resizeStartMouse = Vector2.new(x, y)
    resizeStartSize = frame.Size
end)

local resizeInputChanged = UserInputService.InputChanged:Connect(function(input, gpe)
    if not isResizing then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement then
        local mousePos = UserInputService:GetMouseLocation()
        local delta = mousePos - resizeStartMouse
        local newWidth = math.max(320, resizeStartSize.X.Offset + delta.X)
        local newHeight = math.max(470, resizeStartSize.Y.Offset + delta.Y)
        -- Ограничиваем максимальный размер (90% экрана)
        local screenSize = Camera.ViewportSize
        local maxWidth = screenSize.X * 0.9
        local maxHeight = screenSize.Y * 0.9
        newWidth = math.min(newWidth, maxWidth)
        newHeight = math.min(newHeight, maxHeight)
        frame.Size = UDim2.new(0, newWidth, 0, newHeight)
    end
end)
table.insert(inputConnections, resizeInputChanged)

local resizeEnded = UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isResizing = false
    end
end)
table.insert(inputConnections, resizeEnded)

-- ==================== НАСТРОЙКИ ====================
local settingsContent = Instance.new("Frame")
settingsContent.Name = "SettingsContent"
settingsContent.Size = UDim2.new(1, 0, 1, 0)
settingsContent.Position = UDim2.new(1, 0, 0, 0)
settingsContent.BackgroundTransparency = 1
settingsContent.ClipsDescendants = true
settingsContent.Parent = contentContainer

local settingsMainPage = Instance.new("Frame")
settingsMainPage.Name = "SettingsMainPage"
settingsMainPage.Size = UDim2.new(1, 0, 1, 0)
settingsMainPage.BackgroundTransparency = 1
settingsMainPage.Parent = settingsContent

-- ===== СТРАНИЦА НАСТРОЕК ПОДСВЕТКИ =====
local highlightSubPage = Instance.new("Frame")
highlightSubPage.Name = "HighlightSubPage"
highlightSubPage.Size = UDim2.new(1, 0, 1, 0)
highlightSubPage.Position = UDim2.new(1, 0, 0, 0)
highlightSubPage.BackgroundTransparency = 1
highlightSubPage.ClipsDescendants = true
highlightSubPage.Parent = settingsContent

local settingsPanel = Instance.new("Frame")
settingsPanel.Name = "SettingsPanel"
settingsPanel.Size = UDim2.new(1, 0, 1, 0)
settingsPanel.BackgroundTransparency = 1
settingsPanel.Parent = highlightSubPage

local palettePanel = Instance.new("Frame")
palettePanel.Name = "PalettePanel"
palettePanel.Size = UDim2.new(1, 0, 1, 0)
palettePanel.BackgroundTransparency = 1
palettePanel.Position = UDim2.new(1, 0, 0, 0)
palettePanel.Parent = highlightSubPage

-- Заголовок палитры
local paletteHeader = Instance.new("Frame")
paletteHeader.Size = UDim2.new(1, -24, 0, 30)
paletteHeader.Position = UDim2.new(0, 12, 0, 6)
paletteHeader.BackgroundTransparency = 1
paletteHeader.Parent = palettePanel

local paletteTitle = Instance.new("TextLabel")
paletteTitle.Size = UDim2.new(1, -40, 1, 0)
paletteTitle.Position = UDim2.new(0, 0, 0, 0)
paletteTitle.BackgroundTransparency = 1
paletteTitle.Text = "Выбор цвета"
paletteTitle.TextColor3 = colors.text
paletteTitle.Font = Enum.Font.GothamBold
paletteTitle.TextSize = 14
paletteTitle.TextXAlignment = Enum.TextXAlignment.Left
paletteTitle.Parent = paletteHeader

local backBtn = Instance.new("TextButton")
backBtn.Size = UDim2.new(0, 28, 0, 28)
backBtn.Position = UDim2.new(1, -34, 0.5, -14)
backBtn.BackgroundColor3 = colors.elementBg
backBtn.BackgroundTransparency = 0.3
backBtn.BorderSizePixel = 1
backBtn.BorderColor3 = colors.border
backBtn.Text = "←"
backBtn.TextColor3 = colors.green
backBtn.TextSize = 18
backBtn.Font = Enum.Font.GothamBold
backBtn.AutoButtonColor = false
backBtn.Parent = paletteHeader

local backCorner = Instance.new("UICorner")
backCorner.CornerRadius = UDim.new(0, 6)
backCorner.Parent = backBtn

-- Контейнер для цветов
local colorGrid = Instance.new("Frame")
colorGrid.Size = UDim2.new(1, -24, 1, -50)
colorGrid.Position = UDim2.new(0, 12, 0, 40)
colorGrid.BackgroundTransparency = 1
colorGrid.Parent = palettePanel

local colorGridLayout = Instance.new("UIGridLayout")
colorGridLayout.CellSize = UDim2.new(0, 40, 0, 40)
colorGridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
colorGridLayout.FillDirection = Enum.FillDirection.Horizontal
colorGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
colorGridLayout.Parent = colorGrid

local colorList = {
    Color3.fromRGB(255, 0, 0), Color3.fromRGB(255, 128, 0), Color3.fromRGB(255, 255, 0),
    Color3.fromRGB(0, 255, 0), Color3.fromRGB(0, 255, 255), Color3.fromRGB(0, 128, 255),
    Color3.fromRGB(0, 0, 255), Color3.fromRGB(128, 0, 255), Color3.fromRGB(255, 0, 255),
    Color3.fromRGB(255, 128, 192), Color3.fromRGB(128, 128, 128), Color3.fromRGB(255, 255, 255),
    Color3.fromRGB(0, 0, 0), Color3.fromRGB(64, 64, 64), Color3.fromRGB(128, 64, 0),
    Color3.fromRGB(0, 128, 128), Color3.fromRGB(128, 0, 64), Color3.fromRGB(64, 128, 0),
    Color3.fromRGB(0, 64, 128), Color3.fromRGB(192, 192, 192), Color3.fromRGB(255, 128, 64),
    Color3.fromRGB(128, 255, 0), Color3.fromRGB(0, 255, 128), Color3.fromRGB(128, 0, 255)
}

local currentColorTarget = nil

local function closePalette()
    local tween1 = TweenService:Create(settingsPanel, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)})
    local tween2 = TweenService:Create(palettePanel, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(1, 0, 0, 0)})
    tween1:Play()
    tween2:Play()
    currentColorTarget = nil
end

local function openPalette(target)
    currentColorTarget = target
    paletteTitle.Text = (target == "Outline" and "Цвет контура" or "Цвет заливки")
    for _, child in pairs(colorGrid:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    for _, color in pairs(colorList) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 40, 0, 40)
        btn.BackgroundColor3 = color
        btn.BorderSizePixel = 1
        btn.BorderColor3 = colors.borderSubtle
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Parent = colorGrid
        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 8)
        btnCorner.Parent = btn
        btn.MouseButton1Click:Connect(function()
            local rgb = color3ToRgb(color)
            if currentColorTarget == "Outline" then
                Settings.OutlineColor = rgb
            elseif currentColorTarget == "Fill" then
                Settings.FillColor = rgb
            end
            saveSettings()
            updateColorPreviews()
            refreshAllHighlights()
            closePalette()
        end)
    end
    local tween1 = TweenService:Create(settingsPanel, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(-1, 0, 0, 0)})
    local tween2 = TweenService:Create(palettePanel, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)})
    tween1:Play()
    tween2:Play()
end

backBtn.MouseButton1Click:Connect(closePalette)

-- ===== НАСТРОЙКИ ВЫДЕЛЕНИЯ =====
local subPageHeader = Instance.new("Frame")
subPageHeader.Size = UDim2.new(1, -24, 0, 30)
subPageHeader.Position = UDim2.new(0, 12, 0, 6)
subPageHeader.BackgroundTransparency = 1
subPageHeader.Parent = settingsPanel

local backToSettingsBtn = Instance.new("TextButton")
backToSettingsBtn.Size = UDim2.new(1, 0, 1, 0)
backToSettingsBtn.BackgroundTransparency = 1
backToSettingsBtn.Text = "← Назад в настройки"
backToSettingsBtn.TextColor3 = colors.accentBright
backToSettingsBtn.Font = Enum.Font.GothamBold
backToSettingsBtn.TextSize = 12
backToSettingsBtn.TextXAlignment = Enum.TextXAlignment.Left
backToSettingsBtn.Parent = subPageHeader

backToSettingsBtn.MouseButton1Click:Connect(function()
    TweenService:Create(settingsMainPage, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
    TweenService:Create(highlightSubPage, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(1, 0, 0, 0)}):Play()
    if currentColorTarget then closePalette() end
end)

local highlightScroll = Instance.new("ScrollingFrame")
highlightScroll.Size = UDim2.new(1, -24, 1, -44)
highlightScroll.Position = UDim2.new(0, 12, 0, 38)
highlightScroll.BackgroundColor3 = colors.panel
highlightScroll.BorderSizePixel = 1
highlightScroll.BorderColor3 = colors.borderSubtle
highlightScroll.ScrollBarThickness = 4
highlightScroll.ScrollBarImageColor3 = colors.accent
highlightScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
highlightScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
highlightScroll.Parent = settingsPanel

local hScrollCorner = Instance.new("UICorner")
hScrollCorner.CornerRadius = UDim.new(0, 6)
hScrollCorner.Parent = highlightScroll

local hScrollLayout = Instance.new("UIListLayout")
hScrollLayout.Padding = UDim.new(0, 8)
hScrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
hScrollLayout.Parent = highlightScroll

local hScrollPadding = Instance.new("UIPadding")
hScrollPadding.PaddingTop = UDim.new(0, 6)
hScrollPadding.PaddingLeft = UDim.new(0, 6)
hScrollPadding.PaddingRight = UDim.new(0, 6)
hScrollPadding.PaddingBottom = UDim.new(0, 6)
hScrollPadding.Parent = highlightScroll

-- Функции создания элементов
local function createToggle(parent, text, settingValue, callback)
    local toggleFrame = Instance.new("Frame")
    toggleFrame.Size = UDim2.new(1, -12, 0, 36)
    toggleFrame.BackgroundColor3 = colors.panel
    toggleFrame.BorderSizePixel = 1
    toggleFrame.BorderColor3 = colors.borderSubtle
    toggleFrame.Parent = parent

    local toggleCorner = Instance.new("UICorner")
    toggleCorner.CornerRadius = UDim.new(0, 6)
    toggleCorner.Parent = toggleFrame

    local toggleLabel = Instance.new("TextLabel")
    toggleLabel.Size = UDim2.new(1, -50, 1, 0)
    toggleLabel.Position = UDim2.new(0, 10, 0, 0)
    toggleLabel.BackgroundTransparency = 1
    toggleLabel.Text = text
    toggleLabel.TextColor3 = colors.text
    toggleLabel.TextSize = 11
    toggleLabel.Font = Enum.Font.GothamMedium
    toggleLabel.TextXAlignment = Enum.TextXAlignment.Left
    toggleLabel.Parent = toggleFrame

    local switchBg = Instance.new("Frame")
    switchBg.Size = UDim2.new(0, 34, 0, 18)
    switchBg.Position = UDim2.new(1, -42, 0.5, -9)
    switchBg.BackgroundColor3 = settingValue and colors.accent or colors.elementBg
    switchBg.BorderSizePixel = 1
    switchBg.BorderColor3 = settingValue and colors.accentBright or colors.borderSubtle
    switchBg.Parent = toggleFrame

    local switchCorner = Instance.new("UICorner")
    switchCorner.CornerRadius = UDim.new(1, 0)
    switchCorner.Parent = switchBg

    local switchDot = Instance.new("Frame")
    switchDot.Size = UDim2.new(0, 12, 0, 12)
    switchDot.Position = settingValue and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
    switchDot.BackgroundColor3 = colors.text
    switchDot.BorderSizePixel = 0
    switchDot.Parent = switchBg

    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = switchDot

    local clickBtn = Instance.new("TextButton")
    clickBtn.Size = UDim2.new(1, 0, 1, 0)
    clickBtn.BackgroundTransparency = 1
    clickBtn.Text = ""
    clickBtn.Parent = toggleFrame

    local state = settingValue
    clickBtn.MouseButton1Click:Connect(function()
        state = not state
        switchBg.BackgroundColor3 = state and colors.accent or colors.elementBg
        switchBg.BorderColor3 = state and colors.accentBright or colors.borderSubtle
        switchDot.Position = state and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
        if callback then callback(state) end
        refreshAllHighlights()
    end)

    return toggleFrame
end

local function createTransparencySlider(parent, text, initialSetting, callback)
    local sliderFrame = Instance.new("Frame")
    sliderFrame.Size = UDim2.new(1, -12, 0, 44)
    sliderFrame.BackgroundColor3 = colors.panel
    sliderFrame.BorderSizePixel = 1
    sliderFrame.BorderColor3 = colors.borderSubtle
    sliderFrame.Parent = parent

    local sliderCorner = Instance.new("UICorner")
    sliderCorner.CornerRadius = UDim.new(0, 6)
    sliderCorner.Parent = sliderFrame

    local sliderLabel = Instance.new("TextLabel")
    sliderLabel.Size = UDim2.new(1, -20, 0, 18)
    sliderLabel.Position = UDim2.new(0, 10, 0, 4)
    sliderLabel.BackgroundTransparency = 1
    sliderLabel.Text = text .. ": " .. string.format("%.1f", initialSetting)
    sliderLabel.TextColor3 = colors.text
    sliderLabel.TextSize = 11
    sliderLabel.Font = Enum.Font.GothamMedium
    sliderLabel.TextXAlignment = Enum.TextXAlignment.Left
    sliderLabel.Parent = sliderFrame

    local sliderBgTrans = Instance.new("Frame")
    sliderBgTrans.Size = UDim2.new(1, -20, 0, 6)
    sliderBgTrans.Position = UDim2.new(0, 10, 0, 28)
    sliderBgTrans.BackgroundColor3 = colors.elementBg
    sliderBgTrans.BorderSizePixel = 1
    sliderBgTrans.BorderColor3 = colors.borderSubtle
    sliderBgTrans.Parent = sliderFrame

    local sliderBgTransCorner = Instance.new("UICorner")
    sliderBgTransCorner.CornerRadius = UDim.new(1, 0)
    sliderBgTransCorner.Parent = sliderBgTrans

    local sliderFillTrans = Instance.new("Frame")
    sliderFillTrans.Size = UDim2.new(initialSetting, 0, 1, 0)
    sliderFillTrans.BackgroundColor3 = colors.accent
    sliderFillTrans.BorderSizePixel = 0
    sliderFillTrans.Parent = sliderBgTrans

    local sliderFillTransCorner = Instance.new("UICorner")
    sliderFillTransCorner.CornerRadius = UDim.new(1, 0)
    sliderFillTransCorner.Parent = sliderFillTrans

    local sliderBtnTrans = Instance.new("TextButton")
    sliderBtnTrans.Size = UDim2.new(0, 14, 0, 14)
    sliderBtnTrans.Position = UDim2.new(initialSetting, -7, 0.5, -7)
    sliderBtnTrans.BackgroundColor3 = colors.text
    sliderBtnTrans.BorderSizePixel = 1
    sliderBtnTrans.BorderColor3 = colors.accentBright
    sliderBtnTrans.Text = ""
    sliderBtnTrans.Parent = sliderBgTrans

    local sliderBtnTransCorner = Instance.new("UICorner")
    sliderBtnTransCorner.CornerRadius = UDim.new(1, 0)
    sliderBtnTransCorner.Parent = sliderBtnTrans

    local isDraggingTrans = false
    sliderBtnTrans.MouseButton1Down:Connect(function() isDraggingTrans = true end)

    local connEnded = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then isDraggingTrans = false end
    end)
    table.insert(inputConnections, connEnded)

    local connChanged = UserInputService.InputChanged:Connect(function(input)
        if isDraggingTrans and input.UserInputType == Enum.UserInputType.MouseMovement then
            local mousePos = UserInputService:GetMouseLocation()
            local pos = sliderBgTrans.AbsolutePosition
            local size = sliderBgTrans.AbsoluteSize.X
            local relX = math.clamp(mousePos.X - pos.X, 0, size)
            local val = math.clamp(relX / size, 0, 1)
            val = math.floor(val * 10 + 0.5) / 10
            sliderFillTrans.Size = UDim2.new(val, 0, 1, 0)
            sliderBtnTrans.Position = UDim2.new(val, -7, 0.5, -7)
            sliderLabel.Text = text .. ": " .. string.format("%.1f", val)
            if callback then callback(val) end
            refreshAllHighlights()
        end
    end)
    table.insert(inputConnections, connChanged)

    return sliderFrame
end

local function createColorButton(parent, label, colorSetting, target)
    local btnFrame = Instance.new("Frame")
    btnFrame.Size = UDim2.new(1, -12, 0, 44)
    btnFrame.BackgroundColor3 = colors.panel
    btnFrame.BorderSizePixel = 1
    btnFrame.BorderColor3 = colors.borderSubtle
    btnFrame.Parent = parent

    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = btnFrame

    local btnLabel = Instance.new("TextLabel")
    btnLabel.Size = UDim2.new(0.6, 0, 1, 0)
    btnLabel.Position = UDim2.new(0, 10, 0, 0)
    btnLabel.BackgroundTransparency = 1
    btnLabel.Text = label
    btnLabel.TextColor3 = colors.text
    btnLabel.TextSize = 11
    btnLabel.Font = Enum.Font.GothamMedium
    btnLabel.TextXAlignment = Enum.TextXAlignment.Left
    btnLabel.Parent = btnFrame

    local colorPreview = Instance.new("TextButton")
    colorPreview.Size = UDim2.new(0, 40, 0, 28)
    colorPreview.Position = UDim2.new(1, -48, 0.5, -14)
    colorPreview.BackgroundColor3 = rgbToColor3(colorSetting)
    colorPreview.BorderSizePixel = 1
    colorPreview.BorderColor3 = colors.borderBright
    colorPreview.Text = ""
    colorPreview.AutoButtonColor = false
    colorPreview.Parent = btnFrame

    colorPreviews[target] = colorPreview

    local previewCorner = Instance.new("UICorner")
    previewCorner.CornerRadius = UDim.new(0, 6)
    previewCorner.Parent = colorPreview

    colorPreview.MouseButton1Click:Connect(function()
        openPalette(target)
    end)
    return btnFrame
end

createToggle(highlightScroll, "Контур (Outline)", Settings.UseOutline, function(val)
    Settings.UseOutline = val
    saveSettings()
end)

createTransparencySlider(highlightScroll, "Прозрачность контура", Settings.OutlineTransparency, function(val)
    Settings.OutlineTransparency = val
    saveSettings()
end)

createColorButton(highlightScroll, "Цвет контура", Settings.OutlineColor, "Outline")

createToggle(highlightScroll, "Заливка (Fill)", Settings.UseFill, function(val)
    Settings.UseFill = val
    saveSettings()
end)

createTransparencySlider(highlightScroll, "Прозрачность заливки", Settings.FillTransparency, function(val)
    Settings.FillTransparency = val
    saveSettings()
end)

createColorButton(highlightScroll, "Цвет заливки", Settings.FillColor, "Fill")

-- ===== СТРАНИЦА "ИГРОВОЙ ПРОЦЕСС" (FOV) =====
local gameplaySubPage = Instance.new("Frame")
gameplaySubPage.Name = "GameplaySubPage"
gameplaySubPage.Size = UDim2.new(1, 0, 1, 0)
gameplaySubPage.Position = UDim2.new(1, 0, 0, 0)
gameplaySubPage.BackgroundTransparency = 1
gameplaySubPage.ClipsDescendants = true
gameplaySubPage.Parent = settingsContent

local gameplayPanel = Instance.new("Frame")
gameplayPanel.Name = "GameplayPanel"
gameplayPanel.Size = UDim2.new(1, 0, 1, 0)
gameplayPanel.BackgroundTransparency = 1
gameplayPanel.Parent = gameplaySubPage

local gameplayHeader = Instance.new("Frame")
gameplayHeader.Size = UDim2.new(1, -24, 0, 30)
gameplayHeader.Position = UDim2.new(0, 12, 0, 6)
gameplayHeader.BackgroundTransparency = 1
gameplayHeader.Parent = gameplayPanel

local backToSettingsGameplayBtn = Instance.new("TextButton")
backToSettingsGameplayBtn.Size = UDim2.new(1, 0, 1, 0)
backToSettingsGameplayBtn.BackgroundTransparency = 1
backToSettingsGameplayBtn.Text = "← Назад в настройки"
backToSettingsGameplayBtn.TextColor3 = colors.accentBright
backToSettingsGameplayBtn.Font = Enum.Font.GothamBold
backToSettingsGameplayBtn.TextSize = 12
backToSettingsGameplayBtn.TextXAlignment = Enum.TextXAlignment.Left
backToSettingsGameplayBtn.Parent = gameplayHeader

backToSettingsGameplayBtn.MouseButton1Click:Connect(function()
    TweenService:Create(settingsMainPage, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
    TweenService:Create(gameplaySubPage, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(1, 0, 0, 0)}):Play()
    if currentColorTarget then closePalette() end
end)

local gameplayScroll = Instance.new("ScrollingFrame")
gameplayScroll.Size = UDim2.new(1, -24, 1, -44)
gameplayScroll.Position = UDim2.new(0, 12, 0, 38)
gameplayScroll.BackgroundColor3 = colors.panel
gameplayScroll.BorderSizePixel = 1
gameplayScroll.BorderColor3 = colors.borderSubtle
gameplayScroll.ScrollBarThickness = 4
gameplayScroll.ScrollBarImageColor3 = colors.accent
gameplayScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
gameplayScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
gameplayScroll.Parent = gameplayPanel

local gameplayScrollCorner = Instance.new("UICorner")
gameplayScrollCorner.CornerRadius = UDim.new(0, 6)
gameplayScrollCorner.Parent = gameplayScroll

local gameplayLayout = Instance.new("UIListLayout")
gameplayLayout.Padding = UDim.new(0, 8)
gameplayLayout.SortOrder = Enum.SortOrder.LayoutOrder
gameplayLayout.Parent = gameplayScroll

local gameplayPadding = Instance.new("UIPadding")
gameplayPadding.PaddingTop = UDim.new(0, 6)
gameplayPadding.PaddingLeft = UDim.new(0, 6)
gameplayPadding.PaddingRight = UDim.new(0, 6)
gameplayPadding.PaddingBottom = UDim.new(0, 6)
gameplayPadding.Parent = gameplayScroll

local fovFrame = Instance.new("Frame")
fovFrame.Size = UDim2.new(1, -12, 0, 130)
fovFrame.BackgroundColor3 = colors.panel
fovFrame.BorderSizePixel = 1
fovFrame.BorderColor3 = colors.borderSubtle
fovFrame.Parent = gameplayScroll

local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(0, 6)
fovCorner.Parent = fovFrame

local fovValueLabel = Instance.new("TextLabel")
fovValueLabel.Size = UDim2.new(1, -20, 0, 30)
fovValueLabel.Position = UDim2.new(0, 10, 0, 4)
fovValueLabel.BackgroundTransparency = 1
fovValueLabel.Text = "Угол обзора (FOV): " .. tostring(Settings.FieldOfView)
fovValueLabel.TextColor3 = colors.text
fovValueLabel.TextSize = 14
fovValueLabel.Font = Enum.Font.GothamBold
fovValueLabel.TextXAlignment = Enum.TextXAlignment.Left
fovValueLabel.Parent = fovFrame

local fovToggleFrame = Instance.new("Frame")
fovToggleFrame.Size = UDim2.new(1, -20, 0, 30)
fovToggleFrame.Position = UDim2.new(0, 10, 0, 36)
fovToggleFrame.BackgroundTransparency = 1
fovToggleFrame.Parent = fovFrame

local fovToggleLabel = Instance.new("TextLabel")
fovToggleLabel.Size = UDim2.new(0.7, 0, 1, 0)
fovToggleLabel.Position = UDim2.new(0, 0, 0, 0)
fovToggleLabel.BackgroundTransparency = 1
fovToggleLabel.Text = "Включить настройку FOV"
fovToggleLabel.TextColor3 = colors.textDim
fovToggleLabel.TextSize = 12
fovToggleLabel.Font = Enum.Font.GothamMedium
fovToggleLabel.TextXAlignment = Enum.TextXAlignment.Left
fovToggleLabel.Parent = fovToggleFrame

local fovToggleBtn = Instance.new("TextButton")
fovToggleBtn.Size = UDim2.new(0, 34, 0, 18)
fovToggleBtn.Position = UDim2.new(1, -34, 0.5, -9)
fovToggleBtn.BackgroundColor3 = Settings.FOVEnabled and colors.accent or colors.elementBg
fovToggleBtn.BorderSizePixel = 1
fovToggleBtn.BorderColor3 = Settings.FOVEnabled and colors.accentBright or colors.borderSubtle
fovToggleBtn.Text = ""
fovToggleBtn.Parent = fovToggleFrame

local fovToggleCorner = Instance.new("UICorner")
fovToggleCorner.CornerRadius = UDim.new(1, 0)
fovToggleCorner.Parent = fovToggleBtn

local fovToggleDot = Instance.new("Frame")
fovToggleDot.Size = UDim2.new(0, 12, 0, 12)
fovToggleDot.Position = Settings.FOVEnabled and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
fovToggleDot.BackgroundColor3 = colors.text
fovToggleDot.BorderSizePixel = 0
fovToggleDot.Parent = fovToggleBtn

local fovToggleDotCorner = Instance.new("UICorner")
fovToggleDotCorner.CornerRadius = UDim.new(1, 0)
fovToggleDotCorner.Parent = fovToggleDot

local sliderBgFov = Instance.new("Frame")
sliderBgFov.Size = UDim2.new(1, -40, 0, 8)
sliderBgFov.Position = UDim2.new(0, 20, 0, 82)
sliderBgFov.BackgroundColor3 = colors.elementBg
sliderBgFov.BorderSizePixel = 1
sliderBgFov.BorderColor3 = colors.borderSubtle
sliderBgFov.Parent = fovFrame
local sliderBgFovCorner = Instance.new("UICorner")
sliderBgFovCorner.CornerRadius = UDim.new(1, 0)
sliderBgFovCorner.Parent = sliderBgFov

local sliderFillFov = Instance.new("Frame")
sliderFillFov.Size = UDim2.new((Settings.FieldOfView - 60) / 60, 0, 1, 0)
sliderFillFov.BackgroundColor3 = colors.accent
sliderFillFov.BorderSizePixel = 0
sliderFillFov.Parent = sliderBgFov
local sliderFillFovCorner = Instance.new("UICorner")
sliderFillFovCorner.CornerRadius = UDim.new(1, 0)
sliderFillFovCorner.Parent = sliderFillFov

local sliderBtnFov = Instance.new("TextButton")
sliderBtnFov.Size = UDim2.new(0, 18, 0, 18)
sliderBtnFov.Position = UDim2.new((Settings.FieldOfView - 60) / 60, -9, 0.5, -9)
sliderBtnFov.BackgroundColor3 = colors.text
sliderBtnFov.BorderSizePixel = 1
sliderBtnFov.BorderColor3 = colors.accentBright
sliderBtnFov.Text = ""
sliderBtnFov.Active = Settings.FOVEnabled
sliderBtnFov.Parent = sliderBgFov
local sliderBtnFovCorner = Instance.new("UICorner")
sliderBtnFovCorner.CornerRadius = UDim.new(1, 0)
sliderBtnFovCorner.Parent = sliderBtnFov

local function updateFOVState(state)
    Settings.FOVEnabled = state
    fovToggleBtn.BackgroundColor3 = state and colors.accent or colors.elementBg
    fovToggleBtn.BorderColor3 = state and colors.accentBright or colors.borderSubtle
    fovToggleDot.Position = state and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
    local alpha = state and 1 or 0.3
    sliderBgFov.BackgroundTransparency = 1 - alpha
    sliderFillFov.BackgroundTransparency = 1 - alpha
    sliderBtnFov.BackgroundTransparency = 1 - alpha
    sliderBtnFov.Active = state
    if state then
        Camera.FieldOfView = Settings.FieldOfView
        fovValueLabel.Text = "Угол обзора (FOV): " .. tostring(Settings.FieldOfView)
    else
        Camera.FieldOfView = Settings.DefaultFOV
        fovValueLabel.Text = "Угол обзора (FOV): " .. tostring(Settings.DefaultFOV) .. " (стандартный)"
    end
    saveSettings()
end

fovToggleBtn.MouseButton1Click:Connect(function()
    updateFOVState(not Settings.FOVEnabled)
end)

local isDraggingFov = false
sliderBtnFov.MouseButton1Down:Connect(function()
    if not Settings.FOVEnabled then return end
    isDraggingFov = true
end)
local fovEnded = UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then isDraggingFov = false end
end)
table.insert(inputConnections, fovEnded)
local fovChanged = UserInputService.InputChanged:Connect(function(input)
    if isDraggingFov and input.UserInputType == Enum.UserInputType.MouseMovement then
        if not Settings.FOVEnabled then return end
        local mousePos = UserInputService:GetMouseLocation()
        local sliderPos = sliderBgFov.AbsolutePosition
        local sliderSize = sliderBgFov.AbsoluteSize.X
        local relX = math.clamp(mousePos.X - sliderPos.X, 0, sliderSize)
        local newFov = math.floor(60 + (relX / sliderSize) * 60 + 0.5)
        newFov = math.clamp(newFov, 60, 120)
        if newFov ~= Settings.FieldOfView then
            Settings.FieldOfView = newFov
            fovValueLabel.Text = "Угол обзора (FOV): " .. tostring(newFov)
            sliderFillFov.Size = UDim2.new((newFov - 60) / 60, 0, 1, 0)
            sliderBtnFov.Position = UDim2.new((newFov - 60) / 60, -9, 0.5, -9)
            if Settings.FOVEnabled then Camera.FieldOfView = newFov end
            saveSettings()
        end
    end
end)
table.insert(inputConnections, fovChanged)

-- ===== СТРАНИЦА "ДОПОЛНИТЕЛЬНЫЕ НАСТРОЙКИ" (сглаживание и клавиши) =====
local extraSubPage = Instance.new("Frame")
extraSubPage.Name = "ExtraSubPage"
extraSubPage.Size = UDim2.new(1, 0, 1, 0)
extraSubPage.Position = UDim2.new(1, 0, 0, 0)
extraSubPage.BackgroundTransparency = 1
extraSubPage.ClipsDescendants = true
extraSubPage.Parent = settingsContent

local extraPanel = Instance.new("Frame")
extraPanel.Name = "ExtraPanel"
extraPanel.Size = UDim2.new(1, 0, 1, 0)
extraPanel.BackgroundTransparency = 1
extraPanel.Parent = extraSubPage

local extraHeader = Instance.new("Frame")
extraHeader.Size = UDim2.new(1, -24, 0, 30)
extraHeader.Position = UDim2.new(0, 12, 0, 6)
extraHeader.BackgroundTransparency = 1
extraHeader.Parent = extraPanel

local backToSettingsExtraBtn = Instance.new("TextButton")
backToSettingsExtraBtn.Size = UDim2.new(1, 0, 1, 0)
backToSettingsExtraBtn.BackgroundTransparency = 1
backToSettingsExtraBtn.Text = "← Назад в настройки"
backToSettingsExtraBtn.TextColor3 = colors.accentBright
backToSettingsExtraBtn.Font = Enum.Font.GothamBold
backToSettingsExtraBtn.TextSize = 12
backToSettingsExtraBtn.TextXAlignment = Enum.TextXAlignment.Left
backToSettingsExtraBtn.Parent = extraHeader

backToSettingsExtraBtn.MouseButton1Click:Connect(function()
    TweenService:Create(settingsMainPage, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
    TweenService:Create(extraSubPage, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(1, 0, 0, 0)}):Play()
    if currentColorTarget then closePalette() end
end)

local extraScroll = Instance.new("ScrollingFrame")
extraScroll.Size = UDim2.new(1, -24, 1, -44)
extraScroll.Position = UDim2.new(0, 12, 0, 38)
extraScroll.BackgroundColor3 = colors.panel
extraScroll.BorderSizePixel = 1
extraScroll.BorderColor3 = colors.borderSubtle
extraScroll.ScrollBarThickness = 4
extraScroll.ScrollBarImageColor3 = colors.accent
extraScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
extraScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
extraScroll.Parent = extraPanel

local extraCorner = Instance.new("UICorner")
extraCorner.CornerRadius = UDim.new(0, 6)
extraCorner.Parent = extraScroll

local extraLayout = Instance.new("UIListLayout")
extraLayout.Padding = UDim.new(0, 8)
extraLayout.SortOrder = Enum.SortOrder.LayoutOrder
extraLayout.Parent = extraScroll
local extraPadding = Instance.new("UIPadding")
extraPadding.PaddingTop = UDim.new(0, 6)
extraPadding.PaddingLeft = UDim.new(0, 6)
extraPadding.PaddingRight = UDim.new(0, 6)
extraPadding.PaddingBottom = UDim.new(0, 6)
extraPadding.Parent = extraScroll

-- Блок сглаживания
local smoothingFrame = Instance.new("Frame")
smoothingFrame.Size = UDim2.new(1, -12, 0, 120)
smoothingFrame.BackgroundColor3 = colors.panel
smoothingFrame.BorderSizePixel = 1
smoothingFrame.BorderColor3 = colors.borderSubtle
smoothingFrame.Parent = extraScroll
local smoothCorner = Instance.new("UICorner")
smoothCorner.CornerRadius = UDim.new(0, 6)
smoothCorner.Parent = smoothingFrame

local smoothValueLabel = Instance.new("TextLabel")
smoothValueLabel.Size = UDim2.new(1, -20, 0, 30)
smoothValueLabel.Position = UDim2.new(0, 10, 0, 4)
smoothValueLabel.BackgroundTransparency = 1
smoothValueLabel.Text = "Сглаживание прицела: " .. string.format("%.1f", Settings.AimSmoothing)
smoothValueLabel.TextColor3 = colors.text
smoothValueLabel.TextSize = 14
smoothValueLabel.Font = Enum.Font.GothamBold
smoothValueLabel.TextXAlignment = Enum.TextXAlignment.Left
smoothValueLabel.Parent = smoothingFrame

local smoothToggleFrame = Instance.new("Frame")
smoothToggleFrame.Size = UDim2.new(1, -20, 0, 30)
smoothToggleFrame.Position = UDim2.new(0, 10, 0, 36)
smoothToggleFrame.BackgroundTransparency = 1
smoothToggleFrame.Parent = smoothingFrame

local smoothToggleLabel = Instance.new("TextLabel")
smoothToggleLabel.Size = UDim2.new(0.7, 0, 1, 0)
smoothToggleLabel.Position = UDim2.new(0, 0, 0, 0)
smoothToggleLabel.BackgroundTransparency = 1
smoothToggleLabel.Text = "Включить сглаживание"
smoothToggleLabel.TextColor3 = colors.textDim
smoothToggleLabel.TextSize = 12
smoothToggleLabel.Font = Enum.Font.GothamMedium
smoothToggleLabel.TextXAlignment = Enum.TextXAlignment.Left
smoothToggleLabel.Parent = smoothToggleFrame

local smoothToggleBtn = Instance.new("TextButton")
smoothToggleBtn.Size = UDim2.new(0, 34, 0, 18)
smoothToggleBtn.Position = UDim2.new(1, -34, 0.5, -9)
smoothToggleBtn.BackgroundColor3 = Settings.AimSmoothingEnabled and colors.accent or colors.elementBg
smoothToggleBtn.BorderSizePixel = 1
smoothToggleBtn.BorderColor3 = Settings.AimSmoothingEnabled and colors.accentBright or colors.borderSubtle
smoothToggleBtn.Text = ""
smoothToggleBtn.Parent = smoothToggleFrame
local smoothToggleCorner = Instance.new("UICorner")
smoothToggleCorner.CornerRadius = UDim.new(1, 0)
smoothToggleCorner.Parent = smoothToggleBtn

local smoothToggleDot = Instance.new("Frame")
smoothToggleDot.Size = UDim2.new(0, 12, 0, 12)
smoothToggleDot.Position = Settings.AimSmoothingEnabled and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
smoothToggleDot.BackgroundColor3 = colors.text
smoothToggleDot.BorderSizePixel = 0
smoothToggleDot.Parent = smoothToggleBtn
local smoothToggleDotCorner = Instance.new("UICorner")
smoothToggleDotCorner.CornerRadius = UDim.new(1, 0)
smoothToggleDotCorner.Parent = smoothToggleDot

local smoothSliderBg = Instance.new("Frame")
smoothSliderBg.Size = UDim2.new(1, -40, 0, 8)
smoothSliderBg.Position = UDim2.new(0, 20, 0, 82)
smoothSliderBg.BackgroundColor3 = colors.elementBg
smoothSliderBg.BorderSizePixel = 1
smoothSliderBg.BorderColor3 = colors.borderSubtle
smoothSliderBg.Parent = smoothingFrame
local smoothSliderBgCorner = Instance.new("UICorner")
smoothSliderBgCorner.CornerRadius = UDim.new(1, 0)
smoothSliderBgCorner.Parent = smoothSliderBg

local smoothSliderFill = Instance.new("Frame")
smoothSliderFill.Size = UDim2.new(Settings.AimSmoothing, 0, 1, 0)
smoothSliderFill.BackgroundColor3 = colors.accent
smoothSliderFill.BorderSizePixel = 0
smoothSliderFill.Parent = smoothSliderBg
local smoothSliderFillCorner = Instance.new("UICorner")
smoothSliderFillCorner.CornerRadius = UDim.new(1, 0)
smoothSliderFillCorner.Parent = smoothSliderFill

local smoothSliderBtn = Instance.new("TextButton")
smoothSliderBtn.Size = UDim2.new(0, 18, 0, 18)
smoothSliderBtn.Position = UDim2.new(Settings.AimSmoothing, -9, 0.5, -9)
smoothSliderBtn.BackgroundColor3 = colors.text
smoothSliderBtn.BorderSizePixel = 1
smoothSliderBtn.BorderColor3 = colors.accentBright
smoothSliderBtn.Text = ""
smoothSliderBtn.Active = Settings.AimSmoothingEnabled
smoothSliderBtn.Parent = smoothSliderBg
local smoothSliderBtnCorner = Instance.new("UICorner")
smoothSliderBtnCorner.CornerRadius = UDim.new(1, 0)
smoothSliderBtnCorner.Parent = smoothSliderBtn

local function updateSmoothingState(state)
    Settings.AimSmoothingEnabled = state
    smoothToggleBtn.BackgroundColor3 = state and colors.accent or colors.elementBg
    smoothToggleBtn.BorderColor3 = state and colors.accentBright or colors.borderSubtle
    smoothToggleDot.Position = state and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
    local alpha = state and 1 or 0.3
    smoothSliderBg.BackgroundTransparency = 1 - alpha
    smoothSliderFill.BackgroundTransparency = 1 - alpha
    smoothSliderBtn.BackgroundTransparency = 1 - alpha
    smoothSliderBtn.Active = state
    saveSettings()
end

smoothToggleBtn.MouseButton1Click:Connect(function()
    updateSmoothingState(not Settings.AimSmoothingEnabled)
end)

local isDraggingSmooth = false
smoothSliderBtn.MouseButton1Down:Connect(function()
    if not Settings.AimSmoothingEnabled then return end
    isDraggingSmooth = true
end)
local smoothEnded = UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then isDraggingSmooth = false end
end)
table.insert(inputConnections, smoothEnded)
local smoothChanged = UserInputService.InputChanged:Connect(function(input)
    if isDraggingSmooth and input.UserInputType == Enum.UserInputType.MouseMovement then
        if not Settings.AimSmoothingEnabled then return end
        local mousePos = UserInputService:GetMouseLocation()
        local pos = smoothSliderBg.AbsolutePosition
        local size = smoothSliderBg.AbsoluteSize.X
        local relX = math.clamp(mousePos.X - pos.X, 0, size)
        local val = math.clamp(relX / size, 0, 1)
        val = math.floor(val * 10 + 0.5) / 10
        if val ~= Settings.AimSmoothing then
            Settings.AimSmoothing = val
            smoothSliderFill.Size = UDim2.new(val, 0, 1, 0)
            smoothSliderBtn.Position = UDim2.new(val, -9, 0.5, -9)
            smoothValueLabel.Text = "Сглаживание прицела: " .. string.format("%.1f", val)
            saveSettings()
        end
    end
end)
table.insert(inputConnections, smoothChanged)

-- Блок горячих клавиш
local keysFrame = Instance.new("Frame")
keysFrame.Size = UDim2.new(1, -12, 0, 110)
keysFrame.BackgroundColor3 = colors.panel
keysFrame.BorderSizePixel = 1
keysFrame.BorderColor3 = colors.borderSubtle
keysFrame.Parent = extraScroll
local keysCorner = Instance.new("UICorner")
keysCorner.CornerRadius = UDim.new(0, 6)
keysCorner.Parent = keysFrame

local keysTitle = Instance.new("TextLabel")
keysTitle.Size = UDim2.new(1, -20, 0, 20)
keysTitle.Position = UDim2.new(0, 10, 0, 4)
keysTitle.BackgroundTransparency = 1
keysTitle.Text = "Горячие клавиши"
keysTitle.TextColor3 = colors.text
keysTitle.TextSize = 12
keysTitle.Font = Enum.Font.GothamBold
keysTitle.TextXAlignment = Enum.TextXAlignment.Left
keysTitle.Parent = keysFrame

local function createKeyRow(parent, labelText, currentKey, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -20, 0, 30)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.5, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = labelText
    label.TextColor3 = colors.textDim
    label.TextSize = 11
    label.Font = Enum.Font.GothamMedium
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 60, 0, 22)
    btn.Position = UDim2.new(1, -65, 0.5, -11)
    btn.BackgroundColor3 = colors.elementBg
    btn.BorderSizePixel = 1
    btn.BorderColor3 = colors.borderSubtle
    btn.Text = currentKey
    btn.TextColor3 = colors.text
    btn.TextSize = 11
    btn.Font = Enum.Font.GothamBold
    btn.Parent = row
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 4)
    btnCorner.Parent = btn

    local waiting = false
    btn.MouseButton1Click:Connect(function()
        if waiting then return end
        waiting = true
        btn.Text = "..."
        btn.BackgroundColor3 = colors.accentDark
        local inputConn
        inputConn = UserInputService.InputBegan:Connect(function(input, gpe)
            if gpe then return end
            if input.KeyCode ~= Enum.KeyCode.Unknown then
                local keyName = input.KeyCode.Name
                btn.Text = keyName
                btn.BackgroundColor3 = colors.elementBg
                waiting = false
                if inputConn then inputConn:Disconnect() end
                callback(keyName)
            end
        end)
        local cancelConn = UserInputService.InputBegan:Connect(function(input, gpe)
            if gpe then return end
            if input.KeyCode == Enum.KeyCode.Escape then
                btn.Text = currentKey
                btn.BackgroundColor3 = colors.elementBg
                waiting = false
                if inputConn then inputConn:Disconnect() end
                cancelConn:Disconnect()
            end
        end)
    end)
    return row
end

local rowAim = createKeyRow(keysFrame, "Вкл/Выкл AimLock", Settings.CustomKeys.AimLockKey, function(newKey)
    Settings.CustomKeys.AimLockKey = newKey
    Settings.AimLockKey = Enum.KeyCode[newKey] or Enum.KeyCode.Q
    saveSettings()
end)
local rowMenu = createKeyRow(keysFrame, "Открыть меню", Settings.CustomKeys.MenuKey, function(newKey)
    Settings.CustomKeys.MenuKey = newKey
    Settings.MenuKey = Enum.KeyCode[newKey] or Enum.KeyCode.X
    saveSettings()
end)
rowAim.Position = UDim2.new(0, 10, 0, 28)
rowMenu.Position = UDim2.new(0, 10, 0, 62)

-- ===== СТРАНИЦА "МЕСТО НАВОДКИ" (УЛУЧШЕННАЯ ГЕОМЕТРИЯ) =====
local aimPointSubPage = Instance.new("Frame")
aimPointSubPage.Name = "AimPointSubPage"
aimPointSubPage.Size = UDim2.new(1, 0, 1, 0)
aimPointSubPage.Position = UDim2.new(1, 0, 0, 0)
aimPointSubPage.BackgroundTransparency = 1
aimPointSubPage.ClipsDescendants = true
aimPointSubPage.Parent = settingsContent

local aimPointPanel = Instance.new("Frame")
aimPointPanel.Name = "AimPointPanel"
aimPointPanel.Size = UDim2.new(1, 0, 1, 0)
aimPointPanel.BackgroundTransparency = 1
aimPointPanel.Parent = aimPointSubPage

local aimPointHeader = Instance.new("Frame")
aimPointHeader.Size = UDim2.new(1, -24, 0, 30)
aimPointHeader.Position = UDim2.new(0, 12, 0, 6)
aimPointHeader.BackgroundTransparency = 1
aimPointHeader.Parent = aimPointPanel

local backToSettingsAimPointBtn = Instance.new("TextButton")
backToSettingsAimPointBtn.Size = UDim2.new(1, 0, 1, 0)
backToSettingsAimPointBtn.BackgroundTransparency = 1
backToSettingsAimPointBtn.Text = "← Назад в настройки"
backToSettingsAimPointBtn.TextColor3 = colors.accentBright
backToSettingsAimPointBtn.Font = Enum.Font.GothamBold
backToSettingsAimPointBtn.TextSize = 12
backToSettingsAimPointBtn.TextXAlignment = Enum.TextXAlignment.Left
backToSettingsAimPointBtn.Parent = aimPointHeader

backToSettingsAimPointBtn.MouseButton1Click:Connect(function()
    TweenService:Create(settingsMainPage, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
    TweenService:Create(aimPointSubPage, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(1, 0, 0, 0)}):Play()
end)

local aimPointScroll = Instance.new("ScrollingFrame")
aimPointScroll.Size = UDim2.new(1, -24, 1, -44)
aimPointScroll.Position = UDim2.new(0, 12, 0, 38)
aimPointScroll.BackgroundColor3 = colors.panel
aimPointScroll.BorderSizePixel = 1
aimPointScroll.BorderColor3 = colors.borderSubtle
aimPointScroll.ScrollBarThickness = 4
aimPointScroll.ScrollBarImageColor3 = colors.accent
aimPointScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
aimPointScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
aimPointScroll.Parent = aimPointPanel

local aimPointCorner = Instance.new("UICorner")
aimPointCorner.CornerRadius = UDim.new(0, 6)
aimPointCorner.Parent = aimPointScroll

local aimPointLayout = Instance.new("UIListLayout")
aimPointLayout.Padding = UDim.new(0, 8)
aimPointLayout.SortOrder = Enum.SortOrder.LayoutOrder
aimPointLayout.Parent = aimPointScroll

local aimPointPadding = Instance.new("UIPadding")
aimPointPadding.PaddingTop = UDim.new(0, 6)
aimPointPadding.PaddingLeft = UDim.new(0, 6)
aimPointPadding.PaddingRight = UDim.new(0, 6)
aimPointPadding.PaddingBottom = UDim.new(0, 6)
aimPointPadding.Parent = aimPointScroll

local dummyContainer = Instance.new("Frame")
dummyContainer.Size = UDim2.new(1, -12, 0, 300)
dummyContainer.BackgroundColor3 = colors.panel
dummyContainer.BorderSizePixel = 1
dummyContainer.BorderColor3 = colors.borderSubtle
dummyContainer.Parent = aimPointScroll

local dummyCorner = Instance.new("UICorner")
dummyCorner.CornerRadius = UDim.new(0, 6)
dummyCorner.Parent = dummyContainer

local canvas = Instance.new("Frame")
canvas.Size = UDim2.new(0, 200, 0, 280)
canvas.Position = UDim2.new(0.5, -100, 0.5, -140)
canvas.BackgroundTransparency = 1
canvas.Parent = dummyContainer

local function createDummyPart(parent, name, sizeX, sizeY, posX, posY)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, sizeX, 0, sizeY)
    btn.Position = UDim2.new(0, posX, 0, posY)
    btn.BackgroundColor3 = Color3.fromRGB(180, 180, 180)
    btn.BorderSizePixel = 1
    btn.BorderColor3 = Color3.fromRGB(100, 100, 100)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.Parent = parent

    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 2)
    btnCorner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Thickness = 2
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Enabled = false
    stroke.Parent = btn

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 16)
    label.Position = UDim2.new(0, 0, 1, 4)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = colors.textDim
    label.TextSize = 8
    label.Font = Enum.Font.GothamMedium
    label.TextScaled = false
    label.Parent = btn

    return btn, stroke
end

local parts = {
    {name = "Head",       sizeX = 36, sizeY = 36, posX = 82,  posY = 5},
    {name = "Torso",      sizeX = 48, sizeY = 60, posX = 76,  posY = 45},
    {name = "Left Arm",   sizeX = 20, sizeY = 56, posX = 52,  posY = 45},
    {name = "Right Arm",  sizeX = 20, sizeY = 56, posX = 128, posY = 45},
    {name = "Left Leg",   sizeX = 20, sizeY = 50, posX = 77,  posY = 109},
    {name = "Right Leg",  sizeX = 20, sizeY = 50, posX = 103, posY = 109}
}

local dummyButtons = {}
local selectedDummyPart = nil

for _, p in ipairs(parts) do
    local btn, stroke = createDummyPart(canvas, p.name, p.sizeX, p.sizeY, p.posX, p.posY)
    table.insert(dummyButtons, {button = btn, stroke = stroke, name = p.name})
end

local function selectDummyPart(partName)
    for _, item in ipairs(dummyButtons) do
        item.stroke.Enabled = false
    end
    for _, item in ipairs(dummyButtons) do
        if item.name == partName then
            item.stroke.Enabled = true
            selectedDummyPart = item
            break
        end
    end
    Settings.AimPart = partName
    saveSettings()
    if aimLockEnabled and currentTarget then
        currentAimPart = partName
        print("[AIM] Наводка переключена на: " .. partName)
    end
end

for _, item in ipairs(dummyButtons) do
    item.button.MouseButton1Click:Connect(function()
        selectDummyPart(item.name)
    end)
end

selectDummyPart(Settings.AimPart or "Torso")

-- ===== КАРТОЧКИ НА ГЛАВНОЙ СТРАНИЦЕ =====
local function createSettingsCard(parent, title, yPos, targetPage)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, -24, 0, 42)
    card.Position = UDim2.new(0, 12, 0, yPos)
    card.BackgroundColor3 = colors.panel
    card.BorderSizePixel = 1
    card.BorderColor3 = colors.border
    card.Parent = parent

    local cCorner = Instance.new("UICorner")
    cCorner.CornerRadius = UDim.new(0, 6)
    cCorner.Parent = card

    local cText = Instance.new("TextLabel")
    cText.Size = UDim2.new(1, -40, 1, 0)
    cText.Position = UDim2.new(0, 10, 0, 0)
    cText.BackgroundTransparency = 1
    cText.Text = title
    cText.TextColor3 = colors.text
    cText.Font = Enum.Font.GothamMedium
    cText.TextSize = 12
    cText.TextXAlignment = Enum.TextXAlignment.Left
    cText.Parent = card

    local cBtn = Instance.new("TextButton")
    cBtn.Size = UDim2.new(1, 0, 1, 0)
    cBtn.BackgroundTransparency = 1
    cBtn.Text = ""
    cBtn.Parent = card

    local cArrow = Instance.new("TextLabel")
    cArrow.Size = UDim2.new(0, 20, 1, 0)
    cArrow.Position = UDim2.new(1, -25, 0, 0)
    cArrow.BackgroundTransparency = 1
    cArrow.Text = ">"
    cArrow.TextColor3 = colors.textDim
    cArrow.Font = Enum.Font.GothamBold
    cArrow.TextSize = 14
    cArrow.Parent = card

    cBtn.MouseButton1Click:Connect(function()
        TweenService:Create(settingsMainPage, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(-1, 0, 0, 0)}):Play()
        TweenService:Create(targetPage, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
    end)
end

createSettingsCard(settingsMainPage, "Настройки подсветки", 10, highlightSubPage)
createSettingsCard(settingsMainPage, "Игровой процесс (FOV)", 62, gameplaySubPage)
createSettingsCard(settingsMainPage, "Дополнительные настройки", 114, extraSubPage)
createSettingsCard(settingsMainPage, "Место наводки (R6)", 166, aimPointSubPage)

-- ========== ЛОГИКА ОТКРЫТИЯ/ЗАКРЫТИЯ НАСТРОЕК ==========
local settingsOpen = false
settingsBtn.MouseButton1Click:Connect(function()
    settingsOpen = not settingsOpen
    if settingsOpen then
        settingsBtn.TextColor3 = colors.green
        TweenService:Create(mainContent, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(-1, 0, 0, 0)}):Play()
        TweenService:Create(settingsContent, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
    else
        settingsBtn.TextColor3 = colors.accentBright
        TweenService:Create(mainContent, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
        TweenService:Create(settingsContent, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(1, 0, 0, 0)}):Play()
        settingsMainPage.Position = UDim2.new(0, 0, 0, 0)
        highlightSubPage.Position = UDim2.new(1, 0, 0, 0)
        gameplaySubPage.Position = UDim2.new(1, 0, 0, 0)
        extraSubPage.Position = UDim2.new(1, 0, 0, 0)
        aimPointSubPage.Position = UDim2.new(1, 0, 0, 0)
        if currentColorTarget then closePalette() end
    end
end)

-- ========== ОБНОВЛЕНИЕ СПИСКА ИГРОКОВ (НОВАЯ ВЕРСИЯ С DISPLAYNAME И @NAME) ==========
updatePlayerList = function()
    for _, child in pairs(scrollingFrame:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local isSelected = false
            local isPending = false
            for _, entry in pairs(selectedPlayers) do
                if not isPendingPlayer(entry) and entry == player then
                    isSelected = true
                    break
                elseif isPendingPlayer(entry) and entry.UserId == player.UserId then
                    isSelected = true
                    isPending = true
                    break
                end
            end

            local playerCard = Instance.new("Frame")
            playerCard.Size = UDim2.new(0, 100, 0, 96)
            playerCard.BackgroundColor3 = isSelected and colors.accentDark or colors.elementBg
            playerCard.BorderSizePixel = 1
            playerCard.BorderColor3 = isSelected and colors.accent or colors.border
            playerCard.Parent = scrollingFrame

            local pCorner = Instance.new("UICorner")
            pCorner.CornerRadius = UDim.new(0, 6)
            pCorner.Parent = playerCard

            local avatarImg = Instance.new("ImageLabel")
            avatarImg.Size = UDim2.new(0, 40, 0, 40)
            avatarImg.Position = UDim2.new(0.5, -20, 0, 10)
            avatarImg.BackgroundColor3 = colors.bg
            avatarImg.BorderSizePixel = 0
            avatarImg.Parent = playerCard
            local avatarCorner = Instance.new("UICorner")
            avatarCorner.CornerRadius = UDim.new(1, 0)
            avatarCorner.Parent = avatarImg

            task.spawn(function()
                pcall(function()
                    local thumb = Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
                    avatarImg.Image = thumb
                end)
            end)

            -- Верхнее имя (DisplayName) – крупнее
            local displayNameLabel = Instance.new("TextLabel")
            displayNameLabel.Size = UDim2.new(1, -8, 0, 18)
            displayNameLabel.Position = UDim2.new(0, 4, 0, 54)
            displayNameLabel.BackgroundTransparency = 1
            displayNameLabel.Text = player.DisplayName
            displayNameLabel.TextColor3 = colors.text
            displayNameLabel.TextSize = 12
            displayNameLabel.Font = Enum.Font.GothamBold
            displayNameLabel.TextScaled = false
            displayNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
            displayNameLabel.Parent = playerCard

            -- Нижнее имя (@Name) – мельче
            local userNameLabel = Instance.new("TextLabel")
            userNameLabel.Size = UDim2.new(1, -8, 0, 16)
            userNameLabel.Position = UDim2.new(0, 4, 0, 74)
            userNameLabel.BackgroundTransparency = 1
            userNameLabel.Text = "@" .. player.Name
            userNameLabel.TextColor3 = colors.textDim
            userNameLabel.TextSize = 10
            userNameLabel.Font = Enum.Font.GothamMedium
            userNameLabel.TextScaled = false
            userNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
            userNameLabel.Parent = playerCard

            local pBtn = Instance.new("TextButton")
            pBtn.Size = UDim2.new(1, 0, 1, 0)
            pBtn.BackgroundTransparency = 1
            pBtn.Text = ""
            pBtn.Parent = playerCard

            pBtn.MouseButton1Click:Connect(function()
                if isSelected then
                    for i, entry in pairs(selectedPlayers) do
                        if (not isPendingPlayer(entry) and entry == player) or (isPendingPlayer(entry) and entry.UserId == player.UserId) then
                            table.remove(selectedPlayers, i)
                            break
                        end
                    end
                    removePlayerHighlight(player)
                    removeAimDot(player)
                    if characterAddedConnections[player] then
                        characterAddedConnections[player]:Disconnect()
                        characterAddedConnections[player] = nil
                    end
                    playerCard.BackgroundColor3 = colors.elementBg
                    playerCard.BorderColor3 = colors.border
                    isSelected = false
                else
                    table.insert(selectedPlayers, player)
                    updatePlayerHighlight(player)
                    setupCharacterAddedListener(player)
                    playerCard.BackgroundColor3 = colors.accentDark
                    playerCard.BorderColor3 = colors.accent
                    isSelected = true
                end
                saveSelectedPlayers()
                if updateSelectedInfo then updateSelectedInfo() end
            end)
        end
    end
end

-- ========== ПОДКЛЮЧЕНИЕ ИГРОКОВ ==========
table.insert(inputConnections, Players.PlayerAdded:Connect(function(player)
    task.wait(1)
    resolvePendingPlayers()
    if updatePlayerList then updatePlayerList() end
end))

table.insert(inputConnections, Players.PlayerRemoving:Connect(function(player)
    removePlayerHighlight(player)
    removeAimDot(player)
    if characterAddedConnections[player] then
        characterAddedConnections[player]:Disconnect()
        characterAddedConnections[player] = nil
    end
    for i, entry in pairs(selectedPlayers) do
        if entry == player then
            selectedPlayers[i] = {Name = player.Name, UserId = player.UserId, Pending = true}
            break
        end
    end
    if currentTarget == player then
        aimLockEnabled = false
        currentTarget = nil
        currentAimPart = nil
        statusValue.Text = "ВЫКЛ"
        statusValue.TextColor3 = colors.red
    end
    if updatePlayerList then updatePlayerList() end
    if updateSelectedInfo then updateSelectedInfo() end
end))

local function handleInput(input, gpe)
    if gpe then return end
    if input.KeyCode == Settings.AimLockKey then
        if aimLockEnabled then
            aimLockEnabled = false
            currentTarget = nil
            currentAimPart = nil
            statusValue.Text = "ВЫКЛ"
            statusValue.TextColor3 = colors.red
            print("[AIM] AimLock выключен")
        else
            captureTarget()
        end
    elseif input.KeyCode == Settings.MenuKey then
        menuVisible = not menuVisible
        frame.Visible = menuVisible
    end
end

table.insert(inputConnections, UserInputService.InputBegan:Connect(handleInput))

renderConnection = RunService.RenderStepped:Connect(function()
    if not scriptActive then return end

    for _, entry in pairs(selectedPlayers) do
        if not isPendingPlayer(entry) and entry ~= LocalPlayer then
            updateAimDot(entry)
        end
    end

    if aimLockEnabled and currentTarget then
        if isPlayerAlive(currentTarget) then
            aimAtTarget(currentTarget)
        else
            aimLockEnabled = false
            currentTarget = nil
            currentAimPart = nil
            statusValue.Text = "ВЫКЛ"
            statusValue.TextColor3 = colors.red
            print("[AIM] Цель мертва, AimLock сброшен")
        end
    end
end)

-- ========== ИНИЦИАЛИЗАЦИЯ ==========
loadSettings()
loadSelectedPlayers()
resolvePendingPlayers()

for _, entry in pairs(selectedPlayers) do
    if not isPendingPlayer(entry) then
        setupCharacterAddedListener(entry)
    end
end

if Settings.FOVEnabled then
    Camera.FieldOfView = Settings.FieldOfView
end

updateSelectedInfo()
updatePlayerList()
updateColorPreviews()
-- Обновляем высоту списка
updateScrollingFrameHeight()
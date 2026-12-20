-- ============================================================
-- Pallet Spawner & Customizer (Custom UI with Keybind & Toggle)
-- ============================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local camera = Workspace.CurrentCamera

-- Настройки по умолчанию
local config = {
    Text = "leyakᶠᶸᶜᵏᵧₒᵤ!",
    Color = Color3.fromRGB(240, 190, 60),
    OnlyMyToys = true,
    Keybind = Enum.KeyCode.E, -- Клавиша по умолчанию
    KeybindEnabled = true     -- Включен ли бинд
}

local connections = {}

--------------------------------------------------------------------------------
-- 1. Логика спавна паллет перед игроком
--------------------------------------------------------------------------------

local MenuToys = ReplicatedStorage:WaitForChild("MenuToys")
local STE = MenuToys:WaitForChild("SpawnToyRemoteFunction")

local inventory = Workspace:FindFirstChild(localPlayer.Name .. "SpawnedInToys")
if not inventory then
    inventory = Workspace:WaitForChild(localPlayer.Name .. "SpawnedInToys", 15)
end

local spawnMutex = false

local function SpawnPallet()
    local character = localPlayer.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    if spawnMutex then return end
    spawnMutex = true

    -- Спавним паллету прямо перед игроком (по направлению взгляда/позиции)
    local spawnCFrame = CFrame.new(hrp.Position + hrp.CFrame.LookVector * 5 + Vector3.new(0, 2, 0))

    task.spawn(function()
        pcall(function()
            STE:InvokeServer("WoodenPalette", spawnCFrame, Vector3.new())
        end)
    end)

    task.wait(0.2)
    spawnMutex = false
end

--------------------------------------------------------------------------------
-- 2. Логика кастомизации паллет
--------------------------------------------------------------------------------

local TEXT_POSITIONS = {
    Top = { Position = UDim2.new(0.5, 0, 0.15, 0), Rotation = 0 },
    Bottom = { Position = UDim2.new(0.5, 0, 0.85, 0), Rotation = 180 },
    Left = { Position = UDim2.new(0.15, 0, 0.5, 0), Rotation = -90 },
    Right = { Position = UDim2.new(0.85, 0, 0.5, 0), Rotation = 90 }
}

local function applyCustomization(model)
    local mainPart = nil

    for _, part in ipairs(model:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Color = config.Color
            if not mainPart or part.Size.Magnitude > mainPart.Size.Magnitude then
                mainPart = part
            end
        end
    end

    if mainPart then
        local surfaceGui = mainPart:FindFirstChild("LeyakEdgeGui")
        if not surfaceGui then
            surfaceGui = Instance.new("SurfaceGui")
            surfaceGui.Name = "LeyakEdgeGui"
            surfaceGui.Face = Enum.NormalId.Top
            surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
            surfaceGui.PixelsPerStud = 70
            surfaceGui.Parent = mainPart

            for _, posConfig in pairs(TEXT_POSITIONS) do
                local frame = Instance.new("Frame")
                frame.Size = UDim2.new(1, 0, 0.4, 0)
                frame.AnchorPoint = Vector2.new(0.5, 0.5)
                frame.Position = posConfig.Position
                frame.BackgroundTransparency = 1
                frame.Rotation = posConfig.Rotation
                frame.Parent = surfaceGui

                local textLabel = Instance.new("TextLabel")
                textLabel.Name = "CustomTextLabel"
                textLabel.Size = UDim2.new(1, 0, 1, 0)
                textLabel.AnchorPoint = Vector2.new(0.5, 0.5)
                textLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
                textLabel.BackgroundTransparency = 1
                textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                textLabel.TextSize = 55
                textLabel.Font = Enum.Font.GothamBold
                textLabel.Parent = frame
            end
        end

        for _, frame in ipairs(surfaceGui:GetChildren()) do
            if frame:IsA("Frame") and frame:FindFirstChild("CustomTextLabel") then
                frame.CustomTextLabel.Text = config.Text
            end
        end
    end
end

local function isPallet(obj)
    local name = obj.Name:lower()
    return name:find("palette") or name:find("pallet")
end

local function updateTargetFolder()
    for _, conn in ipairs(connections) do
        conn:Disconnect()
    end
    table.clear(connections)

    local targetContainer = Workspace
    if config.OnlyMyToys then
        local folderName = localPlayer.Name .. "SpawnedInToys"
        targetContainer = Workspace:FindFirstChild(folderName) or Workspace:WaitForChild(folderName, 5)
    end

    if not targetContainer then return end

    local function checkAndProcess(obj)
        if isPallet(obj) then
            task.wait(0.05)
            applyCustomization(obj)
        end
    end

    for _, obj in ipairs(targetContainer:GetDescendants()) do
        checkAndProcess(obj)
    end

    table.insert(connections, targetContainer.DescendantAdded:Connect(checkAndProcess))
end

local function refreshAllPallets()
    updateTargetFolder()
end

--------------------------------------------------------------------------------
-- 3. Интерфейс (UI) с полем Keybind и Toggle
--------------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PalletSpawnerCustomizerGui"
screenGui.ResetOnSpawn = false

pcall(function()
    screenGui.Parent = CoreGui
end)
if not screenGui.Parent then
    screenGui.Parent = localPlayer:WaitForChild("PlayerGui")
end

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 260, 0, 310)
mainFrame.Position = UDim2.new(0.05, 0, 0.3, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = mainFrame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Text = "Паллеты: Спавн и Настройки"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.Parent = mainFrame

-- Поле ввода текста
local textInput = Instance.new("TextBox")
textInput.Size = UDim2.new(0.9, 0, 0, 32)
textInput.Position = UDim2.new(0.05, 0, 0.13, 0)
textInput.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
textInput.TextColor3 = Color3.fromRGB(255, 255, 255)
textInput.PlaceholderText = "Текст на паллете..."
textInput.Text = config.Text
textInput.Font = Enum.Font.Gotham
textInput.TextSize = 12
textInput.Parent = mainFrame

local textCorner = Instance.new("UICorner")
textCorner.CornerRadius = UDim.new(0, 6)
textCorner.Parent = textInput

-- Поле ввода цвета (RGB)
local colorInput = Instance.new("TextBox")
colorInput.Size = UDim2.new(0.9, 0, 0, 32)
colorInput.Position = UDim2.new(0.05, 0, 0.27, 0)
colorInput.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
colorInput.TextColor3 = Color3.fromRGB(255, 255, 255)
colorInput.PlaceholderText = "RGB (например: 240, 190, 60)"
colorInput.Text = "240, 190, 60"
colorInput.Font = Enum.Font.Gotham
colorInput.TextSize = 12
colorInput.Parent = mainFrame

local colorCorner = Instance.new("UICorner")
colorCorner.CornerRadius = UDim.new(0, 6)
colorCorner.Parent = colorInput

-- Поле ввода клавиши (Input Keybind)
local keyInput = Instance.new("TextBox")
keyInput.Size = UDim2.new(0.9, 0, 0, 32)
keyInput.Position = UDim2.new(0.05, 0, 0.41, 0)
keyInput.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
keyInput.TextColor3 = Color3.fromRGB(255, 255, 255)
keyInput.Text = "E"
keyInput.PlaceholderText = "Клавиша (напр. E, F, Q)"
keyInput.Font = Enum.Font.Gotham
keyInput.TextSize = 12
keyInput.Parent = mainFrame

local keyCorner = Instance.new("UICorner")
keyCorner.CornerRadius = UDim.new(0, 6)
keyCorner.Parent = keyInput

-- Toggle: Включение/выключение keybind'а
local keyToggleBtn = Instance.new("TextButton")
keyToggleBtn.Size = UDim2.new(0.9, 0, 0, 32)
keyToggleBtn.Position = UDim2.new(0.05, 0, 0.55, 0)
keyToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 80)
keyToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
keyToggleBtn.Text = "Keybind: ВКЛ"
keyToggleBtn.Font = Enum.Font.GothamBold
keyToggleBtn.TextSize = 12
keyToggleBtn.Parent = mainFrame

local keyToggleCorner = Instance.new("UICorner")
keyToggleCorner.CornerRadius = UDim.new(0, 6)
keyToggleCorner.Parent = keyToggleBtn

-- Toggle: Только мои игрушки
local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(0.9, 0, 0, 32)
toggleBtn.Position = UDim2.new(0.05, 0, 0.69, 0)
toggleBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 80)
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Text = "Only My Toys: ВКЛ"
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 12
toggleBtn.Parent = mainFrame

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 6)
toggleCorner.Parent = toggleBtn

-- Кнопка спавна паллеты вручную
local spawnBtn = Instance.new("TextButton")
spawnBtn.Size = UDim2.new(0.9, 0, 0, 32)
spawnBtn.Position = UDim2.new(0.05, 0, 0.83, 0)
spawnBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 200)
spawnBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
spawnBtn.Text = "Спавн паллеты"
spawnBtn.Font = Enum.Font.GothamBold
spawnBtn.TextSize = 12
spawnBtn.Parent = mainFrame

local spawnCorner = Instance.new("UICorner")
spawnCorner.CornerRadius = UDim.new(0, 6)
spawnCorner.Parent = spawnBtn

--------------------------------------------------------------------------------
-- 4. Обработчики событий UI и Бинда
--------------------------------------------------------------------------------

textInput:GetPropertyChangedSignal("Text"):Connect(function()
    config.Text = textInput.Text
    refreshAllPallets()
end)

colorInput:GetPropertyChangedSignal("Text"):Connect(function()
    local r, g, b = colorInput.Text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
    if r and g and b then
        config.Color = Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b))
        refreshAllPallets()
    end
end)

keyInput.FocusLost:Connect(function()
    local text = keyInput.Text:upper()
    if #text > 0 then
        local keyName = text:sub(1, 1)
        local success, keyCode = pcall(function()
            return Enum.KeyCode[keyName]
        end)
        if success and keyCode then
            config.Keybind = keyCode
            keyInput.Text = keyName
        else
            keyInput.Text = tostring(config.Keybind.Name)
        end
    end
end)

keyToggleBtn.MouseButton1Click:Connect(function()
    config.KeybindEnabled = not config.KeybindEnabled
    if config.KeybindEnabled then
        keyToggleBtn.Text = "Keybind: ВКЛ"
        keyToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 80)
    else
        keyToggleBtn.Text = "Keybind: ВЫКЛ"
        keyToggleBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    end
end)

toggleBtn.MouseButton1Click:Connect(function()
    config.OnlyMyToys = not config.OnlyMyToys
    if config.OnlyMyToys then
        toggleBtn.Text = "Only My Toys: ВКЛ"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 80)
    else
        toggleBtn.Text = "Only My Toys: ВЫКЛ"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    end
    refreshAllPallets()
end)

spawnBtn.MouseButton1Click:Connect(function()
    SpawnPallet()
end)

-- Отслеживание нажатия клавиши бинда
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if config.KeybindEnabled and input.KeyCode == config.Keybind then
        SpawnPallet()
    end
end)

-- Старт
updateTargetFolder()

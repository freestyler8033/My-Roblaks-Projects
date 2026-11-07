local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

-- Состояния
local currentFOV = 70   -- Текущее значение для матрицы (плавно меняется)
local targetFOV = 70    -- Целевое значение (куда тянется ползунок)
local isMatrixActive = false 
local baseMatrixFOV = 120

---------------------------------------------------------
-- 1. РЕНДЕР И ПЛАВНАЯ ИНТЕРПОЛЯЦИЯ (TWEEN)
---------------------------------------------------------
RunService.RenderStepped:Connect(function(dt)
    -- Если ползунок не двигается, всё равно обновляем плавно (dt * скорость)
    local speed = 10 -- Скорость смягчения (чем больше, тем быстрее)
    
    -- Плавно подводим currentFOV к targetFOV
    if math.abs(currentFOV - targetFOV) > 0.1 then
        currentFOV = currentFOV + (targetFOV - currentFOV) * math.min(dt * speed, 1)
    else
        currentFOV = targetFOV
    end

    -- Если матрица выключена, мы не лезем в камеру
    if not isMatrixActive then
        return 
    end

    -- Матричный режим активен (> 120)
    camera.FieldOfView = baseMatrixFOV 
    
    local halfY = camera.ViewportSize.Y / 2
    if halfY > 0 then
        -- Плавное изменение матрицы на основе currentFOV
        local dv = (math.tan(math.rad(baseMatrixFOV / 2)) / math.tan(math.rad(currentFOV / 2)))
        camera.CFrame = camera.CFrame * CFrame.new(0, 0, 0, dv, 0, 0, 0, dv, 0, 0, 0, 1)
    end
end)

---------------------------------------------------------
-- 2. СОЗДАНИЕ ИНТЕРФЕЙСА (GUI)
---------------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "UnifiedFOVMenu"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.Size = UDim2.new(0, 300, 0, 200)
frame.Position = UDim2.new(0, 20, 0.5, -100)
frame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundTransparency = 1
title.Text = "Плавный Регулятор FOV (1-170)"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 16
title.Font = Enum.Font.SourceSansBold
title.Parent = frame

local function createUnifiedSlider(posY, minVal, maxVal, defaultVal, onChange)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -20, 0, 20)
    label.Position = UDim2.new(0, 10, 0, posY)
    label.BackgroundTransparency = 1
    label.Text = string.format("Общий FOV: %d (Стандарт)", defaultVal)
    label.TextColor3 = Color3.fromRGB(200, 200, 200)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.SourceSans
    label.TextSize = 14
    label.Parent = frame

    -- bg - это "фон" ползунка, но по нему мы будем кликать
    local bg = Instance.new("TextButton") -- Заменили Frame на TextButton для лучшего перехвата кликов
    bg.Size = UDim2.new(1, -20, 0, 12)
    bg.Position = UDim2.new(0, 10, 0, posY + 22)
    bg.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    bg.BorderSizePixel = 0
    bg.Text = ""
    bg.AutoButtonColor = false
    bg.Parent = frame
    
    local bgCorner = Instance.new("UICorner")
    bgCorner.CornerRadius = UDim.new(0, 6)
    bgCorner.Parent = bg

    local fill = Instance.new("Frame")
    local startRel = (defaultVal - minVal) / (maxVal - minVal)
    fill.Size = UDim2.new(startRel, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(0, 162, 255)
    fill.BorderSizePixel = 0
    fill.Parent = bg
    
    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(0, 6)
    fillCorner.Parent = fill

    local isDragging = false

    local function updateInput(input)
        local posX = math.clamp(input.Position.X - bg.AbsolutePosition.X, 0, bg.AbsoluteSize.X)
        local rel = posX / bg.AbsoluteSize.X
        fill.Size = UDim2.new(rel, 0, 1, 0)
        
        local val = math.floor(minVal + (maxVal - minVal) * rel)
        
        -- Меняем только targetFOV, плавное изменение произойдет в RenderStepped
        targetFOV = val
        onChange(val)
        
        if val <= baseMatrixFOV then
            fill.BackgroundColor3 = Color3.fromRGB(0, 162, 255)
            label.Text = string.format("Общий FOV: %d (Стандарт)", val)
            isMatrixActive = false 
            -- В стандартном режиме камера тоже должна плавно меняться
            -- Для этого используем TweenService (так как мы не в матрице)
            game:GetService("TweenService"):Create(camera, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {FieldOfView = val}):Play()
        else
            fill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
            label.Text = string.format("Общий FOV: %d (Матричный / Искажение)", val)
            isMatrixActive = true 
        end
    end

    bg.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = true
            updateInput(input)
            -- Отключаем перетаскивание меню на время клика по ползунку
            frame.Active = false 
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = false
            -- Возвращаем возможность перетаскивать меню
            frame.Active = true 
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateInput(input)
        end
    end)

    return {
        Set = function(val)
            local rel = (val - minVal) / (maxVal - minVal)
            fill.Size = UDim2.new(rel, 0, 1, 0)
            targetFOV = val
            if val <= baseMatrixFOV then
                fill.BackgroundColor3 = Color3.fromRGB(0, 162, 255)
                label.Text = string.format("Общий FOV: %d (Стандарт)", val)
            else
                fill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
                label.Text = string.format("Общий FOV: %d (Матричный / Искажение)", val)
            end
        end
    }
end

local fovSlider = createUnifiedSlider(45, 1, 170, currentFOV, function(val)
    -- Здесь мы больше не присваиваем currentFOV напрямую, 
    -- так как это делает RenderStepped
end)

local resetButton = Instance.new("TextButton")
resetButton.Size = UDim2.new(1, -20, 0, 35)
resetButton.Position = UDim2.new(0, 10, 0, 120)
resetButton.BackgroundColor3 = Color3.fromRGB(215, 60, 60)
resetButton.Text = "Сбросить к 70 (Default)"
resetButton.TextColor3 = Color3.fromRGB(255, 255, 255)
resetButton.Font = Enum.Font.SourceSansBold
resetButton.TextSize = 14
resetButton.Parent = frame

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 6)
btnCorner.Parent = resetButton

resetButton.MouseButton1Click:Connect(function()
    targetFOV = 70
    currentFOV = 70 -- Мгновенно для матрицы
    isMatrixActive = false
    game:GetService("TweenService"):Create(camera, TweenInfo.new(0.2), {FieldOfView = 70}):Play()
    fovSlider.Set(70)
end)
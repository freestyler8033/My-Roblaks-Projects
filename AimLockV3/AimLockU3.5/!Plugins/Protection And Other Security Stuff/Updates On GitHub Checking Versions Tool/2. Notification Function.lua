-- Проверяем, существует ли уже старое уведомление, и удаляем его (чтобы не спамить окна)
local CoreGui = game:GetService("CoreGui")
if CoreGui:FindFirstChild("UpdateNotificationUI") then
    CoreGui.UpdateNotificationUI:Destroy()
end

-- Создаем главный контейнер (ScreenGui)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "UpdateNotificationUI"
ScreenGui.ResetOnSpawn = false

-- Защита от обнаружения / привязка к CoreGui (если поддерживается инжектором)
if syn and syn.protect_gui then
    syn.protect_gui(ScreenGui)
    ScreenGui.Parent = CoreGui
elseif gethui then
    ScreenGui.Parent = gethui()
else
    ScreenGui.Parent = CoreGui
end

-- Основная плашка уведомления
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 320, 0, 110)
-- Позиция: правый нижний угол экрана
MainFrame.Position = UDim2.new(1, -340, 1, -130)
MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui

-- Скругление углов плашки
local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 8)
UICorner.Parent = MainFrame

-- Тонкая рамка для красоты
local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(60, 60, 75)
UIStroke.Thickness = 1
UIStroke.Parent = MainFrame

-- Заголовок уведомления
local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -20, 0, 25)
TitleLabel.Position = UDim2.new(0, 10, 0, 10)
TitleLabel.BackgroundTransparency = 1
TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLabel.TextSize = 16
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Text = "✨ Доступно обновление!"
TitleLabel.Parent = MainFrame

-- Текст с описанием версий
local DescLabel = Instance.new("TextLabel")
DescLabel.Size = UDim2.new(1, -20, 0, 25)
DescLabel.Position = UDim2.new(0, 10, 0, 35)
DescLabel.BackgroundTransparency = 1
DescLabel.TextColor3 = Color3.fromRGB(170, 170, 180)
DescLabel.TextSize = 13
DescLabel.Font = Enum.Font.Gotham
DescLabel.TextXAlignment = Enum.TextXAlignment.Left
DescLabel.Text = "Версия 1.0.1 уже на GitHub. Твоя версия устарела."
DescLabel.Parent = MainFrame

-- Кнопка действия (Обновить / Скачать)
local UpdateButton = Instance.new("TextButton")
UpdateButton.Size = UDim2.new(0, 145, 0, 30)
UpdateButton.Position = UDim2.new(0, 10, 1, -40)
UpdateButton.BackgroundColor3 = Color3.fromRGB(0, 162, 255)
UpdateButton.BorderSizePixel = 0
UpdateButton.TextColor3 = Color3.fromRGB(255, 255, 255)
UpdateButton.TextSize = 13
UpdateButton.Font = Enum.Font.GothamSemibold
UpdateButton.Text = "Обновить"
UpdateButton.Parent = MainFrame

local BtnCorner1 = Instance.new("UICorner")
BtnCorner1.CornerRadius = UDim.new(0, 6)
BtnCorner1.Parent = UpdateButton

-- Кнопка закрытия (Закрыть / Позже)
local CloseButton = Instance.new("TextButton")
CloseButton.Size = UDim2.new(0, 145, 0, 30)
CloseButton.Position = UDim2.new(0, 165, 1, -40)
CloseButton.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
CloseButton.BorderSizePixel = 0
CloseButton.TextColor3 = Color3.fromRGB(200, 200, 200)
CloseButton.TextSize = 13
CloseButton.Font = Enum.Font.GothamSemibold
CloseButton.Text = "Позже"
CloseButton.Parent = MainFrame

local BtnCorner2 = Instance.new("UICorner")
BtnCorner2.CornerRadius = UDim.new(0, 6)
BtnCorner2.Parent = CloseButton

--- Логика нажатий кнопок ---

-- При нажатии на "Позже" плавно или резко убираем интерфейс
CloseButton.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
end)

-- При нажатии на "Обновить" (например, подгружаем новый код)
UpdateButton.MouseButton1Click:Connect(function()
    UpdateButton.Text = "Загрузка..."
    
    -- Пример автоматической загрузки и выполнения свежего скрипта:
    local success, err = pcall(function()
        local freshCode = game:HttpGet("https://raw.githubusercontent.com/ТвойНик/ТвойРепозиторий/main/main.lua?nocache=" .. os.time())
        loadstring(freshCode)()
    end)
    
    if success then
        ScreenGui:Destroy()
    else
        UpdateButton.Text = "Ошибка!"
        warn("Не удалось обновить скрипт: " .. tostring(err))
    end
end)

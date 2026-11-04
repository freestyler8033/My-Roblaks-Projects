-- Загружаем библиотеку (используй свой путь/функцию загрузки)
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/deividcomsono/Obsidian/main/Library.lua"))()

local Window = Library:CreateWindow({
    Title = "Rainbow Controls",
    Footer = "15 Effects",
    Size = UDim2.fromOffset(600, 500),
    Center = true,
})

local Tab = Window:AddTab("Rainbow", "palette")

-- Наш список эффектов
local elements = {
    { id = "AKFill", name = "Anti-Kick Fill", default = Color3.fromRGB(255, 0, 0) },
    { id = "AKOutline", name = "Anti-Kick Outline", default = Color3.fromRGB(255, 255, 255) },
    { id = "ForcefieldChar", name = "Forcefield Char", default = Color3.fromRGB(0, 255, 255) },
    { id = "ChinaHat", name = "China Hat", default = Color3.fromRGB(255, 170, 70) },
    { id = "NameEspFill", name = "Name ESP Fill", default = Color3.fromRGB(255, 255, 255) },
    { id = "NameOutline", name = "Name Outline", default = Color3.fromRGB(0, 0, 0) },
    { id = "HighlightFill", name = "Highlight Fill", default = Color3.fromRGB(255, 0, 0) },
    { id = "HighlightOutline", name = "Highlight Outline", default = Color3.fromRGB(255, 255, 255) },
    { id = "PCLDFill", name = "PCLD Fill", default = Color3.fromRGB(197, 0, 204) },
    { id = "PCLDOutline", name = "PCLD Outline", default = Color3.fromRGB(0, 0, 0) },
    { id = "PCLDNameFill", name = "PCLD Name Fill", default = Color3.fromRGB(255, 255, 255) },
    { id = "PCLDNameOutline", name = "PCLD Name Outline", default = Color3.fromRGB(0, 0, 0) },
    { id = "StickyFill", name = "Sticky Fill", default = Color3.fromRGB(255, 0, 0) },
    { id = "StickyOutline", name = "Sticky Outline", default = Color3.fromRGB(0, 0, 0) },
    { id = "BlackholeFill", name = "Blackhole Fill", default = Color3.fromRGB(0, 255, 255) },
}

local ColorStates = {}
for _, data in ipairs(elements) do
    ColorStates[data.id] = { Value = data.default, IsRainbow = false }
end

-- Функция обновления цвета (сюда можно вписать применение к объектам игры)
local function UpdateColor(id, color)
    ColorStates[id].Value = color
    -- Пример: if id == "ChinaHat" then workspace.Rainbow_Hat.Color = color end
end

for i = 1, #elements, 5 do
    local group = Tab:AddLeftGroupbox("Group " .. math.ceil(i / 5))
    
    for j = i, math.min(i + 4, #elements) do
        local data = elements[j]
        
        -- 1. Создаем Toggle
        local toggle = group:AddToggle(data.id .. "Toggle", {
            Text = data.name,
            Default = false,
        })

        -- 2. Создаем штатный ColorPicker Obsidian
        local picker = toggle:AddColorPicker(data.id .. "Color", {
            Default = data.default,
            Title = data.name .. " Color",
            Callback = function(color)
                -- Вызываем обновление только если радуга выключена
                if not ColorStates[data.id].IsRainbow then
                    UpdateColor(data.id, color)
                end
            end
        })

        -- 3. Внедряем кнопку Rainbow внутрь меню пикера
        task.defer(function()
            -- В Obsidian меню пикера доступно через picker.ColorMenu
            local menu = picker.ColorMenu
            if not menu or not menu.Menu then return end

            -- Находим футер (нижнюю панель) меню, чтобы вставить кнопку туда
            local footer = menu.Menu:FindFirstChild("FooterBackground")
            if not footer then return end

            -- Сдвигаем элементы футера вверх, чтобы освободить место для кнопки
            local footerBar = footer:FindFirstChild("Frame")
            if footerBar then
                footerBar.Position = UDim2.new(0, 0, 0, -20)
            end

            -- Создаем кнопку
            local rainbowBtn = Instance.new("TextButton")
            rainbowBtn.Size = UDim2.new(1, -12, 0, 20)
            rainbowBtn.Position = UDim2.new(0, 6, 1, 4) -- В самом низу
            rainbowBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
            rainbowBtn.TextColor3 = Color3.new(1, 1, 1)
            rainbowBtn.Text = "Rainbow: OFF"
            rainbowBtn.Font = Enum.Font.Gotham
            rainbowBtn.TextSize = 12
            rainbowBtn.ZIndex = 5
            rainbowBtn.Parent = footer
            
            -- Скругляем углы
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 4)
            corner.Parent = rainbowBtn

            -- Логика радуги
            rainbowBtn.MouseButton1Click:Connect(function()
                local state = ColorStates[data.id]
                state.IsRainbow = not state.IsRainbow
                
                if state.IsRainbow then
                    rainbowBtn.Text = "Rainbow: ON"
                    rainbowBtn.BackgroundColor3 = Color3.fromRGB(100, 50, 150)
                    toggle:SetValue(true) -- Включаем Toggle визуально

                    -- Запускаем цикл
                    task.spawn(function()
                        while state.IsRainbow do
                            local color = Color3.fromHSV(os.clock() / 5 % 1, 1, 1)
                            picker:SetValueRGB(color) -- Обновляем визуал в Obsidian
                            UpdateColor(data.id, color)
                            task.wait(0.05)
                        end
                        
                        rainbowBtn.Text = "Rainbow: OFF"
                        rainbowBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                    end)
                else
                    rainbowBtn.Text = "Rainbow: OFF"
                    rainbowBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                    toggle:SetValue(false)
                end
            end)
        end)
    end
end
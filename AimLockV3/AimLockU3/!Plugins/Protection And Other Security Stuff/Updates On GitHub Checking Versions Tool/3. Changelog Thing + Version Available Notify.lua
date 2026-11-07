local CoreGui = game:GetService("CoreGui")

-- Твоя текущая локальная версия
local CURRENT_VERSION = "2.9.1"

-- Ссылки на файлы в твоем репозитории (Raw)
local VERSION_URL = "https://raw.githubusercontent.com/ТвойНик/ТвойРепозиторий/main/version.txt"
local CHANGELOG_URL = "https://raw.githubusercontent.com/ТвойНик/ТвойРепозиторий/main/changelog.md"

-- Функции сравнения (из Шага 1)
local function parseVersion(vStr)
    vStr = vStr:gsub("%s+", "")
    local main, suffix = vStr:match("^([%d%.]+)(.*)$")
    main = main or vStr
    local maj, min, pat = main:match("^(%d+)%.(%d+)%.(%d+)")
    local w = 0
    if suffix:find("beta") then w = -1 elseif suffix:find("alpha") then w = -2 end
    return { major = tonumber(maj) or 0, minor = tonumber(min) or 0, patch = tonumber(pat) or 0, weight = w }
end

local function isNewer(curr, rem)
    local c, r = parseVersion(curr), parseVersion(rem)
    if r.major ~= c.major then return r.major > c.major end
    if r.minor ~= c.minor then return r.minor > c.minor end
    if r.patch ~= c.patch then return r.patch > c.patch end
    return r.weight > c.weight
end

-- Конвертер Markdown (из Шага 2)
local function parseMarkdown(text)
    text = text:gsub("#+%s*(.-)\n", "<b><font size='15' color='#00A2FF'>• %1</font></b>\n")
    text = text:gsub("%*%*(.-)%*%*", "<b>%1</b>")
    text = text:gsub("%*(.-)%*", "<i>%1</i>")
    text = text:gsub("`([^`]+)`", "<font color='#A0A0A0'>%1</font>")
    return text
end

-- Запрос данных с GitHub
local successVer, remoteVersion = pcall(function()
    return game:HttpGet(VERSION_URL .. "?nocache=" .. os.time()):gsub("%s+", "")
end)

if successVer and remoteVersion and isNewer(CURRENT_VERSION, remoteVersion) then
    -- Загружаем changelog.md
    local successLog, rawChangelog = pcall(function()
        return game:HttpGet(CHANGELOG_URL .. "?nocache=" .. os.time())
    end)
    
    local changelogText = successLog and parseMarkdown(rawChangelog) or "Не удалось загрузить список изменений."

    -- Удаляем старый UI, если был
    if CoreGui:FindFirstChild("UpdateUI") then CoreGui.UpdateUI:Destroy() end

    -- Создаем UI
    local ScreenGui = Instance.new("ScreenGui", CoreGui)
    ScreenGui.Name = "UpdateUI"
    
    local MainFrame = Instance.new("Frame", ScreenGui)
    MainFrame.Size = UDim2.new(0, 360, 0, 260)
    MainFrame.Position = UDim2.new(1, -380, 1, -280)
    MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    MainFrame.BorderSizePixel = 0
    
    Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 8)
    
    -- Заголовок
    local Title = Instance.new("TextLabel", MainFrame)
    Title.Size = UDim2.new(1, -20, 0, 30)
    Title.Position = UDim2.new(0, 10, 0, 10)
    Title.BackgroundTransparency = 1
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.TextSize = 16
    Title.Font = Enum.Font.GothamBold
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Text = "✨ Доступна версия " .. remoteVersion
    
    -- Окно с ченджелогом (ScrollingFrame для прокрутки длинного текста)
    local Scroll = Instance.new("ScrollingFrame", MainFrame)
    Scroll.Size = UDim2.new(1, -20, 0, 150)
    Scroll.Position = UDim2.new(0, 10, 0, 45)
    Scroll.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    Scroll.BorderSizePixel = 0
    Scroll.CanvasSize = UDim2.new(0, 0, 2, 0)
    Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Instance.new("UICorner", Scroll).CornerRadius = UDim.new(0, 6)

    local ChangelogLabel = Instance.new("TextLabel", Scroll)
    ChangelogLabel.Size = UDim2.new(1, -16, 1, 0)
    ChangelogLabel.Position = UDim2.new(0, 8, 0, 8)
    ChangelogLabel.BackgroundTransparency = 1
    ChangelogLabel.TextColor3 = Color3.fromRGB(200, 200, 210)
    ChangelogLabel.TextSize = 13
    ChangelogLabel.Font = Enum.Font.Gotham
    ChangelogLabel.TextXAlignment = Enum.TextXAlignment.Left
    ChangelogLabel.TextYAlignment = Enum.TextYAlignment.Top
    ChangelogLabel.RichText = true -- Включаем поддержку RichText для разметки!
    ChangelogLabel.TextWrapped = true
    ChangelogLabel.Text = changelogText

    -- Кнопка обновления
    local UpdateBtn = Instance.new("TextButton", MainFrame)
    UpdateBtn.Size = UDim2.new(0, 165, 0, 30)
    UpdateBtn.Position = UDim2.new(0, 10, 1, -40)
    UpdateBtn.BackgroundColor3 = Color3.fromRGB(0, 162, 255)
    UpdateBtn.Text = "Обновить"
    UpdateBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    UpdateBtn.Font = Enum.Font.GothamSemibold
    UpdateBtn.TextSize = 13
    Instance.new("UICorner", UpdateBtn).CornerRadius = UDim.new(0, 6)

    -- Кнопка закрытия
    local CloseBtn = Instance.new("TextButton", MainFrame)
    CloseBtn.Size = UDim2.new(0, 165, 0, 30)
    CloseBtn.Position = UDim2.new(0, 185, 1, -40)
    CloseBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    CloseBtn.Text = "Позже"
    CloseBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
    CloseBtn.Font = Enum.Font.GothamSemibold
    CloseBtn.TextSize = 13
    Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

    -- События кнопок
    CloseBtn.MouseButton1Click:Connect(function() ScreenGui:Destroy() end)
    
    UpdateBtn.MouseButton1Click:Connect(function()
        UpdateBtn.Text = "Загрузка..."
        local ok, code = pcall(function()
            return game:HttpGet("https://raw.githubusercontent.com/ТвойНик/ТвойРепозиторий/main/main.lua?nocache=" .. os.time())
        end)
        if ok then
            ScreenGui:Destroy()
            loadstring(code)()
        else
            UpdateBtn.Text = "Ошибка!"
        end
    end)
end

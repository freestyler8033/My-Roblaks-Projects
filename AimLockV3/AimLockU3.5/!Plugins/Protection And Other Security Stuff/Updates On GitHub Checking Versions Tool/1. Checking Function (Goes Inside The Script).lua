local CURRENT_VERSION = "1.0.0"
local VERSION_URL = "https://raw.githubusercontent.com/ТвойНик/ТвойРепозиторий/main/version.txt"

local success, response = pcall(function()
    return game:HttpGet(VERSION_URL)
end)

if success and response then
    local latestVersion = response:gsub("%s+", "")
    
    if latestVersion ~= CURRENT_VERSION then
        -- Вызываем наш блок создания UI, подставив актуальную версию в текст:
        -- (Здесь запускается код ScreenGui, приведённый выше)
    end
end

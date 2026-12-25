-- скрипт сборная солянка бу фрестуле v2.3 + фри гп



-- таглы

--==================================================
-- SERVICES & SETTINGS
--==================================================
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local selectedMode = "Break PCLD"
local enabled = true
local menuVisible = false

local MENU_KEY = Enum.KeyCode.BackSlash
local TOGGLE_KEY = Enum.KeyCode.T
local runToken = 0

-- Выгрузка предыдущей копии
local env = (getgenv and getgenv()) or _G
local CLEANUP_KEY = "__MiniResetAntiLagCleanup"

local previousUnload = env[CLEANUP_KEY]
if type(previousUnload) == "function" then
    previousUnload()
end

local alive = true
local connections = {}
local ownedGui = nil
local cleanupAntiLag = nil

-- Все подключения этой копии регистрируются здесь.
local function connect(signal, callback)
    local connection = signal:Connect(function(...)
        if not alive then return end
        callback(...)
    end)

    connections[#connections + 1] = connection
    return connection
end

local function unload()
    if not alive then return end

    alive = false
    enabled = false
    runToken = runToken + 1

    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end
    table.clear(connections)

    if cleanupAntiLag then
        local ok, err = pcall(cleanupAntiLag)
        if not ok then
            warn("[MiniReset AntiLag] Cleanup failed:", err)
        end
    end

    if ownedGui then
        ownedGui:Destroy()
        ownedGui = nil
    end

    if env[CLEANUP_KEY] == unload then
        env[CLEANUP_KEY] = nil
    end
end

env[CLEANUP_KEY] = unload

--==================================================
-- COMPACT UI (Уменьшено и перемещено вправо-вниз)
--==================================================
local ScreenGui = Instance.new("ScreenGui")
ownedGui = ScreenGui
ScreenGui.Name = "MiniResetUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(85, 57) -- Уменьшил ширину (было 145)
Main.Position = UDim2.new(1, -95, 1, -75) -- Справа-снизу (было по центру)
Main.BackgroundColor3 = Color3.fromRGB(20, 20, 23)
Main.BackgroundTransparency = 0.12
Main.BorderSizePixel = 0
Main.Visible = menuVisible
Main.Active = true
Main.Parent = ScreenGui

local function createOption(name, y)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, -8, 0, 17)
    button.Position = UDim2.fromOffset(4, y)
    button.BackgroundTransparency = 1
    button.BorderSizePixel = 0
    button.Text = name
    button.TextColor3 = Color3.fromRGB(230, 230, 235)
    button.TextSize = 11
    button.Font = Enum.Font.Gotham
    button.TextXAlignment = Enum.TextXAlignment.Left
    button.AutoButtonColor = false
    button.Parent = Main
    return button
end

local LoopButton = createOption("⚪ Loop Reset", 2)
local PCLDButton = createOption("⚪ Break PCLD", 19)

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -8, 0, 15)
Status.Position = UDim2.fromOffset(4, 39)
Status.BackgroundTransparency = 1
Status.TextColor3 = Color3.fromRGB(165, 165, 170)
Status.TextSize = 10
Status.Font = Enum.Font.Gotham
Status.TextXAlignment = Enum.TextXAlignment.Left
Status.Parent = Main

--==================================================
-- UI UPDATE
--==================================================
local function updateUI()
    LoopButton.Text = (selectedMode == "Loop Reset" and "🟢 " or "⚪ ") .. "Loop Reset"
    PCLDButton.Text = (selectedMode == "Break PCLD" and "🟢 " or "⚪ ") .. "Break PCLD"
    Status.Text = "Status: " .. (enabled and "ON" or "OFF")
    Main.Visible = menuVisible
end

--==================================================
-- CHARACTER HELPERS
--==================================================
local function isCurrent(token, mode)
    return alive and enabled and runToken == token and selectedMode == mode
end

local function waitForNextCharacter(token, mode)
    local newCharacter = nil
    local connection = connect(LocalPlayer.CharacterAdded, function(character)
        newCharacter = character
    end)
    while not newCharacter and isCurrent(token, mode) do task.wait() end
    connection:Disconnect()
    if not isCurrent(token, mode) then return nil end
    return newCharacter
end

local function forceDeathUntilRespawn(humanoid, token, mode, markBrokenOnRespawn)
    local newCharacter = nil
    local connection = connect(LocalPlayer.CharacterAdded, function(character)
        if markBrokenOnRespawn then
            character:SetAttribute("BrokenPCLD", true)
        end
        newCharacter = character
    end)
    while not newCharacter and isCurrent(token, mode) do
        if humanoid and humanoid.Parent then
            humanoid.Health = 0
            humanoid:ChangeState(Enum.HumanoidStateType.Dead)
        end

        task.wait()
    end
    connection:Disconnect()
    if not isCurrent(token, mode) then return nil end
    return newCharacter
end

--==================================================
-- LOOP RESET & BREAK PCLD
--==================================================
local function runLoopReset(token)
    while isCurrent(token, "Loop Reset") do
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then
            humanoid.Health = 0
        end
        task.wait(0.05)
    end
end

local function runBreakPCLD(token)
    local mode = "Break PCLD"

    while task.wait(0.1) do
        if not isCurrent(token, mode) then return end

        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")

        -- Персонаж ещё загружается: продолжаем ждать.
        if not humanoid then continue end

        -- На живом обработанном персонаже повторные смерти не нужны.
        local alreadyBroken = character:GetAttribute("BrokenPCLD")
            or humanoid:GetAttribute("BrokenPCLD")

        if alreadyBroken and humanoid.Health > 0 then
            continue
        end

        -- Первая смерть либо ожидание респавна после уже случившейся смерти.
        local firstCharacter
        if humanoid.Health > 0 then
            firstCharacter = forceDeathUntilRespawn(humanoid, token, mode)
        else
            firstCharacter = waitForNextCharacter(token, mode)
        end

        if not firstCharacter or not isCurrent(token, mode) then return end

        local firstHumanoid = firstCharacter:WaitForChild("Humanoid", 5)
        if not isCurrent(token, mode) then return end
        if not firstHumanoid then continue end

        -- Вторая смерть и ожидание следующего респавна.
        local secondCharacter = forceDeathUntilRespawn(firstHumanoid, token, mode, true)
        if not secondCharacter or not isCurrent(token, mode) then return end

        local secondHumanoid = secondCharacter:WaitForChild("Humanoid", 5)
        if not isCurrent(token, mode) then return end

        if secondHumanoid then
            secondHumanoid:SetAttribute("BrokenPCLD", true)
        end
    end
end

--==================================================
-- START / STOP LOGIC
--==================================================
local function startCurrentMode()
    runToken = runToken + 1
    local token = runToken
    if not enabled then updateUI() return end
    task.spawn(function()
        if selectedMode == "Loop Reset" then
            runLoopReset(token)
        elseif selectedMode == "Break PCLD" then
            runBreakPCLD(token)
        end
    end)
    updateUI()
end

local function selectMode(mode)
    if selectedMode == mode then return end
    selectedMode = mode
    startCurrentMode()
end

local function toggleEnabled()
    enabled = not enabled
    startCurrentMode()
end

--==================================================
-- DRAGGING (Перетаскивание мышкой)
--==================================================
local dragging = false
local dragStart
local startPosition

connect(Main.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPosition = Main.Position
    end
end)

connect(UIS.InputChanged, function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end
end)

connect(UIS.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

--==================================================
-- BUTTONS & HOTKEYS
--==================================================
connect(LoopButton.Activated, function()
    selectMode("Loop Reset")
end)

connect(PCLDButton.Activated, function()
    selectMode("Break PCLD")
end)

connect(UIS.InputBegan, function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == MENU_KEY then
        menuVisible = not menuVisible
        updateUI()
    elseif input.KeyCode == TOGGLE_KEY then
        toggleEnabled()
    end
end)

--==================================================
-- INITIAL STATE
--==================================================
updateUI()
startCurrentMode()





-- New Anti Lag (Resonance-style) | Toggle: Y
-- Disables CharacterAndBeamMove + all sticky/touchdetect scripts,
-- keeps them disabled after respawn, and filters packet lag via RakNet.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = Players.LocalPlayer
local antiLagEnabled = true
local charConn = nil

-- ===================== Remotes =====================
local function getRemote(folderName, remoteName, noEventsSuffix)
	local folder = ReplicatedStorage:FindFirstChild(folderName .. (noEventsSuffix and "" or "Events"))
	if not folder then return nil end
	return folder:FindFirstChild(remoteName)
end

local remotes = {
	Packet = getRemote("Grab", "ExtendGrabLine"),
	CreateGrabLine = getRemote("Grab", "CreateGrabLine"),
}

-- ===================== RakNet packet filter =====================
local function setRakNetPacketFilter(filterOn)
	if typeof(getconnections) ~= "function" then
		return
	end

	for _, remote in ipairs({ remotes.Packet, remotes.CreateGrabLine }) do
		if remote then
			local ok, connections = pcall(getconnections, remote.OnClientEvent)
			if ok and connections then
				for _, conn in ipairs(connections) do
					if conn.Disable and conn.Function then
						if filterOn then
							conn:Disable()
						elseif conn.Enable then
							conn:Enable()
						end
					end
				end
			end
		end
	end
end

-- ===================== Core apply =====================
local function applyDeepAntiLag(on)
	local ps = localPlayer:FindFirstChild("PlayerScripts")
	if ps then
		-- CharacterAndBeamMove
		local beam = ps:FindFirstChild("CharacterAndBeamMove")
		if beam then
			beam.Enabled = not on
		end

		-- Все sticky / touchdetect LocalScripts
		for _, desc in ipairs(ps:GetDescendants()) do
			if desc:IsA("LocalScript") then
				local name = desc.Name:lower()
				if name == "stickypartstouchdetection"
					or name:find("sticky", 1, true)
					or name:find("touchdetect", 1, true) then
					desc.Enabled = not on
				end
			end
		end
	end

	-- Packet lag filter
	setRakNetPacketFilter(on)
end

local function stopKeepAlive()
	if charConn then
		charConn:Disconnect()
		charConn = nil
	end
end

local function startKeepAlive()
	stopKeepAlive()
	charConn = connect(LocalPlayer.CharacterAdded, function()
		task.wait(1) -- ждём, пока PlayerScripts пересоздадутся
		if alive and antiLagEnabled then
			applyDeepAntiLag(true)
		end
	end)
end

-- ===================== Toggle =====================
local function setAntiLag(state)
	antiLagEnabled = state
	applyDeepAntiLag(state)

	if state then
		startKeepAlive()
		-- Чистим уже существующие GrabParts
		task.delay(1.5, function()
			if not alive or not antiLagEnabled then return end
			for _, plr in ipairs(Players:GetPlayers()) do
				local char = plr.Character
				if char then
					for _, child in ipairs(char:GetChildren()) do
						if child.Name == "GrabParts" then
							child:Destroy()
						end
					end
				end
			end
		end)
		print("[New Anti Lag] ON")
	else
		stopKeepAlive()
		print("[New Anti Lag] OFF")
	end
end

-- ===================== Keybind =====================
connect(UIS.InputBegan, function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.Y then
		setAntiLag(not antiLagEnabled)
	end
end)

-- Автозапуск антилага
antiLagEnabled = true
applyDeepAntiLag(true)
startKeepAlive()

print("T - toggle loop kill, break pcld")
print("Y - toggle antilag")
print("\\ - toggle mini menu")


-- Auto Spawn Pallette

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local SpawnToyRF = ReplicatedStorage:WaitForChild("MenuToys"):WaitForChild("SpawnToyRemoteFunction")

-- НАСТРОЙКИ
local MAX_DISTANCE = 5   -- максимальная дистанция, если камера ни на что не смотрит
-- надо не забыть сделать MAX_DISTANCE = 10 если FreeGPFurtherReach = on
local SURFACE_OFFSET = 2  -- отступ от поверхности (примерно половина размера палетки)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
rayParams.RespectCanCollide = true -- игнорировать неколлизионные (невидимые/декоративные) части

-- Возвращает позицию спавна: первая преграда на линии взгляда или точка на MAX_DISTANCE
local function getSpawnPosition(camCFrame)
    local origin = camCFrame.Position
    local direction = camCFrame.LookVector * MAX_DISTANCE

    rayParams.FilterDescendantsInstances = { LocalPlayer.Character }

    local result = Workspace:Raycast(origin, direction, rayParams)
    if result then
        -- Остановились на ПЕРВОЙ преграде; сдвигаем палетку от поверхности по нормали,
        -- чтобы она не оказалась внутри стены/пола
        return result.Position + result.Normal * SURFACE_OFFSET
    end

    -- Ничего не загораживает взгляд, спавним на максимальной дистанции
    return origin + direction
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end

    if input.KeyCode == Enum.KeyCode.F then
        local camCFrame = Camera.CFrame
        local toyToSpawn = _G.SelectedToy or "PalletLightBrown"

        local spawnPos = getSpawnPosition(camCFrame)
        -- Сохраняем поворот камеры, как в исходном скрипте
        local spawnCFrame = CFrame.new(spawnPos) * camCFrame.Rotation

        local _, yRotRad, _ = camCFrame:ToOrientation()
        local yRotDeg = math.deg(yRotRad)

        local args = {
            toyToSpawn,
            spawnCFrame,
            Vector3.new(0, yRotDeg, 0),
        }

        pcall(function()
            SpawnToyRF:InvokeServer(unpack(args))
        end)
    end
end)



-- Universal AimLock with Selection Menu v10
-- С расширенными настройками и меню кастомизации

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ========== НАСТРОЙКИ ==========
local Settings = {
    AimLockKey = Enum.KeyCode.Q,
    MenuKey = Enum.KeyCode.X,
    MultiSelectKey = Enum.KeyCode.C,
    AimSensitivity = 1,
    
    -- Настройки визуализации
    DotSize = 3,
    DotMinSize = 0,
    DotMaxSize = 9,
    
    -- Цвета (RGB значения от 0 до 255)
    OutlineColor = {255, 255, 255},      -- Цвет линии выделения (RGB)
    FillColor = {255, 255, 255},          -- Цвет заполнения (RGB)
    HighlightColor = {255, 255, 255},      -- Цвет точки для выбранных
    CurrentTargetColor = {255, 255, 255},  -- Цвет точки текущей цели
    
    -- Прозрачность (0-1, где 1 - невидимый)
    OutlineTransparency = 0.5,
    FillTransparency = 0.3,
    
    -- Режимы выделения
    UseOutline = true,    -- Использовать обводку (Highlight)
    UseFill = true,       -- Использовать заливку (Highlight)
    
    FieldOfView = 120
}

-- ========== ПЕРЕМЕННЫЕ ==========
local aimLockEnabled = false
local menuVisible = false
local selectedPlayers = {}
local currentTarget = nil
local isMultiSelectPressed = false
local aimDots = {}
local customMenuVisible = false

-- ========== ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ==========

-- Конвертация RGB таблицы в Color3
local function rgbToColor3(rgbTable)
    return Color3.new(rgbTable[1]/255, rgbTable[2]/255, rgbTable[3]/255)
end

-- Парсинг строки RGB вида "255;255;255"
local function parseRGBString(str)
    local r, g, b = str:match("(%d+);(%d+);(%d+)")
    if r and g and b then
        return {
            math.clamp(tonumber(r), 0, 255),
            math.clamp(tonumber(g), 0, 255),
            math.clamp(tonumber(b), 0, 255)
        }
    end
    return {255, 255, 255}
end

-- Форматирование RGB таблицы в строку
local function formatRGBString(rgbTable)
    return rgbTable[1] .. ";" .. rgbTable[2] .. ";" .. rgbTable[3]
end

-- ========== ЗАГРУЗКА/СОХРАНЕНИЕ НАСТРОЕК ==========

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
        UseFill = Settings.UseFill
    }
    
    local success, err = pcall(function()
        writefile("AimLock_Settings_v2.txt", HttpService:JSONEncode(data))
    end)
end

local function loadSettings()
    local success, data = pcall(function()
        return HttpService:JSONDecode(readfile("AimLock_Settings_v2.txt"))
    end)
    
    if success and type(data) == "table" then
        if data.DotSize then Settings.DotSize = math.clamp(data.DotSize, Settings.DotMinSize, Settings.DotMaxSize) end
        if data.OutlineColor then Settings.OutlineColor = data.OutlineColor end
        if data.FillColor then Settings.FillColor = data.FillColor end
        if data.HighlightColor then Settings.HighlightColor = data.HighlightColor end
        if data.CurrentTargetColor then Settings.CurrentTargetColor = data.CurrentTargetColor end
        if data.OutlineTransparency then Settings.OutlineTransparency = data.OutlineTransparency end
        if data.FillTransparency then Settings.FillTransparency = data.FillTransparency end
        if data.UseOutline ~= nil then Settings.UseOutline = data.UseOutline end
        if data.UseFill ~= nil then Settings.UseFill = data.UseFill end
    end
end

-- ========== ЗАГРУЗКА/СОХРАНЕНИЕ ВЫБРАННЫХ ИГРОКОВ ==========

local function saveSelectedPlayers()
    local data = {}
    for _, player in pairs(selectedPlayers) do
        if type(player) == "table" and player.Pending then
            table.insert(data, player)
        elseif type(player) == "userdata" then
            table.insert(data, {
                Name = player.Name,
                UserId = player.UserId,
                Pending = false
            })
        end
    end
    
    local success, err = pcall(function()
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
                    table.insert(selectedPlayers, {
                        Name = saved.Name,
                        UserId = saved.UserId,
                        Pending = true
                    })
                end
            end
        end
    end
end

-- Функция проверки, является ли запись ожидающим игроком
local function isPendingPlayer(entry)
    return type(entry) == "table" and entry.Pending
end

-- Функция восстановления ожидающих игроков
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

-- ========== СИСТЕМА ВЫДЕЛЕНИЯ ПЕРСОНАЖЕЙ ==========

-- Обновление Highlight для игрока
local function updatePlayerHighlight(player)
    if not player or not player.Character then return end
    
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    
    -- Ищем существующий Highlight или создаём новый
    local highlight = player.Character:FindFirstChildOfClass("Highlight")
    if not highlight then
        highlight = Instance.new("Highlight")
        highlight.Parent = player.Character
    end
    
    -- Обновляем настройки
    highlight.OutlineColor = rgbToColor3(Settings.OutlineColor)
    highlight.FillColor = rgbToColor3(Settings.FillColor)
    highlight.OutlineTransparency = Settings.OutlineTransparency
    highlight.FillTransparency = Settings.FillTransparency
    highlight.Enabled = (Settings.UseOutline or Settings.UseFill)
    highlight.OutlineTransparency = Settings.UseOutline and Settings.OutlineTransparency or 1
    highlight.FillTransparency = Settings.UseFill and Settings.FillTransparency or 1
end

-- Удаление Highlight для игрока
local function removePlayerHighlight(player)
    if player and player.Character then
        local highlight = player.Character:FindFirstChildOfClass("Highlight")
        if highlight then
            highlight:Destroy()
        end
    end
end

-- ========== СИСТЕМА ТОЧЕК ПРИЦЕЛА ==========

-- Функция для получения смещения для центрирования точки
local function getDotOffset(size)
    if size <= 1 then
        return 0
    else
        return math.floor(size / 2)
    end
end

-- Создание точки прицела для игрока
local function createAimDot(player)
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

-- Обновление размера всех точек
local function updateAllDotSizes()
    for _, dot in pairs(aimDots) do
        dot.Size = Vector2.new(Settings.DotSize, Settings.DotSize)
    end
end

-- Обновление цвета всех точек
local function updateAllDotColors()
    for player, dot in pairs(aimDots) do
        dot.Color = (player == currentTarget and aimLockEnabled) and 
                    rgbToColor3(Settings.CurrentTargetColor) or 
                    rgbToColor3(Settings.HighlightColor)
    end
end

-- Обновление позиции точки прицела
local function updateAimDot(player)
    if not player or not player.Character then return end
    
    local dot = aimDots[player]
    if not dot then
        dot = createAimDot(player)
    end
    
    local targetPart = player.Character:FindFirstChild("HumanoidRootPart") or 
                       player.Character:FindFirstChild("Torso") or 
                       player.Character:FindFirstChild("UpperTorso")
    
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

-- Удалить точку игрока
local function removeAimDot(player)
    if aimDots[player] then
        aimDots[player]:Remove()
        aimDots[player] = nil
    end
end

-- ========== ОСНОВНЫЕ ФУНКЦИИ ==========

local function getTargetPart(character)
    return character:FindFirstChild("HumanoidRootPart") or 
           character:FindFirstChild("Torso") or 
           character:FindFirstChild("UpperTorso")
end

local function isPlayerAlive(player)
    if not player or not player.Character then return false end
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    return humanoid and humanoid.Health > 0
end

local function getClosestTarget()
    local closestDistance = math.huge
    local closestPlayer = nil
    local localChar = LocalPlayer.Character
    local localHRP = localChar and getTargetPart(localChar)
    
    if not localHRP then return nil end
    
    local localPos = localHRP.Position
    
    local activePlayers = {}
    for _, entry in pairs(selectedPlayers) do
        if not isPendingPlayer(entry) and entry ~= LocalPlayer and isPlayerAlive(entry) then
            table.insert(activePlayers, entry)
        end
    end
    
    local searchList = (#activePlayers > 0) and activePlayers or Players:GetPlayers()
    
    for _, player in pairs(searchList) do
        if player ~= LocalPlayer and player.Character and isPlayerAlive(player) then
            local targetPart = getTargetPart(player.Character)
            if targetPart then
                local distance = (localPos - targetPart.Position).Magnitude
                if distance < closestDistance then
                    closestDistance = distance
                    closestPlayer = player
                end
            end
        end
    end
    
    return closestPlayer
end

local function aimAtTarget(target)
    if not target or not target.Character then return end
    
    local targetPart = getTargetPart(target.Character)
    if not targetPart then return end
    
    if Settings.AimSensitivity >= 1 then
        Camera.CFrame = CFrame.new(Camera.CFrame.Position, targetPart.Position)
    else
        local targetCFrame = CFrame.new(Camera.CFrame.Position, targetPart.Position)
        Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, Settings.AimSensitivity)
    end
end

-- ========== ФУНКЦИЯ ПОЛУЧЕНИЯ АВАТАРА ==========

local function getAvatarUrl(userId)
    return "https://www.roblox.com/headshot-thumbnail/image?userId=" .. userId .. "&width=150&height=150&format=png"
end

-- ========== ФУНКЦИЯ ПОЛУЧЕНИЯ ИГРОКА ПОД МЫШЬЮ ==========

local function getPlayerFromMouse()
    local mouse = LocalPlayer:GetMouse()
    local target = mouse.Target
    if not target then return nil end
    
    local current = target
    while current do
        if current:IsA("Model") and current:FindFirstChildOfClass("Humanoid") then
            local player = Players:GetPlayerFromCharacter(current)
            if player then
                return player
            end
        end
        current = current.Parent
    end
    
    return nil
end

-- ========== СОЗДАНИЕ GUI ==========

local playerGui = LocalPlayer:WaitForChild("PlayerGui")
if playerGui:FindFirstChild("AimLockMenu") then
    playerGui.AimLockMenu:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "AimLockMenu"
gui.ResetOnSpawn = false
gui.Parent = playerGui

-- ОСНОВНОЕ МЕНЮ
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.Size = UDim2.new(0, 280, 0, 420)
frame.Position = UDim2.new(1, -290, 0.5, -210)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
frame.BackgroundTransparency = 0.1
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Visible = menuVisible
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = frame

-- Заголовок с иконкой шестерёнки
local titleFrame = Instance.new("Frame")
titleFrame.Size = UDim2.new(1, -20, 0, 35)
titleFrame.Position = UDim2.new(0, 10, 0, 0)
titleFrame.BackgroundTransparency = 1
titleFrame.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -35, 1, 0)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundTransparency = 1
title.Text = "AIM LOCK • МЕНЮ"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = titleFrame

-- Кнопка шестерёнки (открытие меню кастомизации)
local settingsButton = Instance.new("TextButton")
settingsButton.Size = UDim2.new(0, 25, 0, 25)
settingsButton.Position = UDim2.new(1, -30, 0, 5)
settingsButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
settingsButton.Text = "⚙"
settingsButton.TextColor3 = Color3.fromRGB(255, 255, 255)
settingsButton.TextSize = 16
settingsButton.Font = Enum.Font.GothamBold
settingsButton.Parent = titleFrame

local settingsCorner = Instance.new("UICorner")
settingsCorner.CornerRadius = UDim.new(0, 6)
settingsCorner.Parent = settingsButton

-- Кнопка закрытия основного меню
local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.new(0, 25, 0, 25)
closeButton.Position = UDim2.new(1, -60, 0, 5)
closeButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
closeButton.Text = "x"
closeButton.TextColor3 = Color3.fromRGB(255, 100, 100)
closeButton.TextSize = 16
closeButton.Font = Enum.Font.GothamBold
closeButton.Parent = titleFrame

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeButton

closeButton.MouseButton1Click:Connect(function()
    menuVisible = false
    frame.Visible = false
end)

-- Статус AIM
local statusFrame = Instance.new("Frame")
statusFrame.Size = UDim2.new(1, -20, 0, 30)
statusFrame.Position = UDim2.new(0, 10, 0, 40)
statusFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
statusFrame.BackgroundTransparency = 0.3
statusFrame.Parent = frame

local statusCorner = Instance.new("UICorner")
statusCorner.CornerRadius = UDim.new(0, 4)
statusCorner.Parent = statusFrame

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(0.5, -5, 1, 0)
statusLabel.Position = UDim2.new(0, 5, 0, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "AIM:"
statusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
statusLabel.TextSize = 14
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = statusFrame

local statusValue = Instance.new("TextLabel")
statusValue.Size = UDim2.new(0.5, -5, 1, 0)
statusValue.Position = UDim2.new(0.5, 0, 0, 0)
statusValue.BackgroundTransparency = 1
statusValue.Text = "OFF"
statusValue.TextColor3 = Color3.fromRGB(255, 255, 255)
statusValue.TextSize = 14
statusValue.Font = Enum.Font.GothamBold
statusValue.TextXAlignment = Enum.TextXAlignment.Right
statusValue.Parent = statusFrame

-- Информация о цели
local targetFrame = Instance.new("Frame")
targetFrame.Size = UDim2.new(1, -20, 0, 25)
targetFrame.Position = UDim2.new(0, 10, 0, 75)
targetFrame.BackgroundTransparency = 1
targetFrame.Parent = frame

local targetLabel = Instance.new("TextLabel")
targetLabel.Size = UDim2.new(1, 0, 1, 0)
targetLabel.BackgroundTransparency = 1
targetLabel.Text = "Цель: None"
targetLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
targetLabel.TextSize = 13
targetLabel.Font = Enum.Font.Gotham
targetLabel.TextXAlignment = Enum.TextXAlignment.Left
targetLabel.Parent = targetFrame

-- Информация о выбранных
local selectedFrame = Instance.new("Frame")
selectedFrame.Size = UDim2.new(1, -20, 0, 25)
selectedFrame.Position = UDim2.new(0, 10, 0, 100)
selectedFrame.BackgroundTransparency = 1
selectedFrame.Parent = frame

local selectedLabel = Instance.new("TextLabel")
selectedLabel.Size = UDim2.new(1, 0, 1, 0)
selectedLabel.BackgroundTransparency = 1
selectedLabel.Text = "Выбрано: 0"
selectedLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
selectedLabel.TextSize = 13
selectedLabel.Font = Enum.Font.Gotham
selectedLabel.TextXAlignment = Enum.TextXAlignment.Left
selectedLabel.Parent = selectedFrame

-- ========== МЕНЮ КАСТОМИЗАЦИИ ==========

local customFrame = Instance.new("Frame")
customFrame.Name = "CustomMenu"
customFrame.Size = UDim2.new(0, 300, 0, 400)
customFrame.Position = UDim2.new(1, -620, 0.5, -200)
customFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
customFrame.BackgroundTransparency = 0.1
customFrame.BorderSizePixel = 0
customFrame.Active = true
customFrame.Draggable = true
customFrame.Visible = false
customFrame.Parent = gui

local customCorner = Instance.new("UICorner")
customCorner.CornerRadius = UDim.new(0, 8)
customCorner.Parent = customFrame

-- Заголовок меню кастомизации
local customTitle = Instance.new("TextLabel")
customTitle.Size = UDim2.new(1, -20, 0, 35)
customTitle.Position = UDim2.new(0, 10, 0, 0)
customTitle.BackgroundTransparency = 1
customTitle.Text = "НАСТРОЙКИ ВИЗУАЛА"
customTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
customTitle.Font = Enum.Font.GothamBold
customTitle.TextSize = 16
customTitle.TextXAlignment = Enum.TextXAlignment.Left
customTitle.Parent = customFrame

-- Кнопка закрытия меню кастомизации
local customClose = Instance.new("TextButton")
customClose.Size = UDim2.new(0, 25, 0, 25)
customClose.Position = UDim2.new(1, -35, 0, 5)
customClose.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
customClose.Text = "x"
customClose.TextColor3 = Color3.fromRGB(255, 100, 100)
customClose.TextSize = 16
customClose.Font = Enum.Font.GothamBold
customClose.Parent = customFrame

local customCloseCorner = Instance.new("UICorner")
customCloseCorner.CornerRadius = UDim.new(0, 6)
customCloseCorner.Parent = customClose

customClose.MouseButton1Click:Connect(function()
    customMenuVisible = false
    customFrame.Visible = false
end)

-- Контейнер для настроек с прокруткой
local customScrolling = Instance.new("ScrollingFrame")
customScrolling.Size = UDim2.new(1, -20, 1, -50)
customScrolling.Position = UDim2.new(0, 10, 0, 45)
customScrolling.BackgroundTransparency = 1
customScrolling.ScrollBarThickness = 4
customScrolling.CanvasSize = UDim2.new(0, 0, 0, 0)
customScrolling.AutomaticCanvasSize = Enum.AutomaticSize.Y
customScrolling.Parent = customFrame

local customLayout = Instance.new("UIListLayout")
customLayout.Padding = UDim.new(0, 10)
customLayout.SortOrder = Enum.SortOrder.LayoutOrder
customLayout.Parent = customScrolling

-- Функция создания раздела настроек
local function createSettingsSection(title)
    local section = Instance.new("Frame")
    section.Size = UDim2.new(1, 0, 0, 30)
    section.BackgroundTransparency = 1
    section.Parent = customScrolling
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = title
    label.TextColor3 = Color3.fromRGB(200, 200, 200)
    label.TextSize = 14
    label.Font = Enum.Font.GothamBold
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = section
    
    return section
end

-- Функция создания переключателя (чекбокса)
local function createToggle(parent, text, setting, callback)
    local toggleFrame = Instance.new("Frame")
    toggleFrame.Size = UDim2.new(1, 0, 0, 30)
    toggleFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    toggleFrame.BackgroundTransparency = 0.3
    toggleFrame.Parent = parent
    
    local toggleCorner = Instance.new("UICorner")
    toggleCorner.CornerRadius = UDim.new(0, 4)
    toggleCorner.Parent = toggleFrame
    
    local toggleLabel = Instance.new("TextLabel")
    toggleLabel.Size = UDim2.new(1, -40, 1, 0)
    toggleLabel.Position = UDim2.new(0, 10, 0, 0)
    toggleLabel.BackgroundTransparency = 1
    toggleLabel.Text = text
    toggleLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    toggleLabel.TextSize = 12
    toggleLabel.Font = Enum.Font.Gotham
    toggleLabel.TextXAlignment = Enum.TextXAlignment.Left
    toggleLabel.Parent = toggleFrame
    
    local toggleButton = Instance.new("TextButton")
    toggleButton.Size = UDim2.new(0, 20, 0, 20)
    toggleButton.Position = UDim2.new(1, -30, 0.5, -10)
    toggleButton.BackgroundColor3 = setting and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(100, 100, 100)
    toggleButton.Text = ""
    toggleButton.Parent = toggleFrame
    
    local toggleCornerBtn = Instance.new("UICorner")
    toggleCornerBtn.CornerRadius = UDim.new(0, 4)
    toggleCornerBtn.Parent = toggleButton
    
    toggleButton.MouseButton1Click:Connect(function()
        setting = not setting
        toggleButton.BackgroundColor3 = setting and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(100, 100, 100)
        if callback then callback(setting) end
    end)
    
    return toggleFrame
end

-- Функция создания поля для ввода RGB
local function createRGBInput(parent, text, colorSetting, callback)
    local inputFrame = Instance.new("Frame")
    inputFrame.Size = UDim2.new(1, 0, 0, 60)
    inputFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    inputFrame.BackgroundTransparency = 0.3
    inputFrame.Parent = parent
    
    local inputCorner = Instance.new("UICorner")
    inputCorner.CornerRadius = UDim.new(0, 4)
    inputCorner.Parent = inputFrame
    
    local inputLabel = Instance.new("TextLabel")
    inputLabel.Size = UDim2.new(1, -20, 0, 20)
    inputLabel.Position = UDim2.new(0, 10, 0, 5)
    inputLabel.BackgroundTransparency = 1
    inputLabel.Text = text
    inputLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    inputLabel.TextSize = 12
    inputLabel.Font = Enum.Font.Gotham
    inputLabel.TextXAlignment = Enum.TextXAlignment.Left
    inputLabel.Parent = inputFrame
    
    local colorPreview = Instance.new("Frame")
    colorPreview.Size = UDim2.new(0, 20, 0, 20)
    colorPreview.Position = UDim2.new(1, -30, 0, 5)
    colorPreview.BackgroundColor3 = rgbToColor3(colorSetting)
    colorPreview.Parent = inputFrame
    
    local previewCorner = Instance.new("UICorner")
    previewCorner.CornerRadius = UDim.new(0, 4)
    previewCorner.Parent = colorPreview
    
    local inputBox = Instance.new("TextBox")
    inputBox.Size = UDim2.new(1, -40, 0, 25)
    inputBox.Position = UDim2.new(0, 10, 0, 30)
    inputBox.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    inputBox.PlaceholderColor3 = Color3.fromRGB(100, 100, 100)
    inputBox.PlaceholderText = "255;255;255"
    inputBox.Text = formatRGBString(colorSetting)
    inputBox.Font = Enum.Font.Gotham
    inputBox.TextSize = 12
    inputBox.Parent = inputFrame
    
    local inputCornerBox = Instance.new("UICorner")
    inputCornerBox.CornerRadius = UDim.new(0, 4)
    inputCornerBox.Parent = inputBox
    
    inputBox.FocusLost:Connect(function()
        local newColor = parseRGBString(inputBox.Text)
        for i=1,3 do colorSetting[i] = newColor[i] end
        colorPreview.BackgroundColor3 = rgbToColor3(colorSetting)
        if callback then callback(colorSetting) end
    end)
    
    return inputFrame
end

-- Функция создания ползунка прозрачности
local function createTransparencySlider(parent, text, setting, callback)
    local sliderFrame = Instance.new("Frame")
    sliderFrame.Size = UDim2.new(1, 0, 0, 50)
    sliderFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    sliderFrame.BackgroundTransparency = 0.3
    sliderFrame.Parent = parent
    
    local sliderCorner = Instance.new("UICorner")
    sliderCorner.CornerRadius = UDim.new(0, 4)
    sliderCorner.Parent = sliderFrame
    
    local sliderLabel = Instance.new("TextLabel")
    sliderLabel.Size = UDim2.new(1, -20, 0, 20)
    sliderLabel.Position = UDim2.new(0, 10, 0, 5)
    sliderLabel.BackgroundTransparency = 1
    sliderLabel.Text = text .. ": " .. string.format("%.1f", setting)
    sliderLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    sliderLabel.TextSize = 12
    sliderLabel.Font = Enum.Font.Gotham
    sliderLabel.TextXAlignment = Enum.TextXAlignment.Left
    sliderLabel.Parent = sliderFrame
    
    local sliderBg = Instance.new("Frame")
    sliderBg.Size = UDim2.new(1, -40, 0, 10)
    sliderBg.Position = UDim2.new(0, 20, 0, 30)
    sliderBg.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    sliderBg.BorderSizePixel = 0
    sliderBg.Parent = sliderFrame
    
    local sliderBgCorner = Instance.new("UICorner")
    sliderBgCorner.CornerRadius = UDim.new(1, 0)
    sliderBgCorner.Parent = sliderBg
    
    local sliderFill = Instance.new("Frame")
    sliderFill.Size = UDim2.new(setting, 0, 1, 0)
    sliderFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    sliderFill.BorderSizePixel = 0
    sliderFill.Parent = sliderBg
    
    local sliderFillCorner = Instance.new("UICorner")
    sliderFillCorner.CornerRadius = UDim.new(1, 0)
    sliderFillCorner.Parent = sliderFill
    
    local sliderButton = Instance.new("TextButton")
    sliderButton.Size = UDim2.new(0, 16, 0, 16)
    sliderButton.Position = UDim2.new(setting, -8, 0.5, -8)
    sliderButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    sliderButton.Text = ""
    sliderButton.Parent = sliderBg
    
    local sliderButtonCorner = Instance.new("UICorner")
    sliderButtonCorner.CornerRadius = UDim.new(1, 0)
    sliderButtonCorner.Parent = sliderButton
    
    local dragging = false
    
    sliderButton.MouseButton1Down:Connect(function()
        dragging = true
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local mousePos = UserInputService:GetMouseLocation()
            local sliderPos = sliderBg.AbsolutePosition
            local sliderSize = sliderBg.AbsoluteSize.X
            
            local relativeX = math.clamp(mousePos.X - sliderPos.X, 0, sliderSize)
            local newValue = relativeX / sliderSize
            newValue = math.clamp(newValue, 0, 1)
            
            if math.abs(newValue - setting) > 0.01 then
                setting = newValue
                sliderFill.Size = UDim2.new(setting, 0, 1, 0)
                sliderButton.Position = UDim2.new(setting, -8, 0.5, -8)
                sliderLabel.Text = text .. ": " .. string.format("%.1f", setting)
                if callback then callback(setting) end
            end
        end
    end)
    
    return sliderFrame
end

-- Заполняем меню кастомизации
createSettingsSection("РЕЖИМЫ ВЫДЕЛЕНИЯ")
createToggle(customScrolling, "Использовать обводку", Settings.UseOutline, function(value)
    Settings.UseOutline = value
    for _, player in pairs(selectedPlayers) do
        if not isPendingPlayer(player) then
            updatePlayerHighlight(player)
        end
    end
    saveSettings()
end)

createToggle(customScrolling, "Использовать заливку", Settings.UseFill, function(value)
    Settings.UseFill = value
    for _, player in pairs(selectedPlayers) do
        if not isPendingPlayer(player) then
            updatePlayerHighlight(player)
        end
    end
    saveSettings()
end)

createSettingsSection("ЦВЕТА ВЫДЕЛЕНИЯ")
createRGBInput(customScrolling, "Цвет обводки", Settings.OutlineColor, function()
    for _, player in pairs(selectedPlayers) do
        if not isPendingPlayer(player) then
            updatePlayerHighlight(player)
        end
    end
    saveSettings()
end)

createRGBInput(customScrolling, "Цвет заливки", Settings.FillColor, function()
    for _, player in pairs(selectedPlayers) do
        if not isPendingPlayer(player) then
            updatePlayerHighlight(player)
        end
    end
    saveSettings()
end)

createSettingsSection("ПРОЗРАЧНОСТЬ")
createTransparencySlider(customScrolling, "Прозрачность обводки", Settings.OutlineTransparency, function(value)
    Settings.OutlineTransparency = value
    for _, player in pairs(selectedPlayers) do
        if not isPendingPlayer(player) then
            updatePlayerHighlight(player)
        end
    end
    saveSettings()
end)

createTransparencySlider(customScrolling, "Прозрачность заливки", Settings.FillTransparency, function(value)
    Settings.FillTransparency = value
    for _, player in pairs(selectedPlayers) do
        if not isPendingPlayer(player) then
            updatePlayerHighlight(player)
        end
    end
    saveSettings()
end)

createSettingsSection("ТОЧКИ ПРИЦЕЛА")
createRGBInput(customScrolling, "Цвет точки (выбранные)", Settings.HighlightColor, function()
    updateAllDotColors()
    saveSettings()
end)

createRGBInput(customScrolling, "Цвет точки (цель)", Settings.CurrentTargetColor, function()
    updateAllDotColors()
    saveSettings()
end)

-- ПОЛЗУНОК РАЗМЕРА ТОЧКИ (в основном меню)
local dotSizeFrame = Instance.new("Frame")
dotSizeFrame.Size = UDim2.new(1, -20, 0, 45)
dotSizeFrame.Position = UDim2.new(0, 10, 0, 130)
dotSizeFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
dotSizeFrame.BackgroundTransparency = 0.3
dotSizeFrame.Parent = frame

local dotSizeCorner = Instance.new("UICorner")
dotSizeCorner.CornerRadius = UDim.new(0, 4)
dotSizeCorner.Parent = dotSizeFrame

local dotSizeLabel = Instance.new("TextLabel")
dotSizeLabel.Size = UDim2.new(1, -10, 0, 20)
dotSizeLabel.Position = UDim2.new(0, 5, 0, 2)
dotSizeLabel.BackgroundTransparency = 1
dotSizeLabel.Text = "Размер точки: " .. Settings.DotSize .. "x" .. Settings.DotSize
dotSizeLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
dotSizeLabel.TextSize = 12
dotSizeLabel.Font = Enum.Font.Gotham
dotSizeLabel.TextXAlignment = Enum.TextXAlignment.Left
dotSizeLabel.Parent = dotSizeFrame

local sliderBg = Instance.new("Frame")
sliderBg.Size = UDim2.new(1, -20, 0, 10)
sliderBg.Position = UDim2.new(0, 10, 0, 25)
sliderBg.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
sliderBg.BorderSizePixel = 0
sliderBg.Parent = dotSizeFrame

local sliderBgCorner = Instance.new("UICorner")
sliderBgCorner.CornerRadius = UDim.new(1, 0)
sliderBgCorner.Parent = sliderBg

local sliderFill = Instance.new("Frame")
sliderFill.Size = UDim2.new(Settings.DotSize / Settings.DotMaxSize, 0, 1, 0)
sliderFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
sliderFill.BorderSizePixel = 0
sliderFill.Parent = sliderBg

local sliderFillCorner = Instance.new("UICorner")
sliderFillCorner.CornerRadius = UDim.new(1, 0)
sliderFillCorner.Parent = sliderFill

local sliderButton = Instance.new("TextButton")
sliderButton.Size = UDim2.new(0, 16, 0, 16)
sliderButton.Position = UDim2.new(Settings.DotSize / Settings.DotMaxSize, -8, 0.5, -8)
sliderButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
sliderButton.Text = ""
sliderButton.Parent = sliderBg

local sliderButtonCorner = Instance.new("UICorner")
sliderButtonCorner.CornerRadius = UDim.new(1, 0)
sliderButtonCorner.Parent = sliderButton

local dragging = false

sliderButton.MouseButton1Down:Connect(function()
    dragging = true
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local mousePos = UserInputService:GetMouseLocation()
        local sliderPos = sliderBg.AbsolutePosition
        local sliderSize = sliderBg.AbsoluteSize.X
        
        local relativeX = math.clamp(mousePos.X - sliderPos.X, 0, sliderSize)
        local newSize = math.floor((relativeX / sliderSize) * Settings.DotMaxSize + 0.5)
        newSize = math.clamp(newSize, Settings.DotMinSize, Settings.DotMaxSize)
        
        if newSize ~= Settings.DotSize then
            Settings.DotSize = newSize
            sliderFill.Size = UDim2.new(Settings.DotSize / Settings.DotMaxSize, 0, 1, 0)
            sliderButton.Position = UDim2.new(Settings.DotSize / Settings.DotMaxSize, -8, 0.5, -8)
            dotSizeLabel.Text = "Размер точки: " .. Settings.DotSize .. "x" .. Settings.DotSize
            updateAllDotSizes()
            saveSettings()
        end
    end
end)

-- Список игроков
local scrollingFrame = Instance.new("ScrollingFrame")
scrollingFrame.Name = "PlayerList"
scrollingFrame.Position = UDim2.new(0, 10, 0, 180)
scrollingFrame.Size = UDim2.new(1, -20, 1, -190)
scrollingFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
scrollingFrame.BackgroundTransparency = 0.5
scrollingFrame.ScrollBarThickness = 4
scrollingFrame.BorderSizePixel = 0
scrollingFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollingFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollingFrame.Parent = frame

local scrollCorner = Instance.new("UICorner")
scrollCorner.CornerRadius = UDim.new(0, 4)
scrollCorner.Parent = scrollingFrame

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 80, 0, 90)
gridLayout.CellPadding = UDim2.new(0, 5, 0, 5)
gridLayout.FillDirection = Enum.FillDirection.Horizontal
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = scrollingFrame

-- ========== ФУНКЦИЯ ОБНОВЛЕНИЯ СПИСКА ИГРОКОВ ==========

local function refreshPlayerList()
    if not scrollingFrame then return end
    
    for _, v in pairs(scrollingFrame:GetChildren()) do
        if v:IsA("ImageButton") then
            v:Destroy()
        end
    end
    
    local players = Players:GetPlayers()
    
    for _, player in pairs(players) do
        if player ~= LocalPlayer then
            local isSelected = false
            for _, selected in pairs(selectedPlayers) do
                if selected == player then
                    isSelected = true
                    break
                end
            end
            
            local playerButton = Instance.new("ImageButton")
            playerButton.Name = "Player_" .. player.Name
            playerButton.Size = UDim2.new(0, 80, 0, 90)
            playerButton.BackgroundColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(35, 35, 35)
            playerButton.BackgroundTransparency = 0.2
            playerButton.BorderSizePixel = 0
            playerButton.ClipsDescendants = true
            playerButton.Parent = scrollingFrame
            
            playerButton.Image = getAvatarUrl(player.UserId)
            
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 8)
            corner.Parent = playerButton
            
            local nameLabel = Instance.new("TextLabel")
            nameLabel.Name = "Name"
            nameLabel.Size = UDim2.new(1, 0, 0, 18)
            nameLabel.Position = UDim2.new(0, 0, 1, -18)
            nameLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            nameLabel.BackgroundTransparency = 0.4
            nameLabel.Text = player.DisplayName or player.Name
            nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            nameLabel.TextSize = 10
            nameLabel.Font = Enum.Font.GothamBold
            nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
            nameLabel.Parent = playerButton
            
            if isSelected then
                local indicator = Instance.new("Frame")
                indicator.Name = "Indicator"
                indicator.Size = UDim2.new(0, 8, 0, 8)
                indicator.Position = UDim2.new(1, -12, 0, 4)
                indicator.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
                indicator.BorderSizePixel = 0
                indicator.Parent = playerButton
                
                local indicatorCorner = Instance.new("UICorner")
                indicatorCorner.CornerRadius = UDim.new(1, 0)
                indicatorCorner.Parent = indicator
            end
            
            playerButton.MouseButton1Click:Connect(function()
                local index = nil
                for i, p in pairs(selectedPlayers) do
                    if p == player then
                        index = i
                        break
                    end
                end
                
                if index then
                    table.remove(selectedPlayers, index)
                    removeAimDot(player)
                    removePlayerHighlight(player)
                else
                    table.insert(selectedPlayers, player)
                    createAimDot(player)
                    updatePlayerHighlight(player)
                end
                
                saveSelectedPlayers()
                refreshPlayerList()
            end)
        end
    end
    
    task.wait()
    if gridLayout then
        scrollingFrame.CanvasSize = UDim2.new(0, 0, 0, gridLayout.AbsoluteContentSize.Y + 10)
    end
end

-- Открытие меню кастомизации
settingsButton.MouseButton1Click:Connect(function()
    customMenuVisible = not customMenuVisible
    customFrame.Visible = customMenuVisible
end)

-- ========== ОБРАБОТЧИКИ КЛАВИШ ==========

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == Settings.MultiSelectKey then
        isMultiSelectPressed = true
    end
    
    if input.KeyCode == Settings.AimLockKey then
        aimLockEnabled = not aimLockEnabled
        
        if aimLockEnabled then
            currentTarget = getClosestTarget()
            if currentTarget then
                print("[AIM] Зафиксирована цель:", currentTarget.Name)
            else
                print("[AIM] Нет целей для фиксации")
                aimLockEnabled = false
            end
        else
            currentTarget = nil
            print("[AIM] Отключено")
        end
    end
    
    if input.KeyCode == Settings.MenuKey then
        menuVisible = not menuVisible
        if frame then
            frame.Visible = menuVisible
        end
    end
end)

UserInputService.InputEnded:Connect(function(input, gameProcessed)
    if input.KeyCode == Settings.MultiSelectKey then
        isMultiSelectPressed = false
    end
end)

local function onMouseClick(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 and isMultiSelectPressed then
        local clickedPlayer = getPlayerFromMouse()
        if clickedPlayer and clickedPlayer ~= LocalPlayer then
            local index = nil
            for i, p in pairs(selectedPlayers) do
                if p == clickedPlayer then
                    index = i
                    break
                end
            end
            
            if index then
                table.remove(selectedPlayers, index)
                removeAimDot(clickedPlayer)
                removePlayerHighlight(clickedPlayer)
                print("[AIM] Удален из выбранных:", clickedPlayer.Name)
            else
                table.insert(selectedPlayers, clickedPlayer)
                createAimDot(clickedPlayer)
                updatePlayerHighlight(clickedPlayer)
                print("[AIM] Добавлен в выбранные:", clickedPlayer.Name)
            end
            
            saveSelectedPlayers()
            refreshPlayerList()
        end
    end
end

UserInputService.InputBegan:Connect(onMouseClick)

-- ========== ОБНОВЛЕНИЕ СТАТУСА ==========

local function updateStatus()
    if not statusValue or not targetLabel or not selectedLabel then return end
    
    statusValue.Text = aimLockEnabled and "ON" or "OFF"
    
    if aimLockEnabled and currentTarget then
        targetLabel.Text = "Цель: " .. (currentTarget.DisplayName or currentTarget.Name)
        targetLabel.TextColor3 = Color3.fromRGB(0, 255, 100)
    else
        targetLabel.Text = "Цель: None"
        targetLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
    end
    
    local activeCount = 0
    for _, entry in pairs(selectedPlayers) do
        if not isPendingPlayer(entry) then
            activeCount = activeCount + 1
        end
    end
    
    selectedLabel.Text = "Выбрано: " .. activeCount
end

-- ========== ОБРАБОТЧИКИ СОБЫТИЙ ИГРОКОВ ==========

Players.PlayerAdded:Connect(function(player)
    task.wait(0.1)
    
    for i, entry in pairs(selectedPlayers) do
        if isPendingPlayer(entry) and entry.UserId == player.UserId then
            selectedPlayers[i] = player
            createAimDot(player)
            updatePlayerHighlight(player)
            print("[PLAYER] Восстановлен выбранный игрок:", player.Name)
            break
        end
    end
    
    refreshPlayerList()
end)

Players.PlayerRemoving:Connect(function(player)
    for i, p in pairs(selectedPlayers) do
        if p == player then
            selectedPlayers[i] = {
                Name = player.Name,
                UserId = player.UserId,
                Pending = true
            }
            removeAimDot(player)
            removePlayerHighlight(player)
            break
        end
    end
    
    if currentTarget == player then
        currentTarget = nil
    end
    
    saveSelectedPlayers()
    refreshPlayerList()
end)

for _, player in pairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        player.CharacterAdded:Connect(function()
            task.wait(0.1)
            for _, selected in pairs(selectedPlayers) do
                if selected == player then
                    createAimDot(player)
                    updatePlayerHighlight(player)
                    break
                end
            end
        end)
    end
end

-- ========== ОСНОВНОЙ ЦИКЛ ==========

RunService.RenderStepped:Connect(function()
    for _, entry in pairs(selectedPlayers) do
        if not isPendingPlayer(entry) then
            updateAimDot(entry)
        end
    end
    
    if aimLockEnabled then
        if currentTarget and isPlayerAlive(currentTarget) then
            aimAtTarget(currentTarget)
        else
            local newTarget = getClosestTarget()
            if newTarget then
                currentTarget = newTarget
                print("[AIM] Новая цель:", currentTarget.Name)
            end
        end
    end
    
    updateStatus()
end)

-- Устанавливаем FOV
Camera.FieldOfView = Settings.FieldOfView

-- Инициализация
pcall(function()
    loadSettings()
    loadSelectedPlayers()
    resolvePendingPlayers()
    updateAllDotSizes()
    updateAllDotColors()
    
    -- Создаем выделения для выбранных игроков
    for _, entry in pairs(selectedPlayers) do
        if not isPendingPlayer(entry) then
            updatePlayerHighlight(entry)
        end
    end
end)

task.wait(1)
refreshPlayerList()

print("=== AIM LOCK V10 ЗАГРУЖЕН ===")
print("Q - включить/выключить")
print("X - показать/скрыть меню")
print("C + ЛКМ по игроку - выбрать/убрать")
print("⚙ в меню - открыть настройки визуала")
print("FOV установлен на 120")



--фри гп
local AkaliNotif = loadstring(game:HttpGet("https://raw.githubusercontent.com/ultraskidding/luau/refs/heads/main/AkaliNotif.lua"))();
local Notify = AkaliNotif.Notify;

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local LocalPlayer = Players.LocalPlayer

local Config = {
    Toggle = Enum.KeyCode.Seven,
    Unload = Enum.KeyCode.Eight,
    Working = false
}

local Cooldown = false
local ScriptNotify = ReplicatedStorage.GamepassEvents.FurtherReachBoughtNotifier
local Activator = ReplicatedStorage.MenuToys.LimitedTimeToyEvent
local DiedHandle
local function ReloadScript()
    game.Players.LocalPlayer.Character.GrabbingScript.Enabled = false
    game.Players.LocalPlayer.Character.GrabbingScript.Enabled = true
end

local function Toggle(notify)
    Config.Working = not Config.Working
    local isEnabled = Config.Working

    if notify then
        Notify({
            Title = "Further Reach",
            Description = isEnabled and "Activated!" or "Disabled!",
            Duration = 5
        })
    end

    if isEnabled then
        local LineTexture = LocalPlayer:FindFirstChild("FartherReach")
        if LineTexture then
            LineTexture:Destroy()
        end
        local LineTexture = Instance.new("BoolValue")
        LineTexture.Name = "FartherReach"
        LineTexture.Value = true
        LineTexture.Parent = LocalPlayer

        ScriptNotify.Parent = ReplicatedFirst
        Activator.Parent = ReplicatedStorage.GamepassEvents
        Activator.Name = "FurtherReachBoughtNotifier"

        ReloadScript()
        task.delay(0.1, function()
            Activator:FireServer()
        end)
        DiedHandle = LocalPlayer.CharacterAdded:Connect(function(Character)
            Character:WaitForChild("GrabbingScript")
            Toggle(false);task.wait(0.1)
            Toggle(false)
        end)
    else
        local LineTexture = LocalPlayer:FindFirstChild("FartherReach")
        if LineTexture then
            LineTexture:Destroy()
        end

        ScriptNotify.Parent = ReplicatedStorage.GamepassEvents
        Activator.Name = "LimitedTimeToyEvent"
        Activator.Parent = ReplicatedStorage.MenuToys

        ReloadScript()
        DiedHandle:Disconnect()
        DiedHandle = nil
    end
end

Toggle(true)

BindHandle = UIS.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end

    if input.KeyCode == Config.Toggle then
        if Cooldown then return end

        Cooldown = true
        Toggle(true)

        task.delay(0.2, function()
            Cooldown = false
        end)

    elseif input.KeyCode == Config.Unload then
        Notify({
            Title = "Further Reach",
            Description = "Unloading...",
            Duration = 5
        })

        if Config.Working then
            Toggle(false)
        end

        BindHandle:Disconnect()
    end
end)

local w = game:GetService("Workspace")
local rs = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local me = Players.LocalPlayer

local Struggle = rs.CharacterEvents.Struggle

local ViewEscape  = me.PlayerGui.ControlsGui.PCFrame.Escape
local ViewTime = me.PlayerGui.ControlsGui.PCFrame.EscapeTimer.TimeToEscape
local Timer = 3
local HaveOwner = false
local time = tick()

me.Character.Head.ChildAdded:Connect(function(PartOwner)
	if PartOwner.Name == "PartOwner" then
		HaveOwner = true
		time = tick()
		while true do
			if Timer > 0 then
				if PartOwner.Parent then
					if tick()-time <= 1 then
						task.wait()
					else
						Timer = Timer - 1
						time = tick()
						continue
					end
				else
					break
				end
			else
				break
			end
		end
	end
end)

me.Character.Head.ChildRemoved:Connect(function(PartOwner)
	if PartOwner.Name == "PartOwner" then
		HaveOwner = false
		time = tick()
		task.defer(function()
			while ViewTime.Parent.Visible do
				ViewTime.Text = tostring(Timer)
				task.wait()
			end
		end)
		while true do
			if Timer < 3 then
				local char = me.Character or me.CharacterAdded:Wait()
				local head = char:WaitForChild("Head")
				if not(head:FindFirstChild("PartOwner")) then
					if tick()-time <= 1 then
						task.wait()
					else
						Timer = Timer + 1
						time = tick()
						continue
					end
				else
					break
				end
			else
				break
			end
		end
	end
end)

me.CharacterAdded:Connect(function(char)
	local Head = char:WaitForChild("Head")
	local PCFrame = me.PlayerGui:WaitForChild("ControlsGui"):WaitForChild("PCFrame")
	ViewEscape  = PCFrame:WaitForChild("Escape")
	ViewTime = PCFrame:WaitForChild("EscapeTimer"):WaitForChild("TimeToEscape")
	Head.ChildAdded:Connect(function(PartOwner)
		if PartOwner.Name == "PartOwner" then
			HaveOwner = true
			time = tick()
			while true do
				if Timer > 0 then
					if PartOwner.Parent then
						if tick()-time <= 1 then
							task.wait()
						else
							Timer = Timer - 1
							time = tick()
							continue
						end
					else
						break
					end
				else
					break
				end
			end
		end
	end)

	Head.ChildRemoved:Connect(function(PartOwner)
		if PartOwner.Name == "PartOwner" then
			HaveOwner = false
			time = tick()
			task.defer(function()
				while ViewTime.Parent.Visible do
					ViewTime.Text = tostring(Timer)
					task.wait()
				end
			end)
			while true do
				if Timer < 3 then
					if not HaveOwner then
						if tick()-time <= 1 then
							task.wait()
						else
							Timer = Timer + 1
							time = tick()
							continue
						end
					else
						break
					end
				else
					break
				end
			end
		end
	end)
end)

UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Space and ViewEscape.Visible then
		Struggle:FireServer(me)
	end
end)


-- Обновляем интерфейс в отдельной задаче, чтобы код ниже тоже запускался.
task.spawn(function()
	while true do
		if HaveOwner then
			if Timer > 0 then
				if ViewTime then ViewTime.Text = tostring(Timer) end
				task.wait()
			else
				if ViewEscape then ViewEscape.Visible = true end
				if ViewTime and ViewTime.Parent then ViewTime.Parent.Visible = false end
				task.wait()
			end
		else
			if ViewEscape then ViewEscape.Visible = false end
			task.wait()
		end
	end
end)



-- возвращатель чата (типо)

-- Ожидание чата и ошибки доступа к CoreGui не должны мешать загрузке координат.
task.spawn(function()
	local ok, err = pcall(function()
		local experienceChat = game:GetService("CoreGui"):WaitForChild("ExperienceChat", 5)
		local appLayout = experienceChat and experienceChat:WaitForChild("appLayout", 5)
		local chatInputBar = appLayout and appLayout:WaitForChild("chatInputBar", 5)
		if chatInputBar then
			chatInputBar.Visible = true
		end
	end)
	if not ok then
		warn("[Chat] Не удалось восстановить поле ввода:", err)
	end
end)



-- координаты

-- LocalScript: Ультра-минималистичный UI координат
-- Разместить в: StarterPlayer > StarterPlayerScripts

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local player = Players.LocalPlayer

-- ===== Создание GUI =====
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CoordsMiniUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = player:WaitForChild("PlayerGui")

-- Основная рамка
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.Position = UDim2.new(0, 0, 1, 0) -- левый нижний угол, без отступов
frame.AnchorPoint = Vector2.new(0, 1)
frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
frame.BackgroundTransparency = 0
frame.BorderSizePixel = 0
frame.AutomaticSize = Enum.AutomaticSize.Y
frame.Size = UDim2.new(0, 60, 0, 0)
frame.Parent = screenGui

-- Вертикальный список
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 2)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.Parent = frame

-- Отступы внутри черного фона
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 4)
padding.PaddingBottom = UDim.new(0, 4)
padding.PaddingLeft = UDim.new(0, 6)
padding.PaddingRight = UDim.new(0, 6)
padding.Parent = frame

-- Состояние привязки к бортикам ("left" | "right" | nil, "bottom" | "top" | nil)
local dockX = "left"
local dockY = "bottom"

local rows = {}

-- Функция создания строки
local function createRow(name, color, order)
	local row = Instance.new("TextLabel")
	row.Name = name .. "Row"
	row.BackgroundTransparency = 1
	row.Text = "0"
	row.TextColor3 = color
	row.Font = Enum.Font.Code
	row.TextSize = 16
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 18)
	row.Parent = frame
	table.insert(rows, row)
	return row
end

local xRow = createRow("X", Color3.fromRGB(255, 60, 60), 1)
local yRow = createRow("Y", Color3.fromRGB(60, 255, 60), 2)
local zRow = createRow("Z", Color3.fromRGB(60, 160, 255), 3)

-- Обновление выравнивания текста и ширины фрейма под самую длинную строку
local function updateTextAlignmentAndWidth()
	local targetAlign = Enum.TextXAlignment.Center
	local listAlign = Enum.HorizontalAlignment.Center

	if dockX == "left" then
		targetAlign = Enum.TextXAlignment.Left
		listAlign = Enum.HorizontalAlignment.Left
	elseif dockX == "right" then
		targetAlign = Enum.TextXAlignment.Right
		listAlign = Enum.HorizontalAlignment.Right
	end

	list.HorizontalAlignment = listAlign

	local maxTextWidth = 40
	for _, row in ipairs(rows) do
		row.TextXAlignment = targetAlign
		local textBounds = TextService:GetTextSize(
			row.Text,
			row.TextSize,
			row.Font,
			Vector2.new(1000, row.AbsoluteSize.Y > 0 and row.AbsoluteSize.Y or 18)
		)
		if textBounds.X > maxTextWidth then
			maxTextWidth = textBounds.X
		end
	end

	local horizontalPad = padding.PaddingLeft.Offset + padding.PaddingRight.Offset
	local totalWidth = math.ceil(maxTextWidth) + horizontalPad + 2
	frame.Size = UDim2.new(0, totalWidth, 0, 0)
end

-- ===== Обновление координат =====
local function formatNum(n)
	local rounded = math.floor(n * 10 + 0.5) / 10
	if rounded == math.floor(rounded) then
		return tostring(rounded)
	else
		return string.format("%.1f", rounded)
	end
end

local function updateCoords()
	local character = player.Character
	if not character then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local pos = root.Position
	xRow.Text = formatNum(pos.X)
	yRow.Text = formatNum(pos.Y)
	zRow.Text = formatNum(pos.Z)
	updateTextAlignmentAndWidth()
end

RunService.RenderStepped:Connect(updateCoords)

player.CharacterAdded:Connect(function(char)
	char:WaitForChild("HumanoidRootPart", 5)
	updateCoords()
end)

-- ===== Перетаскивание и привязка =====
local SNAP_DISTANCE = 10

local dragging = false
local dragStart = nil
local startPos = nil

local function getScreenSize()
	local camera = workspace.CurrentCamera
	if camera then
		return camera.ViewportSize
	end
	return Vector2.new(1920, 1080)
end

local function getFramePosInPixels(screenSize)
	local currentPos = frame.Position
	local posX = currentPos.X.Offset + currentPos.X.Scale * screenSize.X
	local posY = currentPos.Y.Offset + currentPos.Y.Scale * screenSize.Y
	return posX, posY
end

local function clampToScreen(posX, posY, screenSize, frameSize)
	local minX = 0
	local maxX = math.max(0, screenSize.X - frameSize.X)
	local minY = math.min(screenSize.Y, frameSize.Y)
	local maxY = screenSize.Y

	return math.clamp(posX, minX, maxX), math.clamp(posY, minY, maxY)
end

-- Вычисляет позицию с учётом активной привязки к краям и порога SNAP_DISTANCE = 10
local function evaluateSnap(posX, posY, screenSize, frameSize, updateDockState)
	local clampedX, clampedY = clampToScreen(posX, posY, screenSize, frameSize)

	local left = clampedX
	local rightDist = math.max(0, screenSize.X - (clampedX + frameSize.X))
	local top = math.max(0, clampedY - frameSize.Y)
	local bottomDist = math.max(0, screenSize.Y - clampedY)

	if updateDockState then
		if left <= SNAP_DISTANCE then
			dockX = "left"
		elseif rightDist <= SNAP_DISTANCE then
			dockX = "right"
		else
			dockX = nil
		end

		if bottomDist <= SNAP_DISTANCE then
			dockY = "bottom"
		elseif top <= SNAP_DISTANCE then
			dockY = "top"
		else
			dockY = nil
		end

		updateTextAlignmentAndWidth()
		frameSize = frame.AbsoluteSize
		clampedX, clampedY = clampToScreen(posX, posY, screenSize, frameSize)
	end

	local finalX = clampedX
	local finalY = clampedY

	if dockX == "left" then
		finalX = 0
	elseif dockX == "right" then
		finalX = math.max(0, screenSize.X - frameSize.X)
	end

	if dockY == "bottom" then
		finalY = screenSize.Y
	elseif dockY == "top" then
		finalY = math.min(screenSize.Y, frameSize.Y)
	end

	finalX, finalY = clampToScreen(finalX, finalY, screenSize, frameSize)
	return math.round(finalX), math.round(finalY)
end

-- Применение позиции при смене разрешения / переключении fullscreen / окна
local function applyViewportLayout()
	if dragging then return end

	updateTextAlignmentAndWidth()
	local screenSize = getScreenSize()
	local frameSize = frame.AbsoluteSize
	if frameSize.X == 0 or frameSize.Y == 0 then return end

	local posX, posY = getFramePosInPixels(screenSize)

	if dockX == "right" then
		posX = screenSize.X - frameSize.X
	elseif dockX == "left" then
		posX = 0
	end

	if dockY == "bottom" then
		posY = screenSize.Y
	elseif dockY == "top" then
		posY = frameSize.Y
	end

	local newX, newY = evaluateSnap(posX, posY, screenSize, frameSize, false)
	frame.Position = UDim2.new(0, newX, 0, newY)
end

-- Начало перетаскивания
frame.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		local screenSize = getScreenSize()
		local px, py = getFramePosInPixels(screenSize)
		startPos = UDim2.new(0, px, 0, py)
	end
end)

-- Процесс перетаскивания
UserInputService.InputChanged:Connect(function(input)
	if not dragging then return end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement
		and input.UserInputType ~= Enum.UserInputType.Touch then return end

	local delta = input.Position - dragStart
	local screenSize = getScreenSize()
	local frameSize = frame.AbsoluteSize

	local rawX = startPos.X.Offset + delta.X
	local rawY = startPos.Y.Offset + delta.Y

	local newX, newY = evaluateSnap(rawX, rawY, screenSize, frameSize, true)
	frame.Position = UDim2.new(0, newX, 0, newY)
end)

-- Конец перетаскивания
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		if dragging then
			dragging = false
			local screenSize = getScreenSize()
			local frameSize = frame.AbsoluteSize
			local px, py = getFramePosInPixels(screenSize)
			local newX, newY = evaluateSnap(px, py, screenSize, frameSize, true)
			frame.Position = UDim2.new(0, newX, 0, newY)
		end
	end
end)

-- ===== Отслеживание изменения размера экрана (fullscreen / wide window) =====
local lastViewportSize = getScreenSize()

local function scheduleLayoutUpdate()
	task.defer(function()
		RunService.RenderStepped:Wait()
		local currentSize = getScreenSize()
		if currentSize ~= lastViewportSize then
			lastViewportSize = currentSize
		end
		applyViewportLayout()
	end)
end

local function hookCamera(cam)
	if not cam then return end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(scheduleLayoutUpdate)
end

hookCamera(workspace.CurrentCamera)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	hookCamera(workspace.CurrentCamera)
	scheduleLayoutUpdate()
end)

RunService.RenderStepped:Connect(function()
	if dragging then return end
	local currentSize = getScreenSize()
	if currentSize ~= lastViewportSize then
		lastViewportSize = currentSize
		applyViewportLayout()
	end
end)

-- Стартовое выравнивание ровно в левый нижний угол
task.defer(function()
	RunService.RenderStepped:Wait()
	local screenSize = getScreenSize()
	dockX = "left"
	dockY = "bottom"
	updateTextAlignmentAndWidth()
	frame.Position = UDim2.new(0, 0, 0, math.round(screenSize.Y))
end)

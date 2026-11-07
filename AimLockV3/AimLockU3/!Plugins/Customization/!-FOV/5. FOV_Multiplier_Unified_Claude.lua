--[[
	FOV Multiplier (1-170) — единый скрипт
	- Плавное изменение FOV (Smooth)
	- Фикс мыши (Mouse.Hit / Target / UnitRay / Origin, ViewportPointToRay, ScreenPointToRay)
	- Фикс WorldToViewportPoint / WorldToScreenPoint (ESP и прочие скрипты)
	- Свои ники вместо съехавших штатных
	- Экспериментальный фикс неба (по умолчанию выключен)
	Меню: RightShift — скрыть/показать.
	Для фикса мыши нужен экзекьютор с hookmetamethod и getnamecallmethod.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
local mouse = player:GetMouse()

local ENGINE_MAX = 120      -- предел движка для Camera.FieldOfView
local MIN_FOV, MAX_FOV = 1, 170
local DEFAULT_FOV = 70
local SMOOTH_SPEED = 10     -- скорость сглаживания (больше = быстрее)

---------------------------------------------------------
-- 0. ОЧИСТКА ПРЕДЫДУЩЕГО ЗАПУСКА (если скрипт запущен повторно)
---------------------------------------------------------
local genv = (getgenv and getgenv()) or _G
if genv.__FOVMultiplierCleanup then
	pcall(genv.__FOVMultiplierCleanup)
end

local alive = true
local connections = {}
local function track(conn)
	connections[#connections + 1] = conn
	return conn
end

pcall(function() RunService:UnbindFromRenderStep("FOV_Restore") end)
pcall(function() RunService:UnbindFromRenderStep("FOV_Apply") end)

---------------------------------------------------------
-- 1. СОСТОЯНИЕ
---------------------------------------------------------
local currentFOV = math.clamp(camera.FieldOfView, MIN_FOV, ENGINE_MAX) -- сглаженное значение
local targetFOV = currentFOV                                           -- куда тянемся
local animating = false
local active = false          -- true, пока реальный FOV > 120 (работает растяжка)

local smoothEnabled = true
local tagsEnabled = true
local skyOption = false

local origCF = camera.CFrame  -- оригинальный (нерастянутый) CFrame камеры
local scaledCF = nil          -- растянутый CFrame, выставленный нами в этом кадре

-- Реальный CFrame камеры без растяжки
local function getBaseCF()
	local cf = camera.CFrame
	if scaledCF and cf:FuzzyEq(scaledCF, 1e-3) then
		return origCF
	end
	return cf
end

local function realFOV()
	return active and currentFOV or camera.FieldOfView
end

local function setTarget(v)
	-- Если камеру менял кто-то другой (например, Infinite Yield), стартуем от реального значения
	if not animating and not active then
		currentFOV = camera.FieldOfView
	end
	targetFOV = v
	animating = true
end

---------------------------------------------------------
-- 2. СОБСТВЕННАЯ ПРОЕКЦИЯ (по реальному FOV)
---------------------------------------------------------
local function projectWorld(pos)
	local vs = camera.ViewportSize
	local rel = getBaseCF():PointToObjectSpace(pos)
	local depth = -rel.Z
	local d = depth ~= 0 and depth or 1e-6
	local t = math.tan(math.rad(realFOV() / 2))
	local nx = rel.X / (d * t * (vs.X / vs.Y))
	local ny = rel.Y / (d * t)
	local x = (nx * 0.5 + 0.5) * vs.X
	local y = (0.5 - ny * 0.5) * vs.Y
	local onScreen = depth > 0 and x >= 0 and x <= vs.X and y >= 0 and y <= vs.Y
	return Vector3.new(x, y, depth), onScreen
end

local function viewportPointToRay(x, y)
	local vs = camera.ViewportSize
	local t = math.tan(math.rad(realFOV() / 2))
	local nx = (x / vs.X) * 2 - 1
	local ny = 1 - (y / vs.Y) * 2
	local cf = getBaseCF()
	local dir = cf:VectorToWorldSpace(Vector3.new(nx * t * (vs.X / vs.Y), ny * t, -1)).Unit
	return cf.Position, dir
end

---------------------------------------------------------
-- 3. СВОИ НИКИ
---------------------------------------------------------
local function guiParent()
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then return h end
	return playerGui
end

local tagGui = Instance.new("ScreenGui")
tagGui.Name = "FOVNameTags"
tagGui.IgnoreGuiInset = true
tagGui.ResetOnSpawn = false
tagGui.DisplayOrder = 5
tagGui.Parent = guiParent()

local tags = {}        -- [Player] = TextLabel
local nameBackup = {}  -- [Humanoid] = оригинальный DisplayDistanceType
local tagsDirty = false

local function makeTag()
	local tag = Instance.new("TextLabel")
	tag.BackgroundTransparency = 1
	tag.Size = UDim2.fromOffset(200, 20)
	tag.AnchorPoint = Vector2.new(0.5, 1)
	tag.TextColor3 = Color3.new(1, 1, 1)
	tag.TextStrokeTransparency = 0.5
	tag.Font = Enum.Font.SourceSansBold
	tag.TextSize = 16
	tag.Visible = false
	tag.Parent = tagGui
	return tag
end

local function clearTags()
	for _, tag in pairs(tags) do
		tag.Visible = false
	end
	for hum, old in pairs(nameBackup) do
		if hum.Parent then
			pcall(function() hum.DisplayDistanceType = old end)
		end
		nameBackup[hum] = nil
	end
end

local function tagStep()
	if not (active and tagsEnabled) then
		if tagsDirty then
			clearTags()
			tagsDirty = false
		end
		return
	end
	tagsDirty = true

	local camPos = getBaseCF().Position
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local head = char and char:FindFirstChild("Head")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local tag = tags[plr]
		local shown = false

		if head and hum and head:IsA("BasePart") then
			if nameBackup[hum] == nil then
				nameBackup[hum] = hum.DisplayDistanceType
			end
			-- Если игра сама скрыла ники (None), мы их тоже не показываем
			if nameBackup[hum] ~= Enum.HumanoidDisplayDistanceType.None then
				if hum.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
					hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				end
				local dist = (head.Position - camPos).Magnitude
				if dist > 4 and dist <= hum.NameDisplayDistance then
					local v, onScreen = projectWorld(head.Position + Vector3.new(0, head.Size.Y / 2 + 1.2, 0))
					if onScreen then
						if not tag then
							tag = makeTag()
							tags[plr] = tag
						end
						tag.Text = hum.DisplayName ~= "" and hum.DisplayName or plr.DisplayName
						tag.Position = UDim2.fromOffset(v.X, v.Y)
						tag.Visible = true
						shown = true
					end
				end
			end
		end

		if tag and not shown then
			tag.Visible = false
		end
	end
end

track(Players.PlayerRemoving:Connect(function(plr)
	if tags[plr] then
		tags[plr]:Destroy()
		tags[plr] = nil
	end
end))

---------------------------------------------------------
-- 4. НЕБО (экспериментально: Skybox нельзя исправить из Luau)
---------------------------------------------------------
local skyStash = {}
local blankSky = nil
local skyHidden = false

local function setSkyHidden(hide)
	skyHidden = hide
	if hide then
		for _, s in ipairs(Lighting:GetChildren()) do
			if s:IsA("Sky") and s ~= blankSky then
				table.insert(skyStash, s)
				s.Parent = nil
			end
		end
		if not blankSky then
			blankSky = Instance.new("Sky")
			blankSky.SkyboxBk = ""
			blankSky.SkyboxDn = ""
			blankSky.SkyboxFt = ""
			blankSky.SkyboxLf = ""
			blankSky.SkyboxRt = ""
			blankSky.SkyboxUp = ""
			blankSky.StarCount = 0
			blankSky.CelestialBodiesShown = false
		end
		blankSky.Parent = Lighting
	else
		if blankSky then blankSky.Parent = nil end
		for _, s in ipairs(skyStash) do
			s.Parent = Lighting
		end
		table.clear(skyStash)
	end
end

---------------------------------------------------------
-- 5. РЕНДЕР: восстановление -> (камера Roblox) -> растяжка
---------------------------------------------------------
-- Перед шагом камеры Roblox возвращаем оригинальный CFrame, чтобы камера-модуль
-- не работала с уже растянутой матрицей (меньше дрейфа и перекосов).
RunService:BindToRenderStep("FOV_Restore", Enum.RenderPriority.First.Value, function()
	if scaledCF and camera.CFrame:FuzzyEq(scaledCF, 1e-3) then
		camera.CFrame = origCF
	end
	scaledCF = nil
end)

RunService:BindToRenderStep("FOV_Apply", Enum.RenderPriority.Last.Value, function(dt)
	-- Плавное изменение (Smooth)
	local wasAnimating = animating
	if animating then
		if smoothEnabled then
			local a = 1 - math.exp(-SMOOTH_SPEED * dt)
			currentFOV = currentFOV + (targetFOV - currentFOV) * a
			if math.abs(targetFOV - currentFOV) < 0.05 then
				currentFOV = targetFOV
				animating = false
			end
		else
			currentFOV = targetFOV
			animating = false
		end
	end

	active = currentFOV > ENGINE_MAX + 0.01

	if active then
		origCF = camera.CFrame
		camera.FieldOfView = ENGINE_MAX
		local dv = math.tan(math.rad(ENGINE_MAX / 2)) / math.tan(math.rad(currentFOV / 2))
		scaledCF = origCF * CFrame.new(0, 0, 0, dv, 0, 0, 0, dv, 0, 0, 0, 1)
		camera.CFrame = scaledCF
	elseif wasAnimating then
		-- Обычный режим: двигаем FOV, только пока идёт анимация.
		-- В покое камеру не трогаем, и другие скрипты могут менять FOV сами.
		camera.FieldOfView = currentFOV
	end

	local wantSkyHidden = skyOption and active
	if wantSkyHidden ~= skyHidden then
		setSkyHidden(wantSkyHidden)
	end

	tagStep()
end)

track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	local newCam = workspace.CurrentCamera
	if newCam then
		camera = newCam
		scaledCF = nil
		origCF = camera.CFrame
	end
end))

---------------------------------------------------------
-- 6. ХУКИ: мышь и проекция
---------------------------------------------------------
local hooksOK = false

local function installHooks()
	if not (hookmetamethod and getnamecallmethod) then
		return false
	end
	local wrap = newcclosure or function(f) return f end

	local oldIndex
	oldIndex = hookmetamethod(game, "__index", wrap(function(self, key)
		if alive and active and self == mouse and type(key) == "string" then
			if key == "Hit" or key == "Target" or key == "UnitRay" or key == "Origin" then
				local loc = UserInputService:GetMouseLocation()
				local origin, dir = viewportPointToRay(loc.X, loc.Y)

				local params = RaycastParams.new()
				local filter = oldIndex(mouse, "TargetFilter")
				if typeof(filter) == "Instance" then
					params.FilterType = Enum.RaycastFilterType.Exclude
					params.FilterDescendantsInstances = { filter }
				end
				local result = workspace:Raycast(origin, dir * 1000, params)

				if key == "Hit" then
					local p = result and result.Position or (origin + dir * 1000)
					return CFrame.lookAt(p, p + dir)
				elseif key == "Target" then
					return result and result.Instance or nil
				elseif key == "UnitRay" then
					return Ray.new(origin, dir)
				else -- Origin
					return CFrame.lookAt(origin, origin + dir)
				end
			end
		end
		return oldIndex(self, key)
	end))

	local oldNamecall
	oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		if alive and active and self == camera then
			local method = getnamecallmethod()
			if method == "ViewportPointToRay" or method == "ScreenPointToRay" then
				local x, y, depth = ...
				if type(x) == "number" and type(y) == "number" then
					if method == "ScreenPointToRay" then
						local inset = GuiService:GetGuiInset()
						x = x + inset.X
						y = y + inset.Y
					end
					local origin, dir = viewportPointToRay(x, y)
					if type(depth) == "number" then
						origin = origin + dir * depth
					end
					return Ray.new(origin, dir)
				end
			elseif method == "WorldToViewportPoint" or method == "WorldToScreenPoint" then
				local pos = ...
				if typeof(pos) == "Vector3" then
					local v, onScreen = projectWorld(pos)
					if method == "WorldToScreenPoint" then
						local inset = GuiService:GetGuiInset()
						v = Vector3.new(v.X - inset.X, v.Y - inset.Y, v.Z)
					end
					return v, onScreen
				end
			end
		end
		return oldNamecall(self, ...)
	end))

	return true
end

do
	local ok, res = pcall(installHooks)
	hooksOK = ok and res == true
	if not hooksOK then
		warn("[FOV] hookmetamethod недоступен: фикс мыши и WorldToViewportPoint не применён")
	end
end

---------------------------------------------------------
-- 7. МЕНЮ
---------------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "UnifiedFOVMenu"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 10
screenGui.Parent = guiParent()

local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.Size = UDim2.new(0, 300, 0, 230)
frame.Position = UDim2.new(0, 20, 0.5, -115)
frame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = screenGui

do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = frame
end

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundTransparency = 1
title.Text = "Плавный Регулятор FOV (1-170)"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 16
title.Font = Enum.Font.SourceSansBold
title.Parent = frame

local function newButton(text, x, y, w, h, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, h)
	b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = color
	b.Text = text
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.SourceSansBold
	b.TextSize = 14
	b.AutoButtonColor = true
	b.Parent = frame
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = b
	return b
end

local ON_COLOR = Color3.fromRGB(50, 150, 90)
local OFF_COLOR = Color3.fromRGB(70, 70, 80)

-- Ползунок ----------------------------------------------
local function createSlider(posY, minVal, maxVal, defaultVal)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -20, 0, 20)
	label.Position = UDim2.new(0, 10, 0, posY)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(200, 200, 200)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.SourceSans
	label.TextSize = 14
	label.Parent = frame

	local bg = Instance.new("TextButton")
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
	fill.BorderSizePixel = 0
	fill.Parent = bg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 6)
	fillCorner.Parent = fill

	local function refresh(val)
		fill.Size = UDim2.new((val - minVal) / (maxVal - minVal), 0, 1, 0)
		if val <= ENGINE_MAX then
			fill.BackgroundColor3 = Color3.fromRGB(0, 162, 255)
			label.Text = string.format("Общий FOV: %d (Стандарт)", val)
		else
			fill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
			label.Text = string.format("Общий FOV: %d (Матричный / Искажение)", val)
		end
	end
	refresh(defaultVal)

	local isDragging = false

	local function updateInput(input)
		local width = bg.AbsoluteSize.X
		if width <= 0 then return end
		local posX = math.clamp(input.Position.X - bg.AbsolutePosition.X, 0, width)
		local val = math.floor(minVal + (maxVal - minVal) * (posX / width) + 0.5)
		refresh(val)
		setTarget(val)
	end

	bg.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			isDragging = true
			frame.Active = false -- не таскать меню, пока тянем ползунок
			updateInput(input)
		end
	end)

	track(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			isDragging = false
			frame.Active = true
		end
	end))

	track(UserInputService.InputChanged:Connect(function(input)
		if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			updateInput(input)
		end
	end))

	return { Set = refresh }
end

local startVal = math.clamp(math.floor(camera.FieldOfView + 0.5), MIN_FOV, MAX_FOV)
local fovSlider = createSlider(45, MIN_FOV, MAX_FOV, startVal)

-- Переключатели -----------------------------------------
local function bindToggle(button, getText, getState, setState)
	local function paint()
		button.Text = getText(getState())
		button.BackgroundColor3 = getState() and ON_COLOR or OFF_COLOR
	end
	paint()
	button.MouseButton1Click:Connect(function()
		setState(not getState())
		paint()
	end)
end

local smoothBtn = newButton("", 10, 95, 135, 28, OFF_COLOR)
bindToggle(smoothBtn,
	function(s) return "Плавность: " .. (s and "Вкл" or "Выкл") end,
	function() return smoothEnabled end,
	function(v) smoothEnabled = v end)

local tagsBtn = newButton("", 155, 95, 135, 28, OFF_COLOR)
bindToggle(tagsBtn,
	function(s) return "Свои ники: " .. (s and "Вкл" or "Выкл") end,
	function() return tagsEnabled end,
	function(v) tagsEnabled = v end)

local skyBtn = newButton("", 10, 130, 280, 28, OFF_COLOR)
bindToggle(skyBtn,
	function(s) return "Скрыть небо при FOV>120 (экспер.): " .. (s and "Вкл" or "Выкл") end,
	function() return skyOption end,
	function(v) skyOption = v end)

-- Сброс -------------------------------------------------
local resetButton = newButton("Сбросить к 70 (Default)", 10, 165, 280, 32, Color3.fromRGB(215, 60, 60))
resetButton.MouseButton1Click:Connect(function()
	setTarget(DEFAULT_FOV)
	fovSlider.Set(DEFAULT_FOV)
end)

-- Статус ------------------------------------------------
local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 20)
status.Position = UDim2.new(0, 10, 0, 203)
status.BackgroundTransparency = 1
status.TextXAlignment = Enum.TextXAlignment.Left
status.Font = Enum.Font.SourceSans
status.TextSize = 12
status.TextColor3 = hooksOK and Color3.fromRGB(120, 200, 140) or Color3.fromRGB(230, 170, 90)
status.Text = (hooksOK and "Мышь/проекция: фикс активен" or "Мышь/проекция: хуки недоступны") .. "  |  RightShift — меню"
status.Parent = frame

track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.RightShift then
		frame.Visible = not frame.Visible
	end
end))

---------------------------------------------------------
-- 8. ВЫГРУЗКА (вызывается при повторном запуске скрипта)
---------------------------------------------------------
genv.__FOVMultiplierCleanup = function()
	alive = false -- старые хуки становятся прозрачными
	pcall(function() RunService:UnbindFromRenderStep("FOV_Restore") end)
	pcall(function() RunService:UnbindFromRenderStep("FOV_Apply") end)
	for _, c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	if scaledCF and camera.CFrame:FuzzyEq(scaledCF, 1e-3) then
		camera.CFrame = origCF
	end
	if skyHidden then setSkyHidden(false) end
	clearTags()
	screenGui:Destroy()
	tagGui:Destroy()
end

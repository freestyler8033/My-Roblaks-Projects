task.spawn(function()
    local lp = game.Players.LocalPlayer
    local rs = game:GetService("ReplicatedStorage")

    local SNO = rs:WaitForChild("GrabEvents"):WaitForChild("SetNetworkOwner")
    local STRF = rs:WaitForChild("MenuToys"):WaitForChild("SpawnToyRemoteFunction")
    local SPE = rs:WaitForChild("PlayerEvents"):WaitForChild("StickyPartEvent")
    local spawned = workspace:WaitForChild(lp.Name .. "SpawnedInToys")

    local Objects = {
        workspace.Plots.Plot1.PlotArea,
        workspace.Plots.Plot2.PlotArea,
        workspace.Plots.Plot3.PlotArea,
        workspace.Plots.Plot4.PlotArea,
        workspace.Plots.Plot5.PlotArea
    }

    local function GetStickTarget(obj)
        if obj:IsA("BasePart") then
            return obj
        end
        return obj:FindFirstChildWhichIsA("BasePart", true)
    end

    local mychar = lp.Character or lp.CharacterAdded:Wait()
    local myroot = mychar:WaitForChild("HumanoidRootPart")

    local shurikensSpawned = 0
    local currentPlotIndex = 1

    local connection
    connection = spawned.ChildAdded:Connect(function(child)
        if child.Name ~= "NinjaShuriken" then return end

        local targetPlotIndex = currentPlotIndex
        currentPlotIndex = currentPlotIndex % 5 + 1
        shurikensSpawned = shurikensSpawned + 1

        task.spawn(function()
			local SoundPart = child:WaitForChild("SoundPart", 5)
			local StickyPart = child:WaitForChild("StickyPart", 5)

			if not SoundPart or not StickyPart then return end

			local Object = GetStickTarget(Objects[targetPlotIndex])
			if not Object then return end

			-- CFrame как в оригинале BreakPlot
			local cframe
			if targetPlotIndex == 5 then
				cframe = CFrame.new(2147483648, 2147483648, 2147483648)
			else
				cframe = CFrame.new(1099511627776, 1099511627776, 1099511627776)
			end

			-- SNO лучше на StickyPart (как в оригинале)
			SNO:FireServer(StickyPart, StickyPart.CFrame)
			task.wait(0.2)

			local stickyWeld = StickyPart:FindFirstChild("StickyWeld")
			SPE:FireServer(StickyPart, Object, cframe)

			-- Ждём подтверждения
			local t0 = tick()
			while stickyWeld and stickyWeld.Parent do
				if stickyWeld.Part1 == Object then
					return true  -- успех
				end
				if tick() - t0 > 0.8 then
					break
				end
				task.wait()
			end
			-- неудача: тут можно уничтожить шурикен
			return false
		end)
    end)

    for i = 1, 5 do
        if not myroot then break end
        STRF:InvokeServer("NinjaShuriken", myroot.CFrame * CFrame.new(0, 0, 25), Vector3.new(0, 0, 0))
        task.wait(0.15)
    end

    task.wait(1.2)
    if connection then
        connection:Disconnect()
    end
end)
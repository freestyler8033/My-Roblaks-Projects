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
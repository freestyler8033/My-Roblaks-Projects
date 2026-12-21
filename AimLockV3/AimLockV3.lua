print("Nothing to show you here yet. WIP.")
task.wait(1.5)
print("I'll just be updating this file once the new feature added or the bug fixed.")
task.wait(3)
print("Maybe I should do 2 variations of that. I originally intended this to be with Obsidian UI and the custom self-made UI. The Obsidian may load longer by some time, but it is overall better, and already working thing with (almost) everything I want.")
task.wait(10)
print("But nah, I'll do the Obsidian version first, and find a way to show the changelog as the .md file inside the UI. That would be interesting to explore.")
task.wait(7)
print("The 'Changelog.md' file is actually a reference file of what MD (or Obsidian The Markdown Software) can do. Ignore that shi. (You can check it ofc if you are too interested.")
task.wait(8)
print(":D")
task.wait(1)
print("U - stands for Unrealeased, V - stands for Version, UV - Unreleased Version (Now it's just U, NOT THE ULTRAVIOLET!!)")
task.wait(6)
print("I'll try to make this thing not for FTAP only, but for the other games by putting the switch between 'CFrame' and 'mousemoverel', I hope this works well.")
task.wait(7)
local SoundService = game:GetService("SoundService")

local url = "https://raw.githubusercontent.com/freestyler8033/My-Roblaks-Projects/main/AimLockV3/CYFMH2CutVersion.mp3"
local fileName = "CYFMH2CutVersion.mp3"

if not isfile(fileName) then
    writefile(fileName, game:HttpGet(url))
end

local sound = Instance.new("Sound")
sound.SoundId = getcustomasset(fileName)
sound.Volume = 0.3
sound.Looped = false
sound.Parent = SoundService

sound:Play()

sound.Ended:Connect(function()
    sound:Destroy()
end)
print("CAN YOU HEAR THE SILENCE?")
task.wait(3.8)
print("CAN YOU SEE THE DAAARK?")
task.wait(3.7)
print("CAN YOU FIX THE BROKEN?")
task.wait(3.8)
print("CAN YOU FEEL?")
task.wait(1.85)
print("CAN YOU FEEL MY HEAAAAAAART?")

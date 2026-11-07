_G.FOVChangerConnection = _G.FOVChangerConnection or nil
 
if _G.FOVChangerConnection then
    _G.FOVChangerConnection:Disconnect()
    _G.FOVChangerConnection = nil
end
 
local camera = workspace.Camera
 
_G.FOVChangerConnection = camera:GetPropertyChangedSignal("FieldOfView"):Connect(function()
    if camera.FieldOfView ~= 120 then
        camera.FieldOfView = 120
    end
end)
 
camera.FieldOfView = 120
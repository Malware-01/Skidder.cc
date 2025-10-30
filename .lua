local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera

local player = Players.LocalPlayer
-- Wait for the character to load before trying to access its parts
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid") -- Reference the Humanoid here
if not player or not character then return end

-- ### Configuration Variables ###
local TARGET_PREDICTION_TIME = 0.135 -- Your requested prediction time
local SMOOTHNESS = 0.05               -- Smoothing factor for camera movement
local MAX_RANGE = 200                 -- Max distance (Magnitude) to lock on
local TARGET_HEALTH_TOGGLE = 1        -- The '1HP' condition for targets

-- ### GUI Setup ###
local screenGui = Instance.new("ScreenGui", CoreGui)
screenGui.Name = "S"
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.ResetOnSpawn = false

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "Toggle"
toggleButton.Size = UDim2.new(0, 150, 0, 40)
toggleButton.Position = UDim2.new(0.01, 0, 0.5, -20)
toggleButton.TextColor3 = Color3.new(1, 1, 1)
toggleButton.TextScaled = true
toggleButton.Draggable = true
toggleButton.Parent = screenGui

-- ### State and Core Logic ###
local isToggleOn = false
local HeartbeatConnection = nil

-- Function to find the nearest valid target (Dummy with <= 1 HP)
local function findBestTarget()
    local bestTarget = nil
    local shortestDistance = MAX_RANGE
    local playerRoot = player.Character.PrimaryPart -- Assuming character exists
    
    for _, child in workspace:GetChildren() do
        local targetHumanoid = child:FindFirstChildOfClass("Humanoid")
        local rootPart = child:FindFirstChild("HumanoidRootPart")
        
        -- Check for a valid, near-death target
        if rootPart and targetHumanoid and targetHumanoid.Health > 0 and targetHumanoid.Health <= TARGET_HEALTH_TOGGLE then
            local distance = (rootPart.Position - playerRoot.Position).Magnitude
            
            -- Check if it's within range (Magnitude check)
            if distance < shortestDistance then
                shortestDistance = distance
                bestTarget = rootPart
            end
        end
    end
    return bestTarget
end

-- Function to handle the targeting loop
local function startTargetingLoop()
    if HeartbeatConnection then HeartbeatConnection:Disconnect() end
    
    HeartbeatConnection = RunService.Heartbeat:Connect(function()
        local target = findBestTarget()
        
        if target and player.Character then
            -- Prediction Calculation
            local targetVelocity = target.Velocity
            local predictedPosition = target.Position + (targetVelocity * TARGET_PREDICTION_TIME)
            
            -- Calculate rotation
            local lookCFrame = CFrame.lookAt(Camera.CFrame.Position, predictedPosition)
            
            -- Smoothing (Lerp)
            Camera.CFrame = Camera.CFrame:Lerp(lookCFrame, SMOOTHNESS)
        else
            -- If no target is found, relinquish camera control
            Camera.CameraType = Enum.CameraType.Custom
        end
    end)
end

-- Function to update the button's appearance and start/stop the loop
local function updateButtonState()
    if isToggleOn then
        toggleButton.Text = "Skidder.CC ON (Targeting)"
        toggleButton.BackgroundColor3 = Color3.fromRGB(0, 180, 0) -- Green
        Camera.CameraType = Enum.CameraType.Scriptable
        startTargetingLoop()
    else
        toggleButton.Text = "Skidder.CC OFF"
        toggleButton.BackgroundColor3 = Color3.fromRGB(180, 0, 0) -- Red
        Camera.CameraType = Enum.CameraType.Custom
        if HeartbeatConnection then HeartbeatConnection:Disconnect() end
    end
end

---
## 🔴 New: Automatic Turn-Off Logic
---

-- This function is called every time the local player's health changes.
local function checkLocalPlayerHealth(newHealth)
    -- Check if the system is currently ON AND the player's health is low (<= 1)
    if isToggleOn and newHealth <= 1 then
        isToggleOn = false -- Disable the system
        updateButtonState() -- Stop the targeting loop and update the button
        
        -- Send a notification that the system turned itself off
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Skidder.CC Safety System",
            Text = "Disabled. Player health is critical (<= 1).",
            Duration = 3 
        })
    end
end

-- Connect the function to the Humanoid's Health property change event.
humanoid:GetPropertyChangedSignal("Health"):Connect(checkLocalPlayerHealth)

-- Handle case where character is added/respawned
player.CharacterAdded:Connect(function(newCharacter)
    humanoid = newCharacter:WaitForChild("Humanoid")
    humanoid:GetPropertyChangedSignal("Health"):Connect(checkLocalPlayerHealth)
end)

-- ### Button Click Connection ###
toggleButton.MouseButton1Click:Connect(function()
    isToggleOn = not isToggleOn -- Flip the state
    updateButtonState() -- Update state and start/stop the loop
    
    local status = isToggleOn and "activated" or "deactivated"
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "Skidder.CC Toggle",
        Text = "Targeting system " .. status .. ".",
        Duration = 3 
    })
end)

-- Initial setup
updateButtonState()

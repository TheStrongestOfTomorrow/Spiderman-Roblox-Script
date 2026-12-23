--======================================================================
-- CORE UTILITIES: math, Maid, audio, raycast params, rig resolver
--======================================================================
function clamp(v, lo, hi)
        return math.max(lo, math.min(hi, v))
end

function flatVec(v)
        return Vector3.new(v.X, 0, v.Z)
end

function unitOr(v, fallback)
        if v.Magnitude > 0.001 then return v.Unit end
        return fallback or Vector3.new(0, 0, -1)
end

function atan2(y, x)
        if math.atan2 then return math.atan2(y, x) end
        return math.atan(y, x)
end

function safeDestroy(inst)
        if inst then pcall(function() inst:Destroy() end) end
end

Maid = {}
Maid.__index = Maid

function Maid.new()
        return setmetatable({ _tasks = {} }, Maid)
end

function Maid:Give(task)
        if task ~= nil then table.insert(self._tasks, task) end
        return task
end

function Maid:Cleanup()
        for i = #self._tasks, 1, -1 do
                local task = self._tasks[i]
                self._tasks[i] = nil
                local kind = typeof(task)
                if kind == "Instance" then
                        pcall(function() task:Destroy() end)
                elseif kind == "RBXScriptConnection" then
                        pcall(function() task:Disconnect() end)
                elseif kind == "function" then
                        pcall(task)
                end
        end
end

webMaid  = Maid.new() -- persistent web visuals (beams, anchors, ropes)
lifeMaid = Maid.new() -- per-life connections (death, zip tweens)
fxMaid   = Maid.new() -- short-lived impact FX

soundMaid = Maid.new()

function playSound(soundId, volume, pitch)
        if not CONFIG.AudioEnabled or not FXFolder or not FXFolder.Parent then return end
        pcall(function()
                local sound = Instance.new("Sound")
                sound.SoundId = soundId
                sound.Volume = volume or 0.5
                sound.PlaybackSpeed = pitch or 1
                sound.Parent = FXFolder
                sound:Play()
                soundMaid:Give(sound)
                task.delay(1.5, function()
                        soundMaid:_release(sound)
                        safeDestroy(sound)
                end)
        end)
end

function Maid:_release(task)
        for i = #self._tasks, 1, -1 do
                if self._tasks[i] == task then
                        table.remove(self._tasks, i)
                end
        end
end

local shakeTimer = 0
function cameraPulse(duration)
        if not CONFIG.ShakeEnabled then return end
        shakeTimer = math.max(shakeTimer, duration or 0.2)
end

function getShakeTimer()
        return shakeTimer
end

function tickShake(dt)
        shakeTimer = math.max(shakeTimer - dt, 0)
        return shakeTimer
end

--// Client FX folder + raycast filter -----------------------------------
FXFolder = Instance.new("Folder")
FXFolder.Name = "SpideyFX_Client"
FXFolder.Parent = Workspace

RayParams = RaycastParams.new()
RayParams.FilterType = Enum.RaycastFilterType.Exclude

function updateRayParams()
        local ignore = { FXFolder }
        if Character then table.insert(ignore, Character) end
        if Camera then table.insert(ignore, Camera) end
        RayParams.FilterDescendantsInstances = ignore
end

--// Rig resolver (R15 + R6) ---------------------------------------------
Rig = {
        IsR15 = true,
        DefaultWalkSpeed = 16,
        Joints = {},
        SavedRoot = nil,
        SavedPhysProps = nil,
}

local R6_JOINT_MAP = {
        RightShoulder = "Right Shoulder",
        LeftShoulder  = "Left Shoulder",
        RightHip      = "Right Hip",
        LeftHip       = "Left Hip",
}
local JOINT_NAMES = { "RightShoulder", "LeftShoulder", "RightHip", "LeftHip" }
local SHOULDER_NAMES = { "RightShoulder", "LeftShoulder" }
local HIP_NAMES = { "RightHip", "LeftHip" }

function refreshRig()
        -- Restore the previous character's physical properties before switching
        if Rig.SavedRoot and Rig.SavedRoot.Parent and Rig.SavedPhysProps ~= nil then
                pcall(function() Rig.SavedRoot.CustomPhysicalProperties = Rig.SavedPhysProps end)
        end
        Rig.SavedRoot = nil
        Rig.SavedPhysProps = nil

        Character = LocalPlayer.Character
        Humanoid  = Character and Character:FindFirstChildOfClass("Humanoid") or nil
        RootPart  = Character and Character:FindFirstChild("HumanoidRootPart") or nil
        Rig.IsR15 = (Humanoid ~= nil) and Humanoid.RigType == Enum.HumanoidRigType.R15

        Rig.Joints = {}
        for _, jointName in ipairs(JOINT_NAMES) do
                local motor = Character and Character:FindFirstChild(jointName, true) or nil
                if not motor and Character then
                        motor = Character:FindFirstChild(R6_JOINT_MAP[jointName], true)
                end
                if motor and motor:IsA("Motor6D") then
                        Rig.Joints[jointName] = { Motor = motor, C0 = motor.C0 }
                end
        end

        if Humanoid then
                if not sprintActive then
                        Rig.DefaultWalkSpeed = Humanoid.WalkSpeed
                end
                Engine.OrigJumpPower = Humanoid.JumpPower
                Engine.OrigUseJumpPower = Humanoid.UseJumpPower
                -- Engine owns Space; disable Roblox's built-in jump to avoid double-jumping
                pcall(function() Humanoid.JumpPower = 0 end)
        end

        updateRayParams()
end

function getWebHand(isLeft)
        if not Character then return RootPart end
        local hand = isLeft
                and (Character:FindFirstChild("LeftHand") or Character:FindFirstChild("Left Arm") or Character:FindFirstChild("LeftLowerArm"))
                or  (Character:FindFirstChild("RightHand") or Character:FindFirstChild("Right Arm") or Character:FindFirstChild("RightLowerArm"))
        return hand or RootPart
end

local function restoreJointList(names)
        for _, jointName in ipairs(names) do
                local data = Rig.Joints[jointName]
                if data and data.Motor and data.Motor.Parent then
                        data.Motor.C0 = data.C0
                end
        end
end

function resetShoulders() restoreJointList(SHOULDER_NAMES) end
function resetHips()      restoreJointList(HIP_NAMES) end
function resetJoints()    restoreJointList(JOINT_NAMES) end

--// Input-derived spatial helpers ---------------------------------------
function getInputVector()
        local x, z = 0, 0
        local mk = InputState.MoveKeys
        if mk.W then z = z + 1 end
        if mk.S then z = z - 1 end
        if mk.D then x = x + 1 end
        if mk.A then x = x - 1 end
        local jx, jz = InputState.JoystickX or 0, InputState.JoystickZ or 0
        if x == 0 and math.abs(jx) > 0.2 then x = jx end
        if z == 0 and math.abs(jz) > 0.2 then z = jz end
        return x, z
end

function getCameraSteer()
        if not Camera then return Vector3.new(0, 0, 0) end
        local x, z = getInputVector()
        if x == 0 and z == 0 then return Vector3.new(0, 0, 0) end
        local flatLook  = unitOr(flatVec(Camera.CFrame.LookVector))
        local flatRight = unitOr(flatVec(Camera.CFrame.RightVector))
        return unitOr(flatRight * x + flatLook * z)
end

function altitudeAboveGround()
        if not RootPart then return math.huge end
        local hit = Workspace:Raycast(RootPart.Position, Vector3.new(0, -1, 0) * 200, RayParams)
        if hit then return (RootPart.Position - hit.Position).Magnitude end
        return math.huge
end

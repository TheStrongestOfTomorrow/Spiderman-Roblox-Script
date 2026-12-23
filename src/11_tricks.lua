--======================================================================
-- UPRIGHT RECOVERY + [7] PROCEDURAL AIR TRICKS  (Hold G + WASD)
--======================================================================
Recovery = { Active = false, Duration = 0.15, T0 = 0, FromRot = nil, After = nil }

function startUprightRecovery(duration, after)
        if not RootPart then return end
        Recovery.Active = true
        Recovery.Duration = duration or 0.15
        Recovery.T0 = os.clock()
        Recovery.FromRot = RootPart.CFrame.Rotation
        Recovery.After = after
end

Tricks = { Active = false }

function Tricks.Begin()
        if not (RootPart and Humanoid) then return end
        if Humanoid.FloorMaterial ~= Enum.Material.Air then return end
        if Swing.Active or PointLaunch.Pulling or Wall.Crawling then return end
        if GapZip.Active or (Wings and Wings.Active) or (Dive and Dive.Active) then return end
        if Tricks.Active then return end

        Tricks.Active = true
        StateManager.Set(StateManager.States.AirTricking, true)
        Humanoid.AutoRotate = false
        Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
end

function Tricks.Step(dt)
        if not Tricks.Active or not (RootPart and RootPart.Parent) then return end
        if altitudeAboveGround() < CONFIG.TrickMinAltitude then
                Tricks.End()
                return
        end

        local x, z = getInputVector()
        local flipStep = CONFIG.TrickFlipRate * dt * 60
        local rollStep = CONFIG.TrickRollRate * dt * 60

        if z > 0 then
                RootPart.CFrame = RootPart.CFrame * CFrame.Angles(math.rad(flipStep), 0, 0)
        elseif z < 0 then
                RootPart.CFrame = RootPart.CFrame * CFrame.Angles(math.rad(-flipStep), 0, 0)
        end
        if x ~= 0 then
                RootPart.CFrame = RootPart.CFrame * CFrame.Angles(0, 0, math.rad(rollStep * x))
        end

        for _, jointName in ipairs({ "RightShoulder", "LeftShoulder", "RightHip", "LeftHip" }) do
                local data = Rig.Joints[jointName]
                if data and data.Motor and data.Motor.Parent then
                        local tuckOffset
                        if Rig.IsR15 then
                                if jointName == "RightShoulder" then
                                        tuckOffset = CFrame.Angles(math.rad(140), 0, -math.rad(25))
                                elseif jointName == "LeftShoulder" then
                                        tuckOffset = CFrame.Angles(math.rad(140), 0, math.rad(25))
                                else
                                        tuckOffset = CFrame.Angles(math.rad(65), 0, 0)
                                end
                        else
                                if jointName == "RightShoulder" then
                                        tuckOffset = CFrame.Angles(0, 0, math.rad(140))
                                elseif jointName == "LeftShoulder" then
                                        tuckOffset = CFrame.Angles(0, 0, -math.rad(140))
                                elseif jointName == "RightHip" then
                                        tuckOffset = CFrame.Angles(0, 0, math.rad(65))
                                else
                                        tuckOffset = CFrame.Angles(0, 0, -math.rad(65))
                                end
                        end
                        data.Motor.C0 = data.Motor.C0:Lerp(data.C0 * tuckOffset, clamp(dt * 15, 0, 1))
                end
        end

        if RootPart.AssemblyLinearVelocity.Magnitude < 22 then
                RootPart.AssemblyLinearVelocity = (Camera and Camera.CFrame.LookVector or Vector3.new(0, 0, -1)) * 26
        end
end

-- FIX: lerp from the CURRENT joint C0 toward the rest pose (was a no-op)
function Tricks.RestoreJoints()
        local alpha = 0.22
        for _, data in pairs(Rig.Joints) do
                if data.Motor and data.Motor.Parent then
                        data.Motor.C0 = data.Motor.C0:Lerp(data.C0, alpha)
                end
        end
end

function Tricks.End()
        if not Tricks.Active then return end
        Tricks.Active = false
        startUprightRecovery(CONFIG.TrickRecoveryTime, function()
                if Humanoid and Humanoid.Parent then
                        Humanoid.AutoRotate = true
                        Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
                end
                if StateManager.Is("AirTricking") then StateManager.Set(StateManager.States.Idle, true) end
        end)
end

--======================================================================
-- [9] QUICK AIR ZIP  •  [10] WEB WINGS  •  [11] STEEP AIR DIVE
--======================================================================
AirZip = { CooldownUntil = 0 }

function AirZip.Try()
        local move = Moves[9]
        if not move or not move.Enabled then return false end
        if not (RootPart and Humanoid and Camera) then return false end
        if Humanoid.FloorMaterial ~= Enum.Material.Air then return false end
        if os.clock() < AirZip.CooldownUntil then return false end
        if not (StateManager.Is("Idle") or StateManager.Is("Gliding")) then return false end

        AirZip.CooldownUntil = os.clock() + CONFIG.AirZipCooldown
        if Wings and Wings.Active then Wings.End() end

        local look = Camera.CFrame.LookVector
        local right = flatVec(Camera.CFrame.RightVector)
        if right.Magnitude < 0.05 then right = Vector3.new(1, 0, 0) end
        right = right.Unit
        local origin = RootPart.Position
        local handL, handR = getWebHand(true), getWebHand(false)
        local m = Maid.new()

        for _, side in ipairs({ -1, 1 }) do
                local dir = unitOr(look * 0.9 + right * (side * 0.25) + Vector3.new(0, 0.12, 0), look)
                local hit = Workspace:Raycast(Camera.CFrame.Position, dir * 110, RayParams)
                local aim = hit and (hit.Position - origin) or (look * 80 + right * (side * 10) + Vector3.new(0, 6, 0))
                local a = anchorAttachment(hit and hit.Instance or nil, origin + aim)
                local h = handAttachment(side < 0 and handL or handR)
                local b = createWebBeam(a, h)
                m:Give(a); m:Give(h); m:Give(b)
                if hit then webImpactFX(hit.Position, hit.Normal) end
        end
        fxMaid:Give(m)
        task.delay(0.18, function()
                fxMaid:_release(m)
                m:Cleanup()
        end)

        RootPart.AssemblyLinearVelocity = look * CONFIG.AirZipSpeed + Vector3.new(0, CONFIG.AirZipPop, 0)
        cameraPulse(0.25)
        playSound("rbxasset://sounds/action_swish.mp3", 0.75, 1.35)
        return true
end

Wings = {
        Active = false, Speed = 0, Heading = nil,
        AttTorsoL = nil, AttTorsoR = nil,
        AttArmL = nil, AttArmR = nil,
        BeamL = nil, BeamR = nil,
}

function Wings.Begin()
        if not (RootPart and Humanoid and Camera) then return end
        if Humanoid.FloorMaterial ~= Enum.Material.Air then return end
        if Swing.Active or PointLaunch.Pulling or Wall.Crawling or GapZip.Active then return end
        if Wings.Active then return end

        if Dive and Dive.Active then Dive.End() end
        if Tricks and Tricks.Active then Tricks.End() end

        Wings.Active = true
        StateManager.Set(StateManager.States.Gliding, true)
        Humanoid.AutoRotate = false
        Humanoid:ChangeState(Enum.HumanoidStateType.Physics)

        local flat = flatVec(RootPart.AssemblyLinearVelocity)
        Wings.Speed = clamp(flat.Magnitude, CONFIG.GlidingMinSpeed, CONFIG.GlidingMaxSpeed)
        Wings.Heading = flat.Magnitude > 1 and flat.Unit or unitOr(flatVec(Camera.CFrame.LookVector))

        local torso = Character and (Character:FindFirstChild("UpperTorso") or Character:FindFirstChild("Torso"))
        local lArm, rArm = getWebHand(true), getWebHand(false)
        if torso and lArm and rArm then
                Wings.AttTorsoL = Instance.new("Attachment")
                Wings.AttTorsoL.Name = "SpideyWingTorsoL"
                Wings.AttTorsoL.Position = Vector3.new(-0.8, -0.2, 0)
                Wings.AttTorsoL.Parent = torso

                Wings.AttTorsoR = Instance.new("Attachment")
                Wings.AttTorsoR.Name = "SpideyWingTorsoR"
                Wings.AttTorsoR.Position = Vector3.new(0.8, -0.2, 0)
                Wings.AttTorsoR.Parent = torso

                Wings.AttArmL = Instance.new("Attachment")
                Wings.AttArmL.Name = "SpideyWingArmL"
                Wings.AttArmL.Position = Vector3.new(0, -0.4, 0)
                Wings.AttArmL.Parent = lArm

                Wings.AttArmR = Instance.new("Attachment")
                Wings.AttArmR.Name = "SpideyWingArmR"
                Wings.AttArmR.Position = Vector3.new(0, -0.4, 0)
                Wings.AttArmR.Parent = rArm

                local wingOpts = { Width0 = 1.6, Width1 = 0.5, Color = Color3.fromRGB(225, 230, 255), LightEmission = 0.25 }
                Wings.BeamL = createWebBeam(Wings.AttTorsoL, Wings.AttArmL, wingOpts)
                Wings.BeamR = createWebBeam(Wings.AttTorsoR, Wings.AttArmR, wingOpts)
                if Wings.BeamL then Wings.BeamL.Transparency = NumberSequence.new(0.3) end
                if Wings.BeamR then Wings.BeamR.Transparency = NumberSequence.new(0.3) end

                webMaid:Give(Wings.AttTorsoL); webMaid:Give(Wings.AttTorsoR)
                webMaid:Give(Wings.AttArmL);   webMaid:Give(Wings.AttArmR)
                webMaid:Give(Wings.BeamL);     webMaid:Give(Wings.BeamR)
        end

        cameraPulse(0.25)
        playSound("rbxasset://sounds/action_swish.mp3", 0.6, 1.4)
end

function Wings.Step(dt)
        if not Wings.Active or not (RootPart and RootPart.Parent) then return end
        if Humanoid.FloorMaterial ~= Enum.Material.Air then
                Wings.End()
                return
        end

        local x, z = getInputVector()
        if z > 0 then
                Wings.Speed = math.min(Wings.Speed + 35 * dt, CONFIG.GlidingMaxSpeed + 15)
        elseif z < 0 then
                Wings.Speed = math.max(Wings.Speed - 25 * dt, CONFIG.GlidingMinSpeed)
        elseif Wings.Speed < 65 then
                Wings.Speed = Wings.Speed + 15 * dt
        end

        -- FIX: use CONFIG.GlidingSteerRate for framerate-independent banking yaw
        local yaw = CFrame.Angles(0, math.rad(x * CONFIG.GlidingSteerRate * dt), 0)
        Wings.Heading = unitOr(yaw * (Wings.Heading or Vector3.new(0, 0, -1)), unitOr(flatVec(Camera.CFrame.LookVector)))
        local camFlat = unitOr(flatVec(Camera.CFrame.LookVector))
        Wings.Heading = unitOr(Wings.Heading:Lerp(camFlat, clamp(dt * 0.7, 0, 0.25)))

        local sink = (z > 0) and -24 or ((z < 0) and -6 or -CONFIG.GlidingSinkRate)
        RootPart.AssemblyLinearVelocity = Wings.Heading * Wings.Speed + Vector3.new(0, sink, 0)

        local bankAngle = math.rad(-x * 22)
        local pitchAngle = math.rad((z > 0) and 20 or ((z < 0) and -10 or 8))
        local targetCF = CFrame.lookAt(RootPart.Position, RootPart.Position + Wings.Heading) * CFrame.Angles(pitchAngle, 0, bankAngle)
        RootPart.CFrame = RootPart.CFrame:Lerp(targetCF, clamp(dt * 12, 0, 1))

        for _, jointName in ipairs({ "RightShoulder", "LeftShoulder" }) do
                local data = Rig.Joints[jointName]
                if data and data.Motor and data.Motor.Parent then
                        local isLeft = (jointName == "LeftShoulder")
                        local spreadCF = Rig.IsR15
                                and (isLeft and CFrame.Angles(math.rad(10), 0, -math.rad(80)) or CFrame.Angles(math.rad(10), 0, math.rad(80)))
                                or  (isLeft and CFrame.Angles(0, 0, math.rad(80)) or CFrame.Angles(0, 0, -math.rad(80)))
                        data.Motor.C0 = data.Motor.C0:Lerp(data.C0 * spreadCF, clamp(dt * 15, 0, 1))
                end
        end
end

function Wings.End()
        if not Wings.Active then return end
        Wings.Active = false
        Wings.Heading = nil
        releaseWebs()
        resetShoulders()
        if Humanoid and Humanoid.Parent then
                Humanoid.AutoRotate = true
                if Humanoid.FloorMaterial == Enum.Material.Air then
                        Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
                end
        end
        if StateManager.Is("Gliding") then StateManager.Set(StateManager.States.Idle, true) end
end

Dive = { Active = false, Speed = 0 }

function Dive.Begin()
        if not (RootPart and Humanoid) then return end
        if Humanoid.FloorMaterial ~= Enum.Material.Air then return end
        if Swing.Active or PointLaunch.Pulling or Wall.Crawling or GapZip.Active then return end
        if Dive.Active then return end

        if Wings and Wings.Active then Wings.End() end
        if Tricks and Tricks.Active then Tricks.End() end

        Dive.Active = true
        StateManager.Set(StateManager.States.AirDiving, true)
        Humanoid.AutoRotate = false
        Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
        Dive.Speed = math.max(RootPart.AssemblyLinearVelocity.Magnitude, 50)
        cameraPulse(0.3)
        playSound("rbxasset://sounds/action_swish.mp3", 0.7, 0.9)
end

function Dive.Step(dt)
        if not Dive.Active or not (RootPart and RootPart.Parent) then return end
        local vel = RootPart.AssemblyLinearVelocity

        if Humanoid.FloorMaterial ~= Enum.Material.Air then
                local impact = vel.Y < -CONFIG.DiveImpactSpeed
                Dive.End()
                if impact then
                        shockwaveFX(RootPart.Position)
                        cameraPulse(0.5)
                        playSound("rbxasset://sounds/action_footsteps_plastic.mp3", 0.85, 0.6)
                        if Moves[8].Enabled and (InputState.Shift or CONFIG.AutoSlide) then
                                Slide.TryBegin()
                        end
                end
                return
        end

        local look = Camera and Camera.CFrame.LookVector or Vector3.new(0, 0, -1)
        local flatLook = unitOr(flatVec(look))
        local forwardVel = flatLook * math.max(flatVec(vel).Magnitude, 35)
        -- FIX: clamp terminal velocity with max(), not min() (min snapped instantly to -175)
        local downVel = math.max(vel.Y - (Workspace.Gravity * CONFIG.DiveGravityMult) * dt, -CONFIG.DiveTerminalSpeed)
        RootPart.AssemblyLinearVelocity = Vector3.new(forwardVel.X, downVel, forwardVel.Z)

        local currentVel = RootPart.AssemblyLinearVelocity
        if currentVel.Magnitude > 0.05 then
                local targetCF = CFrame.lookAt(RootPart.Position, RootPart.Position + currentVel.Unit)
                RootPart.CFrame = RootPart.CFrame:Lerp(targetCF, clamp(dt * 16, 0, 1))
        end

        for _, jointName in ipairs({ "RightShoulder", "LeftShoulder" }) do
                local data = Rig.Joints[jointName]
                if data and data.Motor and data.Motor.Parent then
                        local isLeft = (jointName == "LeftShoulder")
                        local tuckCF = isLeft and CFrame.Angles(-math.rad(25), 0, -math.rad(15)) or CFrame.Angles(-math.rad(25), 0, math.rad(15))
                        data.Motor.C0 = data.Motor.C0:Lerp(data.C0 * tuckCF, clamp(dt * 15, 0, 1))
                end
        end
end

function Dive.End()
        if not Dive.Active then return end
        Dive.Active = false
        resetShoulders()
        if Humanoid and Humanoid.Parent then
                Humanoid.AutoRotate = true
                if Humanoid.FloorMaterial == Enum.Material.Air then
                        Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
                end
        end
        if StateManager.Is("AirDiving") then StateManager.Set(StateManager.States.Idle, true) end
end

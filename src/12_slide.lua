--======================================================================
-- [8] GROUND SLIDE  (Fast landing or Sprint + Slide key)
--======================================================================
Slide = { Active = false, Dir = nil, RestoreProps = nil }

function Slide.TryBegin()
        if Slide.Active then return end
        if not (RootPart and Humanoid) then return end
        if Wall.Crawling or Swing.Active or PointLaunch.Pulling or GapZip.Active then return end
        if StateManager.Is("SlingshotCharging") then return end
        if not StateManager.Is("Idle") then return end
        if Humanoid.FloorMaterial == Enum.Material.Air then return end

        local vel = RootPart.AssemblyLinearVelocity
        local flat = flatVec(vel)
        local minSpeed = InputState.Shift and CONFIG.SlideSprintMin or CONFIG.SlideMinSpeed
        if flat.Magnitude < minSpeed then return end

        Slide.Active = true
        Slide.Dir = unitOr(flat)
        Slide.RestoreProps = RootPart.CustomPhysicalProperties
        Rig.SavedRoot = RootPart
        Rig.SavedPhysProps = Slide.RestoreProps

        StateManager.Set(StateManager.States.GroundSliding, true)
        Humanoid.AutoRotate = false
        Humanoid:ChangeState(Enum.HumanoidStateType.Physics)

        RootPart.CFrame = RootPart.CFrame * CFrame.new(0, CONFIG.SlideDropOffset, 0)
        -- Zero-friction slide: velocity is driven explicitly in Step
        RootPart.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0.2, 100, 1)

        if InputState.Shift and flat.Magnitude < 42 then
                RootPart.AssemblyLinearVelocity = Slide.Dir * 42 + Vector3.new(0, vel.Y, 0)
        end
        cameraPulse(0.2)
        playSound("rbxasset://sounds/action_footsteps_plastic.mp3", 0.5, 0.8)
end

function Slide.Step(dt)
        if not Slide.Active or not (RootPart and RootPart.Parent) then return end

        local x, z = getInputVector()
        if (x ~= 0 or z ~= 0) and Camera then
                local flatLook = unitOr(flatVec(Camera.CFrame.LookVector))
                local steerDir = flatVec(Camera.CFrame.RightVector) * x + flatLook * z
                if steerDir.Magnitude > 0.05 then Slide.Dir = steerDir.Unit end
        end

        local rHip, lHip = Rig.Joints["RightHip"], Rig.Joints["LeftHip"]
        if rHip and rHip.Motor and rHip.Motor.Parent then
                rHip.Motor.C0 = rHip.Motor.C0:Lerp(rHip.C0 * CFrame.Angles(math.rad(75), 0, math.rad(10)), 0.25)
        end
        if lHip and lHip.Motor and lHip.Motor.Parent then
                lHip.Motor.C0 = lHip.Motor.C0:Lerp(lHip.C0 * CFrame.Angles(-math.rad(40), 0, -math.rad(15)), 0.25)
        end

        local vel = RootPart.AssemblyLinearVelocity
        local newSpeed = math.max(flatVec(vel).Magnitude - CONFIG.SlideDecel * dt, 0)
        RootPart.AssemblyLinearVelocity = Slide.Dir * newSpeed + Vector3.new(0, vel.Y, 0)

        if newSpeed <= CONFIG.SlideEndSpeed or Humanoid.FloorMaterial == Enum.Material.Air then
                Slide.End()
        end
end

function Slide.End()
        if not Slide.Active then return end
        Slide.Active = false
        if RootPart and RootPart.Parent then
                RootPart.CustomPhysicalProperties = Slide.RestoreProps
                RootPart.CFrame = RootPart.CFrame + Vector3.new(0, 1.5, 0)
        end
        Rig.SavedRoot = nil
        Rig.SavedPhysProps = nil
        resetHips()
        if Humanoid and Humanoid.Parent then
                Humanoid.AutoRotate = true
                Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        Slide.RestoreProps = nil
        if StateManager.Is("GroundSliding") then StateManager.Set(StateManager.States.Idle, true) end
end

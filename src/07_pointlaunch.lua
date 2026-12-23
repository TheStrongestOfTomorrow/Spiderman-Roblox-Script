--======================================================================
-- [2] POINT LAUNCH  (Tap F) + stable Perch & Boost Window
--======================================================================
PointLaunch = {
        Pulling = false, Arrived = false, Target = nil, TargetNormal = nil,
        ArrivalTimestamp = 0, StartTime = 0,
}

function PointLaunch.Begin()
        if not (RootPart and Humanoid and Camera) then return end
        if StateManager.Is("SlingshotCharging") or GapZip.Active then return end

        local hit = Workspace:Raycast(Camera.CFrame.Position, Camera.CFrame.LookVector * 1000, RayParams)
        if not hit then return end
        local dist = (hit.Position - RootPart.Position).Magnitude
        if dist < 8 or dist > CONFIG.LaunchMaxRange then return end

        if Wall.Crawling then Wall.Detach() end
        if Swing.Active then Swing.End(false) end
        if Wings and Wings.Active then Wings.End() end
        if Dive and Dive.Active then Dive.End() end
        releaseWebs()

        PointLaunch.Pulling = true
        PointLaunch.Arrived = false
        PointLaunch.Target = hit.Position
        PointLaunch.TargetNormal = hit.Normal
        PointLaunch.StartTime = os.clock()

        local handL = handAttachment(getWebHand(true))
        local handR = handAttachment(getWebHand(false))
        local a0 = anchorAttachment(hit.Instance, hit.Position)
        webMaid:Give(handL)
        webMaid:Give(handR)
        webMaid:Give(a0)
        webMaid:Give(createWebBeam(a0, handL))
        webMaid:Give(createWebBeam(a0, handR))

        webImpactFX(hit.Position, hit.Normal)
        playSound("rbxasset://sounds/action_swish.mp3", 0.7, 1.25)
        Humanoid.AutoRotate = false
        Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
        StateManager.Set(StateManager.States.PointLaunching, true)
end

function PointLaunch.Step(dt)
        if not (RootPart and RootPart.Parent) then return end

        if PointLaunch.Arrived then
                local x, z = getInputVector()
                if x ~= 0 or z ~= 0 then
                        PointLaunch.Cancel()
                        return
                end
                local perch = PointLaunch.Target + Vector3.new(0, 1.2, 0)
                local look = Camera and Camera.CFrame.LookVector or Vector3.new(0, 0, -1)
                local perchedCF = CFrame.lookAt(perch, perch + unitOr(flatVec(look)))
                RootPart.CFrame = RootPart.CFrame:Lerp(perchedCF, clamp(dt * 20, 0, 1))
                RootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                return
        end

        if not PointLaunch.Pulling then return end
        if os.clock() - PointLaunch.StartTime > CONFIG.LaunchTimeout then
                PointLaunch.Cancel()
                return
        end

        local toTarget = PointLaunch.Target - RootPart.Position
        if toTarget.Magnitude < CONFIG.LaunchArriveRadius then
                PointLaunch.Pulling = false
                PointLaunch.Arrived = true
                PointLaunch.ArrivalTimestamp = os.clock()
                releaseWebs()
                RootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                return
        end

        RootPart.AssemblyLinearVelocity = toTarget.Unit * CONFIG.LaunchSpeed
        local flat = flatVec(toTarget)
        if flat.Magnitude > 1 then
                local targetCF = CFrame.lookAt(RootPart.Position, RootPart.Position + flat.Unit)
                RootPart.CFrame = RootPart.CFrame:Lerp(targetCF, clamp(dt * 15, 0, 1))
        end
end

function PointLaunch.CheckWindow()
        if PointLaunch.Arrived
                and (os.clock() - PointLaunch.ArrivalTimestamp) > CONFIG.LaunchWindow then
                PointLaunch.Arrived = false
                if StateManager.Is("PointLaunching") then
                        StateManager.Set(StateManager.States.Idle, true)
                end
        end
end

function PointLaunch.TryBoost()
        if not (RootPart and RootPart.Parent and Camera) then return false end
        if PointLaunch.Pulling then
                PointLaunch.Pulling = false
                releaseWebs()
                RootPart.AssemblyLinearVelocity = Camera.CFrame.LookVector * (CONFIG.LaunchSpeed * 0.95) + Vector3.new(0, 25, 0)
                StateManager.Set(StateManager.States.Idle, true)
                cameraPulse(0.35)
                playSound("rbxasset://sounds/action_jump.mp3", 0.75, 1.2)
                return true
        end
        if PointLaunch.Arrived then
                local elapsed = os.clock() - PointLaunch.ArrivalTimestamp
                if elapsed <= CONFIG.LaunchWindow then
                        RootPart.AssemblyLinearVelocity = Camera.CFrame.LookVector * CONFIG.BoostLookSpeed + Vector3.new(0, CONFIG.BoostUpSpeed, 0)
                        PointLaunch.Arrived = false
                        StateManager.Set(StateManager.States.Idle, true)
                        cameraPulse(0.35)
                        playSound("rbxasset://sounds/action_jump.mp3", 0.8, 1.25)
                        return true
                end
                PointLaunch.Arrived = false
                if StateManager.Is("PointLaunching") then
                        StateManager.Set(StateManager.States.Idle, true)
                end
                if Humanoid then Humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
                return true
        end
        return false
end

function PointLaunch.Cancel()
        PointLaunch.Pulling = false
        PointLaunch.Arrived = false
        PointLaunch.Target = nil
        PointLaunch.TargetNormal = nil
        releaseWebs()
        if Humanoid and Humanoid.Parent then Humanoid.AutoRotate = true end
        if StateManager.Is("PointLaunching") then StateManager.Set(StateManager.States.Idle, true) end
end

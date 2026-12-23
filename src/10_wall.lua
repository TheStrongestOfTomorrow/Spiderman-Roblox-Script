--======================================================================
-- [6] WALL CLIMB / WALL SPRINT / LEDGE VAULT / CORNER TRANSFER
--======================================================================
Wall = {
        Crawling = false, Sprinting = false,
        WallNormal = nil, WallPart = nil, LastTravel = nil,
        CooldownUntil = 0,
}

local function castWall()
        if not (RootPart and Camera) then return nil end
        local flatLook = flatVec(Camera.CFrame.LookVector)
        if flatLook.Magnitude < 0.05 then return nil end
        local hit = Workspace:Raycast(RootPart.Position, flatLook.Unit * CONFIG.WallDetectDist, RayParams)
        if not hit or math.abs(hit.Normal.Y) > 0.3 then return nil end
        return hit
end

local function wallPostureCFrame(pos, normal, sprint, travelDir)
        if sprint then
                local dir = travelDir
                if not dir or dir.Magnitude < 0.05 then
                        dir = normal:Cross(Vector3.new(0, 1, 0))
                        if dir.Magnitude < 0.05 then dir = normal:Cross(Vector3.new(1, 0, 0)) end
                end
                return CFrame.lookAt(pos, pos + dir.Unit, normal)
        end
        local upDir = travelDir
        if not upDir or upDir.Magnitude < 0.05 then
                upDir = Vector3.new(0, 1, 0)
        else
                upDir = upDir.Unit
        end
        upDir = upDir - normal * upDir:Dot(normal)
        upDir = upDir.Magnitude > 0.05 and upDir.Unit or Vector3.new(0, 1, 0)
        return CFrame.lookAt(pos, pos - normal, upDir)
end

function Wall.Attach(hit)
        if not (RootPart and Humanoid) or Wall.Crawling then return end
        if StateManager.Is("SlingshotCharging") then return end

        releaseWebs()
        if Swing.Active then Swing.End(false) end
        if PointLaunch.Pulling then PointLaunch.Cancel() end
        if Wings and Wings.Active then Wings.End() end
        if Dive and Dive.Active then Dive.End() end
        if Slide.Active then Slide.End() end

        Wall.Crawling = true
        Wall.Sprinting = false
        Wall.WallNormal = hit.Normal
        Wall.WallPart = hit.Instance
        Wall.LastTravel = nil

        StateManager.Set(StateManager.States.WallCrawling, true)
        Humanoid.AutoRotate = false
        Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
        RootPart.CFrame = wallPostureCFrame(RootPart.Position, hit.Normal, false, nil)
        RootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        playSound("rbxasset://sounds/action_footsteps_plastic.mp3", 0.55, 1.1)
end

function Wall.Begin()
        if not (RootPart and Humanoid) or Wall.Crawling then return end
        if StateManager.Is("SlingshotCharging") then return end
        local hit = castWall()
        if hit then Wall.Attach(hit) end
end

function Wall.Step(dt)
        if not Wall.Crawling or not (RootPart and Humanoid) then return end
        local n = Wall.WallNormal
        if not n then Wall.Detach(); return end

        local probe = Workspace:Raycast(RootPart.Position, n * -1 * (CONFIG.WallStickOffset + 3), RayParams)
        if not probe or probe.Normal:Dot(n) < 0.6 then
                -- 1) ROOFTOP LEDGE VAULT
                local roofCheck = Workspace:Raycast(RootPart.Position + Vector3.new(0, 2.5, 0) - n * 3.5, Vector3.new(0, -6, 0), RayParams)
                if roofCheck and roofCheck.Normal.Y > 0.65 then
                        Wall.Detach()
                        RootPart.CFrame = CFrame.new(roofCheck.Position + Vector3.new(0, 3, 0), roofCheck.Position + Vector3.new(0, 3, 0) - n)
                        RootPart.AssemblyLinearVelocity = -n * CONFIG.LedgeVaultForward + Vector3.new(0, CONFIG.LedgeVaultUp, 0)
                        playSound("rbxasset://sounds/action_jump.mp3", 0.6, 1.2)
                        return
                end

                -- 2) OUTSIDE 90° CORNER TRANSFER
                if Wall.LastTravel and Wall.LastTravel.Magnitude > 0.05 then
                        local cornerOrigin = RootPart.Position + Wall.LastTravel * 2.5 - n * 1.5
                        local cornerHit = Workspace:Raycast(cornerOrigin, Wall.LastTravel * -1 * 5, RayParams)
                        if cornerHit and math.abs(cornerHit.Normal.Y) < 0.3 and cornerHit.Normal:Dot(n) < 0.25 then
                                Wall.WallNormal = cornerHit.Normal
                                Wall.WallPart = cornerHit.Instance
                                Wall.LastTravel = nil
                                RootPart.CFrame = wallPostureCFrame(cornerHit.Position + cornerHit.Normal * CONFIG.WallStickOffset, cornerHit.Normal, Wall.Sprinting, nil)
                                return
                        end
                end

                Wall.Detach()
                return
        end
        n = probe.Normal
        Wall.WallNormal = n

        -- 3) INSIDE CORNER TRANSFER
        if Wall.LastTravel and Wall.LastTravel.Magnitude > 0.05 then
                local insideHit = Workspace:Raycast(RootPart.Position, Wall.LastTravel * 3.5, RayParams)
                if insideHit and math.abs(insideHit.Normal.Y) < 0.3 and insideHit.Normal:Dot(n) < 0.25 then
                        Wall.WallNormal = insideHit.Normal
                        Wall.WallPart = insideHit.Instance
                        Wall.LastTravel = nil
                        RootPart.CFrame = wallPostureCFrame(insideHit.Position + insideHit.Normal * CONFIG.WallStickOffset, insideHit.Normal, Wall.Sprinting, nil)
                        return
                end
        end

        local wantSprint = Moves[5].Enabled and InputState.Shift
        if wantSprint ~= Wall.Sprinting then
                Wall.Sprinting = wantSprint
                StateManager.Set(wantSprint and StateManager.States.WallSprinting or StateManager.States.WallCrawling, true)
        end

        local speed = Wall.Sprinting and CONFIG.SprintSpeed or CONFIG.CrawlSpeed
        local x, z = getInputVector()
        local pos = RootPart.Position
        if Camera then
                local rightOnWall = Camera.CFrame.RightVector - n * Camera.CFrame.RightVector:Dot(n)
                local lookOnWall  = Camera.CFrame.LookVector  - n * Camera.CFrame.LookVector:Dot(n)
                local moveDir = rightOnWall * x + lookOnWall * z
                if moveDir.Magnitude > 0.05 then
                        moveDir = moveDir.Unit
                        Wall.LastTravel = moveDir
                        pos = pos + moveDir * speed * dt

                        if not Wall.Sprinting then
                                local cycle = math.sin(os.clock() * 12)
                                local rArm, lArm = Rig.Joints["RightShoulder"], Rig.Joints["LeftShoulder"]
                                if rArm and rArm.Motor and rArm.Motor.Parent then
                                        rArm.Motor.C0 = rArm.Motor.C0:Lerp(rArm.C0 * CFrame.Angles(math.rad(cycle * 22), 0, 0), 0.3)
                                end
                                if lArm and lArm.Motor and lArm.Motor.Parent then
                                        lArm.Motor.C0 = lArm.Motor.C0:Lerp(lArm.C0 * CFrame.Angles(-math.rad(cycle * 22), 0, 0), 0.3)
                                end
                        end
                end
        end

        local contact = Workspace:Raycast(pos + n * 2, n * -1 * 8, RayParams)
        if contact then pos = contact.Position + n * CONFIG.WallStickOffset end

        RootPart.CFrame = RootPart.CFrame:Lerp(
                wallPostureCFrame(pos, n, Wall.Sprinting, Wall.LastTravel), clamp(dt * 18, 0, 1)
        )
        RootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
end

function Wall.Detach()
        if not Wall.Crawling then return end
        Wall.Crawling = false
        Wall.Sprinting = false
        Wall.WallNormal = nil
        Wall.WallPart = nil
        Wall.LastTravel = nil
        Wall.CooldownUntil = os.clock() + CONFIG.ReattachCooldown

        resetShoulders()
        if Humanoid and Humanoid.Parent then
                Humanoid.AutoRotate = true
                Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
        end
        if StateManager.Is("WallCrawling") or StateManager.Is("WallSprinting") then
                StateManager.Set(StateManager.States.Idle, true)
        end
end

function Wall.JumpOff()
        if not Wall.Crawling or not RootPart then return end
        local n = Wall.WallNormal or (Camera and Camera.CFrame.LookVector) or Vector3.new(0, 0, -1)
        Wall.Detach()
        RootPart.AssemblyLinearVelocity =
                n * CONFIG.WallJumpOut
                + Vector3.new(0, CONFIG.WallJumpUp, 0)
                + ((Camera and Camera.CFrame.LookVector) or Vector3.new(0, 0, -1)) * CONFIG.WallJumpLook
        cameraPulse(0.25)
        playSound("rbxasset://sounds/action_jump.mp3", 0.7, 1.2)
end

--======================================================================
-- [1] WEB SWING  (Hold E) — RopeConstraint pendulum + auto-chaining
--======================================================================
Swing = {
        Active = false, AnchorPart = nil, AnchorPos = nil, RopeLength = 0,
        Attach0 = nil, RootAttach = nil, Rope = nil,
        HandAttach = nil, Beam = nil, PrevDir = nil, StartClock = 0,
        IsLeft = false, ChainAt = 0,
}

local function tiltUp(dir, deg)
        local a = math.rad(deg)
        local d = dir * math.cos(a) + Vector3.new(0, math.sin(a), 0)
        return d.Magnitude > 0.05 and d.Unit or dir
end

local function isSharpEnough(hitPos, hitNormal)
        local up = Vector3.new(0, 1, 0)
        local t1 = hitNormal:Cross(up)
        if t1.Magnitude < 0.05 then t1 = hitNormal:Cross(Vector3.new(1, 0, 0)) end
        if t1.Magnitude < 0.05 then return true end
        t1 = t1.Unit
        local t2 = hitNormal:Cross(t1).Unit
        local radials = { t1, t2, t1 * -1, t2 * -1 }
        local normals = { hitNormal }
        local origin = hitPos + hitNormal * 0.8
        for _, radial in ipairs(radials) do
                local target = hitPos + radial * 2.0
                local dir = target - origin
                if dir.Magnitude > 0.05 then
                        local sample = Workspace:Raycast(origin, dir.Unit * (dir.Magnitude + 1.0), RayParams)
                        if sample then table.insert(normals, sample.Normal) end
                end
        end
        if #normals < 2 then return true end
        local sawSharp = false
        local allFlat = true
        for i = 1, #normals do
                local d = normals[i]:Dot(normals[(i % #normals) + 1])
                if d <= 0.88 then sawSharp = true end
                if d < 0.95 then allFlat = false end
        end
        return sawSharp or allFlat or #normals < 3
end

local function findSwingAnchor(rootPos)
        if not Camera then return nil end
        local look  = Camera.CFrame.LookVector
        local right = Camera.CFrame.RightVector
        local rays = {
                tiltUp(look, 20),
                tiltUp(look, 38),
                tiltUp(unitOr(look - right * 0.50), 24),
                tiltUp(unitOr(look + right * 0.50), 24),
                tiltUp(unitOr(look - right * 0.85), 32),
                tiltUp(unitOr(look + right * 0.85), 32),
                tiltUp(look, 55),
                look,
        }

        local bestIdealHit, bestIdealScore = nil, -math.huge
        local bestFallbackHit, bestFallbackScore = nil, -math.huge
        local origin = Camera.CFrame.Position
        local rootEye = rootPos + Vector3.new(0, 2, 0)

        for _, dir in ipairs(rays) do
                local hit = Workspace:Raycast(origin, dir * CONFIG.SwingMaxDistance, RayParams)
                if hit and hit.Position.Y > rootPos.Y + CONFIG.SwingMinHeightDiff then
                        local toAnchor = hit.Position - rootEye
                        local dist = toAnchor.Magnitude
                        local occluded = false
                        if dist > 2 then
                                local los = Workspace:Raycast(rootEye, toAnchor.Unit * (dist - 1.2), RayParams)
                                if los and los.Instance ~= hit.Instance and los.Instance.Parent ~= hit.Instance.Parent then
                                        occluded = true
                                end
                        end
                        if not occluded then
                                local heightBonus = (hit.Position.Y - rootPos.Y) * 1.5
                                local forwardBonus = look:Dot(unitOr(hit.Position - rootPos)) * 25
                                local score = heightBonus + forwardBonus - dist * 0.1
                                if isSharpEnough(hit.Position, hit.Normal) then
                                        if score > bestIdealScore then
                                                bestIdealScore, bestIdealHit = score, hit
                                        end
                                elseif score > bestFallbackScore then
                                        bestFallbackScore, bestFallbackHit = score, hit
                                end
                        end
                end
        end
        return bestIdealHit or bestFallbackHit
end

function Swing.Begin()
        if not (RootPart and Humanoid and Camera) then return false end
        if Swing.Active then return false end
        if StateManager.Is("SlingshotCharging") or StateManager.Is("GapZipping")
                or StateManager.Is("PointLaunching") or StateManager.Is("GroundSliding") then
                return false
        end

        local rootPos = RootPart.Position
        local hit = findSwingAnchor(rootPos)
        if not hit then return false end

        releaseWebs()
        if PointLaunch.Pulling then PointLaunch.Cancel() end
        if Wall.Crawling then Wall.Detach() end

        -- Kinetic conversion from Dive or Glide
        local diveBonus = 0
        if Dive and Dive.Active then
                diveBonus = math.abs(RootPart.AssemblyLinearVelocity.Y) * CONFIG.DiveSwingBonus
                Dive.End()
        end
        if Wings and Wings.Active then Wings.End() end

        Swing.Active = true
        Swing.StartClock = os.clock()
        Swing.PrevDir = nil
        Swing.AnchorPart = hit.Instance
        Swing.AnchorPos = hit.Position
        Swing.ChainAt = 0

        local toAnchor = hit.Position - rootPos
        Swing.IsLeft = Camera.CFrame.RightVector:Dot(toAnchor) < -0.1

        local dist = math.max(toAnchor.Magnitude, 6)
        Swing.RopeLength = dist * 0.96

        Swing.Attach0 = anchorAttachment(hit.Instance, hit.Position)
        Swing.RootAttach = Instance.new("Attachment")
        Swing.RootAttach.Name = "SpideySwingRoot"
        Swing.RootAttach.Parent = RootPart

        Swing.Rope = Instance.new("RopeConstraint")
        Swing.Rope.Attachment0 = Swing.Attach0
        Swing.Rope.Attachment1 = Swing.RootAttach
        Swing.Rope.Length = Swing.RopeLength
        Swing.Rope.Restitution = 0
        Swing.Rope.Visible = false
        Swing.Rope.Parent = RootPart

        Swing.HandAttach = handAttachment(getWebHand(Swing.IsLeft))
        Swing.Beam = createWebBeam(Swing.Attach0, Swing.HandAttach)
        webMaid:Give(Swing.RootAttach)
        webMaid:Give(Swing.Rope)
        webMaid:Give(Swing.HandAttach)
        webMaid:Give(Swing.Beam)

        webImpactFX(hit.Position, hit.Normal)
        playSound("rbxasset://sounds/action_swish.mp3", 0.65, 1.25)

        local look = Camera.CFrame.LookVector
        local flatLook = unitOr(flatVec(look))
        local grounded = Humanoid.FloorMaterial ~= Enum.Material.Air
        local impulse = look * (CONFIG.SwingLaunchSpeed + diveBonus)
        if grounded then impulse = impulse + Vector3.new(0, CONFIG.SwingLiftOff, 0) end
        RootPart.AssemblyLinearVelocity = RootPart.AssemblyLinearVelocity:Lerp(impulse, 0.7)

        Humanoid.AutoRotate = false
        Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
        StateManager.Set(StateManager.States.Swinging, true)
        return true
end

function Swing.Step(dt)
        if not Swing.Active or not (RootPart and RootPart.Parent and Humanoid and Humanoid.Parent) then
                Swing.End(false)
                return
        end
        if not Camera then
                Camera = Workspace.CurrentCamera
                if not Camera then return end
        end
        if not Swing.Rope or not Swing.Rope.Parent then
                Swing.End(true)
                return
        end

        local hState = Humanoid:GetState()
        if hState ~= Enum.HumanoidStateType.Freefall and hState ~= Enum.HumanoidStateType.Physics then
                Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
        end

        local vel = RootPart.AssemblyLinearVelocity
        local horiz = flatVec(vel)
        if horiz.Magnitude < CONFIG.SwingMaxSpeed then
                vel = vel + unitOr(flatVec(Camera.CFrame.LookVector)) * CONFIG.SwingThrust * dt
        end

        local steer = getCameraSteer()
        if steer.Magnitude > 0.01 then
                vel = vel + steer * CONFIG.SwingSteerAccel * dt
        else
                local drag = CONFIG.SwingDragXZ ^ (dt * 60)
                vel = Vector3.new(vel.X * drag, vel.Y, vel.Z * drag)
        end

        if CornerTether then CornerTether.CheckAndWhip(dt) end

        if InputState.MoveKeys.W and Swing.Rope.Length > 14 then
                Swing.Rope.Length = math.max(Swing.Rope.Length - CONFIG.SwingWReel * dt, 14)
                Swing.RopeLength = Swing.Rope.Length
        elseif InputState.MoveKeys.S and Swing.Rope.Length < CONFIG.SwingMaxDistance then
                Swing.Rope.Length = math.min(Swing.Rope.Length + CONFIG.SwingSExtend * dt, CONFIG.SwingMaxDistance)
                Swing.RopeLength = Swing.Rope.Length
        end
        RootPart.AssemblyLinearVelocity = vel

        -- Procedural body roll
        local flat = flatVec(vel)
        if flat.Magnitude > 4 then
                local curDir = flat.Unit
                if Swing.PrevDir then
                        local crossY = Swing.PrevDir.X * curDir.Z - Swing.PrevDir.Z * curDir.X
                        local dot = clamp(Swing.PrevDir:Dot(curDir), -1, 1)
                        local turnDeg = math.deg(atan2(crossY, dot))
                        local rollDeg = clamp(turnDeg * 6 * CONFIG.SwingRollFactor, -CONFIG.SwingRollMaxDeg, CONFIG.SwingRollMaxDeg)
                        local targetCF = CFrame.lookAt(RootPart.Position, RootPart.Position + curDir) * CFrame.Angles(0, 0, math.rad(rollDeg))
                        RootPart.CFrame = RootPart.CFrame:Lerp(targetCF, clamp(dt * 15, 0, 1))
                end
                Swing.PrevDir = curDir
        else
                Swing.PrevDir = nil
        end

        -- Procedural arm aiming toward anchor
        local armKey = Swing.IsLeft and "LeftShoulder" or "RightShoulder"
        local otherKey = Swing.IsLeft and "RightShoulder" or "LeftShoulder"
        local reachArm, trailArm = Rig.Joints[armKey], Rig.Joints[otherKey]
        if reachArm and reachArm.Motor and reachArm.Motor.Parent then
                local reachCF = Rig.IsR15
                        and (Swing.IsLeft and CFrame.Angles(math.rad(135), 0, math.rad(25)) or CFrame.Angles(math.rad(135), 0, -math.rad(25)))
                        or  (Swing.IsLeft and CFrame.Angles(0, 0, -math.rad(135)) or CFrame.Angles(0, 0, math.rad(135)))
                reachArm.Motor.C0 = reachArm.Motor.C0:Lerp(reachArm.C0 * reachCF, clamp(dt * 14, 0, 1))
        end
        if trailArm and trailArm.Motor and trailArm.Motor.Parent then
                local trailCF = Rig.IsR15
                        and (Swing.IsLeft and CFrame.Angles(-math.rad(25), 0, -math.rad(15)) or CFrame.Angles(-math.rad(25), 0, math.rad(15)))
                        or  (Swing.IsLeft and CFrame.Angles(0, 0, math.rad(25)) or CFrame.Angles(0, 0, -math.rad(25)))
                trailArm.Motor.C0 = trailArm.Motor.C0:Lerp(trailArm.C0 * trailCF, clamp(dt * 14, 0, 1))
        end

        -- Grounded bail-out -> chain into next swing if E still held
        if os.clock() - Swing.StartClock > 0.5
                and Humanoid.FloorMaterial ~= Enum.Material.Air
                and vel.Magnitude < 10 then
                Swing.End(true)
                Swing.ChainAt = os.clock() + CONFIG.SwingChainDelay
        end
end

function Swing.End(keepMomentum)
        if not Swing.Active then return end
        Swing.Active = false
        Swing.AnchorPart = nil
        Swing.AnchorPos = nil
        Swing.Attach0 = nil
        Swing.RootAttach = nil
        Swing.Rope = nil
        Swing.HandAttach = nil
        Swing.Beam = nil
        Swing.PrevDir = nil
        releaseWebs()

        if keepMomentum ~= false and RootPart and RootPart.Parent
                and Humanoid and Humanoid.Parent
                and Humanoid.FloorMaterial == Enum.Material.Air then
                local v = RootPart.AssemblyLinearVelocity
                local flat = flatVec(v) * CONFIG.SwingReleaseBoost
                RootPart.AssemblyLinearVelocity = Vector3.new(flat.X, math.max(v.Y, CONFIG.SwingReleasePop), flat.Z)
                playSound("rbxasset://sounds/action_jump.mp3", 0.65, 1.1)
        end

        resetShoulders()
        if Humanoid and Humanoid.Parent then Humanoid.AutoRotate = true end
        if StateManager.Is("Swinging") then StateManager.Set(StateManager.States.Idle, true) end
end

function Swing.TryChain()
        if not CONFIG.AutoChainSwing or not InputState.SwingHeld or Swing.Active then return end
        if os.clock() < Swing.ChainAt then return end
        if not StateManager.Is("Idle") then return end
        if Swing.Begin() then
                playSound("rbxasset://sounds/action_swish.mp3", 0.45, 1.3)
        else
                Swing.ChainAt = os.clock() + 0.25
        end
end

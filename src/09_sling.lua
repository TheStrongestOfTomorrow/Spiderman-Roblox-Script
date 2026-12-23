--======================================================================
-- [4] DUAL-WEB GROUND SLINGSHOT  (Tap/hold R, walk back with S, release)
--======================================================================
Sling = {
        Phase = 0, T = 0, InitialDist = 0,
        AnchorA = nil, AnchorB = nil,
        AttachA = nil, AttachB = nil,
        BeamA = nil, BeamB = nil,
        HandA = nil, HandB = nil,
        PhaseStartTime = 0,
}

local COL_WHITE  = Color3.fromRGB(240, 240, 255)
local COL_YELLOW = Color3.fromRGB(255, 235, 130)
local COL_RED    = Color3.fromRGB(220,  35,  35)

local function slingColor(t)
        if t < 0.5 then return COL_WHITE:Lerp(COL_YELLOW, t / 0.5) end
        return COL_YELLOW:Lerp(COL_RED, (t - 0.5) / 0.5)
end

local function slingRaycast(sideSign)
        if not Camera then return nil end
        local look  = Camera.CFrame.LookVector
        local right = Camera.CFrame.RightVector
        local dir = look + right * sideSign * 0.85 + Vector3.new(0, 0.35, 0)
        if dir.Magnitude < 0.05 then return nil end
        return Workspace:Raycast(Camera.CFrame.Position, dir.Unit * 95, RayParams)
end

function Sling.Begin()
        if not (RootPart and Humanoid and Camera) then return end
        if Humanoid.FloorMaterial == Enum.Material.Air then return end

        if Sling.Phase == 0 then
                if not (StateManager.Is("Idle") or StateManager.Is("GroundSliding")) then return end

                local hitL = slingRaycast(-1)
                local hitR = slingRaycast(1)

                if hitL and hitR then
                        Sling.AnchorA = { Position = hitL.Position, Normal = hitL.Normal }
                        Sling.AttachA = anchorAttachment(hitL.Instance, hitL.Position)
                        Sling.HandA = handAttachment(getWebHand(true))
                        Sling.BeamA = createWebBeam(Sling.AttachA, Sling.HandA)

                        Sling.AnchorB = { Position = hitR.Position, Normal = hitR.Normal }
                        Sling.AttachB = anchorAttachment(hitR.Instance, hitR.Position)
                        Sling.HandB = handAttachment(getWebHand(false))
                        Sling.BeamB = createWebBeam(Sling.AttachB, Sling.HandB)

                        webMaid:Give(Sling.AttachA); webMaid:Give(Sling.HandA); webMaid:Give(Sling.BeamA)
                        webMaid:Give(Sling.AttachB); webMaid:Give(Sling.HandB); webMaid:Give(Sling.BeamB)

                        local mid = (Sling.AnchorA.Position + Sling.AnchorB.Position) * 0.5
                        Sling.InitialDist = (RootPart.Position - mid).Magnitude
                        Sling.T = 0
                        Sling.Phase = 2
                        Sling.PhaseStartTime = os.clock()
                        StateManager.Set(StateManager.States.SlingshotCharging, true)
                        playSound("rbxasset://sounds/action_swish.mp3", 0.65, 1.1)
                        return
                end

                local hit = hitL or hitR
                if not hit then return end
                local isLeft = (hit == hitL)

                Sling.Phase = 1
                Sling.PhaseStartTime = os.clock()
                Sling.AnchorA = { Position = hit.Position, Normal = hit.Normal }
                Sling.AttachA = anchorAttachment(hit.Instance, hit.Position)
                Sling.HandA = handAttachment(getWebHand(isLeft))
                Sling.BeamA = createWebBeam(Sling.AttachA, Sling.HandA)
                webMaid:Give(Sling.AttachA); webMaid:Give(Sling.HandA); webMaid:Give(Sling.BeamA)
                StateManager.Set(StateManager.States.SlingshotCharging, true)
                playSound("rbxasset://sounds/action_swish.mp3", 0.5, 1.2)

        elseif Sling.Phase == 1 then
                -- FIX: acquire the OPPOSITE side of the first anchor, not the same side twice
                local oppositeSign = (Sling.HandA == getWebHand(true)) and 1 or -1
                local hit = slingRaycast(oppositeSign) or slingRaycast(oppositeSign * 1.3)
                if not hit then
                        Sling.Cancel()
                        return
                end
                Sling.AnchorB = { Position = hit.Position, Normal = hit.Normal }
                Sling.AttachB = anchorAttachment(hit.Instance, hit.Position)
                Sling.HandB = handAttachment(getWebHand(oppositeSign > 0))
                Sling.BeamB = createWebBeam(Sling.AttachB, Sling.HandB)
                webMaid:Give(Sling.AttachB); webMaid:Give(Sling.HandB); webMaid:Give(Sling.BeamB)
                local mid = (Sling.AnchorA.Position + Sling.AnchorB.Position) * 0.5
                Sling.InitialDist = (RootPart.Position - mid).Magnitude
                Sling.T = 0
                Sling.Phase = 2
                Sling.PhaseStartTime = os.clock()
                playSound("rbxasset://sounds/action_swish.mp3", 0.5, 1.2)

        elseif Sling.Phase == 2 then
                if Sling.T >= CONFIG.SlingMinT then
                        Sling.Launch()
                else
                        Sling.Cancel()
                end
        end
end

function Sling.Step(dt)
        if Sling.Phase == 0 or not (RootPart and Humanoid) then return end
        if os.clock() - Sling.PhaseStartTime > CONFIG.SlingTimeout
                or Humanoid.FloorMaterial == Enum.Material.Air then
                Sling.Cancel()
                return
        end
        if Sling.Phase ~= 2 or not Sling.AnchorA or not Sling.AnchorB then return end

        local posA = (Sling.AttachA and Sling.AttachA.WorldPosition) or Sling.AnchorA.Position
        local posB = (Sling.AttachB and Sling.AttachB.WorldPosition) or Sling.AnchorB.Position
        local mid = (posA + posB) * 0.5

        local currentDist = (RootPart.Position - mid).Magnitude
        Sling.T = clamp((currentDist - Sling.InitialDist) / CONFIG.SlingMaxStretch, 0, 1)
        Stats.Tension = Sling.T
        Humanoid.WalkSpeed = Rig.DefaultWalkSpeed * (1 - Sling.T ^ 1.5)

        local col = slingColor(Sling.T)
        if Sling.BeamA and Sling.BeamA.Parent then Sling.BeamA.Color = ColorSequence.new(col) end
        if Sling.BeamB and Sling.BeamB.Parent then Sling.BeamB.Color = ColorSequence.new(col) end

        if Sling.T >= 1.0 then Sling.Launch() end
end

function Sling.Launch()
        local T = clamp(Sling.T, 0, 1)
        local dir = Camera and (Camera.CFrame.LookVector + Vector3.new(0, math.sin(math.rad(CONFIG.SlingLaunchAngle)), 0)) or Vector3.new(0, 1, 0)
        dir = unitOr(dir, Vector3.new(0, 1, 0))
        Sling.Reset()
        if Humanoid and Humanoid.Parent then
                Humanoid.WalkSpeed = Rig.DefaultWalkSpeed
                Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
        end
        if RootPart and RootPart.Parent then
                RootPart.AssemblyLinearVelocity = dir * (T * CONFIG.SlingMaxSpeed)
        end
        StateManager.Set(StateManager.States.Idle, true)
        cameraPulse(0.45)
        playSound("rbxasset://sounds/action_jump.mp3", 0.9, 1.0)
end

function Sling.Cancel()
        Sling.Reset()
        if Humanoid and Humanoid.Parent then Humanoid.WalkSpeed = Rig.DefaultWalkSpeed end
        if StateManager.Is("SlingshotCharging") then StateManager.Set(StateManager.States.Idle, true) end
end

function Sling.Reset()
        Sling.Phase = 0
        Sling.T = 0
        Stats.Tension = 0
        Sling.AnchorA = nil
        Sling.AnchorB = nil
        Sling.AttachA = nil
        Sling.AttachB = nil
        Sling.BeamA = nil
        Sling.BeamB = nil
        Sling.HandA = nil
        Sling.HandB = nil
        releaseWebs()
end

--======================================================================
-- [3] TIGHT GAP ZIP  (Contextual Space near narrow openings)
--======================================================================
GapZip = { Active = false, Token = 0, Collisions = {} }

local function detectGap()
        if not (RootPart and Camera) then return nil end
        local look  = Camera.CFrame.LookVector
        local right = flatVec(Camera.CFrame.RightVector)
        if right.Magnitude < 0.05 then return nil end
        right = right.Unit
        local origin = RootPart.Position + Vector3.new(0, 0.5, 0)

        local centerHit = Workspace:Raycast(origin, look * 60, RayParams)
        local centerDist = centerHit and centerHit.Distance or 60

        local halfSpace = CONFIG.GapShoulderSpacing * 0.5
        local hitL = Workspace:Raycast(origin - right * halfSpace, look * 45, RayParams)
        local hitR = Workspace:Raycast(origin + right * halfSpace, look * 45, RayParams)

        if hitL and hitR then
                local clearance = (hitL.Position - hitR.Position).Magnitude
                local avgDist = (hitL.Distance + hitR.Distance) * 0.5
                if clearance <= CONFIG.GapMaxClearance and clearance >= 1.5 and centerDist > avgDist + 6 then
                        local midPos = (hitL.Position + hitR.Position) * 0.5
                        local exitPos = midPos + look * (clearance * 0.5 + 4.5)
                        return midPos, exitPos, hitL.Position, hitR.Position
                end
        end

        for _, probeDist in ipairs({ 12, 20, 30 }) do
                if centerDist > probeDist + 5 then
                        local probeCenter = origin + look * probeDist
                        local sideL = Workspace:Raycast(probeCenter, -right * (CONFIG.GapMaxClearance * 0.6), RayParams)
                        local sideR = Workspace:Raycast(probeCenter,  right * (CONFIG.GapMaxClearance * 0.6), RayParams)
                        if sideL and sideR then
                                local clearance = (sideL.Position - sideR.Position).Magnitude
                                if clearance <= CONFIG.GapMaxClearance and clearance >= 1.5 then
                                        local midPos = (sideL.Position + sideR.Position) * 0.5
                                        local exitPos = midPos + look * 8
                                        return midPos, exitPos, sideL.Position, sideR.Position
                                end
                        end
                end
        end
        return nil
end

function GapZip.RestoreCollisions()
        for part, canCollide in pairs(GapZip.Collisions) do
                if part and part.Parent then
                        pcall(function() part.CanCollide = canCollide end)
                end
        end
        GapZip.Collisions = {}
end

function GapZip.TryBegin()
        if StateManager.Is("SlingshotCharging") or GapZip.Active then return false end
        if not (RootPart and Humanoid and Camera) then return false end

        local midPos, exitPos, hitLPos, hitRPos = detectGap()
        if not midPos then return false end

        GapZip.Active = true
        GapZip.Token = GapZip.Token + 1
        local token = GapZip.Token

        releaseWebs()
        if Swing.Active then Swing.End(false) end
        if PointLaunch.Pulling then PointLaunch.Cancel() end
        if Wings and Wings.Active then Wings.End() end
        if Dive and Dive.Active then Dive.End() end

        StateManager.Set(StateManager.States.GapZipping, true)
        Humanoid.AutoRotate = false
        Humanoid:ChangeState(Enum.HumanoidStateType.Physics)

        if hitLPos and hitRPos then
                local handL = handAttachment(getWebHand(true))
                local handR = handAttachment(getWebHand(false))
                local aL, aR = anchorAttachment(nil, hitLPos), anchorAttachment(nil, hitRPos)
                webMaid:Give(handL); webMaid:Give(handR); webMaid:Give(aL); webMaid:Give(aR)
                webMaid:Give(createWebBeam(aL, handL))
                webMaid:Give(createWebBeam(aR, handR))
        end
        playSound("rbxasset://sounds/action_swish.mp3", 0.7, 1.35)

        local startPos = RootPart.Position
        local entrySpeed = RootPart.AssemblyLinearVelocity.Magnitude
        local flatLook = flatVec(Camera.CFrame.LookVector)
        local yawCF = flatLook.Magnitude > 0.05 and CFrame.lookAt(Vector3.new(0, 0, 0), flatLook.Unit) or CFrame.new()

        GapZip.Collisions = {}
        if Character then
                for _, part in ipairs(Character:GetChildren()) do
                        if part:IsA("BasePart") then
                                GapZip.Collisions[part] = part.CanCollide
                                part.CanCollide = false
                        end
                end
        end

        local t0 = os.clock()
        local conn
        conn = RunService.Heartbeat:Connect(function()
                if token ~= GapZip.Token or Engine.Destroyed or not (RootPart and RootPart.Parent) then
                        pcall(function() conn:Disconnect() end)
                        GapZip.RestoreCollisions()
                        return
                end
                local alpha = clamp((os.clock() - t0) / CONFIG.GapZipDuration, 0, 1)
                RootPart.CFrame = CFrame.new(startPos:Lerp(exitPos, alpha)) * yawCF
                RootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                if alpha >= 1 then
                        pcall(function() conn:Disconnect() end)
                        lifeMaid:_release(conn)
                        GapZip.RestoreCollisions()
                        releaseWebs()
                        local exitVel = Camera.CFrame.LookVector * (entrySpeed + CONFIG.GapExitBoost)
                        RootPart.AssemblyLinearVelocity = Vector3.new(exitVel.X, math.max(exitVel.Y, 8), exitVel.Z)
                        if Humanoid and Humanoid.Parent then
                                Humanoid.AutoRotate = true
                                Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
                        end
                        GapZip.Active = false
                        GapZip.Token = GapZip.Token + 1
                        StateManager.Set(StateManager.States.Idle, true)
                        cameraPulse(0.3)
                        playSound("rbxasset://sounds/action_jump.mp3", 0.7, 1.2)
                end
        end)
        lifeMaid:Give(conn)
        return true
end

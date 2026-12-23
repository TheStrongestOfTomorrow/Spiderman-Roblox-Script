--======================================================================
-- MAIN LOOP (RenderStep + Heartbeat), LIFECYCLE, INIT & ENGINE DESTROY
--======================================================================
local function stepCamera(dt)
        if Engine.Destroyed then return end
        if not Camera then
                Camera = Workspace.CurrentCamera
                if not Camera then return end
        end

        local targetFOV
        if Sling.Phase == 2 then
                targetFOV = CONFIG.FOVBase + Sling.T * (CONFIG.FOVMax - CONFIG.FOVBase)
        elseif Wings and Wings.Active then
                targetFOV = CONFIG.FOVBase + 12
        elseif Dive and Dive.Active then
                targetFOV = CONFIG.FOVBase + 22
        else
                local speed = (RootPart and RootPart.Parent) and RootPart.AssemblyLinearVelocity.Magnitude or 0
                targetFOV = clamp(CONFIG.FOVBase + (speed / CONFIG.FOVSpeedDivisor) * CONFIG.FOVSpeedGain, CONFIG.FOVBase, CONFIG.FOVMax)
        end
        -- FIX: exponential framerate-independent FOV lerp
        local fovAlpha = 1 - math.exp(-CONFIG.FOVLerpRate * dt)
        Camera.FieldOfView = Camera.FieldOfView + (targetFOV - Camera.FieldOfView) * fovAlpha

        updateReticle()
        updateHUD(dt)
        updateSpeedLines()
        tickToast()

        -- Undo last frame's shake offset before applying a new one
        if Engine.LastShake then
                Camera.CFrame = Camera.CFrame * Engine.LastShake:Inverse()
                Engine.LastShake = nil
        end
        local shake = 0
        local remainingShake = tickShake(dt)
        if remainingShake > 0 then
                shake = math.min(remainingShake * 0.5, 0.14)
        elseif RootPart and RootPart.Parent then
                local speed = RootPart.AssemblyLinearVelocity.Magnitude
                if speed > 140 then shake = clamp((speed - 140) / 500, 0, 0.06) end
        end
        if shake > 0.001 then
                local offset = CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
                Camera.CFrame = Camera.CFrame * offset
                Engine.LastShake = offset
        end
end

RunService:BindToRenderStep(RENDER_KEY, Enum.RenderPriority.Camera.Value + 1, stepCamera)

local function stepPhysics(dt)
        if Engine.Destroyed then return end
        if not Camera then Camera = Workspace.CurrentCamera end
        if not (RootPart and RootPart.Parent and Humanoid and Humanoid.Parent and Humanoid.Health > 0) then
                if LocalPlayer.Character and LocalPlayer.Character ~= Character then
                        refreshRig()
                        fullCleanup()
                end
                return
        end

        -- 1) Upright recovery pass
        if Recovery.Active then
                local alpha = clamp((os.clock() - Recovery.T0) / Recovery.Duration, 0, 1)
                Tricks.RestoreJoints()
                local flatLook = unitOr(flatVec(Camera.CFrame.LookVector))
                local targetRot = CFrame.lookAt(Vector3.new(0, 0, 0), flatLook)
                RootPart.CFrame = CFrame.new(RootPart.Position) * Recovery.FromRot:Lerp(targetRot, alpha)
                if alpha >= 1 then
                        Recovery.Active = false
                        resetJoints()
                        if Humanoid and Humanoid.Parent then Humanoid.AutoRotate = true end
                        local cb = Recovery.After
                        Recovery.After = nil
                        if typeof(cb) == "function" then cb() end
                end
        end

        -- 1.2) Ground Charge Jump pose
        if ChargeJump.Charging then
                Stats.Charge = clamp((os.clock() - ChargeJump.StartTime) / CONFIG.ChargeJumpMaxTime, 0, 1)
                for _, jointName in ipairs({ "RightHip", "LeftHip" }) do
                        local data = Rig.Joints[jointName]
                        if data and data.Motor and data.Motor.Parent then
                                data.Motor.C0 = data.Motor.C0:Lerp(data.C0 * CFrame.Angles(math.rad(60), 0, 0), 0.2)
                        end
                end
        end

        -- 1.4) Auto-chain swing while E is held
        Swing.TryChain()

        -- 1.5) Passive wall attach
        if not Wall.Crawling and Settings.PassiveWall
                and os.clock() > Wall.CooldownUntil
                and StateManager.Is("Idle") and Camera then
                local flatLook = flatVec(Camera.CFrame.LookVector)
                if flatLook.Magnitude > 0.05 then
                        local probe = Workspace:Raycast(RootPart.Position, flatLook.Unit * CONFIG.PassiveWallDist, RayParams)
                        if probe and math.abs(probe.Normal.Y) < 0.3 then
                                local airborne = Humanoid.FloorMaterial == Enum.Material.Air
                                local forward = InputState.MoveKeys.W or InputState.JoystickZ > 0.25
                                local runningAtWall = forward and flatLook.Unit:Dot(probe.Normal * -1) > 0.45
                                if airborne or runningAtWall then Wall.Attach(probe) end
                        end
                end
        end

        -- 1.6) Ground sprint
        local wantSprint = Moves[5].Enabled and InputState.Shift
                and not Wall.Crawling and Sling.Phase == 0
                and Humanoid.FloorMaterial ~= Enum.Material.Air
                and not StateManager.Is("SlingshotCharging")
                and not StateManager.Is("PointLaunching")
                and not StateManager.Is("Charging")
        if wantSprint and not sprintActive then
                sprintActive = true
                Rig.DefaultWalkSpeed = Humanoid.WalkSpeed
                Humanoid.WalkSpeed = CONFIG.RunSpeed
        elseif not wantSprint and sprintActive then
                sprintActive = false
                Humanoid.WalkSpeed = Rig.DefaultWalkSpeed
        end

        -- 2) Physics dispatch
        local st = StateManager.Current
        if st == StateManager.States.Swinging then
                Swing.Step(dt)
        elseif st == StateManager.States.PointLaunching then
                PointLaunch.Step(dt)
        elseif st == StateManager.States.SlingshotCharging then
                Sling.Step(dt)
        elseif st == StateManager.States.WallCrawling or st == StateManager.States.WallSprinting then
                Wall.Step(dt)
        elseif st == StateManager.States.AirTricking then
                Tricks.Step(dt)
        elseif st == StateManager.States.GroundSliding then
                Slide.Step(dt)
        elseif st == StateManager.States.Gliding then
                Wings.Step(dt)
        elseif st == StateManager.States.AirDiving then
                Dive.Step(dt)
        end

        -- 3) Auto slide on fast landing
        if not Slide.Active and Moves[8].Enabled and Settings.AutoSlide and InputState.Shift
                and StateManager.Is("Idle") and Humanoid.FloorMaterial ~= Enum.Material.Air then
                Slide.TryBegin()
        end

        -- 4) Perch boost window expiry
        PointLaunch.CheckWindow()

        -- 5) Anti-stuck fail-safe (calls proper End/Cancel so state & rigs clean up)
        local speed = RootPart.AssemblyLinearVelocity.Magnitude
        if st == StateManager.States.Swinging or st == StateManager.States.PointLaunching then
                local snagged = speed < CONFIG.AntiStuckSpeed
                if snagged and st == StateManager.States.Swinging and Swing.Active and Swing.AnchorPos then
                        local d = (RootPart.Position - Swing.AnchorPos).Magnitude
                        if d >= Swing.RopeLength - 2.5 then snagged = false end
                end
                if snagged then
                        stuckTimer = stuckTimer + dt
                        if stuckTimer >= CONFIG.AntiStuckTime then
                                stuckTimer = 0
                                Swing.ChainAt = os.clock() + 0.6
                                if Swing.Active then Swing.End(false) end
                                PointLaunch.Cancel()
                                releaseWebs()
                                StateManager.Set(StateManager.States.Idle, true)
                        end
                else
                        stuckTimer = 0
                end
        else
                stuckTimer = 0
        end
end

track(RunService.Heartbeat:Connect(stepPhysics))

local function onCharacterAdded(character)
        lifeMaid:Cleanup()
        local ok = pcall(function()
                character:WaitForChild("Humanoid", 10)
                character:WaitForChild("HumanoidRootPart", 10)
        end)
        if not ok then return end
        refreshRig()
        fullCleanup()
        if Humanoid then
                Rig.DefaultWalkSpeed = Humanoid.WalkSpeed
                lifeMaid:Give(Humanoid.Died:Connect(function()
                        fullCleanup()
                end))
        end
end

if Camera then
        track(Camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                if uiMain and uiMain.Parent then
                        uiMain.Position = clampGuiPos(uiMain.Position, uiMain.Size.X.Offset, uiMain.Size.Y.Offset)
                end
                refreshMobileButtons()
                refreshJoystick()
        end))
end

track(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        if Workspace.CurrentCamera then
                Camera = Workspace.CurrentCamera
                Engine.OrigFOV = Camera.FieldOfView
        end
end))

track(LocalPlayer.CharacterAdded:Connect(function(character)
        task.spawn(onCharacterAdded, character)
end))

function Engine.Destroy()
        if Engine.Destroyed then return end
        Engine.Destroyed = true
        for _, conn in ipairs(Engine.Connections) do
                pcall(function() conn:Disconnect() end)
        end
        Engine.Connections = {}
        pcall(function() RunService:UnbindFromRenderStep(RENDER_KEY) end)
        pcall(function() RunService:UnbindFromRenderStep("SpideyCamera_v3") end)

        fullCleanup()
        if Camera then pcall(function() Camera.FieldOfView = Engine.OrigFOV end) end
        local h = Humanoid
        if h and h.Parent then
                pcall(function()
                        h.WalkSpeed = Rig.DefaultWalkSpeed
                        if Engine.OrigJumpPower ~= nil then h.JumpPower = Engine.OrigJumpPower end
                        if Engine.OrigUseJumpPower ~= nil then h.UseJumpPower = Engine.OrigUseJumpPower end
                end)
        end
        safeDestroy(FXFolder)
        safeDestroy(mobileGui)
        safeDestroy(joystickGui)
        safeDestroy(GUI)
        _G.__SPIDEY_ENGINE_V4 = nil
        print("[SPIDEY ENGINE v" .. VERSION .. "] Unloaded cleanly.")
end

--// INIT ---------------------------------------------------------------
loadSettings()
applySettings()
mobileEnabled = Settings.MobileButtons
mobileLocked = Settings.MobileLocked
buildUI()
refreshMobileButtons()
refreshJoystick()
if LocalPlayer.Character then task.spawn(onCharacterAdded, LocalPlayer.Character) end

print("[SPIDEY ENGINE v" .. VERSION .. "] Loaded — modular build • RightShift opens panel • config: " .. Engine.SettingsFile)

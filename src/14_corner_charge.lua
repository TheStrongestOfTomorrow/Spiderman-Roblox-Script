--======================================================================
-- [13] CORNER TETHERING  •  [12] GROUND CHARGE JUMP
--======================================================================
CornerTether = { LastWhip = 0 }

function CornerTether.CheckAndWhip(dt)
        if not Moves[13].Enabled then return end
        if not Swing.Active or not (RootPart and Camera) then return end
        local isLeft = InputState.MoveKeys.A
        local isRight = InputState.MoveKeys.D
        if not (isLeft or isRight) then return end
        if os.clock() - CornerTether.LastWhip < CONFIG.CornerTetherCD then return end

        local right = flatVec(Camera.CFrame.RightVector)
        right = right.Magnitude > 0.05 and right.Unit or Vector3.new(1, 0, 0)
        local look = Camera.CFrame.LookVector
        local sideSign = isLeft and -1 or 1
        local rayDir = unitOr(look * 0.7 + right * sideSign * 0.7, look)
        local hit = Workspace:Raycast(RootPart.Position, rayDir * CONFIG.CornerTetherDist, RayParams)
        if not hit or math.abs(hit.Normal.Y) >= 0.3 then return end

        CornerTether.LastWhip = os.clock()
        local vel = RootPart.AssemblyLinearVelocity
        local currentSpeed = math.max(vel.Magnitude, 70)
        local whipDir = unitOr(hit.Normal:Cross(Vector3.new(0, sideSign, 0)), nil)
        if not whipDir then return end
        -- Ensure the whip steers along the wall, never into it
        if whipDir:Dot(hit.Normal) > 0 then whipDir = -whipDir end
        RootPart.AssemblyLinearVelocity = whipDir * (currentSpeed * CONFIG.CornerWhipForce)

        local a0 = anchorAttachment(hit.Instance, hit.Position)
        local handAtt = handAttachment(getWebHand(isLeft))
        local beam = createWebBeam(a0, handAtt)
        webMaid:Give(a0); webMaid:Give(handAtt); webMaid:Give(beam)
        webImpactFX(hit.Position, hit.Normal)
        task.delay(0.22, function()
                if Engine.Destroyed then return end
                fxMaid:_release(a0); fxMaid:_release(handAtt); fxMaid:_release(beam)
                webMaid:_release(a0); webMaid:_release(handAtt); webMaid:_release(beam)
                safeDestroy(beam); safeDestroy(a0); safeDestroy(handAtt)
        end)

        cameraPulse(0.35)
        playSound("rbxasset://sounds/action_swish.mp3", 0.8, 1.4)
end

ChargeJump = { Charging = false, StartTime = 0 }

function ChargeJump.Begin()
        if not (RootPart and Humanoid) then return end
        if Humanoid.FloorMaterial == Enum.Material.Air then return end
        if ChargeJump.Charging then return end

        ChargeJump.Charging = true
        ChargeJump.StartTime = os.clock()
        StateManager.Set(StateManager.States.Charging, true)
        playSound("rbxasset://sounds/action_footsteps_plastic.mp3", 0.4, 0.7)
end

function ChargeJump.Release()
        if not ChargeJump.Charging or not (RootPart and Humanoid) then return end
        ChargeJump.Charging = false
        Stats.Charge = 0
        resetHips()

        local elapsed = os.clock() - ChargeJump.StartTime
        local ratio = clamp(elapsed / CONFIG.ChargeJumpMaxTime, 0.3, 1.0)
        local flatLook = unitOr(flatVec(Camera and Camera.CFrame.LookVector))
        RootPart.AssemblyLinearVelocity = Vector3.new(
                flatLook.X * (CONFIG.ChargeJumpForward * ratio),
                CONFIG.ChargeJumpHeight * ratio,
                flatLook.Z * (CONFIG.ChargeJumpForward * ratio)
        )
        Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
        if StateManager.Is("Charging") then StateManager.Set(StateManager.States.Idle, true) end
        cameraPulse(0.3)
        playSound("rbxasset://sounds/action_jump.mp3", 0.85, 1.15)
end

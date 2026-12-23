--======================================================================
-- GLOBAL CLEANUP (death / respawn / re-execution)
--======================================================================
function fullCleanup()
        GapZip.Token = GapZip.Token + 1
        GapZip.Active = false
        GapZip.RestoreCollisions()

        if Swing.Active then Swing.End(false) end
        Swing.Active = false
        Swing.PrevDir = nil
        Swing.AnchorPart = nil
        Swing.AnchorPos = nil
        Swing.Attach0 = nil
        Swing.RootAttach = nil
        Swing.Rope = nil
        Swing.HandAttach = nil
        Swing.Beam = nil
        Swing.IsLeft = false

        PointLaunch.Cancel()
        Sling.Cancel()
        Sling.Reset()
        if Wall.Crawling then Wall.Detach() end
        Wall.CooldownUntil = 0
        Tricks.Active = false
        if Slide.Active then Slide.End() end
        if Wings then Wings.End() end
        if Dive then Dive.End() end
        ChargeJump.Charging = false

        if Rig.SavedRoot and Rig.SavedRoot.Parent and Rig.SavedPhysProps ~= nil then
                pcall(function() Rig.SavedRoot.CustomPhysicalProperties = Rig.SavedPhysProps end)
        end
        Rig.SavedRoot = nil
        Rig.SavedPhysProps = nil
        Slide.RestoreProps = nil

        Recovery.Active = false
        Recovery.After = nil
        releaseWebs()
        fxMaid:Cleanup()
        lifeMaid:Cleanup()
        soundMaid:Cleanup()

        InputState.MoveKeys = { W = false, A = false, S = false, D = false }
        InputState.Shift = false
        InputState.Ctrl = false
        InputState.SwingHeld = false
        InputState.SlingHeld = false
        InputState.TricksHeld = false
        InputState.DiveHeld = false
        InputState.ChargeHeld = false
        InputState.JoystickX = 0
        InputState.JoystickZ = 0

        sprintActive = false
        stuckTimer = 0
        Stats.Tension = 0
        Stats.Charge = 0

        if Humanoid and Humanoid.Parent then
                Humanoid.AutoRotate = true
                Humanoid.WalkSpeed = Rig.DefaultWalkSpeed
                pcall(function() Humanoid.JumpPower = 0 end)
        end
        resetJoints()
        StateManager.Set(StateManager.States.Idle, true)
end

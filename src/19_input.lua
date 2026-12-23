--======================================================================
-- INPUT ROUTING (keyboard + key capture, shared release semantics)
--======================================================================
local M = MOVE_ID
local MOVE_KEYS_MAP, RESERVED_KEYS = getMoveKeyMap()

local function matches(id, name)
        local move = Moves[id]
        return move and move.Enabled and move.Key == name
end

local function isShiftKey(name)
        return name == Moves[M.Sprint].Key or name == Moves[M.Slide].Key
end

local function isCtrlKey(name)
        return name == Moves[M.Dive].Key or name == "LeftControl" or name == "C"
end

local function engineJump()
        if not (RootPart and Humanoid) then return end
        if Humanoid.FloorMaterial == Enum.Material.Air then return end
        if not StateManager.Is("Idle") then return end
        local v = RootPart.AssemblyLinearVelocity
        RootPart.AssemblyLinearVelocity = Vector3.new(v.X, CONFIG.DefaultJumpSpeed, v.Z)
        Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
        playSound("rbxasset://sounds/action_jump.mp3", 0.35, 1.0)
end

function releaseAction(name)
        if name == Moves[M.Swing].Key and Swing.Active then
                Swing.End(true)
                Swing.ChainAt = os.clock() + CONFIG.SwingChainDelay
        end
        if name == Moves[M.Sling].Key and Sling.Phase ~= 0 then
                Sling.Begin()
        end
        if name == Moves[M.Tricks].Key and Tricks.Active then
                Tricks.End()
        end
        if name == Moves[M.Dive].Key and Dive.Active then
                Dive.End()
        end
        if (name == "Space" or name == Moves[M.Charge].Key) and ChargeJump.Charging then
                InputState.ChargeHeld = false
                ChargeJump.Release()
        end
        if name == Moves[M.Sprint].Key or name == Moves[M.Slide].Key then
                Wall.Sprinting = false
                if StateManager.Is("WallSprinting") then
                        StateManager.Set(StateManager.States.WallCrawling, true)
                end
                if Slide.Active then Slide.End() end
        end
end

function routeKeyDown(key)
        local name = key.Name

        if matches(M.Swing, name) then
                if Wall.Crawling then Wall.Detach() end
                InputState.SwingHeld = true
                Swing.Begin()
                return
        end
        if matches(M.Launch, name) then
                PointLaunch.Begin()
                return
        end
        if matches(M.Tether, name) and Swing.Active then
                CornerTether.CheckAndWhip(0)
                return
        end
        if matches(M.Wings, name) then
                if Wings.Active then Wings.End() else Wings.Begin() end
                return
        end
        if matches(M.Dive, name) then
                if Humanoid and Humanoid.FloorMaterial == Enum.Material.Air then
                        Dive.Begin()
                elseif matches(M.Slide, name) then
                        Slide.TryBegin()
                end
                return
        end
        if matches(M.Sprint, name) or matches(M.Slide, name) then
                Slide.TryBegin()
                return
        end
        if matches(M.Sling, name) then
                InputState.SlingHeld = true
                Sling.Begin()
                return
        end
        if matches(M.Tricks, name) then
                Tricks.Begin()
                return
        end
        if matches(M.Wall, name) then
                Wall.Begin()
                return
        end

        -- Charge Jump from a rebindable key + Ctrl
        if matches(M.Charge, name) and InputState.Ctrl and Humanoid
                and Humanoid.FloorMaterial ~= Enum.Material.Air then
                InputState.ChargeHeld = true
                ChargeJump.Begin()
                return
        end

        -- Contextual Space priority chain
        if name == "Space" then
                if InputState.Ctrl and Humanoid and Humanoid.FloorMaterial ~= Enum.Material.Air
                        and matches(M.Charge, "Space") then
                        InputState.ChargeHeld = true
                        ChargeJump.Begin()
                        return
                end
                if Wall.Crawling or StateManager.Is("WallSprinting") then
                        Wall.JumpOff()
                        return
                end
                if StateManager.Is("Swinging") and Swing.Active then
                        Swing.End(true)
                        return
                end
                if PointLaunch.TryBoost() then return end
                if matches(M.GapZip, "Space") and GapZip.TryBegin() then return end
                if matches(M.AirZip, "Space") and AirZip.Try() then return end
                engineJump()
                return
        end
end

track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if Engine.Destroyed then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local key = input.KeyCode
        local name = key.Name

        if captureMove then
                InputState.MoveKeys = { W = false, A = false, S = false, D = false }
                InputState.Shift = false
                InputState.Ctrl = false
                finishCapture(name == "Escape" and nil or key)
                return
        end

        if gameProcessed then return end
        if RESERVED_KEYS[name] then
                if name == "RightShift" then togglePanel() end
                return
        end

        local dir = MOVE_KEYS_MAP[key]
        if dir then InputState.MoveKeys[dir] = true end
        if isShiftKey(name) then InputState.Shift = true end
        if isCtrlKey(name) then InputState.Ctrl = true end

        routeKeyDown(key)
end))

track(UserInputService.InputEnded:Connect(function(input)
        if Engine.Destroyed then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local key = input.KeyCode
        local name = key.Name

        local dir = MOVE_KEYS_MAP[key]
        if dir then InputState.MoveKeys[dir] = false end
        if isShiftKey(name) then InputState.Shift = false end
        if isCtrlKey(name) then InputState.Ctrl = false end

        releaseAction(name)
end))

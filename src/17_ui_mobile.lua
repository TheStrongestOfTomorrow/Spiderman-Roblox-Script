--======================================================================
-- MOBILE TOUCH CANVAS + OPTIONAL VIRTUAL MOVEMENT JOYSTICK
--======================================================================
mobileEnabled = false
mobileLocked = true
mobileButtons = {}
local mobileContainer = nil
local mobileDrag = nil
joystickGui = nil
local joystickInput = nil
local joystickKnob = nil
local joystickBase = nil

function mobileTrigger(index, isDown)
        if not isDown then
                if index == 1 and Swing.Active then
                        Swing.End(true)
                elseif index == 4 and Sling.Phase ~= 0 then
                        Sling.Begin()
                elseif index == 5 then
                        InputState.Shift = false
                        Wall.Sprinting = false
                        if StateManager.Is("WallSprinting") then
                                StateManager.Set(StateManager.States.WallCrawling, true)
                        end
                        if Slide.Active then Slide.End() end
                elseif index == 7 and Tricks.Active then
                        Tricks.End()
                elseif index == 11 and Dive.Active then
                        Dive.End()
                elseif index == 12 and ChargeJump.Charging then
                        ChargeJump.Release()
                end
                return
        end

        local move = Moves[index]
        if not move or not move.Enabled then return end

        if index == 1 then
                if Wall.Crawling then Wall.Detach() end
                InputState.SwingHeld = true
                Swing.Begin()
        elseif index == 2 then
                PointLaunch.Begin()
        elseif index == 3 then
                if Wall.Crawling then Wall.JumpOff(); return end
                if StateManager.Is("Swinging") and Swing.Active then Swing.End(true); return end
                if not PointLaunch.TryBoost() then GapZip.TryBegin() end
        elseif index == 4 then
                InputState.SlingHeld = true
                Sling.Begin()
        elseif index == 5 then
                InputState.Shift = true
                Slide.TryBegin()
        elseif index == 6 then
                Wall.Begin()
        elseif index == 7 then
                Tricks.Begin()
        elseif index == 8 then
                Slide.TryBegin()
        elseif index == 9 then
                AirZip.Try()
        elseif index == 10 then
                if Wings.Active then Wings.End() else Wings.Begin() end
        elseif index == 11 then
                Dive.Begin()
        elseif index == 12 then
                InputState.ChargeHeld = true
                ChargeJump.Begin()
        elseif index == 13 then
                if Swing.Active then CornerTether.CheckAndWhip(0) end
        end
end

function releaseAllMobile()
        for index in pairs(InputState.TouchActive) do
                mobileTrigger(index, false)
        end
        InputState.TouchActive = {}
        mobileDrag = nil
end

function updateMobileLockVisual()
        for _, entry in pairs(mobileButtons) do
                if entry.Stroke and entry.Stroke.Parent then
                        entry.Stroke.Transparency = mobileLocked and 1 or 0
                end
        end
        if mobileContainer then
                mobileContainer.BackgroundTransparency = mobileLocked and 1 or 0.75
        end
end

function refreshMobileButtons()
        releaseAllMobile()
        if mobileGui then safeDestroy(mobileGui) end
        mobileGui = nil
        mobileContainer = nil
        mobileButtons = {}
        if not mobileEnabled then return end

        local active = {}
        for index, move in ipairs(Moves) do
                if move.Enabled then table.insert(active, index) end
        end
        if #active == 0 then return end

        local cols = 4
        local rows = math.ceil(#active / cols)
        local vp = getViewport()
        local btnSize = clamp(math.floor(math.min((vp.X - 28) / cols - 6, (vp.Y * 0.44) / rows - 6)), 44, 64)
        local pad = 6
        local gap = 5
        local containerW = cols * (btnSize + gap) + pad * 2 - gap
        local containerH = rows * (btnSize + gap) + pad * 2 - gap

        mobileGui = Instance.new("ScreenGui")
        mobileGui.Name = "SpideyMobileCanvas"
        mobileGui.ResetOnSpawn = false
        mobileGui.IgnoreGuiInset = true
        mobileGui.DisplayOrder = 999

        mobileContainer = make("Frame", {
                Name = "MobileGrid",
                Size = UDim2.fromOffset(containerW, containerH),
                Position = UDim2.new(1, -containerW - 12, 1, -containerH - 12),
                BackgroundColor3 = Color3.fromRGB(12, 13, 18),
                BackgroundTransparency = mobileLocked and 1 or 0.75,
                BorderSizePixel = 0,
                Active = true,
        }, mobileGui)
        addCorner(mobileContainer, 10)
        local containerStroke = addStroke(mobileContainer, THEME.Yellow, mobileLocked and 1 or 0, 2)

        local grid = Instance.new("UIGridLayout")
        grid.CellSize = UDim2.fromOffset(btnSize, btnSize)
        grid.CellPadding = UDim2.fromOffset(gap, gap)
        grid.Padding = UDim2.fromOffset(pad, pad)
        grid.SortOrder = Enum.SortOrder.LayoutOrder
        grid.Parent = mobileContainer

        for slot, index in ipairs(active) do
                local move = Moves[index]
                local btn = make("TextButton", {
                        Name = "Mobile_" .. tostring(index),
                        LayoutOrder = slot,
                        Size = UDim2.fromOffset(btnSize, btnSize),
                        BackgroundColor3 = THEME.Panel,
                        BackgroundTransparency = mobileLocked and 0.25 or 0.4,
                        BorderSizePixel = 0,
                        AutoButtonColor = false,
                        Text = move.Short,
                        TextColor3 = THEME.Text,
                        Font = Enum.Font.GothamBold,
                        TextSize = clamp(math.floor(btnSize * 0.19), 8, 12),
                }, mobileContainer)
                addCorner(btn, 10)
                local stroke = addStroke(btn, THEME.Yellow, mobileLocked and 1 or 0, 2)

                btn.InputBegan:Connect(function(input)
                        local t = input.UserInputType
                        if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
                        if not mobileLocked then
                                mobileDrag = { Input = input, StartInput = input.Position, StartPos = mobileContainer.Position }
                                return
                        end
                        if InputState.TouchActive[index] then return end
                        InputState.TouchActive[index] = input
                        mobileTrigger(index, true)
                end)
                btn.InputEnded:Connect(function(input)
                        local t = input.UserInputType
                        if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
                        if mobileDrag and mobileDrag.Input == input then mobileDrag = nil end
                        if InputState.TouchActive[index] == input then
                                InputState.TouchActive[index] = nil
                                mobileTrigger(index, false)
                        end
                end)
                mobileButtons[index] = { Button = btn, Stroke = stroke }
        end

        mountGui(mobileGui)
        if containerStroke then
                containerStroke.Transparency = mobileLocked and 1 or 0
        end
end

--// Optional left-thumb virtual joystick --------------------------------
function refreshJoystick()
        if joystickGui then safeDestroy(joystickGui) end
        joystickGui = nil
        joystickInput = nil
        joystickKnob = nil
        joystickBase = nil
        InputState.JoystickX = 0
        InputState.JoystickZ = 0
        if not Settings.TouchJoystick then return end

        local radius = 44
        local baseSize = radius * 2 + 12
        local hitSize = baseSize + 40

        joystickGui = Instance.new("ScreenGui")
        joystickGui.Name = "SpideyJoystick"
        joystickGui.ResetOnSpawn = false
        joystickGui.IgnoreGuiInset = true
        joystickGui.DisplayOrder = 998

        joystickBase = make("Frame", {
                Name = "JoystickBase",
                Size = UDim2.fromOffset(baseSize, baseSize),
                Position = UDim2.new(0, 26, 1, -baseSize - 26),
                BackgroundColor3 = THEME.Panel,
                BackgroundTransparency = 0.45,
                BorderSizePixel = 0,
        }, joystickGui)
        addCorner(joystickBase, baseSize / 2)
        addStroke(joystickBase, THEME.Cyan, 0.3, 2)

        joystickKnob = make("Frame", {
                Name = "JoystickKnob",
                Size = UDim2.fromOffset(34, 34),
                Position = UDim2.fromOffset(baseSize / 2 - 17, baseSize / 2 - 17),
                BackgroundColor3 = THEME.Accent,
                BorderSizePixel = 0,
        }, joystickBase)
        addCorner(joystickKnob, 17)
        addStroke(joystickKnob, Color3.fromRGB(255, 255, 255), 0.4, 1)

        local hit = make("TextButton", {
                Name = "JoystickHit",
                Size = UDim2.fromOffset(hitSize, hitSize),
                Position = UDim2.new(0, 26 - 20, 1, -baseSize - 26 - 20),
                BackgroundTransparency = 1,
                Text = "",
                BorderSizePixel = 0,
                Active = true,
        }, joystickGui)

        local function applyDelta(position)
                local center = joystickBase.AbsolutePosition + joystickBase.AbsoluteSize * 0.5
                local delta = Vector2.new(position.X - center.X, position.Y - center.Y)
                if delta.Magnitude > radius then delta = delta.Unit * radius end
                joystickKnob.Position = UDim2.fromOffset(baseSize / 2 - 17 + delta.X, baseSize / 2 - 17 + delta.Y)
                InputState.JoystickX = delta.X / radius
                InputState.JoystickZ = -delta.Y / radius
        end

        hit.InputBegan:Connect(function(input)
                if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
                if joystickInput then return end
                joystickInput = input
                applyDelta(input.Position)
        end)
        hit.InputChanged:Connect(function(input)
                if joystickInput == input then applyDelta(input.Position) end
        end)
        local function endStick(input)
                if joystickInput ~= input then return end
                joystickInput = nil
                InputState.JoystickX = 0
                InputState.JoystickZ = 0
                if joystickKnob then joystickKnob.Position = UDim2.fromOffset(baseSize / 2 - 17, baseSize / 2 - 17) end
        end
        hit.InputEnded:Connect(endStick)
        mountGui(joystickGui)
end

function handleMobileDrag(input)
        if mobileDrag and mobileDrag.Input == input and mobileContainer then
                local delta = input.Position - mobileDrag.StartInput
                local size = mobileContainer.Size
                mobileContainer.Position = clampGuiPos(UDim2.new(
                        mobileDrag.StartPos.X.Scale, mobileDrag.StartPos.X.Offset + delta.X,
                        mobileDrag.StartPos.Y.Scale, mobileDrag.StartPos.Y.Offset + delta.Y
                ), size.X.Offset, size.Y.Offset)
                return true
        end
        return false
end

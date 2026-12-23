--======================================================================
-- MAIN CONTROL PANEL (tabs, responsive rows, sliders) + HUD + RETICLE
--======================================================================
local panelVisible = true
local activeSlider = nil
local uiDrag = nil
local iconDrag = nil
local reticleStroke = nil
local reticleLock = nil
local reticleLockStroke = nil
local reticleDot = nil
local reticleLabel = nil
local hudStateLabel = nil
local hudSpeedLabel = nil
local hudAltLabel = nil
local hudBar = nil
local hudBarLabel = nil
local stateDot = nil
local stateText = nil
local speedText = nil
local speedLineParts = {}

local TUNING_FIELDS = {
        { Key = "RunSpeed",          Label = "Ground Sprint",   Min = 14,  Max = 60 },
        { Key = "SprintSpeed",       Label = "Wall Sprint",     Min = 20,  Max = 80 },
        { Key = "SwingThrust",       Label = "Swing Drive",     Min = 10,  Max = 90 },
        { Key = "SwingMaxSpeed",     Label = "Swing Speed Cap", Min = 60,  Max = 220 },
        { Key = "LaunchSpeed",       Label = "Point Launch",    Min = 80,  Max = 320 },
        { Key = "GlidingMaxSpeed",   Label = "Glide Max",       Min = 60,  Max = 180 },
        { Key = "DiveTerminalSpeed", Label = "Dive Terminal",   Min = 90,  Max = 260 },
        { Key = "SlingMaxSpeed",     Label = "Slingshot Max",   Min = 120, Max = 400 },
        { Key = "FOVMax",            Label = "Max Camera FOV",  Min = 75,  Max = 130 },
}

function togglePanel()
        panelVisible = not panelVisible
        if uiMain and uiMain.Parent then uiMain.Visible = panelVisible end
        if panelIcon and panelIcon.Parent then panelIcon.Visible = not panelVisible end
end

function finishCapture(key)
        if not captureMove then return end
        local index = captureMove
        captureMove = nil
        InputState.MoveKeys = { W = false, A = false, S = false, D = false }
        InputState.Shift = false
        InputState.Ctrl = false

        if key then
                local ok, note = setMoveKey(index, key.Name)
                if ok then
                        toast(note or ("Bound " .. Moves[index].Short .. " -> " .. key.Name))
                else
                        toast(note or "Key rejected")
                end
        else
                toast("Rebind cancelled")
        end
        refreshUIValues()
end

local function buildMoveRow(parent, move, index, rowWidth)
        local rowH = 50
        local row = make("Frame", {
                Size = UDim2.new(1, -8, 0, rowH),
                BackgroundColor3 = THEME.Row,
                BackgroundTransparency = 0.25,
                BorderSizePixel = 0,
                LayoutOrder = index,
        }, parent)
        addCorner(row, 6)

        local toggleBtn = make("TextButton", {
                Size = UDim2.fromOffset(42, 22),
                Position = UDim2.fromOffset(10, 8),
                BackgroundColor3 = move.Enabled and THEME.On or THEME.Off,
                Text = "",
                BorderSizePixel = 0,
                AutoButtonColor = false,
        }, row)
        addCorner(toggleBtn, 11)
        local knob = make("Frame", {
                Size = UDim2.fromOffset(16, 16),
                Position = UDim2.fromOffset(move.Enabled and 23 or 3, 3),
                BackgroundColor3 = Color3.fromRGB(245, 245, 250),
                BorderSizePixel = 0,
        }, toggleBtn)
        addCorner(knob, 8)

        local bindW, resetW = clamp(rowWidth * 0.22, 78, 100), 38
        local rightEdge = rowWidth - 18
        local resetBtn = make("TextButton", {
                Size = UDim2.fromOffset(resetW, 24),
                Position = UDim2.fromOffset(rightEdge - resetW, 13),
                BackgroundColor3 = THEME.Bind,
                Text = "RST",
                TextColor3 = THEME.SubText,
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                BorderSizePixel = 0,
                AutoButtonColor = false,
        }, row)
        addCorner(resetBtn, 5)

        local bindBtn = make("TextButton", {
                Size = UDim2.fromOffset(bindW, 24),
                Position = UDim2.fromOffset(rightEdge - resetW - bindW - 6, 13),
                BackgroundColor3 = THEME.Bind,
                Text = move.Key or "AUTO",
                TextColor3 = THEME.Text,
                Font = Enum.Font.Code,
                TextSize = 11,
                TextTruncate = Enum.TextTruncate.AtEnd,
                BorderSizePixel = 0,
                AutoButtonColor = false,
        }, row)
        addCorner(bindBtn, 5)

        local labelW = math.max(60, bindBtn.Position.X.Offset - 62)
        make("TextLabel", {
                Size = UDim2.new(0, labelW, 0, 20),
                Position = UDim2.fromOffset(60, 5),
                BackgroundTransparency = 1,
                Text = move.Name,
                TextColor3 = THEME.Text,
                Font = Enum.Font.GothamBold,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)
        make("TextLabel", {
                Size = UDim2.new(0, rowWidth - 80, 0, 16),
                Position = UDim2.fromOffset(60, 28),
                BackgroundTransparency = 1,
                Text = move.Desc,
                TextColor3 = THEME.SubText,
                Font = Enum.Font.Gotham,
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        uiRefs.Toggles[index] = { Button = toggleBtn, Knob = knob }
        uiRefs.BindButtons[index] = bindBtn
        uiRefs.ResetButtons[index] = resetBtn

        toggleBtn.Activated:Connect(function()
                move.Enabled = not move.Enabled
                syncSettingsFromRuntime()
                refreshUIValues()
                refreshMobileButtons()
        end)
        bindBtn.Activated:Connect(function()
                if not move.Default then return end
                captureMove = index
                bindBtn.Text = "...PRESS..."
                bindBtn.TextColor3 = THEME.Yellow
                toast("Press any key to bind " .. move.Short .. " (ESC cancels)")
        end)
        resetBtn.Activated:Connect(function()
                move.Key = move.Default or nil
                if captureMove == index then captureMove = nil end
                syncSettingsFromRuntime()
                refreshUIValues()
                toast("Reset " .. move.Short)
        end)
end

local function buildSliderRow(parent, order, field, rowWidth)
        local row = make("Frame", {
                Size = UDim2.new(1, -8, 0, 44),
                BackgroundColor3 = THEME.Row,
                BackgroundTransparency = 0.25,
                BorderSizePixel = 0,
                LayoutOrder = order,
        }, parent)
        addCorner(row, 6)

        make("TextLabel", {
                Size = UDim2.new(0, rowWidth * 0.44, 0, 18),
                Position = UDim2.fromOffset(10, 4),
                BackgroundTransparency = 1,
                Text = field.Label,
                TextColor3 = THEME.Text,
                Font = Enum.Font.GothamBold,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        local valueLabel = make("TextLabel", {
                Size = UDim2.new(0, 70, 0, 18),
                Position = UDim2.new(1, -78, 0, 4),
                BackgroundTransparency = 1,
                Text = tostring(CONFIG[field.Key]),
                TextColor3 = THEME.Cyan,
                Font = Enum.Font.Code,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Right,
        }, row)

        local trackW = rowWidth - 28
        local track = make("TextButton", {
                Size = UDim2.fromOffset(trackW, 8),
                Position = UDim2.fromOffset(14, 28),
                BackgroundColor3 = THEME.Bind,
                Text = "",
                BorderSizePixel = 0,
                AutoButtonColor = false,
        }, row)
        addCorner(track, 4)
        local fill = make("Frame", {
                Size = UDim2.fromOffset(10, 8),
                BackgroundColor3 = THEME.Accent,
                BorderSizePixel = 0,
        }, track)
        addCorner(fill, 4)
        local knob = make("Frame", {
                Size = UDim2.fromOffset(14, 14),
                Position = UDim2.fromOffset(0, -3),
                BackgroundColor3 = Color3.fromRGB(245, 245, 250),
                BorderSizePixel = 0,
        }, track)
        addCorner(knob, 7)

        local function applyFromX(absoluteX)
                local left = track.AbsolutePosition.X
                local width = math.max(track.AbsoluteSize.X, 1)
                local alpha = clamp((absoluteX - left) / width, 0, 1)
                local value = math.floor(field.Min + alpha * (field.Max - field.Min) + 0.5)
                CONFIG[field.Key] = value
                Settings.Tuning[field.Key] = value
                valueLabel.Text = tostring(value)
                local pct = clamp((value - field.Min) / (field.Max - field.Min), 0, 1)
                fill.Size = UDim2.fromOffset(pct * trackW, 8)
                knob.Position = UDim2.fromOffset(pct * trackW - 7, -3)
                saveSettings()
        end

        track.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                        activeSlider = { Input = input, Apply = applyFromX }
                        applyFromX(input.Position.X)
                end
        end)

        uiRefs.Sliders[field.Key] = {
                Apply = function()
                        local value = CONFIG[field.Key] or field.Min
                        valueLabel.Text = tostring(value)
                        local pct = clamp((value - field.Min) / (field.Max - field.Min), 0, 1)
                        fill.Size = UDim2.fromOffset(pct * trackW, 8)
                        knob.Position = UDim2.fromOffset(pct * trackW - 7, -3)
                end,
        }
end

local function buildActionButton(parent, order, label, callback)
        local btn = make("TextButton", {
                Size = UDim2.new(1, -8, 0, 32),
                BackgroundColor3 = THEME.Bind,
                Text = label,
                TextColor3 = THEME.Text,
                Font = Enum.Font.GothamBold,
                TextSize = 11,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                LayoutOrder = order,
        }, parent)
        addCorner(btn, 6)
        btn.Activated:Connect(callback)
        return btn
end

function buildUI()
        local vp = getViewport()
        local panelW = clamp(math.floor(vp.X * 0.82), 340, 480)
        local panelH = clamp(math.floor(vp.Y * 0.80), 340, 540)
        local rowW = panelW - 20

        GUI = Instance.new("ScreenGui")
        GUI.Name = "SpideyEngineUI"
        GUI.ResetOnSpawn = false
        GUI.IgnoreGuiInset = true
        GUI.DisplayOrder = 1000

        --// Speed lines FX layer ----------------------------------------
        speedLines = make("Frame", {
                Name = "SpeedLines",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Visible = false,
        }, GUI)
        for i = 1, 8 do
                local side = (i % 2 == 0) and 1 or -1
                local line = make("Frame", {
                        Size = UDim2.fromOffset(2, 90),
                        Position = UDim2.new(side > 0 and 0.98 or 0.02, 0, 0.1 + (i * 0.11) % 0.8, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Rotation = side * 18,
                        BackgroundColor3 = Color3.fromRGB(235, 240, 255),
                        BackgroundTransparency = 0.6,
                        BorderSizePixel = 0,
                }, speedLines)
                addCorner(line, 1)
                table.insert(speedLineParts, line)
        end

        --// Dynamic Insomniac HUD Reticle -------------------------------
        reticleFrame = make("Frame", {
                Name = "SpideyReticle",
                Size = UDim2.fromOffset(22, 22),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                BackgroundTransparency = 1,
                Visible = false,
        }, GUI)
        local reticleCorner = Instance.new("UICorner")
        reticleCorner.CornerRadius = UDim.new(1, 0)
        reticleCorner.Parent = reticleFrame
        reticleStroke = addStroke(reticleFrame, THEME.Cyan, 0.25, 2)

        reticleDot = make("Frame", {
                Size = UDim2.fromOffset(3, 3),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                BackgroundColor3 = THEME.Cyan,
                BorderSizePixel = 0,
        }, reticleFrame)
        addCorner(reticleDot, 2)

        reticleLock = make("Frame", {
                Size = UDim2.fromOffset(34, 34),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                BackgroundTransparency = 1,
                Visible = false,
        }, reticleFrame)
        local lockCorner = Instance.new("UICorner")
        lockCorner.CornerRadius = UDim.new(1, 0)
        lockCorner.Parent = reticleLock
        reticleLockStroke = addStroke(reticleLock, THEME.Yellow, 0.4, 1)

        reticleLabel = make("TextLabel", {
                Size = UDim2.fromOffset(90, 14),
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, 16),
                BackgroundTransparency = 1,
                Text = "",
                TextColor3 = THEME.Cyan,
                Font = Enum.Font.Code,
                TextSize = 9,
        }, reticleFrame)

        --// Compact telemetry HUD widget (opt-in) -----------------------
        hudFrame = make("Frame", {
                Name = "SpideyHUD",
                Size = UDim2.fromOffset(184, 92),
                Position = UDim2.fromOffset(14, 14),
                BackgroundColor3 = THEME.Background,
                BackgroundTransparency = 0.25,
                BorderSizePixel = 0,
                Visible = CONFIG.HUDTelemetry,
        }, GUI)
        addCorner(hudFrame, 8)
        addStroke(hudFrame, THEME.Accent, 0.45, 1)
        hudStateLabel = make("TextLabel", {
                Size = UDim2.new(1, -20, 0, 18),
                Position = UDim2.fromOffset(10, 6),
                BackgroundTransparency = 1,
                Text = "STATE  IDLE",
                TextColor3 = THEME.Text,
                Font = Enum.Font.GothamBold,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
        }, hudFrame)
        hudSpeedLabel = make("TextLabel", {
                Size = UDim2.new(1, -20, 0, 16),
                Position = UDim2.fromOffset(10, 26),
                BackgroundTransparency = 1,
                Text = "SPEED  0 st/s",
                TextColor3 = THEME.Cyan,
                Font = Enum.Font.Code,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
        }, hudFrame)
        hudAltLabel = make("TextLabel", {
                Size = UDim2.new(1, -20, 0, 16),
                Position = UDim2.fromOffset(10, 42),
                BackgroundTransparency = 1,
                Text = "ALT    0 st  |  60 FPS",
                TextColor3 = THEME.SubText,
                Font = Enum.Font.Code,
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Left,
        }, hudFrame)
        local barBg = make("Frame", {
                Size = UDim2.new(1, -20, 0, 8),
                Position = UDim2.fromOffset(10, 64),
                BackgroundColor3 = THEME.Bind,
                BorderSizePixel = 0,
        }, hudFrame)
        addCorner(barBg, 4)
        hudBar = make("Frame", {
                Size = UDim2.fromOffset(0, 8),
                BackgroundColor3 = THEME.Accent,
                BorderSizePixel = 0,
        }, barBg)
        addCorner(hudBar, 4)
        hudBarLabel = make("TextLabel", {
                Size = UDim2.new(1, -20, 0, 12),
                Position = UDim2.fromOffset(10, 76),
                BackgroundTransparency = 1,
                Text = "MOMENTUM",
                TextColor3 = THEME.SubText,
                Font = Enum.Font.Gotham,
                TextSize = 8,
                TextXAlignment = Enum.TextXAlignment.Left,
        }, hudFrame)

        --// Toast notification -----------------------------------------
        local toastLabel = make("TextLabel", {
                Name = "SpideyToast",
                Size = UDim2.fromOffset(clamp(panelW, 300, 440), 28),
                AnchorPoint = Vector2.new(0.5, 1),
                Position = UDim2.new(0.5, 0, 1, -18),
                BackgroundColor3 = THEME.Background,
                BackgroundTransparency = 0.25,
                Text = "",
                TextColor3 = THEME.Yellow,
                Font = Enum.Font.GothamBold,
                TextSize = 11,
                BorderSizePixel = 0,
                Visible = false,
        }, GUI)
        addCorner(toastLabel, 6)
        addStroke(toastLabel, THEME.Yellow, 0.6, 1)
        setToastLabel(toastLabel)

        --// Main panel --------------------------------------------------
        local main = make("Frame", {
                Name = "MainPanel",
                Size = UDim2.fromOffset(panelW, panelH),
                Position = UDim2.new(0.5, -panelW / 2, 0.5, -panelH / 2),
                BackgroundColor3 = THEME.Background,
                BackgroundTransparency = 0.15,
                BorderSizePixel = 0,
                Active = true,
        }, GUI)
        addCorner(main, 10)
        addStroke(main, Color3.fromRGB(110, 115, 145), 0.45, 1)
        uiMain = main

        local header = make("Frame", {
                Name = "Header",
                Size = UDim2.new(1, 0, 0, 42),
                BackgroundColor3 = THEME.Panel,
                BackgroundTransparency = 0.15,
                BorderSizePixel = 0,
                Active = true,
        }, main)
        local headerCorner = Instance.new("UICorner")
        headerCorner.CornerRadius = UDim.new(0, 10)
        headerCorner.Parent = header
        make("Frame", {
                Size = UDim2.new(0, 4, 1, -14),
                Position = UDim2.new(0, 10, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = THEME.Accent,
                BorderSizePixel = 0,
        }, header)
        make("TextLabel", {
                Size = UDim2.new(1, -96, 1, 0),
                Position = UDim2.fromOffset(22, 0),
                BackgroundTransparency = 1,
                Text = "SPIDEY ENGINE  v" .. VERSION,
                TextColor3 = THEME.Text,
                Font = Enum.Font.GothamBlack,
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
        }, header)
        make("TextLabel", {
                Size = UDim2.new(1, -96, 0, 12),
                Position = UDim2.fromOffset(22, 23),
                BackgroundTransparency = 1,
                Text = "INSOMNIAC MOVEMENT SUITE  •  MODULAR BUILD",
                TextColor3 = THEME.SubText,
                Font = Enum.Font.Gotham,
                TextSize = 8,
                TextXAlignment = Enum.TextXAlignment.Left,
        }, header)

        local closeBtn = make("TextButton", {
                Size = UDim2.fromOffset(28, 28),
                Position = UDim2.new(1, -36, 0.5, -14),
                BackgroundColor3 = THEME.Bind,
                Text = "X",
                TextColor3 = THEME.Text,
                Font = Enum.Font.GothamBold,
                TextSize = 13,
                BorderSizePixel = 0,
                AutoButtonColor = false,
        }, header)
        addCorner(closeBtn, 6)
        closeBtn.Activated:Connect(function()
                if panelVisible then togglePanel() end
        end)

        -- Status strip
        local status = make("Frame", {
                Size = UDim2.new(1, 0, 0, 26),
                Position = UDim2.new(0, 0, 0, 42),
                BackgroundColor3 = THEME.Row,
                BackgroundTransparency = 0.45,
                BorderSizePixel = 0,
        }, main)
        stateDot = make("Frame", {
                Size = UDim2.fromOffset(8, 8),
                Position = UDim2.fromOffset(12, 9),
                BackgroundColor3 = THEME.On,
                BorderSizePixel = 0,
        }, status)
        addCorner(stateDot, 4)
        stateText = make("TextLabel", {
                Size = UDim2.new(0.5, -30, 1, 0),
                Position = UDim2.fromOffset(26, 0),
                BackgroundTransparency = 1,
                Text = "IDLE",
                TextColor3 = THEME.Text,
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
        }, status)
        speedText = make("TextLabel", {
                Size = UDim2.new(0.5, -14, 1, 0),
                Position = UDim2.new(0.5, 0, 0, 0),
                BackgroundTransparency = 1,
                Text = "0 st/s  •  RShift",
                TextColor3 = THEME.SubText,
                Font = Enum.Font.Code,
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Right,
        }, status)

        -- Tab bar
        local tabBar = make("Frame", {
                Size = UDim2.new(1, 0, 0, 30),
                Position = UDim2.new(0, 0, 0, 68),
                BackgroundColor3 = THEME.Background,
                BackgroundTransparency = 0.3,
                BorderSizePixel = 0,
        }, main)
        local TABS = { "MOVES", "TUNING", "SETTINGS", "ABOUT" }
        local tabW = panelW / #TABS
        for i, tabName in ipairs(TABS) do
                local tabBtn = make("TextButton", {
                        Size = UDim2.new(0, tabW, 1, -4),
                        Position = UDim2.fromOffset((i - 1) * tabW + 2, 2),
                        BackgroundColor3 = i == 1 and THEME.Accent or THEME.Panel,
                        Text = tabName,
                        TextColor3 = THEME.Text,
                        Font = Enum.Font.GothamBold,
                        TextSize = 10,
                        BorderSizePixel = 0,
                        AutoButtonColor = false,
                }, tabBar)
                addCorner(tabBtn, 5)
                uiRefs.Tabs[tabName] = tabBtn
                tabBtn.Activated:Connect(function()
                        for _, name in ipairs(TABS) do
                                local page = uiRefs.Pages[name]
                                if page then page.Visible = (name == tabName) end
                                uiRefs.Tabs[name].BackgroundColor3 = (name == tabName) and THEME.Accent or THEME.Panel
                        end
                end)
        end

        -- Pages container
        local function newPage(name)
                local scroll = make("ScrollingFrame", {
                        Name = name,
                        Size = UDim2.new(1, -16, 1, -112),
                        Position = UDim2.new(0, 8, 0, 102),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        ScrollBarThickness = 5,
                        ScrollBarImageColor3 = Color3.fromRGB(120, 120, 150),
                        AutomaticCanvasSize = Enum.AutomaticCanvasSize.Y,
                        CanvasSize = UDim2.new(0, 0, 0, 0),
                        Visible = (name == "MOVES"),
                }, main)
                local layout = Instance.new("UIListLayout")
                layout.Padding = UDim.new(0, 4)
                layout.SortOrder = Enum.SortOrder.LayoutOrder
                layout.Parent = scroll
                uiRefs.Pages[name] = scroll
                return scroll
        end

        local movesPage = newPage("MOVES")
        for index, move in ipairs(Moves) do
                buildMoveRow(movesPage, move, index, rowW)
        end

        local tuningPage = newPage("TUNING")
        for i, field in ipairs(TUNING_FIELDS) do
                buildSliderRow(tuningPage, i, field, rowW)
        end
        buildActionButton(tuningPage, 50, "RESET TUNING TO DEFAULTS", function()
                -- Restore factory tuning defaults
                local factory = {
                        RunSpeed = 27, SprintSpeed = 40, SwingThrust = 44, SwingMaxSpeed = 135,
                        LaunchSpeed = 185, GlidingMaxSpeed = 115, DiveTerminalSpeed = 175,
                        SlingMaxSpeed = 250, FOVMax = 110,
                }
                for k, v in pairs(factory) do
                        CONFIG[k] = v
                        Settings.Tuning[k] = v
                end
                syncSettingsFromRuntime()
                refreshUIValues()
                toast("Physics tuning restored")
        end)

        local settingsPage = newPage("SETTINGS")
        local settingToggles = {
                { "Audio Cues",          "Audio",          function(v) CONFIG.AudioEnabled = v end },
                { "Target Reticle (HUD)","Reticle",        function(v) CONFIG.ReticleEnabled = v end },
                { "Telemetry Widget",    "HUD",            function(v) CONFIG.HUDTelemetry = v; if hudFrame then hudFrame.Visible = v end end },
                { "FX & Speed Lines",    "FX",             function(v) CONFIG.FXEnabled = v; CONFIG.SpeedLines = v end },
                { "Camera Shake",        "Shake",          function(v) CONFIG.ShakeEnabled = v end },
                { "Passive Wall Climb",  "PassiveWall",    function(v) Settings.PassiveWall = v end },
                { "Auto-Slide Landings", "AutoSlide",      function(v) Settings.AutoSlide = v end },
                { "Auto-Chain Swing",    "AutoChain",      function(v) CONFIG.AutoChainSwing = v end },
                { "Mobile Buttons",      "MobileButtons",  function(v) mobileEnabled = v; Settings.MobileButtons = v; refreshMobileButtons() end },
                { "Lock Mobile Layout",  "MobileLocked",   function(v) mobileLocked = v; Settings.MobileLocked = v; updateMobileLockVisual() end },
                { "Touch Joystick",      "TouchJoystick",  function(v) Settings.TouchJoystick = v; refreshJoystick() end },
        }
        for i, entry in ipairs(settingToggles) do
                local label, key, callback = entry[1], entry[2], entry[3]
                local initial = (key == "AutoChain") and CONFIG.AutoChainSwing or Settings[key]
                local handle = buildToggleRow(settingsPage, i, label, initial, function(v)
                        Settings[key] = v
                        syncSettingsFromRuntime()
                        callback(v)
                end)
                uiRefs.SettingsToggles = uiRefs.SettingsToggles or {}
                uiRefs.SettingsToggles[key] = handle
        end

        -- Web color presets
        make("TextLabel", {
                Size = UDim2.new(1, -8, 0, 20),
                BackgroundTransparency = 1,
                Text = "WEB COLOR",
                TextColor3 = THEME.SubText,
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 30,
        }, settingsPage)
        for i, preset in ipairs(WEB_PRESETS) do
                local btn = make("TextButton", {
                        Size = UDim2.new(1, -8, 0, 28),
                        BackgroundColor3 = THEME.Bind,
                        Text = preset.Name,
                        TextColor3 = THEME.Text,
                        Font = Enum.Font.GothamBold,
                        TextSize = 10,
                        BorderSizePixel = 0,
                        AutoButtonColor = false,
                        LayoutOrder = 30 + i,
                }, settingsPage)
                addCorner(btn, 5)
                local swatch = make("Frame", {
                        Size = UDim2.fromOffset(14, 14),
                        Position = UDim2.new(0, 10, 0.5, -7),
                        BackgroundColor3 = preset.Color,
                        BorderSizePixel = 0,
                }, btn)
                addCorner(swatch, 7)
                btn.Activated:Connect(function() setWebPreset(preset.Name) end)
                uiRefs.PresetButtons[preset.Name] = btn
        end

        buildActionButton(settingsPage, 50, "RESET ALL KEYBINDS & MOVES", function()
                resetAllKeys()
        end)
        buildActionButton(settingsPage, 51, "SAVE SETTINGS NOW", function()
                syncSettingsFromRuntime()
                toast("Saved to " .. Engine.SettingsFile)
        end)

        local aboutPage = newPage("ABOUT")
        local info = make("TextLabel", {
                Size = UDim2.new(1, -8, 0, 300),
                BackgroundTransparency = 1,
                Text = "SPIDEY ENGINE v" .. VERSION .. "\n"
                        .. "Modular source: src/*.lua\n"
                        .. "Config: " .. Engine.SettingsFile .. "\n\n"
                        .. "CONTROLS\n"
                        .. "E (hold)       Web Swing + auto-chain\n"
                        .. "A/D or Q       Corner Tether while swinging\n"
                        .. "F              Point Launch / Perch\n"
                        .. "Space          Contextual action / Jump\n"
                        .. "R              Dual-Web Slingshot\n"
                        .. "LeftShift      Sprint & Slide\n"
                        .. "Q (air)        Web Wings glide\n"
                        .. "LeftCtrl / C   Steep Air Dive\n"
                        .. "Ctrl + Space   Ground Charge Jump\n"
                        .. "G + WASD       Air Tricks\n"
                        .. "RightShift     Toggle panel\n\n"
                        .. "100% client-side LocalScript. Zero external assets.\n"
                        .. "Settings persist via readfile/writefile when available.\n\n"
                        .. "For educational & private-server use only.",
                TextColor3 = THEME.SubText,
                Font = Enum.Font.Code,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Top,
                TextWrapped = true,
                LayoutOrder = 1,
        }, aboutPage)

        --// Floating red 'S' re-open icon -------------------------------
        local icon = make("TextButton", {
                Name = "SpideyToggleIcon",
                Size = UDim2.fromOffset(50, 50),
                Position = UDim2.new(1, -66, 0.3, 0),
                BackgroundColor3 = THEME.Accent,
                Text = "S",
                TextColor3 = Color3.fromRGB(255, 255, 255),
                Font = Enum.Font.GothamBlack,
                TextSize = 24,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Active = true,
                Visible = false,
        }, GUI)
        addCorner(icon, 25)
        addStroke(icon, Color3.fromRGB(255, 255, 255), 0.35, 2)
        panelIcon = icon

        icon.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                        iconDrag = { Input = input, StartInput = input.Position, StartPos = icon.Position, Moved = false }
                end
        end)
        icon.InputEnded:Connect(function(input)
                if iconDrag and iconDrag.Input == input then
                        if not iconDrag.Moved then togglePanel() end
                        iconDrag = nil
                end
        end)

        header.InputBegan:Connect(function(input)
                if input.Target == closeBtn then return end
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        uiDrag = { Input = input, StartInput = input.Position, StartPos = main.Position }
                end
        end)
        header.InputEnded:Connect(function(input)
                if uiDrag and uiDrag.Input == input then uiDrag = nil end
        end)

        track(UserInputService.InputChanged:Connect(function(input)
                if activeSlider and activeSlider.Input == input then
                        activeSlider.Apply(input.Position.X)
                        return
                end
                if handleMobileDrag(input) then return end
                local delta = input.Position
                if uiDrag and uiDrag.Input == input then
                        local d = delta - uiDrag.StartInput
                        local size = main.Size
                        main.Position = clampGuiPos(UDim2.new(
                                uiDrag.StartPos.X.Scale, uiDrag.StartPos.X.Offset + d.X,
                                uiDrag.StartPos.Y.Scale, uiDrag.StartPos.Y.Offset + d.Y
                        ), size.X.Offset, size.Y.Offset)
                elseif iconDrag and iconDrag.Input == input then
                        local d = delta - iconDrag.StartInput
                        if d.Magnitude > 6 then iconDrag.Moved = true end
                        icon.Position = clampGuiPos(UDim2.new(
                                iconDrag.StartPos.X.Scale, iconDrag.StartPos.X.Offset + d.X,
                                iconDrag.StartPos.Y.Scale, iconDrag.StartPos.Y.Offset + d.Y
                        ), icon.Size.X.Offset, icon.Size.Y.Offset)
                end
        end))

        track(UserInputService.InputEnded:Connect(function(input)
                if activeSlider and activeSlider.Input == input then activeSlider = nil end
                if uiDrag and uiDrag.Input == input then uiDrag = nil end
                if iconDrag and iconDrag.Input == input then iconDrag = nil end
                if mobileDrag and mobileDrag.Input == input then mobileDrag = nil end
        end))

        mountGui(GUI)
        refreshUIValues()
end

function refreshUIValues()
        for index, move in ipairs(Moves) do
                local refs = uiRefs.Toggles[index]
                if refs then
                        refs.Button.BackgroundColor3 = move.Enabled and THEME.On or THEME.Off
                        refs.Knob.Position = UDim2.fromOffset(move.Enabled and 23 or 3, 3)
                end
                local bindBtn = uiRefs.BindButtons[index]
                if bindBtn and captureMove ~= index then
                        bindBtn.Text = move.Key or "AUTO"
                        bindBtn.TextColor3 = THEME.Text
                end
        end
        for _, slider in pairs(uiRefs.Sliders) do
                if slider.Apply then slider.Apply() end
        end
        if uiRefs.SettingsToggles then
                local values = {
                        Audio = Settings.Audio, Reticle = Settings.Reticle, HUD = Settings.HUD,
                        FX = Settings.FX, Shake = Settings.Shake, PassiveWall = Settings.PassiveWall,
                        AutoSlide = Settings.AutoSlide, AutoChain = CONFIG.AutoChainSwing,
                        MobileButtons = Settings.MobileButtons, MobileLocked = Settings.MobileLocked,
                        TouchJoystick = Settings.TouchJoystick,
                }
                for key, handle in pairs(uiRefs.SettingsToggles) do
                        if values[key] ~= nil then handle.Set(values[key]) end
                end
        end
        for name, btn in pairs(uiRefs.PresetButtons) do
                btn.BackgroundColor3 = (name == Settings.WebPreset) and THEME.Accent or THEME.Bind
        end
        if hudFrame then hudFrame.Visible = CONFIG.HUDTelemetry end
end

function updateReticle()
        if not reticleFrame then return end
        if not CONFIG.ReticleEnabled or not Camera or not RootPart then
                reticleFrame.Visible = false
                return
        end
        local hit = Workspace:Raycast(Camera.CFrame.Position, Camera.CFrame.LookVector * CONFIG.ReticleRange, RayParams)
        if not hit or (hit.Position - RootPart.Position).Magnitude < 10 then
                reticleFrame.Visible = false
                return
        end
        local screenPos, onScreen = Camera:WorldToViewportPoint(hit.Position)
        if not onScreen or screenPos.Z <= 0 then
                reticleFrame.Visible = false
                return
        end

        local dist = math.floor((hit.Position - RootPart.Position).Magnitude)
        local kind = "TARGET"
        local color = Color3.fromRGB(220, 225, 240)
        local size = 20
        if hit.Normal.Y > 0.55 then
                kind, color, size = "PERCH", THEME.Yellow, 26
        elseif hit.Position.Y > RootPart.Position.Y + CONFIG.SwingMinHeightDiff then
                kind, color, size = "ANCHOR", THEME.Cyan, 26
        end
        reticleFrame.Visible = true
        reticleFrame.Position = UDim2.fromOffset(screenPos.X, screenPos.Y)
        reticleFrame.Size = UDim2.fromOffset(size, size)
        reticleStroke.Color = color
        reticleDot.BackgroundColor3 = color
        reticleLock.Visible = (kind ~= "TARGET")
        if reticleLockStroke then reticleLockStroke.Color = color end
        reticleLabel.Text = kind .. "  " .. dist .. "m"
        reticleLabel.TextColor3 = color
end

function updateHUD(dt)
        Stats.TimeAccum = Stats.TimeAccum + dt
        Stats.Frames = Stats.Frames + 1
        if Stats.TimeAccum >= 0.5 then
                Stats.FPS = math.floor(Stats.Frames / Stats.TimeAccum)
                Stats.TimeAccum = 0
                Stats.Frames = 0
        end
        if RootPart and RootPart.Parent then
                Stats.Speed = RootPart.AssemblyLinearVelocity.Magnitude
                Stats.Altitude = altitudeAboveGround()
        else
                Stats.Speed = 0
                Stats.Altitude = 0
        end
        Stats.Charge = ChargeJump.Charging and clamp((os.clock() - ChargeJump.StartTime) / CONFIG.ChargeJumpMaxTime, 0, 1) or 0

        if speedText and speedText.Parent then
                speedText.Text = string.format("%d st/s  •  RShift", math.floor(Stats.Speed))
        end
        if stateText and stateText.Parent then
                local st = StateManager.Current
                stateText.Text = string.upper(st)
                local color = THEME.On
                if st == "Swinging" or st == "Gliding" then color = THEME.Cyan
                elseif st == "AirDiving" or st == "PointLaunching" or st == "GapZipping" then color = THEME.Yellow
                elseif st == "SlingshotCharging" or st == "Charging" then color = THEME.Accent
                end
                stateDot.BackgroundColor3 = color
        end
        if CONFIG.HUDTelemetry and hudFrame and hudFrame.Parent then
                hudStateLabel.Text = "STATE  " .. string.upper(StateManager.Current)
                hudSpeedLabel.Text = string.format("SPEED  %d st/s", math.floor(Stats.Speed))
                hudAltLabel.Text = string.format("ALT    %s  |  %d FPS",
                        Stats.Altitude == math.huge and "--" or tostring(math.floor(Stats.Altitude)), Stats.FPS)
                local barPct, barColor, barCaption = clamp(Stats.Speed / 180, 0, 1), THEME.Accent, "MOMENTUM"
                if Sling.Phase == 2 then
                        barPct, barColor, barCaption = Sling.T, THEME.Yellow, "SLING TENSION"
                elseif ChargeJump.Charging then
                        barPct, barColor, barCaption = Stats.Charge, THEME.Accent, "JUMP CHARGE"
                end
                hudBar.Size = UDim2.fromOffset(barPct * 164, 8)
                hudBar.BackgroundColor3 = barColor
                hudBarLabel.Text = barCaption
        end
end

function updateSpeedLines()
        if not speedLines then return end
        if not CONFIG.SpeedLines or Stats.Speed < CONFIG.SpeedLineStart then
                speedLines.Visible = false
                return
        end
        speedLines.Visible = true
        local alpha = clamp((Stats.Speed - CONFIG.SpeedLineStart) / 120, 0.05, 0.45)
        for _, line in ipairs(speedLineParts) do
                line.BackgroundTransparency = 1 - alpha
        end
end

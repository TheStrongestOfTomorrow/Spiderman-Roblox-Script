--======================================================================
-- UI FOUNDATION: theme helpers, responsive viewport, notifications
--======================================================================
uiRefs = { BindButtons = {}, ResetButtons = {}, Toggles = {}, Tabs = {}, Pages = {}, Sliders = {}, PresetButtons = {} }
local toastLabel = nil
local toastUntil = 0

function make(class, props, parent)
        local inst = Instance.new(class)
        for k, v in pairs(props) do
                pcall(function() inst[k] = v end)
        end
        inst.Parent = parent
        return inst
end

function addCorner(inst, radius)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, radius)
        corner.Parent = inst
        return corner
end

function addStroke(inst, color, transparency, thickness)
        local stroke = Instance.new("UIStroke")
        stroke.Color = color or Color3.fromRGB(120, 120, 150)
        stroke.Transparency = transparency or 0.5
        stroke.Thickness = thickness or 1
        stroke.Parent = inst
        return stroke
end

function mountGui(gui)
        local ok = pcall(function()
                local target
                if typeof(gethui) == "function" then
                        target = gethui()
                else
                        target = game:GetService("CoreGui")
                end
                gui.Parent = target
        end)
        if not ok or not gui.Parent then
                gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
        end
end

function getViewport()
        if Camera then return Camera.ViewportSize end
        return Vector2.new(1920, 1080)
end

-- Clamp a scale/offset UDim2 position so a fixed-size frame stays on screen
function clampGuiPos(pos, sizeX, sizeY)
        local vp = getViewport()
        local x = pos.X.Offset + pos.X.Scale * vp.X
        local y = pos.Y.Offset + pos.Y.Scale * vp.Y
        x = clamp(x, 4, math.max(4, vp.X - sizeX - 4))
        y = clamp(y, 4, math.max(4, vp.Y - sizeY - 4))
        return UDim2.fromOffset(x, y)
end

function toast(message, duration)
        if not toastLabel or not toastLabel.Parent then return end
        toastLabel.Text = message
        toastLabel.Visible = true
        toastUntil = os.clock() + (duration or 2.4)
end

function tickToast()
        if toastLabel and toastLabel.Visible and os.clock() > toastUntil then
                toastLabel.Visible = false
        end
end

function setWebPreset(name)
        for _, preset in ipairs(WEB_PRESETS) do
                if preset.Name == name then
                        Settings.WebPreset = name
                        CONFIG.WebColor = preset.Color
                        syncSettingsFromRuntime()
                        if refreshUIValues then refreshUIValues() end
                        toast("Web color: " .. name)
                        return true
                end
        end
        return false
end

function buildToggleRow(parent, order, label, initial, callback)
        local row = make("Frame", {
                Size = UDim2.new(1, -8, 0, 36),
                BackgroundColor3 = THEME.Row,
                BackgroundTransparency = 0.25,
                BorderSizePixel = 0,
                LayoutOrder = order,
        }, parent)
        addCorner(row, 6)

        make("TextLabel", {
                Size = UDim2.new(1, -62, 1, 0),
                Position = UDim2.fromOffset(10, 0),
                BackgroundTransparency = 1,
                Text = label,
                TextColor3 = THEME.Text,
                Font = Enum.Font.GothamBold,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        local state = initial
        local btn = make("TextButton", {
                Size = UDim2.fromOffset(42, 22),
                Position = UDim2.new(1, -52, 0.5, -11),
                BackgroundColor3 = state and THEME.On or THEME.Off,
                Text = "",
                BorderSizePixel = 0,
                AutoButtonColor = false,
        }, row)
        addCorner(btn, 11)
        local knob = make("Frame", {
                Size = UDim2.fromOffset(16, 16),
                Position = UDim2.fromOffset(state and 23 or 3, 3),
                BackgroundColor3 = Color3.fromRGB(245, 245, 250),
                BorderSizePixel = 0,
        }, btn)
        addCorner(knob, 8)

        local function visual()
                btn.BackgroundColor3 = state and THEME.On or THEME.Off
                knob.Position = UDim2.fromOffset(state and 23 or 3, 3)
        end

        btn.Activated:Connect(function()
                state = not state
                visual()
                callback(state)
        end)

        return {
                Row = row,
                Set = function(value)
                        state = value and true or false
                        visual()
                end,
                Get = function() return state end,
        }
end

function setToastLabel(label)
        toastLabel = label
end

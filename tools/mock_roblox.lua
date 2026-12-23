-- Minimal Roblox/Luau runtime mock for smoke-testing the bundled engine.
-- Not a physics simulator: catches runtime errors (nil access, bad calls,
-- undefined globals) across init, input, Heartbeat/RenderStep, and Destroy.

local function makeClass(name, fields, methods)
        local cls = {}
        cls.__index = cls
        for k, v in pairs(fields or {}) do cls[k] = v end
        for k, v in pairs(methods or {}) do cls[k] = v end
        cls.__tostring = function() return name end
        return cls
end

-- Vector3 --
local Vector3 = {}
Vector3.__tostring = function() return "Vector3" end
Vector3.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
Vector3.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
Vector3.__mul = function(a, b)
        if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
        return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end
Vector3.__div = function(a, b) return Vector3.new(a.X / b, a.Y / b, a.Z / b) end
Vector3.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
Vector3.Dot = function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
Vector3.Cross = function(a, b)
        return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end
Vector3.Lerp = function(a, b, t) return a + (b - a) * t end
function Vector3.new(x, y, z)
        return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, Vector3)
end
Vector3.__index = function(self, k)
        if k == "Magnitude" then return math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2) end
        if k == "Unit" then
                local m = math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2)
                return m > 0.0001 and Vector3.new(self.X / m, self.Y / m, self.Z / m) or Vector3.new(0, 0, 0)
        end
        return Vector3[k]
end

-- Vector2 --
local Vector2 = {}
Vector2.__tostring = function() return "Vector2" end
Vector2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
Vector2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
Vector2.__mul = function(a, b) return Vector2.new(a.X * b, a.Y * b) end
Vector2.__div = function(a, b) return Vector2.new(a.X / b, a.Y / b) end
function Vector2.new(x, y)
        return setmetatable({ X = x or 0, Y = y or 0 }, Vector2)
end
Vector2.__index = function(self, k)
        if k == "Magnitude" then return math.sqrt(self.X ^ 2 + self.Y ^ 2) end
        if k == "Unit" then
                local m = math.sqrt(self.X ^ 2 + self.Y ^ 2)
                return m > 0.0001 and Vector2.new(self.X / m, self.Y / m) or Vector2.new(0, 0)
        end
        return Vector2[k]
end

-- CFrame --
local CFrame = {}
CFrame.__index = CFrame
CFrame.__tostring = function() return "CFrame" end
function CFrame.new(pos, lookAt)
        return setmetatable({
                Position = pos and (type(pos) == "table" and pos.X and pos or Vector3.new(0, 0, 0)) or Vector3.new(0, 0, 0),
                LookVector = Vector3.new(0, 0, -1),
                RightVector = Vector3.new(1, 0, 0),
                Rotation = setmetatable({ Position = Vector3.new(0, 0, 0), LookVector = Vector3.new(0, 0, -1), RightVector = Vector3.new(1, 0, 0) }, CFrame),
        }, CFrame)
end
function CFrame.lookAt(pos, target)
        local dir = target - pos
        local look = dir.Magnitude > 0.001 and dir.Unit or Vector3.new(0, 0, -1)
        local cf = CFrame.new(pos)
        cf.LookVector = look
        cf.RightVector = look:Cross(Vector3.new(0, 1, 0)).Magnitude > 0.001 and look:Cross(Vector3.new(0, 1, 0)).Unit or Vector3.new(1, 0, 0)
        return cf
end
function CFrame.Angles() return CFrame.new() end
function CFrame.__mul(a, b)
        if getmetatable(b) == CFrame then
                local res = CFrame.new(a.Position)
                res.LookVector = a.LookVector
                res.RightVector = a.RightVector
                return res
        elseif type(b) == "table" and b.X then
                return a.Position + b
        end
        return a
end
function CFrame:Inverse() return CFrame.new(-self.Position) end
function CFrame:Lerp(other, t) return CFrame.new(self.Position:Lerp(other.Position, t)) end

-- Color3 / UDim / UDim2 / sequences --
local Color3 = {}
Color3.__index = Color3
function Color3.fromRGB(r, g, b)
        return setmetatable({ R = r, G = g, B = b }, Color3)
end
function Color3:Lerp(other, t)
        return Color3.fromRGB(self.R + (other.R - self.R) * t, self.G + (other.G - self.G) * t, self.B + (other.B - self.B) * t)
end

local UDim = {}
function UDim.new(s, o) return { Scale = s or 0, Offset = o or 0 } end

local UDim2 = {}
UDim2.__index = UDim2
local function wrapUDim(v)
        if type(v) == "table" and v.Scale ~= nil then return v end
        return { Scale = 0, Offset = v or 0 }
end
function UDim2.new(xs, xo, ys, yo)
        return setmetatable({ X = wrapUDim(xs), Y = wrapUDim({ Scale = ys, Offset = yo }) }, UDim2)
end
function UDim2.fromOffset(x, y)
        return setmetatable({ X = { Scale = 0, Offset = x or 0 }, Y = { Scale = 0, Offset = y or 0 } }, UDim2)
end
function UDim2.fromScale(x, y)
        return setmetatable({ X = { Scale = x or 0, Offset = 0 }, Y = { Scale = y or 0, Offset = 0 } }, UDim2)
end
-- Fix UDim2.new when first arg is a UDim (Roblox accepts UDim2.new(UDim, UDim))
local oldUDim2New = UDim2.new
function UDim2.new(a, b, c, d)
        if type(a) == "table" and a.Scale ~= nil and type(b) == "table" and b.Scale ~= nil then
                return setmetatable({ X = a, Y = b }, UDim2)
        end
        return oldUDim2New(a, b, c, d)
end

local function sequence(_) return { Values = {} } end
local ColorSequence = { new = sequence }
local NumberSequence = { new = sequence }
local PhysicalProperties = { new = function(...) return { ... } end }
local RaycastParams = {
        new = function()
                return { FilterType = nil, FilterDescendantsInstances = {} }
        end,
}
local TweenInfo = { new = function(...) return { ... } end }

-- Signals --
local Signal = {}
Signal.__index = Signal
function Signal.new()
        return setmetatable({ _handlers = {} }, Signal)
end
function Signal:Connect(fn)
        local conn = { Disconnect = function(self)
                self.Disconnected = true
        end }
        table.insert(self._handlers, { fn = fn, conn = conn })
        return conn
end
function Signal:Fire(...)
        for i = #self._handlers, 1, -1 do
                local entry = self._handlers[i]
                if entry.conn.Disconnected then
                        table.remove(self._handlers, i)
                else
                        local ok, err = pcall(entry.fn, ...)
                        if not ok then error("Signal handler error: " .. tostring(err), 0) end
                end
        end
end

-- Instances --
local Instance = {}
local instances = {}
function Instance.new(className)
        local obj = {
                ClassName = className,
                Name = className,
                Parent = nil,
                _children = {},
                _signals = {},
                IsA = function(self, t) return self.ClassName == t end,
        }
        setmetatable(obj, {
                __index = function(self, key)
                        if key == "AbsolutePosition" then return Vector2.new(0, 0) end
                        if key == "AbsoluteSize" then return Vector2.new(100, 100) end
                        if key == "ViewportSize" then return Vector2.new(1920, 1080) end
                        if key == "GetPropertyChangedSignal" then
                                return function(_, prop)
                                        self._signals["Prop_" .. prop] = self._signals["Prop_" .. prop] or Signal.new()
                                        return self._signals["Prop_" .. prop]
                                end
                        end
                        if self._signals[key] then return self._signals[key] end
                        if key == "Died" or key == "Changed" or key == "Activated"
                                or key == "InputBegan" or key == "InputEnded" or key == "InputChanged"
                                or key == "ChildAdded" then
                                local sig = Signal.new()
                                self._signals[key] = sig
                                return sig
                        end
                        if key == "Destroy" then
                                return function()
                                        if self.Parent and self.Parent._children then
                                                for i, c in ipairs(self.Parent._children) do
                                                        if c == self then table.remove(self.Parent._children, i) break end
                                                end
                                        end
                                        self.Parent = nil
                                end
                        end
                        if key == "FindFirstChild" then
                                return function(_, name, recursive)
                                        for _, c in ipairs(self._children) do
                                                if c.Name == name then return c end
                                                if recursive and c.FindFirstChild then
                                                        local found = c:FindFirstChild(name, true)
                                                        if found then return found end
                                                end
                                        end
                                        return nil
                                end
                        end
                        if key == "FindFirstChildOfClass" then
                                return function(_, cls)
                                        for _, c in ipairs(self._children) do
                                                if c.ClassName == cls then return c end
                                        end
                                        return nil
                                end
                        end
                        if key == "WaitForChild" then
                                return function(_, name)
                                        local found = self:FindFirstChild(name, true)
                                        if not found then error("WaitForChild timeout: " .. name) end
                                        return found
                                end
                        end
                        if key == "GetChildren" then
                                return function() return self._children end
                        end
                        if key == "Play" or key == "ChangeState" then return function() end end
                        if key == "WorldToViewportPoint" then
                                return function(_, pos) return Vector3.new(960 + pos.X, 540 + pos.Y, 10), true end
                        end
                        if key == "Raycast" then return function() return nil end end
                        return nil
                end,
                __newindex = function(self, key, value)
                        if key == "Parent" and type(value) == "table" and value._children then
                                if self.Parent and self.Parent._children then
                                        for i, c in ipairs(self.Parent._children) do
                                                if c == self then table.remove(self.Parent._children, i) break end
                                        end
                                end
                                table.insert(value._children, self)
                        end
                        rawset(self, key, value)
                end,
        })
        instances[obj] = true
        return obj
end
setmetatable(Instance, { __call = function(_, className) return Instance.new(className) end })

-- Enum --
local Enum = { KeyCode = {}, UserInputType = {}, Material = {}, HumanoidRigType = {},
        HumanoidStateType = {}, RenderPriority = { Camera = { Value = 10 } },
        RaycastFilterType = {}, Font = {}, AutomaticCanvasSize = {}, SortOrder = {},
        TextXAlignment = {}, TextYAlignment = {}, TextTruncate = {}, SurfaceType = {},
        PartType = {}, EasingStyle = {}, EasingDirection = {} }
local keyCache = {}
setmetatable(Enum.KeyCode, { __index = function(_, k)
        keyCache[k] = keyCache[k] or { Name = k }
        return keyCache[k]
end })
Enum.UserInputType.Keyboard = "Keyboard"
Enum.UserInputType.Touch = "Touch"
Enum.UserInputType.MouseButton1 = "MouseButton1"
setmetatable(Enum.UserInputType, { __index = function(_, k) return k end })
setmetatable(Enum.Material, { __index = function(_, k) return k end })
setmetatable(Enum.HumanoidRigType, { __index = function(_, k) return k end })
setmetatable(Enum.HumanoidStateType, { __index = function(_, k) return k end })
setmetatable(Enum.Font, { __index = function(_, k) return k end })
setmetatable(Enum.AutomaticCanvasSize, { __index = function(_, k) return k end })
setmetatable(Enum.SortOrder, { __index = function(_, k) return k end })
setmetatable(Enum.TextXAlignment, { __index = function(_, k) return k end })
setmetatable(Enum.TextYAlignment, { __index = function(_, k) return k end })
setmetatable(Enum.TextTruncate, { __index = function(_, k) return k end })
setmetatable(Enum.SurfaceType, { __index = function(_, k) return k end })
setmetatable(Enum.PartType, { __index = function(_, k) return k end })
setmetatable(Enum.EasingStyle, { __index = function(_, k) return k end })
setmetatable(Enum.EasingDirection, { __index = function(_, k) return k end })
Enum.RaycastFilterType.Exclude = "Exclude"

-- Services --
local RunService = {
        Heartbeat = Signal.new(),
        _renderSteps = {},
        BindToRenderStep = function(_, name, priority, fn) RunService._renderSteps[name] = fn end,
        UnbindFromRenderStep = function(_, name) RunService._renderSteps[name] = nil end,
}
local UserInputService = {
        InputBegan = Signal.new(),
        InputEnded = Signal.new(),
        InputChanged = Signal.new(),
}
local player = Instance.new("Player")
player.Name = "MockPlayer"
local character = Instance.new("Model")
character.Name = "MockCharacter"
local humanoid = Instance.new("Humanoid")
humanoid.RigType = Enum.HumanoidRigType.R15
humanoid.WalkSpeed = 16
humanoid.JumpPower = 50
humanoid.UseJumpPower = true
humanoid.Health = 100
humanoid.FloorMaterial = Enum.Material.Air
humanoid.GetState = function() return "Freefall" end
humanoid.Parent = character
local root = Instance.new("Part")
root.Name = "HumanoidRootPart"
root.Position = Vector3.new(0, 50, 0)
root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
root.CFrame = CFrame.new(root.Position)
root.CanCollide = true
root.Parent = character
for _, joint in ipairs({ "RightShoulder", "LeftShoulder", "RightHip", "LeftHip" }) do
        local m = Instance.new("Motor6D")
        m.Name = joint
        m.C0 = CFrame.new()
        m.Parent = character
end
for _, part in ipairs({ "RightHand", "LeftHand", "UpperTorso" }) do
        local p = Instance.new("Part")
        p.Name = part
        p.Anchored = false
        p.Parent = character
end
player.Character = character
player.CharacterAdded = Signal.new()

local camera = Instance.new("Camera")
camera.FieldOfView = 70
camera.CFrame = CFrame.new(Vector3.new(0, 52, 10))
camera.ViewportSize = Vector2.new(1920, 1080)

local Workspace = Instance.new("Workspace")
Workspace.CurrentCamera = camera
Workspace.Gravity = 196.2
Workspace.CharacterAdded = Signal.new()
Workspace.Raycast = function(_, origin, direction)
        if _G.__MOCK.Raycast then
                local hit = _G.__MOCK.Raycast(origin, direction)
                if hit and hit.Distance == nil then hit.Distance = direction.Magnitude end
                return hit
        end
        return nil
end

local playersService = { LocalPlayer = player }
local tweenService = { Create = function(_, obj, info, props) return { Play = function() end } end }
local coreGui = Instance.new("Folder")
coreGui.Name = "CoreGui"
local uiRoot = Instance.new("Folder")
uiRoot.Name = "UI"
player.PlayerGui = uiRoot

local services = {
        Players = playersService,
        RunService = RunService,
        UserInputService = UserInputService,
        Workspace = Workspace,
        TweenService = tweenService,
        CoreGui = coreGui,
}
game = {
        GetService = function(_, name) return services[name] or Instance.new(name) end,
        CoreGui = coreGui,
}

-- Helpers --
local fileStore = {}
task = {
        spawn = function(fn, ...) local ok, err = pcall(fn, ...) if not ok then error(err, 0) end end,
        delay = function(_, fn) _G.__MOCK_DELAYED = _G.__MOCK_DELAYED or {}; table.insert(_G.__MOCK_DELAYED, fn) end,
}
function typeof(v)
        if instances[v] then return "Instance" end
        if type(v) == "table" and v.Disconnect ~= nil then return "RBXScriptConnection" end
        return type(v)
end
function readfile(path) return fileStore[path] end
function writefile(path, content) fileStore[path] = content end
function gethui() return coreGui end

math.clamp = function(v, lo, hi) return math.max(lo, math.min(hi, v)) end

_G.Vector3 = Vector3
_G.Vector2 = Vector2
_G.CFrame = CFrame
_G.Color3 = Color3
_G.UDim = UDim
_G.UDim2 = UDim2
_G.ColorSequence = ColorSequence
_G.NumberSequence = NumberSequence
_G.PhysicalProperties = PhysicalProperties
_G.RaycastParams = RaycastParams
_G.TweenInfo = TweenInfo
_G.Instance = Instance
_G.Enum = Enum
_G.task = task
_G.RunService = RunService
_G.UserInputService = UserInputService
_G.Workspace = Workspace
_G.game = game
_G.typeof = typeof
_G.readfile = readfile
_G.writefile = writefile
_G.gethui = gethui

_G.__MOCK = {
        Character = character,
        Humanoid = humanoid,
        RootPart = root,
        Camera = camera,
        Workspace = Workspace,
        RunService = RunService,
        UserInputService = UserInputService,
        Vector3 = Vector3,
        Vector2 = Vector2,
        CFrame = CFrame,
        FileStore = fileStore,
}

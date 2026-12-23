--======================================================================
-- CONFIGURATION + PERSISTENT SETTINGS (readfile / writefile safe)
--======================================================================
CONFIG = {
        -- [A] Web Swing (true RopeConstraint pendulum)
        SwingMaxDistance   = 360,
        SwingMinHeightDiff = 4,
        SwingSteerAccel    = 46,
        SwingDragXZ        = 0.995,
        SwingRollMaxDeg    = 18,
        SwingRollFactor    = 0.20,
        SwingLaunchSpeed   = 65,
        SwingLiftOff       = 18,
        SwingThrust        = 44,
        SwingMaxSpeed      = 135,
        SwingWReel         = 10,
        SwingSExtend       = 8,
        SwingReleasePop    = 15,
        SwingReleaseBoost  = 1.18,
        AutoChainSwing     = true,   -- holding E re-attaches to the next anchor
        SwingChainDelay    = 0.16,

        -- [B] Point Launch
        LaunchSpeed        = 185,
        LaunchArriveRadius = 5.0,
        LaunchWindow       = 3.0,
        LaunchTimeout      = 3.5,
        LaunchMaxRange     = 320,
        BoostLookSpeed     = 135,
        BoostUpSpeed       = 45,

        -- [C] Tight Gap Zip
        GapShoulderSpacing = 3.5,
        GapMaxClearance    = 10,
        GapZipDuration     = 0.12,
        GapExitBoost       = 28,

        -- [D] Dual-Web Slingshot
        SlingMaxStretch    = 20,
        SlingMaxSpeed      = 250,
        SlingMinT          = 0.45,
        SlingLaunchAngle   = 35,
        SlingTimeout       = 8.0,

        -- [E] Wall systems
        CrawlSpeed         = 15,
        SprintSpeed        = 40,
        WallStickOffset    = 3.0,
        WallDetectDist     = 7.5,
        PassiveWallDist    = 4.8,
        ReattachCooldown   = 0.5,
        WallJumpUp         = 55,
        WallJumpOut        = 25,
        WallJumpLook       = 18,
        LedgeVaultUp       = 24,
        LedgeVaultForward  = 16,
        RunSpeed           = 27,

        -- [F] Air Tricks
        TrickFlipRate      = 14,
        TrickRollRate      = 16,
        TrickMinAltitude   = 14,
        TrickRecoveryTime  = 0.15,

        -- [G] Ground Slide
        SlideMinSpeed      = 40,
        SlideSprintMin     = 18,
        SlideEndSpeed      = 10,
        SlideDecel         = 12,
        SlideDropOffset    = -1.5,

        -- [H] Quick Air Zip
        AirZipSpeed        = 75,
        AirZipPop          = 12,
        AirZipCooldown     = 0.75,

        -- [I] Web Wings (Gliding)
        GlidingMinSpeed    = 45,
        GlidingMaxSpeed    = 115,
        GlidingSinkRate    = 12,
        GlidingSteerRate   = 60,

        -- [J] Steep Air Dive
        DiveGravityMult    = 2.2,
        DiveTerminalSpeed  = 175,
        DiveSwingBonus     = 0.75,
        DiveImpactSpeed    = 85,     -- minimum downward speed for dive-bomb shockwave

        -- [K] Corner Tethering
        CornerTetherDist   = 28,
        CornerWhipForce    = 1.10,
        CornerTetherCD     = 0.85,

        -- [L] Ground Charge Jump
        ChargeJumpMaxTime  = 0.65,
        ChargeJumpHeight   = 78,
        ChargeJumpForward  = 36,

        -- Fail-safes, camera & HUD
        AntiStuckSpeed     = 1.5,
        AntiStuckTime      = 1.2,
        DefaultJumpSpeed   = 50,    -- engine-owned normal jump velocity
        FOVBase            = 70,
        FOVSpeedDivisor    = 220,
        FOVSpeedGain       = 40,
        FOVMax             = 110,
        FOVLerpRate        = 7,      -- exponential framerate-independent lerp
        ShakeEnabled       = true,
        ReticleEnabled     = true,
        ReticleRange       = 280,
        HUDTelemetry       = false,
        SpeedLines         = true,
        SpeedLineStart     = 100,
        FXEnabled          = true,
        WebColor           = Color3.fromRGB(240, 240, 255),
        AudioEnabled       = true,
}

WEB_PRESETS = {
        { Name = "Classic",  Color = Color3.fromRGB(240, 240, 255) },
        { Name = "Crimson",  Color = Color3.fromRGB(230,  55,  65) },
        { Name = "Cobalt",   Color = Color3.fromRGB( 90, 165, 255) },
        { Name = "Gold",     Color = Color3.fromRGB(255, 215,  90) },
        { Name = "Symbiote", Color = Color3.fromRGB(120, 130, 160) },
}

THEME = {
        Background = Color3.fromRGB(16, 17, 24),
        Panel      = Color3.fromRGB(24, 25, 34),
        Row        = Color3.fromRGB(36, 38, 50),
        Text       = Color3.fromRGB(238, 240, 250),
        SubText    = Color3.fromRGB(155, 160, 185),
        Accent     = Color3.fromRGB(215,  38,  48),
        Accent2    = Color3.fromRGB( 45, 120, 225),
        On         = Color3.fromRGB( 55, 200,  95),
        Off        = Color3.fromRGB(210,  65,  70),
        Bind       = Color3.fromRGB( 48,  50,  64),
        Yellow     = Color3.fromRGB(255, 210,  60),
        Cyan       = Color3.fromRGB(100, 220, 255),
}

Settings = {
        Moves          = {},
        Audio          = true,
        Reticle        = true,
        HUD            = false,
        FX             = true,
        Shake          = true,
        PassiveWall    = true,
        AutoSlide      = true,
        MobileButtons  = false,
        MobileLocked   = true,
        TouchJoystick  = false,
        WebPreset      = "Classic",
        Tuning         = {
                RunSpeed          = 27,
                SprintSpeed       = 40,
                SwingThrust       = 44,
                SwingMaxSpeed     = 135,
                LaunchSpeed       = 185,
                GlidingMaxSpeed   = 115,
                DiveTerminalSpeed = 175,
                SlingMaxSpeed     = 250,
                FOVMax            = 110,
        },
}

--// Minimal deterministic Lua-literal serializer (no external libs) -----
local function serializeValue(v, indent)
        indent = indent or ""
        local t = type(v)
        if t == "boolean" then
                return tostring(v)
        elseif t == "number" then
                if v ~= v or v == math.huge or v == -math.huge then return "0" end
                return tostring(v)
        elseif t == "string" then
                return string.format("%q", v)
        elseif t == "table" then
                local keys = {}
                for k in pairs(v) do table.insert(keys, k) end
                table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
                local parts = { "{" }
                for _, k in ipairs(keys) do
                        local keyStr = (type(k) == "string" and k:match("^[A-Za-z_][A-Za-z0-9_]*$"))
                                and (k .. " = ")
                                or ("[" .. serializeValue(k) .. "] = ")
                        table.insert(parts, indent .. "  " .. keyStr .. serializeValue(v[k], indent .. "  ") .. ",")
                end
                table.insert(parts, indent .. "}")
                return table.concat(parts, "\n")
        end
        return "nil"
end

local function mergeDefaults(target, defaults)
        for k, dv in pairs(defaults) do
                if type(dv) == "table" then
                        if type(target[k]) ~= "table" then target[k] = {} end
                        mergeDefaults(target[k], dv)
                elseif type(target[k]) ~= type(dv) then
                        target[k] = dv
                end
        end
        for k in pairs(target) do
                if defaults[k] == nil then target[k] = nil end
        end
end

function loadSettings()
        local loaded = nil
        if typeof(readfile) == "function" then
                local ok, raw = pcall(readfile, Engine.SettingsFile)
                if ok and type(raw) == "string" and #raw > 0 and #raw < 32768 then
                        local ok2, parsed = pcall(function()
                                return loadstring("return " .. raw)()
                        end)
                        if ok2 and type(parsed) == "table" then
                                loaded = parsed
                        end
                end
        end
        if not loaded and type(_G.__SPIDEY_SETTINGS_V4) == "table" then
                loaded = _G.__SPIDEY_SETTINGS_V4
        end
        if type(loaded) == "table" then
                mergeDefaults(Settings, loaded)
        end
        _G.__SPIDEY_SETTINGS_V4 = Settings
end

local saveQueued = false
function saveSettings()
        _G.__SPIDEY_SETTINGS_V4 = Settings
        if typeof(writefile) ~= "function" or saveQueued then return end
        saveQueued = true
        task.delay(0.25, function()
                saveQueued = false
                if Engine.Destroyed then return end
                pcall(function()
                        writefile(Engine.SettingsFile, "return " .. serializeValue(Settings))
                end)
        end)
end

function applySettings()
        local toggles = {
                AudioEnabled   = Settings.Audio,
                ReticleEnabled = Settings.Reticle,
                HUDTelemetry   = Settings.HUD,
                SpeedLines     = Settings.FX,
                FXEnabled      = Settings.FX,
                ShakeEnabled   = Settings.Shake,
                AutoChainSwing = true,
        }
        for k, v in pairs(toggles) do CONFIG[k] = v end

        for k, v in pairs(Settings.Tuning) do
                if type(CONFIG[k]) == "number" and type(v) == "number" then
                        CONFIG[k] = v
                end
        end

        for _, preset in ipairs(WEB_PRESETS) do
                if preset.Name == Settings.WebPreset then
                        CONFIG.WebColor = preset.Color
                        break
                end
        end

        for index, move in ipairs(Moves) do
                local saved = Settings.Moves[tostring(index)]
                if type(saved) == "table" then
                        if type(saved.Enabled) == "boolean" then move.Enabled = saved.Enabled end
                        if type(saved.Key) == "string" or saved.Key == false then
                                if saved.Key == false then
                                        move.Key = nil
                                elseif keyCodeFromName(saved.Key) then
                                        move.Key = saved.Key
                                end
                        end
                end
        end
end

function syncSettingsFromRuntime()
        Settings.Moves = {}
        for index, move in ipairs(Moves) do
                Settings.Moves[tostring(index)] = { Key = move.Key or false, Enabled = move.Enabled }
        end
        Settings.Audio         = CONFIG.AudioEnabled
        Settings.Reticle       = CONFIG.ReticleEnabled
        Settings.HUD           = CONFIG.HUDTelemetry
        Settings.FX            = CONFIG.FXEnabled
        Settings.Shake         = CONFIG.ShakeEnabled
        for k in pairs(Settings.Tuning) do
                if type(CONFIG[k]) == "number" then Settings.Tuning[k] = CONFIG[k] end
        end
        saveSettings()
end

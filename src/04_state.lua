--======================================================================
-- STATE MACHINE, MOVE REGISTRY & INPUT STATE
--======================================================================
local STATE_NAMES = {
        Idle              = "Idle",
        Swinging          = "Swinging",
        PointLaunching    = "PointLaunching",
        GapZipping        = "GapZipping",
        SlingshotCharging = "SlingshotCharging",
        WallCrawling      = "WallCrawling",
        WallSprinting     = "WallSprinting",
        AirTricking       = "AirTricking",
        GroundSliding     = "GroundSliding",
        Gliding           = "Gliding",
        AirDiving         = "AirDiving",
        Charging          = "Charging",
}

StateManager = {
        States = STATE_NAMES,
        Current = STATE_NAMES.Idle,
        ChangedAt = os.clock(),
}

function StateManager.Set(target, force)
        local resolved = STATE_NAMES[target] or target
        if StateManager.Current ~= resolved then
                StateManager.Current = resolved
                StateManager.ChangedAt = os.clock()
        end
        return true
end

function StateManager.Is(st)
        return StateManager.Current == (STATE_NAMES[st] or st)
end

--// Stable numeric move IDs ---------------------------------------------
MOVE_ID = {
        Swing = 1, Launch = 2, GapZip = 3, Sling = 4,
        Sprint = 5, Wall = 6, Tricks = 7, Slide = 8,
        AirZip = 9, Wings = 10, Dive = 11, Charge = 12, Tether = 13,
}

Moves = {
        [MOVE_ID.Swing]  = { Name = "Pendulum Swing",       Short = "SWING",  Default = "E",           Key = "E",           Enabled = true, Desc = "Hold to fire & chain real-anchor web swings" },
        [MOVE_ID.Launch] = { Name = "Point Launch",         Short = "LAUNCH", Default = "F",           Key = "F",           Enabled = true, Desc = "Dual-web zip to reticle; perch & Space boost" },
        [MOVE_ID.GapZip] = { Name = "Tight Gap Zip",        Short = "GAP ZIP",Default = "Space",       Key = "Space",       Enabled = true, Desc = "Contextual Space: blitz through narrow gaps" },
        [MOVE_ID.Sling]  = { Name = "Dual-Web Slingshot",   Short = "SLING",  Default = "R",           Key = "R",           Enabled = true, Desc = "Tap/hold, walk back with S, release to launch" },
        [MOVE_ID.Sprint] = { Name = "Sprint (Ground/Wall)", Short = "SPRINT", Default = "LeftShift",   Key = "LeftShift",   Enabled = true, Desc = "Hold: 27 studs/s ground, 40 studs/s wall" },
        [MOVE_ID.Wall]   = { Name = "Wall Climb (Passive)", Short = "CLIMB",  Default = false,         Key = nil,           Enabled = true, Desc = "Auto-attach: climb, ledge vault & corner wrap" },
        [MOVE_ID.Tricks] = { Name = "Air Tricks",           Short = "TRICK",  Default = "G",           Key = "G",           Enabled = true, Desc = "Hold + WASD: flips & barrel rolls" },
        [MOVE_ID.Slide]  = { Name = "Ground Slide",         Short = "SLIDE",  Default = "LeftShift",   Key = "LeftShift",   Enabled = true, Desc = "Auto on fast landing, or tap while sprinting" },
        [MOVE_ID.AirZip] = { Name = "Quick Air Zip",        Short = "AIR ZIP",Default = "Space",       Key = "Space",       Enabled = true, Desc = "Contextual Space: mid-air forward burst" },
        [MOVE_ID.Wings]  = { Name = "Web Wings (Gliding)",  Short = "WINGS",  Default = "Q",           Key = "Q",           Enabled = true, Desc = "Tap in air: glide with WASD pitch & banking" },
        [MOVE_ID.Dive]   = { Name = "Steep Air Dive",       Short = "DIVE",   Default = "LeftControl", Key = "LeftControl", Enabled = true, Desc = "Hold in air: bullet dive & kinetic swing boost" },
        [MOVE_ID.Charge] = { Name = "Ground Charge Jump",   Short = "CHARGE", Default = "Space",       Key = "Space",       Enabled = true, Desc = "Hold Ctrl + Space on ground, release for rocket leap" },
        [MOVE_ID.Tether] = { Name = "Corner Tethering",     Short = "WHIP",   Default = "Q",           Key = "Q",           Enabled = true, Desc = "While swinging: Q or A/D whips around corners" },
}

InputState = {
        MoveKeys = { W = false, A = false, S = false, D = false },
        Shift = false,
        Ctrl = false,
        SwingHeld = false,
        SlingHeld = false,
        TricksHeld = false,
        DiveHeld = false,
        ChargeHeld = false,
        JoystickX = 0,
        JoystickZ = 0,
        TouchActive = {},
}

Stats = {
        FPS = 60,
        Speed = 0,
        Altitude = 0,
        Tension = 0,
        Charge = 0,
        TimeAccum = 0,
        Frames = 0,
}

MOVE_KEYS_MAP = {
        [Enum.KeyCode.W] = "W", [Enum.KeyCode.Up]    = "W",
        [Enum.KeyCode.A] = "A", [Enum.KeyCode.Left]  = "A",
        [Enum.KeyCode.S] = "S", [Enum.KeyCode.Down]  = "S",
        [Enum.KeyCode.D] = "D", [Enum.KeyCode.Right] = "D",
}

RESERVED_KEYS = {
        RightShift = true,
        Escape = true,
}

function keyName(key)
        return key and key.Name or nil
end

function keyCodeFromName(name)
        if type(name) ~= "string" then return nil end
        return Enum.KeyCode[name] or nil
end

function getMove(id)
        return Moves[id]
end

function isMoveKey(key, id)
        local move = Moves[id]
        return move ~= nil and move.Key ~= nil and keyName(key) == move.Key
end

function getMovesUsingKey(name)
        local out = {}
        for id, move in ipairs(Moves) do
                if move.Key == name then table.insert(out, id) end
        end
        return out
end

function setMoveKey(id, name)
        local move = Moves[id]
        if not move or not move.Default then return false, "Move has no keybind" end
        if name ~= nil and RESERVED_KEYS[name] then
                return false, name .. " is reserved"
        end
        move.Key = name
        syncSettingsFromRuntime()
        if refreshUIValues then refreshUIValues() end
        local shared = getMovesUsingKey(name)
        if #shared > 1 then
                local names = {}
                for _, sid in ipairs(shared) do
                        if sid ~= id then table.insert(names, Moves[sid].Short) end
                end
                return true, "Shared with " .. table.concat(names, ", ")
        end
        return true, nil
end

function resetAllKeys()
        for _, move in ipairs(Moves) do
                move.Key = move.Default or nil
                move.Enabled = true
        end
        Settings.WebPreset = "Classic"
        CONFIG.WebColor = WEB_PRESETS[1].Color
        syncSettingsFromRuntime()
        toast("Factory keybinds & moves restored")
        if refreshUIValues then refreshUIValues() end
end

function getMoveKeyMap()
        return MOVE_KEYS_MAP, RESERVED_KEYS
end

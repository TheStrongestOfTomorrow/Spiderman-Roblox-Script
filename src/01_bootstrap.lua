--[[=====================================================================
        SPIDER-MAN MOVEMENT ENGINE v4.0  •  Modular / Insomniac Suite
        -----------------------------------------------------------------
        Built from src/*.lua via `python3 tools/build.py` -> spidey.lua
        Single self-contained LocalScript chunk. Zero external assets.

        CONTROLS (default, all rebindable in the panel):
          • E (hold)         Web Swing + auto-chaining, 8-ray smart anchor
          • A / D or Q       Corner Tethering while swinging
          • F (tap)          Point Launch / Perch, Space boosts
          • Space            Contextual: charge release > wall jump >
                             swing release > point boost > gap zip >
                             quick air zip > normal jump
          • R (tap/hold)     Dual-Web Slingshot (walk back with S, release)
          • LeftShift        Ground sprint (27) / Wall sprint (40)
          • Q (tap in air)   Web Wings gliding (WASD pitch/bank)
          • LeftControl / C  Steep Air Dive (hold) / Dive-bomb impact
          • LeftControl+Space Ground Charge Jump
          • G (hold)+WASD    Air Tricks
          • Passive          Wall climb, ledge vault & corner transfer
          • RightShift       Toggle control panel
=====================================================================--]]

local VERSION  = "4.0"
local SERVICE  = function(name) return game:GetService(name) end
local Players          = SERVICE("Players")
local RunService       = SERVICE("RunService")
local UserInputService = SERVICE("UserInputService")
local Workspace        = SERVICE("Workspace")
local TweenService     = SERVICE("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera

local RENDER_KEY = "SpideyCamera_v4"

--// Re-execution guard: cleanly destroy any previously injected engine ---
local Engine = {
        Connections = {},
        Destroyed = false,
        OrigFOV = Camera and Camera.FieldOfView or 70,
        OrigJumpPower = nil,
        OrigUseJumpPower = nil,
        SettingsFile = "spidey_engine_v4.cfg",
}
local _prev = _G.__SPIDEY_ENGINE_V4 or _G.__SPIDEY_ENGINE_V3
if typeof(_prev) == "table" and typeof(_prev.Destroy) == "function" then
        pcall(_prev.Destroy, _prev)
end
_G.__SPIDEY_ENGINE_V4 = Engine

local function track(connection)
        if connection then
                table.insert(Engine.Connections, connection)
        end
        return connection
end

--// Forward declarations: every module shares this lexical scope --------
local CONFIG, Settings, THEME, WEB_PRESETS
local Maid, webMaid, lifeMaid, fxMaid, soundMaid
local FXFolder, RayParams, Rig
local Character, Humanoid, RootPart
local sprintActive, stuckTimer
local StateManager, Moves, MOVE_ID, InputState, Stats
local MOVE_KEYS_MAP, RESERVED_KEYS
local Swing, PointLaunch, GapZip, Sling, Wall, Tricks, Slide
local AirZip, Wings, Dive, CornerTether, ChargeJump, Recovery
local GUI, uiRefs, mobileGui, mobileButtons, joystickGui
local mobileEnabled, mobileLocked, captureMove
local reticleFrame, hudFrame, uiMain, panelIcon, speedLines

local clamp, flatVec, unitOr, atan2, safeDestroy, playSound, cameraPulse
local tickShake, updateRayParams, refreshRig, getWebHand
local resetJoints, resetShoulders, resetHips
local getInputVector, getCameraSteer, altitudeAboveGround
local handAttachment, anchorAttachment, createWebBeam, releaseWebs
local webImpactFX, shockwaveFX
local keyName, keyCodeFromName, getMove, isMoveKey, setMoveKey
local getMovesUsingKey, resetAllKeys, getMoveKeyMap
local loadSettings, saveSettings, applySettings, syncSettingsFromRuntime
local fullCleanup, togglePanel, refreshMobileButtons, refreshJoystick
local make, addCorner, addStroke, mountGui, getViewport, clampGuiPos, toast
local buildToggleRow, setToastLabel
local updateMobileLockVisual, handleMobileDrag
local updateReticle, updateHUD, updateSpeedLines, refreshUIValues
local routeKeyDown, releaseAction, finishCapture

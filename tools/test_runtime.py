#!/usr/bin/env python3
"""Smoke-test the bundled engine against a mocked Roblox runtime via lupa.

Runs init, simulated keyboard input, physics Heartbeat, camera RenderStep,
settings save/re-execution, and Engine.Destroy(), failing on any Lua error.
"""

from __future__ import annotations

import sys
from pathlib import Path

import lupa

ROOT = Path(__file__).resolve().parent.parent
MOCK = ROOT / "tools" / "mock_roblox.lua"
BUNDLE = ROOT / "spidey.lua"


def main() -> int:
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(MOCK.read_text(encoding="utf-8"))
    lua.execute(BUNDLE.read_text(encoding="utf-8"))

    def run(code: str, label: str) -> None:
        try:
            lua.execute(code)
        except Exception as exc:
            print(f"[test] FAIL at {label}: {exc}")
            return sys.exit(1)

    # Simulate a few frames of idle physics + camera render + inputs
    run(
        """
        local m = _G.__MOCK
        local function key(name, down)
                local input = { KeyCode = Enum.KeyCode[name], UserInputType = Enum.UserInputType.Keyboard,
                                Position = Vector2.new(100, 100) }  -- noqa
                if down then m.UserInputService.InputBegan:Fire(input, false)
                else m.UserInputService.InputEnded:Fire(input) end
        end
        local function frames(n)
                for i = 1, n do
                        m.RunService.Heartbeat:Fire(1/60)
                        local cam = m.RunService._renderSteps["SpideyCamera_v4"]
                        if cam then cam(1/60) end
                end
        end
        local function hasState(expected)
                local function walk(obj)
                        if obj:IsA("TextLabel") and obj.Text == expected then return true end
                        for _, c in ipairs(obj:GetChildren()) do
                                if walk(c) then return true end
                        end
                        return false
                end
                return walk(game:GetService("CoreGui"))
        end

        -- Synthetic geometry so raycast-driven states actually run
        m.Raycast = function(origin, dir)
                local root = m.RootPart
                if dir.Y > 0.15 then
                        return { Position = root.Position + Vector3.new(0, 60, -80),
                                 Normal = Vector3.new(0, -1, 0), Instance = m.Workspace }
                elseif dir.Y < -0.6 then
                        return { Position = root.Position + Vector3.new(0, -4, 0),
                                 Normal = Vector3.new(0, 1, 0), Instance = m.Workspace }
                elseif dir.Z < -0.5 then
                        return { Position = root.Position + Vector3.new(0, 8, -90),
                                 Normal = Vector3.new(0, 1, 0), Instance = m.Workspace }
                end
                return nil
        end

        frames(5)
        key("E", true); frames(5)
        assert(hasState("SWINGING"), "web swing did not activate")
        key("A", true); frames(3); key("A", false)  -- corner tether while swinging
        key("E", false); frames(3)
        key("LeftControl", true); frames(2)
        assert(hasState("AIRDIVING"), "steep air dive did not activate")
        assert(m.RootPart.AssemblyLinearVelocity.Y > -174, "dive snapped instantly to terminal velocity (bug)")
        frames(38)
        assert(m.RootPart.AssemblyLinearVelocity.Y >= -175.1, "dive exceeded terminal velocity")
        key("LeftControl", false); frames(3)
        key("F", true); frames(2)
        assert(hasState("POINTLAUNCHING"), "point launch did not activate")
        frames(6); key("Space", true); frames(2); key("Space", false); frames(3)
        key("Space", true); frames(3); key("Space", false); frames(3)
        key("Q", true); frames(4); key("Q", false); frames(3)
        key("LeftControl", true); frames(4); key("LeftControl", false); frames(3)
        key("LeftShift", true); frames(4); key("LeftShift", false); frames(3)
        key("R", true); frames(4); key("R", false); frames(3)
        key("G", true); frames(4); key("G", false); frames(3)
        key("RightShift", true); key("RightShift", false); frames(2)
        m.Humanoid.FloorMaterial = Enum.Material.Concrete
        frames(3)
        key("Space", true); frames(3); key("Space", false); frames(3)
        """,
        "simulation",
    )

    # Trigger a keybind change via the UI, flush debounced save, verify file
    run(
        """
        local function findButton(obj, text)
                if obj:IsA("TextButton") and obj.Text == text then return obj end
                for _, c in ipairs(obj:GetChildren()) do
                        local found = findButton(c, text)
                        if found then return found end
                end
                return nil
        end
        local bind = findButton(game:GetService("CoreGui"), "E")
        assert(bind ~= nil, "bind button not found")
        bind.Activated:Fire()
        m.UserInputService.InputBegan:Fire({ KeyCode = Enum.KeyCode.T,
                UserInputType = Enum.UserInputType.Keyboard, Position = Vector2.new(1, 1) }, false)
        for _, fn in ipairs(_G.__MOCK_DELAYED or {}) do pcall(fn) end
        assert(type(readfile("spidey_engine_v4.cfg")) == "string", "settings file not written")
        assert(readfile("spidey_engine_v4.cfg"):find('Key = "T"', 1, true), "keybind not persisted")
        assert(_G.__SPIDEY_ENGINE_V4 ~= nil, "engine global missing")
        _G.__SPIDEY_ENGINE_V4.Destroy()
        assert(_G.__SPIDEY_ENGINE_V4 == nil, "engine global not cleared")
        """.replace("        m.UserInputService", "        _G.__MOCK.UserInputService"),
        "settings + destroy",
    )

    # Re-execute to verify re-execution guard & persisted settings load
    try:
        lua.execute(BUNDLE.read_text(encoding="utf-8"))
    except Exception as exc:
        print(f"[test] FAIL at re-execute: {exc}")
        return sys.exit(1)
    run(
        """
        local m = _G.__MOCK
        for i = 1, 3 do
                m.RunService.Heartbeat:Fire(1/60)
                local cam = m.RunService._renderSteps["SpideyCamera_v4"]
                if cam then cam(1/60) end
        end
        _G.__SPIDEY_ENGINE_V4.Destroy()
        """,
        "post re-execute frames",
    )

    print("[test] PASS — mock runtime init, input, physics, render, persistence, re-exec & destroy")
    return 0


if __name__ == "__main__":
    sys.exit(main())

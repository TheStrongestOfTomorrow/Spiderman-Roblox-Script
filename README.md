# SPIDEY ENGINE v4.0 — Roblox Spider-Man Movement Engine

A complete, self-contained, **client-side** Spider-Man movement engine for Roblox inspired by Insomniac's *Spider-Man* games.

**One bundled LocalScript. Zero server dependencies. Zero RemoteEvents. Zero external assets.** All webs, wings, impact rings and speed lines are procedurally generated `Beam`/`Part` instances, audio uses built-in engine sounds, and every animation is procedural (no Animation IDs). Source code is maintained as clean modules in `src/` and compiled into a single `spidey.lua` bundle.

## Execute (Loadstring)

Paste this into your executor (or `loadstring` from a LocalScript):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/TheStrongestOfTomorrow/Spiderman-Roblox-Script/main/spidey.lua"))()
```

> **Executor caching an older version?** Bust the cache with a version tag:
> ```lua
> loadstring(game:HttpGet("https://raw.githubusercontent.com/TheStrongestOfTomorrow/Spiderman-Roblox-Script/main/spidey.lua?v=4.0"))()
> ```

- The console must print **`[SPIDEY ENGINE v4.0] Loaded`**.
- Press **RightShift** in-game, or tap the floating red **S** icon, to open/close the control panel.
- Re-executing cleanly destroys the previous instance (no duplicate connections or GUIs).
- All state, joints, physical properties, FOV and jump power are restored on death, respawn and unload.
- **Persistence:** keybinds, toggles and tuning sliders are saved to `spidey_engine_v4.cfg` via `readfile`/`writefile` when the executor supports it, with `_G` fallback, so settings survive re-executes and re-joins. Delete that file (or press **RESET ALL KEYBINDS & MOVES**) to restore defaults.

> Legacy path `main/spiderman.lua` is kept as an identical built bundle for existing loadstrings. `dist/spidey.lua` is the build artifact.

## Project Structure

```
.
├── src/                     # Modular Lua sources (load order = numeric prefix)
│   ├── 01_bootstrap.lua     # Banner, services, engine guard, shared scope
│   ├── 02_config.lua        # Physics CONFIG, theme, persistent settings
│   ├── 03_utils.lua         # Maid, math, audio, raycast filter, R15/R6 rig
│   ├── 04_state.lua         # State machine, move registry, input state
│   ├── 05_visuals.lua       # Web beams, anchor attachments, impact FX
│   ├── 06_swing.lua         # Pendulum swing + auto-chaining
│   ├── 07_pointlaunch.lua   # Point Launch + perch & boost
│   ├── 08_gapzip.lua        # Tight Gap Zip
│   ├── 09_sling.lua         # Dual-Web Slingshot
│   ├── 10_wall.lua          # Wall climb / sprint / vault / corner wrap
│   ├── 11_tricks.lua        # Upright recovery + Air Tricks
│   ├── 12_slide.lua         # Zero-friction Ground Slide
│   ├── 13_airzip_wings_dive.lua # Air Zip, Web Wings, Steep Dive
│   ├── 14_corner_charge.lua # Corner Tethering + Charge Jump
│   ├── 15_cleanup.lua       # Global cleanup
│   ├── 16_ui_core.lua       # UI primitives, viewport helpers, toasts
│   ├── 17_ui_mobile.lua     # Responsive touch grid + optional joystick
│   ├── 18_ui_panel.lua      # Tabbed panel, tuning sliders, HUD, reticle
│   ├── 19_input.lua         # Keyboard routing + key capture
│   └── 20_main.lua          # RenderStep, Heartbeat, lifecycle, Destroy
├── dist/spidey.lua          # Generated single-file bundle
├── spidey.lua               # Generated bundle (canonical loadstring target)
├── spiderman.lua            # Generated bundle (legacy loadstring path)
└── tools/
    ├── build.py             # Bundler + Lua syntax check (luaparser)
    ├── mock_roblox.lua      # Minimal Roblox runtime mock
    └── test_runtime.py      # Smoke test via lupa (init → input → physics → destroy)
```

### Build & Test (local development)

```bash
python3 tools/build.py          # compile src/*.lua -> dist/spidey.lua, spidey.lua, spiderman.lua
python3 tools/build.py --check  # verify committed bundles match src/
python3 tools/test_runtime.py   # execute bundle against mock Roblox runtime
```

The bundler concatenates the modules into **one Lua 5.1/Luau-compatible chunk** sharing a single lexical scope — no runtime `require()`, no asset loading, no custom module loader, so `loadstring(game:HttpGet(...))()` works identically in executors and LocalScripts.

## Controls (all keybinds rebindable in the panel)

| # | Move | Default | Mode |
|---|------|---------|------|
| 1 | Web Swing + Auto-Chain | `E` | **Hold** — 8-ray smart anchor search with LOS & sharp-edge scoring, true `RopeConstraint` pendulum; `W` reels in, `S` lowers arc; releasing `E` flings with ×1.18 momentum. Holding `E` chains into the next anchor automatically. |
| 2 | Point Launch | `F` | Tap — dual-web pull to crosshair point, stable perch on arrival; `Space` boosts forward. |
| 3 | Tight Gap Zip | `Space` | Contextual — detects narrow openings with dual-web pull and temporary collision bypass. |
| 4 | Dual-Web Slingshot | `R` | Tap/hold — dual anchor lock; walk back with `S`, webs heat white → gold → red, release to launch. |
| 5 | Sprint (Ground / Wall) | `LeftShift` | **Hold** — 27 studs/s ground, 40 studs/s wall-sprint. |
| 6 | Wall Climb (Passive) | `AUTO` | Run or jump at a wall to stick & climb; automatic Rooftop Ledge Vault and 90° corner transfer; `Space` jumps off. |
| 7 | Air Tricks | `G` | **Hold** + WASD — front/backflips & barrel rolls with R15/R6 tuck poses. |
| 8 | Ground Slide | `LeftShift` | Auto on fast landing (> 40 studs/s) or tap while sprinting; zero-friction superhero slide pose. |
| 9 | Quick Air Zip | `Space` | Contextual — mid-air forward web burst (75 studs/s). |
| 10 | Web Wings (Gliding) | `Q` | Tap in air — underarm web wing membranes, WASD pitch & banking; chains into swings. |
| 11 | Steep Air Dive | `LeftControl` / `C` | **Hold** in air — aerodynamic bullet dive to 175 studs/s, converts kinetic energy into swing speed; dive-bomb impact shockwave. |
| 12 | Ground Charge Jump | `LeftControl` + `Space` | Hold on ground to crouch-charge, release for explosive rocket leap. |
| 13 | Corner Tethering | `Q` or `A`/`D` | While swinging — whip 90° around building corners at full speed. |
| — | Panel Toggle | `RightShift` | Reserved key (cannot be rebound). |

**`Space` priority:** charge release > wall jump-off > swing release-jump > Point Launch boost > Tight Gap Zip > Quick Air Zip > engine-owned normal jump. `Escape` cancels key capture.

## Control Panel (v4.0 Overhaul)

- **Tabbed dark-glass UI** — `MOVES` (per-move toggle, rebind button, RST reset, description), `TUNING` (9 live physics sliders), `SETTINGS` (feature toggles, 5 web color presets, config actions), `ABOUT` (controls & build info).
- **Responsive layout** — panel and touch grid adapt to viewport size; draggable header and floating **S** re-open icon are clamped on-screen on resize.
- **Keybind capture** — shows shared-key notices for contextual binds, blocks reserved keys (`RightShift`, `Escape`), and clears stuck movement/modifier state on capture.
- **Dynamic HUD Reticle v2** — classifies what you're aiming at and changes color/label: cyan **ANCHOR** (swing), gold **PERCH** (Point Launch ledge), white **TARGET**, with expanding lock ring and distance readout.
- **Optional Telemetry Widget** — live state, speed, altitude, FPS and momentum/tension/charge bar.
- **Speed Lines & Impact FX** — velocity-reactive edge lines, web anchor flashes and dive-bomb shockwaves (toggleable).
- **Mobile v4** — responsive 4-column touch grid (draggable when unlocked), optional virtual movement thumbstick, multi-touch-safe release tracking.

## What's New in v4.0

- **Modular `src/` architecture + deterministic bundler** with Lua syntax validation and a mock-runtime smoke test.
- **Persistent settings** via `readfile`/`writefile` (with `_G` fallback).
- **Auto-Chain Web Swing** — holding `E` automatically acquires the next anchor for uninterrupted city traversal.
- **Dive-Bomb Impact** — high-speed dive landings emit a shockwave ring, camera pulse and chain into a slide.
- **Engine-owned jump** — disables Roblox's built-in `JumpPower` while active so contextual `Space` actions never double-jump; restores original jump power on unload.
- **Web color presets** (Classic, Crimson, Cobalt, Gold, Symbiote) and live physics tuning.
- **Touch joystick** and responsive mobile touch grid.
- **Full bug-fix pass** (see below).

### Bugs Fixed

| Bug | Fix |
|-----|-----|
| Steep Air Dive used `math.min(..., -terminal)`, instantly snapping to −175 studs/s | Use `math.max` so gravity accelerates smoothly to the clamp |
| `Tricks.RestoreJoints` lerped `data.C0` toward itself (no-op), leaving limbs stuck in tuck poses | Lerp from current `Motor.C0` toward rest `data.C0` |
| Slingshot phase 1 searched the **same** side twice instead of the opposite anchor | Compute `oppositeSign` from the acquired hand |
| Ground Slide allowed starting from `WallCrawling` without detaching, and used friction `0.7` | Restrict to `Idle` and use a true zero-friction `PhysicalProperties` |
| Slide/respawn could restore `CustomPhysicalProperties` onto the wrong character's `RootPart` | Track `Rig.SavedRoot` + `Rig.SavedPhysProps` and restore on the original part |
| Anti-stuck cleared `Swing.Active` directly, leaving `AutoRotate` off and arms raised | Call `Swing.End(false)` / `PointLaunch.Cancel()` |
| `Camera.FieldOfView` lerp used fixed `0.1` (framerate dependent) and was never restored | Exponential `1 - exp(-rate*dt)` lerp; restore `OrigFOV` on destroy |
| Built-in Roblox Space jump conflicted with Charge Jump / boosts | Engine sets `JumpPower = 0`, provides explicit `engineJump()` fallback, restores original on destroy |
| Hardcoded `C`, `Space`, `Q`, `LeftShift` checks broke after rebinding; `gameProcessed` was bypassed for Space/Q | Unified key-name routing from the move registry; respect `gameProcessed` |
| Key capture leaked held `moveKeys`/modifier flags | Clear input state on capture start/finish |
| `CornerTether` visuals weren't maid-tracked and could compute a zero whip direction | Parent to `webMaid`, safe `unitOr`, keep whip tangent away from wall |
| `Wings.Step` ignored `CONFIG.GlidingSteerRate` and used unflattened `RightVector` | Framerate-independent yaw steering with flattened heading |
| `Wings.End` destroyed only some web instances; `playSound` parented sounds to Workspace | Unified `webMaid` cleanup; sounds parented to `FXFolder` and maid-managed |
| Header drag fired when clicking the X close button | Skip drag when `input.Target == closeBtn` |
| Disabling mobile buttons mid-hold could leave `Shift` stuck | `releaseAllMobile()` before rebuilding and on unlock transitions |
| Camera shake compounded random offsets each frame | Apply offset relative to a stored pre-shake CFrame and undo next frame |
| Respawn `WaitForChild` timeout could leave stale character references | Guard with `pcall` before `refreshRig()` |
| `math.pow` is unavailable in some Luau/Lua runtimes | Use `^` operator |

## Technical Notes

- **100% LocalScript** — all `Beam`, `Attachment`, `Part`, `Sound` and `ScreenGui` instances are client-only in `SpideyFX_Client` / `CoreGui` (with `PlayerGui` fallback).
- Motion is driven by `AssemblyLinearVelocity` / `CFrame` writes on `HumanoidRootPart`; Roblox's client-owned character physics replicates movement to other players natively while web visuals stay local.
- **Zero external assets** — webs are tapered white (or preset-colored) Beams, impact FX are procedural neon parts, sounds are Roblox core sounds (`action_swish`, `action_jump`, `action_footsteps_plastic`).
- `readfile`/`writefile` are optional: environments without filesystem access silently fall back to `_G.__SPIDEY_SETTINGS_V4` and in-memory settings.

## Disclaimer

For educational and private-server use. Using script injectors in games you do not own violates the Roblox Terms of Service — use responsibly in your own projects or in places where scripting is permitted.

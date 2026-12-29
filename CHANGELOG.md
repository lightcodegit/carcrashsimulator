# Changelog

The format is [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and
versions follow [semantic versioning](https://semver.org/). The version number
lives in `project.godot` (`application/config/version`), and the release
workflow refuses to publish a tag that does not match it.

## [Unreleased]

## [v0.2.0] - 2026-12-29

### Fixed
- Launcher: escape single quotes in the APPDATA path passed to the native Windows file/folder pickers, so a quote in the path cannot break out of the PowerShell command and run arbitrary code.
- Launcher: refuse to install a downloaded release archive that is empty or unreadable before unpacking it.
- Materials: guard `stock_paint_color` against a missing car model so a failed `load()` returns white paint instead of crashing at startup.
- Launcher: malformed release tags no longer compare equal to `0.0.0`; non-numeric parts invalidate the tag and sort below real versions.
- Drift: ESP отключается во время умышленного заноса (ручник выше 12 км/ч, затем газ + увод), чтобы занос не срывался движком и машину можно было ехать боком управляемо.
- Gallery: the thumbnail grid used 3 columns in the fixed-width sidebar panel, so the third column ran off the right edge of the panel; show 2 columns so every thumbnail fits.
- HUD: the FPS counter averaged frames over dead time after a pause or while hidden, flashing a garbage low value on restart; the window is reset when the counter is shown again and when its span turns stale.
- HUD: removed the «НИТРО» and «X мс за кадр» captions from the speedometer — the dial now shows speed, revs and nothing else.
- Landing: a high fall no longer counts as an impact — the bump stop now casts its ray 16 m down instead of 2 m, so it engages before the suspension bottoms into the asphalt and the vertical-loss detector never fires on a soft touch-down.
- Ramps: the side skirts (sloped kerbs along the ramp edges) now collide — they were missing from the trimesh collider, so a car entering from the side could slip through the gap between the vertical end wall and the sloped surface and fall through the ramp. `h_ramp_solid` now also shoots side rays to guard the regression.

### Changed
- Project site (GitHub Pages, `gh-pages` branch) refreshed for v0.1.6: current download version, game+launcher archive contents, the live test count, and sections for records/gallery, car mods and the launcher — in English and Russian.
- The unreleased in-game HUD style option was removed before release, together with its setting; the classic HUD layout is the only one that ships. A stale `hud_style` key in an existing `settings.cfg` is ignored by the loader.

### Added

- The speedometer now shows revs under the speed readout — the same
  ground-contact wheel-rpm average the synthesized engine sound follows.
- Car mods can now set more of the car: a default body paint (`paint`, which a
  garage repaint overrides), the paint finish (`paint_metallic` /
  `paint_roughness`), the cornering limit (`lat_accel_cap`) and the engine
  sound pitch (`engine_pitch`, sound only). Every value stays clamped to its
  whitelisted range, and the MODS section now warns that mods are installed at
  your own risk — the same warning opens MODDING.md and is stated in the README.
- Настройка «ПОКАЗЫВАТЬ ЗОНУ УДАРА В ЛОГЕ» (вкладка ОКНО И КАДР): при выключении журнал ударов на HUD показывает только время и скорость, без лоб/борт/крыша/дно/хвост.
- Физика падения: убрана пружинная сила упора подвески, которая выталкивала машину вверх после касания земли и создавала эффект левитации при посадке.
- Машина «Бесконечность»: потолок скорости заменён с бесконечности на очень высокое, но конечное значение (2000 км/ч) — выше ~1500 км/ч физика Godot начинает давать артефакты (турбулентность, вставание на два колеса). Добавлен параметр `lat_accel_cap` (м/с² бокового ускорения в повороте); для «Бесконечности» он поднят до 60.0, чтобы машина лучше поворачивала на скорости.

## [v0.1.6] - 2026-11-20

### Added
- The crash log now names the impact zone — front, rear, side, roof, or
  underbody — next to the speed, so two hits at the same speed no longer look
  identical in the panel. The zone is classified from the point and normal the
  car already reports; no second physics query is made.
- A replay can be exported to AVI from the replay bar. Movie Maker cannot be
  enabled in a running game, so the parent saves the tape and launches a second
  instance of the same executable with `--write-movie`; the child autoplays the
  tape with the HUD hidden and quits on the last frame. The child skips Stats
  and never rewrites the player's settings or last map/car selection.
- Lifetime statistics now keep per-map and per-car buckets (runs, impacts,
  best impact, top speed, distance, time, best lap) and the STATS section shows
  two record tables. Existing v1 files load unchanged and gain buckets as new
  runs happen.
- Car mods: a pack in `user://mods/<folder>/mod.json` adds a car based on a
  shipped body with whitelisted physics overrides and an accent color. The MODS
  section lists loaded packs and rejected files, and a RELOAD button rescans
  without restarting. The loader validates ids, bases, types and size, and
  clamps every number, so a hand-written file cannot inject a resource or a
  property the physics does not expect. See `MODDING.md` for the schema.
- A launcher ships beside the game (`Car Crash Launcher` in the same archive)
  and doubles as a version manager. Its data folder lives in the OS user
  location (`%APPDATA%\Car Crash Launcher` on Windows,
  `~/.local/share/car-crash-launcher` on Linux) — never next to the
  executable — and installed game versions live there under `versions/`. The
  launcher lists the GitHub releases, downloads and unpacks any of them
  (with a per-row progress bar; an offline start degrades to the refresh
  button), removes installed versions from the same list, runs the selected
  version, still starts a game placed next to it or picked
  manually, and opens the shared mods folder. Its settings (language, the
  startup version check, and closing — or not closing — after the game
  starts) persist in the same folder. GAME FOLDER opens the
  launcher's data folder with the installed versions. The launcher is its
  own Godot project (`launcher/`) with its version kept in sync with the game
  by a test; `build` exports both executables into one folder, and the game
  still runs directly without it. New in this release: native Windows file
  and folder dialogs, hotkeys (Enter/Space to play, F5 to refresh, Ctrl+1..4
  for sections, Esc to close), window geometry memory, launch arguments,
  more settings (always-on-top, download notifications, auto-select latest),
  fade-in animations, game-process tracking (status resets when the game
  exits), and a sidebar-based UI matching the game's visual style.

## [v0.1.5] - 2026-11-14

### Fixed
- The impact log in the crash panel is localized again: it hard-coded
  "км/ч" regardless of the UI language, while the rest of the HUD follows
  the catalog.
- Pressing "ПРОШЛЫЙ" in the replay with a tape that does not adopt
  (recorded by another car, or a corrupt file) now tells the player so,
  instead of silently doing nothing while the button is visible.
- The Godot executable is no longer resolved as a .cmd/.bat file on
  Windows: current Node refuses to spawn them without a shell
  (CVE-2024-27980), so a picked .cmd turned into a confusing EINVAL
  instead of launching the editor. Only .exe/.com candidates count now.
- The CI composite smoke action and the release packaging step take the
  platform through an environment variable instead of interpolating it
  into the script body, matching the repository's own rule for
  workflow-dispatch values; the dispatch tag is stripped of newlines
  before it is written to a step output.
- Photo deletion accepts only numbered gallery shots inside the photos
  directory: the prefix-only path check would have permitted a
  `photos/../settings.cfg`-style traversal for any future caller.
- Resizing the window while the game is paused is persisted again: the
  Settings autoload now keeps its geometry debounce running during pause,
  same as Stats and TimeScale.
- Scrubbing the replay backward no longer over-reports the HUD body gauge:
  the dent shift is restored together with the stashed geometry.
- Wiring the car's impact signal twice (audio, vibration, tape recorder) no
  longer double-fires impacts; the effects director shuts its particle
  emitters down safely even when it leaves the tree before being fully
  attached.
- The engine sound no longer stutters while slow-mo is held: the audio
  generator was fed by the time-scaled delta, draining the buffer ~3×
  faster than it was refilled at the 0.3× factor. Samples are now
  requested by real time.
- A best-lap file can be loaded again after being saved: the load cap
  (256 KB) was smaller than what a long honest lap (>~75 s, up to ~430 KB)
  writes, so the record silently vanished on the next session. The cap is
  derived from the recording limit instead.
- Tapes and best-lap records are written atomically (temp file + rename),
  like `settings.cfg` and the garage profile: an interrupted write no
  longer truncates the file in place.
- Adopting a saved tape now rejects tapes recorded by a different car (the
  speed and nitro display used to follow the recorded car, not the current
  one), and the tape validation no longer requires the dead `slip` frame
  key.
- Toggling replay play/pause no longer rebuilds the dent mesh when nothing
  changed (a full rebuild cost ~284 ms at 64 dents); the rebuild now happens
  only after a rewind to the window start.
- Loading a saved tape from inside the replay ("ПРОШЛЫЙ") no longer renders
  a mix of two tapes' dents: the player's applied-dent counter now resets
  when a tape is adopted mid-play.
- Respawn no longer feeds the lap tracker a phantom distance: the tracker
  snapshot was taken before the respawn teleport, so the jump from the crash
  site to the spawn point was counted as driven distance. On the circuit the
  drive back to the line then completed a "lap" with an artificially small
  time, which was saved as the new best-lap record — poisoning the saved
  ghost permanently. The tracker and the ghost now restart after the
  teleport (regression-tested by the new `h_lap_respawn` harness).

### Changed

- The window has a minimum size of 800×450 design pixels (doubled on the large
  UI step): below it the menu panel and the HUD panels read as garbage — the
  OS frame now refuses to shrink past the minimum, and a saved window
  rect smaller than it is clamped up on restore.

## [v0.1.4] - 2026-11-12

### Fixed
- Crossing the lap line no longer stalls the frame for ~2 s (player report).
  Two operations ran synchronously in the physics tick: the best-lap save
  (~100 KB through FileAccess) and the ghost's first appearance, whose
  material combines transparency + emission + double-sided rendering — a
  shader variant no other surface uses, so the first draw compiles it on the
  fly. The save now runs on a background thread, and the ghost renders a few
  frames behind the loading screen to warm up its shader before gameplay.
- The main menu section panel no longer outgrows the window: in the editor's
  embedded panel (745x253 in the report) the panel was cut by the window edge
  with no scroll. The panel height is now capped to the window height, and
  content past the cap is reached by scrolling.
- The UI step no longer doubles inside the editor's embedded panel: the panel
  is measured by its own window height, while a standalone launch still
  measures the screen (a 4K player keeps the large step).

- The game window keeps its frame on Windows 11 machines where it previously
  started borderless (reported in the wild, same window path as issue #9):
  the restore path called `window_set_mode(WINDOWED)` unconditionally —
  including on an already-windowed or OS-maximized window — and that
  redundant restyle is the transition where some setups lost the non-client
  frame. The mode is now touched only when it is actually different, an
  OS-maximized window is left alone, and the borderless / resize-disabled
  flags are explicitly cleared; the decision table is pinned by
  `d_first_launch`.
- The window no longer jumps into the corner on the first launch (issue #9,
  "Смещение окна при первом запуске", Windows 11, two monitors): the
  centering flag was only set when a settings file existed without a window
  section (an upgrade), so a truly fresh profile took the regular path and
  moved the window that Godot had just centered into the top-left corner.
  The flag is now set whenever there is no settings file at all; the live
  window checks stay in h_fullscreen, and d_first_launch pins the flag in
  all three profile states (fresh, upgraded, saved).
- The HUD reads correctly on the large UI step again (issue #10,
  "Скорректировать блоки с информацией", Windows 11): panels doubled with
  the step, but the labels inside stayed in raw pixels — text was squashed
  against the panel edge and the accent rules crossed it. Every inner
  position, the scale bars and the debug overlay now scale with the UI step,
  and `h_hud_layout` runs its geometry checks on a 3200×1800 second pass
  asserting each panel child lands at exactly 2× its step-1 offset, so an
  unscaled element cannot slip through again.
- The OPEN FOLDER action in the gallery stays disabled while `user://photos`
  does not exist: on a fresh profile (no shot ever taken) the action used to
  silently fail.
- Opening the gallery no longer stalls the menu while it decodes thumbnails:
  snapshots are decoded a few per frame instead of all at once, so a folder
  with two dozen shots builds the section in the regular frame budget.
- Capturing a key event without a key code (some media keys emit one) no
  longer sticks: the binding could not survive a restart (the config decoder
  rejects a zero code), so it disappeared silently — the capture now falls
  back to the virtual code and refuses events that have neither.
- Shot files whose name carries no number (a hand-renamed
  `photo_readme.png`) no longer enter the gallery listing: a name without
  `photo_NNNN` parsed as index 0 and jumped to the front as the newest shot.
  Previously shipped but unrecorded here: the gallery count label was
  formatted against a placeholder-less key and silently rendered empty
  (`СНИМКОВ: %d` now carries the argument; `h_i18n` builds the section with
  a photo on disk to catch this class), and the lifetime-stats debounce
  deadline slid on every physics tick, so the periodic save never fired
  during continuous driving — it now arms once.

### Added
- A best-lap timer and a ghost car on the RACE map. The start/finish line is
  detected by proximity to the spawn point after 600+ m of driving; each lap's
  transform-and-wheel recording at 20 Hz is saved to
  `user://bestlap_<map>_<car>.lap` when it beats the previous best. On the
  next run (and every restart), a translucent blue ghost of the same car
  replays the best lap in real time, synced to the player's lap starts —
  pull ahead of it to beat your time. A compact LAP panel under the
  telemetry shows the live and best times on the circuit only.

- Lifetime statistics on a new STATISTICS section in the main menu: runs,
  impacts, best impact, top speed, distance, time in runs and photos taken.
  The numbers accumulate live during every run and are stored in
  `user://stats_v1.json` with the same atomic write as the garage file, so
  they survive restarts.
- A GALLERY section in the main menu: photo-mode and replay snapshots as a
  thumbnail grid (newest first) with delete and open-folder actions — no more
  digging for PNGs in the file manager to see what you shot.
- An accessibility setting on the GENERAL tab of the settings screen. FLASH
  REDUCTION extinguishes the sudden bright bursts (impact and wall-scrape
  sparks) while non-flashing effects like dust and smoke stay on.

## [v0.1.3] - 2026-11-11

### Fixed

- Replay tape parsing is hardened to the same standard as the settings and
  garage files: a 16 MB file size cap, finite numbers everywhere (NaN passed
  the `is float` check and then broke the frame-time binary search in
  `index_at`), dents validated by type and value (a foreign `lp` type was a
  script error inside the typed `apply_impact_local` mid-replay), and frame
  and dent count caps enforced in `adopt_tape` too.
- The nitro gauge on a replay burns from the recorded boost flag
  (`CarRig.replay_hot`, filled by the player) instead of the tank level: by
  the end of a run the tank is almost never empty, so the ring glowed for the
  whole replay as if the boost was active, which the recording never had.
- Factory gamepad bindings answer any pad (`device = -1`) instead of only the
  first one. Godot's event default `device` is 0, so with two gamepads the
  second one could not drive the car on factory bindings while vibration
  still reached it through `pad_index()`.
- A key assignment that conflicts with another action's binding now ends the
  capture cell instead of leaving it in "press a key" mode, where the next
  press silently rebound the action again. Mouse events are no longer
  swallowed by the interceptor: clicking another cell retargets the capture.
- Photo mode numbers a new snapshot after the highest existing `photo_NNNN`
  file instead of the file count, so deleting a middle snapshot no longer
  makes the next shot silently overwrite a newer one (replay snapshots
  already counted this way).
- The pause run summary repaints on a live language switch: it is a composed
  string, not a bound label, and settings — where the language lives — can be
  opened from the pause.

---

## [v0.1.2] - 2026-11-10

### Added

- New **Void** map: an infinite flat plane in all directions with no walls or objects; the floor follows the car on both axes.


### Changed

- The endless strip keeps 6 km of road in play (was 1.8 km): the ribbon- Heavy scenes render more efficiently: endless-strip barriers, lights, and billboards use visibility ranges, and small static city props (benches, bins, picnic tables, fountains, planters) are culled at distance with shadows disabled where appropriate.

  stretches 5.9 km ahead of the car, so the horizon reads as an endless road
  even at 671 km/h — 31 seconds of road ahead. Billboards and light poles
  now line the whole first stretch. The simulation cost stays at 1.4 ms per
  tick and the node count is flat.
- Billboards are now a clean, blank white board: the Kenney "TankCo" road
  advertisement and the game-logo overlay were both removed. `MapKit.kit`
  overrides the panel surface with a plain white material for every billboard
  model on every map, before the per-map material pass so it is not re-tuned.

### Fixed

- The endless grass floor follows the car (issue #5): driving off the strip
  onto the grass no longer reaches the edge of the 40 km slab, where the road
  strip hung over the void and the car fell through. The world boundary grew
  to 400 km to match.
- A replay snapshot taken from the replay bar no longer fails on a fresh
  profile where photo mode was never opened: the `user://photos` folder is
  created before the write (Godot's `save_png` does not create parent dirs).
- A saved replay tape whose frames omit the `nitro`/`hot` keys is now rejected
  by validation instead of crashing the player mid-replay when it reads those
  keys. The frame validator required those keys to be well-formed but not to
  be present at all.
- `ReplayRecorder.frame_at()` on an empty ring returns an empty frame instead
  of indexing `frames[0]` and raising a runtime out-of-bounds error.
- Loading an older, shorter tape from the replay bar no longer leaves the
  near-prop cache stale: `adopt_tape` resets it, so the first frames after
  resuming record the props actually around the car, not the previous
  surroundings (the refresh gate compares against the rewound time).
- Nitro no longer keeps pushing after the tank runs out. While the player held
  the nitro key with the throttle open, an empty tank recharged a hair every
  frame and immediately re-lit the boost (a limit cycle), so the car kept
  accelerating "as if with nitro" forever. The tank now recharges only when the
  boost is not being demanded (key released or off the throttle).
- The speedometer and nitro gauge labels ("KM/H", "NITRO") now translate. They
  were drawn straight onto the gauge with a raw Russian literal, so the language
  switch never repainted them and they stayed Cyrillic in English mode. `h_i18n`
  gains a source scan so custom-drawn UI text cannot bypass the catalog again.

---

## [v0.1.1] - 2026-11-09

### Added

- Loading screen with the animated game emblem on scene switches: starting a
  run and returning to the menu show it until the target scene is ready.
- The chosen car and map persist across returning to the menu and quitting
  the game; the menu restores the card highlight from the last choice.

### Changed

- The language setting now lives in its own GENERAL section on the sound tab
  instead of sitting inside the SOUND section.
- The default frame cap is 60 (was uncapped). On 120–144 Hz monitors the GPU
  no longer renders every refresh, which removes the progressive slowdown
  from thermal throttling on weaker machines. Uncapped is still available in
  the settings.

### Fixed

- Ramp rear walls render double-sided: from behind, ramps looked transparent
  even though the collider stopped the car.
- The Endless map keeps billboards and light poles moving with the road strip,
  so the roadside has scenery along the whole ribbon instead of only the first
  few hundred metres.
- Falls no longer descend like a parachute. The hydro-stop now engages only
  when waiting longer would outrun its braking power (the braking distance to
  the soft-touch speed grew up to the ground clearance); until that moment
  every fall is free fall, and the arrest happens in the last decimetres —
  ramp jumps at any speed and drops off ledges land like real cars.
- Landings and light scrapes no longer count as impacts. The detector is
  two-tier now: 20 km/h of dead HORIZONTAL speed (a wall, a barrier, a real
  scrape) or 54 km/h of dead VERTICAL speed (a suspension-bottoming slam from
  15 m/s and harder — the kind the impact replay exists for). Ordinary
  touchdowns at 7–12 m/s of vertical, which the suspension absorbs, no longer
  dent the car; the player log showed phantom impacts at 97–238 km/h.
- The Endless asphalt no longer flickers: the giant floor's visual top sits
  6 cm below the road plane (the physics drive surface is untouched — flat
  road tiles have no colliders of their own and ride on the floor).
- The endless spawn moved off a tile seam, so rays and wheels at the start
  find the road and not the gap between two colliders.
- F2/F3 yield to the player's own bindings: a key assigned to a game action
  no longer toggles the debug overlay or flips its sections. Each handler
  excludes its own action, otherwise the "owner" is always found and the
  key is dead.
- In photo mode the car is fully frozen: its rig inherited always-process
  from the manager and woke up on pause, so the camera keys (W/A/S/D) turned
  the wheels of the frozen world.
- The photo and replay bars fit their buttons: both panels were shorter than
  the button rows and the buttons hung out of the panel.

---

## [v0.1.0] - 2026-11-08

### Added

- The first public release of the crash sandbox: a car body that crumples with
  dents at the point of impact, five cars from a heavy pickup to the Endless
  car with no speed cap, and seven maps from a test arena to a big city.
- In-run telemetry HUD: speed, peak g-force, dent count and depth, the impact
  log and an on-screen fps counter.
- Impact replay of the last 10 seconds with stepping and playback speed;
  dents are rebuilt from the recorded events, not re-simulated.
- Photo mode: a free camera with zoom, PNG screenshots into `user://photos`.
- Garage: suspension stiffness, dampers, thrust, brakes, grip, the nitro tank
  and body paint; one saved profile per car, written atomically.
- Nitro with a tank, exhaust flame and a gauge ring on the speedometer.
- Sound and vibration: engine, tire squeal, nitro and impacts synthesized by a
  DSP mixer; gamepad rumble on impacts and slides.
- Manual slow-motion, three camera modes (chase, hood, orbit) with wall
  avoidance, tire marks that age on the asphalt.
- Settings: image presets, every graphics option individually, window and
  frame controls, rebinding every action to a key, button or axis with
  modifier support; the interface is English and Russian, switchable on the
  fly.
- Debug overlay (F2/F3) with frame, car, world and log sections.
- English and Russian localization with live switching.

### Changed

- Each build ships as one self-contained file: the `.pck` with all game data is
  embedded into the executable, so there is nothing to keep next to the binary.

### Known issues

- On Windows, closing the game window right after a run with sound can
  terminate the process with a SIGSEGV (~3 of 12 launches on Intel UHD 730).
  The crash happens after the game has already stopped rendering and saving:
  it is a shutdown race between OpenGL resources and the live audio stream in
  the graphics driver, not a defect in game logic. Player progress and
  settings are written before the crash window, so nothing is lost.
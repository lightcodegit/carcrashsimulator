# Car Crash Simulator — security & bug audit

**What this repo does:** a single-player Godot 4.7.2 3D crash sandbox (deformation, replay, photo mode, garage, mods-as-data) plus a standalone launcher that downloads GitHub releases, unpacks ZIPs, and runs the game. Load assumption: one local user on Windows/Linux; no network service, no multiplayer, no server. Code reviewed: launcher/, scripts/, tools/, .github/workflows.

## Must fix

**1. PowerShell command injection via APPDATA in the launcher's native pickers** (`launcher/scripts/launcher.gd:966-997`)
- **What this is:** `_native_folder_picker` and `_native_file_picker` build a PowerShell command string and interpolate `initial`, which is `_data_dir` with backslashes doubled. `_data_dir` comes from `APPDATA` / `USERPROFILE` / `HOME` environment variables (`launcher_core.gd:33-55`).
- **Problem:** the value is placed inside a single-quoted PowerShell string (`$d.SelectedPath = '...'`) with no quote escaping. An APPDATA value containing `'` breaks out of the string, and `#` comments out the rest — e.g. `APPDATA=C:\Users\x';Get-Process;#` runs `Get-Process` in the launcher process. Arbitrary local code execution in the launcher context.
- **Fix:** escape single quotes in `initial` (`'` → `''`) before interpolating, or avoid building PowerShell from a user-controlled path altogether (use Godot's `FileDialog`/`DirectoryDialog` on all platforms).
- **If we skip it:** any path with a single quote breaks the source/file picker; a hostile or misconfigured APPDATA executes code.

**2. No integrity verification of the downloaded release ZIP** (`launcher/scripts/launcher.gd:1105-1147`)
- **What this is:** the launcher fetches a release asset URL from the GitHub API, writes it to `downloads/<tag>.zip`, then `LauncherCore.extract_zip` unpacks it into `versions/<tag>/` and `resolve_command` later runs `OS.create_process` on the extracted exe.
- **Problem:** transport is HTTPS, but there is no checksum or signature verification of the ZIP. A compromised GitHub account/release, or a malicious mirror, ships a ZIP that overwrites arbitrary files (Zip Slip is partially guarded — `".."` and leading `/` are skipped) and the next PLAY runs attacker code.
- **Fix:** verify a SHA-256 (from the release API `assets[].url` with an independently-fetched checksum, or from GitHub's `git blob`/`checksum`) before extraction; fail the install on mismatch.
- **If we skip it:** supply-chain compromise of a release equals code execution on every user who installs that version.

## Should fix

**3. Latent null-load crash in `Materials.stock_paint_color`** (`scripts/core/materials.gd:60-61`)
- **What this is:** `(load(model) as PackedScene).instantiate()` is called for every built-in car model at `VehicleDB` build time (`vehicle_db.gd:74`).
- **Problem:** if `load(model)` returns `null` (missing/mis-imported asset), `.instantiate()` on null raises a script error and aborts paint lookup. `main_menu.gd:265-266` guards the same call, but `stock_paint_color` does not. It only triggers when a shipped asset is absent — still a startup crash with no graceful fallback.
- **Fix:** guard `if (load(model) as PackedScene) == null: return Color.WHITE` before `.instantiate()`.
- **If we skip it:** a missing car glb crashes the game at startup instead of falling back to white paint.

**4. Version-sort miscompare for malformed tags** (`launcher/scripts/launcher_core.gd:149-154`)
- **What this is:** `_tag_parts` does `chunk.to_int()` on each dot-separated chunk. In GDScript, `"abc".to_int()` yields `0`, so tag `v0.1.abc` sorts as `v0.1.0`.
- **Problem:** a malformed (or prerelease) tag from GitHub can compare equal to `v0.1.0` and break "select latest installed" ordering (`installed_versions` sorts with `tag_newer`).
- **Fix:** treat non-numeric chunks as a parse failure and push them to the end, or reject tags that don't match `^\d+(\.\d+)*$` before sorting.
- **If we skip it:** odd tag naming misorders installed versions; cosmetic only for well-formed tags.

## Nice to have

**5. Uncommitted texture reimport change** (`assets/racing/Textures/tankco.png.import`)
- The working tree contains an uncommitted reimport of `tankco.png` (compress/mode 0→2, mipmaps on, VRAM texture, s3tc+etc2 dest files). If committed, it changes shipped texture compression; if left dirty, it confuses `import`/CI about asset state. Decide: commit intentionally or revert.

## Positives (defensively well done, no finding)
- `garage_profiles.gd`: `is_finite` + clamping on every value, 1 MB cap, atomic tmp→rename save, future-version guard.
- `mod_db.gd`: whitelisted params only, `is_finite`, clamping, id charset validation, base must be a built-in, file-size and mod-count caps.
- `photo_gallery.gd`: `delete_photo` canonicalizes with `simplify_path` and requires `photo_NNNN.png` — traversal refused.
- `replay_recorder.gd` `adopt_tape`: version/map/car checks, finiteness, `MAX_SAVED_FRAMES`/`MAX_TAPE_BYTES` caps.
- `video_export.gd` `plan`/`safe_id`: `PackedStringArray` args (no shell), id charset sanitized, fps/resolution clamped.
- `settings.gd` `load_values`: type-checked casts (`_as_bool`/`_as_num`), atomic `.part`→`.old`→target, 1 MB probe cap.
- `InputRouter.gd`: modifier-aware binding compare/encode (`CTRL+F` vs `F`), `_take` copies ctrl/shift/alt/meta.
- CI: actions pinned by commit SHA, `contents: read` / `write`, `persist-credentials: false`, dispatch `tag` passed via env with newline stripping.

## Verdict

Fix 1 and 2 before any release — they are the only paths from attacker-influenced input to code execution. Fix 3 prevents a startup crash on missing assets. 4 is cosmetic. Then decide on 5.

Lean: no line/dependency deletions identified.

Not checked: `.github/actions/setup-godot` and `smoke-build` composite action internals (referenced by CI but not read in depth), the `launcher/` `.godot` cache directory, and the `tests/` harnesses themselves (assumed trusted test code).
# What Smart App Control allows: keep / cut list (2026-12-05)

> **2026-12-05: Route A chosen** (no new exe/dll, no OpenJK build). Notes below about OpenJK builds, our own DLLs or test zips in Downloads are history; see CLAUDE.md and docs/ROUTE-A-WORKAROUNDS.md.

Checked on Marcin's PC (Smoko-wirufka, Windows 11 Pro 10.0.26300).
Labels: **[verified]** = checked on this PC today, **[inferred]** = my reading
of the evidence, not tested, **[needs test]** = must be tried before we build
on it.

## 1. The facts this rests on

| Fact | Status | How |
|---|---|---|
| Smart App Control is **ON** (enforcing) | verified | `HKLM\SYSTEM\CurrentControlSet\Control\CI\Policy` `VerifiedAndReputablePolicyState = 1` (0 = off, 1 = on, 2 = evaluation); `SAC_PreviousState = 2` |
| SAC blocked our own unsigned exe and a locally built DLL | verified | Event log *CodeIntegrity/Operational*, event 3077: `Desktop\UT Millenium\UT Millenium.exe` (2026-11-26, 4 times) and `Godot\...\GodotPlugins.dll` (Oct 2026, 6 times) |
| **Every** Jedi Academy program file is unsigned (`jasp.exe`, `jamp.exe`, `jagamex86.dll`, `OpenAL32.dll`, `EaxMan.dll`, `IFC22.dll`, and the MP DLLs `jamp` unpacks) | verified | `Get-AuthenticodeSignature`: NotSigned |
| The original SP game runs **from a private copy** with SAC on, map loaded, `jagamex86.dll` loaded | verified | Copied `GameData` (exes, DLLs, assets) into a scratch folder, started `jasp.exe +devmap yavin1b`: game window up, level autosave `auto_yavin1b.sav` written (needs the game DLL), no CodeIntegrity events |
| The original MP game runs from a private copy with SAC on; the DLLs it unpacks from the pk3 load too | verified | `jamp.exe +devmap mp/ffa1`: window up, `cgamex86.dll`, `jampgamex86.dll`, `uix86.dll` unpacked and in use, no CodeIntegrity events |
| **New:** the Steam `jasp.exe`/`jamp.exe` refuse to start outside the Steam folder ("Steam Error - Application load error 5:0000065434") unless a `steam_appid.txt` containing `6020` sits next to them | verified | Without the file: error box. With it: game starts. (Steam was running. Not tested with Steam closed.) |
| Why unsigned 2003 files pass: Microsoft's cloud knows these exact files (millions of copies) | inferred | SAC checks cloud reputation first, signature second (Microsoft SAC FAQ, see `docs/SAC-RESEARCH.md`). Anything we compile is a new file the cloud has never seen |
| MP can run game code as **QVM** (bytecode run inside the engine, not by Windows) | verified (exists) / needs test (works with SAC, and a QVM we build) | `jamp.exe` contains `vm_game`, `vm_cgame`, `vm_ui`, `vm/%s.qvm`, "Failed to load dll, looking for qvm." |
| SP **cannot** run QVM: SP game code is only `jagamex86.dll` | verified (strings) | No `qvm`/`vm_game` strings in `jasp.exe` |
| Original SP has these settings: `g_dismemberment`, `g_saberMoreRealistic`, `com_maxfps`, `r_mode`, `r_customwidth/height`, `vid_xpos`, `fs_game`, `logfile`, `writeconfig`, `exec`, and the carry-over player cvars `playersave`, `playerfplvl`, `playerinv`, `playerammo` | verified (names exist) / needs test (behaviour) | strings in `jasp.exe` / `jagamex86.dll` |
| Original SP has **no borderless window** setting (`r_noborder` is an OpenJK addition) | verified (absent) | no such string in `jasp.exe` |
| SP console log: `logfile 2` creates `base\qconsole.log`, but it stayed empty in a 30 s test that ended with a forced close | needs test | maybe only flushed on a normal quit |

## 2. How UT Millenium gets past SAC (for comparison)

- Ships **no exe/dll of its own**: `UT Millenium Launcher.cmd` + PowerShell
  helpers shipped as `.txt` and run with `iex` (`Launcher/`, `Tools/make_dist.sh`).
- Mod code is `UTMillenium.u`, UnrealScript bytecode = data to Windows.
- Runs the **OldUnreal 469e** exe/DLLs, which are **signed** (checked today in
  `Desktop\UT Millenium\UT Millenium Data\Game\System`: valid signature
  "Stijn Volckaert" on all of them, ImageMagick's own on `magick.exe`). One
  file there, `fmod.dll`, is unsigned; whether UT ever loads it was not
  checked.
- The first launcher was an exe and was blocked (commit `368c2ec`; the
  3077 events above).

Jedi Academy has no signed community build. The equivalent here is the
**original unsigned exes** (they pass on reputation) plus **data** (pk3,
menus, scripts, NPC/bot files, cfg) plus **QVM bytecode in MP only**.

## 3. Two routes

**Route A - no new program files (works today).** Original `jasp.exe` /
`jamp.exe` from a private copy + `steam_appid.txt`, `.cmd` launcher, data in
our own pk3, MP game code as QVM. Everything that needs *SP game code* is
cut or redesigned.

**Route B - signed OpenJK.** Every exe and DLL we build is signed
(cheapest found: Certum Open Source Code Signing, about EUR 49, see
`docs/SAC-RESEARCH.md`). Keeps most of the design. Risk: a new signature may
still be blocked until it builds cloud reputation (one unresolved 2026
report). Needs a real test on this PC before any feature work.

The list below is for **Route A**.

## 4. Feature list under Route A

Key idea (inferred): **the menu is in the game, the logic is in the
launcher.** A menu button sets a few `seta` values and quits; the launcher
reads the saved config, rolls the random mission/arena, writes a fresh
config and data pk3, and restarts the game straight into the match. The
game writes its config on quit (verified: `jaconfig.cfg` written in the
test). Cost: a few seconds of reload between menu and match.

### Keep (data / settings / launcher)
| Feature | How | Status |
|---|---|---|
| Find install, private copy, Desktop shortcut | as UT Millenium, plus `steam_appid.txt` (Steam copy) | verified (Steam copy); GOG copy needs test |
| Windows 10/11, fast start, good frame rate | `com_maxfps`, `r_mode -1` + `r_customwidth/height` in our cfg | needs test |
| Frame-rate vs jump height (high priority) | cap `com_maxfps` at the value that gives original physics; we can't change the code | needs test |
| Fullscreen at desktop resolution | `r_fullscreen 1` + custom size. True borderless: **not available** in the original | verified (setting absent) |
| Dismemberment on by default | `g_dismemberment` in our cfg | needs test |
| Random mission + difficulty | launcher picks map from the pool, sets `g_spskill`, starts it | inferred |
| Mission Pool / Arena Pool checkboxes | menu checkboxes = cvars; launcher reads them | needs test |
| Tutorial series yavin1 -> yavin1b -> yavin2 with default character | normal level chain; `g_char_model` etc. in cfg | needs test |
| Single life, no loading | remove Load/Save from our menus, unbind quicksave; death shows the original mission-failed screen | inferred (autosaves still get written) |
| Ally dies / objective failed | original mission-failed screen (not our YOU FAILED design) | verified (exists in game) |
| Bosses and allies never changed | nothing to do | - |
| Cheats off | normal `map` start keeps cheats off | inferred; the custom cheat message is cut |
| Character creator, sabers, extra colors | original SP menus + our menu/data files | needs test |
| Settings, tooltips, credits screen, music, button sounds | `.menu` files, original sounds | inferred |
| Briefing screen with TV static | menu with levelshot, text from launcher-written cvars, animated shader | needs test |
| Secret mission sky | shader override in our pk3 | needs test |
| Stats: missions and arenas cleared, secret unlock after 10 | launcher works out the result after each run (MP: `games.log`; SP: console log or a cvar saved on quit) | needs test (SP log was empty in the first try) |
| Saber + Force Jump maxed, other powers 1, bought levels and guns | launcher writes the carry-over cvars (`playerfplvl`, `playerinv`, `playerammo`) before the map starts | needs test (biggest open question for the Shop) |

### Redesign (possible only in a smaller form)
| Feature | What's possible | Status |
|---|---|---|
| **Random enemies per spawn** (soldiers, 10-20% Force users, max 2 per group) | (a) per run, override whole NPC types in our pk3 (all troopers of one type change together); or (b) the launcher edits the enemy list inside a local copy of the map file on the player's PC (stays on their PC, never shared). (b) keeps the per-spawn rules | needs test; (b) is the heavier job |
| **Shop / Credits** | buying can't happen inside the original menus (no arithmetic); do it in the launcher window, or as fixed "bundles" chosen in a menu and charged by the launcher | inferred |
| **Money from kills** | MP: counted from `games.log` after the match. SP: only if the console log shows kills | MP inferred, SP needs test |
| **Kill stats by type** (Force users / soldiers / droids) | MP via `games.log` + bot names; SP as above | MP inferred, SP needs test |
| **Portrait main menu** | menus are drawn on a 640x480 canvas stretched to the window, so portrait would look squashed. Proposal: 4:3 window menu | needs test (inferred: ugly) |
| **Mission/Arena end screen** | a menu with a 3D character item and an animation, no slow motion, no orbiting camera | needs test |
| **Widescreen HUD fix** | `hud.menu` positions for one fixed aspect ratio only | needs test |
| **Realistic Lightsabers** | only the original `g_saberMoreRealistic` setting; no one-hit kill, no x20 rules | needs test |
| **Secret Sith Rosh** | Rosh as enemy via our NPC file + map-entity edit, red saber, existing twins script if reusable | needs test |
| **Free Arena / Duel Arena** | **MP, not SP**: FFA/Duel maps, bots from our bot files (Jedi/Sith models, sabers only via `g_weaponDisable`), `fraglimit`. Lives, waves, player-only win, top-left counters, money pop-up -> our own `game.qvm` / `cgame.qvm` | native parts inferred; QVM needs test |

### Cut (needs new SP program code, impossible without Route B)
- Kill credit rules in SP (environment kills, ally kills not counted).
- Custom cheat message.
- Automatic "Skip Cutscenes" (manual skip by key still works).
- Rosh's grab-and-throw and Tavion's scepter attacks for Sith Rosh.
- Pushing enemies away from cliffs at spawn.
- Slow-motion finish and orbiting camera on the end screen.
- In-mission money pop-up and counters in **SP** (possible in MP arenas via QVM).
- SP arenas with waves (the 2026-12-04 decision "arenas in SP first" would
  flip to "arenas in MP").
- Borderless window.

## 5. Next tests, in order
1. Compile a tiny MP `game.qvm` (e.g. prints a message on kill) and run it
   with original `jamp.exe` + SAC on (`+set vm_game 2`).
2. SP carry-over cvars: start a map with `playerfplvl` / `playerinv` set by
   our cfg; do Force levels and weapons change?
3. SP console log: does `logfile 2` write kills / mission end on a normal quit?
4. Menu -> quit -> launcher -> restart loop: time it.
5. Portrait vs 4:3 menu: one screenshot each.
6. GOG copy (no Steam check expected).

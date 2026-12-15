# Godot start window (test build, 2026-12-15)

**Status: test build for Ania. Not the shipped launcher.** Whether this fits Route A ("no new exe")
is Ania's call after her test.

## Idea
Windows (Smart App Control ON) runs a program only if Microsoft's cloud knows it or it is signed by a
trusted company. Our own exe files are blocked. Godot's official **editor** program is signed
(Prehensile Tales B.V., Certum CA); Godot's export templates (normal exported games) are **not**.
So we ship the official signed editor program, unchanged, renamed `Jedi Millenium.exe`, plus our
start window as `Jedi Millenium.pck` (data). Godot loads `<exe name>.pck` from its own folder by
itself (core/config/project_settings.cpp, `_setup`), so a double-click runs our window, not the editor.

## What the window does (Launcher/godot/main.gd)
1. Borderless 960x540 window, no Godot logo (`boot_splash/show_image=false`). Picture: a level picture
   (`levelshots/yavin2`) read at run time from the player's own `assets*.pk3` (path from
   `Jedi Millenium Data/Game/japath.txt`, or common Steam folders on first start). No game art shipped.
   No install found yet: black background with the title.
2. First start only: Windows' own PowerShell runs `Unblock-File` on our folder (removes the
   "downloaded from the internet" mark), then writes `Jedi Millenium Data/unblocked.ok`.
   Goal: no "tick Unblock on the zip" step.
3. Starts `Jedi Millenium Launcher.cmd` (unchanged) in its own console, waits 2 s, closes.
   Sets `JM_ENTRY` / `JM_LNKNAME` so `shortcut.ps1` makes "Jedi Millenium (Godot test)" pointing at the exe.

## Build
`Tools/make_godot_test.ps1` = `make_dist.ps1` + Godot 4.8 editor (downloaded, SHA-512 checked) +
packed window (`--export-pack`, no export templates needed) + Godot LICENSE/COPYRIGHT
→ `Jedi Millenium Godot Test` folder and `Jedi-Millenium-Godot-Test.zip` (~73 MB; the exe is 160 MB unzipped).

## Tested
- 2026-12-15 on Smoko-wirufka, SAC ON: the official signed editor exe with the internet mark ran a
  tiny project and started Notepad; no CodeIntegrity events. A `.lnk` to it was blocked while the exe
  still had the internet mark ("Dangerous file extension from the Internet"); fine after Unblock-File.
- 2026-12-15 on Linux (Godot 4.8 Linux build, same pck): renamed exe auto-loads the pck, the picture
  is read from a test pk3, the window shows no Godot logo (frame captures checked), the flow runs.
- **Not tested:** the zip on Windows (download → unzip → double-click), the Unblock step, the .cmd
  started from Godot, the shortcut, the real Jedi Academy picture.

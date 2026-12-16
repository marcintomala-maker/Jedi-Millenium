# Godot start window (main build since 2026-12-15)

**Status: the shipped launcher** (Ania 2026-12-15: "We go Godot if it fixes the Smart App problem";
it removes the "Unblock the zip" step). `Tools/make_dist.ps1` builds it; `-NoGodot` builds the old
plain .cmd version.

Window icon: Jedi Academy's lightsaber icon, extracted once from the private copy's `jasp.exe`
(System.Drawing, 32x32) to `Jedi Millennium Data/Game/jm_icon.png`. The exe's own icon in File
Explorer stays Godot's (changing it breaks the signature).

## Idea
Windows (Smart App Control ON) runs a program only if Microsoft's cloud knows it or it is signed by a
trusted company. Our own exe files are blocked. Godot's official **editor** program is signed
(Prehensile Tales B.V., Certum CA); Godot's export templates (normal exported games) are **not**.
So we ship the official signed editor program, unchanged, renamed `Jedi Millennium.exe`, plus our
start window as `Jedi Millennium.pck` (data). Godot loads `<exe name>.pck` from its own folder by
itself (core/config/project_settings.cpp, `_setup`), so a double-click runs our window, not the editor.

## What the window does (Launcher/godot/main.gd)
1. Borderless 960x540 window, no Godot logo (`boot_splash/show_image=false`). Picture: a level picture
   (`levelshots/yavin2`) read at run time from the player's own `assets*.pk3` (path from
   `Jedi Millennium Data/Game/japath.txt`, or common Steam folders on first start). No game art shipped.
   No install found yet: black background with the title.
2. First start only: Windows' own PowerShell runs `Unblock-File` on our folder (removes the
   "downloaded from the internet" mark), then writes `Jedi Millennium Data/unblocked.ok`.
   Goal: no "tick Unblock on the zip" step. Same step hides `Jedi Millennium.pck` (the zip already
   unpacks it hidden with Windows' Extract All; this covers other unzip tools).
3. Starts `Jedi Millennium Data\Jedi Millennium Launcher.cmd` in its own console, waits 2 s, closes.
   (Since 2026-12-16 the .cmd sits in the Data folder: players see only `Jedi Millennium` and
   README.txt. The .pck can't move: Godot only looks for `<exe name>.pck` next to the exe or in the
   current folder, before any setting is read.)
   Sets `JM_ENTRY` / `JM_LNKNAME` so `shortcut.ps1` makes the "Jedi Millennium" shortcut pointing at the exe.

## Build
`Tools/make_dist.ps1` (default) = the player folder + Godot 4.8 editor (downloaded, SHA-512 checked) +
packed window (`--export-pack`, no export templates needed) + Godot LICENSE/COPYRIGHT
→ `Jedi Millennium` folder and `Jedi-Millennium.zip` (~73 MB; the exe is 160 MB unzipped).

## Tested
- 2026-12-15 on Smoko-wirufka, SAC ON: the official signed editor exe with the internet mark ran a
  tiny project and started Notepad; no CodeIntegrity events. A `.lnk` to it was blocked while the exe
  still had the internet mark ("Dangerous file extension from the Internet"); fine after Unblock-File.
- 2026-12-15 on Linux (Godot 4.8 Linux build, same pck): renamed exe auto-loads the pck, the picture
  is read from a test pk3, the window shows no Godot logo (frame captures checked), the flow runs.
- 2026-12-15, Ania's PC, SAC ON: browser-downloaded zip (ZoneId=3), not unblocked by hand: start
  window, internet mark removed by the window, setup, menu, Free Arena, Duel Arena and a Mission all
  ran; CodeIntegrity log empty. Not tested: a friend's PC; the window icon (added after that test).

# Lessons learned (UT Millenium, Nov-Dec 2026)

Hard-won facts from building UT Millenium on Marcin's Windows 11 PC. Read before
starting any feature in either project.

## Windows 11
- **Smart App Control (SAC) is ON** on the target PC. It blocked our own unsigned
  `.exe` outright ("Funkcja inteligentna kontrola zablokowała aplikację").
  Never ship an unsigned launcher exe. What works: a `.cmd` launcher plus
  PowerShell scripts shipped as `.txt` and run with `iex (Get-Content -Raw ...)`.
- Scripts only get blocked when they carry Mark of the Web (downloaded files).
  Windows' own unzip copies the mark onto every file inside, so an unzipped
  download's `.cmd` is blocked (UT Millenium, 2026-12-09). No script can fix
  this (Windows blocks it before any code runs). Fix: tick "Unblock" in the
  zip's Properties before unzipping; the box only shows when the mark is
  there. Files written by Claude's bridge (device_commit_files) have no mark.
- Jedi Millennium 2026-12-15: an unsigned original game file that passed SAC
  for weeks (uix86.dll) was suddenly blocked (saved "not trusted" verdict, no
  online check). Don't rely on reputation of unsigned files: multiplayer code
  runs as QVMs (game, cgame, ui).
- Godot's signed editor program (renamed, unchanged) runs from a downloaded,
  marked zip with SAC ON and can remove the mark from our folder with
  Unblock-File via Windows' PowerShell (verified 2026-12-15). Godot's export
  templates are NOT signed.
- With SAC ON, SmartScreen's "Windows protected your PC > Run anyway" box is
  switched off, and SAC's own block has no override (Eric Lawrence, Apr 2026;
  Microsoft SAC FAQ). Never tell players to click "Run anyway".
- PowerShell may run in **Constrained Language Mode**: no `Add-Type`, no
  `ArrayList`, no arbitrary .NET. Use cmdlets, `curl.exe`, `tar.exe`,
  `robocopy`, `certutil -hashfile ... SHA256`.
- A `.cmd` can't have its own icon. A Desktop `.lnk` shortcut can
  (WScript.Shell COM, wrapped in try/catch; it may be refused).
- `set /p` + ANSI escapes (`ESC[1G`, `ESC[93m`) work for colored, in-place
  console output. Sub-second waits: `ping -n 1 -w 250 192.0.2.1` with a 1 s
  fallback when there's no network.
- The launcher console window should show progress and close itself when the
  game's main menu is up (watch the game log; the game must flush its log,
  e.g. UT's `-forcelogflush`).

## The player's game install
- Never modify it. Build a private copy next to the launcher; read the
  original only.
- Find it via Steam (uninstall registry key `Steam App <id>`, `SteamPath`,
  `libraryfolders.vdf`), GOG registry keys, then common folders on drives C-H.
  Always show the path and ask Y/N (gold prompt), with drag-and-drop fallback.
- Old CD checks: the Steam version has no disc (UT needed `CdPath=`).
- Community patch: download once from its official release, check SHA256,
  reuse a copy from Downloads, skip the download if the install already has it.
  Explain what it is and who made it, also on the "no internet" screen.

## Windows & cursor
- Switching window modes (fullscreen match <-> small menu window) left
  Windows' cursor hidden. Fix that held: draw our own cursor in menus.
- Window-mode switches need the desktop resolution; measure it at every start.
- The engine's own log window must not pop up.

## Delivery
- Every change: build -> test -> Desktop folder + Desktop zip -> push.
- The bridge to the PC once delivered a stale file: after writing, stage the
  files back and compare md5 with the build.
- Big files: the bridge copies <= 400 MB per file and sometimes times out.
  Use split zips (~300 MB parts) and stage one part per call; retry once.

## Testing
- Linux build of the game + Xvfb + software OpenGL + scripted clicks/keys +
  screenshots catches most UI/logic bugs. Restart Xvfb if it dies.
- Test configs persist between runs (a leftover spectator option once broke a
  test). Reset test ini values you changed.
- Windows-only parts (launcher, SAC, real cursor, sound) can't be tested here:
  say so explicitly every time.

## Working with Marcin
- Truth Mode always: say what was tested and how, what wasn't, and what's
  uncertain. Never guess silently.
- Only the game's own art and sounds. Never AI-generated assets.
- Casual-player language in every message the player sees.
- He tests on his PC and reports; small batches, delivered often.

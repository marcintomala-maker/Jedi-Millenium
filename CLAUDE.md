# Jedi Millennium - instructions for Claude

This file and the docs it names are the source of truth for the project.
Keep them current: when something is decided or learned, write it here or in
the right doc in the same session.

## Truth Mode (always)
- Never claim something works unless you tested it. Say exactly what was
  tested, how, and what was not (e.g. "Windows-only, untested").
- Say "I don't know" / "I can't check this" instead of guessing. Look facts up
  and name the source.
- Report problems, limits and risks as soon as they show up, plainly.

## The project
Instant-play front end for Star Wars Jedi Knight: Jedi Academy (Steam app 6020,
also GOG), by Marcin Tomala. Free to share with friends.
- Read before working: `DECISIONS.md` (newest first; it overrides the design),
  `docs/DESIGN.md` (the original design), `docs/ROUTE-A-WORKAROUNDS.md` (how
  each feature is built without new program files), `docs/FEASIBILITY.md`
  (facts about the game), `docs/ENEMIES.md`, `docs/LESSONS.md` (pitfalls from
  UT Millenium) and `docs/DELIVERY.md`.
- **Route A (chosen 2026-12-05): no new exe or dll files of our own.**
  Exception (Ania, 2026-12-15): Godot's official, signed program, shipped
  unchanged as `Jedi Millennium.exe`, runs our start window (`Launcher/godot`,
  shipped as `Jedi Millennium.pck`, data). Never edit that exe (icon, name
  resources): it would lose its signature and Smart App Control would block
  it. See `docs/GODOT-LAUNCHER.md`. Windows 11 Smart
  App Control (SAC) blocks new unsigned programs (tested). We use the game's
  original `jasp.exe` / `jamp.exe` and DLLs from the player's install, plus
  our own data: a `.cmd` launcher, PowerShell text files (run through `iex`,
  as in UT Millenium), game data packs, level scripts compiled by
  `Tools/ibi_compile.ps1`, and later multiplayer rules as QVM bytecode.
  No OpenJK engine, no rebuilt engine. (The multiplayer rules QVM is built from OpenJK's 2013 *game code*, see Rules/ and DECISIONS.md.)
- Never redistribute original game files (no `assets*.pk3`, no game exes/DLLs,
  no extracted art or sounds in the repo or zip). The launcher reads the
  player's own install, untouched, and makes a small private copy of the
  program files on the player's PC.
- Only Jedi Academy's own art, models, animations and sounds. Never
  AI-generated images or sounds.
- Target: Windows 11 with Smart App Control ON. Anything new that runs on
  Windows must be checked against SAC first.
- Player-facing text: plain, casual-player language, no jargon.
- Don't change the player's game install. Ask before anything irreversible.

## Working (Marcin's PC)
- Jedi Academy: `C:\Steam\steamapps\common\Jedi Academy\GameData`.
- Repo: github.com/marcintomala-maker/Jedi-Millennium, local copy `C:\Users\marci\Documents\GitHub\Jedi-Millenium` (old spelling kept for GitHub Desktop). git is GitHub
  Desktop's bundled git (no command-line push login): commit from the shell,
  push with GitHub Desktop's Push button, check with `git ls-remote`.
- Build the player folder with `Tools/make_dist.ps1` (default: Desktop).
- Automate everything. Ask short and simple for any permission; "y" from
  Marcin means yes (push, merge, read repos, control the computer).
- Build step by step. At the end of each step, report; "Y" from Marcin also
  means "continue with the next production step".
- The shared zip must set itself up on a friend's PC with no help (like UT
  Millenium): unzip, run the launcher, done.
- Save usage: prefer the shell over screenshots and clicking.
- Follow `docs/DELIVERY.md` for every change.
- At the end of each session update `CHANGELOG.md` and `DECISIONS.md`.

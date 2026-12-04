# Jedi Millenium - instructions for Claude

## Truth Mode (always)
- Never claim something works unless you tested it. Say exactly what was
  tested, how, and what was not (e.g. "Windows-only, untested").
- Say "I don't know" / "I can't check this" instead of guessing. Look facts up
  and name the source.
- Report problems, limits and risks as soon as they show up, plainly.

## The project
Instant-play front end for Star Wars Jedi Knight: Jedi Academy (Steam app 6020,
also GOG), by Marcin Tomala. Free to share with friends.
- Read `docs/DESIGN.md` (what to build), `DECISIONS.md` (Marcin's answers,
  they refine the design), `docs/FEASIBILITY.md` (what we know about the
  game and the risks), `docs/ENEMIES.md` (character types), `docs/LESSONS.md` (pitfalls from UT
  Millenium) and `docs/DELIVERY.md` before working.
- Never redistribute original game files (no `assets*.pk3`, no game exes/DLLs,
  no extracted art). Use the player's own install, untouched, through a
  private copy built by the launcher. The repo and zip hold only our code,
  plus open-source community code (OpenJK, GPLv2 - our engine/game changes
  are GPLv2 too and stay public).
- Only Jedi Academy's own art, models, animations and sounds. Never
  AI-generated images or sounds.
- Target: Windows 11 with Smart App Control ON. Anything new that runs on
  Windows must be checked against SAC first.
- Player-facing text: plain, casual-player language, no jargon.
- Don't change Marcin's game install. Ask before anything irreversible.

## Working
- Game data for testing lives in the session as split zips from
  `C:\Users\marci\Downloads\Jedi Academy.z01..z04 + .zip`; extract
  `assets0.pk3` / `assets1.pk3` from them (see docs/FEASIBILITY.md).
- Follow `docs/DELIVERY.md` for every change.
- At the end of each session update `CHANGELOG.md` and `DECISIONS.md`.

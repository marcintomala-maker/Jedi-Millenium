# Jedi Millennium

Instant-play front end for **Star Wars Jedi Knight: Jedi Academy**: random
missions and arenas straight from a small main menu, with stats, credits and
a pre-mission shop.

Needs your own copy of Jedi Academy (Steam or GOG). This repository contains
only our code and never any files from the game.

Star Wars, Jedi Knight and Jedi Academy are trademarks of Lucasfilm Ltd. /
Disney. This is an unofficial fan project, not affiliated with them.

## Status (2026-12-05): first playable build

Works on Marcin's PC (Windows 11, Smart App Control ON):
- Setup finds the game, makes a small private game folder and a Desktop
  shortcut.
- Portrait main menu with the game's art, menu music, button sounds and
  moving particles; stats, credits, difficulty and enemy side.
- Mission (random mission from the pool), Tutorial (yavin1 -> yavin1b -> yavin2), Free Arena and
  Duel Arena (multiplayer, saber only, bots from the chosen enemy side) start
  from the menu; the menu comes back when the game closes.

Not built yet: Character, Settings, lives, waves, money pop-ups,
enemy randomizing, end screens, Skip Cutscenes. See `DECISIONS.md` and
`docs/ROUTE-A-WORKAROUNDS.md`.

## Install (players)

1. If you downloaded a zip: right-click it, Properties, tick **Unblock**,
   then unzip it anywhere.
2. Run `Jedi Millennium Launcher`. It finds Jedi Academy (Steam or GOG),
   copies the game's program files (about 7 MB) into
   `Jedi Millennium Data\Game` and makes a "Jedi Millennium" Desktop shortcut.
   The big game data is read from your install, which is never changed.
3. `Jedi Millennium Launcher.cmd /setup` redoes the setup.

The launcher is a plain `.cmd` script plus PowerShell text files, not an exe:
Windows 11 Smart App Control blocks new unsigned programs.

## Layout

| Folder | What |
|---|---|
| `Launcher/` | `Jedi Millennium Launcher.cmd` and its PowerShell parts (`ps/`), shipped as `Jedi Millennium Data/Mod/*.txt` |
| `Tools/` | `make_dist.ps1` (player folder + zip), `ibi_compile.ps1` (level-script compiler), `hud_mockup_routeA.ps1` (mockups) |
| `docs/` | design, feasibility, Route A workarounds, delivery checklist |

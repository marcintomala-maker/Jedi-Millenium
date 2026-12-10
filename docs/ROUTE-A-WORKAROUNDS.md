# Route A: every feature, and how to keep it (2026-12-05)

Marcin chose the free route. This goes through the whole feature list and
looks for a Smart App Control-safe way to keep every feature. Safe tools:
- **Menus**: the game's own menu files (`.menu`), in our pack.
- **Data**: enemy files (`.npc`), saber files (`.sab`), HUD files, sky and
  picture overrides, in our pack.
- **Level scripts (ICARUS)**: the campaign's own scripting language.
  Checked: the single player game supports `SET_TIMESCALE` (slow motion),
  `SET_UNDYING` (can't die), `SET_ORIGIN` (teleport), `SET_ANIM_BOTH`
  (play an animation), `SET_DEATHSCRIPT` (run a script when someone dies),
  `SET_CINEMATIC_SKIPSCRIPT`, camera commands, `print` (names found in
  `jagamex86.dll`; behaviour not tested).
- **Map copies**: the launcher edits a private copy of a map on your PC
  (enemy list, added scripts, waypoints). Never shared.
- **Settings and console**: settings files, `vstr`, `bind`, `exec`.
  (Single player has no `alias` command - checked.)
- **Multiplayer only**: our own game rules as QVM.
- **Launcher**: `.cmd` + PowerShell. PowerShell can draw windows and talk
  to Windows (used twice today to restore a minimized window, with Smart
  App Control on - tested).

Tags: **tested** = tried on Marcin's PC. **untested** = idea only.
"Truly cut" means no safe way found.

## Windows and setup
- **Runs on Windows 10/11:** works. Original programs from a private copy
  (tested on Win 11; Win 10 untested).
- **Setup finds the game, private copy, Desktop shortcut:** works, same as
  UT Millenium (the copy itself tested; launcher still to be written).
- **Fast loading, good frame rate:** works through settings. Untested.
- **Frame rate vs jump height:** fixed by locking the frame cap to the
  value with original physics. Untested.
- **Widescreen resolutions:** works (`r_customwidth/height` exist). Untested.
- **Borderless fullscreen:** the game has no borderless option (checked).
  **Workaround:** the launcher removes the window border after the game
  starts and stretches it over the screen (PowerShell talking to Windows,
  the same way it restored GitHub Desktop today). Untested.

## Main menu
- **Portrait main menu:** the game draws menus on a fixed 4:3 sheet and
  stretches it, so a tall game window squashes everything. **Workaround:**
  the portrait main menu is a **launcher window** (PowerShell window) using
  pictures and sounds the launcher takes from *your* game files at setup.
  The game then only opens for a match, the Character screen or the Shop
  (4:3 window, as the design already allows). Untested. Bonus: the
  launcher window can do things the game menus can't (sums for the shop,
  animated money counter, stats).
- **Stats on top (Force users, soldiers, droids, missions, arenas):**
  launcher keeps them. Kill counts come from the session result (see
  Money). Untested.
- **Tutorial / Mission / Free Arena / Duel Arena buttons:** work in the
  launcher window. Untested.
- **Difficulty and Enemies choice:** work. Untested.
- **Settings and Character buttons:** Character = the game's own creator
  menu; Settings = launcher window and/or game menu. Untested.
- **Shop button (gold), money panel:** launcher window. Untested.
- **Menu music loop, button sounds:** launcher plays the game's own music
  file (taken from your install). Untested.
- **Credits screen:** works. Untested.

## Mission
- **Random mission from the pool:** launcher. Untested.
- **Difficulty:** `g_spskill` setting. Untested.
- **Random enemies (soldiers, 15-25% Force users, max 2 per group, bosses
  kept):** launcher edits the enemy list in a private map copy, keeping all
  names, scripts, death triggers and keys. Untested; biggest job.
- **Mission needs a power or weapon:** launcher gives it at start through
  the game's carry-over values. Untested.
- **No saving, single life:** remove Save/Load from our menus. Untested.
- **Kill credit (environment kills count, ally kills don't):** every
  enemy we place gets a death script, so every enemy death counts.
  "Not caused by an ally" can't be told apart (scripts can't see who
  killed). **Partly kept.** Untested.
- **Ally dies / objective failed = YOU FAILED:** the game's own failure
  screen appears. **Workaround for our own text:** a death script on the
  ally plays our YOU FAILED sequence first (see End screens). Untested.
- **Skip Cutscenes checkbox (automatic):** **workarounds:** (1) the game
  has a "skipping cinematic" setting and a skip-script command; setting it
  at each cutscene start may skip automatically; (2) our map copy starts
  each cutscene's skip script straight away. Untested.
- **In-game cutscenes with your character:** built in.
- **Briefing screen with map picture, text, TV static:** launcher window
  (or game menu). Untested.
- **Prettier, animated loading screen:** the loading screen is mostly
  built into the program. **Partial:** our pack can replace its pictures.
  Untested.

## Free Arena (multiplayer)
- **Any FFA/CTF map, no Siege; CTF flags removed:** our QVM rules and map
  settings. Untested.
- **Random Jedi / campaign Sith bots, sabers only:** bot files + weapon
  setting. Untested.
- **Kill target X/Y, only your kills count:** QVM rules. Untested.
- **5 lives, red lives and green frags counters with icons, top-left:**
  QVM (multiplayer HUD code). Untested.
- **Money pop-up when you earn money:** QVM. Untested.

## Duel Arena
**Changed 2026-12-05: Duel Arena runs in multiplayer with bots** (Marcin's
call). Waves, kill target and lives move to our QVM rules, like Free Arena.
The single player notes below are kept only as a fallback.

### Old plan (single player, campaign enemies)
- **Duel/Power Duel maps load with campaign enemies:** **tested** (ffa1,
  ffa3; enemies spawned and fought).
- **Enemies find their way:** launcher adds waypoints to the map copy.
  Untested.
- **Waves of 1-3 (3 rare), 3 s after the last one dies, 10 or 15 kills:**
  level script + enemy spawners in the map copy; the launcher rolls the
  wave sizes in advance. Untested.
- **3 lives with respawn:** single player has no respawn. **Workaround:**
  the player is set to "can't die" by a level script; when health drops to
  the bottom, the script takes a life, moves you to the farthest spawn
  point and refills health; on the last life it switches "can't die" off.
  Untested.
- **Lives and kills on screen:** no new HUD in single player.
  **Workaround:** the script prints "Wave 2 - Kills 6/15 - Lives 2" with
  the game's text pop-up after each kill/death. Untested.

## End screens
- **Slow down over 2 s, fade to black:** level script: `SET_TIMESCALE` +
  camera fade. Untested.
- **MISSION / ARENA CLEARED with your character doing attacks in slow
  motion, camera circling:** level script: slow motion, camera moved
  around you, attack animations one by one, big text. Untested.
- **YOU DIED, character dying in slow motion:** the "can't die" trick
  lets the script catch the moment, slow time down, play a death
  animation and show the text, then end. Untested.
- **CONTINUE back to the menu:** the game quits, the launcher menu opens.
  Untested.
- **Dark background, blurred map screenshot, platform:** done in the
  launcher window after the game closes. Untested.

## Money and Shop
- **Money for kills (3-6 / 10-15 / 2-4) and completion (30 / 20):**
  death scripts mark each kill; the launcher reads them after the session
  from the game's log (or a saved setting) and pays. Untested - the log
  was empty in the first short test, to retry with a normal quit.
- **Money pop-up during single player play:** death script prints "+5"
  with the text pop-up. The exact number shown is rolled in advance by the
  launcher per enemy. Untested.
- **Buy Force levels (200/400/600) and guns for one session; refunds;
  ammo instead of a duplicate gun:** launcher window does the sums; the
  game gets the levels and guns at start. Untested.

## Character and powers
- **Character creator, sabers, red, enemy hilts:** game menu + our data.
  Untested.
- **More colors:** data. Untested.
- **Default Zabrak, orange single saber, Tutorial single-saber rule:**
  settings written by the launcher. Untested.
- **Saber skills and Force Jump maxed, other powers 1:** carry-over values.
  Untested.
- **Voices by gender:** built in.

## Secret mission and extras
- **Unlock after 10 wins, rare in pool, 1000 money, special text:**
  launcher. Untested.
- **yavin1b with Sith Rosh at the end:** map copy + our Rosh enemy file.
  Untested.
- **Rosh shouts:** his own sound set. Untested.
- **Kothos twins healing him:** the original Rosh fight script, reused.
  Untested.
- **Kyle's grab-and-throw / Tavion's scepter for Rosh:** these moves are
  tied to the character *type* in the code. **Workaround:** give Rosh's
  enemy file Tavion's type (or Kyle's) with Rosh's looks, so he uses that
  fighting style - one of the two, not both. Untested.
- **Sky:** our pack replaces the sky pictures. Untested.
- **Red tint:** level-script screen fade with red colour. Untested.
- **Secret duel (Rosh and two High Cultists as the last wave, Rosh on the Strong style):** with Duel Arena waves; style kept by our rules (JM_StrongStyle in the bots' code). Untested in game.

## Rules and settings
- **Dismemberment on:** `g_dismemberment`. Untested.
- **Realistic Lightsabers (one hit kills):** **workaround:** saber files
  have a damage strength value; our pack sets it very high on every
  saber, so a saber hit kills, while blasters stay normal. Big creatures
  survive more because of their huge health (Rancor 2000) - close to
  the x20 idea. Bosses: their own sabers can be left normal. "Only
  swings, not a touch" is not controllable. Untested.
- **Cheats off:** normal start. **Cheat joke message:** the "Cheats are
  not enabled" text is written into the program itself (checked), and
  single player has no `alias` to catch the cheat words. **Truly cut.**
- **Enemies kept away from cliffs:** the launcher can't "see" the map's
  shape easily. **Workaround:** a hand-made list of bad spawn spots per
  map (we check each mission once). Untested.
- **Widescreen HUD not stretched:** the game has a HUD-file setting
  (`cg_hudFiles`); our pack adds a HUD file laid out for 16:9. Untested.
- **New top-left HUD (money, frags, lives, wave banner):** single player:
  text pop-ups only (see above). Multiplayer: QVM. Truly cut as *icons*
  in single player.
- **ESC pause menu, controls like UT:** built in / settings. Untested.

## Truly cut (no safe way found)
- The funny cheat message.
- New icon counters on the single player HUD (text pop-ups instead).
- Telling ally kills apart from your kills in single player.
- Rosh with **both** Kyle's grab and Tavion's scepter (one style only).
- Prettier, animated loading screen beyond new pictures.

## Findings while making the HUD mockup (2026-12-05, tested on the PC)
- **Display scaling fix works:** started with `__COMPAT_LAYER=HighDpiAware`
  (an environment variable the launcher sets; no registry change), the
  1920x1080 window renders fully. Without it, Windows scaling (125%) cut
  the picture off.
- **The original SP HUD is not stretched on 16:9** in these screenshots
  (the round gauges stay round). The planned "widescreen HUD fix" may not
  be needed - to confirm on Marcin's screen.
- **Auto-skip via the `skippingCinematic` setting did not work** (the game
  reset it to 0). Auto-skip stays on the "skip script in the map copy" idea.
- **Solved: level scripts without a new program.** Our own compiler
  `Tools/ibi_compile.ps1` (PowerShell, no exe) writes `.IBI` files. Tested
  on the PC with Smart App Control on: a compiled script in our pack, run
  with `runscript` on mp/ffa3 in the original single player game, changed
  slow motion (log: `timescale 0.3` then `1.0`) and showed "+5" and
  "WAVE 2" on screen (screenshot). Note: on-screen text must start with
  `!`. `SET_UNDYING` was sent; its effect is not tested yet.

## First tests to run
1. Level script basics on one map copy: slow motion, camera circling, an
   attack animation, a text pop-up.
2. "Can't die" + teleport + refill = lives in single player.
3. Saber damage value -> one-hit kills.
4. Death scripts -> kills visible to the launcher after the session.
5. Launcher portrait window with the game's music and pictures.

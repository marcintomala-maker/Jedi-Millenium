# Route A in detail: the free path (2026-12-05)

Route A = **no new program files**. We run the game's own original programs
(they pass Smart App Control, tested) and change only things the game reads
as data: our own pack file (`.pk3`) with menus, character/enemy files,
scripts and settings, plus a `.cmd` launcher like UT Millenium's.

Labels: **[tested]** checked on Marcin's PC, **[likely]** my reading, not
tested, **[test first]** unknown until tried.

## The one big limit

The game's **rules** (damage, money, lives, what happens on a kill) live in
program files. In Route A we can't change them. We can change **what the
game loads** (maps, enemies, menus, settings, level scripts) and the
launcher can do work **before and after** each game session.

So the plan becomes: **menus in the game, brains in the launcher.**
1. You press MISSION (or an arena) in our menu.
2. The menu saves your choices and closes the game.
3. The launcher picks the random mission or arena, prepares the enemies and
   settings for it, and starts the game straight into it (a few seconds).
4. When the match ends the game closes again, the launcher reads the result
   (win/lose, kills), updates your stats and money, and opens the menu.
That loop is [test first]: the game saving its settings on quit is [tested].

## Answer: multiplayer maps in single player, with single player enemies

**Yes, partly. Tested today on your PC** with the original single player
game:
- `mp/ffa1` and `mp/ffa3` load and play in single player. Only harmless
  warnings in the log. **[tested]**
- Single player enemies spawned there (a Reborn, a Stormtrooper, a saber
  cultist) appear, move, jump down from the ship and fight. Saber hits
  registered. **[tested]** (screenshots taken; short test, ~20 s each)
- **Weak spot:** single player enemies find their way using "waypoints"
  placed in campaign maps. Multiplayer maps have none (the single player
  game builds its route map only from waypoints inside the map; it has no
  code to read the multiplayer route files). In the open they come straight
  at you; around corners and across levels they will likely get stuck or
  give up. **[likely, test first]** Fix within Route A: the launcher adds
  waypoints to a private copy of each arena map on your PC (never shared).
  That's a one-time job per map, done by the launcher. **[test first]**
- **What doesn't work in single player without new code:**
  - **Lives / respawning.** Single player has no respawn: when you die the
    game shows "mission failed". So arenas would be **one life**, or the
    launcher restarts the arena and you keep your kill count (that would
    look like a reload, not a respawn). **[likely]**
  - **Waves at the arena's spawn points.** The console command that spawns
    enemies only drops them in front of you and needs cheats on. Proper
    waves need enemy spawners and a level script added to the private map
    copy by the launcher; the level script waits until the wave is dead,
    pauses 3 seconds, and releases the next one. Level scripts can count
    deaths, so "kill 10 or 15" and "arena cleared" can work this way.
    **[test first]**
  - **New HUD counters** (lives, kills X/Y). Can't add new HUD elements
    without code. Possible stand-in: a level-script message on screen
    ("Wave 2 - 6 of 15") using the game's existing text pop-up. **[test first]**

**Compared with arenas in multiplayer** (also Route A): multiplayer has
real respawns, frag counting, bots that know the maps, and allows our own
game rules as QVM (code the game runs itself, Windows doesn't check it).
But multiplayer uses multiplayer bots, not the campaign enemies, and a
separate menu/program. My suggestion: **Free Arena in multiplayer** (lives,
frags, bots that navigate), **Duel Arena in single player** (small duel
maps, so the missing waypoints matter less, campaign enemies, waves by level
script, one life). Your call.

## Feature by feature (from DESIGN.md and DECISIONS.md)

### Windows, setup, performance
| Feature | Route A | How / why | Status |
|---|---|---|---|
| Runs on Windows 10/11 with Smart App Control | **Stays** | original programs from a private copy + `steam_appid.txt` | tested (Win 11) |
| Setup finds the game, private copy, Desktop shortcut | **Stays** | same as UT Millenium | likely (UT proven) |
| Fast loading, good frame rate | **Stays** | our settings file (texture/sound options, frame cap) | test first |
| Frame rate vs jump height | **Stays** as a fix | lock the frame cap to the value with original jump physics | test first |
| Widescreen | **Stays** | custom resolution setting exists in the game | likely |
| Borderless fullscreen | **Changes** | the original game has no borderless mode: real fullscreen at your desktop resolution instead | tested (setting doesn't exist) |
| Window size switches (portrait menu / 4:3 / fullscreen) | **Changes** | see Main menu | - |
| "What is OpenGL" settings hidden, good defaults | **Stays** | our settings menu shows only simple options | likely |

### Main menu
| Feature | Route A | How / why | Status |
|---|---|---|---|
| Portrait main menu | **Changes to 4:3** | the menu canvas is a fixed 4:3 shape stretched to the window; in a tall window everything is squashed. A centered 4:3 menu window instead | likely (test with one screenshot) |
| Buttons: Tutorial, Mission, Free Arena, Duel Arena, Settings, Character, Shop, Credits | **Stay** | our own menu files | likely |
| Difficulty choice (default Jedi) and Enemies choice | **Stay** | menu settings the launcher reads | likely |
| Stats on top: missions and arenas cleared | **Stay** | launcher keeps the stats, writes them into the game's settings before start so the menu can show them | test first |
| Stats: Force users / soldiers / droids killed | **Stays if** the launcher can read kills after a session (multiplayer writes a match log; single player: unknown) | test first |
| Menu music loop, button sounds | **Stay** | original music/sounds in our menu files | likely |
| Hover tooltips on settings | **Stay** | the menu system has them built in | likely |
| Credits screen | **Stays** | menu file | likely |

### Mission
| Feature | Route A | How / why | Status |
|---|---|---|---|
| Random mission from the pool + difficulty | **Stays** | launcher picks the map | likely |
| Mission Pool / Arena Pool checkboxes | **Stay** | menu settings the launcher reads | likely |
| Random enemies: soldiers, 15-25% Force users, max 2 per group, bosses/allies/scripts untouched | **Stays, done differently** | the launcher edits the enemy list in a **private copy of the map on your PC** before each mission (names, scripts, death triggers and keys kept, only the type changes) | test first (biggest job in Route A) |
| Lighter fallback for random enemies | possible | swap whole enemy types per mission ("all Stormtroopers are Reborn this time") via our enemy files | test first |
| Required power/weapon given at start | **Stays** | launcher sets the game's own "carry-over" values (Force levels, weapons, ammo) that normally pass between campaign levels | test first |
| No saving, single life | **Stays** | Save/Load removed from our menus; death shows the original mission-failed screen | likely |
| Ally dies / objective failed = fail | **Stays** with the original mission-failed screen | built into the game | tested (exists) |
| Skip Cutscenes checkbox (automatic) | **Cut** | needs code. You can still skip each cutscene with a key | - |
| Bosses never randomized | **Stays** | | - |
| Tutorial yavin1 -> yavin1b -> yavin2 | **Stays** | normal campaign chain | likely |
| Briefing screen (map picture, text, TV static) | **Stays** | our menu; launcher writes the text | test first |
| Loading screen | **Original** loading screen with the map picture | prettier/animated would need code | - |
| In-game cutscenes with your character | **Stay** | built into the game | likely |

### Free Arena / Duel Arena
See the answer above. Summary for Route A:
| Feature | In multiplayer | In single player |
|---|---|---|
| Any FFA/CTF/Duel map (no Siege) | yes (likely) | yes, loads (tested) |
| Enemy type: random Jedi or campaign Sith | bots with those looks and sabers (likely) | real campaign enemies (tested: they fight) |
| Enemies find their way | yes, bots have route files (likely) | only after the launcher adds waypoints (test first) |
| 5 / 3 lives | yes, with our QVM rules (test first) | **no respawn**: one life or "restart and keep kills" |
| Only your kills count, win at X kills | QVM rules (test first) | level script counts (test first) |
| Duel waves of 1-3, 3 s pause | QVM rules (test first) | level script in private map copy (test first) |
| Red lives / green frags counters on screen | QVM (test first) | only text pop-ups (test first) |
| Money pop-up during play | QVM (test first) | **cut** |

### Character, sabers, powers
| Feature | Route A | How / why | Status |
|---|---|---|---|
| Character creator (species, head, torso, legs, colors) + full saber choice incl. red | **Stays** | the campaign's own creator menu | likely |
| More colors (white, black, strong colors) | **Stays** | colors are a list in the game data | test first |
| Default Zabrak character for Tutorial, orange single saber | **Stays** | settings written by the launcher | likely |
| Saber skills and Force Jump always maxed, other powers level 1 | **Stays** | carry-over values set by the launcher | test first |
| Right voice for each species/gender | **Stays** in the campaign creator | built in | likely |

### Money and Shop
| Feature | Route A | How / why | Status |
|---|---|---|---|
| Money for kills (3-6 / 10-15 / 2-4) | **Stays if** the launcher can count kills after the session; paid out when you're back in the menu, not live | test first |
| Mission/arena completion bonus | **Stays** | launcher | likely |
| Money counter in the main menu (gold) | **Stays** | launcher writes it into the menu | test first |
| Money pop-up and counter during play | **Cut** in single player, possible in multiplayer arenas | needs code (QVM in MP) | - |
| Shop: buy Force levels (200/400/600) and guns for one session | **Stays, simpler** | the menu can't do sums. The menu lets you tick what you want; the launcher checks the price, takes the money and sets the levels/guns at start. If you can't afford it, you get a plain message | test first |
| Refund if you back out | **Stays** | launcher only charges when the match starts | likely |

### End screens
| Feature | Route A | How / why | Status |
|---|---|---|---|
| MISSION / ARENA CLEARED, YOU DIED | **Stay, simpler** | our menu screen with your character's 3D model playing an animation | test first |
| Slow motion at the end, rotating camera, Dark Souls style fade | **Cut** | needs code | - |

### Secret mission and extras
| Feature | Route A | How / why | Status |
|---|---|---|---|
| Unlock after 10 won missions, then rare in the pool | **Stays** | launcher | likely |
| yavin1b with Sith Rosh at the end, other end enemies removed | **Stays** | private map copy edit + our Rosh enemy file (red saber, strongest setup) | test first |
| Rosh shouts (anger/taunt lines) | **Stays** | his own sound set is built into the enemy file | likely |
| Kothos twins healing him | **Maybe** | the original Rosh fight script does this; reusable if it works outside its own map | test first |
| Kyle's grab-and-throw, Tavion's scepter attacks for Rosh | **Cut** | locked to those characters in code | - |
| New sky | **Stays** | our pack replaces the sky picture | test first |
| Red screen tint | **Maybe** | level script fade effect | test first |
| 1000 money, special win text | **Stays** | launcher + menu | likely |
| Secret duel (Rosh as last wave) | **Stays** if Duel Arena waves work | | test first |

### Rules and settings
| Feature | Route A | How / why | Status |
|---|---|---|---|
| Dismemberment ON | **Stays** | built-in hidden setting | test first |
| Realistic Lightsabers (one hit kills, bosses x20) | **Changes** | only the game's own hidden "more realistic" saber setting. Not one-hit, no x20 rule | test first |
| Cheats off | **Stays** | normal start keeps cheats off | likely |
| Funny cheat message | **Cut** | needs code | - |
| Push-capable enemies kept away from cliffs | **Cut** as automatic check; the launcher's map edit can avoid known bad spots per map by hand | - |
| Kill credit (environment kills count, ally kills don't) | **Changes** | whatever the game's own counting gives | - |
| Widescreen HUD not stretched | **Partly** | the HUD layout file can be fixed for one screen shape (e.g. 16:9) | test first |
| New top-left HUD (money, frags, lives icons, wave banner) | **Cut** in single player; multiplayer arenas via QVM | needs code | - |
| ESC pauses with menu | **Stays** | built in | likely |
| Controls like UT Millenium | **Stay** | our key settings | likely |

## What I'd test next (Route A)
1. Waypoints added to a private copy of one MP map: do SP enemies chase you around corners?
2. Level-script waves in that map: spawn 2, wait until dead, 3 s, spawn next.
3. Carry-over values: start a mission with chosen Force levels and guns.
4. Can the launcher see kills/win/lose after a single player session?
5. Menu -> quit -> launcher -> game loop, timed.

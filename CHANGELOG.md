# Changelog

## 2026-12-16 (Tutorial fail screen, arena lives subtitle)
- Fixed (Ania): killing Rosh in the Tutorial left the game's "mission failed" screen up with no buttons and no way back. Our private copy of that screen has no Load buttons on purpose (the menu closes the game and shows its own end screen), but the menu only did that in Missions. The Tutorial now ends the same way when the lesson fails (for example Rosh dies) or the player dies, with YOU FAILED / YOU DIED on the end screen.
- Checked the other single player starts: Missions already closed the game on the player's death (a failed mission always kills the player in the game code). As a safety net a failed mission now also ends 4 s after the fail note even if the game's "death" music line never shows up. Arenas are multiplayer and don't use that screen.
- New (Ania): the arena YOU DIED end screen has a subtitle "You ran out of 5 lives" (Free Arena) or "You ran out of 3 lives" (Duel Arena), taken from the lives the arena was started with.
- Tested on Smoko-wirufka without starting the game: the script parses; the new tutorial check run on Ania's real log of the Rosh kill finds both the fail note and the death; the test switch (JM_TESTEND=ffa:died, duel:died, tutorial:failed, tutorial:died, now running the real End-Game) saved the end screens, looked at: subtitle readable under the title, nothing overlaps. Not tested in the game: the Tutorial closing by itself after a fail (left to Ania's playtest).

## 2026-12-16 (Pre-publish rules check)
- Changed (Ania): with Enemies: Republic, the enemies who carry a security key (t1_fatal x3, t2_dpred, t2_rancor, t3_byss, taspir1) are the Elder. Walk over the body to take the key, as before; the key sleeve on the arm is gone with the new look. With Enemies: Sith they stay the game's own officers.
- Fixed: in the arenas the player had Speed 2, Push 3, Pull 3 and Saber Throw 3 for free (the game's default multiplayer profile; our rules only raised levels). The menu now sets that profile to Jump and lightsaber skills full, every other power level 1 or the level bought in the Shop.
- Rules check against DESIGN/DECISIONS for every mode (lives, kill targets, waves, secret duel, rewards, prices, Force levels, enemy mix, pools, dismemberment, cheats): see the thread report. DECISIONS now also records the Brightness 10 default, the difficulty bonus and the yavin2-only Tutorial.
- Checked offline: `Tools/test_mission_items.ps1` (updated for the Elder rule) passes for all 22 missions x 3 variants; the key name stays on every Elder. Read in the OpenJK game code: the key is given on touching the body with no class or look check. Not tested in the game: the Elder key pickup and the new arena Force levels.

## 2026-12-16 (Force crystal icon, mission pickups check, no console lines on screen)
- Fixed (Ania, Korriban): a Force crystal's pickup icon showed as a black square with a white frame. The game's own item list names a picture (gfx/hud/forcegem_icon2) that no file of the game has, so this is in the original game too (its log says "Couldn't find image"). The menu now writes a private shader of that name that shows the game's own green crystal icon (from the Korriban siege map). In single player only Shadow Troopers drop crystals (OpenJK game code), so Missions show it more often since Shadow Troopers are among our elite enemies.
- Fixed (Ania): console lines (like "timescale") flashed at the top left during play. `con_notifytime 0` still drew each new line for the frame it was printed (OpenJK cl_console.cpp); it is now -1 in missions, the Character screen and the arenas, which hides every such line. The game's real messages (pickups, objectives, key messages) are drawn elsewhere and are not affected.
- Changed: enemies that carry a security key (officers in t1_fatal, t2_dpred, t3_byss, taspir1; a mercenary in t2_rancor) are no longer replaced by another enemy. The key shows on the officer's own arm only, so another look would hide it. They already kept the key before.
- New: `Tools/test_mission_items.ps1`, an offline check of every story mission: builds the level copies (both sides, with and without look-alikes), checks that everything except the changed enemies (pickups, keys, doors, switches, triggers, scripts) is unchanged, that changed enemies keep every name/target/script key, and that every pickup's HUD icon exists.
- Checked offline (22 missions x 3 variants): all OK; 18 kinds of pickups placed in the missions, all with icons; no duplicate keys lost; the only items with missing icons in the game's list are the Force crystal (fixed) and the unused multiplayer holocrons and battery. `Tools/test_mission_levels.ps1` still passes (t1_fatal, kor1, taspir1). Not tested in the game: the new icon on screen and the hidden console lines (left to Ania's playtest).
## 2026-12-16 (Cleaner zip, Windows security fixes)
- Changed (Ania): the unzipped folder shows only "Jedi Millennium" (the program that starts everything), README.txt and the "Jedi Millennium Data" folder. `Jedi Millennium Launcher.cmd` moved into the Data folder. `Jedi Millennium.pck` unpacks hidden (it has to stay next to the program: Godot looks for it only there), and the start window hides it on first start too, for other unzip tools.
- Fixed: with Smart App Control on, double-clicking the downloaded launcher .cmd was blocked by Windows ("Dangerous file extension from the Internet"). Players can't click it by mistake any more.
- New: if Windows blocks Jedi Academy's own game files (the game can't start, or closes within a minute and Windows' Code Integrity log names one of its files), the menu says "WINDOWS BLOCKED THE GAME" instead of "COULD NOT START" or an empty end screen. README explains it, plus "Windows protected your PC" and "Unauthorized changes blocked".
- Build: the repo is private now, so `Tools/make_dist.ps1` can't download the multiplayer rules files (release rules-latest) any more. It takes them from `-RulesDir`, else from the release while it is public, else from Downloads (downloaded by hand while signed in to GitHub), and says plainly what to download if none are there.
- Tested on Smoko-wirufka (SAC on), scratch copies only, no game started: built the zip (old rules files given with -RulesDir); unpacked it with Windows' own zip engine from a download-marked zip into a folder named "unz (1)": only the Data folder, Jedi Millennium.exe and README.txt are visible, the pck is hidden, every file carries the mark, and double-clicking the marked .cmd is blocked as expected. The program then ran (dummy launcher): it found the .cmd in the Data folder, removed every mark and kept the pck hidden. Unpacked with Expand-Archive (no hidden flag): the program hid the pck. The real setup (menu start stubbed, test shortcut name, removed after) found Jedi Academy, made the private copy in Data\Game and a shortcut to the program. Block detection read the real 15 Dec uix86.dll block from the log. Not tested: the "WINDOWS BLOCKED THE GAME" note on screen, a standard (non-admin) user reading the Code Integrity log.

## 2026-12-16 (Arena bots: unstick watchdog)
- Ania (Taspir, Free Arena): bots stood at the edge of the bridges in the middle, running in place, until she hit them. The cause is not proven (offline checks found nothing in today's route change that would do it on Taspir; points close to the bridge edges are the likely spot).
- New in our rules: a bot that has barely moved (48 units) for 2.5 s while it is not fighting, not standing still on purpose, not camping and not waiting for a lift gives up the route point it was heading for (the game itself waits 10 s and then often picks the same point again) and avoids that point for 20 s. Every case goes to the game log ("bot N stuck at x y z going to route point P"), so playtests show where the routes are bad.
- The points within 96 units of the stuck spot are avoided too (first test: a bot went back to the same spot 4 times, heading for the next point 32 units on).
- Tested in a separate test copy on Ania's PC (Taspir Free Arena, 7 bots, the player standing on the middle bridge, 120 s, devmap and extra lives only in this test start): the rules load, the watchdog fired 6 times in 6 different places (one on the middle bridge), no bot stuck twice in the same place, a bot reached and killed the player 3 times. Normal starts from the menu use "map" (no cheats) and 5 lives (Free Arena) / 3 (Duel Arena). Not tested: a real playtest.

## 2026-12-16 (Arenas: Dismemberment as in missions)
- Fixed (Ania): the arenas cut off heads and waists too, while missions stop at arms, hands and legs (game level 2 since 2026-12-09). Arenas now show the same: `cg_dismember 1` (was 2; 2 also shows heads and waists coming off). Checked in the game code our HUD is built from (OpenJK 2013) and in Raven's original release: both skip heads and waists below 2.
- Fixed: the Dismemberment setting now also works in the arenas. They had it always on (`g_dismember 100`); with the setting off it is now 0 there, as in missions.
- Checked: the secret duel's Sith Rosh and High Cultists are multiplayer bots (the private bots.txt), not single-player characters, so they don't count toward the single-player character files' space. `Tools/test_npc_files.ps1` run: largest total 117,980 bytes of the 131,072 limit, nothing over, no missing characters.
- Not played: not checked on screen in an arena (left to Ania's playtest).

## 2026-12-16 (New arena bot: Snepek)
- New (Ania): a named bot "Snepek", made like Baron Durago, can turn up in Duel Arena and Free Arena on both sides (Enemies: Sith and Republic). Her look is Ania's own character from the Character screen: a Twi'lek woman (4th head, torso f, first legs) in colour 180/150/255, with the 4th staff lightsaber and yellow blades. She keeps that look on both sides (Durago changes colour by side) and fights like the ordinary Jedi bot, as Durago does.
- Checked offline: the menu script parses, the bot entry comes out as intended, the model parts and the dual_4 lightsaber are in the game's own files, the bot list stays within the rules' 16 names (Sith 11, Republic 9). Not run in the game (left to Ania's playtest).

## 2026-12-16 (Spelling: "Millennium" with two n's)
- Fixed (Ania): the name is now spelled "Jedi Millennium" everywhere: menu, start window, launcher, README, shortcut, messages, our rules' console lines, docs and file names (`Jedi Millennium Launcher.cmd`, `Jedi Millennium.exe`/`.pck`, `Jedi Millennium Data`, the zip `Jedi-Millennium.zip`, the Desktop folder and shortcut).
- Unchanged on purpose: "UT Millenium" (Marcin's other project, its folders keep that name) and the folder name of the local copy of the repo (GitHub Desktop knows it by that path).
- The one-menu lock is now `Local\JediMillennium.Menu`. Godot's own cache folder moves from `%APPDATA%\Jedi Millenium` to `%APPDATA%\Jedi Millennium` (logs and shader cache only, no settings).
- The GitHub repo is renamed to `Jedi-Millennium` (Ania did it on github.com); `make_dist.ps1` downloads the rules from the new address and the local copy pushes there. GitHub forwards the old address.
## 2026-12-16 (Arena bots find their way: shortest route and extra shortcuts)
- Fixed (Ania): in Duel Arena on Imperial Control Room the bots circled the far edges and never reached her in the middle. This is the original game's bot routing: each map has a hidden route the bots follow in the order its points are numbered, and they leave that order only for a linked point that is closer by the numbering. Imperial Control Room's route is one loop of 18 points with no links at all, and its sunken middle is reached only from the north end, so a bot walked the whole ring first.
- Now, in our arenas, a bot at each route point steps to the point on the shortest walk to its target (our rules, Rules/src/jm_nav.c), on every map.
- The ten Duel Arena maps also get extra shortcuts between route points (Rules/pk3/botlinks, shipped in jm_rules.pk3, only point numbers). `Tools/route_links.ps1` finds them from the player's own map and route: straight walks with no wall, glass, door or curved pillar in the way, floor all the way (no gap, no kill zone), steps up of at most 18 units and drops of at most 128 (one way). If a player's route file differs from the one they were made for, the rules don't use them. Free Arena maps' routes are dense and get no extra shortcuts.
- Offline model (the bots' own route-following simulated over every pair of points): on Imperial Control Room a bot's walk was on average 2.9x the straight distance (worst 16.8x), now 1.6x (worst 5.7x); most maps improve similarly (for example Yavin Training Area 5.1x -> 1.4x, Taspir 2 (Free Arena, no extra shortcuts) 4.1x -> 1.4x).
- Tested on Ania's PC in a separate test copy (bots only, the player standing still in the middle of Imperial Control Room, 90 s each, one run each): the new rules load the 21 shortcuts and run without errors; a Reborn reached and killed the player at 0:42 and again at 1:11 (old rules: once, at 1:00). One run each is too few to measure the difference; Ania's playtest decides. Not tested: the other nine Duel Arena maps and Free Arena in the game.
## 2026-12-16 (Fix: "COULD NOT START" after starting Jedi Millennium twice)
- Fixed: starting Jedi Millennium again (the Desktop icon) while a game was still open made a second menu. A mission picked there stopped with "COULD NOT START", because the open game still held its log file (launcher.log: "Cannot remove item ... qconsole.log ... used by another process"). Ania hit this with Corellia open and Vjun picked in the second menu.
- Now only one menu runs at a time: a second start brings the open game (or menu) to the front and closes itself. If a game is somehow still open when a mode starts, the menu says "THE GAME IS STILL OPEN - Close it first, then try again." instead of "COULD NOT START".
- Checked on Ania's PC: the menu script parses; the one-menu lock blocks a second holder and is taken over after a menu is killed; the real (comment-free) menu.txt, started while the lock is held, logs "already open" and closes in 3 s without a window. Not checked: a normal first start of the new menu, and bringing the game window forward (the open game reported no window handle during the test).
## 2026-12-16 (Fix: "make the .npc files smaller" on Corellia)
- Fixed: the Corellia mission (t1_rail, Sith side) stopped at the briefing with "NPC_LoadParms: ran out of space before reading wampa.npc". The game reads all character files into one space of 128 KB; with the Desann versions ours and the game's together were 131 KB.
- The character files are now smaller without changing any character: lines that only repeat a value the game already uses (for example "aggression 3", "dismemberProbHead 100", "FP_GRIP 0") are left out, checked against the game's own code (OpenJK NPC_stats.cpp/NPC_spawn.cpp); and 11 game characters that nothing names (no level, script, game program, menu or our files: the coloured swoops, three cultist_saber "2" versions, RocketTrooper_ver1) are left out of our copies. Now 118 KB on the Sith side, 115 KB on the Republic side (13 KB room). The launcher log warns when the files get within 4 KB of the limit.
- New: `Tools/test_npc_files.ps1` checks every side (and Realistic lightsabers on/off) offline: total size against the limit, every character a mission level or our lists name exists, and every character's look, skin parts, lightsabers and voice exist.
- Checked: the new checker on Ania's PC, both sides, 2 runs each, all mission levels: 0 over the limit, no missing characters, looks or skins. Notes only (same in the original game): Desann (and our Desann versions), Rax, Lannik Racto, Shadow and Swamp troopers have no voice files in Jedi Academy, and four Reborn use lightsaber names the game doesn't have (it gives them its default one). Not checked: the Corellia mission in the game (left to Ania's playtest).
## 2026-12-16 (Clean zip for Nexus Mods)
- The zip now holds only the "Jedi Millennium" folder: one README.txt next to "Jedi Millennium" (what you need, how to start, screenshots, what the Godot program is), no HOW TO RUN.txt, no second README in "Jedi Millennium Data".
- The shipped scripts (menu, findja, shortcut) no longer carry our working notes: make_dist takes the comments out with PowerShell's own tokenizer and stops if any code token changed; whole-line // comments in the C# text go too.
- make_dist runs on Windows PowerShell 5.1 again (Godot's notes on stderr stopped it).
- Checked: zip built on Ania's PC; contents listed (14 files, no game files); no names, dates or test wording left in the shipped texts; the stripped menu parses and its C# code compiles; the token check passed for all three scripts. Not checked: a first start from the new zip on a clean PC.

## 2026-12-16 (Screenshot key)
- New: F12 takes an in-game screenshot in missions and arenas (the game's own `screenshot` command, saved as JPG in `Jedi Millennium Data\Game\base\screenshots`). It is in Settings > Keys as "Screenshot" and can be changed there. F12 did nothing before: Steam's F12 only works when Steam starts the game.
- Fixed: "Next Force power" (X) was missing from the keys list and not bound in the game; a comment on the line above hid it since the V/B key change.
- Keys list now has 12 rows per column (23 actions).
- Checked: the menu script parses; the key list has 23 actions with F12 on Screenshot; both game programs (jasp.exe, jamp.exe) contain the `screenshot` command. Not checked: the Settings > Keys page on screen, and an actual F12 picture in game (left to Ania's playtest).

## 2026-12-15 (Desann in the Sith enemies)
- Enemies: Sith: Desann joins the Sith Force users, with a red lightsaber in every version. Each time one is picked he gets one of 7 lightsaber styles: fast, medium, strong, Desann's own, Tavion's (all with his own lightsaber), two of his lightsabers, or a staff. He is one entry in the list of 13 lightsaber Force users, so about 1 in 13 of them (the style is then picked at random).
- He is the game's own Desann (his look, size, voice, Force powers and boss fighting: he can't be gripped and pushes hard), with 200 health like the Reborn masters instead of his 500, and he can lose limbs like any enemy.
- Tested offline (Linux, PowerShell 7, with the original game's character files from Raven's released source, not your install): menu.ps1 has no errors; the 7 Desann characters are written on the Sith side only (none on Republic) with the right lightsaber, style and red colour; each counts as a Force user; 2000 picks give Desann about 1 in 13 with all 7 styles. All character files together came to about 135 KB on the Sith side (137 KB has worked in the game). Not run in the game: how he fights in each style, and whether his larger size gets stuck in small spots.

## 2026-12-15 (Godot start window is the main build)
- The normal download now starts through "Jedi Millennium.exe" (Godot's signed program, unchanged) with our start window: no more "Unblock the zip" step. Tools/make_dist.ps1 builds it (Tools/make_godot_test.ps1 removed; -NoGodot builds the old .cmd-only version). HOW TO RUN.txt and README.txt rewritten without the Unblock steps.
- Start window and taskbar show Jedi Academy's lightsaber icon (taken once from your own game's jasp.exe). The Desktop shortcut is "Jedi Millennium" again and opens the start window.
- Tested: Ania's PC with Smart App Control on (test build from a browser download): start window, setup, menu, Free Arena, Duel Arena, a Mission; Windows blocked nothing. The icon change was tested on Linux only.

## 2026-12-15 (Multiplayer without uix86.dll)
- Fixed: Free Arena (and every multiplayer mode) stopped at start with "VM_Create on UI failed". Since about 03:00 today Windows' Smart App Control blocks the game's own uix86.dll (the multiplayer menus) on Ania's PC, the original Steam file included; it had loaded for weeks before. Our rules pack now also holds the game's own menu code built as vm/ui.qvm (OpenJK 2013 code, like the rules and HUD), and the launcher starts multiplayer with vm_ui 1, so uix86.dll is never needed.
- Build changes for the QVM compiler only: Raven's original list sizes (OpenJK's larger ones made the menu data 63 MB), one 16-bit table field made 32-bit, two large buffers made static.
- Tested: the ui QVM builds on Linux with no errors (7.2 MB of data, less than our HUD's 12 MB). Not tested in the game yet.

## 2026-12-15 (Godot start window, test build)
- New test build "Jedi Millennium Godot Test" (Tools/make_godot_test.ps1, docs/GODOT-LAUNCHER.md): Godot's official signed program as "Jedi Millennium.exe" shows a start picture from your own Jedi Academy, removes Windows' internet mark from the folder on the first start, then opens the normal launcher. The normal build is unchanged.
- shortcut.txt: the shortcut's name and target can come from the start window (test build only).
- Tested on Linux (window, picture from a pk3, no Godot logo). Not tested on Windows yet: Ania tests the downloaded zip.

## 2026-12-14 (Ania's enemy looks)
- Republic soldiers: mercenaries, Rodians, Weequays, Trandoshans and Grans as before, plus saboteurs (rifle, pistol, sniper) and new ones with the look of Bespin guards, the elder prisoner and Rebel soldiers (they fight like the mercenaries, with blaster, pistol, repeater, bowcaster or flechette).
- Republic Jedi: as before, plus the Jedi trainer (a strong one, like the Jedi master).
- Sith soldiers: stormtroopers and Imperial officers as before, plus Imperial commanders and swamptroopers.
- Sith Force users: as before, plus cultists with the plain cultist look and a lightsaber.
- Tested offline: every mission, both sides, 2 builds each, no enemy counted as the wrong kind; the new characters are written with the right look, gun or lightsaber and team. All character files together: 130 KB (the game failed at 172 KB, 137 KB worked). Not played: how the new looks behave in a fight.

## 2026-12-14 (Force users counted by how they fight; enemy looks picker)
- Fixed: an enemy counts as a Force user by how it fights, not by its look. Lightsaber (or Tavion's scepter) = Force user; no gun but Force powers = Force user; any gun = soldier. Before, every character of the game's "Reborn" kind counted as a Force user, including the game's plain cultists, who fire blasters.
- Fixed: with Enemies: Sith, the game's own Force users on mid-air and jumping spots stay as the game made them, but the game's gun-firing cultists there are now swapped for a Sith Force user (lightsaber or caster).
- Fixed: no Force user is put where a level script hands the enemy a gun (t3_rift's rocket mercenary, t2_wedge's two flying troopers who get repeaters, a few cutscene attackers): those spots only get soldiers, and those flying troopers stay as they are.
- New: enemy looks picker (Tools/make_looks_picker.ps1 + Tools/looks_picker.html): every character look the game's files use, with the game's own character pictures from your install (kept on your PC, never in the repo or zip). Mark each look Guns or Force and tick the enemy groups it belongs to; Save writes the picks to Downloads.
- Tested offline (Tools/test_mission_levels.ps1, every mission, both sides, 3 builds each): no enemy counted as the wrong kind and no Force user on a gun spot. The same test on the old code found gun cultists counted as Force users in t2_rogue, t3_stamp, vjun3, taspir1, kor1 and kor2. Still failing as before: t1_surprise and t1_danger have no enemies we swap (Tusken, sand creatures), so the "a Force user in every 30 enemies" check can't pass there. The picker page was opened and checked in a browser (pictures load, ticks and the picks line work). Not played.

## 2026-12-13 (Kill counts, end screen colours and sounds, Korriban speaker)
- Fixed: kills by your allies counted as yours (Ania saw 23 Force users on Tatooine, and 15 on Korriban where her Sith allies fought). Our "an enemy died" scripts now only report when the player was the killer: the game sets the one who died's enemy to its killer just before the script runs (OpenJK g_combat.cpp player_die), and the script checks it is "player". Enemies whose death goes through our scriptrunner now run the script on the one who died (spawnflags 1). The level-script compiler (Tools/ibi_compile.ps1) learned "if ... end", laid out like the game's own compiled scripts. Not played yet.
- End screen: droids are counted with soldiers ("Soldiers: N" with their credits), the credit numbers are in the credits yellow, the objectives (heading and text) are in the blue of the game's mission titles so they stand apart from the white kill lines, and every line plays a short game sound as it comes in (the menu's roll-over sound for lines, the button sound for the title and each DONE / FAILED).
- Korriban, Valley with Enemies: Republic: the Jedi who speaks to you at the start (and then fights you) is now a cultist with a random cultist look (brown, blue, red or plain) and a red lightsaber, instead of a Sith Twi'lek woman with a man's voice. He keeps the Jedi's fighting; his death counts as a Force user kill. The other Twi'leks are unchanged. Checked in the game's files (kor1 entity npc_jedi1, type jedi2); not played.

## 2026-12-10 (End screen: kill credits, taller mission screen)
- Mission end screen: Force users, Soldiers and Droids each get their own line with the credits they earned (10 / 5 / 2 each), and a win shows "Mission cleared: +1000" as its own line (Ania).
- The mission end screen window is taller (1000 x 980, was 1000 x 750), sized so the mission with the most objectives (Bespin Platform, t2_wedge, 8) fits on a win with every line at full size; all missions use this size. Arena and tutorial end screens stay 1000 x 750.
- Not run yet; to be checked with the JM_TESTEND test pictures.

## 2026-12-10 (Secret duel rework)
- Secret duel (Ania): after 10 won Duel Arenas, it now comes in 1 Duel Arena start in 100 (was 1 in 4). Its last wave is Sith Rosh with two High Cultists, all with red lightsabers (was Rosh alone); beat all three for the 1000 reward.
- Sith Rosh keeps the Strong lightsaber style (new check in the bots' fighting code); he and the High Cultists get full lightsaber skill.
- Tested: the multiplayer rules build on Linux with no errors or warnings (Rules/build_qvm.sh). Not tested: the PowerShell changes were not run (no Windows here), the secret duel was not played, and the High Cultist entry depends on the game's own Cultist bot entry in bots.txt (falls back to the cultist model if it is not found).

## 2026-12-10 (Animated end screen)
- The end screen now builds itself line by line: the title grows in, a line draws out, then kills, mission time and each of the mission's objectives slide in, with DONE (green) or FAILED (red) stamped next to each a moment later and a soft tick. Objectives you never reached show as ???. Money and CONTINUE come last. Click or press a key to show it all at once. Arenas and the tutorial get the same animation without objectives.
- Missions: our copies of the level's scripts write a hidden line just before the game marks an objective done or failed (same trick as the kill counts), so the menu knows which objectives you finished. Objective texts come from your own install (the same text as the TAB screen).
- Mission time on the end screen (from the level loading to the end).
- End screen music from the game: the closing credits theme after a win; the death music and then the dark Korriban music after a death or failed mission. CONTINUE brings back the menu music.
- Checked (read-only, on Ania's PC): every objective the missions show has text, no empty entries; several missions never mark some objectives done themselves (t2_rogue, kor1, vjun2, t3_stamp...), which the end screen covers.
- Tested on Ania's PC without starting the game: the script parses, and the test switch (JM_TESTEND=t1_sour, t2_wedge, t2_wedge:won) saved end screen frames; looked at them: text readable, nothing overlaps or is cut off, DONE green / FAILED red / ??? grey, the early frames show only the first lines. With 8 objectives the gap between Total and CONTINUE is about 16 px. Not tested: the hidden objective notes in a real mission, the mission time, the music, the animation running live in the window.

## 2026-12-10 (Chandrila: falling trooper, Force levels, Force user spread)
- Fixed: with Dismemberment on (the default) every mission gave Heal, Grip and Mind Trick at level 2 instead of 1, and Speed 2 instead of 1 in tier 1 missions. Missions start in the game's cheat mode then, and the game gives those free levels at load (OpenJK wp_saber.cpp WP_InitForcePowers; Ania's log: "Current forceHeal level is 2"); our menu only ever raised levels. Every power is now set to its exact level. Checked that no mission's own scripts give the player Force levels (only the Academy, the tutorial and enemy scripts set any).
- Fixed: in Chandrila a stormtrooper appeared, leapt into the air and fell to his death. The level makes the Force user on that spot (the second enemy of the mission) jump down from a ledge; a soldier put there made the same leap. Spots that a level script makes jump (t1_rail 1, t3_rift 2, t3_stamp 3; Korriban has only Force users anyway) now always stay Force users, like mid-air spots. Found in the game's own level and script files.
- Missions: no more mission Force bonuses (Ania): push, pull, speed and sight no longer rise to 2 or 3 in later missions. Every power is level 1 or your shop level; Jump and saber skills stay full. What missions need was checked in all 22 levels and the game's code: Force-moved doors and objects (push or pull, 8 missions) and Force Sight triggers (Chandrila) work at any level; a higher level only reaches further (push/pull 384 units at level 1, 512 at level 3). Nothing in a level needs Speed. Not played: a push/pull target placed far from where you can stand could need a step closer.
- Missions: Force users are now 22-32% of the swappable enemies (was 15-25%; Ania: +7). More Force users (50%) unchanged.
- Missions: at least one Force user in the first 30 enemies, and never 30 enemies in a row without one, on top of the share. "In a row" means by distance from where you start, an estimate: a level file has no play order. A computer check of 200 builds per mission: the first Force user is on average enemy 1 to 5 (worst case 19), the longest stretch without one is at most 30 (was up to 37).
- Missions: pure casters (Force users without a lightsaber) are at least 6 enemies apart in that order and never two in the same group (Ania: two casters in one room).
- Rewards (Ania): missions pay 10 per Force user, 5 per soldier, 2 per droid (were 10-15, 3-6, 2-4) and 1000 for a win (was 1200; menu tooltip updated). Arenas pay 15 per kill (was 10-15), in our rules and in the menu's fallback. Clear rewards in arenas unchanged.
- New Tools/test_mission_levels.ps1: builds every mission's level copy offline and checks the above.

## 2026-12-09 (Credits)
- New `HOW TO RUN.txt` with the Unblock steps, at the top of the zip and next to the launcher (it was only in a subfolder's README before). No "Run anyway" step: with Smart App Control on there is no such button. Not built or run yet (make_dist.ps1 change untested).
- Main menu: CREDITS now opens a credits screen that rolls slowly (mouse wheel scrolls, BACK or Esc closes): Jedi Millennium by Marcin "Durago" Tomala, a gold spacer, then Jedi Academy's own closing credits. The 'uses your own copy' line is gone. The game's credits are read from the player's install (strings/english/credits.str), not copied into our files. Not run yet on Windows: only checked by reading the code and the real credits file's layout.

## 2026-12-09 (Playtest: Korriban and the last mission)
- Dismemberment now cuts off arms, hands and legs only (game level 2, was 3). At level 3 the game also cuts heads and waists, but on custom-look characters (Twi'leks, Zabraks, Kel Dor, Rodians, custom humans) the head stayed on the body as well: the game's own code looks for a body part named "head", and these models name theirs differently. That can't be fixed without changing the game's program. Tooltip updated. Checked in the game's source code. Not played.
- Enemies: Republic: the Sith Twi'leks on your side stay white, with heads 2, 3, 4, 7 or 8 only (a2, a3, a4, b3, b4). Staff users always have head 8, single and dual saber users one of the others, so the two don't look alike. Checked offline (kor1 character file). Not played.
- Enemies: Republic: Rosh (on your side) is Rosh again (was a Reborn), in the red outfit the game ships for him, with a red saber. The dark Rosh you fight stays as in the game. Checked offline. Not played.
- Enemies: Republic: Kyle is Kyle again (was Desann's model), in the red outfit the game ships for him, with his normal face and his own saber in red; the same in cutscenes, the boss fight and the briefing. Checked offline (kor2 files). Not played.
- Enemies: Republic: Luke is Luke again (was a Reborn twin), in the red outfit the game ships for him, with his normal face and a red lightsaber; the mission briefing shows him the same way. The outfit is a private skin file made from the game's own two Luke skins. Checked offline in the character file. Not played.
- Kill counts: the boss Kyle (last mission, Enemies: Republic) now counts as a Force user kill; the game files list him on your side, so he was never counted. An enemy whose level script sets its own death script now reports its death through its target instead (the script would have replaced ours). Checked offline in kor2. Not played.
- Kill counts: the menu now reads the game's log only in whole lines, so a kill line the game was still writing can't be cut in two and missed. Checked with a small test file; not played.
- Main menu: the Enemies: Republic tooltip now says you play as a Dark Jedi fighting both the Sith cults and the last of the Jedi (was: the Sith took over).
- Enemies: Republic: Kyle's look-alike (cutscenes and the boss fight) uses Kyle's own single saber again, in red, instead of the red staff; the staff dropped his saber's lock, parry and disarm bonuses and his three styles (his boss moves don't need the saber). Checked offline in the kor2 files. Not played.
- Main menu: button click and hover sounds 60% quieter (Ania: too loud). Music unchanged.
- Fixed: Tavion's scepter beam fired nothing, and other boss specials could be missing, with Enemies: Republic. The game gives a boss its special attacks, effects and toughness by its character name; our bosses had new names. Now the game's own boss entries are changed in place (private copies), names kept. Checked offline: kor2 files (Tavion purple, Alora red Twi'lek, Kothos white Kel Dor). Not played.
- Fixed: the boss Kyle in the last mission (Enemies: Republic) kept his own look in the fight; he now has his look-alike and a red staff, like in the cutscenes. Checked offline. Not played.
- Fixed: a hidden problem where Realistic lightsabers deleted the compact character files, which could bring back the Korriban 'make the .npc files smaller' error on the next start. All character file copies are now written in one place, fresh on every start.
- Fixed: the last mission played the game's closing credits and then started again. The credits are now replaced by our win: the menu sees the ending and shows MISSION CLEARED. Not played (a test start of the ending script from the console didn't run it, so this is untested).
- Fixed: Force users we put on Korriban (and some other levels) stood still until you came close; the level's 'don't chase' scripts are no longer given to them. Not played.
- Fixed: Drain, Protect, Absorb and Rage were missing in missions unless bought; every non-lightsaber power now starts at level 1 at least. Not played.
- Crosshair is drawn round on wide screens (the game stretched it sideways): a private shader squeezes the game's own crosshair pictures by the screen's width. The shader loads without errors in a test start; the look itself is not seen yet.

## 2026-12-08 (Escape and brightness)
- Mission start: you can move right away. Our start-up commands waited up to about 9 seconds in total, and the game's waits hold key presses too; now about 1.5 seconds, and their lines are hidden from the screen (still written to the log). Not played.
- Enemies: Republic (Korriban and others): the Jedi enemies and the Sith Twi'leks on your side get the highest aggression, so they attack instead of standing and staring. The stare is the game's own lightsaber AI waiting for an opening (both sides had medium aggression); teams were checked and are right. Checked offline: kor1 character file. Not played.
- Fixed: Korriban (any mission) stopped with "make the .npc files smaller": all character files share one fixed space in the game. Our file is written compact (56 KB -> 35 KB; the Sith Twi'leks use two fighting kinds, students and masters, instead of four), and the game's own character files get compact private copies under the same names (only comments and spaces removed). All together 131 KB, less than the 137 KB that worked before. Not played.
- Enemies: Republic: the Jedi on your side (Korriban, Academy) become Sith: white Twi'lek, random head, last torso, third legs, red lightsabers of a random type (one, two or a staff), female voice; each Jedi kind (student, trainer, master) keeps its fighting. Kyle, Luke and Rosh keep their own look-alikes. Checked offline: kor1 24, kor2 11 changed. Not played.
- Enemies: Republic bosses (Ania's picks): Tavion keeps her look with a purple blade (all three of her kinds); Alora is a red Twi'lek (head b3, torso b1, legs a1) with yellow blades; the Kothos twins are white Kel Dor (head b1, torso e1, legs d1). Fighting style, weapons, health and voices stay. Rax, Lannik Racto, Boba Fett and Ragnos stay as they are. Checked offline: vjun3 3, kor2 7, hoth3 2, taspir2 12 changed. Not played.
- Main menu: the Enemies button's tooltip tells the story of the chosen side (Republic: alternative timeline, the Sith rule; Sith: default timeline).
- Found why details were low: the game runs its own low.cfg (low textures, low-poly models, 16-bit colour, 11 kHz sound, no shadows/marks) on Ania's PC at start; the game program holds an old-card check with that command. The private copy now has its own low.cfg with full detail, which the game runs instead (its saved config showed s_khz 11 and the other low.cfg values). Couldn't make the game run low.cfg on the test copy, so the override itself is not seen working yet.
- Full detail always: characters and models use their most detailed version at every distance (r_lodbias -2, r_lodscale 20), curved surfaces smoother, and dynamic lights, light flares and wall marks (blaster scorches, saber burns) are on. Ania's saved game config had the game's low-detail values back (lodbias 2, lodscale 4), so the menu also sets them again once the game runs. Not played.
- Allies whose death fails the mission have 4 times their health: Chewbacca (t1_sour), R5 (t1_surprise), the 16 prisoners (t2_rancor), Kyle (t3_byss, vjun1, vjun2). Found from the game's scripts; checked offline in the level copies. Not played.
- Enemies: Republic: Kyle's look-alike fights with a red staff (two-bladed lightsaber, staff style); two sabers (first try) were too busy to look at. Checked offline in the character file. Not played.
- Flying rocket troopers in missions become Force users (same mix: mostly lightsabers), except those over a deadly fall, which stay. Checked offline: t2_wedge 4, t3_byss 1, taspir1 9, vjun2 5 changed. Not played.
- Fixed: menus had no text, buttons or cursor. The game's main menu file also holds the fonts and cursor for every menu; our copy now keeps that part of the original. Checked offline that the file is complete; not played.
- Escape pressed while a level loads (or mashed on the briefing) no longer lands in the game's own main menu. In missions that menu is now the briefing again (a click starts the level); on the Character screen and in the arenas it is a black screen with one BACK TO THE MENU button. Esc does nothing there. Other Esc places checked in the game's menu files: pause screens, mission failed, Character and lightsaber screens already lead only to our screens. Not played.
- Brightness: the game now changes brightness inside its own picture (r_ignorehwgamma 1) instead of the screen-wide colour curve that Windows, the graphics driver and its overlay share; colour depth 32-bit instead of the game's 16. A bright curve left from an earlier game is reset at start. The log writes the screen curve 15 s into each game (normal 32896) to help find the cause if it stays bright. Not played.

## 2026-12-08 (Ania's fifth list)
- New default character: Zabrak female, last head/torso/legs (head_c1, torso_f1, lower_d1), saturated yellow, single lightsaber (first hilt) with a green blade. Players who already chose keep theirs.
- Default Brightness back to the original (10 = 1.0), existing players too. Measured: in a windowed Character screen the game sets the screen's brightness curve exactly as asked (0.8 gave the expected darker curve).
- Steam copies: before a game or the Character screen starts, the menu checks that Steam runs with a signed-in account; if not, a window says to start Steam and sign in (to the account that owns the game). Not tested with Steam closed.
- Keys: V is a second Use Force power key; the camera switch moved from V to B (for players who never changed those two keys too).
- Alt+Tab out of the game works again: the menu no longer pulls a minimized game back in its first minute (it still does when the NVIDIA overlay is in front).
- Settings > Sound now sets the menu's own volumes too (Sound effects: clicks; Music: menu music), at once.
- Saber Throw in missions is set exactly to the shop level (at least 1). It stayed at 3: with Dismemberment on, levels load as cheat levels, which give more Force. The game's code treats one and two sabers the same for throw levels.
- Changed enemies lose the SHY flag (crouching in cover until you come close; seen on Hoth).
- A won mission or arena pays a difficulty bonus: 50 credits per level (Padawan 50, Jedi 100, Jedi Knight 150, Jedi Master 200), shown as its own line on the end screen.
- Force users no longer float where they appear: a soldier's "drop to the floor" spawn flag means "hang from the ceiling until you're seen" for Force users (game code, NPC_spawn), so it is cleared when a soldier's spot gets a Force user. Mid-air spots keep the game's own Force user with Sith. Not played.
- Sith Force users: 1 in 4 is a caster without a lightsaber (grip, lightning, drain cultists), the rest have lightsabers.
- Main menu music: the Jedi temple's quiet music (yavin2 explore) instead of an action track.
- Saber Throw can be bought (levels 2 and 3) in the shop, on its own row at the top; the shop window is one row taller. It starts at level 1 in arenas and missions (missions that give more keep theirs). Rendered offline and checked.

## 2026-12-07 (Ania's fourth list)
- The Academy interlude (t1_inter, only a cutscene) is no longer a mission.
- No pre-rendered videos play at all (mission start videos included). Checked offline: none of the 154 prepared scripts has a video left.
- Mid-air spawn points (where a Force user jumps in) only get Force users, so no soldier falls to its death there. Checked offline on every mission level: such spots found in t2_rogue (2), t3_stamp (1), vjun3 (8), taspir1 (1). Not played.
- Default Brightness is 8 (existing players too).
- NVIDIA overlay popup at game start: for the first minute the menu puts the game back in front when it is minimized or the overlay is in front. Not tested with the overlay.
- A won mission now ends with our MISSION CLEARED screen: the game's own story screen and mission choice no longer come up (the level's end loads the Academy, which the menu catches, as in the Tutorial). Checked offline that the level copies are changed; not played to the end.
## 2026-12-07 (Ania's third list)
- Missions without More Force users: 15-25% of the swappable enemies are Force users (was 10-20%).
- Shop: help text "Click to buy or refund an upgrade or weapon." and the keep-until-you-die line, centred and bigger. Force level circles: the mouse shows the game's own blue button glow (gfx/menus/menu_buttonback) behind them; a level whose level before it isn't bought (level 3 before level 2) is nearly black and can't be clicked. Rendered offline and checked.
- Main menu: every button now shows a short tip in a small box under it (the menu had none; only Settings did). Rendered offline and checked.
- Main menu Enemies panel: a small (Normal) under Sith, (Hard) under Republic, (Normal or Hard) under Random. Sith stays the default.
- Mission win pays 1200 credits.
- Single lightsaber: all three fighting styles (fast, medium, strong) in missions and the Tutorial.
- Cutscene skip froze Nar Kreeta's first cutscene: at high speed the cutscene ended before our "developer off" command ran, so the game opened a menu and paused. The switch now goes through the game's video command with a missing video (it only logs a line). Tested in the game: Nar Kreeta and Sour Run skips work, developer mode comes back on.
- Videos at mission start (Hoth, Kril'dor, Blenjeel, Taspir, Vjun; Korriban plays its own at once anyway) now start the moment the opening cutscene begins, instead of a few seconds into it; the game pauses for them. Tested in the game on Kril'dor and Hoth: the video plays first, then the cutscene. (Playing it before the level loads was tried: the game ends a video started that way at once.)
- Baron Durago: one staff lightsaber (the game's "dual_1" hilt), the ordinary Jedi bot fighting style (Kyle's style was stronger than the other bots').
- More Force Users off by default; "Lightsabers cut off limbs" is now "Dismemberment"; subtitles on by default (set once for existing players too).
- Main menu: More Force Users and Dismemberment checkboxes under Character/Settings, smaller Difficulty/Enemies panels, title higher with "by Marcin "Durago" Tomala". Rendered offline and checked.
- What you bought in the shop stays yours until you die or fail a Mission or Arena; a win or quitting keeps it. The shop says so in one line.
- Arenas: a flying rocket (and a flechette shell) blacked out the level in our on-screen code (the game's own draws them fine; tested). Their spinning in flight was the only thing that differed: they now point along their flight without spinning. Tested in a test Duel Arena: rocket and flechette fly with the level visible; the other weapons were fine before too. Bought weapons are also put on the level's list of items in use, so their look loads with the level.
- Arenas: the game's player setup screen no longer flashes up before the match (our screen code doesn't open it in our arenas; the start file joins the team), and neither does the "SPECTATOR, choose Join" line.
- Arena loading screens show our own rules (mode, kills to win, lives, your shop items) instead of the game's lines about Force rank and saber only, which were wrong for our arenas.
- Arena bots: Force users no longer run from the player (the stock bots run to look for a gun when they only have a lightsaber; our arenas have none). A bot with no enemy in sight heads for the player along the map's bot routes and fights anyone it meets on the way. Not tested in the game yet.
## 2026-12-07 (night: Ania's tweaks)
- Random enemies: the mercenary with the concussion rifle (exploding blue shots) is out of the Republic soldier pool.
- Skip cutscenes setting removed (Space skips a cutscene); old private script copies are cleaned up at the next start.
- More Force users is on by default (also switched on once for existing players).
- Enemies: Republic in the Tutorial too: Kyle, Luke and Rosh are shown as their Sith-side look-alikes, as in missions; the briefing speaker as well.
- Enemies: Republic: the protocol droid is the game's own black Imperial protocol droid (same body, so its scenes still work), in levels and on the briefing.
- Screen brightness: the game brightens the whole screen while it runs and puts it back only when it closes by itself. When our menu ended a game (end of a mission, or my test runs), the screen stayed bright. The menu now remembers the brightness from before the game and puts it back when the game ends (a screen left too bright by an earlier game counts as normal). Tested in the game: normal 32896 -> in game 42662 -> after the game was ended 32896.
- Tutorial: "Choose Force Power = X/Z" and "Use Force Power = F" at the top middle of the screen (the keys from Settings > Controls), the game's own on-screen text, renewed every 2 seconds. Tested in the game: both lines show, medium size.
- Cutscene skip (Space) now works the game's own way: the picture stops instead of racing ahead, and the scene jumps to its end. Our script copies switch the game's "developer" mode off while a cutscene's camera is on (148 cutscene scripts), because that mode stopped the game's own skip from freezing the picture and cutting the voices. Tested in the game: Sour Run's opening skipped in under half a second, the player could move afterwards, and the log shows developer mode back on. Not done: a black screen with "Skipping..." (the game program has no way to draw it from our files), and Kyle's Force Push hint in the Tutorial is not a cutscene, so it can't be skipped (same as the original game). Not heard: whether every voice line stops (no sound in the test).
- Enemies: Republic: Chewbacca (Sour Run) is a Trandoshan with Chewbacca's growls.
- Duel Arena: new bot Baron Durago (human, last head, last torso, first legs, two first-hilt lightsabers). Orange look and orange sabers on Enemies: Republic, red look and red sabers on Enemies: Sith. Kyle's fighting style; his voice is the model's own (a bot's voice comes from its model, so Kyle's voice isn't possible).
- Duel Arena: no team looks at all now (rules change), so every bot keeps its own look and colour, like the player.
- Offline checks: a Republic t1_sour copy has its Chewbacca entries set to the Trandoshan; the bot list has Baron Durago in orange (Republic) and red (Sith); the model parts and saber exist in the game's files. Nothing run in the game.
- Offline checks: the Tutorial level copy has 8 look-alikes (Kyle, Luke, Rosh); a Republic t1_sour copy has 2 Imperial droids and no concussion mercenary. Nothing run in the game.

## 2026-12-07 (Ania's second playtest list)
Checked without starting the game (Ania is using the computer and does the playtesting): script parse, offline builds of the level, pause screens and saber script, and the rules edits run against the OpenJK source. Nothing below was run in the game yet.
- Use key no longer stuck. Space was "jump + tap of Use", but the game's key code never let go of a Use pressed that way, so Use stayed held: things got used on their own, the "use" pose stuck, strafing without moving forward leaned instead (the game leans while Use is held), and cutscenes started their skip by themselves. Space now presses and releases Use with its own key number. Most likely also behind the cutscenes that could not be skipped, the video cut short on Korriban and odd cutscene camera moves.
- Settings sliders work again (a rounding bug turned every click into 0 or 1).
- Mission start error with Skip cutscenes + limbs on (an empty enemy list in a level made the randomizer fail) fixed.
- Tutorial starts at Kyle's Force training (yavin2) and goes to the Academy next.
- Shop: a weapon costs 100; Force levels 100 / 200 / 300.
- Field of view 90 is the default (also set once for existing players).
- Free Arena: 7 bots on every map, kill target 10, 15 or 20 at random.
- Arenas use the look from the Character screen (model, head, torso, legs, colour); it is set again after the multiplayer join screen, which picked Desann.
- Duel Arena: you keep your own look, colour and lightsaber colours, and the enemies keep their own lightsaber colours too (no more all-red); enemies still get the red team look (rules change: needs the rules build on GitHub after a push).
- The mission that takes your lightsaber gives back the one you chose (hilt, second saber, colours), not a plain single saber.
- Blaster pistol: always given in missions too. In arenas it was already given (the game log shows it); it is on the mouse wheel.
- Esc in a mission or arena: the pause screen has RESUME and MAIN MENU; MAIN MENU closes the game and our menu comes back. Save, Load, Controls and Setup are gone from it.
- Grey Sith with white stripes: three enemy types from the original game whose looks are missing (RebornAcrobat, RebornFencer, RebornForceUser) are out of the enemy pool.
- Enemies: Republic (Ania): the Korriban missions follow the dark side ending (the scripts that choose it first mark the light side as failed, as the game's own Taspir script does when you turn). The Sith side's people shown in place of the Jedi students now look like Desann and carry red lightsabers; the Jedi enemies keep their own colours. Offline check: the 10 Korriban script copies start with the dark-side line and are taken away again with Enemies: Sith.
- Single player limbs (Ania saw none): with Lightsabers cut off limbs on, the game's realistic level goes from 1 to 2, where any lightsaber hit can cut (at 1 the game almost never cuts). Read from the OpenJK source; not seen in the game yet.
- New setting: More Force users (Game tab): half of the swappable enemies in a mission use the Force; enemies the story needs are untouched. Offline check on Dosuun: 33 of 65 instead of 7.

## 2026-12-06 (late: death screen, checkpoints)
- The game's own death / mission failed screen no longer flashes its Load buttons (a private copy of that screen keeps only the title and the reason).
- No checkpoints: the game's checkpoint saves (target_autosave, which also show the checkpoint popup) are taken out of every private level copy. Tested without starting the game: the Vjun 1 copy has none left and the screen file is complete. Not tested in a running game yet (the computer was in use).
## 2026-12-06 (night: Ania's playtest list)
- Arena, Mission and Tutorial start again (they only opened the game's main menu). Cause: the original game ignores a long start line (948 characters failed), so the start settings were dropped. Now only the folders go on the start line; everything else is in the start file. Missions also wait 30 frames before opening the briefing, because the game opens its own main menu a few frames in. Tested: Free Arena, Duel Arena, the Vjun 2 mission (briefing, real click, level) and the Tutorial, from the real menu.
- No more console text on screen in game (`con_notifytime 0`; the log the menu reads is still written). Tested: in-game screenshot.
- Skip cutscene: Space (the game only skips on its Use key, so Space is bound to jump plus a tap of Use). Esc can't be bound: the game keeps it for its own menu. Enter is no longer Use, which most likely caused the "sped up" cutscene starts and ends (that is the game's skip fast-forward). Tested by command, not by a real key press.
- Difficulty and Enemies: one button each, cycling 1-2-3-4. The lightsaber icons no longer slide off at the top level.
- Settings in tabs: Game, Graphics, Sound, Controls, Missions, Arenas. Added: field of view, screen and resolution (your screen, modern sizes), draw distance (Original / Far 4x / Very far 8x: private copies of the level files with a longer view limit, plus more model detail far away), brightness, glow, shadows, v-sync, frame limit (60/85/120/144, 85 is the game's own), volumes, mouse speed, invert mouse, subtitles, limbs. Controls tab: 22 actions, two keys each, click a box and press a key or mouse button, Delete clears, DEFAULT KEYS. Settings are written into the private copy's game settings file before each start. Found and fixed while testing: the settings writer used a wrong folder, so before this nothing was written. Tested: every tab rendered; the arena game's settings file had the new keys and values. Not tested: draw distance on screen.
- Arenas show the game's place names.
- Shop: two tabs, FORCE and WEAPONS, with much bigger text and icons; the "in the arenas" line is now "Jump and lightsaber skills are always full." Tested: both tabs rendered.
- Character: now the game's own two screens (character with 3D model, then lightsaber), opened in the game itself from private copies of its menu files. The campaign buttons are gone; BACK goes back to our menu; DONE saves and closes the game. Ten new colours come first in the colour list (it has the game's own scroll bar); red joins the lightsaber colours; all saber types (one, two, staff) can be picked, and two sabers carry into arenas. Tested in the game with real clicks: red colour and red blade saved, then dual sabers saved; an arena started with two blades. Found while testing: the game reads a species' colour list into a small fixed space, so the list is written in a short form.
- Lightsabers cut off limbs (Settings > Game, on by default): the game's limb switches. The single-player switch only holds while cheats are on, so with this setting missions load as "dev" levels with cheats on. Tested: the switch stays on in a running mission. Not tested: seeing a limb cut off.## 2026-12-06 (evening: mission kit, YOU FAILED, scanlines)
- Missions: push, pull, speed and sight start at the level the campaign gives at that point (tier 1 missions 1, tier 2 missions 2, later missions 3; read from the game's academy3/academy5 scripts give_neutral_level2/3). Kit check: every mission's needed weapons are in the level (the only walls that need heavy weapons are in t2_dpred, which has a rocket launcher and det packs).
- YOU FAILED: private copies of the game's 7 scripts that fail a mission (an ally dies: Chewie, R5, Kyle, Rosh, the t2_rancor elders...) print an invisible line first; the end screen shows YOU FAILED instead of YOU DIED. Tested in game: running t1_sour/chewie_death printed the line before the game's death signal. Found while testing: a failed mission ends exactly like a death in the game's log, so before this it showed YOU DIED.
- Briefing screens: scrolling scanlines (the game's own gfx/menus/scanlines, as on the mission-choice screen); arena screen gets drawn scanlines. Tried the game's static noise too: it covers the picture completely, so it was left out.
- Not done: the animated end screen.
## 2026-12-06 (briefing layout fix)
- Briefing screens (missions and arenas): the text box no longer runs past the panel (the text now sits straight on the game's grid panel, as on the original mission-choice screen) and PRESS ANYWHERE TO CONTINUE sits in the slot under the speaker instead of across the frame. Tested: in-game screenshots of Bakura and Nar Kreeta at 1280x720 windowed, and the Free and Duel Arena screens.
## 2026-12-06 (secret mission removed)
- The secret Sith Lord mission (yavin1b, 0.1% of mission starts after 10 wins) is gone: its pick, level changes, Sith Rosh and student Rosh characters, win script, briefing text and end-screen title. Leftover files from earlier versions are removed when a mission starts. The secret duel (Sith Rosh as the last Duel Arena wave) stays. Tested: a Tatooine mission level builds for both enemy sides and its briefing is written; not tested in a running game.
## 2026-12-06 (later: briefing screen, Random enemies, mission powers, and the rest of the list)
- Briefing screen before every match, built from the game's own mission-choice screen parts, PRESS ANYWHERE TO CONTINUE. Missions and the tutorial: shown inside the game (a private menu file `ui/jm_brief.menu` plus a private copy of the game's menu list), with the planet (or the level picture), the official briefing text and the character who gives the mission (Kyle, Luke, the protocol droid or Wedge) talking with his own voice line; with Enemies: Republic Kyle is shown as Desann, Luke as the Reborn Master and Wedge as an Imperial officer. Clicking starts the level (the game's own `startmap`). Arenas: the same look drawn by our menu (map picture, map name, rules, enemy side). Tested: screenshots of the in-game screen for Tatooine, Bakura (both sides) and Hoth; the level start and our after-start commands run from the screen's script; the arena screen rendered. Not tested: a real mouse click on either screen (no screen access for me at the time).
- Enemies has a third choice, Random: each match picks Sith or Republic.
- Missions: Force Jump, saber attack, defence and throw are full and every power the game reports is at least level 1 (a bought or the mission's own higher level wins). Found while testing: a mission started from the menu had every power at 0, even Force Jump (t3_rift). Tested end to end in t3_rift: the game reported the 0s and our commands set the new levels.
- Realistic lightsabers: bosses and big monsters (Tavion, Alora, Desann, Kothos twins, dark Rosh, Ragnos, Boba Fett, Galak, Kyle boss, Rancors, Wampa, AT-ST, Mark I/II) get 1.5x health in private copies of the game's character files, so for them the sabers act as x20 instead of x30. Tested: the files load with no warnings (t2_rancor).
- Frame rate fixed at the game's own default of 85 in missions and arenas (Quake 3 engine games tie jump height to frame rate). Dismemberment on in missions (`g_dismemberment 3`) and arenas (`g_dismember 100`, `cg_dismember 2`). Not checked on screen.
- Tutorial: a non-single saber is replaced by the first single hilt in your colour.
- Free Arena: kill target and bot count by map size (small 5 bots / 15-20 kills, medium 6 / 20-25, large 7 / 25-30; size from the level's bounds).
- Character screen: 9 more colours (black, red, orange, yellow, green, cyan, blue, purple, pink) after each species' own.
- Push-capable enemies away from cliffs (heuristic): enemies within 384 units of a kill zone (trigger_hurt) below their feet never become Force users; floors under a whole level are ignored. Not used in kor1/kor2 (all Force users there).
- Not done: the animated end screen and the 2 s slow-down, the Secret Rosh extras (later scrapped with the secret mission).
## 2026-12-06 (batch before the playtest: skip cutscenes, realistic lightsabers, full tutorial)
- Settings: two new checkboxes, Skip cutscenes and Realistic lightsabers (both off by default), and a short tip under the list when the mouse is over an item.
- Skip cutscenes: private copies of the game's cutscene scripts (25 of them, made once from your install into `Cache\skipcin`) start with what pressing a key in a cutscene does: run the scene's own skip script and fast-forward until the camera is back. Tested (Windows 11, SAC on): the intro level yavin1 went from 108 s of talk and videos to about 12 s, then the temple loaded normally. Not checked in other missions.
- Realistic lightsabers: private copies of all saber files (17 files, 30 sabers) with 30x damage, for you and enemies. Checked: every saber got the line and the game loads them with no warnings. Not checked in a fight (that the damage really changes).
- Tutorial is now the whole intro series: yavin1 (shuttle) -> yavin1b (temple) -> yavin2 (Force training), using the level ends of private copies (the talk-only academy1 is left out). At the end of the training the menu shows TRAINING COMPLETE. Tested: yavin1b's end loads yavin2, yavin2's end is caught by the menu (academy2). Not played through by hand.
- Mission pool: Boba Fett (t3_bounty) and Sandworm desert (t1_danger) added, off by default. Secret mission chance is now 0.1% (was 1 in 20).
- Not done: the push-enemy cliff check and the cheats joke (see the thread notes).
## 2026-12-06 (Settings, Character, missions with random enemies, secret duel)
- Shop: the help text is at the top; the font is drawn smoother (exact glyph places, good scaling, no bleeding from the next glyph). Bought guns and Force levels already go to the next match of any kind, missions included (the higher level wins).
- Character screen: species (6 of the game's own), face, torso, legs, colour, saber colour and hilt; used in missions and arenas. Checked: the choices are saved and a red saber was seen in hoth3. The species was not checked on screen.
- Settings screen (new): tick which missions, Free Arena maps and Duel Arena maps can come up (All / None, one always stays on), menu music on/off, play in a window (80% of the screen). Tested on screen: the lists, "ONE MUST STAY ON", only Bakura left ticked -> the mission started on t1_fatal, windowed start in a 1536x864 window.
- Missions: the menu writes a private copy of the level with a new list of who is where (appended to the level file; the game's own files are not touched). Enemies are randomized by the rules in DECISIONS: all swappable enemies become soldiers of the chosen side, 10-20% Force users (max 2 per group), all Force users in kor1/kor2. Never changed: bosses, allies, key carriers, rocket / hazard troopers, Tusken, cutscene-only characters, names and scripts. Enemies: Republic uses mercenaries and Jedi that fight you (our copies of the game's Jedi with the team switched, in `ext_data/npcs/jm_swap.npc`).
- Missions pay for kills now: every enemy reports its death through a tiny script of ours (`Mission/scripts/jm_k*.txt`) that sends an invisible centre-print line, which the menu reads from qconsole.log. Force users 10-15, soldiers 3-6, droids 2-4, +300 for the mission. The end screen shows the three counts.
- One life in missions: when the game switches to its death music the menu ends the mission after 3 s with YOU DIED (a failed objective kills the player in this game, so it shows YOU DIED too).
- Secret duel: after 10 won Duel Arenas, 1 match in 4 ends with Sith Rosh alone as the last wave (top bot skill, Rosh's looks in red, red saber, Tavion's fighting style) on an Empire map (Imperial Shaft, Imperial Control Room, Vjun Fuel Processing, Generator Room). Winning: SECRET SITH LORD DEFEATED, +1000. The bot entry is added to a private copy of the game's bot list.
- Tested (Windows 11, SAC on): t1_sour, t1_fatal, t2_wedge Sith and Republic levels load; the game lists our types (StormTrooper, STOfficer, cultist_grip, human_merc_cnc, Trandoshan, jmr_jedimaster...); kill lines read and paid (+4 for a soldier); a player death gave YOU DIED. Not tested: playing a whole randomized mission, enemy Jedi actually attacking, the secret duel in play.
- A full screen game can't be copied for the end picture (the copy shows an old frame), so missions use it only when playing in a window.
- Secret mission (yavin1b, DECISIONS): after 10 won missions, 0.1% of mission starts pick it. The cultist whose death starts the ending is Sith Rosh instead (Tavion's style and powers, Rosh's red looks, red saber, Rosh's boss voice, 700 health); his defeat ends the mission: SECRET SITH LORD DEFEATED, +1000, counts as a won mission. The ending cutscene never runs. The friendly Rosh looks like a random male Jedi student (Enemies: Sith) or the Reborn pick (Enemies: Republic), so there is only one Rosh; his voice stays. Checked: the level copy builds (1 Sith Rosh, the student look-alikes) and loads with no errors. Not played through.
- Cutscene look-alikes now also work for allies the level places by class (Kyle, Luke, Rosh, Jedi, prisoners), not only by name.
## 2026-12-05 (missions keep the higher level, saber in Dark Predicament)
- Missions: a bought Force level is only used when it is higher than the mission's own. The game is asked for its levels after loading (it writes them to qconsole.log), the menu reads them and writes `jm_give.cfg`, which the game runs a moment later. Tested in t2_dpred: the game reported Push 0 / Grip 0, the menu gave Push 2 / Grip 2.
- t2_dpred (you start with no weapons): you get your lightsaber anyway, through our own level script `Mission\scripts\jm_saber.txt` (compiled by `Tools/ibi_compile.ps1` into `Mod\scripts`, run with `runscript`). Picking up the saber item instead crashed the original game (tested twice). Tested: no crash; not seen on screen yet (the intro was still playing after 2 minutes in both the test and a run without our script).
- Fix: a variable name clash (`$guns` / `$GUNS`) dropped bought guns in missions.
- Enemies: Duel Arena bots hunt the player (idle player killed 3 times in 1:47, YOU DIED end). Free Arena: bots fought each other (10 kills in 2.5 min) but never came for an idle player at the spawn.
- Cutscene swap picker: `Tools/make_picker.ps1` puts `Cutscene swap picker.html` in `Jedi Millennium Data\picker` with the game's character icons copied from the player's own install (the folder is left out of the zip). Click who replaces Kyle, Luke, Rosh, the Jedi students and the prisoners; Copy gives one line to paste back. Checked: the page renders with all 23 pictures (headless Edge).
- Story Clothes: tried and taken out again. The original game puts you in snow gear on hoth2 / hoth3 by the level's name inside its own program (jagamex86.dll); a renamed private copy of the level still showed the snow gear and loses the level's cutscene animations (they are looked up by level name too).

## 2026-12-05 (end screen, planned waves, missions use the Shop)
- Duel Arena waves are planned at the start: 1 enemy 70%, 2 enemies 20%, 3 enemies 10%, at least one wave of 2, a wave of 3 at most once and never first; the sizes add up to the kill target. Checked with a computer run of the same plan 20,000 times: no plan broke a rule.
- Clear rewards x10: Free Arena +300, Duel Arena +200, Mission +300. A loss keeps only the kill money.
- New end screen after every match (4:3 window): the match's last picture blurred and darkened, the result title, kills, money earned and the new total, Continue (or Enter / Space / Esc). Our rules take the picture when an arena ends.
- Missions now use the Shop: bought guns (with ammo filled) and bought Force levels are given right after the level loads (the game's cheat switch is on only for that moment). The training keeps purchases for later. Shop text updated.
- Tested on Windows 11 with SAC on (0 blocks): Free Arena loss showed YOU DIED with kills 0, +0, total, on the blurred match picture; Continue went back to the menu; with no picture it falls back to the menu background. Duel Arena started wave 1 (size 1). Missions (Vjun 3, t2_wedge): "Obtained E11-Blaster Rifle" and "Obtained Imperial Heavy Repeater", the repeater on screen in hand, Push 3 and Grip 2 read back from the game. Not tested: a win, the "+N" animation, a whole Duel match of waves, ammo amounts after "give ammo" in a mission.
- Test note: test commands with `wait` hold up the game's command queue, so the end picture is only taken in tests that don't still have waits queued.

## 2026-12-05 (arena HUD)
- Our own screen code (cgame QVM, built from OpenJK's 2013 cgame by the same GitHub build as the rules; `Rules/src_cgame`, call table made by `Tools/gen_syscalls.ps1`). Arenas show, top-left: money (gold), kills X / Y (green), lives as red icons (lost ones faded), a "+N" that flies into the money counter and counts it up (sound `menuroam`), and a "WAVE N" banner in Duel Arena (sound `enemy_saber_on`). Pictures from the game's menus via `shaders/jm_hud.shader` in our pk3. The game sends the numbers in the cvar `jm_hud`.
- Arena money is now rolled by the rules (10-15 per kill, +30 Free / +20 Duel for a win) so the HUD shows the same money the menu pays.
- Build fixes for the QVM compiler: folder-qualified includes, a static 80 KB buffer (32 KB locals limit), no initialized shorts, `atan` / `powf` / `tanf`. pk3 entries now use "/".
- Duel waves wait until the wave's bots have joined (they come from the command queue).
- Tested on Windows 11 with SAC on (0 blocks): the original `jamp.exe` loads `vm/cgame.qvm`; Free Arena showed money 1250, 0 / 20 and 5 lives with one faded after a death; Duel showed WAVE and the counters; 87-90 fps (same as before, the game's frame cap). Duel: an enemy that fell to its death counted as a kill (+15) and was removed after it died, the rest of the wave stayed. Not tested: the "+N" animation and the wave sound on screen while playing, a win.
## 2026-12-05 (arena targets, lives, Duel waves)
- Free Arena: 5-7 bots, win with a random 15-30 kills (only the player's kills count), 5 lives. Duel Arena: waves of 1-3 enemies (a 3 is rare), the next one 3 s after the last enemy is gone; win with 10 or 15 kills, 3 lives. Duel Arena now runs as Team Free For All on the duel maps (enemies on red, player on blue) so the enemies don't fight each other; a beaten enemy leaves a body and doesn't come back.
- Every death costs a life; you come back after 3 s. Out of lives: "YOU DIED" and the match ends. Kills, lives left and waves show as short centre-screen messages (the big counters from the HUD mockup need the game's screen code, a later step).
- The menu pays for the kills the rules count (JM_Kill lines) and takes win/loss from JM_End. If a mode can't start, the menu comes back with a message and writes the reason to launcher.log.
- Fixes: the arena check now runs every frame (it was first hooked into the wrong place); bots count from the moment they connect; a variable name clash broke Free Arena starts.
- Tested on Windows 11 with SAC on (0 blocks), started from the real menu: Duel Arena sent wave 1 (2 enemies) and no new wave while they lived; the player lost lives and came back. Free Arena: 5 deaths -> JM_End lost -> game closed by itself -> menu back with MATCH OVER. Not tested yet (needs someone playing): winning, an enemy staying gone after a Duel kill, the next wave after a kill, the messages on screen.
## 2026-12-05 (the Shop)
- Shop button opens the Shop (the window switches to 4:3; Back or Esc returns): 11 guns at 200 credits each (full ammo), and 12 Force powers with level circles from the game's multiplayer Force menu (white = always yours, yellow = bought). Level 2 costs 200, level 3 another 400. Click again to get the money back. Credits are taken and saved straight away. The blaster pistol, Force Jump and the saber skills are always yours and full.
- Bought items are used up by the next Free Arena or Duel Arena match (missions don't use them yet). `stats.txt` keys `buy_w` / `buy_f` replace the test keys `weapons` / `force`.
- Arena loadout is now always: blaster pistol, saber skills and Force Jump full, the other non-team powers at level 1, plus what was bought.
- Rules fix: a power at a level from the player's profile could stay switched off (seen with Pull); now every power with a level is switched on.
- Checked: the "Player Configuration" pop-up does not show when an arena starts fullscreen from the menu (in-game screenshot 3 s in). Money now shows as 1,500 on every PC (no local number format).
- Tested on Windows 11 with SAC on (0 blocks): bought the rocket launcher, Grip 2, Lightning 3 and Pull 2, got money back for Lightning 3 and the Concussion Rifle (credits right each time, saved at once), then started Free Arena from the menu: the game log showed the player with saber + blaster pistol + rocket launcher and all 16 non-team powers switched on, and the Shop was empty afterwards. Not checked on screen (the test reads the game log). Duel Arena wasn't re-run for this step.
## 2026-12-05 (arenas use our rules)
- Free Arena and Duel Arena now load our rules file (`Mod\jm_rules.pk3`, copied into the private copy; `make_dist.ps1` downloads the latest build and packs it).
- New rules: the player spawns with owned weapons and full ammo (`jm_weapons` bit mask) and owned force powers (`jm_force`, 18 digits); bots keep saber-only and their own powers. Saved in `stats.txt` as `weapons=` and `force=` (the Shop will fill them; Reset clears them).
- Tested on Windows 11 with SAC on (0 blocks), started from the real menu: Free Arena (7 bots) and Duel Arena (3 bots) both loaded our rules; the game log showed the player with saber + blaster + rocket launcher and grip + lightning, also after a respawn. Not seen on screen yet (the test checks the game log).

## 2026-12-05 (our own multiplayer rules file)
- `Rules/`: the multiplayer game code built as a QVM (bytecode the original `jamp.exe` runs itself, not a Windows program) by GitHub Actions (`.github/workflows/rules.yml`); download from the `rules-latest` release.
- Source: OpenJK's July 2013 game code (plain C, GPLv2) + Raven's `bg_lib.c`; our edits in `Rules/edits.sh` and `Rules/src` (QVM settings, small C library, engine call table generated from OpenJK and checked against the retail game DLL: all 149 calls it uses match). Compiler q3lcc patched for 4-byte aligned variables (the 2003 VM needs it).
- Tested on Windows 11 with SAC on (0 blocks): original `jamp.exe` loads it with `+set vm_game 1` and prints `Jedi Millennium rules loaded`; Free For All on mp/ffa1 ran 150 s with 4 bots, the player joined, bots fought (2 saber kills logged). Not yet tested: Duel, long matches, the menu using it.

## 2026-12-05 (shareable zip, bots)
- Free Arena: 5-7 bots (random), exact bot names from the game's bot list (fixed: some Republic names were wrong). Tested: 7 bots joined.
- `make_dist.ps1 -Zip` builds `Desktop\Jedi-Millennium.zip`. Tested: unzipped with a downloaded-file mark, the launcher set itself up and opened the menu.

## 2026-12-05 (first playable build)
- Launcher (`Launcher/`): setup window (finds Steam/GOG Jedi Academy, 7 MB private copy, Desktop shortcut) and the portrait main menu (game art, music, sounds, particles, stats, credits, difficulty, enemy side, Reset, Exit).
- Modes from the menu: Mission (random from the pool), Tutorial (yavin2), Free Arena and Duel Arena (multiplayer, saber only, bots from the enemy side; kills and wins read from the game log, credits paid).
- `Tools/make_dist.ps1` builds the player folder on the Desktop.
- Docs moved to Route A: CLAUDE.md, README, DELIVERY.

## 2026-12-05 (mockup v2)
- `Tools/hud_mockup_routeA.ps1` v2: main menu with framed buttons, KILLS/WINS frame, CREDITS label, textured background; kill pop-up as a 4-step timeline (SP and MP).

## 2026-12-05 (level-script compiler)
- `Tools/ibi_compile.ps1`: our own level-script (ICARUS .IBI) compiler in PowerShell. Tested with SAC on: slow motion and on-screen text worked in the original SP game.

## 2026-12-05 (HUD mockup, Route A)
- Decisions: Sith Rosh = Tavion style + red saber; SP death -> fade, 1 s "N lives left / Respawning...", fade in at a safe spot.
- `Tools/hud_mockup_routeA.ps1`: mockups from real 1920x1080 screenshots and the player's own game art (outputs not in repo).
- Tested: display-scaling fix via `__COMPAT_LAYER=HighDpiAware`; `skippingCinematic` does not auto-skip.

## 2026-12-05 (Route A chosen)
- `docs/ROUTE-A-WORKAROUNDS.md`: every feature with a safe workaround or the reason it's cut (5 small items left cut).

## 2026-12-05 (Route A details)
- Tested on Marcin's PC: MP maps ffa1/ffa3 load in the original SP game; SP enemies spawned there move and fight (short test, open area).
- `docs/ROUTE-A.md`: feature-by-feature breakdown of the free path.

## 2026-12-05 (SAC check on the PC)
- Checked on Marcin's PC: SAC is on; original SP and MP run from a private copy (needs `steam_appid.txt`); our own unsigned exe/DLLs were blocked before (event log).
- `docs/SCOPE-SAC.md`: keep / redesign / cut list for a version without new program files; `docs/SAC-RESEARCH.md`: web research on SAC and code signing.

## 2026-12-05 (night, last)
- Sound picks recorded; in-place vs private copy question answered (no difference for SAC); copy-run check added to the start-here list.

## 2026-12-05 (night, final)
- README: "Start here" list for the next session (SAC test first).
- HUD layout v2 decided (top-left stack, 2x, aligned icons, money fly-in animation, wave sound).
- hud_mockup.py v2 with money animation GIF; sound picks page sent (not in repo: game audio).

## 2026-12-05 (night)
- Recorded Marcin's picks (icons, sky, voice lines, briefing picture, pool defaults).
- Tools/hud_mockup.py: builds widescreen HUD mockups from the player's own game files (output not in repo).

## 2026-12-05 (later)
- Decisions: Realistic Lightsabers checkbox, hover tooltips, pool menus, secret mission on yavin1b, Rosh abilities, kor1/kor2 rules, cliff check, colors.
- Choices page sent to Marcin (icons by category, skies, Rosh voice lines, mission and arena thumbnails; not in the repo: it contains game art).

## 2026-12-05
- Decisions: tutorial series, t1_danger out, step-by-step randomizing, YOU FAILED, shop/money rules, secret mission briefing, character creator, arena respawns, frame-rate check (high priority).
- Picture and icon proposal page sent to Marcin (not in the repo: it contains game art).

## 2026-12-04 (night)
- Decisions: swap exclusions (Tusken, Jawa, heavy troopers), mini-boss weighting, secret Sith Rosh mission and duel, cheats message, tutorial corrected to yavin2.

## 2026-12-04 (late)
- docs/ENEMIES.md: all 207 character types with weapons, Force powers, health, campaign use and randomization pool.
- Decisions: SP arenas first, randomization rules, voices, Skip Cutscenes checkbox, tutorial academy1, yavin1 out of pool.

## 2026-12-04 (evening)
- Marcin's answers recorded in DECISIONS.md; mission scripting scan and SP-arena findings in FEASIBILITY.md.
- Design v1 from Marcin stored in docs/DESIGN.md.
- Feasibility: both SP and MP ran on Marcin's PC; two-engine question noted.

## 2026-12-04
- Repository created. Planning docs: design draft, feasibility notes from the
  first look at the Steam install, lessons from UT Millenium, delivery
  checklist, instructions for Claude (CLAUDE.md).



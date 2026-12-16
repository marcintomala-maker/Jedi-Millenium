# Decisions

Why things are the way they are. Newest first.

## 2026-12-16 (Tutorial fail, arena lives subtitle)
- **Every single player start is closed by the menu on a fail or a death**, Tutorial included: our fail screen copy has no buttons, so the game must never be left on it.
- **Arena YOU DIED shows why** (Ania): subtitle "You ran out of N lives", N = the lives that arena starts with (Free 5, Duel 3).

## 2026-12-16 (Pre-publish rules check)
- **Key carriers become the Elder with Enemies: Republic** (Ania). With Sith they stay the game's own officers (below). The key keeps working: the game gives it when you walk over the body, for any character (OpenJK NPC_reactions.cpp NPC_Touch; sniper deaths drop it as an item, g_combat.cpp G_DropKey), and a key carrier's body is never removed. Only the key sleeve on the arm is missing (the game shows it on Imperials only, g_client.cpp). The Elder fights like the mercenary (jmr_elder).
- **Arena Force levels are exactly the shop's** (DESIGN: Jump and lightsaber skills full, every other power level 1 or bought). The game's default multiplayer profile gave Speed 2, Push 3, Pull 3 and Saber Throw 3 for free, and our rules only raised levels; the menu now sets the profile (`forcepowers`) to the loadout before the map loads.
- Written down from earlier changes (CHANGELOG 2026-12-07/08): **default Brightness is the game's own (10)**, replacing "Default Brightness 8"; **a win pays a difficulty bonus** of 50 per level (Padawan 50 to Jedi Master 200); **the Tutorial is yavin2 only** (Kyle's Force training), replacing the yavin1 -> yavin1b -> yavin2 series.
- **Capture the Flag maps stay out of Free Arena for now** (Ania: maybe in future, docs/PARKED.md); it uses the 5 Free For All maps.
- Missions with Dismemberment on still run with the game's cheat switch on (2026-12-06: the limb setting needs it). Single player shows no "cheats enabled" text anywhere (checked: the string exists only in the multiplayer files). Arenas load with `map`, so cheats are off there; the "CHEATS ARE ENABLED" screen Ania saw was a test start (devmap, extra lives).

## 2026-12-16 (Missing game pictures, key carriers, console lines)
- **Pictures the game itself lacks get a private shader** (`jm_fixes.shader`, written at every game start) pointing at another picture of the game's own. First: the Force crystal icon (green crystal from the Korriban siege icons). No new art.
- **Key carriers stay the game's own enemies** (never randomized): their key is only visible on their own model.
- **`con_notifytime -1`, not 0**: 0 still flashes each console line for one frame.
## 2026-12-16 (Zip layout and Windows security review)
- **Players see only "Jedi Millennium" and README.txt** at the top of the zip (Ania). `Jedi Millennium Launcher.cmd` moved into `Jedi Millennium Data`. The outside security review found a second reason: with Smart App Control on, a downloaded .cmd that is double-clicked is blocked ("Dangerous file extension from the Internet", tested), so players must not be able to click it before Godot has removed the internet mark.
- **`Jedi Millennium.pck` stays next to the exe, hidden.** Godot finds its pack only as `<exe name>.pck` next to the exe or in the current folder, before any setting is read (Godot source, project_settings.cpp `_setup`), and putting the pack inside the exe would break Godot's signature. So the zip marks it hidden (Windows' Extract All keeps the flag, tested) and the start window hides it on first start too.
- **Plain message when Windows blocks the game** ("WINDOWS BLOCKED THE GAME"): if the game exe can't start, or the game closes within a minute and Windows' Code Integrity log shows one of Jedi Academy's own files blocked. Jedi Academy's exes/DLLs are unsigned 2003 files, so Smart App Control's cloud verdict can change at any time (uix86.dll since 2026-12-15); we can't unblock them, only explain.
- **Run-time C# (Add-Type in menu.txt) is allowed under Route A**: Windows' own compiler builds the menu's helper in memory on the player's PC; no DLL is shipped. Tested 2026-12-16 with SAC on (PowerShell runs in FullLanguage). It fails only where a company forces PowerShell's Constrained Language Mode; accepted.
- Full review (pass/fail/unknown per Windows protection, sources): Claude Doc "Jedi Millennium zip: Windows security check", https://claude.ai/artifact/HsJyZGrd2YQCPQRqnZuZbT

## 2026-12-16 (Arena dismemberment, Ania)
- **Arenas use the same Dismemberment as missions:** arms, hands and legs only (`cg_dismember 1`), and only when the Dismemberment setting is on. Same reason as 2026-12-09 for missions.

## 2026-12-16 (Arena bot Snepek)
- **Snepek** (Ania) is a second named arena bot, built like Baron Durago from the game's own Twi'lek model and staff hilt, copied from Ania's Character screen choice. She is in both enemy pools and keeps her own colours and yellow blades on both sides (Claude's reading: "take the current character" means her look as made, not side colours). Ordinary Jedi bot fighting, like Durago.

## 2026-12-16 (Name spelling)
- **The name is "Jedi Millennium"** (two n's, Ania), in text and file names. "UT Millenium" keeps its own spelling (a separate project). The GitHub repo is `Jedi-Millennium` (renamed 2026-12-16); the local folder keeps `Documents\GitHub\Jedi-Millenium` so GitHub Desktop still finds it.
## 2026-12-16 (Ania: fix bot navigation in the arenas)
- **Arena bots take the shortest way over the map's bot route** (our rules), not the route's numbering, and the Duel Arena maps get extra checked shortcuts (Ania picked "add shortcuts" over "run straight at the player from farther away", which could send bots off ledges on maps with pits, and over leaving it). The shortcuts are our data (point numbers), made offline from the player's own map and route by `Tools/route_links.ps1`; rerun it if a route changes. Free Arena maps get no extra shortcuts (their routes are dense).
## 2026-12-16 (One menu at a time)
- **Only one Jedi Millennium menu runs at a time** (a named lock, Local\JediMillennium.Menu). A second start brings the open game or menu to the front instead of opening a second menu, because two menus fight over the same game folder and log files.
## 2026-12-16 (Character files have a fixed space)
- **All .npc files together must stay under 128 KB** (the game's NPC_LoadParms space; measured, not read from the program: it stopped Corellia when the running total passed about 131,000 bytes, so we take 131072 = 128 KB as the limit and keep 4 KB spare). New characters cost room: run `Tools/test_npc_files.ps1` after adding any. Our copies leave out lines that repeat the game's defaults and characters that nothing names, so every character plays as before.

## 2026-12-15 (Ania: Desann in the Sith enemies)
- **Desann is a Sith Force user** (lightsaber), one version for each lightsaber style (fast, medium, strong, Desann, Tavion, dual, staff), all with red lightsabers. Sith side only.
- Claude's readings: he keeps the game's own Desann fighting (his boss character type) but has 200 health (the Reborn masters' strength; 500 is for his final fight) and can lose limbs; he is one entry in the Force user list (about 1 in 13 lightsaber users), the style picked at random; dual = two of his own lightsabers; staff = the Reborn staff hilt (his own hilt is single).

## 2026-12-15 (Godot start window is the main build)
- **The shipped build starts through Godot's signed program** (Ania: "We go Godot if it fixes the Smart App problem"; it does: no "Unblock the zip" step, verified on her PC with SAC ON from a browser download). Route A in CLAUDE.md now allows this one outside program, unchanged; our own files are still data and scripts only. Cost: the zip is 73 MB instead of 1 MB.
- **Lightsaber icon** (Ania): Desktop shortcut and start window use Jedi Academy's own icon from the player's jasp.exe (small sizes only: 16 and 32 px). The exe file itself keeps Godot's icon (can't be changed without breaking the signature).
- Multiplayer still starts in a window and goes fullscreen after the map loads (on purpose, see 2026-12-05); may be retried now that the menus no longer use uix86.dll.

## 2026-12-15 (Smart App Control blocks uix86.dll)
- **Multiplayer menus run as our own build of the game's menu code (vm/ui.qvm), not the game's uix86.dll** (Ania said yes). Windows started blocking the unsigned original file on 2026-12-15 with a saved "not trusted" verdict (no online check made); we can't make Windows trust it, and a friend's PC may do the same. Same rule as the HUD: the game's own code, built as bytecode the original jamp.exe runs itself.
- Lesson: an original game file passing Smart App Control today does not mean it passes tomorrow. Prefer QVMs for all multiplayer code (game, cgame, ui).

## 2026-12-15 (Godot start window, test)
- (Superseded the same day: Godot became the main build, see above.) A build that starts through Godot's official signed program (renamed, unchanged) with our start window as a data pack (Ania asked). If it works from a browser download, players skip the "Unblock the zip" step. Route A ("no new exe") stays the rule until Ania decides after testing.
- Godot's export templates are not signed (checked 4.8), so a normal exported Godot game would be blocked; only the editor program is signed. Its pck next to it is loaded automatically.
- No Godot logo; the start picture is read from the player's own game files at run time (no game art shipped).

## 2026-12-14 (Ania's enemy looks picks)
- **Republic soldiers:** mercenary, Rodian, Weequay, Trandoshan, Gran, saboteur, Bespin guard, elder prisoner, Rebel soldier. **Republic Jedi:** the game's Jedi looks (incl. Jan's look the game's JediF uses), Jedi master and Jedi trainer. **Sith soldiers:** stormtrooper, stormtrooper officer, Imperial officer, Imperial commander, swamptrooper. **Sith Force users:** Chiss, Rodian, Trandoshan and Weequay Reborn, cultists (plain, blue, brown, red), Reborn, new Reborn (blue), Reborn master, shadowtrooper.
- Looks with no enemy of the right kind in the game are our characters ($MADE_LOOKS): Claude's pick, they fight like the mercenaries (squad soldiers) and the plain cultist like the game's lightsaber cultist. Jedi trainer is an elite like the Jedi master (both 400 health).

## 2026-12-14 (Ania: Force users by how they fight)
- **A Force user is an enemy that fights with a lightsaber or the Force; anyone with a gun is a soldier** (kill credits, the Force user share and every rule built on it). Cultist and Jedi looks always fight with the Force; soldier looks always use guns.
- **Spots a level script arms with a gun only get soldiers** (Claude: a Force user put there would get the gun).
- **Enemy looks picker** (Ania): Ania marks each of the game's character looks Guns or Force and picks the looks for Republic soldiers (mercenaries), Republic Jedi, Sith soldiers and Sith Force users. Her picks replace the enemy groups once she sends them. Pictures come from the player's own install, as with the boss picker.

## 2026-12-13 (Ania: end screen and kill counts)
- **Only your own kills count** (money and the end screen), not kills by your allies.
- **Droids count as Soldiers** on the end screen (Claude's reading: shown together; each still pays its own credits, 5 per soldier, 2 per droid).
- **End screen colours:** credit numbers yellow; objectives blue; kill lines white. **A game sound for each line** as it comes in.
- **Korriban Valley speaker (Enemies: Republic):** a random high-ranking cultist look (Claude's reading: the cultist model with a random cultist skin, keeping the Jedi's fighting, because the scene gives him a lightsaber); everything else as before.

## 2026-12-10 (Secret duel rework, Ania)
- **Secret duel chance: 1 Duel Arena start in 100** once 10 Duel Arenas are won (was 1 in 4).
- **Secret duel last wave: Sith Rosh plus two High Cultists** with red lightsabers (was Rosh alone). All three must fall to clear it; clearing still pays 1000 and shows SECRET SITH LORD DEFEATED. The kill target grows by 3 so the normal waves stay the same length.
- **Sith Rosh prefers the Strong style:** the rules keep him on Strong (Claude's reading of "prefers": always Strong; stock bots switch style by the enemy's health). He and the cultists get full lightsaber skill (attack and defense level 3) and the top bot skill.
- **High Cultist = the game's own Cultist bot** (its look, lightsaber hilt and fighting from the player's bots.txt) with a red blade. Claude's pick: the game has no separate "high-ranking cultist" look for multiplayer bots that we could check without the game files; their rank shows in their skill.

## 2026-12-10 (Ania: animated mission end screen)
- **Kill credits per kind** on the mission end screen (Ania): one line each for Force users, Soldiers and Droids with their credits; the mission win's 1000 is its own line.
- **Mission end screen size** from the mission with the most objectives (t2_wedge, 8, on a win): 1000 x 980 for every mission (Ania).
- **The end screen is animated by our menu** (not inside the game, so the 2026-12-06 parking of the in-game slow-motion version doesn't apply): title, kills, mission time, each objective with DONE / FAILED, money and CONTINUE appear one by one. A click or key while it runs shows everything; the next one continues. Same animation for arenas and the tutorial (no objectives there).
- **Objectives on the end screen:** the mission's objectives in story order (from the game's scripts), without the step counters the game swaps out (bombs / caches left), t1_danger's hint and t2_rancor's prisoner count. A win marks all DONE. Otherwise: done ones DONE, the first one not done FAILED, the rest shown as ??? (text hidden, not reached yet). Claude's reading: an objective before one that was done counts as done (the game never marks some objectives done, and notes printed during cutscenes don't reach the log).
- **Mission time** runs from the level loading to the mission's end (cutscenes included, pause screen included).
- **End screen music** (Claude's picks by name, from the game's own files, not listened to): a win plays the closing credits theme (music/endcredits.mp3); a death or failure plays the game's death music, then the dark Korriban music. Quitting keeps the menu music. Ania can swap them.
- **Objective texts checked** (read-only, Ania's install): every objective a mission shows has English text; no empty entries. Our briefing shows the briefing text, not objectives.

## 2026-12-10 (Chandrila playtest)
- **Mission Force levels are set exactly**, not only raised: the game's cheat mode (Dismemberment on) hands out free level 2 powers.
- **No mission Force bonuses** (Ania: only what progression needs, the rest from the shop): every power level 1 or the bought level; Jump and saber skills full. Replaces 'Mission powers by tier' (2026-12-06) and 'Higher level wins' (2026-12-05). Push, pull and sight are needed (doors, objects, sight triggers) but at any level.
- **Spots a level script makes jump (BS_JUMP) stay Force users** (as mid-air spots; with Sith the game's own Force user stays).
- **Force users 22-32%** of swappable enemies without More Force users (Ania: +7; Claude's reading: the whole range moves up, as with the +5 before).
- **At least one Force user in the first 30 enemies and in every 30 in a row**, on top of the share (Ania asked for the first 30; Claude extended it to every 30 because she met none for half a mission). Order = distance from the start (estimate).
- **Pure casters at least 6 enemies apart and never two in one group** (Ania).
- **Rewards** (Ania): mission kills Force user 10, soldier 5, droid 2, mission win 1000; arena kills 15. Arena clear rewards stay (300 / 200 / 1000 secret duel).

## 2026-12-09 (Credits)
- Unblock steps go in `HOW TO RUN.txt` at the top of the zip and next to the launcher, because nobody opens README files in subfolders (from UT Millenium, Ania said yes). **Replaced 2026-12-16** (Ania: a clean zip for Nexus Mods): with the Godot start there are no Unblock steps, so the zip holds only the "Jedi Millennium" folder with one README.txt next to "Jedi Millennium"; shipped scripts carry no comments (our notes with names and dates). The -NoGodot build still writes its HOW TO RUN.txt.
- The credits screen shows Jedi Academy's own credits list under ours (Ania). It is read at run time from the player's own install (credits.str, text RAVEN), so no game text goes into the repo or zip.
- No 'uses your own copy' line in the credits (Ania: obsolete there).

## 2026-12-09 (Playtest: Korriban and the last mission)
- Kyle's look-alike keeps his own single saber (red), not a staff: the saber carries his boss bonuses (Ania chose single).
- Never rename a game character to restyle it: the game ties boss powers, effects, toughness and AI to character names (OpenJK NPC_spawn.cpp, NPC_stats.cpp). Restyle in the private copy of the game's own entry instead.
- One function (Write-OurNpcs) writes every character file copy on each start (compact, Republic bosses, Realistic lightsabers health).
- The last mission's closing credits count as a win (its credits script is replaced; cg_endcredits 1 is also read).
- Level scripts that only hold an enemy in place are dropped for Force users we place there.
- Every non-lightsaber power starts at level 1 in missions.
- Crosshair: squeezed by a private shader to look round on wide screens (game art untouched).

## 2026-12-08 (Escape and brightness)
- Start-up file: keep waits short (game waits block key binds) and wrap it in cl_noprint 1/0, since the log still gets the lines.
- Saber fighters we make (jmr_*, jmsj_*) get aggression 5 so saber-vs-saber fights don't stall.
- **Republic bosses** are our copies of the game's boss characters (jmb_<type>) with a new look/blade only, picked by Ania in a local picker page (game pictures, never shipped).
- **Private low.cfg = full detail**: the game's own low-spec preset is replaced, not fought after the fact.
- **Mission-critical allies x4 health** (Ania) through the level's own health key (it wins over the character file, no difficulty scaling).
- **Kyle look-alike**: red staff (dual_1, staff style), Kyle's own class (Ania: two sabers were visual noise).
- **Rocket troopers are randomized** (Ania): always into Force users, unless a kill zone lies under them (replaces 'never randomized: flying rocket troopers').
- **Our own main menu copy**: the game opens its main menu when Esc stops a loading level (engine behaviour, can't be switched off), so the private copy replaces it (briefing in missions, a BACK button elsewhere).
- **Software brightness** (r_ignorehwgamma 1): the hardware colour curve kept coming out too bright on Ania's PC; the in-game picture brightness can't be changed from outside.

## 2026-12-08 (Ania's fifth list)
- **Spawn flag 16 is cleared for Force users** placed on other spots (for them it means ceiling ambush, they hang until they see you).
- **Force users: 75% lightsaber, 25% pure casters** (Ania: casters aren't fun to fight). Republic has no casters.
- **Saber Throw is a shop power** (base level 1, buy 2 and 3); jump and saber attack/defense stay full.
- **Menu music**: yavin2 explore (calm).

## 2026-12-07 (Ania's fourth list)
- **No pre-rendered videos** (Ania): the private script copies leave out every video command (replaces the start-video rule below).
- **t1_inter is out of the mission pool**: it is the Academy interlude, only a cutscene.
- **Mid-air spawn points stay Force users**: where the game's own Force user appears with nothing solid within 384 units below (read from the level's blocks), only a Force user may appear. Curved floors are not blocks, so a few ground spots count too; that only adds a few Force users.
- **Won missions end in the Academy**: the tier missions' end opens the game's own story and mission-choice screens ("+ingameMissionSelect"); our level copy loads academy2 instead, which the menu catches.
- **NVIDIA overlay**: for the first minute of a game the menu puts the game back in front if it is minimized or the NVIDIA overlay is in front. A player who Alt-Tabs out in that minute is put back too.
- **Default Brightness 8** (set once for existing players too).
## 2026-12-07 (Ania's third list)
- **Cutscene skip goes through the video command** ("inGameCinematic jm_none;set developer 0"), not the menu command: a menu that opens when a camera is already off pauses the game.
- **Mission start videos** play at the start of the opening cutscene (moved inside the level scripts' copies), not before the level: the game stops a full-screen video started before a level.
- **Purchases are lost only on death or failure** (Ania); a win or quitting early keeps them.
- **Missiles in flight don't spin** (our cgame): the spin math blacked out the level for rockets and flechette shells; owned weapons are also registered at level start.
- **Arena bots never run away** and look for the player when idle (Ania).
- **Baron Durago** gets the ordinary Jedi bot personality, not Kyle's, so he is no stronger than the others.
## 2026-12-07 (night: Ania's tweaks)
- **No concussion rifle mercenary** in the random enemies (too strong).
- **No Skip cutscenes setting**: Space skips; More Force users on by default.
- **Enemies: Republic look rules apply to the Tutorial too**; the protocol droid becomes the Imperial protocol droid (Republic only, Claude's reading).
- **Tutorial Force keys on screen**: a looping level script prints them (the game's centre text, upper middle). It also shows during the Tutorial's cutscenes; the game has no other place to put lasting text from our files.
- **Cutscene skip**: developer mode (needed for our enemy death and mission-failed notes in the log) is switched off while a cutscene camera is on, through the menu command scripts can send ("uimenu jm_dev;set developer 0"; the game ignores the menu part during cutscenes; jm_dev only closes itself if it ever opens). A death during a cutscene is not counted. No black "Skipping..." screen: not possible with Route A.
- **Chewbacca on Enemies: Republic is a Trandoshan** (the game's own model; keeps the growls).
- **Baron Durago**: one bot entry written per match for the chosen side (orange for Republic, red for Sith), so he can be in both pools. No team looks in Duel Arena any more, or the team look would hide his colours. Kyle's voice isn't possible: in multiplayer the voice comes from the model.

## 2026-12-07 (Ania's second playtest list)
- **Playtesting is Ania's**: Claude checks with files and scripts and doesn't run the game on her computer unless nothing else can check it.
- **Esc = pause screen with RESUME and MAIN MENU** (as in UT Millenium, the way back to our menu); MAIN MENU closes the game. No Save / Load / Controls / Setup there: our menu sets those up at each start.
- **Duel Arena**: everyone keeps their own lightsaber colours (Ania: not everyone the same colour); the player keeps their own look, enemies keep the red team look.
- **Single player limbs**: with the limbs setting on, any lightsaber hit can cut (the game's realistic level 2).
- **Shop prices**: weapon 100, Force levels 100 / 200 / 300.
- **Field of view 90** by default.
- **Free Arena**: always 7 bots; kill target 10, 15 or 20 at random.
- **More Force users** (setting, off by default): 50% of the swappable mission enemies; no limit per group; cliff edges and story enemies untouched.
- **Enemies: Republic = the dark side ending**; Jedi keep their own lightsaber colours, the Sith side's people (cultists) look like Desann with red lightsabers.
- **Blaster pistol always yours**, in missions too.
- **Enemy pool**: RebornAcrobat, RebornFencer and RebornForceUser are out (their looks don't exist in Jedi Academy; they showed grey with white stripes).


## 2026-12-06 (Ania's playtest list, night)
- **Character screen = the game's own** two-step creator (character, lightsaber) with 3D models, opened in the game; our drawn screen is gone. New colours first, red saber, all saber types.
- **Skip cutscene = Space** (Esc is reserved by the game; Enter no longer skips by accident).
- **Shop in two tabs** (FORCE / WEAPONS) with big text.
- **Settings in tabs**, with key rebinding; only settings a casual player needs.
- **Limbs:** on by default; costs: missions run with cheats on (a player who opens the console could use cheats). Claude's reading, open for Ania to change.
- **Level fog stays as it is** (Ania): the draw distance setting is kept, even though most missions' fog hides the difference.
- **Frame limit** stays 85 (the game's own) by default, choosable in Settings.
## 2026-12-06 (Marcin, evening)
- **Animated end screen scrapped for now**; the idea is kept in docs/PARKED.md.
## 2026-12-06 (Claude's readings, evening)
- **Mission powers by tier:** core powers (push, pull, speed, sight) at least the campaign's level for the mission's tier (1/2/3), from the game's own academy scripts; other powers at least 1; jump and saber skills 3 (DESIGN).
- **YOU FAILED** covers missions failed by the game's own fail scripts; other failures (if any come from the game program itself) still show YOU DIED.
- **Briefing noise:** scanlines only; the game's static shader is opaque and hid the picture.
## 2026-12-06 (Marcin, secret mission scrapped)
- **The secret Rosh mission is deleted altogether** (scope too big); the idea and picks are kept in docs/PARKED.md. Everything below about the secret mission (yavin1b, its chance, briefing, icon, sky, friendly Rosh, counter) no longer applies. Claude's reading: the secret duel (Sith Rosh as the last Duel Arena wave) is a separate feature and stays unless Marcin says otherwise.
## 2026-12-06 (Marcin, after the gap list)
- **Briefing screen, simple:** PRESS ANYWHERE TO CONTINUE; built from the game's mission-choice screen (not the loading screen); the talking character is swapped with Enemies: Republic (Wedge -> Imperial officer is Claude's pick, Wedge had no pick).
- **Cheats joke scrapped.** **Secret Rosh extras: low priority.**
- **Playtest after everything on the list is done.**
- Claude's readings: missions always give full Force Jump and saber skills and at least level 1 in the other powers (DESIGN), because a mission started on its own has everything at 0; frame rate fixed at the game's default 85; Free Arena size classes from the level bounds.
## 2026-12-06 (Marcin, batch before the playtest)
- **Boba Fett boss mission (t3_bounty) and the Sandworm mission (t1_danger) are in the mission pool, OFF by default** (tick them in Settings). Existing players get them added as off.
- **Skip cutscenes, Realistic lightsabers and the full tutorial were the important items**; the push-enemy cliff check and the cheats joke are low / lowest.
- **Realistic lightsabers = 30x saber damage** for everyone (Claude's pick of the number; one or two hits kill).
- **Tutorial leaves out academy1** (the talk-only welcome at the Academy): yavin1 -> yavin1b -> yavin2, as in the 2026-12-05 entry ("skipping talk-only parts").
## 2026-12-06 (Marcin, cutscenes, arenas, settings)
- **Cutscene swap picks (Enemies: Republic):** Kyle -> Desann, Luke -> Reborn Master (reborn_twin), Rosh -> Reborn, Jedi students -> Cultist, prisoners -> Imperial officer.
- **Story Clothes dropped** ("if impossible or way too difficult, then just ignore this request").
- **Shop help at the top; powers bought in the Shop work in missions too** (already the case; the higher level wins).
- **Arena bots use the original game's AI.** Bot skill = difficulty + 2. Found: at Normal (skill 3) Free Arena bots mostly fight each other and leave an idle player alone; at Hardest (skill 5) they killed an idle player twice in a minute. Kept as is unless Marcin wants harder bots.
- ~~**Secret duel chance:** 1 match in 4 once unlocked~~ -> 1 in 100 (Ania 2026-12-10).
- **Secret mission friendly Rosh:** Enemies Sith -> a random Jedi student of the game; Enemies Republic -> the Reborn cutscene pick. Voice lines stay.
- ~~**Secret mission chance:** 1 start in 20~~ -> **0.1%** of mission starts once unlocked (Marcin: a weight of 1 against 999 for the normal pool).
- **Mission end on a failed objective shows YOU DIED** (the game kills the player then; we can't tell the two apart from outside).
## 2026-12-05 (Marcin, missions)
- **Higher level wins:** in a mission, a bought Force level is used only if it is higher than the mission's own; weapons are only ever added.
- **Keep the lightsaber** in missions that take it away (t2_dpred starts you with nothing); the story may look odd, that's fine.
- **Story Clothes checkbox** (default on; off = always your Character screen clothes): asked for, not possible yet. The Hoth snow gear is chosen inside the game's own program by the level name; see CHANGELOG. Waits for another way (or for single player code we can change, which SAC rules out today).
## 2026-12-05 (Marcin's answers to the questions list)
- **Kept as proposed:** level 2 costs 200 and level 3 another 400; no Team Heal / Team Energize in the Shop; purchases are used by the next match of any mode, missions included; Free Arena kill target random 15-30; back in 3 s after a death, at a normal spawn point; "Last life!" message; HUD numbers may stretch a little on widescreen for now.
- **Duel Arena waves:** 1 enemy 70%, 2 enemies 20%, 3 enemies 10%. At least one wave of 2 every match; a wave of 3 at most once per match and never the first wave. (Replaces the 50 / 44 / 6 odds.) Planned at the start so the waves add up to the kill target. Because of the limits, the waves a player actually sees come out about 74% / 21% / 6%, and about half the matches have one wave of 3 (computer check of 20,000 planned matches).
- **Clear rewards x10:** Free Arena 300, Duel Arena 200, Mission 300. On a loss you keep only the kill money.
- **Missions get purchases through the game's cheat switch** (Claude's reading): single player has no rules file we can build, so the menu turns `helpusobi` on for a moment after the level loads, gives the bought guns (picked up as if found in the level) and sets the bought Force levels, then turns it off. A bought level replaces the mission's level for that power, so on a late mission it could be lower than what the mission gives. Jump and saber skills stay as the mission sets them ("always full" is only in the arenas).
- **End screen:** after every match, the match's last picture (our rules take a screenshot when an arena ends), blurred and darkened, with ARENA CLEARED / YOU DIED / MATCH OVER / MISSION CLEARED / MISSION OVER, kills, money earned and total, and a Continue button.
## 2026-12-05 (HUD build)
- **Duel Arena as a team match is fine** (Marcin: all bots vs the player).
- **The HUD is our own cgame QVM** (same route as the rules: bytecode run by the original game, not a Windows program). Arena money is rolled in the game so the HUD and the menu agree.
## 2026-12-05 (arena rules, Claude's reading, open to change)
- **Duel Arena runs as Team Free For All** on the duel maps, so waves of 2-3 fight only the player.
- ~~**Wave size odds:** 1 = 50%, 2 = 44%, 3 = 6%~~ (replaced by Marcin's 70 / 20 / 10, above).
- **Free Arena kill target** is random 15-30, not yet by map size.
- **On-screen counters** are centre-screen messages for now; the HUD counters with icons need our own screen code later.
## 2026-12-05 (Shop, Claude's reading of the rules, open to change)
- **Prices:** a gun 200; a Force level step 200 (level 1 to 2) then 400 (2 to 3), so level 3 costs 600 in all. Every power starts at level 1, so these are the only steps.
- **Which powers:** the 12 non-team powers. Team Heal and Team Energize are left out (no teams in our modes). Jump and the saber skills aren't sold: they are always full.
- **When it's used up:** at the start of the next match: Mission, Free Arena or Duel Arena (missions since the end-screen step; the training doesn't use them).
- **Money back:** any time in the Shop before the match starts (click the item again).
## 2026-12-05 (multiplayer rules)
- **Our multiplayer rules are a QVM built from OpenJK's 2013 game code.**
  Raven's own GPL release turned out to be partly C++ (Xbox era), which the
  QVM compiler can't build; OpenJK had made the same code plain C by July
  2013, before its engine changes. We use only that game code (GPLv2, stays
  public), never the OpenJK engine: the player runs the original `jamp.exe`.
- **Engine call numbers come from the retail game itself**: Raven's old
  `g_syscalls.asm` was out of date; ours is generated and matches the
  retail `jampgamex86.dll`.
- **Bought weapons and powers in the arenas need these rules** (answered
  2026-12-05); Difficulty sets bot skill 2-5.

## 2026-12-05 (first build)
- **Build started** (Marcin: "lets try to build that thing"). Player folder
  like UT Millenium: one folder `Jedi Millennium` with
  `Jedi Millennium Launcher.cmd` and `Jedi Millennium Data`; setup is a
  console window like UT Millenium's and makes a Desktop shortcut with the
  Jedi Academy icon.
- **Private copy = program files only** (about 7 MB: exes, DLLs,
  `steam_appid.txt`); the game data is read from the player's install with
  the game's own `fs_cdpath` setting (tested: maps load; nothing written to
  the install).
- **Multiplayer starts in a small window, then switches to widescreen
  fullscreen after the map loads** (`vid_restart`): starting multiplayer
  directly in a custom (widescreen) resolution crashes the original game
  (tested, 1280x720 and 1920x1080). Single player starts in widescreen
  fullscreen directly (tested).
- **Menu music:** the game's own multiplayer menu music
  (`music/t2_dpred/impbaseb_action.mp3`); button sounds
  `sound/interface/button1` / `menuroam`.
- **Secret mission:** once unlocked, it also appears in the Mission Pool
  choices (Marcin).
- Project instructions now point at the repo: `CLAUDE.md` + docs are the
  source of truth.
## 2026-12-05 (mockup v2, cutscene swap, arenas)
- **Level scripts are compiled by our own PowerShell tool** (`Tools/ibi_compile.ps1`),
  not Raven's compiler exe (would be blocked by Smart App Control). Tested: works.
- **Launch per mode:** Tutorial and Mission = single player; **Free Arena and
  Duel Arena = multiplayer** with multiplayer bots (Marcin confirmed). Duel
  waves, lives and the Rosh secret duel go into our QVM rules. All modes stay in.
- **Cutscene faction swap (asked):** Enemy = Sith -> cutscenes unchanged;
  Enemy = Republic -> cutscene characters swapped for Sith side people of the
  same gender (e.g. cultists). Way: private map copy / cutscene-only character
  files. Untested; check each map for tied moves. Wrong voice lines on the
  swapped Sith characters are fine (Marcin: ignore).
- **Main menu v2:** Difficulty and Enemies above the mode buttons; two button
  styles (big gold-framed for Mission / Free Arena / Duel Arena / Shop, small
  blue-framed for Tutorial / Character / Settings / Credits); yellow "CREDITS"
  label above the money icon and number; KILLS and WINS rows in a gold frame
  with a trophy-like gold star; textured background with drifting particles.
- **Main menu v3 order:** stats frame (small RESET button in its corner, asks
  first, like UT Millenium) -> CREDITS -> Difficulty (lightsaber icons, count =
  level) and Enemies (MP team flag: red Empire = Sith, blue Republic) -> SHOP ->
  CHARACTER + SETTINGS side by side, gold -> MISSION / FREE ARENA / DUEL ARENA
  -> TUTORIAL + CREDITS (small, blue) -> small EXIT at the bottom.
- **Kill pop-up:** no word "credits". Credits number with "+X" under it; after
  0.75 s "+X" goes and the number updates; it fades out 1 s later.

## 2026-12-05 (Rosh style, death and respawn)
- **Sith Rosh = Tavion's fighting style** (Tavion's character type with
  Rosh's looks), **red lightsaber**. Kyle's grab dropped.
- **Death in single player arenas (lives left):** fade out to black ->
  1-second black screen with the number of lives left and "Respawning..."
  -> fade back in. Respawn in a **safe spot**: a few rooms back, away from
  any active enemies (no spawn kills). Last life: the normal YOU DIED end.
- HUD mockup for Route A requested before building.

## 2026-12-05 (Route A chosen)
- **Route A, the free path** (Marcin: "The only way for us the free route
  but we must find some ways to get this work"). No new program files;
  every feature gets a safe workaround where one exists:
  `docs/ROUTE-A-WORKAROUNDS.md`.

## 2026-12-05 (SAC check on the PC)
- No new decision. Open for Marcin: **Route A** (original exes + data +
  MP QVM, cut list in `docs/SCOPE-SAC.md`) or **Route B** (signed OpenJK).
- Fact for the launcher: the private copy needs `steam_appid.txt` (`6020`)
  for the Steam version (tested).

## 2026-12-05 (night, last) - sounds and SAC question
- Sounds: wave banner = `sound/weapons/saber/enemy_saber_on`; money lands in
  counter = `sound/interface/menuroam`; no count-up tick.
- **Modify the player's install in place instead of a private copy? No.**
  Smart App Control judges each program file (.exe/.dll) by what it is -
  its signature and cloud reputation (Microsoft docs) - not by which folder
  it sits in. An unchanged original file stays the same file when copied;
  a new/changed one of ours is unknown in either place. So in-place changes
  would not help, and would break our rule of never touching the install
  (and Steam's file check would undo them). Data files (pk3, menus, scripts)
  are not program files, so they work either way. Private copy stays.
  Added to the test list: confirm the original game started from our private
  copy runs under SAC (expected yes, untested).

## 2026-12-05 (night, final for today) - HUD
- New HUD elements move to the **top-left**. Money and frags icons and
  numbers are **2x** the first mockup; lives stay as they were. The left edges
  of the money icon, frags icon and first life icon line up (icons trimmed to
  their visible shape so they align by eye, not by file border).
- Black backgrounds of all our icons are see-through.
- **Money gain:** a big "+N" pops up, flies into the money counter, then the
  counter counts up to the new value with a short pulse. Cosmetic only - the
  real value is saved at once (crash-safe, as decided earlier).
- **Wave banner** stays as shown; plays a sound when it appears. Sound picks
  page sent; if Marcin picks nothing: wave = enemy_saber_on, money landing =
  interface/menuroam, no count-up tick.
- Mockups: Tools/hud_mockup.py (PNG + GIF of the money animation).

## 2026-12-05 (night) - Marcin's picks
- Everything proposed on 2026-12-05 (later) is **approved** (pool menus,
  secret mission plan, Rosh abilities, kor1/kor2 rule, cliff check, colors,
  Realistic Lightsabers incl. bosses x20 and swings/throws only, tooltips).
- Secret mission icon: `gfx/mp/new_f_icon_dk_rage` tinted red.
- Secret mission sky: `textures/skies/cs1` (Coruscant sky set).
- Rosh shouts: rosh_boss anger1-3 and taunt1-3.
- Secret mission briefing picture: `models/players/rosh_penin/icon_red`.
- HUD icons: Lives = `gfx/menus/dp_arrow_ron` (red), Frags =
  `gfx/menus/scrollbar_thumb` (green; it is a JPG without transparency, so we
  draw it additive / black = see-through), Money =
  `gfx/menus/mission_loc_but_off` (gold).
- Mission pool default: t3_bounty OFF. Arena pool: all ON.
- HUD proposal (Tools/hud_mockup.py, images sent): original HUD kept and made
  aspect-correct on widescreen (the original stretches its 4:3 HUD; OpenJK
  SP has no widescreen HUD handling that I found); new top-right stack:
  money (+N popup), kills/target (arenas), lives as icons (arenas); Duel
  Arena wave banner at wave start. Waiting for Marcin's feedback.

## 2026-12-05 (later)
- **"Realistic Lightsabers" checkbox** (Settings, default OFF): any lightsaber
  hit kills, for enemies and for the player. Rancor and other big enemies
  (proposal: Rancor, mutant Rancor, Wampa, AT-ST, Mark I/II droids) take
  lightsaber damage x20 instead. Notes from the code (OpenJK wp_saber.cpp):
  the game already has a hidden "realistic combat" setting that removes the
  damage cap between saber fighters, but no one-hit kill, so ours is a small
  code change in the saber damage step. Saber-on-saber blocks still block.
  Proposals: bosses also get x20 instead of one-hit (some boss fights run
  scripted phases at low health that one hit would skip or break); only
  swings and throws kill, not a blade gently touching someone. Untested.
- **Hover tooltips on every checkbox** (and setting) in our menus. The game's
  menu system already shows a description line on hover (descText, used by
  the original menus), so this is native. Wording: plain, one or two lines.

- **Mission Pool / Arena Pool menus** (proposal, Marcin to confirm names): two
  buttons in Settings, like UT Millenium's per-mode map lists. Mission Pool =
  checkbox list of missions by friendly name (planet + place); Arena Pool =
  two tabs, Free Arena and Duel Arena. Hovering a name shows the thumbnail,
  briefing line and objectives. All / None buttons; at least one entry must
  stay on.
- **Secret mission = yavin1b** (tree-bridge jungle walk to the temple). The
  enemies at the end (6 saber cultists, 5 stormtroopers at the temple) are
  removed and Sith Rosh waits there; ally Rosh is removed; Tavion's end
  cutscene is skipped; Rosh shouts with the game's own rosh_boss combat sound
  set (anger/taunt/gloat lines) and, if usable, his vjun3 dark-side lines.
  Sky: Marcin picks from the choices page. Limit: the level's lighting is
  baked into the map, so a new sky does not relight the jungle; option: a
  subtle red screen tint during this mission.
- **Secret mission icon:** Force Rage icon tinted red.
- **Push-capable enemies away from cliffs:** wanted; done as a check around
  each spawn point at load time (drops / kill zones nearby). Heuristic, not
  perfect; if it fails we accept it.
- **taspir2 out.** **kor1 and kor2 in:** all swappable spawns become Force users
  of the chosen side there (exception to the 10-20% rule). Proposal: Sith
  enemies -> light-side ending (boss Tavion/Ragnos); Republic -> dark-side
  ending (boss Kyle). Bosses stay.
- **Sith Rosh abilities:** Kothos twins healing/powering him (exists in the
  original Rosh fight), Kyle's grab-and-throw, Tavion's ground slam and
  scepter beam. Animations for all of them are in the shared humanoid
  animation set (checked: _humanoid/animation.cfg). Tavion's attacks come from
  her scepter, so Rosh would carry the scepter in his other hand; Kyle's grab
  is locked to Kyle in code and needs a small code change. Untested in play.
- **Character colors:** more swatches wanted (white, black, saturated hues).
  The creator's colors are a list in the game data, so adding entries is
  data work. Colors tint the textures, so "white" will be as light as the
  texture itself, not pure white - to check on screen.

## 2026-12-05
- **Tutorial mode = the intro series** yavin1 -> yavin1b -> yavin2 (Kyle's
  Force training), skipping talk-only parts.
- **t1_danger removed** from the pool (131 of its 136 spawns are sand
  creatures; the rest are 4 merchants and player starts).
- **Randomizing, step by step:** 1) every swappable enemy becomes a soldier;
  2) 15-25% of them (rounded up) become Force users (Ania 2026-12-07: was 10-20%); 3) never more than 2
  Force users in one group. Reborn masters/shadowtroopers count as Force users
  and stay rare.
- **Starting kit:** blaster + chosen lightsaber + whatever the mission needs.
- **Ally dies / objective failed:** same end screen as death, text YOU FAILED.
- **Kill credit:** every death of an enemy not caused by an ally counts as the
  player's, environment included.
- **No saving or loading at all.**
- **Shop:** refund if the player backs out before the mode starts; a bought
  gun the mission also gives -> ammo instead.
- **Money is saved immediately** (crash-safe).
- **Secret counter:** the secret mission counts as a won mission; 10 clears
  needed; reset stats resets it. Secret duel: same text and 1000 money.
- **Secret mission briefing:** an ominous in-game picture (Marcin picks from
  the proposal page) instead of the map thumbnail; map info "A place of a
  dark disturbance of the Force"; objective "Survive the battle with the
  Secret Sith Lord. May the Force be with you."
- **Sith Rosh:** own top-level stats (exception to the difficulty setting).
  Possible extra boss features and particle effects listed for Marcin to
  choose.
- **Character menu (replaces the earlier "pick a predefined model"):** the
  campaign's custom character creator - species, head, torso, legs, color -
  plus full lightsaber customization, red color included, plus enemy hilts if
  easy. Voice follows the species' gender (built into the creator).
- **Arena lives:** every kind of death costs a life; respawn at the nearest
  free spawn point (enemy spawn points allowed).
- **MP maps:** CTF objectives removed, team spawn points used as Free For All
  spawns; same for other modes if needed (Siege maps stay excluded).
- **HIGH PRIORITY:** check whether frame rate changes jump height/physics in
  single player and lock it if so.
- Display scaling fix, separate game folder, antivirus/SAC check, console
  kept for the cheat message: all as proposed.

## 2026-12-04 (night)
- **Correction - tutorial is `yavin2`, not academy1.** The game's own
  briefing text for YAVIN2 is "Report to the training grounds with Rosh to
  begin Force power training with Kyle Katarn", and yavin2 has the training
  remotes. academy1 is the welcome speech at the Academy. (Claude had said
  academy1; checked the data afterwards.)
- **Random mission pool:** tier missions t1_*, t2_*, t3_* and the story
  missions hoth2/3, vjun1-3, taspir1/2 (vehicle and finale missions still
  out; academy* are hubs/cutscenes; yavin1, yavin1b, yavin2 out).
- **No swaps from or to Tusken Raiders and Jawas** (lore-sensitive).
- **Heavy troopers (rocket/hazard):** never swap anyone INTO them (rockets in
  tight corridors, jetpacks can soft-lock); keep them as they are where the
  area is built for them (e.g. jetpack sequences in open space).
- **Reborn masters and shadowtroopers:** low chance (mini-bosses).
- **Secret mission (easter egg):** unlocked secretly after 10 won Missions;
  then in the random pool with a much lower weight. Short, interesting
  mission (or one with a big open area), normal enemies, and at the end
  **Sith Rosh Penin**: Rosh model on the strongest Force-user setup, red
  saber, always Jedi Master strength regardless of chosen difficulty.
  Spawn area must be spacious. Win screen text "SECRET SITH LORD DEFEATED",
  reward 1000 money.
- **Secret duel:** after 10 won Duel Arenas (secret), Sith Rosh can appear as
  the last enemy of all waves, always alone, on an Empire-important duel map.
  (2026-12-10: now with two High Cultists, 1 start in 100; see above.)
- **Cheats disabled.** Typing a cheat prints: "Ah, cheats. I remember how I
  used to write these down on sticky notes for all my games back in the good
  old pre-2010 times. We dont do cheats anymore though. Sorry!"

## 2026-12-04 (late)
- **Arenas in single player first** (campaign AI and combat, one program).
  Fallback to multiplayer arenas if navigation fails or it gets too buggy.
- **Randomization:** everything mission-tied triggers exactly as before
  (names, scripts, death triggers, keys); only the enemy type changes.
  Humanoids only, swapped only with humanoids. Never into or from Rancor or
  other non-humanoids (monsters, droids, walkers). Script-dependent enemies
  stay as they are. Enemy reference: docs/ENEMIES.md.
- **Voices:** every selectable model (multiplayer ones too) gets the right
  male/female hero voice. "Jaden" in dialogue is accepted for now.
- **"Skip Cutscenes" checkbox** in the main menu (like UT Millenium's
  checkboxes), default OFF; when on, all cutscenes are skipped automatically.
- **Tutorial = academy1** (corrected below: it is yavin2). **yavin1** (short
  intro) is not in the random mission pool.
- Replaces the "Open" item of the previous entry.

## 2026-12-04 (Marcin's answers to the pre-build questions)
- **Missions pool:** normal on-foot campaign missions; vehicle missions and
  the two finale missions left out at first.
- **Single life, no saving** - on purpose ("Dark Souls style").
- **Cutscenes:** in-engine cutscenes stay (skippable) if the player's voice can
  match the chosen model's gender (it can: Jaden has male and female voice
  sets); pre-rendered videos stay, skippable.
- **Difficulty:** campaign levels, default Jedi.
- **Bosses** never randomized; Claude builds a per-mission list of bosses and
  required powers/weapons/keys for Marcin to approve.
- **Allies** (Kyle, Rosh, rebels) not randomized.
- **Free Arena:** frag target random (15-30, by map size); bots = map's
  recommended player count; enemies use only lightsabers + Force.
- **Duel Arena:** random 10 or 15 kills; waves of 1-3, a wave of 3 has ~3%
  chance; next wave 3 s after the last enemy dies; no free refills between
  waves; player may use all weapons they own in arenas.
- **Credits (money):** only player kills pay. Droids 2-4. Force level costs
  200, 400, 600 (cumulative steps). Light and dark powers may be mixed.
  Start with 0. Every shop item shows money icon + price. On death/quit
  kill-money is kept, completion bonus lost. "Credits" also stays the name of
  the credits screen (like UT Millenium); the money always uses the icon.
- **End screens:** dark background with the map's screenshot blurred; a
  platform for the character if a fitting one exists in the game files.
- **Icons:** search the game's own icons; if nothing fits, list all
  candidates with short descriptions for Marcin to pick from.
- **Dismemberment:** on by default if it can be done without breaking the game
  or complicating setup; otherwise dropped.
- **Windows:** portrait main menu, 4:3 for Shop/Character, borderless
  fullscreen for play; short reload on each switch is OK; always show a
  loading screen; optimize load times where possible.
- **Controls** like UT Millenium; **English only**; **Windows 10 and 11**.
- **Tutorial:** the campaign's training mission (to be identified for sure).
  Default character from first start: Zabrak female, face 2, torso 2,
  **orange** single saber, first hilt. During the Tutorial only, a player
  whose saber isn't a single saber gets a single saber with the first hilt in
  their chosen color; their own saber comes back everywhere else.

## 2026-12-04
- **Single player engine.** All planned features (campaign maps, Force/skill
  upgrade screen, saber customization, enemy NPCs) live in Jedi Academy's
  single player game, so Jedi Millennium builds on it, not on multiplayer.
- **Repo is public.** OpenJK (needed for code changes) is GPLv2, so our
  changes to it must be published anyway.
- **No changes to the game yet** (Marcin, 2026-12-04): analysis and setup only
  until the design doc is written.
- 2026-12-09: Dismemberment stops at game level 2 (arms, hands, legs). Level 3 heads/waists leave the head on custom-look models (the game cuts the surface "head", these models use "heada"/"headb"). Ania asked to fix; no Route A fix exists.
- 2026-12-09: Sith Twi'leks (Enemies: Republic allies): all white; heads a2, a3, a4, b3 for single/dual sabers, b4 always for staffs (Ania's pick; skin colours tried and dropped).

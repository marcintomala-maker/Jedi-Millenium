# Feasibility notes (first look, 2026-12-04)

> **2026-12-05: Route A chosen** (no new exe/dll, no OpenJK build). Notes below about OpenJK builds, our own DLLs or test zips in Downloads are history; see CLAUDE.md and docs/ROUTE-A-WORKAROUNDS.md.

What we know about Marcin's Jedi Academy install and what it means for the
design. Facts are marked with how they were checked. **Unverified** means
exactly that.

## The install (checked: listed and read files)
- Path: `C:\Steam\steamapps\common\Jedi Academy` (Steam app 6020).
- `GameData\version.inf`: SP and MP both version **1.01** (last official patch).
- Programs: `JediAcademy.exe` (Steam launcher, 2003), `GameData\jasp.exe`
  (single player, 2003-10-24), `GameData\jamp.exe` (multiplayer, 2003-11-06),
  `GameData\jagamex86.dll` (SP game code), `OpenAL32.dll`, `EaxMan.dll`, `IFC22.dll`.
- **None of them is digitally signed** (checked: PE security directory empty).
- Marcin started **both single player and multiplayer** once on 2026-12-04
  and Windows (Smart App Control on) let both run (his report). So the
  original unsigned 2003 programs are allowed; our own OpenJK builds are
  still unknown.
- **Private copy checked (2026-12-05, on Marcin's PC, SAC on):** SP
  (`+devmap yavin1b`, level loaded) and MP (`+devmap mp/ffa1`) run from a
  copied `GameData`, no Code Integrity events. The Steam `jasp.exe`/`jamp.exe`
  show "Steam Error - Application load error 5:0000065434" outside the Steam
  folder; a `steam_appid.txt` containing `6020` next to them fixes it
  (tested with Steam running). Details: `docs/SCOPE-SAC.md`.
- **MP maps in SP (2026-12-05, tested):** `devmap mp/ffa1` and `mp/ffa3`
  load in the original `jasp.exe`; `npc spawn` Reborn/StormTrooper/
  cultist_saber appear, move and fight in the open. SP navigation is built
  only from waypoint entities in the map (strings in `jagamex86.dll`, no
  `.nav` loading), and MP maps have none: chasing around corners is
  untested and expected to fail. Details: `docs/ROUTE-A.md`.
- Game data (`GameData\base`):
  - `assets0.pk3` 562 MB, 15,346 files: sounds, 1,168 ICARUS scripts, music,
    strings, videos, 34 SP maps + 23 MP maps, level shots.
  - `assets1.pk3` 653 MB, 8,320 files: models, textures, effects, menus,
    `ext_data` (NPCs, sabers, weapons).
  - `assets2.pk3` 1 MB (1.01 fixes), `assets3.pk3` 9 MB (1.01 MP code + 4 maps).
- For testing in the cloud session: Marcin's split zip
  `Downloads\Jedi Academy.z01-z04 + .zip` (~1.3 GB). assets0 starts in z01 and
  ends in z03; assets1 runs z03 -> .zip. Both were extracted and CRC-checked.

## Content (checked: parsed the game's own data files)
- **SP maps (34):** academy1 academy2 academy3 academy4 academy5 academy6 hoth2 hoth3 kor1 kor2 t1_danger t1_fatal t1_inter t1_rail t1_sour t1_surprise t2_dpred t2_rancor t2_rogue t2_trip t2_wedge t3_bounty t3_byss t3_hevil t3_rift t3_stamp taspir1 taspir2 vjun1 vjun2 vjun3 yavin1 yavin1b yavin2
- **MP maps (23):** ctf1 ctf2 ctf3 ctf4 ctf5 duel1-duel10 ffa1 ffa2 ffa3 ffa4 ffa5 siege_desert siege_hoth siege_korriban
- **NPC types:** 201 in 120 `ext_data/npcs/*.npc` files. Useful classes:
  - Jedi: `CLASS_JEDI` (18 types: Jedi, JediF, JediMaster, jedi_hf1...zf2, rosh_penin...)
  - Sith/dark side: `CLASS_REBORN` (42: Reborn*, cultist*, Kothos twins,
    alora...), `CLASS_SHADOWTROOPER` (RebornMaster*, ShadowTrooper*),
    `CLASS_TAVION`, `CLASS_DESANN`, `CLASS_ALORA`
  - Stormtroopers: `CLASS_STORMTROOPER`, `CLASS_SWAMPTROOPER`,
    `CLASS_ROCKETTROOPER`, `CLASS_HAZARD_TROOPER`, SnowTrooper...
  - Mercenaries: **careful** - `human_merc*` types are `CLASS_STORMTROOPER`
    in the data. Mercs must be recognised by NPC type name (human_merc*,
    Rodian, Weequay, Trandoshan, Gran, saboteur*, Noghri, Boba Fett...),
    not by class.
  - Boss candidates (to be confirmed per map from the map entities):
    Tavion, Alora, Kothos twins (VKothos/DKothos), Rosh, Ragnos, Rancor /
    mutant Rancor, Boba Fett, Desann (data exists; use in campaign unverified).
- **Sabers:** 30 hilt definitions in `ext_data/sabers` (single, staff, dual).
- **Player models (models/players):** alora alora2 assassin_droid atst bespin_cop boba_fett chewbacca chiss cultist desann droids galak gonk gran hazardtrooper howler human_merc imperial imperial_worker interrogator jan jawa jedi jeditrainer jedi_hf jedi_hm jedi_hoth jedi_kdm jedi_rm jedi_tf jedi_zf kyle lambdashuttle lando luke marka_ragnos monmothma morgan mouse mutant_rancor noghri prisoner probe protocol r2d2 r5d2 rancor rax_joris rebel rebel_pilot reborn reborn_new reborn_twin reelo remote_sp rockettrooper rocks rodian rosh_penin saber_droid saboteur sand_creature sentry shadowtrooper snowtrooper stormpilot stormtrooper swamptrooper swoop tauntaun tavion tavion_new tie_bomber tie_fighter trandoshan tusken ugnaught wampa weequay x-wing z-95
  (not all are humanoids usable as a player; a Jedi/Sith shortlist is a
  design decision).
- **SP menus** (`ui/*.menu`, 37): main, character, saber, saberstyle,
  `ingameforceselect` (Force upgrade screen between missions),
  `ingamewpnselect` (weapon choice before missions), `ingamemissionselect*`,
  missionfailed, hud, setup, controls...

## Engine facts (from general knowledge of the released source; verify in code)
- Single player menus are drawn by code **inside the SP program**
  (`jasp.exe`); the layouts are text `.menu` files.
- Game logic (NPCs, damage, Force levels, inventory) is in `jagamex86.dll`.
- Menus are laid out on a fixed 640x480 canvas stretched to the window.
- Changing the window size needs a renderer restart (`vid_restart`), a short
  reload.
- OpenJK (GPLv2) builds a modern SP program + game DLL from the released
  source; that's what we'd change. Our builds would be **unsigned**.

## Feature -> where it lives -> risk
| Feature | Needs | Risk |
|---|---|---|
| Launcher, folder pick, private copy, Desktop shortcut | `.cmd` + scripts (as UT) | low (known) |
| Random Mission (randomized enemies, bosses kept) | game code: replace NPC type at spawn | **medium-high**: level scripts expect specific characters; some scenes will break -> per-map allow/deny list |
| Random Arena (waves) | game code: wave spawner; map choice | medium: which maps work in SP (MP maps in SP engine unverified) |
| Stats: Sith/Jedi/Stormtrooper/Merc kills, missions, arenas | game code + our save file | low-medium |
| All saber + jump skills unlocked | game code at mission start | low |
| Character model pick (Jedi/Sith list) | SP character menu + code | medium (non-humanoid / missing SP anims) |
| Saber hilts/colors/types all available | SP saber menu + data | low-medium |
| Credits, buy Force levels / weapons for one mission | engine UI code + game code | **high effort**: new logic in the SP program |
| Boss needs a firearm -> give it | per-map list + game code | medium (needs per-map research) |
| MISSION/ARENA CLEAR screen with animated character | SP menu with a model item + code | medium |
| Portrait main menu window | engine (menu canvas is 4:3) + new layouts | **high effort** |
| Pause like UT (menu window on ESC) | engine window switch | medium: `vid_restart` reload on each switch |
| Cursor, log window, SAC | as UT lessons | SAC: **must test OpenJK builds first** |

## The biggest design question: two engines
Jedi Academy ships two separate programs: single player (campaign missions,
tutorial, briefings, Force upgrade screen) and multiplayer (MP maps, bots,
Free-For-All/Duel/Power Duel, the MP profile/character and Force menus).
The v1 design uses both: Missions and Tutorial are single player; Free Arena
and Duel Arena, the Character menu and the Force shop menu are multiplayer.
Switching between them means closing one program and starting the other
(a few seconds, a second main menu to keep in sync, shared stats/credits
file). Alternatives: arenas inside the single player engine (MP maps in SP
unverified, no MP bots - waves of SP NPCs instead), or missions inside
multiplayer (not possible in practice: campaign scripts are SP-only).

## Mission scripting scan (checked: entity data of all 34 SP maps)
Nearly every enemy in the campaign is tied to the level's scripts:
- 1,986 NPC spawners in total; most have a script name, many a spawn script.
- **Death triggers** (killing this enemy opens a door / starts the next
  event): ~102, e.g. hoth2 29, t2_rancor 19, vjun2 10.
- **Key carriers** (enemy drops a key the player needs): 7 - t1_fatal 3,
  t2_dpred, t2_rancor, t3_byss, taspir1 one each.
Plan: replace only the enemy *type* and keep every name, script, death
trigger and key, so a replacement still drops the key and still opens the
door. Scripts that make an enemy do something only its original type can
(fire a rocket, drive, fly, specific animations) need a per-mission review;
those enemies stay unchanged. Final check is playing each mission.

## Arenas in single player (checked: OpenJK source + MP map data)
- The SP game code knows `info_player_deathmatch` spawn points (OpenJK
  `code/game/g_spawn.cpp`). FFA and Duel maps have 4-16 of them; CTF maps use
  team spawn points instead (would need mapping); Siege maps are excluded.
- SP enemies navigate with waypoints; MP maps have none in their entities,
  but ship `maps/mp/*.nav` files and 22 bot route files. Whether SP can use
  either is **unverified** - converting bot routes to SP navigation is code
  and data work, no new geometry or textures.

## Must verify before building
1. Does Windows (Smart App Control) run an **OpenJK** build on Marcin's PC?
   If not, only `.menu`/data changes are possible and most features are out.
2. Which SP maps keep working when enemies are swapped (per-map test).
3. Can the SP engine load the MP maps for arenas?
4. Boss list and boss-weapon requirements per map.

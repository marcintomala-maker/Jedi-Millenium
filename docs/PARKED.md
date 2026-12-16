# Parked ideas

Ideas Marcin scrapped for now but may return to. Nothing here is in the game.

## Capture the Flag maps in Free Arena (parked 2026-12-16, maybe in future)

**The idea (DESIGN):** Free Arena may use any big multiplayer map, Capture the Flag maps too (not Siege). Ania 2026-12-16: ignored for now, maybe later. Free Arena uses the 5 Free For All maps (mp/ffa1-5).
**What it needs:** ctf1-3 have no free-for-all start points (1 info_player_start each), ctf4/5 only 2; the team start points (team_CTF_*spawn/*player) would become info_player_deathmatch in the private map copy (Write-ArenaLevel), the flags would be left out, then a short bots-only test (routes, spawns).
## Secret Rosh mission (parked 2026-12-06, scope too big)

**The idea (Marcin):** an easter egg mission. Unlocked secretly after 10 won
Missions, then picked rarely from the random pool (last setting: 0.1% of
mission starts, and also listed in the Mission Pool once unlocked). A short
mission with normal enemies, and at the end **Sith Rosh Penin**: Rosh's model
in red, red saber, the strongest Force-user setup, always Jedi Master strength
whatever the difficulty. Spawn area must be spacious. Winning shows
"SECRET SITH LORD DEFEATED" and pays 1000. It counts as a won mission; reset
stats resets the unlock.

**Picks made for it:**
- Level: `yavin1b` (tree-bridge jungle walk to the temple). The last fighter
  (cultist_01, whose death starts Tavion's ending) became Sith Rosh; his death
  won the mission, so the ending cutscene never ran.
- Friendly Rosh: with Enemies Sith he looked like a random Jedi student of the
  game (jedi_hm1/hm2/kdm1/kdm2/rm1/rm2); with Enemies Republic, the Reborn
  cutscene pick. Voice lines stayed.
- Sith Rosh character: Tavion's NPC block with playerModel rosh_penin,
  customSkin red, sound set rosh_boss, health 700.
- Rosh shouts: rosh_boss anger1-3 and taunt1-3 (and his vjun3 dark-side lines
  if usable).
- Briefing: picture `models/players/rosh_penin/icon_red`, title UNKNOWN PLACE,
  text "A place of a dark disturbance of the Force. Survive the battle with the
  Secret Sith Lord. May the Force be with you."
- Icon: Force Rage icon `gfx/mp/new_f_icon_dk_rage` tinted red.
- Sky: `textures/skies/cs1` (Coruscant set). Limit: the level's lighting is
  baked in, so a new sky does not relight the jungle; option: a subtle red
  screen tint.
- Not started: the "extras" (boss particle effects and similar).

**How it was built (removed in commit "Remove the secret Rosh mission"):** a
pick in `Start-Mode`, entity edits in `Build-MissionLevel`, `jm_sith_rosh` in
`jm_swap.npc`, `Write-StudentRosh` (`jm_secret.npc`), a level script
`Mission/scripts/jm_secretwin.txt` printing an invisible `cp "^5^6..."` line the
menu read as the win, and the special briefing/end-screen texts. The code is in
git history (commit 3d4afcc and earlier) if we return to it.

**Still in the game:** the secret duel (Sith Rosh alone as the last Duel Arena
wave after 10 won Duel Arenas) is separate and stays.

## Animated end screen (parked 2026-12-06)

**The idea (DESIGN):** when a mission or arena ends, time slows down over 2 s, fades to black, then MISSION CLEARED / ARENA CLEARED with your character doing random attack animations in slow motion while the camera circles; on a loss, the character dies in slow motion and lies on the floor under a YOU DIED screen animated like Dark Souls. CONTINUE goes back to the main menu.

**Why parked:** the game window closes when a match ends, and nothing outside the game can slow it down, so this needs its own scene inside the game. Marcin scrapped it for now. What's in the game instead: the menu's end screen with the last picture of the match (windowed only), the result title and the money.

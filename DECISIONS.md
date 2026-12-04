# Decisions

Why things are the way they are. Newest first.

## 2026-12-05
- **Tutorial mode = the intro series** yavin1 -> yavin1b -> yavin2 (Kyle's
  Force training), skipping talk-only parts.
- **t1_danger removed** from the pool (131 of its 136 spawns are sand
  creatures; the rest are 4 merchants and player starts).
- **Randomizing, step by step:** 1) every swappable enemy becomes a soldier;
  2) 10-20% of them (rounded up) become Force users; 3) never more than 2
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
  single player game, so Jedi Millenium builds on it, not on multiplayer.
- **Repo is public.** OpenJK (needed for code changes) is GPLv2, so our
  changes to it must be published anyway.
- **No changes to the game yet** (Marcin, 2026-12-04): analysis and setup only
  until the design doc is written.

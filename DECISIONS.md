# Decisions

Why things are the way they are. Newest first.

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
- **Tutorial = academy1** (confirmed by Marcin). **yavin1** (short intro) is
  not in the random mission pool.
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

# Jedi Millenium

Instant-play front end for **Star Wars Jedi Knight: Jedi Academy**: random
missions and arenas straight from a small main menu, with stats, credits and
a pre-mission shop.

**Status: planning.** Nothing playable yet. See `docs/DESIGN.md` and
`docs/FEASIBILITY.md`.

Needs your own copy of Jedi Academy (Steam or GOG). This repository contains
only our code and never any files from the game.

Star Wars, Jedi Knight and Jedi Academy are trademarks of Lucasfilm Ltd. /
Disney. This is an unofficial fan project, not affiliated with them.

## Start here (next session)

Design is settled (`DECISIONS.md` up to 2026-12-05). Before building any
feature, in this order:

1. **Smart App Control test - the make-or-break item.** Build a plain,
   unmodified OpenJK single-player (engine + game DLL) and try it on
   Marcin's PC with Smart App Control ON. Microsoft documents that SAC blocks
   unsigned code it has no cloud reputation for, and every build we make is
   new and unsigned. Expect a block. If blocked, options to weigh with
   Marcin: (a) code signing with a certificate SAC trusts (Microsoft's
   Artifact Signing, formerly Trusted Signing - cost and eligibility for an
   individual to be checked); (b) a reduced "data-only" version (menus,
   scripts, map entity changes - no engine/DLL changes) - scope to be
   worked out; (c) players turn SAC off (not wanted).
   Also confirm the **original, unchanged** game started from our private
   copy folder runs with SAC ON (expected yes - same files - but untested).
   **Update 2026-12-05:** the original SP and MP games run from a private
   copy with SAC ON (tested on Marcin's PC; the Steam exes need a
   `steam_appid.txt` with `6020` next to them). Keep/cut list for a version
   without new program files, and the open tests: `docs/SCOPE-SAC.md`.
   Waiting for Marcin to pick Route A (no new program files) or Route B
   (signed OpenJK).
2. Frame-rate vs jump physics check (high priority).
3. Navigation check: SP NPCs on MP maps (arenas).
4. Space check of the Rosh fight area in yavin1b.
5. Then build in small playable steps, tested on Marcin's PC each time.

#!/bin/bash
# Builds our multiplayer rules (vm/jampgame.qvm) on Linux (GitHub Actions).
# A QVM is bytecode the original jamp.exe runs in its own interpreter, so it
# is not a Windows program and Smart App Control does not check it.
# Sources: Raven's GPL Jedi Academy code (github.com/grayj/Jedi-Academy),
# q3lcc (github.com/ec-/q3lcc) and q3asm (github.com/ernie/q3asm), each
# pinned to a commit. Our changes: Rules/edits.sh (small edits) and Rules/src (whole files).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$HERE/out}"
W="$(mktemp -d)"
JA_SRC=d71d53e8ecc1edd300c7a9dd22b8fbc39c095423
LCC=814e3808346aba20f994fa83fca4f9d37124c67c
ASM=73685687c21ace1a65dc4410b033612a3bb0967f

fetch() { # repo commit dir [sparse path]
  git init -q "$3"; git -C "$3" remote add origin "https://github.com/$1.git"
  if [ -n "${4:-}" ]; then git -C "$3" sparse-checkout set "$4"; fi
  git -C "$3" fetch -q --depth 1 origin "$2"; git -C "$3" checkout -q FETCH_HEAD
}
fetch ec-/q3lcc $LCC "$W/q3lcc"
fetch ernie/q3asm $ASM "$W/q3asm"
fetch grayj/Jedi-Academy $JA_SRC "$W/ja" codemp

# old C code: build as C11 (newer gcc treats "constexpr" as a keyword)
make -s -C "$W/q3lcc" PLATFORM=linux ARCH=x86_64 LCC_CFLAGS="-O2 -std=gnu11 -fno-strict-aliasing -MMD -Wno-implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types" all >/dev/null
make -s -C "$W/q3asm" Q3ASM_CFLAGS="-O2 -std=gnu11 -fno-strict-aliasing" >/dev/null
BIN="$W/q3lcc/build-linux-x86_64"
Q3ASM="$W/q3asm/q3asm"

G="$W/ja/codemp/game"
# our own changes on top of Raven's code
find "$W/ja/codemp" -type f \( -name "*.c" -o -name "*.h" -o -name "*.asm" \) -exec sed -i 's/\r$//' {} +   # Raven's files use Windows line ends
# lcc wants a newline at the end of every file
find "$W/ja/codemp" -type f \( -name "*.c" -o -name "*.h" \) -exec sh -c 'tail -c1 "$1" | read -r _ || echo >> "$1"' _ {} \;
bash "$HERE/edits.sh" "$G"
if [ -d "$HERE/src" ]; then cp -r "$HERE/src/." "$G/"; fi

# same file list as Raven's game project, g_main first, g_syscalls as asm
FILES="g_main ai_main ai_util ai_wpnav bg_lib bg_misc bg_panimate bg_pmove bg_saber bg_slidemove bg_weapons
 g_active g_arenas g_bot g_client g_cmds g_combat g_exphysics g_ICARUScb g_items g_log g_mem g_misc g_missile
 g_mover g_nav g_navnew g_object g_saga g_session g_spawn g_strap g_svcmds g_target g_team g_timer g_trigger
 g_utils g_weapon NPC NPC_AI_Atst NPC_AI_Default NPC_AI_Droid NPC_AI_GalakMech NPC_AI_Grenadier NPC_AI_Howler
 NPC_AI_ImperialProbe NPC_AI_Interrogator NPC_AI_Jedi NPC_AI_Mark1 NPC_AI_Mark2 NPC_AI_MineMonster NPC_AI_Remote
 NPC_AI_Seeker NPC_AI_Sentry NPC_AI_Sniper NPC_AI_Stormtrooper NPC_AI_Utils NPC_behavior NPC_combat NPC_goal
 NPC_misc NPC_move NPC_reactions NPC_senses NPC_sounds NPC_spawn NPC_stats NPC_utils q_math q_shared w_force
 w_saber AnimalNPC bg_g2_utils bg_saberLoad bg_saga bg_vehicleLoad FighterNPC g_turret g_turret_G2 g_vehicles
 g_vehicleTurret NPC_AI_Rancor NPC_AI_Wampa SpeederNPC tri_coll_test WalkerNPC"
mkdir -p "$G/vm"; cd "$G/vm"; FAILED=""
: > game.q3asm; echo "-o jampgame" >> game.q3asm
for f in $FILES; do
  src="../$f.c"; [ -f "$src" ] || src="$(ls ../$f.c ../../game/$f.c 2>/dev/null | head -1)"
  rm -f "$f.asm"
  if ! "$BIN/q3lcc" -DQ3_VM -DQAGAME -D_JK2 -DMISSIONPACK -DFINAL_BUILD -DJK2AWARDS -S -Wf-target=bytecode -Wf-g -Wf-e2000 -I.. -I../.. "$src" -o "$f.asm" 2>&1 | grep -v "No newline at end of file"; then :; fi
  [ -s "$f.asm" ] || FAILED="$FAILED $f"
  echo "$f" >> game.q3asm
done
if [ -n "${FAILED:-}" ]; then echo "FAILED FILES:$FAILED"; exit 1; fi
cp ../g_syscalls.asm . ; echo "g_syscalls" >> game.q3asm
"$Q3ASM" -vq3 -v -f game
mkdir -p "$OUT/vm"; cp jampgame.qvm "$OUT/vm/"
echo "built $OUT/vm/jampgame.qvm ($(stat -c%s jampgame.qvm) bytes)"

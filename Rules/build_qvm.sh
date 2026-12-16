#!/bin/bash
# Builds our multiplayer rules (vm/jampgame.qvm) on Linux (GitHub Actions).
# A QVM is bytecode the original jamp.exe runs in its own interpreter, so it
# is not a Windows program and Smart App Control does not check it.
# Game code: OpenJK (github.com/JACoders/OpenJK, GPLv2) from July 2013, when it
# was still Raven's code made to build as plain C, before the engine changes.
# Raven's own GPL release (github.com/grayj/Jedi-Academy) gives bg_lib.c (small C
# library for QVMs). Rules/src/g_syscalls.asm (engine call numbers) is generated
# from OpenJK's g_public.h + g_syscalls.c and matches the retail game's own DLL.
# Compiler: q3lcc (github.com/ec-/q3lcc) and q3asm (github.com/ernie/q3asm).
# Everything pinned to a commit. Our changes: Rules/edits.sh and Rules/src.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$HERE/out}"
W="$(mktemp -d)"
OJK=dd6685342031cb6a4fe925f37530c689a6f123a0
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
fetch JACoders/OpenJK $OJK "$W/ojk" codemp
fetch grayj/Jedi-Academy $JA_SRC "$W/ja" codemp/game

# the 2003 game's VM copies blocks only between 4-byte aligned addresses:
# give every global, string and local variable a 4-byte aligned address
sed -i 's|print("align %d\\n", p->type->align > 4 ? 4 : p->type->align);|print("align 4\\n");|' "$W/q3lcc/src/bytecode.c"
sed -i 's|offset = roundup(offset, p->type->align);|offset = roundup(offset, 4);|' "$W/q3lcc/src/bytecode.c"
grep -q 'print("align 4\\n");' "$W/q3lcc/src/bytecode.c"; grep -q 'offset = roundup(offset, 4);' "$W/q3lcc/src/bytecode.c"

# old C code: build as C11 (newer gcc treats "constexpr" as a keyword)
make -s -C "$W/q3lcc" PLATFORM=linux ARCH=x86_64 LCC_CFLAGS="-O2 -std=gnu11 -fno-strict-aliasing -MMD -Wno-implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types" all >/dev/null
# write the symbol map even when the final check fails (to find the cause)
perl -0pi -e 's/(VM_CheckInstructions: %s\\n", errMsg \);\s*)exit\(1\);/$1return;/' "$W/q3asm/q3asm.c"
sed -i 's/"call target %i has bad opcode %i", v, n/"call target %i has bad opcode %i (called at %i)", v, n, i/' "$W/q3asm/q3vm.c"
make -s -C "$W/q3asm" Q3ASM_CFLAGS="-O2 -std=gnu11 -fno-strict-aliasing" >/dev/null
BIN="$W/q3lcc/build-linux-x86_64"
Q3ASM="$W/q3asm/q3asm"

M="$W/ojk/codemp"; G="$M/game"
cp "$W/ja/codemp/game/bg_lib.c" "$W/ja/codemp/game/bg_lib.h" "$G/"
find "$M" -type f \( -name "*.c" -o -name "*.h" -o -name "*.asm" \) -exec sed -i 's/\r$//' {} +   # Windows line ends
find "$M" -type f \( -name "*.c" -o -name "*.h" \) -exec sh -c 'tail -c1 "$1" | read -r _ || echo >> "$1"' _ {} \;   # lcc wants a final newline
bash "$HERE/edits.sh" "$G"
if [ -d "$HERE/src" ]; then cp -r "$HERE/src/." "$G/"; fi
if [ -d "$HERE/src_cgame" ]; then cp -r "$HERE/src_cgame/." "$M/cgame/"; fi
if [ -d "$HERE/src_ui" ]; then cp -r "$HERE/src_ui/." "$M/ui/"; fi

# OpenJK's game file list (g_main first, bg_lib added, g_syscalls.c replaced by the asm)
FILES="game/g_main game/bg_lib game/jm_vmlib game/jm_rules game/jm_nav game/ai_main game/ai_util game/ai_wpnav game/AnimalNPC game/bg_g2_utils game/bg_misc
 game/bg_panimate game/bg_pmove game/bg_saber game/bg_saberLoad game/bg_saga game/bg_slidemove game/bg_vehicleLoad
 game/bg_weapons game/FighterNPC game/g_active game/g_bot game/g_client game/g_cmds game/g_combat game/g_cvar
 game/g_exphysics game/g_ICARUScb game/g_items game/g_log game/g_mem game/g_misc game/g_missile game/g_mover
 game/g_nav game/g_navnew game/g_object game/g_saga game/g_session game/g_spawn game/g_strap game/g_svcmds
 game/g_target game/g_team game/g_timer game/g_trigger game/g_turret game/g_turret_G2 game/g_utils game/g_vehicles
 game/g_vehicleTurret game/g_weapon game/NPC game/NPC_AI_Atst game/NPC_AI_Default game/NPC_AI_Droid
 game/NPC_AI_GalakMech game/NPC_AI_Grenadier game/NPC_AI_Howler game/NPC_AI_ImperialProbe game/NPC_AI_Interrogator
 game/NPC_AI_Jedi game/NPC_AI_Mark1 game/NPC_AI_Mark2 game/NPC_AI_MineMonster game/NPC_AI_Rancor game/NPC_AI_Remote
 game/NPC_AI_Seeker game/NPC_AI_Sentry game/NPC_AI_Sniper game/NPC_AI_Stormtrooper game/NPC_AI_Utils
 game/NPC_AI_Wampa game/NPC_behavior game/NPC_combat game/NPC_goal game/NPC_misc game/NPC_move game/NPC_reactions
 game/NPC_senses game/NPC_sounds game/NPC_spawn game/NPC_stats game/NPC_utils game/SpeederNPC game/tri_coll_test
 game/w_force game/w_saber game/WalkerNPC qcommon/q_math qcommon/q_shared"
mkdir -p "$G/vm"; cd "$G/vm"; FAILED=""
: > game.q3asm; echo "-o jampgame" >> game.q3asm
for p in $FILES; do
  f="$(basename "$p")"; rm -f "$f.asm"
  # a compile error must stop the build (lcc can still leave a half-written file behind)
  "$BIN/q3lcc" -DQ3_VM -DQAGAME -D_JK2 -D__NO_JK2 -DMISSIONPACK -DFINAL_BUILD -S -Wf-target=bytecode -Wf-g -Wf-e2000 -I.. -I../.. "$M/$p.c" -o "$f.asm" > "$f.lcc" 2>&1 || FAILED="$FAILED $f"
  grep -v "No newline at end of file" "$f.lcc" || true
  [ -s "$f.asm" ] || FAILED="$FAILED $f"
  echo "$f" >> game.q3asm
done
if [ -n "$FAILED" ]; then echo "FAILED FILES:$FAILED"; exit 1; fi
# the 2003 game's VM can only copy blocks whose size is a multiple of 4
awk '/^proc /{p=$2} /^ASGNB /{if ($2 % 4) {print "UNALIGNED COPY: " FILENAME " " p " " $2; bad=1}} END{exit bad}' *.asm || { echo "FAILED: unaligned block copies"; exit 1; }
cp ../g_syscalls.asm . ; echo "g_syscalls" >> game.q3asm
mkdir -p "$OUT/vm"
"$Q3ASM" -vq3 -v -m -f game || { cp jampgame.map "$OUT/" 2>/dev/null || true; exit 1; }
cp jampgame.qvm "$OUT/vm/"; cp jampgame.map "$OUT/" 2>/dev/null || true
echo "built $OUT/vm/jampgame.qvm ($(stat -c%s jampgame.qvm) bytes)"

# ---------------------------------------------------------------- cgame (the game's screen code: our HUD)
# Built after the rules; if it fails the rules above are still published.
build_cgame() {
  local C="$M/cgame"; local F
  F="cgame/jm_cgentry cgame/cg_main game/bg_lib game/jm_vmlib cgame/jm_hud game/AnimalNPC game/bg_g2_utils game/bg_misc game/bg_panimate
 game/bg_pmove game/bg_saber game/bg_saberLoad game/bg_saga game/bg_slidemove game/bg_vehicleLoad game/bg_weapons
 game/FighterNPC game/SpeederNPC game/WalkerNPC cgame/cg_consolecmds cgame/cg_draw cgame/cg_drawtools cgame/cg_effects
 cgame/cg_ents cgame/cg_event cgame/cg_info cgame/cg_light cgame/cg_localents cgame/cg_marks cgame/cg_newDraw
 cgame/cg_players cgame/cg_playerstate cgame/cg_predict cgame/cg_saga cgame/cg_scoreboard cgame/cg_servercmds
 cgame/cg_snapshot cgame/cg_spawn cgame/cg_strap cgame/cg_turret cgame/cg_view cgame/cg_weaponinit cgame/cg_weapons
 cgame/fx_blaster cgame/fx_bowcaster cgame/fx_bryarpistol cgame/fx_demp2 cgame/fx_disruptor cgame/fx_flechette
 cgame/fx_force cgame/fx_heavyrepeater cgame/fx_rocketlauncher qcommon/q_math qcommon/q_shared ui/ui_shared"
  mkdir -p "$C/vm"; cd "$C/vm"; local FAILEDC=""
  : > cgame.q3asm; echo "-o cgame" >> cgame.q3asm
  for p in $F; do
    local f; f="cg_$(basename "$p")"; rm -f "$f.asm"   # prefix: bg_ files also exist in the game build
    "$BIN/q3lcc" -DQ3_VM -DCGAME -D_JK2 -D__NO_JK2 -DMISSIONPACK -DFINAL_BUILD -S -Wf-target=bytecode -Wf-g -Wf-e2000 -I.. -I../.. -I../../game -I../../ui "$M/$p.c" -o "$f.asm" > "$f.lcc" 2>&1 || FAILEDC="$FAILEDC $f"
    grep -v "No newline at end of file" "$f.lcc" || true
    [ -s "$f.asm" ] || FAILEDC="$FAILEDC $f"
    echo "$f" >> cgame.q3asm
  done
  if [ -n "$FAILEDC" ]; then echo "CGAME FAILED FILES:$FAILEDC"; return 1; fi
  awk '/^proc /{p=$2} /^ASGNB /{if ($2 % 4) {print "UNALIGNED COPY: " FILENAME " " p " " $2; bad=1}} END{exit bad}' *.asm || { echo "CGAME FAILED: unaligned block copies"; return 1; }
  cp ../cg_syscalls.asm . ; echo "cg_syscalls" >> cgame.q3asm
  "$Q3ASM" -vq3 -v -m -f cgame || { cp cgame.map "$OUT/" 2>/dev/null || true; echo "CGAME FAILED: assembler"; return 1; }
  cp cgame.qvm "$OUT/vm/"; cp cgame.map "$OUT/" 2>/dev/null || true
  echo "built $OUT/vm/cgame.qvm ($(stat -c%s cgame.qvm) bytes)"
}
build_cgame || echo "cgame not built (the rules above are fine)"

# ---------------------------------------------------------------- ui (the game's own multiplayer menus, unchanged)
# Windows' Smart App Control blocked the game's uix86.dll on 2026-12-15; jamp.exe then looks for vm/ui.qvm.
build_ui() {
  local U="$M/ui"; local F
  F="ui/jm_uientry ui/ui_main game/bg_lib game/jm_vmlib ui/ui_atoms ui/ui_force ui/ui_gameinfo ui/ui_saber ui/ui_shared
 game/bg_misc game/bg_saga game/bg_vehicleLoad game/bg_weapons qcommon/q_math qcommon/q_shared"
  mkdir -p "$U/vm"; cd "$U/vm"; local FAILEDU=""
  : > ui.q3asm; echo "-o ui" >> ui.q3asm
  for p in $F; do
    local f; f="ui_$(basename "$p")"; rm -f "$f.asm"
    "$BIN/q3lcc" -DQ3_VM -DUI_EXPORTS -D_JK2 -D__NO_JK2 -DMISSIONPACK -DFINAL_BUILD -S -Wf-target=bytecode -Wf-g -Wf-e2000 -I.. -I../.. -I../../game -I../../ui "$M/$p.c" -o "$f.asm" > "$f.lcc" 2>&1 || FAILEDU="$FAILEDU $f"
    grep -v "No newline at end of file" "$f.lcc" || true
    [ -s "$f.asm" ] || FAILEDU="$FAILEDU $f"
    echo "$f" >> ui.q3asm
  done
  if [ -n "$FAILEDU" ]; then echo "UI FAILED FILES:$FAILEDU"; return 1; fi
  awk '/^proc /{p=$2} /^ASGNB /{if ($2 % 4) {print "UNALIGNED COPY: " FILENAME " " p " " $2; bad=1}} END{exit bad}' *.asm || { echo "UI FAILED: unaligned block copies"; return 1; }
  cp ../ui_syscalls.asm . ; echo "ui_syscalls" >> ui.q3asm
  "$Q3ASM" -vq3 -v -m -f ui || { cp ui.map "$OUT/" 2>/dev/null || true; echo "UI FAILED: assembler"; return 1; }
  cp ui.qvm "$OUT/vm/"; cp ui.map "$OUT/" 2>/dev/null || true
  echo "built $OUT/vm/ui.qvm ($(stat -c%s ui.qvm) bytes)"
}
build_ui || echo "ui not built (the rules above are fine)"

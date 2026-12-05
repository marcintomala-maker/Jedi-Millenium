#!/bin/bash
# Small edits to Raven's multiplayer game code. $1 = codemp/game folder.
set -euo pipefail
G="$1"

# proof that our rules are running: a line in the console when the game starts
sed -i '/------- Game Initialization -------/a G_Printf ("Jedi Millenium rules loaded\\n");' "$G/g_main.c"
grep -q 'Jedi Millenium rules loaded' "$G/g_main.c"

# Raven's final code is partly C++ (built for PC and Xbox); the QVM compiler is plain C.
# g_main.c: entity array without "new", declaration moved out of the function
sed -i 's/g_entities = new gentity_t\[MAX_GENTITIES\];/g_entities = jm_entityStore;/' "$G/g_main.c"
sed -i '/^\s*extern qboolean g_vehiclePoolInit;\s*$/d' "$G/g_main.c"
sed -i 's/^void G_InitGame( int levelTime, int randomSeed, int restart ) {/static gentity_t jm_entityStore[MAX_GENTITIES];\nextern qboolean g_vehiclePoolInit;\n&/' "$G/g_main.c"
grep -q 'jm_entityStore\[MAX_GENTITIES\];' "$G/g_main.c"
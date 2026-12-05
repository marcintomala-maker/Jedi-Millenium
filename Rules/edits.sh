#!/bin/bash
# Small edits to Raven's multiplayer game code. $1 = codemp/game folder.
set -euo pipefail
G="$1"

# proof that our rules are running: a line in the console when the game starts
sed -i '/------- Game Initialization -------/a G_Printf ("Jedi Millenium rules loaded\\n");' "$G/g_main.c"
grep -q 'Jedi Millenium rules loaded' "$G/g_main.c"

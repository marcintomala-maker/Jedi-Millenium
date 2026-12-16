#!/bin/bash
# Small edits to the multiplayer game code. $1 = codemp/game folder.
set -euo pipefail
G="$1"; M="$(dirname "$G")"

# --- QVM build: the QVM compiler is a plain C compiler from 2000 ---
# "#pragma once" -> classic include guards
for h in $(grep -rl --include='*.h' '^#pragma once' "$M"); do
  g="JM_$(echo "${h#$M/}" | tr -c 'A-Za-z0-9\n' '_' | tr 'a-z' 'A-Z')"
  sed -i "s/^#pragma once.*/#ifndef $g\n#define $g/" "$h"; printf '\n#endif\n' >> "$h"
done
# include "x.h" with no folder: the QVM compiler looks only next to the .c file being built, so a game/
# header included from the cgame or ui folder isn't found. Give every such include its folder (codemp-rooted).
for f in $(find "$M/game" "$M/cgame" "$M/ui" -maxdepth 1 -type f \( -name '*.c' -o -name '*.h' \)); do
  d="$(basename "$(dirname "$f")")"
  for inc in $(grep -oE '^\s*#\s*include\s+"[^"/]+"' "$f" | sed -E 's/.*"([^"]+)"/\1/' | sort -u); do
    if [ -f "$M/$d/$inc" ]; then t="$d/$inc"; elif [ -f "$M/game/$inc" ]; then t="game/$inc"; elif [ -f "$M/ui/$inc" ]; then t="ui/$inc"; elif [ -f "$M/cgame/$inc" ]; then t="cgame/$inc"; else continue; fi
    sed -i -E "s|^(\s*#\s*include\s+)\"$inc\"|\1\"$t\"|" "$f"
  done
done
# q_shared.h: inside a QVM use our settings instead of the system C headers
Q="$M/qcommon/q_shared.h"
sed -i 's|^#include <assert.h>|#ifdef Q3_VM\n#include "game/jm_vm.h"\n#else\n&|' "$Q"
sed -i 's|^#include <stddef.h>|&\n#endif|' "$Q"
sed -i 's|^\s*#include <stdint.h>|#ifndef Q3_VM\n&\n#endif|' "$Q"
grep -q 'game/jm_vm.h' "$Q"
# Q_ftol is a function in the header: in a QVM it would become the first function (the entry point must be vmMain)
perl -0pi -e 's/(#if defined\(_MSC_VER\)\nstatic __inline long Q_ftol.*?#endif\n)/#ifdef Q3_VM\n#define Q_ftol(f) ((long)(f))\n#else\n$1#endif\n/s' "$Q"
grep -q 'define Q_ftol(f)' "$Q"
# same for VMP in g_main.c (a one-line helper before vmMain)
sed -i 's/^intptr_t VMP ( int n ) { return (intptr_t)n; }/#define VMP(n) ((intptr_t)(n))/' "$G/g_main.c"
grep -q 'define VMP(n)' "$G/g_main.c"
sed -i 's|^#include <math.h>|#ifndef Q3_VM\n&\n#endif|' "$G/tri_coll_test.c"
sed -i 's/^#ifdef __GNUC__$/#if defined(__GNUC__) || defined(Q3_VM)/' "$G/bg_vehicles.h"
# security log time stamp: the QVM has no C time functions, ask the engine instead
sed -i -e 's/^\ttime_t\t\trawtime;/\tqtime_t\t\tnow;/' -e '/^\tstruct tm\t\*timeinfo;/d' -e 's/^\ttime( &rawtime );/\ttrap_RealTime( \&now );/' \
  -e '/^\ttimeinfo = localtime( &rawtime );/d' \
  -e 's/^\tstrftime( string, sizeof( string ), .*/\tCom_sprintf( string, sizeof( string ), "[%04i-%02i-%02i] [%02i:%02i:%02i] ", now.tm_year+1900, now.tm_mon+1, now.tm_mday, now.tm_hour, now.tm_min, now.tm_sec );/' "$G/g_main.c"
grep -q 'trap_RealTime( &now );' "$G/g_main.c"
# Raven's bg_lib.c (from the older code layout)
sed -i 's|^#include "q_shared.h"|#include "qcommon/q_shared.h"|' "$G/bg_lib.c"
# its sscanf never counted what it read (the newer code checks the count)
perl -0pi -e 's/(\t\targ\+\+;)(\n\t\}\n\n\treturn count;)/$1 count++;$2/' "$G/bg_lib.c"
grep -q 'arg++; count++;' "$G/bg_lib.c"

# the QVM assembler allows at most 32 KB of local variables in one function: this 80 KB buffer becomes static,
# one per include level (the function reads "include" files by calling itself)
perl -0pi -e 's/(int BG_ParseAnimationEvtFile\( const char \*as_filename, int animFileIndex, int eventFileIndex \)\s*\n\{.*?)\tchar\t\ttext\[80000\];/$1\tstatic char\tjmEvtText[3][80000];\n\tchar\t\t*text = jmEvtText[bg_animParseIncluding < 2 ? bg_animParseIncluding : 2];/s' "$G/bg_panimate.c"
sed -i 's/if ( len >= sizeof( text ) - 1 )/if ( len >= 80000 - 1 )/' "$G/bg_panimate.c"
grep -q 'jmEvtText\[3\]\[80000\]' "$G/bg_panimate.c"
# the QVM assembler can't store initialized 16-bit values: vehDamageData's two shorts become ints
perl -0pi -e 's/(\tconst char\t\*itemName;\n)\tshort\theavyDamage;\n\tshort\tlightDamage;/$1\tint\theavyDamage;\n\tint\tlightDamage;/' "$M/cgame/cg_draw.c"
grep -q 'int	heavyDamage;' "$M/cgame/cg_draw.c"
# the 2003 game's VM can only copy blocks whose size is a multiple of 4
sed -i 's/guid\[33\] = {0};/guid[36] = {0};/' "$G/g_client.c"

# --- our rules ---
# proof that our rules are running: a line in the console when the game starts
sed -i '/------- Game Initialization -------/a G_Printf ("Jedi Millennium rules loaded\\n");' "$G/g_main.c"
grep -q 'Jedi Millennium rules loaded' "$G/g_main.c"
sed -i '/Jedi Millennium rules loaded/a JM_Init();' "$G/g_main.c"
# arena bots (Ania, third list). Stock bots with a lightsaber who are not "saber specialists" run from an enemy to look
# for a gun (BotIsAChickenWuss): in our arenas there is none to find, so they looked at the player and ran. They stand
# their ground now. A bot with no enemy in sight wandered or stood; now it heads for the player along the map's bot
# routes, and still fights whoever it meets on the way (other bots in Free Arena).
perl -0pi -e 's/(int BotIsAChickenWuss\(bot_state_t \*bs\)\n\{\n\tint bWRange;\n)/$1\n\tif ( JM_ArenaHuman() >= 0 ) return 0;\n/' "$G/ai_main.c"
grep -q 'if ( JM_ArenaHuman() >= 0 ) return 0;' "$G/ai_main.c"
perl -0pi -e 's/(\n\tif \(bs->revengeEnemy && bs->revengeEnemy->health > 0 &&\n\t\tbs->revengeEnemy->client && bs->revengeEnemy->client->pers.connected == CON_CONNECTED\)\n\t\{ \/\/if we hate someone, always try to get to them)/\n\t{ int jmH = JM_ArenaHuman(); if ( jmH >= 0 && jmH != bs->client && !bs->currentEnemy && bs->wpDestSwitchTime < level.time \&\& g_entities[jmH].client ) { tempInt = GetNearestVisibleWP( g_entities[jmH].client->ps.origin, 0 ); if ( tempInt != -1 \&\& TotalTrailDistance( bs->wpCurrent->index, tempInt, bs ) != -1 ) { bs->wpDestination = gWPArray[tempInt]; bs->wpDestSwitchTime = level.time + Q_irand( 2000, 4000 ); return; } } }$1/' "$G/ai_main.c"
grep -q 'int jmH = JM_ArenaHuman();' "$G/ai_main.c"
# arena bots take the shortest way over the map's bot route (Ania 2026-12-16: on Imperial Control Room they circled the
# edges). At each route point the game's bot picks the next point by the route's numbering; in our arenas JM_NavNext
# (jm_nav.c) picks the point on the shortest walk instead. A linked point is reached by standing the bot "just before" it,
# so the game's own step to the next number lands on it (the game would otherwise skip the linked point itself).
printf '\nint JM_NavNext( int cur, int dest, int client );\nint JM_Stuck( int client, vec3_t origin, int wp, int busy );\nint JM_Avoided( int client, int wp );\nvoid JM_AvoidHide( int client, int hide );\n' >> "$G/g_local.h"
perl -0pi -e 's/(\tif \(!bs->wpDestination\)\n\t\{\n\t\treturn;\n\t\}\n)(\n\t\/\/set our traversal direction based on the index of the point)/$1\n\tif ( JM_ArenaHuman() >= 0 ) { int jmN = JM_NavNext( newwpindex, bs->wpDestination->index, bs->client ); if ( jmN >= 0 ) { if ( jmN == newwpindex + 1 ) bs->wpDirection = 0; else if ( jmN == newwpindex - 1 ) bs->wpDirection = 1; else if ( jmN > 0 ) { bs->wpCurrent = gWPArray[jmN - 1]; bs->wpDirection = 0; } else { bs->wpCurrent = gWPArray[jmN + 1]; bs->wpDirection = 1; } return; } }\n$2/' "$G/ai_main.c"
grep -q 'int jmN = JM_NavNext( newwpindex, bs->wpDestination->index, bs->client );' "$G/ai_main.c"
# unstick watchdog (Ania 2026-12-16: on Taspir bots ran in place at the edge of the bridges until hit). JM_Stuck (jm_nav.c):
# a bot that has barely moved for 2.5 s while not fighting, not standing still on purpose, not camping and not waiting for a
# lift drops its route point at once (the game waits 10 s) and its destination; the next point it picks skips that point and the points within 96 units of it.
perl -0pi -e 's/(\n\tif \(bs->wpCurrent &&\n\t\t\(bs->wpSeenTime < level\.time \|\| bs->wpTravelTime < level\.time\)\)\n)/\n\tif ( bs->wpCurrent && JM_ArenaHuman() >= 0 && JM_Stuck( bs->client, bs->origin, bs->wpCurrent->index, ( bs->currentEnemy \&\& bs->frame_Enemy_Vis ) || bs->beStill > level.time || bs->isCamping > level.time || ( bs->wpCurrent->flags \& 0x00201000 ) ) ) { bs->wpDestination = NULL; bs->destinationGrabTime = level.time + 1000; bs->wpTravelTime = 0; }$1/' "$G/ai_main.c"
grep -q 'JM_Stuck( bs->client, bs->origin' "$G/ai_main.c"
perl -0pi -e 's/\twp = GetNearestVisibleWP\(bs->origin, bs->client\);\n/\t{ int jmAv = JM_ArenaHuman() >= 0; if ( jmAv ) JM_AvoidHide( bs->client, 1 ); wp = GetNearestVisibleWP(bs->origin, bs->client); if ( jmAv ) JM_AvoidHide( bs->client, 0 ); }\n/' "$G/ai_main.c"
grep -q 'int jmAv = JM_ArenaHuman()' "$G/ai_main.c"
# secret duel (Ania 2026-12-10): Sith Rosh prefers the Strong lightsaber style. Stock bots switch style by the enemy's
# health and at random; JM_StrongStyle keeps the boss on Strong (it needs attack level 3, which the rules give him).
perl -0pi -e 's/(\n\t\t\tif \( g_entities\[bs->client\]\.client->ps\.fd\.saberAnimLevel != SS_STAFF\n\t\t\t\t&& g_entities\[bs->client\]\.client->ps\.fd\.saberAnimLevel != SS_DUAL \))/\n\t\t\tif ( JM_StrongStyle( bs->client ) ) { if ( g_entities[bs->client].client->ps.fd.saberAnimLevel != SS_STRONG \&\& g_entities[bs->client].client->ps.fd.saberAnimLevel != SS_STAFF \&\& g_entities[bs->client].client->ps.fd.saberAnimLevel != SS_DUAL \&\& g_entities[bs->client].client->ps.fd.forcePowerLevel[FP_SABER_OFFENSE] > 2 ) Cmd_SaberAttackCycle_f( \&g_entities[bs->client] ); }\n\t\t\telse$1/' "$G/ai_main.c"
grep -q 'if ( JM_StrongStyle( bs->client ) )' "$G/ai_main.c"
# bought weapons: on the list of items in use, so the players' game loads their look with the level
perl -0pi -e 's/(\n\tSaveRegisteredItems\(\);)/\n\tJM_RegisterOwned();$1/' "$G/g_main.c"
grep -q 'JM_RegisterOwned();' "$G/g_main.c"
printf '\nvoid JM_Init( void );\nvoid JM_RegisterOwned( void );\nint JM_ArenaHuman( void );\nint JM_StrongStyle( int client );\nvoid JM_GiveLoadout( gentity_t *ent );\nvoid JM_PlayerDie( gentity_t *self, gentity_t *attacker );\nint JM_BlockRespawn( gentity_t *ent );\nvoid JM_RunFrame( void );\n' >> "$G/g_local.h"
# owned weapons: given right after the normal spawn weapons
perl -0pi -e 's/(\n\tif \( client->sess.sessionTeam == TEAM_SPECTATOR \)\s*\n\t\{\n\t\tclient->ps.stats\[STAT_WEAPONS\] = 0;)/\n\tJM_GiveLoadout( ent );$1/' "$G/g_client.c"
grep -q 'JM_GiveLoadout( ent );' "$G/g_client.c"
# arena rules (kill target, lives, Duel Arena waves): every death, respawn and server frame goes past jm_rules.c
perl -0pi -e 's/(\tif \( !attacker \)\n\t\treturn;\n)/$1\n\tJM_PlayerDie( self, attacker );\n/' "$G/g_combat.c"
grep -q 'JM_PlayerDie( self, attacker );' "$G/g_combat.c"
perl -0pi -e 's/(void respawn\( gentity_t \*ent \) \{\n)/$1\t{ int jmb = JM_BlockRespawn( ent ); if ( jmb ) { if ( jmb == 2 ) MaintainBodyQueue( ent ); return; } }\n/' "$G/g_client.c"
grep -q 'JM_BlockRespawn( ent )' "$G/g_client.c"
# (the same comment is also in CalculateRanks: anchor on CheckTournament, which only G_RunFrame has before it)
perl -0pi -e 's/(\tCheckTournament\(\);\n\n\t\/\/ see if it is time to end the level\n\tCheckExitRules\(\);\n)/\tJM_RunFrame();\n$1/' "$G/g_main.c"
grep -q 'JM_RunFrame();' "$G/g_main.c"

# --- cgame (our HUD) ---
CG="$M/cgame"
# flying rockets and flechette shells (the weapons with a model in flight) blacked out the level in our screen code,
# not in the game's own (tested 2026-12-07). Their spin (RotateAroundDirection) is the one piece of math only they use:
# they now face their flight direction the way players are turned, without the spin.
perl -0pi -e 's/(\tif \( s1->apos.trType != TR_INTERPOLATE \)\n\t\{)/\tif ( s1->apos.trType != TR_INTERPOLATE )\n\t{ vec3_t jmAng; vectoangles( s1->pos.trDelta, jmAng ); AnglesToAxis( jmAng, ent.axis ); }\n\telse if ( 0 )\n\t{/' "$CG/cg_ents.c"
grep -q 'vectoangles( s1->pos.trDelta, jmAng ); AnglesToAxis( jmAng, ent.axis );' "$CG/cg_ents.c"
# the QVM starts at its first function: our jm_cgentry.c holds vmMain and calls this one
sed -i 's/^Q_EXPORT intptr_t vmMain( int command,/intptr_t CG_vmMain( int command,/' "$CG/cg_main.c"
grep -q '^intptr_t CG_vmMain( int command,' "$CG/cg_main.c"
printf '\nvoid JM_DrawHud( void );\nint JM_DrawArenaInfo( int y );\nvoid JM_OpenUIMenu( int menuID );\nint JM_InArena( void );\n#define trap_OpenUIMenu JM_OpenUIMenu\n' >> "$CG/cg_local.h"
perl -0pi -e 's/(static void CG_DrawSpectator\(void\) \n\{\t\n\tconst char\* s;\n)/$1\tif ( JM_InArena() ) return;\n/' "$CG/cg_draw.c"
grep -q 'if ( JM_InArena() ) return;' "$CG/cg_draw.c"
# the loading screen in our arenas shows our rules instead of the game's (force rank, saber only)
perl -0pi -e 's/(\n\t\/\/ game type\n\ts = BG_GetGametypeString\( cgs.gametype \);)/\n\tif ( JM_DrawArenaInfo( y ) ) return;$1/' "$CG/cg_info.c"
grep -q 'if ( JM_DrawArenaInfo( y ) ) return;' "$CG/cg_info.c"
perl -0pi -e 's/(\n\t\/\/ always draw chat\n\tCG_ChatBox_DrawStrings\(\);\n\})/\n\tJM_DrawHud();\n$1/' "$CG/cg_draw.c"
grep -q 'JM_DrawHud();' "$CG/cg_draw.c"

# Duel Arena (a team game): everyone keeps their own look, colour and lightsaber colours: the player (Ania 2026-12-07) and the bots, so Baron Durago stays orange/red
# cgame: no team skin or tint for anyone (CG_RegisterClientModelname and CG_NewClientInfo)
perl -0pi -e 's/(cgs\.gametype >= GT_TEAM\s*&& !cgs\.jediVmerc && cgs\.gametype != GT_SIEGE) \)/$1 && 0 \/* Jedi Millennium: own looks *\/ )/g' "$CG/cg_players.c"
test "$(grep -c 'GT_SIEGE && 0 /\* Jedi Millennium: own looks \*/ )' "$CG/cg_players.c")" = 2
# cgame: no team lightsaber colours at all: the player and every enemy keep their own (Ania 2026-12-07)
perl -0pi -e 's/(\t\t!cgs\.jediVmerc &&\n\t\tcent->currentState\.eType != ET_NPC)\)/$1 && 0 \/* Jedi Millennium: own colours *\/)/' "$CG/cg_players.c"
grep -q 'ET_NPC && 0 /\* Jedi Millennium: own colours \*/)' "$CG/cg_players.c"
# game: no team tint for anyone (three places in g_client.c)
perl -0pi -e 's/(level\.gametype >= GT_TEAM && level\.gametype != GT_SIEGE && !g_jediVmerc\.integer)( \)\s*\{\s*\/\/JAC: Also adjust)/$1 && 0 \/* Jedi Millennium: own looks *\/$2/' "$G/g_client.c"
grep -q 'g_jediVmerc.integer && 0 /\* Jedi Millennium: own looks \*/ )' "$G/g_client.c"
perl -0pi -e 's/(\/\/JAC: update our customRGBA for team colors\.\s*\n\tif \( level\.gametype >= GT_TEAM && level\.gametype != GT_SIEGE && !g_jediVmerc\.integer) \)/$1 && 0 \/* Jedi Millennium: own looks *\/ )/g' "$G/g_client.c"
test "$(grep -c 'g_jediVmerc.integer && 0 /\* Jedi Millennium: own looks \*/ )' "$G/g_client.c")" = 3   # the Also adjust place and the two customRGBA places
# --- ui (the game's own multiplayer menus, unchanged: built as a QVM so jamp.exe doesn't need uix86.dll) ---
UI="$M/ui"
# the QVM starts at its first function: our jm_uientry.c holds vmMain and calls this one
sed -i 's|^/\*Q_EXPORT_C\*/ Q_EXPORT intptr_t vmMain( int command,|intptr_t UI_vmMain( int command,|' "$UI/ui_main.c"
grep -q '^intptr_t UI_vmMain( int command,' "$UI/ui_main.c"
# the QVM assembler can't store 16-bit numbers in tables: the datapad move list's sound field becomes an int
perl -0pi -e 's/(\tconst char\t\*anim;\n)\tshort\tsound;(\n\} datpadmovedata_t;)/$1\tint\tsound;$2/' "$UI/ui_main.c"
grep -q '	int	sound;' "$UI/ui_main.c"
# ... and allows at most 32 KB of local variables: the demo list buffers become static, one pair per folder level (the function calls itself for subfolders)
perl -0pi -e 's/\tchar\tdemolist\[MAX_DEMOLIST\] = \{0\}, \*demoname = NULL;\n\tchar\tfileList\[MAX_DEMOLIST\] = \{0\}, \*fileName = NULL;\n(\tchar\tdemoExt\[32\] = \{0\};\n\tint\t\ti=0, j=0, len=0, numFiles=0;\n\tint\t\tprotocol = [^\n]*\n)/\tstatic char\tjmDemoBuf[3][2][MAX_DEMOLIST];\n\tstatic int\tjmDemoDepth = 0;\n\tchar\t*demolist, *demoname = NULL;\n\tchar\t*fileList, *fileName = NULL;\n$1\tif ( jmDemoDepth >= 3 ) return;\n\tdemolist = jmDemoBuf[jmDemoDepth][0]; fileList = jmDemoBuf[jmDemoDepth][1];\n\tmemset( demolist, 0, MAX_DEMOLIST ); memset( fileList, 0, MAX_DEMOLIST );\n/' "$UI/ui_main.c"
grep -q 'jmDemoBuf\[3\]\[2\]\[MAX_DEMOLIST\]' "$UI/ui_main.c"
perl -0pi -e 's/(static void UI_LoadDemosInDirectory\( const char \*directory \)\n\{.*?)\n\}\n/my $b=$1; $b=~s|sizeof\( demolist \)|MAX_DEMOLIST|g; $b=~s|sizeof\( fileList \)|MAX_DEMOLIST|g; $b=~s|(\t+)(UI_LoadDemosInDirectory\( va\( "%s\/%s", directory, fileName \) \);)|$1jmDemoDepth++; $2 jmDemoDepth--;|; "$b\n}\n"/se' "$UI/ui_main.c"
grep -q 'jmDemoDepth++; UI_LoadDemosInDirectory' "$UI/ui_main.c"
! grep -q 'sizeof( demolist )' <(sed -n '/static void UI_LoadDemosInDirectory/,/^}/p' "$UI/ui_main.c")
sed -i 's/^\tchar buffer\[MAX_MENUFILE\];$/\tstatic char buffer[MAX_MENUFILE];/' "$UI/ui_saber.c"
grep -q '^	static char buffer\[MAX_MENUFILE\];$' "$UI/ui_saber.c"
# Raven's own list sizes (OpenJK raised them; with 512 player models the menus' data is 63 MB, too big for the 2003 game's QVM memory)
perl -0pi -e 's/\n#define MAX_DEMOS 2048\n#define MAX_MOVIES 2048\n#define MAX_Q3PLAYERMODELS 1024\n#define MAX_PLAYERMODELS 512\n/\n#define MAX_DEMOS 256\n#define MAX_MOVIES 256\n#define MAX_Q3PLAYERMODELS 256\n#define MAX_PLAYERMODELS 32\n/' "$UI/ui_local.h"
grep -q '^#define MAX_PLAYERMODELS 32$' "$UI/ui_local.h"

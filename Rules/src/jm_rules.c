/* Jedi Millennium rules (GPLv2). Our own additions to the multiplayer game code.
   Settings come from the launcher as console variables:
     jm_weapons  bit mask of the weapons the player owns (1 << WP_xxx);
                 the player spawns with them and full ammo, bots never get them.
     jm_force    one digit (0-3) per force power, in the game's order (heal, jump,
                 speed, push, pull, mind trick, grip, lightning, rage, protect,
                 absorb, team heal, team energize, drain, sight, saber attack,
                 saber defense, saber throw): the player's powers are at least
                 these levels. Bots keep their own. */
#include "g_local.h"

static void JM_InitArena( void );

static vmCvar_t jm_weapons;
static vmCvar_t jm_force;
static vmCvar_t jm_mode, jm_target, jm_lives, jm_pool, jm_skill, jm_money, jm_boss, jm_escort;
static int jmKicked[MAX_CLIENTS];

void JM_Init( void ) {
	trap_Cvar_Register( &jm_weapons, "jm_weapons", "0", 0 );
	trap_Cvar_Register( &jm_force, "jm_force", "", 0 );
	JM_InitArena();
	G_Printf( "Jedi Millennium: owned weapons mask %i\n", jm_weapons.integer );
}

/* called from G_InitGame just before the list of items in use goes to the players: the owned weapons go on it.
   The player's game loads the look of the listed items with the level; a weapon it first meets in the middle
   of a match (a bought one on an arena map that has none) broke the picture: the level went black when a rocket flew. */
void JM_RegisterOwned( void ) {
	int m; gitem_t *it;
	trap_Cvar_Update( &jm_weapons );
	for ( m = WP_BRYAR_PISTOL; m <= WP_CONCUSSION; m++ ) {   /* the shop's weapons (later numbers have no item: looking one up stops the game) */
		if ( ( jm_weapons.integer & ( 1 << m ) ) && ( it = BG_FindItemForWeapon( (weapon_t)m ) ) != NULL ) RegisterItem( it );
	}
}

/* called from ClientSpawn after the normal weapons are set */
void JM_GiveLoadout( gentity_t *ent ) {
	gclient_t *client = ent->client;
	int m, mask, lvl;

	if ( ent - g_entities < MAX_CLIENTS ) jmKicked[ent - g_entities] = 0;   /* a new client in this slot */
	if ( !client || ( ent->r.svFlags & SVF_BOT ) || client->sess.sessionTeam == TEAM_SPECTATOR ) {
		return;
	}
	trap_Cvar_Update( &jm_weapons );
	mask = jm_weapons.integer;
	for ( m = WP_BRYAR_PISTOL; m < WP_NUM_WEAPONS; m++ ) {
		if ( mask & ( 1 << m ) ) {
			client->ps.stats[STAT_WEAPONS] |= ( 1 << m );
			client->ps.ammo[weaponData[m].ammoIndex] = ammoData[weaponData[m].ammoIndex].max;
		}
	}
	trap_Cvar_Update( &jm_force );
	for ( m = 0; m < NUM_FORCE_POWERS && jm_force.string[m]; m++ ) {
		lvl = jm_force.string[m] - '0';
		if ( lvl > FORCE_LEVEL_3 ) lvl = FORCE_LEVEL_3;
		if ( lvl > client->ps.fd.forcePowerLevel[m] ) {
			client->ps.fd.forcePowerLevel[m] = lvl;
		}
		/* a power can have a level from the player's profile but not be switched on (seen with Pull) */
		if ( lvl > 0 ) {
			client->ps.fd.forcePowersKnown |= ( 1 << m );
		}
	}
	G_LogPrintf( "JM_Loadout: %i weapons %i force %i\n", (int)( ent - g_entities ), client->ps.stats[STAT_WEAPONS], client->ps.fd.forcePowersKnown );
}

/* ------------------------------------------------------------------ arenas
   jm_mode    0 = normal game, 1 = Free Arena, 2 = Duel Arena (waves)
   jm_target  kills needed to win
   jm_lives   player lives (every death costs one)
   jm_pool    enemy bot names for the waves, separated by |
   jm_skill   bot skill for the waves
   jm_boss    secret duel: this bot is the last wave, at the top skill (5), and fights in the
              Strong style (JM_StrongStyle); clearing the duel pays 1000 instead of 200
   jm_escort  secret duel: two of this bot come with the boss in the last wave (Ania 2026-12-10:
              two high-ranking cultists with red sabers), also at the top skill
   The player is the one human. Free Arena counts only the player's kills;
   Duel Arena counts every enemy death (there are no allies). The launcher
   reads JM_Kill / JM_End lines from games.log. */
static int jmKills, jmLives, jmWave, jmNextWave, jmGraceUntil, jmEnded, jmExitAt, jmEarned, jmWaveSeen;

/* numbers for our HUD (cgame reads this cvar; the player and the server are the same game) */
static void JM_Hud( void ) {
	if ( !jm_mode.integer ) { trap_Cvar_Set( "jm_hud", "" ); return; }
	trap_Cvar_Set( "jm_hud", va( "%i %i %i %i %i %i", jmKills, jm_target.integer, jmLives, jm_lives.integer, jmWave, jm_money.integer + jmEarned ) );
}
static char jmPool[16][40]; static int jmPoolCount;

/* Duel Arena waves, planned at the start (Marcin): 1 enemy 70%, 2 enemies 20%, 3 enemies 10%;
   at least one wave of 2; a wave of 3 at most once and never first. The sizes add up to the kill target. */
static int jmPlan[64], jmPlanCount;
/* the secret duel's last wave: the boss, plus two escorts when jm_escort is set */
static int JM_BossWave( void ) {
	return jm_escort.string[0] ? 3 : 1;
}
static void JM_PlanWaves( int target ) {
	int left = target, s, three = 0, i, j, has2 = 0, r;
	jmPlanCount = 0;
	while ( left > 0 && jmPlanCount < 64 ) {
		r = Q_irand( 0, 99 ); s = r < 70 ? 1 : ( r < 90 ? 2 : 3 );
		if ( s == 3 && ( jmPlanCount == 0 || three ) ) s = Q_irand( 0, 89 ) < 70 ? 1 : 2;   /* 3 not allowed here: 1 or 2 in the same 70:20 ratio */
		if ( s > left ) s = left;
		if ( s == 3 ) three = 1;
		if ( s == 2 ) has2 = 1;
		jmPlan[jmPlanCount++] = s; left -= s;
	}
	if ( !has2 && jmPlanCount > 1 ) {	/* merge two waves of 1 into one wave of 2 */
		for ( i = 0; i < jmPlanCount && jmPlan[i] != 1; i++ );
		for ( j = i + 1; j < jmPlanCount && jmPlan[j] != 1; j++ );
		if ( j < jmPlanCount ) {
			jmPlan[i] = 2;
			for ( ; j < jmPlanCount - 1; j++ ) jmPlan[j] = jmPlan[j + 1];
			jmPlanCount--;
		}
	}
}

static void JM_InitArena( void ) {
	char buf[MAX_CVAR_VALUE_STRING]; char *p, *s;
	trap_Cvar_Register( &jm_mode, "jm_mode", "0", 0 );
	trap_Cvar_Register( &jm_target, "jm_target", "20", 0 );
	trap_Cvar_Register( &jm_lives, "jm_lives", "5", 0 );
	trap_Cvar_Register( &jm_pool, "jm_pool", "Reborn", 0 );
	trap_Cvar_Register( &jm_skill, "jm_skill", "3", 0 );
	trap_Cvar_Register( &jm_money, "jm_money", "0", 0 );
	trap_Cvar_Register( &jm_boss, "jm_boss", "", 0 );
	trap_Cvar_Register( &jm_escort, "jm_escort", "", 0 );
	jmKills = 0; jmLives = jm_lives.integer; jmWave = 0; jmNextWave = 0; jmGraceUntil = 0; jmEnded = 0; jmExitAt = 0; jmEarned = 0;
	Q_strncpyz( buf, jm_pool.string, sizeof( buf ) );
	if ( jm_mode.integer == 2 ) {
		if ( jm_boss.string[0] && jm_target.integer >= JM_BossWave() ) { JM_PlanWaves( jm_target.integer - JM_BossWave() ); jmPlan[jmPlanCount++] = JM_BossWave(); }   /* the secret boss (and his escort) is the last wave */
		else JM_PlanWaves( jm_target.integer );
	}
	jmPoolCount = 0; s = buf;
	while ( *s && jmPoolCount < 16 ) {
		p = strchr( s, '|' ); if ( p ) *p = 0;
		Q_strncpyz( jmPool[jmPoolCount], s, sizeof( jmPool[0] ) ); jmPoolCount++;
		if ( !p ) break;
		s = p + 1;
	}
	JM_Hud();
	if ( jm_mode.integer ) G_Printf( "Jedi Millennium arena: mode %i, %i kills, %i lives, %i enemy types\n", jm_mode.integer, jm_target.integer, jmLives, jmPoolCount );
}

static int JM_Human( void ) {
	int i;
	for ( i = 0; i < level.maxclients; i++ ) {
		gentity_t *e = &g_entities[i];
		if ( e->inuse && e->client && e->client->pers.connected == CON_CONNECTED && !( e->r.svFlags & SVF_BOT ) ) return i;
	}
	return -1;
}

/* for the bots (ai_main.c): in our arenas, the player they should look for; -1 outside the arenas */
int JM_ArenaHuman( void ) {
	return jm_mode.integer ? JM_Human() : -1;
}

static void JM_Say( const char *msg ) {
	int h = JM_Human();
	if ( h >= 0 ) trap_SendServerCommand( h, va( "cp \"%s\n\"", msg ) );
}

static void JM_End( qboolean won ) {
	jmEnded = 1; jmExitAt = level.time + 4000;
	if ( won ) jmEarned += jm_mode.integer == 1 ? 300 : ( jm_boss.string[0] ? 1000 : 200 );   /* clear reward (Marcin): Free Arena 300, Duel Arena 200, secret duel 1000 */
	JM_Hud();
	G_LogPrintf( "JM_End: %s kills %i lives %i earned %i%s\n", won ? "won" : "lost", jmKills, jmLives, jmEarned, jm_boss.string[0] ? " secret" : "" );
	/* a picture of this moment for the end screen (the menu blurs it); the player and the server are one game */
	trap_SendConsoleCommand( EXEC_APPEND, "screenshot\n" );
	JM_Say( won ? ( jm_boss.string[0] ? "^3SECRET SITH LORD DEFEATED" : "^3ARENA CLEARED" ) : "^1YOU DIED" );
}

void JM_PlayerDie( gentity_t *self, gentity_t *attacker ) {
	if ( !jm_mode.integer || jmEnded || !self->client || self->s.number >= MAX_CLIENTS ) return;
	if ( !( self->r.svFlags & SVF_BOT ) ) {
		jmLives--;
		G_LogPrintf( "JM_Death: lives %i\n", jmLives );
		if ( jmLives <= 0 ) { JM_End( qfalse ); return; }
		JM_Hud();
		if ( jmLives == 1 ) JM_Say( "^1Last life!" );
		return;
	}
	if ( jm_mode.integer == 1 && !( attacker && attacker->client && attacker != self && !( attacker->r.svFlags & SVF_BOT ) ) ) return;
	jmKills++;
	jmEarned += 15;   /* every enemy here is a Force user: 15 credits (Ania 2026-12-10, was 10-15) */
	G_LogPrintf( "JM_Kill: %i of %i earned %i\n", jmKills, jm_target.integer, jmEarned );
	if ( jmKills >= jm_target.integer ) { JM_End( qtrue ); return; }
	JM_Hud();
}

/* 1 = stay dead, 2 = leave a body and stay dead (the bot is removed), 0 = normal respawn */
int JM_BlockRespawn( gentity_t *ent ) {
	int n = ent - g_entities;
	if ( !jm_mode.integer || n < 0 || n >= MAX_CLIENTS ) return 0;
	if ( !( ent->r.svFlags & SVF_BOT ) ) return ( jmEnded && jmLives <= 0 ) ? 1 : 0;
	if ( jm_mode.integer != 2 ) return 0;
	if ( jmKicked[n] ) return 1;
	jmKicked[n] = 1;
	trap_SendConsoleCommand( EXEC_APPEND, va( "clientkick %i\n", n ) );
	return 2;
}

/* the secret duel's boss and escort: is this bot one of them? (names as in the launcher's bot list) */
static int JM_BossParty( gentity_t *ent, int bossOnly ) {
	char name[MAX_NETNAME];
	if ( jm_mode.integer != 2 || !jm_boss.string[0] || !ent || !ent->client || !( ent->r.svFlags & SVF_BOT ) ) return 0;
	Q_strncpyz( name, ent->client->pers.netname, sizeof( name ) ); Q_CleanStr( name );
	if ( !Q_stricmp( name, jm_boss.string ) ) return 1;
	return !bossOnly && jm_escort.string[0] && !Q_stricmp( name, jm_escort.string );
}

/* for the bots (ai_main.c): 1 = keep the Strong lightsaber style instead of switching around
   (Ania 2026-12-10: the secret duel's Rosh prefers the Strong style) */
int JM_StrongStyle( int client ) {
	return client >= 0 && client < MAX_CLIENTS && JM_BossParty( &g_entities[client], 1 );
}

void JM_RunFrame( void ) {
	int i, alive = 0, size, r, h;
	if ( !jm_mode.integer ) return;
	/* the boss and his escort fight with full lightsaber skill (Strong style needs attack level 3),
	   whatever their personality file gives them */
	if ( jm_mode.integer == 2 && jm_boss.string[0] ) for ( i = 0; i < level.maxclients; i++ ) {
		gentity_t *b = &g_entities[i];
		if ( !b->inuse || !JM_BossParty( b, 0 ) ) continue;
		b->client->ps.fd.forcePowersKnown |= ( 1 << FP_SABER_OFFENSE ) | ( 1 << FP_SABER_DEFENSE );
		if ( b->client->ps.fd.forcePowerLevel[FP_SABER_OFFENSE] < FORCE_LEVEL_3 ) b->client->ps.fd.forcePowerLevel[FP_SABER_OFFENSE] = FORCE_LEVEL_3;
		if ( b->client->ps.fd.forcePowerLevel[FP_SABER_DEFENSE] < FORCE_LEVEL_3 ) b->client->ps.fd.forcePowerLevel[FP_SABER_DEFENSE] = FORCE_LEVEL_3;
	}
	if ( jmExitAt && level.time >= jmExitAt ) { jmExitAt = 0; LogExit( "Jedi Millennium arena over." ); return; }
	if ( jm_mode.integer != 2 || jmEnded || level.intermissiontime ) return;
	h = JM_Human();
	if ( h < 0 || g_entities[h].client->sess.sessionTeam == TEAM_SPECTATOR ) return;
	for ( i = 0; i < level.maxclients; i++ ) {
		/* a bot counts from the moment it connects: it may wait a moment before it enters (not "in use" yet) */
		if ( level.clients[i].pers.connected != CON_DISCONNECTED && ( g_entities[i].r.svFlags & SVF_BOT ) && !jmKicked[i] ) alive++;
	}
	if ( alive ) jmWaveSeen = 1;
	/* the bots of a wave join a moment after "addbot" (it waits in the command queue): wait until they were in, at most 20 s */
	if ( alive || level.time < jmGraceUntil || ( jmWave && !jmWaveSeen && level.time < jmGraceUntil + 16000 ) ) { jmNextWave = 0; return; }
	if ( !jmNextWave ) { jmNextWave = level.time + ( jmWave ? 3000 : 1500 ); return; }
	if ( level.time < jmNextWave ) return;
	/* wave size 1-3; a 3 is rare (about 1 match in 3 sees one) */
	size = jmWave < jmPlanCount ? jmPlan[jmWave] : 1;
	if ( size > jm_target.integer - jmKills ) size = jm_target.integer - jmKills;
	if ( jm_boss.string[0] && jmWave == jmPlanCount - 1 ) {
		trap_SendConsoleCommand( EXEC_APPEND, va( "addbot \"%s\" 5 red\n", jm_boss.string ) );
		if ( jm_escort.string[0] ) for ( i = 0; i < 2; i++ ) trap_SendConsoleCommand( EXEC_APPEND, va( "addbot \"%s\" 5 red\n", jm_escort.string ) );
		size = JM_BossWave();
		JM_Say( "^1A SITH LORD APPEARS" );
	} else for ( i = 0; i < size && jmPoolCount; i++ ) {
		trap_SendConsoleCommand( EXEC_APPEND, va( "addbot \"%s\" %i red\n", jmPool[Q_irand( 0, jmPoolCount - 1 )], jm_skill.integer ) );
	}
	jmWave++; jmNextWave = 0; jmGraceUntil = level.time + 4000; jmWaveSeen = 0;
	G_LogPrintf( "JM_Wave: %i size %i\n", jmWave, size );
	JM_Hud();
}
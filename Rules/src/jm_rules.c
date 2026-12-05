/* Jedi Millenium rules (GPLv2). Our own additions to the multiplayer game code.
   Settings come from the launcher as console variables:
     jm_weapons  bit mask of the weapons the player owns (1 << WP_xxx);
                 the player spawns with them and full ammo, bots never get them.
     jm_force    one digit (0-3) per force power, in the game's order (heal, jump,
                 speed, push, pull, mind trick, grip, lightning, rage, protect,
                 absorb, team heal, team energize, drain, sight, saber attack,
                 saber defense, saber throw): the player's powers are at least
                 these levels. Bots keep their own. */
#include "g_local.h"

static vmCvar_t jm_weapons;
static vmCvar_t jm_force;

void JM_Init( void ) {
	trap_Cvar_Register( &jm_weapons, "jm_weapons", "0", 0 );
	trap_Cvar_Register( &jm_force, "jm_force", "", 0 );
	G_Printf( "Jedi Millenium: owned weapons mask %i\n", jm_weapons.integer );
}

/* called from ClientSpawn after the normal weapons are set */
void JM_GiveLoadout( gentity_t *ent ) {
	gclient_t *client = ent->client;
	int m, mask, lvl;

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
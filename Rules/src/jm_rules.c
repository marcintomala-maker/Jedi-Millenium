/* Jedi Millenium rules (GPLv2). Our own additions to the multiplayer game code.
   Settings come from the launcher as console variables:
     jm_weapons  bit mask of the weapons the player owns (1 << WP_xxx);
                 the player spawns with them and full ammo, bots never get them. */
#include "g_local.h"

static vmCvar_t jm_weapons;

void JM_Init( void ) {
	trap_Cvar_Register( &jm_weapons, "jm_weapons", "0", 0 );
	G_Printf( "Jedi Millenium: owned weapons mask %i\n", jm_weapons.integer );
}

/* called from ClientSpawn after the normal weapons are set */
void JM_GiveLoadout( gentity_t *ent ) {
	gclient_t *client = ent->client;
	int m, mask;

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
	G_LogPrintf( "JM_Loadout: %i weapons %i\n", (int)( ent - g_entities ), client->ps.stats[STAT_WEAPONS] );
}
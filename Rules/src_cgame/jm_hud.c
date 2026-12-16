/* Jedi Millennium HUD (GPLv2): money, kills and lives in the top-left corner,
   "+N" money pop-ups and the Duel Arena wave banner.
   The numbers come from our game rules through the cvar jm_hud
   ("kills target lives maxLives wave money", one server in the same game).
   Layout from the approved mockup (Tools/hud_mockup.py), in 640x480 units. */
#include "cg_local.h"
#include "ui/ui_public.h"

/* the game's join screen (player setup) flashed up for a moment before every arena match: the player joins a team
   from our start file anyway, so in our arenas the screen code doesn't open it (cg_local.h points the game's calls here) */
#undef trap_OpenUIMenu
void trap_OpenUIMenu( int menuID );
/* 1 in our arenas: the spectator line ("choose Join from the menu") is hidden for the moment before our start file joins the team */
int JM_InArena( void ) {
	char buf[8];
	trap_Cvar_VariableStringBuffer( "jm_mode", buf, sizeof( buf ) );
	return atoi( buf ) != 0;
}

void JM_OpenUIMenu( int menuID ) {
	char buf[8];
	if ( menuID == UIMENU_PLAYERCONFIG ) {
		trap_Cvar_VariableStringBuffer( "jm_mode", buf, sizeof( buf ) );
		if ( atoi( buf ) ) return;
	}
	trap_OpenUIMenu( menuID );
}
#define JM_IX	14		/* left edge shared by the money, kills and first life icon */
#define JM_BIG	32		/* money / kills icon size */
#define JM_LIFE	16		/* life icon size */

static qhandle_t jmMoney, jmFrags, jmLife, jmErgo, jmHope;
static sfxHandle_t jmSndWave, jmSndMoney;
static int jmReady;
static int jmKills, jmTarget, jmLives, jmMaxLives, jmWave, jmMoneyReal;
static float jmMoneyShown;
static int jmPopValue, jmPopStart, jmCountFrom, jmCountStart, jmWaveStart;

static vec4_t jmGold = { 0.96f, 0.77f, 0.26f, 1 };
static vec4_t jmGreen = { 0.24f, 0.86f, 0.35f, 1 };
static vec4_t jmRed = { 1, 0.16f, 0.16f, 1 };
static vec4_t jmTxt = { 1, 0.68f, 0, 1 };

static void JM_HudInit( void ) {
	jmMoney = trap_R_RegisterShaderNoMip( "jm/hud_money" );
	jmFrags = trap_R_RegisterShaderNoMip( "jm/hud_frags" );
	jmLife = trap_R_RegisterShaderNoMip( "jm/hud_life" );
	jmErgo = trap_R_RegisterFont( "ergoec" );
	jmHope = trap_R_RegisterFont( "anewhope" );
	jmSndWave = trap_S_RegisterSound( "sound/weapons/saber/enemy_saber_on.wav" );
	jmSndMoney = trap_S_RegisterSound( "sound/interface/menuroam.wav" );
	jmReady = 1;
}

/* widescreen: the 640x480 screen is stretched sideways, so squeeze our pictures back */
static float JM_Aspect( void ) {
	if ( !cgs.glconfig.vidHeight ) return 1;
	return ( 640.0f / 480.0f ) / ( (float)cgs.glconfig.vidWidth / (float)cgs.glconfig.vidHeight );
}

static void JM_Text( float x, float y, const char *s, float scale, vec4_t col, qhandle_t font ) {
	trap_R_Font_DrawString( (int)x, (int)y, s, col, font | STYLE_DROPSHADOW, -1, scale );
}

static void JM_Icon( qhandle_t sh, float x, float y, float size, float alpha, vec4_t col ) {
	vec4_t c;
	c[0] = col[0]; c[1] = col[1]; c[2] = col[2]; c[3] = alpha;
	trap_R_SetColor( c );
	CG_DrawPic( x, y, size * JM_Aspect(), size, sh );
	trap_R_SetColor( NULL );
}

static void JM_ReadState( void ) {
	char buf[128];
	int k = 0, t = 0, l = 0, ml = 0, w = 0, m = 0;
	trap_Cvar_VariableStringBuffer( "jm_hud", buf, sizeof( buf ) );
	if ( !buf[0] ) { jmTarget = 0; return; }
	sscanf( buf, "%i %i %i %i %i %i", &k, &t, &l, &ml, &w, &m );
	if ( jmTarget && m > jmMoneyReal ) {	/* money earned: pop-up, then count up */
		jmPopValue = m - jmMoneyReal; jmPopStart = cg.time; jmCountFrom = (int)jmMoneyShown;
	} else if ( !jmTarget ) {
		jmMoneyShown = (float)m;
	}
	if ( jmTarget && w > jmWave ) { jmWaveStart = cg.time; trap_S_StartLocalSound( jmSndWave, CHAN_LOCAL_SOUND ); }
	jmKills = k; jmTarget = t; jmLives = l; jmMaxLives = ml; jmWave = w; jmMoneyReal = m;
}

void JM_DrawHud( void ) {
	char s[64];
	float x, y, sc, f;
	int i;
	const int popFly = 900, countTime = 600;

	if ( !jmReady ) JM_HudInit();
	JM_ReadState();
	if ( !jmTarget || cg.snap == NULL || cg.snap->ps.pm_type == PM_INTERMISSION ) return;

	/* "+N" flies from the middle of the screen into the money counter, then the counter counts up */
	if ( jmPopValue ) {
		f = (float)( cg.time - jmPopStart ) / popFly;
		if ( f >= 1 ) {
			if ( !jmCountStart ) { jmCountStart = cg.time; trap_S_StartLocalSound( jmSndMoney, CHAN_LOCAL_SOUND ); }
		} else {
			Com_sprintf( s, sizeof( s ), "+%i", jmPopValue );
			sc = 1.6f - 0.8f * f;
			x = 300 + ( JM_IX + JM_BIG + 8 - 300 ) * f * f;
			y = 150 + ( 12 - 150 ) * f * f;
			JM_Text( x * JM_Aspect(), y, s, sc, jmGold, jmErgo );
		}
	}
	if ( jmCountStart ) {
		f = (float)( cg.time - jmCountStart ) / countTime;
		if ( f >= 1 ) { jmMoneyShown = (float)jmMoneyReal; jmCountStart = 0; jmPopValue = 0; }
		else jmMoneyShown = jmCountFrom + ( jmMoneyReal - jmCountFrom ) * f;
	} else if ( !jmPopValue ) {
		jmMoneyShown = (float)jmMoneyReal;
	}

	/* money (gold), with a short pulse while it counts up */
	sc = jmCountStart ? 1.0f + 0.15f * sin( M_PI * ( cg.time - jmCountStart ) / countTime ) : 1.0f;
	JM_Icon( jmMoney, JM_IX * JM_Aspect(), 12, JM_BIG, 1, jmGold );
	Com_sprintf( s, sizeof( s ), "%i", (int)( jmMoneyShown + 0.5f ) );
	JM_Text( ( JM_IX + JM_BIG ) * JM_Aspect() + 8, 12 + 2 - 4 * ( sc - 1 ), s, 0.9f * sc, jmGold, jmErgo );

	/* kills X / Y (green) */
	JM_Icon( jmFrags, JM_IX * JM_Aspect(), 52, JM_BIG, 1, jmGreen );
	Com_sprintf( s, sizeof( s ), "%i / %i", jmKills, jmTarget );
	JM_Text( ( JM_IX + JM_BIG ) * JM_Aspect() + 8, 52 + 2, s, 0.9f, jmGreen, jmErgo );

	/* lives: one red icon each, lost ones faded */
	for ( i = 0; i < jmMaxLives && i < 10; i++ ) {
		JM_Icon( jmLife, ( JM_IX + i * ( JM_LIFE + 4 ) ) * JM_Aspect(), 92, JM_LIFE, i < jmLives ? 1.0f : 0.25f, jmRed );
	}

	/* wave banner for 2.5 s */
	if ( jmWave && cg.time - jmWaveStart < 2500 ) {
		f = (float)( cg.time - jmWaveStart ) / 2500;
		Com_sprintf( s, sizeof( s ), "WAVE %i", jmWave );
		jmTxt[3] = f < 0.8f ? 1 : ( 1 - f ) * 5;
		sc = 1.2f;
		x = 320 - trap_R_Font_StrLenPixels( s, jmHope, sc ) / 2.0f;
		JM_Text( x, 70, s, sc, jmTxt, jmHope );
		jmTxt[3] = 1;
	}
}

/* loading screen in our arenas: our own rules instead of the game's lines ("Duel", force rank, "saber only"),
   which don't fit (Ania, third list). Called from CG_DrawInformation; returns 0 outside our arenas. */
static int JM_CvarInt( const char *name ) {
	char buf[16];
	trap_Cvar_VariableStringBuffer( name, buf, sizeof( buf ) );
	return atoi( buf );
}

int JM_DrawArenaInfo( int y ) {
	int mode = JM_CvarInt( "jm_mode" ), target = JM_CvarInt( "jm_target" ), lives = JM_CvarInt( "jm_lives" );
	const int step = 22, flags = UI_CENTER | UI_BIGFONT | UI_DROPSHADOW;
	if ( mode != 1 && mode != 2 ) return 0;
	UI_DrawProportionalString( 320, y, mode == 1 ? "FREE ARENA" : "DUEL ARENA", flags, colorWhite ); y += step + 6;
	UI_DrawProportionalString( 320, y, mode == 1 ? va( "Everyone fights everyone. Get %i kills to win.", target )
		: va( "Enemies come in waves. Defeat %i of them to win.", target ), flags, colorWhite ); y += step;
	UI_DrawProportionalString( 320, y, va( "You have %i lives.", lives ), flags, colorWhite ); y += step;
	UI_DrawProportionalString( 320, y, "Your weapons and Force powers from the shop are with you.", flags, colorWhite );
	return 1;
}

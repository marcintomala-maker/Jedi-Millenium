/* Jedi Millennium: bots take the shortest way over the map's bot route (GPLv2).
   Ania 2026-12-16: on Imperial Control Room the bots circled the edges and never reached her in the middle.
   The game's bots walk a map's route in the order its points are numbered and leave that order only for a
   linked point that is closer by that numbering (CheckForShorterRoutes). On a route drawn as a ring, or with
   few links, that sends them the long way round. Here the real walking distance to the destination is worked
   out over the whole route (each point to the next and previous one, plus the links in the route file;
   the menu adds checked links on the Duel Arena maps), and the bot steps to the point that is on the
   shortest way. Only in our arenas (CheckForShorterRoutes calls JM_NavNext when JM_ArenaHuman() >= 0). */
#include "g_local.h"

extern wpobject_t *gWPArray[MAX_WPARRAY_SIZE];
extern int gWPNum;

#define JM_ONEWAY_FWD  0x00004000   /* WPFLAG_ONEWAY_FWD (ai_main.h) */
#define JM_ONEWAY_BACK 0x00008000   /* WPFLAG_ONEWAY_BACK */
#define JM_NAV_CACHE 8
#define JM_NAV_REV 32768
#define JM_FAR 1e30f

static int jmNavNum = -1;                                /* gWPNum the tables below were made for */
static int jmRevStart[MAX_WPARRAY_SIZE + 1];             /* links into each point: jmRevList[jmRevStart[p] .. jmRevStart[p+1]-1] */
static int jmRevList[JM_NAV_REV];
static float jmDist[JM_NAV_CACHE][MAX_WPARRAY_SIZE];     /* walking distance from every point to a destination */
static int jmDest[JM_NAV_CACHE], jmUsed[JM_NAV_CACHE], jmClock;
static int jmHeap[MAX_WPARRAY_SIZE], jmPos[MAX_WPARRAY_SIZE], jmHeapN;

static int JM_Ok( int p ) { return p >= 0 && p < gWPNum && gWPArray[p] && gWPArray[p]->inuse; }

static float JM_Len( int a, int b ) {
	vec3_t d;
	VectorSubtract( gWPArray[a]->origin, gWPArray[b]->origin, d );
	return VectorLength( d );
}

/* may a bot walk from point a straight to point b? (a link in the file, or the next/previous point) */
static int JM_Step( int a, int b ) {
	int i;
	if ( !JM_Ok( a ) || !JM_Ok( b ) ) return 0;
	if ( b == a + 1 ) return !( ( gWPArray[a]->flags | gWPArray[b]->flags ) & JM_ONEWAY_BACK );
	if ( b == a - 1 ) return !( ( gWPArray[a]->flags | gWPArray[b]->flags ) & JM_ONEWAY_FWD );
	for ( i = 0; i < gWPArray[a]->neighbornum && i < MAX_NEIGHBOR_SIZE; i++ ) {
		if ( gWPArray[a]->neighbors[i].num == b && !gWPArray[a]->neighbors[i].forceJumpTo ) return 1;   /* the game's bots never take force-jump links */
	}
	return 0;
}

/* our extra links for this map (Rules/pk3/botlinks/<map>.txt, made by Tools/route_links.ps1 from the game's own map
   and route: straight walks checked for walls, gaps, kill zones and steps). "points N" first: if the route here has
   another number of points (a changed route file), the links are not used. Then one "a>b" per line. */
static char jmLinkText[16384];
static void JM_AddLinks( void ) {
	char map[MAX_QPATH], path[MAX_QPATH + 16];
	fileHandle_t f; int len, a, b, i, k, added = 0;
	char *s;
	trap_Cvar_VariableStringBuffer( "mapname", map, sizeof( map ) );
	Com_sprintf( path, sizeof( path ), "botlinks/%s.txt", map );
	len = trap_FS_FOpenFile( path, &f, FS_READ );
	if ( !f ) return;
	if ( len <= 0 || len >= (int)sizeof( jmLinkText ) ) { trap_FS_FCloseFile( f ); return; }
	trap_FS_Read( jmLinkText, len, f ); trap_FS_FCloseFile( f ); jmLinkText[len] = 0;
	s = jmLinkText;
	if ( Q_strncmp( s, "points ", 7 ) || atoi( s + 7 ) != gWPNum ) { G_Printf( "Jedi Millennium: %s is for another bot route, not used\n", path ); return; }
	while ( *s ) {
		while ( *s && *s != '\n' ) s++;
		while ( *s == '\n' || *s == '\r' ) s++;
		if ( *s < '0' || *s > '9' ) continue;
		a = atoi( s ); while ( *s >= '0' && *s <= '9' ) s++;
		if ( *s != '>' ) continue;
		b = atoi( s + 1 );
		if ( !JM_Ok( a ) || !JM_Ok( b ) || a == b ) continue;
		k = gWPArray[a]->neighbornum;
		if ( k < 0 || k >= MAX_NEIGHBOR_SIZE - 1 ) continue;   /* the game copies one entry past the count: keep a free one */
		for ( i = 0; i < k; i++ ) if ( gWPArray[a]->neighbors[i].num == b ) break;
		if ( i < k ) continue;
		gWPArray[a]->neighbors[k].num = b; gWPArray[a]->neighbors[k].forceJumpTo = 0; gWPArray[a]->neighbornum = k + 1; added++;
	}
	G_Printf( "Jedi Millennium: %i extra bot route links from %s\n", added, path );
}

static void JM_NavTables( void ) {
	int p, i, n, c;
	static int cnt[MAX_WPARRAY_SIZE];
	jmNavNum = gWPNum;
	JM_AddLinks();
	for ( i = 0; i < JM_NAV_CACHE; i++ ) { jmDest[i] = -1; jmUsed[i] = 0; }
	for ( p = 0; p < gWPNum; p++ ) cnt[p] = 0;
	for ( p = 0; p < gWPNum; p++ ) {
		if ( !JM_Ok( p ) ) continue;
		for ( i = 0; i < gWPArray[p]->neighbornum && i < MAX_NEIGHBOR_SIZE; i++ ) {
			n = gWPArray[p]->neighbors[i].num;
			if ( JM_Ok( n ) && !gWPArray[p]->neighbors[i].forceJumpTo ) cnt[n]++;
		}
	}
	c = 0;
	for ( p = 0; p < gWPNum; p++ ) { jmRevStart[p] = c; c += cnt[p]; if ( c > JM_NAV_REV ) c = JM_NAV_REV; cnt[p] = jmRevStart[p]; }
	jmRevStart[gWPNum] = c;
	for ( p = 0; p < gWPNum; p++ ) {
		if ( !JM_Ok( p ) ) continue;
		for ( i = 0; i < gWPArray[p]->neighbornum && i < MAX_NEIGHBOR_SIZE; i++ ) {
			n = gWPArray[p]->neighbors[i].num;
			if ( JM_Ok( n ) && !gWPArray[p]->neighbors[i].forceJumpTo && cnt[n] < jmRevStart[n + 1] ) jmRevList[cnt[n]++] = p;
		}
	}
	G_Printf( "Jedi Millennium: bot route %i points, %i links\n", gWPNum, c );
}

/* a small heap of points ordered by distance (for the shortest-way search) */
static void JM_HeapSwap( int a, int b ) {
	int t = jmHeap[a]; jmHeap[a] = jmHeap[b]; jmHeap[b] = t;
	jmPos[jmHeap[a]] = a; jmPos[jmHeap[b]] = b;
}
static void JM_HeapUp( float *d, int k ) {
	while ( k > 0 && d[jmHeap[( k - 1 ) / 2]] > d[jmHeap[k]] ) { JM_HeapSwap( k, ( k - 1 ) / 2 ); k = ( k - 1 ) / 2; }
}
static int JM_HeapPop( float *d ) {
	int top = jmHeap[0], k = 0, c;
	jmHeapN--; jmPos[top] = -2;
	if ( jmHeapN > 0 ) {
		jmHeap[0] = jmHeap[jmHeapN]; jmPos[jmHeap[0]] = 0;
		for ( ;; ) {
			c = 2 * k + 1; if ( c >= jmHeapN ) break;
			if ( c + 1 < jmHeapN && d[jmHeap[c + 1]] < d[jmHeap[c]] ) c++;
			if ( d[jmHeap[c]] >= d[jmHeap[k]] ) break;
			JM_HeapSwap( k, c ); k = c;
		}
	}
	return top;
}
static void JM_Relax( float *d, int from, int to ) {   /* to = the point closer to the destination */
	float nd;
	if ( !JM_Ok( from ) || jmPos[from] == -2 || !JM_Step( from, to ) ) return;
	nd = d[to] + JM_Len( from, to );
	if ( nd >= d[from] ) return;
	d[from] = nd;
	if ( jmPos[from] == -1 ) { jmPos[from] = jmHeapN; jmHeap[jmHeapN++] = from; }
	JM_HeapUp( d, jmPos[from] );
}

static float *JM_DistTo( int dest ) {
	int s, p, u, i, best = 0;
	float *d;
	if ( jmNavNum != gWPNum ) JM_NavTables();
	jmClock++;
	for ( s = 0; s < JM_NAV_CACHE; s++ ) {
		if ( jmDest[s] == dest ) { jmUsed[s] = jmClock; return jmDist[s]; }
		if ( jmUsed[s] < jmUsed[best] ) best = s;
	}
	s = best; jmDest[s] = dest; jmUsed[s] = jmClock; d = jmDist[s];
	for ( p = 0; p < gWPNum; p++ ) { d[p] = JM_FAR; jmPos[p] = -1; }
	d[dest] = 0; jmHeapN = 1; jmHeap[0] = dest; jmPos[dest] = 0;
	while ( jmHeapN > 0 ) {
		u = JM_HeapPop( d );
		JM_Relax( d, u + 1, u );
		JM_Relax( d, u - 1, u );
		for ( i = jmRevStart[u]; i < jmRevStart[u + 1]; i++ ) JM_Relax( d, jmRevList[i], u );
	}
	return d;
}

/* Unstick watchdog (Ania 2026-12-16: on Taspir bots stood at the edge of the bridges, running in place, until she hit them).
   A bot that has not moved 48 units in 2.5 s while it is not fighting, not told to stand still and not waiting for a lift
   gives up the route point it was heading for (the game itself waits 10 s, then often picks the same point again) and
   avoids that point for 20 s. Each case goes to the game log with the place, so playtests show where routes are bad. */
#define JM_STUCK_MS 2500
#define JM_AVOID_MS 20000
static vec3_t jmAnchor[MAX_CLIENTS];
static int jmAnchorTime[MAX_CLIENTS], jmAvoid[MAX_CLIENTS], jmAvoidUntil[MAX_CLIENTS], jmStuckCount;

/* is route point wp near the spot this bot just got stuck on? (within 96 units: on Taspir's dense routes the next point
   is 32 units on, so avoiding the one point alone sent the bot back to the same spot) */
int JM_Avoided( int client, int wp ) {
	vec3_t d;
	if ( client < 0 || client >= MAX_CLIENTS || jmAvoidUntil[client] <= level.time || !JM_Ok( wp ) || !JM_Ok( jmAvoid[client] ) ) return 0;
	VectorSubtract( gWPArray[wp]->origin, gWPArray[jmAvoid[client]]->origin, d );
	return VectorLength( d ) < 96;
}

/* while the game picks a bot's nearest route point, the points it should avoid are switched off (hide 1), then back on (hide 0) */
static int jmHidden[64], jmHiddenN;
void JM_AvoidHide( int client, int hide ) {
	int p;
	if ( !hide ) { for ( p = 0; p < jmHiddenN; p++ ) if ( gWPArray[jmHidden[p]] ) gWPArray[jmHidden[p]]->inuse = 1; jmHiddenN = 0; return; }
	jmHiddenN = 0;
	for ( p = 0; p < gWPNum && jmHiddenN < 64; p++ ) if ( JM_Avoided( client, p ) ) { jmHidden[jmHiddenN++] = p; }
	for ( p = 0; p < jmHiddenN; p++ ) gWPArray[jmHidden[p]]->inuse = 0;
}

int JM_Stuck( int client, vec3_t origin, int wp, int busy ) {
	vec3_t d;
	if ( client < 0 || client >= MAX_CLIENTS ) return 0;
	VectorSubtract( origin, jmAnchor[client], d );
	if ( busy || jmAnchorTime[client] == 0 || jmAnchorTime[client] > level.time || VectorLength( d ) > 48 ) {
		VectorCopy( origin, jmAnchor[client] ); jmAnchorTime[client] = level.time; return 0;
	}
	if ( level.time - jmAnchorTime[client] < JM_STUCK_MS ) return 0;
	VectorCopy( origin, jmAnchor[client] ); jmAnchorTime[client] = level.time;
	jmAvoid[client] = wp; jmAvoidUntil[client] = level.time + JM_AVOID_MS; jmStuckCount++;
	G_Printf( "Jedi Millennium: bot %i stuck at %i %i %i going to route point %i (%i so far)\n", client, (int)origin[0], (int)origin[1], (int)origin[2], wp, jmStuckCount );
	return 1;
}

/* the point a bot standing at 'cur' should walk to next on its way to 'dest'; -1 = no way known (the game's own choice stays) */
int JM_NavNext( int cur, int dest, int client ) {
	float *d, l, bestLen;
	int i, n, best = -1;
	if ( !JM_Ok( cur ) || !JM_Ok( dest ) || cur == dest || gWPNum < 2 ) return -1;
	d = JM_DistTo( dest );
	if ( d[cur] >= JM_FAR ) return -1;
	bestLen = JM_FAR;
	for ( i = -2; i < gWPArray[cur]->neighbornum && i < MAX_NEIGHBOR_SIZE; i++ ) {
		n = ( i == -2 ) ? cur + 1 : ( i == -1 ) ? cur - 1 : gWPArray[cur]->neighbors[i].num;
		if ( !JM_Ok( n ) || !JM_Step( cur, n ) || d[n] >= d[cur] ) continue;   /* only points that are really closer: no going back and forth */
		if ( JM_Avoided( client, n ) ) continue;   /* near the spot this bot just got stuck on */
		l = JM_Len( cur, n ) + d[n];
		if ( l < bestLen ) { bestLen = l; best = n; }
	}
	return best;
}

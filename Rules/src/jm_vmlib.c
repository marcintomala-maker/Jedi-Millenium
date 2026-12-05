/* Jedi Millenium: small C library additions for the QVM build. GPLv2. */
#include "qcommon/q_shared.h"

int vsnprintf( char *str, size_t size, const char *format, va_list args ) {
	static char big[32000];
	int len = vsprintf( big, format, args );
	if ( size > 0 ) {
		int n = len < (int)size - 1 ? len : (int)size - 1;
		memcpy( str, big, n );
		str[n] = 0;
	}
	return len;
}

int strncmp( const char *s1, const char *s2, size_t n ) {
	while ( n-- > 0 ) {
		if ( *s1 != *s2 ) return (unsigned char)*s1 - (unsigned char)*s2;
		if ( !*s1 ) return 0;
		s1++; s2++;
	}
	return 0;
}

char *strrchr( const char *s, int c ) {
	const char *last = NULL;
	do { if ( *s == (char)c ) last = s; } while ( *s++ );
	return (char *)last;
}
int errno;

double strtod( const char *s, char **end ) {
	const char *p = s;
	double v = _atof( &p );
	if ( end ) *end = (char *)p;
	return v;
}

int isalpha( int c ) { return ( c >= 'a' && c <= 'z' ) || ( c >= 'A' && c <= 'Z' ); }
int isdigit( int c ) { return c >= '0' && c <= '9'; }
int isspace( int c ) { return c == ' ' || ( c >= 9 && c <= 13 ); }

/* engine calls the newer code uses, mapped to what the original game has */
void trap_Printf( const char *fmt );
void trap_Print( const char *fmt ) { trap_Printf( fmt ); }
/* the original game has no such call: nothing to clean */
void trap_G2API_CleanEntAttachments( void ) { }
void trap_G2API_AttachInstanceToEntNum( void *ghoul2, int entityNum, qboolean server ) { }
void trap_G2API_ClearAttachedInstance( int entityNum ) { }
qboolean trap_G2API_OverrideServer( void *serverInstance ) { return qfalse; }
qboolean trap_G2API_RemoveBone( void *ghoul2, const char *boneName, int modelIndex ) { return qfalse; }
void *bsearch( const void *key, const void *base, size_t n, size_t size, int (*cmp)( const void *, const void * ) ) {
	int lo = 0, hi = (int)n - 1;
	while ( lo <= hi ) {
		int mid = ( lo + hi ) / 2;
		const char *p = (const char *)base + mid * size;
		int r = cmp( key, p );
		if ( r == 0 ) return (void *)p;
		if ( r < 0 ) hi = mid - 1; else lo = mid + 1;
	}
	return NULL;
}

int sprintf( char *buf, const char *fmt, ... ) {
	va_list ap; int n;
	va_start( ap, fmt ); n = vsprintf( buf, fmt, ap ); va_end( ap );
	return n;
}

int snprintf( char *buf, size_t size, const char *fmt, ... ) {
	va_list ap; int n;
	va_start( ap, fmt ); n = vsnprintf( buf, size, fmt, ap ); va_end( ap );
	return n;
}

double fmod( double x, double y ) {
	double q;
	if ( y == 0 ) return 0;
	q = x / y;
	q = q < 0 ? ceil( q ) : floor( q );
	return x - q * y;
}

float sqrtf( float x ) { return (float)sqrt( x ); }
float fabsf( float x ) { return x < 0 ? -x : x; }
float floorf( float x ) { return (float)floor( x ); }
float ceilf( float x ) { return (float)ceil( x ); }
float sinf( float x ) { return (float)sin( x ); }
float cosf( float x ) { return (float)cos( x ); }
int stricmp( const char *a, const char *b ) { return Q_stricmp( a, b ); }

/* only used by an unused helper; game memory instead of the C heap */
void *G_Alloc( int size );
void *malloc( size_t size ) { return G_Alloc( (int)size ); }
void free( void *p ) { }
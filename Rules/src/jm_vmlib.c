/* Jedi Millennium: small C library additions for the QVM build. GPLv2. */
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
#ifdef QAGAME
void *G_Alloc( int size );
void *malloc( size_t size ) { return G_Alloc( (int)size ); }
#else
/* cgame: a fixed pool (nothing is ever freed) */
static char jmPool[262144]; static int jmPoolUsed;
void *malloc( size_t size ) { char *p; size = ( size + 15 ) & ~15; if ( jmPoolUsed + (int)size > (int)sizeof( jmPool ) ) return NULL; p = jmPool + jmPoolUsed; jmPoolUsed += (int)size; return p; }
#endif
void free( void *p ) { }

/* atan and powf (the camera code uses them; the engine only gives atan2) */
double atan2( double y, double x );
double atan( double x ) { return atan2( x, 1.0 ); }
static float JM_Ln( float x ) {	/* natural log, x > 0 */
	int k = 0; float y, y2, s = 0, t; int n;
	while ( x > 2.0f ) { x *= 0.5f; k++; }
	while ( x < 0.5f ) { x *= 2.0f; k--; }
	y = ( x - 1 ) / ( x + 1 ); y2 = y * y; t = y;
	for ( n = 1; n < 30; n += 2 ) { s += t / n; t *= y2; }
	return 2 * s + k * 0.69314718f;
}
static float JM_Exp( float x ) {
	int k = 0; float s = 1, t = 1; int n;
	while ( x > 0.5f ) { x *= 0.5f; k++; }
	while ( x < -0.5f ) { x *= 0.5f; k++; }
	for ( n = 1; n < 20; n++ ) { t *= x / n; s += t; }
	while ( k-- > 0 ) s *= s;
	return s;
}
float powf( float x, float y ) {
	if ( y == 0 ) return 1;
	if ( x <= 0 ) return 0;
	return JM_Exp( y * JM_Ln( x ) );
}
double tan( double x );
float tanf( float x ) { return (float)tan( x ); }

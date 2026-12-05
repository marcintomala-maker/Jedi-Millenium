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
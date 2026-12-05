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
/* Jedi Millennium: settings for building the game code as a QVM (bytecode
   that the original jamp.exe runs itself). Included from q_shared.h
   instead of the system C headers, which a QVM cannot use. GPLv2. */
#ifndef JM_VM_H
#define JM_VM_H

#include "game/bg_lib.h"

#define assert(exp)   ((void)0)
#define OS_STRING     "q3vm"
#define ARCH_STRING   "bytecode"
#define ID_INLINE
#define QINLINE
#define PATH_SEP      '/'
#define DLL_EXT       ".qvm"
#define Q3_LITTLE_ENDIAN

typedef int            intptr_t;
typedef unsigned int   uintptr_t;
typedef int            int32_t;
typedef unsigned int   uint32_t;
typedef short          int16_t;
typedef unsigned short uint16_t;
typedef signed char    int8_t;
typedef unsigned char  uint8_t;

/* the newer code's "plain C" switches */
#define inline
#define __inline
#define __GCC__ 1
#define RAND_MAX 0x7fff
#define offsetof(type, member) ((size_t)&(((type *)0)->member))

#ifndef NULL
#define NULL ((void *)0)
#endif

/* extra C library pieces the newer code uses (Rules/src/jm_vmlib.c) */
int vsnprintf( char *str, size_t size, const char *format, va_list args );
int strncmp( const char *s1, const char *s2, size_t n );
char *strrchr( const char *s, int c );
double strtod( const char *s, char **end );
int isalpha( int c );
int isdigit( int c );
int isspace( int c );
extern int errno;
#define ERANGE   34
#define HUGE_VAL 3.4e38
#define isnan(x) ((x) != (x))

#endif
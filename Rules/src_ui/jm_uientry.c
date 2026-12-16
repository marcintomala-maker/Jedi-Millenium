/* first file of the ui QVM (the game's multiplayer menus): the QVM starts at the first function, which must be vmMain.
   Jedi Millennium builds the game's own menu code as a QVM so jamp.exe doesn't need uix86.dll (Smart App Control
   blocked it on 2026-12-15). GPLv2. */
int UI_vmMain( int command, int arg0, int arg1, int arg2, int arg3, int arg4, int arg5, int arg6, int arg7, int arg8, int arg9, int arg10, int arg11 );
int vmMain( int command, int arg0, int arg1, int arg2, int arg3, int arg4, int arg5, int arg6, int arg7, int arg8, int arg9, int arg10, int arg11 ) {
	return UI_vmMain( command, arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11 );
}

// Jedi Millennium HUD icons (pictures from the game's own menus, drawn by our cgame QVM)
// The colour comes from the HUD code (vertex colour); black parts are see-through.
jm/hud_money
{
	nopicmip
	nomipmaps
	{
		map gfx/menus/mission_loc_but_off
		blendFunc GL_SRC_ALPHA GL_ONE_MINUS_SRC_ALPHA
		rgbGen vertex
		alphaGen vertex
	}
}
jm/hud_frags
{
	nopicmip
	nomipmaps
	{
		map gfx/menus/scrollbar_thumb
		blendFunc GL_SRC_ALPHA GL_ONE
		rgbGen vertex
		alphaGen vertex
	}
}
jm/hud_life
{
	nopicmip
	nomipmaps
	{
		map gfx/menus/dp_arrow_ron
		blendFunc GL_SRC_ALPHA GL_ONE_MINUS_SRC_ALPHA
		rgbGen vertex
		alphaGen vertex
	}
	{
		map gfx/menus/dp_arrow_ron
		blendFunc GL_SRC_ALPHA GL_ONE
		rgbGen vertex
		alphaGen vertex
	}
}

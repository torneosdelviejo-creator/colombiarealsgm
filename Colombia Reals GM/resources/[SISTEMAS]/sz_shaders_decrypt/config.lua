--[[
	sz_shaders — panel y recurso.
	Edita COLORS y vuelve a correr tools/generate_assets.ps1 si regeneras assets tintados.
]]

CONFIG = {
	command = "shaders",
	commandAlias = "szshaders",
	key = "F10",

	designW = 820,
	designH = 500,
	screenMargin = 20,
	baseScreenW = 1600,
	baseScreenH = 900,

	-- Paleta slate / acero (neutral). Las texturas blancas se tiñen con estos RGBA.
	colors = {
		overlay = { 6, 8, 12, 170 },
		shadow = { 0, 0, 0, 110 },
		panel = { 22, 24, 28, 250 },
		sidebar = { 16, 18, 22, 255 },
		header = { 28, 30, 36, 255 },
		accent = { 94, 160, 210, 255 },
		accentSoft = { 94, 160, 210, 55 },
		accentOn = { 12, 16, 22, 255 },
		text = { 238, 241, 245, 255 },
		textDim = { 140, 148, 160, 255 },
		textMute = { 100, 108, 120, 255 },
		row = { 32, 35, 42, 255 },
		rowHover = { 40, 44, 52, 255 },
		rowActive = { 38, 48, 60, 255 },
		chipOn = { 70, 170, 120, 255 },
		chipOff = { 80, 86, 96, 255 },
		toggleOff = { 58, 62, 72, 255 },
		toggleOn = { 94, 160, 210, 255 },
		btnPrimary = { 56, 150, 112, 255 },
		btnGhost = { 48, 52, 60, 255 },
		btnDanger = { 176, 68, 78, 255 },
		ok = { 90, 190, 120, 255 },
		bad = { 220, 90, 100, 255 },
		navIdle = { 26, 28, 34, 255 },
		navActive = { 36, 48, 62, 255 },
	},
}

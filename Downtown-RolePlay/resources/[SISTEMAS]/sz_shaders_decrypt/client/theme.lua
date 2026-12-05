--[[
	Carga texturas y tipografía del panel.
	Texto siempre a escala 1 (el tamaño va en dxCreateFont) para evitar blur.
]]

Theme = {
	loaded = false,
	gfx = {},
	fonts = {},
	scale = 1,
	fontScale = 1,
	x = 0,
	y = 0,
	w = 0,
	h = 0,
	screenW = 0,
	screenH = 0,
}

local GFX_NAMES = {
	"panel_shadow", "panel_bg", "sidebar_bg", "content_bg",
	"nav_idle", "nav_active", "nav_accent",
	"row", "row_hover", "icon_plate",
	"toggle_off", "toggle_on", "toggle_knob", "chip",
	"pill_idle", "pill_active", "select_bg",
	"btn_primary", "btn_ghost", "btn_danger", "btn_close",
	"brand_mark", "footer_bar",
	"ic_close", "ic_check", "ic_sliders", "ic_gauge", "ic_eye", "ic_globe",
	"ic_spark", "ic_shadow", "ic_layers", "ic_user", "ic_car", "ic_zap",
	"ic_sun", "ic_moon", "ic_cloud", "ic_tree", "ic_box", "ic_chevron",
	"ic_refresh", "ic_save",
}

local function toColor(c)
	if type(c) ~= "table" then
		return tocolor(255, 255, 255, 255)
	end
	return tocolor(c[1] or 255, c[2] or 255, c[3] or 255, c[4] or 255)
end

function Theme.color(name, alpha)
	local c = CONFIG.colors and CONFIG.colors[name]
	if not c then
		return tocolor(255, 255, 255, alpha or 255)
	end
	if alpha then
		return tocolor(c[1], c[2], c[3], alpha)
	end
	return toColor(c)
end

local function destroyFonts()
	for k, f in pairs(Theme.fonts) do
		if type(f) == "userdata" and isElement(f) then
			destroyElement(f)
		end
		Theme.fonts[k] = nil
	end
end

local function tryCreateFont(path, size)
	if not path or not fileExists(path) then
		return nil
	end
	-- "proof" suele verse más nítido en UI que antialiased escalado
	return dxCreateFont(path, size, false, "proof")
end

local function loadFonts()
	destroyFonts()
	local s = Theme.fontScale or Theme.scale or 1
	local function size(n)
		return math.max(9, math.floor(n * s + 0.5))
	end

	Theme.fonts.title = tryCreateFont("fonts/title.otf", size(15)) or "default-bold"
	Theme.fonts.semibold = tryCreateFont("fonts/semibold.ttf", size(12))
		or tryCreateFont("fonts/title.otf", size(12))
		or "default-bold"
	Theme.fonts.body = tryCreateFont("fonts/medium.ttf", size(11))
		or tryCreateFont("fonts/semibold.ttf", size(11))
		or "default"
	Theme.fonts.small = tryCreateFont("fonts/regular.ttf", size(10))
		or tryCreateFont("fonts/medium.ttf", size(10))
		or "default"
end

function Theme.rebuild()
	Theme.screenW, Theme.screenH = guiGetScreenSize()
	local dw = CONFIG.designW or 820
	local dh = CONFIG.designH or 500
	local margin = CONFIG.screenMargin or 20
	local maxW = math.max(320, Theme.screenW - margin * 2)
	local maxH = math.max(280, Theme.screenH - margin * 2)
	local scale = math.min(maxW / dw, maxH / dh)
	Theme.scale = math.max(0.55, math.min(scale, 1.1))
	-- Buckets de fuente para no recrear cada frame y mantener enteros
	local bucket = math.floor(Theme.scale * 20 + 0.5) / 20
	if bucket ~= Theme.fontScale then
		Theme.fontScale = bucket
		if Theme.loaded then
			loadFonts()
		end
	end
	Theme.w = math.floor(dw * Theme.scale + 0.5)
	Theme.h = math.floor(dh * Theme.scale + 0.5)
	Theme.x = math.floor((Theme.screenW - Theme.w) / 2)
	Theme.y = math.floor((Theme.screenH - Theme.h) / 2)
end

function Theme.px(n)
	return math.floor(n * Theme.scale + 0.5)
end

function Theme.abs(x, y)
	return Theme.x + Theme.px(x), Theme.y + Theme.px(y)
end

function Theme.load()
	Theme.unload()
	for _, name in ipairs(GFX_NAMES) do
		local path = "gfx/" .. name .. ".png"
		if fileExists(path) then
			-- clamp + argb: mejor nitidez al reescalar iconos
			Theme.gfx[name] = dxCreateTexture(path, "argb", true, "clamp")
		end
	end
	Theme.rebuild()
	loadFonts()
	Theme.loaded = true
end

function Theme.unload()
	for k, tex in pairs(Theme.gfx) do
		if isElement(tex) then destroyElement(tex) end
		Theme.gfx[k] = nil
	end
	destroyFonts()
	Theme.loaded = false
end

function Theme.image(name, x, y, w, h, color)
	local tex = Theme.gfx[name]
	if not tex then return end
	local ax, ay = Theme.abs(x, y)
	local aw, ah = Theme.px(w), Theme.px(h)
	dxDrawImage(ax, ay, aw, ah, tex, 0, 0, 0, color or tocolor(255, 255, 255, 255), true)
end

function Theme.icon(name, cx, cy, size, color)
	local tex = Theme.gfx[name]
	if not tex then return end
	local s = Theme.px(size)
	-- posiciones enteras → evita blur por subpíxel
	local ax = math.floor(Theme.x + Theme.px(cx) - s / 2 + 0.5)
	local ay = math.floor(Theme.y + Theme.px(cy) - s / 2 + 0.5)
	dxDrawImage(ax, ay, s, s, tex, 0, 0, 0, color or tocolor(255, 255, 255, 255), true)
end

function Theme.text(text, x, y, w, h, color, fontKey, alignX, alignY, _scaleMul, clip)
	local ax, ay = Theme.abs(x, y)
	local aw, ah = Theme.px(w), Theme.px(h)
	local font = Theme.fonts[fontKey or "body"] or Theme.fonts.body or "default-bold"
	-- Escala fija 1: el tamaño real está en la fuente. Evita texto borroso.
	dxDrawText(
		tostring(text),
		ax, ay,
		ax + aw, ay + ah,
		color or Theme.color("text"),
		1,
		font,
		alignX or "left",
		alignY or "center",
		clip == true,
		false,
		true
	)
end

function Theme.hover(x, y, w, h)
	if not isCursorShowing() then return false end
	local cx, cy = getCursorPosition()
	if not cx then return false end
	cx, cy = cx * Theme.screenW, cy * Theme.screenH
	local ax, ay = Theme.abs(x, y)
	local aw, ah = Theme.px(w), Theme.px(h)
	return cx >= ax and cx <= ax + aw and cy >= ay and cy <= ay + ah
end

function Theme.cursor()
	if not isCursorShowing() then return nil end
	local cx, cy = getCursorPosition()
	if not cx then return nil end
	return cx * Theme.screenW, cy * Theme.screenH
end

function Theme.screenRect(x, y, w, h)
	local ax, ay = Theme.abs(x, y)
	return ax, ay, Theme.px(w), Theme.px(h)
end

addEventHandler("onClientRestore", root, function(cleared)
	if cleared and Theme.loaded then
		Theme.load()
	end
end)

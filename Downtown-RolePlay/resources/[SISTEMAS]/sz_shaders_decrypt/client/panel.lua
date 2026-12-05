--[[
	Panel SZ Shaders — compacto, responsive y con scroll de contenido.
]]

GfxPanel = {
	visible = false,
	tab = 1,
	prefs = nil,
	shadersOk = true,
	renderAttached = false,
	pendingClick = nil,
	hits = {},
	anim = 0,
	scroll = 0,
	contentHeight = 0,
}

-- Layout (coords de diseño). Theme escala para que quepa en pantalla.
local L = {
	sideW = 176,
	pad = 14,
	headerH = 62,
	footerH = 56,
	rowH = 48,
	rowGap = 6,
	navH = 40,
	navGap = 6,
}

local function contentX()
	return L.sideW + L.pad
end

local function contentW()
	return (CONFIG.designW or 820) - L.sideW - L.pad * 2
end

local function contentTop()
	return L.headerH
end

local function contentBottom()
	return (CONFIG.designH or 500) - L.footerH
end

local function contentViewH()
	return contentBottom() - contentTop()
end

local NAV = {
	{ id = 1, label = "Shaders", desc = "Calidad", icon = "ic_sliders" },
	{ id = 2, label = "Rendimiento", desc = "FPS", icon = "ic_gauge" },
	{ id = 3, label = "Distancias", desc = "Visión", icon = "ic_eye" },
	{ id = 4, label = "Mundo", desc = "Entorno", icon = "ic_globe" },
}

local SECTION = {
	[1] = { title = "Efectos de imagen", hint = "Activa solo lo que tu PC aguante." },
	[2] = { title = "Rendimiento", hint = "Boost y tope de FPS." },
	[3] = { title = "Distancias", hint = "Clic en el valor para ciclar." },
	[4] = { title = "Mundo", hint = "Recortes del entorno." },
}

local SHADER_ROWS = {
	{ key = "fxaa", label = "FXAA", sub = "Suaviza bordes", icon = "ic_spark" },
	{ key = "shadows", label = "Contraste de sombras", sub = "Profundiza oscuros", icon = "ic_shadow" },
	{ key = "ssao", label = "SSAO", sub = "Esquinas y relieves", icon = "ic_layers" },
	{ key = "pedShadows", label = "Sombras de personaje", sub = "Proyección en suelo", icon = "ic_user", needsPedApi = true },
	{ key = "reflections", label = "Reflejos de vehículos", sub = "Pintura y cristales", icon = "ic_car" },
}

local PERF_ROWS = {
	{ key = "boost", label = "Modo rendimiento", sub = "/fpsboost — menos carga", icon = "ic_zap" },
}

local WORLD_ROWS = {
	{ key = "optSun", label = "Optimizar sol", sub = "Color y tamaño", icon = "ic_sun" },
	{ key = "optMoon", label = "Optimizar luna", sub = "Tamaño reducido", icon = "ic_moon" },
	{ key = "optSky", label = "Optimizar cielo", sub = "Gradiente plano", icon = "ic_eye" },
	{ key = "noClouds", label = "Sin nubes", sub = "Sin pájaros", icon = "ic_cloud" },
	{ key = "noOccl", label = "Sin oclusiones", sub = "Menos culling", icon = "ic_box" },
	{ key = "noTrees", label = "Sin árboles", sub = "Modelos 615–904", icon = "ic_tree" },
}

local WORLD_PREF_KEYS = {
	optSun = false, optMoon = false, optSky = false,
	noClouds = true, noOccl = true, noTrees = true,
}

local function prefsSafe()
	if not GfxPanel.prefs then
		GfxPanel.prefs = type(getDefaultGraphicsPrefs) == "function" and getDefaultGraphicsPrefs() or {}
	end
	return GfxPanel.prefs
end

local function maxScroll()
	return math.max(0, GfxPanel.contentHeight - contentViewH())
end

local function clampScroll()
	GfxPanel.scroll = math.max(0, math.min(GfxPanel.scroll, maxScroll()))
end

local function hit(id, x, y, w, h, meta, clipped)
	if clipped then
		local top, bot = contentTop(), contentBottom()
		if y + h < top or y > bot then
			return
		end
	end
	GfxPanel.hits[id] = { x = x, y = y, w = w, h = h, meta = meta, clipped = clipped == true }
end

local function inContentView(y, h)
	local top, bot = contentTop(), contentBottom()
	return y + h > top and y < bot
end

local function applyToggle(key, value)
	local p = prefsSafe()
	value = value == true
	p[key] = value
	if key == "fxaa" then switchFxaa(value)
	elseif key == "shadows" then switchShadows(value)
	elseif key == "ssao" then switchSSAO(value)
	elseif key == "pedShadows" then switchPedShadows(value)
	elseif key == "reflections" then switchReflections(value)
	elseif key == "boost" and type(optimizeFPS) == "function" then optimizeFPS(value)
	elseif WORLD_PREF_KEYS[key] and type(applyWorldFromPrefs) == "function" then
		applyWorldFromPrefs(p)
	end
	if type(persistCurrentGraphicsPrefs) == "function" then persistCurrentGraphicsPrefs() end
end

local function cycleSelect(key, list)
	local p = prefsSafe()
	if not list then return end
	local idx = (p[key] or 0) + 1
	if idx >= #list then idx = 0 end
	p[key] = idx
	if type(applyDistancesFromPrefs) == "function" then applyDistancesFromPrefs(p) end
	if type(persistCurrentGraphicsPrefs) == "function" then persistCurrentGraphicsPrefs() end
end

local function countEnabledShaders(p)
	local n = 0
	for _, row in ipairs(SHADER_ROWS) do
		if p[row.key] then n = n + 1 end
	end
	return n
end

local function drawShell()
	local dw = CONFIG.designW
	local dh = CONFIG.designH
	Theme.image("panel_shadow", -8, 6, dw + 16, dh, Theme.color("shadow"))
	Theme.image("panel_bg", 0, 0, dw, dh, Theme.color("panel"))
	Theme.image("sidebar_bg", 0, 0, L.sideW, dh, Theme.color("sidebar"))
end

local function drawSidebar()
	local dh = CONFIG.designH
	Theme.image("brand_mark", 14, 14, 36, 36, Theme.color("accent"))
	Theme.icon("ic_sliders", 32, 32, 18, Theme.color("accentOn"))
	Theme.text("SZ Shaders", 58, 14, L.sideW - 70, 20, Theme.color("text"), "title", "left", "center", 0.95, true)
	Theme.text("Cliente", 58, 34, L.sideW - 70, 16, Theme.color("textMute"), "small", "left", "center", 0.9, true)

	local y = 66
	for _, nav in ipairs(NAV) do
		local active = GfxPanel.tab == nav.id
		local hover = Theme.hover(10, y, L.sideW - 20, L.navH)
		Theme.image(active and "nav_active" or "nav_idle", 10, y, L.sideW - 20, L.navH,
			active and Theme.color("navActive") or (hover and Theme.color("rowHover") or Theme.color("navIdle")))
		if active then
			Theme.image("nav_accent", 10, y + 8, 3, L.navH - 16, Theme.color("accent"))
		end
		Theme.icon(nav.icon, 32, y + L.navH / 2, 14, active and Theme.color("accent") or Theme.color("textDim"))
		Theme.text(nav.label, 46, y + 2, L.sideW - 64, 20, active and Theme.color("text") or Theme.color("textDim"), "semibold", "left", "center", 0.95, true)
		Theme.text(nav.desc, 46, y + 20, L.sideW - 64, 16, Theme.color("textMute"), "small", "left", "center", 0.85, true)
		hit("tab_" .. nav.id, 10, y, L.sideW - 20, L.navH, { type = "tab", index = nav.id })
		y = y + L.navH + L.navGap
	end

	local p = prefsSafe()
	Theme.text(countEnabledShaders(p) .. " activos", 12, dh - 44, L.sideW - 24, 16, Theme.color("textMute"), "small", "left", "center", 0.85, true)
	Theme.text(GfxPanel.shadersOk and "SM3 listo" or "SM3 no disponible", 12, dh - 28, L.sideW - 24, 16,
		GfxPanel.shadersOk and Theme.color("ok") or Theme.color("bad"), "small", "left", "center", 0.85, true)
end

local function drawHeader()
	local sec = SECTION[GfxPanel.tab] or SECTION[1]
	local cx = contentX()
	local cw = contentW()
	Theme.text(sec.title, cx, 12, cw - 48, 24, Theme.color("text"), "title", "left", "center", 1.0, true)
	Theme.text(sec.hint, cx, 36, cw - 48, 18, Theme.color("textDim"), "small", "left", "center", 0.9, true)

	local closeHover = Theme.hover(CONFIG.designW - 44, 14, 30, 30)
	Theme.image("btn_close", CONFIG.designW - 44, 14, 30, 30, closeHover and Theme.color("btnDanger") or Theme.color("btnGhost"))
	Theme.icon("ic_close", CONFIG.designW - 29, 29, 14, Theme.color("text"))
	hit("close", CONFIG.designW - 44, 14, 30, 30, { type = "close" })
end

local function drawToggleRow(id, x, y, w, row, on, enabled)
	if not inContentView(y, L.rowH) then
		hit(id, x, y, w, L.rowH, { type = "toggle", key = row.key, enabled = enabled ~= false }, true)
		return
	end
	enabled = enabled ~= false
	local hover = enabled and Theme.hover(x, y, w, L.rowH)
	Theme.image(hover and "row_hover" or "row", x, y, w, L.rowH, hover and Theme.color("rowHover") or (on and Theme.color("rowActive") or Theme.color("row")))

	Theme.image("icon_plate", x + 8, y + 8, 32, 32, on and Theme.color("accentSoft") or Theme.color("btnGhost"))
	Theme.icon(row.icon or "ic_sliders", x + 24, y + 24, 15, on and Theme.color("accent") or Theme.color("textDim"))

	local textW = w - 100
	Theme.text(row.label, x + 50, y + 5, textW, 20, enabled and Theme.color("text") or Theme.color("textMute"), "semibold", "left", "center", 0.95, true)
	Theme.text(row.sub or "", x + 50, y + 25, textW, 16, Theme.color("textMute"), "small", "left", "center", 0.88, true)

	local tw, th = 46, 24
	local tx = x + w - tw - 10
	local ty = y + (L.rowH - th) / 2
	Theme.image(on and "toggle_on" or "toggle_off", tx, ty, tw, th,
		enabled and (on and Theme.color("toggleOn") or Theme.color("toggleOff")) or Theme.color("toggleOff", 120))
	local knobX = on and (tx + tw - 22) or (tx + 2)
	Theme.image("toggle_knob", knobX, ty + 2, 20, 20, Theme.color("text", enabled and 255 or 130))

	hit(id, x, y, w, L.rowH, { type = "toggle", key = row.key, enabled = enabled }, true)
end

local function drawSelectRow(id, x, y, w, label, sub, options, idx, icon)
	idx = tonumber(idx) or 0
	if idx < 0 then idx = 0 end
	if idx > #options - 1 then idx = #options - 1 end
	if not inContentView(y, L.rowH) then
		hit(id, x, y, w, L.rowH, { type = "select", key = id }, true)
		return
	end
	local hover = Theme.hover(x, y, w, L.rowH)
	Theme.image(hover and "row_hover" or "row", x, y, w, L.rowH, hover and Theme.color("rowHover") or Theme.color("row"))
	Theme.image("icon_plate", x + 8, y + 8, 32, 32, Theme.color("btnGhost"))
	Theme.icon(icon or "ic_eye", x + 24, y + 24, 15, Theme.color("accent"))
	Theme.text(label, x + 50, y + 5, w - 210, 20, Theme.color("text"), "semibold", "left", "center", 0.95, true)
	Theme.text(sub or "Clic para cambiar", x + 50, y + 25, w - 210, 16, Theme.color("textMute"), "small", "left", "center", 0.88, true)

	local bw, bh = 140, 28
	local bx = x + w - bw - 10
	local by = y + (L.rowH - bh) / 2
	Theme.image("select_bg", bx, by, bw, bh, Theme.color("rowHover"))
	Theme.text(options[idx + 1][1], bx + 8, by, bw - 26, bh, Theme.color("text"), "semibold", "left", "center", 0.9, true)
	Theme.icon("ic_chevron", bx + bw - 12, by + bh / 2, 12, Theme.color("textDim"))
	hit(id, x, y, w, L.rowH, { type = "select", key = id }, true)
end

local function drawScrollBar()
	local ms = maxScroll()
	if ms <= 0 then return end
	local trackX = CONFIG.designW - 10
	local trackY = contentTop()
	local trackH = contentViewH()
	local thumbH = math.max(28, trackH * (contentViewH() / GfxPanel.contentHeight))
	local thumbY = trackY + (trackH - thumbH) * (GfxPanel.scroll / ms)
	Theme.image("nav_accent", trackX, trackY, 3, trackH, Theme.color("btnGhost"))
	Theme.image("nav_accent", trackX, thumbY, 3, thumbH, Theme.color("accent"))
end

local function buildTabShaders()
	local p = prefsSafe()
	local x, y = contentX(), contentTop() - GfxPanel.scroll
	local w = contentW()
	local startY = y
	for _, row in ipairs(SHADER_ROWS) do
		local enabled = GfxPanel.shadersOk
		if row.needsPedApi and type(isPedShadowsApiAvailable) == "function" and not isPedShadowsApiAvailable() then
			enabled = false
		end
		drawToggleRow("s_" .. row.key, x, y, w, row, p[row.key] == true, enabled)
		y = y + L.rowH + L.rowGap
	end
	GfxPanel.contentHeight = (y + GfxPanel.scroll) - contentTop()
end

local function buildTabPerf()
	local p = prefsSafe()
	local x, y = contentX(), contentTop() - GfxPanel.scroll
	local w = contentW()
	for _, row in ipairs(PERF_ROWS) do
		drawToggleRow("p_" .. row.key, x, y, w, row, p[row.key] == true, true)
		y = y + L.rowH + L.rowGap + 4
	end

	if inContentView(y, 40) then
		Theme.text("Tope de FPS", x, y, 220, 18, Theme.color("text"), "semibold", "left", "center", 0.95, true)
		Theme.text("El servidor puede limitar menos", x, y + 18, 360, 16, Theme.color("textMute"), "small", "left", "center", 0.85, true)
	end
	y = y + 40
	if FPS_LIMIT_OPTIONS then
		local pillW, pillH, gap = 78, 30, 8
		local total = #FPS_LIMIT_OPTIONS * pillW + (#FPS_LIMIT_OPTIONS - 1) * gap
		local startX = x + math.max(0, (w - total) / 2)
		for i, opt in ipairs(FPS_LIMIT_OPTIONS) do
			local px = startX + (i - 1) * (pillW + gap)
			if inContentView(y, pillH) then
				local active = type(getFpsLimitOptionIndex) == "function" and getFpsLimitOptionIndex(p.fpsLimit) == i
				local hover = Theme.hover(px, y, pillW, pillH)
				Theme.image(active and "pill_active" or "pill_idle", px, y, pillW, pillH,
					active and Theme.color("accent") or (hover and Theme.color("rowHover") or Theme.color("row")))
				Theme.text(tostring(opt.value), px, y, pillW, pillH, active and Theme.color("accentOn") or Theme.color("text"), "semibold", "center", "center", 0.9)
			end
			hit("fps_" .. i, px, y, pillW, pillH, { type = "fps", value = opt.value }, true)
		end
		y = y + pillH + 4
	end
	GfxPanel.contentHeight = (y + GfxPanel.scroll) - contentTop()
end

local function buildTabDistances()
	local p = prefsSafe()
	local rows = {
		{ id = "vision", label = "Distancia de visión", sub = "Far clip", list = vDistance, key = "visionIdx", icon = "ic_eye" },
		{ id = "fog", label = "Neblina", sub = "Inicio de niebla", list = fDistance, key = "fogIdx", icon = "ic_cloud" },
		{ id = "pedLod", label = "LOD personajes", sub = "Peds lejanos", list = rpDistance, key = "pedLodIdx", icon = "ic_user" },
		{ id = "vehLod", label = "LOD vehículos", sub = "Autos lejanos", list = rvDistance, key = "vehLodIdx", icon = "ic_car" },
	}
	local x, y = contentX(), contentTop() - GfxPanel.scroll
	local w = contentW()
	for _, row in ipairs(rows) do
		if row.list then
			drawSelectRow("d_" .. row.id, x, y, w, row.label, row.sub, row.list, p[row.key] or 0, row.icon)
			y = y + L.rowH + L.rowGap
		end
	end
	GfxPanel.contentHeight = (y + GfxPanel.scroll) - contentTop()
end

local function buildTabWorld()
	local p = prefsSafe()
	local w = contentW()
	local colW = (w - 8) / 2
	local yLeft = contentTop() - GfxPanel.scroll
	local yRight = yLeft
	local x0 = contentX()
	for i, row in ipairs(WORLD_ROWS) do
		local col = (i - 1) % 2
		local x = x0 + col * (colW + 8)
		local y = col == 0 and yLeft or yRight
		drawToggleRow("w_" .. row.key, x, y, colW, row, p[row.key] == true, true)
		if col == 0 then yLeft = y + L.rowH + L.rowGap else yRight = y + L.rowH + L.rowGap end
	end
	GfxPanel.contentHeight = (math.max(yLeft, yRight) + GfxPanel.scroll) - contentTop()
end

local function drawContent()
	clampScroll()
	if GfxPanel.tab == 1 then buildTabShaders()
	elseif GfxPanel.tab == 2 then buildTabPerf()
	elseif GfxPanel.tab == 3 then buildTabDistances()
	else buildTabWorld() end
	clampScroll()
	drawScrollBar()
end

local function drawFooter()
	local y = CONFIG.designH - L.footerH
	local cx = contentX()
	local cw = contentW()
	Theme.image("footer_bar", cx, y + 6, cw, L.footerH - 10, Theme.color("sidebar"))

	local btnW, btnH = 132, 36
	local items = {
		{ id = "btn_apply", label = "Guardar", icon = "ic_check", tex = "btn_primary", col = "btnPrimary" },
		{ id = "btn_reset", label = "Restaurar", icon = "ic_refresh", tex = "btn_ghost", col = "btnGhost" },
		{ id = "btn_close", label = "Cerrar", icon = "ic_close", tex = "btn_danger", col = "btnDanger" },
	}
	local gap = 10
	local total = #items * btnW + (#items - 1) * gap
	local startX = cx + math.max(0, (cw - total) / 2)
	for i, item in ipairs(items) do
		local x = startX + (i - 1) * (btnW + gap)
		local by = y + (L.footerH - btnH) / 2
		local hover = Theme.hover(x, by, btnW, btnH)
		Theme.image(item.tex, x, by, btnW, btnH, Theme.color(item.col, hover and 255 or 240))
		-- Bloque icono+texto centrado en el botón
		local labelW = 70
		local blockW = 16 + 6 + labelW
		local blockX = x + (btnW - blockW) / 2
		Theme.icon(item.icon, blockX + 8, by + btnH / 2, 14, Theme.color("text"))
		Theme.text(item.label, blockX + 20, by, labelW, btnH, Theme.color("text"), "semibold", "left", "center", 1, true)
		hit(item.id, x, by, btnW, btnH, { type = "button", id = item.id })
	end
end

local function pointInBox(cx, cy, box)
	local ax, ay = Theme.abs(box.x, box.y)
	local aw, ah = Theme.px(box.w), Theme.px(box.h)
	if cx < ax or cx > ax + aw or cy < ay or cy > ay + ah then
		return false
	end
	if box.clipped then
		local top = Theme.y + Theme.px(contentTop())
		local bot = Theme.y + Theme.px(contentBottom())
		local midY = ay + ah / 2
		if midY < top or midY > bot then
			return false
		end
	end
	return true
end

local function handleClick(cx, cy)
	for _, box in pairs(GfxPanel.hits) do
		if pointInBox(cx, cy, box) then
			local m = box.meta or {}
			if m.type == "close" or m.id == "btn_close" then
				GfxPanel.setVisible(false)
			elseif m.type == "tab" then
				GfxPanel.tab = m.index
				GfxPanel.scroll = 0
			elseif m.type == "toggle" and m.enabled ~= false and m.key then
				local p = prefsSafe()
				applyToggle(m.key, not (p[m.key] == true))
			elseif m.type == "select" then
				local map = {
					d_vision = { "visionIdx", vDistance },
					d_fog = { "fogIdx", fDistance },
					d_pedLod = { "pedLodIdx", rpDistance },
					d_vehLod = { "vehLodIdx", rvDistance },
				}
				local entry = map[m.key]
				if entry then cycleSelect(entry[1], entry[2]) end
			elseif m.type == "fps" and type(applyClientFpsLimit) == "function" then
				applyClientFpsLimit(m.value, false)
				prefsSafe().fpsLimit = m.value
				if type(persistCurrentGraphicsPrefs) == "function" then persistCurrentGraphicsPrefs() end
			elseif m.type == "button" then
				if m.id == "btn_apply" and type(applyAdvancedSettings) == "function" then
					applyAdvancedSettings()
				elseif m.id == "btn_reset" and type(onGfxPanelReset) == "function" then
					onGfxPanelReset()
				end
			end
			return
		end
	end
end

local function renderPanel()
	if not GfxPanel.visible then
		GfxPanel.anim = math.max(0, GfxPanel.anim - 0.14)
		if GfxPanel.anim <= 0 then
			if GfxPanel.renderAttached then
				removeEventHandler("onClientRender", root, renderPanel)
				GfxPanel.renderAttached = false
			end
			return
		end
	else
		GfxPanel.anim = math.min(1, GfxPanel.anim + 0.12)
	end

	Theme.rebuild()
	GfxPanel.hits = {}
	GfxPanel.contentHeight = 0

	local overlay = CONFIG.colors.overlay
	local a = math.floor((overlay[4] or 170) * GfxPanel.anim)
	dxDrawRectangle(0, 0, Theme.screenW, Theme.screenH, tocolor(overlay[1], overlay[2], overlay[3], a), true)

	drawShell()
	drawSidebar()
	drawHeader()
	drawContent()
	drawFooter()

	if GfxPanel.pendingClick then
		handleClick(GfxPanel.pendingClick.x, GfxPanel.pendingClick.y)
		GfxPanel.pendingClick = nil
	end
end

function GfxPanel.syncFromPrefs(prefs)
	GfxPanel.prefs = prefs or (type(getDefaultGraphicsPrefs) == "function" and getDefaultGraphicsPrefs()) or {}
end

function GfxPanel.syncField(key, value)
	if GfxPanel.prefs then GfxPanel.prefs[key] = value end
end

function GfxPanel.getPrefs()
	return GfxPanel.prefs
end

function GfxPanel.setShadersOk(ok)
	GfxPanel.shadersOk = ok ~= false
end

function GfxPanel.isVisible()
	return GfxPanel.visible
end

function GfxPanel.forceClose()
	GfxPanel.visible = false
	GfxPanel.anim = 0
	GfxPanel.pendingClick = nil
	showCursor(false)
	if GfxPanel.renderAttached then
		removeEventHandler("onClientRender", root, renderPanel)
		GfxPanel.renderAttached = false
	end
end

function GfxPanel.setVisible(state)
	state = state == true
	if GfxPanel.visible == state and (state or GfxPanel.anim <= 0) then return end
	GfxPanel.visible = state
	if state then
		if not Theme.loaded then Theme.load() else Theme.rebuild() end
		GfxPanel.scroll = 0
		GfxPanel.syncFromPrefs(
			type(collectGraphicsPrefsFromState) == "function" and collectGraphicsPrefsFromState()
				or (type(getDefaultGraphicsPrefs) == "function" and getDefaultGraphicsPrefs())
				or {}
		)
		GfxPanel.anim = 0.05
		showCursor(true)
		if not GfxPanel.renderAttached then
			addEventHandler("onClientRender", root, renderPanel)
			GfxPanel.renderAttached = true
		end
	else
		showCursor(false)
	end
end

function GfxPanel.toggle()
	GfxPanel.setVisible(not GfxPanel.visible)
end

addEventHandler("onClientClick", root, function(button, state)
	if not GfxPanel.visible or button ~= "left" or state ~= "down" then return end
	local cx, cy = Theme.cursor()
	if not cx then return end
	GfxPanel.pendingClick = { x = cx, y = cy }
end)

addEventHandler("onClientKey", root, function(key, down)
	if not GfxPanel.visible or not down then return end
	if key == "escape" or key == "backspace" then
		GfxPanel.setVisible(false)
		cancelEvent()
		return
	end
	if key == "mouse_wheel_up" then
		GfxPanel.scroll = math.max(0, GfxPanel.scroll - 36)
		cancelEvent()
	elseif key == "mouse_wheel_down" then
		GfxPanel.scroll = GfxPanel.scroll + 36
		clampScroll()
		cancelEvent()
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	GfxPanel.forceClose()
	Theme.unload()
end)

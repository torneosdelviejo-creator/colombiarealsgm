--[[ Sección Gráficos en PanelAyuda — UI embebida vía exports de sz_shaders (fallback shaders-intensive) ]]

AntilagSection = {
	res = "sz_shaders",
	fallbackRes = "shaders-intensive",
	tab = 1,
	tabs = { "Shaders", "Rendimiento", "Distancias", "Mundo" },
	prefs = nil,
	labels = nil,
	fpsOptions = nil,
	zones = {},
	scroll = 0,
	shadersOk = true,
	skyOn = true,
	skyAvailable = false,
	ui = {
		titleX = 522,
		titleY = 154,
		tabY = 210,
		contentTop = 262,
		contentX = 522,
		contentW = 800,
		contentBottom = 1000,
		tabH = 34,
		rowGap = 10,
		toggleH = 52,
		segH = 40,
		pillH = 30,
		pillGap = 8,
	},
}

local H = {}

function AntilagSection.init(helpers)
	H = helpers or {}
end

local function resolveGraphicsResource()
	for _, name in ipairs({ AntilagSection.res, AntilagSection.fallbackRes }) do
		local res = getResourceFromName(name)
		if res and getResourceState(res) == "running" then
			return name
		end
	end
	return nil
end

function AntilagSection.running()
	return resolveGraphicsResource() ~= nil
end

local function resourceRunning(name)
	local res = getResourceFromName(name)
	return res and getResourceState(res) == "running"
end

local function refreshSkyState()
	if resourceRunning("sz_sky") then
		AntilagSection.skyAvailable = true
		local ok, st = pcall(function()
			return exports.sz_sky:SzSky_GetState()
		end)
		AntilagSection.skyOn = ok and st and st.enabled == true
		return
	end
	AntilagSection.skyAvailable = resourceRunning("cieloreal")
	if not AntilagSection.skyAvailable then
		AntilagSection.skyOn = false
		return
	end
	local ok, on = pcall(function()
		return exports.cieloreal:isSkyboxEnabled()
	end)
	AntilagSection.skyOn = ok and on == true
end

local function applySkyToggle(on)
	on = on and true or false
	if resourceRunning("sz_sky") then
		pcall(function()
			exports.sz_sky:SzSky_SetEnabled(on)
		end)
	elseif resourceRunning("cieloreal") then
		pcall(function()
			exports.cieloreal:setSkyboxEnabled(on)
		end)
	end
	AntilagSection.skyOn = on
end

local function callExport(fn, ...)
	local resName = resolveGraphicsResource()
	if not resName then
		return nil
	end
	local ok, result = pcall(exports[resName][fn], exports[resName], ...)
	if ok then
		return result
	end
	return nil
end

function AntilagSection.refresh()
	AntilagSection.prefs = callExport("getGraphicsPrefsForPanel")
	AntilagSection.labels = callExport("getGraphicsDistanceOptionLabels")
	AntilagSection.fpsOptions = callExport("getGraphicsFpsOptions")
	AntilagSection.shadersOk = callExport("areGraphicsShadersAvailable") ~= false
	AntilagSection.scroll = 0
	refreshSkyState()
end

local function offsetY()
	return H.getOffsetAnimY and H.getOffsetAnimY() or 0
end

local function animOpened()
	return H.getAnimState and H.getAnimState() == "opened"
end

local function inZone(x, y, w, h)
	if H.cursorInZone then
		return H.cursorInZone(x, y + offsetY(), w, h)
	end
	return false
end

local function drawText(text, x, y, w, h, color, font, ax, ay)
	if H.drawText then
		H.drawText(text, x, y + offsetY(), w, h, color, font, ax, ay)
	end
end

local function drawRounded(x, y, w, h, r, color)
	if H.drawPanelRounded then
		H.drawPanelRounded(x, y + offsetY(), w, h, r, color)
	end
end

local function colRed()
	return H.COL_REALS_RED or tocolor(220, 20, 20, 255)
end

local function colRedHover()
	return H.COL_REALS_RED_HOVER or tocolor(235, 32, 28, 255)
end

local function colRedDim()
	return H.COL_REALS_RED_DIM or tocolor(220, 20, 20, 220)
end

local function fontValues()
	if H.getFuenteValores then return H.getFuenteValores() end
	return H.fuenteValores or "default-bold"
end

local function fontNormal()
	if H.getFuente1 then return H.getFuente1() end
	return H.fuente1 or "default"
end

local function fontTitle()
	if H.getFuente3 then return H.getFuente3() end
	return H.fuente3 or "default-bold"
end

local function tabWidth()
	local ui = AntilagSection.ui
	return (ui.contentW - (#AntilagSection.tabs - 1) * 8) / #AntilagSection.tabs
end

function AntilagSection.drawTabs()
	local ui = AntilagSection.ui
	local tw = tabWidth()
	AntilagSection.zones = AntilagSection.zones or {}
	for i, name in ipairs(AntilagSection.tabs) do
		local tx = ui.contentX + (i - 1) * (tw + 8)
		local active = AntilagSection.tab == i
		local hover = animOpened() and inZone(tx, ui.tabY, tw, ui.tabH)
		local bg = active and colRed() or (hover and tocolor(44, 44, 50, 235) or tocolor(22, 22, 26, 205))
		drawRounded(tx, ui.tabY, tw, ui.tabH, 8, bg)
		drawText(name, tx, ui.tabY, tw, ui.tabH, tocolor(255, 255, 255, active and 255 or 205), fontValues(), "center", "center")
		AntilagSection.zones[#AntilagSection.zones + 1] = { k = "tab", index = i, x = tx, y = ui.tabY, w = tw, h = ui.tabH }
	end
end

function AntilagSection.toggleRow(id, x, y, w, title, desc, value, enabled, field)
	enabled = enabled ~= false
	local ui = AntilagSection.ui
	local h = ui.toggleH
	local hover = enabled and animOpened() and inZone(x, y, w, h)
	drawRounded(x, y, w, h, 10, hover and tocolor(30, 30, 35, 230) or tocolor(20, 20, 24, 205))
	drawText(title, x + 14, y + 8, w - 90, 20, enabled and tocolor(255, 255, 255, 255) or tocolor(180, 180, 185, 200), fontValues(), "left", "top")
	drawText(desc or "", x + 14, y + 28, w - 90, 18, tocolor(160, 160, 168, 255), fontNormal(), "left", "top")

	local swW, swH = 46, 24
	local swX = x + w - swW - 14
	local swY = y + (h - swH) / 2
	drawRounded(swX, swY, swW, swH, swH / 2, value and colRed() or tocolor(70, 70, 78, 255))
	local knob = swH - 6
	local knobX = value and (swX + swW - knob - 3) or (swX + 3)
	drawRounded(knobX, swY + 3, knob, knob, knob / 2, tocolor(255, 255, 255, enabled and 255 or 120))

	AntilagSection.zones[#AntilagSection.zones + 1] = {
		k = "toggle", field = field, x = x, y = y, w = w, h = h, enabled = enabled,
	}
	return y + h + ui.rowGap
end

function AntilagSection.segmentRow(x, y, w, label, options, idx, field)
	local ui = AntilagSection.ui
	drawText(label, x, y, w, 20, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
	local sy = y + 22
	local n = #options
	local segW = (w - (n - 1) * 6) / n
	idx = math.max(0, math.min(n - 1, tonumber(idx) or 0))
	for i = 1, n do
		local sx0 = x + (i - 1) * (segW + 6)
		local selected = (i - 1) == idx
		local hover = animOpened() and inZone(sx0, sy, segW, ui.segH)
		local bg = selected and colRed() or (hover and tocolor(44, 44, 50, 235) or tocolor(22, 22, 26, 205))
		drawRounded(sx0, sy, segW, ui.segH, 8, bg)
		local optLabel = options[i] or ("Opción " .. i)
		if #optLabel > 10 then
			optLabel = optLabel:sub(1, 9) .. "…"
		end
		drawText(optLabel, sx0, sy, segW, ui.segH, tocolor(255, 255, 255, selected and 255 or 205), fontValues(), "center", "center")
		AntilagSection.zones[#AntilagSection.zones + 1] = {
			k = "segment", field = field, value = i - 1, x = sx0, y = sy, w = segW, h = ui.segH,
		}
	end
	return sy + ui.segH + ui.rowGap
end

function AntilagSection.drawTabShaders(x, y, w, scroll)
	local prefs = AntilagSection.prefs or {}
	local cy = y - scroll
	local rh = AntilagSection.ui.toggleH + AntilagSection.ui.rowGap
	local skyAvail = AntilagSection.skyAvailable == true
	local skyDesc = skyAvail and "Skydome HD / estrellas — apágalo para más FPS" or "Resource sz_sky no está started"
	if cy + rh > AntilagSection.ui.contentTop and cy < AntilagSection.ui.contentBottom then
		AntilagSection.toggleRow("s_cieloreal", x, cy, w, "Cielo 3D", skyDesc, AntilagSection.skyOn == true, skyAvail, "cieloreal")
	end
	cy = cy + rh

	local rows = {
		{ field = "fxaa", title = "FXAA", desc = "Suavizar bordes", enabled = AntilagSection.shadersOk },
		{ field = "shadows", title = "Sombras", desc = "Contraste de sombras", enabled = AntilagSection.shadersOk },
		{ field = "ssao", title = "SSAO", desc = "Esquinas y paredes", enabled = AntilagSection.shadersOk },
		{ field = "pedShadows", title = "Sombras de personaje", desc = "Sombra en el suelo", enabled = AntilagSection.shadersOk },
		{ field = "reflections", title = "Reflejos de vehículos", desc = "Pintura y cristales", enabled = AntilagSection.shadersOk },
	}
	for _, row in ipairs(rows) do
		if cy + rh > AntilagSection.ui.contentTop and cy < AntilagSection.ui.contentBottom then
			AntilagSection.toggleRow("s_" .. row.field, x, cy, w, row.title, row.desc, prefs[row.field] == true, row.enabled, row.field)
		end
		cy = cy + rh
	end
	if not AntilagSection.shadersOk then
		drawText("Shader Model 3 no disponible — solo optimización activa.", x, cy - scroll, w, 24, tocolor(220, 130, 130, 255), fontNormal(), "left", "top")
	end
	return cy - y + scroll
end

function AntilagSection.drawTabPerf(x, y, w, scroll)
	local prefs = AntilagSection.prefs or {}
	local cy = y - scroll
	local rh = AntilagSection.ui.toggleH + AntilagSection.ui.rowGap
	if cy + rh > AntilagSection.ui.contentTop and cy < AntilagSection.ui.contentBottom then
		AntilagSection.toggleRow("p_boost", x, cy, w, "Modo rendimiento", "Equivalente a /fpsboost", prefs.boost == true, true, "boost")
	end
	cy = cy + rh

	drawText("Límite FPS", x, cy - scroll, 200, 20, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
	cy = cy + 24
	local opts = AntilagSection.fpsOptions or {}
	local ui = AntilagSection.ui
	local pillW = 72
	local totalW = #opts * pillW + math.max(0, #opts - 1) * ui.pillGap
	local startX = x + math.max(0, (w - totalW) / 2)
	for i, opt in ipairs(opts) do
		local px = startX + (i - 1) * (pillW + ui.pillGap)
		local py = cy - scroll
		local active = prefs.fpsLimit == opt.value
		local hover = animOpened() and inZone(px, py, pillW, ui.pillH)
		local bg = active and colRed() or (hover and tocolor(44, 44, 50, 235) or tocolor(22, 22, 26, 205))
		if py + ui.pillH > AntilagSection.ui.contentTop and py < AntilagSection.ui.contentBottom then
			drawRounded(px, py, pillW, ui.pillH, 8, bg)
			local lbl = tostring(opt.label or opt.value):gsub(" FPS", "")
			drawText(lbl, px, py, pillW, ui.pillH, tocolor(255, 255, 255, active and 255 or 205), fontValues(), "center", "center")
		end
		AntilagSection.zones[#AntilagSection.zones + 1] = {
			k = "fps", value = opt.value, x = px, y = py, w = pillW, h = ui.pillH,
		}
	end
	cy = cy + ui.pillH + ui.rowGap
	return cy - y + scroll
end

function AntilagSection.drawTabDistances(x, y, w, scroll)
	local prefs = AntilagSection.prefs or {}
	local labels = AntilagSection.labels or {}
	local rows = {
		{ field = "visionIdx", label = "Distancia de visión", options = labels.visionIdx },
		{ field = "fogIdx", label = "Neblina", options = labels.fogIdx },
		{ field = "pedLodIdx", label = "LOD personajes", options = labels.pedLodIdx },
		{ field = "vehLodIdx", label = "LOD vehículos", options = labels.vehLodIdx },
	}
	local cy = y - scroll
	for _, row in ipairs(rows) do
		if type(row.options) == "table" and #row.options > 0 then
			local rowH = 22 + AntilagSection.ui.segH + AntilagSection.ui.rowGap
			if cy + rowH > AntilagSection.ui.contentTop and cy < AntilagSection.ui.contentBottom then
				AntilagSection.segmentRow(x, cy, w, row.label, row.options, prefs[row.field] or 0, row.field)
			end
			cy = cy + rowH
		end
	end
	return cy - y + scroll
end

function AntilagSection.drawTabWorld(x, y, w, scroll)
	local prefs = AntilagSection.prefs or {}
	local colW = (w - 8) / 2
	local rows = {
		{ field = "optSun", title = "Optimizar sol", desc = "Menor carga visual" },
		{ field = "optMoon", title = "Optimizar luna", desc = "Tamaño reducido" },
		{ field = "optSky", title = "Optimizar cielo", desc = "Cielo nativo más ligero" },
		{ field = "noClouds", title = "Sin nubes", desc = "Desactiva nubes y aves" },
		{ field = "noOccl", title = "Sin oclusiones", desc = "Menos cálculo oculto" },
		{ field = "noTrees", title = "Sin árboles", desc = "Oculta vegetación" },
	}
	local cyLeft, cyRight = y - scroll, y - scroll
	local rh = AntilagSection.ui.toggleH + AntilagSection.ui.rowGap
	for i, row in ipairs(rows) do
		local col = (i - 1) % 2
		local cx = x + col * (colW + 8)
		local cy = col == 0 and cyLeft or cyRight
		if cy + AntilagSection.ui.toggleH > AntilagSection.ui.contentTop and cy < AntilagSection.ui.contentBottom then
			AntilagSection.toggleRow("w_" .. row.field, cx, cy, colW, row.title, row.desc, prefs[row.field] == true, true, row.field)
		end
		if col == 0 then cyLeft = cyLeft + rh else cyRight = cyRight + rh end
	end
	return math.max(cyLeft, cyRight) - y + scroll
end

function AntilagSection.draw()
	local ui = AntilagSection.ui
	local title = (PanelAyudaConfig and PanelAyudaConfig.ui and PanelAyudaConfig.ui.tituloAntilag) or "Optimización y gráficos"
	if H.drawSectionTitle then
		H.drawSectionTitle("graficos", title, ui.titleX, ui.titleY, 800, 40, fontTitle())
	else
		drawText(title, ui.titleX, ui.titleY, 800, 40, tocolor(255, 255, 255, 255), fontTitle(), "left", "center")
	end

	AntilagSection.zones = {}
	refreshSkyState()

	if not AntilagSection.running() then
		local x, y, w = ui.contentX, ui.contentTop, ui.contentW
		local skyAvail = AntilagSection.skyAvailable == true
		local skyDesc = skyAvail and "Skydome HD / estrellas — apágalo para más FPS" or "Resource sz_sky no está started"
		AntilagSection.toggleRow("s_cieloreal", x, y, w, "Cielo 3D", skyDesc, AntilagSection.skyOn == true, skyAvail, "cieloreal")
		drawText("El resto de gráficos requiere sz_shaders started.",
			x, y + AntilagSection.ui.toggleH + 16, w, 24,
			tocolor(160, 160, 168, 255), fontNormal(), "left", "top")
		return
	end

	if not AntilagSection.prefs then
		AntilagSection.refresh()
	end

	AntilagSection.drawTabs()

	local contentH = 0
	local x, y, w = ui.contentX, ui.contentTop, ui.contentW
	local scroll = AntilagSection.scroll or 0

	if AntilagSection.tab == 1 then
		contentH = AntilagSection.drawTabShaders(x, y, w, scroll)
	elseif AntilagSection.tab == 2 then
		contentH = AntilagSection.drawTabPerf(x, y, w, scroll)
	elseif AntilagSection.tab == 3 then
		contentH = AntilagSection.drawTabDistances(x, y, w, scroll)
	elseif AntilagSection.tab == 4 then
		contentH = AntilagSection.drawTabWorld(x, y, w, scroll)
	end

	local visibleH = ui.contentBottom - ui.contentTop
	local maxScroll = math.max(0, contentH - visibleH)
	if AntilagSection.scroll > maxScroll then
		AntilagSection.scroll = maxScroll
	end
	if maxScroll > 0 then
		local trackX = ui.contentX + ui.contentW - 8
		drawRounded(trackX, ui.contentTop, 4, visibleH, 2, tocolor(255, 255, 255, 25))
		local thumbH = math.max(36, visibleH * (visibleH / contentH))
		local thumbY = ui.contentTop + (visibleH - thumbH) * (AntilagSection.scroll / maxScroll)
		drawRounded(trackX, thumbY, 4, thumbH, 2, colRed())
	end

	local hint = (PanelAyudaConfig and PanelAyudaConfig.ui and PanelAyudaConfig.ui.antilagGuardado) or "Los cambios se guardan automáticamente."
	drawText(hint, ui.contentX, ui.contentBottom + 8, ui.contentW, 22, tocolor(150, 150, 158, 255), fontNormal(), "left", "top")

	local rbW, rbH = 180, 38
	local rbX = ui.contentX + ui.contentW - rbW
	local rbY = ui.contentBottom + 4
	local rbHover = animOpened() and inZone(rbX, rbY, rbW, rbH)
	drawRounded(rbX, rbY, rbW, rbH, 9, rbHover and tocolor(62, 62, 70, 235) or tocolor(34, 34, 40, 220))
	drawText("Restablecer", rbX, rbY, rbW, rbH, tocolor(255, 255, 255, 235), fontValues(), "center", "center")
	AntilagSection.zones[#AntilagSection.zones + 1] = { k = "reset", x = rbX, y = rbY, w = rbW, h = rbH }
end

function AntilagSection.click()
	for _, z in ipairs(AntilagSection.zones or {}) do
		if inZone(z.x, z.y, z.w, z.h) then
			if z.k == "toggle" and z.field == "cieloreal" then
				if z.enabled ~= false then
					applySkyToggle(not (AntilagSection.skyOn == true))
					refreshSkyState()
				end
				return
			end
			if not AntilagSection.running() then
				return
			end
			if z.k == "tab" then
				AntilagSection.tab = z.index
				AntilagSection.scroll = 0
			elseif z.k == "toggle" and z.enabled ~= false and z.field then
				local prefs = AntilagSection.prefs or {}
				callExport("applyGraphicsToggleKey", z.field, not (prefs[z.field] == true))
				AntilagSection.prefs = callExport("getGraphicsPrefsForPanel")
			elseif z.k == "segment" and z.field then
				callExport("setGraphicsDistancePref", z.field, z.value)
				AntilagSection.prefs = callExport("getGraphicsPrefsForPanel")
			elseif z.k == "fps" and z.value then
				callExport("setGraphicsFpsPref", z.value)
				AntilagSection.prefs = callExport("getGraphicsPrefsForPanel")
			elseif z.k == "reset" then
				callExport("onGfxPanelReset")
				AntilagSection.refresh()
			end
			break
		end
	end
end

function AntilagSection.scrollBy(delta)
	local ui = AntilagSection.ui
	if not inZone(ui.contentX, ui.contentTop, ui.contentW, ui.contentBottom - ui.contentTop) then
		return false
	end
	AntilagSection.scroll = (AntilagSection.scroll or 0) + delta
	if AntilagSection.scroll < 0 then
		AntilagSection.scroll = 0
	end
	return true
end

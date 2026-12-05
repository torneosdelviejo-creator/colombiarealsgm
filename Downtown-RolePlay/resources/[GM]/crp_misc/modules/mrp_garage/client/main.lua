--[[
    mrp_garage — frontend panel_garaje + backend garage->*
]]

local ASSET_ROOT = "modules/mrp_garage/"
local FONT_ROOT = ASSET_ROOT .. "fonts/"

local sx, sy = guiGetScreenSize()
local uiScale = 1
local PANEL_W, PANEL_H = 1280, 780
local SIZE_FACTOR = 0.75

local function refreshScale()
	sx, sy = guiGetScreenSize()
	local fit = math.min((sx - 48) / PANEL_W, (sy - 48) / PANEL_H)
	uiScale = math.max(0.42, math.min(fit, 1.2)) * SIZE_FACTOR
end

local function S(v)
	return math.floor(v * uiScale + 0.5)
end
local function SY(v)
	return S(v)
end

fuentes = {}

local visible = false
local garageRenderAttached = false
local animStart, animDur = 0, 380
local alpha = 0

local selectedId = nil
local searchText = ""
local searchFocus = false
local editBox = nil
local category = "todos"
local page = 1
local pageSize = 6
local GRID_COLS, GRID_ROWS = 2, 3

local hitZones = {}
local vehicles = {}

local ensureScaleAndFonts

local ACCENT = { 225, 29, 46 }
local INK = { 235, 240, 245 }
local MUTED = { 140, 150, 165 }
local MUTED2 = { 120, 130, 145 }

local CATEGORIES = {
	{ id = "todos", label = "Todos", icon = "icons/ic_grid" },
	{ id = "motos", label = "Motos", icon = "icons/ic_bike" },
	{ id = "autos", label = "Automóviles", icon = "icons/ic_car" },
	{ id = "camiones", label = "Camiones", icon = "icons/ic_truck" },
	{ id = "lanchas", label = "Lanchas", icon = "icons/ic_ship" },
	{ id = "aeronaves", label = "Aeronaves", icon = "icons/ic_plane" },
}

-- Modelos SA conocidos por tipo (aprox. para categorías del panel)
local MODEL_CAT = {
	[448] = "motos", [461] = "motos", [462] = "motos", [463] = "motos", [468] = "motos",
	[471] = "motos", [521] = "motos", [522] = "motos", [523] = "motos", [581] = "motos",
	[586] = "motos",
	[403] = "camiones", [406] = "camiones", [407] = "camiones", [408] = "camiones",
	[414] = "camiones", [416] = "camiones", [427] = "camiones", [428] = "camiones",
	[431] = "camiones", [433] = "camiones", [437] = "camiones", [443] = "camiones",
	[455] = "camiones", [456] = "camiones", [459] = "camiones", [482] = "camiones",
	[498] = "camiones", [499] = "camiones", [508] = "camiones", [514] = "camiones",
	[515] = "camiones", [524] = "camiones", [528] = "camiones", [544] = "camiones",
	[573] = "camiones", [578] = "camiones", [609] = "camiones",
	[430] = "lanchas", [446] = "lanchas", [452] = "lanchas", [453] = "lanchas",
	[454] = "lanchas", [472] = "lanchas", [473] = "lanchas", [484] = "lanchas",
	[493] = "lanchas", [595] = "lanchas",
	[417] = "aeronaves", [425] = "aeronaves", [447] = "aeronaves", [460] = "aeronaves",
	[469] = "aeronaves", [476] = "aeronaves", [487] = "aeronaves", [488] = "aeronaves",
	[497] = "aeronaves", [511] = "aeronaves", [512] = "aeronaves", [513] = "aeronaves",
	[519] = "aeronaves", [520] = "aeronaves", [548] = "aeronaves", [553] = "aeronaves",
	[563] = "aeronaves", [577] = "aeronaves", [592] = "aeronaves", [593] = "aeronaves",
}

local function font(name)
	return (fuentes and fuentes[name]) or "default"
end

local function col(rgb, a, mul)
	mul = mul or 1
	return tocolor(rgb[1], rgb[2], rgb[3], math.floor(255 * a * mul))
end

local function easeOut(t)
	return 1 - (1 - t) * (1 - t)
end

local drawUI

local function syncGarageRender()
	local need = visible or alpha > 0
	if need and not garageRenderAttached then
		garageRenderAttached = true
		addEventHandler("onClientRender", root, drawUI)
	elseif not need and garageRenderAttached then
		garageRenderAttached = false
		removeEventHandler("onClientRender", root, drawUI)
	end
end

local function animAlpha()
	if not visible and alpha <= 0 then
		return 0
	end
	local t = (getTickCount() - animStart) / animDur
	if t >= 1 then
		alpha = visible and 1 or 0
		return alpha
	end
	local p = easeOut(math.max(0, math.min(1, t)))
	alpha = visible and p or (1 - p)
	return alpha
end

local function hit(id, x, y, w, h)
	hitZones[id] = { x = x, y = y, w = w, h = h }
end

local function inside(zone, cx, cy)
	if not zone then
		return false
	end
	return cx >= zone.x and cx <= zone.x + zone.w and cy >= zone.y and cy <= zone.y + zone.h
end

local function classifyModel(model)
	model = tonumber(model) or 0
	if MODEL_CAT[model] then
		return MODEL_CAT[model]
	end
	return "autos"
end

local function catMeta(cat)
	if cat == "motos" then
		return "MOTO", "icons/ic_bike"
	end
	if cat == "camiones" then
		return "CAMIÓN", "icons/ic_truck"
	end
	if cat == "lanchas" then
		return "LANCHA", "icons/ic_ship"
	end
	if cat == "aeronaves" then
		return "AERONAVE", "icons/ic_plane"
	end
	return "AUTO", "icons/ic_car"
end

local function conditionFromHealth(health)
	health = tonumber(health) or 1000
	local pct = math.max(0, math.min(100, health / 10))
	local damage = math.floor(100 - pct + 0.5)
	if pct >= 80 then
		return "Excelente", { 34, 197, 94 }, damage
	end
	if pct >= 50 then
		return "Bueno", { 234, 179, 8 }, damage
	end
	if pct >= 25 then
		return "Regular", { 249, 115, 22 }, damage
	end
	return "Malo", { 239, 68, 68 }, damage
end

--- Backend: { id, model, plate, fuel, health } → filas del panel
local function adaptGarageVehicles(rawList)
	local out = {}
	if type(rawList) ~= "table" then
		return out
	end
	for _, raw in ipairs(rawList) do
		local model = tonumber(raw.model) or 0
		local cat = classifyModel(model)
		local typeLabel, icon = catMeta(cat)
		local cond, condColor, damage = conditionFromHealth(raw.health)
		local fuel = tonumber(raw.fuel) or 0
		fuel = math.max(0, math.min(100, fuel))
		local name = getGarageVehicleDisplayName and getGarageVehicleDisplayName(model) or ("Modelo " .. tostring(model))
		local plate = tostring(raw.plate or raw.numberplate or "")
		out[#out + 1] = {
			id = tonumber(raw.id),
			model = model,
			name = name,
			plate = plate,
			cat = cat,
			typeLabel = typeLabel,
			insured = false,
			status = "disponible",
			condition = cond,
			conditionColor = condColor,
			fuel = fuel,
			damage = damage,
			oil = math.max(20, math.min(100, math.floor(fuel * 0.85 + 10))),
			km = 0,
			icon = icon,
		}
	end
	return out
end

local function countBy(pred)
	local n = 0
	for _, v in ipairs(vehicles) do
		if pred(v) then
			n = n + 1
		end
	end
	return n
end

local function filteredList()
	local q = string.lower(searchText or "")
	local out = {}
	for _, v in ipairs(vehicles) do
		local okCat = (category == "todos") or (v.cat == category)
		local okQ = (q == "")
			or string.find(string.lower(v.name), q, 1, true)
			or string.find(tostring(v.id), q, 1, true)
		if okCat and okQ then
			out[#out + 1] = v
		end
	end
	return out
end

local function progressKey(pct)
	if pct >= 60 then
		return "widgets/progress_green"
	end
	if pct >= 30 then
		return "widgets/progress_yellow"
	end
	return "widgets/progress_red"
end

local function drawProgress(x, y, w, h, pct, a)
	pct = math.max(0, math.min(100, pct or 0))
	Components_draw("widgets/progress_bg", x, y, w, h, a)
	local fw = math.max(2, math.floor(w * (pct / 100)))
	Components_draw(progressKey(pct), x, y, fw, h, a)
end

local function drawBadge(x, y, w, h, text, kind, a)
	local key = "panels/badge"
	if kind == "blue" then
		key = "panels/badge_blue"
	elseif kind == "gray" then
		key = "panels/badge_gray"
	end
	if not Components_draw(key, x, y, w, h, a) then
		local bg = (kind == "blue") and { 29, 78, 216 } or { 42, 48, 58 }
		UI_roundRect(x, y, w, h, bg[1], bg[2], bg[3], math.floor(255 * a), math.floor(h / 2))
	end
	local insetX = math.max(S(6), math.floor(w * 0.1))
	dxDrawText(text, x + insetX, y, x + w - insetX, y + h, col(INK, a), 1, font("pequena"), "center", "center", false, false)
end

local function badgeSize(text, h)
	local pad = S(18)
	local tw = dxGetTextWidth(text, 1, font("pequena")) or (#text * 7)
	return math.max(S(48), math.ceil(tw + pad)), h
end

local function drawNavItem(x, y, w, h, label, icon, count, active, a, id, mode)
	mode = mode or "fill"
	if active and mode == "fill" then
		if not Components_draw("panels/nav_item_active", x, y, w, h, a) then
			UI_roundRect(x, y, w, h, ACCENT[1], ACCENT[2], ACCENT[3], math.floor(230 * a), 10)
		end
	end

	local ir, ig, ib = 160, 168, 180
	local ink = col(INK, a, 0.86)
	if active and mode == "fill" then
		ir, ig, ib = 255, 255, 255
		ink = col(INK, a)
	elseif active and mode == "tint" then
		ir, ig, ib = ACCENT[1], ACCENT[2], ACCENT[3]
		ink = col(ACCENT, a)
	end

	local ico = math.min(S(20), h - 8)
	Components_draw(icon, x + S(12), y + (h - ico) / 2, ico, ico, a, ir, ig, ib)
	dxDrawText(label, x + S(40), y, x + w - S(40), y + h, ink, 1, font("cuerpo"), "left", "center", true)

	if count ~= nil then
		local bw, bh = S(28), math.min(S(20), h - 8)
		Components_draw("widgets/count_badge", x + w - S(38), y + (h - bh) / 2, bw, bh, a)
		dxDrawText(
			tostring(count),
			x + w - S(38),
			y,
			x + w - S(10),
			y + h,
			col(INK, a, 0.9),
			1,
			font("numero"),
			"center",
			"center",
			true
		)
	end
	hit(id, x, y, w, h)
end

local function drawVehicleCard(v, x, y, w, h, selected, a)
	local key = selected and "panels/vehicle_card_selected" or "panels/vehicle_card"
	if not Components_draw(key, x, y, w, h, a) then
		local bg = selected and { 26, 18, 20 } or { 20, 24, 31 }
		UI_roundRect(x, y, w, h, bg[1], bg[2], bg[3], math.floor(255 * a), 14)
	end

	local padX = math.max(S(12), math.floor(w * 0.03))
	local padY = math.max(S(10), math.floor(h * 0.045))
	local nameH = math.max(S(18), math.floor(h * 0.11))
	local idH = math.max(S(16), math.floor(h * 0.09))
	local headerH = padY + nameH + idH + S(6)
	local iconSz = math.min(S(20), nameH)

	local textLeft = x + padX + iconSz + S(8)
	local textRight = x + w - padX - (selected and S(34) or S(6))

	Components_draw(v.icon or "icons/ic_car", x + padX, y + padY + (nameH - iconSz) / 2, iconSz, iconSz, a)
	dxDrawText(v.name, textLeft, y + padY, textRight, y + padY + nameH, col(INK, a), 1, font("pestana"), "left", "center", true, false)
	dxDrawText(
		"ID: #" .. tostring(v.id),
		textLeft,
		y + padY + nameH,
		textRight,
		y + padY + nameH + idH,
		col(MUTED, a),
		1,
		font("pequena"),
		"left",
		"center",
		true,
		false
	)

	if selected then
		local star = S(24)
		Components_draw("panels/star_badge", x + w - padX - star, y + padY, star, star, a)
		Components_draw("icons/ic_star", x + w - padX - star + S(5), y + padY + S(5), S(14), S(14), a)
	end

	local bodyY = y + headerH
	local bodyH = math.max(S(56), h - headerH - padY)
	local gapMid = math.max(S(10), math.floor(w * 0.025))
	local previewW = math.floor(w * 0.42)
	local previewX, previewY = x + padX, bodyY

	UI_roundRect(previewX, previewY, previewW, bodyH, 12, 14, 18, math.floor(180 * a), 10)
	local big = math.min(previewW, bodyH) * 0.36
	Components_draw(
		v.icon or "icons/ic_car",
		previewX + (previewW - big) / 2,
		previewY + (bodyH - big) / 2 - S(12),
		big,
		big,
		a * 0.85
	)

	local typeTxt = v.typeLabel or "AUTO"
	local insTxt = v.insured and "ASEGURADO" or "SIN SEGURO"
	local badgeH = math.max(S(18), math.min(S(24), math.floor(bodyH * 0.16)))
	local b1w = select(1, badgeSize(typeTxt, badgeH))
	local b2w = select(1, badgeSize(insTxt, badgeH))
	local badgeGap = S(6)
	local badgePad = S(6)
	local avail = previewW - badgePad * 2
	local stack = (b1w + badgeGap + b2w) > avail

	if stack then
		b1w = math.min(b1w, avail)
		b2w = math.min(b2w, avail)
		local by = previewY + bodyH - badgeH * 2 - badgeGap - badgePad
		drawBadge(previewX + badgePad, by, b1w, badgeH, typeTxt, "gray", a)
		drawBadge(previewX + badgePad, by + badgeH + badgeGap, b2w, badgeH, insTxt, v.insured and "blue" or "gray", a)
	else
		local by = previewY + bodyH - badgeH - badgePad
		drawBadge(previewX + badgePad, by, b1w, badgeH, typeTxt, "gray", a)
		drawBadge(previewX + badgePad + b1w + badgeGap, by, b2w, badgeH, insTxt, v.insured and "blue" or "gray", a)
	end

	local sx0 = previewX + previewW + gapMid
	local sw = x + w - padX - sx0
	local cc = v.conditionColor or { 34, 197, 94 }

	local condH = math.max(S(16), math.floor(bodyH * 0.14))
	dxDrawText(
		"• " .. (v.condition or "—"),
		sx0,
		previewY,
		sx0 + sw,
		previewY + condH,
		tocolor(cc[1], cc[2], cc[3], math.floor(255 * a)),
		1,
		font("cuerpo"),
		"left",
		"center",
		true,
		false
	)

	local kmH = math.max(S(16), math.floor(bodyH * 0.13))
	local barsTop = previewY + condH + S(2)
	local barsBot = previewY + bodyH - kmH - S(2)
	local barsH = math.max(S(40), barsBot - barsTop)
	local rowH = barsH / 3
	local barH = math.max(4, math.min(S(8), math.floor(rowH * 0.28)))
	local labelW = math.max(S(54), math.min(S(78), math.floor(sw * 0.30)))
	local pctW = math.max(S(28), math.min(S(40), math.floor(sw * 0.16)))
	local barW = math.max(S(40), sw - labelW - pctW - S(6))

	local rows = {
		{ "Gasolina", v.fuel },
		{ "Daño", v.damage },
		{ "Aceite", v.oil },
	}
	for i, row in ipairs(rows) do
		local ry = barsTop + (i - 1) * rowH
		local mid = ry + rowH * 0.5
		dxDrawText(row[1], sx0, ry, sx0 + labelW, ry + rowH, col(MUTED, a), 1, font("pequena"), "left", "center", true, false)
		drawProgress(sx0 + labelW + S(2), mid - barH / 2, barW, barH, row[2], a)
		dxDrawText(
			tostring(row[2]) .. "%",
			sx0 + labelW + barW + S(4),
			ry,
			sx0 + sw,
			ry + rowH,
			col(INK, a, 0.9),
			1,
			font("numero"),
			"left",
			"center",
			true,
			false
		)
	end

	local plateTxt = (v.plate and v.plate ~= "") and v.plate or "—"
	dxDrawText(
		"Placa  " .. plateTxt,
		sx0,
		previewY + bodyH - kmH,
		sx0 + sw,
		previewY + bodyH,
		col(MUTED, a),
		1,
		font("pequena"),
		"left",
		"center",
		true,
		false
	)

	hit("veh_" .. tostring(v.id), x, y, w, h)
end

local function panelOrigin()
	local a = animAlpha()
	local w, h = S(PANEL_W), SY(PANEL_H)
	local x = (sx - w) / 2
	local y = (sy - h) / 2 + (1 - a) * SY(24)
	return x, y, w, h, a
end

local function getSelected()
	if not selectedId then
		return nil
	end
	for _, v in ipairs(vehicles) do
		if tonumber(v.id) == tonumber(selectedId) then
			return v
		end
	end
	return nil
end

local function ensureSelection(list)
	if #list == 0 then
		selectedId = nil
		return
	end
	for _, v in ipairs(list) do
		if tonumber(v.id) == tonumber(selectedId) then
			return
		end
	end
	selectedId = list[1].id
end

drawUI = function()
	hitZones = {}
	local a = animAlpha()
	if a <= 0.01 then
		syncGarageRender()
		return
	end
	ensureScaleAndFonts()

	dxDrawRectangle(0, 0, sx, sy, tocolor(0, 0, 0, math.floor(160 * a)), false)

	local px, py, pw, ph, aa = panelOrigin()
	a = aa

	if not Components_draw("panels/bg", px, py, pw, ph, a) then
		UI_roundRect(px, py, pw, ph, 11, 13, 16, math.floor(245 * a), 18)
	end

	local hx, hy = px + S(28), py + SY(20)
	local headerH = SY(56)
	Components_draw("icons/ic_garage", hx, hy + SY(4), S(34), S(34), a)

	local titleX = hx + S(48)
	local titleY = hy
	dxDrawText("GARAJE DE ", titleX, titleY, titleX + S(400), titleY + SY(28), col(INK, a), 1, font("titulo"), "left", "bottom", false)
	local tw = dxGetTextWidth("GARAJE DE ", 1, font("titulo"))
	dxDrawText("VEHÍCULOS", titleX + tw, titleY, titleX + S(560), titleY + SY(28), col(ACCENT, a), 1, font("titulo"), "left", "bottom", false)
	dxDrawText(
		"Administra y controla todos tus vehículos",
		titleX,
		titleY + SY(28),
		titleX + S(520),
		titleY + headerH,
		col(MUTED, a),
		1,
		font("pequena"),
		"left",
		"top",
		true
	)

	local searchW, searchH = S(340), SY(42)
	local searchX = px + pw - searchW - S(70)
	local searchY = hy + SY(6)
	Components_draw(searchFocus and "inputs/search_focus" or "inputs/search", searchX, searchY, searchW, searchH, a)
	Components_draw("icons/ic_search", searchX + S(14), searchY + (searchH - S(18)) / 2, S(18), S(18), a)
	local placeholder = (searchText == "" and not searchFocus) and "Buscar por ID o nombre..." or searchText
	local searchCol = (searchText == "" and not searchFocus) and col(MUTED2, a) or col(INK, a)
	dxDrawText(placeholder, searchX + S(42), searchY, searchX + searchW - S(14), searchY + searchH, searchCol, 1, font("cuerpo"), "left", "center", true)
	hit("search", searchX, searchY, searchW, searchH)

	local closeX, closeY = px + pw - S(52), hy + SY(8)
	Components_draw("buttons/btn_close", closeX, closeY, S(36), S(36), a)
	Components_draw("icons/ic_close", closeX + S(8), closeY + SY(8), S(20), S(20), a)
	hit("close", closeX, closeY, S(36), S(36))

	local total = #vehicles
	local dispon = countBy(function(v)
		return v.status == "disponible"
	end)
	local enUso = countBy(function(v)
		return v.status == "en_uso"
	end)
	local stats = {
		{ icon = "icons/ic_car", label = total .. " Vehículos Totales", ic = { 226, 232, 240 } },
		{ icon = "icons/ic_car_green", label = dispon .. " Disponibles", ic = { 34, 197, 94 } },
		{ icon = "icons/ic_key", label = enUso .. " En uso", ic = { 245, 158, 11 } },
	}

	local contentLeft = px + S(292)
	local contentRight = px + pw - S(24)
	local statsY = py + SY(86)
	local statsGap = S(12)
	local statsW = contentRight - contentLeft
	local cardW = (statsW - statsGap * (#stats - 1)) / #stats
	local cardH = SY(60)
	for i, st in ipairs(stats) do
		local cx = contentLeft + (i - 1) * (cardW + statsGap)
		Components_draw("panels/stat_card", cx, statsY, cardW, cardH, a)
		Components_draw(st.icon, cx + S(14), statsY + (cardH - S(24)) / 2, S(24), S(24), a, st.ic[1], st.ic[2], st.ic[3])
		dxDrawText(st.label, cx + S(48), statsY, cx + cardW - S(12), statsY + cardH, col(INK, a), 1, font("cuerpo"), "left", "center", true)
	end

	local bandTop = py + SY(160)
	local footerH = SY(56)
	local footerTop = py + ph - SY(24) - footerH
	local bandH = footerTop - bandTop - SY(12)

	local sbX, sbY = px + S(24), bandTop
	local sbW = S(248)
	local sbH = bandH
	Components_draw("panels/sidebar", sbX, sbY, sbW, sbH, a)

	local list = filteredList()
	ensureSelection(list)

	local tipH = SY(56)
	local tipY = sbY + sbH - tipH - SY(12)
	local navTop = sbY + SY(28)
	local navBottom = tipY - SY(10)
	local navAvail = navBottom - navTop
	local navItemH = math.min(SY(40), math.floor(navAvail / #CATEGORIES))
	local navStep = navItemH + math.max(4, math.floor(navItemH * 0.15))

	dxDrawText("Categorías", sbX + S(16), sbY + SY(8), sbX + sbW - S(12), sbY + SY(26), col(MUTED2, a), 1, font("pequena"), "left", "center", true)

	local ny = navTop
	for _, c in ipairs(CATEGORIES) do
		local cnt = countBy(function(v)
			if c.id == "todos" then
				return true
			end
			return v.cat == c.id
		end)
		drawNavItem(sbX + S(10), ny, sbW - S(20), navItemH, c.label, c.icon, cnt, category == c.id, a, "cat_" .. c.id, "fill")
		ny = ny + navStep
	end

	Components_draw("panels/tip", sbX + S(10), tipY, sbW - S(20), tipH, a)
	Components_draw("icons/ic_info", sbX + S(20), tipY + tipH / 2 - S(11), S(22), S(22), a)
	dxDrawText(
		"Doble click en un vehículo\npara retirarlo del garage",
		sbX + S(48),
		tipY + SY(6),
		sbX + sbW - S(16),
		tipY + tipH - SY(6),
		col(INK, a, 0.85),
		1,
		font("pequena"),
		"left",
		"center",
		false,
		true
	)

	local gridX = contentLeft
	local gridY = bandTop
	local gridW = contentRight - contentLeft
	local gridH = bandH
	local cardGapX, cardGapY = S(12), SY(10)
	local cardW2 = (gridW - cardGapX * (GRID_COLS - 1)) / GRID_COLS
	local cardH2 = (gridH - cardGapY * (GRID_ROWS - 1)) / GRID_ROWS
	pageSize = GRID_COLS * GRID_ROWS

	local maxPages = math.max(1, math.ceil(#list / pageSize))
	if page > maxPages then
		page = maxPages
	end
	local startIdx = (page - 1) * pageSize + 1

	for i = 0, pageSize - 1 do
		local v = list[startIdx + i]
		if v then
			local colI = i % GRID_COLS
			local rowI = math.floor(i / GRID_COLS)
			local cx = gridX + colI * (cardW2 + cardGapX)
			local cy = gridY + rowI * (cardH2 + cardGapY)
			drawVehicleCard(v, cx, cy, cardW2, cardH2, tonumber(selectedId) == tonumber(v.id), a)
		end
	end

	if #list == 0 then
		dxDrawText(
			"No hay vehículos con estos filtros.",
			gridX,
			gridY + gridH * 0.4,
			gridX + gridW,
			gridY + gridH * 0.55,
			col(MUTED, a),
			1,
			font("cuerpo"),
			"center",
			"center",
			true
		)
	end

	local btnY = footerTop
	local btnH = footerH
	local btnPrimaryW = S(280)
	local btnX = contentLeft

	Components_button("primary", btnX, btnY, btnPrimaryW, btnH, "", a, false)
	local iw = S(18)
	Components_draw("icons/ic_exit", btnX + S(16), btnY + (btnH - iw) / 2, iw, iw, a)
	dxDrawText("SACAR VEHÍCULO", btnX + S(42), btnY, btnX + btnPrimaryW - S(12), btnY + btnH, col(INK, a), 1, font("pestana"), "left", "center", true)
	hit("act_sacar", btnX, btnY, btnPrimaryW, btnH)

	-- Paginación
	local pageLabel = "Pág. " .. tostring(page) .. " / " .. tostring(maxPages)
	local pageX = btnX + btnPrimaryW + S(16)
	dxDrawText(pageLabel, pageX, btnY, pageX + S(120), btnY + btnH, col(MUTED, a), 1, font("cuerpo"), "left", "center", true)

	local navBtnW, navBtnH = S(36), SY(36)
	local prevX = contentRight - navBtnW * 2 - S(8)
	local nextX = contentRight - navBtnW
	local navY = btnY + (btnH - navBtnH) / 2
	Components_button("secondary", prevX, navY, navBtnW, navBtnH, "<", a, false)
	Components_button("secondary", nextX, navY, navBtnW, navBtnH, ">", a, false)
	hit("page_prev", prevX, navY, navBtnW, navBtnH)
	hit("page_next", nextX, navY, navBtnW, navBtnH)
end

local function cargarFuentes()
	local function mk(path, size, fallback)
		local f = dxCreateFont(path, size)
		return f or fallback
	end
	local u = uiScale
	fuentes.titulo = mk(FONT_ROOT .. "bold.ttf", math.max(13, math.floor(20 * u)), "default-bold")
	fuentes.grande = mk(FONT_ROOT .. "bold.ttf", math.max(12, math.floor(16 * u)), "default-bold")
	fuentes.pestana = mk(FONT_ROOT .. "bold.ttf", math.max(10, math.floor(13 * u)), "default-bold")
	fuentes.numero = mk(FONT_ROOT .. "bold.ttf", math.max(10, math.floor(12 * u)), "default-bold")
	fuentes.cuerpo = mk(FONT_ROOT .. "Font1.ttf", math.max(10, math.floor(12 * u)), "default")
	fuentes.pequena = mk(FONT_ROOT .. "Font2.otf", math.max(9, math.floor(10 * u)), "default")
end

local function destruirFuentes()
	for k, f in pairs(fuentes) do
		if isElement(f) then
			destroyElement(f)
		end
		fuentes[k] = nil
	end
end

local lastScaleKey = nil
ensureScaleAndFonts = function()
	refreshScale()
	local key = string.format("%.3f", uiScale)
	if key ~= lastScaleKey then
		destruirFuentes()
		cargarFuentes()
		lastScaleKey = key
	end
end

local function ensureEditBox()
	if isElement(editBox) then
		return
	end
	editBox = guiCreateEdit(-1000, -1000, 1, 1, "", false)
	guiSetAlpha(editBox, 0)
	guiSetVisible(editBox, false)
	addEventHandler("onClientGUIChanged", editBox, function()
		if source ~= editBox then
			return
		end
		searchText = guiGetText(editBox) or ""
		page = 1
	end)
end

local function openPanel()
	if visible then
		return
	end
	ensureScaleAndFonts()
	visible = true
	animStart = getTickCount()
	showCursor(true)
	guiSetInputEnabled(true)
	triggerEvent("onCursor", localPlayer)
	if not Components.loaded then
		Components_cargar()
	end
	if not selectedId and vehicles[1] then
		selectedId = vehicles[1].id
	end
	syncGarageRender()
end

local function closePanel()
	if not visible then
		return
	end
	visible = false
	animStart = getTickCount()
	searchFocus = false
	if isElement(editBox) then
		guiSetVisible(editBox, false)
		guiSetText(editBox, "")
	end
	showCursor(false)
	guiSetInputEnabled(false)
	triggerEvent("offCursor", localPlayer)
	syncGarageRender()
end

local function requestTakeVehicle(veh)
	if not veh or not tonumber(veh.id) then
		outputChatBox("#E11D2E[Garaje]#FFFFFF Selecciona un vehículo", 255, 255, 255, true)
		return
	end
	triggerServerEvent("garage->takeVehicleFromGarage", resourceRoot, tonumber(veh.id))
end

local function onClick(btn, state)
	if state ~= "down" or not visible or alpha < 0.5 then
		return
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return
	end
	cx, cy = cx * sx, cy * sy
	if btn ~= "left" then
		return
	end

	if inside(hitZones.close, cx, cy) then
		closePanel()
		return
	end

	if inside(hitZones.search, cx, cy) then
		searchFocus = true
		ensureEditBox()
		guiSetVisible(editBox, true)
		guiBringToFront(editBox)
		guiFocus(editBox)
		guiSetText(editBox, searchText)
		return
	else
		searchFocus = false
		if isElement(editBox) then
			guiSetVisible(editBox, false)
		end
	end

	for _, c in ipairs(CATEGORIES) do
		if inside(hitZones["cat_" .. c.id], cx, cy) then
			category = c.id
			page = 1
			return
		end
	end

	if inside(hitZones.page_prev, cx, cy) then
		page = math.max(1, page - 1)
		return
	end
	if inside(hitZones.page_next, cx, cy) then
		local maxPages = math.max(1, math.ceil(#filteredList() / pageSize))
		page = math.min(maxPages, page + 1)
		return
	end

	local list = filteredList()
	for _, v in ipairs(list) do
		if inside(hitZones["veh_" .. tostring(v.id)], cx, cy) then
			selectedId = v.id
			return
		end
	end

	if inside(hitZones.act_sacar, cx, cy) then
		requestTakeVehicle(getSelected())
		return
	end
end

local function onDoubleClick(btn)
	if btn ~= "left" or not visible or alpha < 0.5 then
		return
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return
	end
	cx, cy = cx * sx, cy * sy
	local list = filteredList()
	for _, v in ipairs(list) do
		if inside(hitZones["veh_" .. tostring(v.id)], cx, cy) then
			selectedId = v.id
			requestTakeVehicle(v)
			return
		end
	end
end

local function onKey(key, press)
	if not press or not visible then
		return
	end
	if key == "escape" then
		closePanel()
		cancelEvent()
		return
	end
	if key == "mouse_wheel_up" then
		page = math.max(1, page - 1)
	elseif key == "mouse_wheel_down" then
		local maxPages = math.max(1, math.ceil(#filteredList() / pageSize))
		page = math.min(maxPages, page + 1)
	end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	ensureScaleAndFonts()
	Components_cargar()
	ensureEditBox()
	addEventHandler("onClientClick", root, onClick)
	addEventHandler("onClientDoubleClick", root, onDoubleClick)
	addEventHandler("onClientKey", root, onKey)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if garageRenderAttached then
		removeEventHandler("onClientRender", root, drawUI)
		garageRenderAttached = false
	end
	destruirFuentes()
	if isElement(editBox) then
		destroyElement(editBox)
	end
end)

addEvent("garage->showGarageUI", true)
addEventHandler("garage->showGarageUI", resourceRoot, function(list)
	vehicles = adaptGarageVehicles(list)
	selectedId = vehicles[1] and vehicles[1].id or nil
	page = 1
	category = "todos"
	searchText = ""
	if isElement(editBox) then
		guiSetText(editBox, "")
	end
	if not visible then
		openPanel()
	end
end)

addEvent("garage->closeGarageUI", true)
addEventHandler("garage->closeGarageUI", resourceRoot, function()
	vehicles = {}
	selectedId = nil
	if visible then
		closePanel()
	end
end)

--[[
    Marcadores de garaje: icono 2D + aura checkpoint (dx_world_markers).
    garage:icon  = retirar (verde, garage.png)
    garage:iconx = guardar (rojo, car.png)
]]
local garageResName = getResourceName(getThisResource())
local garageWorldAttached = {}

local function isGarageWorldMarker(marker)
	return isElement(marker)
		and getElementType(marker) == "marker"
		and (getElementData(marker, "garage:icon") or getElementData(marker, "garage:iconx"))
end

local function getGarageWorldMarkerOpts(marker)
	if getElementData(marker, "garage:icon") then
		return {
			image = ":" .. garageResName .. "/modules/mrp_garage/garage.png",
			size = 32,
			iconColor = { 0, 194, 12, 230 },
			auraRGB = { 0, 194, 12 },
			maxDrawDist = 25,
			floorAuraDist = 18,
			showFloorAura = true,
			zOffset = 1.2,
			bounce = 0.25,
			floorRadius = 0.8,
			floorRadiusPulse = 0.25,
			rotationSpeed = 0.8,
		}
	end
	if getElementData(marker, "garage:iconx") then
		return {
			image = ":" .. garageResName .. "/modules/mrp_garage/car.png",
			size = 32,
			iconColor = { 255, 0, 0, 230 },
			auraRGB = { 255, 0, 0 },
			maxDrawDist = 25,
			floorAuraDist = 18,
			showFloorAura = true,
			zOffset = 1.2,
			bounce = 0.25,
			floorRadius = 0.8,
			floorRadiusPulse = 0.25,
			rotationSpeed = 0.8,
		}
	end
	return nil
end

local function attachGarageWorldMarker(marker, retriesLeft)
	if not isGarageWorldMarker(marker) or garageWorldAttached[marker] then
		return
	end

	local opts = getGarageWorldMarkerOpts(marker)
	if not opts then
		return
	end

	local dxRes = getResourceFromName("dx_world_markers")
	if not dxRes or getResourceState(dxRes) ~= "running" then
		retriesLeft = retriesLeft or 5
		if retriesLeft > 0 then
			setTimer(attachGarageWorldMarker, 500, 1, marker, retriesLeft - 1)
		end
		return
	end

	local dxw = exports.dx_world_markers
	if not dxw or not dxw.attachWorldIcon then
		retriesLeft = retriesLeft or 5
		if retriesLeft > 0 then
			setTimer(attachGarageWorldMarker, 500, 1, marker, retriesLeft - 1)
		end
		return
	end

	if dxw:attachWorldIcon(marker, opts) then
		garageWorldAttached[marker] = true
	end
end

local function detachGarageWorldMarker(marker)
	if marker == nil then
		return
	end
	local dxw = exports.dx_world_markers
	if dxw and dxw.detachWorldIcon then
		dxw:detachWorldIcon(marker)
	end
	garageWorldAttached[marker] = nil
end

local function scanAndAttachGarageMarkers()
	for _, marker in ipairs(getElementsByType("marker", root, true)) do
		if isGarageWorldMarker(marker) then
			attachGarageWorldMarker(marker)
		end
	end
end

addEventHandler("onClientElementStreamIn", root, function()
	if isGarageWorldMarker(source) then
		attachGarageWorldMarker(source)
	end
end)

addEventHandler("onClientElementStreamOut", root, function()
	if isGarageWorldMarker(source) then
		detachGarageWorldMarker(source)
	end
end)

addEventHandler("onClientElementDestroy", root, function()
	if garageWorldAttached[source] then
		detachGarageWorldMarker(source)
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	setTimer(scanAndAttachGarageMarkers, 400, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	for marker in pairs(garageWorldAttached) do
		detachGarageWorldMarker(marker)
	end
end)

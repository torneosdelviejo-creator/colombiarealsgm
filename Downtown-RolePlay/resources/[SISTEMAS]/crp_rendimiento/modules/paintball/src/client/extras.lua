local exSx, exSy = guiGetScreenSize()
local exX, exY = exSx / 1600, exSy / 900
local countScale = math.min(math.max(exSy / 768, 0.70), 2)
local fontCount = dxCreateFont((PbRoot or "") .. "assets/fonts/pricedown.ttf", 52) or "pricedown"
local countdownTex = nil
local killIconTex = nil
local fontFeed = dxCreateFont((PbRoot or "") .. "assets/fonts/sfprodisplay-bold.ttf", math.max(12 * exY, 11)) or "default-bold"
local fontTitle = dxCreateFont((PbRoot or "") .. "assets/fonts/sfprodisplay-bold.ttf", math.max(24 * exY, 18)) or "default-bold"
local fontUi = dxCreateFont((PbRoot or "") .. "assets/fonts/sfprodisplay-bold.ttf", math.max(18 * exY, 14)) or "default-bold"
local fontSmall = dxCreateFont((PbRoot or "") .. "assets/fonts/sfprodisplay-bold.ttf", math.max(15 * exY, 13)) or "default-bold"

local MAP_PHOTOS = {
	pvp = (PbRoot or "") .. "assets/images/maps/pvp.jpg",
	rushland = (PbRoot or "") .. "assets/images/maps/rushland.jpg",
	arena = (PbRoot or "") .. "assets/images/maps/arena.jpg",
}

local mapTex = {}
local modoJuego = "elim"
local maxRondasUi = 6
local puntosObjetivoUi = 20
local puntosRojoUi, puntosAzulUi = 0, 0
local rankingWins, rankingKills = {}, {}
local killFeed = {}
local countdown = { active = false, t0 = 0 }
local rankingTab = "kills"

local MAPAS_UI = {
	{ id = "pvp", name = "Campo PVP" },
	{ id = "rushland", name = "Rushland" },
	{ id = "arena", name = "Arena" },
}

local panelAbiertoEx = false
local partidaIniciadaEx = false
local mapaSeleccionadoEx = "pvp"
local mapaHostNombreEx = nil
local panelKindEx = "entrada"

local L = {
	x = 176,
	y = 104,
	w = 1248,
	h = 692,
	close = { 1388, 112, 30, 30 },
	teamL = { 194, 176, 244, 528 },
	teamR = { 1162, 176, 244, 528 },
	joinL = { 204, 644, 224, 42 },
	joinR = { 1172, 644, 224, 42 },
	listY = 250,
	listH = 26,
	listo = { 500, 734, 600, 50 },
	map = { 448, 176, 704, 320 },
	mapPrev = { 458, 310, 50, 58 },
	mapNext = { 1092, 310, 50, 58 },
	modePrev = { 448, 540, 50, 44 },
	modeNext = { 1102, 540, 50, 44 },
	modeLabel = { 498, 540, 604, 44 },
	valPrev = { 448, 592, 50, 44 },
	valNext = { 1102, 592, 50, 44 },
	valLabel = { 498, 592, 604, 44 },
}

function PaintballExtras_getPlayLayout()
	return L
end

local function sc(v)
	return v * exX, nil
end

local function rect(t)
	return t[1] * exX, t[2] * exY, t[3] * exX, t[4] * exY
end

local function isMouseIn(x, y, w, h)
	if not isCursorShowing() then
		return false
	end
	local mx, my = getCursorPosition()
	if not mx then
		return false
	end
	mx, my = mx * exSx, my * exSy
	return mx >= x and mx <= x + w and my >= y and my <= y + h
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	for id, path in pairs(MAP_PHOTOS) do
		if fileExists(path) then
			mapTex[id] = dxCreateTexture(path, "argb", false, "clamp")
		end
	end
	if fileExists((PbRoot or "") .. "assets/images/hud/countdown.png") then
		countdownTex = dxCreateTexture((PbRoot or "") .. "assets/images/hud/countdown.png", "argb", true, "clamp")
	end
	if fileExists((PbRoot or "") .. "assets/images/fx/kill_icon.png") then
		killIconTex = dxCreateTexture((PbRoot or "") .. "assets/images/fx/kill_icon.png", "argb", true, "clamp")
	elseif fileExists((PbRoot or "") .. "assets/images/fx/splat.png") then
		killIconTex = dxCreateTexture((PbRoot or "") .. "assets/images/fx/splat.png", "argb", true, "clamp")
	end
end)

local function isHost()
	return mapaHostNombreEx and mapaHostNombreEx == getPlayerName(localPlayer)
end

local function canEdit()
	return panelAbiertoEx and not partidaIniciadaEx and panelKindEx ~= "ranking" and isHost()
end

local function roundRect(x, y, w, h, color, r)
	if dxDrawRoundedRectangle then
		dxDrawRoundedRectangle(x, y, w, h, color, r or 8)
		return
	end
	dxDrawRectangle(x, y, w, h, color)
end

function PaintballExtras_getModo()
	return modoJuego
end

function PaintballExtras_getPuntos()
	return puntosRojoUi, puntosAzulUi, puntosObjetivoUi
end

function PaintballExtras_getTab()
	return panelKindEx == "ranking" and "tops" or "jugar"
end

function PaintballExtras_hideLobbyBody()
	return panelAbiertoEx and panelKindEx == "ranking"
end

function PaintballExtras_setOpen(open, tab, kind)
	panelAbiertoEx = open == true
	if kind == "ranking" then
		panelKindEx = "ranking"
		rankingTab = rankingTab or "kills"
	elseif kind == "entrada" then
		panelKindEx = "entrada"
	end
	if not open then
		panelKindEx = "entrada"
	end
end

local function mapIndex()
	for i, mapa in ipairs(MAPAS_UI) do
		if mapa.id == mapaSeleccionadoEx then
			return i
		end
	end
	return 1
end

local function mapName()
	return MAPAS_UI[mapIndex()].name
end

local function cycleMap(dir)
	local i = mapIndex() + dir
	if i < 1 then
		i = #MAPAS_UI
	elseif i > #MAPAS_UI then
		i = 1
	end
	mapaSeleccionadoEx = MAPAS_UI[i].id
	triggerServerEvent("sistema-paintball:elegirMapa", resourceRoot, mapaSeleccionadoEx)
end

local function notifyExtras(msg)
	local res = getResourceFromName("crp_notify")
	if res and getResourceState(res) == "running" then
		triggerEvent("crp_notify:push", localPlayer, "warning", "Paintball", msg, { anchor = "left-center" })
		return
	end
	outputChatBox("[Paintball] " .. msg, 255, 210, 80, true)
end

local function hitAnyControl()
	local boxes = { L.mapPrev, L.mapNext, L.modePrev, L.modeNext, L.valPrev, L.valNext }
	for _, b in ipairs(boxes) do
		local x, y, w, h = rect(b)
		if isMouseIn(x, y, w, h) then
			return true
		end
	end
	return false
end

local function cycleMode(dir)
	if dir ~= 0 then
		modoJuego = (modoJuego == "elim") and "puntos" or "elim"
		triggerServerEvent("sistema-paintball:setSettings", resourceRoot, modoJuego, maxRondasUi, puntosObjetivoUi)
	end
end

local function drawArrow(x, y, w, h, label)
	local enabled = canEdit()
	local hover = enabled and isMouseIn(x, y, w, h)
	local bg = hover and tocolor(220, 40, 40, 240) or (enabled and tocolor(16, 16, 20, 230) or tocolor(16, 16, 20, 150))
	roundRect(x, y, w, h, bg, 8)
	dxDrawText(label, x, y, x + w, y + h, enabled and tocolor(255, 255, 255, 255) or tocolor(190, 190, 200, 160), 1, fontTitle, "center", "center")
end

local function getSpectBtnRect()
	local t = L.listo
	return (t[1] + 90) * exX, t[2] * exY, (t[3] - 180) * exX, t[4] * exY
end

function PaintballExtras_drawPanel()
	if not panelAbiertoEx then
		return
	end

	if panelKindEx == "ranking" then
		dxDrawText("RANKING PAINTBALL", L.x * exX, (L.y + 10) * exY, (L.x + L.w) * exX, (L.y + 52) * exY, tocolor(255, 255, 255, 255), 1, fontTitle, "center", "center")

		local gap = 24
		local inner = 36
		local colW = (L.w - inner * 2 - gap) / 2
		local cols = {
			{ x = L.x + inner, title = "TOP MUERTES", list = rankingKills, key = "kills" },
			{ x = L.x + inner + colW + gap, title = "TOP GANADAS", list = rankingWins, key = "wins" },
		}
		for _, col in ipairs(cols) do
			local cx, cy = col.x * exX, (L.y + 64) * exY
			local cw = colW * exX
			roundRect(cx, cy, cw, 500 * exY, tocolor(16, 18, 22, 230), 10)
			dxDrawText(col.title, cx, cy + 8 * exY, cx + cw, cy + 40 * exY, tocolor(255, 210, 80, 255), 1, fontUi, "center", "center")
			for i = 1, 8 do
				local row = col.list[i]
				local yy = cy + (48 + (i - 1) * 58) * exY
				local rh = 52 * exY
				local medal = ({ tocolor(255, 196, 70, 255), tocolor(200, 210, 220, 255), tocolor(210, 140, 70, 255) })[i] or tocolor(230, 230, 235, 255)
				roundRect(cx + 12 * exX, yy, cw - 24 * exX, rh, tocolor(22, 24, 30, 235), 8)
				local name = row and (row.name or "?"):gsub("_", " ") or "—"
				local val = row and tostring(col.key == "wins" and (row.wins or 0) or (row.kills or 0)) or ""
				dxDrawText(tostring(i), cx + 20 * exX, yy, cx + 70 * exX, yy + rh, medal, 1, fontTitle, "center", "center")
				dxDrawText(name, cx + 78 * exX, yy, cx + cw - 90 * exX, yy + rh, tocolor(240, 240, 245, 255), 1, fontUi, "left", "center")
				dxDrawText(val, cx + cw - 100 * exX, yy, cx + cw - 24 * exX, yy + rh, medal, 1, fontTitle, "right", "center")
			end
		end

		if partidaIniciadaEx then
			dxDrawText("Hay una partida en curso", L.x * exX, (L.listo[2] - 28) * exY, (L.x + L.w) * exX, (L.listo[2] - 4) * exY, tocolor(255, 210, 80, 255), 1, fontUi, "center", "center")
			local sx, sy, sw, sh = getSpectBtnRect()
			local hover = isMouseIn(sx, sy, sw, sh)
			roundRect(sx, sy, sw, sh, hover and tocolor(50, 160, 70, 240) or tocolor(30, 120, 50, 230), 8)
			dxDrawText("ESPECTEAR PARTIDA", sx, sy, sx + sw, sy + sh, tocolor(255, 255, 255, 255), 1, fontUi, "center", "center")
		end
		return
	end

	local hx, hy, hw, hh = rect(L.map)
	local tex = mapTex[mapaSeleccionadoEx]
	if tex then
		dxDrawImage(hx, hy, hw, hh, tex)
	else
		roundRect(hx, hy, hw, hh, tocolor(16, 18, 24, 230), 8)
	end
	dxDrawRectangle(hx, hy, hw, 2 * exY, tocolor(225, 29, 46, 160))
	dxDrawRectangle(hx, hy + hh - 2 * exY, hw, 2 * exY, tocolor(225, 29, 46, 160))
	dxDrawRectangle(hx, hy, 2 * exX, hh, tocolor(225, 29, 46, 160))
	dxDrawRectangle(hx + hw - 2 * exX, hy, 2 * exX, hh, tocolor(225, 29, 46, 160))
	dxDrawText(mapName(), hx, hy + hh + 6 * exY, hx + hw, hy + hh + 34 * exY, tocolor(255, 255, 255, 255), 1, fontTitle, "center", "center")

	if not isHost() and not partidaIniciadaEx then
		local hint = mapaHostNombreEx and ("Solo " .. mapaHostNombreEx:gsub("_", " ") .. " puede configurar") or "Marca LISTO primero para elegir mapa, modo y puntos"
		dxDrawText(hint, hx, (L.valLabel[2] + 48) * exY, hx + hw, (L.valLabel[2] + 72) * exY, tocolor(255, 210, 80, 230), 1, fontSmall, "center", "center")
	end

	local px, py, pw, ph = rect(L.mapPrev)
	local nx, ny, nw, nh = rect(L.mapNext)
	drawArrow(px, py, pw, ph, "<")
	drawArrow(nx, ny, nw, nh, ">")

	local mlx, mly, mlw, mlh = rect(L.modePrev)
	local mrx, mry, mrw, mrh = rect(L.modeNext)
	local mox, moy, mow, moh = rect(L.modeLabel)
	roundRect(mox, moy, mow, moh, tocolor(18, 18, 22, 220), 8)
	dxDrawText(modoJuego == "puntos" and "PUNTOS" or "ELIMINACIÓN", mox, moy, mox + mow, moy + moh, tocolor(255, 230, 140, 255), 1, fontUi, "center", "center")
	drawArrow(mlx, mly, mlw, mlh, "<")
	drawArrow(mrx, mry, mrw, mrh, ">")

	local vlx, vly, vlw, vlh = rect(L.valPrev)
	local vrx, vry, vrw, vrh = rect(L.valNext)
	local vox, voy, vow, voh = rect(L.valLabel)
	roundRect(vox, voy, vow, voh, tocolor(18, 18, 22, 220), 8)
	local txt = (modoJuego == "puntos") and ("PUNTOS PARA GANAR   " .. tostring(puntosObjetivoUi)) or ("RONDAS PARA GANAR   " .. tostring(maxRondasUi))
	dxDrawText(txt, vox, voy, vox + vow, voy + voh, tocolor(255, 255, 255, 255), 1, fontUi, "center", "center")
	drawArrow(vlx, vly, vlw, vlh, "<")
	drawArrow(vrx, vry, vrw, vrh, ">")
end

function PaintballExtras_click()
	if not panelAbiertoEx then
		return false
	end

	if panelKindEx == "ranking" then
		if partidaIniciadaEx then
			local sx, sy, sw, sh = getSpectBtnRect()
			if isMouseIn(sx, sy, sw, sh) then
				PaintballExtras_setOpen(false)
				triggerServerEvent("sistema-paintball:requestSpectMatch", resourceRoot)
				return true
			end
		end
		local x, y, w, h = L.x * exX, L.y * exY, L.w * exX, L.h * exY
		local cx, cy, cw, ch = rect(L.close)
		if isMouseIn(cx, cy, cw, ch) then
			return false
		end
		return isMouseIn(x, y, w, h)
	end

	if hitAnyControl() and not canEdit() then
		if not mapaHostNombreEx then
			notifyExtras("Marca LISTO primero para elegir mapa, modo y puntos.")
		else
			notifyExtras("Solo el primero en LISTO puede configurar mapa, modo y puntos.")
		end
		return true
	end

	if not canEdit() then
		return false
	end

	local px, py, pw, ph = rect(L.mapPrev)
	if isMouseIn(px, py, pw, ph) then
		cycleMap(-1)
		return true
	end
	local nx, ny, nw, nh = rect(L.mapNext)
	if isMouseIn(nx, ny, nw, nh) then
		cycleMap(1)
		return true
	end
	local mlx, mly, mlw, mlh = rect(L.modePrev)
	if isMouseIn(mlx, mly, mlw, mlh) then
		cycleMode(-1)
		return true
	end
	local mrx, mry, mrw, mrh = rect(L.modeNext)
	if isMouseIn(mrx, mry, mrw, mrh) then
		cycleMode(1)
		return true
	end
	local vlx, vly, vlw, vlh = rect(L.valPrev)
	if isMouseIn(vlx, vly, vlw, vlh) then
		triggerServerEvent("sistema-paintball:stepSetting", resourceRoot, -1)
		return true
	end
	local vrx, vry, vrw, vrh = rect(L.valNext)
	if isMouseIn(vrx, vry, vrw, vrh) then
		triggerServerEvent("sistema-paintball:stepSetting", resourceRoot, 1)
		return true
	end
	return false
end

function PaintballExtras_drawOverlays()
	local now = getTickCount()
	if countdown.active then
		local progress = (now - countdown.t0) / 4000
		if progress >= 1 then
			countdown.active = false
		else
			local count = interpolateBetween(4, 0, 0, 0, 0, 0, progress, "Linear")
			local n = math.floor(count)
			if n >= 4 then
				n = 3
			end
			local isGo = n <= 0
			local label = isGo and "GO" or tostring(n)
			local size = 140 * countScale
			local cx = (exSx - size) / 2
			local cy = (exSy - size) / 2
			local tint = isGo and tocolor(121, 139, 104, 204) or tocolor(193, 164, 64, 204)
			if countdownTex then
				dxDrawImage(cx, cy, size, size, countdownTex, 0, 0, 0, tint, true)
			else
				if dxDrawCircle then
					pcall(dxDrawCircle, exSx / 2, exSy / 2, size / 2, 0, 360, tint, tint, 48)
				else
					dxDrawRectangle(cx, cy, size, size, tint, true)
				end
			end
			dxDrawText(label, cx, cy, cx + size, cy + size - (10 * countScale), tocolor(255, 255, 255, 204), 1, fontCount, "center", "center", false, false, true)
		end
	end

	local y0 = exSy * 0.58
	local lineH = 20 * exY
	local iconSize = 22 * exY
	local gap = 6 * exX
	for i = #killFeed, 1, -1 do
		local row = killFeed[i]
		if now > row.expire then
			table.remove(killFeed, i)
		else
			local textW = dxGetTextWidth(row.text, 1, fontFeed) or 0
			local totalW = textW + ((killIconTex and (iconSize + gap)) or 0)
			local x0 = (exSx - totalW) / 2
			local yy = y0 + (i - 1) * lineH
			if killIconTex then
				dxDrawImage(x0, yy + (lineH - iconSize) / 2, iconSize, iconSize, killIconTex, 0, 0, 0, tocolor(255, 220, 50, 255), true)
				x0 = x0 + iconSize + gap
			end
			dxDrawText(row.text, x0, yy, x0 + textW, yy + lineH, tocolor(255, 220, 50, 255), 1, fontFeed, "left", "center", false, false, true)
		end
	end
end

addEvent("sistema-paintball:syncSettings", true)
addEventHandler("sistema-paintball:syncSettings", root, function(payload)
	if type(payload) ~= "table" then
		return
	end
	modoJuego = payload.modo or modoJuego
	maxRondasUi = tonumber(payload.maxRondas) or maxRondasUi
	puntosObjetivoUi = tonumber(payload.puntosObjetivo) or puntosObjetivoUi
	puntosRojoUi = tonumber(payload.puntosRojo) or puntosRojoUi
	puntosAzulUi = tonumber(payload.puntosAzul) or puntosAzulUi
	if payload.partidaIniciada ~= nil then
		partidaIniciadaEx = payload.partidaIniciada == true
	end
	if type(payload.mapa) == "string" then
		mapaSeleccionadoEx = payload.mapa
	end
	if payload.host ~= nil then
		mapaHostNombreEx = payload.host
	end
	if type(payload.rankingWins) == "table" then
		rankingWins = payload.rankingWins
	end
	if type(payload.rankingKills) == "table" then
		rankingKills = payload.rankingKills
	end
end)

addEvent("sistema-paintball:killfeed", true)
addEventHandler("sistema-paintball:killfeed", root, function(killerName, victimName)
	killerName = tostring(killerName or "Alguien"):gsub("_", " ")
	victimName = tostring(victimName or "Alguien"):gsub("_", " ")
	killFeed[#killFeed + 1] = {
		text = killerName .. " ha eliminado a " .. victimName,
		expire = getTickCount() + 4500,
	}
	while #killFeed > 5 do
		table.remove(killFeed, 1)
	end
end)

addEvent("sistema-paintball:countdown", true)
addEventHandler("sistema-paintball:countdown", root, function()
	countdown.active = true
	countdown.t0 = getTickCount()
end)

addEvent("sistema-paintball:ranking", true)
addEventHandler("sistema-paintball:ranking", root, function(wins, kills)
	rankingWins = type(wins) == "table" and wins or {}
	rankingKills = type(kills) == "table" and kills or {}
end)

addEvent("sistema-paintball:abrirPanel", true)
addEvent("sistema-paintball:iniciarPartida", true)
addEvent("sistema-paintball:finalizarPartida", true)
addEvent("sistema-paintball:actualizar", true)

addEventHandler("sistema-paintball:abrirPanel", root, function(inProgress, kind)
	PaintballExtras_setOpen(true, nil, kind == "ranking" and "ranking" or "entrada")
	if inProgress == true then
		partidaIniciadaEx = true
	end
	if kind == "ranking" then
		triggerServerEvent("sistema-paintball:requestRanking", resourceRoot)
	end
end)

addEventHandler("sistema-paintball:iniciarPartida", root, function()
	partidaIniciadaEx = true
	PaintballExtras_setOpen(false)
end)

addEventHandler("sistema-paintball:finalizarPartida", root, function()
	partidaIniciadaEx = false
	PaintballExtras_setOpen(false)
	countdown.active = false
	puntosRojoUi, puntosAzulUi = 0, 0
end)

addEventHandler("sistema-paintball:actualizar", root, function(_, _, _, mapaId, hostNombre)
	if type(mapaId) == "string" and mapaId ~= "" then
		mapaSeleccionadoEx = mapaId
	end
	mapaHostNombreEx = (type(hostNombre) == "string" and hostNombre ~= "") and hostNombre or nil
end)

local extrasRenderOn = false
local function extrasRender()
	if panelAbiertoEx then
		PaintballExtras_drawPanel()
	end
	PaintballExtras_drawOverlays()
end

local function extrasNeedDraw()
	if panelAbiertoEx then
		return true
	end
	if countdown.active then
		return true
	end
	if killFeed and #killFeed > 0 then
		return true
	end
	if partidaIniciadaEx then
		return true
	end
	return false
end

local function syncExtrasRender()
	local need = extrasNeedDraw()
	if need and not extrasRenderOn then
		addEventHandler("onClientRender", root, extrasRender, true, "low")
		extrasRenderOn = true
	elseif not need and extrasRenderOn then
		removeEventHandler("onClientRender", root, extrasRender)
		extrasRenderOn = false
	end
end

setTimer(syncExtrasRender, 300, 0)

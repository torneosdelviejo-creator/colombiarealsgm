local sx, sy = guiGetScreenSize()
local jugadoresRojo = {}
local jugadoresAzul = {}
local x, y = sx / 1600, sy / 900

local RES = ":" .. getResourceName(getThisResource()) .. "/" .. (PbRoot or "")
local PATH = {
	font = (PbRoot or "") .. "assets/fonts/sfprodisplay-bold.ttf",
	ui = (PbRoot or "") .. "assets/ui/",
	panel = RES .. "assets/images/panel/",
	hud = RES .. "assets/images/hud/",
	shop = (PbRoot or "") .. "assets/images/shop/",
	models = {
		skins = (PbRoot or "") .. "assets/models/skins/",
		weapons = (PbRoot or "") .. "assets/models/weapons/",
	},
	sounds = (PbRoot or "") .. "assets/sounds/",
}

local sfBold = dxCreateFont(PATH.font, math.max(16 * y, 13))
local sfBold3 = dxCreateFont(PATH.font, math.max(15 * y, 13))
local sfBold1 = dxCreateFont(PATH.font, math.max(16 * y, 13))
local sfBold2 = dxCreateFont(PATH.font, math.max(22 * y, 16))
local panelAbierto = false
local equipoSeleccionado = false -- "rojo", "azul" o false
local partidaIniciada = false
local tiempoRestante = 0
local jugadoresListos = {}
local contadorInicioActivo = false
local yoListo = false
local mapaSeleccionado = "pvp"
local mapaHostNombre = nil
local MAPAS_UI = {
	{ id = "pvp", name = "Campo PVP", color = { 70, 170, 90 } },
	{ id = "rushland", name = "Rushland", color = { 70, 140, 210 } },
	{ id = "arena", name = "Arena", color = { 210, 140, 50 } },
}
local rondaActual = 1
local victoriasRojo = 0
local victoriasAzul = 0
local vivosRojo = 0
local vivosAzul = 0
local killsJugador = 0
local modelosPaintballCargados = false
local SKIN_ROJO_ID = 14
local SKIN_AZUL_ID = 16
local spectPlayers = {}
local spectIndex = 1
local spectActivo = false
local spectTargetName = nil
local spectCurrentTarget = nil
local spectCamSlot = 1
local spectInputBlockUntil = 0
local tiendaAbierta = false
local panelBtnTextures = {}
local markerEntrada = nil
local markerRanking = nil
local ensureEntradaMarkerAttached

local PAINTBALL_NOTIFY_EXTRA = { anchor = "left-center" }

local syncPaintballRender
local syncSpectPreRender

local function syncPaintballUiBlockState()
	setElementData(localPlayer, "paintball:uiOpen", panelAbierto == true or tiendaAbierta == true, false)
	if syncPaintballRender then
		syncPaintballRender()
	end
	if syncSpectPreRender then
		syncSpectPreRender()
	end
end

local function paintballNotify(notifyType, message, title)
	title = title or "Paintball"
	notifyType = tostring(notifyType or "info"):lower()
	message = tostring(message or "")
	local res = getResourceFromName("crp_notify")
	if res and getResourceState(res) == "running" then
		triggerEvent("crp_notify:push", localPlayer, notifyType, title, message, PAINTBALL_NOTIFY_EXTRA)
		return
	end
	outputChatBox("[" .. title .. "] " .. message, 255, 255, 255, true)
end

local function canRestorePaintballGameplayUi()
	local cid = tonumber(getElementData(localPlayer, "characterID")) or 0
	if cid <= 0 then
		return false
	end
	if getElementData(localPlayer, "selector:visible") == true then
		return false
	end
	if getElementData(localPlayer, "login:visible") == true then
		return false
	end
	if getElementData(localPlayer, "crp:blockGameplayHud") == true then
		return false
	end
	return true
end

local function restorePaintballGameplayUi()
	if not canRestorePaintballGameplayUi() then
		return
	end

	pcall(function()
		if exports.crp_hud_pro and exports.crp_hud_pro.setHudProVisible then
			exports.crp_hud_pro:setHudProVisible(true)
		else
			triggerEvent("hudPro:setVisible", root, true)
		end
	end)

	pcall(function()
		triggerEvent("hudavanzado:setVisible", root, true)
	end)

	pcall(function()
		local radarHudPro = getResourceFromName("RadarHudPro")
		if radarHudPro and getResourceState(radarHudPro) == "running" then
			setPlayerHudComponentVisible("radar", false)
			triggerEvent("RadarHudPro:loadUserSettings", localPlayer)
		else
			setPlayerHudComponentVisible("radar", true)
			triggerEvent("radar:activar", root)
		end
	end)

	pcall(function()
		if exports.crp_options_default and exports.crp_options_default.applyNativeHudDefaults then
			exports.crp_options_default:applyNativeHudDefaults()
		end
	end)
end

local function scheduleRestorePaintballGameplayUi(delayMs)
	setTimer(restorePaintballGameplayUi, delayMs or 150, 1)
end

local PAINTBALL_FALL_BLOCK = "crack"
local PAINTBALL_FALL_ANIM = "crckidle4"

local function mantenerAnimacionCaidaLocal()
	if getElementData(localPlayer, "paintballEnSpect") == true then
		return
	end
	if getElementData(localPlayer, "jugando") ~= true then
		return
	end
	if getElementData(localPlayer, "paintballCaido") ~= true then
		return
	end

	local block, anim = getPedAnimation(localPlayer)
	if block ~= PAINTBALL_FALL_BLOCK or anim ~= PAINTBALL_FALL_ANIM then
		setPedAnimation(localPlayer, PAINTBALL_FALL_BLOCK, PAINTBALL_FALL_ANIM, -1, true, false, false, true)
	end
end

local function aplicarCaidaPaintballLocal()
	if getElementData(localPlayer, "paintballEnSpect") == true then
		return
	end

	mantenerAnimacionCaidaLocal()
	setElementFrozen(localPlayer, true)
	if partidaIniciada and getElementData(localPlayer, "jugando") == true then
		showCursor(true)
	end
end

local function resolverJugadorPorNombre(nombre)
	if type(nombre) ~= "string" or nombre == "" then
		return nil
	end

	local player = getPlayerFromName(nombre)
	if isElement(player) then
		return player
	end

	for _, plr in ipairs(getElementsByType("player")) do
		if getPlayerName(plr) == nombre then
			return plr
		end
	end

	return nil
end

local function resolverListaSpectPorNombres(names)
	local lista = {}
	for _, name in ipairs(type(names) == "table" and names or {}) do
		local p = resolverJugadorPorNombre(name)
		if isElement(p) and p ~= localPlayer then
			table.insert(lista, p)
		end
	end
	return lista
end

local function esCompaneroEspectable(target)
	return isElement(target) and target ~= localPlayer
end

local function refrescarListaSpect()
	local filtered = {}
	for _, p in ipairs(spectPlayers) do
		if esCompaneroEspectable(p) then
			table.insert(filtered, p)
		end
	end
	spectPlayers = filtered

	if #spectPlayers == 0 then
		return false
	end

	if spectIndex > #spectPlayers or not esCompaneroEspectable(spectPlayers[spectIndex]) then
		spectIndex = 1
	end

	return true
end

local function estaEnModoSpectPaintball()
	if getElementData(localPlayer, "paintballLobbySpect") == true then
		return true
	end
	return getElementData(localPlayer, "jugando") == true
		and getElementData(localPlayer, "paintballCaido") == true
end

local function usaSpectAjeno()
	return getElementData(localPlayer, "spec") == true
		or type(getElementData(localPlayer, "inSpec")) == "string"
end

local SPECT_CAM_DIST = 2.35
local SPECT_CAM_HEIGHT = 0.62
local SPECT_LOOK_HEIGHT = 0.58
local SPECT_CAM_SPREAD = 28

local function limpiarEstadoSpectLocal()
	spectTargetName = nil
	spectCurrentTarget = nil
end

local function actualizarEstadoSpectLocal(targetName)
	if type(targetName) ~= "string" or targetName == "" then
		limpiarEstadoSpectLocal()
		return false
	end

	spectTargetName = targetName
	spectCurrentTarget = resolverJugadorPorNombre(targetName)
	spectActivo = isElement(spectCurrentTarget)

	if spectActivo and partidaIniciada then
		showCursor(true)
	end

	return spectActivo
end

local function obtenerTargetSpectActual()
	if isElement(spectCurrentTarget) then
		return spectCurrentTarget
	end

	if spectTargetName then
		local target = resolverJugadorPorNombre(spectTargetName)
		if isElement(target) then
			spectCurrentTarget = target
			return target
		end
	end

	if refrescarListaSpect() and spectPlayers[spectIndex] then
		spectCurrentTarget = spectPlayers[spectIndex]
		spectTargetName = getPlayerName(spectPlayers[spectIndex])
		return spectPlayers[spectIndex]
	end

	return nil
end

local function actualizarCamaraSpectPaintball()
	if getElementData(localPlayer, "paintballEnSpect") ~= true then
		return
	end

	local target = obtenerTargetSpectActual()
	if not isElement(target) then
		return
	end

	local tx, ty, tz = getElementPosition(target)
	local rot = getPedRotation(target)
	local slot = math.max(0, (tonumber(spectCamSlot) or 1) - 1)
	local rad = math.rad(rot + slot * SPECT_CAM_SPREAD)
	local sinA, cosA = math.sin(rad), math.cos(rad)

	local camX = tx + sinA * SPECT_CAM_DIST
	local camY = ty - cosA * SPECT_CAM_DIST
	local camZ = tz + SPECT_CAM_HEIGHT

	setCameraMatrix(camX, camY, camZ, tx, ty, tz + SPECT_LOOK_HEIGHT)
end

local function sincronizarSpectLocal(names, index, targetName, camSlot, notifyStart)
	if not estaEnModoSpectPaintball() then
		return false
	end

	spectCamSlot = tonumber(camSlot) or spectCamSlot or 1
	spectPlayers = resolverListaSpectPorNombres(names)
	spectIndex = tonumber(index) or 1
	spectActivo = #spectPlayers > 0

	if spectIndex < 1 or spectIndex > math.max(#spectPlayers, 1) then
		spectIndex = 1
	end

	local applied = actualizarEstadoSpectLocal(targetName)
	if not applied and spectPlayers[spectIndex] then
		applied = actualizarEstadoSpectLocal(getPlayerName(spectPlayers[spectIndex]))
	end

	if notifyStart and applied then
		local target = spectCurrentTarget
		local hint = #spectPlayers > 1 and " Usa ← →, ESPACIO o clic para cambiar compañero." or ""
		paintballNotify(
			"info",
			"Especteando a " .. (isElement(target) and getPlayerName(target):gsub("_", " ") or "...") .. "." .. hint,
			"Spect"
		)
	end

	return applied
end

local function aplicarSpectIndice(newIndex)
	if getElementData(localPlayer, "paintballCaido") ~= true then
		return
	end
	if getTickCount() < spectInputBlockUntil then
		return
	end
	if #spectPlayers <= 1 then
		triggerServerEvent("sistema-paintball:requestAutoSpect", resourceRoot)
		return
	end

	if newIndex < 1 then
		newIndex = #spectPlayers
	elseif newIndex > #spectPlayers then
		newIndex = 1
	end

	local target = spectPlayers[newIndex]
	if not esCompaneroEspectable(target) then
		if not refrescarListaSpect() then
			triggerServerEvent("sistema-paintball:requestAutoSpect", resourceRoot)
		end
		return
	end

	spectIndex = newIndex
	spectInputBlockUntil = getTickCount() + 400
	triggerServerEvent("sistema-paintball:iniciarSpectServer", resourceRoot, target)
end

local function restaurarVisibilidadPaintballLocal()
	spectActivo = false
	spectPlayers = {}
	spectIndex = 1
	limpiarEstadoSpectLocal()
	if not usaSpectAjeno() then
		setCameraTarget(localPlayer)
		showCursor(false)
	end
end

local function spectSiguiente()
	aplicarSpectIndice(spectIndex + 1)
end

local function spectAnterior()
	aplicarSpectIndice(spectIndex - 1)
end

local function puedeUsarSpectInput()
	if panelAbierto or tiendaAbierta then
		return false
	end
	if getElementData(localPlayer, "paintballLobbySpect") == true then
		return true
	end
	return getElementData(localPlayer, "paintballCaido") == true
end

local PANEL_BTN = {
	rojo = { x = 278, y = 638, w = 208, h = 38, label = "UNIRSE ROJO" },
	azul = { x = 1114, y = 638, w = 208, h = 38, label = "UNIRSE AZUL" },
	cerrar = { x = 1316, y = 128, w = 26, h = 26 },
}

local PANEL_READY = {
	cardX = 500,
	cardY = 686,
	cardW = 600,
	cardH = 90,
	titleOffY = 0,
	subtitleOffY = 22,
	countdownOffY = 22,
	btnOffY = 54,
	btnW = 600,
	btnH = 50,
	listStartY = 250,
	listLineH = 26,
}

local crownTexClient = nil

local function soyMapaHost()
	return mapaHostNombre and mapaHostNombre == getPlayerName(localPlayer)
end

local function getMapaCardRect(index)
	local count = #MAPAS_UI
	local cardW, cardH, gap = 152 * x, 72 * y, 10 * x
	local totalW = count * cardW + (count - 1) * gap
	local startX = (sx - totalW) / 2
	local y0 = 728 * y
	return startX + (index - 1) * (cardW + gap), y0, cardW, cardH
end

local PANEL_BTN_SVGS = {
	btn_unirse_rojo = { PATH.ui .. "btn_unirse_rojo.svg", 274, 74 },
	btn_unirse_rojo_hover = { PATH.ui .. "btn_unirse_rojo_hover.svg", 274, 74 },
	btn_unirse_rojo_disabled = { PATH.ui .. "btn_unirse_rojo_disabled.svg", 274, 74 },
	btn_unirse_azul = { PATH.ui .. "btn_unirse_azul.svg", 274, 74 },
	btn_unirse_azul_hover = { PATH.ui .. "btn_unirse_azul_hover.svg", 274, 74 },
	btn_unirse_azul_disabled = { PATH.ui .. "btn_unirse_azul_disabled.svg", 274, 74 },
	btn_cerrar = { PATH.ui .. "btn_cerrar.svg", 64, 64 },
	btn_cerrar_hover = { PATH.ui .. "btn_cerrar_hover.svg", 64, 64 },
	btn_listo = { PATH.ui .. "btn_listo.svg", 560, 80 },
	btn_listo_hover = { PATH.ui .. "btn_listo_hover.svg", 560, 80 },
	btn_listo_disabled = { PATH.ui .. "btn_listo_disabled.svg", 560, 80 },
	btn_listo_ready = { PATH.ui .. "btn_listo_ready.svg", 560, 80 },
	btn_listo_ready_hover = { PATH.ui .. "btn_listo_ready_hover.svg", 560, 80 },
	btn_salir = { PATH.ui .. "btn_salir.svg", 520, 80 },
	btn_salir_hover = { PATH.ui .. "btn_salir_hover.svg", 520, 80 },
}

local MATCH_SALIR_BTN = { x = 1450, y = 848, w = 130, h = 36, label = "SALIR" }

local function estaEnPartidaPaintball()
	return (partidaIniciada and getElementData(localPlayer, "jugando") == true)
		or getElementData(localPlayer, "paintballLobbySpect") == true
end

local function getMatchSalirBtnRect()
	local btn = MATCH_SALIR_BTN
	return btn.x * x, btn.y * y, btn.w * x, btn.h * y
end

local function salirPartidaPaintball()
	if not estaEnPartidaPaintball() then
		return
	end
	triggerServerEvent("sistema-paintball:requestSalir", resourceRoot)
end

local function isMouseInPosition(xPos, yPos, width, height)
	if not isCursorShowing() then
		return false
	end

	local mx, my = getCursorPosition()
	if not mx then
		return false
	end

	mx = mx * sx
	my = my * sy

	return mx >= xPos and mx <= xPos + width and my >= yPos and my <= yPos + height
end

local function drawMatchSalirButton()
	local bx, by, bw, bh = getMatchSalirBtnRect()
	local hover = isMouseInPosition(bx, by, bw, bh)
	local texKey = hover and "btn_salir_hover" or "btn_salir"
	local tex = panelBtnTextures[texKey]

	if tex then
		dxDrawImage(bx, by, bw, bh, tex, 0, 0, 0, tocolor(255, 255, 255, 255))
	end

	local label = MATCH_SALIR_BTN.label
	if getElementData(localPlayer, "paintballCaido") ~= true then
		label = "SALIR (F10)"
	end

	dxDrawText(
		label,
		bx,
		by,
		bx + bw,
		by + bh,
		tocolor(255, 255, 255, 255),
		0.82 * y,
		sfBold1,
		"center",
		"center"
	)
end

local function manejarClickMatchPaintball(button, state)
	if button ~= "left" or state ~= "down" then
		return false
	end
	if not estaEnPartidaPaintball() then
		return false
	end

	local bx, by, bw, bh = getMatchSalirBtnRect()
	if isMouseInPosition(bx, by, bw, bh) then
		salirPartidaPaintball()
		return true
	end

	return false
end

local function readResourceFile(relPath)
	local path = ":" .. getResourceName(getThisResource()) .. "/" .. relPath
	if not fileExists(path) then
		return nil
	end
	local fh = fileOpen(path, true)
	if not fh then
		return nil
	end
	local size = fileGetSize(fh)
	if not size or size < 1 then
		fileClose(fh)
		return nil
	end
	local data = fileRead(fh, size)
	fileClose(fh)
	return data
end

local function loadPanelBtnTextures()
	for key, tex in pairs(panelBtnTextures) do
		if isElement(tex) then
			destroyElement(tex)
		end
		panelBtnTextures[key] = nil
	end

	for name, info in pairs(PANEL_BTN_SVGS) do
		local raw = readResourceFile(info[1])
		if raw and raw ~= "" then
			local tex = svgCreate(info[2], info[3], raw)
			if tex and isElement(tex) then
				panelBtnTextures[name] = tex
			end
		end
	end
end

local function unloadPanelBtnTextures()
	for key, tex in pairs(panelBtnTextures) do
		if isElement(tex) then
			destroyElement(tex)
		end
		panelBtnTextures[key] = nil
	end
end

local function getPanelBtnRect(btnKey)
	if PaintballExtras_getPlayLayout then
		local lay = PaintballExtras_getPlayLayout()
		if btnKey == "cerrar" then
			local t = lay.close
			return t[1] * x, t[2] * y, t[3] * x, t[4] * y
		end
		if btnKey == "rojo" then
			local t = lay.joinL
			return t[1] * x, t[2] * y, t[3] * x, t[4] * y
		end
		if btnKey == "azul" then
			local t = lay.joinR
			return t[1] * x, t[2] * y, t[3] * x, t[4] * y
		end
	end
	local btn = PANEL_BTN[btnKey]
	return btn.x * x, btn.y * y, btn.w * x, btn.h * y
end

local function getMiEquipoEnCola()
	local nombre = getPlayerName(localPlayer)
	for _, n in ipairs(jugadoresRojo) do
		if n == nombre then
			return "ROJO"
		end
	end
	for _, n in ipairs(jugadoresAzul) do
		if n == nombre then
			return "AZUL"
		end
	end
	return false
end

local TEAM_MARKER_COLOR = {
	ROJO = { 255, 72, 72 },
	AZUL = { 72, 152, 255 },
}

local function obtenerNombresMiEquipoPartida()
	local miEquipo = getMiEquipoEnCola()
	if miEquipo == "ROJO" then
		return jugadoresRojo, miEquipo
	end
	if miEquipo == "AZUL" then
		return jugadoresAzul, miEquipo
	end
	return nil, nil
end

local function esCompaneroVivoVisible(player, miNombre, miDim, miInt)
	if not isElement(player) or player == localPlayer then
		return false
	end
	if getPlayerName(player) == miNombre then
		return false
	end
	if getElementData(player, "jugando") ~= true then
		return false
	end
	if getElementData(player, "paintballCaido") == true then
		return false
	end
	if getElementDimension(player) ~= miDim or getElementInterior(player) ~= miInt then
		return false
	end
	return true
end

local function getEquipoJugadorLobby()
	local equipo = getMiEquipoEnCola()
	if equipo then
		return equipo
	end
	return equipoSeleccionado or false
end

local function syncEquipoSeleccionado(equipos)
	if type(equipos) ~= "table" then
		equipoSeleccionado = false
		return
	end
	local nombre = getPlayerName(localPlayer)
	if type(equipos.rojo) == "table" and equipos.rojo[nombre] then
		equipoSeleccionado = "ROJO"
	elseif type(equipos.azul) == "table" and equipos.azul[nombre] then
		equipoSeleccionado = "AZUL"
	else
		equipoSeleccionado = false
	end
end

local function isPanelBtnEnabled(btnKey)
	if partidaIniciada then
		return false
	end
	local equipo = getEquipoJugadorLobby()
	if btnKey == "rojo" then
		return equipo ~= "ROJO"
	end
	if btnKey == "azul" then
		return equipo ~= "AZUL"
	end
	return false
end

local function drawPanelJoinButton(btnKey, texNormal, texHover, texDisabled)
	local bx, by, bw, bh = getPanelBtnRect(btnKey)
	local btn = PANEL_BTN[btnKey]
	local enabled = isPanelBtnEnabled(btnKey)
	local hover = enabled and isMouseInPosition(bx, by, bw, bh)
	local texKey = texDisabled

	if enabled then
		texKey = hover and texHover or texNormal
	end

	local tex = panelBtnTextures[texKey]
	if tex then
		dxDrawImage(bx, by, bw, bh, tex, 0, 0, 0, tocolor(255, 255, 255, enabled and 255 or 190))
	end

	dxDrawText(
		btn.label,
		bx, by, bx + bw, by + bh,
		tocolor(255, 255, 255, enabled and 255 or 160),
		1,
		sfBold1,
		"center",
		"center"
	)
end

local function drawPanelCloseButton()
	local bx, by, bw, bh = getPanelBtnRect("cerrar")
	local hover = isMouseInPosition(bx, by, bw, bh)
	local texKey = hover and "btn_cerrar_hover" or "btn_cerrar"
	local tex = panelBtnTextures[texKey]

	if tex then
		dxDrawImage(bx, by, bw, bh, tex)
	end
end

local function isListoBtnEnabled()
	return getEquipoJugadorLobby() ~= false and not contadorInicioActivo and not partidaIniciada
end

local function getListoBtnRect()
	if PaintballExtras_getPlayLayout then
		local t = PaintballExtras_getPlayLayout().listo
		return t[1] * x, t[2] * y, t[3] * x, t[4] * y
	end
	local cardX = PANEL_READY.cardX
	local cardY = PANEL_READY.cardY
	local cardW = PANEL_READY.cardW
	local btnW = PANEL_READY.btnW
	local btnH = PANEL_READY.btnH
	local btnX = cardX + (cardW - btnW) / 2
	local btnY = cardY + PANEL_READY.btnOffY
	return btnX * x, btnY * y, btnW * x, btnH * y
end

local function getReadySubtitle()
	if contadorInicioActivo then
		return nil
	end
	local equipo = getEquipoJugadorLobby()
	if not equipo then
		return "Selecciona un equipo y marca LISTO para continuar"
	end
	return "Mínimo 1 jugador por equipo · Tu equipo: " .. equipo
end

local function drawPanelListoButton()
	local bx, by, bw, bh = getListoBtnRect()
	local enabled = isListoBtnEnabled()
	local hover = enabled and isMouseInPosition(bx, by, bw, bh)
	local label
	local texKey

	if contadorInicioActivo then
		label = "INICIANDO..."
		texKey = "btn_listo_disabled"
	elseif not getEquipoJugadorLobby() then
		label = "ÚNETE A UN EQUIPO"
		texKey = "btn_listo_disabled"
	elseif yoListo then
		label = "LISTO ✓"
		texKey = hover and "btn_listo_ready_hover" or "btn_listo_ready"
	elseif enabled then
		label = "MARCAR LISTO"
		texKey = hover and "btn_listo_hover" or "btn_listo"
	else
		label = "MARCAR LISTO"
		texKey = "btn_listo_disabled"
	end

	local tex = panelBtnTextures[texKey]
	if tex then
		dxDrawImage(bx, by, bw, bh, tex, 0, 0, 0, tocolor(255, 255, 255, 255))
	end

	dxDrawText(
		label,
		bx,
		by,
		bx + bw,
		by + bh,
		tocolor(255, 255, 255, enabled and 255 or 210),
		1,
		sfBold1,
		"center",
		"center"
	)
end

local function drawPanelReadySection()
	local bx, by, bw, bh = getListoBtnRect()
	local textLeft = bx
	local textRight = bx + bw
	local titleY = by - 52 * y
	local subtitleY = by - 28 * y
	local countdownY = by - 28 * y

	if contadorInicioActivo and tiempoRestante > 0 then
		dxDrawText(
			"Iniciando partida en",
			textLeft,
			titleY,
			textRight,
			titleY + 22 * y,
			tocolor(235, 235, 235, 255),
			1,
			sfBold,
			"center",
			"center"
		)

		dxDrawText(
			tostring(tiempoRestante) .. " s",
			textLeft,
			countdownY,
			textRight,
			countdownY + 24 * y,
			tocolor(110, 230, 130, 255),
			1,
			sfBold2,
			"center",
			"center"
		)
	else
		dxDrawText(
			"Todos deben marcar LISTO",
			textLeft,
			titleY,
			textRight,
			titleY + 22 * y,
			tocolor(245, 245, 245, 255),
			1,
			sfBold,
			"center",
			"center"
		)

		local subtitle = getReadySubtitle()
		if subtitle then
			dxDrawText(
				subtitle,
				textLeft + 12 * x,
				subtitleY,
				textRight - 12 * x,
				subtitleY + 22 * y,
				tocolor(175, 180, 190, 255),
				1,
				sfBold3,
				"center",
				"center",
				true
			)
		end
	end

	if not (contadorInicioActivo and tiempoRestante > 0) then
		drawPanelListoButton()
	end
end

local function getMapaNombre(id)
	for _, mapa in ipairs(MAPAS_UI) do
		if mapa.id == id then
			return mapa.name
		end
	end
	return "Campo PVP"
end

local function drawMapPicker()
end

local function marcarListoPaintball()
	if not isListoBtnEnabled() then
		if not getEquipoJugadorLobby() then
			paintballNotify("warning", "Primero únete a un equipo.")
		elseif contadorInicioActivo then
			paintballNotify("info", "La partida ya está por iniciar.")
		end
		return
	end

	triggerServerEvent("sistema-paintball:marcarListo", resourceRoot)
end

local function unirseEquipoPaintball(equipo)
	equipoSeleccionado = equipo
	yoListo = false
	cargarModelosPaintball()

	triggerServerEvent("sistema-paintball:unirseEquipo", resourceRoot, equipo)

	if equipo == "ROJO" then
		paintballNotify("error", "Te uniste al equipo ROJO.")
	else
		paintballNotify("info", "Te uniste al equipo AZUL.")
	end
end

local function cerrarPanelPaintball()
	panelAbierto = false
	syncPaintballUiBlockState()
	showCursor(false)
	triggerServerEvent("sistema-paintball:salir", resourceRoot)
	equipoSeleccionado = false
	yoListo = false
	contadorInicioActivo = false
	if PaintballExtras_setOpen then
		PaintballExtras_setOpen(false)
	end
	paintballNotify("warning", "Saliste de la cola de Paintball.")
	scheduleRestorePaintballGameplayUi(150)
	if ensureEntradaMarkerAttached then
		setTimer(ensureEntradaMarkerAttached, 300, 1)
	end
end

local function manejarClickPanelPaintball(button, state)
	if not panelAbierto or button ~= "left" or state ~= "down" then
		return
	end

	if PaintballExtras_click and PaintballExtras_click() then
		return
	end

	local cx, cy, cw, ch = getPanelBtnRect("cerrar")
	if isMouseInPosition(cx, cy, cw, ch) then
		cerrarPanelPaintball()
		return
	end

	if isPanelBtnEnabled("rojo") then
		local bx, by, bw, bh = getPanelBtnRect("rojo")
		if isMouseInPosition(bx, by, bw, bh) then
			unirseEquipoPaintball("ROJO")
			return
		end
	end

	if isPanelBtnEnabled("azul") then
		local bx, by, bw, bh = getPanelBtnRect("azul")
		if isMouseInPosition(bx, by, bw, bh) then
			unirseEquipoPaintball("AZUL")
			return
		end
	end

	if isListoBtnEnabled() then
		local bx, by, bw, bh = getListoBtnRect()
		if isMouseInPosition(bx, by, bw, bh) then
			marcarListoPaintball()
			return
		end
	end

	if getEquipoJugadorLobby() and soyMapaHost() and not partidaIniciada then
		return
	end
end

addEvent("sistema-paintball:abrirTienda", true)
addEventHandler("sistema-paintball:abrirTienda", root,
function()

    tiendaAbierta = true
    syncPaintballUiBlockState()
    showCursor(true)

end)


addEvent("sistema-paintball:iniciarSpect", true)
addEventHandler("sistema-paintball:iniciarSpect", root, function(names, index, targetName, camSlot)
	panelAbierto = false
	syncPaintballUiBlockState()
	if getElementData(localPlayer, "jugando") ~= true then
		setElementData(localPlayer, "paintballLobbySpect", true, false)
		partidaIniciada = true
	end
	if not estaEnModoSpectPaintball() then
		return
	end
	sincronizarSpectLocal(names, index, targetName, camSlot, true)
end)

addEvent("sistema-paintball:syncSpect", true)
addEventHandler("sistema-paintball:syncSpect", root, function(names, index, targetName, camSlot)
	if not estaEnModoSpectPaintball() then
		return
	end
	sincronizarSpectLocal(names, index, targetName, camSlot, false)
end)

addEvent("sistema-paintball:detenerSpect", true)
addEventHandler("sistema-paintball:detenerSpect", root, function()
	restaurarVisibilidadPaintballLocal()
end)

addEvent("sistema-paintball:restaurarVisibilidad", true)
addEventHandler("sistema-paintball:restaurarVisibilidad", root, function()
	restaurarVisibilidadPaintballLocal()
end)

bindKey("space", "down", function()
	if not puedeUsarSpectInput() then
		return
	end
	spectSiguiente()
end)

bindKey("F10", "down", function()
	if not estaEnPartidaPaintball() then
		return
	end
	salirPartidaPaintball()
end)

-- Bloquear teclas de menús externos (F3/F4 = panel de facción) mientras se está
-- en paintball. Cancelar onClientKey en la pulsación evita que se disparen los
-- binds de otros recursos asociados a esas teclas.
local PAINTBALL_TECLAS_BLOQUEADAS = {
	["f3"] = true,
	["f4"] = true,
}
local paintballUltimoAvisoTecla = 0

local function estaEnPaintballLocal()
	return getElementData(localPlayer, "jugando") == true
		or getElementData(localPlayer, "inPaintball") == true
		or getElementData(localPlayer, "paintballLobbySpect") == true
end

addEventHandler("onClientKey", root, function(button, press)
	if not press then
		return
	end
	if not PAINTBALL_TECLAS_BLOQUEADAS[string.lower(tostring(button))] then
		return
	end
	if not estaEnPaintballLocal() then
		return
	end

	cancelEvent()

	local now = getTickCount()
	if now - paintballUltimoAvisoTecla > 3000 then
		paintballUltimoAvisoTecla = now
		paintballNotify("error", "No puedes abrir esto mientras estás en paintball.")
	end
end)

addEventHandler("onClientClick", root, function(button, state)
	if button ~= "left" or state ~= "down" then
		return
	end
	if manejarClickMatchPaintball(button, state) then
		return
	end
	if not puedeUsarSpectInput() then
		return
	end
	if #spectPlayers <= 1 then
		return
	end
	spectSiguiente()
end)

function cargarModelosPaintball()

    if not getElementData(localPlayer, "jugando") then
        return
    end

	if modelosPaintballCargados then
		return
	end

	local txdRojo = engineLoadTXD(PATH.models.skins .. "rojo.txd")
	engineImportTXD(txdRojo, SKIN_ROJO_ID)
	local dffRojo = engineLoadDFF(PATH.models.skins .. "rojo.dff")
	engineReplaceModel(dffRojo, SKIN_ROJO_ID)

	local txdAzul = engineLoadTXD(PATH.models.skins .. "azul.txd")
	engineImportTXD(txdAzul, SKIN_AZUL_ID)
	local dffAzul = engineLoadDFF(PATH.models.skins .. "azul.dff")
	engineReplaceModel(dffAzul, SKIN_AZUL_ID)

	local txdAK = engineLoadTXD(PATH.models.weapons .. "ak47.txd")
	engineImportTXD(txdAK, 355)
	local dffAK = engineLoadDFF(PATH.models.weapons .. "ak47.dff")
	engineReplaceModel(dffAK, 355)

	local txdSil = engineLoadTXD(PATH.models.weapons .. "silenced.txd")
	engineImportTXD(txdSil, 347)
	local dffSil = engineLoadDFF(PATH.models.weapons .. "silenced.dff")
	engineReplaceModel(dffSil, 347)

	modelosPaintballCargados = true
end

function descargarModelosPaintball()
	if not modelosPaintballCargados then
		return
	end

	engineRestoreModel(SKIN_ROJO_ID)
	engineRestoreModel(SKIN_AZUL_ID)
	engineRestoreModel(355)
	engineRestoreModel(347)

	modelosPaintballCargados = false
end

addEvent("sistema-paintball:precargarModelos", true)
addEventHandler("sistema-paintball:precargarModelos", root, cargarModelosPaintball)

addEventHandler("onClientResourceStart", resourceRoot, function()
	cargarModelosPaintball()
	loadPanelBtnTextures()
	syncPaintballUiBlockState()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	unloadPanelBtnTextures()
	setElementData(localPlayer, "paintball:uiOpen", false, false)
end)

addEventHandler("onClientClick", root, manejarClickPanelPaintball, true, "high")

addEvent("sistema-paintball:abrirPanel", true)
addEventHandler("sistema-paintball:abrirPanel", root, function(inProgress, kind)
	cargarModelosPaintball()
	if inProgress == true then
		partidaIniciada = true
	end
	panelAbierto = true
	if PaintballExtras_setOpen then
		PaintballExtras_setOpen(true, kind == "ranking" and "tops" or "jugar", kind == "ranking" and "ranking" or "entrada")
	end
	syncPaintballUiBlockState()
	showCursor(true)
	scheduleRestorePaintballGameplayUi(150)
end)
addEvent("sistema-paintball:updateKills", true)
addEventHandler("sistema-paintball:updateKills", root,
function(kills)
    killsJugador = kills
end)
addEvent("sistema-paintball:actualizarVivos", true)
addEventHandler("sistema-paintball:actualizarVivos", root,
function(rojo, azul)

    vivosRojo = rojo
    vivosAzul = azul

end)
addEvent("sistema-paintball:actualizar", true)
addEventHandler("sistema-paintball:actualizar", root,
function(equipos, tiempo, listos, mapaId, hostNombre)

    jugadoresRojo = {}
    jugadoresAzul = {}

    if type(equipos) == "table" then
        if type(equipos.rojo) == "table" then
            for nombre in pairs(equipos.rojo) do
                table.insert(jugadoresRojo, nombre)
            end
        end
        if type(equipos.azul) == "table" then
            for nombre in pairs(equipos.azul) do
                table.insert(jugadoresAzul, nombre)
            end
        end
    end

    table.sort(jugadoresRojo)
    table.sort(jugadoresAzul)

    syncEquipoSeleccionado(equipos)

    tiempoRestante = tonumber(tiempo) or 0
    jugadoresListos = type(listos) == "table" and listos or {}
    contadorInicioActivo = tiempoRestante > 0
    yoListo = jugadoresListos[getPlayerName(localPlayer)] == true
	mapaSeleccionado = (type(mapaId) == "string" and mapaId ~= "") and mapaId or mapaSeleccionado
	mapaHostNombre = (type(hostNombre) == "string" and hostNombre ~= "") and hostNombre or nil
end)

addEvent("sistema-paintball:iniciarPartida", true)
addEventHandler("sistema-paintball:iniciarPartida", root,
function(ronda, rojo, azul, interior)

    rondaActual = ronda
    victoriasRojo = rojo
    victoriasAzul = azul

    partidaIniciada = true
    panelAbierto = false
	if PaintballExtras_setOpen then
		PaintballExtras_setOpen(false)
	end
	yoListo = false
	contadorInicioActivo = false
	tiempoRestante = 0
	syncPaintballUiBlockState()
	showCursor(false)
	cargarModelosPaintball()
	setCameraInterior(tonumber(interior) or 0)
	toggleControl("next_weapon", true)
	toggleControl("previous_weapon", true)
	scheduleRestorePaintballGameplayUi(250)
end)

addEvent("sistema-paintball:actualizarMarcador", true)
addEventHandler("sistema-paintball:actualizarMarcador", root,
function(ronda, rojo, azul)



    rondaActual = ronda
    victoriasRojo = rojo
    victoriasAzul = azul

    
    partidaIniciada = true
    panelAbierto = false
	syncPaintballUiBlockState()
end)

function dxDrawRoundedRectangle(xPos, yPos, width, height, color, radius)
	radius = radius or 10

	dxDrawRectangle(xPos + radius, yPos, width - radius * 2, height, color)
	dxDrawRectangle(xPos, yPos + radius, width, height - radius * 2, color)

	dxDrawCircle(xPos + radius, yPos + radius, radius, 180, 270, color, color, 16)
	dxDrawCircle(xPos + width - radius, yPos + radius, radius, 270, 360, color, color, 16)
	dxDrawCircle(xPos + radius, yPos + height - radius, radius, 90, 180, color, color, 16)
	dxDrawCircle(xPos + width - radius, yPos + height - radius, radius, 0, 90, color, color, 16)
end

function dxDrawBorderedText(text, x1, y1, x2, y2, color, scale, font, alignX, alignY, clip, wordBreak, postGUI)
	local border = tocolor(0, 0, 0, 180)
	dxDrawText(text, x1 - 1, y1, x2 - 1, y2, border, scale, font, alignX, alignY, clip, wordBreak, postGUI)
	dxDrawText(text, x1 + 1, y1, x2 + 1, y2, border, scale, font, alignX, alignY, clip, wordBreak, postGUI)
	dxDrawText(text, x1, y1 - 1, x2, y2 - 1, border, scale, font, alignX, alignY, clip, wordBreak, postGUI)
	dxDrawText(text, x1, y1 + 1, x2, y2 + 1, border, scale, font, alignX, alignY, clip, wordBreak, postGUI)
	dxDrawText(text, x1, y1, x2, y2, color, scale, font, alignX, alignY, clip, wordBreak, postGUI)
end

local function dibujarMarcadoresEquipoPaintball()
	if getElementData(localPlayer, "paintballCaido") == true then
		return
	end

	local lista, miEquipo = obtenerNombresMiEquipoPartida()
	if not lista or not miEquipo then
		return
	end

	local rgb = TEAM_MARKER_COLOR[miEquipo]
	if not rgb then
		return
	end

	local tr, tg, tb = rgb[1], rgb[2], rgb[3]
	local miNombre = getPlayerName(localPlayer)
	local miDim = getElementDimension(localPlayer)
	local miInt = getElementInterior(localPlayer)
	local badge = miEquipo == "ROJO" and "ROJO" or "AZUL"
	local markerSize = math.max(7, 9 * y)

	for _, nombre in ipairs(lista) do
		local teammate = resolverJugadorPorNombre(nombre)
		if esCompaneroVivoVisible(teammate, miNombre, miDim, miInt) then
			local wx, wy, wz = getPedBonePosition(teammate, 8)
			if not wx then
				wx, wy, wz = getElementPosition(teammate)
				wz = wz + 1.05
			else
				wz = wz + 0.4
			end

			local screenX, screenY = getScreenFromWorldPosition(wx, wy, wz, 0.1)
			if screenX and screenY then
				dxDrawCircle(
					screenX,
					screenY,
					markerSize + 2,
					0,
					360,
					tocolor(0, 0, 0, 140),
					tocolor(0, 0, 0, 0),
					24,
					2,
					true
				)
				dxDrawCircle(
					screenX,
					screenY,
					markerSize,
					0,
					360,
					tocolor(tr, tg, tb, 230),
					tocolor(tr, tg, tb, 230),
					24,
					1,
					true
				)

				local displayName = nombre:gsub("_", " ")
				dxDrawBorderedText(
					displayName,
					screenX - 90,
					screenY - 42,
					screenX + 90,
					screenY - 22,
					tocolor(tr, tg, tb, 255),
					0.82 * y,
					sfBold1,
					"center",
					"bottom",
					false,
					false,
					true
				)
				dxDrawBorderedText(
					badge,
					screenX - 40,
					screenY - 18,
					screenX + 40,
					screenY - 2,
					tocolor(255, 255, 255, 235),
					0.65 * y,
					sfBold3,
					"center",
					"bottom",
					false,
					false,
					true
				)
			end
		end
	end
end

local function getPaintballHudYOffset()
	local logoBottom = 151
	local logoRes = getResourceFromName("crp_logo_pt")
	if logoRes and getResourceState(logoRes) == "running" then
		local ok, bottom = pcall(function()
			return exports.crp_logo_pt:getLogoBottom()
		end)
		if ok and type(bottom) == "number" then
			logoBottom = bottom
		end
	end

	local margin = 14 * y
	local designTop = 58 * y
	return math.max(0, logoBottom + margin - designTop)
end

local paintballRenderAttached = false
local spectPreRenderAttached = false
local renderPaintballUi
local onSpectPreRender

local function needsPaintballRender()
	if panelAbierto or tiendaAbierta then
		return true
	end
	if partidaIniciada and getElementData(localPlayer, "jugando") == true then
		return true
	end
	return false
end

syncPaintballRender = function()
	local need = needsPaintballRender()
	if need and not paintballRenderAttached then
		addEventHandler("onClientRender", root, renderPaintballUi)
		paintballRenderAttached = true
	elseif not need and paintballRenderAttached then
		removeEventHandler("onClientRender", root, renderPaintballUi)
		paintballRenderAttached = false
	end
end

local function needsSpectPreRender()
	if not estaEnModoSpectPaintball() then
		return false
	end
	if getElementData(localPlayer, "paintballEnSpect") == true then
		return true
	end
	if getElementData(localPlayer, "paintballCaido") == true then
		return true
	end
	return false
end

syncSpectPreRender = function()
	local need = needsSpectPreRender()
	if need and not spectPreRenderAttached then
		addEventHandler("onClientPreRender", root, onSpectPreRender)
		spectPreRenderAttached = true
	elseif not need and spectPreRenderAttached then
		removeEventHandler("onClientPreRender", root, onSpectPreRender)
		spectPreRenderAttached = false
	end
end

setTimer(function()
	syncPaintballRender()
	syncSpectPreRender()
end, 200, 0)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if paintballRenderAttached then
		removeEventHandler("onClientRender", root, renderPaintballUi)
		paintballRenderAttached = false
	end
	if spectPreRenderAttached then
		removeEventHandler("onClientPreRender", root, onSpectPreRender)
		spectPreRenderAttached = false
	end
end)

renderPaintballUi = function()

    ------------------------------------------------
    -- HUD DE PARTIDA
    ------------------------------------------------

if partidaIniciada and getElementData(localPlayer,"jugando") then

    local hudY = getPaintballHudYOffset()

    dxDrawImage(
        520*x,
        70*y + hudY,
        155*x,
        34*y,
        PATH.hud .. "uiR.png"
    )

    dxDrawImage(
        729*x,
        68*y + hudY,
        155*x,
        36*y,
        PATH.hud .. "uiRondas.png"
    )

    dxDrawImage(
        925*x,
        68*y + hudY,
        155*x,
        36*y,
        PATH.hud .. "barra_azul.png"
    )

    ------------------------------------------------
    -- RONDAS ROJAS
    ------------------------------------------------

    local hudRojo, hudAzul, hudCentro = victoriasRojo, victoriasAzul, rondaActual
    if PaintballExtras_getModo and PaintballExtras_getModo() == "puntos" and PaintballExtras_getPuntos then
        hudRojo, hudAzul, hudCentro = PaintballExtras_getPuntos()
    end

    dxDrawText(
        tostring(hudRojo),
        640*x,
        58*y + hudY,
        670*x,
        109*y + hudY,
        tocolor(255,255,255,255),
        1,
        sfBold3,
        "center",
        "center"
    )

    ------------------------------------------------
    -- RONDA ACTUAL / OBJETIVO
    ------------------------------------------------

    dxDrawText(
        tostring(hudCentro),
        780*x,
        58*y + hudY,
        825*x,
        109*y + hudY,
        tocolor(255,255,255,255),
        1,
        sfBold3,
        "center",
        "center"
    )

    ------------------------------------------------
    -- KILLS
    ------------------------------------------------

    dxDrawText(
        tostring(killsJugador or 0),
        855*x,
        58*y + hudY,
        900*x,
        109*y + hudY,
        tocolor(255,255,255,255),
        1,
        sfBold3,
        "center",
        "center"
    )

    ------------------------------------------------
    -- RONDAS AZULES
    ------------------------------------------------

    dxDrawText(
        tostring(hudAzul),
        1045*x,
        58*y + hudY,
        1075*x,
        109*y + hudY,
        tocolor(255,255,255,255),
        1,
        sfBold3,
        "center",
        "center"
    )

    drawMatchSalirButton()

    if getElementData(localPlayer, "paintballCaido") ~= true then
        dibujarMarcadoresEquipoPaintball()
    end

    if getElementData(localPlayer, "paintballCaido") == true then
        local killer = getElementData(localPlayer, "paintball:killer") or "Desconocido/A"
        dxDrawBorderedText(
            "Te Ha Matado : " .. killer,
            0,
            sy * 0.24,
            sx,
            sy * 0.29,
            tocolor(255, 80, 80, 255),
            1 * y,
            sfBold2,
            "center",
            "center"
        )
    end

    if getElementData(localPlayer, "paintballCaido") == true then
        local spectTarget = isElement(spectCurrentTarget) and spectCurrentTarget or nil
        local spectName = spectTarget and getPlayerName(spectTarget):gsub("_", " ") or (spectTargetName and spectTargetName:gsub("_", " ") or "...")
        local spectHint = #spectPlayers > 1 and "\n← → | ESPACIO | CLIC para cambiar compañero" or ""

        dxDrawText(
            "ESPECTEANDO: "..spectName..spectHint,
            sx/2-220,
            sy-120,
            sx/2+220,
            sy-40,
            tocolor(255,255,255),
            1,
            sfBold,
            "center",
            "center"
        )
    end

    return
end
if tiendaAbierta then

    dxDrawRoundedRectangle(
        550*x,
        220*y,
        500*x,
        350*y,
        tocolor(25,25,25,240),
        12*y
    )

    dxDrawText(
        "TIENDA PAINTBALL",
        550*x,
        230*y,
        1050*x,
        260*y,
        tocolor(255,255,255),
        1.2*y,
        sfBold,
        "center",
        "center"
    )

    ------------------------------------------------
    -- AK47
    ------------------------------------------------

    dxDrawRoundedRectangle(
        600*x,
        290*y,
        150*x,
        170*y,
        tocolor(40,40,40,255),
        10*y
    )

    dxDrawImage(
        625*x,
        305*y,
        100*x,
        60*y,
        PATH.shop .. "ak.png"
    )

    dxDrawText(
        "AK-47",
        600*x,
        380*y,
        750*x,
        410*y,
        tocolor(255,255,255),
        1*y,
        sfBold,
        "center",
        "center"
    )

    local hoverAK = isMouseInPosition(
        615*x,
        420*y,
        120*x,
        35*y
    )

    dxDrawRoundedRectangle(
        615*x,
        420*y,
        120*x,
        35*y,
        hoverAK and tocolor(80,220,80,255) or tocolor(40,180,40,255),
        8*y
    )

    dxDrawText(
        "COMPRAR",
        615*x,
        420*y,
        735*x,
        455*y,
        tocolor(255,255,255),
        0.9*y,
        sfBold,
        "center",
        "center"
    )

    ------------------------------------------------
    -- SILENCED
    ------------------------------------------------

    dxDrawRoundedRectangle(
        850*x,
        290*y,
        150*x,
        170*y,
        tocolor(40,40,40,255),
        10*y
    )

    dxDrawImage(
        875*x,
        305*y,
        100*x,
        60*y,
        PATH.shop .. "silenced.png"
    )

    dxDrawText(
        "SILENCED",
        850*x,
        380*y,
        1000*x,
        410*y,
        tocolor(255,255,255),
        1*y,
        sfBold,
        "center",
        "center"
    )

    local hoverSilenced = isMouseInPosition(
        865*x,
        420*y,
        120*x,
        35*y
    )

    dxDrawRoundedRectangle(
        865*x,
        420*y,
        120*x,
        35*y,
        hoverSilenced and tocolor(80,220,80,255) or tocolor(40,180,40,255),
        8*y
    )

    dxDrawText(
        "COMPRAR",
        865*x,
        420*y,
        985*x,
        455*y,
        tocolor(255,255,255),
        0.9*y,
        sfBold,
        "center",
        "center"
    )
    return
end



    ------------------------------------------------
    -- PANEL CERRADO
    ------------------------------------------------

    if not panelAbierto then
        return
    end

	local shellX, shellY, shellW, shellH = 176 * x, 104 * y, 1248 * x, 692 * y
	local teamL = { 194, 176, 244, 528 }
	local teamR = { 1162, 176, 244, 528 }
	local listStartY = PANEL_READY.listStartY
	local listLineH = PANEL_READY.listLineH
	if PaintballExtras_getPlayLayout then
		local lay = PaintballExtras_getPlayLayout()
		shellX, shellY, shellW, shellH = lay.x * x, lay.y * y, lay.w * x, lay.h * y
		teamL, teamR = lay.teamL, lay.teamR
		listStartY = lay.listY or listStartY
		listLineH = lay.listH or listLineH
	end

	dxDrawRoundedRectangle(shellX - 2 * x, shellY - 2 * y, shellW + 4 * x, shellH + 4 * y, tocolor(225, 29, 46, 200), 16 * y)
	dxDrawRoundedRectangle(shellX, shellY, shellW, shellH, tocolor(11, 13, 16, 252), 14 * y)
	dxDrawRectangle(shellX, shellY, shellW, 4 * y, tocolor(225, 29, 46, 255))
	dxDrawRectangle(shellX, shellY + shellH - 3 * y, shellW, 3 * y, tocolor(225, 29, 46, 160))

	dxDrawText(
		(PaintballExtras_hideLobbyBody and PaintballExtras_hideLobbyBody()) and "" or "PAINTBALL",
		shellX + 28 * x,
		shellY + 8 * y,
		shellX + 420 * x,
		shellY + 58 * y,
		tocolor(255, 255, 255, 255),
		1,
		sfBold2,
		"left",
		"center"
	)

    if not (PaintballExtras_hideLobbyBody and PaintballExtras_hideLobbyBody()) then

    ------------------------------------------------
    -- IMÁGENES EQUIPOS
    ------------------------------------------------

    dxDrawImage(
        teamL[1] * x, teamL[2] * y,
        teamL[3] * x, teamL[4] * y,
        PATH.panel .. "rojo.png"
    )

    dxDrawImage(
        teamR[1] * x, teamR[2] * y,
        teamR[3] * x, teamR[4] * y,
        PATH.panel .. "azul.png"
    )

    dxDrawRoundedRectangle((teamL[1] + 8) * x, (listStartY - 6) * y, (teamL[3] - 16) * x, 370 * y, tocolor(0, 0, 0, 80), 8 * y)
    dxDrawRoundedRectangle((teamR[1] + 8) * x, (listStartY - 6) * y, (teamR[3] - 16) * x, 370 * y, tocolor(0, 0, 0, 80), 8 * y)

    ------------------------------------------------
    -- LISTAS + ESTADO LISTO
    ------------------------------------------------

	if not crownTexClient and fileExists((PbRoot or "") .. "assets/images/panel/crown.png") then
		crownTexClient = dxCreateTexture((PbRoot or "") .. "assets/images/panel/crown.png", "argb", true, "clamp")
	end

	local crownSize = 18 * y
	local function drawTeamName(nombre, i, colX, colW)
		local listoColor = jugadoresListos[nombre] and tocolor(120, 255, 120, 255) or tocolor(255, 255, 255, 255)
		local suffix = jugadoresListos[nombre] and "  [LISTO]" or ""
		local rowY = (listStartY + ((i - 1) * listLineH)) * y
		local rowH = listLineH * y
		local textX = (colX + 12) * x
		if mapaHostNombre and nombre == mapaHostNombre then
			if crownTexClient then
				dxDrawImage(textX, rowY + (rowH - crownSize) / 2, crownSize, crownSize, crownTexClient)
			else
				dxDrawText("♛", textX, rowY, textX + crownSize, rowY + rowH, tocolor(255, 196, 70, 255), 1, sfBold3, "center", "center")
			end
			textX = textX + crownSize + 6 * x
		end
		dxDrawText(
			nombre:gsub("_", " ") .. suffix,
			textX,
			rowY,
			(colX + colW - 10) * x,
			rowY + rowH,
			listoColor,
			1,
			sfBold3,
			"left",
			"center"
		)
	end

	for i, nombre in ipairs(jugadoresRojo) do
		drawTeamName(nombre, i, teamL[1], teamL[3])
	end

	for i, nombre in ipairs(jugadoresAzul) do
		drawTeamName(nombre, i, teamR[1], teamR[3])
	end

    drawPanelJoinButton("rojo", "btn_unirse_rojo", "btn_unirse_rojo_hover", "btn_unirse_rojo_disabled")
    drawPanelJoinButton("azul", "btn_unirse_azul", "btn_unirse_azul_hover", "btn_unirse_azul_disabled")
    drawPanelReadySection()
    end
    drawPanelCloseButton()
    drawMapPicker()

end

onSpectPreRender = function()
	if not estaEnModoSpectPaintball() then
		if spectActivo then
			spectActivo = false
			spectPlayers = {}
			spectIndex = 1
			limpiarEstadoSpectLocal()
		end
		return
	end
	if getElementData(localPlayer, "paintballEnSpect") == true then
		actualizarCamaraSpectPaintball()
		return
	end
	mantenerAnimacionCaidaLocal()
end

addEventHandler("onClientPlayerDamage", localPlayer, function(attacker, weapon, bodypart, loss)
	if not getElementData(localPlayer, "jugando") then
		return
	end

	cancelEvent()

	if getElementData(localPlayer, "paintballCaido") == true then
		return
	end

	if tonumber(bodypart) == 9 then
		triggerServerEvent(
			"sistema-paintball:aplicarDano",
			resourceRoot,
			attacker,
			weapon,
			9,
			999
		)
		return
	end

	triggerServerEvent(
		"sistema-paintball:aplicarDano",
		resourceRoot,
		attacker,
		weapon,
		bodypart,
		loss
	)
end, false, "high+1")

addEvent("sistema-paintball:resetKillState", true)
addEventHandler("sistema-paintball:resetKillState", root, function() end)

addEvent("sistema-paintball:aplicarCaidaCliente", true)
addEventHandler("sistema-paintball:aplicarCaidaCliente", root, function()
	aplicarCaidaPaintballLocal()
end)

addEvent("sistema-paintball:revivirCliente", true)
addEventHandler("sistema-paintball:revivirCliente", root, function()
	setElementFrozen(localPlayer, false)
	setPedAnimation(localPlayer)
	restaurarVisibilidadPaintballLocal()
	toggleControl("jump", true)
	toggleControl("sprint", true)
	toggleControl("forwards", true)
	toggleControl("backwards", true)
	toggleControl("left", true)
	toggleControl("right", true)
	toggleControl("fire", true)
	toggleControl("aim_weapon", true)
	toggleControl("crouch", true)
	toggleControl("next_weapon", true)
	toggleControl("previous_weapon", true)
	scheduleRestorePaintballGameplayUi(250)
end)

addEvent("sistema-paintball:finalizarPartida", true)
addEventHandler("sistema-paintball:finalizarPartida", root, function()
	partidaIniciada = false
	panelAbierto = false
	if PaintballExtras_setOpen then
		PaintballExtras_setOpen(false)
	end
	equipoSeleccionado = false
	yoListo = false
	contadorInicioActivo = false
	tiempoRestante = 0
	jugadoresListos = {}
	jugadoresRojo = {}
	jugadoresAzul = {}
	syncPaintballUiBlockState()

	killsJugador = 0
	rondaActual = 1
	victoriasRojo = 0
	victoriasAzul = 0

	spectActivo = false
	spectPlayers = {}
	setElementData(localPlayer, "paintballLobbySpect", false, false)
	setElementData(localPlayer, "paintballEnSpect", false, false)
	setElementData(localPlayer, "paintballSpect", false, false)
	setElementFrozen(localPlayer, false)
	setPedAnimation(localPlayer)
	restaurarVisibilidadPaintballLocal()
	toggleControl("jump", true)
	toggleControl("sprint", true)
	toggleControl("forwards", true)
	toggleControl("backwards", true)
	toggleControl("left", true)
	toggleControl("right", true)
	toggleControl("fire", true)
	toggleControl("aim_weapon", true)
	toggleControl("crouch", true)

	showCursor(false)
	descargarModelosPaintball()
	mapaSeleccionado = "pvp"
	mapaHostNombre = nil
	setCameraInterior(0)
	scheduleRestorePaintballGameplayUi(400)
	setTimer(restorePaintballGameplayUi, 1200, 1)
	if ensureEntradaMarkerAttached then
		setTimer(ensureEntradaMarkerAttached, 300, 1)
	end
end)

addEventHandler("onClientPlayerSpawn", localPlayer, function()
	if getElementData(localPlayer, "jugando") or partidaIniciada or panelAbierto then
		scheduleRestorePaintballGameplayUi(300)
	end
end)



local PAINTBALL_WEAPON_SOUNDS = {
	[30] = PATH.sounds .. "ak.wav",
	[23] = PATH.sounds .. "silenced.wav",
}

local paintSplats = {}
local paintSplatN = 0
local paintSplatHooked = false
local paintSplatTex
local PAINT_SPLAT_MAX = 80
local PAINT_SPLAT_LIFE = 2000

local function getPaintSplatTex()
	if paintSplatTex and isElement(paintSplatTex) then
		return paintSplatTex
	end
	paintSplatTex = dxCreateTexture((PbRoot or "") .. "assets/images/fx/splat.png", "argb", false)
	return paintSplatTex
end

local drawPaintSplats
local function syncPaintSplatRender()
	if paintSplatN > 0 and not paintSplatHooked then
		addEventHandler("onClientRender", root, drawPaintSplats, false, "low")
		paintSplatHooked = true
	elseif paintSplatN <= 0 and paintSplatHooked then
		removeEventHandler("onClientRender", root, drawPaintSplats)
		paintSplatHooked = false
	end
end

local function pushPaintSplat(x, y, z, r, g, b, size, drift)
	if paintSplatN >= PAINT_SPLAT_MAX then
		table.remove(paintSplats, 1)
		paintSplatN = paintSplatN - 1
	end
	paintSplatN = paintSplatN + 1
	paintSplats[paintSplatN] = {
		x = x, y = y, z = z,
		r = r, g = g, b = b,
		size = size,
		drift = drift or 0,
		born = getTickCount(),
	}
	syncPaintSplatRender()
end

drawPaintSplats = function()
	local now = getTickCount()
	local tex = getPaintSplatTex()
	local write = 0
	for i = 1, paintSplatN do
		local s = paintSplats[i]
		local age = now - s.born
		if age < PAINT_SPLAT_LIFE then
			local t = age / PAINT_SPLAT_LIFE
			local fade = (t > 0.72) and (1 - (t - 0.72) / 0.28) or 1
			local pulse = 1 + math.sin(age * 0.018) * 0.08
			local sz = s.size * pulse
			local zz = s.z + s.drift * t
			local alpha = math.floor(255 * fade)
			if tex and isElement(tex) then
				dxDrawMaterialLine3D(
					s.x, s.y, zz + sz * 0.5,
					s.x, s.y, zz - sz * 0.5,
					tex,
					sz,
					tocolor(s.r, s.g, s.b, alpha)
				)
			else
				dxDrawLine3D(s.x, s.y, zz, s.x, s.y, zz + 0.04, tocolor(s.r, s.g, s.b, alpha), sz * 18)
			end
			write = write + 1
			paintSplats[write] = s
		end
	end
	for i = write + 1, paintSplatN do
		paintSplats[i] = nil
	end
	paintSplatN = write
	syncPaintSplatRender()
end

local function getTeamPaintColor(player)
	local model = isElement(player) and getElementModel(player)
	if model == SKIN_ROJO_ID then
		return 255, 38, 48
	end
	if model == SKIN_AZUL_ID then
		return 48, 160, 255
	end
	return 255, 255, 255
end

function spawnPaintballBurst(shooter, weapon, hitX, hitY, hitZ)
	if not isElement(shooter) or getElementData(shooter, "jugando") ~= true then
		return
	end
	if weapon ~= 30 and weapon ~= 23 then
		return
	end

	local mx, my, mz = getPedWeaponMuzzlePosition(shooter)
	if not mx then
		mx, my, mz = getElementPosition(shooter)
		mz = mz + 0.55
	end

	local hx, hy, hz = hitX, hitY, hitZ
	if not hx or (hx == 0 and hy == 0 and hz == 0) then
		local tx, ty, tz = getPedTargetEnd(shooter)
		if not tx then
			local rx, ry, rz = getElementRotation(shooter)
			local rad = math.rad(360 - rz)
			tx = mx - math.sin(rad) * 55
			ty = my + math.cos(rad) * 55
			tz = mz
		end
		local hit, x2, y2, z2 = processLineOfSight(mx, my, mz, tx, ty, tz, true, true, true, true, false, true, false, false, shooter)
		if hit then
			hx, hy, hz = x2, y2, z2
		else
			hx, hy, hz = tx, ty, tz
		end
	end

	local r, g, b = getTeamPaintColor(shooter)
	pushPaintSplat(hx, hy, hz + 0.04, r, g, b, 0.42, 0.05)
	pushPaintSplat(hx, hy, hz + 0.12, math.min(255, r + 40), math.min(255, g + 40), math.min(255, b + 40), 0.22, 0.18)

	local dx, dy, dz = hx - mx, hy - my, hz - mz
	local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
	if dist > 0.001 then
		dx, dy, dz = dx / dist, dy / dist, dz / dist
	end

	for i = 1, 7 do
		local along = 0.18 + math.random() * 1.15
		local px = hx - dx * along + (math.random() - 0.5) * 0.28
		local py = hy - dy * along + (math.random() - 0.5) * 0.28
		local pz = hz - dz * along + 0.08 + math.random() * 0.35
		pushPaintSplat(px, py, pz, r, g, b, 0.10 + math.random() * 0.16, 0.12 + math.random() * 0.28)
	end

	fxAddSparks(hx, hy, hz, 0, 0, 0.35, 1.4, 8, 0, 0, 0, true, 1, 1)
end

local function playPaintballWeaponSound(shooter, weapon)
	if not isElement(shooter) or getElementData(shooter, "jugando") ~= true then
		return
	end

	local soundFile = PAINTBALL_WEAPON_SOUNDS[weapon]
	if not soundFile then
		return
	end

	local x, y, z = getElementPosition(shooter)
	local sound = playSound3D(soundFile, x, y, z, false, true)
	if sound and isElement(sound) then
		attachElements(sound, shooter)
		setSoundMaxDistance(sound, 80)
	end
end

addEventHandler("onClientPlayerWeaponFire", root, function(weapon, _, _, hitX, hitY, hitZ)
	playPaintballWeaponSound(source, weapon)
	spawnPaintballBurst(source, weapon, hitX, hitY, hitZ)
end)

addEvent("sistema-paintball:setCamaraInterior", true)
addEventHandler("sistema-paintball:setCamaraInterior", root, function(interior)
	setCameraInterior(tonumber(interior) or 0)
end)

local paintballWorldMarkersAttached = {}

local ENTRADA_MARKER = {
	x = 1483.279296875,
	y = -2256.8466796875,
	z = 13.546875 - 0.95,
	radius = 3.5,
}

local RANKING_MARKER = {
	x = 1485.9501953125,
	y = -2263.263671875,
	z = 13.553703308105 - 0.95,
	radius = 3.5,
}

local PAINTBALL_WORLD_MARKER_BASE = {
	subLabel = "▼",
	labelScale = 1.0,
	subLabelScale = 1.2,
	subLabelColor = { 255, 255, 255, 230 },
	subLabelGap = 10,
	subLabelBounce = 0.15,
	maxDrawDist = 45,
	floorAuraDist = 30,
	showFloorAura = true,
	zOffset = 0.35,
	bounce = 0.14,
	floorRadius = 1.15,
	floorRadiusPulse = 0.28,
	rotationSpeed = 0.9,
}

local PAINTBALL_WORLD_MARKER_KIND = {
	entrada = {
		label = "Paintball",
		labelColor = { 255, 255, 255, 245 },
		auraRGB = { 255, 45, 45 },
		zOffset = 0.1,
		floorRadius = 1.0,
	},
	ranking = {
		label = "Ranking",
		labelColor = { 255, 255, 255, 245 },
		auraRGB = { 255, 180, 40 },
		zOffset = 1.2,
		floorRadius = 1.0,
		size = 52,
		iconColor = { 255, 255, 255, 255 },
		image = ":" .. getResourceName(getThisResource()) .. "/" .. (PbRoot or "") .. "assets/images/marker/paintball_gun.png",
	},
	tienda = {
		label = "Tienda",
		labelColor = { 255, 255, 255, 245 },
		auraRGB = { 255, 190, 40 },
	},
}

local function buildPaintballWorldMarkerOpts(kind)
	local base = PAINTBALL_WORLD_MARKER_KIND[kind]
	if not base then
		return nil
	end

	local opts = {}
	for key, value in pairs(PAINTBALL_WORLD_MARKER_BASE) do
		opts[key] = value
	end
	for key, value in pairs(base) do
		opts[key] = value
	end
	return opts
end

local function detachPaintballWorldMarker(marker)
	if not isElement(marker) then
		paintballWorldMarkersAttached[marker] = nil
		return
	end

	local dxw = exports.dx_world_markers
	if dxw and dxw.detachWorldIcon then
		pcall(function()
			dxw:detachWorldIcon(marker)
		end)
	end
	paintballWorldMarkersAttached[marker] = nil
end

local function attachPaintballWorldMarker(marker, kind, retriesLeft)
	if not isElement(marker) or getElementType(marker) ~= "marker" then
		return
	end

	kind = kind or getElementData(marker, "sistema-paintball:marker")
	if not kind then
		return
	end

	if paintballWorldMarkersAttached[marker] then
		return
	end

	local opts = buildPaintballWorldMarkerOpts(kind)
	if not opts then
		return
	end

	retriesLeft = retriesLeft or 8

	local dxRes = getResourceFromName("dx_world_markers")
	if not dxRes or getResourceState(dxRes) ~= "running" then
		if retriesLeft > 0 then
			setTimer(attachPaintballWorldMarker, 400, 1, marker, kind, retriesLeft - 1)
		end
		return
	end

	local dxw = exports.dx_world_markers
	if not dxw or not dxw.attachWorldIcon then
		if retriesLeft > 0 then
			setTimer(attachPaintballWorldMarker, 400, 1, marker, kind, retriesLeft - 1)
		end
		return
	end

	if dxw:attachWorldIcon(marker, opts) then
		paintballWorldMarkersAttached[marker] = kind
	elseif retriesLeft > 0 then
		setTimer(attachPaintballWorldMarker, 400, 1, marker, kind, retriesLeft - 1)
	end
end

local function destroyEntradaMarker()
	if isElement(markerEntrada) then
		detachPaintballWorldMarker(markerEntrada)
		destroyElement(markerEntrada)
	end
	markerEntrada = nil
	if isElement(markerRanking) then
		detachPaintballWorldMarker(markerRanking)
		destroyElement(markerRanking)
	end
	markerRanking = nil
end

local function createEntradaMarker()
	destroyEntradaMarker()

	markerEntrada = createMarker(
		ENTRADA_MARKER.x,
		ENTRADA_MARKER.y,
		ENTRADA_MARKER.z,
		"cylinder",
		ENTRADA_MARKER.radius,
		0, 0, 0, 0
	)
	if markerEntrada then
		setElementData(markerEntrada, "sistema-paintball:marker", "entrada", false)
		attachPaintballWorldMarker(markerEntrada, "entrada")
	end

	markerRanking = createMarker(
		RANKING_MARKER.x,
		RANKING_MARKER.y,
		RANKING_MARKER.z,
		"cylinder",
		RANKING_MARKER.radius,
		0, 0, 0, 0
	)
	if markerRanking then
		setElementData(markerRanking, "sistema-paintball:marker", "ranking", false)
		attachPaintballWorldMarker(markerRanking, "ranking")
	end
end

ensureEntradaMarkerAttached = function()
	if isElement(markerEntrada) then
		paintballWorldMarkersAttached[markerEntrada] = nil
		attachPaintballWorldMarker(markerEntrada, "entrada")
	end
	if isElement(markerRanking) then
		paintballWorldMarkersAttached[markerRanking] = nil
		attachPaintballWorldMarker(markerRanking, "ranking")
	end
end

local function attachAllPaintballWorldMarkers()
	createEntradaMarker()

	for _, marker in ipairs(getElementsByType("marker")) do
		if marker ~= markerEntrada and marker ~= markerRanking then
			local kind = getElementData(marker, "sistema-paintball:marker")
			if kind then
				paintballWorldMarkersAttached[marker] = nil
				attachPaintballWorldMarker(marker, kind)
			end
		end
	end
end

local function detachAllPaintballWorldMarkers()
	for marker in pairs(paintballWorldMarkersAttached) do
		detachPaintballWorldMarker(marker)
	end
end

addEventHandler("onClientMarkerHit", root, function(hitElement, matchingDimension)
	if hitElement ~= localPlayer or not matchingDimension then
		return
	end
	if source == markerEntrada then
		triggerServerEvent("sistema-paintball:requestAbrirPanel", resourceRoot, "entrada")
		return
	end
	if source == markerRanking then
		triggerServerEvent("sistema-paintball:requestAbrirPanel", resourceRoot, "ranking")
	end
end)

addEventHandler("onClientElementStreamIn", root, function()
	if getElementType(source) ~= "marker" then
		return
	end

	if source == markerEntrada then
		ensureEntradaMarkerAttached()
		return
	end
	if source == markerRanking then
		ensureEntradaMarkerAttached()
		return
	end

	local kind = getElementData(source, "sistema-paintball:marker")
	if kind then
		paintballWorldMarkersAttached[source] = nil
		attachPaintballWorldMarker(source, kind)
	end
end)

addEventHandler("onClientElementStreamOut", root, function()
	if paintballWorldMarkersAttached[source] then
		detachPaintballWorldMarker(source)
	end
end)

addEventHandler("onClientElementDestroy", root, function()
	if paintballWorldMarkersAttached[source] then
		paintballWorldMarkersAttached[source] = nil
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	setTimer(attachAllPaintballWorldMarkers, 400, 1)
end)

addEventHandler("onClientResourceStart", root, function(res)
	if getResourceName(res) == "dx_world_markers" then
		setTimer(attachAllPaintballWorldMarkers, 200, 1)
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	destroyEntradaMarker()
	detachAllPaintballWorldMarkers()
	if paintSplatHooked then
		removeEventHandler("onClientRender", root, drawPaintSplats)
		paintSplatHooked = false
	end
	if paintSplatTex and isElement(paintSplatTex) then
		destroyElement(paintSplatTex)
	end
	setCameraInterior(0)
end)

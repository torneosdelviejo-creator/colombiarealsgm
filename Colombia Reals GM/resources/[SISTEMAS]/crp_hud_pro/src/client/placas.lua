--[[
  Placas / nametags — integrado desde crp_placas
]]

local drawDistance = 15
local drawDistSq = drawDistance * drawDistance
local g_StreamedInPlayers = {}

-- Iconos (rutas dx)
local ASSET = "assets/placas/"
local gmIcon = ASSET .. "img/gm.png"
local maskIcon = ASSET .. "img/mask.png"
local armourIcon = ASSET .. "img/armour.png"
local lowhpIcon = ASSET .. "img/lowhp.png"
local vipIcon = ASSET .. "img/vip.png"
local cinturonIcon = ASSET .. "img/cinturon.png"
local newUserIcon = ASSET .. "img/new_user.png"
local chatIcon = ASSET .. "img/chat.png"
local consoleIcon = ASSET .. "img/console.png"

local screenW, screenH = guiGetScreenSize()
local mostrarNametags = true
local PREF_FILE = "@nametag.xml"

local function loadNametagPref()
	local xml = xmlLoadFile(PREF_FILE)
	if not xml then
		return true
	end
	local node = xmlFindChild(xml, "visible", 0)
	local on = true
	if node then
		on = tostring(xmlNodeGetValue(node) or "1") ~= "0"
	end
	xmlUnloadFile(xml)
	return on
end

local function saveNametagPref(on)
	local xml = xmlLoadFile(PREF_FILE)
	if not xml then
		xml = xmlCreateFile(PREF_FILE, "nametag")
	end
	if not xml then
		return
	end
	local node = xmlFindChild(xml, "visible", 0) or xmlCreateChild(xml, "visible")
	xmlNodeSetValue(node, on and "1" or "0")
	xmlSaveFile(xml)
	xmlUnloadFile(xml)
end

local baseX = 1920
local uiScale = screenW / baseX
local fuente = dxCreateFont(ASSET .. "RobotoL.ttf", math.floor(12 * uiScale), false, "antialiased")
if not fuente or fuente == false then
	fuente = "default-bold"
end

local displayedFps = 0
local fpsFrames = 0
local fpsLastTick = getTickCount()

local function tickFpsCounter()
	fpsFrames = fpsFrames + 1
	local now = getTickCount()
	local elapsed = now - fpsLastTick
	if elapsed >= 1000 then
		displayedFps = math.max(0, math.floor(fpsFrames * 1000 / elapsed))
		fpsFrames = 0
		fpsLastTick = now
	end
end

local function getDisplayedFps()
	return displayedFps
end

-- Rendimiento: caches largos + LOS diferido. El dibujo sigue cada frame.
local HUD_POLL_MS = 250
local PLAYER_DATA_CACHE_MS = 380
local PLAYER_VITALS_CACHE_MS = 160
local STREAM_PRUNE_MS = 2000
local LOS_CACHE_MS = 220
local BONE_CACHE_MS = 60
local MAX_NAMETAGS = 16

local COL_WHITE = tocolor(255, 255, 255, 255)
local COL_SHADOW = tocolor(0, 0, 0, 150)
local COL_VIP = tocolor(144, 213, 255)
local COL_COR = tocolor(70, 130, 180)
local COL_INCONSCIENTE = tocolor(255, 165, 0)
local COL_ESPOSADO = tocolor(173, 216, 230)
local COL_HERIDO = tocolor(255, 200, 150)

local camCache = { cx = 0, cy = 0, cz = 0, lx = 0, ly = 0, lz = 0, tick = 0 }
local playerStateCache = {}
local losCache = {}
local boneCache = {}
local screenSmooth = {}
local localVehicle = nil
local g_renderActive = false
local iconTextures = {}
local loginVisible = false
local localMuerto = false
local hudShowingCache = true

-- HUD local: solo redibujar cuando cambia el estado o cada HUD_POLL_MS
local localHud = {
	needsDraw = false,
	icons = {},
	lastPoll = 0,
}

local function clearPlayerCaches(player)
	playerStateCache[player] = nil
	losCache[player] = nil
	boneCache[player] = nil
	screenSmooth[player] = nil
end

local function getIconTexture(path)
	local tex = iconTextures[path]
	if tex == false then
		return path
	end
	if isElement(tex) then
		return tex
	end
	local created = dxCreateTexture(path, "argb", false, "clamp")
	iconTextures[path] = created or false
	return created or path
end

local function pruneStreamedList()
	for i = #g_StreamedInPlayers, 1, -1 do
		local player = g_StreamedInPlayers[i]
		if not isElement(player) or not isElementStreamedIn(player) then
			table.remove(g_StreamedInPlayers, i)
			if isElement(player) then
				clearPlayerCaches(player)
			end
		end
	end
end

local function hideNativeNametag(player)
	if isElement(player) then
		setPlayerNametagShowing(player, false)
	end
end

local function addStreamedPlayer(player)
	for i = 1, #g_StreamedInPlayers do
		if g_StreamedInPlayers[i] == player then
			return
		end
	end
	table.insert(g_StreamedInPlayers, player)
	hideNativeNametag(player)
end

local function removeStreamedPlayer(player)
	for i, v in ipairs(g_StreamedInPlayers) do
		if v == player then
			table.remove(g_StreamedInPlayers, i)
			break
		end
	end
	clearPlayerCaches(player)
end

local function getCachedPlayerState(player)
	local now = getTickCount()
	local cached = playerStateCache[player]
	if cached and now - cached.tick < PLAYER_DATA_CACHE_MS then
		if now - cached.vitalTick >= PLAYER_VITALS_CACHE_MS then
			cached.hp = getElementHealth(player)
			cached.armor = getPedArmor(player)
			cached.hidden = cached.hiddenFlag or getElementAlpha(player) == 0
			cached.vitalTick = now
		end
		return cached
	end

	local hasMask = getElementData(player, "mascara") == true
	local helmet = getElementData(player, "accesorio:slot:casco")
	local hasHelmet = type(helmet) == "string" and helmet ~= ""
	local id = getElementData(player, "playerid") or "N/A"
	local name = getPlayerName(player):gsub("_", " ")
	local idUnico = tostring(getElementData(player, "idUnico") or "")
	if not idUnico:match("^[A-Za-z][A-Za-z][A-Za-z]$") then
		idUnico = ""
	else
		idUnico = idUnico:upper()
	end
	local gmDuty = getElementData(player, "account:gmduty") == true
	local vip = getElementData(player, "vip_colocado") == true
	local cor = getElementData(player, "Cor")
	local muerto = getElementData(player, "muerto")
	local esposado = getElementData(player, "esposado")
	local herido = getElementData(player, "arma_bloqueada")
	local level = tonumber(getElementData(player, "Level")) or 0
	local cinturon = getElementData(player, "player.cinturon") == true
		or getElementData(player, "Cinto") == true
	local hiddenFlag = getElementData(player, "spec") or getElementData(player, "collisionless")

	cached = {
		tick = now,
		vitalTick = now,
		hasMask = hasMask,
		hasHelmet = hasHelmet,
		id = id,
		name = name,
		idUnico = idUnico,
		characterID = tonumber(getElementData(player, "characterID")),
		gmDuty = gmDuty,
		vip = vip,
		cor = cor,
		muerto = muerto,
		esposado = esposado,
		herido = herido,
		level = level,
		cinturon = cinturon,
		hiddenFlag = hiddenFlag,
		hidden = hiddenFlag or getElementAlpha(player) == 0,
		hp = getElementHealth(player),
		armor = getPedArmor(player),
		input = getElementData(player, "nametag:input"),
	}
	playerStateCache[player] = cached
	return cached
end

local SEAT_LIFT = { [0] = 0.05, [1] = 0.32, [2] = 0.58, [3] = 0.84 }

local function getTagAnchor(player, px, py, pz)
	local veh = getPedOccupiedVehicle(player)
	if veh then
		local seat = getPedOccupiedVehicleSeat(player) or 0
		return px, py, pz + (SEAT_LIFT[seat] or (0.05 + (seat % 4) * 0.26)), true, veh
	end
	local now = getTickCount()
	local cached = boneCache[player]
	if cached and now - cached.tick < BONE_CACHE_MS then
		return cached.x, cached.y, cached.z, false, nil
	end
	local vx, vy, vz = getPedBonePosition(player, 4)
	if not vx then
		vx, vy, vz = px, py, pz + 0.7
	end
	boneCache[player] = { tick = now, x = vx, y = vy, z = vz }
	return vx, vy, vz, false, nil
end

local function stabilizeScreen(player, sx, sy, inVehicle)
	if inVehicle then
		screenSmooth[player] = nil
		return sx, sy
	end
	local prev = screenSmooth[player]
	if not prev then
		screenSmooth[player] = { x = sx, y = sy }
		return sx, sy
	end
	local dx, dy = sx - prev.x, sy - prev.y
	if dx * dx + dy * dy > 140 * 140 then
		prev.x, prev.y = sx, sy
		return sx, sy
	end
	prev.x = prev.x + dx * 0.45
	prev.y = prev.y + dy * 0.45
	return prev.x, prev.y
end

local function hasLineOfSightToPlayer(player, cx, cy, cz, vx, vy, vz)
	local now = getTickCount()
	local cached = losCache[player]
	if cached and now - cached.tick < LOS_CACHE_MS then
		return cached.ok
	end
	local ok = isLineOfSightClear(cx, cy, cz, vx, vy, vz, true, false, false, true, true, false, false, localPlayer)
	losCache[player] = { tick = now, ok = ok }
	return ok
end

local function pollLocalHudState()
	local now = getTickCount()
	if now - localHud.lastPoll < HUD_POLL_MS then
		return
	end
	localHud.lastPoll = now
	loginVisible = getElementData(localPlayer, "login:visible") == true
	localMuerto = getElementData(localPlayer, "muerto") == true
	hudShowingCache = type(isHudAvanzadoShowing) ~= "function" or isHudAvanzadoShowing() == true
	if loginVisible then
		localHud.needsDraw = false
		localHud.icons = {}
		return
	end

	local gm = getElementData(localPlayer, "account:gmduty") == true
	local vip = getElementData(localPlayer, "vip_colocado") == true
	local cinturon = getElementData(localPlayer, "player.cinturon") == true
		or getElementData(localPlayer, "Cinto") == true
	local mask = getElementData(localPlayer, "mascara")
	local armor = getPedArmor(localPlayer)
	local hp = getElementHealth(localPlayer)
	local localLevel = tonumber(getElementData(localPlayer, "Level")) or 0
	local newbieBadge = localLevel < 20

	local needsDraw = gm or vip or cinturon or mask or armor > 0 or hp < 30 or newbieBadge
	localHud.needsDraw = needsDraw

	if not needsDraw then
		localHud.icons = {}
		return
	end

	local icons = {}
	if gm then icons[#icons + 1] = gmIcon end
	if vip then icons[#icons + 1] = vipIcon end
	if newbieBadge then icons[#icons + 1] = newUserIcon end
	if cinturon then icons[#icons + 1] = cinturonIcon end
	if mask then icons[#icons + 1] = maskIcon end
	if armor > 0 then icons[#icons + 1] = armourIcon end
	if hp < 30 then icons[#icons + 1] = lowhpIcon end
	localHud.icons = icons
end

local function drawLocalHudIcons()
	local icons = localHud.icons
	local n = #icons
	if n == 0 then
		return
	end

	local iconW, iconH = 31, 35
	local spacing = 6
	local startX = screenW - 5
	local y = 4

	for i = 1, n do
		startX = startX - iconW
		dxDrawImage(startX, y, iconW, iconH, getIconTexture(icons[i]), 0, 0, 0, COL_WHITE)
		startX = startX - spacing
	end
end

--- Reserva vertical de las plaquitas top-right (para otros HUDs)
--- y=4 + iconH=35 → bottom = 39
function getPlacasHudIconsBottom()
	return 39
end

function getPlacasHudIconsRect()
	-- Ancho máx. aprox. 7 iconos: 5 + 7*31 + 6*6
	return screenW - 258, 4, 258, 35
end

local function isEvidenceOverlay()
	return mostrarNametags and localMuerto
end

local function viewerKnows(characterID)
	characterID = tonumber(characterID)
	if not characterID then
		return false
	end
	local known = getElementData(localPlayer, "crp_known")
	if type(known) ~= "table" then
		return false
	end
	return known[characterID] == true or known[tostring(characterID)] == true
end

local function nametagParts(state)
	local staffView = getElementData(localPlayer, "account:gmduty") == true
	local code = state.idUnico or ""
	if code ~= "" then
		code = "[#" .. code .. "]"
	end
	local match = "[" .. tostring(state.id or "?") .. "]"
	local covered = state.hasMask == true or state.hasHelmet == true
	local known = viewerKnows(state.characterID) and state.name and state.name ~= ""
	if covered or (not staffView and not known) then
		local who = covered and "Irreconocible" or "Desconocido"
		local line = match .. " " .. who
		if code ~= "" then
			line = line .. " " .. code
		end
		return line, "", false
	end
	local who = state.name or ""
	if known or who == "" then
		code = ""
	end
	if who ~= "" then
		return match .. " " .. who, code, false
	end
	if code ~= "" then
		return match, code, true
	end
	return match, "", false
end

local function drawNametagForPlayer(player, state, cx, cy, cz, ldx, ldy, ldz, evidence, px, py, pz)
	if state.hidden then
		return false
	end

	local vx, vy, vz, inVehicle, theirVeh = getTagAnchor(player, px, py, pz)
	local dx, dy, dz = vx - cx, vy - cy, vz - cz
	local distSq = dx * dx + dy * dy + dz * dz
	if distSq > drawDistSq then
		return false
	end

	local sx, sy = getScreenFromWorldPosition(vx, vy, vz + 0.7)
	if not sx or not sy then
		return false
	end
	sx, sy = stabilizeScreen(player, sx, sy, inVehicle)

	local sameVehicle = inVehicle and localVehicle and theirVeh == localVehicle
	if not evidence and not sameVehicle and not hasLineOfSightToPlayer(player, cx, cy, cz, vx, vy, vz) then
		return false
	end

	local postGUI = true
	local dist = math.sqrt(distSq)
	local tagScale = 1.15 - (dist / drawDistance) * 0.5
	local shadow = COL_SHADOW

	local color = COL_WHITE
	if state.gmDuty then
		local r, g, b = getPlayerNametagColor(player)
		color = tocolor(r, g, b)
	elseif state.vip then
		color = COL_VIP
	elseif state.cor then
		color = COL_COR
	end

	local aboveY = sy - 35 * tagScale

	if state.muerto then
		dxDrawText("[INCONSCIENTE]", sx + 1, aboveY + 1, sx + 1, aboveY + 1, shadow, tagScale, fuente, "center", "center", false, false, postGUI)
		dxDrawText("[INCONSCIENTE]", sx, aboveY, sx, aboveY, COL_INCONSCIENTE, tagScale, fuente, "center", "center", false, false, postGUI)
		aboveY = aboveY - 15 * tagScale
	end
	if state.esposado then
		dxDrawText("[ESPOSADO]", sx + 1, aboveY + 1, sx + 1, aboveY + 1, shadow, tagScale, fuente, "center", "center", false, false, postGUI)
		dxDrawText("[ESPOSADO]", sx, aboveY, sx, aboveY, COL_ESPOSADO, tagScale, fuente, "center", "center", false, false, postGUI)
		aboveY = aboveY - 15 * tagScale
	end
	if state.herido then
		dxDrawText("[RECIEN HERIDO]", sx + 1, aboveY + 1, sx + 1, aboveY + 1, shadow, tagScale, fuente, "center", "center", false, false, postGUI)
		dxDrawText("[RECIEN HERIDO]", sx, aboveY, sx, aboveY, COL_HERIDO, tagScale, fuente, "center", "center", false, false, postGUI)
		aboveY = aboveY - 15 * tagScale
	end

	local nameText, code, idsOnly = nametagParts(state)
	local codeScale = idsOnly and tagScale or (tagScale * 0.72)
	if nameText and code ~= "" then
		local nameW = dxGetTextWidth(nameText, tagScale, fuente)
		local codeW = dxGetTextWidth(code, codeScale, fuente)
		local gap = 5 * tagScale
		local left = sx - (nameW + gap + codeW) / 2
		local codeX = left + nameW + gap
		local codeY = idsOnly and sy or (sy - 8 * uiScale * tagScale)
		dxDrawText(nameText, left + 1, sy + 1, left + 1, sy + 1, shadow, tagScale, fuente, "left", "center", false, false, postGUI)
		dxDrawText(nameText, left, sy, left, sy, color, tagScale, fuente, "left", "center", false, false, postGUI)
		dxDrawText(code, codeX + 1, codeY + 1, codeX + 1, codeY + 1, shadow, codeScale, fuente, "left", "center", false, false, postGUI)
		dxDrawText(code, codeX, codeY, codeX, codeY, color, codeScale, fuente, "left", "center", false, false, postGUI)
	elseif nameText then
		dxDrawText(nameText, sx + 1, sy + 1, sx + 1, sy + 1, shadow, tagScale, fuente, "center", "center", false, false, postGUI)
		dxDrawText(nameText, sx, sy, sx, sy, color, tagScale, fuente, "center", "center", false, false, postGUI)
	elseif code ~= "" then
		dxDrawText(code, sx + 1, sy + 1, sx + 1, sy + 1, shadow, codeScale, fuente, "center", "center", false, false, postGUI)
		dxDrawText(code, sx, sy, sx, sy, color, codeScale, fuente, "center", "center", false, false, postGUI)
	end

	local iconCount = 0
	local iconList = {}

	if state.hp < 30 then
		iconCount = iconCount + 1
		iconList[iconCount] = lowhpIcon
	end
	if state.armor > 0 then
		iconCount = iconCount + 1
		iconList[iconCount] = armourIcon
	end
	if state.hasMask then
		iconCount = iconCount + 1
		iconList[iconCount] = maskIcon
	end
	if state.gmDuty then
		iconCount = iconCount + 1
		iconList[iconCount] = gmIcon
	end
	if state.vip then
		iconCount = iconCount + 1
		iconList[iconCount] = vipIcon
	end
	if state.level < 20 then
		iconCount = iconCount + 1
		iconList[iconCount] = newUserIcon
	end
	if state.cinturon then
		iconCount = iconCount + 1
		iconList[iconCount] = cinturonIcon
	end
	local input = state.input
	if input == "console" then
		iconCount = iconCount + 1
		iconList[iconCount] = consoleIcon
	elseif input == "chat" then
		iconCount = iconCount + 1
		iconList[iconCount] = chatIcon
	end

	if iconCount > 0 then
		local iconSize = 22 * tagScale
		local spacing = 5
		local totalWidth = (iconSize * iconCount) + (spacing * (iconCount - 1))
		local startX = sx - totalWidth / 2
		local y = sy - 55 * tagScale

		for i = 1, iconCount do
			dxDrawImage(startX, y, iconSize, iconSize, getIconTexture(iconList[i]), 0, 0, 0, COL_WHITE, postGUI)
			startX = startX + iconSize + spacing
		end
	end
	return true
end

local function drawEvidenceInfoOverlay(postGUI)
	postGUI = postGUI == true

	local y = screenH - 28
	local bottom = screenH
	local fpsText = "FPS: " .. tostring(getDisplayedFps())
	local fpsW = math.max(dxGetTextWidth(fpsText, 1, fuente) + 8, 70)
	local fpsRight = screenW - 10
	local fpsLeft = fpsRight - fpsW

	dxDrawText(
		fpsText,
		fpsLeft, y, fpsRight, bottom,
		tocolor(0, 255, 0, 255),
		1, fuente, "right", "top",
		false, false, postGUI, true
	)
end

local function drawNametagsOverhead()
	local cx, cy, cz, lx, ly, lz = getCameraMatrix()
	camCache.cx, camCache.cy, camCache.cz = cx, cy, cz
	camCache.lx, camCache.ly, camCache.lz = lx, ly, lz
	camCache.tick = getTickCount()
	local ldx, ldy, ldz = lx - cx, ly - cy, lz - cz
	local evidence = isEvidenceOverlay()
	localVehicle = getPedOccupiedVehicle(localPlayer)
	local drawn = 0
	local n = #g_StreamedInPlayers
	for i = 1, n do
		if drawn >= MAX_NAMETAGS then
			break
		end
		local player = g_StreamedInPlayers[i]
		if isElement(player) then
			local px, py, pz = getElementPosition(player)
			local dx, dy, dz = px - cx, py - cy, pz - cz
			if dx * dx + dy * dy + dz * dz <= drawDistSq
				and (dx * ldx + dy * ldy + dz * ldz) >= 0 then
				local state = getCachedPlayerState(player)
				if drawNametagForPlayer(player, state, cx, cy, cz, ldx, ldy, ldz, evidence, px, py, pz) then
					drawn = drawn + 1
				end
			end
		end
	end
end

local function loginPanelBlocksPlacas()
	return loginVisible
end

-- Declaración adelantada: syncRenderHandler está arriba del cuerpo; sin esto onPlacasRender es global nil
local onPlacasRender
local lastInputMode = false

local function syncLocalInputState()
	local mode = ""
	if isConsoleActive() then
		mode = "console"
	elseif isChatBoxInputActive() then
		mode = "chat"
	end
	if mode == lastInputMode then
		return
	end
	lastInputMode = mode
	triggerServerEvent("hud:nametagInput", localPlayer, mode)
end

local function syncRenderHandler()
	local need = mostrarNametags or localHud.needsDraw
	if need and not g_renderActive then
		addEventHandler("onClientRender", root, onPlacasRender, false, "low-6")
		g_renderActive = true
	elseif not need and g_renderActive then
		removeEventHandler("onClientRender", root, onPlacasRender)
		g_renderActive = false
	end
end

onPlacasRender = function()
	if loginPanelBlocksPlacas() then
		return
	end

	if mostrarNametags then
		drawNametagsOverhead()
	end

	if localHud.needsDraw and hudShowingCache then
		drawLocalHudIcons()
	end
end

-- F2 alterna nametags (queda guardado)
local function toggleNametagsF2()
	mostrarNametags = not mostrarNametags
	saveNametagPref(mostrarNametags)
	playerStateCache = {}
	losCache = {}
	boneCache = {}
	screenSmooth = {}
	if mostrarNametags then
		camCache.cx, camCache.cy, camCache.cz = getCameraMatrix()
		camCache.tick = getTickCount()
	end
	syncRenderHandler()
end

bindKey("F2", "down", toggleNametagsF2)

addEventHandler("onClientElementStreamIn", root, function()
	if getElementType(source) == "player" and source ~= localPlayer then
		addStreamedPlayer(source)
	end
end)

addEventHandler("onClientElementStreamOut", root, function()
	if getElementType(source) == "player" then
		removeStreamedPlayer(source)
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	screenW, screenH = guiGetScreenSize()
	uiScale = screenW / baseX
	mostrarNametags = loadNametagPref()

	local preload = {
		gmIcon, maskIcon, armourIcon, lowhpIcon, vipIcon,
		cinturonIcon, newUserIcon, chatIcon, consoleIcon,
	}
	for i = 1, #preload do
		getIconTexture(preload[i])
	end

	for _, player in ipairs(getElementsByType("player")) do
		if player ~= localPlayer then
			hideNativeNametag(player)
			if isElementStreamedIn(player) then
				addStreamedPlayer(player)
			end
		end
	end

	pollLocalHudState()
	syncRenderHandler()
	setTimer(pruneStreamedList, STREAM_PRUNE_MS, 0)
	setTimer(syncLocalInputState, 80, 0)
	setTimer(function()
		pollLocalHudState()
		syncRenderHandler()
	end, HUD_POLL_MS, 0)
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
	if dataName == "login:visible" then
		loginVisible = getElementData(localPlayer, "login:visible") == true
		localHud.lastPoll = 0
		pollLocalHudState()
		syncRenderHandler()
	elseif dataName == "muerto" then
		localMuerto = getElementData(localPlayer, "muerto") == true
	end
end)

addEventHandler("onClientRestore", root, function()
	screenW, screenH = guiGetScreenSize()
	uiScale = screenW / baseX
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	for _, tex in pairs(iconTextures) do
		if isElement(tex) then
			destroyElement(tex)
		end
	end
	iconTextures = {}
end)

addEvent("nmtgs:addPlayer", true)
addEventHandler("nmtgs:addPlayer", root, function(player)
	if isElement(player) and player ~= localPlayer then
		addStreamedPlayer(player)
	end
end)

-- Anillos 3D de voz (el modo de voz se muestra en el panel HUD, no abajo)
local jugadoresHablando = {}
local speakingCount = 0
local voiceRenderAttached = false
local ringTexture = dxCreateTexture(ASSET .. "checkpoint_ring.png")
local RING_DIST_SQ = 25 * 25

local function onVoiceRingsRender()
    local tick = getTickCount()
    local lx, ly, lz = getElementPosition(localPlayer)
    for player in pairs(jugadoresHablando) do
        if isElement(player) then
            local x, y, z = getElementPosition(player)
            local dxp, dyp, dzp = x - lx, y - ly, z - lz
            if dxp * dxp + dyp * dyp + dzp * dzp <= RING_DIST_SQ then
                local pulse = (math.sin(tick / 250) + 1) / 2
                local size = 1.15 + (pulse * 0.18)
                local alpha = 180 + (pulse * 75)
                local groundZ = z - 0.96
                local angle = math.rad((-tick * 0.18) % 360)
                local dx = math.cos(angle) * (size / 2)
                local dy = math.sin(angle) * (size / 2)

                dxDrawMaterialLine3D(
                    x - dx, y - dy, groundZ,
                    x + dx, y + dy, groundZ,
                    ringTexture, size + 0.18,
                    tocolor(255, 0, 0, 35),
                    x, y, groundZ + 1
                )
                dxDrawMaterialLine3D(
                    x - dx, y - dy, groundZ,
                    x + dx, y + dy, groundZ,
                    ringTexture, size,
                    tocolor(255, 0, 0, alpha),
                    x, y, groundZ + 1
                )
            end
        else
            jugadoresHablando[player] = nil
            speakingCount = math.max(0, speakingCount - 1)
        end
    end
    if speakingCount <= 0 and voiceRenderAttached then
        removeEventHandler("onClientRender", root, onVoiceRingsRender)
        voiceRenderAttached = false
    end
end

local function ensureVoiceRender()
    if speakingCount > 0 and not voiceRenderAttached then
        addEventHandler("onClientRender", root, onVoiceRingsRender)
        voiceRenderAttached = true
    end
end

local function clearSpeaker(player)
    if jugadoresHablando[player] then
        jugadoresHablando[player] = nil
        speakingCount = math.max(0, speakingCount - 1)
    end
    if speakingCount <= 0 and voiceRenderAttached then
        removeEventHandler("onClientRender", root, onVoiceRingsRender)
        voiceRenderAttached = false
    end
end

addEventHandler("onClientPlayerVoiceStart", root, function()
    if not jugadoresHablando[source] then
        speakingCount = speakingCount + 1
    end
    jugadoresHablando[source] = true
    ensureVoiceRender()
end)

addEventHandler("onClientPlayerVoiceStop", root, function()
    clearSpeaker(source)
end)

addEventHandler("onClientPlayerQuit", root, function()
    clearSpeaker(source)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if isElement(ringTexture) then
        destroyElement(ringTexture)
        ringTexture = nil
    end
end)

SETTINGS_REFRESH = 2000 -- Interval in which team channels are refreshed, in MS.
bShowChatIcons = false

voicePlayers = {}
local voiceStreams = {}
globalMuted = {}

-- Estados voice
-- Radio: proximidad local normal (15m) + red de walkie a misma frecuencia.
-- Antes distancia=5 silenciaba a casi todos aunque el server enviara hasta 35m.
local estadosVoice = {
	{ nombre = "Susurrando", distancia = 2.5, color = {255, 255, 255} },
	{ nombre = "Hablando", distancia = 15, color = {255, 255, 255} },
	{ nombre = "Gritando", distancia = 30, color = {255, 255, 255} },
	{ nombre = "Llamada", distancia = 5, color = {100, 200, 255} },
	{ nombre = "Radio", distancia = 15, color = {255, 255, 255} },
}

local PROXIMITY_FALLBACK = 15

local estadoActual = 2
local MODO_RADIO = 5
local letraToggle = "X"
local letraHablar = "Z"

-- Pose radio: valores editables en vivo con /radiotune (c_radio_config.lua)

local function shouldSkipVoiceState(idx)
	if idx == 4 and getElementData(localPlayer, "phone:inCall") ~= true then
		return true
	end
	if idx == MODO_RADIO and not isRadioEquipped(localPlayer) then
		return true
	end
	return false
end

local zRadioHeld = false

local function isRadioPttContext(player)
	player = player or localPlayer
	if getElementData(player, "radio:Estado") ~= true then
		return false
	end
	local est = getElementData(player, "voice:Estado")
	return est and est.nombre == "Radio"
end

local function releaseStuckMicrophone()
	voicePlayers[localPlayer] = nil
end

local function applyVoiceStateIndex(idx)
	estadoActual = idx
	setElementData(localPlayer, "voice:Estado", estadosVoice[estadoActual])
end

local function setRadioVoiceMode(active)
	if active then
		applyVoiceStateIndex(MODO_RADIO)
	else
		if estadoActual == MODO_RADIO then
			applyVoiceStateIndex(2)
		end
	end
end

local lastRadioBeepTick = 0

local function playRadioBeep()
	local now = getTickCount()
	if now - lastRadioBeepTick < 250 then return end
	lastRadioBeepTick = now
	local sound = playSound("bep.mp3")
	if sound then
		setSoundVolume(sound, 0.2)
	end
end

local function applyRadioBones(player)
	if not isElement(player) then return end
	local bones = getRadioBoneAnimTable()
	for bone, rot in pairs(bones) do
		setElementBoneRotation(player, bone, rot[1], rot[2], rot[3])
	end
	updateElementRpHAnim(player)
end

local function isLocalRadioPttDown()
	if not isRadioPttContext() then
		return false
	end
	return zRadioHeld or getKeyState("z") or getKeyState("Z")
end

local function isLocalLoggedIn()
	local ok, logged = pcall(function()
		return exports.players:isLoggedIn()
	end)
	return ok and logged == true
end

bindKey(letraHablar, "down", function()
	if not isLocalLoggedIn() then return end
	if isRadioPttContext() then
		zRadioHeld = true
		playRadioBeep()
		syncRadioPoseHandler()
	end
end)
bindKey(letraHablar, "up", function()
	zRadioHeld = false
	syncRadioPoseHandler()
end)
bindKey(letraToggle, "down", function()
	if not isLocalLoggedIn() then return end
	-- No borrar voicePlayers del local si está hablando (rompe isTalking/HUD)

	local tries = 0
	repeat
		estadoActual = estadoActual + 1
		if estadoActual > #estadosVoice then
			estadoActual = 1
		end
		tries = tries + 1
	until not shouldSkipVoiceState(estadoActual) or tries > #estadosVoice

	setElementData(localPlayer, "voice:Estado", estadosVoice[estadoActual])
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName, oldValue)
	if dataName ~= "radio:Estado" then return end
	local radioOn = getElementData(localPlayer, "radio:Estado") == true
	if radioOn and oldValue ~= true then
		applyVoiceStateIndex(MODO_RADIO)
	elseif not radioOn and estadoActual == MODO_RADIO then
		applyVoiceStateIndex(2)
	end
end)

addEventHandler("onClientPlayerVoiceStart", localPlayer, function()
	voicePlayers[localPlayer] = true
	local est = getElementData(localPlayer, "voice:Estado")
	if est and est.nombre == "Radio" then
		if getElementData(localPlayer, "radio:Estado") ~= true then
			applyVoiceStateIndex(2)
		end
	end
	syncRadioPoseHandler()
end)

addEventHandler("onClientPlayerVoiceStart", root, function()
	if source == localPlayer then
		return
	end

	if not isElement(source) or getElementType(source) ~= "player" then
		cancelEvent()
		return
	end
	if not isLocalLoggedIn() then
		cancelEvent()
		return
	end
	if getElementData(source, "muerto") == true then
		cancelEvent()
		return
	end

	-- Si el paquete llegó, el server ya filtró proximidad → oír siempre.
	-- (Antes: volume 0 por distancia/interior client ≠ anillo por elementData sin audio.)
	local inCall = getElementData(localPlayer, "phone:inCall") == true
	local sourceInCall = getElementData(source, "phone:inCall") == true
	if inCall or sourceInCall then
		local myPartnerName = getElementData(localPlayer, "phone:callPartnerName")
		local sourcePartnerName = getElementData(source, "phone:callPartnerName")
		local sourceName = getPlayerName(source)
		local myName = getPlayerName(localPlayer)
		if (myPartnerName and sourceName == myPartnerName)
			or (sourcePartnerName and sourcePartnerName == myName) then
			setSoundVolume(source, 3)
			voicePlayers[source] = true
			syncRadioPoseHandler()
			return
		end
	end

	local estadoWalkieEmisor = getElementData(source, "radio:Estado")
	local estadoWalkieReceptor = getElementData(localPlayer, "radio:Estado")
	local estSrc = getElementData(source, "voice:Estado")
	local frecEmisor = getElementData(source, "radio:FrecuenciaActiva")
	local frecReceptor = getElementData(localPlayer, "radio:FrecuenciaActiva")
	local sameFreq = (frecEmisor == frecReceptor)
		or (tonumber(frecEmisor) and tonumber(frecReceptor) and tonumber(frecEmisor) == tonumber(frecReceptor))
	local radioLink = sameFreq and estadoWalkieReceptor == true and estadoWalkieEmisor == true
		and type(estSrc) == "table" and estSrc.nombre == "Radio"

	if radioLink then
		setSoundVolume(source, 2.5)
	else
		setSoundVolume(source, 4)
	end
	voicePlayers[source] = true
	syncRadioPoseHandler()
end)

--[[
addEventHandler("onClientPlayerVoiceStream", root, function(stream)
    if (voicePlayers[source]) then
        -- Obtenemos la posición del personaje que está hablando
        local sX, sY, sZ = getElementPosition(source)
        -- Creamos un nuevo flujo de audio en la posición del personaje
        local voiceStream = playSound3D(stream, sX, sY, sZ, true)
		local rango = tonumber(getElementData(source, "voice:Estado").distancia or 10)

        -- Configuramos el volumen y la distancia de audición del sonido
        setSoundMaxDistance(voiceStream, rango)
        setSoundVolume(voiceStream, 1.0)

        -- Almacenamos el flujo de audio en la tabla
        voiceStreams[source] = voiceStream

        -- Detenemos el flujo de audio original del evento "onClientPlayerVoiceStream"
        cancelEvent()
    end
end)
]]

addEventHandler ( "onClientPlayerVoiceStop", root,
	function()
		local voiceStream = voiceStreams[source]
		if (voiceStream) and (isElement(voiceStream)) then
			stopSound(voiceStream)
		end
		voiceStreams[source] = nil
		voicePlayers[source] = nil
		syncRadioPoseHandler()
	end
)

addEventHandler ( "onClientPlayerQuit", root,
	function()
		local voiceStream = voiceStreams[source]
		if (voiceStream) and (isElement(voiceStream)) then
			stopSound(voiceStream)
		end
		voiceStreams[source] = nil
		voicePlayers[source] = nil
		syncRadioPoseHandler()
	end
)
---

function isTalking(player)
	if (voicePlayers[player]) then
		return true
	end
	return false
end

function configurarVozAlEntrar(player, toggle)
	player = isElement(player) and player or localPlayer
	-- Al entrar siempre modo Hablando (salvo radio ya encendida)
	if toggle ~= false then
		if getElementData(localPlayer, "radio:Estado") == true then
			estadoActual = MODO_RADIO
		else
			estadoActual = 2
		end
	end
	setElementData(player, "voice:Estado", estadosVoice[estadoActual])
end
addEvent("voice:ConfigurarVozAlEntrar", true)
addEventHandler("voice:ConfigurarVozAlEntrar", localPlayer, configurarVozAlEntrar)

function desactivarVozAlMorir(player)
	voicePlayers[player] = nil
end
addEvent("voice:DesactivarVozAlMorir", true)
addEventHandler("voice:DesactivarVozAlMorir", root, desactivarVozAlMorir)

function checkValidPlayer ( player )
	if not isElement(player) or getElementType(player) ~= "player" then
		outputDebugString ( "is/setPlayerVoiceMuted: Bad 'player' argument", 2 )
		return false
	end
	return true
end

---

-- Animación de radio: solo mientras alguien usa PTT (no recorrer todos los jugadores cada frame)
local radioPoseHandlerActive = false

local function needsRadioPoseHandler()
	if isRadioTunePreviewActive() or zRadioHeld then
		return true
	end
	for player in pairs(voicePlayers) do
		if player ~= localPlayer and isRadioPttContext(player) then
			return true
		end
	end
	return false
end

local function onRadioPedsProcessed()
	if isLocalRadioPttDown() or isRadioTunePreviewActive() then
		applyRadioBones(localPlayer)
	end
	for player in pairs(voicePlayers) do
		if player ~= localPlayer and isRadioPttContext(player) then
			applyRadioBones(player)
		end
	end
end

function syncRadioPoseHandler()
	local need = needsRadioPoseHandler()
	if need and not radioPoseHandlerActive then
		radioPoseHandlerActive = true
		addEventHandler("onClientPedsProcessed", root, onRadioPedsProcessed, false, "high+50")
	elseif not need and radioPoseHandlerActive then
		radioPoseHandlerActive = false
		removeEventHandler("onClientPedsProcessed", root, onRadioPedsProcessed)
	end
end

addEventHandler("onClientResourceStop", resourceRoot, function()
	if radioPoseHandlerActive then
		removeEventHandler("onClientPedsProcessed", root, onRadioPedsProcessed)
		radioPoseHandlerActive = false
	end
end)

setTimer(function()
	bShowChatIcons = getElementData(resourceRoot, "show_chat_icon", show_chat_icon)
end, SETTINGS_REFRESH, 0)

addEventHandler("onClientResourceStart", resourceRoot, function()
	-- Asegurar PTT nativo en Z (chat también lo bindea; refuerzo por si chat no cargó)
	unbindKey("z", "down", "voiceptt")
	bindKey("z", "down", "voiceptt")

	-- Asegurar modo por defecto aunque el evento de login llegue tarde
	if not getElementData(localPlayer, "voice:Estado") then
		applyVoiceStateIndex(2)
	end
	if getElementData(localPlayer, "radio:Estado") == true then
		setRadioVoiceMode(true)
	end
	syncRadioPoseHandler()
	-- Limpieza única: objetos 1943 del sistema visual viejo de voice
	setTimer(function()
		local attachRes = getResourceFromName("crp_attach")
		if not attachRes or getResourceState(attachRes) ~= "running" then return end
		if not exports.crp_attach or not exports.crp_attach.getAttacheds then return end
		local me = localPlayer
		for _, obj in ipairs(exports.crp_attach:getAttacheds(me) or {}) do
			if isElement(obj) and getElementType(obj) == "object" and getElementModel(obj) == 1943 then
				pcall(function() exports.crp_attach:detach(obj) end)
				destroyElement(obj)
			end
		end
	end, 3000, 1)
end)

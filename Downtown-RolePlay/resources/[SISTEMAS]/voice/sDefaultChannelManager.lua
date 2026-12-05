--[[
  Broadcast de voz por proximidad (NO a root).
  - Misma dimensión basta (interior a menudo desincroniza y deja pares mudos).
  - Al hablar se fuerza refresh inmediato (anillo puede verse por elementData sin audio).
]]

if isVoiceEnabled() then
	local VOICE_RANGE_MAX = 45
	local VOICE_RANGE_MIN = 18
	local BROADCAST_REFRESH = 1000
	local lastBroadcastKey = {}

	local function freqsEqual(a, b)
		if a == nil or b == nil then
			return false
		end
		if a == b then
			return true
		end
		local na, nb = tonumber(a), tonumber(b)
		return na ~= nil and nb ~= nil and na == nb
	end

	local function getPlayerVoiceRange(player)
		local est = getElementData(player, "voice:Estado")
		local base = 15
		if type(est) == "table" and tonumber(est.distancia) then
			base = tonumber(est.distancia)
		end
		-- Mínimo generoso: evita pares mudos por Susurrando/desync de pos
		return math.min(VOICE_RANGE_MAX, math.max(VOICE_RANGE_MIN, base + 10))
	end

	local function targetsKey(targets)
		if not targets or #targets == 0 then
			return ""
		end
		local ids = {}
		for i = 1, #targets do
			ids[i] = tostring(targets[i])
		end
		table.sort(ids)
		return table.concat(ids, ",")
	end

	local function clearVoiceIgnore(player)
		if isElement(player) then
			setPlayerVoiceIgnoreFrom(player, nil)
		end
	end

	local function buildVoiceTargets(player)
		local targets = {}
		local seen = {}

		local function add(p)
			if p and p ~= player and isElement(p) and not seen[p] then
				seen[p] = true
				targets[#targets + 1] = p
			end
		end

		local px, py, pz = getElementPosition(player)
		local dim = getElementDimension(player)
		local range = getPlayerVoiceRange(player)

		local radioOn = getElementData(player, "radio:Estado") == true
		local myFreq = getElementData(player, "radio:FrecuenciaActiva")
		local est = getElementData(player, "voice:Estado")
		local radioMode = radioOn and type(est) == "table" and est.nombre == "Radio"

		local callPartner = getElementData(player, "phone:callPartner")
		if callPartner and isElement(callPartner) then
			add(callPartner)
		end

		-- Solo dimensión: el interior client/server a menudo no coincide
		local nearby = getElementsWithinRange(px, py, pz, range, "player")
		for i = 1, #nearby do
			local other = nearby[i]
			if other ~= player and getElementDimension(other) == dim then
				local ox, oy, oz = getElementPosition(other)
				if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) <= range then
					add(other)
				end
			end
		end

		if radioMode then
			local players = getElementsByType("player")
			for i = 1, #players do
				local other = players[i]
				if other ~= player and not seen[other] and getElementData(other, "radio:Estado") == true then
					if freqsEqual(myFreq, getElementData(other, "radio:FrecuenciaActiva")) then
						add(other)
					end
				end
			end
		end

		return targets
	end

	function refreshPlayerVoiceBroadcast(player, force)
		if not isElement(player) or getElementType(player) ~= "player" then
			return false
		end
		-- Canal numérico stuck: salir a proximidad
		local ch = getPlayerChannel and getPlayerChannel(player)
		if tonumber(ch) then
			playerChannels[player] = root
		end
		if globalMuted and globalMuted[player] then
			if lastBroadcastKey[player] ~= "__muted__" or force then
				lastBroadcastKey[player] = "__muted__"
				setPlayerVoiceBroadcastTo(player, {})
			end
			return true
		end

		local targets = buildVoiceTargets(player)
		local key = targetsKey(targets)
		if not force and lastBroadcastKey[player] == key then
			return true
		end
		lastBroadcastKey[player] = key
		setPlayerVoiceBroadcastTo(player, targets)
		playerChannels[player] = root
		return true
	end

	--- Al pulsar PTT: refresh del emisor + de cercanos (bidireccional).
	local function refreshTalkGraph(player)
		if not isElement(player) then
			return
		end
		clearVoiceIgnore(player)
		refreshPlayerVoiceBroadcast(player, true)
		local px, py, pz = getElementPosition(player)
		local dim = getElementDimension(player)
		local list = getElementsWithinRange(px, py, pz, VOICE_RANGE_MAX, "player")
		for i = 1, #list do
			local other = list[i]
			if other ~= player and isElement(other) and getElementDimension(other) == dim then
				local ox, oy, oz = getElementPosition(other)
				if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) <= VOICE_RANGE_MAX then
					refreshPlayerVoiceBroadcast(other, true)
				end
			end
		end
	end

	-- El cliente no debe escribir elementData ni disparar eventos al hablar (lo detecta el AC)
	addEventHandler("onPlayerVoiceStart", root, function()
		refreshTalkGraph(source)
		setElementData(source, "voice:hablando", true)
	end)

	addEventHandler("onPlayerVoiceStop", root, function()
		if isElement(source) then
			setElementData(source, "voice:hablando", false)
		end
	end)

	addEvent("voice:pttStart", true)
	addEventHandler("voice:pttStart", root, function() end)

	addEventHandler("onPlayerJoin", root, function()
		playerChannels[source] = root
		lastBroadcastKey[source] = nil
		clearVoiceIgnore(source)
		setPlayerVoiceBroadcastTo(source, {})
	end)

	addEventHandler("onPlayerQuit", root, function()
		lastBroadcastKey[source] = nil
	end)

	addEventHandler("onPlayerSpawn", root, function()
		clearVoiceIgnore(source)
		refreshPlayerVoiceBroadcast(source, true)
	end)

	addEventHandler("onElementDataChange", root, function(dataName, oldValue)
		if not isElement(source) or getElementType(source) ~= "player" then
			return
		end
		if dataName == "voice:Estado" or dataName == "radio:Estado"
			or dataName == "radio:FrecuenciaActiva" or dataName == "phone:inCall"
			or dataName == "phone:callPartner" then
			refreshPlayerVoiceBroadcast(source, true)
		end
	end)

	addEventHandler("onResourceStart", resourceRoot, function()
		local list = getElementsByType("player")
		for i = 1, #list do
			clearVoiceIgnore(list[i])
		end
		refreshPlayers()
	end)

	function refreshPlayers()
		local list = getElementsByType("player")
		for i = 1, #list do
			refreshPlayerVoiceBroadcast(list[i], false)
		end
	end

	setTimer(refreshPlayers, BROADCAST_REFRESH, 0)

	function setPlayerDefaultChannel(player)
		clearVoiceIgnore(player)
		return refreshPlayerVoiceBroadcast(player, true)
	end

	function setPlayerInternalChannel(player, element)
		if playerChannels[player] == element then
			return false
		end
		playerChannels[player] = element
		if element == root then
			refreshPlayerVoiceBroadcast(player, true)
		else
			lastBroadcastKey[player] = nil
			setPlayerVoiceBroadcastTo(player, element)
		end
		return true
	end
end

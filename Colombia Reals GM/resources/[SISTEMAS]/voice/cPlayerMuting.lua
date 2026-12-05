local DATA_NAME = "voice:chatting"
local xmlCache = {}

local VOICE_IDLE = {
	type = "image",
	src = ":voice/images/voice_small.png",
	color = tocolor(255,255,255,64),
	width = 20,
	height = 20,
}

local VOICE_CHATTING = {
	type = "image",
	src = ":voice/images/voice_small.png",
	color = tocolor(255,255,255,255),
	width = 20,
	height = 20,
}

local VOICE_MUTED = {
	type = "image",
	src = ":voice/images/voice_small_muted.png",
	color = tocolor(255,255,255,255),
	width = 20,
	height = 20,
}


addEventHandler ( "onClientPlayerVoiceStart", root,
	function()
		if globalMuted[source] then
			cancelEvent()
			return
		end
		setElementData ( source, DATA_NAME, VOICE_CHATTING, false )
	end
)

addEventHandler ( "onClientPlayerVoiceStop", root,
	function()
		setElementData ( source, DATA_NAME, VOICE_IDLE, false )
	end
)

--Mute a remote player for the local player only.  It informs the server as an optimization, so speech is never sent.
function setPlayerVoiceMuted ( player, muted, synchronise )
	if not checkValidPlayer ( player ) then return false end
	if player == localPlayer then return false end

	if muted and not globalMuted[player] then
		globalMuted[player] = true
		addMutedToXML ( player )
		setElementData ( player, DATA_NAME, VOICE_MUTED, false )
		if synchronise ~= false then
			triggerServerEvent ( "voice_mutePlayerForPlayer", player )
		end
	elseif not muted and globalMuted[player] then
		globalMuted[player] = nil
		removeMutedFromXML ( player )
		setElementData ( player, DATA_NAME, VOICE_IDLE, false )
		if synchronise ~= false then
			triggerServerEvent ( "voice_unmutePlayerForPlayer", player )
		end
	end
	return false
end

function isPlayerVoiceMuted ( player )
	if not checkValidPlayer ( player ) then return false end
	return not not globalMuted[player]
end


local function resolveVoiceTarget(arg)
	if not arg or arg == "" then
		return nil
	end
	local id = tonumber(arg)
	if id then
		for _, p in ipairs(getElementsByType("player")) do
			if tonumber(getElementData(p, "playerid")) == id then
				return p
			end
		end
		return nil
	end
	local byName = getPlayerFromName(arg)
	if byName then
		return byName
	end
	-- Nombre parcial
	local needle = tostring(arg):lower()
	local match
	for _, p in ipairs(getElementsByType("player")) do
		if getPlayerName(p):lower():find(needle, 1, true) then
			if match then
				return nil -- ambiguo
			end
			match = p
		end
	end
	return match
end

local function playerLabel(player)
	local id = tonumber(getElementData(player, "playerid")) or "?"
	return ("[%s] %s"):format(tostring(id), getPlayerName(player):gsub("_", " "))
end

--Muting commands (por ID de jugador o nombre)
addCommandHandler("mutevoice",
	function(cmd, target)
		if not target then
			outputConsole("Uso: /mutevoice <id|nombre>")
			outputChatBox("Uso: /mutevoice <id|nombre>", 255, 200, 80)
			return
		end

		local player = resolveVoiceTarget(target)
		if not player then
			outputConsole("mutevoice: No se encontró jugador '" .. tostring(target) .. "'")
			outputChatBox("mutevoice: No se encontró ese ID/jugador.", 255, 80, 80)
			return
		end

		if player == localPlayer then
			outputConsole("mutevoice: No puedes mutearte a ti mismo.")
			return
		end

		if isPlayerVoiceMuted(player) then
			outputConsole("mutevoice: " .. playerLabel(player) .. " ya está muteado.")
			return
		end

		setPlayerVoiceMuted(player, true)
		outputConsole("mutevoice: Muteado " .. playerLabel(player))
		outputChatBox("Voz muteada: " .. playerLabel(player), 255, 180, 80)
	end
)

addCommandHandler("unmutevoice",
	function(cmd, target)
		if not target then
			outputConsole("Uso: /unmutevoice <id|nombre>")
			outputChatBox("Uso: /unmutevoice <id|nombre>", 255, 200, 80)
			return
		end

		local player = resolveVoiceTarget(target)
		if not player then
			outputConsole("unmutevoice: No se encontró jugador '" .. tostring(target) .. "'")
			outputChatBox("unmutevoice: No se encontró ese ID/jugador.", 255, 80, 80)
			return
		end

		if not isPlayerVoiceMuted(player) then
			outputConsole("unmutevoice: " .. playerLabel(player) .. " no estaba muteado.")
			return
		end

		setPlayerVoiceMuted(player, false)
		outputConsole("unmutevoice: Desmuteado " .. playerLabel(player))
		outputChatBox("Voz desmuteada: " .. playerLabel(player), 120, 220, 120)
	end
)

--Scoreboard/muted player list hook

addEventHandler ( "onClientResourceStart", resourceRoot,
	function()
		if isVoiceEnabled() then
			cacheMutedFromXML ()

			local notifyServerPlayers = {}
			for i,player in ipairs(getElementsByType"player") do
				if xmlCache[getPlayerName(player)] then
					-- Don't synchronise the player muting.  Instead let's send one bigger packet
					setPlayerVoiceMuted ( player, true, false )
					table.insert(notifyServerPlayers,player)
				end
				setElementData ( player, DATA_NAME, isPlayerVoiceMuted ( player ) and VOICE_MUTED or VOICE_IDLE, false )
			end
			if #notifyServerPlayers ~= 0 then
				triggerServerEvent ( "voice_muteTableForPlayer", localPlayer, notifyServerPlayers )
			end

			addEventHandler("onClientPlayerJoin", root, handleJoinedPlayer)
		end
	end
)

function handleJoinedPlayer()
	player = source
	if xmlCache[getPlayerName(player)] then
		setPlayerVoiceMuted ( player, true )
	end
	setElementData ( player, DATA_NAME, isPlayerVoiceMuted ( player ) and VOICE_MUTED or VOICE_IDLE, false )
end


function scoreboardClick ( row, x, y, columnName )

	if getElementType(source) == "player" and columnName == DATA_NAME then
		local player = source
		if player == localPlayer then return end

		setPlayerVoiceMuted ( player, not isPlayerVoiceMuted ( player ) )
		exports.scoreboard:scoreboardForceUpdate()
	end
end


--Player muting XML parsing
function cacheMutedFromXML ()
	local file = xmlLoadFile ( "mutedlist.xml" )
	if not file then return end

	local nodes = xmlNodeGetChildren ( file )
	for i,node in ipairs(nodes) do
		local name = xmlNodeGetAttribute ( node, "name" )
		if name then
			xmlCache[name] = true
		end
	end

	xmlUnloadFile(file)
end

function addMutedToXML ( player )
	if not isElement(player) then return end
	if xmlCache[getPlayerName(player)] then return end
	local name = getPlayerName ( player )

	local file = xmlLoadFile ( "mutedlist.xml" )
	file = file or xmlCreateFile ( "mutedlist.xml", "mutedlist" )

	local node = xmlCreateChild ( file, "mute" )
	xmlNodeSetAttribute ( node, "name", name )

	xmlSaveFile(file)
	xmlUnloadFile(file)

	xmlCache[name] = true
end

function removeMutedFromXML ( player )
	if not isElement(player) then return end
	local name = getPlayerName ( player )

	local file = xmlLoadFile ( "mutedlist.xml" )
	if not file then return end

	local nodes = xmlNodeGetChildren ( file )
	for i,node in ipairs(nodes) do
		if xmlNodeGetAttribute ( node, "name" ) == name then
			xmlDestroyNode ( node )
			break
		end
	end

	xmlSaveFile(file)
	xmlUnloadFile(file)

	xmlCache[name] = nil
end

-- Functions for backward compatibility only
-- DO NOT USE THESE AS THEY WILL BE REMOVED IN A LITTLE WHILE --
function isPlayerMuted ( player )			return isPlayerVoiceMuted ( player ) end
function setPlayerMuted ( player, muted )	return setPlayerVoiceMuted ( player, muted ) end

isVoiceEnabled = isVoiceEnabled or function() return getElementData(resourceRoot,"voice_enabled") end
-- DO NOT USE THESE AS THEY WILL BE REMOVED IN A LITTLE WHILE --

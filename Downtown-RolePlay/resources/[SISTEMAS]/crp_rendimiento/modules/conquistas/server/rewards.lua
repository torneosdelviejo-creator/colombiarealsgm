--[[
	Recompensas por zonas conquistadas.

	Hitos: 3, 5 y 7 zonas.
	  - Facs publicas (1 y 13): $20.000.000 al directivo/lider que reclama.
	  - Gangs (resto): 10 AK-47 + 5 UZI + cargadores de cada una.

	Solo lider / directivo (isPlayerInFaction(..., 1)).
	Cada hito se reclama una sola vez por faccion.
]]

local MILESTONES = { 3, 5, 7 }
local PUBLIC_FACTIONS = { [1] = true, [13] = true }

local PUBLIC_MONEY = 20000000
local GANG_AK = { weapon = 30, amount = 10, ammo = 30, chargers = 10 }
local GANG_UZI = { weapon = 28, amount = 5, ammo = 50, chargers = 5 }

local claimedCache = {} -- [factionID] = { [milestone] = true }

local function ensureRewardsTable()
	local connection = GetConnection and GetConnection()
	if not connection then
		return false
	end
	dbExec(
		connection,
		[[CREATE TABLE IF NOT EXISTS `ConquestRewards` (
			`faction_id` INTEGER NOT NULL,
			`milestone` INTEGER NOT NULL,
			`claimed_by` TEXT,
			`claimed_at` INTEGER,
			PRIMARY KEY (`faction_id`, `milestone`)
		)]]
	)
	return true
end

local function loadClaimed()
	claimedCache = {}
	local connection = GetConnection and GetConnection()
	if not connection then
		return
	end
	local qh = dbQuery(connection, "SELECT `faction_id`, `milestone` FROM `ConquestRewards`")
	if not qh then
		return
	end
	local rows = dbPoll(qh, -1) or {}
	for _, row in ipairs(rows) do
		local fid = tonumber(row.faction_id)
		local ms = tonumber(row.milestone)
		if fid and ms then
			claimedCache[fid] = claimedCache[fid] or {}
			claimedCache[fid][ms] = true
		end
	end
end

addEventHandler("onResourceStart", resourceRoot, function()
	setTimer(function()
		ensureRewardsTable()
		loadClaimed()
	end, 500, 1)
end)

local function countFactionZones(factionID)
	factionID = tonumber(factionID)
	if not factionID then
		return 0
	end
	local n = 0
	for _, data in pairs(AreasById or {}) do
		if tonumber(data.faction_id) == factionID then
			n = n + 1
		end
	end
	return n
end

local function isLeadership(player, factionID)
	if not isElement(player) or not factionID then
		return false
	end
	if not exports.factions then
		return false
	end
	-- 3er argumento = lider/directivo (mismo criterio que tablet-ui / MDT)
	return exports.factions:isPlayerInFaction(player, factionID, 1) and true or false
end

local function isPublicFaction(factionID)
	return PUBLIC_FACTIONS[tonumber(factionID)] == true
end

local function isMilestoneClaimed(factionID, milestone)
	return claimedCache[factionID] and claimedCache[factionID][milestone] == true
end

local function markClaimed(factionID, milestone, player)
	local connection = GetConnection and GetConnection()
	if not connection then
		return false
	end
	local name = isElement(player) and getPlayerName(player) or "?"
	dbExec(
		connection,
		"INSERT OR REPLACE INTO `ConquestRewards` (`faction_id`, `milestone`, `claimed_by`, `claimed_at`) VALUES (?, ?, ?, ?)",
		factionID,
		milestone,
		name,
		getRealTime().timestamp
	)
	claimedCache[factionID] = claimedCache[factionID] or {}
	claimedCache[factionID][milestone] = true
	return true
end

local function giveGangWeapons(player)
	if not exports.items or not exports.items.give then
		return false, "Sistema de items no disponible."
	end

	for i = 1, GANG_AK.amount do
		exports.items:give(player, 29, tostring(GANG_AK.weapon), "AK-47", GANG_AK.ammo)
	end
	for i = 1, GANG_AK.chargers do
		exports.items:give(player, 43, tostring(GANG_AK.weapon), "Cargador AK-47", GANG_AK.ammo)
	end
	for i = 1, GANG_UZI.amount do
		exports.items:give(player, 29, tostring(GANG_UZI.weapon), "UZI", GANG_UZI.ammo)
	end
	for i = 1, GANG_UZI.chargers do
		exports.items:give(player, 43, tostring(GANG_UZI.weapon), "Cargador UZI", GANG_UZI.ammo)
	end
	return true
end

local function givePublicMoney(player)
	if not exports.players or not exports.players.giveMoney then
		return false, "Sistema de dinero no disponible."
	end
	exports.players:giveMoney(player, PUBLIC_MONEY)
	return true
end

--- Estado de recompensas para el panel del cliente
function GetFactionRewardState(player)
	if not exports["players"]:isLoggedIn(player) then
		return false
	end

	local factionID = nil
	local factions = exports.factions:getPlayerFactions(player) or {}
	for _, faction in ipairs(factions) do
		for _, faction_data in ipairs(settings.factions) do
			if faction_data.faction_id == faction then
				factionID = faction
				break
			end
		end
		if factionID then
			break
		end
	end

	if not factionID then
		return false
	end

	local zones = countFactionZones(factionID)
	local leader = isLeadership(player, factionID)
	local public = isPublicFaction(factionID)
	local list = {}

	for _, ms in ipairs(MILESTONES) do
		local claimed = isMilestoneClaimed(factionID, ms)
		local unlocked = zones >= ms
		local rewardLabel
		if public then
			rewardLabel = "$20.000.000"
		else
			rewardLabel = "10 AK-47 + 5 UZI + cargadores"
		end
		list[#list + 1] = {
			milestone = ms,
			unlocked = unlocked,
			claimed = claimed,
			canClaim = leader and unlocked and not claimed,
			reward = rewardLabel,
			zones = zones,
		}
	end

	return {
		factionID = factionID,
		factionName = exports.factions:getFactionName(factionID) or ("Facción " .. factionID),
		zones = zones,
		isLeader = leader,
		isPublic = public,
		milestones = list,
	}
end

addEvent("crp_conquistas->requestRewards", true)
addEventHandler("crp_conquistas->requestRewards", resourceRoot, function()
	local player = client
	if not isElement(player) then
		return
	end
	local state = GetFactionRewardState(player)
	triggerClientEvent(player, "crp_conquistas->receiveRewards", resourceRoot, state or false)
end)

addEvent("crp_conquistas->claimReward", true)
addEventHandler("crp_conquistas->claimReward", resourceRoot, function(milestone)
	local player = client
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if not exports["players"]:isLoggedIn(player) then
		return
	end

	milestone = tonumber(milestone)
	local valid = false
	for _, ms in ipairs(MILESTONES) do
		if ms == milestone then
			valid = true
			break
		end
	end
	if not valid then
		triggerClientEvent(player, "crp_conquistas->rewardResult", resourceRoot, false, "Hito inválido.")
		return
	end

	local state = GetFactionRewardState(player)
	if not state then
		triggerClientEvent(player, "crp_conquistas->rewardResult", resourceRoot, false, "No perteneces a una facción de conquistas.")
		return
	end

	if not state.isLeader then
		triggerClientEvent(player, "crp_conquistas->rewardResult", resourceRoot, false, "Solo líderes y directivos pueden reclamar.")
		return
	end

	if state.zones < milestone then
		triggerClientEvent(
			player,
			"crp_conquistas->rewardResult",
			resourceRoot,
			false,
			"Necesitas " .. milestone .. " zonas. Tienes " .. state.zones .. "."
		)
		return
	end

	if isMilestoneClaimed(state.factionID, milestone) then
		triggerClientEvent(player, "crp_conquistas->rewardResult", resourceRoot, false, "Ese logro ya fue reclamado.")
		return
	end

	local ok, err
	if state.isPublic then
		ok, err = givePublicMoney(player)
	else
		ok, err = giveGangWeapons(player)
	end

	if not ok then
		triggerClientEvent(player, "crp_conquistas->rewardResult", resourceRoot, false, err or "No se pudo entregar la recompensa.")
		return
	end

	markClaimed(state.factionID, milestone, player)

	local msg
	if state.isPublic then
		msg = "Reclamaste el logro de " .. milestone .. " zonas: $20.000.000."
	else
		msg = "Reclamaste el logro de " .. milestone .. " zonas: 10 AK-47, 5 UZI y cargadores."
	end

	outputChatBox("#00FF88[Conquistas] #FFFFFF" .. msg, player, 255, 255, 255, true)

	if type(SendConquestDiscordLog) == "function" then
		SendConquestDiscordLog(
			"Recompensa reclamada",
			getPlayerName(player):gsub("_", " ") .. " reclamó el hito de **" .. milestone .. " zonas**.",
			5763719,
			{
				{ name = "Facción", value = state.factionName, inline = true },
				{ name = "Zonas", value = tostring(state.zones), inline = true },
				{ name = "Premio", value = state.isPublic and "$20.000.000" or "10 AK + 5 UZI + cargadores", inline = true },
			}
		)
	end

	triggerClientEvent(player, "crp_conquistas->rewardResult", resourceRoot, true, msg)
	triggerClientEvent(player, "crp_conquistas->receiveRewards", resourceRoot, GetFactionRewardState(player))
end)

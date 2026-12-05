local function playerHasWallAcl(player)
	local account = getPlayerAccount(player)
	if not account or isGuestAccount(account) then
		return false
	end
	local accName = getAccountName(account)
	for _, groupName in ipairs(config.Acls or {}) do
		local group = aclGetGroup(groupName)
		if group and isObjectInACLGroup("user." .. accName, group) then
			return true
		end
	end
	return false
end

local function isCharacterPStaff(player)
	if not exports.players or not exports.players.isLoggedIn then
		return false
	end
	if not exports.players:isLoggedIn(player) then
		return false
	end
	local charID = exports.players:getCharacterID(player)
	if not charID then
		return false
	end
	if not exports.sql or not exports.sql.query_assoc_single then
		return false
	end
	local row = exports.sql:query_assoc_single(
		"SELECT pstaff FROM characters WHERE characterID = " .. tonumber(charID)
	)
	return row and tonumber(row.pstaff) == 1
end

local function isOnStaffDuty(player)
	return exports.players
		and exports.players.getOption
		and exports.players:getOption(player, "staffduty") == true
end

local function canUseLocalizar(player)
	if not playerHasWallAcl(player) then
		return false, "No tienes un rango staff válido en el foro (ACL)."
	end
	if not isCharacterPStaff(player) then
		return false, "Este personaje no es de staff (characters.pstaff debe ser 1)."
	end
	if not isOnStaffDuty(player) then
		return false, "Debes estar en servicio. Usa /staffduty primero."
	end
	return true
end

addCommandHandler("localizar", function(player)
	if not isElement(player) then
		return
	end
	local ok, msg = canUseLocalizar(player)
	if not ok then
		outputChatBox(msg, player, 255, 80, 80)
		return
	end
	triggerClientEvent(player, "LocalizarPlayers:toggle", player)
end)

--- Al salir de staffduty (account:gmduty) apagar el wall en el cliente.
addEventHandler("onElementDataChange", root, function(dataName)
	if dataName ~= "account:gmduty" then
		return
	end
	if getElementType(source) ~= "player" then
		return
	end
	if getElementData(source, "account:gmduty") ~= true then
		triggerClientEvent(source, "LocalizarPlayers:forceOff", source)
	end
end)

addEventHandler("onPlayerQuit", root, function()
	triggerClientEvent(source, "LocalizarPlayers:forceOff", source)
end)

function playerHasStaffAcl(player)
	return playerHasWallAcl(player)
end

function canUseLocalizarExport(player)
	return canUseLocalizar(player)
end

function isOnStaffDutyExport(player)
	return isOnStaffDuty(player)
end

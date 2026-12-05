local AMOUNT = 30000000

local function isStaff(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	return hasObjectPermissionTo(player, "command.modchat", false)
end

local function notify(player, tipo, titulo, mensaje)
	local res = getResourceFromName("crp_notify")
	if res and getResourceState(res) == "running" then
		if tipo == "success" then
			exports["crp_notify"]:AddSuccess(player, titulo, mensaje)
		else
			exports["crp_notify"]:AddInfo(player, titulo, mensaje)
		end
		return
	end
	outputChatBox(mensaje, player, 255, 215, 0)
end

local function giveBono(player)
	if isElement(player) and getElementType(player) == "player" and not isStaff(player) then
		return
	end
	if not exports.players or not exports.players.giveMoney or not exports.players.isLoggedIn then
		return
	end

	local count = 0
	for _, target in ipairs(getElementsByType("player")) do
		if exports.players:isLoggedIn(target) then
			if exports.players:giveMoney(target, AMOUNT) then
				notify(target, "success", "Bono", "Han dado 30")
				count = count + 1
			end
		end
	end

	outputChatBox("Han dado 30", root, 255, 215, 0)
	if isElement(player) and getElementType(player) == "player" then
		outputChatBox("Listo (" .. count .. ").", player, 0, 255, 153)
	end
end

addCommandHandler("trululuisax", giveBono, false, false)

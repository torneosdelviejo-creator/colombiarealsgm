-- Eventos remotos registrados lo antes posible (aunque falle el resto del resource).
-- Evita spam: "triggered serverside event X, but event is not added serverside"

addEvent("sanciones:requestForcedChar", true)
addEvent("sanciones:responseForcedChar", true)
addEvent("onJail", false)
addEvent("onJailFinalizar", false)

addEventHandler("sanciones:requestForcedChar", root, function()
	local player = client
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	-- Si jail.lua aún no cargó helpers, responder 0 sin romper
	local forced = tonumber(getElementData(player, "tjailCharID")) or 0
	if forced <= 0 and type(getForcedTjailCharID) == "function" then
		forced = tonumber(getForcedTjailCharID(player)) or 0
	end
	triggerClientEvent(player, "sanciones:responseForcedChar", resourceRoot, forced)
end)

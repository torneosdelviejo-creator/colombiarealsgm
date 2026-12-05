-- Stub mínimo: ya no se asignan soundpacks ni se mutean motores de GTA.
-- Los cortes (ALS) se manejan solo en cliente con vehicle:upgrades.als

function addVehicleEngine(vehicle)
	if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
		return
	end
	-- Avisar clientes cercanos para re-evaluar si el vehículo tiene ALS
	local x, y, z = getElementPosition(vehicle)
	local col = createColSphere(x, y, z, 40)
	for _, player in ipairs(getElementsWithinColShape(col, "player")) do
		triggerClientEvent(player, "onClientRefreshEngineSounds", player)
	end
	destroyElement(col)
end

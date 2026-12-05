-- Marca vehículos parkeados por staff para no enviarlos a garaje
function parkStaff(player)
	local vehicle = getPedOccupiedVehicle(player)
	if vehicle and getPedOccupiedVehicleSeat(player) == 0 then
		-- Si tienes lógica de tabla vehicles, consérvala, si no, solo marca el dato
		setElementData(vehicle, "staffParked", true)
		outputChatBox("Has dado park al vehículo correctamente (staff).", player, 0, 255, 0)
	end
end
addCommandHandler("parkstaff", parkStaff)
--- @param player player
--- @return boolean
local function save_vehicle(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		outputChatBox("Ha ocurrido un error al guardar el vehiculo.", player, 255, 0, 0)
		return false
	end
	if not exports["players"]:isLoggedIn(player) then
		outputChatBox("Debes iniciar sesion para guardar tu vehiculo.", player, 255, 0, 0)
		return false
	end
	local vehicle = getPedOccupiedVehicle(player)
	if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
		outputChatBox("Debes estar dentro de un vehiculo para guardarlo.", player, 255, 0, 0)
		return false
	end
	local character_id = exports["players"]:getCharacterID(player)
	local vehicle_id = getElementData(vehicle, "idveh")
	local owner_id = getElementData(vehicle, "idowner")
	if owner_id ~= character_id then
		outputChatBox("No puedes guardar un vehiculo que no te pertenece.", player, 255, 0, 0)
		return false
	end
	local query, error = exports["sql"]:query_free(
		"UPDATE vehicles SET garaje = 1 WHERE vehicleID = " .. vehicle_id .. " AND characterID = " .. character_id
	)
	if not query then
		outputChatBox("Ha ocurrido un error al guardar el vehiculo.", player, 255, 0, 0)
		print("Error: " .. error)
		return false
	end
	destroyElement(vehicle)
	outputChatBox("Vehiculo guardado con éxito.", player, 0, 255, 0)
	return true
end

--- @param player player
--- @return boolean | table
function GetGarageVehicles(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not exports["players"]:isLoggedIn(player) then
		return false
	end
	local character_id = exports["players"]:getCharacterID(player)
	local query, error = exports["sql"]:query_assoc(
		"SELECT * FROM vehicles WHERE characterID = " .. character_id .. " AND garaje = 1"
	)
	if not query then
		print("Error: " .. error)
		return false
	end
	local vehicles = {}
	for i, vehicle in ipairs(query) do
		table.insert(vehicles, {
			id = vehicle.vehicleID,
			model = vehicle.model,
			plate = vehicle.numberplate,
			fuel = vehicle.fuel,
			health = vehicle.health,
		})
	end
	return vehicles
end
local garageTimers = {}

local function takeVehicleFromGarageImpl(player, id)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end

	if not exports.players:isLoggedIn(player) then
		return
	end

	if not id or type(id) ~= "number" then
		return
	end

	if garageTimers[player] and isTimer(garageTimers[player]) then
		outputChatBox(
			"⏳ Ya tienes un vehículo en camino, espera a que llegue.",
			player,
			255, 150, 0
		)
		return
	end

	local character_id = exports.players:getCharacterID(player)

	local query = exports.sql:query_assoc_single(
		"SELECT * FROM vehicles WHERE characterID = "..character_id.." AND garaje = 1 AND vehicleID = "..id
	)

	if not query then
		outputChatBox(
			"Ha ocurrido un error al obtener información del vehículo.",
			player,
			255, 0, 0
		)
		return
	end

	local function doSpawn()
		if not isElement(player) then
			outputDebugString("[GARAGE] Player desapareció antes del spawn")
			garageTimers[player] = nil
			return
		end

		exports.sql:query_free(
			"UPDATE vehicles SET garaje = 0 WHERE vehicleID = "..id.." AND characterID = "..character_id
		)

		local spawned = exports.vehicles:SpawnVehicleFromGarage(player, id)

		if not spawned then
			outputChatBox(
				"Error al intentar spawnear el vehículo.",
				player,
				255, 0, 0
			)
			garageTimers[player] = nil
			return
		end

		outputChatBox(
			"Vehículo sacado del garaje con éxito.",
			player,
			0, 255, 0
		)

		triggerClientEvent(player, "garage->closeGarageUI", resourceRoot)

		garageTimers[player] = nil
	end

	if getElementData(player, "garage:openedByCommand") then
		outputChatBox(
			"⏳ Tu vehículo llegará en 15 segundos...",
			player,
			255, 255, 0
		)

		garageTimers[player] = setTimer(doSpawn, 15000, 1)
		removeElementData(player, "garage:openedByCommand")
	else
		doSpawn()
	end
end

function TakeVehicleFromGarage(id)
	takeVehicleFromGarageImpl(client, id)
end

addEvent("garage->takeVehicleFromGarage", true)
addEventHandler("garage->takeVehicleFromGarage", resourceRoot, TakeVehicleFromGarage)

addCommandHandler("retirargaraje", function(player, cmd, id)
	if not exports["players"]:isLoggedIn(player) then
		return
	end
	local vid = tonumber(id)
	if not vid then
		outputChatBox("Uso: /retirargaraje [ID del vehículo]", player, 255, 255, 0)
		return
	end
	setElementData(player, "garage:openedByCommand", true)
	takeVehicleFromGarageImpl(player, vid)
end)


function Initialize()
	for i, save in ipairs(settings.garage_save) do
		local marker = createMarker(
			save.position[1],
			save.position[2],
			save.position[3],
			save.type,
			save.size,
			save.color[1],
			save.color[2],
			save.color[3],
			save.color[4]
		)
		setElementData(marker, "garage:iconx", true)
setElementAlpha(marker, 0)
setMarkerColor(marker, 0,0,0,0)
setElementData(marker, "garage:circle", true)

		addEventHandler("onMarkerHit", marker, function(hit_element, matching_dimension)
			if not isElement(hit_element) or getElementType(hit_element) ~= "player" then
				return
			end
			if not matching_dimension then
				return
			end
			if not exports["players"]:isLoggedIn(hit_element) then
				return
			end
			outputChatBox("Presiona 'E' para guardar tu vehiculo.", hit_element, 0, 255, 0)
			bindKey(hit_element, "e", "down", save_vehicle, hit_element)
		end)

		addEventHandler("onMarkerLeave", marker, function(leave_element, matching_dimension)
			if not isElement(leave_element) or getElementType(leave_element) ~= "player" then
				return
			end
			if not matching_dimension then
				return
			end
			if not exports["players"]:isLoggedIn(leave_element) then
				return
			end
			unbindKey(leave_element, "e", "down", save_vehicle)
		end)
	end
	for i, take in ipairs(settings.garage_take) do
		local marker = createMarker(
			take.position[1],
			take.position[2],
			take.position[3],
			take.type,
			take.size,
			take.color[1],
			take.color[2],
			take.color[3],
			take.color[4]
		)

		setElementData(marker, "garage:icon", true)

		addEventHandler("onMarkerHit", marker, function(hit_element, matching_dimension)
			if not isElement(hit_element) or getElementType(hit_element) ~= "player" then
				return
			end
			if not matching_dimension then
				return
			end
			if not exports["players"]:isLoggedIn(hit_element) then
				return
			end
			local vehicle = getPedOccupiedVehicle(hit_element)
			if isElement(vehicle) then
				outputChatBox(
					"Debes salir del vehiculo para poder sacar un vehiculo del garaje.",
					hit_element,
					255,
					0,
					0
				)
				return
			end
			local vehicles = GetGarageVehicles(hit_element)
			if not vehicles then
				outputChatBox("No tienes vehiculos en el garaje.", hit_element, 255, 0, 0)
				return
			end
			if #vehicles == 0 then
				outputChatBox("No tienes vehiculos en el garaje.", hit_element, 255, 0, 0)
				return
			end
			setElementData(hit_element, "garage:commandOpen", false)

			triggerClientEvent(hit_element, "garage->showGarageUI", resourceRoot, vehicles)
		end)

		addEventHandler("onMarkerLeave", marker, function(leave_element, matching_dimension)
			if not isElement(leave_element) or getElementType(leave_element) ~= "player" then
				return
			end
			if not matching_dimension then
				return
			end
			if not exports["players"]:isLoggedIn(leave_element) then
				return
			end
			triggerClientEvent(leave_element, "garage->closeGarageUI", resourceRoot)
		end)
	end
end
addEventHandler("onResourceStart", resourceRoot, Initialize)

local function is_vehicle_empty(vehicle)
	if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
		return false
	end
	local passengers = getVehicleOccupants(vehicle)
	for seat = 0, getVehicleMaxPassengers(vehicle) do
		if getVehicleOccupant(vehicle, seat) then
			return false
		end
	end
	return true
end

local function isBolsaBasuraJobTruck(vehicle)
	return isElement(vehicle)
		and getElementType(vehicle) == "vehicle"
		and getElementData(vehicle, "crp_bolsa_basura:jobTruck") == true
end


local vehicles_timer = nil

local function isPointInPolygon(px, py, polygon)
	if type(polygon) ~= "table" or #polygon < 3 then
		return false
	end
	local inside = false
	local j = #polygon
	for i = 1, #polygon do
		local xi, yi = polygon[i].x, polygon[i].y
		local xj, yj = polygon[j].x, polygon[j].y
		if ((yi > py) ~= (yj > py)) and (px < (xj - xi) * (py - yi) / (yj - yi) + xi) then
			inside = not inside
		end
		j = i
	end
	return inside
end

local function isVehicleInGarageExemptZone(vehicle)
	if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
		return false
	end

	local zones = settings and settings.garagevehs_exempt_zones
	if type(zones) ~= "table" or #zones == 0 then
		return false
	end

	local x, y, z = getElementPosition(vehicle)
	local interior = getElementInterior(vehicle)
	local dimension = getElementDimension(vehicle)

	for _, zone in ipairs(zones) do
		if interior == (tonumber(zone.interior) or 0) and dimension == (tonumber(zone.dimension) or 0) then
			local minZ = tonumber(zone.minZ)
			local maxZ = tonumber(zone.maxZ)
			if (not minZ or z >= minZ) and (not maxZ or z <= maxZ) then
				if isPointInPolygon(x, y, zone.polygon or {}) then
					return true
				end
			end
		end
	end

	return false
end

-- 1 veh / 500ms + SQL por chunks: el query_free síncrono por vehículo
-- y destroyElement en ráfaga eran la causa de delay/lag en clientes.
local GARAGE_BATCH_SIZE = 1
local GARAGE_BATCH_MS = 500
local GARAGE_SQL_CHUNK = 25
local GARAGE_SQL_MS = 120
local garageBatchTimer = nil
local garageSqlTimer = nil
local garageSweepBusy = false

local function killGarageTimers()
	if garageBatchTimer and isTimer( garageBatchTimer ) then
		killTimer( garageBatchTimer )
	end
	garageBatchTimer = nil
	if garageSqlTimer and isTimer( garageSqlTimer ) then
		killTimer( garageSqlTimer )
	end
	garageSqlTimer = nil
end

local function runGarageSweepBatch( tasks, onDone )
	if garageBatchTimer and isTimer( garageBatchTimer ) then
		killTimer( garageBatchTimer )
	end
	garageBatchTimer = nil
	if #tasks == 0 then
		garageSweepBusy = false
		if onDone then
			onDone( 0 )
		end
		return
	end

	local index = 1
	local processed = 0

	local function runBatch()
		local batchCount = 0
		while index <= #tasks and batchCount < GARAGE_BATCH_SIZE do
			local task = tasks[index]
			index = index + 1
			batchCount = batchCount + 1
			if type( task ) == "function" then
				task()
				processed = processed + 1
			end
		end
		if index > #tasks then
			if garageBatchTimer and isTimer( garageBatchTimer ) then
				killTimer( garageBatchTimer )
			end
			garageBatchTimer = nil
			garageSweepBusy = false
			if onDone then
				onDone( processed )
			end
		end
	end

	garageBatchTimer = setTimer( runBatch, GARAGE_BATCH_MS, 0 )
	runBatch()
end

local function collectGarageSweepPlan()
	local staffTasks = {}
	local destroyItems = {}

	for _, vehicle in ipairs( getElementsByType( "vehicle" ) ) do
		if isElement( vehicle ) and not isBolsaBasuraJobTruck( vehicle ) then
			local owner = getElementData( vehicle, "idowner" )
			if owner and owner > 0 then
				if getElementData( vehicle, "staffParked" ) then
					staffTasks[#staffTasks + 1] = function()
						if not isElement( vehicle ) then
							return
						end
						local x = getElementData( vehicle, "respawnPosX" )
						local y = getElementData( vehicle, "respawnPosY" )
						local z = getElementData( vehicle, "respawnPosZ" )
						local rx = getElementData( vehicle, "respawnRotX" )
						local ry = getElementData( vehicle, "respawnRotY" )
						local rz = getElementData( vehicle, "respawnRotZ" )
						local int = getElementData( vehicle, "respawnInterior" )
						local dim = getElementData( vehicle, "respawnDimension" )
						if x and y and z then
							setElementPosition( vehicle, x, y, z )
							setVehicleRotation( vehicle, rx or 0, ry or 0, rz or 0 )
							setElementInterior( vehicle, int or 0 )
							setElementDimension( vehicle, dim or 0 )
						end
					end
				else
					local interior = getElementInterior( vehicle )
					local dimension = getElementDimension( vehicle )
					local vehicle_id = tonumber( getElementData( vehicle, "idveh" ) )
					local vehicle_model = getElementModel( vehicle )
					if vehicle_id
						and not isVehicleInGarageExemptZone( vehicle )
						and vehicle_model ~= 493 and vehicle_model ~= 487
						and interior == 0 and dimension == 0
						and is_vehicle_empty( vehicle ) then
						destroyItems[#destroyItems + 1] = {
							vehicle = vehicle,
							id = vehicle_id,
						}
					end
				end
			end
		end
	end

	return staffTasks, destroyItems
end

local function buildGarageWorldTasks( staffTasks, destroyItems )
	local tasks = {}
	for i = 1, #staffTasks do
		tasks[#tasks + 1] = staffTasks[i]
	end
	for i = 1, #destroyItems do
		local item = destroyItems[i]
		tasks[#tasks + 1] = function()
			if not isElement( item.vehicle ) or not is_vehicle_empty( item.vehicle ) then
				return
			end
			destroyElement( item.vehicle )
		end
	end
	return tasks
end

local function runGarageSqlChunks( destroyItems, onDone )
	if #destroyItems == 0 then
		if onDone then
			onDone( true, {} )
		end
		return
	end

	local index = 1
	local confirmed = {}

	local function runChunk()
		if index > #destroyItems then
			garageSqlTimer = nil
			if onDone then
				onDone( true, confirmed )
			end
			return
		end

		local chunkItems = {}
		local chunkIds = {}
		local last = math.min( index + GARAGE_SQL_CHUNK - 1, #destroyItems )
		for i = index, last do
			chunkItems[#chunkItems + 1] = destroyItems[i]
			chunkIds[#chunkIds + 1] = tostring( destroyItems[i].id )
		end
		index = last + 1

		local ok = exports["sql"]:query_free(
			"UPDATE vehicles SET garaje = 1 WHERE vehicleID IN (" .. table.concat( chunkIds, "," ) .. ")"
		)
		if not ok then
			garageSqlTimer = nil
			if onDone then
				-- Destruir solo lo que ya se marcó en BD en chunks previos.
				onDone( false, confirmed )
			end
			return
		end

		for i = 1, #chunkItems do
			confirmed[#confirmed + 1] = chunkItems[i]
		end

		if index > #destroyItems then
			garageSqlTimer = nil
			if onDone then
				onDone( true, confirmed )
			end
		else
			garageSqlTimer = setTimer( runChunk, GARAGE_SQL_MS, 1 )
		end
	end

	runChunk()
end

local function startGarageSweep( onDone )
	if garageSweepBusy then
		if onDone then
			onDone( 0, true )
		end
		return false
	end

	killGarageTimers()
	garageSweepBusy = true

	local staffTasks, destroyItems = collectGarageSweepPlan()

	runGarageSqlChunks( destroyItems, function( sqlOk, confirmedItems )
		if not sqlOk then
			outputDebugString( "[mrp_garage] Falló un chunk SQL del barrido; se destruyen solo los confirmados.", 2 )
		end

		runGarageSweepBatch( buildGarageWorldTasks( staffTasks, confirmedItems or {} ), function( count )
			if onDone then
				onDone( count, false )
			end
		end )
	end )
	return true
end

addCommandHandler("garagevehs", function(player)
	if not exports["players"]:isLoggedIn(player) then return end
	if not getElementData(player, "account:gmduty") then return end
	if garageSweepBusy or (vehicles_timer and isTimer(vehicles_timer)) then
		outputChatBox("Ya se esta ejecutando esta acción, espera a que termine.", player, 255, 0, 0)
		return
	end
	outputChatBox("¡Suban a sus vehiculos!, en 15 segundos se guardaran los vehiculos en el garaje.", root, 0, 255, 0)
	vehicles_timer = setTimer(function()
		startGarageSweep(function(count, skipped)
			vehicles_timer = nil
			if skipped then
				outputChatBox("El barrido de garaje ya estaba en curso.", player, 255, 150, 0)
				return
			end
			if count == 0 then
				outputChatBox("Barrido de garaje finalizado (0 vehiculos / posible error SQL).", player, 255, 150, 0)
				return
			end
			outputChatBox("¡Vehiculos guardados en el garaje! (" .. count .. " procesados)", player, 0, 255, 0)
		end)
	end, 15000, 1)
end)

addCommandHandler("mandargaraje", function(player, cmd, id)
	if not exports["players"]:isLoggedIn(player) then
		outputChatBox("Debes iniciar sesión para usar este comando.", player, 255, 0, 0)
		return
	end

	if not getElementData(player, "account:gmduty") then
		outputChatBox("Solo el personal puede usar /mandargaraje.", player, 255, 0, 0)
		return
	end

	local vehicleID = tonumber(id)
	if not vehicleID then
		outputChatBox("Uso: /mandargaraje [ID del vehículo]", player, 255, 255, 0)
		return
	end

	for _, veh in ipairs(getElementsByType("vehicle")) do
		local vID = getElementData(veh, "idveh")
		local vOwner = getElementData(veh, "idowner")

		if vID == vehicleID then
			if not is_vehicle_empty(veh) then
				outputChatBox("El vehículo debe estar vacío para enviarlo al garaje.", player, 255, 0, 0)
				return
			end

			local queryStr
			if vOwner and tonumber(vOwner) then
				queryStr = string.format(
					"UPDATE vehicles SET garaje = 1 WHERE vehicleID = %d AND characterID = %s",
					vehicleID,
					tostring(vOwner)
				)
			else
				queryStr = string.format("UPDATE vehicles SET garaje = 1 WHERE vehicleID = %d", vehicleID)
			end

			local query, error = exports["sql"]:query_free(queryStr)
			if query then
				destroyElement(veh)
				outputChatBox("Vehículo enviado al garaje exitosamente.", player, 0, 255, 0)
			else
				outputChatBox("Error al guardar el vehículo en la base de datos.", player, 255, 0, 0)
				print("Error: " .. tostring(error))
			end
			return
		end
	end

	outputChatBox("No se encontró el vehículo con ese ID.", player, 255, 0, 0)
end)
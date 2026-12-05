--a

local models =
    {
        [ 574 ] = true,
		[ 453 ] = true,
		[ 436 ] = true,
		[ 408 ] = true,
		[ 448 ] = true,
    }

local function isBolsaBasuraJobTruck(vehicle)
	return isElement(vehicle)
		and getElementType(vehicle) == "vehicle"
		and getElementData(vehicle, "crp_bolsa_basura:jobTruck") == true
end

function vehtrab()
    for index, vehicle in ipairs ( getElementsByType ( "vehicle" ) ) do
        if ( models [ getElementModel ( vehicle ) ] ) then
			if isVehicleEmpty( vehicle ) and not isBolsaBasuraJobTruck(vehicle) then
				respawnVehicle( vehicle )
			end
		end
	end
end
setTimer(vehtrab, 1200000, 0 )

function getVehicleHandlingProperty( vehiculo, property )
    if isElement ( vehiculo ) and getElementType ( vehiculo ) == "vehicle" and type ( property ) == "string" then
		model = getElementModel(vehiculo)
        local handlingTable = getOriginalHandling ( model )
        local value = handlingTable[property]
        if value then
            return value
        end
    end
    return false
end

function getVehicleHandlingActual ( element, property )
    if isElement ( element ) and getElementType ( element ) == "vehicle" and type ( property ) == "string" then
        local handlingTable = getVehicleHandling ( element )
        local value = handlingTable[property]
        if value then 
            return value
        end
    end
    return false
end

function addZero( number, size )
  local number = tostring( number )
  local number = #number < size and ( ('0'):rep( size - #number )..number ) or number
     return number
end

function RGB2HEX(r,g,b)
 local hex = string.format("#%02X%02X%02X", r,g,b)
 return hex
end

function HEX2RGB(hextring)
 hextring = tostring(hextring)
 if string.len(hextring) < 4 then return 0,0,0 end
 hextring = string.gsub(hextring,"#","")
 local r,g,b = tonumber("0x"..string.sub(hextring, 1, 2)) or 0, tonumber("0x"..string.sub(hextring, 3, 4)) or 0, tonumber("0x"..string.sub(hextring, 5, 6)) or 0
 return r,g,b
end

local createVehicle_ = createVehicle

local function isNewmodelsRunning()
	local res = getResourceFromName("newmodels_red")
	return res and getResourceState(res) == "running"
end

local function resolveVehicleModelFromText(modelText)
	if type(modelText) ~= "string" then
		return nil
	end
	local trimmedText = modelText:gsub("^%s+", ""):gsub("%s+$", "")
	if trimmedText == "" then
		return nil
	end
	local model = getVehicleModelFromName(trimmedText) or tonumber(trimmedText)
	if model then
		return model
	end
	if not isNewmodelsRunning() then
		return nil
	end
	local ok, customModels = pcall(function()
		return exports.newmodels_red:getCustomModels()
	end)
	if not ok or type(customModels) ~= "table" then
		return nil
	end
	local lowerName = trimmedText:lower()
	for customId, info in pairs(customModels) do
		if type(info) == "table" and info.type == "vehicle" and type(info.name) == "string" and info.name:lower() == lowerName then
			return tonumber(customId)
		end
	end
	return nil
end

local function isCustomVehicleModelId(modelId)
	modelId = tonumber(modelId)
	if not modelId or not isNewmodelsRunning() then
		return false
	end
	local ok, customModels = pcall(function()
		return exports.newmodels_red:getCustomModels()
	end)
	local info = ok and type(customModels) == "table" and customModels[modelId]
	return info and info.type == "vehicle"
end

local function outputCreateVehicleFailHint(player, model)
	local mid = tonumber(model)
	if isCustomVehicleModelId(mid) then
		outputChatBox(
			"El modelo "
				.. tostring(mid)
				.. " está registrado en newmodels pero no se pudo crear. Revisa que crp_vehicle_models esté iniciado y la consola del servidor.",
			player,
			255,
			128,
			0
		)
		return true
	end
	return false
end

createVehicle = function(model, ...)
	local argc = select("#", ...)
	local argv = { ... }
	if not isNewmodelsRunning() then
		return createVehicle_(model, unpack(argv, 1, argc))
	end
	local ok, vehicle = pcall(function()
		return exports.newmodels_red:createVehicle(model, unpack(argv, 1, argc))
	end)
	if ok and isElement(vehicle) then
		return vehicle
	end
	local mid = tonumber(model)
	local okT, customModels = pcall(function()
		return exports.newmodels_red:getCustomModels()
	end)
	if okT and type(customModels) == "table" and mid and customModels[mid] and customModels[mid].type == "vehicle" then
		outputDebugString(
			"[vehicles] newmodels_red:createVehicle falló para modelo custom "
				.. tostring(mid)
				.. " (revisa crp_vehicle_models / consola newmodels).",
			2
		)
		return false
	end
	return createVehicle_(model, unpack(argv, 1, argc))
end

--- Nombre para mensajes en servidor (evita boolean con modelos custom / newmodels).
local function getServerVehicleDisplayName(vehicle)
	if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
		return "vehículo"
	end
	local n = getVehicleName(vehicle)
	if type(n) == "string" and n ~= "" then
		return n
	end
	local mid = getElementModel(vehicle)
	if mid and isNewmodelsRunning() then
		local ok, cname = pcall(function()
			return exports.newmodels_red:getCustomModelName(mid)
		end)
		if ok and type(cname) == "string" and cname ~= "" then
			return cname
		end
	end
	if type(mid) == "number" then
		return "Modelo " .. tostring(mid)
	end
	return "vehículo"
end

local addCommandHandler_ = addCommandHandler
      addCommandHandler  = function( commandName, fn, restricted, caseSensitive )
	-- add the default command handlers
	if type( commandName ) ~= "table" then
		commandName = { commandName }
	end
	-- Evita registrar dos veces el mismo comando (p. ej. makevehicle → makeveh y makeveh explícito);
	-- en MTA varios handlers para un mismo comando ejecutan todos y duplican efectos.
	local commandNamesUsed = {}
	for key, value in ipairs( commandName ) do
		if not commandNamesUsed[ value ] then
			commandNamesUsed[ value ] = true
			if key == 1 then
				addCommandHandler_( value, fn, restricted, caseSensitive )
			else
				addCommandHandler_( value,
					function( player, ... )
						-- check if he has permissions to execute the command, default is not restricted (aka if the command is restricted - will default to no permission; otherwise okay)
						if hasObjectPermissionTo( player, "command." .. commandName[ 1 ], not restricted ) then
							fn( player, ... )
						end
					end
				)
			end
		end
	end
	
	-- check for alternative handlers, such as gotovehicle = gotoveh, gotocar
	for k, v in ipairs( commandName ) do
		if v:find( "vehicle" ) then
			for key, value in pairs( { "veh", "car" } ) do
				local newCommand = v:gsub( "vehicle", value )
				if newCommand ~= v and not commandNamesUsed[ newCommand ] then
					commandNamesUsed[ newCommand ] = true
					addCommandHandler_( newCommand,
						function( player, ... )
							-- check if he has permissions to execute the command, default is not restricted (aka if the command is restricted - will default to no permission; otherwise okay)
							if hasObjectPermissionTo( player, "command." .. commandName[ 1 ], not restricted ) then
								fn( player, ... )
							end
						end
					)
				end
			end
		end
	end
end

--

local p = { }

local function syncPlayerVehicleTrack( player )
	if not isElement( player ) or getElementType( player ) ~= "player" then
		return
	end
	local vehicle = getPedOccupiedVehicle( player )
	if vehicle then
		if not p[player] then
			p[player] = {}
		end
		p[player].vehicle = vehicle
		setElementData( player, "inVehicle", true )
	elseif p[player] then
		p[player].vehicle = nil
	end
end

local function clearPlayerVehicleTrack( player )
	if p[player] then
		p[player].oldVehicle = p[player].vehicle
		p[player].vehicle = nil
	end
end

local function isVehiclesAuxiliarRunning()
	local res = getResourceFromName("vehicles_auxiliar")
	return res and getResourceState(res) == "running"
end

local function vehAuxApplyTunning(vehicle)
	if not isVehiclesAuxiliarRunning() then return false end
	return pcall(function() exports.vehicles_auxiliar:applyTunning(vehicle) end)
end

local function vehAuxSolicitarMejora(vehicle, tipo, fase)
	if not isVehiclesAuxiliarRunning() then return false end
	return pcall(function() exports.vehicles_auxiliar:solicitarMejora(vehicle, tipo, fase) end)
end

local function vehAuxSaveColors(vehicle)
	if not isVehiclesAuxiliarRunning() then return false end
	return pcall(function() exports.vehicles_auxiliar:saveColors(vehicle) end)
end

local function vehAuxResolicitarMejora(vehicle, force)
	if not isVehiclesAuxiliarRunning() then return false end
	return pcall(function() exports.vehicles_auxiliar:resolicitarMejora(vehicle, force) end)
end

local function vehAuxIsModelVIP(modelName)
	if not isVehiclesAuxiliarRunning() then return false end
	local ok, result = pcall(function() return exports.vehicles_auxiliar:isModelVIP(modelName) end)
	return ok and result or false
end

local getPedOccupiedVehicle_ = getPedOccupiedVehicle
      getPedOccupiedVehicle = function( ped )
	-- Este override es global: a veces lo llaman con "console" u otros tipos.
	if not isElement(ped) then
		return false
	end
	local t = getElementType(ped)
	if t ~= "player" and t ~= "ped" then
		return false
	end

	local vehicle = isPedInVehicle( ped ) and getPedOccupiedVehicle_( ped )
	if vehicle and ( p[ ped ] and p[ ped ].vehicle == vehicle or getElementParent( vehicle ) ~= getResourceDynamicElementRoot( resource ) ) then
		return vehicle
	end
	return false
end

local function isPedEnteringVehicle( ped )
	return getPedOccupiedVehicle_( ped ) and not getPedOccupiedVehicle( ped )
end


local vehicleIDs = { }
local vehicles = { }

local function findVehicleElementByDbId( vehicleID )
	vehicleID = tonumber( vehicleID )
	if not vehicleID then
		return false
	end
	local tracked = vehicleIDs[ vehicleID ]
	if isElement( tracked ) then
		return tracked
	end
	for _, vehicle in ipairs( getElementsByType( "vehicle" ) ) do
		if tonumber( getElementData( vehicle, "idveh" ) ) == vehicleID then
			return vehicle
		end
	end
	return false
end

local function destroyManagedVehicleByDbId( vehicleID )
	local vehicle = findVehicleElementByDbId( vehicleID )
	if isElement( vehicle ) then
		vehicles[ vehicle ] = nil
		vehicleIDs[ vehicleID ] = nil
		destroyElement( vehicle )
		return true
	end
	vehicleIDs[ vehicleID ] = nil
	return false
end

local spawnQueue = {}
local spawnQueueTimer = nil
local SPAWN_BATCH_SIZE = 2
local SPAWN_BATCH_MS = 150

-- Dimensión aparte: los cepo en fila en dim 0 generan lag (stream/físicas).
local CEPO_DIMENSION = 19921
local DEPOSITO_X, DEPOSITO_Y, DEPOSITO_Z = -90.498245239258, -1773.8275146484, 39.1953125
local cepoSlotOffset = 0

local function storeCepoVehicle( vehicle )
	if not isElement( vehicle ) then
		return
	end
	local slot = cepoSlotOffset
	cepoSlotOffset = cepoSlotOffset + 1
	local newX = DEPOSITO_X + ( slot % 50 ) * 5
	local newY = DEPOSITO_Y + math.floor( slot / 50 ) * 8
	setElementPosition( vehicle, newX, newY, DEPOSITO_Z )
	setElementRotation( vehicle, 0, 0, 0 )
	setElementInterior( vehicle, 0 )
	setElementDimension( vehicle, CEPO_DIMENSION )
	setElementFrozen( vehicle, true )
	setElementCollisionsEnabled( vehicle, false )
	setElementAlpha( vehicle, 255 )
end

function restoreCepoVehicleToWorld( vehicle )
	if not isElement( vehicle ) then
		return false
	end
	removeElementData( vehicle, "cepo" )
	setElementDimension( vehicle, 0 )
	setElementFrozen( vehicle, false )
	setElementCollisionsEnabled( vehicle, true )
	setElementAlpha( vehicle, 255 )
	return true
end

-- Quitar cepo + activar si está inactivo, y dejar el vehículo al lado del agente (sin destroy/reload).
function releaseCepoNextToPlayer( player, vehicleID )
	if not isElement( player ) or getElementType( player ) ~= "player" then
		return false, "jugador"
	end
	vehicleID = tonumber( vehicleID )
	if not vehicleID then
		return false, "id"
	end
	local data = exports.sql:query_assoc_single( "SELECT * FROM vehicles WHERE vehicleID = " .. vehicleID )
	if not data then
		return false, "noexiste"
	end

	local px, py, pz = getElementPosition( player )
	local pedRz = getPedRotation( player )
	local rzSide = pedRz + 180
	local dist = 4.2
	local nx = px + math.cos( math.rad( rzSide ) ) * dist
	local ny = py + math.sin( math.rad( rzSide ) ) * dist
	local nz = pz + 0.35
	local int = getElementInterior( player )
	local dim = getElementDimension( player )

	exports.sql:query_free(
		"UPDATE vehicles SET cepo = 0, inactivo = 0, garaje = 0, posX = " .. nx .. ", posY = " .. ny .. ", posZ = " .. nz
			.. ", rotX = 0, rotY = 0, rotZ = " .. pedRz
			.. ", interior = " .. int .. ", dimension = " .. dim
			.. " WHERE vehicleID = " .. vehicleID
	)

	local vehicle = findVehicleElementByDbId( vehicleID )
	if isElement( vehicle ) then
		removeElementData( vehicle, "cepo" )
		setElementPosition( vehicle, nx, ny, nz )
		setElementRotation( vehicle, 0, 0, pedRz )
		setElementInterior( vehicle, int )
		setElementDimension( vehicle, dim )
		setElementFrozen( vehicle, false )
		setElementCollisionsEnabled( vehicle, true )
		setElementAlpha( vehicle, 255 )
		if vehicles[ vehicle ] then
			vehicles[ vehicle ].isInGarage = 0
		end
		return true, vehicle
	end

	data.cepo = 0
	data.inactivo = 0
	data.garaje = 0
	data.posX, data.posY, data.posZ = nx, ny, nz
	data.rotX, data.rotY, data.rotZ = 0, 0, pedRz
	data.interior, data.dimension = int, dim
	local spawned = spawnVehicleFromRow( data )
	if not isElement( spawned ) then
		return false, "spawn"
	end
	setElementFrozen( spawned, false )
	setElementCollisionsEnabled( spawned, true )
	setElementAlpha( spawned, 255 )
	return true, spawned
end

local function buildVehicleRecord( vehicle, data )
	local record = {
		vehicleID = data.vehicleID,
		respawnInterior = data.respawnInterior,
		respawnDimension = data.respawnDimension,
		characterID = data.characterID,
		engineState = not doesVehicleHaveEngine( vehicle ) or data.engineState == 1,
		tintedWindows = data.tintedWindows == 1,
		fuel = data.fuel,
		km = data.km,
		pinturas = data.pinturas,
		motor = data.motor,
		mejoramotor = data.mejoramotor,
		frenos = data.frenos,
		mejorafrenos = data.mejorafrenos,
		model = data.model,
	}
	if tonumber( data.health ) and data.health <= 300 then
		record.engineState = false
	end
	if data.isInGarage ~= nil then
		record.isInGarage = data.isInGarage
	end
	return record
end

local function applyVehicleSpawnProperties( vehicle, data )
	local isCepo = tonumber( data.cepo ) == 1
	setElementFrozen( vehicle, true )
	setElementAlpha( vehicle, 127 )
	setElementCollisionsEnabled( vehicle, false )
	if not isCepo then
		setTimer( setElementCollisionsEnabled, 2000, 1, vehicle, true )
		setTimer( setElementAlpha, 2000, 1, vehicle, 255 )
	end
	setElementHealth( vehicle, data.health )
	if data.color1 and data.color2 then
		local r, g, b = HEX2RGB( data.color1 )
		local r2, g2, b2 = HEX2RGB( data.color2 )
		setVehicleColor( vehicle, r, g, b, r2, g2, b2 )
	end
	if data.color3 then
		local r, g, b = HEX2RGB( data.color3 )
		setVehicleHeadLightColor( vehicle, r, g, b )
	end
	setVehiclePlateText( vehicle, tostring( addZero( data.vehicleID, 4 ) ) )
	setVehicleRespawnPosition(
		vehicle,
		data.respawnPosX,
		data.respawnPosY,
		data.respawnPosZ,
		data.respawnRotX,
		data.respawnRotY,
		data.respawnRotZ
	)
	setElementInterior( vehicle, data.interior )
	setElementDimension( vehicle, data.dimension )
	if data.alarma == 1 then
		setElementData( vehicle, "havealarm", true )
	end
	setVehicleLocked( vehicle, true )
	setVehicleEngineState( vehicle, false )
	setVehicleOverrideLights( vehicle, data.lightsState + 1 )
	setElementData( vehicle, "fuel", data.fuel )
	if isCepo then
		setVehicleEngineState( vehicle, false )
		setElementData( vehicle, "cepo", 1 )
		storeCepoVehicle( vehicle )
	end
	setVehiclePaintjob( vehicle, data.pinturas )
	setElementData( vehicle, "km", data.km )
	setElementData( vehicle, "idowner", data.characterID )
	setElementData( vehicle, "idveh", data.vehicleID )
	vehAuxApplyTunning( vehicle )
	setElementData( vehicle, "model", data.model )
	setElementData( vehicle, "fasemotor", data.fasemotor )
	setElementData( vehicle, "fasefrenos", data.fasefrenos )
	if data.diasLimpio and data.diasLimpio > 0 then
		setElementData( vehicle, "limpio", true )
	end
	if data.marchas == 1 then
		setElementData( vehicle, "marchas", 1 )
	elseif data.marchas == 0 then
		setElementData( vehicle, "marchas", 0 )
	end
	if data.fasemotor and data.fasemotor > 0 then
		vehAuxSolicitarMejora( vehicle, 1, data.fasemotor )
	end
	if data.fasefrenos and data.fasefrenos > 0 then
		vehAuxSolicitarMejora( vehicle, 2, data.fasefrenos )
	end
end

local function registerVehicleElement( vehicle, data )
	vehicleIDs[ data.vehicleID ] = vehicle
	vehicles[ vehicle ] = buildVehicleRecord( vehicle, data )
end

local function spawnVehicleFromRow( data )
	local vehicle = createVehicle( data.model, data.posX, data.posY, data.posZ, data.rotX, data.rotY, data.rotZ )
	if not isElement( vehicle ) then
		return false
	end
	applyVehicleSpawnProperties( vehicle, data )
	registerVehicleElement( vehicle, data )
	return vehicle
end

local function processSpawnQueue()
	if #spawnQueue == 0 then
		if spawnQueueTimer and isTimer( spawnQueueTimer ) then
			killTimer( spawnQueueTimer )
		end
		spawnQueueTimer = nil
		return
	end
	local batch = math.min( SPAWN_BATCH_SIZE, #spawnQueue )
	for _ = 1, batch do
		local data = table.remove( spawnQueue, 1 )
		if data then
			spawnVehicleFromRow( data )
		end
	end
end

local function queueVehicleSpawn( data )
	spawnQueue[#spawnQueue + 1] = data
	if not spawnQueueTimer or not isTimer( spawnQueueTimer ) then
		spawnQueueTimer = setTimer( processSpawnQueue, SPAWN_BATCH_MS, 0 )
	end
end

local function removeDuplicateManagedVehicles()
	local keeper = {}
	for _, vehicle in ipairs( getElementsByType( "vehicle" ) ) do
		local vehicleID = tonumber( getElementData( vehicle, "idveh" ) )
		if vehicleID then
			if isElement( keeper[vehicleID] ) then
				destroyElement( vehicle )
			else
				keeper[vehicleID] = vehicle
			end
		end
	end
end

local function ensureVehicleFromRow( data, allowQueue )
	if data.inactivo ~= 0 or data.garaje ~= 0 then
		return false
	end
	local existing = findVehicleElementByDbId( data.vehicleID )
	if isElement( existing ) then
		registerVehicleElement( existing, data )
		return existing
	end
	if allowQueue == false then
		return spawnVehicleFromRow( data )
	end
	queueVehicleSpawn( data )
	return true
end

local function getOnlineCharacterIds()
	local online = {}
	for _, player in ipairs( getElementsByType( "player" ) ) do
		local charId = exports.players:getCharacterID( player )
		if charId and charId > 0 then
			online[charId] = true
		end
	end
	return online
end

local function shouldLoadVehicleRow( data, onlineCharIds )
	if data.inactivo ~= 0 or data.garaje ~= 0 then
		return false
	end
	if data.characterID < 0 then
		return true
	end
	return onlineCharIds[data.characterID] == true
end

addEventHandler( "onResourceStart", resourceRoot,
	function( )
		-- crp_vehicle_models ya se registra en su propio onResourceStart (include).
		-- No re-llamar registerVehicleModelsFromCfg aquí (doble remove/add en newmodels).
		removeDuplicateManagedVehicles()
		spawnQueue = {}
		cepoSlotOffset = 0

		local onlineCharIds = getOnlineCharacterIds()
		local result = exports.sql:query_assoc( "SELECT * FROM vehicles ORDER BY vehicleID ASC" )
		if result then
			for _, data in ipairs( result ) do
				if shouldLoadVehicleRow( data, onlineCharIds ) then
					ensureVehicleFromRow( data, true )
				end
			end
		end

		for _, player in ipairs( getElementsByType( "player" ) ) do
			syncPlayerVehicleTrack( player )
		end
		
		-- bind a key for everyone
		for key, value in ipairs( getElementsByType( "player" ) ) do
			bindKey( value, "num_3", "down", "lockvehicle" )
			bindKey( value, "num_1", "down", "toggleengine" )
			bindKey( value, "num_2", "down", "togglelights" )
			bindKey( value, "num_0", "down", toggleFreezeStatus )
			bindKey( value, "n", "down", toggleFreezeStatus )
			bindKey( value, "k", "down", "lockvehicle" )
			bindKey( value, "j", "down", "toggleengine" )
			bindKey( value, "l", "down", "togglelights" )
		end
		
		--
		
		-- Fuel update
		setTimer(
			function( )
				for vehicle, data in pairs( vehicles ) do
					if not isElement( vehicle ) or getElementType( vehicle ) ~= "vehicle" then
						vehicles[ vehicle ] = nil
					elseif data.engineState and data.fuel and not isVehicleEmpty( vehicle ) and doesVehicleHaveEngine( vehicle ) and doesVehicleHaveFuel( vehicle ) and not ( models [ getElementModel ( vehicle ) ] ) then
						local vx, vy, vz = getElementVelocity( vehicle )
						local speed = math.sqrt( vx * vx + vy * vy )
						local loss = ( speed > 0.65 and 2 * speed or speed ) * 0.5 + 0.005
						
						data.fuel = math.max( data.fuel - loss, 0 )
						if math.floor( data.fuel + 0.5 ) ~= getElementData( vehicle, "fuel" ) then
							setElementData( vehicle, "fuel", math.floor( data.fuel + 0.5 ) )
						end
						
						if data.fuel == 0 then
							setVehicleEngineState( vehicle, false )
							setElementData (vehicle, "sinGasolina", true)
							for seat = 0, getVehicleMaxPassengers( vehicle ) do
								local player = getVehicleOccupant( vehicle, seat )
								if player then
									triggerClientEvent( player, "gui:hint", player, "Sin gasolina", "Tu " .. getVehicleName( vehicle ) .. " No arranca sin gasolina!\nPara que no te vuelva a pasar esto recarga cada un tiempo.", 3 )
									setVehicleEngineState( vehicle, false )
								end
							end
						end
					end
				end
			end,
			10000,
			0
		)

		-- KM update
		setTimer(
			function ( )
				--exports[ "custom_vehicles" ]:loadVehicleCustomModels( )
			end, 1500, 1
		)--]]

		setTimer(
			function( )
				for vehicle, data in pairs( vehicles ) do
					if not isElement( vehicle ) or getElementType( vehicle ) ~= "vehicle" then
						vehicles[ vehicle ] = nil
					elseif data.engineState and not isVehicleEmpty( vehicle ) and doesVehicleHaveEngine( vehicle ) then
						local vx, vy, vz = getElementVelocity( vehicle )
						local speed = math.sqrt( vx * vx + vy * vy )
						local loss = (( speed > 0.65 and 2 * speed or speed ) * 0.8 + 0.005)*15
						if data.km and data.km > 0 then
							data.km = math.max( data.km + loss, 0 )
						else
							data.km = math.max( loss, 0 )
						end
						if math.floor( data.km ) ~= getElementData( vehicle, "km" ) then
							setElementData( vehicle, "km", math.floor( data.km ) )
						end
						
					end
				end
			end,
			10000,
			0
		)
	end
)

addEventHandler('onCharacterLogin', root,
	function()
		local id = exports.players:getCharacterID(source)
		if id then
			local result = exports.sql:query_assoc("SELECT * FROM vehicles WHERE characterID = "..id)
			if not result then
				return
			end
			print(inspect(result))
			for key, data in ipairs( result ) do
				-- print(inspect(data))
				 if data.inactivo == 0 and data.garaje == 0 then
					local vehicle = createVehicle( data.model, data.posX, data.posY, data.posZ, data.rotX, data.rotY, data.rotZ )
					setElementFrozen(vehicle, true)
					setElementAlpha(vehicle, 127)
					setElementCollisionsEnabled(vehicle, false)
					if data.cepo ~= 1 then
						setTimer(setElementCollisionsEnabled, 2000, 1, vehicle, true)
						setTimer(setElementAlpha, 2000, 1, vehicle, 255)
					end
					-- tables for ID -> vehicle and vehicle -> data
					vehicleIDs[ data.vehicleID ] = vehicle
					vehicles[ vehicle ] = { vehicleID = data.vehicleID, respawnInterior = data.respawnInterior, respawnDimension = data.respawnDimension, characterID = data.characterID, engineState = not doesVehicleHaveEngine( vehicle ) or data.engineState == 1, tintedWindows = data.tintedWindows == 1, fuel = data.fuel, km = data.km, pinturas = data.pinturas, motor = data.motor, mejoramotor = data.mejoramotor, frenos = data.frenos, mejorafrenos = data.mejorafrenos, model = data.model }

					setElementHealth( vehicle, data.health )
					if data.health <= 300 then
						vehicles[ vehicle ].engineState = false
					end
					if data.color1 and data.color2 then
						r, g, b = HEX2RGB(data.color1)
						r2, g2, b2 = HEX2RGB(data.color2)
						setVehicleColor( vehicle, r, g, b, r2, g2, b2 )
					end
					if data.color3 then
						r, g, b = HEX2RGB(data.color3)
						setVehicleHeadLightColor ( vehicle, r, g, b )
					end
					setVehiclePlateText(vehicle, tostring(addZero( data.vehicleID, 4 )))
					setVehicleRespawnPosition( vehicle, data.respawnPosX, data.respawnPosY, data.respawnPosZ, data.respawnRotX, data.respawnRotY, data.respawnRotZ )
					setElementInterior( vehicle, data.interior )
					setElementDimension( vehicle, data.dimension )
					if data.alarma == 1 then
						setElementData(vehicle, "havealarm", true)
					end
					setVehicleLocked( vehicle, true )
					setVehicleEngineState( vehicle, false )
					setVehicleOverrideLights( vehicle, data.lightsState + 1 )
					setElementData( vehicle, "fuel", data.fuel )
					if data.cepo == 1 then
						setVehicleEngineState( vehicle, false )
						setElementData( vehicle, "cepo", 1 )
						storeCepoVehicle( vehicle )
					end
					setVehiclePaintjob ( vehicle, data.pinturas )
					setElementData(vehicle, "km", data.km)
					setElementData(vehicle, "idowner", data.characterID)
					setElementData(vehicle, "idveh", data.vehicleID)
					vehAuxApplyTunning(vehicle)
					setElementData(vehicle, "model", data.model)
					setElementData(vehicle, "fasemotor", data.fasemotor)
					setElementData(vehicle, "fasefrenos", data.fasefrenos)
					if data.diasLimpio > 0 then
						-- Solicitamos limpiarlo a todos los conectados y además lo guardamos.
						-- Preparado para una reforma futura
						setElementData(vehicle, "limpio", true)
					end
					if data.marchas == 1 then
						setElementData(vehicle, "marchas", 1)
					end
					if data.marchas == 0 then
						setElementData(vehicle, "marchas", 0)
					end
					if data.fasemotor > 0 then
						exports["vehicles_auxiliar"]:solicitarMejora(vehicle, 1, data.fasemotor)
					end
					if data.fasefrenos > 0 then
						exports["vehicles_auxiliar"]:solicitarMejora(vehicle, 2, data.fasefrenos)
					end
				setTimer(
					function ( id )
						if id then
							--exports[ "custom_vehicles" ]:loadVehicleCustomID( id )
						end
					end, 1500, 1, data.vehicleID
				)--]]
				end
			end
		end
	end
)

addEventHandler('onCharacterLogout', root,
	function()
		local id = exports.players:getCharacterID(source)
		if id then
			local result = exports.sql:query_assoc("SELECT * FROM vehicles WHERE characterID = "..id)
			if not result then
				return
			end
			--print(inspect(result))
			for key, data in ipairs( result ) do
				local vehicle = vehicleIDs[ data.vehicleID ]
				if isElement(vehicle) then
					vehicles[ vehicle ] = nil
					saveVehicle( vehicle )
				    destroyElement(vehicle)
				end
				vehicleIDs[ data.vehicleID ] = nil
			end
		end
	end
)

function reloadVehicle(vehicleID)
	if vehicleID then
		destroyManagedVehicleByDbId( tonumber( vehicleID ) )
		local data = exports.sql:query_assoc_single("SELECT * FROM vehicles WHERE vehicleID = " .. vehicleID)
		if not data then
			return false
		end
		return ensureVehicleFromRow( data, false )
	end
end

-- Fuerza spawn en mundo detrás del agente (p. ej. vehículo en garaje/inactivo que reloadVehicle no crea).
function forceReloadVehicleBehindPlayer(player, vehicleID)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	vehicleID = tonumber(vehicleID)
	if not vehicleID then
		return false
	end
	local existing = getVehicle(vehicleID)
	if existing then
		destroyElement(existing)
	end
	local data = exports.sql:query_assoc_single("SELECT * FROM vehicles WHERE vehicleID = " .. vehicleID)
	if not data then
		return false
	end
	local px, py, pz = getElementPosition(player)
	local pedRz = getPedRotation(player)
	local rzBehind = pedRz + 270
	local distance = 6
	local bx = px + math.cos(math.rad(rzBehind)) * distance
	local by = py + math.sin(math.rad(rzBehind)) * distance
	local bz = pz + 0.5
	local int = getElementInterior(player)
	local dim = getElementDimension(player)

	local vehicle = createVehicle(data.model, bx, by, bz, 0, 0, pedRz)
	if not isElement(vehicle) then
		return false
	end
	setElementFrozen(vehicle, true)
	setElementAlpha(vehicle, 127)
	setElementCollisionsEnabled(vehicle, false)
	setTimer(setElementCollisionsEnabled, 2000, 1, vehicle, true)
	setTimer(setElementAlpha, 2000, 1, vehicle, 255)
	vehicleIDs[data.vehicleID] = vehicle
	vehicles[vehicle] = {
		vehicleID = data.vehicleID,
		respawnInterior = data.respawnInterior,
		respawnDimension = data.respawnDimension,
		characterID = data.characterID,
		engineState = not doesVehicleHaveEngine(vehicle) or data.engineState == 1,
		tintedWindows = data.tintedWindows == 1,
		fuel = data.fuel,
		km = data.km,
		pinturas = data.pinturas,
		motor = data.motor,
		mejoramotor = data.mejoramotor,
		frenos = data.frenos,
		mejorafrenos = data.mejorafrenos,
		model = data.model,
		isInGarage = 0,
	}

	setElementHealth(vehicle, data.health)
	if data.health <= 300 then
		vehicles[vehicle].engineState = false
	end
	if data.color1 and data.color2 then
		local r, g, b = HEX2RGB(data.color1)
		local r2, g2, b2 = HEX2RGB(data.color2)
		setVehicleColor(vehicle, r, g, b, r2, g2, b2)
	end
	if data.color3 then
		local r, g, b = HEX2RGB(data.color3)
		setVehicleHeadLightColor(vehicle, r, g, b)
	end
	setVehiclePlateText(vehicle, tostring(addZero(data.vehicleID, 4)))
	setVehicleRespawnPosition(
		vehicle,
		data.respawnPosX,
		data.respawnPosY,
		data.respawnPosZ,
		data.respawnRotX,
		data.respawnRotY,
		data.respawnRotZ
	)
	setElementInterior(vehicle, int)
	setElementDimension(vehicle, dim)
	if data.alarma == 1 then
		setElementData(vehicle, "havealarm", true)
	end
	setVehicleLocked(vehicle, true)
	setVehicleEngineState(vehicle, false)
	setVehicleOverrideLights(vehicle, (tonumber(data.lightsState) or 0) + 1)
	setElementData(vehicle, "fuel", data.fuel)
	if data.cepo == 1 then
		setVehicleEngineState(vehicle, false)
		setElementData(vehicle, "cepo", 1)
	end
	setVehiclePaintjob(vehicle, data.pinturas)
	setElementData(vehicle, "km", data.km)
	setElementData(vehicle, "idowner", data.characterID)
	setElementData(vehicle, "idveh", data.vehicleID)
	vehAuxApplyTunning(vehicle)
	setElementData(vehicle, "model", data.model)
	setElementData(vehicle, "fasemotor", data.fasemotor)
	setElementData(vehicle, "fasefrenos", data.fasefrenos)
	if data.marchas == 1 then
		setElementData(vehicle, "marchas", 1)
	end
	if data.marchas == 0 then
		setElementData(vehicle, "marchas", 0)
	end
	if data.fasemotor > 0 then
		exports["vehicles_auxiliar"]:solicitarMejora(vehicle, 1, data.fasemotor)
	end
	if data.fasefrenos > 0 then
		exports["vehicles_auxiliar"]:solicitarMejora(vehicle, 2, data.fasefrenos)
	end

	exports.sql:query_free(
		"UPDATE vehicles SET posX = " .. bx .. ", posY = " .. by .. ", posZ = " .. bz
			.. ", rotX = 0, rotY = 0, rotZ = " .. pedRz
			.. ", interior = " .. int .. ", dimension = " .. dim
			.. ", garaje = 0, inactivo = 0 WHERE vehicleID = " .. vehicleID
	)
	return true
end


addCommandHandler( { "createvehicle", "makevehicle", "makeveh", "makevehs", "czcar" },
	function( player, commandName, ... )
		local modelText = table.concat( { ... }, " " )
		local model = resolveVehicleModelFromText(modelText)
		if model then
			local x, y, z, rz = getPositionInFrontOf( player )
			local isC = false
			local numModel = tonumber(model)
			if numModel and numModel < 399 then
				isC = numModel
			end
			local vehicle = createVehicle( model, x, y, z, 0, 0, rz )
			if vehicle then
				local r,g,b,r2,g2,b2 = getVehicleColor( vehicle )
				local luz1, luz2, luz3 = getVehicleHeadLightColor ( vehicle )
				local c1 = RGB2HEX (r or 255, g or 255, b or 255)
				local c2 = RGB2HEX (r2 or 255, g2 or 255, b2 or 255)
				local c3 = RGB2HEX (luz1 or 255, luz2 or 255, luz3 or 255)			
				local vehicleID, error = exports.sql:query_insertid("INSERT INTO vehicles (model, posX, posY, posZ, rotX, rotY, rotZ, color1, color2, color3, respawnPosX, respawnPosY, respawnPosZ, respawnRotX, respawnRotY, respawnRotZ, interior, dimension, respawnInterior, respawnDimension, numberplate, characterID) VALUES (" .. table.concat( { model, x, y, z, 0, 0, rz,"'".. c1 .."'", "'".. c2 .."'", "'".. c3 .."'", x, y, z, 0, 0, rz, getElementInterior( player ), getElementDimension( player ), getElementInterior( player ), getElementDimension( player ), "'".. getVehiclePlateText( vehicle ) .."'", 0 }, ", " ) .. ")" )
				if vehicleID then
					-- tables for ID -> vehicle and vehicle -> data
					vehicleIDs[ vehicleID ] = vehicle
					vehicles[ vehicle ] = { vehicleID = vehicleID, respawnInterior = getElementInterior( player ), respawnDimension = getElementDimension( player ), characterID = 0, engineState = false, tintedWindows = false, fuel = 100 }				
					-- some properties
					setElementInterior( vehicle, getElementInterior( player ) )
					setElementDimension( vehicle, getElementDimension( player ) )
					setVehicleEngineState( vehicle, false )
					setVehicleOverrideLights( vehicle, 1 )
				    setElementData(vehicle, "idveh", vehicleID)						
					setElementData( vehicle, "fuel", 100 )
					setElementData(vehicle, "km", 0 )
					setElementData(vehicle, "fasemotor", 0 )
					setElementData(vehicle, "fasefrenos", 0 )
					setElementData(vehicle, "marchas", 0 )
					setVehiclePlateText(vehicle, "cz "..vehicleID)
					setVehicleColor( vehicle, 255, 255, 255 )
					
					vehAuxSaveColors(vehicle)
					-- success message
					if isC then
						triggerEvent( "saveVehicleCustomModel", root, vehicleID, isC )
						triggerClientEvent( root, "updateMyCustomModel", vehicle, vehicle, isC )
						--outputChatBox( "Has creado un " .. tostring( exports[ "custom_vehicles" ]:getCustomVehicleName( tonumber( isC ) ) ) .. " con el ID " .. vehicleID .. ".", player, 0, 255, 0 )
						--exports.GMCore:addLogMessage("createdupveh", getPlayerName(player):gsub("_", " ") .. " a creado un ".. tostring( exports[ "custom_vehicles" ]:getCustomVehicleName( tonumber( isC ) ) ).. " con el id ".. vehicleID .. ".")
					else
						outputChatBox( "Has creado un " .. getVehicleName( vehicle ) .. " con el ID " .. vehicleID .. ".", player, 0, 255, 0 )
						exports.GMCore:addLogMessage("createveh", getPlayerName(player):gsub("_", " ") .. " a creado un "..getVehicleName( vehicle ).. " con el id ".. vehicleID .. ".")

						local nombre = getPlayerName(player):gsub("_", " ")
                        local mensaje = "El staff **" .. nombre .. "** ha creado un vehículo **" .. getVehicleName(vehicle) .. "** (modelo: `".. model .."`) con ID interno: **" .. vehicleID .. "**."
                        sendToDiscord(mensaje, "🚗 Vehículo creado")
						sendToDiscord(
							mensaje,
							"🚗 Vehículo creado",
							"https://discord.com/api/webhooks/1480735679787958393/bMKcGqjc6YArHzDK1EUfCpdzuPcNQPU_DW4dj5_4W4W3i-gSg4MSnEgczzg034NyWP40"
						)
					end
				else
					destroyElement( vehicle )
					outputChatBox( "MySQL-Query failed.", player, 255, 0, 0 )
				end
			else
				if not outputCreateVehicleFailHint(player, model) then
					outputChatBox( "El nombre del vehículo es incorrecto. Vuelve a intentarlo.", player, 255, 0, 0 )
				end
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [modelo]", player, 255, 255, 255 )
		end
	end,
	true
)


function SpawnVehicleFromGarage(player, id)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not exports["players"]:isLoggedIn(player) then
		return false
	end
	if not id or type(id) ~= "number" then
		return false
	end
	local character_id = exports["players"]:getCharacterID(player)
	local x, y, z = getElementPosition(player)
	local query, error = exports["sql"]:query_assoc_single(
		"SELECT * FROM vehicles WHERE vehicleID = " .. id .. " AND characterID = " .. character_id
	)
	if not query then
		return false
	end
	local vehicle = createVehicle(query.model, x, y, z)
	vehicleIDs[query.vehicleID] = vehicle
	vehicles[vehicle] = {
		vehicleID = query.vehicleID,
		respawnInterior = query.respawnInterior,
		respawnDimension = query.respawnDimension,
		characterID = query.characterID,
		engineState = not doesVehicleHaveEngine(vehicle) or query.engineState == 1,
		tintedWindows = query.tintedWindows == 1,
		fuel = query.fuel,
		km = query.km,
		pinturas = query.pinturas,
		motor = query.motor,
		mejoramotor = query.mejoramotor,
		frenos = query.frenos,
		mejorafrenos = query.mejorafrenos,
		model = query.model,
	}
	setElementData(vehicle, "fuel", math.floor(query.fuel))
	setElementHealth(vehicle, query.health)
	setElementData(vehicle, "km", query.km)
	setElementData(vehicle, "idveh", query.vehicleID)
	setElementData(vehicle, "idowner", character_id)
	setElementInterior(vehicle, getElementInterior(player))
	setElementDimension(vehicle, getElementDimension(player))
	exports["vehicles_auxiliar"]:applyTunning(vehicle)
	setElementData(vehicle, "fasemotor", query.fasemotor)
	setElementData(vehicle, "fasefrenos", query.fasefrenos)
	setVehicleRespawnPosition(vehicle, x, y, z, 0, 0, 0)
	setVehiclePaintjob(vehicle, query.pinturas)
	if query.alarma == 1 then
		setElementData(vehicle, "havealarm", true)
	end
	if query.color1 and query.color2 then
		local r, g, b = HEX2RGB(query.color1)
		local r1, g1, b1 = HEX2RGB(query.color2)
		setVehicleColor(vehicle, r, g, b, r1, g1, b1)
	end
	if query.color3 then
		local r, g, b = HEX2RGB(query.color3)
		setVehicleHeadLightColor(vehicle, r, g, b)
	end
	if query.diasLimpio > 0 then
		setElementData(vehicle, "limpio", true)
	end
	if query.marchas == 1 then
		setElementData(vehicle, "marchas", 1)
	end
	if query.fasemotor > 0 then
		exports["vehicles_auxiliar"]:solicitarMejora(vehicle, 1, query.fasemotor)
	end
	if query.fasefrenos > 0 then
		exports["vehicles_auxiliar"]:solicitarMejora(vehicle, 2, query.fasefrenos)
	end
	warpPedIntoVehicle(player, vehicle)
	return true
end


local posicionesOcupadas = {} -- índice -> true
local posicionesConce = { --1522.6064453125, -1190.515625, 23.670408248901
    { x = 1522.384765625, y =-1177.7197265625, z = 23.880626678467, rot = 90.624847412109 },
    { x = 1522.7578125, y = -1181.87109375, z = 23.842487335205, rot = 88.433074951172 },
    { x = 1522.6064453125, y = -1190.515625, z = 23.670408248901, rot =  91.251098632812},
	{ x =1522.49609375,y=-1194.650390625,z=23.577011108398,rot=88.119934082031},
	{ x =1522.46875,y=-1198.564453125,z=23.508838653564,rot=89.685516357422},
	{ x =1504.3828125,y=-1198.98828125,z=23.432886123657,rot= 268.89175415039},


	{ x =1504.3955078125,y= -1194.82421875,z=23.538516998291,rot= 268.89175415039},
	{ x =1504.3740234375,y= -1190.67578125,z=23.651161193848,rot= 268.89175415039}
}

function encontrarPosicionLibre()
    for _, pos in ipairs(posicionesConce) do
        local x, y, z = pos.x, pos.y, pos.z
        local vehiculosCerca = getElementsWithinRange(x, y, z, 2, "vehicle")
        if #vehiculosCerca == 0 then
            return {x, y, z, pos.rot}
        end
    end
    -- Si todas están ocupadas, usa la primera
    local p = posicionesConce[1]
    return {p.x, p.y, p.z, p.rot}
end

local lastVehicleRequest = {}

-- handler recibe solo el model (model2)
function createVehicleFromConce(model2)
    -- Rechazar llamadas que vienen desde cliente (triggerServerEvent)
    if client then
        outputDebugString("[ANTICHEAT] generarVehiculo rechazado: llamado desde CLIENT.", 2)
        return
    end

    -- En triggerEvent("generarVehiculo", player, model) el source es el player
    local player = source
    if not isElement(player) or getElementType(player) ~= "player" then
        outputDebugString("[ANTICHEAT] generarVehiculo rechazado (player inválido).", 2)
        return
    end

    -- Anti-spam (no más de un vehículo por 3 segundos)
    local now = getTickCount()
    if lastVehicleRequest[player] and now - lastVehicleRequest[player] < 3000 then
        outputDebugString("[ANTICHEAT] generarVehiculo muy rápido (posible cheat)", 2)
        return
    end
    lastVehicleRequest[player] = now

	

	if isElement( player ) then
		local characterID = exports.players:getCharacterID( player )
		if characterID then
			local pos = encontrarPosicionLibre()
			local xss, yss, zss, rzss = unpack(pos)
		    local vehicle = createVehicle(tonumber(model2),xss,yss, zss,0, 0,rzss)
			local model = getElementModel( vehicle )
			local x, y, z = getElementPosition( vehicle )
			local rx, ry, rz = getVehicleRotation( vehicle )
			local interior = getElementInterior( vehicle )
			local dimension = getElementDimension( vehicle )
			local r,g,b,r2,g2,b2 = getVehicleColor( vehicle )
			local luz1, luz2, luz3 = getVehicleHeadLightColor ( vehicle )
			local c1 = RGB2HEX (r or 255, g or 255, b or 255)
			local c2 = RGB2HEX (r2 or 255, g2 or 255, b2 or 255)
			local c3 = RGB2HEX (luz1 or 255, luz2 or 255, luz3 or 255)
			local vehicleID, error = exports.sql:query_insertid("INSERT INTO vehicles (model, posX, posY, posZ, rotX, rotY, rotZ, color1, color2, color3, respawnPosX, respawnPosY, respawnPosZ, respawnRotX, respawnRotY, respawnRotZ, interior, dimension, respawnInterior, respawnDimension, numberplate, characterID) VALUES (" .. table.concat( { model, x, y, z, 0, 0, rz,"'".. c1 .."'", "'".. c2 .."'", "'".. c3 .."'", x, y, z, 0, 0, rz, getElementInterior( player ), getElementDimension( player ), getElementInterior( player ), getElementDimension( player ), "'".. getVehiclePlateText( vehicle ) .."'", characterID }, ", " ) .. ")" )
			if vehicleID then

				local newVehicle = createVehicle( model, x, y, z, rx, ry, rz, getVehiclePlateText( vehicle ) )
				setElementFrozen(newVehicle, true)
				setElementData( player, "vehicleIDa", vehicleID )
				destroyElement ( vehicle )
				-- tables for ID -> vehicle and vehicle -> data
				vehicleIDs[ vehicleID ] = newVehicle
				vehicles[ newVehicle ] = { vehicleID = vehicleID, respawnInterior = interior, respawnDimension = dimension, characterID = characterID, engineState = false, tintedWindows = false, fuel = 100 }
				
                -- Crear marker

                -- Ahora le avisamos solo al cliente del comprador para crear su marker
                triggerClientEvent(player, "crearMarkerPrivado", player, x, y, z, int, dim, newVehicle)
				-- some properties
				setVehicleColor( newVehicle, r,g,b,r2,g2,b2 ) -- most vehicles don't use second/third color anyway
				setVehicleHeadLightColor ( newVehicle, luz1,luz2,luz3 )
				setVehicleRespawnPosition( newVehicle, x, y, z, rx, ry, rz )
				setElementInterior( newVehicle, interior )
				setElementDimension( newVehicle, dimension )
				setVehicleEngineState( newVehicle, false )
				setVehicleOverrideLights( newVehicle, 1 )			
				setElementData(newVehicle, "fuel", 100 )
				setElementData(newVehicle, "km", 0 )
				setElementData(newVehicle, "fasemotor", 0 )
				setElementData(newVehicle, "fasefrenos", 0 )
				setElementData(newVehicle, "marchas", 0 )
				setElementData(newVehicle, "idveh", vehicleID)
				setElementData(newVehicle, "idowner", characterID)
				setVehiclePlateText(newVehicle, vehicleID)
				vehAuxSaveColors(newVehicle)
				return newVehicle, vehicleID


			end
		end
	end
end
addEvent("generarVehiculo", true)
addEventHandler("generarVehiculo", root, createVehicleFromConce)

addCommandHandler( { "deletevehicle", "delvehicle", "dv" },
	function( player, commandName, vehicleID )
		if hasObjectPermissionTo( player, "command.createvehicle", false ) or hasObjectPermissionTo( player, "command.temporaryvehicle", false ) then
			vehicleID = tonumber( vehicleID )
			if vehicleID and vehicleID ~= 0 then
				if ( vehicleID >= 0 and not hasObjectPermissionTo( player, "command.createvehicle", false ) ) or ( vehicleID < 0 and not hasObjectPermissionTo( player, "command.temporaryvehicle", false ) ) then
					outputChatBox( "No puedes borrar este vehículo.", player, 255, 0, 0 )
				else
					local vehicle = vehicleIDs[ vehicleID ]
					if vehicle then
						if vehicleID < 0 or exports.sql:query_free( "DELETE FROM vehicles WHERE vehicleID = " .. vehicleID ) then
							outputChatBox( "Has borrado el vehículo con ID " .. vehicleID .. " (" .. getVehicleName( vehicle ) .. ").", player, 0, 255, 153 )
							if vehicleID > 0 then
								exports.GMCore:addLogMessage("delveh", "Vehículo ID "..vehicleID.. ", borrado por "..getPlayerName(player)..".\n")

								-- Enviar log al webhook de Discord
								local webhookURL = "https://discord.com/api/webhooks/1480993324230775000/E9GaXA_TwDYFHwYc91jcMOngqDFdZ-rJLoe-l5H4c_orXuVPnvO6eBTZcO4zBLtPcK2R"
								local logMessage = {
									username = "Vehicle Logs",
									embeds = {
										{
											title = "Vehículo Eliminado",
											description = "**Vehículo ID:** " .. vehicleID .. "\n**Eliminado por:** " .. getPlayerName(player),
											color = 65280 -- Verde
										}
									}
								}
								fetchRemote(webhookURL, function(responseData, errno)
									if errno ~= 0 then
										outputDebugString("Error al enviar el log al webhook de Discord: " .. errno)
									end
								end, toJSON(logMessage), { method = "POST", headers = { ["Content-Type"] = "application/json" } })
							end

							-- remove from vehicles list
							vehicleIDs[ vehicleID ] = nil
							vehicles[ vehicle ] = nil
							
							destroyElement( vehicle )
						else
							outputChatBox( "MySQL-Query failed.", player, 255, 0, 0 )
						end
					else
						outputChatBox( "Vehículo no encontrado.", player, 255, 0, 0 )
					end
				end
			else
				outputChatBox( "Syntax: /" .. commandName .. " [id]", player, 255, 255, 255 )
			end
		end
	end
)

function deleteVehicle ( vehicle )
	if not vehicle then return end
	local data = vehicles[ vehicle ]
	vehicleID = tonumber( data.vehicleID )
	if vehicleID then
		if vehicleID < 0 or exports.sql:query_free( "DELETE FROM vehicles WHERE vehicleID = " .. vehicleID ) then
			vehicleIDs[ vehicleID ] = nil
			vehicles[ vehicle ] = nil	
			destroyElement( vehicle )
			return true
		else
			return false
		end
	else
		return false
	end
end

function isVehiculoRobado(vehicle)
	local vehicleID = getElementData(vehicle, "idveh")
	local sql = exports.sql:query_assoc("SELECT fecha FROM robos WHERE tipo = 1 AND objetoID = " .. vehicleID )
	local time = getRealTime()
	for k, v in ipairs(sql) do
		if v and v.fecha then
			return true
		end
	end
end

addCommandHandler( { "repairvehicle", "fixvehicle" },
	function( player, commandName, otherPlayer )
		if otherPlayer then
			target, targetName = exports.players:getFromName( player, otherPlayer )
		else
			target = player
			targetName = getPlayerName( player ):gsub( "_", " " )
		end
		if exports.players:getOption( player, "staffduty" ) == true then
			if target then
				local vehicle = getPedOccupiedVehicle( target )
				if vehicle then			
					if getElementData(vehicle, "cepo") and getElementData(vehicle, "cepo") == 1 then outputChatBox("No puedes reparar un vehículo que tiene un cepo.", player, 255, 0, 0) return end
					fixVehicle( vehicle )
					vehAuxResolicitarMejora( vehicle, true )
					removeElementData( vehicle, "pinchado" )
					outputChatBox( "Has reparado el vehículo de  " .. targetName .. ".", player, 0, 255, 153 )
					outputChatBox( "Tu vehículo ha sido reparado por " .. getPlayerName( player ):gsub( "_", " " ) .. ".", target, 0, 255, 153 )
				    --staffMessageAdmin("El Staff "..getPlayerName( player ):gsub( "_", " " ) .." ha reparado administrativamente el coche de "..getPlayerName( target ):gsub( "_", " " ) ..".")

					local nombreStaff = getPlayerName(player):gsub("", " ")
                    local nombreTarget = getPlayerName(target):gsub("", " ")
                    local modelo = getVehicleName(vehicle) or "Desconocido"
                    local mensaje = "El staff " .. nombreStaff .. " reparó el vehículo " .. modelo .. " de " .. nombreTarget .. "."
                    sendToDiscord(mensaje, "🛠️ Vehículo reparado")
				else
					outputChatBox( targetName .. " no esta en un vehículo.", player, 255, 0, 0 )
				end
			end
		else
			outputChatBox("Para poder reparar un vehículo debes de estar en servicio (/staffduty)", player, 255, 0, 0)
		end
	end,
	true
)

addCommandHandler( { "repairvehicles", "fixvehicles" },
	function( player, commandName )
		for k, vehicle in pairs( getElementsByType("vehicle") ) do
			if not getElementData(vehicle, "cepo") then
				fixVehicle( vehicle )
			end
		end
		outputChatBox( "[Colombia Reals]: " .. getPlayerName( player ):gsub( "_", " " ) .. " ha reparado todos los vehículos.", root, 39, 166, 245 )

		local mensaje = "El staff " .. nombre .. " ha reparado todos los vehículos del servidor."
        sendToDiscord(mensaje, "🛠️ Reparación masiva de vehículos")
	end,
	true
)

addCommandHandler( { "fillvehicles", "fuelvehicles", "refillvehicles" },
	function( player, commandName )
		for vehicle, data in pairs( vehicles ) do
			if doesVehicleHaveFuel( vehicle ) and getElementData( vehicle, "fuel" ) < 100 then
				data.fuel = 100
				setElementData( vehicle, "fuel", data.fuel )
			end
		end
		outputChatBox( "[Colombia Reals]: " .. getPlayerName( player ):gsub( "_", " " ) .. " ha rellenado todos los vehículos.", root, 39, 166, 245 )
	end,
	true
)
 
local noRespawnVehicleIDs = { [408] = true }

-- 1 veh / 500ms: evita picos de sync (respawn) en clientes.
-- Antes: 2 cada 300ms → tirones/delay durante todo el barrido.
local REGEN_BATCH_SIZE = 1
local REGEN_BATCH_MS = 500
local regenBatchTimer = nil
local autoRegenBusy = false

local function runVehicleRegenBatch( tasks, onDone )
	if regenBatchTimer and isTimer( regenBatchTimer ) then
		killTimer( regenBatchTimer )
	end
	if #tasks == 0 then
		autoRegenBusy = false
		if onDone then
			onDone( 0 )
		end
		return
	end

	local index = 1
	local processed = 0

	local function runBatch()
		local batchCount = 0
		while index <= #tasks and batchCount < REGEN_BATCH_SIZE do
			local task = tasks[index]
			index = index + 1
			batchCount = batchCount + 1
			if type( task ) == "function" then
				task()
				processed = processed + 1
			end
		end
		if index > #tasks then
			if regenBatchTimer and isTimer( regenBatchTimer ) then
				killTimer( regenBatchTimer )
			end
			regenBatchTimer = nil
			autoRegenBusy = false
			if onDone then
				onDone( processed )
			end
		end
	end

	regenBatchTimer = setTimer( runBatch, REGEN_BATCH_MS, 0 )
	runBatch()
end

local function regenSingleVehicle( vehicle, data, offsetState )
	if not isElement( vehicle ) or not isVehicleEmpty( vehicle ) then
		return
	end
	if noRespawnVehicleIDs[data.vehicleID] or isBolsaBasuraJobTruck( vehicle ) then
		return
	end

	if data.vehicleID < 0 then
		vehicleIDs[data.vehicleID] = nil
		vehicles[vehicle] = nil
		destroyElement( vehicle )
		return
	end

	if getElementData( vehicle, "cepo" ) then
		storeCepoVehicle( vehicle )
		return
	end

	local health = getElementHealth( vehicle )
	respawnVehicle( vehicle )
	setElementHealth( vehicle, health )
	setElementFrozen( vehicle, true )

	for seat, occupant in pairs( getVehicleOccupants( vehicle ) ) do
		setElementDimension( occupant, getElementDimension( vehicle ) )
		setElementInterior( occupant, getElementInterior( vehicle ) )
	end
end

local function collectAutoRegenTasks()
	local tasks = {}
	local offsetState = { v = 0 }
	cepoSlotOffset = 0

	for vehicle, data in pairs( vehicles ) do
		if isElement( vehicle ) and data and data.vehicleID then
			if isVehicleEmpty( vehicle ) and not noRespawnVehicleIDs[data.vehicleID] and not isBolsaBasuraJobTruck( vehicle ) then
				tasks[#tasks + 1] = function()
					regenSingleVehicle( vehicle, data, offsetState )
				end
			end
		end
	end

	return tasks
end

local function startAutoRegenBatch( onDone )
	if autoRegenBusy then
		if onDone then
			onDone( 0, true )
		end
		return false
	end

	autoRegenBusy = true
	runVehicleRegenBatch( collectAutoRegenTasks(), function( count )
		if onDone then
			onDone( count, false )
		end
	end )
	return true
end

addCommandHandler( { "respawnvehicle", "regenerarvehicle", "rv" },
	function( player, commandName, vehicleID )
		vehicleID = tonumber( vehicleID )
		if vehicleID then
			if noRespawnVehicleIDs[vehicleID] then
				outputChatBox("Este vehículo no se puede regenerar.", player, 255, 0, 0)
				return
			end
			local vehicle = vehicleIDs[ vehicleID ]
			if vehicle then
				if vehicleID > 0 then
					if getElementData(vehicle, "cepo") then
						outputChatBox("El vehículo tiene un cepo puesto, vehículo regenerado en depósito (o donde estaba).", player, 255, 0, 0)
						fixVehicle(vehicle)
						return
					else
						respawnVehicle( vehicle )
						if not getElementData(vehicle, "tapada") == true then
							setVehiclePlateText(vehicle, tostring(addZero(tostring(vehicleID), 4)))
						else
							setVehiclePlateText(vehicle, "TAPADA")
						end
						saveVehicle( vehicle )
						setElementFrozen( vehicle, true )
						for seat, occupant in pairs(getVehicleOccupants(vehicle)) do
							setElementDimension(occupant, getElementDimension(vehicle))
							setElementInterior(occupant, getElementInterior(vehicle))
						end
					end
				end
				outputChatBox( "Regenerastes el vehiculo con el ID " .. vehicleID .. " (" .. getVehicleName( vehicle ) .. ").", player,39, 166, 245 )
			else
				local sql = exports.sql:query_assoc_single("SELECT vehicleID FROM vehicles WHERE vehicleID = "..vehicleID)
				if sql and tonumber(sql.vehicleID) then
					outputChatBox("Este vehículo está marcado como inactivo. Usa /activo.", player, 255, 0, 0)
				else
					outputChatBox("Este vehículo no existe.", player, 255, 0, 0)
				end
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [id]", player, 255, 255, 255 )
		end
	end,
	true
)

addCommandHandler( { "respawnvehicles", "regenerarvehicles", "rvs" },
    function( player, commandName )
        setTimer(function()
            startAutoRegenBatch(function(count, skipped)
                if skipped then
                    exports.crp_notify:AddDefault(root, "warning", "Vehiculos", "Ya hay una regeneración en curso.")
                    return
                end
                exports.crp_notify:AddDefault(root, "success", "Vehiculos", "Se regeneraron " .. count .. " vehículos.")
            end)
        end, 10000, 1)

        outputChatBox("[Colombia Reals]: " .. getPlayerName(player):gsub("_", " ") .. " ha activado la regeneración.", root, 39, 166, 245)
        exports.crp_notify:AddDefault(root, "success","Vehiculos", "Todos los vehículos reaparecerán en 10 segundos.")
    end,
true)


function aparcarVehiculo ( player, seat, jack )
	if source and player and seat == 0 and not jack then
	local vehicle = source
	if vehicle then
		local data = vehicles[ vehicle ]
		if data then
			if data.characterID > 0 and not ( models [ getElementModel ( vehicle ) ] ) then
				local x, y, z = getElementPosition( vehicle )
				local rx, ry, rz = getVehicleRotation( vehicle )
				local success, error = exports.sql:query_free( "UPDATE vehicles SET respawnPosX = " .. x .. ", respawnPosY = " .. y .. ", respawnPosZ = " .. z .. ", respawnRotX = " .. rx .. ", respawnRotY = " .. ry .. ", respawnRotZ = " .. rz .. ", respawnInterior = " .. getElementInterior( vehicle ) .. ", respawnDimension = " .. getElementDimension( vehicle ) .. " WHERE vehicleID = " .. data.vehicleID )
				if success then
					setVehicleRespawnPosition( vehicle, x, y, z, rx, ry, rz )
					data.respawnInterior = getElementInterior( vehicle )
					data.respawnDimension = getElementDimension( vehicle )
					saveVehicle( vehicle )
				end
			end
		end
	end
	end
end
addEventHandler ( "onVehicleExit", getRootElement(), aparcarVehiculo )

function aparcarAlIrse(tipo, razon, source)		
	if source and getPedOccupiedVehicle(source) and getPedOccupiedVehicleSeat(source) == 0 then
	local vehicle = getPedOccupiedVehicle(source)
	local data = vehicles[ vehicle ]
		if data then
			if data.characterID > 0  and not ( models [ getElementModel ( vehicle ) ] ) then
				local x, y, z = getElementPosition( vehicle )
				local rx, ry, rz = getVehicleRotation( vehicle )
				local success, error = exports.sql:query_free( "UPDATE vehicles SET respawnPosX = " .. x .. ", respawnPosY = " .. y .. ", respawnPosZ = " .. z .. ", respawnRotX = " .. rx .. ", respawnRotY = " .. ry .. ", respawnRotZ = " .. rz .. ", respawnInterior = " .. getElementInterior( vehicle ) .. ", respawnDimension = " .. getElementDimension( vehicle ) .. " WHERE vehicleID = " .. data.vehicleID )
				if success then
					setVehicleRespawnPosition( vehicle, x, y, z, rx, ry, rz )
					data.respawnInterior = getElementInterior( vehicle )
					data.respawnDimension = getElementDimension( vehicle )
					saveVehicle( vehicle )
				end
			end
		end		
	end
	if p[ source ] then
		p[ source ].vehicle = nil
	end
end
addEventHandler("onPlayerQuit", getRootElement(), aparcarAlIrse)

function parkStaff (player)
	local vehicle = getPedOccupiedVehicle(player)
	if vehicle and getPedOccupiedVehicleSeat(player) == 0 then
	local data = vehicles[ vehicle ]
		if data then
			if hasObjectPermissionTo( player, "command.modchat", false ) then
				local x, y, z = getElementPosition( vehicle )
				local rx, ry, rz = getVehicleRotation( vehicle )
				local success, error = exports.sql:query_free( "UPDATE vehicles SET respawnPosX = " .. x .. ", respawnPosY = " .. y .. ", respawnPosZ = " .. z .. ", respawnRotX = " .. rx .. ", respawnRotY = " .. ry .. ", respawnRotZ = " .. rz .. ", respawnInterior = " .. getElementInterior( vehicle ) .. ", respawnDimension = " .. getElementDimension( vehicle ) .. " WHERE vehicleID = " .. data.vehicleID )
				if success then
					setVehicleRespawnPosition( vehicle, x, y, z, rx, ry, rz )
					data.respawnInterior = getElementInterior( vehicle )
					data.respawnDimension = getElementDimension( vehicle )
					saveVehicle( vehicle, true ) 
					outputChatBox("Has dado park al vehículo correctamente.", player, 0, 255, 0)
				end
			end 
		end		
	end
end
addCommandHandler("parkstaff", parkStaff)
 
addCommandHandler( "getvehicle",
	function( player, commandName, vehicleID )
		vehicleID = tonumber( vehicleID )
		if vehicleID then
			local vehicle = vehicleIDs[ vehicleID ]
			if vehicle then
				local x, y, z, rz = getPositionInFrontOf( player )
				setElementPosition( vehicle, x, y, z )
				setElementDimension( vehicle, getElementDimension( player ) )
				setElementInterior( vehicle, getElementInterior( player ) )
				setVehicleRotation( vehicle, 0, 0, rz )
				outputChatBox( "Has teletransportado el vehiculo " .. vehicleID .. " (" .. getVehicleName( vehicle ) .. ") hacia ti.", player, 0, 255, 153 )

				local nombre = getPlayerName(player) and getPlayerName(player):gsub("_", " ") or "[desconocido]"
				local modelo = vehicle and getVehicleName(vehicle) or "[desconocido]"
				local mensaje = "El staff " .. tostring(nombre) .. " teletransportó hacia sí el vehículo " .. tostring(modelo) .. " con ID: " .. tostring(vehicleID) .. "."
				sendToDiscord(mensaje, "🚗 Vehículo teletransportado")
				-- Un /getveh no debería de solicitar un park automático...
				-- save the vehicle delayed since it might fall down/position might be adjusted to ground position
				--if vehicleID > 0 then
					--setTimer( saveVehicle, 2000, 1, vehicle )
				--end
			else
				local sql = exports.sql:query_assoc_single("SELECT inactivo, cepo FROM vehicles WHERE vehicleID = "..vehicleID)
				if sql then
					if tonumber(sql.cepo) == 1 then
						outputChatBox("Este vehículo tiene un cepo policial.", player, 255, 0, 0)
					elseif tonumber(sql.inactivo) == 1 then
						outputChatBox("Este vehículo está marcado como inactivo. Usa /activo.", player, 255, 0, 0)
					end
					if tonumber(sql.cepo) == 1 then
						outputChatBox("Este vehículo tiene un cepo policial.", player, 255, 0, 0)
					elseif tonumber(sql.garaje) == 1 then
						outputChatBox("Este vehículo está marcado como inactivo. Usa /activo.", player, 255, 0, 0)
					end
				else
					outputChatBox("Este vehículo no existe.", player, 255, 0, 0)
				end
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [id]", player, 255, 255, 255 )
		end
	end,
	true
)

addCommandHandler( "gotovehicle",
	function( player, commandName, vehicleID )
		vehicleID = tonumber( vehicleID )
		if vehicleID then
			local vehicle = vehicleIDs[ vehicleID ]
			if vehicle then
				local x, y, z, rz = getPositionInFrontOf( vehicle )
				setElementPosition( player, x, y, z )
				setElementDimension( player, getElementDimension( vehicle ) )
				setElementInterior( player, getElementInterior( vehicle ) )
				outputChatBox( "Te has teletransportado a " .. vehicleID .. " (" .. getVehicleName( vehicle ) .. ").", player, 0, 255, 153 )
				
				-- save the vehicle delayed since it might fall down/position might be adjusted to ground position
				if vehicleID > 0 then
					setTimer( saveVehicle, 2000, 1, vehicle )
				end
			else
				local sql = exports.sql:query_assoc_single("SELECT inactivo, cepo FROM vehicles WHERE vehicleID = "..vehicleID)
				if sql then
					if tonumber(sql.cepo) == 1 then
						outputChatBox("Este vehículo tiene un cepo policial.", player, 255, 0, 0)
					elseif tonumber(sql.inactivo) == 1 then
						outputChatBox("Este vehículo está marcado como inactivo. Usa /activo.", player, 255, 0, 0)
					end
				else
					outputChatBox("Este vehículo no existe.", player, 255, 0, 0)
				end
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [id]", player, 255, 255, 255 )
		end
	end,
	true
)

addCommandHandler( { "vehicleid", "thisvehicle" },
	function( player, commandName )
		local vehicle = getPedOccupiedVehicle( player )
		if vehicle then
			local vehicleID = vehicles[ vehicle ] and vehicles[ vehicle ].vehicleID
			if vehicleID then
				outputChatBox( "El ID de este " .. getVehicleName( vehicle ) .. " es " .. vehicleID .. ".", player, 0, 255, 0 )
			else
				outputChatBox( "Este " .. getVehicleName( vehicle ) .. " no tiene ID.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "No estas en ningún vehiculo.", player, 255, 0, 0 )
		end
	end
)

addCommandHandler( { "oldvehicleid", "oldvehicle" },
	function( player, commandName )
		local vehicleID = getElementData(player, "aVehiculo")
		if vehicleID then
			if getVehicle(vehicleID) then
				outputChatBox( "El ID de tu anterior " .. getVehicleName( getVehicle(vehicleID) ) .. " es " .. tostring(vehicleID) .. ".", player, 0, 255, 0 )
			else
				outputChatBox( "El ID de tu anterior vehículo es " .. tostring(vehicleID) .. ".", player, 0, 255, 0 )
			end
		else
			outputChatBox( "No se ha podido encontrar el ID de tu anterior vehículo.", player, 255, 0, 0 )
		end
	end
)

addCommandHandler( { "setvehiclecolor", "setcolor" },
    function( player, commandName, other, r, g, b, r2, g2, b2 )
        if ( other and r and g and b and r2 and g2 and b2 ) then
            local other, name = exports.players:getFromName( player, other )
			if other then
				local vehicle = getPedOccupiedVehicle( other )
				if vehicle then
                    local data = vehicles [ vehicle ]
                    if ( data ) then
                        setVehicleColor ( vehicle, r, g, b, r2, g2, b2 )
                        outputChatBox ( "Cambiaste el color de " .. name .. " al vehiculo: " .. getVehicleName ( vehicle ) .. ".", player, 0, 255, 153 )
						vehAuxSaveColors(vehicle)
					else
                        outputChatBox ( "El vehículo no existe.", player, 255, 0, 0 )
                    end
                else
                    outputChatBox ( name .. " no está en un vehículo.", player, 255, 0, 0 )
                end
            end
        else
            outputChatBox ( "Syntax: /" .. commandName .. " [player] [r] [g] [b] [r2] [g2] [b2]", player, 255, 255, 255 )
        end
    end,
    true
)

addCommandHandler( "setvehiclefaction",
	function( player, commandName, other, faction )
		local factionNum = tonumber( faction )
		if not other or not factionNum or not ( factionNum == 0 or exports.factions:getFactionName( factionNum ) ) then
			outputChatBox(
				"Syntax: /"
					.. commandName
					.. " [vehicleID] [faction o 0]  —  o  —  /"
					.. commandName
					.. " [jugador] [faction o 0] (jugador dentro del vehículo)",
				player,
				255,
				255,
				255
			)
			return
		end

		local factionNameStr = ( factionNum == 0 and "ninguna faction" or exports.factions:getFactionName( factionNum ) )
		local charID = -factionNum

		local function notifyDiscord(vehicleLabel, extraTargetLine)
			local staffName = getPlayerName(player):gsub("_", " ")
			local factionLabel = tostring(factionNameStr)
			local mensaje = "El staff **"
				.. staffName
				.. "** asignó el vehículo **"
				.. vehicleLabel
				.. "**"
				.. (extraTargetLine or "")
				.. " a **"
				.. factionLabel
				.. "**."
			sendToDiscord(
				mensaje,
				"🚓 Vehículo asignado a facción",
				"https://discord.com/api/webhooks/1480736463451590778/DZZ2mmAVJF5IEaTTHs8-ZbtcqxgycIbFkKImJUR6zsEHlG4tM6gGVXN2mT8MRDzxBpS0"
			)
		end

		local function applyFactionToVehicleId(vehicleID)
			if not vehicleID or vehicleID <= 0 then
				outputChatBox("El ID de vehículo debe ser un número positivo (vehículo persistente en BD).", player, 255, 0, 0)
				return
			end
			local row = exports.sql:query_assoc_single("SELECT vehicleID FROM vehicles WHERE vehicleID = " .. vehicleID .. " LIMIT 1")
			if not row or not row.vehicleID then
				outputChatBox("No existe ningún vehículo con ID único " .. vehicleID .. " en la base de datos.", player, 255, 0, 0)
				return
			end
			if not exports.sql:query_free("UPDATE vehicles SET characterID = " .. charID .. " WHERE vehicleID = " .. vehicleID) then
				outputChatBox("Error en la base de datos.", player, 255, 0, 0)
				return
			end

			local vehEl = getVehicle(vehicleID)
			local data = vehEl and vehicles[vehEl]
			if data then
				data.characterID = charID
			end
			if vehEl and isElement(vehEl) then
				setElementData(vehEl, "idowner", charID)
			end

			local label = (vehEl and isElement(vehEl) and (getVehicleName(vehEl) or "Desconocido")) or ("ID " .. vehicleID)
			outputChatBox(
				"El "
					.. label
					.. " (ID "
					.. vehicleID
					.. ") ahora pertenece a "
					.. factionNameStr
					.. ".",
				player,
				0,
				255,
				153
			)
			notifyDiscord(label .. " (matrícula ID " .. vehicleID .. ")", "")
		end

		-- Modo por ID único: primer argumento solo dígitos (matrícula / vehicleID en BD)
		if type(other) == "string" and other:match("^%d+$") then
			local vid = tonumber(other)
			if vid then
				applyFactionToVehicleId(math.floor(vid))
				return
			end
		end

		-- Modo clásico: jugador subido al vehículo
		local targetPlr, targetName = exports.players:getFromName(player, other)
		if not targetPlr then
			return
		end
		local vehicle = getPedOccupiedVehicle(targetPlr)
		if not vehicle then
			outputChatBox(targetName .. " no está en un vehículo. Usa /" .. commandName .. " [vehicleID] [faction] con el ID de matrícula.", player, 255, 0, 0)
			return
		end
		local data = vehicles[vehicle]
		if not data then
			outputChatBox("Se ha producido un error. Contacta con un Developer.", player, 255, 0, 0)
			return
		end
		if not (data.vehicleID and data.vehicleID > 0) then
			outputChatBox("Este vehículo no tiene ID único en BD (temporal). No se puede asignar a facción así.", player, 255, 0, 0)
			return
		end
		if not exports.sql:query_free("UPDATE vehicles SET characterID = " .. charID .. " WHERE vehicleID = " .. data.vehicleID) then
			outputChatBox("Error en la base de datos.", player, 255, 0, 0)
			return
		end
		data.characterID = charID
		setElementData(vehicle, "idowner", charID)
		outputChatBox(
			"El "
				.. getVehicleName(vehicle)
				.. " de "
				.. targetName
				.. " ahora pertenece a "
				.. factionNameStr
				.. ".",
			player,
			0,
			255,
			153
		)
		local vehicleName = getVehicleName(vehicle) or "Desconocido"
		notifyDiscord(vehicleName, " de **" .. getPlayerName(targetPlr):gsub("_", " ") .. "**")
	end,
	true
)

function saveVehicle( vehicle, force )
	if vehicle then
		if getElementData( vehicle, "cepo" ) then
			return false
		end
		if models [getElementModel(vehicle)] and not force then return false end
		if getOwner(vehicle) and getOwner(vehicle) <= -1 and not force then return end
		local data = vehicles[ vehicle ]
		if data and data.vehicleID > 0 then
			local x, y, z = getElementPosition( vehicle )
			local rx, ry, rz = getVehicleRotation( vehicle )
			local km = getElementData(vehicle, "km")
			local success, error = exports.sql:query_free( "UPDATE vehicles SET respawnPosX = " .. x .. ", respawnPosY = " .. y .. ", respawnPosZ = " .. z .. ", respawnRotX = " .. rx .. ", respawnRotY = " .. ry .. ", respawnRotZ = " .. rz .. ", respawnInterior = " .. getElementInterior( vehicle ) .. ", respawnDimension = " .. getElementDimension( vehicle ) .. ", posX = " .. x .. ", km = " .. km .. ", posY = " .. y .. ", posZ = " .. z .. ", rotX = " .. rx .. ", rotY = " .. ry .. ", rotZ = " .. rz .. ", health = " .. math.min( 1000, math.ceil( getElementHealth( vehicle ) ) ) .. ", interior = " .. getElementInterior( vehicle ) .. ", dimension = " .. getElementDimension( vehicle ) .. ", fuel = " .. data.fuel .. " WHERE vehicleID = " .. data.vehicleID )	
		end  
	end
end

addEventHandler( "onResourceStop", resourceRoot,
	function( )
		for vehicle in pairs( vehicles ) do
			if isElement( vehicle ) then
				saveVehicle( vehicle )
			end
		end

		if spawnQueueTimer and isTimer( spawnQueueTimer ) then
			killTimer( spawnQueueTimer )
		end
		spawnQueueTimer = nil
		spawnQueue = {}

		if regenBatchTimer and isTimer( regenBatchTimer ) then
			killTimer( regenBatchTimer )
		end
		regenBatchTimer = nil
		autoRegenBusy = false

		vehicles = { }
		vehicleIDs = { }
	end
)

addEventHandler( "onVehicleRespawn", root,
	function( )
		local data = vehicles[ source ]
		if data and data.vehicleID > 0 then
			setElementInterior( source, data.respawnInterior )
			setElementDimension( source, data.respawnDimension )
			saveVehicle( source )
		end
	end
)

addEventHandler( "onPlayerJoin", root,
	function( )
		bindKey( source, "num_3", "down", "lockvehicle" )
		bindKey( source, "num_1", "down", "toggleengine" )
		bindKey( source, "num_2", "down", "togglelights" )
		bindKey( source, "num_0", "down", toggleFreezeStatus )
		bindKey( source, "n", "down", toggleFreezeStatus )
		bindKey( source, "k", "down", "lockvehicle" )
		bindKey( source, "j", "down", "toggleengine" )
		bindKey( source, "l", "down", "togglelights" )
	end
)

addEventHandler( "onElementDestroy", root,
	function( )
		if getElementType(source) ~= "vehicle" then
			return
		end
		if vehicles[ source ] then
			vehicleIDs[ vehicles[ source ].vehicleID ] = nil
			vehicles[ source ] = nil
		end
	end
)

addEventHandler( "onVehicleStartEnter", root,
	function( player )
		if isVehicleLocked( source ) then
		  if getVehicleType(source) == "Automobile" then
		  	outputChatBox( "intenta abrir la puerta del " .. getServerVehicleDisplayName(source) .. " y no puede porque está cerrada.", player, 255, 0, 0 )

		  elseif getVehicleType(source) == "Bike" or getVehicleType(source) == "BMX" then
		  	outputChatBox("intenta subirse a la " .. getServerVehicleDisplayName(source) .. " y no puede porque tiene la funda puesta.", player, 255, 0, 0 )
			--exports.chat:me( player, "intenta subirse a la " .. getServerVehicleDisplayName(source) .. " y no puede porque tiene la funda puesta." )
		  elseif getVehicleType(source) == "Boat" then
			exports.chat:me( player, "intenta entrar en la cabina del " .. getServerVehicleDisplayName(source) .. " y no puede porque está cerrada." )
		  end
		  cancelEvent( )
		end
	end
)

addEventHandler( "onVehicleEnter", root,
	function( player, seat )
		if isVehicleLocked( source ) then
			-- onVehicleEnter no es cancelable en MTA; se expulsa al ped si entró igualmente
			removePedFromVehicle( player )
			setElementFrozen(source, true)
			if getVehicleType(source) == "Automobile" then
				outputChatBox( "(( Este " .. getServerVehicleDisplayName(source) .. " está cerrado. ))", player, 255, 0, 0 )
			elseif getVehicleType(source) == "BMX" or getVehicleType(source) == "Bike" then
				outputChatBox( "(( Esta " .. getServerVehicleDisplayName(source) .. " está cerrada. ))", player, 255, 0, 0 )
			end
		else
			--triggerEvent("onStopAlarm", source, source)
			local data = vehicles[ source ]
			if data then
				if seat == 0 then
					vehAuxResolicitarMejora(source)
				end
				if data.characterID > 0 then
					local name = exports.players:getCharacterName( data.characterID )
					if name then
						--setTimer(triggerClientEvent, 2500, 1, player, "gui:hint", player, "         Este  "..getServerVehicleDisplayName(source), "          Pertenece a " .. name .. ".", 1 )
						triggerClientEvent( player, "gui:hint", player, "         Este  "..getServerVehicleDisplayName(source), "          Pertenece a " .. name .. ".", 4 )
					else
						outputDebugString( "Vehiculo con ID " .. data.vehicleID .. " (" .. getServerVehicleDisplayName(source) .. ") pertenece a un personaje borrado.", 3 )
					end
				elseif data.characterID < 0 then
					triggerClientEvent( player, "gui:hint", player, "          Este "..getServerVehicleDisplayName(source), "          Pertenece a " .. tostring( exports.factions:getFactionName( -data.characterID ) )..".", 1 )
				end
				if not p[ player ] then
					p[ player ] = { }
				end
				p[ player ].vehicle = source
				setVehicleEngineState( source, not doesVehicleHaveEngine( source ) or data.engineState )
			end
			if (getVehicleType(source) == "BMX" or getVehicleType(source) == "Bike") and player then
					toggleControl(player, "vehicle_secondary_fire", false)
					toggleControl(player, "steer_forward", false)
			else
				if player and getElementType(player) == "player" then
					toggleControl(player, "vehicle_secondary_fire", true)
					toggleControl(player, "steer_forward", true)
				end
			end
			setElementData(player, "inVehicle", true)
		end
	end
)

addEventHandler( "onVehicleExit", root,
	function( player, seat )
		if source then
			if seat and seat == 0 then
				setElementData(source, "aConductor", getPlayerName(player))
			end
			setElementData(player, "aVehiculo", getElementData(source, "idveh"))
		end
		if p[ player ] then
			p[ player ].vehicle = nil
		end
		removeElementData(player, "inVehicle")
	end
)

function ultimoConductor (player)
	local vehicle = getPedOccupiedVehicle(player)
	if not vehicle then outputChatBox("Debes de estar subido en un vehículo.", player, 255, 0, 0) return end
	if not getElementData(vehicle, "aConductor") then outputChatBox("No hay datos registrados del último conductor de este vehículo.", player, 255, 0, 0) return end
	local name = getElementData(vehicle, "aConductor"):gsub("_", " ")
	if name then
		outputChatBox("El último conductor de este vehículo fue: "..name, player, 0, 255, 0)
	else
		outputChatBox("No hay datos registrados del último conductor de este vehículo.", player, 255, 0, 0)
	end
end
addCommandHandler("ultimoconductor", ultimoConductor)
addCommandHandler("uc", ultimoConductor)

function ultimoGolpeador (player)
	local vehicle = getPedOccupiedVehicle(player)
	if not vehicle then outputChatBox("Debes de estar subido en un vehículo.", player, 255, 0, 0) return end
	if not getElementData(vehicle, "aGolpeador") then outputChatBox("No hay datos registrados del último conductor de este vehículo.", player, 255, 0, 0) return end
	local name = getElementData(vehicle, "aGolpeador"):gsub("_", " ")
	if name then
		outputChatBox("El último que golpeó este vehículo fue: "..name, player, 0, 255, 0)
	else
		outputChatBox("No hay datos registrados del último que golpeó este vehículo.", player, 255, 0, 0)
	end
end
addCommandHandler("ultimogolpe", ultimoGolpeador)
addCommandHandler("ug", ultimoGolpeador)

addEventHandler( "onPlayerWasted", root,
	function( )
		if p[ source ] then
			p[ source ].vehicle = nil
		end
	end
)

local function lockVehicle( player, vehicle, driver )
	local vehicleID = vehicles[ vehicle ] and vehicles[ vehicle ].vehicleID
	if vehicleID and ( vehicleID < 0 or exports.sql:query_free( "UPDATE vehicles SET locked = 1 - locked WHERE vehicleID = " .. vehicleID ) ) then
		triggerEvent("onStopAlarm", vehicle, vehicle)
		if getElementData(vehicle, "forcelock") then
			outputChatBox("Por alguna razón, este vehículo tiene forzado el cierre.", player, 255, 0, 0)
			return
		end
		if driver then
			if getVehicleType(vehicle) == "Bike" or getVehicleType(vehicle) == "BMX" or getVehicleType(vehicle) == "Quad" then
				outputChatBox("No puedes poner una funda a este vehículo estando subido a él", player, 255, 0, 0)
				return false
			elseif getVehicleType(vehicle) == "Automobile" then
				exports.chat:me( player, ( isVehicleLocked( vehicle ) and "abre" or "cierra" ) .. " las puertas del vehículo." )
			elseif getVehicleType(vehicle) == "Helicopter" then
				exports.chat:me( player, ( isVehicleLocked( vehicle ) and "abre" or "cierra" ) .. " el helicóptero." )
			elseif getVehicleType(vehicle) == "Boat" then
				exports.chat:me( player, ( isVehicleLocked( vehicle ) and "abre" or "cierra" ) .. " la cabina del barco." )
			elseif getVehicleType(vehicle) == "Monster Truck" then
				exports.chat:me( player, ( isVehicleLocked( vehicle ) and "abre" or "cierra" ) .. " la cabina del camión." )
			end
		else--outputChatBox( ( getVehicleOverrideLights( vehicle ) == 2 and 1 and "Enciende" or "Apaga" ) .. " las luces." , player, 255, 255, 255 )
			if getVehicleType(vehicle) == "Bike" or getVehicleType(vehicle) == "BMX" or getVehicleType(vehicle) == "Quad" then
				outputChatBox("coge la funda y la " .. (isVehicleLocked(vehicle) and "quita de" or "pone en") .. " su " .. getVehicleName(vehicle) .. ".", player, 255, 255, 255)
			elseif getVehicleType(vehicle) == "Automobile" then
				outputChatBox("Presiona el boton de sus llaves y " .. (isVehicleLocked(vehicle) and "abre" or "cierra") .. " su " .. getVehicleName(vehicle) .. ".", player, 255, 255, 255)
			elseif getVehicleType(vehicle) == "Helicopter" then
				exports.chat:me( player, ( isVehicleLocked( vehicle ) and "abre" or "cierra" ) .. " el helicóptero." )
			elseif getVehicleType(vehicle) == "Boat" then
				exports.chat:me( player, ( isVehicleLocked( vehicle ) and "abre" or "cierra" ) .. " la cabina del barco." )
			elseif getVehicleType(vehicle) == "Monster Truck" then
				exports.chat:me( player, ( isVehicleLocked( vehicle ) and "abre" or "cierra" ) .. " la cabina del camión." )
			end
		end
		setVehicleLocked( vehicle, not isVehicleLocked( vehicle ) )
		return true
	end
	return false
end

addCommandHandler( "lockvehicle",
	function( player, commandName )
		if exports.players:isLoggedIn( player ) then
			if getElementData( player, "interiorMarker" ) then
				return
			end		
			if isPedEnteringVehicle( player ) then
				return
			end	
			local vehicle = getPedOccupiedVehicle( player )
			local vehicleID = vehicle and vehicles[ vehicle ] and vehicles[ vehicle ].vehicleID
			if vehicleID then
				local driver = getVehicleOccupant( vehicle ) == player
				local pas1 = getVehicleOccupant( vehicle, 1 ) == player
				local pas2 = getVehicleOccupant( vehicle, 2 ) == player
				local pas3 = getVehicleOccupant( vehicle, 3 ) == player
				local pas4 = getVehicleOccupant( vehicle, 4 ) == player
				if (driver or pas1 or pas2 or pas3 or pas4 or exports.items:has( player, 1, vehicleID )) or getElementData(player,"account:gmduty") == true or isVehiculoRobado(vehicle) == true then
					lockVehicle( player, vehicle, driver )
					local x, y, z = getElementPosition(vehicle)
				end
			else
				local dimension = getElementDimension( player )
				local minDistance = 20
				local vehicle = nil
				local x, y, z = getElementPosition( player )
				for key, value in pairs( vehicles ) do
					if dimension == getElementDimension( key ) then
						local distance = getDistanceBetweenPoints3D( x, y, z, getElementPosition( key ) )
						if distance < minDistance then
							if exports.items:has( player, 1, value.vehicleID ) or ( value.characterID < 0 and exports.factions:isPlayerInFaction( player, -value.characterID ) ) or ( models [ getElementModel ( key ) ] ) or getElementData(player,"account:gmduty") == true then
								minDistance = distance
								vehicle = key
							end
						end
					end
				end
				if vehicle then
					lockVehicle( player, vehicle )
					triggerClientEvent("onSonidoMando", player, x, y, z)
					setVehicleOverrideLights(vehicle, 2)
					setTimer(function () setVehicleOverrideLights(vehicle, 1) end, 200, 1)
				end
			end
		end
	end
)

function toggleFreezeStatus(thePlayer)
	local playerVehicle = getPedOccupiedVehicle(thePlayer)
	if not playerVehicle then
		return
	end

	local seat = getPedOccupiedVehicleSeat(thePlayer)
	local vType = getVehicleType(playerVehicle)
	local isFrozen = isElementFrozen(playerVehicle)

	-- Si ya está congelado: soltar siempre (mismo efecto que /dcar).
	-- Evita quedarse trabado por velocidad / "no está en el suelo".
	if isFrozen then
		if vType == "Automobile" and seat ~= 0 and seat ~= 1 then
			return
		end
		if getElementData(playerVehicle, "cepo") == 1 then
			setElementCollisionsEnabled(playerVehicle, true)
			setElementVelocity(playerVehicle, 0, 0, 0)
			setElementAngularVelocity(playerVehicle, 0, 0, 0)
			setElementFrozen(playerVehicle, true)
			outputChatBox("No puedes quitar el freno de mano: el vehículo tiene un cepo.", thePlayer, 255, 0, 0)
			return
		end
		if not getElementCollisionsEnabled(playerVehicle) then
			setElementCollisionsEnabled(playerVehicle, true)
			setElementVelocity(playerVehicle, 0, 0, 0)
			setElementAngularVelocity(playerVehicle, 0, 0, 0)
		end
		setElementFrozen(playerVehicle, false)
		if vType == "BMX" or vType == "Bike" then
			outputChatBox("quita la pata de cabra.", thePlayer, 255, 255, 255)
		elseif vType == "Boat" then
			outputChatBox("recoge el ancla del barco.", thePlayer, 255, 255, 255)
		elseif vType == "Plane" or vType == "Helicopter" then
			outputChatBox("quita el seguro anti-despegue.", thePlayer, 255, 255, 255)
		else
			outputChatBox("quita el freno de mano.", thePlayer, 255, 255, 255)
		end
		return
	end

	-- Poner freno / pata / ancla: sigue con validaciones
	local sx, sy, sz = getElementVelocity(playerVehicle)
	local velocidad = (sx ^ 2 + sy ^ 2 + sz ^ 2) ^ 0.5
	if (velocidad * 180) > 2 then
		return
	end

	if vType == "Automobile" then
		if seat ~= 0 and seat ~= 1 then
			return
		end
		if not isVehicleOnGround(playerVehicle) then
			outputChatBox("¡No puedes poner el freno de mano si no estás en el suelo!", thePlayer, 255, 0, 0)
			return
		end
		setElementFrozen(playerVehicle, true)
		outputChatBox("pone el freno de mano.", thePlayer, 255, 0, 0)
	elseif vType == "BMX" or vType == "Bike" then
		setElementFrozen(playerVehicle, true)
		outputChatBox("pone la pata de cabra.", thePlayer, 255, 255, 255)
	elseif vType == "Boat" then
		setElementFrozen(playerVehicle, true)
		outputChatBox("tira el ancla del barco.", thePlayer, 255, 255, 255)
	elseif vType == "Plane" or vType == "Helicopter" then
		setElementFrozen(playerVehicle, true)
		outputChatBox("pone el seguro anti-despegue.", thePlayer, 255, 255, 255)
	else
		setElementFrozen(playerVehicle, true)
		outputChatBox("Pone el freno de mano.", thePlayer, 255, 255, 255)
	end
end

addCommandHandler( "toggleengine",
	function( player, commandName )
		if exports.players:isLoggedIn( player ) then
			local vehicle = getPedOccupiedVehicle( player )
			if not vehicle then return end
			if getElementData(vehicle, "inTunning") then
				vehAuxApplyTunning(vehicle)
				outputChatBox("Cambios de tunning cancelados.", player, 255, 0, 0)
				removeElementData(vehicle, "inTunning")
			end
			if getElementData(vehicle, "inVinilos") then -- No se han confirmado los vinilos. Recargando tunning.
				vehAuxApplyTunning(vehicle)
				outputChatBox("Vinilos sin confirmar, modificaciones eliminadas.", player, 255, 0, 0)
				removeElementData(vehicle, "inVinilos")
			end
			if vehicle and getVehicleOccupant( vehicle ) == player and doesVehicleHaveEngine( vehicle ) then
				local data = vehicles[ vehicle ]
				if data then
					if getElementData( vehicle, "cepo" ) == 1 and not data.engineState then
						outputChatBox( "No puedes arrancar un vehículo que tiene un cepo.", player, 255, 0, 0 )
						setVehicleEngineState( vehicle, false )
						return
					end
					if data.vehicleID < 0 or exports.sql:query_free( "UPDATE vehicles SET engineState = 1 - engineState WHERE vehicleID = " .. data.vehicleID ) then
						if exports.items:has ( player, 1, data.vehicleID ) or data.vehicleID < 0 or ( data.characterID < 0 and exports.factions:isPlayerInFaction( player, -data.characterID ) ) or ( models [ getElementModel ( vehicle ) ] ) or getElementData(player,"account:gmduty") == true or isVehiculoRobado(vehicle) == true then
							if math.floor( getElementHealth( vehicle ) + 0.5 ) > 359 then
								if data.fuel <= 0 then setVehicleEngineState( vehicle, false ) triggerClientEvent( player, "gui:hint", player, "Sin gasolina", "Tu " .. getVehicleName( vehicle ) .. " No arranca sin gasolina!\nPara que no te vuelva a pasar esto recarga cada un tiempo.", 3 ) return end
								if getElementData( vehicle, "averiado" ) then exports.chat:ame(player, "Vehículo", "Podrias ver que el motor hace ruidos extraños.") exports.chat:me( player, "intenta arrancar pero no puede." ) return end
								setVehicleEngineState( vehicle, not data.engineState )
								data.engineState = not data.engineState
								outputChatBox( ( data.engineState and "Enciende" or "Apaga" ).. " el motor." , player, 255, 255, 255 )
								--exports.chat:me( player, ( data.engineState and "enciende" or "apaga" ) .. " el motor." )
							else
								outputChatBox( "El motor ha reventado.", player, 255, 0, 0 )
							end
						else
							outputChatBox( "No tienes llaves para arrancar este vehículo.", player, 255, 0, 0 )
						end
					end
				end
			end
		end
	end
)

addCommandHandler( "togglelights",
	function( player, commandName )
		if exports.players:isLoggedIn( player ) then
			local vehicle = getPedOccupiedVehicle( player )
			if vehicle and getVehicleOccupant( vehicle ) == player then
				local data = vehicles[ vehicle ]
				if data then
					if data.vehicleID < 0 or exports.sql:query_free( "UPDATE vehicles SET lightsState = 1 - lightsState WHERE vehicleID = " .. data.vehicleID ) then
						setVehicleOverrideLights( vehicle, getVehicleOverrideLights( vehicle ) == 2 and 1 or 2 )
						outputChatBox( ( getVehicleOverrideLights( vehicle ) == 2 and 1 and "Enciende" or "Apaga" ) .. " las luces." , player, 255, 255, 255 )
						--exports.chat:me( player, ( getVehicleOverrideLights( vehicle ) == 2 and 1 and "enciende" or "apaga" ) .. " las luces." )
					end
				end
			end
		end
	end
)


function getVehicle( vehicleID )
	return vehicleIDs[ vehicleID ] or false
end

function getIDFromVehicle( vehicle )
	return vehicles[ vehicle ] and vehicles[ vehicle ].vehicleID or false
end

function getOwner( vehicle )
	if vehicles[ vehicle ] then
		local owner = vehicles[ vehicle ].characterID
		return owner ~= 0 and owner or false -- false is in that case civilian
	end
end

function toggleLock( player, vehicle )
	return getElementType( player ) == "player" and isElement( vehicle ) and lockVehicle( player, vehicle, false ) or false
end

--
-- Vehículos temporales (/vehicle): estos modelos se pintan en amarillo #ffe202 (resto queda por defecto del juego).
local TEMP_VEHICLE_MODELS_AMARILLO = {
	[589] = true, -- Jester / Supra (añade más IDs: [411] = true, ...)
}

local function aplicarColorTemporalSiAplica(vehicle, modelId)
	if not isElement(vehicle) then return end
	modelId = modelId or getElementModel(vehicle)
	if not TEMP_VEHICLE_MODELS_AMARILLO[modelId] then return end
	local r, g, b = 255, 226, 2 -- #ffe202
	setVehicleColor(vehicle, r, g, b, r, g, b, r, g, b, r, g, b)
end

local tempIDCounter = 0
addCommandHandler( { "temporaryvehicle", "tempvehicle", "vehicle" },
	function( player, commandName, ... )
		local modelText = table.concat( { ... }, " " )
		local model = resolveVehicleModelFromText(modelText)
		if model then
			local x, y, z, rz = getPositionInFrontOf( player )
			
			local vehicle = createVehicle( model, x, y, z, 0, 0, rz )
			if vehicle then
				tempIDCounter = tempIDCounter - 1
				local vehicleID = tempIDCounter
				
				-- tables for ID -> vehicle and vehicle -> data
				vehicleIDs[ vehicleID ] = vehicle
				vehicles[ vehicle ] = { vehicleID = vehicleID, characterID = 0, engineState = true, tintedWindows = false, fuel = 100 }
				
				-- some properties
				setElementInterior(vehicle, getElementInterior( player ) )
				setElementDimension(vehicle, getElementDimension( player ) )
				setVehicleEngineState(vehicle, false )
				setVehicleOverrideLights(vehicle, 1 )
				setElementData(vehicle, "fuel", 100 )
				setElementData(vehicle, "idveh", vehicleID)
		        setElementData(vehicle, "motor", 3 )
		        setElementData(vehicle, "frenos", 3 )
				setElementData(vehicle, "seguro", 0 )
				setElementData(vehicle, "marchas", 0 )
				setElementData(vehicle, "km", 0 )	
				setVehiclePlateText(vehicle, "CZRP")
				aplicarColorTemporalSiAplica(vehicle, model)
				outputChatBox( "Has creado un " .. getVehicleName( vehicle ) .. " temporal con ID " .. vehicleID .. ".", player, 0, 255, 0 )

				local nombre = (getPlayerName(player) and getPlayerName(player):gsub("_", " ")) or "[desconocido]"
				local modelo = getVehicleName(vehicle) or tostring(model)
				local mensaje = "El staff **" .. tostring(nombre) .. "** creó un vehículo **temporal " .. tostring(modelo) .. "** con ID: **" .. tostring(vehicleID) .. "**."
                sendToDiscord(mensaje, "🚗 Vehículo temporal creado")
			else
				if not outputCreateVehicleFailHint(player, model) then
					outputChatBox( "Modelo incorrecto.", player, 255, 0, 0 )
				end
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [modelo]", player, 255, 255, 255 )
		end
	end,
	true
)

function increaseFuel( vehicle, amount )
	local data = vehicles[ vehicle ]
	if data and doesVehicleHaveFuel( vehicle ) then
		if data.fuel + amount <= 101 then
			data.fuel = data.fuel + amount
			setElementData( vehicle, "fuel", math.floor( data.fuel + 0.5 ) )
		end
	end
end

local function getStaff( )
	local t = { }
	local r = { }
	for key, value in ipairs( getElementsByType( "player" ) ) do
		if hasObjectPermissionTo( value, "command.modchat", false ) then
			if getElementData(value, "account:gmduty") or getElementData(value, "account:helpduty") then
				t[ #t + 1 ] = value
			end
			r[ #r + 1 ] = value
		end
	end
	if #t and #t > 0 then
		return t
	else
		return r
	end
end

local function staffMessage( message )
	for key, value in ipairs( getStaff( true ) ) do
		outputChatBox( message, value, 0, 255, 255 )
	end
end

function staffMessageAdmin( message )
	for key, value in ipairs( getStaff( true ) ) do
		outputChatBox( message, value, 255, 0, 0 )
	end
end

addEventHandler( "onVehicleDamage", root,
	function( loss )
		if getElementHealth( source ) <= 360 then
			setElementHealth( source, 305 )
			setVehicleEngineState( source, false )
			if vehicles[ source ] then
				vehicles[ source ].engineState = false
				if getVehicleOccupant( source ) then
					outputChatBox( "(( El motor ha reventado. ))", getVehicleOccupant( source ), 255, 204, 0 )
				end
			end
		end
	end
)

addEvent("onTakeSS", true)
addEventHandler( "onTakeSS", root,
	function( sX, sY, idv, player )
		if sX and sY and idv and player and not getElementData(player, "ss") == true and idv >= 1 and getElementType(player) == "player" then
			--takePlayerScreenShot(player, sX, sY, tostring(idv).." - "..getPlayerName(player):gsub("_", " "), 30)
			setElementData(player, "ss", true)
			setElementData(getVehicle(idv), "aGolpeador", getPlayerName(player))
			staffMessage("DMCAR: ["..tostring(getElementData(player, "playerid")).."]"..getPlayerName(player):gsub("_", " ").. " ha dañado el vehículo con el ID "..tostring(idv))
			setTimer(function () removeElementData(player, "ss") end, 5000, 1, player)	
		end
	end
)
 
--[[addEventHandler( "onPlayerScreenShot", root,
	function( resource, status, imagen, timestamp, tag )
		if status == "ok" then
		img = fileCreate("/dm/"..tostring(tag).." - "..tostring(timestamp)..".jpg")
		fileWrite(img, imagen)
		fileClose(img)
		end
	end
)]]

addCommandHandler( { "setowner", "cambiarpropietario" },
	function( player, commandName, otherPlayer )
		if exports.players:isLoggedIn( player ) and hasObjectPermissionTo( player, "command.adminchat", false ) then
			-- Usar el ped nativo: getPedOccupiedVehicle está filtrado y puede devolver false aunque el ped vaya dentro del coche.
			local vehicle = isPedInVehicle( player ) and getPedOccupiedVehicle_( player )
			if not vehicle then
				outputChatBox( "No estás en un vehículo.", player, 255, 0, 0 )
				return
			end
			local other = exports.players:getFromName( player, otherPlayer )
			if not other then
				outputChatBox( "Jugador no encontrado. Uso: /" .. commandName .. " [jugador]", player, 255, 0, 0 )
				return
			end
			local data = vehicles[ vehicle ]
			local vehicleID = data and data.vehicleID or tonumber( getElementData( vehicle, "idveh" ) )
			if not vehicleID then
				outputChatBox( "Este vehículo no tiene ID de garaje registrado (no está en la base de datos de vehículos).", player, 255, 0, 0 )
				return
			end
			local characterID = tonumber( exports.players:getCharacterID( other ) )
			if not characterID or characterID < 1 then
				outputChatBox( "Ese jugador no tiene personaje válido (characterID).", player, 255, 0, 0 )
				return
			end
			if vehicleID < 0 then
				outputChatBox( "Error. El vehículo es temporal (ID negativo); no se puede asignar dueño en BD.", player, 255, 0, 0 )
				return
			end
			if not exports.sql:query_free( "UPDATE vehicles SET characterID = " .. characterID .. " WHERE vehicleID = " .. vehicleID ) then
				outputChatBox( "No se pudo actualizar el propietario en la base de datos.", player, 255, 0, 0 )
				return
			end
			exports.items:give( other, 1, vehicleID )
			if data then
				data.characterID = characterID
			end
			setElementData( vehicle, "idowner", characterID )
			local vname = getServerVehicleDisplayName( vehicle )
			outputChatBox(
				"El vehículo " .. vname .. " con el ID " .. vehicleID .. " pertenece ahora a " .. getPlayerName( other ):gsub( "_", " " ) .. ".",
				player,
				0,
				255,
				153
			)

			local staffName = getPlayerName( player ):gsub( "_", " " )
			local newOwnerName = getPlayerName( other ):gsub( "_", " " )
			local mensaje = "El staff " .. staffName .. " cambió el propietario del vehículo **" .. vname .. "** (ID: **" .. vehicleID .. "**) a **" .. newOwnerName .. "**."
			sendToDiscord( mensaje, "🚘 Transferencia de propiedad" )
			sendToDiscord(
				mensaje,
				"🚘 Transferencia de propiedad",
				"https://discord.com/api/webhooks/1480727250700734526/7M0FqQQFFu_yExQjooowLd5-udPp-NhsE2MRtqdVAkqI5Bj457ve8Phk9s3-D3FfarQ_"
			)
		end
	end
)

function darPapelesOff(player)
	outputChatBox("Comando desactivado. A partir de ahora, deberás de usar /venderveh [jugador] [precio]", player, 255, 255, 255)
end
addCommandHandler("darpapeles", darPapelesOff)
          -- 🚫 Modelos bloqueados para venta


		  
local blockedModels = {
    [424] = true, -- CAN NAM (BF INJECTION) ---VIP
    [409] = true, -- HAMMER (LIMUSINE) ---VIP
    [415] = true, -- CORVETTE (CHEETAH) ---VIP
    [411] = true, -- FERRARI (INFERNUS) ---VIP
    [458] = true, -- MERCEDES GLE 300 (SOLAIR) ---VIP
    [561] = true, -- MERCEDES G63 BRABUS (STRATUM) ---VIP
    [550] = true, -- LAMBORGHINI URUS (SUNRISE) ---EXCLUSIVO
    [451] = true, -- LAMBORGHINI SVJ (TURISMO) ---EXCLUSIVO
    [494] = true, -- PORSCHE 911 GT3 RS (HOTRING RACER) ---VIP
    [496] = true, -- MCLAREN P1 (BLISTA COMPACT) ---VIP
    [492] = true, -- ROLL ROYCE CULLINAM (GREENWOOD) ---EXCLUSIVO
    [517] = true, -- AUDI R8 V10 (MAJESTIC) ---VIP
    [429] = true, -- FERRARI 488 (BANSHEE) ---VIP
    [493] = true, -- FERRARI 488 (BANSHEE) ---VIP
    [457] = true, -- FERRARI 488 (BANSHEE) ---VIP
    [441] = true, -- FERRARI 488 (BANSHEE) ---VI
    [593] = true, -- FERRARI 488 (BANSHEE) ---VIP
    [487] = true, -- FERRARI 488 (BANSHEE) ---VIP
}

addCommandHandler("venderveh",
function(thePlayer, commandName, otherPlayer, cantidad)
    if exports.players:isLoggedIn(thePlayer) then
        local vehicle = getPedOccupiedVehicle(thePlayer)
        if not vehicle then
            outputChatBox("Debes estar dentro de un vehículo.", thePlayer, 255, 0, 0)
            return
        end

        -- 🔒 Bloquear modelos de la lista
        local model = getElementModel(vehicle)
        if blockedModels[model] then
            exports["crp_notify"]:AddDefault(thePlayer, "error", "Información", "Este vehículo es VIP/EXCLUSIVO y no se puede vender.")
            return
        end

        local vehicleID = vehicles[vehicle] and vehicles[vehicle].vehicleID
        local data = vehicles[vehicle]
        if otherPlayer and cantidad and vehicleID and math.ceil(vehicleID) == vehicleID and vehicleID > 0 then
            local other, name = exports.players:getFromName(thePlayer, otherPlayer)
            local playerID = exports.players:getCharacterID(thePlayer)
            if other then
                if player ~= other then
                    local otherID = exports.players:getCharacterID(other)
                    local x, y, z = getElementPosition(thePlayer)
                    if getDistanceBetweenPoints3D(x, y, z, getElementPosition(other)) < 25 then
                        local owner = exports.vehicles:getOwner(vehicle)
                        local ownername = exports.players:getCharacterName(owner)
                        if (playerID == owner) or (tonumber(owner)< 0 and exports.factions:isFactionOwner(thePlayer, -1*tonumber(owner))) then
                            if tonumber(owner) < 0 and tonumber(owner) ~= -11 and tonumber(owner) ~= -13 and tonumber(owner) ~= -12 then
                                outputChatBox("No eres el propietario del vehículo.", thePlayer, 255, 0, 0)
                                return
                            end

                            -- Bloquear si es un vehículo personalizado
                            if getElementData(vehicle, "getCustomModel") then
                                exports["crp_notify"]:AddDefault(thePlayer, "error", "Información", "Este vehículo es exclusivo y no se puede vender.")
                                return
                            end

                            local sql = exports.sql:query_assoc_single("SELECT * FROM prestamos WHERE tipo = 1 AND cantidad > pagado AND objetoID = " .. vehicleID)
                            if sql and sql.prestamoID then 
                                outputChatBox("¡No puedes vender un vehículo que tiene un préstamo pendiente de pago!", thePlayer, 255, 0, 0) 
                                return 
                            end

                            if vehAuxIsModelVIP(getVehicleName(vehicle)) and not hasObjectPermissionTo(other, 'command.vip', false) then
                                outputChatBox("¡Este vehículo es VIP, y solo puedes venderlo a otro usuario VIP!", thePlayer, 180, 0, 255)
                                return
                            end
                            if tonumber(cantidad) < 1000 then
                                outputChatBox("¡Debes de vender tu vehículo al menos por $1000!", thePlayer, 255, 0, 0)
                                return
                            end
                            local vehicleOther = getPedOccupiedVehicle(other)
                            if not vehicleOther or vehicle ~= vehicleOther then 
                                outputChatBox("¡El comprador debe de estar subido en el vehículo!", thePlayer, 255, 0, 0) 
                                return 
                            end
                            local dineroActual = exports.bank:getDinero(other)
                            if tonumber(dineroActual) < tonumber(cantidad) then
                                outputChatBox("¡El comprador no tiene tanto dinero en su cuenta bancaria!", thePlayer, 255, 0, 0)
                                outputChatBox("¡No tienes tanto dinero en tu cuenta bancaria!", other, 255, 0, 0)
                                return
                            end
                            outputChatBox("Has ofrecido tu "..getVehicleName(vehicle).." con matrícula " .. vehicleID .. " a " .. name .. " por $"..tostring(cantidad)..". Espera a que acepte la compra.", thePlayer, 0, 255, 0)
                            outputChatBox(getPlayerName(thePlayer):gsub("_", " ") .. " te ha ofrecido su "..getVehicleName(vehicle).." con matrícula " .. vehicleID .. " por $"..tostring(cantidad)..". Utiliza /comprarveh para autorizar la compra.", other, 0, 255, 0)
                            setElementData(vehicle, "precioVenta", tonumber(cantidad))
                            setElementData(vehicle, "playerVendedor", tostring(getPlayerName(thePlayer)))
                        else
                            outputChatBox("No eres el propietario del vehículo.", thePlayer, 255, 0, 0)
                        end
                    else
                        outputChatBox("Estás demasiado lejos de " .. name .. ".", thePlayer, 255, 0, 0)
                    end
                else
                    outputChatBox("No puedes venderte un vehículo a ti mismo.", thePlayer, 255, 0, 0)
                end
            end
        else
            outputChatBox("Syntax: /" .. commandName .. " [jugador] [precio]", thePlayer, 255, 255, 255)
        end
    end
end)


function aceptarCompra (comprador)
	local vehicle = getPedOccupiedVehicle(comprador)
	if not vehicle then outputChatBox("No estás subido a un vehículo.", comprador, 255, 0, 0) return end
	if not getElementData(vehicle, "precioVenta") then outputChatBox("Este vehículo no está a la venta.", comprador, 255, 0, 0) return end
	local data = vehicles[ vehicle ]
	local vehicleID = vehicles[ vehicle ] and vehicles[ vehicle ].vehicleID
	local vendedor = getPlayerFromName(tostring(getElementData(vehicle, "playerVendedor")))
	local dineroActual = exports.bank:getDinero(comprador)
	local cantidad = getElementData(vehicle, "precioVenta")
	if tonumber(dineroActual) < tonumber(cantidad) then
		outputChatBox("¡El comprador no tiene tanto dinero en su cuenta bancaria!", vendedor, 255, 0, 0)
		outputChatBox("¡No tienes tanto dinero en tu cuenta bancaria!", comprador, 255, 0, 0)
		return
	end
	if comprador == vendedor then
		outputChatBox("¡No puedes comprarte un coche a ti mismo!",comprador, 255, 0, 0)
		return
	end	
	local dineroActual2 = exports.bank:getDinero(vendedor)
	local otherID = exports.players:getCharacterID(comprador)
	exports.sql:query_free( "UPDATE characters SET banco = "..(dineroActual-tonumber(cantidad)).." WHERE characterID = " .. otherID)
	exports.sql:query_free( "UPDATE characters SET banco = "..(dineroActual2+tonumber(cantidad)).." WHERE characterID = " .. exports.players:getCharacterID(vendedor))
	exports.sql:query_free( "UPDATE vehicles SET characterID = " .. otherID .. " WHERE vehicleID = " .. vehicleID )
	data.characterID = otherID
	outputChatBox( "Has vendido tu "..getVehicleName(vehicle).." con matrícula " .. vehicleID .. " a " .. getPlayerName(comprador):gsub("_", " ") .. " por $"..tostring(cantidad)..".", vendedor, 0, 255, 0 )
	outputChatBox("El dinero de la transación ha sido transferido a tu cuenta bancaria.", vendedor, 0, 255, 0)
	outputChatBox( getPlayerName( vendedor ):gsub( "_", " " ) .. " te ha vendido su "..getVehicleName(vehicle).." con matrícula " .. vehicleID .. " por $"..tostring(cantidad)..".", comprador, 0, 255, 0 )
	triggerEvent("mecanico:cerradura", comprador, 0)
	removeElementData(vehicle, "precioVenta")
	removeElementData(vehicle, "playerVendedor")
end
addCommandHandler("comprarveh", aceptarCompra)

-- Casco en moto/BMX (el cinturón de autos lo maneja crp_vehicle_crash con tecla C)
function toggleCasco(player)
	local vehicle = getPedOccupiedVehicle(player)
	if not vehicle then
		return
	end
	if getVehicleType(vehicle) ~= "BMX" and getVehicleType(vehicle) ~= "Bike" then
		return
	end
	if getElementData(player, "Cascos") == true then
		exports.items:quitarCasco(player)
		return
	end
	local _, _, tCasco = exports.items:has(player, 11)
	if tCasco then
		exports.items:createHelmet(player, tCasco.value)
	else
		outputChatBox("¡No tienes un casco! Acude a una tienda de ropa para comprar uno.", player, 255, 0, 0)
	end
end
addCommandHandler("casco", toggleCasco)

addEventHandler( "onVehicleStartExit", root,
function( player, seat, jack )
	if jack then
		clearPlayerVehicleTrack( player )
		return
	end
	if isVehicleLocked(source) then
		outputChatBox("Las puertas del vehículo están cerradas. Ábrelas para poder salir.", player, 255, 0, 0)
		cancelEvent()
	end
end
) 

addCommandHandler( "nearbyvehicles",
	function( player )
		if hasObjectPermissionTo( player, "command.modchat", false ) then
			local x, y, z = getElementPosition( player )
			local dimension = getElementDimension( player )
			outputChatBox( "Vehículos cercanos:", player, 0, 255, 0 )
		    for index, vehicle in ipairs ( getElementsByType ( "vehicle" ) ) do
				local px, py, pz = getElementPosition( vehicle )
				local dimension2 = getElementDimension( vehicle )
				if getDistanceBetweenPoints3D( x, y, z, px, py, pz ) <= 5 and dimension2==dimension then
					local idveh = tonumber(getElementData ( vehicle, "idveh" ))
					local nombreveh = getVehicleName ( vehicle )
					outputChatBox( "Vehículo ID " .. tostring(idveh) .. " con nombre " .. nombreveh .. " .", player, 0, 255, 127 )
				end
			end
		end
	end

)

idi = 0
function solicitarnuevoid (player)
local vehicle = getPedOccupiedVehicle(player)
  	if vehicle then
		local data = vehicles[ vehicle ]
		if data and data.vehicleID > 0 then
			local sql = exports.sql:query_assoc_single("SELECT vehicleID FROM vehicles ORDER BY vehicleID DESC LIMIT 1")
			idi = sql.vehicleID+1
			exports.sql:query_free("UPDATE vehicles SET vehicleID = "..idi.." WHERE vehicleID = "..data.vehicleID)
			outputChatBox("Solicitud realizada correctamente. Ha pasado del ID " ..data.vehicleID.. " al ID "..idi..".", player, 0, 255, 0)
			setElementData(vehicle, "idv", idi)
			vehicleIDs[ idi ] = vehicle
			vehicles[ vehicle ] = { vehicleID = idi, respawnInterior = data.respawnInterior, respawnDimension = data.respawnDimension, characterID = data.characterID, engineState = not doesVehicleHaveEngine( vehicle ) or data.engineState == 1, tintedWindows = data.tintedWindows == 1, fuel = data.fuel, km = data.km, pinturas = data.pinturas, motor = data.motor, mejoramotor = data.mejoramotor, frenos = data.frenos, mejorafrenos = data.mejorafrenos, model = data.model }
			saveVehicle(vehicle)
			idi = 0
		end
	end
end
--addCommandHandler("solicitarnuevoid", solicitarnuevoid)


-- root: los vehículos pueden pertenecer al mapa u otro recurso; con resourceRoot el clic nunca llegaba.
addEventHandler( "onElementClicked", root,
	function( button, state, player )
		if button ~= "left" or state ~= "up" then
			return
		end
		-- Inventario/maletero abierto: el click fuera cierra el panel; no abrir otro maletero.
		if getElementData(player, "crp_inventory:visible") then
			return
		end
		if getElementType(source) ~= "vehicle" or isPedInVehicle(player) then
			return
		end
		local x, y, z = getElementPosition(player)
		local ox, oy, oz = getElementPosition(source)
		if getDistanceBetweenPoints3D(x, y, z, ox, oy, oz) > 8 then
			return
		end
		if getElementDimension(player) ~= getElementDimension(source) then
			return
		end

		if getElementData(player, "mid") then
			removeElementData(player, "mid")
		end

		local canUseBlindaje = exports.factions:isPlayerInFaction(player, 3)
		local dataVeh = vehicles[source]
		local vehicleID = tonumber(getElementData(source, "idveh")) or (dataVeh and dataVeh.vehicleID)
		local characterID = tonumber(getElementData(source, "idowner")) or (dataVeh and dataVeh.characterID)
		if characterID == nil or vehicleID == nil then
			outputChatBox("Se ha producido un error con este vehículo (sin id). Contacta con un staff.", player, 255, 0, 0)
			return
		end

		if isVehicleLocked(source) then
			outputChatBox("El vehículo está cerrado.", player, 255, 0, 0)
			return
		end

		local hasAccess = exports.items:canPlayerAccessMaletero(player, vehicleID)
		local isPD = exports.factions:isPlayerInFaction(player, 1)

		if hasAccess then
			local sql = exports.items:groupStorageRows(
				exports.sql:query_assoc("SELECT `index`, item, value, value2, name FROM maleteros WHERE vehicleID = " .. vehicleID) or {}
			)
			setElementData(player, "mid", vehicleID)
			triggerClientEvent(player, "onAbrirMaletero", player, player, vehicleID, 1, sql)
			if isPD then
				triggerClientEvent(player, "onGUIVehiculo", player, 1, canUseBlindaje)
			else
				triggerClientEvent(player, "onGUIVehiculo", player, 0, canUseBlindaje)
			end
			return
		end

		-- Sin llave/dueño: solo capo. Nunca enviar SQL del maletero ni mid.
		-- PD debe usar Revisar Maletero (PD) del panel interactivo.
		triggerClientEvent(player, "onGUIVehiculo", player, 2, canUseBlindaje)
	end
)

function desbugMaletero(player)
	if getElementData(player, "mid") then
		outputChatBox("Has sido desbugeado, lo sentimos. Ya puedes abrir de nuevo cualquier maletero.", player, 255, 0, 0)
		removeElementData(player, "mid")
	end
end
addCommandHandler("dmal", desbugMaletero)

function rolAbrirMaletero()
	if source then
		local vehicle = getVehicle(getElementData(source, "mid"))
		if vehicle and isElement(vehicle) then
			setVehicleDoorOpenRatio(vehicle, 1, 1, 2500)
			exports.chat:me(source, "abre el maletero del vehículo.")
		end
	end
end
addEvent("onRolDeAbrirMaletero", true)
addEventHandler("onRolDeAbrirMaletero", getRootElement(), rolAbrirMaletero)

function rolCerrarMaletero()
	if source then
		local vehicle = getVehicle(getElementData(source, "mid"))
		if vehicle and isElement(vehicle) then
			setVehicleDoorOpenRatio(vehicle, 1, 0, 2500)
			exports.chat:me(source, "cierra el maletero del vehículo.")
		end
	end
end
addEvent("onRolDeCerrarMaletero", true)
addEventHandler("onRolDeCerrarMaletero", getRootElement(), rolCerrarMaletero)

function cerrarMaletero()
	setTimer(function(source) removeElementData(source, "mid") end, 1500, 1, source)
end
addEvent("onCerrarMaletero", true)
addEventHandler("onCerrarMaletero", getRootElement(), cerrarMaletero)

function cerrarPuertas ( vehicle )
	if vehicle then
		-- local player = getVehicleController(vehicle)
		-- if not player then
			-- if getVehicleEngineState(vehicle) == false then 
				-- setElementFrozen ( vehicle, true ) 
			-- end 
		-- else 
			-- setElementFrozen ( vehicle, false ) 
		-- end
		if getElementData( vehicle, "cepo" ) then setTimer(function (vehicle) setVehicleEngineState( vehicle, false ) end, 2000, 1, vehicle ) end 
		-- for i=0,5 do
			-- setVehicleDoorOpenRatio ( vehicle, i, 0 - getVehicleDoorOpenRatio ( vehicle, i ), 0 )
		-- end
	end
end
addEventHandler("onPlayerVehicleEnter", getRootElement(), cerrarPuertas)
addEventHandler("onPlayerVehicleExit", getRootElement(), cerrarPuertas)


function getVehicleOwner(vehicleID, type)
	if vehicleID then
		local vehicle = getVehicle(vehicleID)
		if not vehicle then return nil end
		local data = vehicles[ vehicle ]
		if data and data.characterID then -- Existe, no es temporal
			if type == 1 then -- Devolver cID del dueño
				return data.characterID
			elseif type == 2 then
				if data.characterID >= 1 then -- Jugador
					local name = exports.players:getCharacterName(data.characterID)
					return name
				elseif data.characterID < 0 then -- Faccion.
					local name = exports.factions:getFactionName(math.abs(data.characterID))
					return name
				end
			end
		else return nil end
	end
end

function toggleCepo(player, commandName, id, ...)
	if exports.factions:isPlayerInFaction(player, 21) then
		if getElementData(player, "duty") == false then
			local razon = table.concat({...}, " ")
			if (...) and razon and tonumber(id) then
				local id = tonumber(id)
				local vehicle = getVehicle(id)
				local px, py, pz = getElementPosition(player)
				local vx, vy, vz = getElementPosition(vehicle)
				if getElementData( vehicle, "cepo") == 1 then outputChatBox("Este vehículo ya tiene un cepo puesto.", player, 255, 0, 0) return end
				if not vehicle then outputChatBox("No existe ningún vehículo con ID "..tostring(id), player, 255, 0, 0) return end
				if getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) > 3 then outputChatBox("Estás demasiado lejos de este vehículo.", player, 255, 0, 0) return end
				setElementData( vehicle, "cepo", 1 )
				exports.sql:query_free("UPDATE vehicles SET cepo = 1 WHERE vehicleID = "..id)
				setVehicleEngineState( vehicle, false )
				storeCepoVehicle( vehicle )
				local sql, error = exports.sql:query_insertid("INSERT INTO `deposito` (`depositoID`, `vehicleID`, `modelo`, `color`, `propietario`, `razon`, `agente`, `fecha`, `estado`) VALUES (NULL, '%s', '%s', '%s', '%s', '%s', '%s', CURRENT_TIMESTAMP, 'En deposito');", id, getVehicleName(vehicle), "-", getVehicleOwner(id, 2), razon, tostring(getPlayerName(player):gsub("_", " ")))
				outputChatBox("Has puesto cepo al vehículo "..tostring(getVehicleName(vehicle)).. " (ID "..tostring(id)..") y se ha realizado el informe (/panel).", player, 0, 255, 0)
				outputChatBox("El vehículo ha sido enviado al depósito.", player, 255, 255, 255)
				local ownerId = tonumber(getVehicleOwner(id, 1))
				local inv = getResourceFromName("crp_inventory")
				if ownerId and ownerId >= 1 and inv and getResourceState(inv) == "running" then
					for _, other in ipairs(getElementsByType("player")) do
						if exports.players:isLoggedIn(other) and tonumber(exports.players:getCharacterID(other)) == ownerId then
							local vehName = tostring(getVehicleName(vehicle) or "vehículo")
							local body = "Te pusieron cepo a tu " .. vehName .. " (ID " .. tostring(id) .. ").\nRazón: " .. razon
							triggerClientEvent(other, "crp_inventory:notice", other, "CEPO", body)
							break
						end
					end
				end
			else
				outputChatBox("Sintaxis: /cepo [ID del Vehículo] [Razón]", player, 255, 255, 255)
				outputChatBox("Tip: usa /matriculas para ver la ID.", player, 255, 255, 255)
			end
		else	
		outputChatBox("¡No estás de servicio!", player, 255, 0, 0)
		end
	else
	outputChatBox("¡No eres policia!", player, 255, 0, 0)
	end
end	
addCommandHandler("cepo", toggleCepo)

function capo (player)
	if player then
	local vehicleID = getElementData(player, "mid")
	local vehicle = getVehicle(tonumber(vehicleID))
		if vehicle then
			local s = getVehicleDoorOpenRatio(vehicle, 0)
			if s == 0 then -- Esta cerrado
				setVehicleDoorOpenRatio(vehicle, 0, 1, 2500)
				exports.chat:me(player, "abre el capó del vehículo y lo observa.")
				outputChatBox("~~~~ Capó del vehículo #00FF00ID "..tostring(vehicleID).."#FFFFFF ~~~~:",player, 255, 255, 255, true)
				outputChatBox("Fase del motor: #00FF00Fase Nº"..tostring(getElementData(vehicle, "fasemotor")), player, 255, 255, 255, true)
				outputChatBox("Fase de los frenos: #00FF00Fase Nº"..tostring(getElementData(vehicle, "fasefrenos")), player, 255, 255, 255, true)
			    -- Tipo de cambio que tiene el vehículo.
				if getElementData(vehicle,"marchas") == 1 then
				outputChatBox("Tipo de cambio: #00FF00Manual", player, 255, 255, 255, true)
				end
				if getElementData(vehicle,"marchas") == 0 then
				outputChatBox("Tipo de cambio: #00FF00Automatico",player,255,255,255,true)
				end
			else
				exports.chat:me(player, "cierra el capó del vehículo.")
				setVehicleDoorOpenRatio(vehicle, 0, 0, 2500)
			end
			removeElementData(player, "mid")
		end
	end
end
addEvent("onCapo", true)
addEventHandler("onCapo", getRootElement(), capo )





function createVehicleFromKit( player, model2 )
	if isElement( player ) then
		local characterID = exports.players:getCharacterID( player )
		if characterID then
			local x1,x2,x3 = getElementPosition(player)
		    local vehicle = createVehicle(tonumber(model2), 1779.1943359375, 112.126953125, 34.458763122559, 359.8681640625, 359.99450683594, 159.97192382812)
			local model = getElementModel( vehicle )
			local x, y, z = getElementPosition( vehicle )
			local rx, ry, rz = getVehicleRotation( vehicle )
			local interior = getElementInterior( vehicle )
			local dimension = getElementDimension( vehicle )
			local r,g,b,r2,g2,b2 = getVehicleColor( vehicle )
			local luz1, luz2, luz3 = getVehicleHeadLightColor ( vehicle )
			local c1 = RGB2HEX (r or 255, g or 255, b or 255)
			local c2 = RGB2HEX (r2 or 255, g2 or 255, b2 or 255)
			local c3 = RGB2HEX (luz1 or 255, luz2 or 255, luz3 or 255)
			local vehicleID, error = exports.sql:query_insertid("INSERT INTO vehicles (model, posX, posY, posZ, rotX, rotY, rotZ, color1, color2, color3, respawnPosX, respawnPosY, respawnPosZ, respawnRotX, respawnRotY, respawnRotZ, interior, dimension, respawnInterior, respawnDimension, numberplate, characterID) VALUES (" .. table.concat( { model, x, y, z, 0, 0, rz,"'".. c1 .."'", "'".. c2 .."'", "'".. c3 .."'", x, y, z, 0, 0, rz, getElementInterior( player ), getElementDimension( player ), getElementInterior( player ), getElementDimension( player ), "'".. getVehiclePlateText( vehicle ) .."'", characterID }, ", " ) .. ")" )
			if vehicleID then
				local newVehicle = createVehicle( model,x1,x2,x3, rx, ry, rz, getVehiclePlateText( vehicle ) )
				setElementFrozen(newVehicle, true)
				setElementData( player, "vehicleIDa", vehicleID )
				exports.items:give( player, 1, vehicleID )
				destroyElement ( vehicle )
				-- tables for ID -> vehicle and vehicle -> data
				vehicleIDs[ vehicleID ] = newVehicle
				vehicles[ newVehicle ] = { vehicleID = vehicleID, respawnInterior = interior, respawnDimension = dimension, characterID = characterID, engineState = false, tintedWindows = false, fuel = 100 }
				
				-- some properties
				setVehicleColor( newVehicle, r,g,b,r2,g2,b2 ) -- most vehicles don't use second/third color anyway
				setVehicleHeadLightColor ( newVehicle, luz1,luz2,luz3 )
				setVehicleRespawnPosition( newVehicle, x, y, z, rx, ry, rz )
				setElementInterior( newVehicle, interior )
				setElementDimension( newVehicle, dimension )
				setVehicleEngineState( newVehicle, false )
				setVehicleOverrideLights( newVehicle, 1 )			
				setElementData(newVehicle, "fuel", 100 )
				setElementData(newVehicle, "km", 0 )
				setElementData(newVehicle, "fasemotor", 0 )
				setElementData(newVehicle, "fasefrenos", 0 )
				setElementData(newVehicle, "marchas", 0 )
				setElementData(newVehicle, "idveh", vehicleID)
				setElementData(newVehicle, "idowner", characterID)
				setVehiclePlateText(newVehicle, vehicleID)
				vehAuxSaveColors(newVehicle)
				return newVehicle, vehicleID
			end
		end
	end
end



function CreateConceVehicle(player, model, position, rotation)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not exports["players"]:isLoggedIn(player) then
		return false
	end
	if not model or type(model) ~= "number" then
		return false
	end
	if not position or type(position) ~= "table" then
		return false
	end
	if not rotation or type(rotation) ~= "number" then
		return false
	end
	local character_id = exports["players"]:getCharacterID(player)
	if not character_id then
		return false
	end
	local element = createVehicle(model, position[1], position[2], position[3], 0, 0, rotation)
	if not element then
		return false
	end
	local interior = getElementInterior(player)
	local dimension = getElementDimension(player)
	local r, g, b, r2, g2, b2 = getVehicleColor(element)
	local luz1, luz2, luz3 = getVehicleHeadLightColor(element)
	local c1 = RGB2HEX(r or 255, g or 255, b or 255)
	local c2 = RGB2HEX(r2 or 255, g2 or 255, b2 or 255)
	local c3 = RGB2HEX(luz1 or 255, luz2 or 255, luz3 or 255)
	local vehicle_id, error = exports.sql:query_insertid(
		"INSERT INTO vehicles (model, posX, posY, posZ, rotX, rotY, rotZ, color1, color2, color3, respawnPosX, respawnPosY, respawnPosZ, respawnRotX, respawnRotY, respawnRotZ, interior, dimension, respawnInterior, respawnDimension, numberplate, characterID) VALUES ("
			.. table.concat({
				model,
				position[1],
				position[2],
				position[3],
				0,
				0,
				rotation,
				"'" .. c1 .. "'",
				"'" .. c2 .. "'",
				"'" .. c3 .. "'",
				position[1],
				position[2],
				position[3],
				0,
				0,
				rotation,
				interior,
				dimension,
				interior,
				dimension,
				"'" .. getVehiclePlateText(element) .. "'",
				character_id,
			}, ", ")
			.. ")"
	)
	if not vehicle_id then
		destroyElement(element)
		return false
	end
	vehicleIDs[vehicle_id] = element
	vehicles[element] = {
		vehicleID = vehicle_id,
		respawnInterior = interior,
		respawnDimension = dimension,
		characterID = character_id,
		engineState = false,
		tintedWindows = false,
		fuel = 100,
	}
	setVehicleColor(element, r, g, b, r2, g2, b2)
	setVehicleHeadLightColor(element, luz1, luz2, luz3)
	setVehicleRespawnPosition(element, position[1], position[2], position[3], 0, 0, rotation)
	setElementInterior(element, interior)
	setElementDimension(element, dimension)
	setVehicleEngineState(element, false)
	setVehicleOverrideLights(element, 1)
	setElementData(element, "fuel", 100)
	setElementData(element, "km", 0)
	setElementData(element, "fasemotor", 0)
	setElementData(element, "fasefrenos", 0)
	setElementData(element, "marchas", 0)
	setElementData(element, "idveh", vehicle_id)
	setElementData(element, "idowner", character_id)
	setVehiclePlateText(element, vehicle_id)
	exports["vehicles_auxiliar"]:saveColors(element)
	exports["items"]:give(player, 1, vehicle_id)
	return element, vehicle_id
end

function sendToDiscord(mensaje, titulo, webhookUrl)
	local webhook = webhookUrl or "https://discord.com/api/webhooks/1403506928927248404/YCBP5JZ_yu526VJn6PF0GErRJKMU1LmgIgdX2etCy_5t0YdN06WOAzXGeliIEM_WypC7"
    local json = [[
    {
        "username": "SISTEMA DE LOGS BY DIDIER",
        "embeds": [
            {
                "title": "]] .. (titulo or "Comando de staff") .. [[",
                "description": "]] .. mensaje .. [[",
                "color": 16753920
            }
        ]
    }]]

	fetchRemote(webhook, {
		method = "POST",
		headers = {
			["Content-Type"] = "application/json"
		},
		postData = json
	},
	function(responseData, errno)
		local function safe_tostring(v)
			if type(v) == "table" then
				-- try to pull common fields to make debug output useful
				local parts = {}
				if v.statusCode then parts[#parts+1] = "statusCode="..tostring(v.statusCode) end
				if v.success ~= nil then parts[#parts+1] = "success="..tostring(v.success) end
				if v.body then parts[#parts+1] = "body="..tostring(v.body) end
				if #parts > 0 then return "{"..table.concat(parts, ", ").."}" end
				return "<table>"
			end
			return tostring(v)
		end

		local statusCode
		if type(errno) == "number" then
			statusCode = errno
		elseif type(errno) == "table" and errno.statusCode then
			statusCode = errno.statusCode
		elseif type(responseData) == "table" and responseData.statusCode then
			statusCode = responseData.statusCode
		end

		-- Treat 204 (No Content) as success, and any 2xx as success when present
		if statusCode and tonumber(statusCode) and tonumber(statusCode) >= 200 and tonumber(statusCode) < 300 then
			outputDebugString("✅ Mensaje enviado a Discord correctamente. (HTTP "..tostring(statusCode)..")")
			return
		end

		-- Some wrappers return { success = true }
		if type(responseData) == "table" and responseData.success == true then
			outputDebugString("✅ Mensaje enviado a Discord (response success=true).")
			return
		end

		-- Fallback: errno can be a number (non-zero) or a table; avoid concatenating tables directly
		outputDebugString("❌ Error al enviar a Discord: " .. safe_tostring(errno) .. " response=" .. safe_tostring(responseData), 1)
	end)
end

--- Actualiza el titular del vehículo en MySQL y en la tabla `vehicles` en memoria (sin respawnear el elemento).
function setVehicleCharacterOwner(vehicle, characterID)
	if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
		return false
	end
	characterID = tonumber(characterID)
	if not characterID then
		return false
	end
	local data = vehicles[vehicle]
	if not data or not data.vehicleID then
		return false
	end
	local vid = tonumber(data.vehicleID)
	if not vid or vid <= 0 then
		return false
	end
	if not exports.sql:query_free("UPDATE vehicles SET characterID = " .. characterID .. " WHERE vehicleID = " .. vid) then
		return false
	end
	data.characterID = characterID
	setElementData(vehicle, "idowner", characterID)
	return true
end
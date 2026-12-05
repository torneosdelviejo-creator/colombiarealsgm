local addCommandHandler_ = addCommandHandler
      addCommandHandler  = function( commandName, fn, restricted, caseSensitive )
	if type( commandName ) ~= "table" then
		commandName = { commandName }
	end
	for key, value in ipairs( commandName ) do
		if key == 1 then
			addCommandHandler_( value, fn, restricted, caseSensitive )
		else
			addCommandHandler_( value,
				function( player, ... )
					if hasObjectPermissionTo( player, "command." .. commandName[ 1 ], not restricted ) then
						fn( player, ... ) 
					end
				end
			)
		end
	end
	
	for k, v in ipairs( commandName ) do
		if v:find( "teleport" ) then
			for key, value in pairs( { "tp" } ) do
				local newCommand = v:gsub( "teleport", value )
				if newCommand ~= v then
					addCommandHandler_( newCommand,
						function( player, ... )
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

local colspheres = { }
local teleports = { }
local TELEPORT_COOLDOWN_MS = 800
local TELEPORT_TRANSITION_MS = 450

local function notifyTeleport( player, notifyType, message )
	if not isElement( player ) then
		return
	end
	local res = getResourceFromName( "crp_notify" )
	if res and getResourceState( res ) == "running" and exports.crp_notify and exports.crp_notify.AddDefault then
		exports.crp_notify:AddDefault( player, notifyType or "info", "Teleports", message )
	else
		outputChatBox( message, player, 255, 200, 0 )
	end
end

local function loadTeleport( id, aX, aY, aZ, aInterior, aDimension, bX, bY, bZ, bInterior, bDimension, name )
	local a = createColSphere( aX, aY, aZ, 1 )
	setElementInterior( a, aInterior )
	setElementDimension( a, aDimension )
	setElementData( a, "name", tostring(name))
	local b = createColSphere( bX, bY, bZ, 1 )
	setElementInterior( b, bInterior )
	setElementDimension( b, bDimension )
	setElementData( b, "name", tostring(name))
	colspheres[ a ] = { id = id, other = b }
	colspheres[ b ] = { id = id, other = a }
	teleports[ id ] = { a = a, b = b }
end


local p = { }
local playerNearbySent = {}

addEventHandler( "onPlayerQuit", root,
	function( )
		p[ source ] = nil
		playerNearbySent[ source ] = nil
	end
)

addCommandHandler( "markteleport",
	function( player )
		if hasObjectPermissionTo( player, "command.createteleport", false ) then
			local x, y, z = getElementPosition( player )
			x = math.ceil( x * 100 ) / 100
			y = math.ceil( y * 100 ) / 100
			z = math.ceil( z * 100 ) / 100
			local interior = getElementInterior( player )
			local dimension = getElementDimension( player )
			if not p[ player ] then
				p[ player ] = { }
			end
			p[ player ].mark = { x = x, y = y, z = z, interior = interior, dimension = dimension }
			outputChatBox( "Marked teleport position. [" .. table.concat( { "x=" .. x, "y=" .. y, "z=" .. z, "i=" .. interior, "d=" .. dimension }, ", " ) .. "]", player, 0, 255, 153 )
		end
	end
)

addCommandHandler( "createteleport",
	function( player, commandName, ... )
	if (...) then
		local name = table.concat( { ... }, " " )
		local a = p[ player ] and p[ player ].mark
		if a then
			local x, y, z = getElementPosition( player )
			x = math.ceil( x * 100 ) / 100
			y = math.ceil( y * 100 ) / 100
			z = math.ceil( z * 100 ) / 100
			local interior = getElementInterior( player )
			local dimension = getElementDimension( player )
			
			local teleportID, e = exports.sql:query_insertid( "INSERT INTO teleports (`aX`, `aY`, `aZ`, `aInterior`, `aDimension`, `bX`, `bY`, `bZ`, `bInterior`, `bDimension`) VALUES (" .. table.concat( { a.x, a.y, a.z, a.interior, a.dimension, x, y, z, interior, dimension }, ", " ) .. ")" )
			if teleportID then
				loadTeleport( teleportID, a.x, a.y, a.z, a.interior, a.dimension, x, y, z, interior, dimension, name)
				setTimer( createTableAndSendTps, 100, 1 )
				outputChatBox( "Has creado un teleport. (ID " .. teleportID .. ")(Nombre: "..name..")", player, 0, 255, 0 )
				exports.sql:query_free( "UPDATE teleports SET name = '%s' WHERE teleportID = "..teleportID, tostring(name))
				p[ player ].mark = nil
			else
				outputChatBox( "MySQL-Query failed.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Necesitas usar /markteleport para marcar 1 punto del teleport.", player, 255, 0, 0 )
		end
		else
		outputChatBox("Error. Síntaxis: /createteleport [nombre]", player, 255, 255, 0)
	end	
	end,
	true
)

addCommandHandler( { "deleteteleport", "delteleport" },
	function( player, commandName, teleportID )
		teleportID = tonumber( teleportID )
		if teleportID then
			local teleport = teleports[ teleportID ]
			if teleport then
				if exports.sql:query_free( "DELETE FROM teleports WHERE teleportID = " .. teleportID ) then
					outputChatBox( "Has borrado el teleport con el ID " .. teleportID .. ".", player, 0, 255, 153 )
					colspheres[ teleport.a ] = nil
					destroyElement( teleport.a )
					colspheres[ teleport.b ] = nil
					destroyElement( teleport.b )
					teleports[ teleportID ] = nil
					setTimer( createTableAndSendTps, 100, 1 )
				else
					outputChatBox( "MySQL-Query failed.", player, 255, 0, 0 )
				end
			else
				outputChatBox( "Teleport no encontrado.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [id]", player, 255, 255, 255 )
		end
	end,
	true
)

addCommandHandler( "nearbyteleports",
	function( player, commandName )
		if hasObjectPermissionTo( player, "command.createteleport", false ) or hasObjectPermissionTo( player, "command.deleteteleport", false ) then
			local x, y, z = getElementPosition( player )
			local dimension = getElementDimension( player )
			local interior = getElementInterior( player )
			
			outputChatBox( "Nearby Teleports:", player, 255, 255, 0 )
			for key, value in pairs( colspheres ) do
				if getElementDimension( key ) == dimension and getElementInterior( key ) == interior then
					local distance = getDistanceBetweenPoints3D( x, y, z, getElementPosition( key ) )
					if distance < 20 then
						outputChatBox( "  Teleport " .. value.id .. ".", player, 255, 255, 0 )
					end
				end
			end
		end
	end
)

local function setTeleportFrozen( player, frozen )
	if not isElement( player ) then
		return
	end
	setElementFrozen( player, frozen == true )
end

local function doTeleportWarp( player, colShape, other )
	triggerEvent( "onColShapeLeave", colShape, player, true )
	setElementDimension( player, getElementDimension( other ) )
	setElementInterior( player, getElementInterior( other ) )
	setCameraInterior( player, getElementInterior( other ) )
	setElementPosition( player, getElementPosition( other ) )
	setCameraTarget( player, player )
	removeElementData( player, "interiorMarker", false )
end

local function performTeleport( player, colShape )
	if not isElement( player ) or not isElement( colShape ) then
		return
	end

	local data = colspheres[ colShape ]
	if not data then
		return
	end

	local other = data.other
	if not other or not isElement( other ) then
		return
	end

	if not p[ player ] then
		p[ player ] = {}
	end
	p[ player ].blockUntil = getTickCount() + TELEPORT_COOLDOWN_MS

	local tpName = getElementData( colShape, "name" )
	local label = ( tpName and tpName ~= "" and tpName ~= "false" ) and tostring( tpName ) or "Teleport"

	notifyTeleport( player, "info", "Teletransportando a " .. label .. "..." )
	setTeleportFrozen( player, true )
	triggerClientEvent( player, "teleports:transition", resourceRoot, "out" )

	setTimer( function( plr, shape, dest, name )
		if not isElement( plr ) or not isElement( shape ) or not isElement( dest ) then
			return
		end
		doTeleportWarp( plr, shape, dest )
		triggerClientEvent( plr, "teleports:transition", resourceRoot, "in", getElementInterior( dest ) == 0 )
		notifyTeleport( plr, "success", "Teletransporte a " .. name .. " completado." )
		setTimer( function( plr2 )
			if isElement( plr2 ) then
				setTeleportFrozen( plr2, false )
			end
		end, TELEPORT_TRANSITION_MS, 1, plr )
	end, TELEPORT_TRANSITION_MS, 1, player, colShape, other, label )
end

addEventHandler( "onColShapeHit", resourceRoot,
	function( element, matching )
		if not matching or getElementType( element ) ~= "player" then
			return
		end

		local player = element
		if not p[ player ] then
			p[ player ] = {}
		end

		local now = getTickCount()
		if p[ player ].blockUntil and now < p[ player ].blockUntil then
			return
		end

		setElementData( player, "interiorMarker", true, false )
		performTeleport( player, source )
	end
)

addEventHandler( "onColShapeLeave", resourceRoot,
	function( element, matching )
		if not matching or getElementType( element ) ~= "player" then
			return
		end
		removeElementData( element, "interiorMarker", false )
	end
)

-- Sincronización cliente: mismos colshapes cercanos que interiors (marcador main.png)
local SYNC_RADIUS = 30
local SYNC_RADIUS_SQ = SYNC_RADIUS * SYNC_RADIUS
local SYNC_INTERVAL_MS = 4000
local colshapesByRealm = {}

local function realmKey( interior, dimension )
	return interior .. ":" .. dimension
end

local function rebuildColshapeIndex()
	colshapesByRealm = {}
	for _, element in ipairs( getElementsByType( "colshape", resourceRoot ) ) do
		if isElement( element ) then
			local interior = getElementInterior( element )
			local dimension = getElementDimension( element )
			local key = realmKey( interior, dimension )
			if not colshapesByRealm[ key ] then
				colshapesByRealm[ key ] = {}
			end
			local x, y, z = getElementPosition( element )
			colshapesByRealm[ key ][ #colshapesByRealm[ key ] + 1 ] = {
				element = element,
				x = x,
				y = y,
				z = z,
			}
		end
	end
end

local function listsEqual( a, b )
	if not a or not b or #a ~= #b then
		return false
	end
	for i = 1, #a do
		if a[ i ] ~= b[ i ] then
			return false
		end
	end
	return true
end

local function getNearbyColshapesForPlayer( player )
	local px, py, pz = getElementPosition( player )
	local interior = getElementInterior( player )
	local dimension = getElementDimension( player )
	local pool = colshapesByRealm[ realmKey( interior, dimension ) ]
	local nearby = {}

	if pool then
		for i = 1, #pool do
			local entry = pool[ i ]
			if isElement( entry.element ) then
				local dx = entry.x - px
				local dy = entry.y - py
				local dz = entry.z - pz
				if dx * dx + dy * dy + dz * dz <= SYNC_RADIUS_SQ then
					nearby[ #nearby + 1 ] = entry.element
				end
			end
		end
	end

	return nearby
end

local function syncPlayerTeleports( player )
	if not isElement( player ) then
		return
	end

	local nearby = getNearbyColshapesForPlayer( player )
	local last = playerNearbySent[ player ]

	if listsEqual( nearby, last ) then
		return
	end

	playerNearbySent[ player ] = nearby
	triggerClientEvent( player, "onSendTablePickupTeleports", resourceRoot, nearby )
end

local function createTableAndSendTps()
	rebuildColshapeIndex()
	for _, player in ipairs( getElementsByType( "player" ) ) do
		syncPlayerTeleports( player )
	end
end

setTimer( function()
	rebuildColshapeIndex()
	createTableAndSendTps()
end, 1500, 1 )

setTimer( createTableAndSendTps, SYNC_INTERVAL_MS, 0 )

addEvent( "teleports:requestSync", true )
addEventHandler( "teleports:requestSync", root, function()
	if client and isElement( client ) then
		playerNearbySent[ client ] = nil
		syncPlayerTeleports( client )
	end
end )

addEventHandler( "onPlayerJoin", root, function()
	playerNearbySent[ source ] = nil
	setTimer( function( player )
		if isElement( player ) then
			syncPlayerTeleports( player )
		end
	end, 2000, 1, source )
end )

addEventHandler( "onElementInteriorChange", root, function()
	if getElementType( source ) == "player" then
		playerNearbySent[ source ] = nil
		setTimer( syncPlayerTeleports, 300, 1, source )
	end
end )

addEventHandler( "onElementDimensionChange", root, function()
	if getElementType( source ) == "player" then
		playerNearbySent[ source ] = nil
		setTimer( syncPlayerTeleports, 300, 1, source )
	end
end )

addEventHandler( "onResourceStart", resourceRoot,
	function()
		local result = exports.sql:query_assoc( "SELECT * FROM teleports" )
		for key, value in ipairs( result ) do
			loadTeleport( value.teleportID, value.aX, value.aY, value.aZ, value.aInterior, value.aDimension, value.bX, value.bY, value.bZ, value.bInterior, value.bDimension, value.name )
		end
		setTimer( createTableAndSendTps, 500, 1 )
	end
)

addEventHandler( "onPlayerResourceStart", root, function( startedResource )
	if startedResource ~= resource then
		return
	end
	playerNearbySent[ source ] = nil
	setTimer( syncPlayerTeleports, 400, 1, source )
end )
local WEBHOOK_INTERIORES = "https://discord.com/api/webhooks/1444092312610148506/BA_KuweWA2YAQsGmvc8xLF30kAt5bKYCFBLWDdEBjcsLMvwZc6MqQYfjIjq3cGm-rMd5"
local WEBHOOK_TRASLADAR_INTERIOR = "https://discord.com/api/webhooks/1480737802852503757/zOd10B5_5cet7Hf1lZ0jQveGOKMiDpyLQxlkIqnejXfWxIe1RoVdpFPfmSCn2yYszmOO"
local WEBHOOK_SETINTERIOR = "https://discord.com/api/webhooks/1480750501451665489/2lRMxUtaTzaUh6_DrLOef0qv8uVcmp-04u83SKGS8aShK1UWPN46jFQh_URHqrTSL3OG"
local WEBHOOK_SETINTERIOROWNER = "https://discord.com/api/webhooks/1480755631278526506/y4pMZOSUgUmEM3lLxdtJaVmp6CVtuZaaaUPTE_F0vIOGvj6KjZvxyhj_HW5YHnHKr7WP"
local WEBHOOK_CREATEINTERIOR = "https://discord.com/api/webhooks/1480758466350944357/36gdHYeEsXHsh1LjOussdiG74xh_EihBBo3QTnY3x4jyHDwjkmEO5yn7gLCN8S783bDI"
local WEBHOOK_DELETEINTERIOR = "https://discord.com/api/webhooks/1480759585550631125/jNav7VzpcsZq5BHeKGmKAjLtxJN0KtFRx-_0CU8bOaHHiUIh1oEnv_6-5KIo_4cKMC-X"

-- Rangos que NO pueden entrar a interiores cerrados/precintados aunque tengan staffduty/gmduty.
local INTERIOR_DUTY_BYPASS_BLOCKED = {
	"Helper",
	"Moderador",
	"GameOperator",
	"EncargadoAYP",
	"EncargadoMOD",
	"EncargadoEventos",
	"EncargadodeCreadoresdeContenido",
}

-- Rangos superiores que SÍ pueden (por si también están en un ACL bloqueado).
local INTERIOR_DUTY_BYPASS_ALLOWED = {
	"Desarrollador",
	"ceos",
	"Administrador",
	"EncargadoSupremo",
	"EncargadodeStaff",
	"SupervisordeEncargados",
	"EncargadoGO",
}

local function playerInAclGroup(player, groupName)
	if not isElement(player) then
		return false
	end
	local account = getPlayerAccount(player)
	if not account or isGuestAccount(account) then
		return false
	end
	local group = aclGetGroup(groupName)
	if not group then
		return false
	end
	return isObjectInACLGroup("user." .. getAccountName(account), group)
end

--- Duty puede saltarse cerradura/precinto solo si el ACL no está bloqueado.
local function canStaffBypassClosedInterior(player)
	if getElementData(player, "account:gmduty") ~= true then
		return false
	end
	for _, groupName in ipairs(INTERIOR_DUTY_BYPASS_ALLOWED) do
		if playerInAclGroup(player, groupName) then
			return true
		end
	end
	for _, groupName in ipairs(INTERIOR_DUTY_BYPASS_BLOCKED) do
		if playerInAclGroup(player, groupName) then
			return false
		end
	end
	return true
end

function enviarLogInterior(texto, color)
    if color == nil then
        if texto:find("Creo un interior") or texto:find("creo") or texto:find("creado") then
            color = 0x00ff00
        elseif texto:find("elimino") or texto:find("borrado") or texto:find("eliminado") then
            color = 0xff0000
        else
            color = 3447003
        end
    end

    local embed = {
        username = "Logs Interiores",
        embeds = {{
            title = "📦 Sistema de Interiores - By Toto",
            description = texto,
            color = color,
            timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
        }}
    }

    local jsonString = toJSON(embed, true)
    if type(jsonString) ~= "string" then
        outputDebugString("ERROR: toJSON devolvio algo que NO ES string")
        return
    end

    jsonString = jsonString:gsub("^%[", ""):gsub("%]$", "")

    fetchRemote(WEBHOOK_INTERIORES, {
        method = "POST",
        headers = {
            ["Content-Type"] = "application/json"
        },
        postData = jsonString
    }, function(response, errno)
        if type(errno) == "number" and errno ~= 0 then
            outputDebugString("ERROR AL ENVIAR WEBHOOK DE INTERIORES: ".. tostring(errno))
        end
    end)
end

local function enviarLogTrasladarInterior(texto)
	local embed = {
		username = "Logs Interiores",
		embeds = {{
			title = "📦 Traslado de Interior",
			description = texto,
			color = 3447003,
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
		}}
	}

	local jsonString = toJSON(embed, true)
	if type(jsonString) ~= "string" then
		return
	end

	jsonString = jsonString:gsub("^%[", ""):gsub("%]$", "")

	fetchRemote(WEBHOOK_TRASLADAR_INTERIOR, {
		method = "POST",
		headers = {
			["Content-Type"] = "application/json"
		},
		postData = jsonString
	}, function(response, errno)
		if type(errno) == "number" and errno ~= 0 then
			outputDebugString("ERROR AL ENVIAR WEBHOOK DE TRASLADO INTERIOR: " .. tostring(errno))
		end
	end)
end

local function enviarLogSetInterior(texto)
	local embed = {
		username = "Logs Interiores",
		embeds = {{
			title = "📦 Cambio de Interior Interno",
			description = texto,
			color = 3447003,
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
		}}
	}

	local jsonString = toJSON(embed, true)
	if type(jsonString) ~= "string" then
		return
	end

	jsonString = jsonString:gsub("^%[", ""):gsub("%]$", "")

	fetchRemote(WEBHOOK_SETINTERIOR, {
		method = "POST",
		headers = {
			["Content-Type"] = "application/json"
		},
		postData = jsonString
	}, function(response, errno)
		if type(errno) == "number" and errno ~= 0 then
			outputDebugString("ERROR AL ENVIAR WEBHOOK DE SETINTERIOR: " .. tostring(errno))
		end
	end)
end

local function enviarLogSetInteriorOwner(texto)
	local embed = {
		username = "Logs Interiores",
		embeds = {{
			title = "📦 Transferencia de Propiedad",
			description = texto,
			color = 3447003,
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
		}}
	}

	local jsonString = toJSON(embed, true)
	if type(jsonString) ~= "string" then
		return
	end

	jsonString = jsonString:gsub("^%[", ""):gsub("%]$", "")

	fetchRemote(WEBHOOK_SETINTERIOROWNER, {
		method = "POST",
		headers = {
			["Content-Type"] = "application/json"
		},
		postData = jsonString
	}, function(response, errno)
		if type(errno) == "number" and errno ~= 0 then
			outputDebugString("ERROR AL ENVIAR WEBHOOK DE SETINTERIOROWNER: " .. tostring(errno))
		end
	end)
end

local function enviarLogCreateInterior(texto)
	local embed = {
		username = "Logs Interiores",
		embeds = {{
			title = "📦 Creacion de Interior",
			description = texto,
			color = 0x00ff00,
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
		}}
	}

	local jsonString = toJSON(embed, true)
	if type(jsonString) ~= "string" then
		return
	end

	jsonString = jsonString:gsub("^%[", ""):gsub("%]$", "")

	fetchRemote(WEBHOOK_CREATEINTERIOR, {
		method = "POST",
		headers = {
			["Content-Type"] = "application/json"
		},
		postData = jsonString
	}, function(response, errno)
		if type(errno) == "number" and errno ~= 0 then
			outputDebugString("ERROR AL ENVIAR WEBHOOK DE CREATEINTERIOR: " .. tostring(errno))
		end
	end)
end

local function enviarLogDeleteInterior(texto)
	local embed = {
		username = "Logs Interiores",
		embeds = {{
			title = "📦 Eliminacion de Interior",
			description = texto,
			color = 0xff0000,
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
		}}
	}

	local jsonString = toJSON(embed, true)
	if type(jsonString) ~= "string" then
		return
	end

	jsonString = jsonString:gsub("^%[", ""):gsub("%]$", "")

	fetchRemote(WEBHOOK_DELETEINTERIOR, {
		method = "POST",
		headers = {
			["Content-Type"] = "application/json"
		},
		postData = jsonString
	}, function(response, errno)
		if type(errno) == "number" and errno ~= 0 then
			outputDebugString("ERROR AL ENVIAR WEBHOOK DE DELETEINTERIOR: " .. tostring(errno))
		end
	end)
end

local data = { }

local addCommandHandler_ = addCommandHandler
      addCommandHandler  = function( commandName, fn, restricted, caseSensitive )
	-- add the default command handlers
	if type( commandName ) ~= "table" then
		commandName = { commandName }
	end
	for key, value in ipairs( commandName ) do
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
	
	-- check for alternative handlers, such as createinterior = createint
	for k, v in ipairs( commandName ) do
		if v:find( "interior" ) then
			for key, value in pairs( { "int" } ) do
				local newCommand = v:gsub( "interior", value )
				if newCommand ~= v then
					-- add a second (replaced) command handler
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

local interiors = { }
local colspheres = { }
local colshapeIndexDirty = true

function getInteriorIDAt( x, y, z, interior )
	x, y, z, interior = tonumber(x), tonumber(y), tonumber(z), tonumber(interior)
	if not x or not y or not z then
		return
	end
	local bestName, bestPos, bestD
	for name, i in pairs( interiorPositions ) do
		if type(i) == "table" and tonumber(i.interior) == interior then
			local dx = x - (tonumber(i.x) or 0)
			local dy = y - (tonumber(i.y) or 0)
			local dz = z - (tonumber(i.z) or 0)
			local d = dx * dx + dy * dy + dz * dz
			if d < 225 and (not bestD or d < bestD) then
				bestName, bestPos, bestD = name, i, d
			end
		end
	end
	return bestName, bestPos
end

local function createBlipEx( outside, inside )
	local interior = getElementInterior( inside )
	local x, y, z = getElementPosition( inside )
	
	local name, i = getInteriorIDAt( x, y, z, interior )
	if i and i.blip then
		return createBlipAttachedTo( outside, i.blip, 2, 255, 255, 255, 255, 0, 50 )
	end
end

local function loadInterior( id, outsideX, outsideY, outsideZ, outsideVehRX, outsideVehRY, outsideVehRZ, outsideInterior, outsideDimension, insideX, insideY, insideZ, insideVehRX, insideVehRY, insideVehRZ, insideInterior, interiorName, interiorPrice, interiorPriceCompra, interiorType, characterID, locked, dropoffX, dropoffY, dropoffZ, precintado, idasociado, recaudacion, productos )
	local outside = createColSphere( outsideX, outsideY, outsideZ, 1 )
	local characterName = exports.players:getCharacterName(characterID)
	local idasociado = idasociado or 0
	local precintado = precintado or 0
	setElementInterior( outside, outsideInterior )
	setElementDimension( outside, outsideDimension )
	setElementData( outside, "name", interiorName )
	setElementData( outside, "characterID", characterID )
	setElementData( outside, "characterName", characterName )
	setElementData( outside, "inttype", interiorType )
	setElementData( outside, "interiorID", id )
	setElementData( outside, "precintado", precintado )
	setElementData( outside, "idasociado", idasociado )
	
	setElementData( outside, "outsideVehRX", outsideVehRX )
	setElementData( outside, "outsideVehRY", outsideVehRY )
	setElementData( outside, "outsideVehRZ", outsideVehRZ )
	
	-- we only need it set in case there's really something for sale
	if interiorType ~= 0 and characterID <= 0 then
		setElementData( outside, "type", interiorType )
		setElementData( outside, "price", interiorPrice )
	end
	
	local inside = createColSphere( insideX, insideY, insideZ, 1 )
	setElementInterior( inside, insideInterior )
	setElementDimension( inside, id )
	setElementData( inside, "insideVehRX", insideVehRX )
	setElementData( inside, "insideVehRY", insideVehRY )
	setElementData( inside, "insideVehRZ", insideVehRZ )
	
	colspheres[ outside ] = { id = id, other = inside }
	colspheres[ inside ] = { id = id, other = outside }
	interiors[ id ] = { inside = inside, outside = outside, name = interiorName, type = interiorType, price = interiorPrice, priceCompra = interiorPriceCompra, characterID = characterID, locked = locked, blip = not locked and outsideDimension == 0 and not getElementData( outside, "price" ) and createBlipEx( outside, inside ), dropoffX = dropoffX, dropoffY = dropoffY, dropoffZ = dropoffZ, precintado = precintado, idasociado = idasociado, recaudacion = recaudacion, productos = productos }
	if tonumber(characterID) and tonumber(characterID) > 0 and type(propiedadEspacio) == "function" then
		local salePrice = propiedadEspacio(insideX, insideY, insideZ, insideInterior)
		if salePrice and tonumber(interiorPrice) ~= salePrice then
			interiors[id].price = salePrice
			exports.sql:query_free("UPDATE interiors SET interiorPrice = " .. salePrice .. " WHERE interiorID = " .. tonumber(id))
			if characterID <= 0 then
				setElementData(outside, "price", salePrice)
			end
		end
		if salePrice then
			local refund = math.floor(salePrice * 0.8)
			if tonumber(interiorPriceCompra) ~= refund then
				interiors[id].priceCompra = refund
				exports.sql:query_free("UPDATE interiors SET interiorPriceCompra = " .. refund .. " WHERE interiorID = " .. tonumber(id))
			end
		end
	end
	if locked == 1 or (idasociado > 0 and interiorType == 0) then
		interiors [ id ].locked = true
	else
		interiors [ id ].locked = false
	end
	if type(snapCustomInteriorInsideCol) == "function" then
		snapCustomInteriorInsideCol(inside, id, insideX, insideY, insideZ, insideInterior)
	end
	if type(spawnCustomInteriorModel) == "function" then
		local sx, sy, sz = getElementPosition(inside)
		spawnCustomInteriorModel(id, sx, sy, sz, getElementInterior(inside))
	end
	-- El índice se reconstruye al terminar la carga por lotes o al crear/borrar/trasladar.
	--interiors[ id ] = { inside = inside, outside = outside, name = interiorName, type = interiorType, price = interiorPrice, priceCompra = interiorPriceCompra, characterID = characterID, locked = locked, blip = not locked and outsideDimension == 0 and not getElementData( outside, "price" ) and createBlipEx( outside, inside ), dropoffX = x, dropoffY = y, dropoffZ = z, precintado = precintado, idasociado = idasociado, recaudacion = recaudacion, productos = productos }
	--if type == 0 or type == 2 then
	--	interiors [ id ].locked = 0
	--end
end

addEventHandler( "onResourceStart", resourceRoot,
	function( )
		local result = exports.sql:query_assoc( "SELECT * FROM interiors ORDER BY interiorID ASC" )
		if not result or #result == 0 then
			return
		end

		local queue = result
		local batchSize = 25
		local function loadBatch()
			local loaded = 0
			while loaded < batchSize and #queue > 0 do
				local data = table.remove( queue, 1 )
				loadInterior( data.interiorID, data.outsideX, data.outsideY, data.outsideZ, data.outsideVehRX, data.outsideVehRY, data.outsideVehRZ, data.outsideInterior, data.outsideDimension, data.insideX, data.insideY, data.insideZ, data.insideVehRX, data.insideVehRY, data.insideVehRZ, data.insideInterior, data.interiorName, data.interiorPrice, data.interiorPriceCompra, data.interiorType, data.characterID, data.locked, data.dropoffX, data.dropoffY, data.dropoffZ, data.precintado, data.idasociado, data.recaudacion, data.productos )
				loaded = loaded + 1
			end
			if #queue > 0 then
				setTimer( loadBatch, 50, 1 )
			else
				colshapeIndexDirty = true
			end
		end
		loadBatch()
	end
)

addCommandHandler( "createinterior",
	function( player, commandName, id, price, type, ... )
		if id and tonumber( price ) and tonumber( type ) and ( ... ) then
			local name = table.concat( { ... }, " " )
			local interior = interiorPositions[ id:lower( ) ]
			if interior then
				local x, y, z = getElementPosition( player )
				local insertid = exports.sql:query_insertid( "INSERT INTO interiors (outsideX, outsideY, outsideZ, outsideInterior, outsideDimension, insideX, insideY, insideZ, insideInterior, interiorName, interiorType, interiorPrice, dropoffX, dropoffY, dropoffZ) VALUES (" .. table.concat( { x, y, z, getElementInterior( player ), getElementDimension( player ), interior.x, interior.y, interior.z, interior.interior, '"%s"', tonumber( type ), tonumber( price ), x, y, z }, ", " ) .. ")", name )
				if insertid then
					loadInterior( insertid, x, y, z, 0, 0, 0, getElementInterior( player ), getElementDimension( player ), interior.x, interior.y, interior.z, 0, 0, 0, interior.interior, name, tonumber( price ), 0, tonumber( type ), 0, false, x, y, z, 0, 0, 0, 0)
					colshapeIndexDirty = true
					outputChatBox( "Interior creado. (ID " .. insertid .. ")", player, 0, 255, 0 )
					local textoLog =
						"El staff **" .. getPlayerName(player) ..
						" **Creo un interior.\n\n" ..
						"**ID INT:** " .. insertid .. "\n" ..
						"**Nombre:** " .. name .. "\n" ..
						"**Tipo:** " .. id:lower()
					enviarLogInterior(textoLog, 0x00ff00)
					enviarLogCreateInterior(textoLog)
				else
					outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
				end
			else
				outputChatBox( "El interior " .. id:lower( ) .. " no existe.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [id] [precio] [tipo 0=Generico 1=Casa 2=Negocio 3=Alquiler] [Nombre]", player, 255, 255, 255 )
		end
	end,
	true
)

addCommandHandler( { "deleteinterior", "delinterior" },
	function( player, commandName, interiorID )
		interiorID = tonumber( interiorID )
		if interiorID then
			local interior = interiors[ interiorID ]
			if interior then
				if exports.sql:query_free( "DELETE FROM interiors WHERE interiorID = " .. interiorID ) then
					outputChatBox( "Has borrado el interior " .. interiorID .. ".", player, 0, 255, 153 )
					local textoLog = "El staff **" .. getPlayerName(player) .. "** eliminó el interior **ID ".. interiorID .. "**."
					if tonumber(interior.characterID) and tonumber(interior.characterID) > 0 then
						local nombrePropietario = exports.players:getCharacterName(interior.characterID) or ("ID " .. tostring(interior.characterID))
						textoLog = textoLog .. "\n**Propietario:** " .. tostring(nombrePropietario)
					end
					enviarLogDeleteInterior(textoLog)
					-- teleport all players who're inside to the exit
					for key, value in ipairs( getElementsByType( "player" ) ) do
						if exports.players:isLoggedIn( value ) and getElementDimension( value ) == interiorID then
							setElementPosition( value, getElementPosition( interior.outside ) )
							setElementInterior( value, getElementInterior( interior.outside ) )
							setElementDimension( value, getElementDimension( interior.outside ) )
						end
					end
					
					-- cleanup now unused shops
					exports.shops:clearDimension( interiorID )
					if type(destroyCustomInteriorModel) == "function" then
						destroyCustomInteriorModel(interiorID)
					end
					
					-- delete the markers
					colspheres[ interior.outside ] = nil
					destroyElement( interior.outside )
					colspheres[ interior.inside ] = nil
					destroyElement( interior.inside )
					if interior.blip then
						destroyElement( interior.blip )
					end
					
					-- remove the reference
					interiors[ interiorID ] = nil
					colshapeIndexDirty = true
				else
					outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
				end
			else
				outputChatBox( "Interior no encontrado.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [id]", player, 255, 255, 255 )
		end
	end,
	true
)

addCommandHandler( "setinterior",
	function( player, commandName, id )
		if id then
			local int = interiors[ getElementDimension( player ) ]
			if int then
				interior = interiorPositions[ id:lower( ) ]
				if interior then
					if exports.sql:query_free( "UPDATE interiors SET insideX = " .. interior.x .. ", insideY = " .. interior.y .. ", insideZ = " .. interior.z .. " , insideInterior = " .. interior.interior .. " WHERE interiorID = " .. getElementDimension( player ) ) then
						local interiorID = getElementDimension( player )
						-- move the colshape
						setElementPosition( int.inside, interior.x, interior.y, interior.z )
						setElementInterior( int.inside, interior.interior )
						
						-- teleport all players to the new point
						for key, value in ipairs( getElementsByType( "player" ) ) do
							if exports.players:isLoggedIn( value ) and getElementDimension( value ) == getElementDimension( player ) then
								setElementPosition( value, interior.x, interior.y, interior.z )
								setElementInterior( value, interior.interior )
							end
						end
						
						-- create a blip if used
						if int.blip then
							destroyElement( int.blip )
							int.blip = nil
						end
						int.blip = not int.locked and getElementDimension( int.outside ) == 0 and not getElementData( int.outside, "price" ) and createBlipEx( int.outside, int.inside )
						
						-- show a message
						outputChatBox( "Interior actualizado - nueva ID: " .. id:lower( ) .. ".", player, 0, 255, 0 )
						if type(destroyCustomInteriorModel) == "function" then
							destroyCustomInteriorModel(interiorID)
						end
						if type(spawnCustomInteriorModel) == "function" then
							spawnCustomInteriorModel(interiorID, interior.x, interior.y, interior.z, interior.interior)
						end
						enviarLogSetInterior(
							"El staff **" .. getPlayerName(player):gsub("_", " ") .. "** cambió el interior interno del **ID " .. tostring(interiorID) .. "** a **" .. id:lower() .. "**."
						)
					else
						outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
					end
				else
					outputChatBox( "Interior " .. id .. " no existe.", player, 255, 0, 0 )
				end
			else
				outputChatBox( "No estas en un interior", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [id]", player, 255, 255, 255 )
		end
	end,
	true
)

function setInteriorFromRemote( interiorID, id, temporal )
	if client and not hasObjectPermissionTo(client, "command.modchat", false) then
		return
	end
	if interiorID and id then
		local int = interiors[ interiorID ]
		if int then
			interior = interiorPositions[ id:lower( ) ]
			if interior then
				-- Obtenemos el interior antiguo por si nos hace falta.
				local interior_old = getElementInterior( int.inside )
				local x_old, y_old, z_old = getElementPosition( int.inside )
				local id_old = getInteriorIDAt( x_old, y_old, z_old, interior_old )
				
				-- move the colshape
				setElementPosition( int.inside, interior.x, interior.y, interior.z )
				setElementInterior( int.inside, interior.interior )
						
				-- teleport all players to the new point
				for key, value in ipairs( getElementsByType( "player" ) ) do
					if exports.players:isLoggedIn( value ) and getElementDimension( value ) == interiorID then
						outputChatBox("Estás previsualizando el interior '"..tostring(id).."' durante 60 segundos.", value, 0, 255, 0)
						setElementPosition( value, interior.x, interior.y, interior.z )
						setElementInterior( value, interior.interior )
					end
				end
						
				-- create a blip if used
				if int.blip then
					destroyElement( int.blip )
					int.blip = nil
				end
				
				int.blip = not int.locked and getElementDimension( int.outside ) == 0 and not getElementData( int.outside, "price" ) and createBlipEx( int.outside, int.inside )
						
				if temporal == 0 then
					-- Almacenamos el cambio en la base de datos.
					exports.sql:query_free( "UPDATE interiors SET insideX = " .. interior.x .. ", insideY = " .. interior.y .. ", insideZ = " .. interior.z .. " , insideInterior = " .. interior.interior .. " WHERE interiorID = " .. interiorID )
				elseif temporal == 1 then
					-- Programamos que en 1 minuto se vuelva a restaurar el interior que corresponde.
					setTimer(setInteriorFromRemote, 60000, 1, interiorID, tostring(id_old), 0)
				end
			end
		end
	end
end
addEvent("setInteriorRemote", true)
addEventHandler("setInteriorRemote", getRootElement(), setInteriorFromRemote)

addCommandHandler( "setinteriorinside",
	function( player, commandName )
		local int = interiors[ getElementDimension( player ) ]
		if int then
			local x, y, z = getElementPosition( player )
			local interior = getElementInterior( player )
			if exports.sql:query_free( "UPDATE interiors SET insideX = " .. x .. ", insideY = " .. y .. ", insideZ = " .. z .. " , insideInterior = " .. interior .. " WHERE interiorID = " .. getElementDimension( player ) ) then
				setElementPosition( int.inside, x, y, z )
				setElementInterior( int.inside, interior )
				for key, value in ipairs( getElementsByType( "player" ) ) do
					if exports.players:isLoggedIn( value ) and getElementDimension( value ) == getElementDimension( player ) then
						setElementPosition( value, x, y, z )
						setElementInterior( value, interior )
					end
				end
				if int.blip then
					destroyElement( int.blip )
					int.blip = nil
				end
				int.blip = not int.locked and getElementDimension( int.outside ) == 0 and not getElementData( int.outside, "price" ) and createBlipEx( int.outside, int.inside )
				outputChatBox( "Interior actualizado.", player, 0, 255, 0 )
			else
				outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "No estas en un interior.", player, 255, 0, 0 )
		end
	end,
	true
)

addCommandHandler( "setinteriorinsideveh",
	function( player, commandName, id )
		local int = interiors[ getElementDimension( player ) ]
		local vehicle = getPedOccupiedVehicle( player )
		if int and vehicle then
			local rx, ry, rz = getElementRotation( vehicle )
			if exports.sql:query_free( "UPDATE interiors SET insideVehRX = " .. rx .. ", insideVehRY = " .. ry .. ", insideVehRZ = " .. rz .. " WHERE interiorID = " .. getElementDimension( player ) ) then
				setElementData(int.inside, "insideVehRX", rx)
				setElementData(int.inside, "insideVehRY", ry)
				setElementData(int.inside, "insideVehRZ", rz)
				outputChatBox( "Interior actualizado. Al entrar, los vehículos quedarán tal cual está el tuyo (de rotación)", player, 0, 255, 0 )
			else
				outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Debes de estar en un interior y en un vehículo.", player, 255, 0, 0 )
		end
	end,
	true
)

addCommandHandler( "setinterioroutsideveh",
	function( player, commandName, id )
		local int = interiors[ tonumber(id) ]
		local vehicle = getPedOccupiedVehicle( player )
		if int and vehicle then
			local rx, ry, rz = getElementRotation( vehicle )
			if exports.sql:query_free( "UPDATE interiors SET outsideVehRX = " .. rx .. ", outsideVehRY = " .. ry .. ", outsideVehRZ = " .. rz .. " WHERE interiorID = " .. tonumber(id) ) then
				setElementData(int.outside, "outsideVehRX", rx)
				setElementData(int.outside, "outsideVehRY", ry)
				setElementData(int.outside, "outsideVehRZ", rz)
				outputChatBox( "Interior actualizado. Al salir, los vehículos quedarán tal cual está el tuyo (de rotación)", player, 0, 255, 0 )
			else
				outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Sintaxis: /setinterioroutsideveh [interior ID] (debes de estar en un vehículo)", player, 255, 255, 255 )
		end
	end,
	true
)

addCommandHandler( "setinteriorprice",
	function( player, commandName, price )
		price = math.ceil( tonumber( price ) or -1 )
		if price and price >= 0 then
			local int = interiors[ getElementDimension( player ) ]
			if int then
				-- change the price in the db
				if exports.sql:query_free( "UPDATE interiors SET interiorPrice = " .. price .. " WHERE interiorID = " .. getElementDimension( player ) ) then
					if getElementData( int.outside, "price" ) then
						setElementData( int.outside, "price", price )
					end
					
					-- update the price
					int.price = price
					
					-- show a message
					outputChatBox( "Interior actualizado - nuevo precio: $" .. price .. ".", player, 0, 255, 0 )
				else
					outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
				end
			else
				outputChatBox( "No estas en un interior.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [precio]", player, 255, 255, 255 )
		end
	end,
	true
)

addCommandHandler( "setinteriorname",
	function( player, commandName, ... )
		local name = table.concat( { ... }, " " )
		if #name > 0 then
			local int = interiors[ getElementDimension( player ) ]
			if int then
				-- change the price in the db
				if exports.sql:query_free( "UPDATE interiors SET interiorName = '%s' WHERE interiorID = " .. getElementDimension( player ), name ) then
					-- update the name
					int.name = name
					setElementData( int.outside, "name", name )
					
					-- show a message
					outputChatBox( "Interior actualizado - Nuevo nombre: " .. name .. ".", player, 0, 255, 0 )
				else
					outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
				end
			else
				outputChatBox( "No estas en un interior.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [nombre]", player, 255, 255, 255 )
		end
	end,
	true
)

addCommandHandler( { "setinteriorowner", "setintowner" },
	function( player, commandName, otherplayer )
		if hasObjectPermissionTo( player, "command.createinterior", false ) then
		if otherplayer then
		local interiorID = getElementDimension( player )
		local interior = interiors[ interiorID ]
		local other, name = exports.players:getFromName( player, otherplayer )
		local otherID = exports.players:getCharacterID( other )
		local othername = getPlayerName( other ):gsub( "_", " " )
		if interior then
			-- we can only sell owned houses
			if not isPedInVehicle ( player ) then
				-- update the sql before anything else
				if exports.sql:query_free( "UPDATE interiors SET characterID = " .. otherID .. " WHERE interiorID = " .. interiorID ) then
					interior.characterID = otherID
					
					-- restore the element data which shows it as not sold
					setElementData( interior.outside, "characterID", otherID )
					setElementData( interior.outside, "characterName", othername )
					
					-- TODO: destroy all house keys
					-- for now: destroy the person's key
					exports.items:give( other, 2, interiorID, "House Keys" )
					
					-- destroy a blip if there was one
					if isElement( interior.blip ) then
						destroyElement( interior.blip )
						interior.blip = nil
					end
					
					-- teleport all players who're inside to the exit
					for key, value in ipairs( getElementsByType( "player" ) ) do
						if exports.players:isLoggedIn( value ) and getElementDimension( value ) == interiorID then
							setElementPosition( value, getElementPosition( interior.outside ) )
							setElementInterior( value, getElementInterior( interior.outside ) )
							setElementDimension( value, getElementDimension( interior.outside ) )
						end
					end
					
					-- show a message
					outputChatBox( "Has transpasado la propiedad a " .. othername .. ".", player, 0, 255, 0 )
					outputChatBox( "".. getPlayerName( player ):gsub( "_", " " ) .." te ha transpasado una propiedad.", other, 0, 255, 0 )
					enviarLogSetInteriorOwner(
						"El staff **" .. getPlayerName(player):gsub("_", " ") .. "** transfirió el interior **ID " .. tostring(interiorID) .. "** a **" .. othername .. "**."
					)
				else
					outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
				end
			else
			end
		else 
		end
		else outputChatBox( "Syntax: /" .. commandName .. " [player]", player, 255, 255, 255 )
	end
	end
	end
)

addCommandHandler( "getinterior",
	function( player, ... )
		-- check if he has permissions to see at least one prop
		local int = interiors[ getElementDimension( player ) ]
		if int then
			if hasObjectPermissionTo( player, "command.modchat", false ) then
				local interior = getElementInterior( int.inside )
				local x, y, z = getElementPosition( int.inside )
				local name, i = getInteriorIDAt( x, y, z, interior )
				outputChatBox( "-- Datos del Interior --", player, 255, 255, 255 )	
				outputChatBox( "Nombre: " .. int.name, player, 255, 255, 255 )
				outputChatBox( "Espacio: " .. name, player, 255, 255, 255 )
				outputChatBox( "Tipo: " .. int.type, player, 255, 255, 255 )
				if exports.players:getCharacterName(int.characterID) then
					outputChatBox( "Titular: " .. exports.players:getCharacterName(int.characterID), player, 255, 255, 255 )
				end
				outputChatBox( "Precio: " .. int.price, player, 255, 255, 255 )
				if tonumber(int.idasociado) >= 1 then
					outputChatBox( "ID del interior asociado: " .. int.idasociado, player, 255, 255, 255 )
				else
					outputChatBox( "No tiene ningún interior asociado.", player, 255, 255, 255 )
				end
			end
		else
			outputChatBox( "No estás en un interior.", player, 255, 0, 0 )
		end
	end
)
--[[
addCommandHandler( "vendera",
	function( player, commandName, otherplayer )
		if otherplayer then
		local interiorID = getElementDimension( player )
		local interior = interiors[ interiorID ]
		local other, name = exports.players:getFromName( player, otherplayer )
		local otherID = exports.players:getCharacterID( other )
		local othername = getPlayerName( other ):gsub( "_", " " )
		if interior then
			-- we can only sell owned houses
			if interior.type > 0 and interior.characterID == exports.players:getCharacterID( player ) and not isPedInVehicle ( player ) then
				-- update the sql before anything else
				if exports.sql:query_free( "UPDATE interiors SET characterID = " .. otherID .. " WHERE interiorID = " .. interiorID ) then
					interior.characterID = otherID
					
					-- restore the element data which shows it as not sold
					setElementData( interior.outside, "characterID", otherID )
					setElementData( interior.outside, "characterName", othername )
					
					-- TODO: destroy all house keys
					-- for now: destroy the person's key
					exports.items:takeid( player, 2, interiorID )
					exports.items:give( other, 2, interiorID, "Llaves de casa" )
					
					-- destroy a blip if there was one
					if isElement( interior.blip ) then
						destroyElement( interior.blip )
						interior.blip = nil
					end
					
					-- teleport all players who're inside to the exit
					for key, value in ipairs( getElementsByType( "player" ) ) do
						if exports.players:isLoggedIn( value ) and getElementDimension( value ) == interiorID then
							setElementPosition( value, getElementPosition( interior.outside ) )
							setElementInterior( value, getElementInterior( interior.outside ) )
							setElementDimension( value, getElementDimension( interior.outside ) )
						end
					end
					
					-- show a message
					outputChatBox( "Has vendido esta propiedad a " .. othername .. ".", player, 0, 255, 0 )
					outputChatBox( "".. getPlayerName( player ):gsub( "_", " " ) .." te ha vendido una propiedad", other, 0, 255, 0 )
				else
					outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
				end
			elseif isPedInVehicle ( player ) then 
				else outputChatBox( "Esta propiedad no te pertenece.", player, 255, 0, 0 )
			end
		else 
		end
		else outputChatBox( "Syntax: /" .. commandName .. " [player]", player, 255, 255, 255 )
	end
	end
)
]]
--

local function interiorTieneArmarioAbierto(interiorID)
	interiorID = tonumber(interiorID)
	if not interiorID or interiorID <= 0 then
		return false
	end
	local mueblesRes = getResourceFromName("muebles")
	if mueblesRes and getResourceState(mueblesRes) == "running"
		and exports.muebles and exports.muebles.hasOpenArmarioInInterior then
		return exports.muebles:hasOpenArmarioInInterior(interiorID)
	end
	for _, p in ipairs(getElementsByType("player")) do
		if isElement(p) and exports.players:isLoggedIn(p) then
			if tonumber(getElementData(p, "muebleID")) and getElementDimension(p) == interiorID then
				return true, getPlayerName(p)
			end
		end
	end
	return false
end

local function avisarVentaBloqueadaArmario(player, quien)
	if quien and quien ~= "" then
		outputChatBox("No puedes vender: " .. quien .. " tiene un armario abierto en este interior.", player, 255, 0, 0)
	else
		outputChatBox("No puedes vender: hay un armario con inventario abierto en este interior.", player, 255, 0, 0)
	end
	outputChatBox("Cierra el inventario del mueble antes de vender la propiedad.", player, 255, 255, 255)
end

addCommandHandler( { "sellinterior", "venderpropiedad" , "venderint" },
	function( player , cmd )
		local interiorID = getElementDimension( player )
		local interior = interiors[ interiorID ]
		if interior then
			if isElement(interior.inside) and type(propiedadEspacio) == "function" then
				local ix, iy, iz = getElementPosition(interior.inside)
				local salePrice, _, why = propiedadEspacio(ix, iy, iz, getElementInterior(interior.inside))
				if not salePrice then
					removeElementData(player, "ventaconf")
					outputChatBox(why or "Este espacio no se puede vender.", player, 255, 80, 80)
					return
				end
				interior.priceCompra = math.floor(salePrice * 0.8)
			end
			local abierto, quien = interiorTieneArmarioAbierto(interiorID)
			if abierto then
				removeElementData(player, "ventaconf")
				avisarVentaBloqueadaArmario(player, quien)
				return
			end

			local confirm = getElementData(player, "ventaconf")
			if not confirm then
				setElementData(player, "ventaconf", true)
				outputChatBox("Estás a punto de vender tu "..tostring(interior.name), player, 255, 0, 0)
				outputChatBox("Cantidad que recibirás si lo vendes: "..tostring(interior.priceCompra).." dólares.", player, 255, 255, 0)
				outputChatBox("Usa /"..tostring(cmd).." de nuevo para confirmar la venta.", player, 255, 255, 255)
				return
			end
			removeElementData(player, "ventaconf")

			abierto, quien = interiorTieneArmarioAbierto(interiorID)
			if abierto then
				avisarVentaBloqueadaArmario(player, quien)
				return
			end

			-- we can only sell owned houses
			if interior.characterID == exports.players:getCharacterID( player ) then
				-- update the sql before anything else
				local sql = exports.sql:query_assoc_single("SELECT prestamoID FROM prestamos WHERE tipo = 2 AND pagado < cantidad AND objetoID = "..interiorID)
				if sql and sql.prestamoID then 
					outputChatBox("No puedes vender un interior con préstamo. Puedes anular el préstamo en F1.", player, 255, 0, 0) 
					outputChatBox("También puedes pagar el préstamo y posteriormente vender el interior por "..tostring(interior.priceCompra).."$", player, 255, 255, 255)
					return
				end
				triggerEvent("onGuardarMuebles", player, player)
				if exports.sql:query_free( "UPDATE interiors SET characterID = 0 WHERE interiorID = " .. interiorID ) then
					interior.characterID = 0
					-- restore the element data which shows it as not sold
					setElementData( interior.outside, "type", interior.type )
					setElementData( interior.outside, "price", interior.price ) 
					setElementData( interior.outside, "characterID", 0 )
					removeElementData( interior.outside, "characterName" )
					exports.GMCore:addLogMessage("sellint", "Interior ID "..tostring(interiorID).. " vendido ("..getPlayerName(player)..")")
					-- for now: destroy the person's key
					local result = exports.sql:query_assoc("SELECT interiorID, idasociado FROM interiors WHERE idasociado = "..interiorID)
					for key2, value2 in ipairs (result) do
						if value2.idasociado >= 1 and value2.interiorID ~= interiorID then
							outputChatBox("Se te ha quitado la llave del interior "..value2.interiorID.." por estar asociado al que has vendido.", player, 0, 255, 0)
							exports.items:take2( player, 2, value2.interiorID )
							exports.admin:anularLlaves(tonumber(value2.interiorID), 2)
						end
					end
					exports.items:take2( player, 2, interiorID )
					exports.admin:anularLlaves(tonumber(interiorID), 2)
					-- destroy a blip if there was one
					if isElement( interior.blip ) then
						destroyElement( interior.blip )
						interior.blip = nil
					end
					
					-- teleport all players who're inside to the exit
					for key, value in ipairs( getElementsByType( "player" ) ) do
						if exports.players:isLoggedIn( value ) and getElementDimension( value ) == interiorID then
							setElementPosition( value, getElementPosition( interior.outside ) )
							setElementInterior( value, getElementInterior( interior.outside ) )
							setElementDimension( value, getElementDimension( interior.outside ) )
						end
					end
					exports.shops:clearDimension(interiorID)					
					-- show a message
					exports.players:giveMoney( player, math.floor( interior.priceCompra ) )
					outputChatBox( "Has vendido el interior por $" .. math.floor( interior.priceCompra ) .. ".", player, 0, 255, 0 )
				else
					outputChatBox( "MySQL-Query error.", player, 255, 0, 0 )
				end
			else
				outputChatBox( "Este interior no te pertenece.", player, 255, 0, 0 )
			end
		else
		end
	end
)

function solicitarVentaInterior ( interiorID )
	local interior = interiors[ interiorID ]
	if interior then
		if interior.characterID then
			if exports.sql:query_free( "UPDATE interiors SET characterID = 0 WHERE interiorID = " .. interiorID ) then
				local sql2p = exports.sql:query_assoc_single("SELECT prestamoID FROM prestamos WHERE tipo = 2 AND objetoID = " .. tostring(interiorID) )
				if sql2p and sql2p.prestamoID then exports.sql:query_free("DELETE FROM `prestamos` WHERE `prestamoID` = "..tostring(sql2p.prestamoID)) end
				interior.characterID = 0
				setElementData( interior.outside, "type", interior.type )
				setElementData( interior.outside, "price", interior.price )
				setElementData( interior.outside, "characterID", 0 )
				removeElementData( interior.outside, "characterName" )
				-- destroy a blip if there was one
				if isElement( interior.blip ) then
					destroyElement( interior.blip )
					interior.blip = nil
				end
				-- teleport all players who're inside to the exit
				for key, value in ipairs( getElementsByType( "player" ) ) do
					if exports.players:isLoggedIn( value ) and getElementDimension( value ) == interiorID then
						setElementPosition( value, getElementPosition( interior.outside ) )
						setElementInterior( value, getElementInterior( interior.outside ) )
						setElementDimension( value, getElementDimension( interior.outside ) )
					end
				end
				exports.shops:clearDimension(interiorID)
				exports.admin:anularLlaves(tonumber(interiorID), 2)
				return true
			else
				return false
			end
		else
			return false
		end
	else
		return false
	end
end

--

local p = { }

local INTERIOR_TRANSITION_MS = 450

local function setTransitionFrozen( player, frozen )
	if not isElement( player ) then
		return
	end
	setElementFrozen( player, frozen == true )
	local vehicle = getPedOccupiedVehicle( player )
	if vehicle and isElement( vehicle ) then
		setElementFrozen( vehicle, frozen == true )
	end
end

local function doInteriorWarp( player, other, interior, x, y, z, dim, int )
	if not isPedInVehicle( player ) then
		setElementPosition( player, x, y, z )
		setElementDimension( player, dim )
		setElementInterior( player, int )
		setCameraInterior( player, int )
	else
		local vehicle = getPedOccupiedVehicle( player )
		setVehicleDamageProof( vehicle, true )
		if isVehicleLocked( vehicle ) then
			setVehicleLocked( vehicle, false )
			setTimer( setVehicleLocked, 6000, 1, vehicle, true )
		end
		setElementPosition( vehicle, x, y, z )
		if getElementDimension( player ) > 0 and getElementData( interior.outside, "outsideVehRX" ) ~= 0 then
			local rx = getElementData( interior.outside, "outsideVehRX" )
			local ry = getElementData( interior.outside, "outsideVehRY" )
			local rz = getElementData( interior.outside, "outsideVehRZ" )
			setElementRotation( vehicle, rx, ry, rz )
		end
		setElementDimension( vehicle, dim )
		setElementInterior( vehicle, int )
		for k, v in ipairs( getElementsByType( "player" ) ) do
			if vehicle == getPedOccupiedVehicle( v ) then
				if getElementData( v, "muebleintID" ) then
					removeElementData( v, "muebleintID" )
				end
				setElementDimension( v, dim )
				setElementInterior( v, int )
				setCameraInterior( v, int )
				setElementInterior( vehicle, int )
				local tipo = getVehicleType( vehicle )
				if tipo == "Bike" or tipo == "BMX" then
					local sitio = getPedOccupiedVehicleSeat( v )
					setElementPosition( vehicle, x, y, z + 0.5 )
					removePedFromVehicle( v )
					setTimer( function( seat )
						warpPedIntoVehicle( v, vehicle, seat )
					end, 500, 10, sitio )
				end
			end
		end
		setTimer( setVehicleDamageProof, 750, 1, vehicle, false )
	end

	local res1042 = getResourceFromName( "acceso_interior_1042" )
	if res1042 and getResourceState( res1042 ) == "running" then
		local function regIfInside1042( plr )
			if isElement( plr ) and getElementType( plr ) == "player"
				and exports.acceso_interior_1042:isTarget1042Interior( getElementInterior( plr ), getElementDimension( plr ) ) then
				exports.acceso_interior_1042:onEntered1042( plr )
			end
		end
		local vehAfter = getPedOccupiedVehicle( player )
		if vehAfter then
			for _, v in ipairs( getElementsByType( "player" ) ) do
				if getPedOccupiedVehicle( v ) == vehAfter then
					regIfInside1042( v )
				end
			end
		else
			regIfInside1042( player )
		end
	end
end

local function runInteriorTransition( player, warpFn, isEntering )
	if not isElement( player ) or type( warpFn ) ~= "function" then
		return
	end

	local resNotify = getResourceFromName( "crp_notify" )
	if resNotify and getResourceState( resNotify ) == "running" and exports.crp_notify and exports.crp_notify.AddDefault then
		if isEntering then
			exports.crp_notify:AddDefault( player, "info", "Interiores", "Entrando al interior..." )
		else
			exports.crp_notify:AddDefault( player, "info", "Interiores", "Saliendo del interior..." )
		end
	end

	setTransitionFrozen( player, true )
	triggerClientEvent( player, "interiors:transition", resourceRoot, "out", isEntering == true )

	setTimer( function( plr )
		if not isElement( plr ) then
			return
		end
		warpFn( plr )
		triggerClientEvent( plr, "interiors:transition", resourceRoot, "in", isEntering == true )
		setTimer( function( plr2 )
			if isElement( plr2 ) then
				setTransitionFrozen( plr2, false )
			end
		end, INTERIOR_TRANSITION_MS, 1, plr )
	end, INTERIOR_TRANSITION_MS, 1, player )
end

local function enterInterior( player, key, state, colShape )
	if getElementData(player, "propiedades:preview") then
		return
	end
	local data = colspheres[ colShape ]
	if data then
		local interior = interiors[ data.id ]
		if interior.type > 0 and interior.characterID == 0 then
			outputChatBox("Estás intentando comprar el Interior "..tostring(interior.name), player, 255, 255, 0)
			outputChatBox("Precio del Interior: $"..tostring(interior.price)..". ID del Interior: "..tostring(data.id)..".", player, 255, 255, 255)
			if interior.type == 1 then -- Interior CASA
				outputChatBox("Puedes comprarlo en efectivo (/comprarint 1) o con hipoteca (/comprarint 2).", player, 255, 255, 255)
				outputChatBox("Si lo pides con Hipoteca, estas son las condiciones:", player, 255, 255, 255)
				local costeINT = 0
				if hasObjectPermissionTo(player, 'command.vip', false) then
					costeINT = interior.price*0.75
				else
					costeINT = interior.price
				end
				local prestamo = math.floor(costeINT*0.7)
				local cuota = math.floor(prestamo*0.004)
				local ncuota = math.floor(prestamo/cuota)
				outputChatBox("Cuota por payday: $"..tostring(cuota)..". Nº de cuotas: "..tostring(ncuota)..".", player, 0, 255, 0)
				outputChatBox("Con /pagarprestamo podrás pagarlo antes de la fecha límite.", player, 0, 255, 0)
				outputChatBox("Entrada (pago 1º vez, en el acto): "..tostring(math.floor(costeINT*0.3))..".", player, 255, 255, 0)
				outputChatBox("Deberás de pagarlo en 90 días. Sino, se podrán tomar acciones judiciales.", player, 0, 255, 0)
			elseif interior.type == 2 then -- Interior NEGOCIO
				local nivel = exports.GMCore:getNivel(exports.players:getCharacterID(player))
				if nivel < 4 then outputChatBox("No tienes el nivel necesario (4) para comprar un negocio. Usa /objetivos.", player, 255, 0, 0) return end
				outputChatBox("Puedes comprarlo únicamente en efectivo (/comprarint 1).", player, 255, 255, 255)
				outputChatBox("Los negocios no admiten compra mediante hipoteca.", player, 255, 255, 255)
				outputChatBox("Ganarás cada PayDay "..tostring(interior.price*0.003).." dólares con este negocio.", player, 0, 255, 0)
			elseif interior.type == 3 then -- Interior ALQUILER
				outputChatBox("Utiliza /comprarint 1 para alquilar este interior.", player, 0, 255, 0)
				outputChatBox("Coste por PayDay: "..tostring(interior.price).." dólares.", player, 0, 255, 0)
				outputChatBox("Esta cuota tendrás que pagarla ahora en concepto de señal.", player, 255, 255, 0)
			end
			setElementData(player, "IDCompra", tonumber(data.id))
		else
			if getElementData(player, "muebleintID") then
				removeElementData(player, "muebleintID")
			end
			if (interior.type > 0 or (interior.type == 0 and interior.idasociado and tonumber(interior.idasociado) > 0)) and interior.locked and not canStaffBypassClosedInterior(player) then
				exports.chat:me( player, "intenta abrir la puerta, pero no puede." )
			elseif interior.type >= 0 and interior.precintado == 1 and not canStaffBypassClosedInterior(player) then
				exports.chat:me( player, "observa la cinta que dice: Policia. No pasar." )
			else
				if interior.type > 0 and interior.locked and canStaffBypassClosedInterior(player) then
					exports.crp_notify:AddDefault(player, "error","Interiores", "Este interior está cerrado.")

				elseif interior.type > 0 and interior.precintado == 1 and canStaffBypassClosedInterior(player) then
					--outputChatBox("ATENCIÓN: este interior está precintado por la policía.", player, 255, 0, 0)
					exports.crp_notify:AddDefault(player, "error","Interiores", " Este interior está precintado por la policía")
				end
				local other = data.other
				if other then
					local res1042 = getResourceFromName("acceso_interior_1042")
					local acceso1042Running = res1042 and getResourceState(res1042) == "running"
					--triggerEvent( "onColShapeLeave", colShape, player, true )
					local x, y, z = getElementPosition(other)
					local dim = getElementDimension(other)
					local int = getElementInterior(other)
					local pInt = getElementInterior(player)
					local pDim = getElementDimension(player)
					if acceso1042Running then
						local inside1042 = exports.acceso_interior_1042:isTarget1042Interior(pInt, pDim)
						local going1042 = exports.acceso_interior_1042:isTarget1042Interior(int, dim)
						if inside1042 and not going1042 then
							if isPedInVehicle(player) then
								local veh = getPedOccupiedVehicle(player)
								for _, v in ipairs(getElementsByType("player")) do
									if veh == getPedOccupiedVehicle(v) then
										exports.acceso_interior_1042:onLeaving1042(v)
									end
								end
							else
								exports.acceso_interior_1042:onLeaving1042(player)
							end
						elseif not inside1042 and going1042 then
							if not exports.acceso_interior_1042:allowEnter1042(player) then
								return
							end
						end
					end
					local isEntering = getElementInterior( player ) == 0
					runInteriorTransition( player, function( plr )
						doInteriorWarp( plr, other, interior, x, y, z, dim, int )
						exports.items:actualizarPosicion( plr )
						exports.admin:actualizarPosicion( plr )
						if getElementData( plr, "fijo" ) then
							removeElementData( plr, "fijo" )
							executeCommandHandler( "colgar", plr )
						end
					end, isEntering )
				end
			end
		end
	end
end

local function lockInterior( player, key, state, colShape )
	local data = colspheres[ colShape ]
	if data then
		if exports.items:has( player, 2, data.id ) then
			if exports.sql:query_free( "UPDATE interiors SET locked = 1 - locked WHERE interiorID = " .. data.id ) then
				local interior = interiors[ data.id ]
				exports.chat:me( player, "introduce las llaves en la cerradura y " .. ( interior.locked and "abre" or "cierra" ) .. " la puerta. ((" .. interior.name .. "))" )
				interior.locked = not interior.locked
				
				if interior.locked and interior.blip then
					destroyElement( interior.blip )
					interior.blip = nil
				elseif not interior.locked and getElementDimension( interior.outside ) == 0 and not getElementData( interior.outside, "price" ) then
					interior.blip = createBlipEx( interior.outside, interior.inside )
				end
				return true
			end
		end
	end
	return false
end

local enterTimers = {}

addEventHandler(
    "onColShapeHit",
    resourceRoot,

    function(element, matching)

        if not matching then
            return
        end

        if getElementType(element) ~= "player" then
            return
        end

        if getElementData(element, "propiedades:preview") then
            return
        end

        if p[element] then

            unbindKey(
                element,
                "k",
                "down",
                lockInterior,
                p[element]
            )

        end

        p[element] = source

        bindKey(
            element,
            "k",
            "down",
            lockInterior,
            p[element]
        )

        setElementData(
            element,
            "interiorMarker",
            true,
            false
        )

        --------------------------------
        -- ENTRAR EN 3 SEGUNDOS
        --------------------------------

        if isTimer(
            enterTimers[element]
        ) then

            killTimer(
                enterTimers[element]
            )

        end
            exports.crp_notify:AddDefault(element, "info","Interiores", "Permanece 3 segundos para entrar.")

        enterTimers[element] = setTimer(

            function(player, marker)

                if not isElement(player) then
                    return
                end

                if not isElement(marker) then
                    return
                end

                if not isElementWithinColShape(
                    player,
                    marker
                ) then
                    return
                end

                enterInterior(
                    player,
                    nil,
                    nil,
                    marker
                )

            end,

            3000,

            1,

            element,

            source

        )

    end
)

addEventHandler(
    "onColShapeLeave",
    resourceRoot,

    function(element)

        if getElementType(element) ~= "player" then
            return
        end

        if isTimer(
            enterTimers[element]
        ) then

            killTimer(
                enterTimers[element]
            )

            enterTimers[element] = nil

        end

        if p[element] then

            unbindKey(
                element,
                "k",
                "down",
                lockInterior,
                p[element]
            )

        end

        removeElementData(
            element,
            "interiorMarker"
        )

        p[element] = nil

    end
)
addEventHandler( "onPlayerQuit", root,
	function( )
		p[ source ] = nil
	end
)

addEventHandler( "onVehicleStartEnter", root,
	function( player )
		if p[ player ] then
			cancelEvent( )
		end
	end
)

--

function getInterior( id )
	return interiors[ id ]
end

function setDropOff( id, x, y, z )
	if interiors[ id ] and type( x ) == "number" and type( y ) == "number" and type( z ) == "number" then
		if exports.sql:query_free( "UPDATE interiors SET dropoffX = " .. x .. ", dropoffY = " .. y .. ", dropoffZ = " .. z .. " WHERE interiorID = " .. id ) then
			interiors[ id ].dropoff = { x, y, z }
			return true
		end
	end
	return false
end

function toggleLock( player, colShape )
	return getElementType( player ) == "player" and isElement( colShape ) and lockInterior( player, "k", "down", colShape ) or false
end

addCommandHandler( "nearbyints",
	function( player, commandName )
		if hasObjectPermissionTo( player, "command.createshop", false ) or hasObjectPermissionTo( player, "command.deleteshop", false ) then
			local x, y, z = getElementPosition( player )
			local dimension = getElementDimension( player )
			local interior = getElementInterior( player )
			outputChatBox( "Interiores cercanos:", player, 0, 255, 0 )
			for key, colshape in ipairs ( getElementsByType( "colshape", resourceRoot ) ) do
			local px, py, pz = getElementPosition( colshape )
					local distance = getDistanceBetweenPoints3D( x, y, z, px, py, pz )
					if distance < 5 then
					local idint = getElementData ( colshape, "interiorID" )
					local nombreint = getElementData( colshape, "name" )
						outputChatBox( "  Interior ID " .. idint .. " nombre " .. nombreint .. " .", player, 0, 255, 127 )
					end
				end
			end
		end

)

function trasladarinterior ( thePlayer, commandName, id )
	if hasObjectPermissionTo( thePlayer, "command.modchat", false ) then
		local interior = interiors[ tonumber(id) ]
		if id and interior then
			local x, y, z = getElementPosition( thePlayer )
			local dim = getElementDimension ( thePlayer )
			local int = getElementInterior ( thePlayer )
			if exports.sql:query_free( "UPDATE interiors SET outsideX = " .. x .. ", outsideY = " .. y .. ", outsideZ = " .. z .. ", outsideInterior = " .. int .. ", outsideDimension = " .. dim .. " WHERE interiorID = " .. id ) then
				outputChatBox ( "Has cambiado de posición el interior con ID "..id..".", thePlayer, 0, 255, 0 )
				setElementPosition(interior.outside, x, y, z)
				setElementDimension(interior.outside, dim)
				setElementInterior(interior.outside, int)
				colshapeIndexDirty = true
				enviarLogTrasladarInterior(
					"El staff **" .. getPlayerName(thePlayer):gsub("_", " ") .. "** trasladó el interior **ID " .. tostring(id) .. "**.\n" ..
					"Nueva salida: **" .. string.format("%.2f, %.2f, %.2f", x, y, z) .. "** | Int: **" .. tostring(int) .. "** | Dim: **" .. tostring(dim) .. "**"
				)
				interior = { dropoffX = x, dropoffY = y, dropoffZ = z }
			else
				outputChatBox ( "Se ha producido un error con la base de datos. Inténtalo más tarde.", thePlayer, 0, 255, 0 )
			end
		else
			outputChatBox ( "Síntaxis: /"..tostring(commandName).." [id]", thePlayer, 255, 255, 255 )
		end
	end
end
addCommandHandler("trasladarinterior", trasladarinterior)

function gotoInterior ( thePlayer, commandName, id )
	local id = tonumber(id)
	if hasObjectPermissionTo( thePlayer, "command.modchat", false ) or hasObjectPermissionTo( thePlayer, "command.restart", false ) then
		if id then
			local value = exports.sql:query_assoc_single( "SELECT interiorID, outsideX, outsideY, outsideZ, outsideDimension, outsideInterior FROM interiors WHERE interiorID = "..id )
			if not value then
				outputChatBox ( "El interior con ID "..id.." no existe.", thePlayer, 255, 0, 0 )
			else
				setElementPosition ( thePlayer, value.outsideX, value.outsideY, value.outsideZ )
				setElementInterior ( thePlayer, value.outsideInterior )
				setElementDimension ( thePlayer, value.outsideDimension )
				outputChatBox ( "Te has teletransportado al interior con ID "..id..".", thePlayer, 0, 255, 0 )
			end
		else
			outputChatBox("Sintaxis: /"..tostring(commandName).." [interiorID]", thePlayer, 255, 255, 255)
		end
	end
end

addCommandHandler( "gotointerior", gotoInterior )

function precintarInterior (thePlayer, commandName, id)
	local id = tonumber(id)
	local interior = interiors[ id ]
	if exports.factions:isPlayerInFaction(thePlayer, 1) or exports.factions:isPlayerInFaction(thePlayer, 6) then
		if id and interior then
			exports.sql:query_free("UPDATE interiors SET precintado = 1 WHERE interiorID = "..id)
			outputChatBox ( "Has precintado el interior con ID "..id..".", thePlayer, 0, 255, 0 )
			interior.precintado = 1
			exports.GMCore:addLogMessage("int_precintos", "Interior ID "..tostring(id).." precintado por "..getPlayerName(thePlayer)..".")
		else
			outputChatBox("Síntaxis: /"..tostring(commandName).." [interiorID]", thePlayer, 255, 255, 255)
		end
	else
		outputChatBox("¡No eres policía ni miembro de justicia!", thePlayer, 255, 0, 0)
	end
end
addCommandHandler( "precintarinterior", precintarInterior )

function quitarPrecintoInterior (thePlayer, commandName, id)
	local id = tonumber(id)
	local interior = interiors[ id ]
	if exports.factions:isPlayerInFaction(thePlayer, 1) or exports.factions:isPlayerInFaction(thePlayer, 6) then
		if id and interior then
			exports.sql:query_free("UPDATE interiors SET precintado = 0 WHERE interiorID = "..tonumber(id))
			outputChatBox ( "Has quitado el precinto del interior con ID "..id..".", thePlayer, 0, 255, 0 )
			exports.GMCore:addLogMessage("int_precintos", "Interior ID "..tostring(id).." desprecintado por "..getPlayerName(thePlayer)..".")
			interior.precintado = 0
		else
			outputChatBox("Síntaxis: /quitarprecinto [interiorID]", thePlayer, 255, 255, 255)
		end
	else
		outputChatBox("¡No eres policía ni miembro de justicia!", thePlayer, 255, 0, 0)
	end
end
addCommandHandler("quitarprecinto", quitarPrecintoInterior)


function timbreInterior (thePlayer, commandName, id)
	local id = tonumber(id)
	local interior = interiors[ id ]
	if exports.players:isLoggedIn(thePlayer) then
		if id and interior then
			local x, y, z = getElementPosition(thePlayer)
			local px, py, pz = getElementPosition(interior.outside)
			local distancia = getDistanceBetweenPoints3D(x, y, z, px, py, pz)
			if distancia <= 10 then
				exports.chat:me(thePlayer, "se acerca a la puerta y llama al timbre.")
				outputChatBox ("Has llamado al timbre del interior con ID "..id..".", thePlayer, 0, 255, 0)
				for key, value in ipairs( getElementsByType("player") ) do
					local dimension = getElementDimension(value)
					if dimension == id then
						outputChatBox("Alguien está llamando al timbre.", value, 0, 255, 0)
						outputChatBox("Acércate a la puerta y usa /mirilla.", value, 255, 255, 255)
					end
				end
			else
				outputChatBox("No estás lo suficientemente cerca como para llamar al interior ID "..tostring(id)..".", thePlayer, 255, 0, 0)
			end
		else
			outputChatBox("Síntaxis: /timbre [interiorID]", thePlayer, 255, 255, 255)
		end
	end
end
addCommandHandler("timbre", timbreInterior )

function mirillaInterior (thePlayer)
	if exports.players:isLoggedIn(thePlayer) then
		local id = getElementDimension(thePlayer)
		local interior = interiors[ id ]
		if id and id > 0 and interior then
			local x, y, z = getElementPosition(thePlayer)
			local px, py, pz = getElementPosition(interior.inside)
			local distancia = getDistanceBetweenPoints3D(x, y, z, px, py, pz)
			if distancia <= 1 then
				exports.chat:me(thePlayer, "se acerca a la puerta y mira por la mirilla.")
				outputChatBox("Jugadores que se ven por la mirilla:", thePlayer, 0, 255, 0)
				local hayAlguien = false
				for key, value in ipairs( getElementsByType("player") ) do
					local x2, y2, z2 = getElementPosition(value)
					local ox, oy, oz = getElementPosition(interior.outside)
					local distancia2 = getDistanceBetweenPoints3D(x2, y2, z2, ox, oy, oz)
					if distancia2 <= 10 then
						outputChatBox(" - "..getPlayerName(value):gsub("_", " ")..".", thePlayer, 255, 255, 255)
						hayAlguien = true
					end
				end
				if hayAlguien == false then
					outputChatBox("No hay nadie al otro lado.", thePlayer, 255, 255, 255)
				end
			else
				outputChatBox("No estás lo suficientemente cerca de la puerta como para mirar por la mirilla.", thePlayer, 255, 0, 0)
			end
		else
			outputChatBox("No estás en un interior.", thePlayer, 255, 0, 0)
		end
	end
end
addCommandHandler("mirilla", mirillaInterior )

function asociarInteriores (thePlayer, commandName, id1, id2)
	local id1 = tonumber(id1)
	local id2 = tonumber(id2)
	if hasObjectPermissionTo( thePlayer, "command.modchat", false ) then
		if id1 and id2 then
			exports.sql:query_free("UPDATE interiors SET asociado = 1 WHERE interiorID = "..id1)
			exports.sql:query_free("UPDATE interiors SET asociado = 1 WHERE interiorID = "..id2)
			exports.sql:query_free("UPDATE interiors SET idasociado = "..id1.." WHERE interiorID = "..id2)
			exports.sql:query_free("UPDATE interiors SET idasociado = "..id2.." WHERE interiorID = "..id1)
			outputChatBox("Has asociado los interiores "..id1.." y "..id2..".", thePlayer, 0, 255, 0)
			-- TODO: evitar reinicio por una simple vinculación de interiores, esto es una chapuza.
			restartResource(getResourceFromName("interiors"))
		else
			outputChatBox("Síntaxis: /"..tostring(commandName).." [interiorID1] [interiorID2]", thePlayer, 255, 255, 0)
		end
	else
		outputChatBox("Acceso denegado.", thePlayer, 255, 0, 0)
	end
end

addCommandHandler("asociarinteriores", asociarInteriores)

function intGenerico (thePlayer, commandName, interiorID)
	local interiorID = tonumber(interiorID)
	local interior = interiors[ interiorID ]
	if hasObjectPermissionTo( thePlayer, "command.modchat", false ) then
		if interior then
			exports.sql:query_free("UPDATE interiors SET interiorType = 0 WHERE interiorID = "..interiorID)
			exports.sql:query_free("UPDATE interiors SET characterID = 0 WHERE interiorID = "..interiorID)
			outputChatBox("Has cambiado el interior con el ID "..interiorID.." al tipo 0 (generico).", thePlayer, 0, 255, 0)
			exports.GMCore:addLogMessage("intgenerico", getPlayerName(thePlayer).." ha cambiado a genérico el interior ID "..tostring(interiorID)..". Antiguo cID del titular: "..tostring(interior.characterID))
			interior.characterID = 0
			interior.type = 0
		else
			outputChatBox("Síntaxis: /intgenerico [interiorID]", thePlayer, 255, 255, 255)
			outputChatBox("Si lo has escrito bien, revisa el ID del interior.", thePlayer, 255, 255, 255)
		end
	end
end
addCommandHandler("intgenerico", intGenerico)

addCommandHandler("interioresde",
	function(player, commandName, ownerID)
		if not hasObjectPermissionTo(player, "command.modchat", false) then
			outputChatBox("No tienes permisos para usar este comando.", player, 255, 0, 0)
			return
		end

		if not ownerID then
			outputChatBox("Sintaxis: /" .. tostring(commandName) .. " [playerID TAB o characterID]", player, 255, 255, 255)
			return
		end

		local rawID = tonumber(ownerID)
		if not rawID then
			outputChatBox("El ID debe ser numerico.", player, 255, 0, 0)
			return
		end

		local cid = rawID
		local fromPlayerID = false
		local targetPlayer = nil
		for _, p in ipairs(getElementsByType("player")) do
			if tonumber(getElementData(p, "playerid")) == rawID then
				targetPlayer = p
				break
			end
		end
		if isElement(targetPlayer) then
			local resolvedCID = exports.players:getCharacterID(targetPlayer)
			if resolvedCID then
				cid = tonumber(resolvedCID) or rawID
				fromPlayerID = true
			end
		end

		local result = exports.sql:query_assoc(
			"SELECT interiorID, interiorName, interiorType, locked, outsideDimension FROM interiors WHERE characterID = "
				.. cid .. " ORDER BY interiorID ASC"
		)
		local ownerName = exports.players:getCharacterName(cid) or ("ID " .. tostring(cid))

		if not result or #result == 0 then
			outputChatBox("No se encontraron interiores para " .. ownerName .. ".", player, 255, 150, 0)
			return
		end

		if fromPlayerID then
			outputChatBox(
				"Busqueda por playerID " .. tostring(rawID) .. " -> characterID " .. tostring(cid) .. ".",
				player, 150, 200, 255
			)
		end
		outputChatBox("Interiores de " .. ownerName .. " (" .. tostring(#result) .. "):", player, 0, 255, 153)
		for _, row in ipairs(result) do
			local estado = tonumber(row.locked) == 1 and "Cerrado" or "Abierto"
			local dim = tonumber(row.outsideDimension) or 0
			outputChatBox(
				"  ID " .. tostring(row.interiorID)
					.. " | " .. tostring(row.interiorName or "Sin nombre")
					.. " | Tipo " .. tostring(row.interiorType or 0)
					.. " | " .. estado
					.. " | Dim " .. tostring(dim),
				player,
				255,
				255,
				255
			)
		end
	end,
	false
)
--

function getInteriors(source)
	local characterID = exports.players:getCharacterID(source)
	local result = exports.sql:query_assoc("SELECT * FROM interiors WHERE characterID = "..characterID)
	for key, value in ipairs (result) do
		return value
	end
end

function getInteriorType (interiorID)
	local interior = interiors[ interiorID ]
	if interior then
		return interior.type
	else
		return false
	end
end	

function getPos(interiorID)
	if interiorID then
		local interior = interiors[ interiorID ]
		if not interior or not isElement(interior.outside) then
			return false
		end
		local x, y, z = getElementPosition(interior.outside)
		local dim = getElementDimension(interior.outside)
		local int = getElementInterior(interior.outside)
		return x, y, z, dim, int
	end
end

function getInteriorsTipo(source, tipo)
	if not source or not tipo then return nil end
	local characterID = exports.players:getCharacterID(source)
	local result = exports.sql:query_assoc("SELECT * FROM interiors WHERE interiorType = "..tipo.." AND characterID = "..characterID)
	return result
end

function isTienda(interiorID)
	local tienda = false
	if interiorID then
		local sql = exports.sql:query_assoc("SELECT shopID FROM shops WHERE dimension = "..tonumber(interiorID))
		for k, v in ipairs(sql) do
			if v and v.shopID then
				tienda = true
			end
		end
	end
	return tienda
end

function getProductos(interiorID)
	if isTienda(interiorID) == true then
		local interior = interiors[ interiorID ]
		if interior then
			return interior.productos
		else
			return false
		end
	end
end

function giveProductos(interiorID, productos)
	if isTienda(interiorID) == true then
		local interior = interiors[ interiorID ]
		if interior then
			if exports.sql:query_free("UPDATE interiors SET productos = "..(productos+interior.productos).." WHERE interiorID = "..interiorID) then
				interior.productos = interior.productos+productos
				return true
			else
				return false
			end
		end
	end
end

function takeProductos(interiorID, productos)
	if isTienda(interiorID) == true then
		local interior = interiors[ interiorID ]
		if interior then
			if exports.sql:query_free("UPDATE interiors SET productos = "..(productos-interior.productos).." WHERE interiorID = "..interiorID) then
				interior.productos = interior.productos-productos
				return true
			else
				return false
			end
		end
	end
end
	
function getRecaudacion(interiorID)
	if isTienda(interiorID) == true then
		local interior = interiors[ interiorID ]
		if interior then
			return interior.recaudacion
		else
			return false
		end
	end
end

function giveRecaudacion(interiorID, cantidad)
	if isTienda(interiorID) == true then
		local interior = interiors[ interiorID ]
		if interior then
			if exports.sql:query_free("UPDATE interiors SET recaudacion = "..(cantidad+interior.recaudacion).." WHERE interiorID = "..interiorID) then
				interior.recaudacion = interior.recaudacion+cantidad
				return true
			else
				return false
			end
		end
	end
end

function takeRecaudacion(interiorID, cantidad)
	if isTienda(interiorID) == true then
		local interior = interiors[ interiorID ]
		if interior then
			if exports.sql:query_free("UPDATE interiors SET recaudacion = "..(cantidad-interior.recaudacion).." WHERE interiorID = "..interiorID) then
				interior.recaudacion = interior.recaudacion-cantidad
				return true
			else
				return false
			end
		end
	end
end
		
function actualizarRecaudacion ()
	for k, v in ipairs(exports.sql:query_assoc("SELECT interiorID, recaudacion FROM `interiors` WHERE `interiorType` = 2")) do
		local interior = interiors[ v.interiorID ]
		if interior then
			interior.recaudacion = v.recaudacion
		end
	end
end

function solicitarRecaudacion (player)
	local interiorID = getElementDimension(player)
	if interiorID == 0 then outputChatBox("No estás en un interior.", player, 255, 0, 0) return end
	local interior = interiors[ interiorID ]
	if interior then
		if exports.players:getCharacterID(player) ~= interior.characterID then outputChatBox("Este interior no es tuyo.", player, 255, 0, 0) return end
		if interior.type ~= 2 or not isTienda(interiorID) then outputChatBox("Este interior no es un local.", player, 255, 0, 0) return end
		local rec = interior.recaudacion
		if rec >= 240 then
			if exports.players:giveMoney(player, rec) and exports.sql:query_free("UPDATE interiors SET recaudacion = 0 WHERE interiorID = "..interiorID) then
				interior.recaudacion = 0
				outputChatBox("Has recogido $"..tostring(rec).." de los bots y de la recaudación diaria.", player, 0, 255, 0)
				if tonumber(rec) >= 2000 then
					local nivel = exports.GMCore:getNivel(exports.players:getCharacterID(player))
					if nivel == 4 and not exports.GMCore:isObjetivoCompletado(38, exports.players:getCharacterID(player)) then
						exports.GMCore:addObjetivo(38, exports.players:getCharacterID(player), player)
					end
				end
			end
		else
			outputChatBox("La recaudación es inferior a 240$.", player, 255, 0, 0)
		end
	end
end	
--addCommandHandler("recoger", solicitarRecaudacion)
--addCommandHandler("recaudar", solicitarRecaudacion)
-- Ojo con habilitar esto, porque un trabajador de la empresa de repartos podría comprarse a sí mismo infinitamente, y se sacaría un dineral.


function puntoReparto (player, cmd, intID)
	if hasObjectPermissionTo(player, "command.modchat", false) then
		if intID then
			local x, y, z = getElementPosition(player)
			setDropOff(tonumber(intID), x, y, z)
			outputChatBox("Has cambiado correctamente el punto de reparto del interior "..tostring(intID)..".", player, 0, 255, 0)
		else
			outputChatBox("Sintaxis: /puntoreparto [interiorID]", player, 255, 255, 255)
		end
	end
end
addCommandHandler("puntoreparto", puntoReparto)

function realizarCompra(player, interiorID, costeINT)
	local interior = interiors[ interiorID ]
	local characterID = exports.players:getCharacterID( player )
	if characterID then
		if exports.sql:query_free( "UPDATE interiors SET characterID = " .. characterID .. " WHERE interiorID = " .. interiorID ) then
			interior.characterID = characterID
			setElementData( interior.outside, "characterID", characterID )
			setElementData( interior.outside, "characterName", exports.players:getCharacterName ( characterID ) )
			removeElementData( interior.outside, "type" )
			removeElementData( interior.outside, "price" )
			exports.admin:anularLlaves(tonumber(interiorID), 2)
			if tonumber(interior.idasociado) >= 1 then
				exports.admin:anularLlaves(tonumber(interior.idasociado), 2)
				exports.items:give( player, 2, interior.idasociado, "Llaves de propiedad" )
				outputChatBox("Has recibido llaves del interior con ID "..interior.idasociado.." por estar asociado con el que has comprado.", player, 0, 255, 0)
			end
			exports.items:give( player, 2, interiorID, "Llaves de propiedad" )
			interior.blip = not interior.locked and interior.outsideDimension == 0 and createBlipEx( interior.outside, interior.inside )
			if hasObjectPermissionTo(player, 'command.vip', false) then
				outputChatBox( "Enhorabuena, has comprado " .. interior.name .. " por $" .. tostring(costeINT) .. "(25% aplicado por ser VIP)", player, 0, 255, 0 )
			else
				outputChatBox( "Enhorabuena, has comprado " .. interior.name .. " por $" .. tostring(costeINT) .. "!", player, 0, 255, 0 )
			end
			outputChatBox("Si vendes este Interior en el futuro, se te devolverá $"..tostring(costeINT*0.8)..".", player, 255, 0, 0)
			exports.factions:giveFactionPresupuesto(5, tonumber(costeINT*0.2))
			removeElementData(player, "IDCompra")
			exports.sql:query_free( "UPDATE interiors SET interiorPriceCompra = " .. tonumber(costeINT*0.8) .. " WHERE interiorID = " .. interiorID )
			interior.priceCompra = tonumber(costeINT*0.8)
			local nivel = exports.GMCore:getNivel(exports.players:getCharacterID(player))
			if interior.type == 1 and nivel == 3 and not exports.GMCore:isObjetivoCompletado(21, exports.players:getCharacterID(player)) then
				exports.GMCore:addObjetivo(21, exports.players:getCharacterID(player), player)
			end
			if interior.type == 2 and costeINT >= 60000 then -- Negocio
				if nivel == 4 and not exports.GMCore:isObjetivoCompletado(37, exports.players:getCharacterID(player)) then
					exports.GMCore:addObjetivo(37, exports.players:getCharacterID(player), player)
				end
			end
		else
			outputChatBox( "Se ha producido un error grave. Avisa a un Desarrollador.", player, 255, 0, 0 )
			exports.players:giveMoney( player, costeINT )
			removeElementData(player, "IDCompra")
		end
	end
end

function ejecutarCompra (player, cmd, tipo)
	if player and tipo then
		local nivel = exports.GMCore:getNivel(exports.players:getCharacterID(player))
		if nivel < 3 then 
			if tipo == 1 or tipo == 2 then
			outputChatBox("No puedes comprar este interior hasta que no tengas el nivel 3. Usa /objetivos.", player, 255, 0, 0) 
			return
			end
		end
		if not getElementData(player, "IDCompra") then outputChatBox("No estás comprando un Interior.", player, 255, 0, 0) return end
		local idInt = getElementData(player, "IDCompra")
		local sql = exports.sql:query_assoc_single("SELECT * FROM interiors WHERE interiorID = "..tostring(idInt))
		if sql then
			if sql.characterID and tonumber(sql.characterID) == 0 then
				local costeINT = 0
				if hasObjectPermissionTo(player, 'command.vip', false) then
					costeINT = sql.interiorPrice*0.75
				else
					costeINT = sql.interiorPrice
				end
				if tonumber(tipo) == 1 then -- Compra en efectivo
					if exports.players:takeMoney( player, costeINT ) then
						-- DERIVACIÓN AL SISTEMA DE INTERIORES
						realizarCompra(player, tonumber(idInt), tonumber(costeINT))
					else
						outputChatBox("No tienes dinero suficiente para comprar el Interior.", player, 255, 0, 0)
					end
				elseif tonumber(tipo) == 2 then -- Compra mediante Hipoteca
					if sql.interiorType == 1 then
						local prestamo = math.floor(costeINT*0.7)
						local cuota = math.floor(prestamo*0.004)
						local ncuota = math.floor(prestamo/cuota)
						local entrada = math.floor(costeINT*0.3)
						if exports.GMCore:crearPrestamo(player, tonumber(prestamo), 2, tonumber(idInt), tonumber(cuota), tonumber(entrada)) then -- Solicitud PRESTAMO
							-- DERIVACIÓN AL SISTEMA DE INTERIORES
							realizarCompra(player, tonumber(idInt), tonumber(costeINT))
						else
							outputChatBox("Puedes continuar la compra en efectivo con /comprar 1", player, 255, 255, 255)
						end
					else
						outputChatBox("Este Interior no admite la compra mediante Hipoteca.", player, 255, 0, 0)
					end
				else
					outputChatBox("Sintaxis: /comprarint [1 para pagar en efectivo, 2 para pedir un préstamo]", player, 255, 255, 255)
				end
			else
				outputChatBox("¡Ups! Este Interior acaba de ser vendido.", player, 255, 0, 0)
				removeElementData(player, "IDCompra")
			end
		else
			outputChatBox("¡Ups! Este Interior no existe.", player, 255, 0, 0)
			removeElementData(player, "IDCompra")
		end
	else
		outputChatBox("Sintaxis: /comprarint [1 para pagar en efectivo, 2 para pedir un préstamo]", player, 255, 255, 255)
	end
end
addCommandHandler("comprarint", ejecutarCompra)
 
local SYNC_RADIUS = 20
local SYNC_RADIUS_SQ = SYNC_RADIUS * SYNC_RADIUS
local SYNC_INTERVAL_MS = 500
local SYNC_PLAYERS_PER_TICK = 6
local GRID_CELL = 50
local GRID_REACH = math.ceil( SYNC_RADIUS / GRID_CELL )
local colshapesByRealm = {}
local playerNearbySent = {}
local lastSyncRequest = {}
local lastDesbugInt = {}
local playerLastSyncPos = {}
local syncPlayerCursor = 1
local syncPlayerList = {}

local function realmKey(interior, dimension)
	return interior .. ":" .. dimension
end

local function gridKey(gx, gy)
	return gx .. "," .. gy
end

local function rebuildColshapeIndex()
	colshapesByRealm = {}
	for _, element in ipairs(getElementsByType("colshape", resourceRoot)) do
		if isElement(element) then
			local interior = getElementInterior(element)
			local dimension = getElementDimension(element)
			local key = realmKey(interior, dimension)
			if not colshapesByRealm[key] then
				colshapesByRealm[key] = { grid = {} }
			end
			local x, y, z = getElementPosition(element)
			local entry = {
				element = element,
				x = x,
				y = y,
				z = z,
			}
			local gx = math.floor(x / GRID_CELL)
			local gy = math.floor(y / GRID_CELL)
			local bucketKey = gridKey(gx, gy)
			local bucket = colshapesByRealm[key].grid[bucketKey]
			if not bucket then
				colshapesByRealm[key].grid[bucketKey] = { entry }
			else
				bucket[#bucket + 1] = entry
			end
		end
	end
	colshapeIndexDirty = false
end

local function listsEqual(a, b)
	if not a or not b or #a ~= #b then
		return false
	end
	for i = 1, #a do
		if a[i] ~= b[i] then
			return false
		end
	end
	return true
end

local function appendRoofCols(elementsToSend, x, y, z, dimension, interior)
	local resRoof1042 = getResourceFromName("acceso_interior_1042")
	if resRoof1042 and getResourceState(resRoof1042) == "running" then
		local okExtra, extra = pcall(function()
			return exports.acceso_interior_1042:getNearbyRoofColsForPickup(x, y, z, dimension, interior)
		end)
		if okExtra and type(extra) == "table" then
			for _, col in ipairs(extra) do
				if isElement(col) then
					elementsToSend[#elementsToSend + 1] = col
				end
			end
		end
	end
end

local function appendNearbyFromBucket(nearby, bucket, px, py, pz)
	if not bucket then
		return
	end
	for i = 1, #bucket do
		local entry = bucket[i]
		if isElement(entry.element) then
			local dx = entry.x - px
			local dy = entry.y - py
			local dz = entry.z - pz
			if dx * dx + dy * dy + dz * dz <= SYNC_RADIUS_SQ then
				nearby[#nearby + 1] = entry.element
			end
		end
	end
end

local function getNearbyColshapesForPlayer(player)
	local px, py, pz = getElementPosition(player)
	local interior = getElementInterior(player)
	local dimension = getElementDimension(player)
	local realm = colshapesByRealm[realmKey(interior, dimension)]
	local nearby = {}

	if realm and realm.grid then
		local pgx = math.floor(px / GRID_CELL)
		local pgy = math.floor(py / GRID_CELL)
		for gx = pgx - GRID_REACH, pgx + GRID_REACH do
			for gy = pgy - GRID_REACH, pgy + GRID_REACH do
				appendNearbyFromBucket(nearby, realm.grid[gridKey(gx, gy)], px, py, pz)
			end
		end
	end

	appendRoofCols(nearby, px, py, pz, dimension, interior)
	return nearby
end

local function refreshSyncPlayerList()
	syncPlayerList = getElementsByType("player")
	if syncPlayerCursor > #syncPlayerList then
		syncPlayerCursor = 1
	end
end

local function syncPlayerInts(player, force)
	if not isElement(player) then
		return
	end

	local px, py, pz = getElementPosition(player)
	local interior = getElementInterior(player)
	local dimension = getElementDimension(player)
	local lastPos = playerLastSyncPos[player]

	if not force and lastPos then
		local dx = px - lastPos.x
		local dy = py - lastPos.y
		local dz = pz - lastPos.z
		if interior == lastPos.interior and dimension == lastPos.dimension and (dx * dx + dy * dy + dz * dz) < 4 then
			return
		end
	end

	local nearby = getNearbyColshapesForPlayer(player)
	local last = playerNearbySent[player]

	if listsEqual(nearby, last) then
		playerLastSyncPos[player] = { x = px, y = py, z = pz, interior = interior, dimension = dimension }
		return
	end

	playerNearbySent[player] = nearby
	playerLastSyncPos[player] = { x = px, y = py, z = pz, interior = interior, dimension = dimension }
	triggerClientEvent(player, "onSendTablePickupInts", player, nearby)
end

local function createTableAndSendInts()
	if colshapeIndexDirty then
		rebuildColshapeIndex()
	end

	if #syncPlayerList == 0 then
		refreshSyncPlayerList()
	end

	local processed = 0
	while processed < SYNC_PLAYERS_PER_TICK and #syncPlayerList > 0 do
		if syncPlayerCursor > #syncPlayerList then
			syncPlayerCursor = 1
		end
		local player = syncPlayerList[syncPlayerCursor]
		syncPlayerCursor = syncPlayerCursor + 1
		if isElement(player) then
			syncPlayerInts(player)
		end
		processed = processed + 1
	end

	if syncPlayerCursor > #syncPlayerList then
		refreshSyncPlayerList()
	end
end

setTimer(createTableAndSendInts, 2000, 1)

setTimer(createTableAndSendInts, SYNC_INTERVAL_MS, 0)

addEvent("interiors:requestSync", true)
addEventHandler("interiors:requestSync", root, function()
	if not client or client ~= source or not isElement(client) then
		return
	end
	local now = getTickCount()
	if lastSyncRequest[client] and now - lastSyncRequest[client] < 750 then
		return
	end
	lastSyncRequest[client] = now
	playerNearbySent[client] = nil
	playerLastSyncPos[client] = nil
	syncPlayerInts(client, true)
end)

addEventHandler("onPlayerJoin", root, function()
	playerNearbySent[source] = nil
	playerLastSyncPos[source] = nil
	refreshSyncPlayerList()
	setTimer(function(player)
		if isElement(player) then
			syncPlayerInts(player, true)
		end
	end, 1500, 1, source)
end)

addEventHandler("onPlayerQuit", root, function()
	playerNearbySent[source] = nil
	playerLastSyncPos[source] = nil
	lastSyncRequest[source] = nil
	lastDesbugInt[source] = nil
	refreshSyncPlayerList()
end)

addEventHandler("onElementInteriorChange", root, function()
	if getElementType(source) == "player" then
		playerNearbySent[source] = nil
		playerLastSyncPos[source] = nil
		syncPlayerInts(source, true)
	end
end)

addEventHandler("onElementDimensionChange", root, function()
	if getElementType(source) == "player" then
		playerNearbySent[source] = nil
		playerLastSyncPos[source] = nil
		syncPlayerInts(source, true)
	end
end)

function isInteriorAlquiler(interiorID)
	local interior = interiors[ interiorID ]
	if interior then
		if interior.type == 3 then
			return true
		else
			return false
		end
	end
end

function desbugAlCaer ()
	if not client or client ~= source then
		return
	end
	local now = getTickCount()
	if lastDesbugInt[client] and now - lastDesbugInt[client] < 2500 then
		return
	end
	local interiorID = getElementDimension(client)
	if not interiorID or interiorID <= 0 then
		return
	end
	local interior = interiors[interiorID]
	if not interior or not isElement(interior.inside) then
		return
	end
	lastDesbugInt[client] = now
	local x, y, z = getElementPosition(interior.inside)
	setElementPosition(client, x, y, z)
	setElementInterior(client, getElementInterior(interior.inside))
	setCameraInterior(client, getElementInterior(interior.inside))
	outputChatBox("Has sido desbugeado automáticamente.", client, 0, 255, 0)
end
addEvent("onDesbugAlCaerINT", true)
addEventHandler("onDesbugAlCaerINT", getRootElement(), desbugAlCaer)

function getInteriorPositions()
	return interiorPositions
end

-- function reparacionInterioresID(player)
	-- if player then
		-- local sqlC = exports.sql:query_assoc("SELECT interiorID FROM interiors ORDER BY interiorID ASC")
		-- local intIDActual = 1 -- Empezaremos en el 1.
		-- for k, sql in ipairs(sqlC) do
			-- if tonumber(sql.interiorID) then
				-- exports.sql:query_free("UPDATE `armas_suelo` SET `dimension` = '"..tostring(intIDActual).."' WHERE `dimension` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `banks` SET `dimension` = '"..tostring(intIDActual).."' WHERE `dimension` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `characters` SET `dimension` = '"..tostring(intIDActual).."' WHERE `dimension` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `items` SET `value` = '"..tostring(intIDActual).."' WHERE `item` = '2' AND `value` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `items_mochilas` SET `value` = '"..tostring(intIDActual).."' WHERE `item` = '2' AND `value` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `items_muebles` SET `value` = '"..tostring(intIDActual).."' WHERE `item` = '2' AND `value` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `maleteros` SET `value` = '"..tostring(intIDActual).."' WHERE `item` = '2' AND `value` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `mochilas_suelo` SET `dimension` = '"..tostring(intIDActual).."' WHERE `dimension` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `muebles` SET `dimension` = '"..tostring(intIDActual).."' WHERE `dimension` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `prestamos` SET `objetoID` = '"..tostring(intIDActual).."' WHERE `tipo` = '2' AND `objetoID` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `shops` SET `dimension` = '"..tostring(intIDActual).."' WHERE `dimension` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `vehicles` SET `dimension` = '"..tostring(intIDActual).."' WHERE `dimension` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `vehicles` SET `respawnDimension` = '"..tostring(intIDActual).."' WHERE `respawnDimension` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `interiors` SET `outsideDimension` = '"..tostring(intIDActual).."' WHERE `outsideDimension` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `interiors` SET `insideDimension` = '"..tostring(intIDActual).."' WHERE `insideDimension` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `interiors` SET `idasociado` = '"..tostring(intIDActual).."' WHERE `idasociado` = "..tostring(sql.interiorID))
				-- exports.sql:query_free("UPDATE `interiors` SET `interiorID` = '"..tostring(intIDActual).."' WHERE `interiorID` = "..tostring(sql.interiorID))
				-- exports.GMCore:addLogMessage("recolocacion-ints", "Viejo ID: "..tostring(sql.interiorID).. " - Nuevo ID: "..tostring(intIDActual))
				-- intIDActual = intIDActual+1
			-- end
		-- end
		-- outputChatBox("Se han reparado correctamente "..tostring(intIDActual).. " interiores.", player, 0, 255, 0)
	-- end
-- end
-- addCommandHandler("fixints", reparacionInterioresID)
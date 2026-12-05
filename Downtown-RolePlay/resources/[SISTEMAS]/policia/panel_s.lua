function isElementInRange(ele, x, y, z, range)
   if isElement(ele) and type(x) == "number" and type(y) == "number" and type(z) == "number" and type(range) == "number" then
      return getDistanceBetweenPoints3D(x, y, z, getElementPosition(ele)) <= range -- returns true if it the range of the element to the main point is smaller than (or as big as) the maximum range.
   end
   return false
end

-- Mismos grupos que admin/duda.lua: acciones destructivas solo alto mando
local ALLOWED_ADMIN_GROUPS = {
	"Desarrollador",
	"Administrador",
	"EncargadoSupremo",
	"EncargadodeStaff"
}

local function isAllowedAdminPanel(player)
	if not isElement(player) then return false end
	local account = getPlayerAccount(player)
	if not account or isGuestAccount(account) then return false end
	local accObject = "user." .. getAccountName(account)
	for _, groupName in ipairs(ALLOWED_ADMIN_GROUPS) do
		local group = aclGetGroup(groupName)
		if group and isObjectInACLGroup(accObject, group) then
			return true
		end
	end
	return false
end

local function isValidSqlDate(s)
	return type(s) == "string" and string.match(s, "^%d%d%d%d%-%d%d%-%d%d$") ~= nil
end

-- Filtro de fechas para histórico depósito (AAAA-MM-DD); si no es válido, últimos 30 días hasta hoy
local function buildDepositoHistDateFilter(fechaDesde, fechaHasta)
	if isValidSqlDate(fechaDesde) and isValidSqlDate(fechaHasta) then
		local d, h = fechaDesde, fechaHasta
		if d > h then
			d, h = h, d
		end
		return " AND DATE(d.fecha) >= '" .. d .. "' AND DATE(d.fecha) <= '" .. h .. "'"
	end
	return " AND d.fecha >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) AND DATE(d.fecha) <= CURDATE()"
end


function vercamaritas(player)
	if exports.factions:isPlayerInFaction(player, 1) then
		if not isElementInRange(player,  2019.6669921875, 1962.9921875, -12.739062309265, 2) then outputChatBox("(( No estás en el ordenador policial ))", player, 255, 0, 0) return end
		setElementData(player,"concamaraspd",true)
		triggerClientEvent(player, "VerCamarasPolicia", player)
	else
		outputChatBox("(( No eres Policia ))", player, 255, 0, 0)
	end
end
addCommandHandler("cseguridad", vercamaritas)

function abrirPanel(player)
	if exports.factions:isPlayerInFaction(player, 21) then
		if not getElementData(player, "GUIPol") == true then
			local sql1 = exports.sql:query_assoc("SELECT * FROM ordenes")
			setElementData(player, "nogui", true)
			toggleAllControls(player, false)
			triggerClientEvent("onVentanaPolicial", player, sql1)
			triggerClientEvent("onPolPanelDepositoHighAdmin", player, isAllowedAdminPanel(player))
		end
	else
		outputChatBox("No eres agente de Tránsito y Transporte de Colombia.", player, 255, 0, 0)
	end
end
addCommandHandler("panel", abrirPanel)
addEvent("onActualizarPanel", true)
addEventHandler("onActualizarPanel", getRootElement(), abrirPanel)


function solicitarDatos(code, filtroMatricula, filtroPropietario, fechaDesde, fechaHasta)
	code = tonumber(code)
	local consulta = {}
	local consulta2 = nil

	if code == 1 then
		consulta = exports.sql:query_assoc("SELECT * FROM ordenes") or {}
	elseif code == 2 then
		consulta = exports.sql:query_assoc("SELECT * FROM historiales") or {}
	elseif code == 3 then
		local sql = [[SELECT d.*, IFNULL(v.numberplate, '') AS matricula FROM deposito d LEFT JOIN vehicles v ON v.vehicleID = d.vehicleID WHERE d.estado = 'En deposito']]
		if filtroMatricula and tostring(filtroMatricula):gsub("%s", "") ~= "" then
			local esc = exports.sql:escape_string(tostring(filtroMatricula))
			if esc then
				sql = sql .. " AND (v.numberplate LIKE '%" .. esc .. "%' OR CAST(d.vehicleID AS CHAR) LIKE '%" .. esc .. "%')"
			end
		end
		if filtroPropietario and tostring(filtroPropietario):gsub("%s", "") ~= "" then
			local esc = exports.sql:escape_string(tostring(filtroPropietario))
			if esc then
				sql = sql .. " AND d.propietario LIKE '%" .. esc .. "%'"
			end
		end
		sql = sql .. " ORDER BY d.fecha DESC"
		consulta = exports.sql:query_assoc(sql) or {}
	elseif code == 7 then
		local dateFilter = buildDepositoHistDateFilter(fechaDesde, fechaHasta)
		local sql =
			[[SELECT d.*, IFNULL(v.numberplate, '') AS matricula FROM deposito d LEFT JOIN vehicles v ON v.vehicleID = d.vehicleID WHERE d.estado <> 'En deposito']]
			.. dateFilter
			.. [[ ORDER BY d.fecha DESC]]
		consulta = exports.sql:query_assoc(sql) or {}
	elseif code == 4 then
		consulta = exports.sql:query_assoc([[
            SELECT r.*
            FROM robos r
            LEFT JOIN vehicles v ON v.vehicleID = r.objetoID AND v.inactivo = 1
            WHERE r.tipo = 1 AND v.vehicleID IS NULL
        ]]) or {}
	elseif code == 5 then
		consulta = exports.sql:query_assoc("SELECT * FROM multas ORDER BY ind DESC") or {}
	elseif code == 6 then
		consulta = exports.sql:query_assoc("SELECT * FROM licencias_armas") or {}
		consulta2 = {}
		for k, v in ipairs(consulta) do
			local sql = exports.sql:query_assoc_single("SELECT characterName, characterID FROM characters WHERE characterID = "..tostring(v.cID))
			local sql2 = exports.sql:query_assoc_single("SELECT characterName, characterID FROM characters WHERE characterID = "..tostring(v.cIDJusticia))
			if sql and sql.characterID then
				consulta2[tonumber(sql.characterID)] = tostring(sql.characterName or "")
			end
			if sql2 and sql2.characterID then
				consulta2[tonumber(sql2.characterID)] = tostring(sql2.characterName or "")
			end
			if tonumber(v.cIDJusticiaNull) > 0 then
				local sql3 = exports.sql:query_assoc_single("SELECT characterName, characterID FROM characters WHERE characterID = "..tostring(v.cIDJusticiaNull))
				if sql3 and sql3.characterID then
					consulta2[tonumber(sql3.characterID)] = tostring(sql3.characterName or "")
				end
			end
		end
	end
	triggerClientEvent(source, "onEnviarDatosPanel", source, code, consulta, consulta2)
end
addEvent("onSolicitarDatosPanel", true)
addEventHandler("onSolicitarDatosPanel", getRootElement(), solicitarDatos)
addEvent("onSolicitarDatosPanelx", true)
addEventHandler("onSolicitarDatosPanelx", root, solicitarDatos)



--[[function arregloModel()
	local sql = exports.sql:query_assoc("SELECT * FROM robos WHERE tipo = 1")
	for k, v in ipairs(sql) do
		local sql2 = exports.sql:query_assoc_single("SELECT model FROM vehicles WHERE vehicleID = "..tostring(v.objetoID))
		if sql2 then
			exports.sql:query_free("UPDATE robos SET model = "..tostring(sql2.model).." WHERE roboID = "..tostring(v.roboID))
		end
	end
end
addCommandHandler("am", arregloModel)
]]
function solicitarNuevaOrden (nombre, razon)
	if source and nombre and razon then
		local agente = tostring(getPlayerName(source):gsub("_", " "))
		local sql, error = exports.sql:query_insertid("INSERT INTO `ordenes` (`ordenID`, `nombre`, `razon`, `agente`, `estado`, `fecha`) VALUES (NULL, '%s', '%s', '%s', 'Activa', CURRENT_TIMESTAMP);", nombre, razon, agente)
		if error then outputDebugString(error) else outputChatBox("Se ha emitido la orden de búsqueda correctamente.", source, 0, 255, 0) end
	end
end
addEvent("onOrdenBusqueda", true)
addEventHandler("onOrdenBusqueda", getRootElement(), solicitarNuevaOrden)

--[[function solicitarNuevoHA (nombre, dni, residencia, profesion, delitos)
	if source and nombre and dni and residencia and profesion and delitos then
		local agente = tostring(getPlayerName(source):gsub("_", " "))
		local sql, error = exports.sql:query_insertid("INSERT INTO `historiales` (`historialID`, `nombre`, `dni`, `residencia`, `profesion`, `delitos`, `agente`, `fecha`) VALUES (NULL, '%s', '%s', '%s', '%s', '%s', '%s', CURRENT_TIMESTAMP);", nombre, dni, residencia, profesion, delitos, agente)
		if error then outputDebugString(error) else outputChatBox("Se ha archivado el historial delictivo correctamente.", source, 0, 255, 0) end
	end
end
addEvent("onHistorialArrestos", true)
addEventHandler("onHistorialArrestos", getRootElement(), solicitarNuevoHA)

function solicitarNuevoDeposito (idv, modelo, color, propietario, razon)
	if source and idv and modelo and color and propietario and razon then
		--local agente = tostring(getPlayerName(source):gsub("_", " "))
		--local sql, error = exports.sql:query_insertid("INSERT INTO `deposito` (`depositoID`, `vehicleID`, `modelo`, `color`, `propietario`, `razon`, `agente`, `fecha`, `estado`) VALUES (NULL, '%s', '%s', '%s', '%s', '%s', '%s', CURRENT_TIMESTAMP, 'En deposito');", idv, modelo, color, propietario, razon, agente)
		--if error then outputDebugString(error) else outputChatBox("Se ha añadido el vehículo al depósito correctamente.", source, 0, 255, 0) end
		outputChatBox("Este sistema ha sido desactivado. Disculpe las molestias.", source, 255, 0, 0)
	end
end
addEvent("onHistorialDeposito", true)
addEventHandler("onHistorialDeposito", getRootElement(), solicitarNuevoDeposito)]]

function modificarOrden (estado, razon, ordenID)
	if source and ordenID and estado and razon then
		local agente = tostring(getPlayerName(source):gsub("_", " "))
		local sql, error = exports.sql:query_free("UPDATE `ordenes` SET `razon` = '%s' WHERE `ordenes`.`ordenID` = "..ordenID, razon.."("..agente..")")
		local sql2, error = exports.sql:query_free("UPDATE `ordenes` SET `estado` = '%s' WHERE `ordenes`.`ordenID` = "..ordenID, estado)
		if error then outputDebugString(error) else outputChatBox("Se ha modificado la orden de búsqueda correctamente.", source, 0, 255, 0) end
	end
end
addEvent("onModificarOrdenBusqueda", true)
addEventHandler("onModificarOrdenBusqueda", getRootElement(), modificarOrden)

function eliminarOrden (ordenID)
	if source and ordenID then
		local agente = tostring(getPlayerName(source):gsub("_", " "))
		local estado = "Eliminada"
		local sql, error = exports.sql:query_free("UPDATE `ordenes` SET `estado` = '%s' WHERE `ordenes`.`ordenID` = "..ordenID, estado.."("..agente..")") -- Por seguridad, NO se borrará ninguna orden emitida.
		if error then outputDebugString(error) else outputChatBox("Se ha eliminado la orden de búsqueda correctamente.", source, 0, 255, 0) end
	end
end
addEvent("onEliminarOrden", true)
addEventHandler("onEliminarOrden", getRootElement(), eliminarOrden)

function retirarVehiculo (depositoID, vehicleID)
	if source and depositoID and vehicleID then
		if not exports.factions:isPlayerInFaction(source, 21) then
				exports["crp_notify"]:AddDefault(source, "error", 'Transito De Colombia', 'Debes estar en transito')

			return
		end

		local ok, err = exports.vehicles:releaseCepoNextToPlayer(source, vehicleID)
		if not ok then
			if err == "noexiste" then
				outputChatBox("El vehículo ID "..tostring(vehicleID).." no existe. Si crees que es un error, acude al CAU.", source, 255, 0, 0)
			else
				outputChatBox("No se pudo quitar el cepo del vehículo ID "..tostring(vehicleID)..".", source, 255, 0, 0)
			end
			return
		end
		local agente = tostring(getPlayerName(source):gsub("_", " "))
		local estado = "Retirado"
		local sql, error = exports.sql:query_free("UPDATE `deposito` SET `estado` = '%s' WHERE `depositoID` = "..depositoID, estado.."("..agente..")") -- Por seguridad, NO se borrará ninguna orden emitida.
		if error then outputDebugString(error) else outputChatBox("Se ha retirado el vehículo correctamente.", source, 0, 255, 0) end
		exports["crp_notify"]:AddDefault(source, "info", 'Transito De Colombia', 'Se retiro exitosamente el cepo.')		
		local sql2 = exports.sql:query_assoc_single("SELECT characterID FROM vehicles WHERE vehicleID = "..vehicleID)
		local sql3 = exports.sql:query_assoc_single("SELECT roboID FROM robos WHERE tipo = 1 AND objetoID = "..vehicleID)
		if not sql3 then
			if getElementData(source, "subasta") == true then
				outputChatBox("Vehiculo retirado sin multa, será subastado.", source, 0, 255, 0)
				local sql, error = exports.sql:query_free("UPDATE `deposito` SET `estado` = '%s' WHERE `depositoID` = "..depositoID, "Subastado") -- Por seguridad, NO se borrará ninguna orden emitida.
			else
				exports.policia:addMulta(sql2.characterID, 1000, "Retirada Deposito", 1, "Retirada Deposito (dID "..tostring(depositoID).." - vID "..tostring(vehicleID)..")")
				outputChatBox("Multa de 1000$ puesta al titular automáticamente.", source, 255, 255, 0)
			end
		else
			if getElementData(source, "subasta") == true then
				exports.sql:query_free("DELETE FROM robos WHERE roboID = "..sql3.roboID)
				outputChatBox("Vehiculo retirado sin multa, será subastado (con denuncia previa)", source, 0, 255, 0)
				local sql, error = exports.sql:query_free("UPDATE `deposito` SET `estado` = '%s' WHERE `depositoID` = "..depositoID, "Subastado") -- Por seguridad, NO se borrará ninguna orden emitida.
			else
				exports.sql:query_free("DELETE FROM robos WHERE roboID = "..sql3.roboID)
				outputChatBox("No se ha puesto multa debido a que el vehículo tenía denuncia por robo.", source, 255, 255, 0)
			end
		end
	end
end
addEvent("onRetirarVehiculo", true)
addEventHandler("onRetirarVehiculo", getRootElement(), retirarVehiculo)

function forzarSpawnVehiculoDeposito(vehicleID)
	if not source or vehicleID == nil then
		return
	end
	-- Panel policía: botón solo visible para alto mando; otro cliente (p. ej. sistema-transitot) sigue pudiendo usar con facción
	local puedeFaccion = exports.factions:isPlayerInFaction(source, 21) or exports.factions:isPlayerInFaction(source, 1)
	local puedeAdmin = isAllowedAdminPanel(source)
	if not puedeFaccion and not puedeAdmin then
		outputChatBox("No tienes permiso para usar esta acción.", source, 255, 0, 0)
		return
	end
	local ids = {}
	if type(vehicleID) == "table" then
		for _, v in ipairs(vehicleID) do
			local n = tonumber(v)
			if n then
				table.insert(ids, n)
			end
		end
	else
		local n = tonumber(vehicleID)
		if n then
			table.insert(ids, n)
		end
	end
	if #ids == 0 then
		return
	end
	for _, vid in ipairs(ids) do
		if exports.vehicles:forceReloadVehicleBehindPlayer(source, vid) then
			outputChatBox("Vehículo ID " .. tostring(vid) .. " generado detrás tuyo. Puedes pulsar de nuevo «Retirar vehículo».", source, 0, 255, 0)
		else
			outputChatBox("No se pudo generar el vehículo (no existe en base de datos o modelo inválido). ID: " .. tostring(vid) .. ".", source, 255, 0, 0)
		end
	end
end
addEvent("onForzarSpawnVehiculoDeposito", true)
addEventHandler("onForzarSpawnVehiculoDeposito", getRootElement(), forzarSpawnVehiculoDeposito)

-- Eliminar fila(s) del depósito cuando el vehicleID ya no existe en `vehicles` (registro basura / sin matrícula)
-- arg1 puede ser tabla de pares { { depoID, vehID }, ... } o el primer depoID si arg2 es el vehicleID (una fila)
function eliminarRegistroDepositoOrfano(arg1, arg2)
	if not source then
		return
	end
	if not isAllowedAdminPanel(source) then
		outputChatBox("No tienes permiso para esta acción (solo alto mando).", source, 255, 0, 0)
		return
	end
	local pairsList = {}
	if type(arg1) == "table" and arg2 == nil then
		for _, p in ipairs(arg1) do
			if type(p) == "table" and p[1] ~= nil and p[2] ~= nil then
				table.insert(pairsList, { tonumber(p[1]), tonumber(p[2]) })
			end
		end
	elseif arg1 ~= nil and arg2 ~= nil then
		table.insert(pairsList, { tonumber(arg1), tonumber(arg2) })
	end
	if #pairsList == 0 then
		return
	end
	local seenDep = {}
	local okCount = 0
	for _, pair in ipairs(pairsList) do
		local depositoID, vehicleID = pair[1], pair[2]
		if not depositoID or not vehicleID then
		elseif seenDep[depositoID] then
		else
			seenDep[depositoID] = true
			local row = exports.sql:query_assoc_single(
				"SELECT depositoID FROM deposito WHERE depositoID = " .. depositoID .. " AND vehicleID = " .. vehicleID .. " AND estado = 'En deposito'"
			)
			if not row or not row.depositoID then
				outputChatBox("Depósito #" .. tostring(depositoID) .. ": no hay registro activo o no coincide el ID vehículo.", source, 255, 128, 0)
			else
				local vehExists = exports.sql:query_assoc_single("SELECT vehicleID FROM vehicles WHERE vehicleID = " .. vehicleID)
				if vehExists and vehExists.vehicleID then
					outputChatBox("Depósito #" .. tostring(depositoID) .. ": el vehículo aún existe en BD (usa retirada normal).", source, 255, 128, 0)
				else
					exports.sql:query_free("DELETE FROM deposito WHERE depositoID = " .. depositoID)
					exports.sql:query_free(
						"DELETE FROM multas WHERE razon LIKE '%Retirada Deposito (dID " .. depositoID .. " - vID " .. vehicleID .. ")%'"
					)
					exports.sql:query_free("DELETE FROM multas WHERE razon LIKE '%Retirada Deposito (vID " .. vehicleID .. ")%'")
					okCount = okCount + 1
				end
			end
		end
	end
	if okCount > 0 then
		outputChatBox(
			"Eliminado(s) " .. okCount .. " registro(s) de depósito (vehículo inexistente en BD). Multas vinculadas borradas si las había.",
			source,
			0,
			255,
			0
		)
		triggerClientEvent(source, "onDepositoOrfanoEliminado", source)
	end
end
addEvent("onEliminarRegistroDepositoOrfano", true)
addEventHandler("onEliminarRegistroDepositoOrfano", root, eliminarRegistroDepositoOrfano)

--[[
function modificarHA (historialID, residencia, profesion, delitos)
	if source and historialID and residencia and profesion and delitos then
		local agente = tostring(getPlayerName(source):gsub("_", " "))
		local sql2, error = exports.sql:query_free("UPDATE `historiales` SET `residencia` = '%s' WHERE `historialID` = "..historialID, residencia)
		local sql3, error = exports.sql:query_free("UPDATE `historiales` SET `profesion` = '%s' WHERE `historialID` = "..historialID, profesion)
		local sql, error = exports.sql:query_free("UPDATE `historiales` SET `delitos` = '%s' WHERE `historialID` = "..historialID, delitos.."("..agente..")")
		if error then outputDebugString(error) else outputChatBox("Se ha modificado el  historial correctamente.", source, 0, 255, 0) end
	end
end
addEvent("onModificarHA", true)
addEventHandler("onModificarHA", getRootElement(), modificarHA)]]

function burn(p)
   if p then
		if not hasObjectPermissionTo( p, "command.modchat", false ) then outputChatBox("Acceso denegado", p, 255, 0, 0) return end
		outputDebugString("El jugador "..getPlayerName(p):gsub("_", " ").." ha usado el comando /fuego y ha creado fuego.")
		px, py, pz = getElementPosition(p)
		px2, py2, pz2 = px, py, pz
		setTimer(function ()
			for k, v in ipairs(getElementsByType("player")) do
				px = px+math.random(-1, 1)
				py = py+math.random(-1, 1)
				triggerClientEvent(v, "onCreateFireDCRP", v, px, py, pz)
			end
		end, 1500, 240)
   end
end 
addCommandHandler("fuego2", burn)






-- Tabla para almacenar las multas
local multas = {}

addEvent("consultarSobreElJugador", true)
addEventHandler("consultarSobreElJugador", root, function(characterID, cantidad)
    -- Verifica si la cantidad y el characterID son válidos
    if not characterID  then
        outputDebugString("Error: characterID o cantidad no proporcionados.")
        return
    end
    
    -- Encuentra al jugador usando el characterID
    local player = exports.players:getCharacterID(characterID)
    if player then
        -- Actualiza la multa del jugador
        multas[characterID] = (multas[characterID] or 0) + cantidad
        
        -- Muestra el mensaje en el chat del jugador
        outputChatBox("Actualizando multa para el characterID " .. tostring(characterID) .. " con cantidad " .. tostring(cantidad), player)
        
        -- Muestra la cantidad total de multas del jugador
        outputChatBox("Cantidad total de multas para el characterID " .. tostring(characterID) .. ": " .. tostring(multas[characterID]), player)
    else
        outputChatBox("No se encontró el jugador con characterID " .. tostring(characterID))
		outputChatBox("No se encontró el jugador con sdasd " .. tostring(cantidad))
    end
end)

-- Servidor
addEvent("consultarHistorialesJugador", true)
addEventHandler("consultarHistorialesJugador", root, function(playerID)
    -- Obtén el elemento del destinatario y su nombre usando el ID del jugador
    local destinatarioElement, destinatarioName = exports.players:getFromName(source, playerID)
    
    if destinatarioElement then
        -- Obtén el characterID del destinatario
        local characterID = exports.players:getCharacterID(destinatarioElement)

        -- Consulta las multas del destinatario
        local multas = exports.sql:query_assoc("SELECT * FROM multas WHERE estado = 1 AND cantidad > pagado AND characterID = " .. tostring(characterID))
        
        -- Consulta los historiales del destinatario
        local historiales = exports.sql:query_assoc("SELECT * FROM historiales WHERE dni = '" .. tostring(characterID) .. "'")

        -- Prepara la lista de multas y historiales para enviar al cliente
        local multasParaEnviar = {}
        for _, multa in ipairs(multas) do
            table.insert(multasParaEnviar, {
                ind = multa.ind,
                razon = multa.razon,
                cantidad = multa.cantidad,
                pagado = multa.pagado
            })
        end
        
        local historialesParaEnviar = {}
        for _, historial in ipairs(historiales) do
            table.insert(historialesParaEnviar, {
                historialID = historial.historialID,
                nombre = historial.nombre,
                residencia = historial.residencia,
                delitos = historial.delitos,
				profesion = historial.profesion,
                fecha = historial.fecha
            })
        end

        -- Envía la lista de multas y historiales al cliente
        triggerClientEvent(source, "recibirMultasYHistoriales", source, multasParaEnviar, historialesParaEnviar)
    else
        outputChatBox("No se encontró al jugador con ID " .. playerID .. ".", source, 255, 0, 0, true)
    end
end)



function tabletaPd(thePlayer)

	if exports.factions:isPlayerInFaction( thePlayer, 1 or 22) then

	triggerClientEvent(thePlayer,"abrirPanelPd:Truklu", thePlayer)

	else
		outputChatBox('No eres De la fuerza Policial.',thePlayer,255,0,0)
	end
end
addCommandHandler('tabletapd',tabletaPd)

-- Parchado trululu
addEvent("onRecuperarVehiculo", true)
addEventHandler("onRecuperarVehiculo", root, function(denunciaNum)
    if not denunciaNum then
        outputChatBox("- Debes seleccionar una denuncia para continuar.", source, 255, 255, 0)
        return
    end

    -- Comprobar si el robo existe
    local sql = exports.sql:query_assoc_single("SELECT * FROM robos WHERE roboID = " .. denunciaNum)
    if not sql then
        outputChatBox("- No existe ninguna denuncia con ese ID.", source, 255, 100, 0)
        return
    else
        outputChatBox("- Denuncia encontrada correctamente.", source, 0, 255, 0)
        outputChatBox("- ID: " .. tostring(sql.roboID), source, 200, 200, 200)
        outputChatBox("- Sospechoso: " .. tostring(sql.sospechoso or "Desconocido"), source, 200, 200, 200)
        outputChatBox("- Lugar: " .. tostring(sql.lugar or "No especificado"), source, 200, 200, 200)
    end

    -- Buscar el vehículo asociado
    local vehicleID = sql.objetoID
    local sql2 = exports.sql:query_assoc_single("SELECT characterID FROM vehicles WHERE vehicleID = " .. vehicleID)
    local sql3 = exports.sql:query_assoc_single("SELECT roboID FROM robos WHERE tipo = 1 AND objetoID = " .. vehicleID)

    if not sql2 then
        outputChatBox("- No se encontró el vehículo asociado a esta denuncia.", source, 255, 100, 0)
        return
    end

    if not sql3 or not sql3.roboID then
        outputChatBox("- No se encontró ningún registro de robo activo para este vehículo.", source, 255, 100, 0)
        return
    end

    -- Verificar si el jugador tiene suficiente dinero (3 millones)
    local dineroJugador = exports.players:getMoney(source)
    local costoRecuperacion = 3000000

    if dineroJugador < costoRecuperacion then
        outputChatBox("- No tienes suficiente dinero para recuperar el vehículo (se requieren $3,000,000).", source, 255, 100, 0)
        return
    end

    -- Cobrar el dinero
    exports.players:takeMoney(source, costoRecuperacion)
    outputChatBox("- Has pagado $3,000,000 por la recuperación del vehículo.", source, 0, 255, 0)

    -- Eliminar el registro de robo
    exports.sql:query_free("DELETE FROM robos WHERE roboID = " .. sql3.roboID)
    outputChatBox("- Registro de robo eliminado correctamente (ID: " .. sql3.roboID .. ")", source, 0, 255, 0)
    outputChatBox("- El vehículo ha sido marcado como recuperado.", source, 0, 200, 255)
end)


addCommandHandler("cepos", function(player)
    if not isElement(player) then return end

	if exports.factions:isPlayerInFaction(player,21) then
		triggerClientEvent(player, "onTogglePanelCepos", player)
	end
    -- Aquí puedes agregar permisos si quieres
    -- if not exports.acl:isPlayerInGroup(player, "Policia") then return end


end)



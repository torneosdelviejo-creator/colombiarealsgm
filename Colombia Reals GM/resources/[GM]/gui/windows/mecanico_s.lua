function isElementInRange(ele, x, y, z, range)
   if isElement(ele) and type(x) == "number" and type(y) == "number" and type(z) == "number" and type(range) == "number" then
      return getDistanceBetweenPoints3D(x, y, z, getElementPosition(ele)) <= range -- returns true if it the range of the element to the main point is smaller than (or as big as) the maximum range.
   end
   return false  
end

local function isPlayerAdminOrGod(player)
	if not isElement(player) then return false end

	if hasObjectPermissionTo(player, "command.modchat", false) or hasObjectPermissionTo(player, "command.adminchat", false) then
		return true
	end

	local okStaffDuty, isStaffDuty = pcall(function()
		return exports.players:getOption(player, "staffduty") == true
	end)
	if okStaffDuty and isStaffDuty then return true end

	local okHelpDuty, isHelpDuty = pcall(function()
		return exports.players:getOption(player, "helpduty") == true
	end)
	if okHelpDuty and isHelpDuty then return true end

	return getElementData(player, "account:gmduty") == true
		or getElementData(player, "staffduty") == true
		or getElementData(player, "admin") == true
		or getElementData(player, "isAdmin") == true
		or getElementData(player, "staff") == true
end

local function isAllowedDudasAdmin(player)
	if not isElement(player) then return false end
	local account = getPlayerAccount(player)
	if not account or isGuestAccount(account) then return false end
	local accObject = "user." .. getAccountName(account)
	local groups = {
		"Desarrollador",
		"Administrador",
		"EncargadoSupremo",
		"EncargadodeStaff"
	}
	for _, groupName in ipairs(groups) do
		local group = aclGetGroup(groupName)
		if group and isObjectInACLGroup(accObject, group) then
			return true
		end
	end
	return false
end

local function isPlayerOnStaffDuty(player)
	if not isElement(player) then return false end

	local okStaffDuty, isStaffDuty = pcall(function()
		return exports.players:getOption(player, "staffduty") == true
	end)
	if okStaffDuty and isStaffDuty then
		return true
	end

	return getElementData(player, "account:gmduty") == true
		or getElementData(player, "staffduty") == true
end

-- Whitelist F5 mecanico: definida en tab/s_tab.lua (export canUseF5MecanicoWhitelist)
local function canUseMecanicoPanel(player)
	local ok, res = pcall(function()
		local resTab = getResourceFromName("tab")
		if not resTab or getResourceState(resTab) ~= "running" then
			return false
		end
		return exports["tab"]:canUseF5MecanicoWhitelist(player)
	end)
	return ok and res == true
end

-- F5 orden:
-- 1) Mecánico (facción 3 + dutym): a pie → llamados crp_avisos; en vehículo → panel tunning
-- 2) Sura (facción 2 + dutyS) → llamados médicos crp_avisos
-- 3) Panel dudas admin
function bindGeneral(player)
	-- 1) Mecánicos
	if exports.factions:isPlayerInFaction(player, 3)
	or (isPlayerAdminOrGod(player) and canUseMecanicoPanel(player)) then

		if exports.factions:isPlayerInFaction(player, 3) then
			if not getElementData(player, "dutym") then
				outputChatBox("Debes estar en servicio de mecánico para abrir el panel.", player, 255, 0, 0)
				return
			end
		end

		-- A pie: panel de llamados (crp_avisos)
		if not isPedInVehicle(player) then
			local ok, opened = pcall(function()
				return exports.crp_avisos:openPanelForMeca(player)
			end)
			if not ok or not opened then
				outputChatBox("El panel de llamados mecánicos no está disponible. Usa /llamadosmeca.", player, 255, 0, 0)
			end
			return
		end

		local vehicle = getPedOccupiedVehicle(player)
		if getElementData(vehicle, "inTunning") then
			exports.vehicles_auxiliar:applyTunning(vehicle)
			removeElementData(vehicle, "inTunning")
		end

		if getVehicleController(vehicle) ~= player then
			outputChatBox("Debes de estar subido como conductor para abrir el panel mecánico.", player, 255, 0, 0)
			return
		end

		local sx, sy, sz = getElementVelocity(vehicle)
		local velocidad = (sx ^ 2 + sy ^ 2 + sz ^ 2) ^ (0.5)
		if tonumber(velocidad * 180) > 2 then
			outputChatBox("El vehículo debe estar completamente detenido.", player, 255, 0, 0)
			return
		end

		setVehicleEngineState(vehicle, false)
		triggerClientEvent(player, "onPlayerOpenMecanico", player)
		return
	end

	-- 2) Sura / médicos en servicio
	if exports.factions:isPlayerInFaction(player, 2) then
		if getElementData(player, "dutyS") then
			local ok, opened = pcall(function()
				return exports.crp_avisos:openPanelForMedic(player)
			end)
			if not ok or not opened then
				outputChatBox("El panel de llamados Sura no está disponible. Usa /llamadosmd.", player, 255, 0, 0)
			end
			return
		end
		if not isPlayerAdminOrGod(player) then
			outputChatBox("Debes estar en servicio de Sura para abrir el panel.", player, 255, 0, 0)
			return
		end
	end

	-- 3) Panel de dudas (ACL + staffduty)
	if isAllowedDudasAdmin(player) then
		if not isPlayerOnStaffDuty(player) then
			outputChatBox("Debes estar en staffduty para abrir el panel de dudas.", player, 255, 0, 0)
			return
		end
		triggerClientEvent(player, "adminDudas:togglePanel", player)
		return
	end

	if isPlayerAdminOrGod(player) then
		outputChatBox("No tienes autorización para abrir este panel.", player, 255, 0, 0)
	end
end

addEventHandler("onResourceStart", getResourceRootElement(getThisResource()),
function()
	for i, k in ipairs(getElementsByType("player")) do
		bindKey ( k, "F5", "down", bindGeneral )
	end
end)

addEventHandler("onPlayerJoin", root,
function()
	bindKey ( source, "F5", "down", bindGeneral )
end)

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

function getPiezasTotales(player)
	local items = exports.items:get(player)
	if type(items) ~= "table" then
		return 0, {}
	end
	local total = 0
	local slots = {}
	for slot, v in ipairs(items) do
		if tonumber(v.item) == 34 then
			total = total + (tonumber(v.value) or 0)
			slots[#slots + 1] = slot
		end
	end
	return total, slots
end

function quitarPiezas(player, numPiezas)
	numPiezas = math.floor(tonumber(numPiezas) or 0)
	if not isElement(player) or numPiezas <= 0 then
		return false
	end
	if not exports.factions:isPlayerInFaction(player, 3) then
		return false
	end

	local total, slots = getPiezasTotales(player)
	if total < numPiezas then
		return false
	end

	-- Quitar todos los stacks de piezas (de mayor a menor índice) y devolver el resto consolidado
	table.sort(slots, function(a, b) return a > b end)
	for i = 1, #slots do
		exports.items:take(player, slots[i])
	end

	local restante = total - numPiezas
	if restante > 0 then
		exports.items:give(player, 34, restante)
	end
	return true
end
addEvent("mecanico:repair", true)
addEventHandler("mecanico:repair", root,
function(state)
	local vehicle = getPedOccupiedVehicle( source )
	if vehicle then
		local owner = tonumber(exports.vehicles:getOwner(vehicle))
		if owner == -1 or owner == -2 or owner == -5 or owner == -6 or owner == -8 then
			if state == 1 then
				local r1, r2, r3, r4 = getVehicleWheelStates ( vehicle )
				local hp = getElementHealth(vehicle)
				fixVehicle(vehicle)
				setVehicleWheelStates ( vehicle, r1, r2, r3, r4 )
				setElementHealth(vehicle, hp)
				outputChatBox("Has reparado el chasis del vehículo sin coste de piezas.", source, 75, 255, 75)
				outputChatBox("Debes cobrar 50$ por la reparación de chasis al conductor.", source, 255, 255, 255)
				outputChatBox("Reparación a vehículos estatales subvencionada por el Gobierno de Red County.", source, 0, 255, 0)
				playSoundFrontEnd ( source, 46 )
			elseif state == 2 then
				setElementHealth(vehicle, 1000)
				
				-- 🛠️ REPARAR MOTOR: Limpiar el estado de motor dañado
				if getElementData(vehicle, "motor_danado") then
					removeElementData(vehicle, "motor_danado")
					outputChatBox("El motor ha sido reparado y vuelve a funcionar correctamente.", source, 0, 255, 0)
				end
				
				-- ❌ ELIMINAMOS EL RESETEO DE ACEITE - NO SUBIR ACEITE AL REPARAR MOTOR
				-- local oilLevel = getElementData(vehicle, "oil_level") or 100
				-- if oilLevel <= 0 then
				--     setElementData(vehicle, "oil_level", 100)
				--     removeElementData(vehicle, "km_sin_aceite_inicio")
				--     outputChatBox("Se ha rellenado el aceite del motor.", source, 0, 255, 0)
				-- end
				
				-- Asegurar que el motor puede encenderse
				setVehicleEngineState(vehicle, false)
				
				outputChatBox("Has reparado el motor del vehículo sin coste de piezas.", source, 75, 255, 75)
				outputChatBox("Debes cobrar 50$ por la reparación de motor al conductor.", source, 255, 255, 255)
				outputChatBox("Reparación a vehículos estatales subvencionada por el Gobierno de Red County.", source, 0, 255, 0)
				
				if isVehicleDamageProof( vehicle ) then
					setVehicleDamageProof( vehicle, false )
				end
				playSoundFrontEnd ( source, 46 )
			end
		else
			if state == 1 then
				if quitarPiezas(source, 2) then
					local r1, r2, r3, r4 = getVehicleWheelStates ( vehicle )
					local hp = getElementHealth(vehicle)
					fixVehicle(vehicle)
					setVehicleWheelStates ( vehicle, r1, r2, r3, r4 )
					setElementHealth(vehicle, hp)
					outputChatBox("Has reparado el chasis del vehículo por 2 piezas.", source, 75, 255, 75)
					playSoundFrontEnd ( source, 46 )
				else
					outputChatBox("No tienes las 2 piezas necesarias. Utiliza /comprarpiezas", source, 255, 0, 0)
				end
			elseif state == 2 then
				if quitarPiezas(source, 3) then
					setElementHealth(vehicle, 1000)
					
					-- 🛠️ REPARAR MOTOR: Limpiar el estado de motor dañado
					if getElementData(vehicle, "motor_danado") then
						removeElementData(vehicle, "motor_danado")
						outputChatBox("El motor ha sido reparado y vuelve a funcionar correctamente.", source, 0, 255, 0)
					end
					
					-- ❌ ELIMINAMOS EL RESETEO DE ACEITE - NO SUBIR ACEITE AL REPARAR MOTOR
					-- local oilLevel = getElementData(vehicle, "oil_level") or 100
					-- if oilLevel <= 0 then
					--     setElementData(vehicle, "oil_level", 100)
					--     removeElementData(vehicle, "km_sin_aceite_inicio")
					--     outputChatBox("Se ha rellenado el aceite del motor.", source, 0, 255, 0)
					-- end
					
					-- Asegurar que el motor puede encenderse
					setVehicleEngineState(vehicle, false)
					
					outputChatBox("Has reparado el motor del vehículo por 3 piezas.", source, 75, 255, 75)
					
					if isVehicleDamageProof( vehicle ) then
						setVehicleDamageProof( vehicle, false )
					end
					playSoundFrontEnd ( source, 46 )
				else
					outputChatBox("No tienes las 3 piezas necesarias. Utiliza /comprarpiezas", source, 255, 0, 0)
				end
			end
		end
	end
end)

addEvent("mecanico:cerradura", true)
addEventHandler("mecanico:cerradura", root,
function(tipo)
	local vehicle = getPedOccupiedVehicle( source )
	if vehicle then
		local vehID = getElementData(vehicle, "idveh")
		if vehID then
			if tonumber(tipo) == 0 then
				local sql = exports.sql:query_assoc_single("SELECT characterID FROM vehicles WHERE vehicleID = " .. vehID )
				local sql2 = exports.sql:query_assoc_single("SELECT characterName FROM characters WHERE characterID = " .. sql.characterID )
				local player = getPlayerFromName(sql2.characterName:gsub(" ", "_"))
				if not player then outputChatBox("El titular del vehículo no está conectado.", source, 255, 0, 0) return end
				exports.admin:anularLlaves(tonumber(vehID), 1)
				exports.items:give(player, 1, vehID)
			elseif not tipo then
				if quitarPiezas(source, 4) then
					local sql = exports.sql:query_assoc_single("SELECT characterID FROM vehicles WHERE vehicleID = " .. vehID )
					if not sql then outputChatBox("Este vehículo no tiene dueño. Avisa a un staff URGENTE.", source, 255, 0, 0) return end
					local sql2 = exports.sql:query_assoc_single("SELECT characterName FROM characters WHERE characterID = " .. sql.characterID )
					local player = getPlayerFromName(sql2.characterName:gsub(" ", "_"))
					if not player then outputChatBox("El titular del vehículo no está conectado.", source, 255, 0, 0) return end
					outputChatBox("Has cambiado la cerradura por 2 piezas.", source, 0, 255, 0)
					exports.admin:anularLlaves(tonumber(vehID), 1)
					exports.items:give(player, 1, vehID)
				else
					outputChatBox("No tienes las piezas necesarias para hacer la operación.", source, 255, 0, 0)
				end
			end
		end
	end
end) 

addEvent("mecanico:alarma", true)
addEventHandler("mecanico:alarma", root,
function ()
	local vehicle = getPedOccupiedVehicle(source)
	if getElementData(vehicle, "havealarm") then outputChatBox("Este vehículo tiene ya una alarma puesta.", source, 255, 0, 0) return end
	if quitarPiezas(source, 5) then
		local vehicleID = getElementData(vehicle, "idveh")
		setElementData(vehicle, "havealarm", true)
		exports.sql:query_free("UPDATE vehicles SET alarma = 1 WHERE vehicleID = " .. vehicleID)
		outputChatBox("Has instalado la alarma por 4 piezas.", source, 0, 255, 0)
	else
		outputChatBox("No tienes las 5 piezas necesarias. Utiliza /comprarpiezas", source, 255, 0, 0)
	end
end)



function instalarVinilos2 (tipo)
	local vehicle = getPedOccupiedVehicle( source )
    if vehicle then
		if tipo then
			setElementData(vehicle, "inVinilos", true)
			setVehiclePaintjob ( vehicle, tipo )
			outputChatBox("Estás previsualizando el vinilo "..tostring(tipo+1)..". Usa /cvinilo para confirmarlo.", source, 255, 0, 0)
		end
	end 
end
addEvent( "mecanico:vinilos2", true )
addEventHandler( "mecanico:vinilos2", getRootElement(), instalarVinilos2)

function confirmarInstalacionVinilos(player)
	local vehicle = getPedOccupiedVehicle(player)
	if vehicle then
		if quitarPiezas(player, 200) then
			removeElementData(vehicle, "inVinilos")
			exports.vehicles_auxiliar:saveVinilos(vehicle)
			outputChatBox("Has confirmado la instalación del vinilo por 200 piezas.", player, 255, 0, 0)
		else
			outputChatBox("No tienes las 200 piezas necesarias. Utiliza /comprarpiezas", player, 255, 0, 0)
		end
	end
end
addCommandHandler("cvinilo", confirmarInstalacionVinilos)

function quitarlosvinilospuestos()
	local vehicle = getPedOccupiedVehicle(source)
	if vehicle then
		if quitarPiezas(source, 50) then
			setVehiclePaintjob(vehicle, 3)
			exports.vehicles_auxiliar:saveVinilos(vehicle)
			outputChatBox("INFO: Has quitado el vinilo que tenía el vehículo",source,255,0,0)
		else
			outputChatBox("(( No tienes las 50 piezas necesarias. Utiliza /comprarpiezas ))",source, 255, 0, 0)
		end
	end
end
addEvent( "mecanico:quitarviniloS",true)
addEventHandler( "mecanico:quitarviniloS", getRootElement(),quitarlosvinilospuestos)

			
function aUpgrades ( upgrade )
    if client and client ~= source then
		return
	end
    if upgrade then
		local vehicle = getPedOccupiedVehicle ( source )
		if vehicle then
			addVehicleUpgrade ( vehicle, upgrade )
			playSoundFrontEnd ( source, 46 )
		end
	end
end
addEvent( "onChangeUpgrade", true )
addEventHandler( "onChangeUpgrade", root, aUpgrades )

function rUpgrades ( upgrade )
    if client and client ~= source then
		return
	end
    if upgrade then
		local vehicle = getPedOccupiedVehicle ( source )
		if vehicle then
			removeVehicleUpgrade ( vehicle, upgrade )
			playSoundFrontEnd ( source, 46 )
		end
	end
end
addEvent( "onRemoveUpgrade", true )
addEventHandler( "onRemoveUpgrade", root, rUpgrades )

function ColorChanger(color, r, g, b)
	local player = client
	if not isElement(player) then
		player = source
	end
	if not isElement(player) then
		return
	end
	color = tonumber(color)
	r, g, b = tonumber(r), tonumber(g), tonumber(b)
	if not color or not r or not g or not b then
		return
	end
	local vehicle = getPedOccupiedVehicle(player)
	if not vehicle then
		outputChatBox("Debes estar dentro del vehículo para pintarlo.", player, 255, 0, 0)
		return
	end

	local cost = (color == 1 and 4) or (color == 2 and 3) or (color == 3 and 3) or (color == 4 and 3) or (color == 5 and 2) or 0
	if cost <= 0 then
		return
	end

	if not quitarPiezas(player, cost) then
		local have = getPiezasTotales(player)
		outputChatBox(
			"No tienes las " .. cost .. " piezas necesarias (tienes " .. tostring(have) .. "). Utiliza /comprarpiezas",
			player, 255, 0, 0
		)
		exports.vehicles_auxiliar:applyColors(vehicle)
		return
	end

	if color == 1 then
		local _, _, _, r2, g2, b2, r3, g3, b3, r4, g4, b4 = getVehicleColor(vehicle, true)
		setVehicleColor(vehicle, r, g, b, r2, g2, b2, r3, g3, b3, r4, g4, b4)
		outputChatBox("Has cambiado el color primario por 4 piezas.", player, 0, 255, 0)
	elseif color == 2 then
		local r1, g1, b1, _, _, _, r3, g3, b3, r4, g4, b4 = getVehicleColor(vehicle, true)
		setVehicleColor(vehicle, r1, g1, b1, r, g, b, r3, g3, b3, r4, g4, b4)
		outputChatBox("Has cambiado el color secundario por 3 piezas.", player, 0, 255, 0)
	elseif color == 3 then
		local r1, g1, b1, r2, g2, b2, _, _, _, r4, g4, b4 = getVehicleColor(vehicle, true)
		setVehicleColor(vehicle, r1, g1, b1, r2, g2, b2, r, g, b, r4, g4, b4)
		outputChatBox("Has cambiado el color terciario por 3 piezas.", player, 0, 255, 0)
	elseif color == 4 then
		local r1, g1, b1, r2, g2, b2, r3, g3, b3, _, _, _ = getVehicleColor(vehicle, true)
		setVehicleColor(vehicle, r1, g1, b1, r2, g2, b2, r3, g3, b3, r, g, b)
		outputChatBox("Has cambiado el color cuaternario por 3 piezas.", player, 0, 255, 0)
	elseif color == 5 then
		setVehicleHeadLightColor(vehicle, r, g, b)
		outputChatBox("Has cambiado el color de los faros por 2 piezas.", player, 0, 255, 0)
	end
	local aux = getResourceFromName("vehicles_auxiliar")
	if aux and getResourceState(aux) == "running" and exports.vehicles_auxiliar and exports.vehicles_auxiliar.saveColors then
		pcall(function()
			exports.vehicles_auxiliar:saveColors(vehicle)
		end)
	else
		outputDebugString("[gui/mecanico] vehicles_auxiliar no listo: color aplicado pero no guardado en DB.", 2)
	end
end
addEvent( "onChangeVehicleColor", true )
addEventHandler( "onChangeVehicleColor", root, ColorChanger )

function ColorViewer ( color, r, g, b )
    if color and r and g and b then
		local vehicle = getPedOccupiedVehicle ( source )
		if vehicle then
			if color == 1 then
				local _, _, _, r2, g2, b2, r3, g3, b3, r4, g4, b4 = getVehicleColor ( vehicle, true )
				setVehicleColor( vehicle, r, g, b, r2, g2, b2, r3, g3, b3, r4, g4, b4 )
			elseif color == 2 then
				local r1, g1, b1, _, _, _, r3, g3, b3, r4, g4, b4 = getVehicleColor ( vehicle, true )
				setVehicleColor ( vehicle, r1, g1, b1, r, g, b, r3, g3, b3, r4, g4, b4 )
			elseif color == 3 then
				local r1, g1, b1, r2, g2, b2, _, _, _, r4, g4, b4 = getVehicleColor ( vehicle, true )
				setVehicleColor ( vehicle, r1, g1, b1, r2, g2, b2, r, g, b, r4, g4, b4 )
			elseif color == 4 then
				local r1, g1, b1, r2, g2, b2, r3, g3, b3, _, _, _ = getVehicleColor ( vehicle, true )
				setVehicleColor ( vehicle, r1, g1, b1, r2, g2, b2, r3, g3, b3, r, g, b )
			elseif color == 5 then
				setVehicleHeadLightColor ( vehicle, r, g, b )
			end
		end
	end
end
addEvent( "onViewVehicleColor", true )
addEventHandler( "onViewVehicleColor", root, ColorViewer )

function rRuedas ( rueda )
	local vehicle = getPedOccupiedVehicle ( source )
    if rueda and vehicle then
		if quitarPiezas(source, 4) then
			setVehicleHandling(vehicle, "maxVelocity", getVehicleHandlingProperty(vehicle, "maxVelocity"))
			setVehicleHandling(vehicle, "engineAcceleration", getVehicleHandlingProperty(vehicle, "engineAcceleration"))
			removeElementData(vehicle, "pinchado")
			if rueda == 1 then 
			setVehicleWheelStates(vehicle, -1, -1, 0, -1)
			elseif rueda == 2 then
			setVehicleWheelStates(vehicle, 0, -1, -1, -1)
			elseif rueda == 3 then
			setVehicleWheelStates(vehicle, -1, -1, -1, 0)	
			elseif rueda == 4 then
			setVehicleWheelStates(vehicle, -1, 0, -1, -1)	
			end
			playSoundFrontEnd ( source, 46 )
		else
			outputChatBox("No tienes las 4 piezas necesarias. Utiliza /comprarpiezas", source, 255, 0, 0)
		end
	end
end
addEvent( "mecanico:repair_rueda", true )
addEventHandler( "mecanico:repair_rueda", root, rRuedas )

function mejoras ( tipo )
	local vehicle = getPedOccupiedVehicle (source)
	if not vehicle then outputChatBox("No estás en un vehículo", source, 255, 0, 0) return end
	if tipo == 1 then -- Motor
		local faseActual = tonumber(getElementData(vehicle, "fasemotor"))
		if not faseActual then outputChatBox("No puedes fasear un vehículo con ID negativa.", source, 255, 0, 0) return end
		if faseActual == 3 then outputChatBox("El motor ya está en la Fase Nº3, que es la máxima.", source, 255, 0, 0) return end
		local precioFase = 6000
		local precioFinal = (faseActual+1)*precioFase
		setElementData(vehicle, "mecanico.precioFinal", tonumber(precioFinal))
		setElementData(vehicle, "mecanico.nuevaFase", tonumber(faseActual+1))
		setElementData(vehicle, "mecanico.tipoFase", 1)
		outputChatBox("Para subir el motor a Fase Nº"..tostring(faseActual+1).." por "..tostring(precioFinal).."$ usa /aceptarfase.", source, 0, 255, 0)
	elseif tipo == 2 then -- Frenos
		local faseActual = tonumber(getElementData(vehicle, "fasefrenos"))
		if not faseActual then outputChatBox("No puedes fasear un vehículo con ID negativa.", source, 255, 0, 0) return end
		if faseActual == 3 then outputChatBox("Los frenos ya están en la Fase Nº3, que es la máxima.", source, 255, 0, 0) return end
		local precioFase = 5000
		local precioFinal = (faseActual+1)*precioFase
		setElementData(vehicle, "mecanico.precioFinal", tonumber(precioFinal))
		setElementData(vehicle, "mecanico.nuevaFase", tonumber(faseActual+1))
		setElementData(vehicle, "mecanico.tipoFase", 2)	
		outputChatBox("Para subir los frenos a Fase Nº"..tostring(faseActual+1).." por "..tostring(precioFinal).."$ usa /aceptarfase.", source, 0, 255, 0)
	end
end
addEvent( "mecanico:mejora", true )
addEventHandler( "mecanico:mejora", root, mejoras )

function marchas ( tipo )
	local vehicle = getPedOccupiedVehicle (source)
	if not vehicle then outputChatBox("(( No estás en un vehículo ))", source, 255, 0, 0) return end
	if tipo == 1 then -- Modo automático
		if quitarPiezas(source, 100) then
			setElementData(vehicle, "marchas", 0)
			exports.sql:query_free("UPDATE vehicles SET marchas = 0 WHERE vehicleID = "..tonumber(getElementData(vehicle, "idveh")))
			outputChatBox("Has puesto las marchas de este vehículo en modo automático.", source, 0, 255, 0)
			outputChatBox("INFO: Ahora podrás conducir el vehículo sin necesidad de reducir ni subir.", source, 255, 255, 0)
			playSoundFrontEnd ( source, 46 )
		else
		outputChatBox("(( No tienes las 100 piezas necesarias. Utiliza /comprarpiezas ))", source, 255, 0, 0)
		end
	elseif tipo == 0 then -- Modo manual
		if quitarPiezas(source, 100) then
			setElementData(vehicle, "marchas", 1)
			outputChatBox("Has puesto las marchas de este vehículo en modo manual.", source, 0, 255, 0)
			outputChatBox("USO: (+) y (-) del numpad para subir y reducir marchas", source, 255, 255, 0)
			exports.sql:query_free("UPDATE vehicles SET marchas = 1 WHERE vehicleID = "..tonumber(getElementData(vehicle, "idveh")))
			playSoundFrontEnd ( source, 46 )
		else
		outputChatBox("(( No tienes las 100 piezas necesarias. Utiliza /comprarpiezas ))", source, 255, 0, 0)
		end
	end
end
addEvent( "mecanico:marchas", true )
addEventHandler( "mecanico:marchas", root, marchas )

function aceptarFase (player)
	if exports.factions:isPlayerInFaction(player, 3) then
		local vehicle = getPedOccupiedVehicle(player)
		if not vehicle then outputChatBox("No estás en un vehículo", player, 255, 0, 0) return end
		local precioFinal = getElementData(vehicle, "mecanico.precioFinal")
		local nuevaFase = getElementData(vehicle, "mecanico.nuevaFase")
		local tipoFase = getElementData(vehicle, "mecanico.tipoFase")
		if tipoFase == 1 then
			if exports.players:takeMoney(player, precioFinal) then
				outputChatBox("Ahora el motor está en Fase Nº"..tostring(nuevaFase)..".", player, 0, 255, 0)
				exports.sql:query_free("UPDATE vehicles SET fasemotor = "..tonumber(nuevaFase).." WHERE vehicleID = "..tonumber(getElementData(vehicle, "idveh")))
				exports.vehicles_auxiliar:solicitarMejora(vehicle, 1, nuevaFase)
				setElementData(vehicle, "fasemotor", nuevaFase)
				removeElementData(vehicle, "mecanico.precioFinal")
				removeElementData(vehicle, "mecanico.nuevaFase")
				removeElementData(vehicle, "mecanico.tipoFase")	
			else
				outputChatBox("No tienes dinero suficiente. Dí que te pague el cliente y usa de nuevo /aceptarfase.", player, 255, 0, 0)
			end
		elseif tipoFase == 2 then
			if exports.players:takeMoney(player, precioFinal) then
				outputChatBox("Ahora los frenos están en Fase Nº"..tostring(nuevaFase)..".", player, 0, 255, 0)
				exports.sql:query_free("UPDATE vehicles SET fasefrenos = "..tonumber(nuevaFase).." WHERE vehicleID = "..tonumber(getElementData(vehicle, "idveh")))
				exports.vehicles_auxiliar:solicitarMejora(vehicle, 2, nuevaFase)
				setElementData(vehicle, "fasefrenos", nuevaFase)
				removeElementData(vehicle, "mecanico.precioFinal")
				removeElementData(vehicle, "mecanico.nuevaFase")
				removeElementData(vehicle, "mecanico.tipoFase")
			else
				outputChatBox("No tienes dinero suficiente. Dí que te pague el cliente y usa de nuevo /aceptarfase.", player, 255, 0, 0)
			end
		end
	else
		outputChatBox("(( No eres mecánico ))", player, 255, 0, 0)
	end
end
addCommandHandler("aceptarfase", aceptarFase)

function comprarPiezas(player, cmd, cantida)
	if not exports.factions:isPlayerInFaction(player, 3) then
		outputChatBox("(( No eres mecánico ))", player, 255, 0, 0)
		return
	end
	if not cantida then
		outputChatBox("Sintaxis: /comprarpiezas [cantidad]", player, 255, 255, 255)
		return
	end
	if not isElementInRange(player, 1739.607421875, -1330.642578125, 13.61262512207, 10) then
		outputChatBox("(( No estás en el taller. ))", player, 255, 0, 0)
		return
	end

	local cantidad = math.floor(tonumber(cantida) or 0)
	if cantidad <= 0 then
		outputChatBox("Sintaxis: /comprarpiezas [cantidad]", player, 255, 255, 255)
		return
	end

	if not exports.players:takeMoney(player, cantidad * 50) then
		outputChatBox("¡No tienes suficiente dinero! Cada pieza vale $50 dólares.", player, 255, 0, 0)
		return
	end

	exports.factions:giveFactionPresupuesto(3, cantidad * 16000)

	-- Consolidar stacks viejos + compra nueva (evita tener 1 stack "roto" y otro con las 10000)
	local actuales, slots = getPiezasTotales(player)
	table.sort(slots, function(a, b) return a > b end)
	for i = 1, #slots do
		exports.items:take(player, slots[i])
	end
	local total = actuales + cantidad
	exports.items:give(player, 34, total)

	outputChatBox("Has comprado " .. tostring(cantidad) .. " piezas por $" .. tostring(cantidad * 50) .. ", recuerda trabajar y atender clientes.", player, 0, 255, 0)
	outputChatBox("Ahora tienes " .. tostring(total) .. " piezas en total.", player, 255, 255, 0)
	outputChatBox("Recuerda que para poder reparar y trabajar siempre necesitarás piezas.", player, 255, 255, 0)
end
addCommandHandler("comprarpiezas", comprarPiezas)

local upgradeNames = 
{
	[1000] = "Pro",
	[1001] = "Win",
	[1002] = "Drag",
	[1003] = "Alpha",
	[1004] = "Champ Scoop",
	[1005] = "Fury Scoop",
	[1006] = "Roof Scoop",
	[1007] = "Right Sideskirt",
	[1008] = "Nitro x5",
	[1009] = "Nitro x2",
	[1010] = "Nitro x10",
	[1011] = "Race Scoop",
	[1012] = "Worx Scoop",
	[1013] = "Round Fog",
	[1014] = "Champ",
	[1015] = "Race",
	[1016] = "Worx",
	[1017] = "Left Sideskirt",
	[1018] = "Upswept",
	[1019] = "Twin",
	[1020] = "Large",
	[1021] = "Medium",
	[1022] = "Small",
	[1023] = "Fury",
	[1024] = "Square Fog",
	[1025] = "Offroad",
	[1026] = "Right Alien Sideskirt",
	[1027] = "Left Alien Sideskirt",
	[1028] = "Alien",
	[1029] = "X-Flow",
	[1030] = "Left X-Flow Sideskirt",
	[1031] = "Right X-Flow Sideskirt",
	[1032] = "Alien Roof Vent",
	[1033] = "X-Flow Roof Vent",
	[1034] = "Alien",
	[1035] = "X-Flow Roof Vent",
	[1036] = "Right Alien Sideskirt",
	[1037] = "X-Flow",
	[1038] = "Alien Roof Vent",
	[1039] = "Left X-Flow Sideskirt",
	[1040] = "Left Alien Sideskirt",
	[1041] = "Right X-Flow Sideskirt",
	[1042] = "Right Chrome Sideskirt",
	[1043] = "Slamin",
	[1044] = "Chrome",
	[1045] = "X-Flow",
	[1046] = "Alien",
	[1047] = "Right Alien Sideskirt",
	[1048] = "Right X-Flow Sideskirt",
	[1049] = "Alien",
	[1050] = "X-Flow",
	[1051] = "Left Alien Sideskirt",
	[1052] = "Left X-Flow Sideskirt",
	[1053] = "X-Flow",
	[1054] = "Alien",
	[1055] = "Alien",
	[1056] = "Right Alien Sideskirt",
	[1057] = "ight X-Flow Sideskirt",
	[1058] = "Alien",
	[1059] = "X-Flow",
	[1060] = "X-Flow",
	[1061] = "X-Flow",
	[1062] = "Left Alien Sideskirt",
	[1063] = "Left X-Flow Sideskirt",
	[1064] = "Alien",
	[1065] = "Alien",
	[1066] = "X-Flow",
	[1067] = "Alien",
	[1068] = "X-Flow",
	[1069] = "Right Alien Sideskirt",
	[1070] = "Right X-Flow Sideskirt",
	[1071] = "Left Alien Sideskirt",
	[1072] = "Left X-Flow Sideskirt",
	[1073] = "Shadow",
	[1074] = "Mega",
	[1075] = "Rimshine",
	[1076] = "Wires",
	[1077] = "Classic",
	[1078] = "Twist",
	[1079] = "Cutter",
	[1080] = "Switch",
	[1081] = "Grove",
	[1082] = "Import",
	[1083] = "Dollar",
	[1084] = "Trance",
	[1085] = "Atomic",
	[1086] = "Stereo",
	[1087] = "Hydraulics",
	[1088] = "Alien",
	[1089] = "X-Flow",
	[1090] = "Right Alien Sideskirt",
	[1091] = "X-Flow",
	[1092] = "Alien",
	[1093] = "Right X-Flow Sideskirt",
	[1094] = "Left Alien Sideskirt",
	[1095] = "Right X-Flow Sideskirt",
	[1096] = "Ahab",
	[1097] = "Virtual",
	[1098] = "Access",
	[1099] = "Left Chrome Sideskirt",
	[1100] = "Chrome Grill",
	[1101] = "Left `Chrome Flames` Sideskirt",
	[1102] = "Left `Chrome Strip` Sideskirt",
	[1103] = "Covertible",
	[1104] = "Chrome",
	[1105] = "Slamin",
	[1106] = "Right `Chrome Arches`",
	[1107] = "Left `Chrome Strip` Sideskirt",
	[1108] = "`Chrome Strip` Sideskirt",
	[1109] = "Chrome",
	[1110] = "Slamin",
	[1111] = "Little Sign?",
	[1112] = "Little Sign?",
	[1113] = "Chrome",
	[1114] = "Slamin",
	[1115] = "Chrome",
	[1116] = "Slamin",
	[1117] = "Chrome",
	[1118] = "Right `Chrome Trim` Sideskirt",
	[1119] = "Right `Wheelcovers` Sideskirt",
	[1120] = "Left `Chrome Trim` Sideskirt",
	[1121] = "Left `Wheelcovers` Sideskirt",
	[1122] = "Right `Chrome Flames` Sideskirt",
	[1123] = "Bullbar Chrome Bars",
	[1124] = "Left `Chrome Arches` Sideskirt",
	[1125] = "Bullbar Chrome Lights",
	[1126] = "Chrome Exhaust",
	[1127] = "Slamin Exhaust",
	[1128] = "Vinyl Hardtop",
	[1129] = "Chrome",
	[1130] = "Hardtop",
	[1131] = "Softtop",
	[1132] = "Slamin",
	[1133] = "Right `Chrome Strip` Sideskirt",
	[1134] = "Right `Chrome Strip` Sideskirt",
	[1135] = "Slamin",
	[1136] = "Chrome",
	[1137] = "Left `Chrome Strip` Sideskirt",
	[1138] = "Alien",
	[1139] = "X-Flow",
	[1140] = "X-Flow",
	[1141] = "Alien",
	[1142] = "Left Oval Vents",
	[1143] = "Right Oval Vents",
	[1144] = "Left Square Vents",
	[1145] = "Right Square Vents",
	[1146] = "X-Flow",
	[1147] = "Alien",
	[1148] = "X-Flow",
	[1149] = "Alien",
	[1150] = "Alien",
	[1151] = "X-Flow",
	[1152] = "X-Flow",
	[1153] = "Alien",
	[1154] = "Alien",
	[1155] = "Alien",
	[1156] = "X-Flow",
	[1157] = "X-Flow",
	[1158] = "X-Flow",
	[1159] = "Alien",
	[1160] = "Alien",
	[1161] = "X-Flow",
	[1162] = "Alien",
	[1163] = "X-Flow",
	[1164] = "Alien",
	[1165] = "X-Flow",
	[1166] = "Alien",
	[1167] = "X-Flow",
	[1168] = "Alien",
	[1169] = "Alien",
	[1170] = "X-Flow",
	[1171] = "Alien",
	[1172] = "X-Flow",
	[1173] = "X-Flow",
	[1174] = "Chrome",
	[1175] = "Slamin",
	[1176] = "Chrome",
	[1177] = "Slamin",
	[1178] = "Slamin",
	[1179] = "Chrome",
	[1180] = "Chrome",
	[1181] = "Slamin",
	[1182] = "Chrome",
	[1183] = "Slamin",
	[1184] = "Chrome",
	[1185] = "Slamin",
	[1186] = "Slamin",
	[1187] = "Chrome",
	[1188] = "Slamin",
	[1189] = "Chrome",
	[1190] = "Slamin",
	[1191] = "Chrome",
	[1192] = "Chrome",
	[1193] = "Slamin"
}

local function aplicarTunningPermanente(player, vehicle)
	if not isElement(player) or not isElement(vehicle) then
		return false
	end
	local nPiezas = tonumber(getElementData(vehicle, "nPiezas")) or 0
	if nPiezas < 0 then
		return false
	end
	local owner = tonumber(exports.vehicles:getOwner(vehicle) or 0)
	local stateVeh = owner == -1 or owner == -2 or owner == -5 or owner == -6 or owner == -8
	if nPiezas > 0 and not stateVeh then
		if not quitarPiezas(player, nPiezas) then
			outputChatBox("No tienes suficientes piezas. Tunning no guardado.", player, 255, 0, 0)
			exports.vehicles_auxiliar:applyTunning(vehicle)
			removeElementData(vehicle, "inTunning")
			removeElementData(vehicle, "nPiezas")
			return false
		end
	end
	removeElementData(vehicle, "inTunning")
	removeElementData(vehicle, "nPiezas")
	exports.vehicles_auxiliar:saveTunning(vehicle)
	if nPiezas > 0 and not stateVeh then
		outputChatBox("Tunning aplicado. Coste: " .. tostring(nPiezas) .. " piezas.", player, 0, 255, 0)
	else
		outputChatBox("Tunning aplicado.", player, 0, 255, 0)
	end
	return true
end

function modificacionVehiculo (vehicle, pInstalada, pQuitada, nPiezas)
	if source and vehicle and nPiezas ~= nil then
		if client and client ~= source then
			return
		end
		nPiezas = tonumber(nPiezas) or 0
		pInstalada = type(pInstalada) == "table" and pInstalada or {}
		pQuitada = type(pQuitada) == "table" and pQuitada or {}
		for i = 1000, 1193 do
			if pQuitada[i] == true and pInstalada[i] == true then
				nPiezas = nPiezas - 4
			end
		end
		setElementData(vehicle, "nPiezas", math.max(0, nPiezas))
		aplicarTunningPermanente(source, vehicle)
	end
end
addEvent("mecanico:savetunning", true)
addEventHandler("mecanico:savetunning", getRootElement(), modificacionVehiculo)

function anularModificacionVehiculo (vehicle)
	if vehicle then
		exports.vehicles_auxiliar:applyTunning(vehicle)
		outputChatBox("Cambios de tunning cancelados.", source, 255, 0, 0)
	end
end
addEvent("mecanico:canceltunning", true)
addEventHandler("mecanico:canceltunning", getRootElement(), anularModificacionVehiculo)

function confirmarModificacionVehiculo(player)
	if not exports.factions:isPlayerInFaction(player, 3) then
		return
	end
	local vehicle = getPedOccupiedVehicle(player)
	if vehicle and getElementData(vehicle, "nPiezas") ~= nil then
		aplicarTunningPermanente(player, vehicle)
	end
end
addCommandHandler("confirmar", confirmarModificacionVehiculo)


function cancelacionModificacion(player)
	if source and isElement(source) then
		if getElementData(source, "inTunning") then
			exports.vehicles_auxiliar:applyTunning(source)
			if player then
				outputChatBox("Cambios de tunning cancelados.", player, 255, 0, 0)
			end
			removeElementData(source, "inTunning")
		end
		if getElementData(source, "inVinilos") then -- No se han confirmado los vinilos. Recargando vinilos.
			exports.vehicles_auxiliar:applyTunning(source)
			if player then
				outputChatBox("Vinilos sin confirmar, modificaciones eliminadas.", player, 255, 0, 0)
			end
			removeElementData(source, "inVinilos")
		end
		exports.vehicles_auxiliar:applyColors(source)
	end
end
addEventHandler("onVehicleExit", getRootElement(), cancelacionModificacion)

local revisionesNombre = {
	[1] = "Cambio de aceite",
	[2] = "Cambio de neumáticos",
	[3] = "Cambio de filtro de aceite",
	[4] = "Cambio de filtro de aire",
	[5] = "Cambio de filtro de combustible",
	[6] = "Cambio de pastillas de freno",
	[7] = "Cambio de discos de freno",
	[8] = "Cambio de amortiguadores",
	[9] = "Cambio de distribución",
}

local revisionesPiezas = {
	[1] = 4,
	[2] = 8,
	[3] = 4,
	[4] = 4,
	[5] = 4,
	[6] = 6,
	[7] = 6,
	[8] = 8,
	[9] = 12,
}


addEvent("mecanico:revision", true)
addEventHandler("mecanico:revision", root,
function(state)
	local vehicle = getPedOccupiedVehicle( source )
	if vehicle then
		local vehicleID = getElementData(vehicle, "idveh")
		local sumaPiezas = 0
		outputChatBox("~~Operaciones a realizar en el vehículo~~", source, 0, 255, 0)
		local estado = exports.vehicles_auxiliar:getRevisionesPendientes(vehicleID) or {}
		for i=1, 9 do
			if estado[i] == 1 or estado[i] == 2 then
				outputChatBox("Operación: "..revisionesNombre[i].." - Piezas: "..tostring(revisionesPiezas[i]).." piezas.", source, 255, 255, 255)
				sumaPiezas = sumaPiezas+revisionesPiezas[i]
			end
		end
		if sumaPiezas == 0 then
			outputChatBox("Este vehículo no tiene ninguna operación de mantenimiento pendiente.", source, 255, 0, 0)
			return
		end
		outputChatBox("Número total de piezas: "..tostring(sumaPiezas)..". Usa /crevision para confirmar la revisión y descontar las piezas.", source, 0, 255, 0)
		setElementData(vehicle, "costeRevisionPiezas", tonumber(sumaPiezas))
		sumaPiezas = 0
	end
end)

function confirmarRevisionVehiculo(player)
	if exports.factions:isPlayerInFaction(player, 3) then
		local vehicle = getPedOccupiedVehicle(player)
		if vehicle and tonumber(getElementData(vehicle, "costeRevisionPiezas")) >= 0 then
			if exports.items:has(player, 34) then
				local item, slot, v = exports.items:has(player, 34)
				local valueAQuitar = tonumber(getElementData(vehicle, "costeRevisionPiezas"))
				local vehicleID = getElementData(vehicle, "idveh")
				if valueAQuitar > 0 then
					if valueAQuitar > v.value then
						outputChatBox("¡No tienes suficientes piezas! Revisión cancelada.", player, 255, 0, 0)
					elseif valueAQuitar == v.value then
						exports.items:take(player, slot)
						removeElementData(vehicle, "costeRevisionPiezas")
						local estado = exports.vehicles_auxiliar:getRevisionesPendientes(vehicleID) or {}
						for i=1, 9 do
							if estado[i] == 1 or estado[i] == 2 then
								exports.sql:query_insertid("INSERT INTO `vehicles_averias` (`registroID`, `vehicleID`, `operacionID`, `mecanicoID`, `fecha`) VALUES (NULL, '"..vehicleID.."', '"..i.."', '"..exports.players:getCharacterID(player).."', CURRENT_TIMESTAMP)")
							end
						end
						removeElementData(vehicle, "averiado")
						removeElementData(vehicle, "chivato")
						outputChatBox("Has confirmado la revision descrita. Coste: "..tostring(valueAQuitar).." piezas.", player, 0, 255, 0)
					elseif valueAQuitar < v.value then
						local valueADevolver = v.value-valueAQuitar
						exports.items:take(player, slot)
						exports.items:give(player, 34, tonumber(valueADevolver))
						local estado = exports.vehicles_auxiliar:getRevisionesPendientes(vehicleID) or {}
						for i=1, 8 do
							if estado[i] == 1 or estado[i] == 2 then
								exports.sql:query_insertid("INSERT INTO `vehicles_averias` (`registroID`, `vehicleID`, `operacionID`, `mecanicoID`, `fecha`) VALUES (NULL, '"..vehicleID.."', '"..i.."', '"..exports.players:getCharacterID(player).."', CURRENT_TIMESTAMP)")
							end
						end
						removeElementData(vehicle, "costeRevisionPiezas")
						removeElementData(vehicle, "averiado")
						removeElementData(vehicle, "chivato")
						outputChatBox("Has confirmado la revision descrita. Coste: "..tostring(valueAQuitar).." piezas.", player, 0, 255, 0)
					end
				end
			else
				outputChatBox("¡No tienes suficientes piezas! Revisión cancelada.", player, 255, 0, 0)
			end
		end
	end
end
addCommandHandler("crevision", confirmarRevisionVehiculo)

-- Cambio de aceite
-- Cambio de aceite
local cambioAceiteEnProgreso = {} -- Para evitar cambios múltiples simultáneos

addEvent("mecanico:cambioAceite", true)
addEventHandler("mecanico:cambioAceite", root,
function(vehicle)
	if not isElement(vehicle) then return end
	if not exports.factions:isPlayerInFaction(source, 3) then
		outputChatBox("No eres mecánico.", source, 255, 0, 0)
		return
	end
	
	-- Verificar si el vehículo está detenido
	local sx, sy, sz = getElementVelocity(vehicle)
	local velocidad = (sx ^ 2 + sy ^ 2 + sz ^ 2) ^ (0.5)
	if tonumber(velocidad * 180) > 2 then
		outputChatBox("El vehículo debe estar completamente detenido para cambiar el aceite.", source, 255, 0, 0)
		return
	end
	
	-- Verificar si ya hay un cambio en progreso
	if cambioAceiteEnProgreso[vehicle] then
		outputChatBox("Ya hay un cambio de aceite en progreso en este vehículo.", source, 255, 0, 0)
		return
	end
	
	-- Verificar si tiene suficientes piezas
	local totalPiezas = getPiezasTotales(source)
	if totalPiezas < 4 then
		outputChatBox("No tienes suficientes piezas. Necesitas 4 piezas (tienes " .. tostring(totalPiezas) .. ").", source, 255, 0, 0)
		return
	end
	
	-- ❌ ELIMINAMOS LA VERIFICACIÓN DE MOTOR DAÑADO - AHORA SE PUEDE CAMBIAR ACEITE AUNQUE ESTÉ DAÑADO
	-- if getElementData(vehicle, "motor_danado") then
	--     outputChatBox("No puedes cambiar el aceite de un motor dañado. Primero repara el motor.", source, 255, 0, 0)
	--     return
	-- end
	
	-- Marcar que está en progreso
	cambioAceiteEnProgreso[vehicle] = source
	
	-- Iniciar la barra de progreso en el cliente
	triggerClientEvent(source, "mecanico:iniciarProgresoAceite", source, vehicle)
	
	outputChatBox("Iniciando cambio de aceite... Espera 5 segundos.", source, 0, 255, 0)
end)

addEvent("mecanico:completarCambioAceite", true)
addEventHandler("mecanico:completarCambioAceite", root,
function(vehicle)
	if not isElement(vehicle) then return end
	
	-- Verificar que este jugador sea el que inició el cambio
	if cambioAceiteEnProgreso[vehicle] ~= source then
		return
	end
	
	-- Limpiar el progreso
	cambioAceiteEnProgreso[vehicle] = nil
	
	-- Verificar si sigue siendo mecánico
	if not exports.factions:isPlayerInFaction(source, 3) then
		outputChatBox("Ya no eres mecánico.", source, 255, 0, 0)
		return
	end
	
	-- Verificar si sigue teniendo las piezas (puede que las haya gastado en otro lado)
	local totalPiezas = getPiezasTotales(source)
	if totalPiezas < 4 then
		outputChatBox("No tienes suficientes piezas. Necesitas 4 piezas (tienes " .. tostring(totalPiezas) .. ").", source, 255, 0, 0)
		return
	end
	
	-- Verificar si el vehículo sigue existiendo y está detenido
	if not isElement(vehicle) then
		outputChatBox("El vehículo ya no existe.", source, 255, 0, 0)
		return
	end
	
	local sx, sy, sz = getElementVelocity(vehicle)
	local velocidad = (sx ^ 2 + sy ^ 2 + sz ^ 2) ^ (0.5)
	if tonumber(velocidad * 180) > 2 then
		outputChatBox("El vehículo se ha movido durante el cambio. Operación cancelada.", source, 255, 0, 0)
		return
	end
	
	-- Quitar las piezas
	if quitarPiezas(source, 4) then
		-- Restablecer el aceite al 100%
		setElementData(vehicle, "oil_level", 100)
		
		-- Limpiar datos relacionados con el aceite
		removeElementData(vehicle, "km_sin_aceite_inicio")
		
		-- 🛠️ Si el motor estaba dañado, también lo reparamos al cambiar el aceite
		if getElementData(vehicle, "motor_danado") then
			removeElementData(vehicle, "motor_danado")
			outputChatBox("El motor estaba dañado pero al cambiar el aceite ha vuelto a funcionar.", source, 0, 255, 0)
			
			-- Notificar al conductor también
			local driver = getVehicleController(vehicle)
			if driver and driver ~= source then
				outputChatBox("El mecánico ha reparado el motor de tu vehículo cambiando el aceite.", driver, 0, 255, 0)
			end
		end
		
		-- Aplicar el rendimiento completo nuevamente
		if getVehicleEngineState(vehicle) then
			triggerClientEvent("updateVehiclePerformance", resourceRoot, vehicle)
		end
		
		-- Mensajes
		outputChatBox("Has realizado el cambio de aceite correctamente.", source, 0, 255, 0)
		outputChatBox("Se te han descontado 4 piezas.", source, 0, 255, 0)
		
		-- Notificar al conductor si está en el vehículo y es diferente
		local driver = getVehicleController(vehicle)
		if driver and driver ~= source then
			outputChatBox("El mecánico ha realizado un cambio de aceite a tu vehículo.", driver, 0, 255, 0)
		end
		
		-- Efecto de sonido para el mecánico
		playSoundFrontEnd(source, 46)
		
		-- Opcional: efecto de humo o partículas
		local x, y, z = getElementPosition(vehicle)
		fxAddSparks(x, y, z + 0.5, 0, 0, 0, 5, 0, 0, 255, 255, 255)
		
		-- Registrar en log (opcional)
		outputDebugString("Mecánico " .. getPlayerName(source) .. " cambió aceite del vehículo ID " .. tostring(getElementData(vehicle, "idveh")), 3)
	else
		outputChatBox("Error al quitar las piezas. Operación cancelada.", source, 255, 0, 0)
	end
end)

-- Evento para cuando el vehículo se destruye o el jugador sale durante el progreso
addEventHandler("onVehicleDestroy", root,
function()
	if cambioAceiteEnProgreso[source] then
		local player = cambioAceiteEnProgreso[source]
		if isElement(player) then
			outputChatBox("El vehículo ha sido destruido durante el cambio de aceite.", player, 255, 0, 0)
		end
		cambioAceiteEnProgreso[source] = nil
	end
end)

addEventHandler("onPlayerQuit", root,
function()
	-- Limpiar cambios de aceite en progreso de este jugador
	for vehicle, player in pairs(cambioAceiteEnProgreso) do
		if player == source then
			cambioAceiteEnProgreso[vehicle] = nil
		end
	end
	cancelMecaWork(source)
end)

-- ============================================================================
-- Trabajos DX: 20s por cambio, validados en servidor
-- ============================================================================

local MECA_WORK_MS = 20 * 1000
local mecaWork = {}
local ARMOR_PRICE = { [1] = 500000, [2] = 1000000, [3] = 1500000, [4] = 2000000 }
local ARMOR_HP = { [1] = 400, [2] = 700, [3] = 1000, [4] = 1400 }

local WORK_LABEL = {
	repair = { [1] = "Reparando chasis", [2] = "Reparando motor" },
	wheel = "Cambiando rueda",
	oil = "Cambiando aceite",
	lock = "Cambiando cerradura",
	alarm = "Instalando alarma",
	gears = "Cambiando caja de marchas",
	fase = "Preparando mejora de fase",
	revision = "Revisando el vehículo",
	vinyl = "Aplicando vinilo",
	vinyl_save = "Pegando vinilo",
	sticker = "Pegando sticker",
	armor = "Instalando blindaje",
	color = "Pintando el vehículo",
	tunning_save = "Guardando tunning",
}

function cancelMecaWork(player, reason)
	local st = mecaWork[player]
	if not st then
		return
	end
	if isTimer(st.timer) then
		killTimer(st.timer)
	end
	if isTimer(st.check) then
		killTimer(st.check)
	end
	if st.kind == "oil" and isElement(st.vehicle) then
		cambioAceiteEnProgreso[st.vehicle] = nil
	end
	mecaWork[player] = nil
	if isElement(player) then
		triggerClientEvent(player, "mecanicoDX:workEnd", resourceRoot, false, reason or "Trabajo cancelado.")
	end
end

local function canMecaWorkNow(player)
	if not isElement(player) then
		return false
	end
	if exports.factions:isPlayerInFaction(player, 3) then
		return getElementData(player, "dutym") and true or false
	end
	return isPlayerAdminOrGod(player) and canUseMecanicoPanel(player)
end

local function getMecaWorkVehicle(player)
	local v = getPedOccupiedVehicle(player)
	if isElement(v) then
		return v
	end
	v = getElementData(player, "meca:armorVeh")
	if isElement(v) then
		return v
	end
	return nil
end

local function nearWorkVehicle(player, vehicle)
	if not isElement(player) or not isElement(vehicle) then
		return false
	end
	if getPedOccupiedVehicle(player) == vehicle then
		return true
	end
	local px, py, pz = getElementPosition(player)
	local x, y, z = getElementPosition(vehicle)
	return getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= 8
end

local function workLabel(kind, a)
	local lab = WORK_LABEL[kind]
	if type(lab) == "table" then
		return lab[tonumber(a) or 1] or "Trabajando..."
	end
	if kind == "armor" and tonumber(a) == 0 then
		return "Quitando blindaje"
	end
	if kind == "vinyl" and tonumber(a) == -1 then
		return "Quitando vinilo"
	end
	if kind == "sticker" and (a == 0 or (type(a) == "table" and #a == 0)) then
		return "Quitando stickers"
	end
	return lab or "Trabajando..."
end

local function applyMecaWork(player, st)
	if not isElement(player) or not st then
		return
	end
	local vehicle = st.vehicle
	if not isElement(vehicle) or not nearWorkVehicle(player, vehicle) then
		outputChatBox("Te alejaste del vehículo. Trabajo cancelado.", player, 255, 80, 80)
		return
	end
	if not canMecaWorkNow(player) then
		outputChatBox("Ya no puedes usar el taller.", player, 255, 80, 80)
		return
	end

	local kind, a, b, c, d = st.kind, st.a, st.b, st.c, st.d
	if kind == "repair" and tonumber(a) == 2 then
		if not getElementData(vehicle, "motor_danado") and getElementHealth(vehicle) >= 850 then
			outputChatBox("El motor está en buen estado. No necesita reparación.", player, 80, 220, 120)
			if isElement(player) then
				triggerClientEvent(player, "mecanicoDX:workEnd", resourceRoot, true, "")
			end
			return
		end
	end
	if kind == "repair" then
		triggerEvent("mecanico:repair", player, tonumber(a))
	elseif kind == "wheel" then
		triggerEvent("mecanico:repair_rueda", player, tonumber(a))
	elseif kind == "oil" then
		cambioAceiteEnProgreso[vehicle] = player
		triggerEvent("mecanico:completarCambioAceite", player, vehicle)
	elseif kind == "lock" then
		triggerEvent("mecanico:cerradura", player)
	elseif kind == "alarm" then
		triggerEvent("mecanico:alarma", player)
	elseif kind == "gears" then
		triggerEvent("mecanico:marchas", player, tonumber(a))
	elseif kind == "fase" then
		triggerEvent("mecanico:mejora", player, tonumber(a))
	elseif kind == "revision" then
		triggerEvent("mecanico:revision", player)
	elseif kind == "vinyl" then
		local vin = tonumber(a)
		if vin == -1 then
			triggerEvent("mecanico:quitarviniloS", player)
		else
			triggerEvent("mecanico:vinilos2", player, vin)
		end
	elseif kind == "vinyl_save" then
		local vin = tonumber(a)
		local vehicle = st.vehicle
		if vin == nil or vin < 0 or vin > 2 then
			outputChatBox("Vinilo no válido.", player, 255, 80, 80)
		elseif quitarPiezas(player, 200) then
			setVehiclePaintjob(vehicle, vin)
			removeElementData(vehicle, "inVinilos")
			exports.vehicles_auxiliar:saveVinilos(vehicle)
			outputChatBox("Has instalado el vinilo por 200 piezas.", player, 80, 220, 120)
		else
			outputChatBox("No tienes las 200 piezas necesarias. Utiliza /comprarpiezas", player, 255, 0, 0)
			exports.vehicles_auxiliar:applyTunning(vehicle)
		end
	elseif kind == "sticker" then
		local res = getResourceFromName("veh_stickers")
		if not res or getResourceState(res) ~= "running" or not exports.veh_stickers.applyVehicleStickers then
			outputChatBox("El sistema de stickers no está iniciado.", player, 255, 80, 80)
		else
			local layers = a
			if layers == 0 or layers == nil then
				layers = {}
			end
			if type(layers) ~= "table" then
				layers = { { id = tonumber(a) or 0, ox = tonumber(b) or 0, oy = tonumber(c) or 0, pos = "door" } }
			end
			local allowed = {
				[0] = true, [1] = true, [5] = true, [7] = true, [11] = true, [12] = true,
				[13] = true, [14] = true, [15] = true, [100] = true,
			}
			local okList = true
			for i = 1, #layers do
				local sid = tonumber(layers[i] and layers[i].id) or 0
				if sid ~= 0 and not allowed[sid] then
					okList = false
					break
				end
			end
			if not okList then
				outputChatBox("Ese sticker no está en el taller.", player, 255, 80, 80)
			else
				local n = #layers
				local cost = (n == 0) and 10 or math.max(20, n * 20)
				if quitarPiezas(player, cost) then
					if exports.veh_stickers:applyVehicleStickers(vehicle, layers) then
						outputChatBox(n == 0 and "Stickers quitados." or ("Stickers instalados (" .. n .. " capas)."), player, 80, 220, 120)
					else
						outputChatBox("No se pudieron pegar los stickers.", player, 255, 80, 80)
					end
				else
					outputChatBox("No tienes las " .. cost .. " piezas necesarias.", player, 255, 0, 0)
				end
			end
		end
	elseif kind == "color" then
		triggerEvent("onChangeVehicleColor", player, tonumber(a), tonumber(b), tonumber(c), tonumber(d))
	elseif kind == "tunning_save" then
		triggerEvent("mecanico:savetunning", player, vehicle, a, b, tonumber(c) or 0)
	elseif kind == "armor" then
		local lv = tonumber(a) or 0
		if lv == 0 then
			if getElementData(vehicle, "BlindajeVehicular") then
				removeElementData(vehicle, "BlindajeVehicular")
				outputChatBox("> Blindaje removido con éxito.", player, 0, 255, 0)
			else
				outputChatBox("Este vehículo no tiene blindaje.", player, 255, 180, 80)
			end
		else
			local price = ARMOR_PRICE[lv]
			local hp = ARMOR_HP[lv]
			if not price then
				return
			end
			if getPlayerMoney(player) < price then
				outputChatBox("Dinero insuficiente.", player, 255, 0, 0)
				return
			end
			if exports.players:takeMoney(player, price) then
				setElementData(vehicle, "BlindajeVehicular", { lv, hp, hp })
				outputChatBox("> Blindaje nv." .. tostring(lv) .. " aplicado.", player, 0, 255, 0)
			end
		end
	end
	if isElement(player) then
		triggerClientEvent(player, "mecanicoDX:workEnd", resourceRoot, true, "")
	end
end

addEvent("mecanicoDX:work", true)
addEventHandler("mecanicoDX:work", root, function(kind, a, b, c, d)
	local player = client
	if not isElement(player) or player ~= source then
		return
	end
	if type(kind) ~= "string" or not WORK_LABEL[kind] then
		return
	end
	if not canMecaWorkNow(player) then
		outputChatBox("Debes estar de servicio de mecánico.", player, 255, 0, 0)
		return
	end
	if mecaWork[player] then
		outputChatBox("Ya hay un trabajo en curso.", player, 255, 180, 80)
		return
	end

	local vehicle = getMecaWorkVehicle(player)
	if not isElement(vehicle) then
		outputChatBox("No hay un vehículo para trabajar.", player, 255, 0, 0)
		return
	end
	if not nearWorkVehicle(player, vehicle) then
		outputChatBox("Acércate al vehículo.", player, 255, 0, 0)
		return
	end
	if getVehicleController(vehicle) == player then
		local sx, sy, sz = getElementVelocity(vehicle)
		local velocidad = (sx ^ 2 + sy ^ 2 + sz ^ 2) ^ 0.5
		if tonumber(velocidad * 180) > 2 then
			outputChatBox("El vehículo debe estar detenido.", player, 255, 0, 0)
			return
		end
	end

	local need = 0
	if kind == "repair" then
		need = (tonumber(a) == 2) and 3 or 2
	elseif kind == "wheel" or kind == "oil" then
		need = 4
	elseif kind == "lock" then
		need = 4
	elseif kind == "alarm" then
		need = 5
	elseif kind == "gears" then
		need = 100
	elseif kind == "vinyl" then
		need = (tonumber(a) == -1) and 50 or 0
	elseif kind == "vinyl_save" then
		need = 200
	elseif kind == "tunning_save" then
		need = math.max(0, tonumber(c) or 0)
	elseif kind == "sticker" then
		if a == 0 or a == nil or (type(a) == "table" and #a == 0) then
			need = 10
		elseif type(a) == "table" then
			need = math.max(20, #a * 20)
		else
			need = 20
		end
	elseif kind == "color" then
		local cid = tonumber(a)
		need = (cid == 1 and 4) or (cid == 2 and 3) or (cid == 3 and 2) or 0
	end
	local owner = tonumber(exports.vehicles:getOwner(vehicle) or 0)
	local stateVeh = owner == -1 or owner == -2 or owner == -5 or owner == -6 or owner == -8
	if need > 0 and not stateVeh then
		local have = getPiezasTotales(player)
		if have < need then
			outputChatBox("No tienes las " .. need .. " piezas necesarias (tienes " .. tostring(have) .. ").", player, 255, 0, 0)
			return
		end
	end
	if kind == "armor" then
		local lv = tonumber(a) or 0
		if lv > 0 and (not ARMOR_PRICE[lv] or getPlayerMoney(player) < ARMOR_PRICE[lv]) then
			outputChatBox("Dinero insuficiente para ese blindaje.", player, 255, 0, 0)
			return
		end
	end

	if kind == "oil" then
		cambioAceiteEnProgreso[vehicle] = player
	end

	local st = { kind = kind, a = a, b = b, c = c, d = d, vehicle = vehicle }
	st.check = setTimer(function()
		local cur = mecaWork[player]
		if not cur then
			return
		end
		if not isElement(player) or not isElement(vehicle) or not nearWorkVehicle(player, vehicle) then
			cancelMecaWork(player, "Te alejaste. El trabajo se canceló.")
		end
	end, 1000, 0)
	st.timer = setTimer(function()
		local cur = mecaWork[player]
		mecaWork[player] = nil
		if cur then
			if isTimer(cur.check) then
				killTimer(cur.check)
			end
			applyMecaWork(player, cur)
		end
	end, MECA_WORK_MS, 1)
	mecaWork[player] = st
	triggerClientEvent(player, "mecanicoDX:workStart", resourceRoot, workLabel(kind, a), MECA_WORK_MS)
end)

addEvent("mecanicoDX:cancel", true)
addEventHandler("mecanicoDX:cancel", root, function()
	local player = client
	if not isElement(player) or player ~= source then
		return
	end
	cancelMecaWork(player, "Trabajo cancelado.")
end)

addEventHandler("onVehicleExit", root, function(player)
	if mecaWork[player] then
		cancelMecaWork(player, "Bajaste del vehículo. El trabajo se canceló.")
	end
end)

addEvent("mecanicoDX:vinylPreview", true)
addEventHandler("mecanicoDX:vinylPreview", root, function(tipo)
	local player = client
	if not isElement(player) or player ~= source then
		return
	end
	if not canMecaWorkNow(player) then
		return
	end
	local vehicle = getPedOccupiedVehicle(player)
	if not isElement(vehicle) then
		return
	end
	tipo = tonumber(tipo)
	if tipo == nil or tipo < 0 or tipo > 2 then
		return
	end
	setElementData(vehicle, "inVinilos", true)
	setVehiclePaintjob(vehicle, tipo)
end)

addEvent("mecanicoDX:vinylCancel", true)
addEventHandler("mecanicoDX:vinylCancel", root, function()
	local player = client
	if not isElement(player) or player ~= source then
		return
	end
	local vehicle = getPedOccupiedVehicle(player)
	if isElement(vehicle) then
		removeElementData(vehicle, "inVinilos")
		exports.vehicles_auxiliar:applyTunning(vehicle)
	end
end)

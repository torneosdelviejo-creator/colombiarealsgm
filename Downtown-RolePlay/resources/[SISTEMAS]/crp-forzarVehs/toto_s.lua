local ITEM_FORZAR = 102
local ITEM_ROBAR = 128
local ITEM_CABLES = {107, 169}
local PRECIO_CABLE = 1500000

local VENTA_POS = {2467.7451171875, -944.3759765625, 80.090087890625}
local NPC_SKIN = 58
local NPC_ROT = 180
local NPC_INTERACT_DIST = 5

local vendorNpc = nil

local function crearNpcVenta()
	vendorNpc = createPed(NPC_SKIN, VENTA_POS[1], VENTA_POS[2], VENTA_POS[3], NPC_ROT)
	if not isElement(vendorNpc) then return end

	setElementFrozen(vendorNpc, true)
	setPedAnimation(vendorNpc, "COP_AMBIENT", "Coplook_loop", -1, true, true, false, true)
	setElementData(vendorNpc, "forzarVehs:npc", true)
end

local function estaCercaDelNpc(player)
	if not isElement(player) or not isElement(vendorNpc) then return false end
	if isPedInVehicle(player) then return false end

	local px, py, pz = getElementPosition(player)
	local nx, ny, nz = getElementPosition(vendorNpc)
	return getDistanceBetweenPoints3D(px, py, pz, nx, ny, nz) <= NPC_INTERACT_DIST
end

local function animarNpcVenta()
	if not isElement(vendorNpc) then return end

	setPedAnimation(vendorNpc, "DEALER", "DEALER_DEAL", 3000, false, true, false, true)
	setTimer(function()
		if isElement(vendorNpc) then
			setPedAnimation(vendorNpc, "COP_AMBIENT", "Coplook_loop", -1, true, true, false, true)
		end
	end, 3000, 1)
end

local function contarCables(player)
	local total = 0
	for _, itemId in ipairs(ITEM_CABLES) do
		total = total + (exports.items:count(player, itemId) or 0)
	end
	return total
end

local function quitarTodosCables(player)
	for _, itemId in ipairs(ITEM_CABLES) do
		while true do
			local tiene, slot = exports.items:has(player, itemId)
			if not tiene then break end
			exports.items:take(player, slot)
		end
	end
end
local TIEMPO_ACCION = 5000
local COOLDOWN_ACCION = 600000

local cooldownForzar = {}
local cooldownRobar = {}

local alertBlips = {}
local alertTimers = {}

function msg(p, text, r, g, b)
	outputChatBox("[FORZAR] "..text, p, r or 255, g or 255, b or 255)
end

function getVehiculoPorID(id)
	for _, veh in ipairs(getElementsByType("vehicle")) do
		if getElementData(veh, "idveh") == id then
			return veh
		end
	end
	return nil
end

function estaEnCapo(player, veh)
	local px, py, pz = getElementPosition(player)
	local m = getElementMatrix(veh)
	local fx = m[4][1] + m[2][1] * 2.5
	local fy = m[4][2] + m[2][2] * 2.5
	local fz = m[4][3]
	return getDistanceBetweenPoints3D(px, py, pz, fx, fy, fz) <= 1.5
end

function enviarAlertaForzar(player)
	local x, y, z = getElementPosition(player)

	if alertBlips[player] and isElement(alertBlips[player]) then
		destroyElement(alertBlips[player])
	end

	alertBlips[player] = createBlip(x, y, z, 20)
	setElementVisibleTo(alertBlips[player], root, false)

	for _, p in ipairs(getElementsByType("player")) do
		if exports.factions:isPlayerInFaction(p, 1) or exports.factions:isPlayerInFaction(p, 13) then
			setElementVisibleTo(alertBlips[player], p, true)
			outputChatBox("[ALERTA CLR] Alerta: Un jugador esta forzando un vehiculo. Revisa el F11.", p, 255, 80, 80)
		end
	end

	alertTimers[player] = setTimer(function(plr)
		if alertBlips[plr] and isElement(alertBlips[plr]) then
			destroyElement(alertBlips[plr])
			alertBlips[plr] = nil
		end
	end, 60000, 1, player)
end

addCommandHandler("forzar", function(player, cmd, id)
	id = tonumber(id)
	if not id then return msg(player,"Uso correcto: /forzar IDvehiculo",255,120,120) end
	if isPedInVehicle(player) then return msg(player,"Debes bajarte del vehiculo.",255,120,120) end

	local tiene, cantidad = exports.items:has(player, ITEM_FORZAR)
	if not tiene or cantidad <= 0 then return msg(player,"No tienes la herramienta necesaria.",255,120,120) end

	local vehiculo = getVehiculoPorID(id)
	if not vehiculo then return msg(player,"No existe ningun vehiculo con ese ID.",255,120,120) end

	local last = cooldownForzar[id]
	if last and getTickCount() - last < COOLDOWN_ACCION then
		local restante = math.ceil((COOLDOWN_ACCION - (getTickCount() - last)) / 60000)
		return msg(player,"Este vehiculo ya fue forzado. Espera "..restante.." minutos.",255,120,120)
	end

	if not estaEnCapo(player, vehiculo) then return msg(player,"Debes estar frente al capo del vehiculo.",255,120,120) end

	msg(player,"Forzando el capo del vehiculo...",120,255,120)

	enviarAlertaForzar(player)
	msg(player,"Se ha enviado aviso a las autoridades.",255,180,0)

	setElementFrozen(player,true)
	setPedAnimation(player,"BD_FIRE","wash_up",-1,true,false,false,false)
	triggerClientEvent(player, "forzar:sonidoStart", player)

	setTimer(function(plr, veh, idveh, cant)
		if not isElement(plr) or not isElement(veh) then return end

		setPedAnimation(plr)
		setElementFrozen(plr,false)
		triggerClientEvent(plr, "forzar:sonidoStop", plr)

		exports.items:take(plr, cant)
		setVehicleDoorOpenRatio(veh,0,1,500)
		setElementData(veh,"hood",true)

		if getElementData(veh,"havealarm") == true then
			triggerEvent("onVehicleRemoteAlarm", veh, plr)
		end

		cooldownForzar[idveh] = getTickCount()
		msg(plr,"Has forzado el capo correctamente.",120,255,120)
	end, TIEMPO_ACCION, 1, player, vehiculo, id, cantidad)
end)

addCommandHandler("robarcables", function(player, cmd, id)
	id = tonumber(id)
	if not id then return msg(player,"Uso correcto: /robarcables IDvehiculo",255,120,120) end
	if isPedInVehicle(player) then return msg(player,"Debes bajarte del vehiculo.",255,120,120) end

	local tiene, cantidad = exports.items:has(player, ITEM_ROBAR)
	if not tiene or cantidad <= 0 then return msg(player,"No tienes la herramienta necesaria.",255,120,120) end

	local vehiculo = getVehiculoPorID(id)
	if not vehiculo then return msg(player,"No existe ningun vehiculo con ese ID.",255,120,120) end
	if not getElementData(vehiculo,"hood") then return msg(player,"El capo del vehiculo debe estar abierto.",255,120,120) end

	local last = cooldownRobar[id]
	if last and getTickCount() - last < COOLDOWN_ACCION then
		local restante = math.ceil((COOLDOWN_ACCION - (getTickCount() - last)) / 60000)
		return msg(player,"Este vehiculo ya fue robado. Espera "..restante.." minutos.",255,120,120)
	end

	if not estaEnCapo(player, vehiculo) then return msg(player,"Debes estar frente al capo del vehiculo.",255,120,120) end

	msg(player,"Robando cables del vehiculo...",120,255,120)

	setElementFrozen(player,true)
	setPedAnimation(player,"BD_FIRE","wash_up",-1,true,false,false,false)
	triggerClientEvent(player, "cortar:sonidoStart", player)

	setTimer(function(plr, veh, idveh, cant)
		if not isElement(plr) or not isElement(veh) then return end

		setPedAnimation(plr)
		setElementFrozen(plr,false)
		triggerClientEvent(plr, "cortar:sonidoStop", plr)

		exports.items:take(plr, cant)
		exports.items:give(plr, ITEM_CABLES[1], 1)

		setElementData(veh,"cables_robados",true)
		setElementData(veh,"motorDaniado",true)
		setVehicleEngineState(veh,false)
        setElementHealth(veh, 300)

		cooldownRobar[idveh] = getTickCount()
		msg(plr,"Has robado cables del vehiculo.",120,255,120)
	end, TIEMPO_ACCION, 1, player, vehiculo, id, cantidad)
end)

addEventHandler("onVehicleEngineStart", root, function(player)
	if getElementData(source,"motorDaniado") then
		cancelEvent()
		setVehicleEngineState(source,false)
		msg(player,"Tu vehiculo le robaron los cables. Llama a un mecanico para que funcione.", 255, 80, 80)
	end
end)

addEventHandler("onVehicleEnter", root, function(player, seat)
	if seat ~= 0 then return end
	if getElementData(source,"motorDaniado") then
		setTimer(function(veh)
			if isElement(veh) then
				setVehicleEngineState(veh,false)
			end
		end, 200, 1, source)
	end
end)

addEvent("forzarVehs:requestVentaInfo", true)
addEventHandler("forzarVehs:requestVentaInfo", root, function()
	local p = client
	if not isElement(p) then return end
	if not estaCercaDelNpc(p) then
		return msg(p, "Debes estar cerca del comprador de cables.", 255, 120, 120)
	end

	local cantidad = contarCables(p)
	triggerClientEvent(p, "forzarVehs:ventaInfo", p, cantidad, PRECIO_CABLE)
end)

addEvent("vender:cables", true)
addEventHandler("vender:cables", root, function()
	local p = client
	if not isElement(p) then return end
	if not estaCercaDelNpc(p) then
		return msg(p, "Debes estar cerca del comprador de cables.", 255, 120, 120)
	end

	local cantidad = contarCables(p)
	if cantidad <= 0 then
		return msg(p, "No tienes cables para vender.", 255, 120, 120)
	end

	quitarTodosCables(p)

	local total = cantidad * PRECIO_CABLE
	givePlayerMoney(p, total)
	msg(p, "Vendiste " .. cantidad .. " cable(s) por $" .. total .. ".", 120, 255, 120)

	animarNpcVenta()
	triggerClientEvent(p, "ventaCablesCorrecta", p, cantidad, total)
end)

addEventHandler("onResourceStart", resourceRoot, function()
	crearNpcVenta()
end)
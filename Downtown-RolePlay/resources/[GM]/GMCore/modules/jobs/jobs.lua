function conseguirEmpleo (job)
	local actualjob = exports.players:getJob(source)
	if exports.players:setJob(source, job) then
		if job == "limpieza" then
			if job ~= actualjob then
			outputChatBox("[English] Ricardo Edmundo dice: Enhorabuena. Ya eres parte de esta empresa.", source, 230, 230, 230 )
			outputChatBox("Ricardo Edmundo le entrega las llaves del vehículo a "..getPlayerName(source):gsub("_", " "), source, 255, 40, 80)
			else
			outputChatBox("[English] Ricardo Edmundo dice: ¿Cómo dices? Si ya trabajas aquí...", source, 230, 230, 230 )
			outputChatBox("Ricardo Edmundo suspira", source, 255, 40, 80)
			end
		elseif job == "pescador" then
			if job ~= actualjob then
			outputChatBox("[English] John Pescanova dice: Enhorabuena. Ya puedes salir a trabajar.", source, 230, 230, 230 )
			outputChatBox("John Pescanova le entrega las llaves del barco a "..getPlayerName(source):gsub("_", " "), source, 255, 40, 80)
			else
			outputChatBox("[English] John Pescanova dice: ¿Cómo dices? Si ya trabajas aquí...", source, 230, 230, 230 )
			outputChatBox("John Pescanova suspira", source, 255, 40, 80)
			end
		elseif job == "repartidor" then
			if job ~= actualjob then
			outputChatBox("[English] Pedro Hidalgo dice: De puta madre, colega. Ya sabes, a currar.", source, 230, 230, 230 )
			outputChatBox("Pedro Hidalgo dice: ves al check point del estacionamiento. le entrega las llaves del vehículo a "..getPlayerName(source):gsub("_", " "), source, 255, 40, 80)
			else
			outputChatBox("[English] Pedro Hidalgo dice: ¿Qué dices, tronco? Si ya trabajas aquí...", source, 230, 230, 230 )
			outputChatBox("Pedro Hidalgo suspira", source, 255, 40, 80)
			end
		elseif job == "conductor" then
			if job ~= actualjob then
			outputChatBox("[English] Antonio Kelvin dice: Enhorabuena. Ya puedes salir a trabajar.", source, 230, 230, 230 )
			outputChatBox("Antonio Kelvin le entrega las llaves del vehículo a "..getPlayerName(source):gsub("_", " "), source, 255, 40, 80)
			else
			outputChatBox("[English] Antonio Kelvin dice: ¿Cómo dices? Si ya trabajas aquí...", source, 230, 230, 230 )
			outputChatBox("Antonio Kelvin suspira", source, 255, 40, 80)
		   end
		elseif job == "butanero" then
			if job ~= actualjob then
			outputChatBox("[English] Daniel Martinez dice: Enhorabuena. Ya puedes salir a trabajar.", source, 230, 230, 230 )
			outputChatBox("Daniel Martinez le entrega las llaves del vehículo a "..getPlayerName(source):gsub("_", " "), source, 255, 40, 80)
			else
			outputChatBox("[English] Daniel Martinez dice: ¿Cómo dices? Si ya trabajas aquí...", source, 230, 230, 230 )
			outputChatBox("Daniel Martinez suspira", source, 255, 40, 80)
		   end
		elseif job == "basurero" then
			if job ~= actualjob then
			outputChatBox("[English] Aureliano Buendia dice: Enhorabuena. Ya puedes salir a trabajar.", source, 230, 230, 230 )
			outputChatBox("Aureliano Buendia dice: hablame en la base para elegir zona y sacar el camion.", source, 255, 40, 80)
			else
			outputChatBox("[English] Aureliano Buendia dice: ¿Cómo dices? Si ya trabajas aquí...", source, 230, 230, 230 )
			outputChatBox("Aureliano Buendia suspira", source, 255, 40, 80)
		   end
		end
	end
end
addEvent("onConseguirEmpleo", true)
addEventHandler("onConseguirEmpleo", getRootElement(), conseguirEmpleo)

function dejarEmpleo()
	if exports.players:setJob(source, nil) then
		outputChatBox("Has dejado tu trabajo correctamente ya no trabajas en está empresa", source, 0, 255, 0)
		outputChatBox("Si quieres volver a trabajar con nosotros no dudes en venir!", source, 0, 255, 0)
	else
		outputChatBox("Ha ocurrido un error. Contacta con un staff lo antes posible.", source, 255, 0, 0)
	end
end
addEvent("onDejarEmpleo", true)
addEventHandler("onDejarEmpleo", getRootElement(), dejarEmpleo)

----  Martket vehs pizza

limpieza1 = createMarker (1350.8447265625, 353.15625, 20.090417861938 -1, "cylinder", 1.1, 0, 205, 255, 80 )   --- Ubicacion de market
-- Basurero: camión y turno en crp_bolsa_basura (NPC Aureliano Buendía)
pescador1 = createMarker (2121.875, -92.8212890625, 2.0039892196655 -1, "cylinder", 1.1, 0, 205, 255, 80 )   --- Ubicacion de market
----------------------------------------------

addEventHandler("onMarkerHit", limpieza1, 
function(player)
local actualjobR = exports.players:getJob(player)
	if actualjobR == "limpieza" then --- si el job es "repartido"
	local vehicle = getPedOccupiedVehicle(player)
    if not isElement(vehicle) then --------- Verifica si no esta en el elemento "vehicle"
    vehLimpieza = createVehicle ( 574, 1343.76953125, 347.830078125, 19.5546875)
    warpPedIntoVehicle(player, vehLimpieza)  --- Lo sube al vehiculo
  --- Cuando baje del veh
  addEventHandler('onVehicleExit', vehLimpieza, function(player)
  destroyElement(vehLimpieza)
  outputChatBox("((Has decendido del vehículo, ve a buscar otro!))", player, 255, 0, 0)
   end , false)
  ----------------------------------------------------
   else
   	outputChatBox("No puedes estar subido en un vehiculo!", player, 255, 0, 0)
   end
    else
	outputChatBox("No eres de limpieza!", player, 255, 0, 0)
   end
end)
------------------------------------------------------

addEventHandler("onMarkerHit", pescador1, 
function(player)
local actualjobR = exports.players:getJob(player)
	if actualjobR == "pescador" then --- si el job es "repartido"
	local vehicle = getPedOccupiedVehicle(player)
    if not isElement(vehicle) then --------- Verifica si no esta en el elemento "vehicle"
    vehPescador = createVehicle ( 453, 2104.609375, -78.744140625, 0.91937291622162)
    warpPedIntoVehicle(player, vehPescador)  --- Lo sube al vehiculo
  --- Cuando baje del veh
  addEventHandler('onVehicleExit', vehPescador, function(player)
  destroyElement(vehPescador)
  outputChatBox("((Has decendido del vehículo, ve a buscar otro!))", player, 255, 0, 0)
   end , false)
  ----------------------------------------------------
   else
   	outputChatBox("No puedes estar subido en un vehiculo!", player, 255, 0, 0)
   end
    else
	outputChatBox("No eres pescador!", player, 255, 0, 0)
   end
end)
------------------------------------------------------

-- John Pescanova: clic en el NPC abre el menú de empleo (gui → jobs_pescador)
local PedPescanova = nil

local function onPescadorNpcClick(button, state, player)
	if button ~= "left" or state ~= "up" then return end
	if not isElement(player) or getElementType(player) ~= "player" then return end
	local px, py, pz = getElementPosition(player)
	local ex, ey, ez = getElementPosition(source)
	if getDistanceBetweenPoints3D(px, py, pz, ex, ey, ez) > 5 then return end
	if getElementDimension(player) ~= getElementDimension(source) then return end
	if getElementInterior(player) ~= getElementInterior(source) then return end
	triggerClientEvent(player, "onAbrirJob", player, "pescador")
end

local function createPedPescanova()
	if PedPescanova and isElement(PedPescanova) then
		destroyElement(PedPescanova)
		PedPescanova = nil
	end
	PedPescanova = createPed(17, 2121.2, -94.0, 2.0039892196655, 200, false)
	if not PedPescanova then return end
	setElementData(PedPescanova, "npcname", "John Pescanova")
	setTimer(setElementFrozen, 2000, 1, PedPescanova, true)
	addEventHandler("onElementClicked", PedPescanova, onPescadorNpcClick, false)
end

addEventHandler("onPedWasted", root, function()
	if source == PedPescanova then
		setTimer(createPedPescanova, 1500, 1)
	end
end)

addEventHandler("onResourceStart", resourceRoot, createPedPescanova)

addEventHandler("onResourceStop", resourceRoot, function()
	if PedPescanova and isElement(PedPescanova) then
		destroyElement(PedPescanova)
		PedPescanova = nil
	end
end)
------------------------------------------------------
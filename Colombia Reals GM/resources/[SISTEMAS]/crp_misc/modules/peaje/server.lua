local tollPrice = 250000
local allowedTypes = { ["Automobile"] = true, ["Bike"] = true, ["Quad"] = true, ["BMX"] = true }
local freeTypes = { ["Bike"] = true, ["Quad"] = true, ["BMX"] = true }
local FREE_FACTIONS = { 1, 2, 3, 13, 21 }

local peaje1E = createMarker(51.82986, -1528.76245, 5.27797, "cylinder", 7.2, 40, 0, 0, 0)
local peaje1S = createMarker(50.98717, -1534.35229, 5.09350, "cylinder", 7.2, 40, 0, 0, 0)

local barraPeaje1E, barraPeaje1S
local timerp1E, timerp1S

setTimer(function()
	barraPeaje1E = createObject(968, 51.82986, -1528.76245 - 0.55, 5.1, 0, 0, 260)
	barraPeaje1S = createObject(968, 50.98717, -1534.35229 + 0.55, 5.09350, 0, 90, 260)
end, 1500, 1)

local barreraPeaje = createObject(981, 53.0234375, -1520.4140625, 5.1813735961914, 0, 0, 354)
local barreraPeaje2 = createObject(981, 53.3701171875, -1543.251953125, 5.1696929931641, 0, 0, 354)
setElementFrozen(barreraPeaje, true)
setElementFrozen(barreraPeaje2, true)

local function isEmergencyFaction(player)
	for i = 1, #FREE_FACTIONS do
		if exports.factions:isPlayerInFaction(player, FREE_FACTIONS[i]) then
			return true
		end
	end
	return false
end

local function formatNumber(number, sep)
	local money = tostring(number)
	for _ = 1, money:len() / 3 do
		money = string.gsub(money, "^(-?%d+)(%d%d%d)", "%1" .. sep .. "%2")
	end
	return money
end

function openRamp(player)
	if isElementWithinMarker(player, peaje1E) then
		if getElementData(barraPeaje1E, "Estado") ~= "Abierto" and not isTimer(timerp1E) then
			timerp1E = setTimer(function() end, 400, 1)
			moveObject(barraPeaje1E, 400, 51.82986, -1528.76245 - 0.55, 5.1, 0, 90, 0)
			setElementData(barraPeaje1E, "Estado", "Abierto")
		end
	elseif isElementWithinMarker(player, peaje1S) then
		if getElementData(barraPeaje1S, "Estado") ~= "Abierto" and not isTimer(timerp1S) then
			timerp1S = setTimer(function() end, 400, 1)
			moveObject(barraPeaje1S, 400, 50.98717, -1534.35229 + 0.55, 5.09350, 0, -90, 0)
			setElementData(barraPeaje1S, "Estado", "Abierto")
		end
	end
end

local function onPeajeHit(hitElement, matchingDimension)
	if not matchingDimension then return end
	if getElementType(hitElement) ~= "player" then return end
	if not isPedInVehicle(hitElement) or getPedOccupiedVehicleSeat(hitElement) ~= 0 then return end

	local vehicle = getPedOccupiedVehicle(hitElement)
	if not vehicle then return end

	local vType = getVehicleType(vehicle)
	if not allowedTypes[vType] then
		outputChatBox("[Colombia Reals - Peajes] Este vehículo no es permitido. ¡Sal de aquí!", hitElement, 255, 0, 0)
		return
	end

	if freeTypes[vType] then
		outputChatBox("[Colombia Reals - Peajes]: Motocicletas no pagan, usa casco. ¡Feliz viaje!", hitElement, 20, 255, 20)
		openRamp(hitElement)
		setElementData(hitElement, "Estado:Peaje", true)
		return
	end

	if isEmergencyFaction(hitElement) then
		outputChatBox("[Colombia Reals - Peajes]: Servicios de emergencia no pagan. ¡Feliz viaje!", hitElement, 20, 255, 20)
		openRamp(hitElement)
		setElementData(hitElement, "Estado:Peaje", true)
		return
	end

	if not exports.players:takeMoney(hitElement, tollPrice) then
		outputChatBox("[Colombia Reals - Peajes] ¡No tienes dinero para pagar el peaje, regresa y quítate de la fila!. El precio es: $" .. formatNumber(tollPrice, ","), hitElement, 255, 0, 0)
		return
	end

	outputChatBox("[Colombia Reals - Peajes]: ¡Gracias por su pago de $" .. formatNumber(tollPrice, ",") .. "! ¡Feliz viaje!", hitElement, 20, 255, 20)
	openRamp(hitElement)
	setElementData(hitElement, "Estado:Peaje", true)
end

local function onPeajeLeave(leaveElement, matchingDimension)
	if not matchingDimension then return end
	if getElementType(leaveElement) ~= "player" or not isPedInVehicle(leaveElement) then return end
	if getElementData(leaveElement, "Estado:Peaje") ~= true then return end

	if source == peaje1E then
		if not isTimer(timerp1E) then
			moveObject(barraPeaje1E, 400, 51.82986, -1528.76245 - 0.55, 5.1, 0, -90, 0)
			setElementData(leaveElement, "Estado:Peaje", false)
			setElementData(barraPeaje1E, "Estado", "Cerrado")
		end
	elseif source == peaje1S then
		if not isTimer(timerp1S) then
			moveObject(barraPeaje1S, 400, 50.98717, -1534.35229 + 0.55, 5.09350, 0, 90, 0)
			setElementData(leaveElement, "Estado:Peaje", false)
			setElementData(barraPeaje1S, "Estado", "Cerrado")
		end
	end
end

addEventHandler("onMarkerHit", peaje1E, onPeajeHit)
addEventHandler("onMarkerHit", peaje1S, onPeajeHit)
addEventHandler("onMarkerLeave", peaje1E, onPeajeLeave)
addEventHandler("onMarkerLeave", peaje1S, onPeajeLeave)

-- Desbug barras: cada 10s (antes 5s), solo si existen
setTimer(function()
	if isElement(barraPeaje1E) and getElementData(barraPeaje1E, "Estado") ~= "Abierto" and not isTimer(timerp1E) then
		setElementRotation(barraPeaje1E, 0, 270, 260)
	end
	if isElement(barraPeaje1S) and getElementData(barraPeaje1S, "Estado") ~= "Abierto" and not isTimer(timerp1S) then
		setElementRotation(barraPeaje1S, 0, 90, 260)
	end
end, 10000, 0)

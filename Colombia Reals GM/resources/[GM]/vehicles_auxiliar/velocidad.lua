local mVelocidad =
{
	[ 445 ] = 10,
    [ 429 ] = 13.6,
	[ 506 ] = 15.39999961853,
	[ 565 ] = 12.2,
	[ 558 ] = 10.6,
	[ 602 ] = 11.12,
	[ 560 ] = 11,
	[ 439 ] = 8.199999809265,
	[ 550 ] = 10.4,
	[ 566 ] = 10,
	[ 451 ] = 10.8,
	[ 555 ] = 14.5, -- otro reducido de velocidad de 15 a 14.5
	[ 402 ] = 11.5,
	[ 603 ] = 11.8,
	[ 492 ] = 10,
	[ 587 ] = 12.4,
	[ 495 ] = 14.199999809265,
	[ 545 ] = 14,
	[ 559 ] = 18,
	[ 404 ] = 10.6,
	[ 479 ] = 8.4,
	[ 475 ] = 10.9,
	[ 405 ] = 10.3,
	[ 458 ] = 8.7,
	[ 426 ] = 9,
	[ 567 ] = 8.6000003814697,
	[ 419 ] = 10,
	[ 466 ] = 10.800000190735,
	[ 536 ] = 10,
	[ 585 ] = 10.7,
	[ 477 ] = 11.6,
	[ 529 ] = 8.9,
	[ 546 ] = 11.5,
	[ 467 ] = 9.7,
	[ 516 ] = 9.4,
	[ 547 ] = 10.8,
	[ 533 ] = 12.2,
	[ 576 ] = 9,
	[ 517 ] = 10.2,
	[ 540 ] = 8.9,
	[ 551 ] = 9.8000001907349,
	[ 421 ] = 9.6,
	[ 580 ] = 11.2,
	[ 561 ] = 9.7,
	[ 401 ] = 6.7,
	[ 589 ] = 12,
	[ 480 ] = 13.5,
	[ 527 ] = 9.4,
	[ 507 ] = 9,
	[ 562 ] = 12.3,
	[ 496 ] = 10.3,
	[ 474 ] = 7.7999998092651,
	[ 527 ] = 9.4,
	[ 489 ] = 10.5,
	[ 500 ] = 11.10000038147,
	[ 422 ] = 9.7,
	[ 518 ] = 9.7,
	[ 418 ] = 8.5,
	[ 543 ] = 13,
	[ 600 ] = 9.9,
	[ 413 ] = 9,
	[ 483 ] = 8.4000000953674,
	[ 508 ] = 7.8999999046326,
	[ 482 ] = 10.2,
	[ 440 ] = 8.1999998092651,
	[ 424 ] = 17,
	[ 471 ] = 14,
	[ 468 ] = 28,
	[ 581 ] = 36,
	[ 461 ] = 100,
	[ 522 ] = 36,
	[ 521 ] = 30,
	[ 586 ] = 21,
	[ 415 ] = 12.2,
	[ 579 ] = 11.5,
	[ 541 ] = 11.2, -- Posible averia, si antes tenia 11.5...
	[ 411 ] = 12.9,
	[ 601 ] = 60,
    [ 490 ] = 30,
    [ 461 ] = 34,
	
}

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

--[[function getVehicleHandlingProperty2( vehiculo, property )
    if isElement ( vehiculo ) and getElementType ( vehiculo ) == "vehicle" and type ( property ) == "string" then
		model = getElementModel(vehiculo)
		if mVelocidad[model] and property == "engineAcceleration" then
			return mVelocidad[model]
		else
			local handlingTable = getOriginalHandling ( model )
			local value = handlingTable[property]
			if value then
				return value
			end
		end
    end
    return false
end]]

local function tryLoadCrpHandling(veh)
	local res = getResourceFromName("crp-handlings")
	if res and getResourceState(res) == "running" then
		return exports["crp-handlings"]:loadHandling(veh)
	end
	return false
end

local function syncCrpBaseHandling(veh)
	local res = getResourceFromName("crp-handlings")
	if res and getResourceState(res) == "running" then
		local h = getVehicleHandling(veh)
		exports["crp-handlings"]:registerBaseHandling(veh, h.engineAcceleration, h.maxVelocity)
	end
end

function solicitarMejora (veh, tipo, fase)
	if veh and tipo then
		if not fase then fase = 0 end
		local pmejora = fase*1.6
		if tipo == 1 then -- Mejora de motor
			-- Parche para vehículos que se vuelven locos si tienen nitro (#1013)
			nitroC = nil
			local nitro = getVehicleUpgradeOnSlot(veh, 8)
			if nitro then
				nitroC = nitro
				removeVehicleUpgrade(veh, nitro)
			end
			-- Fin Parche
			if tryLoadCrpHandling(veh) then
				local mejora = getVehicleHandling(veh).engineAcceleration
				setVehicleHandling(veh, "engineAcceleration", tonumber(mejora + pmejora))
				syncCrpBaseHandling(veh)
			else
			local model = getElementModel(veh)
			if mVelocidad[model] then
				local mejora = mVelocidad[model]
				setVehicleHandling(veh, "engineAcceleration", tonumber(mejora+pmejora))
			else
				if model == 596 then -- POLICE LS
					setVehicleHandling(veh, "driveType", "awd")
					setVehicleHandling(veh, "engineAcceleration", 21)
					setVehicleHandling(veh, "maxVelocity", 220)
				elseif model == 598 then -- POLICE LV
					setVehicleHandling(veh, "driveType", "awd")
					setVehicleHandling(veh, "engineAcceleration", 21)
					setVehicleHandling(veh, "maxVelocity", 220)
				elseif model == 599 then -- POLICE  RANGER
					setVehicleHandling(veh, "driveType", "awd")
					setVehicleHandling(veh, "engineAcceleration", 21)
					setVehicleHandling(veh, "maxVelocity", 220)
				elseif model == 490 then --FBI RANCHER
					setVehicleHandling(veh, "driveType", "awd")
					setVehicleHandling(veh, "engineAcceleration", 20)
					setVehicleHandling(veh, "maxVelocity", 200)
				elseif model == 400 then
					setVehicleHandling(veh, "driveType", "awd")
					setVehicleHandling(veh, "engineAcceleration", 23)
					setVehicleHandling(veh, "maxVelocity", 230)
				elseif model == 438 then
					setVehicleHandling(veh, "driveType", "awd")
					setVehicleHandling(veh, "engineAcceleration", 21)
					setVehicleHandling(veh, "maxVelocity", 200)
				elseif model == 542 then
					setVehicleHandling(veh, "driveType", "awd")
					setVehicleHandling(veh, "engineAcceleration", 21)
					setVehicleHandling(veh, "maxVelocity", 200)
				elseif model == 502 then
					setVehicleHandling(veh, "driveType", "awd")
					setVehicleHandling(veh, "engineAcceleration", 30)
					setVehicleHandling(veh, "maxVelocity", 300)
				elseif model == 412 then
					setVehicleHandling(veh, "driveType", "awd")
					setVehicleHandling(veh, "engineAcceleration", 15)
					setVehicleHandling(veh, "maxVelocity", 200)

				elseif model == 428 then
					setVehicleHandling(veh, "driveType", "awd")
					setVehicleHandling(veh, "engineAcceleration", 22)
					setVehicleHandling(veh, "maxVelocity", 210)
				elseif model == 509 or model == 481 then
					setVehicleHandling(veh, "maxVelocity", 50)
				elseif model == 510 then
					setVehicleHandling(veh, "maxVelocity", 50)
				elseif model == 523 then
					setVehicleHandling(veh, "engineAcceleration", 52)
				else
					local mejora = getVehicleHandlingProperty(veh, "engineAcceleration")
					setVehicleHandling(veh, "engineAcceleration", tonumber(mejora+pmejora))
				end
			end
			end
			-- Parche para vehículos que se vuelven locos si tienen nitro (#1013)
			if nitroC then
				addVehicleUpgrade(veh, nitroC)
			end
			-- Fin Parche
			return true
		elseif tipo == 2 then -- Mejora de frenos
			if tryLoadCrpHandling(veh) then
				local base = tonumber(getVehicleHandling(veh).brakeDeceleration) or 0
				setVehicleHandling(veh, "brakeDeceleration", base + pmejora)
			else
				local original = tonumber(getVehicleHandlingProperty(veh, "brakeDeceleration")) or 0
				local current = tonumber(getVehicleHandling(veh).brakeDeceleration) or original
				local base = math.max(original, current)
				setVehicleHandling(veh, "brakeDeceleration", base + pmejora)
			end
			return true
		end
	else 
		return false
	end
end

function resolicitarMejora (vehicle)
	solicitarMejora(vehicle, 1, getElementData(vehicle, "fasemotor"))
	solicitarMejora(vehicle, 2, getElementData(vehicle, "fasefrenos"))
end

function resolicitarMejoraUser (player)
	local vehicle = getPedOccupiedVehicle(player)
	if not vehicle then outputChatBox("Debes de estar en un vehículo.", player, 255, 0, 0) return end
	solicitarMejora(vehicle, 1, getElementData(vehicle, "fasemotor"))
	solicitarMejora(vehicle, 2, getElementData(vehicle, "fasefrenos"))
	outputChatBox("Su vehiculo ha sido refaseado.", player, 0, 255, 0)
end
--addCommandHandler("refaseo", resolicitarMejoraUser)

function aplicarVelocidades ()
	for k, v in ipairs(getElementsByType("vehicle")) do
		resolicitarMejora(v, true)
	end
end
addEventHandler("onResourceStart", getResourceRootElement(getThisResource()), aplicarVelocidades)


function limitadorDeVelocidad (player, cmd, kms)
	if not getPedOccupiedVehicle(player) then return end
	if not getVehicleController(getPedOccupiedVehicle(player)) then return end
	local vehicle = getPedOccupiedVehicle(player)
	local conductor = getVehicleController(vehicle)
	if not kms or not tonumber(kms) then outputChatBox("Sintaxis: /limitador [velocidad máxima, mínimo 40]", player, 255, 255, 255) return end
	if vehicle and conductor and player == conductor then
		if getVehicleType(vehicle) == "BMX" then outputChatBox("No puedes usar /limitador en una bicicleta.", player, 255, 0, 0) return end
		-- Parche para vehículos que se vuelven locos si tienen nitro (#1013)
		nitroC = nil
		local nitro = getVehicleUpgradeOnSlot(vehicle, 8)
		if nitro then
			nitroC = nitro
			removeVehicleUpgrade(vehicle, nitro)
		end
		-- Fin Parche
		if tonumber(kms) < 40 and tonumber(kms) ~= 0 then outputChatBox("El mínimo permitido es de 40 KM/H.", player, 255, 0, 0) return end
		if tonumber(kms) > 125 then outputChatBox("El límite máximo para el limitador es de 125.", player, 255, 0, 0) return end
		if tonumber(kms) == 0 then 
			setVehicleHandling(vehicle, "maxVelocity", getVehicleHandlingProperty(vehicle, "maxVelocity")) 
			outputChatBox("Has desactivado el limitador.", player, 255, 255, 255) 
			return
		end
		local m = ((tonumber(kms+9))*199)/227
		if getVehicleHandlingProperty(vehicle, "maxVelocity") >= m and kms and tonumber(kms) >= 0 then
			setVehicleHandling(vehicle, "maxVelocity", m)
			outputChatBox("Su velocidad ha sido #FF0000limitada #FFFFFF a #00FF00 "..tostring(kms)..".", player, 255, 255, 255, true)
		else
			outputChatBox("¡Tu vehículo no tiene tanta velocidad máxima!", player, 255, 0, 0)
		end
		-- Parche para vehículos que se vuelven locos si tienen nitro (#1013)
		if nitroC then
			addVehicleUpgrade(vehicle, nitroC)
		end
		-- Fin Parche
	end
end
addCommandHandler("limitador", limitadorDeVelocidad)
--[[
  Expulsión / heridas por choque fuerte (sin cinturón / moto).
  IMPORTANTE: con triggerServerEvent desde el cliente, "source" es el JUGADOR, no el vehículo.
  El vehículo debe venir en los argumentos (último parámetro).
  Válido para conductor y pasajeros: cada cliente envía su propio evento; el servidor valida que
  ese jugador vaya en el vehículo indicado.
]]

-- Evita varios triggerServerEvent seguidos (mismo choque, rebotes) que apilan % y matan con el daño nativo del GTA.
local lastMotoCrashServerTick = setmetatable({}, { __mode = "k" })
local MOTO_CRASH_DEBOUNCE_MS = 1600
-- Tras aplicar el % del script, no bajar de aquí en moto <200 km/h: el motor del juego suele sumar daño extra y te deja wasted + muerto RP.
local MOTO_MIN_HP_AFTER_SCRIPT = 24

local function throwPlayerThroughWindow(x, y, z, veh, speedFromClient)
	if not client or not isElement(client) then
		return
	end
	if not veh or getElementType(veh) ~= "vehicle" or not isElement(veh) then
		return
	end

	-- Anti-spoof: el jugador que disparó el evento debe ir realmente en ese vehículo
	-- (conductor o copiloto; antes solo se aceptaba el asiento 0 y los pasajeros no sufrían nada).
	if getPedOccupiedVehicle(client) ~= veh then
		return
	end

	local occupant = client

	-- Verificar protecciones
	local hasHelmet = getElementData(occupant, "player.casco") == true
	local hasSeatbelt = getElementData(occupant, "player.cinturon") == true
	
	if getElementData(occupant, "eINT") then
		return
	end
	if getElementData(occupant, "duty") == true then
		return
	end

	local x1, y1, z1 = tonumber(x), tonumber(y), tonumber(z)
	if not x1 or not y1 or not z1 then
		return
	end
	if x1 ~= x1 or y1 ~= y1 or z1 ~= z1 then
		return
	end -- NaN

	-- Velocidad: el cliente manda la del instante del choque (importante para pasajeros; en servidor a veces ya bajó).
	local vx, vy, vz = getElementVelocity(veh)
	local speedSrv = (vx^2 + vy^2 + vz^2)^0.5 * 180
	local speedCli = tonumber(speedFromClient)
	local speedKmh = speedSrv
	if speedCli and speedCli >= 30 and speedCli <= 320 then
		speedKmh = math.max(speedCli, speedSrv)
	end
	
	local vehicleModel = getElementModel(veh)
	
	-- Detectar si es moto
	local isMotorcycle = false
	local motos = {
		461, 462, 463, 468, 471, 509, 510, 521, 522, 523, 581, 586
	}
	for _, model in ipairs(motos) do
		if vehicleModel == model then
			isMotorcycle = true
			break
		end
	end
	-- BMX, quads y modelos custom “Bike” en cliente: la lista de IDs no basta
	if not isMotorcycle and type(getVehicleType) == "function" then
		local vt = getVehicleType(veh)
		if vt == "Bike" or vt == "BMX" or vt == "Quad" then
			isMotorcycle = true
		end
	end

	--- Daño % de vida actual por choque en MOTO (solo si velocidad < 200; >=200 va a expulsión catastrófica).
	--- Por debajo de 100 km/h: menos del 5%. De 100 en adelante cada tramo de 20 km/h suma +10% (100–120 → 10%, …, 180–200 → 50%).
	local function motorcycleDamagePercentForSpeed(speed, helmet)
		local pct
		if speed >= 180 then
			pct = 0.50
		elseif speed >= 160 then
			pct = 0.40
		elseif speed >= 140 then
			pct = 0.30
		elseif speed >= 120 then
			pct = 0.20
		elseif speed >= 100 then
			pct = 0.10
		elseif speed >= 40 then
			pct = 0.04 -- < 5%
		else
			return nil -- sin daño por script (golpe muy leve)
		end
		if helmet then
			pct = math.max(0.02, pct - 0.02)
		end
		return pct
	end

	-- SI TIENE CINTURÓN EN UN COCHE, NO SALE VOLANDO NI SUFRE DAÑO GRAVE
	if not isMotorcycle and hasSeatbelt then
		-- Con cinturón, solo daño mínimo o nulo según la velocidad
		if speedKmh >= 200 then
			-- Aunque tenga cinturón, a 200km/h el impacto es muy fuerte
			local damagePercent = 0.10 -- Solo 10% de daño con cinturón
			local currentHealth = getElementHealth(occupant)
			local damage = currentHealth * damagePercent
			local newHealth = currentHealth - damage
			
			pcall(function()
				exports.chat:me(occupant, "sufre un fuerte impacto en su " .. tostring(getVehicleNameFromModel(vehicleModel)) .. " a " .. math.floor(speedKmh) .. " km/h, pero el cinturón le salva de lo peor.")
			end)
			
			setTimer(function(occ)
				if not isElement(occ) then return end
				setElementHealth(occ, newHealth)
				outputChatBox("🚗 IMPACTO A ALTA VELOCIDAD (" .. math.floor(speedKmh) .. " km/h)", occ, 255, 100, 0)
				outputChatBox("El cinturón te ha salvado la vida. Has recibido " .. math.floor(damage) .. " puntos de daño por el latigazo.", occ, 255, 100, 0)
				setPedAnimation(occ, "ped", "FLOOR_hit_f", 1500, false, true, false, false)
			end, 100, 1, occupant)
			
		elseif speedKmh >= 130 then
			-- Daño muy leve con cinturón
			local damagePercent = 0.05
			local currentHealth = getElementHealth(occupant)
			local damage = currentHealth * damagePercent
			local newHealth = currentHealth - damage
			
			pcall(function()
				exports.chat:me(occupant, "sufre un golpe en su " .. tostring(getVehicleNameFromModel(vehicleModel)) .. ", pero el cinturón lo sujeta firmemente.")
			end)
			
			setTimer(function(occ)
				if not isElement(occ) then return end
				setElementHealth(occ, newHealth)
				outputChatBox("El cinturón te ha protegido. Has recibido daño mínimo (" .. math.floor(damage) .. " hp).", occ, 0, 255, 0)
			end, 100, 1, occupant)
			
		else
			-- Con cinturón y velocidad normal, sin daño
			pcall(function()
				exports.chat:me(occupant, "frena bruscamente, pero el cinturón de seguridad lo sujeta correctamente.")
			end)
			outputChatBox("El cinturón de seguridad te ha protegido del impacto.", occupant, 0, 255, 0)
		end
		return -- SALIR, no procesar más
	end
	
	-- A partir de aquí es para los que NO tienen cinturón (en coche) o van en moto
	
	-- Umbrales de velocidad
	local EJECTION_SPEED_THRESHOLD = 200 -- km/h (para salir volando)
	local HIGH_SPEED_THRESHOLD = 130 -- km/h (daño muy grave)
	local MEDIUM_SPEED_THRESHOLD = 80 -- km/h (daño grave)
	local LOW_SPEED_THRESHOLD = 40 -- km/h (daño moderado)
	
	if speedKmh >= EJECTION_SPEED_THRESHOLD then
		-- Choque a velocidad extremadamente alta (>200km/h): expulsión violenta
		pcall(function()
			exports.chat:me(occupant, "sale DISPARADO de su " .. tostring(getVehicleNameFromModel(vehicleModel)) .. " a una velocidad de " .. math.floor(speedKmh) .. " km/h.")
		end)
		
		removePedFromVehicle(occupant)
		
		setTimer(function()
			if not isElement(occupant) then return end
			local distancia = math.min(8 + (speedKmh - EJECTION_SPEED_THRESHOLD) / 15, 20)
			local angulo = math.random(0, 360)
			local offsetX = math.sin(math.rad(angulo)) * distancia
			local offsetY = math.cos(math.rad(angulo)) * distancia
			setElementPosition(occupant, x1 + offsetX, y1 + offsetY, z1 + 2)
		end, 500, 1)
		
		setTimer(function(occ)
			if not isElement(occ) then return end
			
			-- Daño según si es moto y tiene casco
			local finalHealth = 1
			if isMotorcycle and hasHelmet then
				finalHealth = 15
				outputChatBox("El casco te ha salvado de la muerte instantánea, pero estás muy grave.", occ, 0, 255, 0)
			end
			
			outputChatBox("💀 ACCIDENTE CATASTRÓFICO - Velocidad: " .. math.floor(speedKmh) .. " km/h", occ, 255, 0, 0)
			outputChatBox("Has salido despedido del vehículo. Estás GRAVEMENTE HERIDO.", occ, 255, 0, 0)
			
			setElementHealth(occ, finalHealth)
			setElementData(occ, "muerto", true)
			setPedAnimation(occ, "CRACK", "crckdeth2", 10000, true, false, false)
			setElementData(occ, "accidente", true)
			triggerEvent("onSufrirAtaque", occ, nil, 0, 3, true, true)
		end, 550, 1, occupant)

	elseif isMotorcycle and speedKmh < EJECTION_SPEED_THRESHOLD then
		-- Moto < 200 km/h: escala fija por tramos (el peor caso es >= 200 arriba).
		local damagePercent = motorcycleDamagePercentForSpeed(speedKmh, hasHelmet)
		if damagePercent then
			local nowTick = getTickCount()
			local prevCrash = lastMotoCrashServerTick[occupant]
			if prevCrash and (nowTick - prevCrash) < MOTO_CRASH_DEBOUNCE_MS then
				return
			end
			lastMotoCrashServerTick[occupant] = nowTick
		end
		if not damagePercent then
			pcall(function()
				exports.chat:me(occupant, "golpea ligeramente contra su " .. tostring(getVehicleNameFromModel(vehicleModel)) .. ".")
			end)
			outputChatBox("Has tenido un golpe leve sin consecuencias.", occupant, 200, 200, 0)
		else
			local currentHealth = getElementHealth(occupant)
			local damage = currentHealth * damagePercent
			local newHealth = math.max(MOTO_MIN_HP_AFTER_SCRIPT, currentHealth - damage)
			if newHealth >= currentHealth and damage > 0 then
				newHealth = math.max(1, currentHealth - 1)
			end
			local damageApplied = currentHealth - newHealth
			local animMs = damagePercent >= 0.30 and 2000 or (damagePercent >= 0.10 and 1500 or 800)
			local pctTxt = math.floor(damagePercent * 100 + 0.5)

			pcall(function()
				local vname = tostring(getVehicleNameFromModel(vehicleModel))
				if speedKmh >= 160 then
					exports.chat:me(occupant, "sufre un impacto muy fuerte en su " .. vname .. " a " .. math.floor(speedKmh) .. " km/h.")
				elseif speedKmh >= 100 then
					exports.chat:me(occupant, "sufre un golpe serio en su " .. vname .. " a " .. math.floor(speedKmh) .. " km/h.")
				else
					exports.chat:me(occupant, "golpea contra su " .. vname .. " a " .. math.floor(speedKmh) .. " km/h.")
				end
			end)

			setTimer(function(occ)
				if not isElement(occ) then return end
				if getElementData(occ, "muerto") == true and newHealth > 15 then
					removeElementData(occ, "muerto")
				end
				setElementHealth(occ, newHealth)
				outputChatBox("Has recibido " .. math.floor(damageApplied) .. " puntos de daño.", occ, 255, 180, 80)
				setPedAnimation(occ, "ped", "FLOOR_hit_f", animMs, false, true, false, false)
				-- NO llamar onSufrirAtaque(..., muerto=true) sin atacante: respawn.lua lo interpreta como muerte RP aunque solo sea un % de vida
			end, 50, 1, occupant)
		end
		
	elseif speedKmh >= HIGH_SPEED_THRESHOLD then
		-- Choque a alta velocidad (130-200km/h), coche sin cinturón
		local damagePercent = 0.30 -- 30% de daño base
		
		local currentHealth = getElementHealth(occupant)
		local damage = currentHealth * damagePercent
		local newHealth = currentHealth - damage
		
		pcall(function()
			exports.chat:me(occupant, "sufre un IMPACTO GRAVÍSIMO en su " .. tostring(getVehicleNameFromModel(vehicleModel)) .. " a " .. math.floor(speedKmh) .. " km/h.")
		end)
		
		setTimer(function(occ)
			if not isElement(occ) then return end
			setElementHealth(occ, newHealth)
			outputChatBox("💥 ACCIDENTE GRAVÍSIMO - Velocidad: " .. math.floor(speedKmh) .. " km/h", occ, 255, 0, 0)
			outputChatBox("Has perdido " .. math.floor(damage) .. " puntos de vida. Estás GRAVEMENTE HERIDO.", occ, 255, 0, 0)
			setPedAnimation(occ, "ped", "FLOOR_hit_f", 2000, false, true, false, false)
		end, 100, 1, occupant)
		
	elseif speedKmh >= MEDIUM_SPEED_THRESHOLD then
		-- Choque a velocidad media (80-130km/h), coche sin cinturón
		local damagePercent = 0.12 -- 12% de daño base
		
		local currentHealth = getElementHealth(occupant)
		local damage = currentHealth * damagePercent
		local newHealth = currentHealth - damage
		
		pcall(function()
			exports.chat:me(occupant, "sufre un fuerte golpe en su " .. tostring(getVehicleNameFromModel(vehicleModel)) .. " a " .. math.floor(speedKmh) .. " km/h.")
		end)
		
		setTimer(function(occ)
			if not isElement(occ) then return end
			setElementHealth(occ, newHealth)
			outputChatBox("🚗 ACCIDENTE GRAVE - Velocidad: " .. math.floor(speedKmh) .. " km/h", occ, 255, 100, 0)
			outputChatBox("Has recibido " .. math.floor(damage) .. " puntos de daño.", occ, 255, 100, 0)
			setPedAnimation(occ, "ped", "FLOOR_hit_f", 1500, false, true, false, false)
		end, 100, 1, occupant)
		
	elseif speedKmh >= LOW_SPEED_THRESHOLD then
		-- Choque a baja velocidad (40-80km/h), coche sin cinturón
		local damagePercent = 0.04 -- 4% de daño base
		
		local currentHealth = getElementHealth(occupant)
		local damage = currentHealth * damagePercent
		local newHealth = currentHealth - damage
		
		pcall(function()
			exports.chat:me(occupant, "golpea contra su " .. tostring(getVehicleNameFromModel(vehicleModel)) .. ".")
		end)
		
		setTimer(function(occ)
			if not isElement(occ) then return end
			setElementHealth(occ, newHealth)
			if damage > 0 then
				outputChatBox("🚲 ACCIDENTE MODERADO - Velocidad: " .. math.floor(speedKmh) .. " km/h", occ, 255, 200, 0)
				outputChatBox("Has recibido " .. math.floor(damage) .. " puntos de daño.", occ, 255, 200, 0)
			end
		end, 100, 1, occupant)
		
	else
		-- Choque muy leve (<40km/h): sin daño
		pcall(function()
			exports.chat:me(occupant, "golpea ligeramente contra su " .. tostring(getVehicleNameFromModel(vehicleModel)) .. ".")
		end)
		outputChatBox("Has tenido un golpe leve sin consecuencias.", occupant, 200, 200, 0)
	end
end

addEvent("crashThrowPlayerFromVehicle", true)
addEventHandler("crashThrowPlayerFromVehicle", getRootElement(), throwPlayerThroughWindow)
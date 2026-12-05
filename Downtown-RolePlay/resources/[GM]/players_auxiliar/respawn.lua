function hayMedicos()
    local medicos = {}
    for k, v in ipairs(getElementsByType("player")) do
        if exports.factions:isPlayerInFaction(v, 2) and getElementData(v, "dutySAME") == true then
            table.insert(medicos, v)
        end
    end
    return medicos
end

function avisarMedicos(herido) 
	if getElementDimension(herido) == 0 then
		local x, y, z = getElementPosition(herido)
		exports.factions:createFactionBlip2(x, y, z, 2)
	else
		local x, y, z = exports.interiors:getPos(getElementDimension(herido))
		exports.factions:createFactionBlip2(x, y, z, 2)
	end
	for k, v in ipairs(getElementsByType("player")) do
		if exports.factions:isPlayerInFaction(v, 2) then
		outputChatBox( "SMS de un ciudadano: Hospital: Emergencia - Situacion: Hay un civil herido, corre riesgo de muerte.", v, 130, 255, 130 )
		triggerClientEvent( v, "gui:hint", v, "Hospital: Emergencia", "Situacion: Hay un civil herido, corre riesgo de muerte." )
		end
	end
end

-- Bloqueo jugabilidad al caer inconsciente: solo chatbox (T) y B (OOC) quedan útiles.
local function applyServerDeadLock(player)
	if not isElement(player) then
		return
	end
	toggleAllControls(player, false)
	toggleControl(player, "chatbox", true)
	toggleControl(player, "fire", false)
	toggleControl(player, "aim_weapon", false)
	toggleControl(player, "next_weapon", false)
	toggleControl(player, "previous_weapon", false)
	toggleControl(player, "vehicle_fire", false)
	toggleControl(player, "vehicle_secondary_fire", false)
	toggleControl(player, "jump", false)
	toggleControl(player, "sprint", false)
	toggleControl(player, "enter_exit", false)
	toggleControl(player, "enter_passenger", false)
	toggleControl(player, "action", false)
	toggleControl(player, "forwards", false)
	toggleControl(player, "backwards", false)
	toggleControl(player, "left", false)
	toggleControl(player, "right", false)
	toggleControl(player, "walk", false)
	toggleControl(player, "crouch", false)
	setElementFrozen(player, true)
	setPedAnimation(player, "crack", "crckidle4", -1, true, false, false, true)
end

local isMuertoQuemado = {}

function sufrirAtaque (atacante, arma, parte, muerto, staff)
	if client and source ~= client then
        outputDebugString("Intento de trigger invalido en sufrirAtaque!", 2)
        return
    end

	if getElementModel(source) == 279 and getWeaponNameFromID(arma) == "Drowned" then return end
    local killerName = "Desconocido/A"
    if atacante and isElement(atacante) then
        if getElementType(atacante) == "player" then
            killerName = getPlayerName(atacante):gsub("_", " ")
        elseif getElementType(atacante) == "vehicle" then
            local controller = getVehicleController(atacante)
            if controller then
                killerName = getPlayerName(controller):gsub("_", " ")
            end
        end
    end
    if not isElement(source) or getElementType(source) ~= "player" then
        --cancelEvent() -- opcional, si el evento es cancelable
        return
    end
	---outputDebugString("Evento sufrirAtaque disparado por: " .. (client and getPlayerName(client) or "desconocido"))
	if isMuertoQuemado[source] then return end
	if getElementData(source, "muerto") == true and atacante then 
		return
	end

	if getElementData(source, "jugando") then
		cancelEvent()
		return
	end

	if getElementData(source, "inPaintball") then
		cancelEvent()
		return
	end


	if getElementData(source, "tjail") and atacante then 
		cancelEvent()
		return 
	end
	if getElementData(source, "ajail") and atacante then 
		cancelEvent()
		return 
	end
	if getElementData(source, "cjail") and atacante then 
		cancelEvent()
		return 
	end
	local duty = exports.players:getOption(source, "staffduty")
	if atacante and (duty == false or not duty) then
		local tipo = getElementType(atacante)
		if tipo == "player" then
			if not staff then
				setElementData(source, "herida"..tostring(parte), true)
			end
			if arma == 0 then
				if muerto == true then
					if isPedInVehicle(source) then removePedFromVehicle(source) end
					if isPedDead(source) then
						local x, y, z = getElementPosition(source)
						spawnPlayer( source, x, y, z, 0, getElementModel( source ), 0, 0 )
						fadeCamera( source, true )
						setCameraTarget( source, source )
					end
					applyServerDeadLock(source)
                    --toggleAllControls ( source, true )                 
					setElementData(source, "muerto", true)
					setPedAnimation(source, "crack", "crckidle4", -1, true, false, false, true)
					outputChatBox("", source, 255, 0, 0)
					setElementHealth(source, 1)
					local medicos = hayMedicos()
					if #medicos > 0 then
						avisarMedicos(source)
						outputChatBox("#FF8484[MEDICOS] #FFFFFFHay médicos en servicio, se ha mandado un aviso a ellos. Ten paciencia.", source, 255, 255, 0, true)
						--triggerClientEvent(source, "onClientMuerto2", source)
						--triggerEvent("tirarArmasAlMorir", source, source)
					else
						--triggerClientEvent(source, "onClientMuerto", source)
						--triggerEvent("tirarArmasAlMorir", source, source)
					end
					--triggerClientEvent(source, "onClientMuerto", source)

					--triggerClientEvent(source, "voice:DesactivarVozAlMorir", source, source)
				else
					if not staff then
						if getElementHealth(source) > 5 then
							setElementHealth(source, getElementHealth(source)-5)
						else -- El jugador ha muerto
							applyServerDeadLock(source)
							setElementData(source, "muerto", true)
							setPedAnimation(source, "crack", "crckidle4", -1, true, false, false, true)
							outputChatBox("", source, 255, 0, 0)
							setElementHealth(source, 1)
							local medicos = hayMedicos()
							if #medicos > 0 then
								avisarMedicos(source)
								outputChatBox("#FF8484[MEDICOS] #FFFFFFHay médicos en servicio, se ha mandado un aviso a ellos. Ten paciencia.", source, 255, 255, 0, true)
								--triggerClientEvent(source, "onClientMuerto2", source)
								--triggerEvent("tirarArmasAlMorir", source, source)
							else
								--triggerClientEvent(source, "onClientMuerto", source)
								--triggerEvent("tirarArmasAlMorir", source, source)
							end
							--triggerClientEvent(source, "onClientMuerto", source)

							triggerClientEvent(source, "voice:DesactivarVozAlMorir", source, source)
						end
					end 
				end
			elseif arma >= 1 then
				if muerto == true then
					if isPedInVehicle(source) then removePedFromVehicle(source) end
					if isPedDead(source) then
						local x, y, z = getElementPosition(source)
						spawnPlayer( source, x, y, z, 0, getElementModel( source ), 0, 0 )
						fadeCamera( source, true )
						setCameraTarget( source, source )
					end
					applyServerDeadLock(source)
					setElementData(source, "muerto", true)
					setPedAnimation(source, "crack", "crckidle4", -1, true, false, false, true)
					outputChatBox("", source, 255, 0, 0)
					setElementHealth(source, 1)
					local medicos = hayMedicos()
					if #medicos > 0 then
						avisarMedicos(source)
						outputChatBox("#FF8484[MEDICOS] #FFFFFFHay médicos en servicio, se ha mandado un aviso a ellos. Ten paciencia.", source, 255, 255, 0, true)
						--triggerClientEvent(source, "onClientMuerto2", source)
						--triggerEvent("tirarArmasAlMorir", source, source)
					else
						--triggerClientEvent(source, "onClientMuerto", source)
						--triggerEvent("tirarArmasAlMorir", source, source)
					end
					--triggerClientEvent(source, "onClientMuerto", source)

					triggerClientEvent(source, "voice:DesactivarVozAlMorir", source, source)
				else
					if not staff then
						if arma == 24 and getElementData(atacante, "tazerOn") then
							triggerEvent("onPlayerTazed", source, atacante, 24, parte)
						elseif arma == 25 and getElementData(atacante, "gomaOn") then
							triggerEvent("onPlayerTazed", source, atacante, 25, parte)
						else
							hpq = 0
							if arma == 1 then
								hpq = 5								
							elseif arma == 4 or arma == 8 or arma == 30 or arma == 31 then
								hpq = 20
							elseif arma == 2 or arma == 3 or arma == 5 or arma == 6 or arma == 7 then
								hpq = 10
							elseif arma == 22 or arma == 26 then
								hpq = 25
							elseif arma == 23 or arma == 27 or arma == 33 then
								hpq = 30
							elseif arma == 24 then
								hpq = 45
							elseif arma == 25 then
								hpq = 55
							elseif arma == 28 or arma == 29 or arma == 32 then
								hpq = 10
							elseif arma == 16 then
								hpq = 60
							elseif arma == 34 then
								hpq = 70
							else
								hpq = 0
							end
							if getPedArmor(source) > 0 and tonumber(parte) == 3 then -- Tiene chaleco y va al torso.
								if getPedArmor(source) >= hpq then -- Con el chaleco tiene bastante.
									setPedArmor(source, tonumber(getPedArmor(source)-hpq))
								else -- Pues calculamos la diferencia, y lo que le falte se lo quitamos de vida.
									dif = hpq-getPedArmor(source)
									setPedArmor(source, 0)
									if dif < tonumber(getElementHealth(source)) then 
										setElementHealth(source, tonumber(getElementHealth(source)-dif))
									else -- Ha muerto
									if isPedInVehicle(source) then removePedFromVehicle(source) end
									if isPedDead(source) then
										local x, y, z = getElementPosition(source)
										spawnPlayer( source, x, y, z, 0, getElementModel( source ), 0, 0 )
										fadeCamera( source, true )
										setCameraTarget( source, source )
										end
										applyServerDeadLock(source)
										setElementData(source, "muerto", true)
										setPedAnimation(source, "crack", "crckidle4", -1, true, false, false, true)
										outputChatBox("", source, 255, 0, 0)
										setElementHealth(source, 1)
										local medicos = hayMedicos()
										if #medicos > 0 then
											avisarMedicos(source)
											outputChatBox("#FF8484[MEDICOS] #FFFFFFHay médicos en servicio, se ha mandado un aviso a ellos. Ten paciencia.", source, 255, 255, 0, true)
											--triggerClientEvent(source, "onClientMuerto2", source)
											--triggerEvent("tirarArmasAlMorir", source, source)
										else
											--triggerClientEvent(source, "onClientMuerto", source)
											--triggerEvent("tirarArmasAlMorir", source, source)
										end

										triggerClientEvent(source, "voice:DesactivarVozAlMorir", source, source)
									end
								end
							elseif hpq < tonumber(getElementHealth(source)) then 
								setElementHealth(source, tonumber(getElementHealth(source)-hpq))
							else -- Ha muerto
								if isPedInVehicle(source) then removePedFromVehicle(source) end
								if isPedDead(source) then
									local x, y, z = getElementPosition(source)
									spawnPlayer( source, x, y, z, 0, getElementModel( source ), 0, 0 )
									setCameraTarget( source, source )
								end
								applyServerDeadLock(source)
								setElementData(source, "muerto", true)
								setPedAnimation(source, "crack", "crckidle4", -1, true, false, false, true)
								outputChatBox("", source, 255, 0, 0)
								setElementHealth(source, 1)
								local medicos = hayMedicos()
								if #medicos > 0 then
									avisarMedicos(source)
									outputChatBox("#FF8484[MEDICOS] #FFFFFFHay médicos en servicio, se ha mandado un aviso a ellos. Ten paciencia.", source, 255, 255, 0, true)
									--triggerClientEvent(source, "onClientMuerto2", source)
									--triggerEvent("tirarArmasAlMorir", source, source)
								else
									triggerClientEvent(source, "onClientMuerto", source)
									--triggerEvent("tirarArmasAlMorir", source, source)
								end
								--triggerClientEvent(source, "onClientMuerto", source)

								triggerClientEvent(source, "voice:DesactivarVozAlMorir", source, source)
							end
						end
					end
				end
			end
		end
	else
		if not duty or duty == false then
			if muerto == true then
				if isPedDead(source) then
					local x, y, z = getElementPosition(source)
					spawnPlayer( source, x, y, z, 0, getElementModel( source ), 0, 0 )
					fadeCamera( source, true )
					setCameraTarget( source, source )
				end
				applyServerDeadLock(source)
				setElementData(source, "muerto", true)
				setPedAnimation(source, "crack", "crckidle4", -1, true, false, false, true)
				outputChatBox("", source, 255, 0, 0)
				setElementHealth(source, 1)
				local medicos = hayMedicos()
				if #medicos > 0 then
					avisarMedicos(source)
					outputChatBox("#FF8484[MEDICOS] #FFFFFFHay médicos en servicio, se ha mandado un aviso a ellos. Ten paciencia.", source, 255, 255, 0, true)
					--triggerClientEvent(source, "onClientMuerto2", source)
					--triggerEvent("tirarArmasAlMorir", source, source)
				else
					triggerClientEvent(source, "onClientMuerto", source)
					--triggerEvent("tirarArmasAlMorir", source, source)
				end
				--triggerClientEvent(source, "onClientMuerto", source)

				triggerClientEvent(source, "voice:DesactivarVozAlMorir", source, source)
			else
				if muerto == true then
					applyServerDeadLock(source)
					setElementData(source, "muerto", true)
					setPedAnimation(source, "crack", "crckidle4", -1, true, false, false, true)
					outputChatBox("", source, 255, 0, 0)
					setElementHealth(source, 1)
					local medicos = hayMedicos()
					if #medicos > 0 then
						avisarMedicos(source)
						outputChatBox("#FF8484[MEDICOS] #FFFFFFHay médicos en servicio, se ha mandado un aviso a ellos. Ten paciencia.", source, 255, 255, 0, true)
						--triggerClientEvent(source, "onClientMuerto2", source)
						--triggerEvent("tirarArmasAlMorir", source, source)
					else
						triggerClientEvent(source, "onClientMuerto", source)
						--triggerEvent("tirarArmasAlMorir", source, source)
					end
					--triggerClientEvent(source, "onClientMuerto", source)

					triggerClientEvent(source, "voice:DesactivarVozAlMorir", source, source)
				end
			end
		end
	end
	if duty then
		if isPedDead(source) then
			local x, y, z = getElementPosition(source)
			spawnPlayer( source, x, y, z, 0, getElementModel( source ), 0, 0 )
			fadeCamera( source, true )
			setCameraTarget( source, source )
		end
	end
    if getElementData(source, "muerto") and not getElementData(source, "muerto:killer") then
        setElementData(source, "muerto:killer", killerName)
    end
end
addEvent("onSufrirAtaque", true)
addEventHandler("onSufrirAtaque", getRootElement(), sufrirAtaque)

function forzarRolHeridas()
	if tonumber(getElementHealth(source)) <= 1 then
		sufrirAtaque(source, 0, 60, true, true)
	end
end
addEventHandler("onCharacterLogin", getRootElement(), forzarRolHeridas)

local function isCrpAvisosRunning()
	local res = getResourceFromName("crp_avisos")
	return res and getResourceState(res) == "running"
end

function avisarMD(player)
	if not isElement(player) then return end

	if isCrpAvisosRunning() then
		exports.crp_avisos:avisarMD(player)
		return
	end

	-- Fallback legacy si crp_avisos no está arrancado
	if getElementData(player, "muerto") ~= true then
		outputChatBox("Solo puedes usar este comando cuando estés herido.", player, 255, 0, 0)
		return
	end
	if getElementData(player, "MDavisado") == true then
		outputChatBox("¡Ten paciencia! Solo puedes dar aviso a MD cada 60 segundos.", player, 255, 0, 0)
		return
	end
	local medicos = hayMedicos()
	avisarMedicos(player)
	if #medicos > 0 then
		outputChatBox("Se ha avisado a los médicos por entorno. Ten paciencia.", player, 255, 255, 0)
	else
		outputChatBox("Se ha avisado por entorno, pero actualmente no hay médicos en servicio.", player, 255, 100, 0)
	end
	setElementData(player, "MDavisado", true)
	setTimer(removeElementData, 60000, 1, player, "MDavisado")
end

-- Si crp_avisos está activo, su propio /avisarmd atiende el comando (evitar doble aviso).
addCommandHandler("avisarmd", function(player)
	if isCrpAvisosRunning() then return end
	avisarMD(player)
end)

-- Evento seguro (UI muerte / client) → crp_avisos o fallback
addEvent("md:avisar", true)
addEventHandler("md:avisar", root, function()
	local player = client
	if not isElement(player) then return end
	avisarMD(player)
end)

------------------------------------------------
-- OPCIONAL: mantener comando también
------------------------------------------------
-- ✅ ACEPTAR MUERTE
------------------------------------------------
addEvent("onPlayerAceptarMuerte", true)
addEventHandler("onPlayerAceptarMuerte", root, function()

    local player = client
    if not isElement(player) then return end

    -- 🔒 Anti exploit
    if getElementData(player, "muerto") ~= true then
        outputChatBox("Solo puedes aceptar muerte si estás herido.", player, 255, 0, 0)
        return
    end

    ------------------------------------------------
    -- 💰 DINERO (50%)
    ------------------------------------------------
    local dinero = exports.players:getMoney(player) or 0
    local perdidoDinero = 0

    if dinero > 0 then
        perdidoDinero = math.floor(dinero / 2)
        if perdidoDinero > 0 then
            exports.players:takeMoney(player, perdidoDinero)
        end
    end

    ------------------------------------------------
    -- 🔫 ILEGALES (MISMO MÉTODO QUE /REQUISA)
    ------------------------------------------------
    local ilegales = {
        [29]  = "armas",
        [43]  = "cargadores",
        [24]  = "bandanas",
        [100] = "C4",
        [134] = "inhibidores"
    }

    ------------------------------------------------
    -- 📦 QUITAR TODOS LOS ILEGALES Y GUARDARLOS
    ------------------------------------------------
    local itemsQuitados = {}

    for itemID, nombre in pairs(ilegales) do
        while true do
            local tiene, slot = exports.items:has(player, itemID)
            if tiene and slot then
                exports.items:take(player, slot)
                table.insert(itemsQuitados, { itemID = itemID, name = nombre })
            else
                break
            end
        end
    end

    local total = #itemsQuitados

    ------------------------------------------------
    -- ✂️ CALCULAR 50% (MÍNIMO 1)
    ------------------------------------------------
    local quitar = math.floor(total / 2)
    if quitar < 1 and total > 0 then
        quitar = 1
    end

    ------------------------------------------------
    -- 🔀 MEZCLAR RANDOM
    ------------------------------------------------
    for i = total, 2, -1 do
        local j = math.random(i)
        itemsQuitados[i], itemsQuitados[j] = itemsQuitados[j], itemsQuitados[i]
    end

    ------------------------------------------------
    -- 🔁 DEVOLVER LOS QUE CONSERVA
    ------------------------------------------------
    local conservar = total - quitar

    for i = 1, conservar do
        local it = itemsQuitados[i]
        exports.items:give(player, it.itemID, 1, it.name)
    end

    ------------------------------------------------
    -- ❤️ REVIVIR
    ------------------------------------------------
    setElementData(player, "muerto", false)
    setElementHealth(player, 100)

	setPedAnimation(player, false)
	removeElementData(player, "muerto")
	removeElementData(player, "accidente")
	removeElementData(player, "recogido")
	removeElementData(player, "MDavisado")
	removeElementData(player, "reduccNOMD")
	removeElementData(player, "autoreanimacionTimer")

    -- Eliminar heridas
    for i = 3, 9 do
        removeElementData(player, "herida"..tostring(i))
    end
	-- Guardar armas antes del respawn
	exports.items:guardarArmas(player, true)
						
    setElementPosition(player, 1181.6631, -1326.4268, 13.5849)

    ------------------------------------------------
    -- 📢 MENSAJE
    ------------------------------------------------
    local texto = "Aceptaste muerte. Perdiste"

    if perdidoDinero > 0 then
        texto = texto .. " $" .. perdidoDinero
    end

    if quitar > 0 then
        texto = texto .. " | Ítems ilegales: " .. quitar
    end

    exports.crp_notify:AddDefault(player, "warning", "Muerte", texto)
end)




addEvent( "onPlayerRespawn", true )
addEventHandler( "onPlayerRespawn", root,
	function( )
		if source == client then
			-- we only want players who're actually dead and logged in
			if exports.players:isLoggedIn( source ) then
				-- check if we can already respawn
				if source == client then
					-- hide the screen
					fadeCamera( source, false, 1 )				
					-- spawn him at the hospital
					for i = 3, 9 do
						removeElementData(source, "herida"..tostring(i))
						i = i+1
					end
					exports.medico:anularLlevarse(source)
					removeElementData(source, "muerto")
					removeElementData(source, "accidente")
					local x, y, z = getElementPosition(source)
					exports.items:guardarArmas(source, true)
					setElementData(source, "mPosX", x)
					setElementData(source, "mPosY", y)
					setElementData(source, "mPosZ", z)
					setElementData(source, "mDim", getElementDimension(source))
					setElementData(source, "mInt", getElementInterior(source))
					setTimer(
						function( source )
							if isElement( source ) and exports.players:isLoggedIn( source ) then
								spawnPlayer( source, 267.953125, -234.095703125, 2.155885457992, 360, getElementModel( source ), 0, 0 )
								fadeCamera( source, true )
								setCameraTarget( source, source )
								setCameraInterior( source, 0 )
								exports.players:takeMoney(source, 500)
								outputChatBox("Por favor, rolea por entorno la atención y el traslado al hospital.", source, 255, 255, 255)
								outputChatBox("", source, 0, 255, 255)
								outputChatBox("Se te ha cobrado $500 por el servicio medico.", source, 0, 255, 255)
								--outputChatBox("Tienes 10 segundos para usar /volver y volver al sitio al que estabas muerto.", source, 0, 255, 255)
							end
						end,
						1200,
						1,
						source
					)
					setTimer(function(source)
						removeElementData(source, "mPosX")
						removeElementData(source, "mPosY")
						removeElementData(source, "mPosZ")
						removeElementData(source, "mDim")
						removeElementData(source, "mInt")
						end, 10000, 1, source)
				end
			end
		end
	end
)

function volverAnterior(player)
	if player and exports.players:isLoggedIn(player) and getElementData(player, "mPosX") then
		local x = getElementData(player, "mPosX")
		local y = getElementData(player, "mPosY")
		local z = getElementData(player, "mPosZ")
		local dim = getElementData(player, "mDim")
		local int = getElementData(player, "mInt")
		setElementPosition(player, x, y, z)
		setElementDimension(player, dim)
		setElementInterior(player, int)
		setElementHealth(player, 1)
		setElementData(player, "muerto", true)
		outputChatBox("Has vuelto a la zona donde estabas, por rol estás muerto o gravemente herido.", player, 0, 255, 255)
	end
end

addEventHandler( "onElementDataChange", root,
function( dataName )
	if getElementType( source ) ~= "player" then
		return
	end
    if dataName == "muerto" and not getElementData(source, "muerto") then
        removeElementData(source, "muerto:killer")
    end
end)
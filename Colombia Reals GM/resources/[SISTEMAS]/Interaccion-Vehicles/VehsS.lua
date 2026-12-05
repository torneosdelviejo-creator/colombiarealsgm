local DISTANCIA_MAX = 8
local MODELOS_BLOQUEADOS = { [408] = true }

local function esHuntley(vehicle)
    if not isElement(vehicle) then
        return false
    end
    local res = getResourceFromName("crp_carrosTex")
    if res and getResourceState(res) == "running" and exports.crp_carrosTex and exports.crp_carrosTex.SkinVeh_getVehicleModel then
        local ok, model = pcall(function()
            return exports.crp_carrosTex:SkinVeh_getVehicleModel(vehicle)
        end)
        if ok and tonumber(model) then
            return tonumber(model) == 579
        end
    end
    return getElementModel(vehicle) == 579
end

-- Recurso de fabricación de coca (antes fabricacion_web).
local function recursoCoca()
    for _, nombre in ipairs({ "crp_fabricacion_coca", "fabricacion_web" }) do
        local res = getResourceFromName(nombre)
        if res and getResourceState(res) == "running" then
            return res
        end
    end
end

local function llamarCoca(funcion, player, vehicle)
    local res = recursoCoca()
    if not res then
        return false
    end
    local ok, resultado = pcall(call, res, funcion, player, vehicle)
    return ok and resultado == true
end

local function esModeloBloqueado(vehicle)
    if not isElement(vehicle) then return false end
    return MODELOS_BLOQUEADOS[getElementModel(vehicle)] == true
end

local function puedeSacarBasura(player, vehicle)
    if getElementData(player, "crp_basurero_new:truck") ~= vehicle then
        return false
    end
    if getElementData(player, "crp_basurero_new:unload") ~= true then
        return false
    end
    if getElementData(player, "crp_basurero_new:parked") ~= true then
        return false
    end
    if getElementData(player, "crp_basurero_new:carry") == true then
        return false
    end
    local bags = tonumber(getElementData(player, "crp_basurero_new:bags")) or 0
    local total = tonumber(getElementData(player, "crp_basurero_new:bagTotal")) or 12
    return bags < total
end

local function validarDistancia(player, vehicle)
    if not isElement(player) or not isElement(vehicle) then return false end
    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    if getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) > DISTANCIA_MAX then return false end
    if getElementInterior(player) ~= getElementInterior(vehicle) then return false end
    if getElementDimension(player) ~= getElementDimension(vehicle) then return false end
    return true
end

local function obtenerInfoVehiculo(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then return nil end
    local vehicleID = tonumber(getElementData(vehicle, "idveh")) or exports.vehicles:getIDFromVehicle(vehicle)
    local characterID = tonumber(getElementData(vehicle, "idowner")) or exports.vehicles:getOwner(vehicle)
    if not vehicleID then return nil end
    return { vehicleID = vehicleID, characterID = characterID, vehicle = vehicle }
end

function determinarPerfilParaJugador(vehicle)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then return end
    if not validarDistancia(player, vehicle) then return end
    if getElementData(player, "crp_basurero_new:truck") == vehicle and getElementData(player, "crp_basurero_new:phase") == "dump" then
        if getElementData(player, "crp_basurero_new:carry") == true then
            outputChatBox("Deja la bolsa en el punto de entrega.", player, 255, 200, 0)
            return
        end
        if getElementData(player, "crp_basurero_new:parked") == true and (tonumber(getElementData(player, "crp_basurero_new:vanBags")) or 0) > 0 then
            triggerClientEvent(player, "vehiculo:perfilListo", resourceRoot, "basurero_bajar", vehicle)
            return
        end
        outputChatBox("Parquea la van, apaga el motor y pon el freno de mano.", player, 255, 200, 0)
        return
    end
    if getElementData(player, "crp_basurero_new:truck") == vehicle and getElementData(player, "crp_basurero_new:phase") == "load" then
        if getElementData(player, "crp_basurero_new:carry") == true and getElementData(player, "crp_basurero_new:parked") == true then
            triggerClientEvent(player, "vehiculo:perfilListo", resourceRoot, "basurero_rumpo", vehicle)
            return
        end
        if getElementData(player, "crp_basurero_new:carry") ~= true then
            outputChatBox("Saca una bolsa de la clasificadora.", player, 255, 200, 0)
            return
        end
        outputChatBox("La van tiene que seguir parqueada.", player, 255, 200, 0)
        return
    end
    if esModeloBloqueado(vehicle) then
        if puedeSacarBasura(player, vehicle) then
            triggerClientEvent(player, "vehiculo:perfilListo", resourceRoot, "basurero_camion", vehicle)
            return
        end
        if getElementData(player, "crp_basurero_new:truck") == vehicle and getElementData(player, "crp_basurero_new:carry") == true then
            outputChatBox("Pon la basura en la clasificadora.", player, 255, 200, 0)
            return
        end
        if getElementData(player, "crp_basurero_new:truck") == vehicle and getElementData(player, "crp_basurero_new:unload") == true and getElementData(player, "crp_basurero_new:parked") ~= true then
            outputChatBox("Parquea el camion, apaga el motor y pon el freno de mano.", player, 255, 200, 0)
            return
        end
        outputChatBox("Este vehiculo no tiene interacciones disponibles.", player, 255, 200, 0)
        return
    end

    local info = obtenerInfoVehiculo(vehicle)
    if not info then return end

    local vehicleID = info.vehicleID
    local tieneAccesoMaletero = exports.items:canPlayerAccessMaletero(player, vehicleID)
    local esPD = exports.factions:isPlayerInFaction(player, 1)
    local vehiculoCerrado = isVehicleLocked(vehicle)
    local perfil

    if vehiculoCerrado then
        perfil = "vehiculo_cerrado"
    elseif tieneAccesoMaletero then
        if esPD then
            perfil = "vehiculo_dueno_pd"
        else
            perfil = "vehiculo_dueno"
        end
    else
        if esPD then
            perfil = "vehiculo_pd"
        else
            perfil = "vehiculo_publico"
        end
    end

    if esHuntley(vehicle) then
        local puedeCargar = false
        local puedeBajar = false
        local fabrica = getResourceFromName("crp_robo_fabrica")
        if fabrica and getResourceState(fabrica) == "running" and exports.crp_robo_fabrica then
            if exports.crp_robo_fabrica.puedeCargarCaja then
                local ok, puede = pcall(function()
                    return exports.crp_robo_fabrica:puedeCargarCaja(player, vehicle) == true
                end)
                puedeCargar = ok and puede
            end
            if exports.crp_robo_fabrica.puedeBajarCaja then
                local ok, puede = pcall(function()
                    return exports.crp_robo_fabrica:puedeBajarCaja(player, vehicle) == true
                end)
                puedeBajar = ok and puede
            end
        end
        local carpaData = getElementData(vehicle, "crp_robo_fabrica:carpa")
        local tieneCarpa = carpaData == true or carpaData == 1 or carpaData == "true"
        local puedeMontarPaca = llamarCoca("puedeMontarPaca", player, vehicle)
        local puedeBajarPaca = llamarCoca("puedeBajarPaca", player, vehicle)
        perfil = perfil .. "_h"
            .. (puedeCargar and "1" or "0")
            .. (puedeBajar and "1" or "0")
            .. (tieneCarpa and "1" or "0")
            .. (puedeMontarPaca and "1" or "0")
            .. (puedeBajarPaca and "1" or "0")
    end

    -- Solo dueño/llave (perfiles con Abrir Maletero) reciben mid.
    if perfil:find("vehiculo_dueno", 1, true) == 1 then
        setElementData(player, "mid", vehicleID)
    elseif getElementData(player, "mid") then
        removeElementData(player, "mid")
    end

    triggerClientEvent(player, "vehiculo:perfilListo", resourceRoot, perfil, vehicle)
end
addEvent("vehiculo:obtenerPerfil", true)
addEventHandler("vehiculo:obtenerPerfil", resourceRoot, determinarPerfilParaJugador)

function abrirMaleteroServer(vehicleID)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end
    vehicleID = tonumber(vehicleID)
    if not vehicleID then return end
    local vehicle = exports.vehicles:getVehicle(vehicleID)
    if not vehicle or not isElement(vehicle) then return end
    if esModeloBloqueado(vehicle) then outputChatBox("Este vehiculo no tiene maletero.", player, 255, 200, 0) return end
    if not validarDistancia(player, vehicle) then return end
    if isVehicleLocked(vehicle) then outputChatBox("El vehiculo esta cerrado.", player, 255, 0, 0) return end
    if not exports.items:canPlayerAccessMaletero(player, vehicleID) then
        outputChatBox("No tienes llaves de este vehiculo.", player, 255, 80, 80)
        return
    end

    setElementData(player, "mid", vehicleID)
    local sql = exports.sql:query_assoc("SELECT `index`, item, value, value2, name FROM maleteros WHERE vehicleID = " .. vehicleID)
    triggerClientEvent(player, "vehiculo:maleteroData", resourceRoot, sql, vehicleID)
    setVehicleDoorOpenRatio(vehicle, 1, 1, 2500)
end
addEvent("vehiculo:abrirMaleteroServer", true)
addEventHandler("vehiculo:abrirMaleteroServer", resourceRoot, abrirMaleteroServer)

function cerrarMaleteroServer(vehicleID)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end
    vehicleID = tonumber(vehicleID)
    if not vehicleID then return end
    local vehicle = exports.vehicles:getVehicle(vehicleID)
    if not vehicle or not isElement(vehicle) then return end
    if esModeloBloqueado(vehicle) then return end
    if not validarDistancia(player, vehicle) then return end
    setVehicleDoorOpenRatio(vehicle, 1, 0, 2500)
    exports.chat:me(player, "cierra el maletero del vehiculo.")
end
addEvent("vehiculo:cerrarMaleteroServer", true)
addEventHandler("vehiculo:cerrarMaleteroServer", resourceRoot, cerrarMaleteroServer)

function abrirCapoServer(vehicleID)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end
    vehicleID = tonumber(vehicleID)
    if not vehicleID then return end
    local vehicle = exports.vehicles:getVehicle(vehicleID)
    if not vehicle or not isElement(vehicle) then return end
    if esModeloBloqueado(vehicle) then outputChatBox("Este vehiculo no tiene capo.", player, 255, 200, 0) return end
    if not validarDistancia(player, vehicle) then return end

    local estadoCapo = getVehicleDoorOpenRatio(vehicle, 0)
    if estadoCapo == 0 then
        setVehicleDoorOpenRatio(vehicle, 0, 1, 2500)
        exports.chat:me(player, "abre el capo del vehiculo y lo observa.")
        outputChatBox("~~~~ Capo del vehiculo #00FF00ID " .. tostring(vehicleID) .. "#FFFFFF ~~~~:", player, 255, 255, 255, true)
        outputChatBox("Fase del motor: #00FF00Fase No" .. tostring(getElementData(vehicle, "fasemotor") or 0), player, 255, 255, 255, true)
        outputChatBox("Fase de los frenos: #00FF00Fase No" .. tostring(getElementData(vehicle, "fasefrenos") or 0), player, 255, 255, 255, true)
        if getElementData(vehicle, "marchas") == 1 then
            outputChatBox("Tipo de cambio: #00FF00Manual", player, 255, 255, 255, true)
        else
            outputChatBox("Tipo de cambio: #00FF00Automatico", player, 255, 255, 255, true)
        end
    else
        exports.chat:me(player, "cierra el capo del vehiculo.")
        setVehicleDoorOpenRatio(vehicle, 0, 0, 2500)
    end
end
addEvent("vehiculo:abrirCapoServer", true)
addEventHandler("vehiculo:abrirCapoServer", resourceRoot, abrirCapoServer)

function revisarPDServer(vehicleID)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end
    if not exports.factions:isPlayerInFaction(player, 1) then outputChatBox("No eres policia.", player, 255, 0, 0) return end
    vehicleID = tonumber(vehicleID)
    if not vehicleID then return end
    local vehicle = exports.vehicles:getVehicle(vehicleID)
    if not vehicle or not isElement(vehicle) then return end
    if esModeloBloqueado(vehicle) then outputChatBox("Este vehiculo no tiene maletero.", player, 255, 200, 0) return end
    if not validarDistancia(player, vehicle) then return end
    if isVehicleLocked(vehicle) then outputChatBox("El vehiculo esta cerrado.", player, 255, 0, 0) return end

    local sql = exports.sql:query_assoc("SELECT `index`, item, value, value2, name FROM maleteros WHERE vehicleID = " .. vehicleID)
    triggerClientEvent(player, "vehiculo:maleteroData", resourceRoot, sql, vehicleID)
    setVehicleDoorOpenRatio(vehicle, 1, 1, 2500)
end
addEvent("vehiculo:revisarPDServer", true)
addEventHandler("vehiculo:revisarPDServer", resourceRoot, revisarPDServer)

function abrirBlindajeServer(vehicleID)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end
    if not exports.factions:isPlayerInFaction(player, 3) then outputChatBox("No eres mecanico.", player, 255, 0, 0) return end
    local vehicle = exports.vehicles:getVehicle(vehicleID)
    if not vehicle or not isElement(vehicle) then return end
    if esModeloBloqueado(vehicle) then outputChatBox("Este vehiculo no tiene sistema de blindaje.", player, 255, 200, 0) return end
    triggerClientEvent(player, "showBlindajeVeh", player, vehicle)
end
addEvent("vehiculo:abrirBlindajeServer", true)
addEventHandler("vehiculo:abrirBlindajeServer", resourceRoot, abrirBlindajeServer)

addEvent("vehiculo:cargarCajaArmasServer", true)
addEventHandler("vehiculo:cargarCajaArmasServer", resourceRoot, function(vehicle)
    local player = client
    if not isElement(player) or not isElement(vehicle) then
        return
    end
    if not validarDistancia(player, vehicle) then
        return
    end
    local fabrica = getResourceFromName("crp_robo_fabrica")
    if fabrica and getResourceState(fabrica) == "running" and exports.crp_robo_fabrica and exports.crp_robo_fabrica.cargarCajaHuntley then
        exports.crp_robo_fabrica:cargarCajaHuntley(player, vehicle)
    end
end)

addEvent("vehiculo:ponerCarpaServer", true)
addEventHandler("vehiculo:ponerCarpaServer", resourceRoot, function(vehicle)
    local player = client
    if not isElement(player) or not isElement(vehicle) then
        return
    end
    if not validarDistancia(player, vehicle) then
        return
    end
    local fabrica = getResourceFromName("crp_robo_fabrica")
    if fabrica and getResourceState(fabrica) == "running" and exports.crp_robo_fabrica and exports.crp_robo_fabrica.toggleCarpaHuntley then
        exports.crp_robo_fabrica:toggleCarpaHuntley(player, vehicle)
    end
end)

addEvent("vehiculo:bajarCajaArmasServer", true)
addEventHandler("vehiculo:bajarCajaArmasServer", resourceRoot, function(vehicle)
    local player = client
    if not isElement(player) or not isElement(vehicle) then
        return
    end
    if not validarDistancia(player, vehicle) then
        return
    end
    local fabrica = getResourceFromName("crp_robo_fabrica")
    if fabrica and getResourceState(fabrica) == "running" and exports.crp_robo_fabrica and exports.crp_robo_fabrica.bajarCajaHuntley then
        exports.crp_robo_fabrica:bajarCajaHuntley(player, vehicle)
    end
end)

addEvent("vehiculo:montarPacaServer", true)
addEventHandler("vehiculo:montarPacaServer", resourceRoot, function(vehicle)
    local player = client
    if not isElement(player) or not isElement(vehicle) then
        return
    end
    if not validarDistancia(player, vehicle) then
        return
    end
    llamarCoca("montarPacaHuntley", player, vehicle)
end)

addEvent("vehiculo:bajarPacaServer", true)
addEventHandler("vehiculo:bajarPacaServer", resourceRoot, function(vehicle)
    local player = client
    if not isElement(player) or not isElement(vehicle) then
        return
    end
    if not validarDistancia(player, vehicle) then
        return
    end
    llamarCoca("bajarPacaHuntley", player, vehicle)
end)

function obtenerMochilaIds(player)
    local ids = {}
    local visto = {}
    local inv = exports.items:get(player) or {}
    for _, v in ipairs(inv) do
        if v.item == 12 and v.value2 then
            local mochilaID = tonumber(v.value2)
            if mochilaID and not visto[mochilaID] then
                visto[mochilaID] = true
                table.insert(ids, mochilaID)
            end
        end
    end
    return ids
end

function consumirItemDeInventario(player, itemId)
    local inv = exports.items:get(player)
    if not inv then return false end
    for slot, v in ipairs(inv) do
        if v.item == itemId then
            return exports.items:take(player, slot) == true
        end
    end
    return false
end

function consumirItemDeMochilas(player, itemId)
    if not exports.sql or not exports.sql.query_assoc or not exports.sql.query_free then return false end
    itemId = tonumber(itemId)
    for _, mochilaID in ipairs(obtenerMochilaIds(player)) do
        local filas = exports.sql:query_assoc("SELECT `index` FROM items_mochilas WHERE mochilaID = " .. mochilaID .. " AND item = " .. itemId .. " LIMIT 1")
        if filas and filas[1] and filas[1].index then
            exports.sql:query_free("DELETE FROM items_mochilas WHERE `index` = " .. tonumber(filas[1].index))
            return true
        end
    end
    return false
end

function consumirItemPorId(player, itemId)
    if consumirItemDeInventario(player, itemId) then return true end
    return consumirItemDeMochilas(player, itemId)
end

function comprobarTieneItem(player, itemId)
    local inv = exports.items:get(player) or {}
    for _, v in ipairs(inv) do
        if v.item == itemId then return true end
    end
    if exports.sql and exports.sql.query_assoc then
        itemId = tonumber(itemId)
        for _, mochilaID in ipairs(obtenerMochilaIds(player)) do
            local filas = exports.sql:query_assoc("SELECT `index` FROM items_mochilas WHERE mochilaID = " .. mochilaID .. " AND item = " .. itemId .. " LIMIT 1")
            if filas and filas[1] then return true end
        end
    end
    return false
end

function iniciarForzadoServer(vehicle)
    local player = client
    if not isElement(player) or not isElement(vehicle) then return end
    if not validarDistancia(player, vehicle) then return end
    if not isVehicleLocked(vehicle) then
        exports.crp_notify:AddError(player, "Robo", "El vehiculo ya esta abierto.")
        return
    end

    local vehicleID = getElementData(vehicle, "idveh") or exports.vehicles:getIDFromVehicle(vehicle)
    local tieneLlaves = exports.items:has(player, 1, vehicleID) or (vehicleID and vehicleID < 0) or getElementData(player, "account:gmduty") == true
    if tieneLlaves then
        exports.crp_notify:AddError(player, "Robo", "Ya tienes las llaves de este vehiculo. Abrelo de forma normal.")
        return
    end

    local cooldown = getElementData(player, "cooldownRobo")
    if cooldown and getTickCount() < cooldown then
        local tiempoRestante = math.ceil((cooldown - getTickCount()) / 60000)
        exports.crp_notify:AddError(player, "Robo", "Debes esperar " .. tiempoRestante .. " minutos para volver a robar.")
        return
    end

    if getPedWeapon(player) ~= 15 then
        exports.crp_notify:AddError(player, "Robo", "Debes tener la palanca equipada en la mano.")
        return
    end

    takeWeapon(player, 15)

    setElementFrozen(player, true)
    setPedAnimation(player, "BD_FIRE", "wash_up", -1, true, false, false, false)

    local px, py, pz = getElementPosition(player)
    local zona = getZoneName(px, py, pz)
    local nombreVeh = getVehicleName(vehicle)

    for _, v in ipairs(getElementsByType("player")) do
        if exports.factions and exports.factions.isPlayerInFaction then
            if exports.factions:isPlayerInFaction(v, 1) or exports.factions:isPlayerInFaction(v, 13) then
                outputChatBox("[ALERTA] Se reporta un intento de robo de un " .. nombreVeh .. " en " .. zona .. ".", v, 255, 50, 50)
                exports.crp_notify:AddWarning(v, "Robo en Proceso", "Intento de robo de vehiculo en " .. zona)

                local blip = createBlip(px, py, pz, 0, 2, 255, 0, 0, 255, 0, 99999, v)
                setTimer(function(b)
                    if isElement(b) then
                        destroyElement(b)
                    end
                end, 60000, 1, blip)
            end
        end
    end

    triggerClientEvent(player, "vehiculo:iniciarForzadoCliente", resourceRoot, vehicle)
end
addEvent("vehiculo:iniciarForzadoServer", true)
addEventHandler("vehiculo:iniciarForzadoServer", resourceRoot, iniciarForzadoServer)

function completarForzadoServer(vehicle)
    local player = client
    if not isElement(player) or not isElement(vehicle) then return end
    setElementFrozen(player, false)
    setPedAnimation(player)

    setVehicleLocked(vehicle, false)
    exports.crp_notify:AddSuccess(player, "Robo", "Has forzado la cerradura con exito.")
    exports.chat:me(player, "fuerza la cerradura del vehiculo con una palanca y la abre.")
end
addEvent("vehiculo:completarForzadoServer", true)
addEventHandler("vehiculo:completarForzadoServer", resourceRoot, completarForzadoServer)

addCommandHandler("forzarencendido", function(player)
    if not exports.players:isLoggedIn(player) then return end

    local vehiculo = getPedOccupiedVehicle(player)
    if not vehiculo then
        exports.crp_notify:AddError(player, "Robo", "Debes estar dentro de un vehiculo.")
        return
    end

    if getVehicleOccupant(vehiculo, 0) ~= player then
        exports.crp_notify:AddError(player, "Robo", "Debes estar en el asiento del conductor.")
        return
    end

    if getVehicleEngineState(vehiculo) then
        exports.crp_notify:AddError(player, "Robo", "El motor ya esta encendido.")
        return
    end

    local vehicleID = getElementData(vehiculo, "idveh") or exports.vehicles:getIDFromVehicle(vehiculo)
    local tieneLlaves = exports.items:has(player, 1, vehicleID) or (vehicleID and vehicleID < 0) or getElementData(player, "account:gmduty") == true
    if tieneLlaves then
        exports.crp_notify:AddError(player, "Robo", "Ya tienes las llaves de este vehiculo. Arrancalo de forma normal.")
        return
    end

    local cooldown = getElementData(player, "cooldownRobo")
    if cooldown and getTickCount() < cooldown then
        local tiempoRestante = math.ceil((cooldown - getTickCount()) / 60000)
        exports.crp_notify:AddError(player, "Robo", "Debes esperar " .. tiempoRestante .. " minutos para volver a robar.")
        return
    end

    if not comprobarTieneItem(player, 129) then
        exports.crp_notify:AddError(player, "Robo", "Necesitas una ganzua (ID 129) para forzar el encendido.")
        return
    end

    if not consumirItemPorId(player, 129) then
        exports.crp_notify:AddError(player, "Robo", "No tienes una ganzua en tu inventario.")
        return
    end

    triggerClientEvent(player, "vehiculo:iniciarMinijuegoCliente", resourceRoot, vehiculo)
end)

function completarMinijuegoServer(vehicle, exito)
    local player = client
    if not isElement(player) or not isElement(vehicle) then return end

    if exito then
        setVehicleEngineState(vehicle, true)
        exports.crp_notify:AddSuccess(player, "Robo", "Has puenteado los cables y encendido el motor con exito.")
        exports.chat:me(player, "puentea los cables bajo el volante y enciende el motor.")
    else
        removePedFromVehicle(player)
        setElementData(player, "cooldownRobo", getTickCount() + 600000, false)
        exports.crp_notify:AddError(player, "Robo", "Has fallado el puenteado, la ganzua se rompio y te bloqueaste por 10 minutos.")

        local px, py, pz = getElementPosition(player)
        local zona = getZoneName(px, py, pz)
        local nombreVeh = getVehicleName(vehicle)

        for _, v in ipairs(getElementsByType("player")) do
            if exports.factions and exports.factions.isPlayerInFaction then
                if exports.factions:isPlayerInFaction(v, 1) or exports.factions:isPlayerInFaction(v, 13) then
                    outputChatBox("[ALERTA] Se reporta un fallo de puenteado en un " .. nombreVeh .. " en " .. zona .. ".", v, 255, 50, 50)
                end
            end
        end
    end
end
addEvent("vehiculo:completarMinijuegoServer", true)
addEventHandler("vehiculo:completarMinijuegoServer", resourceRoot, completarMinijuegoServer)

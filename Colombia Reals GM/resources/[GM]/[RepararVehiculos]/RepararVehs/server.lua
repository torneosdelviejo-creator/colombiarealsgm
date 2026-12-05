local repairTimers = {}

local function formatMoney(amount)
    local n = math.floor(tonumber(amount) or 0)
    local s = tostring(n)
    local out = s:match("^%-") and "-" or ""
    s = s:gsub("^%-", "")
    while true do
        local replaced, count = s:gsub("^(%d%d?)(%d%d%d)", "%1.%2")
        s = replaced
        if count == 0 then break end
    end
    return out .. s
end

local function getVehicleFactionId(veh)
    if not isElement(veh) or getElementType(veh) ~= "vehicle" then
        return nil
    end
    local owner = tonumber(getElementData(veh, "idowner"))
    if owner and owner < 0 then
        return -owner
    end
    return nil
end

local function getPlayerSpecialFactionPrice(player)
    if not isElement(player) then
        return nil
    end
    local special = config.FaccionesReparoEspecial
    if type(special) ~= "table" then
        return nil
    end
    if not exports.factions or not exports.factions.isPlayerInFaction then
        return nil
    end
    for factionId, price in pairs(special) do
        local ok, inFac = pcall(function()
            return exports.factions:isPlayerInFaction(player, tonumber(factionId)) == true
        end)
        if ok and inFac then
            return tonumber(price)
        end
    end
    return nil
end

-- Precio especial: vehiculo de faccion 65/68 O conductor miembro de esas facciones
local function getRepairPrice(vehicle, player)
    local special = config.FaccionesReparoEspecial
    if type(special) == "table" then
        local factionId = getVehicleFactionId(vehicle)
        if factionId and special[factionId] then
            return tonumber(special[factionId]) or (config.ValorReparo or 0), true
        end
        local memberPrice = getPlayerSpecialFactionPrice(player)
        if memberPrice then
            return memberPrice, true
        end
    end
    return config.ValorReparo or 0, false
end

local function isSpecialFactionRepair(player, vehicle)
    local _, isSpecial = getRepairPrice(vehicle, player)
    return isSpecial == true
end

local function isVehicleExempt(veh)
    if not isElement(veh) or getElementType(veh) ~= "vehicle" then return false end
    local model = getElementModel(veh)
    for _, v in ipairs(config.VehiculosExentos or {}) do
        if v == model then
            return true
        end
    end
    return false
end

local function getMechanicCount()
    local count = 0
    for _, pl in ipairs(getElementsByType("player")) do
        local factionID = getElementData(pl, "faction:id") or "N/A"
        local isMec = false

        -- Mismo criterio que sistema-f7: facción 3 o check por factions.lua
        if factionID == 3 or factionID == "3" then
            isMec = true
        elseif exports.factions and exports.factions.isPlayerInFaction then
            isMec = exports.factions:isPlayerInFaction(pl, 3)
        end

        if isMec then
            local duty = getElementData(pl, "dutym")
            if duty then
                count = count + 1
            end
        end
    end
    return count
end

local function canRepairAgain(player)
    local last = getElementData(player, "reparar:lastTime") or 0
    local now = getTickCount()
    if now - last < (config.TiempoEsperarReparar or 10000) then
        return false
    end
    return true
end

local function setRepairCooldown(player)
    setElementData(player, "reparar:lastTime", getTickCount(), false)
end

local function startRepair(player, vehicle)
    if not isElement(player) or not isElement(vehicle) then return end

    if repairTimers[player] and isTimer(repairTimers[player]) then
        killTimer(repairTimers[player])
    end

    local precio = getRepairPrice(vehicle, player)
    local exento = isVehicleExempt(vehicle)

    -- Comprobar y cobrar ANTES de iniciar la animación
    if not exento and precio > 0 then
        if getPlayerMoney(player) < precio then
            outputChatBox("No tienes dinero suficiente para pagar la reparación ($" .. formatMoney(precio) .. ")", player, 255, 0, 0)
            return
        end

        takePlayerMoney(player, precio)
    end

    outputChatBox(config.MensajeReparando or "Empezamos tu reparación, espera un momento...", player, 0, 255, 0)

    -- Congelar el vehículo mientras se repara
    setElementFrozen(vehicle, true)

    if config.SonidoReparacion then
        triggerClientEvent(player, "reparar:playSound", resourceRoot)
    end

    if config.partesAbiertas then
        setVehicleDoorOpenRatio(vehicle, 0, 1, 1000)
        setVehicleDoorOpenRatio(vehicle, 1, 1, 1000)
        setVehicleDoorOpenRatio(vehicle, 2, 1, 1000)
        setVehicleDoorOpenRatio(vehicle, 3, 1, 1000)
        setVehicleDoorOpenRatio(vehicle, 4, 1, 1000)
        setVehicleDoorOpenRatio(vehicle, 5, 1, 1000)
    end

    local tiempo = config.TiempoReparando or 15000
    repairTimers[player] = setTimer(function(p, v)
        if config.SonidoReparacion then
            triggerClientEvent(p, "reparar:stopSound", resourceRoot)
        end

        if not isElement(p) or not isElement(v) then return end
        if getPedOccupiedVehicle(p) ~= v then return end

        -- Descongelar el vehículo al finalizar
        setElementFrozen(v, false)

        fixVehicle(v)
        setElementHealth(v, 1000)

        if config.partesAbiertas then
            for i = 0, 5 do
                setVehicleDoorOpenRatio(v, i, 0, 1000)
            end
        end

        -- Reparto de presupuesto (ya se cobró antes)
        if not exento and exports.factions and exports.factions.giveFactionPresupuesto
            and config.FaccionGlobal and precio > 0 then
            local mitad = math.floor(precio / 2)
            if mitad > 0 then
                exports.factions:giveFactionPresupuesto(config.FaccionGlobal, mitad)
                exports.factions:giveFactionPresupuesto(5, mitad)
            end
        end

        if exento then
            outputChatBox(config.VehExento or "Vehículo reparado sin costo (servicio público).", p, 0, 255, 0)
        end
    end, tiempo, 1, player, vehicle)
end

local function createRepairCheckpoint(data)
    local pos = data.pos or {}
    local rgb = data.rgb or {255, 0, 0, 200}
    local size = data.size or 3
    local tipo = data.tipo or "cylinder"

    local x, y, z = pos[1], pos[2], pos[3]
    if not x or not y or not z then return end

    local marker = createMarker(x, y, z, tipo, size, rgb[1] or 255, rgb[2] or 0, rgb[3] or 0, rgb[4] or 200)
    if not marker then return end

    addEventHandler("onMarkerHit", marker, function(hitElement, matchingDimension)
        if getElementType(hitElement) ~= "player" or not matchingDimension then return end

        local veh = getPedOccupiedVehicle(hitElement)
        if not veh or getPedOccupiedVehicleSeat(hitElement) ~= 0 then return end

        if not canRepairAgain(hitElement) then
            outputChatBox(config.EsperarReparar or "Debes esperar un momento antes de reparar otro vehículo.", hitElement, 255, 0, 0)
            return
        end

        if getElementHealth(veh) >= 1000 then
            outputChatBox(config.VidaCompleta or "El vehículo ya está completamente reparado.", hitElement, 255, 255, 0)
            return
        end

        local mecs = getMechanicCount()
        local bypassMecas = isSpecialFactionRepair(hitElement, veh)
        if not bypassMecas and mecs >= (config.MecanicosOn or 1) then
            outputChatBox(config.MecaActivo or "Hay mecánicos conectados, usa el servicio de mecánicos.", hitElement, 255, 0, 0)
            return
        end

        setRepairCooldown(hitElement)
        startRepair(hitElement, veh)
    end)
end

addEventHandler("onResourceStart", resourceRoot, function()
    if type(checkpointsConfig) == "table" then
        for _, cp in ipairs(checkpointsConfig) do
            createRepairCheckpoint(cp)
        end
    end
end)


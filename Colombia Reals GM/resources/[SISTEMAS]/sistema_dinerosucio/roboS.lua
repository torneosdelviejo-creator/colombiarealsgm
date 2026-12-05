local MODELO_PUERTA = 1507
local PUERTA_POS = {1720.5830078125, -1757.2550390625, 12.800000190735}
local PUERTA_ROT = { 0, 0, 90 }
local PUERTA_ESCALA = 1.0

local puertaObjeto = nil
local puertaAbierta = false
local cajasAbiertas = {}
local DISTANCIA_MAX = 8
local ITEM_TALADRO = 167
local ITEM_GANZUA = 129
local MIN_POLICIA = 3
local COOLDOWN_PUERTA = 600000
local COOLDOWN_CAJA = 300000
local COOLDOWN_GLOBAL = 1200000
local cooldownGlobal = 0
local timerPuerta = nil

function getPoliciaCount()
    local n = 0
    for _, v in ipairs(getElementsByType("player")) do
        if exports.factions and exports.factions.isPlayerInFaction then
            if exports.factions:isPlayerInFaction(v, 1) or exports.factions:isPlayerInFaction(v, 13) then
                n = n + 1
            end
        end
    end
    return n
end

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

function consumirItemInventario(player, itemId)
    local inv = exports.items:get(player)
    if not inv then return false end
    for slot, v in ipairs(inv) do
        if v.item == itemId then
            return exports.items:take(player, slot) == true
        end
    end
    return false
end

function consumirItemMochila(player, itemId)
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

function consumirItem(player, itemId)
    if consumirItemInventario(player, itemId) then return true end
    return consumirItemMochila(player, itemId)
end

function tieneItem(player, itemId)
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

function notify(player, tipo, titulo, msg)
    if not exports.crp_notify then return end
    if tipo == "success" and exports.crp_notify.AddSuccess then
        exports.crp_notify:AddSuccess(player, titulo, msg)
    elseif tipo == "error" and exports.crp_notify.AddError then
        exports.crp_notify:AddError(player, titulo, msg)
    elseif tipo == "warning" and exports.crp_notify.AddWarning then
        exports.crp_notify:AddWarning(player, titulo, msg)
    end
end

function validarDistancia(player, x, y, z)
    if not isElement(player) then return false end
    local px, py, pz = getElementPosition(player)
    return getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= DISTANCIA_MAX
end

addEventHandler("onResourceStart", resourceRoot, function()
    puertaObjeto = createObject(MODELO_PUERTA, PUERTA_POS[1], PUERTA_POS[2], PUERTA_POS[3], PUERTA_ROT[1], PUERTA_ROT[2], PUERTA_ROT[3])
    setElementData(puertaObjeto, "roboBank:puerta", true)
    setElementCollisionsEnabled(puertaObjeto, true)

    if exports.cr_target and exports.cr_target.setElementTargetProfile then
        exports.cr_target:setElementTargetProfile(puertaObjeto, "robo_bank_puerta")
    end
end)

addEvent("roboBank:sincronizarEstado", true)
addEventHandler("roboBank:sincronizarEstado", resourceRoot, function()
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end
    triggerClientEvent(player, "roboBank:estadoInicial", resourceRoot, puertaAbierta, cajasAbiertas)
    if isElement(puertaObjeto) then
        triggerClientEvent(player, "roboBank:aplicarEscala", resourceRoot, puertaObjeto, PUERTA_ESCALA, PUERTA_ROT[1], PUERTA_ROT[2], PUERTA_ROT[3])
    end
end)

addEvent("roboBank:solicitarForzarPuerta", true)
addEventHandler("roboBank:solicitarForzarPuerta", resourceRoot, function()
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end

    if puertaAbierta then
        notify(player, "error", "Robo Bank", "La puerta ya esta abierta.")
        return
    end

    if getTickCount() < cooldownGlobal then
        local minRest = math.ceil((cooldownGlobal - getTickCount()) / 60000)
        notify(player, "error", "Robo Bank", "El banco fue robado recientemente. Disponible en " .. minRest .. " minutos.")
        return
    end

    if not isElement(puertaObjeto) then return end
    if not validarDistancia(player, getElementPosition(puertaObjeto)) then
        notify(player, "error", "Robo Bank", "Estas demasiado lejos de la puerta.")
        return
    end

    if getPoliciaCount() < MIN_POLICIA then
        notify(player, "error", "Robo Bank", "No hay suficientes policias o militares conectados (minimo " .. MIN_POLICIA .. ").")
        return
    end

    if not tieneItem(player, ITEM_TALADRO) then
        notify(player, "error", "Robo Bank", "Necesitas un taladro (ID " .. ITEM_TALADRO .. ") para forzar la puerta.")
        return
    end

    local cooldown = getElementData(player, "roboBank:cooldown") or 0
    if getTickCount() < cooldown then
        local minRest = math.ceil((cooldown - getTickCount()) / 60000)
        notify(player, "error", "Robo Bank", "Debes esperar " .. minRest .. " minutos para volver a intentar.")
        return
    end

    if not consumirItem(player, ITEM_TALADRO) then
        notify(player, "error", "Robo Bank", "No tienes un taladro en tu inventario.")
        return
    end

    setElementFrozen(player, true)
    setPedAnimation(player, "BD_FIRE", "wash_up", -1, true, false, false, false)

    local px, py, pz = getElementPosition(player)
    local zona = getZoneName(px, py, pz)

    for _, v in ipairs(getElementsByType("player")) do
        if exports.factions and exports.factions.isPlayerInFaction then
            if exports.factions:isPlayerInFaction(v, 1) or exports.factions:isPlayerInFaction(v, 13) then
                outputChatBox("[ALERTA] Se reporta un intento de robo al banco en " .. zona .. ".", v, 255, 50, 50)
                notify(v, "warning", "Robo en Proceso", "Intento de robo al banco en " .. zona)
            end
        end
    end

    triggerClientEvent(player, "roboBank:iniciarMinijuegoPuerta", resourceRoot)
end)

addEvent("roboBank:completarPuerta", true)
addEventHandler("roboBank:completarPuerta", resourceRoot, function(exito)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end

    setElementFrozen(player, false)
    setPedAnimation(player)

    if exito then
        puertaAbierta = true

        if isElement(puertaObjeto) then
            moveObject(puertaObjeto, 2000, PUERTA_POS[1], PUERTA_POS[2], PUERTA_POS[3] - 4)
            setTimer(function()
                if isElement(puertaObjeto) then
                    setElementCollisionsEnabled(puertaObjeto, false)
                end
            end, 2100, 1)
        end

        notify(player, "success", "Robo Bank", "Has forzado la puerta del banco con exito. Tienes 40 minutos.")
        exports.chat:me(player, "fuerza la cerradura del banco con un taladro y la abre.")

        for _, v in ipairs(getElementsByType("player")) do
            if v ~= player and exports.factions and exports.factions.isPlayerInFaction then
                if exports.factions:isPlayerInFaction(v, 1) or exports.factions:isPlayerInFaction(v, 13) then
                    outputChatBox("[ALERTA] La puerta del banco ha sido forzada.", v, 255, 50, 50)
                end
            end
        end

        triggerClientEvent(player, "roboBank:puertaAbierta", resourceRoot)

        if timerPuerta and isTimer(timerPuerta) then
            killTimer(timerPuerta)
        end
        timerPuerta = setTimer(function()
            puertaAbierta = false
            cajasAbiertas = {}

            if isElement(puertaObjeto) then
                setElementCollisionsEnabled(puertaObjeto, true)
                setElementPosition(puertaObjeto, PUERTA_POS[1], PUERTA_POS[2], PUERTA_POS[3])
            end

            for _, v in ipairs(getElementsByType("player")) do
                outputChatBox("[BANCO] La puerta del banco se ha cerrado automaticamente.", v, 255, 200, 0)
            end

            triggerClientEvent("roboBank:resetearEstado", resourceRoot)
            timerPuerta = nil
        end, 2400000, 1)

        setTimer(function()
            for _, v in ipairs(getElementsByType("player")) do
                outputChatBox("[BANCO] La puerta del banco se cerrara en 10 segundos.", v, 255, 200, 0)
            end
        end, 2390000, 1)
    else
        setElementData(player, "roboBank:cooldown", getTickCount() + COOLDOWN_PUERTA, false)
        notify(player, "error", "Robo Bank", "Has fallado el forzado. Debes esperar 10 minutos para volver a intentar.")
    end
end)

addEvent("roboBank:solicitarCaja", true)
addEventHandler("roboBank:solicitarCaja", resourceRoot, function(markerId)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end

    markerId = tonumber(markerId)
    if not markerId or markerId < 1 or markerId > 3 then return end

    if not puertaAbierta then
        notify(player, "error", "Robo Bank", "Primero debes abrir la puerta del banco.")
        return
    end

    if getTickCount() < cooldownGlobal then
        local minRest = math.ceil((cooldownGlobal - getTickCount()) / 60000)
        notify(player, "error", "Robo Bank", "El banco fue robado recientemente. Disponible en " .. minRest .. " minutos.")
        return
    end

    if cajasAbiertas[markerId] then
        notify(player, "error", "Robo Bank", "Esta caja fuerte ya fue abierta.")
        return
    end

    if getPoliciaCount() < MIN_POLICIA then
        notify(player, "error", "Robo Bank", "No hay suficientes policias o militares conectados (minimo " .. MIN_POLICIA .. ").")
        return
    end

    if not tieneItem(player, ITEM_GANZUA) then
        notify(player, "error", "Robo Bank", "Necesitas una ganzua (ID " .. ITEM_GANZUA .. ") para abrir las cajas fuertes.")
        return
    end

    local cooldown = getElementData(player, "roboBank:cooldown") or 0
    if getTickCount() < cooldown then
        local minRest = math.ceil((cooldown - getTickCount()) / 60000)
        notify(player, "error", "Robo Bank", "Debes esperar " .. minRest .. " minutos para volver a intentar.")
        return
    end

    if not consumirItem(player, ITEM_GANZUA) then
        notify(player, "error", "Robo Bank", "No tienes una ganzua en tu inventario.")
        return
    end

    setElementFrozen(player, true)
    setPedAnimation(player, "BD_FIRE", "wash_up", -1, true, false, false, false)

    triggerClientEvent(player, "roboBank:iniciarMinijuegoCaja", resourceRoot, markerId)
end)

addEvent("roboBank:completarCaja", true)
addEventHandler("roboBank:completarCaja", resourceRoot, function(markerId, exito)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end

    setElementFrozen(player, false)
    setPedAnimation(player)

    markerId = tonumber(markerId)
    if not markerId then return end

    if exito then
        cajasAbiertas[markerId] = true

        local cantidad = math.random(1000000, 5000000)
        exports.players:giveMoney(player, cantidad)

        notify(player, "success", "Robo Bank", "Has abierto la caja fuerte #" .. markerId .. " y robado $" .. tostring(cantidad) .. ".")
        exports.chat:me(player, "abre la caja fuerte del banco con una ganzua.")
        triggerEvent("f3logros:progress", player, "banco", 1)

        triggerClientEvent(player, "roboBank:cajaAbierta", resourceRoot, markerId, cantidad)

        for _, v in ipairs(getElementsByType("player")) do
            if v ~= player and exports.factions and exports.factions.isPlayerInFaction then
                if exports.factions:isPlayerInFaction(v, 1) or exports.factions:isPlayerInFaction(v, 13) then
                    outputChatBox("[ALERTA] Se ha abierto una caja fuerte en el banco.", v, 255, 50, 50)
                end
            end
        end

        local totalAbiertas = 0
        for i = 1, 3 do
            if cajasAbiertas[i] then
                totalAbiertas = totalAbiertas + 1
            end
        end

        if totalAbiertas >= 3 then
            cooldownGlobal = getTickCount() + COOLDOWN_GLOBAL
            puertaAbierta = false
            cajasAbiertas = {}

            if timerPuerta and isTimer(timerPuerta) then
                killTimer(timerPuerta)
                timerPuerta = nil
            end

            if isElement(puertaObjeto) then
                setElementCollisionsEnabled(puertaObjeto, true)
                setElementPosition(puertaObjeto, PUERTA_POS[1], PUERTA_POS[2], PUERTA_POS[3])
            end

            for _, v in ipairs(getElementsByType("player")) do
                outputChatBox("[BANCO] Todas las cajas fuertes han sido robadas. El banco se cerrara por 20 minutos.", v, 255, 200, 0)
            end

            triggerClientEvent("roboBank:resetearEstado", resourceRoot)
        end
    else
        setElementData(player, "roboBank:cooldown", getTickCount() + COOLDOWN_CAJA, false)
        notify(player, "error", "Robo Bank", "Has fallado al abrir la caja fuerte. Debes esperar 5 minutos.")
    end
end)

addEventHandler("onPlayerQuit", root, function()
    if isElement(source) then
        setElementFrozen(source, false)
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if timerPuerta and isTimer(timerPuerta) then
        killTimer(timerPuerta)
    end
    for _, player in ipairs(getElementsByType("player")) do
        setElementFrozen(player, false)
        setPedAnimation(player)
    end
    if isElement(puertaObjeto) then
        destroyElement(puertaObjeto)
    end
end)

local cfg = MedicoIlegalCfg or {}
local spawnedNpcs = {}
local spawnedPedSet = {}
local npcById = {}
local npcByPed = {}
local busyPlayers = {}
local procTokens = {}

local VALID_SERVICES = {
    curar = true,
    reanimar = true,
}

local function formatMoney(amount)
    local n = math.floor(tonumber(amount) or 0)
    local sign = n < 0 and "-" or ""
    local s = tostring(math.abs(n))
    local grouped = s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
    return sign .. grouped
end

local function notify(player, kind, text)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    local title = cfg.notifyTitle or "Médico clandestino"
    local ok = pcall(function()
        if kind == "success" then
            exports.crp_notify:AddSuccess(player, title, text)
        elseif kind == "error" then
            exports.crp_notify:AddError(player, title, text)
        elseif kind == "warning" then
            exports.crp_notify:AddWarning(player, title, text)
        else
            exports.crp_notify:AddInfo(player, title, text)
        end
    end)
    if not ok then
        local color = ({ success = {0, 255, 120}, error = {255, 80, 80}, warning = {255, 180, 60} })[kind] or {200, 200, 200}
        outputChatBox("[" .. title .. "] " .. tostring(text), player, color[1], color[2], color[3])
    end
end

local function releaseBusy(player)
    if isElement(player) then
        busyPlayers[player] = nil
        procTokens[player] = nil
        removeElementData(player, "ST:Curando")
        toggleAllControls(player, true)
        setElementFrozen(player, false)
    else
        busyPlayers[player] = nil
        procTokens[player] = nil
    end
end

local function newProcToken(player)
    local token = tostring(getTickCount()) .. "_" .. tostring(math.random(100000, 999999))
    procTokens[player] = token
    return token
end

local function getPlayerCash(player)
    if exports.players and exports.players.getMoney then
        local ok, money = pcall(function()
            return exports.players:getMoney(player)
        end)
        if ok and tonumber(money) then
            return math.floor(tonumber(money))
        end
    end
    return math.floor(tonumber(getPlayerMoney(player)) or 0)
end

local function takePlayerCash(player, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then
        return true
    end
    if getPlayerCash(player) < amount then
        return false
    end
    -- Dinero RP del servidor (no el nativo de GTA).
    if exports.players and exports.players.takeMoney then
        local ok, result = pcall(function()
            return exports.players:takeMoney(player, amount)
        end)
        if ok and result ~= false then
            return true
        end
        return false
    end
    local before = getPlayerMoney(player)
    takePlayerMoney(player, amount)
    return getPlayerMoney(player) <= before - amount
end

local function refundPlayerCash(player, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 or not isElement(player) then
        return
    end
    if exports.players and exports.players.giveMoney then
        local ok, result = pcall(function()
            return exports.players:giveMoney(player, amount)
        end)
        if ok and result ~= false then
            return
        end
    end
    givePlayerMoney(player, amount)
end

local function isPlayerInAllowedFaction(player, allowedFactions)
    if type(allowedFactions) ~= "table" or #allowedFactions == 0 then
        return true
    end

    local allowed = {}
    for _, factionId in ipairs(allowedFactions) do
        local id = tonumber(factionId)
        if id then
            allowed[id] = true
        end
    end

    -- Recorre todas las facciones del jugador (F1, F2, F3...).
    if exports.factions and exports.factions.getPlayerFactions then
        local ok, list = pcall(function()
            return exports.factions:getPlayerFactions(player)
        end)
        if ok and type(list) == "table" then
            for _, fid in ipairs(list) do
                if allowed[tonumber(fid)] then
                    return true
                end
            end
        end
    end

    for factionId in pairs(allowed) do
        if exports.factions and exports.factions.isPlayerInFaction then
            local ok, member = pcall(function()
                return exports.factions:isPlayerInFaction(player, factionId)
            end)
            if ok and member then
                return true
            end
        end
        -- Encubierto / duty temporal de esa facción.
        if getElementData(player, "enc" .. tostring(factionId)) then
            return true
        end
    end

    return false
end

local function isPlayerDeadState(player)
    if getElementData(player, "muerto") then
        return true
    end
    return isPedDead(player)
end

local function isManagedPed(ped)
    return isElement(ped) and spawnedPedSet[ped] == true
end

local function getNpcConfigFromPed(ped)
    if not isManagedPed(ped) then
        return nil
    end
    if npcByPed[ped] then
        return npcByPed[ped]
    end
    local npcId = getElementData(ped, "medico_ilegal:id")
    if npcId and npcById[npcId] then
        return npcById[npcId]
    end
    return nil
end

local function isNearNpc(player, ped)
    if not isElement(player) or not isManagedPed(ped) then
        return false
    end
    if getElementInterior(player) ~= getElementInterior(ped) then
        return false
    end
    if getElementDimension(player) ~= getElementDimension(ped) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local nx, ny, nz = getElementPosition(ped)
    local maxDist = tonumber(cfg.interactDistance) or 4
    return getDistanceBetweenPoints3D(px, py, pz, nx, ny, nz) <= maxDist
end

local function clearWounds(player)
    for i = 3, 9 do
        removeElementData(player, "herida" .. tostring(i))
    end
    removeElementData(player, "accidente")
end

local function playersNearPed(ped, maxDist)
    local list = {}
    if not isManagedPed(ped) then
        return list
    end
    maxDist = maxDist or 60
    local nx, ny, nz = getElementPosition(ped)
    local interior = getElementInterior(ped)
    local dimension = getElementDimension(ped)
    for _, pl in ipairs(getElementsByType("player")) do
        if isElement(pl)
            and getElementInterior(pl) == interior
            and getElementDimension(pl) == dimension then
            local px, py, pz = getElementPosition(pl)
            if getDistanceBetweenPoints3D(px, py, pz, nx, ny, nz) <= maxDist then
                list[#list + 1] = pl
            end
        end
    end
    return list
end

local function broadcastNpcAnim(ped, block)
    if not isManagedPed(ped) then
        return
    end
    triggerClientEvent(playersNearPed(ped, 70), "medicoIlegal:npcAnim", resourceRoot, ped, block)
end

local function endProcedureClient(player, token)
    -- Siempre avisar al cliente; el token se valida allá.
    if isElement(player) then
        triggerClientEvent(player, "medicoIlegal:procedureEnd", resourceRoot, token)
    end
end

local function finishRevive(player, ped, token, paidAmount)
    if not isElement(player) then
        return
    end
    if procTokens[player] ~= token or not getElementData(player, "ST:Curando") then
        return
    end
    if not isNearNpc(player, ped) then
        refundPlayerCash(player, paidAmount)
        endProcedureClient(player, token)
        releaseBusy(player)
        broadcastNpcAnim(ped, false)
        notify(player, "warning", "Te alejaste del médico. Reanimación cancelada y reembolsada.")
        return
    end

    endProcedureClient(player, token)
    busyPlayers[player] = nil
    procTokens[player] = nil
    toggleAllControls(player, true)
    setElementFrozen(player, false)
    removeElementData(player, "ST:Curando")
    setElementHealth(player, tonumber(cfg.vidaTrasReanimar) or 100)
    clearWounds(player)
    pcall(function()
        if exports.medico and exports.medico.desbloquearArmasMuerto then
            exports.medico:desbloquearArmasMuerto(player)
        end
    end)
    triggerClientEvent(player, "onClientNoMuerto", player)
    broadcastNpcAnim(ped, false)
    notify(player, "success", "Reanimación completada.")
end

local function finishHeal(player, ped, token, paidAmount)
    if not isElement(player) then
        return
    end
    if procTokens[player] ~= token or not getElementData(player, "ST:Curando") then
        return
    end
    if not isNearNpc(player, ped) then
        refundPlayerCash(player, paidAmount)
        endProcedureClient(player, token)
        releaseBusy(player)
        broadcastNpcAnim(ped, false)
        notify(player, "warning", "Te alejaste del médico. Tratamiento cancelado y reembolsado.")
        return
    end

    endProcedureClient(player, token)
    busyPlayers[player] = nil
    procTokens[player] = nil
    toggleAllControls(player, true)
    setElementFrozen(player, false)
    removeElementData(player, "ST:Curando")
    setElementHealth(player, 100)
    clearWounds(player)
    broadcastNpcAnim(ped, false)
    notify(player, "success", "Tratamiento completado. Salud restaurada.")
end

local function startRevive(player, ped, npcCfg)
    local cost = tonumber(cfg.precioReanimar) or 4000000
    if not takePlayerCash(player, cost) then
        releaseBusy(player)
        notify(player, "error", "Necesitas $" .. formatMoney(cost) .. " en efectivo.")
        return
    end

    removeElementData(player, "muerto")
    clearWounds(player)

    local x, y, z = getElementPosition(player)
    local rot = getPedRotation(player)
    local skin = getElementModel(player)
    local interior = getElementInterior(player)
    local dimension = getElementDimension(player)

    pcall(function()
        if exports.items and exports.items.guardarArmas then
            exports.items:guardarArmas(player, true)
        end
    end)

    spawnPlayer(player, x, y, z, rot, skin, interior, dimension)
    fadeCamera(player, true)
    setCameraTarget(player, player)
    setCameraInterior(player, interior)

    toggleAllControls(player, false)
    setElementFrozen(player, true)
    setElementData(player, "ST:Curando", true)
    setElementHealth(player, 10)

    local duration = tonumber(cfg.duracionReanimarMs) or 15000
    local token = newProcToken(player)
    broadcastNpcAnim(ped, { dur = duration })
    triggerClientEvent(player, "medicoIlegal:procedureStart", resourceRoot, {
        mode = "reanimacion",
        duration = duration,
        npcName = npcCfg.name or "Médico clandestino",
        token = token,
    })

    setTimer(function()
        finishRevive(player, ped, token, cost)
    end, duration, 1)

    notify(player, "info", "Se descontaron $" .. formatMoney(cost) .. ". Reanimación en curso...")
end

local function startHeal(player, ped, npcCfg)
    local health = tonumber(getElementHealth(player)) or 0
    if health >= 100 then
        releaseBusy(player)
        notify(player, "warning", "No necesitas tratamiento: ya tienes la salud al máximo.")
        return
    end

    local cost = tonumber(cfg.precioCurar) or 2000000
    if not takePlayerCash(player, cost) then
        releaseBusy(player)
        notify(player, "error", "Necesitas $" .. formatMoney(cost) .. " en efectivo.")
        return
    end

    toggleAllControls(player, false)
    setElementFrozen(player, true)
    setElementData(player, "ST:Curando", true)

    local duration = tonumber(cfg.duracionCurarMs) or 8000
    local token = newProcToken(player)
    broadcastNpcAnim(ped, { dur = duration })
    triggerClientEvent(player, "medicoIlegal:procedureStart", resourceRoot, {
        mode = "curar",
        duration = duration,
        npcName = npcCfg.name or "Médico clandestino",
        token = token,
    })

    setTimer(function()
        finishHeal(player, ped, token, cost)
    end, duration, 1)

    notify(player, "info", "Se descontaron $" .. formatMoney(cost) .. ". Tratamiento en curso...")
end

local function handleService(player, ped, serviceType)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if busyPlayers[player] or getElementData(player, "ST:Curando") then
        notify(player, "warning", "Ya estás en un procedimiento médico.")
        return
    end

    serviceType = tostring(serviceType or ""):lower()
    if not VALID_SERVICES[serviceType] then
        return
    end

    if not isManagedPed(ped) then
        notify(player, "error", "NPC médico no válido.")
        return
    end

    local npcCfg = getNpcConfigFromPed(ped)
    if not npcCfg then
        notify(player, "error", "NPC médico no configurado.")
        return
    end
    if not isNearNpc(player, ped) then
        notify(player, "warning", "Acércate al médico clandestino.")
        return
    end
    if not isPlayerInAllowedFaction(player, npcCfg.factions) then
        notify(player, "error", "Tu facción no puede usar este médico clandestino.")
        return
    end

    busyPlayers[player] = true

    if serviceType == "reanimar" then
        if not isPlayerDeadState(player) then
            releaseBusy(player)
            notify(player, "error", "La reanimación solo aplica si estás inconsciente.")
            return
        end
        startRevive(player, ped, npcCfg)
        return
    end

    if isPlayerDeadState(player) then
        releaseBusy(player)
        notify(player, "error", "Estás inconsciente. Haz clic en el médico para reanimarte.")
        return
    end
    startHeal(player, ped, npcCfg)
end

local function spawnConfiguredNpcs()
    for _, ped in ipairs(spawnedNpcs) do
        if isElement(ped) then
            spawnedPedSet[ped] = nil
            npcByPed[ped] = nil
            destroyElement(ped)
        end
    end
    spawnedNpcs = {}
    spawnedPedSet = {}
    npcById = {}
    npcByPed = {}

    local skin = tonumber(cfg.skin) or 276

    for _, row in ipairs(cfg.npcs or {}) do
        local pos = row.pos or {}
        local x, y, z = pos[1], pos[2], pos[3]
        if x and y and z then
            local npcId = tostring(row.id or ("npc_" .. (#spawnedNpcs + 1)))
            local ped = createPed(skin, x, y, z, tonumber(row.rot) or 0)
            if isElement(ped) then
                setElementInterior(ped, tonumber(row.interior) or 0)
                setElementDimension(ped, tonumber(row.dimension) or 0)
                setElementFrozen(ped, true)
                setElementData(ped, "name", row.name or "Médico clandestino", true)
                setElementData(ped, "medico_ilegal:id", npcId, true)
                -- No marcar como shop (ni con false: en MTA false ~= nil y rompe checks).
                if getElementData(ped, "crp_shop:npc") then
                    removeElementData(ped, "crp_shop:npc")
                end
                if getElementData(ped, "shopID") then
                    removeElementData(ped, "shopID")
                end
                if getElementData(ped, "shopConfiguration") then
                    removeElementData(ped, "shopConfiguration")
                end
                spawnedNpcs[#spawnedNpcs + 1] = ped
                spawnedPedSet[ped] = true
                npcByPed[ped] = row
                -- Si hay IDs duplicados, no pisar el primero: el mapa por ped ya es la fuente de verdad.
                if not npcById[npcId] then
                    npcById[npcId] = row
                end
            end
        end
    end
end

addEvent("medicoIlegal:requestService", true)
addEventHandler("medicoIlegal:requestService", resourceRoot, function(serviceType, ped)
    -- source es resourceRoot (cliente dispara contra resourceRoot); client es el jugador.
    if not client or not isElement(client) or getElementType(client) ~= "player" then
        return
    end
    handleService(client, ped, serviceType)
end)

addEventHandler("onPedDamage", root, function()
    if getElementData(source, "medico_ilegal:id") then
        cancelEvent()
    end
end)

addEventHandler("onPlayerQuit", root, function()
    busyPlayers[source] = nil
    procTokens[source] = nil
end)

addEventHandler("onResourceStart", resourceRoot, function()
    spawnConfiguredNpcs()
    outputDebugString("[medico_ilegal] NPCs activos: " .. tostring(#spawnedNpcs), 3)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for _, ped in ipairs(spawnedNpcs) do
        if isElement(ped) then
            destroyElement(ped)
        end
    end
    spawnedNpcs = {}
    spawnedPedSet = {}
    npcById = {}
    npcByPed = {}
    busyPlayers = {}
    procTokens = {}
end)

--[[ crp_misc — cajas fuertes (bodega + motel) ]]

local CAFAS = {
    {
        id = "bodega",
        model = 1829,
        pos = { 952.9189453125, 2145.71484375, 1011.0294189453 - 0.5 },
        rot = { 0, 0, 90 },
        interior = 1,
        dimension = 1512,
        rewardItem = 36,
        rewardAmount = 9500000,
        rewardLabel = "$9.500.000",
        minPd = 4,
        requireIlegal = true,
        cooldownMs = 1200000,
        alertChat = "*** Alerta: ¡Están robando la bodega, POSTAL 59! Ubi Bodega Abandonada  ***",
        alertNotify = "Estan robando LA Bodega Abandonada, Acudan rapidamente ( POSTAL 61 )!",
    },
    {
        id = "motel",
        model = 1829,
        pos = { 2243.4755859375, -1184.48046875, 1029.8043212891 - 0.5 },
        rot = { 0, 0, 360 },
        interior = 15,
        dimension = 1903,
        rewardItem = 36,
        rewardAmount = 8000000,
        rewardLabel = "$8.000.000",
        minPd = 4,
        requireIlegal = false,
        cooldownMs = 1200000,
        alertChat = "*** Alerta: ¡Están robando una caja fuerte! Ubicación: motel Jefferson ***",
        alertNotify = "Estan robando el motel Jefferson!, Acudan rapidamente!",
    },
}

local byElement = {}
local cooldown = {}
local blipsActivos = {}
local ALLOWED_FACTION_TYPES = { 3, 4, 5 }

local function notify(player, kind, title, text)
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" then
        if kind == "error" then
            exports.crp_notify:AddError(player, title, text)
        else
            exports.crp_notify:AddInfo(player, title, text)
        end
        return
    end
    local box = getResourceFromName("Infobox-ByToto")
    if box and getResourceState(box) == "running" then
        if kind == "error" then
            exports["Infobox-ByToto"]:AddError(player, title, text)
        else
            exports["Infobox-ByToto"]:AddInfo(player, title, text)
        end
        return
    end
    outputChatBox("[" .. title .. "] " .. text, player, kind == "error" and 255 or 0, kind == "error" and 80 or 255, 80)
end

local function esFaccionIlegal(player)
    if not isElement(player) then return false end
    if not exports.factions or not exports.factions.isPlayerInFactionType then return false end
    for _, t in ipairs(ALLOWED_FACTION_TYPES) do
        local ok, inFac = pcall(function()
            return exports.factions:isPlayerInFactionType(player, t)
        end)
        if ok and inFac then return true end
    end
    return false
end

local function getPoliciasEnDuty()
    local pd = 0
    local res = getResourceFromName("tab")
    if res and getResourceState(res) == "running" then
        pcall(function()
            pd = tonumber(exports.tab:getPoliciasEnDuty()) or 0
        end)
    end
    return pd
end

local function avisarPolicia(cfg, ladron)
    if not isElement(ladron) then return end
    for _, p in ipairs(getElementsByType("player")) do
        if exports.factions:isPlayerInFaction(p, 1) or exports.factions:isPlayerInFaction(p, 13) then
            outputChatBox(cfg.alertChat, p, 0, 255, 153)
            notify(p, "info", "Info", cfg.alertNotify)
            if blipsActivos[ladron] and isElement(blipsActivos[ladron][p]) then
                destroyElement(blipsActivos[ladron][p])
            end
            local blip = createBlipAttachedTo(ladron, 50, 2, 255, 0, 0, 255, 0, 200, p)
            blipsActivos[ladron] = blipsActivos[ladron] or {}
            blipsActivos[ladron][p] = blip
            setTimer(function()
                if blipsActivos[ladron] and blipsActivos[ladron][p] and isElement(blipsActivos[ladron][p]) then
                    destroyElement(blipsActivos[ladron][p])
                    blipsActivos[ladron][p] = nil
                end
            end, 120000, 1)
        end
    end
end

local function spawnCajas()
    for _, cfg in ipairs(CAFAS) do
        local obj = createObject(cfg.model, cfg.pos[1], cfg.pos[2], cfg.pos[3], cfg.rot[1], cfg.rot[2], cfg.rot[3])
        setElementInterior(obj, cfg.interior)
        setElementDimension(obj, cfg.dimension)
        setElementData(obj, "crp_misc:caja", cfg.id, false)
        -- flags legacy por compatibilidad
        if cfg.id == "bodega" then
            setElementData(obj, "esCajaF", true, false)
        else
            setElementData(obj, "esCajaFuerte", true, false)
        end
        byElement[obj] = cfg
    end
end
addEventHandler("onResourceStart", resourceRoot, spawnCajas)

addEventHandler("onElementClicked", root, function(mouseButton, buttonState, player)
    if mouseButton ~= "left" or buttonState ~= "down" then return end
    if not isElement(source) or getElementType(source) ~= "object" then return end
    local cfg = byElement[source]
    if not cfg then return end
    if not isElement(player) or getElementType(player) ~= "player" then return end

    if getElementData(player, "muerto") then
        notify(player, "error", "Error", "No puedes robar mientras estás muerto.")
        return
    end

    if cfg.requireIlegal and not esFaccionIlegal(player) then
        notify(player, "error", "Error", "Solo miembros de facciones ilegales pueden forzar esta caja.")
        return
    end

    local pd = getPoliciasEnDuty()
    if pd < cfg.minPd then
        notify(player, "error", "Error", ("Se requieren al menos %d policías en servicio (actualmente %d)."):format(cfg.minPd, pd))
        return
    end

    local key = tostring(cfg.id) .. ":" .. tostring(getPlayerSerial(player))
    local now = getTickCount()
    if cooldown[key] and now - cooldown[key] < cfg.cooldownMs then
        local restante = math.floor((cfg.cooldownMs - (now - cooldown[key])) / 1000)
        notify(player, "error", "Error", "La caja fue forzada hace poco. Espera " .. restante .. " segundos.")
        return
    end

    notify(player, "info", "Info", "Estas intentando abrir la caja fuerte...")
    triggerClientEvent(player, "crp_misc:iniciarRoboCaja", resourceRoot, cfg.id)
    avisarPolicia(cfg, player)
end)

addEvent("crp_misc:recompensaRoboCaja", true)
addEventHandler("crp_misc:recompensaRoboCaja", resourceRoot, function(cajaId)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end
    cajaId = tostring(cajaId or "")

    local cfg
    for _, c in ipairs(CAFAS) do
        if c.id == cajaId then cfg = c break end
    end
    if not cfg then return end

    local x, y, z = getElementPosition(player)
    if getDistanceBetweenPoints3D(x, y, z, cfg.pos[1], cfg.pos[2], cfg.pos[3]) > 3 then
        notify(player, "info", "Info", "Intento de trampa detectado: estás demasiado lejos de la caja fuerte.")
        return
    end
    if getElementInterior(player) ~= cfg.interior or getElementDimension(player) ~= cfg.dimension then
        notify(player, "info", "Info", "No estás en el interior o dimensión correctos.")
        return
    end
    if getElementData(player, "muerto") then
        notify(player, "info", "Info", "Has muerto durante el robo. No obtuviste recompensa.")
        return
    end
    if cfg.requireIlegal and not esFaccionIlegal(player) then
        notify(player, "error", "Error", "Solo miembros de facciones ilegales pueden recibir el botín.")
        return
    end
    if getPoliciasEnDuty() < cfg.minPd then
        notify(player, "info", "Info", "Ya no hay suficientes policías en servicio; no se entrega el botín.")
        return
    end

    local key = tostring(cfg.id) .. ":" .. tostring(getPlayerSerial(player))
    cooldown[key] = getTickCount()
    exports.items:give(player, cfg.rewardItem, cfg.rewardAmount)
    notify(player, "info", "Info", "Has robado exitosamente la caja fuerte y obtuviste " .. cfg.rewardLabel .. ".")
end)

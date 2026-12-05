--[[ Robo La Casa Los Millone$$ ]]

local CFG = {
    model = 2332,
    x = 1233.6103515625,
    y = -806.3408203125,
    z = 1084.0078125 -.6,
    rx = 0,
    ry = 0,
    rz = 0,
    interior = 5,
    dimension = 2187,
    minIlegales = 4,
    nearDist = 10,
    durationMs = 6 * 60 * 1000,
    cooldownMs = 45 * 60 * 1000,
    reward = 35000000,
    alertChat = "*** Alerta: Están robando La Casa Los Millone$$ ***",
    alertNotify = "Están robando La Casa Los Millone$$. Acudan PD y Ejército.",
}

local ILEGAL = { 3, 4, 5 }
local caja
local robo
local lastStart = 0
local blips = {}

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
    outputChatBox("[" .. title .. "] " .. text, player, kind == "error" and 255 or 0, kind == "error" and 80 or 255, 80)
end

local function esIlegal(player)
    if not isElement(player) or not exports.factions or not exports.factions.isPlayerInFactionType then
        return false
    end
    for i = 1, #ILEGAL do
        if exports.factions:isPlayerInFactionType(player, ILEGAL[i]) then
            return true
        end
    end
    return false
end

local function faccionIlegalId(player)
    if not isElement(player) or not exports.factions or not exports.factions.isPlayerInFactionType then
        return nil
    end
    for i = 1, #ILEGAL do
        local ok, fid = exports.factions:isPlayerInFactionType(player, ILEGAL[i])
        if ok then
            return tonumber(fid)
        end
    end
    return nil
end

local function esposado(player)
    return not isElement(player)
        or getElementData(player, "esposado") == true
        or getElementData(player, "player.Cuffed") == true
end

local function muerto(player)
    return not isElement(player) or getElementData(player, "muerto") == true or isPedDead(player)
end

local function enCasa(player)
    return isElement(player)
        and getElementInterior(player) == CFG.interior
        and getElementDimension(player) == CFG.dimension
end

local function contarCerca(starter)
    local fid = faccionIlegalId(starter)
    if not fid then
        return 0
    end
    local n = 0
    for _, p in ipairs(getElementsByType("player")) do
        if esIlegal(p) and exports.factions:isPlayerInFaction(p, fid) and enCasa(p) and not muerto(p) then
            local x, y, z = getElementPosition(p)
            if getDistanceBetweenPoints3D(x, y, z, CFG.x, CFG.y, CFG.z) <= CFG.nearDist then
                n = n + 1
            end
        end
    end
    return n
end

local function avisarPdEjercito(ladron)
    if not isElement(ladron) then
        return
    end
    for _, p in ipairs(getElementsByType("player")) do
        if exports.factions:isPlayerInFaction(p, 1) or exports.factions:isPlayerInFaction(p, 13) then
            outputChatBox(CFG.alertChat, p, 255, 40, 40)
            notify(p, "info", "Central", CFG.alertNotify)
            if blips[p] and isElement(blips[p]) then
                destroyElement(blips[p])
            end
            blips[p] = createBlipAttachedTo(ladron, 50, 2, 255, 0, 0, 255, 0, 200, p)
            setTimer(function(plr)
                if blips[plr] and isElement(blips[plr]) then
                    destroyElement(blips[plr])
                end
                blips[plr] = nil
            end, 120000, 1, p)
        end
    end
end

local function stopBar(player)
    if isElement(player) then
        triggerClientEvent(player, "crp_robo_millon:stop", player)
    end
end

local function cancelar(msg)
    local r = robo
    robo = nil
    if not r then
        return
    end
    if r.timer and isTimer(r.timer) then
        killTimer(r.timer)
    end
    if r.check and isTimer(r.check) then
        killTimer(r.check)
    end
    stopBar(r.player)
    if msg and isElement(r.player) then
        notify(r.player, "error", "Robo", msg)
    end
end

local function pagar()
    local r = robo
    robo = nil
    if not r then
        return
    end
    if r.timer and isTimer(r.timer) then
        killTimer(r.timer)
    end
    if r.check and isTimer(r.check) then
        killTimer(r.check)
    end
    local player = r.player
    stopBar(player)
    if not isElement(player) then
        return
    end
    if muerto(player) then
        notify(player, "error", "Robo", "Has muerto. No hay botín.")
        return
    end
    if esposado(player) then
        notify(player, "error", "Robo", "Estás esposado. No hay botín.")
        return
    end
    if not enCasa(player) then
        notify(player, "error", "Robo", "Saliste de la casa. No hay botín.")
        return
    end
    if exports.players and exports.players.giveMoney then
        exports.players:giveMoney(player, CFG.reward)
    end
    notify(player, "info", "Robo", "Has vaciado la caja de La Casa Los Millone$$. +$35.000.000.")
end

local function iniciar(player)
    lastStart = getTickCount()
    robo = { player = player }
    robo.timer = setTimer(pagar, CFG.durationMs, 1)
    robo.check = setTimer(function()
        if not robo then
            return
        end
        local p = robo.player
        if not isElement(p) or muerto(p) then
            cancelar("Has muerto. El robo se canceló.")
            return
        end
        if not enCasa(p) then
            cancelar("Saliste de la casa. El robo se canceló.")
        end
    end, 1000, 0)
    triggerClientEvent(player, "crp_robo_millon:start", player, CFG.durationMs)
    notify(player, "info", "Robo", "El robo empezó. Quédate 6 minutos dentro de la casa.")
    avisarPdEjercito(player)
end

addEventHandler("onElementClicked", root, function(btn, state, player)
    if btn ~= "left" or state ~= "down" then
        return
    end
    if source ~= caja then
        return
    end
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if muerto(player) then
        notify(player, "error", "Robo", "No puedes robar muerto.")
        return
    end
    if not esIlegal(player) then
        notify(player, "error", "Robo", "Solo facciones ilegales pueden forzar esta caja.")
        return
    end
    if esposado(player) then
        notify(player, "error", "Robo", "No puedes iniciar el robo esposado.")
        return
    end
    if robo then
        notify(player, "error", "Robo", "Ya hay un robo en curso.")
        return
    end
    local now = getTickCount()
    if lastStart > 0 and now - lastStart < CFG.cooldownMs then
        local falta = math.ceil((CFG.cooldownMs - (now - lastStart)) / 60000)
        notify(player, "error", "Robo", "Esta casa se puede robar cada 45 minutos. Faltan " .. falta .. " min.")
        return
    end
    local n = contarCerca(player)
    if n < CFG.minIlegales then
        notify(player, "error", "Robo", "Se necesitan 4 miembros de tu facción ilegal cerca de la caja. Hay " .. n .. ".")
        return
    end
    iniciar(player)
end)

addEventHandler("onPlayerQuit", root, function()
    if robo and robo.player == source then
        cancelar()
    end
end)

addEventHandler("onPlayerWasted", root, function()
    if robo and robo.player == source then
        cancelar("Has muerto. El robo se canceló.")
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    caja = createObject(CFG.model, CFG.x, CFG.y, CFG.z, CFG.rx, CFG.ry, CFG.rz)
    setElementInterior(caja, CFG.interior)
    setElementDimension(caja, CFG.dimension)
    setElementFrozen(caja, true)
    if setObjectBreakable then
        setObjectBreakable(caja, false)
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    cancelar()
    for _, b in pairs(blips) do
        if isElement(b) then
            destroyElement(b)
        end
    end
    blips = {}
end)

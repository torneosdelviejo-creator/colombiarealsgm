local function getPolicias()
    local n = 0
    for _, v in ipairs(getElementsByType("player")) do
        if exports.factions:isPlayerInFaction(v, 1) then
            n = n + 1
        end
    end
    return n
end


local npc = createPed(93, 1817.2099609375, -1442.7763671875, 13.628124237061,266.99655151367)
setElementFrozen(npc, true)
setElementData(npc, "isRobNPC", true)

local playersRobbingNPC = {}
local progressTimerNPC = {}

local markersRobbery = {}
local markersTimers = {}

local lastRobbery = 0 -- ⏱️ Cooldown GLOBAL
local robberyCooldown = 3600000 -- 1h en ms

local robberyTimeNPC = 120000  -- 30s apuntando al NPC
local robberyTimeMarker = 25000 -- 25s dentro del marker

---------------------------------------------------
-- Tiempo bonito 🕒
---------------------------------------------------
local function tiempoRestante(ms)
    local min = math.floor(ms / 60000)
    local seg = math.floor((ms % 60000) / 1000)
    return min .. "m " .. seg .. "s"
end

---------------------------------------------------
-- Aviso a policías 🚓
---------------------------------------------------
local function avisarPolicia(ladron)
    if not isElement(ladron) then return end

    for _, p in ipairs(getElementsByType("player")) do
        if exports.factions:isPlayerInFaction(p, 1)
        or exports.factions:isPlayerInFaction(p, 13)
        or exports.factions:isPlayerInFaction(p, 16) then
        outputChatBox("¡Alerta! Están robando la joyería! Postal: 85", p, 255, 0, 0)
        outputChatBox("[CENTRAL-POLICIAL] Acudan al lugar del robo. (Al lado del SkatePark)", p, 0, 255, 0)
        exports["crp_notify"]:AddInfo(p, "Información", "¡Alerta! Están robando la joyería! Postal: 85")

        end
    end
end

---------------------------------------------------
-- Apuntar al NPC 🔫
---------------------------------------------------
local notifyCooldown = {}

addEventHandler("onPlayerTarget", root, function(target)

    if target ~= npc then return end

    local player = source

    -------------------------------------------------
    -- 🔥 COOLDOWN NOTIFICACIÓN (10s)
    -------------------------------------------------
    local now = getTickCount()

    if notifyCooldown[player] and notifyCooldown[player] > now then
        return
    end

    notifyCooldown[player] = now + 10000

    -------------------------------------------------
    -- 🔥 RESTO
    -------------------------------------------------
    if getPedWeapon(player) == 0 then return end
    if playersRobbingNPC[player] then return end

    -- 📌 GLOBAL COOL-DOWN
    if lastRobbery > now then
        local faltante = lastRobbery - now

        outputChatBox(
            "La joyería fue robada hace poco. Vuelve en " .. tiempoRestante(faltante),
            player,
            255,
            100,
            100
        )

        return
    end
    -- "mafia" = tipo 3 en factions.lua. Evita depender solo de getFactionTipe + IDs string/número.
    local facValida, facID = exports.factions:isPlayerInFactionType(player, "mafia")
    if not facValida then
        facValida, facID = exports.factions:isPlayerInFactionType(player, 3, 4)
    end

    if not facValida then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "Debes pertenecer a una facción ilegal (tipo mafia o cartel) con este personaje.")
        return
    end
    if getPolicias() < 3 then
        outputChatBox(
            "Deben haber al menos 3 policías conectados para poder robar.",
            player,
            255,
            100,
            100
        )
        return
    end

    playersRobbingNPC[player] = true

    setPedAnimation(
        npc,
        "PED",
        "handsup",
        -1,
        true,
        true,
        false,
        false
    )

    triggerClientEvent(
        player,
        "startRobProgress",
        player,
        robberyTimeNPC
    )

    progressTimerNPC[player] = setTimer(function(p)

        if not isElement(p) then return end

        playersRobbingNPC[p] = nil
        progressTimerNPC[p] = nil

        triggerClientEvent(p, "finishRobProgress", p)

        setPedAnimation(npc, false)

        crearMarkersRobo(p)

        lastRobbery = getTickCount() + robberyCooldown

        outputChatBox(
            "¡Rápido! Recoge el botín.",
            p,
            50,
            255,
            50
        )

    end, robberyTimeNPC, 1, player)

    -------------------------------------------------
    -- 🔥 NOTIFICACIÓN
    -------------------------------------------------
    exports["crp_notify"]:AddInfo(
        player,
        "Información",
        "Mantén apuntado al vendedor 2min para robarlo."
    )

    avisarPolicia(player)

end)
---------------------------------------------------
-- Cancelación si deja de apuntar o se va
---------------------------------------------------
addEventHandler("onPlayerTarget", root, function(target)
    local player = source
    if playersRobbingNPC[player] and target ~= npc then
        cancelarAsaltoNPC(player)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    cancelarAsaltoNPC(source)
end)

addEventHandler("onPlayerWasted", root, function()
    cancelarAsaltoNPC(source)
end)

function cancelarAsaltoNPC(player)
    if not playersRobbingNPC[player] then return end
    
    if progressTimerNPC[player] then killTimer(progressTimerNPC[player]) end
    playersRobbingNPC[player] = nil
    progressTimerNPC[player] = nil
    
    setPedAnimation(npc, false)
    triggerClientEvent(player, "cancelRobProgress", player)
end

---------------------------------------------------
-- Crear markers 💰💎
---------------------------------------------------
function crearMarkersRobo(player)
    local puntos = {
        {1827.39453125, -1442.9501953125, 13.628124237061},
        {1827.3212890625, -1433.31640625, 13.628124237061},
        {1818.6634521484, -1435.3884277344, 13.721874237061},
    }

    markersRobbery[player] = {}

    for _, v in ipairs(puntos) do
        local m = createMarker(v[1], v[2], v[3] - 1, "cylinder", 1.2, 255, 215, 0, 200)
        setElementData(m, "robMarkerOwner", player)
        table.insert(markersRobbery[player], m)
    end
end

---------------------------------------------------
-- Acción en marker 📦 -> 💸
---------------------------------------------------
addEventHandler("onMarkerHit", root, function(player)
    if getElementType(player) ~= "player" then return end
    if getElementData(source, "robMarkerOwner") ~= player then return end
    if markersTimers[player] then return end
    
    triggerClientEvent(player, "startRobProgress", player, robberyTimeMarker)
    setPedAnimation(player, "CARRY", "crry_prtial", -1, true, true, true)

    markersTimers[player] = setTimer(function(p, marker)
        if not isElement(p) or not isElement(marker) then return end

        destroyElement(marker)
        markersTimers[p] = nil
        triggerClientEvent(p, "finishRobProgress", p)
        setPedAnimation(p, false)

        --givePlayerMoney(p, 3000000)
exports.items:give(player, 36, 10000000)
    exports["crp_notify"]:AddInfo(player, "Información", "¡Robaste $10,000,000!")
    end, robberyTimeMarker, 1, player, source)
end)

---------------------------------------------------
-- Cancela si sale del marker 🚫
---------------------------------------------------
addEventHandler("onMarkerLeave", root, function(player)
    if getElementType(player) ~= "player" then return end
    if getElementData(source, "robMarkerOwner") ~= player then return end

    if markersTimers[player] then
        killTimer(markersTimers[player])
        markersTimers[player] = nil
        triggerClientEvent(player, "cancelRobProgress", player)
    end

    setPedAnimation(player, false)
end)


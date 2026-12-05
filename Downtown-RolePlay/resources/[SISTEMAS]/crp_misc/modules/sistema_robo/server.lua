-------------------------------------------------
-- 🔥 CONFIG
-------------------------------------------------

local function getPolicias()
    local n = 0
    for _, v in ipairs(getElementsByType("player")) do
        if exports.factions:isPlayerInFaction(v, 1) then
            n = n + 1
        end
    end
    return n
end


local ROB_TIME = 90000 -- 1 minuto y medio
local ROB_MAX_DIST = 10
local ROBBERY_COOLDOWN = 20 * 60000
local POLICE_BLIP_TIME = 7 * 60000

-------------------------------------------------
-- 🔥 TIENDAS
-------------------------------------------------
local tiendas = {

    --  1925.4384765625, -1768.6689453125, 13.598438262939

    {
        x = 2262.7993164062,
        y =  -1677.3341064453,
        z = 15.517370223999,
        rot = 65,
        int = 0,
        dim = 0,
        skin = 17
    },

    {
        x = 1323.78125,
        y = -895.62109375,
        z = 39.62943649292,
        rot = 48,
        int = 0,
        dim = 0,
        skin = 17
    },
    {
        x = 296.49139404297,
        y = -1386.7218017578,
        z = 14.103017807007,
        rot = 82,
        int = 0,
        dim = 0,
        skin = 29
    }
}

-------------------------------------------------
-- 🔥 DATA
-------------------------------------------------
local npcTiendas = {}

-- cooldowns[ped] = tick
local cooldowns = {}

-- activePoliceBlips[player][police] = blip
local activePoliceBlips = {}

-- activeRobberies[player] = { ped, endTimer, checkTimer }
local activeRobberies = {}

local function clearRobberyTimers(player)
    local data = activeRobberies[player]
    if not data then
        return
    end
    if isTimer(data.endTimer) then
        killTimer(data.endTimer)
    end
    if isTimer(data.checkTimer) then
        killTimer(data.checkTimer)
    end
    activeRobberies[player] = nil
end

local function resetNpc(ped)
    if not isElement(ped) then
        return
    end
    setElementData(ped, "storeRobbery:robbing", false)
    setPedAnimation(ped, "COP_AMBIENT", "Coplook_loop", -1, true, false, false, true)
end

local function cancelRobbery(player, ped, reason)
    clearRobberyTimers(player)
    if isElement(ped) then
        resetNpc(ped)
    end
    if isElement(player) then
        triggerClientEvent(player, "storeRobbery:finish", resourceRoot)
        if reason then
            outputChatBox(reason, player, 255, 80, 80)
        end
    end
end

-------------------------------------------------
-- 🔥 POLICIAS
-------------------------------------------------
local function isPolice(player)

    return
        exports.factions:isPlayerInFaction(player, 1)
        or
        exports.factions:isPlayerInFaction(player, 13)
        or
        exports.factions:isPlayerInFaction(player, 16)
end

-------------------------------------------------
-- 🔥 CREAR NPCS
-------------------------------------------------
addEventHandler(
    "onResourceStart",
    resourceRoot,

    function()

        for _, v in ipairs(tiendas) do

            local ped =
                createPed(
                    v.skin,
                    v.x,
                    v.y,
                    v.z,
                    v.rot
                )

            -------------------------------------------------
            -- 🔥 SETTINGS
            -------------------------------------------------
            setElementInterior(
                ped,
                v.int
            )

            setElementDimension(
                ped,
                v.dim
            )

            setElementFrozen(
                ped,
                true
            )

            -------------------------------------------------
            -- 🔥 DATA
            -------------------------------------------------
            setElementData(
                ped,
                "storeRobbery:npc",
                true
            )

            setElementData(
                ped,
                "storeRobbery:robbing",
                false
            )

            -------------------------------------------------
            -- 🔥 ANIM NORMAL
            -------------------------------------------------
            setPedAnimation(
                ped,
                "COP_AMBIENT",
                "Coplook_loop",
                -1,
                true,
                false,
                false,
                true
            )

            -------------------------------------------------
            -- 🔥 GUARDAR
            -------------------------------------------------
            table.insert(
                npcTiendas,
                ped
            )
        end

        outputDebugString(
            "[STORE ROBBERY] NPCS CREADOS: "
            ..
            tostring(#npcTiendas)
        )
    end
)

-------------------------------------------------
-- 🔥 ALERTAR POLICIA
-------------------------------------------------
local function alertPolice(player)

    activePoliceBlips[player] = {}

    -------------------------------------------------
    -- 🔥 AVISAR FACCIONES
    -------------------------------------------------
    for _, p in ipairs(
        getElementsByType("player")
    ) do

        if isPolice(p) then

            outputChatBox(
                "*** CENTRAL: Robo a tienda en progreso. GPS activado sobre el sospechoso. ***",
                p,
                50,
                150,
                255
            )

            -------------------------------------------------
            -- 🔥 BLIP
            -------------------------------------------------
            local blip =
                createBlipAttachedTo(
                    player,
                    41,
                    2,
                    0,
                    120,
                    255,
                    255,
                    0,
                    99999,
                    p
                )

            activePoliceBlips[player][p] =
                blip
        end
    end

    -------------------------------------------------
    -- 🔥 MOSTRAR HUD AL LADRON
    -------------------------------------------------


    -------------------------------------------------
    -- 🔥 QUITAR BLIPS
    -------------------------------------------------
    setTimer(function()

        if not activePoliceBlips[player] then
            return
        end

        for _, blip in pairs(
            activePoliceBlips[player]
        ) do

            if isElement(blip) then
                destroyElement(blip)
            end
        end

        activePoliceBlips[player] = nil

        -------------------------------------------------
        -- 🔥 OCULTAR HUD
        -------------------------------------------------
        if isElement(player) then

            triggerClientEvent(
                player,
                "storeRobbery:hidePolice",
                resourceRoot
            )

            outputChatBox(
                "La policía perdió tu rastreo.",
                player,
                0,
                255,
                0
            )
        end

    end, POLICE_BLIP_TIME, 1)
end

-------------------------------------------------
-- 🔥 INICIAR ROBO
-------------------------------------------------
addEvent(
    "storeRobbery:start",
    true
)

addEventHandler(
    "storeRobbery:start",
    root,

    function(ped)

        local player = client
    if getPolicias() < 0 then
        outputChatBox(
            "Deben haber al menos 0 policías conectados para poder robar.",
            player,
            255,
            100,
            100
        )
        return
    end
        -------------------------------------------------
        -- 🔥 VALIDAR
        -------------------------------------------------
        if not isElement(player)
        or not isElement(ped) then
            return
        end

        if activeRobberies[player] then
            outputChatBox("Ya estás robando una tienda.", player, 255, 100, 100)
            return
        end

        local px, py, pz = getElementPosition(player)
        local x, y, z = getElementPosition(ped)
        if getDistanceBetweenPoints3D(px, py, pz, x, y, z) > ROB_MAX_DIST then
            outputChatBox("Acércate más al vendedor (máx 10m).", player, 255, 100, 100)
            return
        end

        if not getElementData(
            ped,
            "storeRobbery:npc"
        ) then
            return
        end

        -------------------------------------------------
        -- 🔥 YA ROBANDO
        -------------------------------------------------
        if getElementData(
            ped,
            "storeRobbery:robbing"
        ) then

            outputChatBox(
                "Este vendedor ya está siendo robado.",
                player,
                255,
                0,
                0
            )

            return
        end

        -------------------------------------------------
        -- 🔥 COOLDOWN
        -------------------------------------------------
        local now =
            getTickCount()

        if cooldowns[ped]
        and now < cooldowns[ped] then

            local restante =
                math.ceil(
                    (
                        cooldowns[ped]
                        -
                        now
                    ) / 60000
                )

            outputChatBox(
                "Esta tienda ya fue robada. Espera "
                ..
                restante
                ..
                " minutos.",
                player,
                255,
                0,
                0
            )

            return
        end

        -------------------------------------------------
        -- 🔥 MARCAR ROBANDO
        -------------------------------------------------
        setElementData(
            ped,
            "storeRobbery:robbing",
            true
        )

        -------------------------------------------------
        -- 🔥 ANIM ASUSTADO
        -------------------------------------------------
        setPedAnimation(
            ped,
            "SHOP",
            "SHP_Rob_React",
            -1,
            true,
            false,
            false,
            true
        )

        -------------------------------------------------
        -- 🔥 SONIDO TIMBRE
        -------------------------------------------------
        triggerClientEvent(
            root,
            "storeRobbery:ring",
            root,
            ped
        )

        -------------------------------------------------
        -- 🔥 PANEL ROBO
        -------------------------------------------------
        triggerClientEvent(
            player,
            "storeRobbery:progress",
            resourceRoot,
            ped,
            ROB_TIME
        )

        -------------------------------------------------
        -- 🔥 ALERTA PD
        -------------------------------------------------
        alertPolice(player)

        clearRobberyTimers(player)

        -------------------------------------------------
        -- 🔥 CHECK DISTANCIA CADA SEGUNDO (max 10m)
        -------------------------------------------------
        local checkTimer = setTimer(function()
            if not isElement(player) or not isElement(ped) then
                clearRobberyTimers(player)
                resetNpc(ped)
                return
            end
            if not getElementData(ped, "storeRobbery:robbing") then
                clearRobberyTimers(player)
                return
            end
            local px, py, pz = getElementPosition(player)
            local x, y, z = getElementPosition(ped)
            if getDistanceBetweenPoints3D(px, py, pz, x, y, z) > ROB_MAX_DIST then
                cancelRobbery(player, ped, "Te alejaste más de 10m. El robo se canceló.")
            end
        end, 1000, 0)

        -------------------------------------------------
        -- 🔥 FINALIZAR ROBO (1:30)
        -------------------------------------------------
        local endTimer = setTimer(function()

            -------------------------------------------------
            -- 🔥 VALIDAR
            -------------------------------------------------
            if not isElement(player)
            or not isElement(ped) then
                clearRobberyTimers(player)
                return
            end

            -------------------------------------------------
            -- 🔥 SIGUE ROBANDO
            -------------------------------------------------
            if not getElementData(
                ped,
                "storeRobbery:robbing"
            ) then
                clearRobberyTimers(player)
                return
            end

            -------------------------------------------------
            -- 🔥 DISTANCIA
            -------------------------------------------------
            local px, py, pz =
                getElementPosition(player)

            local x, y, z =
                getElementPosition(ped)

            if getDistanceBetweenPoints3D(
                px, py, pz,
                x, y, z
            ) > ROB_MAX_DIST then
                cancelRobbery(player, ped, "Te alejaste demasiado.")
                return
            end

            clearRobberyTimers(player)

            -------------------------------------------------
            -- 🔥 RECOMPENSA
            -------------------------------------------------
            local reward =
                math.random(
                    800000,
                    2800000
                )

            givePlayerMoney(
                player,
                reward
            )

            outputChatBox(
                "Robaste $"..
                tostring(reward),
                player,
                0,
                255,
                0
            )

            -------------------------------------------------
            -- 🔥 TERMINAR CLIENTE
            -------------------------------------------------
            triggerClientEvent(
                player,
                "storeRobbery:finish",
                resourceRoot
            )

            -------------------------------------------------
            -- 🔥 RESET NPC
            -------------------------------------------------
            resetNpc(ped)

            -------------------------------------------------
            -- 🔥 COOLDOWN SOLO ESTE NPC
            -------------------------------------------------
            cooldowns[ped] =
                getTickCount()
                +
                ROBBERY_COOLDOWN

        end, ROB_TIME, 1)

        activeRobberies[player] = {
            ped = ped,
            endTimer = endTimer,
            checkTimer = checkTimer,
        }
    end
)

-------------------------------------------------
-- 🔥 CANCELAR ROBO
-------------------------------------------------
addEvent(
    "storeRobbery:cancel",
    true
)

addEventHandler(
    "storeRobbery:cancel",
    root,

    function(ped)

        local player = client
        if not isElement(player) then
            return
        end

        -------------------------------------------------
        -- 🔥 VALIDAR
        -------------------------------------------------
        if not isElement(ped) then
            return
        end

        if not getElementData(
            ped,
            "storeRobbery:npc"
        ) then
            return
        end

        cancelRobbery(player, ped, "Te alejaste más de 10m. El robo se canceló.")
    end
)

addEventHandler("onPlayerQuit", root, function()
    local data = activeRobberies[source]
    if data then
        clearRobberyTimers(source)
        resetNpc(data.ped)
    end
end)

-------------------------------------------------
-- 🔥 LIMPIAR
-------------------------------------------------
addEventHandler(
    "onResourceStop",
    resourceRoot,

    function()

        for _, ped in ipairs(
            npcTiendas
        ) do

            if isElement(ped) then
                destroyElement(ped)
            end
        end
    end
)
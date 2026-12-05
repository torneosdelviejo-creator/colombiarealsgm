-- DESHUESADERO
-- Solo se necesita que el vehículo esté robado para deshuesarlo.
-- No se le cobra nada al jugador. Al terminar se le entrega Dinero Sucio (item 36)
-- por una cantidad aleatoria configurable abajo.

local PAGO_MIN = 7000000
local PAGO_MAX = 10000000
local ITEM_DINERO_SUCIO = 36
local ITEM_CABLEADO     = 169
local ITEM_POLVORA      = 98
local EXPLOSION_SEGUNDOS = 7

-- Helpers de notificaciones (crp_notify) con fallback a chat si no estuviera corriendo.
local NOTIFY_TITLE = "Deshuesadero"

local function notifyError(player, msg)
    if exports["crp_notify"] and exports["crp_notify"].AddError then
        exports["crp_notify"]:AddError(player, NOTIFY_TITLE, msg)
    else
        outputChatBox("ℹ - " .. msg, player, 255, 80, 80)
    end
end

local function notifyInfo(player, msg)
    if exports["crp_notify"] and exports["crp_notify"].AddInfo then
        exports["crp_notify"]:AddInfo(player, NOTIFY_TITLE, msg)
    else
        outputChatBox("ℹ - " .. msg, player, 255, 200, 0)
    end
end

local function notifySuccess(player, msg)
    if exports["crp_notify"] and exports["crp_notify"].AddSuccess then
        exports["crp_notify"]:AddSuccess(player, NOTIFY_TITLE, msg)
    else
        outputChatBox("ℹ - " .. msg, player, 0, 255, 0)
    end
end

-- Visual: el marker queda invisible y arriba se dibuja un texto flotante + aura en el suelo
-- mediante dx_world_markers (la lógica de dibujado está en client.lua).
local deshuesaderoMarker = createMarker(-75.0615234375, -1118.166015625, 1.578125 - 1, "cylinder", 3.0, 255, 0, 0, 0)
setElementData(deshuesaderoMarker, "isDeshuesadero", true)

local function formatMoney(amount)
    local formatted = tostring(math.floor(amount))
    while true do
        local replacements
        formatted, replacements = string.gsub(formatted, "^(%-?%d+)(%d%d%d)", "%1.%2")
        if replacements == 0 then
            break
        end
    end
    return formatted
end

local function getPagoDeshuesadero()
    if PAGO_MIN >= PAGO_MAX then return PAGO_MIN end
    return math.random(PAGO_MIN, PAGO_MAX)
end

-- Solo se deshuesan vehículos con denuncia de robo activa (tabla robos, tipo 1, objetoID = idveh).
-- Cada denuncia (roboID) se deshuesa una sola vez: hasta que la PD recupere el vehículo
-- (borra la denuncia) y lo vuelvan a robar, no se puede deshuesar de nuevo.
local enProceso = {}
local deshuesados = {}

local function denunciasActivas(vehID)
    local rows = exports.sql:query_assoc("SELECT roboID FROM robos WHERE tipo = 1 AND objetoID = " .. vehID)
    local ids = {}
    if type(rows) == "table" then
        for _, row in ipairs(rows) do
            local id = tonumber(row.roboID)
            if id then
                ids[#ids + 1] = id
            end
        end
    end
    return ids
end

local function marcarDeshuesado(vehID, roboIDs)
    local ts = getRealTime().timestamp
    for _, roboID in ipairs(roboIDs) do
        deshuesados[roboID] = true
        exports.sql:query_free(("REPLACE INTO crp_deshuesadero_robos (robo_id, vehicle_id, ts) VALUES (%d, %d, %d)"):format(roboID, vehID, ts))
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    exports.sql:query_free("CREATE TABLE IF NOT EXISTS crp_deshuesadero_robos (robo_id INT NOT NULL PRIMARY KEY, vehicle_id INT NOT NULL, ts INT NOT NULL)")
    local rows = exports.sql:query_assoc("SELECT robo_id FROM crp_deshuesadero_robos")
    if type(rows) == "table" then
        for _, row in ipairs(rows) do
            local id = tonumber(row.robo_id)
            if id then
                deshuesados[id] = true
            end
        end
    end
end)

addEventHandler("onMarkerHit", deshuesaderoMarker, function(player, matchingDimension)
    if not matchingDimension then return end
    if not isElement(player) or getElementType(player) ~= "player" then return end

    local vehicle = getPedOccupiedVehicle(player)
    if not vehicle then
        notifyError(player, "Debes estar dentro de un vehículo para usar el deshuesadero.")
        return
    end

    -- Solo el conductor recibe el pago / activa el deshuese.
    if getVehicleController(vehicle) ~= player then
        notifyError(player, "Sólo el conductor del vehículo puede deshuesarlo.")
        return
    end

    local vehID = tonumber(getElementData(vehicle, "idveh"))
    if not vehID then
        notifyError(player, "Este vehículo no tiene un ID válido.")
        return
    end

    if enProceso[vehID] then
        notifyError(player, "Este vehículo ya se está deshuesando.")
        return
    end

    local roboIDs = denunciasActivas(vehID)
    if #roboIDs == 0 then
        notifyError(player, "Este vehículo no tiene denuncia de robo. Solo se deshuesan vehículos robados.")
        return
    end
    for _, roboID in ipairs(roboIDs) do
        if deshuesados[roboID] then
            notifyError(player, "Este vehículo ya fue deshuesado. No se puede deshuesar de nuevo hasta que la policía lo recupere.")
            return
        end
    end

    enProceso[vehID] = true

    notifyInfo(player, ("Sal rápido del vehículo, será deshuesado en %d segundos."):format(EXPLOSION_SEGUNDOS))

    setVehicleEngineState(vehicle, false)

    -- Countdown en chat (en notify sería 7 popups, muy molesto): se mantiene en chat ligero.
    for i = 1, EXPLOSION_SEGUNDOS do
        setTimer(function(p, t)
            if isElement(p) then
                outputChatBox("ℹ - Explosión en " .. t .. " segundos...", p, 255, 200, 0)
            end
        end, (i - 1) * 1000, 1, player, EXPLOSION_SEGUNDOS - i + 1)
    end

    setTimer(function(v, p, id)
        enProceso[id] = nil

        if not isElement(v) or isVehicleBlown(v) or not isElementWithinMarker(v, deshuesaderoMarker) then
            if isElement(p) then
                notifyError(p, "El vehículo salió del deshuesadero. Deshuese cancelado.")
            end
            return
        end

        -- La vida se lee antes de explotarlo (después siempre sería 0).
        local health = math.floor(getElementHealth(v))
        blowVehicle(v)
        marcarDeshuesado(id, roboIDs)

        if isElement(p) then

            -------------------------------------------------
            -- 🔥 PAGO BASE
            -------------------------------------------------
            local pago =
                getPagoDeshuesadero()

            -------------------------------------------------
            -- 🔥 DESCUENTO POR DAÑO
            -------------------------------------------------
            local descuento = 0

            if health < 1000 then

                -------------------------------------------------
                -- 🔥 DAÑO
                -------------------------------------------------
                local dano =
                    1000 - health

                -------------------------------------------------
                -- 🔥 ENTRE 50K Y 100K
                -------------------------------------------------
                descuento =
                    math.floor(
                        50000
                        +
                        (
                            (dano / 1000)
                            *
                            50000
                        )
                    )
            end

            -------------------------------------------------
            -- 🔥 PAGO FINAL
            -------------------------------------------------
            pago =
                math.max(
                    0,
                    pago - descuento
                )

            -------------------------------------------------
            -- 🔥 DAR ITEMS
            -------------------------------------------------
            if exports.items and exports.items.give then

                local okDinero =
                    exports.items:give(
                        p,
                        ITEM_DINERO_SUCIO,
                        pago,
                        "Dinero Sucio"
                    )

                local okCableado =
                    exports.items:give(
                        p,
                        ITEM_CABLEADO,
                        1,
                        "Cableado"
                    )

                local okPolvora =
                    exports.items:give(
                        p,
                        ITEM_POLVORA,
                        1,
                        "Polvora"
                    )

                -------------------------------------------------
                -- 🔥 DINERO
                -------------------------------------------------
                if okDinero then

                    if descuento > 0 then

                        notifySuccess(
                            p,
                            "Recibiste $"..
                            formatMoney(pago)..
                            " en dinero sucio. Se descontaron $"..
                            formatMoney(descuento)..
                            " por daños del vehículo."
                        )

                    else

                        notifySuccess(
                            p,
                            "Recibiste $"..
                            formatMoney(pago)..
                            " en dinero sucio por el deshuese."
                        )
                    end

                else

                    notifyError(
                        p,
                        "No se pudo entregar el dinero sucio (inventario lleno o error)."
                    )
                end

                -------------------------------------------------
                -- 🔥 ITEMS
                -------------------------------------------------
                if okCableado and okPolvora then

                    notifySuccess(
                        p,
                        "Recibiste además 1 Cableado y 1 Polvora."
                    )

                elseif okCableado or okPolvora then

                    notifyInfo(
                        p,
                        "Aviso: solo parte del Cableado/Polvora pudo entregarse."
                    )

                else

                    notifyError(
                        p,
                        "No se pudieron entregar Cableado y Polvora."
                    )
                end

            else

                notifyError(
                    p,
                    "El sistema de items no está disponible. Avisa a un administrador."
                )
            end

            -------------------------------------------------
            -- 🔥 FINAL
            -------------------------------------------------
            notifyInfo(
                p,
                "El vehículo fue deshuesado."
            )
        end

    end, EXPLOSION_SEGUNDOS * 1000, 1, vehicle, player, vehID)
end)



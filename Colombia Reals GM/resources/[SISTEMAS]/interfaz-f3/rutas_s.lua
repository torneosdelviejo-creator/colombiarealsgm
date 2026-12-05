--[[
    Lista de rutas de la faccion para el F3.
    Lee rutas_jugadores / rutas_ranking (las escribe GMCO).
]]

local function factionAllowed(factionId)
    factionId = tonumber(factionId)
    local cfg = F3RutasSettings
    if not factionId or type(cfg) ~= "table" or type(cfg.factions) ~= "table" then
        return false
    end
    return cfg.factions[factionId] == true
end

local function canView(player, factionId)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if getElementData(player, "account:gmduty") or getElementData(player, "staffduty") then
        return true
    end
    if exports.players and exports.players.getOption and exports.players:getOption(player, "staffduty") then
        return true
    end
    if exports.factions and exports.factions.isPlayerInFaction then
        return exports.factions:isPlayerInFaction(player, factionId, 1) and true or false
    end
    return false
end

local function pushRoutes(player, factionId)
    factionId = tonumber(factionId)
    local payload = {
        enabled = false,
        factionId = factionId or 0,
        total = 0,
        fecha = "",
        drivers = {},
    }
    if not factionId or not factionAllowed(factionId) or not canView(player, factionId) then
        triggerClientEvent(player, "f3rutas:sync", player, payload)
        return
    end

    payload.enabled = true
    local rank = exports.sql:query_assoc_single("SELECT rutas, ultima_fecha FROM rutas_ranking WHERE factionID = " .. factionId .. " LIMIT 1")
    if rank then
        payload.total = tonumber(rank.rutas) or 0
        payload.fecha = tostring(rank.ultima_fecha or "")
    end

    local rows = exports.sql:query_assoc("SELECT nombre, rutas FROM rutas_jugadores WHERE factionID = " .. factionId .. " ORDER BY rutas DESC LIMIT 200")
    if rows then
        for _, row in ipairs(rows) do
            payload.drivers[#payload.drivers + 1] = {
                nombre = tostring(row.nombre or "Desconocido"),
                rutas = tonumber(row.rutas) or 0,
            }
        end
    end
    if payload.total <= 0 then
        local sum = 0
        for _, driver in ipairs(payload.drivers) do
            sum = sum + driver.rutas
        end
        payload.total = sum
    end
    triggerClientEvent(player, "f3rutas:sync", player, payload)
end

addEvent("f3rutas:request", true)
addEventHandler("f3rutas:request", root, function(factionId)
    if client ~= source then return end
    pushRoutes(client, factionId)
end)

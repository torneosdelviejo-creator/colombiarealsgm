--[[
    Exports para el GameMode y otros resources (solo servidor). Ejemplos:

        exports.rp_guard:allowTeleport(player, 5000)
        exports.rp_guard:grantGrace(player, "health", 3000)      -- "move","health","armor","ammo","nodamage"
        exports.rp_guard:grantGrace(vehicle, "vhealth", 3000)
        exports.rp_guard:registerWeapon(player, 31)
        exports.rp_guard:registerVehicleRepair(vehicle)
        exports.rp_guard:trackCurrency(player, "banco", 2500, "nomina")
        exports.rp_guard:trackItem(player, "materiales", 10, "mina")
        exports.rp_guard:flag(player, "mi_modulo", "codigo", 10, { info = "..." })
        exports.rp_guard:getScore(player)

    Los avisos se pueden escuchar con el evento de servidor "onGuardDetection"
    (source = jugador; module, code, weight, score, details).
]]

local function callerName()
    return sourceResource and getResourceName(sourceResource) or "?"
end

function flag(player, module, code, weight, details)
    if type(code) ~= "string" then return false end
    if type(details) ~= "table" then details = { info = details } end
    details.resource = callerName()
    return Guard.flag(player, tostring(module or "ext"), code, weight, details)
end

function grantGrace(element, kind, ms)
    if type(kind) ~= "string" then return false end
    return Guard.grantGrace(element, kind, tonumber(ms))
end

function allowTeleport(player, ms)
    return Guard.grantGrace(player, "move", tonumber(ms))
end

function registerWeapon(player, weapon)
    return Guard.registerWeapon(player, weapon)
end

function registerVehicleRepair(vehicle)
    return Guard.registerVehicleRepair(vehicle)
end

function trackCurrency(player, currency, delta, reason)
    if type(currency) ~= "string" then return false end
    return Guard.trackGain(player, "cur:" .. currency, delta, callerName() .. ":" .. tostring(reason or "?"))
end

function trackItem(player, itemId, delta, reason)
    if itemId == nil then return false end
    return Guard.trackGain(player, "item:" .. tostring(itemId), delta, callerName() .. ":" .. tostring(reason or "?"))
end

function getScore(player)
    return Guard.getScore(player)
end

function resetScore(player)
    Guard.resetScore(player)
    return true
end

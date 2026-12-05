local webhookURL = "https://discord.com/api/webhooks/1378407125096861696/VrNcNSZ7Pjjotk2jGJ4DfZe7Cjkfd5mSCaR8WtelQVaosgc7EjRJJ8IL-W4NAcVM7hA9"

-- =====================================================
-- ENVÍO A DISCORD (STAFF + COMANDO + IP + SERIAL)
-- =====================================================
function sendToDiscord(player, command)
    if not isElement(player) then return end

    local staffName = exports.players:getCharacterName(player)
        or getPlayerName(player):gsub("_", " ")

    local ip = getPlayerIP(player) or "Desconocida"
    local serial = getPlayerSerial(player) or "Desconocido"

    local json = [[
{
  "content": "@everyone @here",
  "username": "Logs Administrativos",
  "allowed_mentions": {
    "parse": ["everyone"]
  },
  "embeds": [
    {
      "title": "⚠️ Comando Administrativo Ejecutado",
      "color": 15158332,
      "fields": [
        { "name": "👮 Staff", "value": "]] .. staffName .. [[", "inline": true },
        { "name": "💬 Comando", "value": "]] .. command .. [[", "inline": true },
        { "name": "⏰ Hora", "value": "]] .. getLocalTimeString() .. [[", "inline": true },
        { "name": "🌐 IP", "value": "]] .. ip .. [[", "inline": false },
        { "name": "🧬 Serial", "value": "]] .. serial .. [[", "inline": false }
      ]
    }
  ]
}
]]

    fetchRemote(webhookURL, {
        method = "POST",
        headers = {
            ["Content-Type"] = "application/json"
        },
        postData = json
    }, function() end)
end

-- =====================================================
-- HORA LOCAL
-- =====================================================
function getLocalTimeString()
    local t = getRealTime().timestamp - (5 * 3600)
    local lt = getRealTime(t)
    return string.format("%02d:%02d:%02d", lt.hour, lt.minute, lt.second)
end

-- =====================================================
-- VERIFICAR STAFF
-- =====================================================
function isPStaff(player)
    if not player or not exports.players or not exports.players:isLoggedIn(player) then 
        return false 
    end

    local charID = exports.players:getCharacterID(player)
    if not charID then 
        return false 
    end

    local result = exports.sql:query_assoc_single(
        "SELECT pstaff FROM characters WHERE characterID = " .. tostring(charID)
    )

    return result and tonumber(result.pstaff) == 1
end

-- =====================================================
-- COMANDOS PROTEGIDOS
-- =====================================================
local comandosProtegidos = {
    ["m"] = true,
    ["jp"] = true,
    ["goto"] = true,
    ["get"] = true,
    ["gotoveh"] = true,
    ["getveh"] = true,
    ["gotoint"] = true,
    ["sethp"] = true,
    ["freeze"] = true,
    ["unfreeze"] = true,
    ["revivir"] = true,
    ["staff"] = true,
    ["conectados"] = true,
    ["factions"] = true,
    ["low"] = true,
    ["titular"] = true,
    ["verjailde"] = true,
    ["togglemodchat"] = true,
    ["togglepm"] = true,
    ["jail"] = true,
    ["kick"] = true,
    ["spec"] = true,
    ["rv"] = true,
    ["staffduty"] = true,
    ["freecam"] = true,
    ["respawnvehicles"] = true,
    ["rvs"] = true,
    ["refillvehicles"] = true,
    ["datos"] = true,
    ["liberar"] = true,
    ["createtext"] = true,
    ["deletetext"] = true,
    ["nearbytexts"] = true,
    ["nearbyvehs"] = true,
    ["createshop"] = true,
    ["deleteshop"] = true,
    ["nearbyshops"] = true,
    ["delveh"] = true,
    ["vehsf"] = true,
    ["color"] = true,
    ["edad"] = true,
    ["genero"] = true,
    ["getint"] = true,
    ["nearbyints"] = true,
    ["createatm"] = true,
    ["deleteatm"] = true,
    ["nearbyatms"] = true,
    ["markteleport"] = true,
    ["createteleport"] = true,
    ["nearbyteleports"] = true,
    ["setfaction"] = true,
    ["createfuelpoint"] = true,
    ["fixveh"] = true,
    ["veh"] = true,
    ["deleteveh"] = true,
    ["banserial"] = true,
    ["banip"] = true,
    ["ban"] = true,
    ["deleteint"] = true,
    ["createint"] = true,
    ["createvehicle"] = true,
    ["deletevehicle"] = true,
    ["delint"] = true,
    ["setowner"] = true,
    ["invisible"] = true,
    ["mandarsura"] = true,
    ["mandarpd"] = true,
    ["mandarpizza"] = true,
    ["makeveh"] = true,
    ["car"] = true,
    ["unjail"] = true,
    ["radiostaff"] = true,
    ["mutepm"] = true,
    ["jail"] = true,
    ["fecha"] = true,
    ["giveitem"] = true,
    ["setintprice"] = true,
    ["createperiodico"] = true,
    ["nearbyperiodicos"] = true,
    ["deleteperiodico"] = true, 
    ["createcabina"] = true,
    ["deletecabina"] = true,
    ["nearbycabinas"] = true,
    ["setintowner"] = true,
    ["setintname"] = true,
    ["faleatorio"] = true,
    ["fquitar"] = true,
    ["setvehiclefaction"] = true,
    ["setvehcolor"] = true,
    ["setowner"] = true,



}

-- =====================================================
-- COMANDOS QUE SE LOGEAN
-- =====================================================
local comandosLog = {
    ["ban"] = true,
    ["banip"] = true,
    ["kick"] = true,
    ["banserial"] = true,
    ["deleteint"] = true,
    ["createint"] = true,
    ["createvehicle"] = true,
    ["deletevehicle"] = true,
    ["veh"] = true,
    ["delint"] = true,
    ["setowner"] = true,
    ["datos"] = true,
}

-- =====================================================
-- GUARD CENTRAL (chat nativo + crp_chat / executeCommandHandler)
-- Devuelve false si el comando queda bloqueado.
-- =====================================================
function handleCommandGuard(player, cmd)
    if not isElement(player) then
        return false
    end
    cmd = string.lower(tostring(cmd or ""))
    if cmd == "" then
        return true
    end

    if comandosLog[cmd] then
        sendToDiscord(player, "/" .. cmd)
    end

    if comandosProtegidos[cmd] and not isPStaff(player) then
        return false
    end
    return true
end

-- =====================================================
-- EVENTO PRINCIPAL (chat / consola nativa MTA)
-- =====================================================
addEventHandler("onPlayerCommand", root, function(cmd)
    if not handleCommandGuard(source, cmd) then
        cancelEvent()
        outputChatBox("No tienes permisos para usar este comando.", source, 255, 50, 50)
    end
end)

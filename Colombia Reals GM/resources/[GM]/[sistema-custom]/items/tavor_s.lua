--[[ IWI Tavor TAR-21 — policía. Stats de M4 (arma 31), modelo AK-47, sonido propio. ]]

local TAVOR_WEAPON = 31
local TAVOR_ITEM = 197
local TAVOR_NAME = "IWI Tavor TAR-21"
local MAG_ITEM = 43
local MAG_AMMO = 30
local GUN_AMMO = 31
local lastTar = {}
local lastMags = {}

local function isPoliceOrArmy(player)
    if not (exports.factions and exports.factions.isPlayerInFaction) then
        return false
    end
    return exports.factions:isPlayerInFaction(player, 1) or exports.factions:isPlayerInFaction(player, 13)
end

local function cooling(map, player, ms)
    local now = getTickCount()
    if map[player] and now - map[player] < ms then
        return true
    end
    map[player] = now
    return false
end

function givePoliceTavor(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false, "Jugador inválido."
    end
    if not exports.players:isLoggedIn(player) then
        return false, "No estás logueado."
    end
    if not isPoliceOrArmy(player) then
        return false, "Solo PD y Ejército pueden reclamar el Tavor."
    end
    if cooling(lastTar, player, 2500) then
        return false, "Espera un momento."
    end
    if has(player, TAVOR_ITEM) then
        return false, "Ya tienes un IWI Tavor TAR-21 en el inventario."
    end
    local tavorFlag = getElementData(player, "arma:tavor")
    if tavorFlag == true or tavorFlag == "true" or tavorFlag == 1 then
        return false, "Ya tienes el Tavor equipado."
    end
    if not give(player, TAVOR_ITEM, TAVOR_WEAPON, TAVOR_NAME, GUN_AMMO) then
        return false, "No se pudo guardar el Tavor en el inventario."
    end
    give(player, MAG_ITEM, TAVOR_WEAPON, "Cargador Arma", MAG_AMMO)
    give(player, MAG_ITEM, TAVOR_WEAPON, "Cargador Arma", MAG_AMMO)
    if exports.chat and exports.chat.me then
        exports.chat:me(player, "retira un IWI Tavor TAR-21 de la armería.")
    end
    return true, "IWI Tavor TAR-21 y 2 cargadores al inventario. Úsalo desde el inventario."
end

function givePoliceTavorAmmo(player, magCount)
    magCount = tonumber(magCount) or 2
    if magCount < 1 then magCount = 1 end
    if magCount > 4 then magCount = 4 end
    if not isElement(player) or getElementType(player) ~= "player" then
        return false, "Jugador inválido."
    end
    if not exports.players:isLoggedIn(player) then
        return false, "No estás logueado."
    end
    if not isPoliceOrArmy(player) then
        return false, "Solo PD y Ejército pueden reclamar munición del Tavor."
    end
    if cooling(lastMags, player, 4000) then
        return false, "Espera un momento para reclamar más cargadores."
    end
    for _ = 1, magCount do
        give(player, MAG_ITEM, TAVOR_WEAPON, "Cargador Arma", MAG_AMMO)
    end
    if exports.chat and exports.chat.me then
        exports.chat:me(player, "retira cargadores del Tavor de la armería.")
    end
    return true, "Has reclamado " .. magCount .. " cargadores de Tavor/M4."
end

addCommandHandler("tar", function(player)
    local ok, msg = givePoliceTavor(player)
    if ok then
        outputChatBox("[PD] " .. msg, player, 80, 180, 255)
        outputChatBox("Mismas características que la M4. Cargadores de M4 (ítem 43).", player, 200, 200, 200)
    else
        outputChatBox(msg, player, 255, 70, 70)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    lastTar[source] = nil
    lastMags[source] = nil
    if getElementData(source, "arma:tavor") then
        setElementData(source, "arma:tavor", false)
    end
end)

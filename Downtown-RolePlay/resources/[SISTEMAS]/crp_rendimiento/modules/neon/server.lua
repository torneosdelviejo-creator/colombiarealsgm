local vehicles = {
    [400] = true, [401] = true, [402] = true, [403] = true, [404] = true, [405] = true,
    [409] = true, [410] = true, [411] = true, [412] = true, [413] = true, [415] = true,
    [416] = true, [418] = true, [419] = true, [420] = true, [421] = true, [422] = true,
    [423] = true, [426] = true, [428] = true, [429] = true, [431] = true, [434] = true,
    [436] = true, [437] = true, [438] = true, [439] = true, [440] = true, [442] = true,
    [445] = true, [446] = true, [451] = true, [458] = true, [459] = true, [466] = true,
    [467] = true, [470] = true, [474] = true, [475] = true, [477] = true, [479] = true,
    [480] = true, [482] = true, [483] = true, [489] = true, [490] = true, [491] = true,
    [492] = true, [494] = true, [495] = true, [496] = true, [498] = true, [499] = true,
    [500] = true, [502] = true, [503] = true, [504] = true, [505] = true, [506] = true,
    [507] = true, [508] = true, [516] = true, [517] = true, [518] = true, [525] = true,
    [526] = true, [527] = true, [528] = true, [529] = true, [533] = true, [534] = true,
    [535] = true, [536] = true, [540] = true, [541] = true, [542] = true, [543] = true,
    [545] = true, [546] = true, [547] = true, [549] = true, [550] = true, [551] = true,
    [552] = true, [554] = true, [555] = true, [558] = true, [559] = true, [560] = true,
    [561] = true, [562] = true, [565] = true, [566] = true, [567] = true, [568] = true,
    [575] = true, [576] = true, [579] = true, [580] = true, [582] = true, [585] = true,
    [587] = true, [588] = true, [589] = true, [596] = true, [597] = true, [598] = true,
    [599] = true, [600] = true, [602] = true, [603] = true, [604] = true, [605] = true,
    [609] = true,
}

local RGB_NEON_ID = 14405
local VALID_NEON_IDS = {
    [14399] = true, [14400] = true, [14401] = true,
    [14402] = true, [14403] = true, [14404] = true,
    [RGB_NEON_ID] = true,
}

local Z_MIN, Z_MAX = -0.45, 0.45
local FACTION_MECANICO = 3
local PRECIO_NEON = 60000
local PRECIO_CORTE = 45000

local db = dbConnect("sqlite", "vehiculos.db")
dbExec(db, "CREATE TABLE IF NOT EXISTS neones (vehid INTEGER PRIMARY KEY, neon BOOLEAN, color INTEGER, zoffset REAL)")
dbExec(db, "CREATE TABLE IF NOT EXISTS cortes (vehid INTEGER PRIMARY KEY, corte BOOLEAN)")

local function sqliteHasColumn(conn, tableName, columnName)
    if not conn then
        return false
    end
    local qh = dbQuery(conn, "PRAGMA table_info(`" .. tableName .. "`)")
    local rows = qh and dbPoll(qh, -1)
    if not rows then
        return false
    end
    for i = 1, #rows do
        if rows[i].name == columnName then
            return true
        end
    end
    return false
end

if db then
    if not sqliteHasColumn(db, "neones", "color") then
        dbExec(db, "ALTER TABLE neones ADD COLUMN color INTEGER")
    end
    if not sqliteHasColumn(db, "neones", "zoffset") then
        dbExec(db, "ALTER TABLE neones ADD COLUMN zoffset REAL")
    end
end

local function isPlayerVip(player)
    if not isElement(player) then
        return false
    end
    if getElementData(player, "vip_colocado") == true then
        return true
    end
    return hasObjectPermissionTo(player, "command.vip", false)
end

local function clampZ(z)
    z = tonumber(z) or 0
    if z < Z_MIN then return Z_MIN end
    if z > Z_MAX then return Z_MAX end
    return z
end

local function isValidVehicleForNeon(veh)
    return isElement(veh) and getElementType(veh) == "vehicle" and vehicles[getElementModel(veh)]
end

local pendingNeonWake = false
local function queueNeonWake(veh)
    if pendingNeonWake then return end
    pendingNeonWake = true
    setTimer(function()
        pendingNeonWake = false
        triggerClientEvent("neon:wake", resourceRoot, isElement(veh) and veh or nil)
    end, 80, 1)
end

local function setVehicleNeon(veh, neonId, zOff)
    if not isElement(veh) or getElementType(veh) ~= "vehicle" then
        return false
    end
    neonId = tonumber(neonId) or 0
    if neonId ~= 0 and not VALID_NEON_IDS[neonId] then
        return false
    end
    setElementData(veh, "neon", neonId)
    if neonId == 0 then
        setElementData(veh, "neon:z", 0)
    elseif zOff ~= nil then
        setElementData(veh, "neon:z", clampZ(zOff))
    end
    queueNeonWake(veh)
    return true
end

local function saveNeonToDB(vehid, hasNeon, color, zoffset)
    if not vehid then return end
    local qh = dbQuery(db, "SELECT vehid FROM neones WHERE vehid=?", vehid)
    local result = dbPoll(qh, -1)
    if result and #result > 0 then
        dbExec(db, "UPDATE neones SET neon=?, color=?, zoffset=? WHERE vehid=?", hasNeon and 1 or 0, color or 0, zoffset or 0, vehid)
    else
        dbExec(db, "INSERT INTO neones (vehid, neon, color, zoffset) VALUES(?,?,?,?)", vehid, hasNeon and 1 or 0, color or 0, zoffset or 0)
    end
end

local function vehicleHasNeonInstalled(vehid)
    local qh = dbQuery(db, "SELECT neon FROM neones WHERE vehid=?", vehid)
    local result = dbPoll(qh, -1)
    return result and #result > 0 and (result[1].neon == 1 or result[1].neon == true)
end

local function vehicleHasCorteInstalled(vehid)
    local qh = dbQuery(db, "SELECT corte FROM cortes WHERE vehid=?", vehid)
    local result = dbPoll(qh, -1)
    return result and #result > 0 and (result[1].corte == 1 or result[1].corte == true)
end

local function enableCorteOnVehicle(veh, enabled)
    if not isElement(veh) then return end
    local data = getElementData(veh, "vehicle:upgrades") or {}
    if type(data) ~= "table" then data = {} end
    data.als = enabled and true or false
    data.turbo = data.turbo and true or false
    setElementData(veh, "vehicle:upgrades", data)
    setElementData(veh, "conCorte", enabled and true or false)

    if type(addVehicleEngine) == "function" then
        addVehicleEngine(veh)
    end
end

addEvent("attachNeon", true)
addEventHandler("attachNeon", root, function(theVehicle, neonId, zOff)
    if client ~= source then return end
    if not isElement(theVehicle) or getElementType(theVehicle) ~= "vehicle" then return end
    if getPedOccupiedVehicle(source) ~= theVehicle then return end

    local vehid = getElementData(theVehicle, "idveh")
    if not vehid or not vehicleHasNeonInstalled(vehid) then
        outputChatBox("Este vehículo no tiene neón instalado.", source, 255, 0, 0)
        return
    end

    local chosen = tonumber(neonId)
    if not chosen or not VALID_NEON_IDS[chosen] then return end
    if chosen == RGB_NEON_ID and not isPlayerVip(source) then
        outputChatBox("El neón RGB es exclusivo VIP.", source, 255, 80, 200)
        return
    end

    local z = clampZ(zOff ~= nil and zOff or getElementData(theVehicle, "neon:z") or 0)
    setElementData(source, "neon", chosen)
    setVehicleNeon(theVehicle, chosen, z)
    saveNeonToDB(vehid, true, chosen, z)
end)

addEvent("neon:setHeight", true)
addEventHandler("neon:setHeight", root, function(veh, zOff)
    if client ~= source then return end
    if not isElement(veh) or getElementType(veh) ~= "vehicle" then return end
    if getPedOccupiedVehicle(source) ~= veh then return end

    local vehid = getElementData(veh, "idveh")
    if not vehid or not vehicleHasNeonInstalled(vehid) then return end

    local neonId = tonumber(getElementData(veh, "neon")) or 0
    if neonId == 0 then return end

    local z = clampZ(zOff)
    setElementData(veh, "neon:z", z)
    saveNeonToDB(vehid, true, neonId, z)
    queueNeonWake(veh)
end)

addEvent("detachNeon", true)
addEventHandler("detachNeon", root, function(veh, clearStored)
    if client ~= source then return end
    if not isElement(veh) or getElementType(veh) ~= "vehicle" then return end
    if getPedOccupiedVehicle(source) ~= veh then return end

    if clearStored == true then
        setElementData(source, "neon", 0)
        setVehicleNeon(veh, 0, 0)
        local vehid = getElementData(veh, "idveh")
        if vehid then
            -- Mantiene instalado en DB, solo limpia color activo
            saveNeonToDB(vehid, true, 0, 0)
        end
    end
end)

-------------------------------------------------
-- COMANDOS NEON
-------------------------------------------------
addCommandHandler("instalarneon", function(player)
    if not isPedInVehicle(player) then
        outputChatBox("Debes estar dentro de un vehículo.", player, 255, 0, 0)
        return
    end
    if not exports.factions:isPlayerInFaction(player, FACTION_MECANICO) then
        outputChatBox("Solo los miembros de la facción " .. FACTION_MECANICO .. " pueden instalar neones.", player, 255, 0, 0)
        return
    end
    if not exports.players:takeMoney(player, PRECIO_NEON) then
        outputChatBox("Necesitas al menos $" .. PRECIO_NEON .. " para instalar el neón.", player, 255, 0, 0)
        return
    end

    local veh = getPedOccupiedVehicle(player)
    local vehid = getElementData(veh, "idveh")
    if not vehid then
        outputChatBox("El vehículo no tiene un ID válido.", player, 255, 0, 0)
        return
    end
    if not isValidVehicleForNeon(veh) then
        outputChatBox("Este modelo de vehículo no admite neón.", player, 255, 0, 0)
        return
    end

    if vehicleHasNeonInstalled(vehid) then
        triggerClientEvent(player, "neon:abrirPanel", player, isPlayerVip(player))
    else
        saveNeonToDB(vehid, true, 0, 0)
        setElementData(veh, "conNeon", true)
        outputChatBox("Neón instalado. Usa /neon para elegir color y altura.", player, 0, 255, 0)
    end
end)

addCommandHandler("neon", function(player)
    if not isPedInVehicle(player) then
        outputChatBox("Debes estar dentro de un vehículo.", player, 255, 0, 0)
        return
    end
    local veh = getPedOccupiedVehicle(player)
    local vehid = getElementData(veh, "idveh")
    if not vehid then
        outputChatBox("El vehículo no tiene un ID válido.", player, 255, 0, 0)
        return
    end
    if vehicleHasNeonInstalled(vehid) then
        triggerClientEvent(player, "neon:abrirPanel", player, isPlayerVip(player))
    else
        outputChatBox("Este vehículo no tiene un neón instalado.", player, 255, 0, 0)
    end
end)

-------------------------------------------------
-- COMANDOS CORTES (DB propia)
-------------------------------------------------
addCommandHandler("cortes", function(player)
    if not isPedInVehicle(player) then
        outputChatBox("Debes estar dentro de un vehículo.", player, 255, 0, 0)
        return
    end

    local veh = getPedOccupiedVehicle(player)
    if getPedOccupiedVehicleSeat(player) ~= 0 then
        outputChatBox("Debes ser el conductor.", player, 255, 0, 0)
        return
    end

    local vehid = getElementData(veh, "idveh")
    if not vehid then
        outputChatBox("El vehículo no tiene un ID válido.", player, 255, 0, 0)
        return
    end

    if not vehicleHasCorteInstalled(vehid) then
        outputChatBox("Este vehículo no tiene cortes instalados. Un mecánico debe usar /instalarcorte.", player, 255, 0, 0)
        return
    end

    local data = getElementData(veh, "vehicle:upgrades") or {}
    local enabled = not (data.als == true)
    enableCorteOnVehicle(veh, enabled)
    if enabled then
        outputChatBox("Cortes ACTIVADOS.", player, 0, 255, 0)
    else
        outputChatBox("Cortes DESACTIVADOS.", player, 255, 120, 0)
    end
end)

addCommandHandler("instalarcorte", function(player)
    if not isPedInVehicle(player) then
        outputChatBox("Debes estar dentro de un vehículo.", player, 255, 0, 0)
        return
    end
    if not exports.factions:isPlayerInFaction(player, FACTION_MECANICO) then
        outputChatBox("Solo los miembros de la facción " .. FACTION_MECANICO .. " pueden instalar cortes.", player, 255, 0, 0)
        return
    end
    if not exports.players:takeMoney(player, PRECIO_CORTE) then
        outputChatBox("Necesitas al menos $" .. PRECIO_CORTE .. " para instalar cortes.", player, 255, 0, 0)
        return
    end

    local veh = getPedOccupiedVehicle(player)
    local vehid = getElementData(veh, "idveh")
    if not vehid then
        outputChatBox("El vehículo no tiene un ID válido.", player, 255, 0, 0)
        return
    end

    if vehicleHasCorteInstalled(vehid) then
        outputChatBox("Este vehículo ya tiene cortes. El dueño puede usar /cortes.", player, 255, 200, 0)
        return
    end

    local qh = dbQuery(db, "SELECT vehid FROM cortes WHERE vehid=?", vehid)
    local result = dbPoll(qh, -1)
    if result and #result > 0 then
        dbExec(db, "UPDATE cortes SET corte=? WHERE vehid=?", 1, vehid)
    else
        dbExec(db, "INSERT INTO cortes (vehid, corte) VALUES(?, ?)", vehid, 1)
    end

    enableCorteOnVehicle(veh, true)
    outputChatBox("Cortes instalados. Usa /cortes para activar/desactivar.", player, 0, 255, 0)
end)

-- Restaurar neón/corte al spawnear (si el GM setea idveh después)
local watchedVehicles = {}

local function restoreVehicleKits(veh)
    if not isElement(veh) or getElementType(veh) ~= "vehicle" then return end
    local vehid = getElementData(veh, "idveh")
    if not vehid then return end

    if vehicleHasNeonInstalled(vehid) then
        setElementData(veh, "conNeon", true)
        local qh = dbQuery(db, "SELECT color, zoffset FROM neones WHERE vehid=?", vehid)
        local result = dbPoll(qh, -1)
        if result and #result > 0 then
            local color = tonumber(result[1].color) or 0
            local z = tonumber(result[1].zoffset) or 0
            if color ~= 0 then
                setVehicleNeon(veh, color, z)
            end
        end
    end

    if vehicleHasCorteInstalled(vehid) then
        enableCorteOnVehicle(veh, true)
    end
end

local function onWatchedVehicleData(dataName)
    if dataName ~= "idveh" then return end
    restoreVehicleKits(source)
    removeEventHandler("onElementDataChange", source, onWatchedVehicleData)
    watchedVehicles[source] = "done"
end

local function watchVehicle(veh)
    if not isElement(veh) or watchedVehicles[veh] then return end
    if getElementType(veh) ~= "vehicle" then return end
    addEventHandler("onElementDestroy", veh, function()
        watchedVehicles[source] = nil
    end)
    if getElementData(veh, "idveh") then
        watchedVehicles[veh] = "done"
        restoreVehicleKits(veh)
        return
    end
    watchedVehicles[veh] = true
    addEventHandler("onElementDataChange", veh, onWatchedVehicleData, false)
end

local function watchAllVehicles()
    local list = getElementsByType("vehicle")
    for i = 1, #list do
        watchVehicle(list[i])
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    setTimer(watchAllVehicles, 400, 1)
end)

local rescanWatchTimer
addEventHandler("onResourceStart", root, function()
    if source == resourceRoot then return end
    if rescanWatchTimer and isTimer(rescanWatchTimer) then
        killTimer(rescanWatchTimer)
    end
    rescanWatchTimer = setTimer(watchAllVehicles, 500, 1)
end)

addEventHandler("onVehicleRespawn", root, function()
    watchVehicle(source)
    restoreVehicleKits(source)
end)

addEventHandler("onPlayerVehicleEnter", root, function(veh)
    watchVehicle(veh)
end)

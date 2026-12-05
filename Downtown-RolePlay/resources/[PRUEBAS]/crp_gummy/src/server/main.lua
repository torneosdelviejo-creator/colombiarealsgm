local C = GummyConfig

local stations = {}
local playerStation = {}
local stationTables = {}
local tableToStation = {}

local function getStation(stationId)
    if not stations[stationId] then
        stations[stationId] = GummyStation.defaultState()
    end
    return stations[stationId]
end

local function bindStationTable(stationId, tableElement)
    if not stationId or not isElement(tableElement) then
        return
    end
    stationTables[stationId] = tableElement
    tableToStation[tableElement] = stationId
end

local function isNearTable(player, tableElement)
    if not isElement(player) or not isElement(tableElement) then
        return false
    end
    if getElementInterior(player) ~= getElementInterior(tableElement)
        or getElementDimension(player) ~= getElementDimension(tableElement) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local tx, ty, tz = getElementPosition(tableElement)
    return getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) <= (C.TABLE_MAX_DISTANCE or 4.0)
end

local function isFactionLeaderOrDirectivo(player)
    if not isElement(player) then
        return false
    end
    local factionsRes = getResourceFromName("factions")
    if not factionsRes or getResourceState(factionsRes) ~= "running" then
        return false
    end
    return exports.factions:isPlayerInFaction(player, C.FACTION_ID, C.FACTION_MIN_LEADER) == true
end

local function isFactionMember(player)
    if not isElement(player) then
        return false
    end
    local factionsRes = getResourceFromName("factions")
    if not factionsRes or getResourceState(factionsRes) ~= "running" then
        return false
    end
    return exports.factions:isPlayerInFaction(player, C.FACTION_ID) == true
end

local function syncGummyAccess(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    local leader = isFactionLeaderOrDirectivo(player)
    local member = leader or isFactionMember(player)
    setElementData(player, "crp_gummy:canOpen", leader == true, true)
    setElementData(player, "crp_gummy:member", member == true, true)
end

local function syncAllGummyAccess()
    for _, player in ipairs(getElementsByType("player")) do
        syncGummyAccess(player)
    end
end

local function stopCraftAnimation(player)
    if not isElement(player) then
        return
    end
    setPedAnimation(player)
end

local function closePlayerUI(player)
    if not isElement(player) then
        return
    end
    triggerClientEvent(player, "crp_gummy:forceClose", player)
end

local function syncTableWorkers(stationId)
    local station = stations[stationId]
    local tableElement = stationTables[stationId]
    if not station or not isElement(tableElement) then
        return
    end

    local workers = {}
    for workerKey in pairs(station.workers) do
        workers[#workers + 1] = workerKey
    end
    setElementData(tableElement, "crp_gummy:workers", workers, true)
    setElementData(tableElement, "crp_gummy:workerCount", #workers, true)
end

local function broadcast(stationId)
    local station = stations[stationId]
    if not station then
        return
    end

    syncTableWorkers(stationId)

    GummyStation.tryFinishProgress(station)

    local bagUnits = GummyStation.consumePendingBagEject(station)
    if bagUnits then
        for player, sid in pairs(playerStation) do
            if sid == stationId and isElement(player) then
                triggerClientEvent(player, "crp_gummy:bagEject", player, bagUnits)
            end
        end
    end

    for player, sid in pairs(playerStation) do
        if sid == stationId and isElement(player) then
            triggerClientEvent(player, "crp_gummy:sync", player, GummyStation.buildClientPayload(station, player))
        end
    end
end

local function tickStations()
    for stationId, station in pairs(stations) do
        local broadcasted = false
        local progressDue = station.progress and getTickCount() >= station.progress.endTick
        local machineStuck = not station.progress and (station.grinderState == "processing" or station.sealerState == "sealing")
        if progressDue or machineStuck then
            broadcast(stationId)
            broadcasted = true
        end
        if not broadcasted and GummyStation.stationNeedsFridgeTick(station) then
            broadcast(stationId)
        end
    end
end

local function tagGummyTable(obj)
    if not GummyTable.isStationObject(obj) then
        return
    end
    local profile = getElementData(obj, "crp_target:profile")
    if profile and profile ~= "" and profile ~= C.TARGET_PROFILE then
        return
    end
    setElementData(obj, "crp_gummy:table", true, true)
    setElementData(obj, "crp_target:profile", C.TARGET_PROFILE, true)
end

local function scanGummyTables()
    for _, obj in ipairs(getElementsByType("object")) do
        tagGummyTable(obj)
    end
end

local function openStationForPlayer(player, tableElement)
    if not isElement(player) or not GummyStation.isGummyTable(tableElement) then
        triggerClientEvent(player, "crp_gummy:joinFailed", player, "invalid_table")
        return
    end

    if not isNearTable(player, tableElement) then
        triggerClientEvent(player, "crp_gummy:joinFailed", player, "too_far")
        return
    end

    local stationId = GummyStation.makeStationId(tableElement)
    if not stationId then
        triggerClientEvent(player, "crp_gummy:joinFailed", player, "invalid_table")
        return
    end

    bindStationTable(stationId, tableElement)
    local station = getStation(stationId)

    if GummyStation.countWorkers(station) <= 0 and not isFactionLeaderOrDirectivo(player) then
        triggerClientEvent(player, "crp_gummy:joinFailed", player, "no_permission")
        return
    end

    if GummyStation.countWorkers(station) > 0 and not isFactionMember(player) then
        triggerClientEvent(player, "crp_gummy:joinFailed", player, "no_faction")
        return
    end

    local ok, reason = GummyStation.join(station, player)
    if not ok then
        triggerClientEvent(player, "crp_gummy:joinFailed", player, reason or "full")
        return
    end

    playerStation[player] = stationId
    triggerClientEvent(player, "crp_gummy:openUI", player, stationId, GummyStation.buildClientPayload(station, player), tableElement)
    broadcast(stationId)
end

addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    local player = client
    if not isElement(player) then
        return
    end
    if tostring(profileId or "") ~= C.TARGET_PROFILE or tostring(optionId or "") ~= C.TARGET_OPTION then
        return
    end
    openStationForPlayer(player, element)
end)

addEvent("crp_gummy:leave", true)
addEventHandler("crp_gummy:leave", root, function()
    local player = client
    if not isElement(player) then return end

    local stationId = playerStation[player]
    if not stationId then return end

    local station = stations[stationId]
    if station then
        GummyStation.leave(station, player)
        broadcast(stationId)
    end
    stopCraftAnimation(player)
    playerStation[player] = nil
end)

addEvent("crp_gummy:requestSync", true)
addEventHandler("crp_gummy:requestSync", root, function()
    local player = client
    if not isElement(player) then
        return
    end
    local stationId = playerStation[player]
    if not stationId or not stations[stationId] then
        return
    end
    broadcast(stationId)
end)

addEvent("crp_gummy:action", true)
addEventHandler("crp_gummy:action", root, function(stationId, action, arg)
    local player = client
    if not isElement(player) or not action then return end
    if playerStation[player] ~= stationId then return end

    local tableElement = stationTables[stationId]
    if not isElement(tableElement) or not isNearTable(player, tableElement) then
        return
    end

    local station = getStation(stationId)
    local ok, reason = GummyStation.applyAction(station, player, action, arg)
    if ok then
        broadcast(stationId)
    elseif reason then
        triggerClientEvent(player, "crp_gummy:actionFailed", player, reason)
    end
end)

local function destroyStation(stationId)
    for player, sid in pairs(playerStation) do
        if sid == stationId then
            if stations[stationId] then
                GummyStation.leave(stations[stationId], player)
            end
            stopCraftAnimation(player)
            closePlayerUI(player)
            playerStation[player] = nil
        end
    end

    local tableElement = stationTables[stationId]
    if isElement(tableElement) then
        tableToStation[tableElement] = nil
        setElementData(tableElement, "crp_gummy:workers", {}, true)
        setElementData(tableElement, "crp_gummy:workerCount", 0, true)
    end
    stationTables[stationId] = nil
    stations[stationId] = nil
end

addEventHandler("onPlayerQuit", root, function()
    local stationId = playerStation[source]
    if not stationId then return end

    local station = stations[stationId]
    if station then
        GummyStation.leave(station, source)
        broadcast(stationId)
    end
    stopCraftAnimation(source)
    playerStation[source] = nil
end)

addEventHandler("onElementDestroy", root, function()
    local stationId = tableToStation[source]
    if stationId then
        destroyStation(stationId)
    end
end)

addEventHandler("onElementCreate", root, function()
    if getElementType(source) == "object" then
        tagGummyTable(source)
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    scanGummyTables()
    setTimer(syncAllGummyAccess, 1500, 1)
    setTimer(syncAllGummyAccess, 20000, 0)
end)

addEventHandler("onCharacterLogin", root, function()
    setTimer(syncGummyAccess, 800, 1, source)
end)

addEventHandler("onCharacterLogout", root, function()
    if isElement(source) then
        removeElementData(source, "crp_gummy:canOpen")
        removeElementData(source, "crp_gummy:member")
    end
end)

addEventHandler("onResourceStart", root, function(res)
    if getResourceName(res) == "cr_target" then
        setTimer(scanGummyTables, 500, 1)
    end
end)

setTimer(tickStations, 200, 0)

addCommandHandler("gummyreset", function(player)
    local stationId = playerStation[player]
    if not stationId then
        outputChatBox("No estás trabajando en una mesa de gomitas.", player, 255, 80, 80)
        return
    end
    if not isFactionLeaderOrDirectivo(player) then
        outputChatBox("Solo líder o directivo de la facción puede reiniciar la mesa.", player, 255, 80, 80)
        return
    end
    stations[stationId] = GummyStation.defaultState()
    broadcast(stationId)
    outputChatBox("Mesa de gomitas reiniciada.", player, 0, 255, 120)
end)

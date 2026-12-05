local JOB = BASURERO_JOB or {}
local ZONES = JOB.Zones or {}

local SHIFT_KEY = "crp_basurero:onShift"
local ZONE_KEY = "crp_basurero:zone"
local TRUCK_OWNER_KEY = "crp_basurero:truckOwner"
local DUO_KEY = "crp_basurero:duoShift"
local GROUP_KEY = "crp_basurero:groupId"
local ROLE_KEY = "crp_basurero:role"
local COLLECTED_BAGS_KEY = "crp_basurero:collectedBags"
local DUO_COLLECTED_BAGS_KEY = "crp_basurero:duoCollectedBags"
local ROUTE_ACTIVE_KEY = "crp_basurero:routeActive"
local AWAITING_MOUNT_KEY = "crp_basurero:awaitingMount"
local ROUTES_COMPLETED_KEY = "crp_basurero:routesCompleted"
local SHIFT_MODE_KEY = "crp_basurero:shiftMode"
local LAST_TRUCK_PLATE_KEY = "crp_basurero:lastTruckPlate"
local RESTORE_ROUTE_MS = 1500

local jobNpc = nil
local spawnedBags = {}
local bagHeldBy = {}
local trucksByPlayer = {}
local truckByVehicle = {}
local pendingRouteStart = {}
local pendingPay = {}
local shiftStats = {}
local npcRejectAt = {}

local function lic(player)
    if type(licenseGuard) ~= "function" then
        return true
    end
    return licenseGuard(player or client)
end

local FACTION_ID = tonumber(JOB.FactionId) or 64
local FACTION_OWNER = -FACTION_ID
local UNIFORM_SKIN = tonumber(JOB.UniformSkin) or 16
local TRUCK_MODEL = tonumber(JOB.TruckModel) or 408
local NPC_REJECT_MS = tonumber(JOB.NpcRejectCooldownMs) or 10000

local function notify(player, msg, nType)
    nType = tostring(nType or "info"):lower()
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" and exports.crp_notify and exports.crp_notify.AddDefault then
        exports.crp_notify:AddDefault(player, nType, "Basurero", msg)
        return
    end
    outputChatBox(msg, player, 200, 220, 255)
end

local function isInBasureroFaction(player)
    if not isElement(player) then
        return false
    end
    local factionsRes = getResourceFromName("factions")
    if factionsRes and getResourceState(factionsRes) == "running" then
        return exports.factions:isPlayerInFaction(player, FACTION_ID) == true
    end
    return false
end

local function hasBasureroUniform(player)
    return isElement(player) and getElementModel(player) == UNIFORM_SKIN
end

local function isBasurero(player)
    return isInBasureroFaction(player)
end

local function getFactionVehicleOwner(vehicle)
    if not isElement(vehicle) then
        return nil
    end
    local idowner = tonumber(getElementData(vehicle, "idowner"))
    if idowner and idowner < 0 then
        return idowner
    end
    local vehRes = getResourceFromName("vehicles")
    if vehRes and getResourceState(vehRes) == "running" then
        local owner = exports.vehicles:getOwner(vehicle)
        if owner and owner < 0 then
            return owner
        end
    end
    return nil
end

local function isFactionBasureroTruck(vehicle)
    if not isElement(vehicle) or getElementModel(vehicle) ~= TRUCK_MODEL then
        return false
    end
    return getFactionVehicleOwner(vehicle) == FACTION_OWNER
end

local function isTruckReserved(vehicle)
    if truckByVehicle[vehicle] then
        return true
    end
    local assigned = getElementData(vehicle, "crp_bolsa_basura:assignedPlayer")
    if isElement(assigned) then
        return true
    end
    return getElementData(vehicle, "crp_bolsa_basura:jobTruck") == true
end

local function normalizePlate(plate)
    return tostring(plate or ""):upper():gsub("%s+", "")
end

local function getTruckPlate(vehicle)
    if isElement(vehicle) then
        return tostring(getVehiclePlateText(vehicle) or "?")
    end
    return "?"
end

local function isVehicleAssignable(vehicle)
    if not isFactionBasureroTruck(vehicle) or isTruckReserved(vehicle) then
        return false
    end
    for seat = 0, getVehicleMaxPassengers(vehicle) do
        if getVehicleOccupant(vehicle, seat) then
            return false
        end
    end
    return true
end

local function findAvailableFactionTruck(preferNearPlayer)
    local px, py, pz
    if isElement(preferNearPlayer) then
        px, py, pz = getElementPosition(preferNearPlayer)
    end

    local best, bestDist
    for _, veh in ipairs(getElementsByType("vehicle")) do
        if isVehicleAssignable(veh) then
            if not px then
                return veh
            end
            local vx, vy, vz = getElementPosition(veh)
            local dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
            if not bestDist or dist < bestDist then
                best = veh
                bestDist = dist
            end
        end
    end
    return best
end

local function findAssignableTruckByPlate(plate, preferNearPlayer)
    local wanted = normalizePlate(plate)
    if wanted == "" or wanted == "?" then
        return nil
    end

    local px, py, pz
    if isElement(preferNearPlayer) then
        px, py, pz = getElementPosition(preferNearPlayer)
    end

    local best, bestDist
    for _, veh in ipairs(getElementsByType("vehicle")) do
        if isVehicleAssignable(veh) and normalizePlate(getTruckPlate(veh)) == wanted then
            if not px then
                return veh
            end
            local vx, vy, vz = getElementPosition(veh)
            local dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
            if not bestDist or dist < bestDist then
                best = veh
                bestDist = dist
            end
        end
    end
    return best
end

local function listAvailableFactionTrucks(player)
    local list = {}
    local px, py, pz
    if isElement(player) then
        px, py, pz = getElementPosition(player)
    end
    local lastPlate = isElement(player) and normalizePlate(getElementData(player, LAST_TRUCK_PLATE_KEY)) or ""

    for _, veh in ipairs(getElementsByType("vehicle")) do
        if isVehicleAssignable(veh) then
            local dist = 0
            if px then
                local vx, vy, vz = getElementPosition(veh)
                dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
            end
            local plate = getTruckPlate(veh)
            list[#list + 1] = {
                plate = plate,
                dist = math.floor(dist + 0.5),
                recommended = lastPlate ~= "" and normalizePlate(plate) == lastPlate,
            }
        end
    end

    table.sort(list, function(a, b)
        if a.recommended ~= b.recommended then
            return a.recommended == true
        end
        return (a.dist or 0) < (b.dist or 0)
    end)
    return list
end

local function rememberLastTruckPlate(player, veh)
    if not isElement(player) or not isElement(veh) then
        return
    end
    setElementData(player, LAST_TRUCK_PLATE_KEY, getTruckPlate(veh), true)
end

local function markTruckAssigned(player, veh)
    trucksByPlayer[player] = veh
    truckByVehicle[veh] = player
    setElementData(veh, "crp_bolsa_basura:jobTruck", true, true)
    setElementData(veh, TRUCK_OWNER_KEY, player, false)
    setElementData(veh, "crp_bolsa_basura:assignedPlayer", player, false)
    rememberLastTruckPlate(player, veh)
end

local function releasePlayerTruck(player)
    local veh = trucksByPlayer[player]
    if isElement(veh) then
        setElementData(veh, "crp_bolsa_basura:jobTruck", false, true)
        removeElementData(veh, TRUCK_OWNER_KEY)
        removeElementData(veh, "crp_bolsa_basura:assignedPlayer")
        truckByVehicle[veh] = nil
    end
    trucksByPlayer[player] = nil
    pendingRouteStart[player] = nil
end

local function assignJobTruck(player)
    local veh = findAvailableFactionTruck(player)
    if not isElement(veh) then
        return nil
    end
    markTruckAssigned(player, veh)
    return veh
end

local function assignJobTruckByPlate(player, plate)
    local veh = findAssignableTruckByPlate(plate, player)
    if not isElement(veh) then
        return nil
    end
    markTruckAssigned(player, veh)
    return veh
end

local function rejectNpcTalk(player, chatMsg, notifyMsg, notifyType)
    if not isElement(player) then
        return
    end
    local now = getTickCount()
    if now - (npcRejectAt[player] or 0) < NPC_REJECT_MS then
        return
    end
    npcRejectAt[player] = now
    if chatMsg then
        outputChatBox(chatMsg, player, 255, 200, 100)
    end
    if notifyMsg then
        notify(player, notifyMsg, notifyType or "warning")
    end
end

local function canAccessNpc(player, showReject)
    if not isInBasureroFaction(player) then
        if showReject then
            rejectNpcTalk(
                player,
                "Aureliano Buendia: No perteneces a la empresa de aseo. Solo personal autorizado puede trabajar aqui.",
                "Debes ser miembro de la empresa Interaseo.",
                "error"
            )
        end
        return false
    end
    if not hasBasureroUniform(player) then
        if showReject then
            rejectNpcTalk(
                player,
                "Aureliano Buendia: Ponte el uniforme de trabajo antes de hablar conmigo.",
                "Debes llevar puesto el uniforme de basurero.",
                "warning"
            )
        end
        return false
    end
    return true
end

local function getRoutesCompleted(player)
    return tonumber(getElementData(player, ROUTES_COMPLETED_KEY)) or 0
end

local function hasCompletedBasureroRoute(player)
    return getRoutesCompleted(player) > 0
end

function registerRouteRanking(player, collected)
    if not isElement(player) then
        return false
    end
    collected = tonumber(collected) or 0
    if collected <= 0 then
        return false
    end

    local rankingRes = getResourceFromName("GMCO")
    if rankingRes and getResourceState(rankingRes) == "running" then
        pcall(function()
            exports.GMCO:sumarRuta(player, FACTION_ID)
        end)
    end

    setElementData(player, ROUTES_COMPLETED_KEY, getRoutesCompleted(player) + 1, false)
    return true
end

function notifyShiftAssignment(player, plate, isDuo)
    -- Sin notificaciones: el marcador del camion y el radar bastan.
end

local function notifyDuoPartnerJoined(partner, leaderName)
    -- Sin notificaciones para el companero; la ruta se ve en el mapa.
end

local function showAssignedTruckBlip(player, veh)
    if not isElement(player) or not isElement(veh) then
        return "?"
    end
    local vx, vy, vz = getElementPosition(veh)
    local plate = getTruckPlate(veh)
    triggerClientEvent(player, "crp_bolsa_basura:showAssignedTruck", resourceRoot, vx, vy, vz, plate)
    return plate
end

local function notifyAssignedTruck(player, veh, msg, nType)
    local plate = showAssignedTruckBlip(player, veh)
    if msg then
        notify(player, msg, nType or "success")
    end
    return plate
end

local function isOnShift(player)
    return getElementData(player, SHIFT_KEY) == true
end

local function getShiftZone(player)
    return tostring(getElementData(player, ZONE_KEY) or "")
end

-- Compatibilidad con codigo que aun llame destroyPlayerTruck
local function destroyPlayerTruck(player)
    releasePlayerTruck(player)
end

local function getReturnDepot()
    local d = JOB.ReturnDepot or JOB.TruckSpawn or {}
    return {
        tonumber(d.x) or 0,
        tonumber(d.y) or 0,
        tonumber(d.z) or 0,
        tonumber(d.radius) or 8,
        tonumber(d.markerSize) or 5,
    }
end

local function getPlayerShiftMode(player)
    if not isElement(player) then
        return "solo"
    end
    local mode = tostring(getElementData(player, SHIFT_MODE_KEY) or "")
    if mode == "duo" or mode == "trio" then
        return mode
    end
    if getElementData(player, DUO_KEY) == true then
        return "duo"
    end
    return "solo"
end

local function getZoneBagCount(zone, mode)
    if type(getBasureroBagCount) == "function" then
        return getBasureroBagCount(zone, mode)
    end
    zone = zone or {}
    mode = tostring(mode or "solo")
    if mode == "trio" then
        return #(zone.bags or {}) + #(zone.bagsTrioExtra or {})
    end
    return #(zone.bags or {})
end

local function isBagIndexForShiftMode(zone, bagIndex, shiftMode)
    if not zone then
        return false
    end
    bagIndex = tonumber(bagIndex) or 0
    return bagIndex >= 1 and bagIndex <= getZoneBagCount(zone, shiftMode)
end

local function buildRoutePoints(zone, shiftMode)
    local pts = {}
    local bags = type(getBasureroShiftModeBags) == "function"
        and getBasureroShiftModeBags(zone, shiftMode)
        or (zone and zone.bags or {})
    for i, pt in ipairs(bags) do
        pts[#pts + 1] = { pt[1], pt[2], pt[3] - 0.7, i }
    end
    return pts
end

local function sendRouteStart(player, zone)
    local mode = getPlayerShiftMode(player)
    triggerClientEvent(
        player,
        "crp_bolsa_basura:startRoute",
        resourceRoot,
        buildRoutePoints(zone, mode),
        zone.label or "",
        getReturnDepot()
    )
end

local function isPlayerReturningTruck(player)
    if not isElement(player) or not isOnShift(player) then
        return false
    end
    local veh = getPedOccupiedVehicle(player)
    if not isElement(veh) or getPedOccupiedVehicleSeat(player) ~= 0 then
        return false
    end
    if getElementData(veh, "crp_bolsa_basura:jobTruck") ~= true then
        return false
    end
    if getElementData(veh, TRUCK_OWNER_KEY) ~= player then
        return false
    end
    local depot = getReturnDepot()
    local vx, vy, vz = getElementPosition(veh)
    return getDistanceBetweenPoints3D(vx, vy, vz, depot[1], depot[2], depot[3]) <= depot[4]
end

local function sendRouteEnd(player)
    triggerClientEvent(player, "crp_bolsa_basura:endRoute", resourceRoot)
end

local function countCollectedBags(collectedBags)
    local n = 0
    if type(collectedBags) == "table" then
        for _, done in pairs(collectedBags) do
            if done == true then
                n = n + 1
            end
        end
    end
    return n
end

local function getShiftCollectedCount(player)
    if getElementData(player, DUO_KEY) == true then
        if type(getDuoCollectedBags) == "function" then
            return countCollectedBags(getDuoCollectedBags(player))
        end
        return 0
    end
    local st = shiftStats[player]
    if st and st.collectedBags then
        local fromTable = countCollectedBags(st.collectedBags)
        if fromTable > 0 then
            return fromTable
        end
    end
    return tonumber(st and st.collected) or 0
end

local function isRouteFullyCollected(player, zone)
    local totalBags = zone and getZoneBagCount(zone, getPlayerShiftMode(player)) or 0
    if totalBags <= 0 then
        return false
    end
    return getShiftCollectedCount(player) >= totalBags
end

local function getZonePlayerPay(zone, shiftMode)
    if not zone then
        return 0
    end
    shiftMode = tostring(shiftMode or "solo")
    if shiftMode == "trio" then
        return math.floor(tonumber(zone.trioPay) or tonumber(zone.duoPay) or 0)
    end
    if shiftMode == "duo" then
        return math.floor(tonumber(zone.duoPay) or 0)
    end
    return math.floor(tonumber(zone.soloPay) or tonumber(zone.totalPay) or 0)
end

local function getZoneFactionPay(zone, shiftMode)
    if not zone then
        return 0
    end
    shiftMode = tostring(shiftMode or "solo")
    if shiftMode == "trio" then
        return math.floor(tonumber(zone.factionPayTrio) or tonumber(zone.factionPayDuo) or 0)
    end
    if shiftMode == "duo" then
        return math.floor(tonumber(zone.factionPayDuo) or 0)
    end
    return math.floor(tonumber(zone.factionPaySolo) or 0)
end

local function payFactionForRoute(zone, shiftMode)
    local amount = getZoneFactionPay(zone, shiftMode)
    if amount <= 0 then
        return false
    end
    local factionsRes = getResourceFromName("factions")
    if factionsRes and getResourceState(factionsRes) == "running" then
        local ok = pcall(function()
            exports.factions:giveFactionPresupuesto(FACTION_ID, amount)
        end)
        return ok == true
    end
    return false
end

local function calculateShiftPay(player)
    local st = shiftStats[player]
    if not st or not st.zoneId then
        return 0, 0
    end
    local zone = ZONES[st.zoneId]
    if not zone then
        return 0, 0
    end
    local collected = getShiftCollectedCount(player)
    local shiftMode = getPlayerShiftMode(player)
    local totalBags = getZoneBagCount(zone, shiftMode)
    if totalBags <= 0 or collected < totalBags then
        return 0, collected
    end
    return getZonePlayerPay(zone, shiftMode), collected
end

local function payShiftEarnings(player)
    local pay, collected = calculateShiftPay(player)
    if pay <= 0 then
        return 0, collected
    end
    exports.players:giveMoney(player, pay)
    local st = shiftStats[player]
    if st then
        st.earned = pay
    end
    return pay, collected
end

local function cleanupPlayerBagAndMount(player)
    if type(onJobBagCancel) == "function" then
        onJobBagCancel(player)
    end
    if type(clearPlayerBagState) == "function" then
        clearPlayerBagState(player)
    else
        setElementData(player, "crp_bolsa_basura:active", false, true)
        setElementData(player, "crp_bolsa_basura:throwing", false, true)
    end
    pendingPay[player] = nil

    local pasRes = getResourceFromName("crp_basurero_pasajero")
    if pasRes and getResourceState(pasRes) == "running" then
        pcall(function()
            exports.crp_basurero_pasajero:forceDetachPasajero(player)
        end)
    end

    if isPedInVehicle(player) then
        local veh = getPedOccupiedVehicle(player)
        if isElement(veh) and getElementData(veh, "crp_bolsa_basura:jobTruck") == true then
            removePedFromVehicle(player)
        end
    end
end

local function clearShiftElementData(player)
    setElementData(player, SHIFT_KEY, false, true)
    setElementData(player, ZONE_KEY, "", true)
    setElementData(player, DUO_KEY, false, true)
    setElementData(player, GROUP_KEY, false, true)
    setElementData(player, ROLE_KEY, false, true)
    setElementData(player, SHIFT_MODE_KEY, false, true)
    setElementData(player, COLLECTED_BAGS_KEY, false, false)
    setElementData(player, DUO_COLLECTED_BAGS_KEY, false, false)
    setElementData(player, ROUTE_ACTIVE_KEY, false, false)
    setElementData(player, AWAITING_MOUNT_KEY, false, false)
end

function abandonBasureroShiftSolo(player)
    if not isElement(player) then
        return false
    end

    cleanupPlayerBagAndMount(player)
    sendRouteEnd(player)
    destroyPlayerTruck(player)
    clearShiftElementData(player)
    shiftStats[player] = nil
    pendingPay[player] = nil
    return true
end

function abandonBasureroShift(player)
    if not isElement(player) or not lic(player) then
        return false
    end

    local zone = getShiftZone(player)
    local onShift = isOnShift(player)
    local hasBag = getElementData(player, "crp_bolsa_basura:active") == true
        or getElementData(player, "crp_bolsa_basura:throwing") == true
    local inDuo = getElementData(player, DUO_KEY) == true or getElementData(player, GROUP_KEY)

    if not onShift and zone == "" and not hasBag and not inDuo then
        notify(player, "No tienes una ruta de basurero activa.", "warning")
        return false
    end

    if type(handleDuoAbandon) == "function" then
        handleDuoAbandon(player)
    end

    abandonBasureroShiftSolo(player)
    notify(player, "Abandonaste la ruta de basurero. No recibiste pago.", "warning")
    return true
end

local function endShift(player, silent)
    if not isElement(player) then
        return
    end
    if type(endDuoPartnerShift) == "function" then
        endDuoPartnerShift(player, silent)
    end
    sendRouteEnd(player)
    destroyPlayerTruck(player)
    setElementData(player, SHIFT_KEY, false, true)
    setElementData(player, ZONE_KEY, "", true)
    setElementData(player, DUO_KEY, false, true)
    setElementData(player, GROUP_KEY, false, true)
    setElementData(player, ROLE_KEY, false, true)
    setElementData(player, SHIFT_MODE_KEY, false, true)
    pendingPay[player] = nil
    shiftStats[player] = nil
    if not silent then
        notify(player, "Camion devuelto. Turno de basurero finalizado.", "info")
    end
end

local function buildZoneMenuPayload()
    local list = {}
    for zoneId, zone in pairs(ZONES) do
        list[#list + 1] = {
            id = zoneId,
            label = zone.label,
            estMinutes = zone.estMinutes,
            estMinutesDuo = zone.estMinutesDuo,
            estMinutesTrio = zone.estMinutesTrio,
            soloPay = zone.soloPay,
            duoPay = zone.duoPay,
            trioPay = zone.trioPay,
            totalPay = zone.soloPay,
            bagCount = zone.bagCount or #(zone.bags or {}),
            bagCountTrio = zone.bagCountTrio or getZoneBagCount(zone, "trio"),
        }
    end
    table.sort(list, function(a, b)
        return (a.estMinutes or 0) < (b.estMinutes or 0)
    end)
    return list
end

function openBasureroZoneMenu(player)
    if not isElement(player) or not lic(player) then
        return
    end
    if not canAccessNpc(player, true) then
        return
    end
    npcRejectAt[player] = nil
    triggerClientEvent(player, "crp_bolsa_basura:openZoneMenu", resourceRoot, buildZoneMenuPayload(), isOnShift(player), getShiftZone(player))
end

local function getCollectedBags(player)
    if type(getDuoCollectedBags) == "function" then
        local duoBags = getDuoCollectedBags(player)
        if duoBags then
            return duoBags
        end
    end
    local st = shiftStats[player]
    if not st then
        return {}
    end
    st.collectedBags = st.collectedBags or {}
    return st.collectedBags
end

local function isJobTruckForPlayer(player, vehicle)
    if not isElement(player) or not isElement(vehicle) then
        return false
    end
    if trucksByPlayer[player] == vehicle then
        return true
    end
    if type(isDuoJobTruck) == "function" and isDuoJobTruck(player, vehicle) then
        return true
    end
    return getElementData(vehicle, TRUCK_OWNER_KEY) == player
end

local function persistShiftProgress(player)
    if not isElement(player) then
        return
    end
    if getElementData(player, DUO_KEY) == true then
        if type(persistDuoShiftProgress) == "function" then
            persistDuoShiftProgress(player)
        end
        return
    end
    local st = shiftStats[player]
    if st then
        setElementData(player, COLLECTED_BAGS_KEY, st.collectedBags or {}, false)
    end
end

local function setShiftRouteState(player, routeActive, awaitingMount)
    if not isElement(player) then
        return
    end
    setElementData(player, ROUTE_ACTIVE_KEY, routeActive == true, false)
    setElementData(player, AWAITING_MOUNT_KEY, awaitingMount == true, false)
end

local function syncRouteProgressToClient(player, collectedBags)
    if not isElement(player) or type(collectedBags) ~= "table" then
        return
    end
    for idx, done in pairs(collectedBags) do
        if done == true then
            triggerClientEvent(player, "crp_bolsa_basura:routeBagDone", resourceRoot, idx)
        end
    end
end

local function rebuildTruckAssignments()
    for _, veh in ipairs(getElementsByType("vehicle")) do
        local assigned = getElementData(veh, "crp_bolsa_basura:assignedPlayer")
        if isElement(assigned) then
            if getElementData(assigned, SHIFT_KEY) == true then
                trucksByPlayer[assigned] = veh
                truckByVehicle[veh] = assigned
            else
                setElementData(veh, "crp_bolsa_basura:jobTruck", false, true)
                removeElementData(veh, TRUCK_OWNER_KEY)
                removeElementData(veh, "crp_bolsa_basura:assignedPlayer")
            end
        end
    end
end

local function setBagVisibleToPlayer(bagObj, player, visible)
    if isElement(bagObj) and isElement(player) then
        setElementVisibleTo(bagObj, player, visible == true)
    end
end

local function syncZoneBagsForPlayer(player, zoneId)
    if not isElement(player) or zoneId == "" then
        return
    end
    local zone = ZONES[zoneId]
    local shiftMode = getPlayerShiftMode(player)
    local collected = getCollectedBags(player)
    local pendingObj = pendingPay[player] and pendingPay[player].bagObj or nil
    for obj, info in pairs(spawnedBags) do
        if isElement(obj) and info.zoneId == zoneId then
            if not isBagIndexForShiftMode(zone, info.index, shiftMode) then
                setBagVisibleToPlayer(obj, player, false)
            else
                local hide = collected[info.index] == true or pendingObj == obj
                setBagVisibleToPlayer(obj, player, not hide)
            end
        end
    end
end

local function restorePlayerShift(player)
    if not isElement(player) or getElementData(player, SHIFT_KEY) ~= true then
        return
    end

    local zoneId = getShiftZone(player)
    local zone = ZONES[zoneId]
    if not zone then
        releasePlayerTruck(player)
        clearShiftElementData(player)
        return
    end

    local duo = getElementData(player, DUO_KEY) == true
    local collectedBags = duo
        and (getElementData(player, DUO_COLLECTED_BAGS_KEY) or {})
        or (getElementData(player, COLLECTED_BAGS_KEY) or {})
    if type(collectedBags) ~= "table" then
        collectedBags = {}
    end

    shiftStats[player] = {
        collected = countCollectedBags(collectedBags),
        earned = 0,
        zoneId = zoneId,
        collectedBags = duo and {} or collectedBags,
        shiftMode = getPlayerShiftMode(player),
    }

    syncZoneBagsForPlayer(player, zoneId)

    local routeActive = getElementData(player, ROUTE_ACTIVE_KEY) == true
    local awaitingMount = getElementData(player, AWAITING_MOUNT_KEY) == true

    if not routeActive and not awaitingMount then
        if isElement(trucksByPlayer[player]) then
            awaitingMount = true
            setShiftRouteState(player, false, true)
        else
            routeActive = true
            setShiftRouteState(player, true, false)
        end
    end

    if awaitingMount and not routeActive then
        pendingRouteStart[player] = true
        local veh = trucksByPlayer[player]
        if isElement(veh) then
            local plate = showAssignedTruckBlip(player, veh)
            notify(player,
                ("Turno restaurado. Camion %s en el mapa — sube como conductor para continuar."):format(plate),
                "info"
            )
        else
            notify(player, "Turno de basurero restaurado. Sube al camion asignado para continuar.", "info")
        end
        return
    end

    if routeActive then
        setTimer(function(p, z, bags)
            if not isElement(p) or getElementData(p, SHIFT_KEY) ~= true then
                return
            end
            sendRouteStart(p, z)
            syncRouteProgressToClient(p, bags)
            notify(p, "Ruta de basurero restaurada tras reinicio del sistema.", "info")
        end, RESTORE_ROUTE_MS, 1, player, zone, collectedBags)
    end
end

local function restoreActiveShifts()
    rebuildTruckAssignments()
    if type(restoreDuoShifts) == "function" then
        restoreDuoShifts()
    end
    for _, player in ipairs(getElementsByType("player")) do
        restorePlayerShift(player)
    end
end

local function activatePlayerRoute(player)
    if not isElement(player) or pendingRouteStart[player] ~= true then
        return false
    end
    local zoneId = getShiftZone(player)
    local zone = ZONES[zoneId]
    if not zone then
        return false
    end
    pendingRouteStart[player] = nil
    setShiftRouteState(player, true, false)
    sendRouteStart(player, zone)
    return true
end

local function respawnBag(obj)
    if not spawnedBags[obj] then
        return
    end
    local info = spawnedBags[obj]
    local zone = ZONES[info.zoneId]
    if not zone then
        return
    end
    local pt = zone.bags[info.index]
    if not pt then
        return
    end
    local z = pt[3] - 0.7
    setElementPosition(obj, pt[1], pt[2], z)
    setElementCollisionsEnabled(obj, true)
    bagHeldBy[obj] = nil

    for player, st in pairs(shiftStats) do
        if isElement(player) and isOnShift(player) and st.zoneId == info.zoneId then
            local collected = getCollectedBags(player)
            local pendingObj = pendingPay[player] and pendingPay[player].bagObj or nil
            local hide = collected[info.index] == true or pendingObj == obj
            setBagVisibleToPlayer(obj, player, not hide)
        end
    end
end

local function spawnAllBags()
    for _, obj in pairs(spawnedBags) do
        if isElement(obj) then
            destroyElement(obj)
        end
    end
    spawnedBags = {}

    for zoneId, zone in pairs(ZONES) do
        local model = tonumber(zone.model) or 1440
        local function spawnBag(pt, index)
            local z = pt[3] - 0.7
            local obj = createObject(model, pt[1], pt[2], z, 0, 0, math.random(0, 360))
            if isElement(obj) then
                setElementFrozen(obj, true)
                setObjectScale(obj, 1.0)
                setElementData(obj, "crp_bolsa_basura:spawned", true, true)
                setElementData(obj, "crp_bolsa_basura:zoneId", zoneId, true)
                setElementData(obj, "crp_bolsa_basura:bagIndex", index, true)
                spawnedBags[obj] = { zoneId = zoneId, index = index }
            end
        end
        for i, pt in ipairs(zone.bags or {}) do
            spawnBag(pt, i)
        end
        local baseCount = #(zone.bags or {})
        for i, pt in ipairs(zone.bagsTrioExtra or {}) do
            spawnBag(pt, baseCount + i)
        end
    end
end

local function createJobTruck(player)
    return assignJobTruck(player)
end

function startBasureroShift(player, zoneId, truckPlate)
    if not isElement(player) or not lic(player) then
        return false
    end
    if not isInBasureroFaction(player) then
        notify(player, "Debes pertenecer a la empresa de aseo para trabajar.", "error")
        return false
    end
    if not hasBasureroUniform(player) then
        notify(player, "Debes llevar puesto el uniforme de basurero (skin 16).", "warning")
        return false
    end

    zoneId = tostring(zoneId or "")
    local zone = ZONES[zoneId]
    if not zone then
        notify(player, "Zona invalida.", "error")
        return false
    end

    if isPedInVehicle(player) then
        notify(player, "Baja del vehiculo antes de pedir la ruta.", "warning")
        return false
    end

    if isOnShift(player) then
        endShift(player, true)
    end

    local veh
    if truckPlate and tostring(truckPlate) ~= "" then
        veh = assignJobTruckByPlate(player, truckPlate)
        if not isElement(veh) then
            notify(player, "Ese camion ya no esta disponible. Elige otra matricula.", "error")
            return false
        end
    else
        veh = assignJobTruck(player)
        if not isElement(veh) then
            notify(player, "No hay camiones de la empresa disponibles. Espera a que liberen uno.", "error")
            return false
        end
    end

    setElementData(player, SHIFT_KEY, true, true)
    setElementData(player, ZONE_KEY, zoneId, true)
    setElementData(player, SHIFT_MODE_KEY, "solo", true)
    shiftStats[player] = { collected = 0, earned = 0, zoneId = zoneId, collectedBags = {}, shiftMode = "solo" }
    syncZoneBagsForPlayer(player, zoneId)
    pendingRouteStart[player] = true
    setElementData(player, COLLECTED_BAGS_KEY, {}, false)
    setShiftRouteState(player, false, true)

    local plate = showAssignedTruckBlip(player, veh)
    notifyShiftAssignment(player, plate, false)
    return true
end

function onJobBagPicked(player, bagObj)
    if not isElement(player) or not isElement(bagObj) then
        return false
    end
    if getElementData(bagObj, "crp_bolsa_basura:spawned") ~= true then
        return false
    end
    if not isOnShift(player) then
        notify(player, "Habla con Aureliano Buendia y elige una zona para empezar el turno.", "warning")
        return false
    end
    if pendingRouteStart[player] == true then
        notify(player, "Sube al camion asignado como conductor para iniciar la ruta.", "warning")
        return false
    end
    local pasajeroVeh = getElementData(player, "crp_basurero_pasajero:vehicle")
    if pasajeroVeh and pasajeroVeh ~= false then
        notify(player, "Baja de la parte trasera del camion para recoger basura.", "warning")
        return false
    end
    if isPedInVehicle(player) then
        notify(player, "Baja del vehiculo para recoger basura.", "warning")
        return false
    end

    local bagZone = tostring(getElementData(bagObj, "crp_bolsa_basura:zoneId") or "")
    local shiftZone = getShiftZone(player)
    if bagZone ~= shiftZone then
        notify(player, "Esa basura no es de tu zona de trabajo actual.", "warning")
        return false
    end

    local collected = getCollectedBags(player)
    local bagIndex = tonumber(getElementData(bagObj, "crp_bolsa_basura:bagIndex"))
    if bagIndex and collected[bagIndex] == true then
        notify(player, "Ya recogiste esa bolsa en tu turno.", "warning")
        return false
    end

    local holder = bagHeldBy[bagObj]
    if isElement(holder) and holder ~= player then
        notify(player, "Otro basurero ya esta en esa bolsa.", "warning")
        return false
    end

    local zone = ZONES[shiftZone]
    if not zone then
        return false
    end

    if not isBagIndexForShiftMode(zone, bagIndex, getPlayerShiftMode(player)) then
        notify(player, "Esa bolsa no corresponde a tu tipo de ruta.", "warning")
        return false
    end

    setElementCollisionsEnabled(bagObj, false)
    setBagVisibleToPlayer(bagObj, player, false)
    bagHeldBy[bagObj] = player

    pendingPay[player] = {
        zoneId = shiftZone,
        bagObj = bagObj,
    }

    return true
end

function onJobBagCancel(player)
    if not isElement(player) then
        return
    end
    local pending = pendingPay[player]
    if pending and isElement(pending.bagObj) then
        bagHeldBy[pending.bagObj] = nil
        setBagVisibleToPlayer(pending.bagObj, player, true)
        setElementCollisionsEnabled(pending.bagObj, true)
    end
    pendingPay[player] = nil
end

function onJobBagThrown(player, vehicle)
    if not isElement(player) or not pendingPay[player] then
        return
    end
    if not isOnShift(player) then
        pendingPay[player] = nil
        return
    end
    if not isElement(vehicle) or getElementData(vehicle, "crp_bolsa_basura:jobTruck") ~= true then
        notify(player, "Solo puedes cobrar tirando basura en tu camion de turno.", "warning")
        pendingPay[player] = nil
        return
    end
    if not isJobTruckForPlayer(player, vehicle) then
        notify(player, "Este no es tu camion de trabajo.", "warning")
        pendingPay[player] = nil
        return
    end

    local bagObj = pendingPay[player].bagObj
    local bagIndex = isElement(bagObj) and tonumber(getElementData(bagObj, "crp_bolsa_basura:bagIndex")) or nil
    pendingPay[player] = nil
    if isElement(bagObj) then
        bagHeldBy[bagObj] = nil
    end

    local st = shiftStats[player] or { collected = 0, earned = 0 }
    st.collected = (st.collected or 0) + 1
    shiftStats[player] = st

    if bagIndex then
        local collected = getCollectedBags(player)
        collected[bagIndex] = true
        triggerClientEvent(player, "crp_bolsa_basura:routeBagDone", resourceRoot, bagIndex)
        if type(syncDuoRouteBagDone) == "function" then
            syncDuoRouteBagDone(player, bagIndex)
        end
        persistShiftProgress(player)
    end

    if isElement(bagObj) then
        local info = spawnedBags[bagObj]
        if info then
            setElementCollisionsEnabled(bagObj, true)
            for otherPlayer, st in pairs(shiftStats) do
                if isElement(otherPlayer) and isOnShift(otherPlayer) and st.zoneId == info.zoneId then
                    if not isBagIndexForShiftMode(ZONES[info.zoneId], info.index, getPlayerShiftMode(otherPlayer)) then
                        setBagVisibleToPlayer(bagObj, otherPlayer, false)
                    else
                        local otherCollected = getCollectedBags(otherPlayer)
                        local pendingObj = pendingPay[otherPlayer] and pendingPay[otherPlayer].bagObj or nil
                        local hide = otherCollected[info.index] == true or pendingObj == bagObj
                        setBagVisibleToPlayer(bagObj, otherPlayer, not hide)
                    end
                end
            end
        end
    end
end

addEvent("crp_bolsa_basura:resyncRoute", true)
addEventHandler("crp_bolsa_basura:resyncRoute", root, function()
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    if getElementData(player, SHIFT_KEY) ~= true then
        return
    end
    if getElementData(player, ROUTE_ACTIVE_KEY) ~= true then
        return
    end
    local zoneId = getShiftZone(player)
    local zone = ZONES[zoneId]
    if not zone then
        return
    end
    local duo = getElementData(player, DUO_KEY) == true
    local collectedBags = duo
        and (getElementData(player, DUO_COLLECTED_BAGS_KEY) or {})
        or (getElementData(player, COLLECTED_BAGS_KEY) or {})
    if type(collectedBags) ~= "table" then
        collectedBags = {}
    end
    sendRouteStart(player, zone)
    syncRouteProgressToClient(player, collectedBags)
end)

addEvent("crp_bolsa_basura:requestNpc", true)
addEventHandler("crp_bolsa_basura:requestNpc", root, function()
    local player = client
    if not isElement(player) or not lic(player) or not isElement(jobNpc) then
        return
    end
    local px, py, pz = getElementPosition(player)
    local nx, ny, nz = getElementPosition(jobNpc)
    if getDistanceBetweenPoints3D(px, py, pz, nx, ny, nz) > 6 then
        return
    end
    openBasureroZoneMenu(player)
end)

addEvent("crp_bolsa_basura:startShift", true)
addEventHandler("crp_bolsa_basura:startShift", root, function(zoneId, truckPlate)
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    startBasureroShift(player, zoneId, truckPlate)
end)

addEvent("crp_bolsa_basura:requestAvailableTrucks", true)
addEventHandler("crp_bolsa_basura:requestAvailableTrucks", root, function()
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    local trucks = listAvailableFactionTrucks(player)
    local recommendedPlate = nil
    for _, truck in ipairs(trucks) do
        if truck.recommended then
            recommendedPlate = truck.plate
            break
        end
    end
    triggerClientEvent(player, "crp_bolsa_basura:availableTrucks", resourceRoot, trucks, recommendedPlate)
end)

addEvent("crp_bolsa_basura:abandonShift", true)
addEventHandler("crp_bolsa_basura:abandonShift", root, function()
    local player = client
    if isElement(player) and lic(player) then
        abandonBasureroShift(player)
    end
end)

local abandonCmd = tostring(JOB.AbandonCommand or "abandonarruta"):lower()
addCommandHandler(abandonCmd, function(player)
    if isElement(player) and lic(player) then
        abandonBasureroShift(player)
    end
end)

addEvent("crp_bolsa_basura:endShift", true)
addEventHandler("crp_bolsa_basura:endShift", root, function()
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    if not isOnShift(player) then
        return
    end
    triggerClientEvent(player, "crp_bolsa_basura:showReturnDepot", resourceRoot)
end)

addEvent("crp_bolsa_basura:returnTruck", true)
addEventHandler("crp_bolsa_basura:returnTruck", root, function()
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    local carrying = getElementData(player, "crp_bolsa_basura:active")
    if carrying == true or carrying == 1 then
        notify(player, "Tira la bolsa que llevas en el camion antes de devolverlo.", "warning")
        return
    end
    if pendingPay[player] then
        notify(player, "Termina de depositar la bolsa en el camion antes de devolverlo.", "warning")
        return
    end
    if not isPlayerReturningTruck(player) then
        notify(player, "Entra con tu camion basurero al deposito (radar / F11).", "warning")
        triggerClientEvent(player, "crp_bolsa_basura:showReturnDepot", resourceRoot)
        return
    end

    if getElementData(player, DUO_KEY) == true and type(finishDuoShiftReturn) == "function" then
        finishDuoShiftReturn(player)
        return
    end

    local pay, collected = payShiftEarnings(player)
    local zone = ZONES[getShiftZone(player)]
    local shiftMode = getPlayerShiftMode(player)
    local totalBags = zone and getZoneBagCount(zone, shiftMode) or 0
    if pay > 0 then
        local payTxt = formatMoney and formatMoney(pay) or tostring(pay)
        notify(player, ("Ruta finalizada. Cobraste $%s."):format(payTxt), "success")
        if zone then
            payFactionForRoute(zone, shiftMode)
        end
        registerRouteRanking(player, collected)
    elseif totalBags > 0 and collected < totalBags then
        notify(player, ("Devolviste el camion sin terminar la ruta (%d/%d bolsas). No hay pago."):format(collected, totalBags), "warning")
    else
        notify(player, "Devolviste el camion sin completar la ruta. No hay pago.", "warning")
    end

    endShift(player)
end)

local function createJobNpc()
    if isElement(jobNpc) then
        destroyElement(jobNpc)
    end
    local npc = JOB.Npc or {}
    jobNpc = createPed(npc.model or 16, npc.x, npc.y, npc.z, npc.rot or 0)
    if not isElement(jobNpc) then
        return
    end
    setElementFrozen(jobNpc, true)
    setElementHealth(jobNpc, 200)
    setElementData(jobNpc, "npcname", npc.name or "Aureliano Buendia", true)
    setElementData(jobNpc, "crp_bolsa_basura:npc", true, true)
    setElementRotation(jobNpc, 0, 0, npc.rot or 0)
    local idleBlock = tostring(npc.idleBlock or "ped")
    local idleAnim = tostring(npc.idleAnim or "IDLE_stance")
    setPedAnimation(jobNpc, idleBlock, idleAnim, -1, true, false, false, false)
end

local function isJobNpcPed(ped)
    return isElement(ped) and ped == jobNpc
        or (isElement(ped) and getElementData(ped, "crp_bolsa_basura:npc") == true)
end

addEventHandler("onPedDamage", root, function()
    if isJobNpcPed(source) then
        cancelEvent()
        if isElement(source) then
            setElementHealth(source, 200)
        end
    end
end)

addEventHandler("onPedWasted", root, function()
    if isJobNpcPed(source) then
        setTimer(createJobNpc, 50, 1)
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    whenLicenseValid(function()
        createJobNpc()
        spawnAllBags()
        setTimer(restoreActiveShifts, RESTORE_ROUTE_MS, 1)
    end)
end)

addEventHandler("onPlayerVehicleEnter", root, function(vehicle, seat)
    if not lic(source) then
        return
    end
    if seat ~= 0 or pendingRouteStart[source] ~= true then
        return
    end
    if trucksByPlayer[source] ~= vehicle or not isFactionBasureroTruck(vehicle) then
        return
    end
    if not activatePlayerRoute(source) then
        return
    end
    if type(onLeaderMountedForDuo) == "function" then
        onLeaderMountedForDuo(source)
    end
end)

addEventHandler("onElementDestroy", root, function()
    if getElementType(source) ~= "vehicle" then
        return
    end
    local player = truckByVehicle[source]
    if not player then
        return
    end
    truckByVehicle[source] = nil
    trucksByPlayer[player] = nil
    if isElement(player) and (isOnShift(player) or pendingRouteStart[player]) then
        notify(player, "El camion asignado ya no esta disponible. Cancela la ruta o pide otra.", "error")
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if isElement(jobNpc) then
        destroyElement(jobNpc)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    destroyPlayerTruck(source)
    pendingPay[source] = nil
    shiftStats[source] = nil
    npcRejectAt[source] = nil
    if type(onDuoPlayerQuit) == "function" then
        onDuoPlayerQuit(source)
    end
end)

CRP_BASURERO_JOB = {
    notify = notify,
    isBasurero = isBasurero,
    isInBasureroFaction = isInBasureroFaction,
    hasBasureroUniform = hasBasureroUniform,
    isOnShift = isOnShift,
    getShiftZone = getShiftZone,
    ZONES = ZONES,
    shiftStats = shiftStats,
    trucksByPlayer = trucksByPlayer,
    truckByVehicle = truckByVehicle,
    pendingRouteStart = pendingRouteStart,
    assignJobTruck = assignJobTruck,
    assignJobTruckByPlate = assignJobTruckByPlate,
    listAvailableFactionTrucks = listAvailableFactionTrucks,
    createJobTruck = createJobTruck,
    releasePlayerTruck = releasePlayerTruck,
    notifyAssignedTruck = notifyAssignedTruck,
    showAssignedTruckBlip = showAssignedTruckBlip,
    notifyShiftAssignment = notifyShiftAssignment,
    notifyDuoPartnerJoined = notifyDuoPartnerJoined,
    hasCompletedBasureroRoute = hasCompletedBasureroRoute,
    registerRouteRanking = registerRouteRanking,
    activatePlayerRoute = activatePlayerRoute,
    sendRouteStart = sendRouteStart,
    sendRouteEnd = sendRouteEnd,
    getReturnDepot = getReturnDepot,
    syncZoneBagsForPlayer = syncZoneBagsForPlayer,
    payShiftEarnings = payShiftEarnings,
    getZoneBagCount = getZoneBagCount,
    getPlayerShiftMode = getPlayerShiftMode,
    SHIFT_MODE_KEY = SHIFT_MODE_KEY,
    LAST_TRUCK_PLATE_KEY = LAST_TRUCK_PLATE_KEY,
    payFactionForRoute = payFactionForRoute,
    getShiftCollectedCount = getShiftCollectedCount,
    endShift = endShift,
    abandonBasureroShift = abandonBasureroShift,
    abandonBasureroShiftSolo = abandonBasureroShiftSolo,
    buildRoutePoints = buildRoutePoints,
    isFactionBasureroTruck = isFactionBasureroTruck,
    SHIFT_KEY = SHIFT_KEY,
    ZONE_KEY = ZONE_KEY,
    TRUCK_OWNER_KEY = TRUCK_OWNER_KEY,
    DUO_KEY = DUO_KEY,
    GROUP_KEY = GROUP_KEY,
    ROLE_KEY = ROLE_KEY,
    COLLECTED_BAGS_KEY = COLLECTED_BAGS_KEY,
    DUO_COLLECTED_BAGS_KEY = DUO_COLLECTED_BAGS_KEY,
    ROUTE_ACTIVE_KEY = ROUTE_ACTIVE_KEY,
    AWAITING_MOUNT_KEY = AWAITING_MOUNT_KEY,
    setShiftRouteState = setShiftRouteState,
    restoreActiveShifts = restoreActiveShifts,
}

function isBasureroJobVehicle(vehicle)
    if not LICENSE_VALID then
        return false
    end
    return isElement(vehicle)
        and getElementType(vehicle) == "vehicle"
        and getElementData(vehicle, "crp_bolsa_basura:jobTruck") == true
end

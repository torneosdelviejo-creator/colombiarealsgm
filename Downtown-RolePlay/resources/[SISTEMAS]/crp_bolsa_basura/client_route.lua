-- Ruta: bolsas (blip + GPS) + devolucion del camion al deposito
local route = {
    active = false,
    zoneLabel = "",
    points = {},
    collected = {},
    returnDepot = nil,
    returnPhase = false,
    blip = nil,
    blipNext = nil,
    assignedTruckBlip = nil,
    gpsRender = false,
    gpsTarget = nil,
    gpsTargetTick = 0,
    returnCheckTimer = nil,
}

local function stopReturnDepotCheck()
    if route.returnCheckTimer and isTimer(route.returnCheckTimer) then
        killTimer(route.returnCheckTimer)
    end
    route.returnCheckTimer = nil
end

local function clearAssignedTruckBlip()
    if isElement(route.assignedTruckBlip) then
        destroyElement(route.assignedTruckBlip)
    end
    route.assignedTruckBlip = nil
end

local function clearRouteVisuals()
    stopReturnDepotCheck()
    clearAssignedTruckBlip()
    if isElement(route.blip) then
        destroyElement(route.blip)
    end
    route.blip = nil
    if isElement(route.blipNext) then
        destroyElement(route.blipNext)
    end
    route.blipNext = nil
end

local function isCollected(index)
    return route.collected[tonumber(index)] == true
end

local function bagsRemaining()
    local n = 0
    for _, pt in ipairs(route.points) do
        if not isCollected(pt[4]) then
            n = n + 1
        end
    end
    return n
end

local function dist2dToPoint(px, py, pt)
    return getDistanceBetweenPoints2D(px, py, pt[1], pt[2])
end

local function findNearestIndices(maxCount)
    local px, py = getElementPosition(localPlayer)
    local list = {}
    for _, pt in ipairs(route.points) do
        if not isCollected(pt[4]) then
            list[#list + 1] = { dist = dist2dToPoint(px, py, pt), pt = pt }
        end
    end
    table.sort(list, function(a, b)
        return a.dist < b.dist
    end)
    local out = {}
    for i = 1, math.min(maxCount or 1, #list) do
        out[i] = list[i].pt
    end
    return out
end

local function getCurrentTargetPoint()
    if not route.active then
        return nil
    end
    if route.returnPhase and route.returnDepot then
        local d = route.returnDepot
        return d[1], d[2], d[3]
    end
    local nearest = findNearestIndices(1)
    if nearest[1] then
        return nearest[1][1], nearest[1][2], nearest[1][3]
    end
    return nil
end

local GPS_TARGET_MS = tonumber(BASURERO_JOB and BASURERO_JOB.GpsRefreshMs) or 750
local RETURN_DEPOT_CHECK_MS = tonumber(BASURERO_JOB and BASURERO_JOB.ReturnDepotCheckMs) or 900
local DUO_GPS_SYNC_MS = tonumber(BASURERO_JOB and BASURERO_JOB.DuoGpsSyncMs) or 1500

local setGpsRender

local function refreshGpsTarget()
    route.gpsTarget = nil
    local tx, ty, tz = getCurrentTargetPoint()
    if tx then
        route.gpsTarget = { tx, ty, tz + 0.15 }
    end
    route.gpsTargetTick = getTickCount()
end

local function drawRouteGpsLine()
    if not route.active or not isPedInVehicle(localPlayer) then
        return
    end

    local now = getTickCount()
    if not route.gpsTarget or now - route.gpsTargetTick >= GPS_TARGET_MS then
        refreshGpsTarget()
    end

    local target = route.gpsTarget
    if not target then
        return
    end

    local veh = getPedOccupiedVehicle(localPlayer)
    if not isElement(veh) then
        return
    end

    local vx, vy, vz = getElementPosition(veh)
    local color = route.returnPhase and tocolor(0, 200, 90, 170) or tocolor(255, 200, 0, 170)
    dxDrawLine3D(vx, vy, vz + 0.25, target[1], target[2], target[3], color, 2.2)
end

setGpsRender = function(enabled)
    enabled = enabled == true
    if route.gpsRender == enabled then
        return
    end
    route.gpsRender = enabled
    if enabled then
        refreshGpsTarget()
        addEventHandler("onClientRender", root, drawRouteGpsLine)
    else
        route.gpsTarget = nil
        removeEventHandler("onClientRender", root, drawRouteGpsLine)
    end
end

local function shouldShowGps()
    if not route.active or not isPedInVehicle(localPlayer) then
        return false
    end
    local veh = getPedOccupiedVehicle(localPlayer)
    if not isElement(veh) or getElementData(veh, "crp_bolsa_basura:jobTruck") ~= true then
        return false
    end
    if getElementData(localPlayer, "crp_basurero:duoShift") == true then
        return getPedOccupiedVehicleSeat(localPlayer) == 0
    end
    return true
end

local function syncGpsRender()
    setGpsRender(shouldShowGps())
end

local function showBagTargetAt(pt, isMain)
    if not pt then
        return
    end
    local x, y, z = pt[1], pt[2], pt[3]
    if isMain then
        route.blip = createBlip(x, y, z, 0, 2, 255, 200, 0, 255)
    else
        route.blipNext = createBlip(x, y, z, 0, 1, 255, 255, 0, 200)
    end
end

local function startReturnDepotCheck()
    stopReturnDepotCheck()
    route.returnCheckTimer = setTimer(function()
        if not route.active or not route.returnPhase or not route.returnDepot then
            stopReturnDepotCheck()
            return
        end

        local d = route.returnDepot
        local veh = getPedOccupiedVehicle(localPlayer)
        if not isElement(veh) or getPedOccupiedVehicleSeat(localPlayer) ~= 0 then
            return
        end
        if getElementData(veh, "crp_bolsa_basura:jobTruck") ~= true then
            return
        end

        local vx, vy, vz = getElementPosition(veh)
        local radius = tonumber(d[4]) or 8
        if getDistanceBetweenPoints3D(vx, vy, vz, d[1], d[2], d[3]) <= radius then
            stopReturnDepotCheck()
            triggerServerEvent("crp_bolsa_basura:returnTruck", resourceRoot)
        end
    end, RETURN_DEPOT_CHECK_MS, 0)
end

local function showReturnDepot(silent)
    clearRouteVisuals()
    if not route.active or not route.returnDepot then
        return
    end

    route.returnPhase = true
    local d = route.returnDepot
    local x, y, z = d[1], d[2], d[3]

    route.blip = createBlip(x, y, z, 0, 2, 0, 200, 90, 255)
    startReturnDepotCheck()
    refreshGpsTarget()
end

local function refreshRouteTarget(silent)
    if not route.active then
        return
    end

    route.returnPhase = false
    clearRouteVisuals()

    local left = bagsRemaining()
    if left > 0 then
        local nearest = findNearestIndices(2)
        if nearest[1] then
            showBagTargetAt(nearest[1], true)
            if nearest[2] then
                showBagTargetAt(nearest[2], false)
            end
        end
        return
    end

    showReturnDepot(silent)
end

local function endRoute()
    route.active = false
    route.zoneLabel = ""
    route.points = {}
    route.collected = {}
    route.returnDepot = nil
    route.returnPhase = false
    clearRouteVisuals()
    setGpsRender(false)
end

addEvent("crp_bolsa_basura:showAssignedTruck", true)
addEventHandler("crp_bolsa_basura:showAssignedTruck", resourceRoot, function(x, y, z, plate)
    clearAssignedTruckBlip()
    local bx = tonumber(x)
    local by = tonumber(y)
    local bz = tonumber(z)
    if not bx or not by or not bz then
        return
    end
    route.assignedTruckBlip = createBlip(bx, by, bz, 0, 2, 255, 200, 0, 255, 0, 99999)
    if route.assignedTruckBlip then
        setElementData(route.assignedTruckBlip, "blipName", "Camion " .. tostring(plate or ""))
    end
end)

addEvent("crp_bolsa_basura:startRoute", true)
addEventHandler("crp_bolsa_basura:startRoute", resourceRoot, function(points, zoneLabel, returnDepot)
    clearAssignedTruckBlip()
    endRoute()
    route.active = true
    route.zoneLabel = tostring(zoneLabel or "")
    route.points = points or {}
    route.collected = {}
    route.returnDepot = returnDepot
    syncGpsRender()
    refreshRouteTarget(false)
end)

addEvent("crp_bolsa_basura:routeBagDone", true)
addEventHandler("crp_bolsa_basura:routeBagDone", resourceRoot, function(bagIndex)
    if not route.active then
        return
    end
    route.collected[tonumber(bagIndex)] = true
    refreshGpsTarget()
    refreshRouteTarget(false)
end)

addEvent("crp_bolsa_basura:showReturnDepot", true)
addEventHandler("crp_bolsa_basura:showReturnDepot", resourceRoot, function()
    if route.active then
        showReturnDepot(false)
    end
end)

addEvent("crp_bolsa_basura:endRoute", true)
addEventHandler("crp_bolsa_basura:endRoute", resourceRoot, function()
    endRoute()
end)

addEventHandler("onClientVehicleEnter", root, function(player)
    if player == localPlayer then
        syncGpsRender()
    end
end)

addEventHandler("onClientVehicleExit", root, function(player)
    if player == localPlayer then
        syncGpsRender()
    end
end)

setTimer(function()
    if route.active and getElementData(localPlayer, "crp_basurero:duoShift") == true then
        syncGpsRender()
    end
end, DUO_GPS_SYNC_MS, 0)

addEventHandler("onClientElementDataChange", localPlayer, function(key)
    if key == "crp_basurero:duoShift" then
        syncGpsRender()
    end
    if key == "crp_basurero:onShift" and getElementData(localPlayer, key) ~= true then
        endRoute()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(function()
        if getElementData(localPlayer, "crp_basurero:onShift") ~= true then
            return
        end
        if route.active then
            return
        end
        triggerServerEvent("crp_bolsa_basura:resyncRoute", resourceRoot)
    end, 3000, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    endRoute()
end)

local REACH = 8
local WIDE = 1.55
local LONG = 3.15
local RED = tocolor(239, 28, 49, 220)
local GREEN = tocolor(34, 219, 119, 220)

local function unloadPark()
    local stops = BASURERO_NEW and BASURERO_NEW.Stops or {}
    for i = 1, #stops do
        if stops[i].kind == "unload" and stops[i].park and stops[i].park.x then
            return stops[i].park
        end
    end
    return nil
end

local function activePark()
    local phase = tostring(getElementData(localPlayer, "crp_basurero_new:phase") or "")
    local drop = BASURERO_NEW and BASURERO_NEW.RecycleDrop and BASURERO_NEW.RecycleDrop.park
    if (phase == "haul" or phase == "dump") and drop and drop.x then
        return drop
    end
    if phase == "back" then
        return (BASURERO_NEW and BASURERO_NEW.TruckSpawn) or {}
    end
    if phase == "van" or phase == "sort" or phase == "load" then
        return unloadPark() or {}
    end
    local stops = BASURERO_NEW and BASURERO_NEW.Stops
    local n = tonumber(getElementData(localPlayer, "crp_basurero_new:stop")) or 1
    local stop = type(stops) == "table" and stops[n] or nil
    if stop and stop.park and stop.park.x then
        return stop.park
    end
    return (BASURERO_NEW and BASURERO_NEW.Pickup) or {}
end

local function groundZ(x, y, z, fallback)
    local gz = getGroundPosition(x, y, z + 2)
    if gz and gz > 0 then
        return gz + 0.08
    end
    return fallback
end

local function corner(m, lx, ly)
    return lx * m[1][1] + ly * m[2][1] + m[4][1], lx * m[1][2] + ly * m[2][2] + m[4][2]
end

local function rotationMatrix(x, y, z, rx, ry, rz)
    rx, ry, rz = math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0)
    local cx, sx = math.cos(rx), math.sin(rx)
    local cy, sy = math.cos(ry), math.sin(ry)
    local cz, sz = math.cos(rz), math.sin(rz)
    return {
        {
            cz * cy - sz * sx * sy,
            cy * sz + cz * sx * sy,
            -cx * sy,
            1,
        },
        {
            -cx * sz,
            cz * cx,
            sx,
            1,
        },
        {
            cz * sy + cy * sz * sx,
            sz * sy - cz * cy * sx,
            cx * cy,
            1,
        },
        { x, y, z, 1 },
    }
end

local function drawFrame(m, z, color)
    if not m then
        return
    end
    local x1, y1 = corner(m, -WIDE, -LONG)
    local x2, y2 = corner(m, WIDE, -LONG)
    local x3, y3 = corner(m, WIDE, LONG)
    local x4, y4 = corner(m, -WIDE, LONG)
    local top = z + 1.15
    dxDrawLine3D(x1, y1, z, x2, y2, z, color, 3)
    dxDrawLine3D(x2, y2, z, x3, y3, z, color, 3)
    dxDrawLine3D(x3, y3, z, x4, y4, z, color, 3)
    dxDrawLine3D(x4, y4, z, x1, y1, z, color, 3)
    dxDrawLine3D(x1, y1, z, x1, y1, top, color, 2)
    dxDrawLine3D(x2, y2, z, x2, y2, top, color, 2)
    dxDrawLine3D(x3, y3, z, x3, y3, top, color, 2)
    dxDrawLine3D(x4, y4, z, x4, y4, top, color, 2)
    dxDrawLine3D(x1, y1, top, x2, y2, top, color, 2)
    dxDrawLine3D(x2, y2, top, x3, y3, top, color, 2)
    dxDrawLine3D(x3, y3, top, x4, y4, top, color, 2)
    dxDrawLine3D(x4, y4, top, x1, y1, top, color, 2)
end

local function drawTruckBox(vehicle)
    if getPedOccupiedVehicle(localPlayer) == vehicle then
        return
    end
    local px, py, pz = getElementPosition(localPlayer)
    local vx, vy, vz = getElementPosition(vehicle)
    if getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) <= REACH then
        return
    end
    drawFrame(getElementMatrix(vehicle), groundZ(vx, vy, vz, vz - 0.95), RED)
end

local function drawPickup()
    local PICKUP = activePark()
    if not PICKUP.x then
        return
    end
    local m = rotationMatrix(PICKUP.x, PICKUP.y, PICKUP.z, PICKUP.rx, PICKUP.ry, PICKUP.rz)
    drawFrame(m, groundZ(PICKUP.x, PICKUP.y, PICKUP.z, PICKUP.z + 0.08), GREEN)
end

addEventHandler("onClientRender", root, function()
    local vehicle = getElementData(localPlayer, "crp_basurero_new:truck")
    if not isElement(vehicle) then
        return
    end
    drawTruckBox(vehicle)
    drawPickup()
end)

local function angleDiff(a, b)
    local d = (a - b) % 360
    if d > 180 then
        d = d - 360
    end
    return math.abs(d)
end

local function pointInSlot(m, spot, x, y)
    local dx, dy = x - spot.x, y - spot.y
    local lx = dx * m[1][1] + dy * m[1][2]
    local ly = dx * m[2][1] + dy * m[2][2]
    return math.abs(lx) <= WIDE + 1.35 and math.abs(ly) <= LONG + 1.35
end

local function truckInSlot(vehicle)
    local PICKUP = activePark()
    if not PICKUP.x or not isElement(vehicle) then
        return false
    end
    local slot = rotationMatrix(PICKUP.x, PICKUP.y, PICKUP.z, PICKUP.rx, PICKUP.ry, PICKUP.rz)
    local vm = getElementMatrix(vehicle)
    if not vm then
        return false
    end
    local hit = false
    local fx, fy = vm[2][1], vm[2][2]
    local px, py = vm[4][1], vm[4][2]
    for _, dist in ipairs({ -4.4, -2.2, 0, 2.2, 4.4 }) do
        if pointInSlot(slot, PICKUP, px + fx * dist, py + fy * dist) then
            hit = true
            break
        end
    end
    if not hit then
        return false
    end
    local _, _, rz = getElementRotation(vehicle)
    local turn = angleDiff(rz, PICKUP.rz or 0)
    return turn <= 40 or math.abs(turn - 180) <= 40
end

local function truckNearSlot(vehicle)
    local PICKUP = activePark()
    if not PICKUP.x or not isElement(vehicle) then
        return false
    end
    local vx, vy, vz = getElementPosition(vehicle)
    return getDistanceBetweenPoints3D(vx, vy, vz, PICKUP.x, PICKUP.y, PICKUP.z) <= 12
end

addEvent("crp_basurero_new:pickupBin", true)
addEventHandler("crp_basurero_new:pickupBin", root, function(element)
    if not isElement(element) then
        return
    end
    triggerServerEvent("crp_basurero_new:pickupBin", resourceRoot, element)
end)

local lastParkAsk = 0


setTimer(function()
    local vehicle = getElementData(localPlayer, "crp_basurero_new:truck")
    if not isElement(vehicle) or getPedOccupiedVehicle(localPlayer) ~= vehicle or getPedOccupiedVehicleSeat(localPlayer) ~= 0 then
        return
    end
    if not truckInSlot(vehicle) and not truckNearSlot(vehicle) then
        return
    end
    local now = getTickCount()
    if now - lastParkAsk < 700 then
        return
    end
    lastParkAsk = now
    triggerServerEvent("crp_basurero_new:tryPark", resourceRoot)
end, 400, 0)

local gpsStop = 0

local function radarApi()
    local res = getResourceFromName("sistema-radarT")
    if not res or getResourceState(res) ~= "running" then
        return nil
    end
    return exports["sistema-radarT"]
end

local function clearJobGps()
    gpsStop = 0
    local api = radarApi()
    if api and api.clearRadarRoute then
        api:clearRadarRoute()
    end
end

local function currentStopIndex()
    return tonumber(getElementData(localPlayer, "crp_basurero_new:stop")) or 1
end

local function routeFinished()
    local stops = BASURERO_NEW and BASURERO_NEW.Stops or {}
    local stop = stops[currentStopIndex()]
    if not stop or stop.kind ~= "unload" then
        return false
    end
    local bags = tonumber(getElementData(localPlayer, "crp_basurero_new:bags")) or 0
    return bags >= (tonumber(stop.bags) or tonumber(getElementData(localPlayer, "crp_basurero_new:bagTotal")) or 12)
end

local function distToActivePark()
    local park = activePark()
    if not park or not park.x then
        return math.huge
    end
    local x, y = getElementPosition(localPlayer)
    local dx, dy = x - park.x, y - park.y
    return math.sqrt(dx * dx + dy * dy)
end

local function markJobGps()
    local truck = getElementData(localPlayer, "crp_basurero_new:truck")
    if not isElement(truck) or routeFinished() then
        if gpsStop ~= 0 then
            clearJobGps()
        end
        return
    end
    local park = activePark()
    if not park or not park.x then
        return
    end
    local api = radarApi()
    if not api or not api.createGPSRoute then
        return
    end
    local n = currentStopIndex()
    if api:createGPSRoute(localPlayer, park.x, park.y, park.z or 0) then
        gpsStop = n
    end
end

addEventHandler("onClientVehicleEnter", root, function(player, seat)
    if player ~= localPlayer or seat ~= 0 then
        return
    end
    if source ~= getElementData(localPlayer, "crp_basurero_new:truck") then
        return
    end
    if distToActivePark() <= 30 then
        return
    end
    markJobGps()
end)

addEventHandler("onClientElementDataChange", localPlayer, function(key, oldValue)
    if key == "crp_basurero_new:truck" then
        local truck = getElementData(localPlayer, "crp_basurero_new:truck")
        if not isElement(truck) then
            clearJobGps()
        elseif distToActivePark() > 30 then
            markJobGps()
        end
        return
    end
    if key == "crp_basurero_new:phase" then
        local phase = tostring(getElementData(localPlayer, "crp_basurero_new:phase") or "")
        if phase == "van" or phase == "haul" or phase == "back" then
            markJobGps()
        elseif phase == "sort" or phase == "load" or phase == "dump" then
            clearJobGps()
        end
        return
    end
    if key == "crp_basurero_new:stop" then
        local n = currentStopIndex()
        local prev = tonumber(oldValue) or 0
        if prev > 0 and n > prev then
            markJobGps()
        end
        return
    end
end)

addEvent("crp_basurero_new:started", true)
addEventHandler("crp_basurero_new:started", resourceRoot, function()
    setTimer(function()
        if distToActivePark() > 30 then
            markJobGps()
        end
    end, 500, 1)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    if isElement(getElementData(localPlayer, "crp_basurero_new:truck")) and distToActivePark() > 30 then
        markJobGps()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    clearJobGps()
end)

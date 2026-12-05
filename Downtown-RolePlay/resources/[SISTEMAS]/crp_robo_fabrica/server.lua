local C = RoboFabricaConfig
local zoneCol = nil
local SAVE_FILE = "zone.dat"

local function canEdit(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then
        return false
    end
    local objectName = "user." .. getAccountName(acc)
    local admin = aclGetGroup("Admin")
    if admin and isObjectInACLGroup(objectName, admin) then
        return true
    end
    return hasObjectPermissionTo(player, "general.adminpanel", false) == true
end

local function packZone()
    return {
        x = C.x,
        y = C.y,
        z = C.z,
        rot = C.rot,
        width = C.width,
        depth = C.depth,
    }
end

local function broadcastZone(target)
    triggerClientEvent(target or root, "crp_robo_fabrica:zone", resourceRoot, packZone())
end

local function cornerXY(cx, cy, lx, ly, rot)
    local rad = math.rad(rot or 0)
    local c, s = math.cos(rad), math.sin(rad)
    return cx + lx * c - ly * s, cy + lx * s + ly * c
end

local function rebuildZone()
    if isElement(zoneCol) then
        destroyElement(zoneCol)
        zoneCol = nil
    end
    local hw = (tonumber(C.width) or 6) * 0.5
    local hd = (tonumber(C.depth) or 4) * 0.5
    local rot = tonumber(C.rot) or 0
    local x1, y1 = cornerXY(C.x, C.y, -hw, -hd, rot)
    local x2, y2 = cornerXY(C.x, C.y, hw, -hd, rot)
    local x3, y3 = cornerXY(C.x, C.y, hw, hd, rot)
    local x4, y4 = cornerXY(C.x, C.y, -hw, hd, rot)
    zoneCol = createColPolygon(C.x, C.y, x1, y1, x2, y2, x3, y3, x4, y4)
    if zoneCol then
        setElementData(zoneCol, "crp_robo_fabrica:zone", true, false)
    end
end

local function saveZone()
    if fileExists(SAVE_FILE) then
        fileDelete(SAVE_FILE)
    end
    local fh = fileCreate(SAVE_FILE)
    if not fh then
        return false
    end
    fileWrite(fh, string.format("%.8f,%.8f,%.8f,%.4f", C.x, C.y, C.z, C.rot or 0))
    fileClose(fh)
    return true
end

local function loadZone()
    if not fileExists(SAVE_FILE) then
        return
    end
    local fh = fileOpen(SAVE_FILE, true)
    if not fh then
        return
    end
    local raw = fileRead(fh, fileGetSize(fh)) or ""
    fileClose(fh)
    local x, y, z, rot = raw:match("^%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)")
    x, y, z, rot = tonumber(x), tonumber(y), tonumber(z), tonumber(rot)
    if not x or not y or not z then
        return
    end
    C.x, C.y, C.z = x, y, z
    C.rot = rot or 0
end

local function applyZone(x, y, z, rot)
    C.x, C.y, C.z = x, y, z
    C.rot = rot or 0
    local saved = saveZone()
    rebuildZone()
    broadcastZone()
    return saved
end

addEvent("crp_robo_fabrica:saveZone", true)
addEventHandler("crp_robo_fabrica:saveZone", resourceRoot, function(x, y, z, rot)
    local player = client
    if not canEdit(player) then
        return
    end
    x, y, z, rot = tonumber(x), tonumber(y), tonumber(z), tonumber(rot) or 0
    if not x or not y or not z then
        return
    end
    if x < -5000 or x > 5000 or y < -5000 or y > 5000 or z < -200 or z > 2000 then
        outputChatBox("Posición fuera del mapa.", player, 255, 80, 80)
        return
    end
    rot = rot % 360
    local saved = applyZone(x, y, z, rot)
    outputChatBox(
        string.format("Rectángulo guardado. X %.3f  Y %.3f  Z %.3f  Rot %.1f", x, y, z, rot),
        player, 140, 220, 140
    )
    if not saved then
        outputChatBox("No se pudo escribir zone.dat. Al reiniciar vuelve la posición del config.", player, 255, 180, 80)
    end
end)

addCommandHandler("rectfabrica", function(player, _, ax, ay, az, arot)
    if not canEdit(player) then
        outputChatBox("No puedes configurar el rectángulo.", player, 255, 80, 80)
        return
    end
    local x, y, z, rot = tonumber(ax), tonumber(ay), tonumber(az), tonumber(arot)
    if x and y and z then
        rot = (rot or C.rot or 0) % 360
        applyZone(x, y, z, rot)
        outputChatBox(
            string.format("Rectángulo guardado. X %.3f  Y %.3f  Z %.3f  Rot %.1f", x, y, z, rot),
            player, 140, 220, 140
        )
        return
    end
    local px, py, pz = getElementPosition(player)
    triggerClientEvent(player, "crp_robo_fabrica:edit", resourceRoot, px, py, pz, tonumber(C.rot) or 0, "load")
    outputChatBox("Editor del rectángulo. Flechas mueven, Q/E giran, PgUp/PgDn altura, Enter guarda, Backspace cancela.", player, 200, 220, 255)
end)

local UNLOAD_FILE = "unload.dat"

local function packUnload()
    local U = C.unload or {}
    return {
        x = U.x,
        y = U.y,
        z = U.z,
        rot = U.rot,
        width = U.width,
        depth = U.depth,
    }
end

local function broadcastUnload(target)
    triggerClientEvent(target or root, "crp_robo_fabrica:unloadZone", resourceRoot, packUnload())
end

local function saveUnload()
    local U = C.unload
    if type(U) ~= "table" then
        return false
    end
    if fileExists(UNLOAD_FILE) then
        fileDelete(UNLOAD_FILE)
    end
    local fh = fileCreate(UNLOAD_FILE)
    if not fh then
        return false
    end
    fileWrite(fh, string.format("%.8f,%.8f,%.8f,%.4f", U.x, U.y, U.z, U.rot or 0))
    fileClose(fh)
    return true
end

local function loadUnload()
    C.unload = C.unload or {}
    if not fileExists(UNLOAD_FILE) then
        return
    end
    local fh = fileOpen(UNLOAD_FILE, true)
    if not fh then
        return
    end
    local raw = fileRead(fh, fileGetSize(fh)) or ""
    fileClose(fh)
    local x, y, z, rot = raw:match("^%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)")
    x, y, z, rot = tonumber(x), tonumber(y), tonumber(z), tonumber(rot)
    if not x or not y or not z then
        return
    end
    C.unload.x, C.unload.y, C.unload.z = x, y, z
    C.unload.rot = rot or 0
end

local function applyUnload(x, y, z, rot)
    C.unload = C.unload or {}
    C.unload.x, C.unload.y, C.unload.z = x, y, z
    C.unload.rot = rot or 0
    local saved = saveUnload()
    broadcastUnload()
    return saved
end

addEvent("crp_robo_fabrica:saveUnload", true)
addEventHandler("crp_robo_fabrica:saveUnload", resourceRoot, function(x, y, z, rot)
    local player = client
    if not canEdit(player) then
        return
    end
    x, y, z, rot = tonumber(x), tonumber(y), tonumber(z), tonumber(rot) or 0
    if not x or not y or not z then
        return
    end
    if x < -5000 or x > 5000 or y < -5000 or y > 5000 or z < -200 or z > 2000 then
        outputChatBox("Posición fuera del mapa.", player, 255, 80, 80)
        return
    end
    rot = rot % 360
    local saved = applyUnload(x, y, z, rot)
    outputChatBox(
        string.format("Descarga guardada. X %.3f  Y %.3f  Z %.3f  Rot %.1f", x, y, z, rot),
        player, 140, 220, 140
    )
    if not saved then
        outputChatBox("No se pudo escribir unload.dat. Al reiniciar vuelve la posición del config.", player, 255, 180, 80)
    end
end)

addCommandHandler("rectdescarga", function(player, _, ax, ay, az, arot)
    if not canEdit(player) then
        outputChatBox("No puedes configurar el rectángulo.", player, 255, 80, 80)
        return
    end
    local U = C.unload or {}
    local x, y, z, rot = tonumber(ax), tonumber(ay), tonumber(az), tonumber(arot)
    if x and y and z then
        rot = (rot or U.rot or 0) % 360
        applyUnload(x, y, z, rot)
        outputChatBox(
            string.format("Descarga guardada. X %.3f  Y %.3f  Z %.3f  Rot %.1f", x, y, z, rot),
            player, 140, 220, 140
        )
        return
    end
    local px, py, pz = getElementPosition(player)
    triggerClientEvent(player, "crp_robo_fabrica:edit", resourceRoot, px, py, pz, tonumber(U.rot) or 0, "unload")
    outputChatBox("Editor de la descarga. Flechas mueven, Q/E giran, PgUp/PgDn altura, Enter guarda, Backspace cancela.", player, 180, 210, 255)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    loadZone()
    loadUnload()
    rebuildZone()
end)

addEventHandler("onPlayerResourceStart", root, function(started)
    if started ~= resource then
        return
    end
    broadcastZone(source)
    broadcastUnload(source)
end)

local function vehicleSpeed(vehicle)
    local vx, vy, vz = getElementVelocity(vehicle)
    return math.sqrt(vx * vx + vy * vy + vz * vz) * 180
end

local readyVehicles = {}

addEvent("crp_robo_fabrica:parked", true)
addEventHandler("crp_robo_fabrica:parked", resourceRoot, function()
    local player = client
    if not isElement(player) then
        return
    end
    local vehicle = getPedOccupiedVehicle(player)
    if not vehicle or getPedOccupiedVehicleSeat(player) ~= 0 then
        return
    end
    if not RoboFabrica_isHuntley(vehicle) then
        return
    end
    local x, y, z = getElementPosition(vehicle)
    if not RoboFabrica_isInside(x, y, z) then
        return
    end
    if vehicleSpeed(vehicle) > (tonumber(C.stopSpeed) or 3) then
        return
    end
    if getVehicleEngineState(vehicle) then
        return
    end
    if not isElementFrozen(vehicle) then
        return
    end
    if readyVehicles[vehicle] then
        return
    end
    setElementData(vehicle, "crp_robo_fabrica:ready", true, false)
    readyVehicles[vehicle] = true
end)

setTimer(function()
    for vehicle in pairs(readyVehicles) do
        if not isElement(vehicle) then
            readyVehicles[vehicle] = nil
        else
            local driver = getVehicleOccupant(vehicle, 0)
            local x, y, z = getElementPosition(vehicle)
            local stillReady = isElement(driver)
                and RoboFabrica_isHuntley(vehicle)
                and RoboFabrica_isInside(x, y, z)
                and not getVehicleEngineState(vehicle)
                and isElementFrozen(vehicle)
            if not stillReady then
                readyVehicles[vehicle] = nil
                removeElementData(vehicle, "crp_robo_fabrica:ready")
            end
        end
    end
end, 1000, 0)

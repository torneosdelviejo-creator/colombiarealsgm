local DATA_KEY = "crp_bolsa_basura:active"
local SHIFT_KEY = "crp_basurero:onShift"
local ZONE_KEY = "crp_basurero:zone"
local PASAJERO_KEY = "crp_basurero_pasajero:vehicle"
local THROWING_KEY = "crp_bolsa_basura:throwing"

local INTERACT_TEXT = "Interactuar Alt + Click Izquierdo"
local TRUCK_TEXT = "(Parte atras) Alt + Click Izquierdo"
local BAG_LABEL_DIST = 9
local TRUCK_LABEL_DIST = 22
local SCAN_MS = tonumber(BASURERO_JOB and BASURERO_JOB.InteractScanMs) or 450

local function S(n)
    local sw, sh = guiGetScreenSize()
    return n * (math.min(sw, sh) / 1080)
end

local interact = {
    font = nil,
    render = false,
    labels = {},
    timer = nil,
    collectedBags = {},
}

local function isOnShift()
    return getElementData(localPlayer, SHIFT_KEY) == true
end

local function isCarryingBag()
    return getElementData(localPlayer, DATA_KEY) == true
end

local function isPasajeroMounted()
    local veh = getElementData(localPlayer, PASAJERO_KEY)
    return veh and veh ~= false
end

local function isThrowingBag()
    return getElementData(localPlayer, THROWING_KEY) == true
end

local function isMyJobTruck(veh)
    if not isElement(veh) or getElementData(veh, "crp_bolsa_basura:jobTruck") ~= true then
        return false
    end
    return isOnShift()
end

local function scanInteractLabels()
    interact.labels = {}
    if not isOnShift() or isPasajeroMounted() or isThrowingBag() then
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local interior = getElementInterior(localPlayer)
    local dimension = getElementDimension(localPlayer)

    if isCarryingBag() then
        local vehs = getElementsWithinRange(px, py, pz, TRUCK_LABEL_DIST + 4, "vehicle", interior, dimension)
        for _, veh in ipairs(vehs) do
            if isMyJobTruck(veh) then
                local vx, vy, vz = getElementPosition(veh)
                interact.labels[#interact.labels + 1] = { vx, vy, vz + 2.6, TRUCK_TEXT }
            end
        end
        return
    end

    local shiftZone = tostring(getElementData(localPlayer, ZONE_KEY) or "")
    if shiftZone == "" then
        return
    end

    local nearby = {}
    local objs = getElementsWithinRange(px, py, pz, BAG_LABEL_DIST + 2, "object", interior, dimension)
    for _, obj in ipairs(objs) do
        if isElement(obj)
            and getElementData(obj, "crp_bolsa_basura:spawned") == true
            and tostring(getElementData(obj, "crp_bolsa_basura:zoneId") or "") == shiftZone then
            local bagIndex = tonumber(getElementData(obj, "crp_bolsa_basura:bagIndex"))
            if bagIndex and not interact.collectedBags[bagIndex] then
                local ox, oy, oz = getElementPosition(obj)
                local dist = getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz)
                if dist <= BAG_LABEL_DIST then
                    nearby[#nearby + 1] = { dist = dist, ox = ox, oy = oy, oz = oz }
                end
            end
        end
    end

    table.sort(nearby, function(a, b)
        return a.dist < b.dist
    end)

    for i = 1, math.min(2, #nearby) do
        local bag = nearby[i]
        interact.labels[#interact.labels + 1] = { bag.ox, bag.oy, bag.oz + 0.55, INTERACT_TEXT }
    end
end

local function drawInteractLabels()
    if #interact.labels == 0 then
        return
    end

    local font = interact.font or "default-bold"
    for _, label in ipairs(interact.labels) do
        local sx, sy = getScreenFromWorldPosition(label[1], label[2], label[3])
        if sx then
            local text = label[4]
            local tw = dxGetTextWidth(text, 1, font) + S(24)
            local th = S(28)
            local lx = sx - tw / 2
            local ty = sy - th / 2
            dxDrawRoundedRectangle(lx, ty + 2, tw, th, S(8), tocolor(0, 0, 0, 110), true)
            dxDrawRoundedRectangle(lx, ty, tw, th, S(8), tocolor(14, 14, 16, 220), true, tocolor(220, 20, 20, 190))
            dxDrawText(text, lx, ty, lx + tw, ty + th, tocolor(255, 255, 255, 245), 1, font, "center", "center", false, true, true)
        end
    end
end

local function tickInteractScan()
    if not isOnShift() then
        interact.labels = {}
        if interact.render then
            interact.render = false
            removeEventHandler("onClientRender", root, drawInteractLabels)
        end
        return
    end

    scanInteractLabels()

    if #interact.labels > 0 and not interact.render then
        interact.render = true
        addEventHandler("onClientRender", root, drawInteractLabels)
    elseif #interact.labels == 0 and interact.render then
        interact.render = false
        removeEventHandler("onClientRender", root, drawInteractLabels)
    end
end

local function setInteractRender(enabled)
    if enabled then
        if not isTimer(interact.timer) then
            interact.timer = setTimer(tickInteractScan, SCAN_MS, 0)
            tickInteractScan()
        end
    else
        if isTimer(interact.timer) then
            killTimer(interact.timer)
        end
        interact.timer = nil
        interact.labels = {}
        if interact.render then
            interact.render = false
            removeEventHandler("onClientRender", root, drawInteractLabels)
        end
    end
end

local function refreshInteractState()
    setInteractRender(isOnShift())
end

addEvent("crp_bolsa_basura:routeBagDone", true)
addEventHandler("crp_bolsa_basura:routeBagDone", resourceRoot, function(bagIndex)
    interact.collectedBags[tonumber(bagIndex)] = true
end)

addEvent("crp_bolsa_basura:startRoute", true)
addEventHandler("crp_bolsa_basura:startRoute", resourceRoot, function()
    interact.collectedBags = {}
end)

addEvent("crp_bolsa_basura:endRoute", true)
addEventHandler("crp_bolsa_basura:endRoute", resourceRoot, function()
    interact.collectedBags = {}
end)

addEventHandler("onClientElementDataChange", localPlayer, function(key)
    if key == SHIFT_KEY and getElementData(localPlayer, SHIFT_KEY) ~= true then
        interact.collectedBags = {}
    end
    if key == SHIFT_KEY or key == DATA_KEY or key == ZONE_KEY
        or key == "crp_basurero:duoShift" or key == "crp_basurero:groupId"
        or key == PASAJERO_KEY or key == THROWING_KEY then
        refreshInteractState()
        if key == DATA_KEY and isOnShift() then
            tickInteractScan()
        end
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    interact.font = dxCreateFont("fonts/Font2.otf", 10, false, "antialiased") or "default-bold"
    refreshInteractState()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    setInteractRender(false)
    if isElement(interact.font) then
        destroyElement(interact.font)
    end
    interact.font = nil
end)

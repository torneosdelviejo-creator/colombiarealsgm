local cfg = HeliVisionConfig

local vision = {
    active = false,
    rendering = false,
    targets = {},
    byElement = {},
    scanTimer = nil,
    myHeli = nil,
}

local lineColor = tocolor(cfg.LINE_COLOR[1], cfg.LINE_COLOR[2], cfg.LINE_COLOR[3], cfg.LINE_COLOR[4])
local smoothFactor = cfg.SMOOTH_FACTOR
local fadeStep = cfg.FADE_IN_STEP

local function isHeliDriver()
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if not isElement(vehicle) then
        return false, nil
    end

    if getPedOccupiedVehicleSeat(localPlayer) ~= 0 then
        return false, nil
    end

    if getVehicleType(vehicle) ~= "Helicopter" then
        return false, nil
    end

    return true, vehicle
end

local function sameWorld(element, interior, dimension)
    return isElement(element)
        and getElementInterior(element) == interior
        and getElementDimension(element) == dimension
end

local function distSquared3D(x1, y1, z1, x2, y2, z2)
    local dx, dy, dz = x1 - x2, y1 - y2, z1 - z2
    return dx * dx + dy * dy + dz * dz
end

local function lerp(current, goal, factor)
    return current + (goal - current) * factor
end

local function getElementSpeedKmh(element)
    if not isElement(element) then
        return 0
    end

    local vx, vy, vz = getElementVelocity(element)
    return math.sqrt(vx * vx + vy * vy + vz * vz) * 180
end

local function getTargetSpeedKmh(element, kind)
    if kind == "ped" and isPedInVehicle(element) then
        local vehicle = getPedOccupiedVehicle(element)
        if isElement(vehicle) then
            element = vehicle
        end
    end

    return getElementSpeedKmh(element)
end

local function getVehicleDisplayName(vehicle)
    local name = getVehicleName(vehicle)
    if name and name ~= "" then
        return name
    end

    return getVehicleNameFromModel(getElementModel(vehicle)) or ("Modelo " .. tostring(getElementModel(vehicle)))
end

local function createTarget(element, kind, title, subtitle, dist, speed)
    return {
        element = element,
        kind = kind,
        title = title,
        subtitle = subtitle,
        alpha = 0,
        displayDist = dist,
        displaySpeed = speed,
        goalSpeed = speed,
        smoothX = nil,
        smoothY = nil,
        smoothZ = nil,
    }
end

local function addCandidate(list, element, kind, dist2, title, subtitle)
    list[#list + 1] = {
        element = element,
        kind = kind,
        dist2 = dist2,
        title = title,
        subtitle = subtitle,
    }
end

local function scanTargets()
    local isDriver, heli = isHeliDriver()
    if not isDriver then
        vision.myHeli = nil
        vision.targets = {}
        vision.byElement = {}
        return false
    end

    vision.myHeli = heli

    local px, py, pz = getElementPosition(localPlayer)
    local interior = getElementInterior(localPlayer)
    local dimension = getElementDimension(localPlayer)
    local maxRange = cfg.MAX_RANGE
    local maxRange2 = maxRange * maxRange
    local candidates = {}

    for _, vehicle in ipairs(getElementsWithinRange(px, py, pz, maxRange, "vehicle")) do
        if vehicle ~= heli and sameWorld(vehicle, interior, dimension) then
            local vx, vy, vz = getElementPosition(vehicle)
            local dist2 = distSquared3D(px, py, pz, vx, vy, vz)
            if dist2 <= maxRange2 then
                local driver = getVehicleOccupant(vehicle, 0)
                addCandidate(
                    candidates,
                    vehicle,
                    "vehicle",
                    dist2,
                    getVehicleDisplayName(vehicle),
                    isElement(driver) and getPedModelName(driver) or nil
                )
            end
        end
    end

    for _, ped in ipairs(getElementsWithinRange(px, py, pz, maxRange, "player")) do
        if ped ~= localPlayer and sameWorld(ped, interior, dimension) and not isPedInVehicle(ped) then
            local tx, ty, tz = getElementPosition(ped)
            local dist2 = distSquared3D(px, py, pz, tx, ty, tz)
            if dist2 <= maxRange2 then
                addCandidate(candidates, ped, "ped", dist2, getPedModelName(ped), nil)
            end
        end
    end

    if cfg.SCAN_NPC_PEDS then
        for _, ped in ipairs(getElementsWithinRange(px, py, pz, maxRange, "ped")) do
            if sameWorld(ped, interior, dimension) and not isPedInVehicle(ped) then
                local tx, ty, tz = getElementPosition(ped)
                local dist2 = distSquared3D(px, py, pz, tx, ty, tz)
                if dist2 <= maxRange2 then
                    addCandidate(candidates, ped, "ped", dist2, getPedModelName(ped), nil)
                end
            end
        end
    end

    table.sort(candidates, function(a, b)
        return a.dist2 < b.dist2
    end)

    local newTargets = {}
    local newByElement = {}
    local limit = math.min(cfg.MAX_TARGETS, #candidates)

    for i = 1, limit do
        local candidate = candidates[i]
        local element = candidate.element

        if isElement(element) then
            local dist = math.sqrt(candidate.dist2)
            local speed = getTargetSpeedKmh(element, candidate.kind)
            local target = vision.byElement[element]

            if target then
                target.kind = candidate.kind
                target.title = candidate.title
                target.subtitle = candidate.subtitle
                target.goalSpeed = speed
            else
                target = createTarget(element, candidate.kind, candidate.title, candidate.subtitle, dist, speed)
            end

            newTargets[#newTargets + 1] = target
            newByElement[element] = target
        end
    end

    vision.targets = newTargets
    vision.byElement = newByElement

    return true
end

local function drawLabelText(sx, sy, lines, alpha)
    local font = cfg.FONT
    local scale = cfg.FONT_SCALE
    local lineHeight = 14
    local maxWidth = 0

    for i = 1, #lines do
        local width = dxGetTextWidth(lines[i], scale, font)
        if width > maxWidth then
            maxWidth = width
        end
    end

    local left = sx - maxWidth / 2 - 8
    local right = sx + maxWidth / 2 + 8
    local top = sy - (#lines * lineHeight) / 2 - 3
    local bottom = top + #lines * lineHeight + 6
    local bgAlpha = math.floor(alpha * 0.55)
    local borderAlpha = math.floor(alpha * 0.85)

    dxDrawRectangle(left, top, right - left, bottom - top, tocolor(8, 14, 22, bgAlpha), true)
    dxDrawRectangle(left, top, right - left, 2, tocolor(255, 255, 255, borderAlpha), true)

    for i = 1, #lines do
        local y = top + 3 + (i - 1) * lineHeight
        local textAlpha = math.floor(alpha * ((i == 1) and 0.98 or 0.88))
        local color = tocolor(235, 242, 255, textAlpha)
        local shadow = tocolor(0, 0, 0, math.floor(alpha * 0.65))

        dxDrawText(lines[i], left + 1, y + 1, right + 1, y + lineHeight + 1, shadow, scale, font, "center", "top", false, false, true)
        dxDrawText(lines[i], left, y, right, y + lineHeight, color, scale, font, "center", "top", false, false, true)
    end
end

local function renderHeliVision()
    if not vision.active then
        return
    end

    if not isHeliDriver() then
        deactivateHeliVision()
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local targets = vision.targets
    local count = #targets

    if count == 0 then
        return
    end

    for i = 1, count do
        local target = targets[i]
        local element = target.element

        if isElement(element) then
            local x, y, z = getElementPosition(element)

            if not target.smoothX then
                target.smoothX, target.smoothY, target.smoothZ = x, y, z
            else
                target.smoothX = lerp(target.smoothX, x, smoothFactor)
                target.smoothY = lerp(target.smoothY, y, smoothFactor)
                target.smoothZ = lerp(target.smoothZ, z, smoothFactor)
            end

            local sx, sy, sz = target.smoothX, target.smoothY, target.smoothZ
            local goalDist = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
            local goalSpeed = getTargetSpeedKmh(element, target.kind)

            target.displayDist = lerp(target.displayDist, goalDist, smoothFactor)
            target.displaySpeed = lerp(target.displaySpeed, goalSpeed, smoothFactor)

            if target.alpha < 255 then
                target.alpha = math.min(255, target.alpha + fadeStep)
            end

            local alpha = target.alpha
            local bottomZ = sz - (cfg.LINE_HEIGHT * 0.45)
            local topZ = sz + (cfg.LINE_HEIGHT * 0.55)
            local lineAlpha = math.floor(cfg.LINE_COLOR[4] * (alpha / 255))

            dxDrawLine3D(
                sx, sy, bottomZ,
                sx, sy, topZ,
                tocolor(cfg.LINE_COLOR[1], cfg.LINE_COLOR[2], cfg.LINE_COLOR[3], lineAlpha),
                cfg.LINE_WIDTH
            )

            local screenX, screenY = getScreenFromWorldPosition(sx, sy, sz + cfg.LABEL_OFFSET_Z)
            if screenX then
                local lines = { target.title }

                if target.subtitle and target.subtitle ~= "" then
                    lines[#lines + 1] = target.subtitle
                end

                lines[#lines + 1] = string.format("%d m  |  %d km/h", math.floor(target.displayDist + 0.5), math.floor(target.displaySpeed + 0.5))
                drawLabelText(screenX, screenY, lines, alpha)
            end
        end
    end
end

local function tickScan()
    if not vision.active then
        return
    end

    if not scanTargets() then
        deactivateHeliVision()
    end
end

function activateHeliVision()
    if vision.active then
        return
    end

    vision.active = true
    scanTargets()

    if not vision.rendering then
        vision.rendering = true
        addEventHandler("onClientRender", root, renderHeliVision)
    end

    if not isTimer(vision.scanTimer) then
        vision.scanTimer = setTimer(tickScan, cfg.SCAN_MS, 0)
    end
end

function deactivateHeliVision()
    if not vision.active and not vision.rendering then
        return
    end

    vision.active = false
    vision.targets = {}
    vision.byElement = {}
    vision.myHeli = nil

    if isTimer(vision.scanTimer) then
        killTimer(vision.scanTimer)
    end
    vision.scanTimer = nil

    if vision.rendering then
        vision.rendering = false
        removeEventHandler("onClientRender", root, renderHeliVision)
    end
end

local function syncHeliVision()
    if isHeliDriver() then
        activateHeliVision()
    else
        deactivateHeliVision()
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    syncHeliVision()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    deactivateHeliVision()
end)

addEventHandler("onClientVehicleEnter", root, function(player)
    if player == localPlayer then
        syncHeliVision()
    end
end)

addEventHandler("onClientVehicleExit", root, function(player)
    if player == localPlayer then
        deactivateHeliVision()
    end
end)

addEventHandler("onClientVehicleStartExit", root, function(player)
    if player == localPlayer then
        deactivateHeliVision()
    end
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    deactivateHeliVision()
end)

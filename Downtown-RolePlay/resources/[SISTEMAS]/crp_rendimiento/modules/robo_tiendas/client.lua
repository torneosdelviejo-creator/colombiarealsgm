--[[ Robo a tiendas — cliente. Barra SF Pro, alarma 10m, label Robo + zona. ]]

local CFG = StoreRobberyConfig
local sw, sh = guiGetScreenSize()
local scale = math.max(0.75, math.min(1.55, math.min(sw / 1366, sh / 768)))
local function s(v) return v * scale end
local function fontSize(n) return math.max(8, math.floor(n * scale + 0.5)) end

local fontMini = dxCreateFont((RoboRoot or "").."files/sfprodisplay-bold.ttf", fontSize(9))
    or dxCreateFont((RoboRoot or "").."files/font.ttf", 8)
    or "default"
local fontSmall = dxCreateFont((RoboRoot or "").."files/sfprodisplay-bold.ttf", fontSize(11))
    or dxCreateFont((RoboRoot or "").."files/font.ttf", 11)
    or "default-bold"

local ORANGE = { 232, 122, 32 }

local robbing = false
local robNpcId = nil
local robPed = nil
local robZone = nil
local robStart = 0
local robTime = 1

local robberyPeds = {}
local nearbyPeds = {}
local alarmSounds = {}

local labelRender = false
local progressRender = false
local lastFire = 0

local function cfg(key, fallback)
    return CFG and CFG[key] ~= nil and CFG[key] or fallback
end

local function roundRect(x, y, w, h, color, radius)
    radius = math.min(radius or 10, math.floor(w / 2), math.floor(h / 2))
    if w < 2 or h < 2 then
        return
    end
    if radius <= 1 then
        dxDrawRectangle(x, y, w, h, color, false)
        return
    end
    dxDrawRectangle(x + radius, y, w - radius * 2, h, color, false)
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, color, false)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, color, false)
    dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color, 10)
    dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color, 10)
    dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color, 10)
    dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color, 10)
end

local function stopAlarm(npcId)
    local snd = alarmSounds[npcId]
    if isElement(snd) then
        stopSound(snd)
    end
    alarmSounds[npcId] = nil
end

local function startAlarm(ped, npcId)
    stopAlarm(npcId)
    if not isElement(ped) then
        return
    end
    local x, y, z = getElementPosition(ped)
    local snd = playSound3D((RoboRoot or "").."files/timbre.mp3", x, y, z, true)
    if not isElement(snd) then
        return
    end
    setSoundMaxDistance(snd, cfg("alarmDist", 10))
    setSoundVolume(snd, 0.85)
    setSoundMinDistance(snd, 1)
    alarmSounds[npcId] = snd
end

local function findPedById(npcId)
    for ped in pairs(robberyPeds) do
        if isElement(ped) and tonumber(getElementData(ped, "storeRobbery:id")) == npcId then
            return ped
        end
    end
    for _, ped in ipairs(getElementsByType("ped", root, true)) do
        if tonumber(getElementData(ped, "storeRobbery:id")) == npcId then
            return ped
        end
    end
    return nil
end

local function pedZone(ped)
    if not isElement(ped) then
        return "Tienda"
    end
    local stored = getElementData(ped, "storeRobbery:name")
    if type(stored) == "string" and stored ~= "" then
        return stored
    end
    local x, y, z = getElementPosition(ped)
    return CFG.zoneName(x, y, z)
end

local function renderRobProgress()
    if not robbing then
        return
    end

    if robNpcId and (not isElement(robPed) or not getElementData(robPed, "storeRobbery:npc")) then
        robPed = findPedById(robNpcId)
    end
    if not isElement(robPed) then
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local x, y, z = getElementPosition(robPed)
    if getDistanceBetweenPoints3D(px, py, pz, x, y, z) > cfg("maxDist", 10) then
        triggerServerEvent("crpRoboTiendas:cancel", localPlayer, robNpcId)
        robbing = false
        if progressRender then
            progressRender = false
            removeEventHandler("onClientRender", root, renderRobProgress)
        end
        return
    end

    local elapsed = getTickCount() - robStart
    local pct = math.max(0, math.min(1, elapsed / math.max(1, robTime)))
    local remain = math.max(0, math.ceil((robTime - elapsed) / 1000))
    local timeText = string.format("%d:%02d", math.floor(remain / 60), remain % 60)
    local zone = robZone or pedZone(robPed)

    local barW, barH = math.min(s(260), sw * 0.28), s(12)
    local bx, by = (sw - barW) / 2, sh - s(78)
    roundRect(bx - s(6), by - s(22), barW + s(12), barH + s(30), tocolor(8, 8, 10, 210), s(8))
    dxDrawText("ROBANDO  ·  " .. zone .. "  ·  " .. timeText, bx, by - s(20), bx + barW, by - s(4),
        tocolor(ORANGE[1], ORANGE[2], ORANGE[3], 255), 1, fontMini, "center", "center")
    roundRect(bx, by, barW, barH, tocolor(28, 32, 44, 255), barH / 2)
    local fw = math.floor((barW - 4) * pct)
    if fw > 6 then
        roundRect(bx + 2, by + 2, fw, barH - 4, tocolor(ORANGE[1], ORANGE[2], ORANGE[3], 240), (barH - 4) / 2)
    elseif fw > 0 then
        dxDrawRectangle(bx + 2, by + 2, fw, barH - 4, tocolor(ORANGE[1], ORANGE[2], ORANGE[3], 240), false)
    end
    dxDrawText(("%d%%"):format(math.floor(pct * 100)), bx, by + barH + s(1), bx + barW, by + barH + s(16),
        tocolor(230, 230, 230, 255), 1, fontMini, "center", "top")
end

local function renderLabels()
    local px, py, pz = getElementPosition(localPlayer)
    local label = cfg("label", "Robo")
    local maxD = cfg("labelDist", 25)

    for ped in pairs(nearbyPeds) do
        if not isElement(ped) then
            nearbyPeds[ped] = nil
        else
            local x, y, z = getElementPosition(ped)
            local dist = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
            if dist <= maxD then
                local sx3, sy3 = getScreenFromWorldPosition(x, y, z + 1.08)
                if sx3 and sy3 then
                    local alpha = math.floor(math.max(0, math.min(230, 230 - (dist * 7))))
                    local text = getElementData(ped, "storeRobbery:robbing") and ("Robando · " .. pedZone(ped)) or label
                    local r, g, b = 232, 122, 32
                    if getElementData(ped, "storeRobbery:robbing") then
                        r, g, b = 220, 90, 90
                    end
                    dxDrawText(text, sx3 + 1, sy3 + 1, sx3 + 1, sy3 + 1,
                        tocolor(0, 0, 0, math.floor(alpha * 0.75)), 1, fontSmall, "center", "bottom", false, false, false, true)
                    dxDrawText(text, sx3, sy3, sx3, sy3,
                        tocolor(r, g, b, alpha), 1, fontSmall, "center", "bottom", false, false, false, true)
                end
            else
                nearbyPeds[ped] = nil
            end
        end
    end
end

addEventHandler("onClientPlayerWeaponFire", localPlayer, function()
    if robbing then
        return
    end
    local now = getTickCount()
    if now - lastFire < cfg("fireRateMs", 1200) then
        return
    end
    lastFire = now
    if isPedInVehicle(localPlayer) then
        return
    end
    if getPedWeapon(localPlayer) < 22 then
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local startDist = cfg("startDist", 8)

    for ped in pairs(robberyPeds) do
        if isElement(ped) and getElementData(ped, "storeRobbery:npc") then
            local x, y, z = getElementPosition(ped)
            local dist = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
            if dist <= startDist then
                local npcId = tonumber(getElementData(ped, "storeRobbery:id"))
                if npcId then
                    triggerServerEvent("crpRoboTiendas:start", localPlayer, npcId)
                end
                break
            end
        end
    end
end)

addEvent("crpRoboTiendas:alarm", true)
addEventHandler("crpRoboTiendas:alarm", resourceRoot, function(npcId, on)
    npcId = tonumber(npcId)
    if not npcId then
        return
    end
    if on then
        local ped = findPedById(npcId)
        if ped then
            startAlarm(ped, npcId)
        end
    else
        stopAlarm(npcId)
    end
end)

addEvent("crpRoboTiendas:progress", true)
addEventHandler("crpRoboTiendas:progress", resourceRoot, function(npcId, ms, zoneName)
    robbing = true
    robNpcId = tonumber(npcId)
    robPed = findPedById(robNpcId)
    robZone = type(zoneName) == "string" and zoneName or nil
    robStart = getTickCount()
    robTime = tonumber(ms) or cfg("robMs", 15 * 60 * 1000)
    if not progressRender then
        progressRender = true
        addEventHandler("onClientRender", root, renderRobProgress)
    end
end)

addEvent("crpRoboTiendas:finish", true)
addEventHandler("crpRoboTiendas:finish", resourceRoot, function()
    robbing = false
    if robNpcId then
        stopAlarm(robNpcId)
    end
    robNpcId, robPed, robZone = nil, nil, nil
    if progressRender then
        progressRender = false
        removeEventHandler("onClientRender", root, renderRobProgress)
    end
end)

local function syncLabelRender()
    local any = next(nearbyPeds) ~= nil
    if any and not labelRender then
        labelRender = true
        addEventHandler("onClientRender", root, renderLabels)
    elseif not any and labelRender then
        labelRender = false
        removeEventHandler("onClientRender", root, renderLabels)
    end
end

local function trackPed(ped)
    if isElement(ped) and getElementType(ped) == "ped" and getElementData(ped, "storeRobbery:npc") then
        robberyPeds[ped] = true
        if getElementData(ped, "storeRobbery:robbing") then
            local npcId = tonumber(getElementData(ped, "storeRobbery:id"))
            if npcId and not alarmSounds[npcId] then
                startAlarm(ped, npcId)
            end
        end
    end
end

local function untrackPed(ped)
    local npcId = isElement(ped) and tonumber(getElementData(ped, "storeRobbery:id"))
    robberyPeds[ped] = nil
    nearbyPeds[ped] = nil
    if npcId then
        stopAlarm(npcId)
    end
end

addEventHandler("onClientElementStreamIn", root, function()
    trackPed(source)
end)
addEventHandler("onClientElementStreamOut", root, function()
    untrackPed(source)
end)
addEventHandler("onClientElementDestroy", root, function()
    untrackPed(source)
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if getElementType(source) ~= "ped" then
        return
    end
    if key == "storeRobbery:npc" then
        if getElementData(source, "storeRobbery:npc") then
            trackPed(source)
        else
            untrackPed(source)
        end
    elseif key == "storeRobbery:robbing" then
        local npcId = tonumber(getElementData(source, "storeRobbery:id"))
        if not npcId then
            return
        end
        if getElementData(source, "storeRobbery:robbing") then
            startAlarm(source, npcId)
        else
            stopAlarm(npcId)
        end
    end
end)

for _, ped in ipairs(getElementsByType("ped", root, true)) do
    trackPed(ped)
end

setTimer(function()
    local px, py, pz = getElementPosition(localPlayer)
    local maxD = cfg("labelDist", 25)
    for ped in pairs(robberyPeds) do
        if not isElement(ped) then
            robberyPeds[ped] = nil
            nearbyPeds[ped] = nil
        else
            local x, y, z = getElementPosition(ped)
            nearbyPeds[ped] = getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= maxD or nil
            local npcId = tonumber(getElementData(ped, "storeRobbery:id"))
            local snd = npcId and alarmSounds[npcId]
            if isElement(snd) then
                setSoundPosition(snd, x, y, z)
            end
        end
    end
    syncLabelRender()
end, 500, 0)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if labelRender then
        removeEventHandler("onClientRender", root, renderLabels)
    end
    if progressRender then
        removeEventHandler("onClientRender", root, renderRobProgress)
    end
    for id in pairs(alarmSounds) do
        stopAlarm(id)
    end
end)

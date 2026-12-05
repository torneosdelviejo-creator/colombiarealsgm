--[[ Drone 501: HUD cámara + altura. N recoger, X hover. ]]

local DRONE_MODEL = 501
local active = false
local originX, originY, originZ = 0, 0, 0
local maxRange = 200
local startedAt = 0
local guideUntil = 0
local screenW, screenH = guiGetScreenSize()

addEventHandler("onClientResourceStart", resourceRoot, function()
    local txd = engineLoadTXD(PdDroneFile("models/drone.txd"))
    if txd then engineImportTXD(txd, DRONE_MODEL) end
    local dff = engineLoadDFF(PdDroneFile("models/drone.dff"), DRONE_MODEL)
    if dff then engineReplaceModel(dff, DRONE_MODEL) end
end)

local function myDrone()
    local veh = getPedOccupiedVehicle(localPlayer)
    if isElement(veh) and getElementData(veh, "drone") then
        return veh
    end
    return nil
end

local function groundAltitude(x, y, z)
    local gz = getGroundPosition(x, y, z + 1.5)
    if type(gz) ~= "number" then
        return 0
    end
    return math.max(0, z - gz)
end

local droneRenderOn = false

local function dronePreRender()
    if not active then
        return
    end
    local veh = myDrone()
    if not isElement(veh) then
        return
    end

    if setHeliBladeCollisionsEnabled then
        pcall(setHeliBladeCollisionsEnabled, veh, false)
    end

    local px, py, pz = getElementPosition(veh)
    if getDistanceBetweenPoints3D(px, py, pz, originX, originY, originZ) > maxRange then
        triggerServerEvent("drone:outOfRange", localPlayer)
        active = false
        attachDroneRender(false)
    end
end

local function droneRender()
    if not active then
        return
    end
    local veh = myDrone()
    local vx, vy, vz = getElementPosition(localPlayer)
    if isElement(veh) then
        vx, vy, vz = getElementPosition(veh)
    end

    local hp, hpPct = 1000, 1
    local hits = 0
    local hover = false
    if isElement(veh) then
        hp = getElementHealth(veh) or 1000
        hpPct = math.max(0, math.min(1, (hp - 250) / 750))
        hits = tonumber(getElementData(veh, "drone:hits")) or 0
        hover = isElementFrozen(veh)
    end
    local battery = math.max(0, 1 - ((getTickCount() - startedAt) / 240000))
    local signal = math.max(0, 1 - getDistanceBetweenPoints3D(vx, vy, vz, originX, originY, originZ) / maxRange)
    local alt = groundAltitude(vx, vy, vz)

    dxDrawRectangle(0, 0, screenW, screenH, tocolor(18, 36, 16, 28), false)
    for i = 0, screenH, 3 do
        dxDrawRectangle(0, i, screenW, 1, tocolor(0, 0, 0, 42), false)
    end

    local m = 18
    dxDrawRectangle(0, 0, screenW, m, tocolor(8, 10, 12, 210), false)
    dxDrawRectangle(0, screenH - m, screenW, m, tocolor(8, 10, 12, 210), false)
    dxDrawRectangle(0, 0, m, screenH, tocolor(8, 10, 12, 210), false)
    dxDrawRectangle(screenW - m, 0, m, screenH, tocolor(8, 10, 12, 210), false)

    local c = tocolor(70, 220, 90, 220)
    dxDrawRectangle(m, m, 42, 3, c, false)
    dxDrawRectangle(m, m, 3, 42, c, false)
    dxDrawRectangle(screenW - m - 42, m, 42, 3, c, false)
    dxDrawRectangle(screenW - m - 3, m, 3, 42, c, false)
    dxDrawRectangle(m, screenH - m - 3, 42, 3, c, false)
    dxDrawRectangle(m, screenH - m - 42, 3, 42, c, false)
    dxDrawRectangle(screenW - m - 42, screenH - m - 3, 42, 3, c, false)
    dxDrawRectangle(screenW - m - 3, screenH - m - 42, 3, 42, c, false)

    dxDrawText("CAM DRONE", m + 12, m + 8, 300, 28, tocolor(90, 255, 110, 230), 1.15, "default-bold", "left", "top", false, false, false, false, false)
    local rec = (math.floor(getTickCount() / 500) % 2 == 0) and "● REC" or "○ REC"
    dxDrawText(rec, screenW - 140, m + 8, screenW - m - 8, 28, tocolor(255, 60, 60, 230), 1.05, "default-bold", "right", "top", false, false, false, false, false)

    local function bar(bx, by, bw, bh, pct, label, col)
        dxDrawRectangle(bx, by, bw, bh, tocolor(20, 22, 24, 200), false)
        dxDrawRectangle(bx + 2, by + 2, math.floor((bw - 4) * math.max(0, math.min(1, pct))), bh - 4, col, false)
        dxDrawText(label, bx, by - 14, bx + bw, by, tocolor(210, 210, 210, 220), 0.85, "default-bold", "left", "bottom", false, false, false, false, false)
    end
    bar(m + 12, screenH - 52, 140, 10, signal, "SEÑAL", tocolor(70, 200, 90, 230))
    bar(m + 170, screenH - 52, 140, 10, battery, "BATERÍA", tocolor(230, 200, 60, 230))
    bar(m + 328, screenH - 52, 140, 10, hpPct, "CASCO", tocolor(220, 70, 70, 230))
    dxDrawText(string.format("ALT %.1fm  ·  PISO", alt), screenW - 220, screenH - 54, screenW - m - 8, screenH - 28, tocolor(200, 255, 200, 220), 0.95, "default-bold", "right", "center", false, false, false, false, false)

    local cx, cy = screenW / 2, screenH / 2
    dxDrawRectangle(cx - 10, cy - 1, 7, 2, c, false)
    dxDrawRectangle(cx + 3, cy - 1, 7, 2, c, false)
    dxDrawRectangle(cx - 1, cy - 10, 2, 7, c, false)
    dxDrawRectangle(cx - 1, cy + 3, 2, 7, c, false)

    local showGuide = getTickCount() < guideUntil
    local gw, gh = 320, showGuide and 168 or 36
    local gx, gy = screenW - gw - 36, (screenH - gh) / 2
    dxDrawRectangle(gx, gy, gw, gh, tocolor(6, 10, 8, 210), false)
    dxDrawRectangle(gx, gy, 4, gh, c, false)
    if showGuide then
        dxDrawText("GUÍA DE VUELO", gx + 16, gy + 10, gx + gw - 12, gy + 32, tocolor(90, 255, 110, 240), 1.05, "default-bold", "left", "top", false, false, false, false, false)
        dxDrawText("W / S     adelante / atrás\nA / D     girar\nEspacio / Ctrl     subir / bajar\nX hover · N recoger\n2 disparos lo derriban", gx + 16, gy + 36, gx + gw - 12, gy + gh - 8, tocolor(230, 230, 230, 230), 1.0, "default", "left", "top", false, false, false, false, false)
    else
        local hoverTxt = hover and "HOVER ON" or "W/S volar   N recoger"
        dxDrawText(hoverTxt .. "   " .. tostring(hits) .. "/2", gx + 16, gy, gx + gw - 12, gy + gh, tocolor(210, 210, 210, 220), 0.95, "default-bold", "left", "center", false, false, false, false, false)
    end
end

function attachDroneRender(on)
    if on then
        if not droneRenderOn then
            addEventHandler("onClientPreRender", root, dronePreRender)
            addEventHandler("onClientRender", root, droneRender)
            droneRenderOn = true
        end
    elseif droneRenderOn then
        removeEventHandler("onClientPreRender", root, dronePreRender)
        removeEventHandler("onClientRender", root, droneRender)
        droneRenderOn = false
    end
end

addEvent("drone:start", true)
addEventHandler("drone:start", root, function(x, y, z, range)
    active = true
    originX, originY, originZ = tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0
    maxRange = tonumber(range) or 200
    startedAt = getTickCount()
    guideUntil = startedAt + 9000
    setPedWeaponSlot(localPlayer, 0)
    toggleControl("enter_exit", false)
    setCameraTarget(localPlayer)
    attachDroneRender(true)
end)

addEvent("drone:stop", true)
addEventHandler("drone:stop", root, function()
    active = false
    toggleControl("enter_exit", true)
    setCameraTarget(localPlayer)
    attachDroneRender(false)
end)

bindKey("n", "down", function()
    if not active then return end
    triggerServerEvent("drone:requestStop", localPlayer)
end)

bindKey("x", "down", function()
    if not active then return end
    local veh = myDrone()
    if not isElement(veh) then return end
    setElementFrozen(veh, not isElementFrozen(veh))
end)

addEventHandler("onClientPlayerWeaponSwitch", localPlayer, function()
    if active then setPedWeaponSlot(localPlayer, 0) end
end)

addEventHandler("onClientPlayerDamage", localPlayer, function(attacker, weapon)
    if not active then return end
    if weapon == 50 then
        cancelEvent()
        return
    end
    if myDrone() then
        cancelEvent()
    end
end)

addEventHandler("onClientVehicleDamage", root, function(attacker, weapon)
    if not getElementData(source, "drone") then return end
    if attacker == localPlayer and weapon and weapon >= 22 then
        triggerServerEvent("drone:shot", localPlayer, source)
    end
end)

addEventHandler("onClientPlayerWeaponFire", root, function(weapon, _, _, hitX, hitY, hitZ, hitElement)
    if weapon < 22 then return end
    if isElement(hitElement) and getElementData(hitElement, "drone") then
        triggerServerEvent("drone:shot", localPlayer, hitElement)
        return
    end
    for _, v in ipairs(getElementsByType("vehicle", root, true)) do
        if getElementData(v, "drone") then
            local dx, dy, dz = getElementPosition(v)
            if getDistanceBetweenPoints3D(hitX, hitY, hitZ, dx, dy, dz) < 2.6 then
                triggerServerEvent("drone:shot", localPlayer, v)
                break
            end
        end
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    attachDroneRender(false)
    toggleControl("enter_exit", true)
    engineRestoreModel(DRONE_MODEL)
end)

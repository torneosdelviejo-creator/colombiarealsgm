local localPlayer = getLocalPlayer()
local JOB_VEHICLE_MODEL = 448 -- Pizzaboy (mismo que meta #vehicles)

local function isRepartidorVehicle(veh)
    if not isElement(veh) or getElementType(veh) ~= "vehicle" then
        return false
    end
    if getElementData(veh, "repartidor:jobVehicle") == true then
        return true
    end
    return getElementModel(veh) == JOB_VEHICLE_MODEL
end

local position = nil
local marker = nil
local blip = nil
local screenX, screenY = guiGetScreenSize()

local fontBold = dxCreateFont("fonts/bold.ttf", 14) or "default-bold"
local fontMedium = dxCreateFont("fonts/medium.ttf", 10) or "default"
local fontSemibold = dxCreateFont("fonts/semibold.ttf", 11) or "default-bold"
local fontPrompt = dxCreateFont("fonts/semibold.ttf", 12) or "default-bold"

local isJobActive = false
local completedPeds = 0
local totalPeds = 0
local recaudado = 0
local isDelivering = false
local deliveryStart = nil
local deliveryPed = nil
local pizzaObject = nil
local isWaitingToExit = false

local jobNpc = nil
local deliveryPeds = {}
local repartidorRenderAttached = false

local gpsSegs = { x = {}, y = {}, z = {} }
local gpsN = 0
local gpsTimer = nil
local GPS_REBUILD_MS = 420
local GPS_COL = tocolor(255, 196, 40, 215)
local GPS_COL_END = tocolor(255, 90, 55, 200)
local PROMPT_DIST = 22
local COL_PROMPT_BG = tocolor(10, 12, 18, 200)
local COL_PROMPT_ACCENT = tocolor(255, 180, 40, 255)
local COL_KEY_BG = tocolor(255, 196, 40, 255)
local COL_KEY_TEXT = tocolor(20, 20, 20, 255)
local COL_PROMPT_TEXT = tocolor(255, 255, 255, 255)

local hudRecText = "Recaudado: $0"
local hudProgText = "0/0"
local lastRecaudado, lastCompleted, lastTotal = -1, -1, -1

function formatNumber(amount)
    local formatted = tostring(amount or 0)
    while true do
        local k
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then
            break
        end
    end
    return formatted
end

local function distTo(el)
    if not isElement(el) then return 9999 end
    local px, py, pz = getElementPosition(localPlayer)
    local x, y, z = getElementPosition(el)
    return getDistanceBetweenPoints3D(px, py, pz, x, y, z)
end

local function setRadarGps(x, y, z)
    local res = getResourceFromName("sistema-radarT")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    pcall(function()
        exports["sistema-radarT"]:createGPSRoute(localPlayer, x, y, z or 0)
    end)
end

local function clearRadarGps()
    local res = getResourceFromName("sistema-radarT")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    pcall(function()
        exports["sistema-radarT"]:clearRadarRoute()
    end)
end

local function rebuildGpsSegs()
    gpsN = 0
    if not position or not isPedInVehicle(localPlayer) then
        return
    end
    local veh = getPedOccupiedVehicle(localPlayer)
    if not isRepartidorVehicle(veh) then
        return
    end
    local vx, vy, vz = getElementPosition(veh)
    local dist = getDistanceBetweenPoints2D(vx, vy, position.x, position.y)
    if dist < 5 then
        return
    end
    local n = dist < 40 and 5 or (dist < 120 and 7 or 8)
    local sx, sy, sz = gpsSegs.x, gpsSegs.y, gpsSegs.z
    local probeZ = vz + 10
    for i = 1, n do
        local t = i / n
        local x = vx + (position.x - vx) * t
        local y = vy + (position.y - vy) * t
        local gz = getGroundPosition(x, y, probeZ)
        if type(gz) ~= "number" or gz < -50 then
            gz = vz + (position.z - vz) * t
        end
        sx[i] = x
        sy[i] = y
        sz[i] = gz + 0.22
    end
    gpsN = n
end

local function syncGpsTimer()
    local need = isJobActive and isPedInVehicle(localPlayer)
    if need then
        if not isTimer(gpsTimer) then
            rebuildGpsSegs()
            gpsTimer = setTimer(rebuildGpsSegs, GPS_REBUILD_MS, 0)
        end
    elseif isTimer(gpsTimer) then
        killTimer(gpsTimer)
        gpsTimer = nil
        gpsN = 0
    end
end

local function drawGpsLine()
    if gpsN < 1 then
        return
    end
    local veh = getPedOccupiedVehicle(localPlayer)
    if not veh then
        return
    end
    local vx, vy, vz = getElementPosition(veh)
    local sx, sy, sz = gpsSegs.x, gpsSegs.y, gpsSegs.z
    -- Arranque en la moto cada frame: la línea no salta al girar.
    dxDrawLine3D(vx, vy, vz + 0.32, sx[1], sy[1], sz[1], GPS_COL, 4.5)
    for i = 1, gpsN - 1 do
        dxDrawLine3D(sx[i], sy[i], sz[i], sx[i + 1], sy[i + 1], sz[i + 1], GPS_COL, 4.5)
    end
    local i = gpsN
    dxDrawLine3D(sx[i], sy[i], sz[i], sx[i], sy[i], sz[i] + 1.35, GPS_COL_END, 2.6)
end

local function drawWorldPrompt(x, y, z, dist, title)
    if dist > PROMPT_DIST then
        return
    end
    local sx, sy = getScreenFromWorldPosition(x, y, z, 0.12, false)
    if not sx then
        return
    end
    local scale = dist < 8 and 1 or math.max(0.7, 1 - (dist - 8) / 28)

    local w = 268 * scale
    local h = 36 * scale
    local px, py = sx - w / 2, sy - h / 2
    dxDrawRectangle(px, py, w, h, COL_PROMPT_BG)
    dxDrawRectangle(px, py, 3, h, COL_PROMPT_ACCENT)

    local keyW = 42 * scale
    local keyH = 18 * scale
    local kx = px + 10 * scale
    local ky = py + (h - keyH) / 2
    dxDrawRectangle(kx, ky, keyW, keyH, COL_KEY_BG)
    dxDrawText("ALT", kx, ky, kx + keyW, ky + keyH,
        COL_KEY_TEXT, 1, fontBold, "center", "center")

    dxDrawText(title,
        kx + keyW + 8 * scale, py, px + w - 10 * scale, py + h,
        COL_PROMPT_TEXT, 1, fontPrompt, "left", "center")
end

local function drawWorldPrompts()
    if isPedInVehicle(localPlayer) then
        return
    end
    local px, py, pz = getElementPosition(localPlayer)

    if isElement(jobNpc) then
        local x, y, z = getElementPosition(jobNpc)
        local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
        if d <= PROMPT_DIST then
            drawWorldPrompt(x, y, z + 1.15, d, "Interactuar · ALT + click")
        end
    end

    for ped in pairs(deliveryPeds) do
        if isElement(ped) then
            local x, y, z = getElementPosition(ped)
            local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
            if d <= 30 then
                drawWorldPrompt(x, y, z + 1.15, d, "Interactuar · ALT + click")
            end
        else
            deliveryPeds[ped] = nil
        end
    end
end

function drawRepartidorUI()
    local now = getTickCount()

    if isJobActive and totalPeds > 0 then
        local hudW = 260
        local hudH = 105
        local hudX = screenX - hudW - 40
        local hudY = screenY / 2 - hudH / 2

        dxDrawImage(hudX, hudY, hudW, hudH, "rect.png", 0, 0, 0, tocolor(255, 255, 255, 255))

        dxDrawText("Completa el trabajo", hudX + 15, hudY + 12, hudX + hudW - 15, hudY + 30, tocolor(255, 255, 255, 255), 1.0, fontSemibold, "left", "top")
        dxDrawText("Sigue el GPS de la moto", hudX + 15, hudY + 28, hudX + hudW - 15, hudY + 45, tocolor(200, 200, 200, 255), 1.0, fontMedium, "left", "top")

        local pct = completedPeds / totalPeds
        if pct < 0 then pct = 0 elseif pct > 1 then pct = 1 end

        local barW = hudW - 30
        local barH = 8
        local barX = hudX + 15
        local barY = hudY + 52

        dxDrawRectangle(barX, barY, barW, barH, tocolor(30, 30, 30, 255))
        dxDrawRectangle(barX, barY, barW * pct, barH, tocolor(220, 30, 30, 255))

        if recaudado ~= lastRecaudado then
            lastRecaudado = recaudado
            hudRecText = "Recaudado: $" .. formatNumber(recaudado)
        end
        if completedPeds ~= lastCompleted or totalPeds ~= lastTotal then
            lastCompleted = completedPeds
            lastTotal = totalPeds
            hudProgText = completedPeds .. "/" .. totalPeds
        end
        dxDrawText(hudRecText, hudX + 15, hudY + 72, hudX + 200, hudY + 95, tocolor(100, 255, 100, 255), 1.0, fontSemibold, "left", "top")
        dxDrawText(hudProgText, hudX + hudW - 60, hudY + 72, hudX + hudW - 15, hudY + 95, tocolor(255, 255, 255, 255), 1.0, fontBold, "right", "top")
    end

    if isDelivering and deliveryStart then
        local elapsed = now - deliveryStart
        local pct = elapsed / 5000
        if pct < 0 then pct = 0 elseif pct > 1 then pct = 1 end

        local barW = 300
        local barH = 26
        local barX = (screenX - barW) / 2
        local barY = screenY - 180

        dxDrawRectangle(barX, barY, barW, barH, tocolor(15, 15, 15, 220))
        dxDrawRectangle(barX - 1, barY - 1, barW + 2, 1, tocolor(50, 50, 50, 150))
        dxDrawRectangle(barX - 1, barY + barH, barW + 2, 1, tocolor(50, 50, 50, 150))
        dxDrawRectangle(barX - 1, barY, 1, barH, tocolor(50, 50, 50, 150))
        dxDrawRectangle(barX + barW, barY, 1, barH, tocolor(50, 50, 50, 150))

        dxDrawRectangle(barX + 2, barY + 2, (barW - 4) * pct, barH - 4, tocolor(220, 30, 30, 255))

        local percentText = math.floor(pct * 100) .. "%"
        dxDrawText("Entregando pizza... " .. percentText, barX, barY, barX + barW, barY + barH, tocolor(255, 255, 255, 255), 1.0, fontSemibold, "center", "center")
    end
end

local function nearbyJobNpc()
    return isElement(jobNpc) and distTo(jobNpc) <= PROMPT_DIST
end

function syncRepartidorRender()
    local need = isJobActive or isDelivering or next(deliveryPeds) ~= nil or nearbyJobNpc()
    if need and not repartidorRenderAttached then
        addEventHandler("onClientRender", root, renderRepartidor)
        repartidorRenderAttached = true
    elseif not need and repartidorRenderAttached then
        removeEventHandler("onClientRender", root, renderRepartidor)
        repartidorRenderAttached = false
    end
end

function renderRepartidor()
    drawRepartidorUI()
    if gpsN > 0 then
        drawGpsLine()
    else
        drawWorldPrompts()
    end
end

function hide()
    if isElement(marker) then
        destroyElement(marker)
    end
    marker = nil
    if isElement(blip) then
        destroyElement(blip)
    end
    blip = nil
    gpsN = 0
    syncGpsTimer()
end

function show()
    hide()
    if position then
        marker = createMarker(position.x, position.y, position.z - 1, "checkpoint", 3, position.stop and 0 or 255, 255, 0, 120)
        if marker then
            blip = createBlipAttachedTo(marker, 0, 2, position.stop and 0 or 255, 255, 0, 255)
        end
        setRadarGps(position.x, position.y, position.z)
        syncGpsTimer()
    end
end

addEventHandler("onClientMarkerHit", root, function(element, matching)
    if source ~= marker then
        return
    end
    if not matching then
        return
    end
    if element ~= localPlayer then
        return
    end

    local vehicle = getPedOccupiedVehicle(localPlayer)
    if not vehicle or not isRepartidorVehicle(vehicle) then
        return
    end

    if position.stop then
        exports.gui:hint("Tu trabajo: Repartidor", "Bajate de la moto y entrega la pizza al cliente (ALT + click).", 1)
        isWaitingToExit = true
        if isElement(marker) then
            destroyElement(marker)
        end
        marker = nil
        if isElement(blip) then
            destroyElement(blip)
        end
        blip = nil
        triggerServerEvent("repartidor:ensurePed", localPlayer)
    else
        triggerServerEvent(getResourceName(resource)..":complete", localPlayer)
    end
end)

addEventHandler("onClientPlayerVehicleExit", localPlayer, function(vehicle, seat)
    if seat == 0 and isJobActive and isRepartidorVehicle(vehicle) then
        if isWaitingToExit or (position and position.stop) then
            isWaitingToExit = false
            givePizzaBox()
            triggerServerEvent("repartidor:ensurePed", localPlayer)
        end
        gpsN = 0
        syncGpsTimer()
        syncRepartidorRender()
    end
end)

addEventHandler("onClientPlayerVehicleEnter", localPlayer, function(vehicle, seat)
    if seat == 0 and isJobActive and isRepartidorVehicle(vehicle) then
        removePizzaBox()
        if position then
            setRadarGps(position.x, position.y, position.z)
        end
        syncGpsTimer()
        syncRepartidorRender()
    end
end)

function givePizzaBox()
    if isElement(pizzaObject) then
        destroyElement(pizzaObject)
    end
    local px, py, pz = getElementPosition(localPlayer)
    pizzaObject = createObject(1582, px, py, pz)
    setElementCollisionsEnabled(pizzaObject, false)
    attachElements(pizzaObject, localPlayer, 0, 0.55, 0.25, 0, 0, 0)
    setPedAnimation(localPlayer, "CARRY", "crry_prtial", 0, true, true, false, true)
end

function removePizzaBox()
    if isElement(pizzaObject) then
        destroyElement(pizzaObject)
    end
    pizzaObject = nil
    setPedAnimation(localPlayer)
    setElementFrozen(localPlayer, false)
    toggleAllControls(true, true, false)
end

addEvent(getResourceName(resource)..":set", true)
addEventHandler(getResourceName(resource)..":set", localPlayer, function(x, y, z, stop, completed, total, earnings)
    if x and y and z then
        position = {
            x = x,
            y = y,
            z = z,
            stop = stop
        }
        completedPeds = completed or 0
        totalPeds = total or 0
        recaudado = earnings or 0
        isJobActive = true
        show()
        if stop then
            triggerServerEvent("repartidor:ensurePed", localPlayer)
        end
        syncRepartidorRender()
    else
        position = nil
        completedPeds = 0
        totalPeds = 0
        recaudado = 0
        isJobActive = false
        hide()
        clearRadarGps()
        removePizzaBox()
        syncRepartidorRender()
    end
end)

addEvent(getResourceName(resource)..":show", true)
addEventHandler(getResourceName(resource)..":show", localPlayer, show)

addEvent(getResourceName(resource)..":removePizza", true)
addEventHandler(getResourceName(resource)..":removePizza", root, function()
    removePizzaBox()
end)

addEvent("repartidor:startDelivery", true)
addEventHandler("repartidor:startDelivery", root, function(ped)
    if isDelivering then return end
    isDelivering = true
    syncRepartidorRender()
    deliveryStart = getTickCount()
    deliveryPed = ped

    setElementFrozen(localPlayer, true)
    toggleAllControls(false, true, false)
    setPedAnimation(localPlayer, "DEALER", "DEALER_DEAL", 5000, false, false, false, false)
    if isElement(ped) then
        setPedAnimation(ped, "DEALER", "shop_pay", 5000, false, false, false, false)
    end

    setTimer(function()
        if isElement(localPlayer) then
            setElementFrozen(localPlayer, false)
            toggleAllControls(true, true, false)
            setPedAnimation(localPlayer)
        end
        isDelivering = false
        deliveryStart = nil
        deliveryPed = nil
        triggerServerEvent("repartidor:completeDelivery", localPlayer, ped)
        syncRepartidorRender()
    end, 5000, 1)
end)

addEventHandler("onClientVehicleEnter", root, function(player, seat)
    if player ~= localPlayer then
        return
    end
    if seat ~= 0 then
        return
    end
    if not isJobActive then
        return
    end
    local veh = source
    if not isRepartidorVehicle(veh) then
        return
    end
    setTimer(function()
        if not isElement(localPlayer) or not isJobActive then
            return
        end
        local current = getPedOccupiedVehicle(localPlayer)
        if not isRepartidorVehicle(current) then
            return
        end
        triggerServerEvent(":ready", localPlayer)
    end, 700, 1)
end)

function registerTargetProfiles(startedResource)
    local resName = startedResource and getResourceName(startedResource)
    if not startedResource or resName == getResourceName(resource) or resName == "cr_target" then
        if exports.cr_target then
            exports.cr_target:registerTargetProfile("repartidor_job", {
                label = "Encargado de Pizzas",
                subtitle = "Consigue o deja el trabajo de repartidor",
                headerIcon = "icon_info",
                maxDistance = 4.0,
                options = {
                    { id = "conseguir_trabajo", label = "Conseguir trabajo", description = "Empezar a trabajar de repartidor", icon = "invitacion" },
                    { id = "dejar_trabajo", label = "Dejar trabajo", description = "Renunciar al trabajo", icon = "icon_close_action", danger = true },
                    { id = "cerrar", label = "Cerrar", description = "Cerrar menu", icon = "icon_close_action", danger = true }
                }
            })

            exports.cr_target:registerTargetProfile("repartidor_ped", {
                label = "Cliente",
                subtitle = "Entregale su pizza calentita",
                headerIcon = "icon_info",
                maxDistance = 4.0,
                options = {
                    { id = "entregar_pizza", label = "Entregar pizza", description = "Entregar el pedido de pizza", icon = "dni" },
                    { id = "cerrar", label = "Cerrar", description = "Cerrar menu", icon = "icon_close_action", danger = true }
                }
            })
        end
    end
end
addEventHandler("onClientResourceStart", root, registerTargetProfiles)

local function registerDeliveryPed(ped)
    if not isElement(ped) then
        return
    end
    deliveryPeds[ped] = true
    setElementFrozen(ped, true)
    syncRepartidorRender()
end

addEvent("repartidor:registerPed", true)
addEventHandler("repartidor:registerPed", localPlayer, function(ped)
    registerDeliveryPed(ped)
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if getElementType(source) ~= "ped" then
        return
    end
    if dataName == "repartidor:jobNpc" then
        if getElementData(source, "repartidor:jobNpc") then
            jobNpc = source
        elseif jobNpc == source then
            jobNpc = nil
        end
        syncRepartidorRender()
    elseif dataName == "deliveryPed" then
        if getElementData(source, "deliveryPed") then
            registerDeliveryPed(source)
        else
            deliveryPeds[source] = nil
            syncRepartidorRender()
        end
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) ~= "ped" then
        return
    end
    if getElementData(source, "repartidor:jobNpc") then
        jobNpc = source
        setElementFrozen(source, true)
        syncRepartidorRender()
    elseif getElementData(source, "deliveryPed") then
        registerDeliveryPed(source)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    if jobNpc == source then
        jobNpc = nil
        syncRepartidorRender()
    end
    if deliveryPeds[source] then
        deliveryPeds[source] = nil
        syncRepartidorRender()
    end
end)

local function scanExistingPeds()
    for _, ped in ipairs(getElementsByType("ped", root, true)) do
        if getElementData(ped, "repartidor:jobNpc") then
            jobNpc = ped
        elseif getElementData(ped, "deliveryPed") then
            deliveryPeds[ped] = true
        end
    end
    syncRepartidorRender()
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    scanExistingPeds()
    setTimer(function()
        syncRepartidorRender()
    end, 600, 0)
    setTimer(function()
        if not isJobActive or not position or not position.stop then
            return
        end
        local hasPed = false
        for ped in pairs(deliveryPeds) do
            if isElement(ped) then
                hasPed = true
                break
            end
        end
        if not hasPed then
            triggerServerEvent("repartidor:ensurePed", localPlayer)
        end
    end, 2000, 0)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    clearRadarGps()
    if isTimer(gpsTimer) then
        killTimer(gpsTimer)
        gpsTimer = nil
    end
    if repartidorRenderAttached then
        removeEventHandler("onClientRender", root, renderRepartidor)
        repartidorRenderAttached = false
    end
end)

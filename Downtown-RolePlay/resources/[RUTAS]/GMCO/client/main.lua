--[[
    GMCO - Cliente de rutas
    IPB ~0 en idle: sin onClientRender permanente; timer aéreo solo con CP aéreo activo.
]]

local RES = getResourceName(resource)
local localPlayer = getLocalPlayer()
local screenX, screenY = guiGetScreenSize()

local position = nil
local marker, blip, blip2 = nil, nil, nil
local waitUntil = false
local aerialTimer = nil
local jobDelay = 5
local aerialRadius = 300
local currentJobId = nil

local renderAttached = false
local updateRenderState

local function needsRender()
    return waitUntil and waitUntil ~= false
end

local function drawWaitingText()
    local text = "Espera..."
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if vehicle then
        if getElementHealth(vehicle) <= 350 then
            text = "Repara tu vehículo"
        elseif waitUntil and waitUntil ~= 0 then
            local diff = waitUntil - getTickCount()
            if diff >= 0 then
                text = ("Por favor, espera %.1f segundos"):format(diff / 1000)
            else
                triggerServerEvent(RES .. ":complete", localPlayer)
                waitUntil = 0
                updateRenderState()
                return
            end
        end
    end
    dxDrawText(text, 4, 4, screenX, screenY, tocolor(0, 0, 0, 255), 1, "pricedown", "center", "center")
    dxDrawText(text, 0, 0, screenX, screenY, tocolor(255, 255, 255, 255), 1, "pricedown", "center", "center")
end

updateRenderState = function()
    local need = needsRender()
    if need and not renderAttached then
        addEventHandler("onClientRender", root, drawWaitingText)
        renderAttached = true
    elseif not need and renderAttached then
        removeEventHandler("onClientRender", root, drawWaitingText)
        renderAttached = false
    end
end

local function stopAerialTimer()
    if aerialTimer and isTimer(aerialTimer) then
        killTimer(aerialTimer)
    end
    aerialTimer = nil
end

local function hide()
    stopAerialTimer()
    if isElement(blip) then destroyElement(blip) end
    blip = nil
    if isElement(blip2) then destroyElement(blip2) end
    blip2 = nil
    if isElement(marker) then destroyElement(marker) end
    marker = nil
    waitUntil = false
    updateRenderState()
end

local function startAerialTimer()
    stopAerialTimer()
    if not position or not position.aerial then return end
    -- Timer ligero solo mientras hay CP aéreo (no render)
    aerialTimer = setTimer(function()
        if not position or not position.aerial then
            stopAerialTimer()
            return
        end
        local vehicle = getPedOccupiedVehicle(localPlayer)
        if not vehicle then return end
        local vx, vy, vz = getElementPosition(vehicle)
        local dist = getDistanceBetweenPoints3D(position.x, position.y, position.z, vx, vy, vz)
        if dist <= aerialRadius then
            stopAerialTimer()
            triggerServerEvent(RES .. ":complete", localPlayer)
        end
    end, 200, 0)
end

local function show()
    hide()
    if not position then return end

    local mz = position.aerial and 3 or (position.z - 1)
    local r, g, b = 255, 255, 0
    if position.stop then r, g, b = 0, 255, 0 end
    if position.aerial then r, g, b = 80, 220, 120 end

    marker = createMarker(position.x, position.y, mz, "checkpoint", position.aerial and 8 or 6, r, g, b, position.aerial and 170 or 63)
    if marker then
        blip = createBlipAttachedTo(marker, 0, 2, r, g, b, 255)
    end
    if position.nx and position.ny and position.nz then
        blip2 = createBlip(position.nx, position.ny, position.nz, 0, 1, 255, 235, 60, 255)
    end
    if position.aerial then
        startAerialTimer()
    end
end

addEvent(RES .. ":job", true)
addEventHandler(RES .. ":job", localPlayer, function(jobId, delay, radius)
    currentJobId = jobId
    jobDelay = tonumber(delay) or 0
    aerialRadius = tonumber(radius) or 300
end)

addEvent(RES .. ":show", true)
addEventHandler(RES .. ":show", localPlayer, show)

addEvent(RES .. ":set", true)
addEventHandler(RES .. ":set", localPlayer, function(x, y, z, stop, aerial, nx, ny, nz, nstop)
    if x and y and z then
        position = {
            x = x, y = y, z = z,
            stop = stop, aerial = aerial,
            nx = nx, ny = ny, nz = nz, nstop = nstop
        }
        show()
    else
        position = nil
        hide()
    end
end)

addEventHandler("onClientPlayerVehicleExit", localPlayer, hide)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent(RES .. ":ready", localPlayer)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    hide()
end)

addEventHandler("onClientMarkerHit", resourceRoot, function(element, matching)
    if not matching or element ~= localPlayer then return end
    if isElement(source) and getElementData(source, "gmco:info") then return end
    if not getElementData(localPlayer, "conductorBus")
        and not getElementData(localPlayer, "conductorLancha")
        and not getElementData(localPlayer, "conductorMoto52") then
        return
    end
    if not position then return end
    if position.aerial then return end

    if position.stop and jobDelay and jobDelay > 0 then
        if not waitUntil then
            waitUntil = getTickCount() + jobDelay * 1000
            updateRenderState()
        end
    else
        triggerServerEvent(RES .. ":complete", localPlayer)
    end
end)

addEventHandler("onClientMarkerLeave", resourceRoot, function(element, matching)
    if not matching or element ~= localPlayer then return end
    if isElement(source) and getElementData(source, "gmco:info") then return end
    if waitUntil then
        waitUntil = false
        updateRenderState()
    end
end)

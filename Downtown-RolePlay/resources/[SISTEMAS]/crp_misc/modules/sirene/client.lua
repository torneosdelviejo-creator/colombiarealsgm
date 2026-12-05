local UI = {
    bg = tocolor(255, 255, 255, 38),
    border = tocolor(255, 255, 255, 110),
    text = tocolor(255, 255, 255, 230),
    iconOn = tocolor(255, 255, 255, 255),
    iconOff = tocolor(255, 255, 255, 130),
    iconHover = tocolor(255, 255, 255, 200),
    active = tocolor(180, 220, 255, 255),
}

local allowedModels = {
    [427] = true,
    [479] = true,
    [490] = true,
    [491] = true,
    [523] = true,
    [528] = true,
    [596] = true,
    [597] = true,
    [598] = true,
    [599] = true,
    [601] = true,
    [416] = true,
    [419] = true,
    [407] = true,
    [544] = true,
    [604] = true,
}

local screen = {guiGetScreenSize()}
local font = dxCreateFont("files/Roboto.ttf", 11) or "default-small"

local panelVisible = false
local panelDragging = false
local panelOffset = {0, 0}
local clickCooldown = false
local factionAllowed = false
local factionLabel = "SERVICIO"

local panelSize = {172, 46}
local panelPos = {math.max(20, screen[1] - panelSize[1] - 30), math.max(20, screen[2] - panelSize[2] - 100)}
local moveHandle = {x = 4, y = 4, w = 12, h = 12}
local btnSize = 22
local btnGap = 24
local btnStartX = 8
local btnY = 22

local sirenSounds = {
    slot1 = {},
    slot2 = {},
    slot3 = {},
    horn = {},
}

local buttons = {
    {id = "lights", image = "files/siren.png"},
    {id = "mute", image = "files/soundoff.png"},
    {id = "sound1", image = "files/sound.png"},
    {id = "sound2", image = "files/sound.png"},
    {id = "sound3", image = "files/sound.png"},
    {id = "horn", image = "files/horn.png"},
}

function getButtonRect(index, px, py)
    local x = px + btnStartX + (index - 1) * btnGap
    return x, py + btnY, btnSize, btnSize
end

function getMoveHandleRect(px, py)
    return px + moveHandle.x, py + moveHandle.y, moveHandle.w, moveHandle.h
end

function isInAllowedVehicle()
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if not vehicle then
        return false
    end
    if getPedOccupiedVehicleSeat(localPlayer) ~= 0 then
        return false
    end
    return allowedModels[getElementModel(vehicle)] == true
end

function canDrawPanel()
    return panelVisible and factionAllowed and isInAllowedVehicle()
end

function canUseSirenPanel()
    return factionAllowed and isInAllowedVehicle()
end

function isInSlot(x, y, w, h)
    if not isCursorShowing() then
        return false
    end

    local cx, cy = getCursorPosition()
    cx, cy = cx * screen[1], cy * screen[2]
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

function drawPanelBackground(px, py, pw, ph)
    dxDrawRectangle(px, py, pw, ph, UI.bg, true)
    dxDrawRectangle(px, py, pw, 1, UI.border, true)
    dxDrawRectangle(px, py + ph - 1, pw, 1, UI.border, true)
    dxDrawRectangle(px, py, 1, ph, UI.border, true)
    dxDrawRectangle(px + pw - 1, py, 1, ph, UI.border, true)
end

function isSoundActive(vehicle, slot)
    return isElement(sirenSounds[slot][vehicle])
end

local panelRenderActive = false

local function setPanelRender(active)
    if active and not panelRenderActive then
        panelRenderActive = true
        addEventHandler("onClientRender", root, drawPanel)
    elseif not active and panelRenderActive then
        panelRenderActive = false
        removeEventHandler("onClientRender", root, drawPanel)
    end
end

function drawPanel()
    if panelDragging and isCursorShowing() then
        local cx, cy = getCursorPosition()
        if cx then
            panelPos = { cx * screen[1] + panelOffset[1], cy * screen[2] + panelOffset[2] }
        end
    end

    if not canDrawPanel() then
        return
    end

    local vehicle = getPedOccupiedVehicle(localPlayer)
    local px, py = panelPos[1], panelPos[2]
    local pw, ph = panelSize[1], panelSize[2]

    drawPanelBackground(px, py, pw, ph)

    local mx, my, mw, mh = getMoveHandleRect(px, py)
    dxDrawImage(mx, my, mw, mh, "files/move.png", 0, 0, 0, UI.iconOn, true)

    dxDrawText(
        factionLabel,
        px + 20, py + 5, px + pw - 4, py + 16,
        UI.text, 0.55, font, "left", "top", true, false, true
    )

    for index, button in ipairs(buttons) do
        local bx, by, bw, bh = getButtonRect(index, px, py)
        local hover = isInSlot(bx, by, bw, bh)
        local tint = UI.iconOff

        if button.id == "lights" then
            tint = getVehicleSirensOn(vehicle) and UI.active or UI.iconOff
        elseif button.id == "mute" then
            local hasSound = isSoundActive(vehicle, "slot1") or isSoundActive(vehicle, "slot2") or isSoundActive(vehicle, "slot3")
            tint = hasSound and UI.active or UI.iconOff
        elseif button.id == "sound1" then
            tint = isSoundActive(vehicle, "slot1") and UI.active or UI.iconOff
        elseif button.id == "sound2" then
            tint = isSoundActive(vehicle, "slot2") and UI.active or UI.iconOff
        elseif button.id == "sound3" then
            tint = isSoundActive(vehicle, "slot3") and UI.active or UI.iconOff
        elseif button.id == "horn" then
            tint = isSoundActive(vehicle, "horn") and UI.active or UI.iconOff
        end

        if hover then
            tint = UI.iconHover
        end

        dxDrawImage(bx, by, bw, bh, button.image, 0, 0, 0, tint, true)
    end
end

function handlePanelClick(button, state)
    if button ~= "left" or not panelVisible then
        return
    end

    local cx, cy = 0, 0
    if isCursorShowing() then
        cx, cy = getCursorPosition()
        cx, cy = cx * screen[1], cy * screen[2]
    end

    local px, py = panelPos[1], panelPos[2]

    if state == "down" then
        local mx, my, mw, mh = getMoveHandleRect(px, py)
        if isInSlot(mx, my, mw, mh) then
            panelDragging = true
            panelOffset = {px - cx, py - cy}
            return
        end

        if not canUseSirenPanel() or clickCooldown then
            return
        end

        local vehicle = getPedOccupiedVehicle(localPlayer)

        for index, btn in ipairs(buttons) do
            local bx, by, bw, bh = getButtonRect(index, px, py)
            if isInSlot(bx, by, bw, bh) then
                if btn.id == "lights" then
                    triggerServerEvent("anna_sirene:toggleSirens", localPlayer, not getVehicleSirensOn(vehicle))
                elseif btn.id == "mute" then
                    triggerServerEvent("anna_sirene:playSoundOff", localPlayer)
                    setClickCooldown(600)
                elseif btn.id == "sound1" then
                    triggerServerEvent("anna_sirene:playSound", localPlayer, 1)
                    setClickCooldown(600)
                elseif btn.id == "sound2" then
                    triggerServerEvent("anna_sirene:playSound", localPlayer, 2)
                    setClickCooldown(600)
                elseif btn.id == "sound3" then
                    triggerServerEvent("anna_sirene:playSound", localPlayer, 3)
                    setClickCooldown(600)
                elseif btn.id == "horn" then
                    triggerServerEvent("anna_sirene:playSound", localPlayer, 4)
                    setClickCooldown(1000)
                end
                break
            end
        end
    elseif state == "up" then
        panelDragging = false
    end
end
addEventHandler("onClientClick", root, handlePanelClick)

addEventHandler("onClientClick", root, function(button, state)
    if button == "left" and state == "up" then
        panelDragging = false
    end
end)

function setClickCooldown(ms)
    clickCooldown = true
    setTimer(function()
        clickCooldown = false
    end, ms, 1)
end

function stopVehicleSounds(vehicle)
    for _, slot in ipairs({"slot1", "slot2", "slot3", "horn"}) do
        if isElement(sirenSounds[slot][vehicle]) then
            stopSound(sirenSounds[slot][vehicle])
            sirenSounds[slot][vehicle] = nil
        end
    end
end

function playVehicleSound(vehicle, soundPath, slot, looped, maxDistance)
    if not isElement(vehicle) or sirenSounds[slot][vehicle] then
        return
    end

    local x, y, z = getElementPosition(vehicle)
    local sound = playSound3D(soundPath, x, y, z, looped == true)
    if not sound then
        return
    end

    setElementInterior(sound, getElementInterior(vehicle))
    setElementDimension(sound, getElementDimension(vehicle))
    attachElements(sound, vehicle)
    setSoundMinDistance(sound, 1)
    setSoundMaxDistance(sound, maxDistance or 150)
    sirenSounds[slot][vehicle] = sound
end

addEvent("anna_sirene:stopSounds", true)
addEventHandler("anna_sirene:stopSounds", root, function()
    stopVehicleSounds(source)
end)

addEvent("anna_sirene:playSound", true)
addEventHandler("anna_sirene:playSound", root, function(soundPath, soundType)
    local vehicle = source
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" or not soundPath then
        return
    end

    local slot = "slot1"
    if soundType == 2 then
        slot = "slot2"
    elseif soundType == 3 then
        slot = "slot3"
    elseif soundType == 4 then
        slot = "horn"
    end

    if slot == "horn" then
        playVehicleSound(vehicle, soundPath, "horn", false, 300)
        setTimer(function()
            if isElement(sirenSounds.horn[vehicle]) then
                stopSound(sirenSounds.horn[vehicle])
                sirenSounds.horn[vehicle] = nil
            end
        end, 200, 1)
        return
    end

    stopVehicleSounds(vehicle)
    playVehicleSound(vehicle, soundPath, slot, true, slot == "slot1" and 150 or 300)
end)

function setPanelVisible(state)
    panelVisible = state and true or false
    if not panelVisible then
        panelDragging = false
    end
    setPanelRender(panelVisible)
end

function applyPanelState(state, label)
    if label and label ~= "" then
        factionLabel = label
        factionAllowed = true
    end

    if state == nil then
        if panelVisible then
            setPanelVisible(false)
        else
            if not factionAllowed then
                outputChatBox("#ca5454[Sirenas]: #ffffffNo perteneces a Policía ni Ejército.", 255, 255, 255, true)
                return
            end
            if not isInAllowedVehicle() then
                outputChatBox("#ca5454[Sirenas]: #ffffffDebes estar conduciendo un vehículo autorizado.", 255, 255, 255, true)
                return
            end
            setPanelVisible(true)
        end
    else
        if state and not factionAllowed then
            outputChatBox("#ca5454[Sirenas]: #ffffffNo perteneces a Policía ni Ejército.", 255, 255, 255, true)
            setPanelVisible(false)
            return
        end
        if state and not isInAllowedVehicle() then
            outputChatBox("#ca5454[Sirenas]: #ffffffDebes estar conduciendo un vehículo autorizado.", 255, 255, 255, true)
            setPanelVisible(false)
            return
        end
        setPanelVisible(state)
    end

    if panelVisible then
        outputChatBox("#7cc576[Sirenas]: #ffffffPanel activado. Usa #598ED7/sonoras #ffffffpara ocultarlo.", 255, 255, 255, true)
    else
        outputChatBox("#7cc576[Sirenas]: #ffffffPanel desactivado.", 255, 255, 255, true)
    end
end

addEvent("anna_sirene:syncAccess", true)
addEventHandler("anna_sirene:syncAccess", localPlayer, function(allowed, label, autoShow)
    factionAllowed = allowed and true or false
    if label and label ~= "" then
        factionLabel = label
    end

    if not factionAllowed then
        setPanelVisible(false)
        return
    end

    if autoShow and isInAllowedVehicle() then
        setPanelVisible(true)
        outputChatBox("#7cc576[Sirenas]: #ffffffPanel de sirenas listo.", 255, 255, 255, true)
    end
end)

addEvent("anna_sirene:togglePanel", true)
addEventHandler("anna_sirene:togglePanel", localPlayer, function(state, label)
    applyPanelState(state, label)
end)

addEventHandler("onClientVehicleEnter", root, function(player, seat)
    if player ~= localPlayer or seat ~= 0 then
        return
    end

    setTimer(function()
        if isInAllowedVehicle() then
            triggerServerEvent("anna_sirene:requestAccess", localPlayer, true)
        end
    end, 300, 1)
end)

addEventHandler("onClientVehicleExit", root, function(player)
    if player ~= localPlayer then
        return
    end
    setPanelVisible(false)
    factionAllowed = false
end)

addCommandHandler("sirenas", function()
    triggerServerEvent("anna_sirene:requestToggle", localPlayer)
end)

--[[ FX luces rojo/azul (ligero: 2 coronas por vehículo) ]]--

local strobeGlow = {}

local glowOffsets = {
    [596] = {{-0.35, -0.3, 0.85}, {0.35, -0.3, 0.85}},
    [597] = {{-0.35, -0.3, 0.85}, {0.35, -0.3, 0.85}},
    [598] = {{-0.45, -0.35, 0.9}, {0.45, -0.35, 0.9}},
    [599] = {{-0.4, -0.1, 1.45}, {0.4, -0.1, 1.45}},
    [490] = {{-0.4, 0.1, 1.1}, {0.4, 0.1, 1.1}},
    [491] = {{-0.4, -0.55, 0.8}, {0.4, -0.55, 0.8}},
    default = {{-0.35, -0.2, 0.9}, {0.35, -0.2, 0.9}},
}

local function getGlowOffsets(vehicle)
    return glowOffsets[getElementModel(vehicle)] or glowOffsets.default
end

local function setGlowPhase(vehicle, phase)
    local data = strobeGlow[vehicle]
    if not data or not isElement(vehicle) then
        return
    end

    if phase == 1 then
        setMarkerColor(data.red, 255, 25, 25, 215)
        setMarkerColor(data.blue, 0, 40, 255, 0)
    else
        setMarkerColor(data.red, 255, 25, 25, 0)
        setMarkerColor(data.blue, 0, 40, 255, 215)
    end
end

local function stopGlow(vehicle)
    local data = strobeGlow[vehicle]
    if not data then
        return
    end

    if isElement(data.red) then
        destroyElement(data.red)
    end
    if isElement(data.blue) then
        destroyElement(data.blue)
    end

    strobeGlow[vehicle] = nil
end

local function startGlow(vehicle)
    if not isElement(vehicle) or strobeGlow[vehicle] then
        return
    end

    local offsets = getGlowOffsets(vehicle)
    local red = createMarker(0, 0, 0, "corona", 0.2, 255, 25, 25, 0)
    local blue = createMarker(0, 0, 0, "corona", 0.2, 0, 40, 255, 0)

    attachElements(red, vehicle, offsets[1][1], offsets[1][2], offsets[1][3])
    attachElements(blue, vehicle, offsets[2][1], offsets[2][2], offsets[2][3])

    strobeGlow[vehicle] = {
        red = red,
        blue = blue,
        phase = 0,
    }

    setGlowPhase(vehicle, 0)
end

local function syncGlow(vehicle)
    if not isElement(vehicle) then
        return
    end

    if getElementData(vehicle, "sirenActive") == true then
        if not strobeGlow[vehicle] then
            startGlow(vehicle)
        end
    else
        stopGlow(vehicle)
    end
end

addEvent("anna_sirene:strobePhase", true)
addEventHandler("anna_sirene:strobePhase", root, function(phase)
    if not isElement(source) then
        return
    end

    if not strobeGlow[source] then
        syncGlow(source)
    end

    if strobeGlow[source] then
        strobeGlow[source].phase = phase
        setGlowPhase(source, phase)
    end
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if key == "sirenActive" and getElementType(source) == "vehicle" then
        syncGlow(source)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "vehicle" then
        syncGlow(source)
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) == "vehicle" then
        stopGlow(source)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    if getElementType(source) == "vehicle" then
        stopGlow(source)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    for _, vehicle in ipairs(getElementsByType("vehicle", root, true)) do
        syncGlow(vehicle)
    end
end)

-- Handler para sanciones:responseForcedChar (evita error si el evento es disparado por el servidor)
addEvent("sanciones:responseForcedChar", true)
addEventHandler("sanciones:responseForcedChar", root, function(forcedChar)

    forcedChar = tonumber(forcedChar) or 0

    if not state or not state.characters then return end
    if forcedChar <= 0 then return end

    for i, c in ipairs(state.characters) do
        if tonumber(c.characterID) == forcedChar then
            state.selected = i
            state.locked = true

            outputChatBox(
                "Tienes jail activo. Solo puedes entrar con el personaje sancionado.",
                255,100,0
            )

            break
        end
    end
end)
function dxDrawRoundedRectangle(x, y, w, h, color, radius, borderColor, borderSize)
    borderColor = borderColor or tocolor(255, 255, 255, 200)
    borderSize = borderSize or 0
    if borderSize > 0 then
        drawRoundedShape(x - borderSize, y - borderSize, w + borderSize * 2, h + borderSize * 2, borderColor, radius + borderSize)
    end
    drawRoundedShape(x, y, w, h, color, radius)
end

function drawRoundedShape(x, y, w, h, color, radius)
    local r = math.min(radius, w * 0.5, h * 0.5)
    if r <= 0 then
        dxDrawRectangle(x, y, w, h, color)
        return
    end
    local centerW = w - r * 2
    local centerH = h - r * 2
    dxDrawRectangle(x + r, y, centerW, h, color)
    dxDrawRectangle(x, y + r, r, centerH, color)
    dxDrawRectangle(x + w - r, y + r, r, centerH, color)
    dxDrawCircle(x + r, y + r, r, 180, 270, color, nil, 32)
    dxDrawCircle(x + w - r, y + r, r, 270, 360, color, nil, 32)
    dxDrawCircle(x + w - r, y + h - r, r, 0, 90, color, nil, 32)
    dxDrawCircle(x + r, y + h - r, r, 90, 180, color, nil, 32)
end

function formatNumber(num)
    if not num then return "0" end
    local n = math.floor(tonumber(num)) or 0
    return string.gsub(string.reverse(string.gsub(string.reverse(tostring(n)), "(%d%d%d)", "%1,")), "^,", "")
end

local sx, sy = guiGetScreenSize()
local lastSx, lastSy = sx, sy
local BASE_W, BASE_H = 1920, 1080

local function uiMetrics()
    local w, h = guiGetScreenSize()
    local s = math.min(w / BASE_W, h / BASE_H)
    if s < 0.01 then s = 0.01 end
    return w, h, s, (w - BASE_W * s) * 0.5, (h - BASE_H * s) * 0.5
end

local function px(v)
    local _, _, s, ox = uiMetrics()
    return ox + v * s
end

local function py(v)
    local _, _, s, _, oy = uiMetrics()
    return oy + v * s
end

local function ps(v)
    local _, _, s = uiMetrics()
    return v * s
end

local fontTitle, fontText, fontValue, fontDisplay

local function updateFonts()
    local _, _, scale = uiMetrics()
    local titleSize = math.max(8, math.floor(16 * scale))
    local textSize = math.max(8, math.floor(13 * scale))
    local valueSize = math.max(8, math.floor(12 * scale))
    local displaySize = math.max(10, math.floor(32 * scale))
    
    if fontTitle then destroyElement(fontTitle) end
    if fontText then destroyElement(fontText) end
    if fontValue then destroyElement(fontValue) end
    if fontDisplay then destroyElement(fontDisplay) end
    
    fontTitle = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", titleSize)
    if not fontTitle then fontTitle = "default-bold" end
    
    fontText = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", textSize)
    if not fontText then fontText = "default-bold" end
    
    fontValue = dxCreateFont("assets/fonts/sfprodisplaylight.otf", valueSize)
    if not fontValue then fontValue = "default" end

    fontDisplay = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", displaySize)
    if not fontDisplay then fontDisplay = "default-bold" end
end

updateFonts()

local peds = {}
local camTargetPos = nil
local camCurrentPos = nil
local camMoving = false

local POS_FRONT = Vector3(292.875, -1397.9267578125, 13.821158409119)
local POS_BACK = {
    Vector3(288.0703125, -1394.8349609375, 13.938885688782),
    Vector3(295.6162109375, -1391.587890625, 14.000124931335),
}

local ANIM_FRONT = { "ncrp_animations", "ncrp_pose5", -1, true, false, false }
local ANIM_BACK = { "newAnims22", "deitadopraia3", -1, true, false, false }

local CAM_POS = Vector3(294.59, -1405.75, 15.05)
local CAM_LOOK = Vector3(292.875, -1397.9267578125, 14.95)

local camPositions = {
    CAM_POS,
    CAM_POS,
    CAM_POS,
}

local SELECTOR_SCENE_INTERIOR = 0
local SELECTOR_SCENE_DIMENSION = 0

local SELECTOR_SCENE_SETUP_DELAY_MS = 80
local PREVIEW_QUEUE_START_DELAY_MS = 200
local PREVIEW_SPAWN_INTERVAL_MS = 260
local PREVIEW_CLOTHES_DEFER_MS = 120
local PREVIEW_EXTRA_DELAY_MS = 450

local PLAYER_HIDE_POSITION = Vector3(1400, -1500, 280)

local pendingPayloads = {}
local previewExtrasApplied = {}
local previewSpawnQueue = {}
local previewSpawnTimer = nil
local previewDeferTimers = {}
local selectorOpenTimer = nil

local function cancelPreviewDeferTimers()
    for i = 1, #previewDeferTimers do
        local t = previewDeferTimers[i]
        if isTimer(t) then
            killTimer(t)
        end
    end
    previewDeferTimers = {}
end

local function cancelSelectorOpenTimers()
    if isTimer(selectorOpenTimer) then
        killTimer(selectorOpenTimer)
    end
    selectorOpenTimer = nil
end

local ensurePreviewExtrasForSlot

local function syncElementToSelectorScene(element)
    if not isElement(element) then return end
    setElementInterior(element, SELECTOR_SCENE_INTERIOR)
    setElementDimension(element, SELECTOR_SCENE_DIMENSION)
end

local countries = {
    "Argentina","Bolivia","Brasil","Chile",
    "Colombia","Ecuador","Paraguay","Peru",
    "Uruguay","Venezuela"
}
local createData = {
    name = "",
    age = "",
    gender = 1,
    color = 1,
    skintone = 1,
    country = nil,
    countryOpen = false,
    countryScroll = 0,
    focus = nil
}

local SKINTONE_SWATCHES = {
    { 185, 145, 128 },
    { 160, 110, 90 },
    { 127, 83, 67 },
    { 148, 109, 83 },
    { 100, 68, 54 },
    { 62, 42, 38 },
}
local createPreviewSlot = nil

local state = {
    open = false,
    locked = false,
    characters = {},
    selected = nil,
    alpha = 0,
    creating = false,
    hoverSlot = nil,
    hoverCreate = nil,
    playHover = false,
    expecting = false
}

local aviso = { activa = false, tipo = "error", texto = "", t0 = 0, t1 = 0 }

local function mostrarAviso(tipo, texto)
    aviso.activa = true
    aviso.tipo = tipo or "error"
    aviso.texto = tostring(texto or "")
    aviso.t0 = getTickCount()
    aviso.t1 = getTickCount() + 4200
end

local renderSelector

local playerLockState = nil

local function getCollisionsEnabledSafe(element)
    if type(getElementCollisionsEnabled) == "function" then
        return getElementCollisionsEnabled(element)
    end
    return true
end

local function setCollisionsEnabledSafe(element, enabled)
    if type(setElementCollisionsEnabled) == "function" then
        setElementCollisionsEnabled(element, enabled)
    end
end

local DEFAULT_PED_GRAVITY = 0.008

local function getPedGravitySafe(ped)
    if type(getPedGravity) == "function" then
        return getPedGravity(ped)
    end
    return DEFAULT_PED_GRAVITY
end

local function setPedGravitySafe(ped, gravity)
    if type(setPedGravity) == "function" then
        setPedGravity(ped, gravity)
    end
end

local function applySelectorHudHidden(hidden)
    hidden = hidden == true
    setElementData(localPlayer, "selector:visible", hidden, false)
    setElementData(localPlayer, "crp:blockGameplayHud", hidden, false)
    triggerEvent("hudavanzado:setVisible", root, not hidden)
    pcall(function()
        if exports.crp_hud_pro and exports.crp_hud_pro.setHudProVisible then
            exports.crp_hud_pro:setHudProVisible(not hidden)
        end
    end)
end

--- Oculta chat GTA; en UI auth oculta también crp_chat; en juego solo custom.
local function applyAuthChat(inAuthUI)
    showChat(false)
    local crp = getResourceFromName("crp_chat")
    if crp and getResourceState(crp) == "running" and exports.crp_chat then
        if exports.crp_chat.syncAuthChatVisibility then
            exports.crp_chat:syncAuthChatVisibility()
        elseif exports.crp_chat.setCustomChatVisible then
            exports.crp_chat:setCustomChatVisible(not inAuthUI)
        end
        showChat(false)
        return
    end
    showChat(not inAuthUI)
end

local selectorHidePreRenderAttached = false
local attachSelectorHidePreRender
local detachSelectorHidePreRender

local function enforceSelectorPlayerHidden()
    if not isElement(localPlayer) then
        return
    end
    if not state.open and not state.expecting and not playerLockState then
        detachSelectorHidePreRender()
        return
    end
    if getElementAlpha(localPlayer) ~= 0 then
        setElementAlpha(localPlayer, 0)
    end
    if not isElementFrozen(localPlayer) then
        setElementFrozen(localPlayer, true)
    end
end

attachSelectorHidePreRender = function()
    if selectorHidePreRenderAttached then return end
    addEventHandler("onClientPreRender", root, enforceSelectorPlayerHidden)
    selectorHidePreRenderAttached = true
end

detachSelectorHidePreRender = function()
    if not selectorHidePreRenderAttached then return end
    removeEventHandler("onClientPreRender", root, enforceSelectorPlayerHidden)
    selectorHidePreRenderAttached = false
end

-- Idle-zero: PreRender solo mientras selector abierto / expecting / locked

local function lockLocalPlayerForSelector()
    if not isElement(localPlayer) then return end

    if not playerLockState then
        local vehicle = getPedOccupiedVehicle(localPlayer)
        local x, y, z = getElementPosition(localPlayer)
        local rx, ry, rz = getElementRotation(localPlayer)
        playerLockState = {
            frozen = isElementFrozen(localPlayer),
            alpha = getElementAlpha(localPlayer),
            collisions = getCollisionsEnabledSafe(localPlayer),
            vehicle = vehicle,
            vehicleFrozen = vehicle and isElementFrozen(vehicle) or nil,
            vehicleAlpha = vehicle and getElementAlpha(vehicle) or nil,
            vehicleCollisions = vehicle and getCollisionsEnabledSafe(vehicle) or nil,
            x = x,
            y = y,
            z = z,
            rx = rx,
            ry = ry,
            rz = rz,
            interior = getElementInterior(localPlayer) or 0,
            dimension = getElementDimension(localPlayer) or 0,
            gravity = getPedGravitySafe(localPlayer),
        }
    end

    setPedGravitySafe(localPlayer, 0)
    setPedAnimation(localPlayer)
    toggleAllControls(false, true, false)
    setElementFrozen(localPlayer, true)
    setElementAlpha(localPlayer, 0)
    setCollisionsEnabledSafe(localPlayer, false)
    triggerServerEvent("selector:hideWorld", localPlayer)
    setElementRotation(localPlayer, 0, 0, 0)

    local vehicle = playerLockState.vehicle
    if isElement(vehicle) then
        setElementFrozen(vehicle, true)
        setElementAlpha(vehicle, 0)
        setCollisionsEnabledSafe(vehicle, false)
    end
    attachSelectorHidePreRender()
end

local function unlockLocalPlayerAfterSelector()
    if not playerLockState or not isElement(localPlayer) then
        playerLockState = nil
        if not state.open and not state.expecting then
            detachSelectorHidePreRender()
        end
        return
    end

    toggleAllControls(true, true, false)
    setPedGravitySafe(localPlayer, playerLockState.gravity or DEFAULT_PED_GRAVITY)
    setElementFrozen(localPlayer, playerLockState.frozen)
    setElementAlpha(localPlayer, playerLockState.alpha)
    setCollisionsEnabledSafe(localPlayer, playerLockState.collisions)
    triggerServerEvent("selector:showWorld", localPlayer)

    if isElement(playerLockState.vehicle) then
        setElementFrozen(playerLockState.vehicle, playerLockState.vehicleFrozen)
        setElementAlpha(playerLockState.vehicle, playerLockState.vehicleAlpha)
        setCollisionsEnabledSafe(playerLockState.vehicle, playerLockState.vehicleCollisions)
    end

    playerLockState = nil
    detachSelectorHidePreRender()
end

local function saveRealPositionBeforeCharSwitch()
    if not isElement(localPlayer) then return end

    local px, py, pz, interior, dimension, rot
    if playerLockState then
        px, py, pz = playerLockState.x, playerLockState.y, playerLockState.z
        interior = playerLockState.interior or 0
        dimension = playerLockState.dimension or 0
        rot = playerLockState.rz or 0
    else
        px, py, pz = getElementPosition(localPlayer)
        interior = getElementInterior(localPlayer) or 0
        dimension = getElementDimension(localPlayer) or 0
        rot = getPedRotation(localPlayer)
    end

    triggerServerEvent("selector:saveLeavePosition", localPlayer, px, py, pz, interior, dimension, rot)
end

local function selectCharacterWithPositionSave(charID, charName)
    saveRealPositionBeforeCharSwitch()
    setTimer(function()
        if exports.players and exports.players.selectCharacter then
            exports.players:selectCharacter(charID, charName)
        end
    end, 120, 1)
end

local function isCursorOn(x,y,w,h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    if not cx then return false end
    local sw, sh = guiGetScreenSize()
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local pedSeat = {}
local swap = nil

local function playSelectorAnim(ped, spec, altBlock)
    if not isElement(ped) then return end
    local ok = setPedAnimation(ped, spec[1], spec[2], spec[3], spec[4], spec[5], spec[6])
    if not ok and altBlock then
        setPedAnimation(ped, altBlock, spec[2], spec[3], spec[4], spec[5], spec[6])
    end
end

local function poseForSeat(seat)
    if seat == "front" then
        return POS_FRONT, ANIM_FRONT, "ncrp_animations"
    end
    return POS_BACK[seat], ANIM_BACK, "NewAnims22"
end

local function seatPed(index, seat, forceAnim)
    local ped = peds[index]
    local pos, anim, alt = poseForSeat(seat)
    if not isElement(ped) or not pos then return end
    setElementPosition(ped, pos.x, pos.y, pos.z)
    setElementRotation(ped, 0, 0, 180)
    setElementFrozen(ped, true)
    if forceAnim or pedSeat[index] ~= seat then
        playSelectorAnim(ped, anim, alt)
    end
    pedSeat[index] = seat
end

local function layoutPreviewPeds()
    if swap then return end
    local selected = state.selected
    local used = {}
    for i = 1, 3 do
        local seat = pedSeat[i]
        if seat and seat ~= "front" then
            used[seat] = true
        end
    end
    local function nextBack()
        local n = 1
        while used[n] do n = n + 1 end
        used[n] = true
        return n
    end
    for i = 1, 3 do
        if isElement(peds[i]) and not pedSeat[i] then
            seatPed(i, i == selected and "front" or nextBack(), true)
        end
    end
end

local ARRIVE_DIST = 0.55
local WALK_UNITS = 1.5559

local function stopSelectorWalk(ped)
    if not isElement(ped) then return end
    setPedControlState(ped, "forwards", false)
    setPedControlState(ped, "walk", false)
    setPedControlState(ped, "sprint", false)
end

local function faceWalk(ped, tx, ty)
    local x, y = getElementPosition(ped)
    local dx, dy = tx - x, ty - y
    if dx * dx + dy * dy < 0.0001 then return end
    local heading = -math.deg(math.atan2(dx, dy))
    setPedCameraRotation(ped, -heading)
    setElementRotation(ped, 0, 0, heading, "default", true)
    setPedRotation(ped, heading)
end

local function walkToward(ped, x, y)
    faceWalk(ped, x, y)
    setPedControlState(ped, "forwards", true)
    setPedControlState(ped, "walk", true)
    setPedControlState(ped, "sprint", false)
end

local function advanceClientWalk(ped, dest, dt)
    local x, y, z = getElementPosition(ped)
    local dx, dy, dz = dest.x - x, dest.y - y, dest.z - z
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist < 0.001 then return dist end
    local step = math.min(dist, WALK_UNITS * dt)
    setElementPosition(ped, x + dx / dist * step, y + dy / dist * step, z + dz * (step / dist), false)
    faceWalk(ped, dest.x, dest.y)
    return dist - step
end

local startWalkers

local function beginCharacterSwap(index)
    if swap or not isElement(peds[index]) then return end
    if pedSeat[index] == "front" then return end
    local fromSeat = pedSeat[index]
    if not fromSeat then
        layoutPreviewPeds()
        return
    end
    local frontIndex
    for i = 1, 3 do
        if pedSeat[i] == "front" and isElement(peds[i]) then
            frontIndex = i
            break
        end
    end
    if not frontIndex then
        if pedSeat[index] then
            startWalkers({
                { index = index, seat = "front", to = POS_FRONT, dist = 0 },
            })
        else
            seatPed(index, "front", true)
        end
        return
    end

    local movers = {
        { index = index, seat = "front", to = POS_FRONT, dist = 0 },
        { index = frontIndex, seat = fromSeat, to = POS_BACK[fromSeat], dist = 0 },
    }
    startWalkers(movers)
end

startWalkers = function(movers)
    for _, mover in ipairs(movers) do
        local ped = peds[mover.index]
        if not isElement(ped) or not mover.to then return end
        local x, y = getElementPosition(ped)
        local dx, dy = mover.to.x - x, mover.to.y - y
        mover.dist = math.sqrt(dx * dx + dy * dy)
        mover.done = false
        setElementFrozen(ped, false)
        setCollisionsEnabledSafe(ped, false)
        if setPedWalkingStyle then
            setPedWalkingStyle(ped, 118)
        end
        setPedAnimation(ped)
        walkToward(ped, mover.to.x, mover.to.y)
        pedSeat[mover.index] = mover.seat
    end
    swap = { movers = movers, tick = getTickCount(), last = getTickCount() }
    syncSwapWalk()
end

local function freeBackSeat()
    local used = {}
    for i = 1, 3 do
        local seat = pedSeat[i]
        if type(seat) == "number" then
            used[seat] = true
        end
    end
    for n = 1, #POS_BACK do
        if not used[n] then return n end
    end
    return nil
end

local function retireFrontPed()
    if swap then return end
    local frontIndex
    for i = 1, 3 do
        if pedSeat[i] == "front" and isElement(peds[i]) then
            frontIndex = i
            break
        end
    end
    local back = freeBackSeat()
    if not frontIndex or not back then return end
    startWalkers({
        { index = frontIndex, seat = back, to = POS_BACK[back], dist = 0 },
    })
end

local function advanceSwapPeds()
    if not swap then return end
    local now = getTickCount()
    local dt = math.min(0.05, math.max(0, (now - (swap.last or now)) / 1000))
    swap.last = now
    for _, mover in ipairs(swap.movers) do
        local ped = peds[mover.index]
        if isElement(ped) and not mover.done then
            advanceClientWalk(ped, mover.to, dt)
        end
    end
end

local function updateCharacterSwap()
    if not swap then return end
    local now = getTickCount()
    local remain = 0
    local total = 0
    local pending = false
    for _, mover in ipairs(swap.movers) do
        local ped = peds[mover.index]
        total = total + (mover.dist or 0)
        if isElement(ped) and not mover.done then
            local x, y = getElementPosition(ped)
            local dx, dy = mover.to.x - x, mover.to.y - y
            local left = math.sqrt(dx * dx + dy * dy)
            remain = remain + left
            if left > ARRIVE_DIST and (now - swap.tick) < 12000 then
                pending = true
                walkToward(ped, mover.to.x, mover.to.y)
            else
                mover.done = true
                stopSelectorWalk(ped)
                seatPed(mover.index, mover.seat, true)
            end
        end
    end
    local t = total > 0 and (1 - math.min(1, remain / total)) or 1
    local wave = math.sin(math.min(1, t) * math.pi)
    setCameraMatrix(
        CAM_POS.x + wave * 1.4, CAM_POS.y - wave * 2.8, CAM_POS.z + wave * 0.9,
        CAM_LOOK.x, CAM_LOOK.y + wave * 0.55, CAM_LOOK.z + wave * 0.4
    )
    if not pending then
        swap = nil
        syncSwapWalk()
        setCameraMatrix(CAM_POS.x, CAM_POS.y, CAM_POS.z, CAM_LOOK.x, CAM_LOOK.y, CAM_LOOK.z)
    end
end

local swapPreRender = false
function syncSwapWalk()
    if swap and not swapPreRender then
        addEventHandler("onClientPreRender", root, updateCharacterSwap)
        addEventHandler("onClientPedsProcessed", root, advanceSwapPeds)
        swapPreRender = true
    elseif not swap and swapPreRender then
        removeEventHandler("onClientPreRender", root, updateCharacterSwap)
        removeEventHandler("onClientPedsProcessed", root, advanceSwapPeds)
        swapPreRender = false
    end
end

local function applyPedAnimation(index)
    layoutPreviewPeds()
end

local function stopPedAnimation(index)
    if isElement(peds[index]) then
        setPedAnimation(peds[index])
    end
end

local function destroyPreviewPed(index)
    if not isElement(peds[index]) then
        peds[index] = nil
        pedSeat[index] = nil
        return
    end
    local ped = peds[index]
    setPedAnimation(ped)
    pcall(function()
        if exports.crp_barber and exports.crp_barber.destroyHairOnElement then
            exports.crp_barber:destroyHairOnElement(ped)
        end
    end)
    pcall(function()
        if exports.crp_accesorios and exports.crp_accesorios.destroyAccessoriesOnElement then
            exports.crp_accesorios:destroyAccessoriesOnElement(ped)
        end
    end)
    pcall(function()
        if exports.crp_mesh_character and exports.crp_mesh_character.clearMeshAppearanceOnPed then
            exports.crp_mesh_character:clearMeshAppearanceOnPed(ped)
        end
    end)
    destroyElement(ped)
    peds[index] = nil
    pedSeat[index] = nil
end

local function destroyAllPeds()
    for i = 1, 3 do
        destroyPreviewPed(i)
    end
end

local function cancelPreviewLoadQueue()
    if isTimer(previewSpawnTimer) then
        killTimer(previewSpawnTimer)
        previewSpawnTimer = nil
    end
    cancelPreviewDeferTimers()
    previewSpawnQueue = {}
    pendingPayloads = {}
    previewExtrasApplied = {}
    for i = 1, 3 do
        if isElement(peds[i]) then
            stopSelectorWalk(peds[i])
        end
    end
    pedSeat = {}
    swap = nil
    syncSwapWalk()
end

local function normalizePreviewPayload(payloadOrSkin, legacyIndex, legacyClothes)
    if type(payloadOrSkin) == "table" then
        return payloadOrSkin
    end
    return {
        skin = payloadOrSkin,
        index = legacyIndex,
        clothesGTA = legacyClothes,
    }
end

function tryCreatePreviewPed(skinId, index)
    if not skinId or skinId <= 0 or not index or index < 1 or index > 3 then
        return nil
    end
    local px, py, pz = POS_FRONT.x, POS_FRONT.y, POS_FRONT.z
    if exports.newmodels_red and exports.newmodels_red.createPed then
        local ok, res = pcall(function()
            local ped = exports.newmodels_red:createPed(skinId, px, py, pz, 180)
            if isElement(ped) then
                setElementRotation(ped, 0, 0, 180)
            end
            return ped
        end)
        if ok and isElement(res) then return res end
    end
    local ok2, res2 = pcall(function()
        local ped = createPed(skinId, px, py, pz, 180)
        if isElement(ped) then
            setElementRotation(ped, 0, 0, 180)
        end
        return ped
    end)
    if ok2 and isElement(res2) then return res2 end
    return nil
end

ensurePreviewExtrasForSlot = function(index)
    if previewExtrasApplied[index] then return end
    local payload = pendingPayloads[index]
    local ped = peds[index]
    if not payload or not isElement(ped) then return end

    if type(payload.hair) == "table" and exports.crp_barber and exports.crp_barber.applyHairToElement then
        pcall(function()
            exports.crp_barber:applyHairToElement(ped, payload.hair)
        end)
    end

    if type(payload.accesorios) == "table" and next(payload.accesorios) ~= nil
       and exports.crp_accesorios and exports.crp_accesorios.applyAccessoriesToElement then
        pcall(function()
            exports.crp_accesorios:applyAccessoriesToElement(ped, payload.accesorios)
        end)
    end

    previewExtrasApplied[index] = true
end

local function schedulePreviewExtras(index, applyExtrasNow)
    local delay = applyExtrasNow and PREVIEW_EXTRA_DELAY_MS or (PREVIEW_EXTRA_DELAY_MS + 150)
    local t = setTimer(function()
        if state.open then
            ensurePreviewExtrasForSlot(index)
        end
    end, delay, 1)
    previewDeferTimers[#previewDeferTimers + 1] = t
end

local function isMeshCivilSkin(skinId)
    skinId = tonumber(skinId) or 0
    return skinId == 7 or skinId == 9
end

local function applyPreviewClothesAndExtras(index, payload, applyExtrasNow)
    if not state.open or not isElement(peds[index]) then
        return
    end

    local ped = peds[index]
    local skinId = tonumber(payload.customSkin) or tonumber(payload.skin) or 7
    local meshAppearance = payload.meshAppearance

    if isMeshCivilSkin(skinId) and type(meshAppearance) == "table"
        and exports.crp_mesh_character and exports.crp_mesh_character.applyMeshAppearanceToPed then
        pcall(function()
            exports.crp_mesh_character:applyMeshAppearanceToPed(ped, meshAppearance)
        end)
    end

    schedulePreviewExtras(index, applyExtrasNow)
end

function applyPreviewPedCore(payload, applyExtrasNow)
    local index = tonumber(payload.index)
    if not index or index < 1 or index > 3 then return end

    destroyPreviewPed(index)

    local skinToUse = tonumber(payload.customSkin) or tonumber(payload.skin) or 7
    if skinToUse <= 0 then
        skinToUse = 7
    end

    local ped = tryCreatePreviewPed(skinToUse, index)
    if not isElement(ped) then
        ped = tryCreatePreviewPed(tonumber(payload.skin) or 7, index) or tryCreatePreviewPed(7, index)
    end
    if not isElement(ped) then return end

    peds[index] = ped
    syncElementToSelectorScene(ped)
    setElementFrozen(ped, true)
    setElementRotation(ped, 0, 0, 180)

    local hasMeshPreview = isMeshCivilSkin(skinToUse) and type(payload.meshAppearance) == "table"
    if tonumber(payload.rawSkin) == 0 and not hasMeshPreview and type(payload.clothesGTA) == "table" then
        for _, item in ipairs(payload.clothesGTA) do
            if type(item) == "table" and #item >= 3 then
                addPedClothes(ped, item[1], item[2], item[3])
            end
        end
    end

    pendingPayloads[index] = payload
    previewExtrasApplied[index] = nil
    layoutPreviewPeds()

    local clothesDelay = applyExtrasNow and PREVIEW_CLOTHES_DEFER_MS or (PREVIEW_CLOTHES_DEFER_MS + 140)
    local t = setTimer(function()
        applyPreviewClothesAndExtras(index, payload, applyExtrasNow)
        if state.open and not swap then
            if pedSeat[index] then
                seatPed(index, pedSeat[index], true)
            else
                layoutPreviewPeds()
            end
        end
    end, clothesDelay, 1)
    previewDeferTimers[#previewDeferTimers + 1] = t
end

local function processNextPreviewInQueue()
    previewSpawnTimer = nil
    if not state.open or #previewSpawnQueue == 0 then
        return
    end

    local payload = table.remove(previewSpawnQueue, 1)
    if payload then
        local index = tonumber(payload.index) or 0
        local applyExtrasNow = index == state.selected
        applyPreviewPedCore(payload, applyExtrasNow)
    end

    if #previewSpawnQueue > 0 then
        previewSpawnTimer = setTimer(processNextPreviewInQueue, PREVIEW_SPAWN_INTERVAL_MS, 1)
    end
end

local function enqueueCharacterPreviews(payloads)
    cancelPreviewLoadQueue()

    local ordered = {}
    for _, payload in ipairs(payloads or {}) do
        if type(payload) == "table" and tonumber(payload.index) then
            ordered[#ordered + 1] = payload
        end
    end

    table.sort(ordered, function(a, b)
        local sel = state.selected or 1
        local aPri = (tonumber(a.index) == sel) and 0 or tonumber(a.index)
        local bPri = (tonumber(b.index) == sel) and 0 or tonumber(b.index)
        if aPri == bPri then
            return tonumber(a.index) < tonumber(b.index)
        end
        return aPri < bPri
    end)

    previewSpawnQueue = ordered
    if #ordered == 0 then
        return
    end
    previewSpawnTimer = setTimer(processNextPreviewInQueue, PREVIEW_QUEUE_START_DELAY_MS, 1)
end

local function setupSelectorCamera()
    if not state.open or #state.characters == 0 then return end
    setCameraInterior(SELECTOR_SCENE_INTERIOR)
    syncElementToSelectorScene(localPlayer)
    camTargetPos = camPositions[state.selected or 1]
    camCurrentPos = camTargetPos and Vector3(camTargetPos.x, camTargetPos.y, camTargetPos.z) or nil
    camMoving = false
    local idx = state.selected or 1
    if camCurrentPos then
        setCameraMatrix(camCurrentPos.x, camCurrentPos.y, camCurrentPos.z, CAM_LOOK.x, CAM_LOOK.y, CAM_LOOK.z)
    end
    applyPedAnimation(idx)
end

local function findNextFreeSlot()
    for i=1,3 do
        if not isElement(peds[i]) then return i end
    end
    return 1
end

local function getCreatePreviewSlot()
    return math.min(#state.characters + 1, 3)
end

local function moveCameraTo(index)
    if not index or index < 1 or index > 3 then return end
    if swap then return end

    if pedSeat[index] == "front" then
        state.selected = index
        return
    end

    state.selected = index
    camTargetPos = camPositions[1]
    beginCharacterSwap(index)
    ensurePreviewExtrasForSlot(index)
end

local function buildCreateMeshAppearance()
    local genderKey = (createData.gender == 2) and "female" or "male"
    local skintone = tonumber(createData.skintone) or 1
    if exports.crp_mesh_character and exports.crp_mesh_character.sanitizeMeshAppearance then
        return exports.crp_mesh_character:sanitizeMeshAppearance(genderKey, { skintone = skintone })
    end
    return { skintone = skintone }
end

local function destroyCreatePreviewPed()
    if createPreviewSlot and isElement(peds[createPreviewSlot]) then
        destroyPreviewPed(createPreviewSlot)
    end
    createPreviewSlot = nil
end

local function updateCreatePreviewPed()
    if not state.creating then
        return
    end
    local index = getCreatePreviewSlot()
    local skinId = (createData.gender == 2) and 9 or 7
    local nuevo = not isElement(peds[index]) or getElementModel(peds[index]) ~= skinId
    createPreviewSlot = index

    if nuevo then
        destroyPreviewPed(index)
        peds[index] = tryCreatePreviewPed(skinId, index)
    end

    local ped = peds[index]
    if isElement(ped) and exports.crp_mesh_character and exports.crp_mesh_character.applyMeshAppearanceToPed then
        pcall(function()
            exports.crp_mesh_character:applyMeshAppearanceToPed(ped, buildCreateMeshAppearance())
        end)
    end

    if isElement(ped) and pedSeat[index] ~= "front" then
        pedSeat[index] = nil
        retireFrontPed()
        seatPed(index, "front", true)
    end
    state.selected = index
end

local function updateCamera(index)
    if swap or not camMoving or not camTargetPos or not index then return end

    if not camCurrentPos then camCurrentPos = Vector3(camTargetPos.x, camTargetPos.y, camTargetPos.z) end

    local step = 0.1
    camCurrentPos.x = camCurrentPos.x + (camTargetPos.x - camCurrentPos.x) * step
    camCurrentPos.y = camCurrentPos.y + (camTargetPos.y - camCurrentPos.y) * step
    camCurrentPos.z = camCurrentPos.z + (camTargetPos.z - camCurrentPos.z) * step

    setCameraInterior(SELECTOR_SCENE_INTERIOR)
    setCameraMatrix(camCurrentPos.x, camCurrentPos.y, camCurrentPos.z, CAM_LOOK.x, CAM_LOOK.y, CAM_LOOK.z)

    if math.abs(camCurrentPos.x - camTargetPos.x) < 0.1 and
       math.abs(camCurrentPos.y - camTargetPos.y) < 0.1 and
       math.abs(camCurrentPos.z - camTargetPos.z) < 0.1 then
        camCurrentPos = Vector3(camTargetPos.x, camTargetPos.y, camTargetPos.z)
        camMoving = false
    end
end

local function destroyPreview()
    destroyAllPeds()
    setCameraTarget(localPlayer)
end

local function resetCameraState()
    camTargetPos = nil
    camCurrentPos = nil
    camMoving = false
    setCameraInterior(getElementInterior(localPlayer) or 0)
    setCameraTarget(localPlayer)
end

local texAptos, texPalmIzq, texPalmDer, texTexto, texSpark
local logoAnimTick = 0
local LOGO_REF_W, LOGO_REF_H = 512, 407
local LAYER_APTOS = { x = 9 / LOGO_REF_W, y = 0, w = 494 / LOGO_REF_W, h = 231 / LOGO_REF_H }
local LAYER_TEXTO = { x = 0, y = (LOGO_REF_H - 176) / LOGO_REF_H, w = 1, h = 176 / LOGO_REF_H }
local LAYER_PIZQ = { x = 122 / LOGO_REF_W, y = 15 / LOGO_REF_H, w = 187 / LOGO_REF_W, h = 231 / LOGO_REF_H }
local LAYER_PDER = { x = 244 / LOGO_REF_W, y = 11 / LOGO_REF_H, w = 176 / LOGO_REF_W, h = 222 / LOGO_REF_H }
local TEXTO_SHINE = {
    cycle = 4500, phase = 0, sparkSize = 0.11,
    points = {
        { t = 0.00, x = 0.137, y = 0.784 }, { t = 0.11, x = 0.180, y = 0.932 },
        { t = 0.22, x = 0.281, y = 0.932 }, { t = 0.33, x = 0.375, y = 0.909 },
        { t = 0.44, x = 0.461, y = 0.898 }, { t = 0.56, x = 0.520, y = 0.898 },
        { t = 0.67, x = 0.582, y = 0.898 }, { t = 0.78, x = 0.711, y = 0.932 },
        { t = 0.89, x = 0.801, y = 0.955 }, { t = 1.00, x = 0.859, y = 0.852 },
    },
}
local APTOS_SHINE = {
    cycle = 4800, phase = 0.45, sparkSize = 0.11,
    points = {
        { t = 0.00, x = 0.235, y = 0.416 }, { t = 0.11, x = 0.296, y = 0.338 },
        { t = 0.22, x = 0.368, y = 0.286 }, { t = 0.33, x = 0.457, y = 0.130 },
        { t = 0.44, x = 0.462, y = 0.121 }, { t = 0.56, x = 0.530, y = 0.035 },
        { t = 0.67, x = 0.583, y = 0.087 }, { t = 0.78, x = 0.656, y = 0.251 },
        { t = 0.89, x = 0.725, y = 0.303 }, { t = 1.00, x = 0.794, y = 0.416 },
    },
}

local function cargarLogoAnimado()
    if not texAptos then texAptos = dxCreateTexture("assets/logo/apartamentos_sup.png", "argb", false, "clamp") end
    if not texPalmIzq then texPalmIzq = dxCreateTexture("assets/logo/palmera_izq.png", "argb", false, "clamp") end
    if not texPalmDer then texPalmDer = dxCreateTexture("assets/logo/palmera_der.png", "argb", false, "clamp") end
    if not texTexto then texTexto = dxCreateTexture("assets/logo/texto_inf.png", "argb", false, "clamp") end
    if not texSpark then texSpark = dxCreateTexture("assets/logo/spark.png", "argb", false, "clamp") end
    if logoAnimTick == 0 then logoAnimTick = getTickCount() end
end

local function destruirLogoAnimado()
    for _, tex in ipairs({ texAptos, texPalmIzq, texPalmDer, texTexto, texSpark }) do
        if tex and isElement(tex) then destroyElement(tex) end
    end
    texAptos, texPalmIzq, texPalmDer, texTexto, texSpark = nil, nil, nil, nil, nil
end

local function puntoBrillo(t, points)
    if t <= 0 then return points[1].x, points[1].y end
    if t >= 1 then return points[#points].x, points[#points].y end
    for i = 1, #points - 1 do
        local a, b = points[i], points[i + 1]
        if t <= b.t then
            local span = b.t - a.t
            local lt = span > 0 and (t - a.t) / span or 0
            return a.x + (b.x - a.x) * lt, a.y + (b.y - a.y) * lt
        end
    end
    return points[#points].x, points[#points].y
end

local function dibujarChispa(rect, path, elapsed, tint)
    if not texSpark then return end
    local progress = ((elapsed + path.phase * path.cycle) % path.cycle) / path.cycle
    local head = 0.5 - 0.5 * math.cos(progress * math.pi)
    local rx, ry = puntoBrillo(head, path.points)
    local size = rect.w * path.sparkSize
    dxDrawImage(rect.x + rect.w * rx - size * 0.5, rect.y + rect.h * ry - size * 0.5, size, size, texSpark, progress * 120, size * 0.5, size * 0.5, tint, true)
end

local function viento(elapsed, fase)
    local t = elapsed * 0.001 * 1.9 + fase
    return math.sin(t) * 5 + math.sin(t * 2.35 + 0.8) * 5 * 0.38
end

local function dibujarLogoAnimado()
    cargarLogoAnimado()
    if not texAptos or not texTexto then return end
    local bw = ps(148)
    local bh = bw * (LOGO_REF_H / LOGO_REF_W)
    local ox = px(960) - bw * 0.5
    local oy = py(22)
    local color = tocolor(255, 255, 255, 255)
    local elapsed = getTickCount() - logoAnimTick

    local aptos = {
        x = ox + bw * LAYER_APTOS.x, y = oy + bh * LAYER_APTOS.y,
        w = bw * LAYER_APTOS.w, h = bh * LAYER_APTOS.h,
    }
    local texto = {
        x = ox + bw * LAYER_TEXTO.x, y = oy + bh * LAYER_TEXTO.y,
        w = bw * LAYER_TEXTO.w, h = bh * LAYER_TEXTO.h,
    }
    local spread = bw * 0.14
    local izqW, izqH = bw * LAYER_PIZQ.w, bh * LAYER_PIZQ.h
    local derW, derH = bw * LAYER_PDER.w, bh * LAYER_PDER.h
    local izq = {
        x = ox + bw * LAYER_PIZQ.x - spread, y = oy + bh * LAYER_PIZQ.y,
        w = izqW, h = izqH, px = izqW * 0.13, py = izqH * 0.99,
    }
    local der = {
        x = ox + bw * LAYER_PDER.x + spread, y = oy + bh * LAYER_PDER.y,
        w = derW, h = derH, px = derW * 0.61, py = derH * 0.99,
    }

    dxDrawImage(aptos.x, aptos.y, aptos.w, aptos.h, texAptos, 0, 0, 0, color, true)
    dxDrawImage(izq.x, izq.y, izq.w, izq.h, texPalmIzq, viento(elapsed, 0), izq.px, izq.py, color, true)
    dxDrawImage(der.x, der.y, der.w, der.h, texPalmDer, viento(elapsed, 3.45575), der.px, der.py, color, true)
    dxDrawImage(texto.x, texto.y, texto.w, texto.h, texTexto, 0, 0, 0, color, true)
    dxSetBlendMode("modulate_add")
    dibujarChispa(aptos, APTOS_SHINE, elapsed, tocolor(255, 225, 225, 255))
    dibujarChispa(texto, TEXTO_SHINE, elapsed, tocolor(255, 200, 200, 255))
    dxSetBlendMode("blend")
end

local function closeSelectorUI(goingToLogin)
    cancelSelectorOpenTimers()
    state.open = false
    setElementData(localPlayer, "selector:visible", false, false)
    state.creating = false
    state.selected = nil
    state.alpha = 0
    state.expecting = false
    state.hoverSlot = nil
    state.hoverCreate = nil
    state.playHover = false
    createData.focus = nil
    aviso.activa = false
    destroyCreatePreviewPed()

    removeEventHandler("onClientRender", root, renderSelector)
    showCursor(false)
    if goingToLogin then
        applySelectorHudHidden(true)
        applyAuthChat(true)
    else
        applySelectorHudHidden(false)
        applyAuthChat(false)
        triggerEvent("crp_options_default:applyHiddenHud", root)
    end
    destroyAllPeds()
    cancelPreviewLoadQueue()
    resetCameraState()
    destruirLogoAnimado()
    unlockLocalPlayerAfterSelector()
    detachSelectorHidePreRender()
end

local RED = tocolor(239, 28, 49)
local GREEN = tocolor(25, 200, 107)
local TEXT = tocolor(242, 244, 245)
local MUTED = tocolor(174, 179, 189)
local DIM = tocolor(109, 118, 130)

local function hit(x, y, w, h)
    return isCursorOn(px(x), py(y), ps(w), ps(h))
end

local L = {
    slotX = 72, slotY = 228, slotW = 400, slotH = 72, slotGap = 12,
    panelX = 1420, panelY = 150, panelW = 440, panelH = 760,
    innerX = 1448, innerW = 384,
    actionY = 836, actionH = 48,
}

local FORM = {
    name = { y = 292, h = 48 },
    age = { y = 372, h = 48 },
    gender = { y = 454, h = 44 },
    skin = { y = 530, h = 34 },
    color = { y = 596, h = 44 },
    country = { y = 674, h = 48 },
}

local function slotRect(i)
    local y = L.slotY + (i - 1) * (L.slotH + L.slotGap)
    return L.slotX, y, L.slotW, L.slotH
end

local function newRect()
    local y = L.slotY + (#state.characters * (L.slotH + L.slotGap))
    return L.slotX, y, L.slotW, 48
end

local function image(file, x, y, w, h, alpha)
    dxDrawImage(px(x), py(y), ps(w), ps(h), file, 0, 0, 0, tocolor(255, 255, 255, alpha or 255), true)
end

local function text(str, x, y, w, h, color, font, ax, ay, wrap)
    local pad = ps(8)
    dxDrawText(tostring(str or ""), px(x), py(y) - pad, px(x + w), py(y + h) + pad, color, 1, font or fontText, ax or "left", ay or "center", true, wrap and true or false, true)
end

local function caption(str, y)
    text(str, L.innerX, y, L.innerW, 18, DIM, fontValue, "left", "center")
end

local function drawChoice(id1, id2, label1, label2, current, y, h)
    local gap = 12
    local half = (L.innerW - gap) / 2
    local x2 = L.innerX + half + gap
    image("files/btn_ghost.png", L.innerX, y, half, h, current == 1 and 255 or 170)
    image("files/btn_ghost.png", x2, y, half, h, current == 2 and 255 or 170)
    text(label1, L.innerX, y, half, h, current == 1 and TEXT or DIM, fontText, "center", "center")
    text(label2, x2, y, half, h, current == 2 and TEXT or DIM, fontText, "center", "center")
    local markX = current == 1 and L.innerX or x2
    dxDrawRectangle(px(markX + 18), py(y + h - 3), ps(half - 36), math.max(1, ps(2)), RED, true)
    if hit(L.innerX, y, half, h) then state.hoverCreate = id1 end
    if hit(x2, y, half, h) then state.hoverCreate = id2 end
end

local function drawField(id, y, h, value, placeholder)
    local focus = createData.focus == id
    image(focus and "files/field_on.png" or "files/field.png", L.innerX, y, L.innerW, h)
    local shown = value ~= "" and value or placeholder
    text(shown, L.innerX + 16, y, L.innerW - 32, h, value ~= "" and TEXT or DIM, fontText, "left", "center")
    if focus and (getTickCount() % 1000) < 550 then
        local tw = dxGetTextWidth(value, 1, fontText or "default-bold")
        dxDrawRectangle(px(L.innerX + 16) + tw + 2, py(y + 14), math.max(1, ps(1)), ps(math.max(8, h - 28)), TEXT, true)
    end
    if hit(L.innerX, y, L.innerW, h) then
        state.hoverCreate = id
    end
end

local function identidadDe(c)
    local code = c and tostring(c.idUnico or "") or ""
    if code:match("^[A-Za-z][A-Za-z][A-Za-z]$") then
        return "#" .. string.upper(code)
    end
    return "#" .. tostring(c and c.characterID or "")
end

local function drawFicha(c)
    image("files/panel.png", L.panelX, L.panelY, L.panelW, L.panelH)
    text("FICHA", L.innerX, 178, L.innerW, 20, RED, fontText, "left", "center")
    local nombre = c.characterName
    local col = TEXT
        if tonumber(c.ck2) == 1 then
        nombre = "[CK2] " .. nombre
        col = RED
    end
    text(nombre, L.innerX, 206, L.innerW, 44, col, fontDisplay or fontTitle, "left", "center")
    if c.lastLogin and tostring(c.lastLogin) ~= "" and tostring(c.lastLogin) ~= "nil" then
        text("Ultima vez   " .. tostring(c.lastLogin), L.innerX, 254, L.innerW, 20, MUTED, fontValue, "left", "center")
    end

    local rows = {
        { "EFECTIVO", "$" .. formatNumber(c.money or 0), true },
        { "BANCO", "$" .. formatNumber(c.bankmoney or 0), true },
        { "IDENTIDAD", identidadDe(c) .. "    ·    " .. (tonumber(c.genero) == 1 and "Hombre" or "Mujer"), false },
        { "NACIONALIDAD", tostring(c.country or "N/A"), false },
        { "EDAD", tostring(c.edad or 0) .. " años", false },
    }
    local y = 292
    for _, row in ipairs(rows) do
        image("files/row.png", L.innerX, y, L.innerW, 56)
        text(row[1], L.innerX + 16, y + 6, L.innerW - 32, 20, DIM, fontValue, "left", "center")
        text(row[2], L.innerX + 16, y + 26, L.innerW - 32, 24, row[3] and GREEN or TEXT, fontText, "left", "center")
        y = y + 66
    end

    local blocked = tonumber(c.ck2) == 1
    local hover = hit(L.innerX, L.actionY, L.innerW, L.actionH)
    if hover then state.playHover = true end
    image("files/btn.png", L.innerX, L.actionY, L.innerW, L.actionH, blocked and 110 or 255)
    text(blocked and "NO DISPONIBLE" or "JUGAR", L.innerX, L.actionY, L.innerW, L.actionH, TEXT, fontText, "center", "center")
end

local function drawCrear()
    image("files/panel.png", L.panelX, L.panelY, L.panelW, L.panelH)
    text("REGISTRO", L.innerX, 178, L.innerW, 20, RED, fontText, "left", "center")
    text("NUEVO PERSONAJE", L.innerX, 204, L.innerW, 40, TEXT, fontDisplay or fontTitle, "left", "center")
    text("Completa los datos para entrar a la ciudad.", L.innerX, 246, L.innerW, 22, MUTED, fontValue, "left", "center")

    caption("NOMBRE Y APELLIDO", FORM.name.y - 22)
    drawField("name", FORM.name.y, FORM.name.h, createData.name, "Nombre Apellido")
    caption("EDAD", FORM.age.y - 22)
    drawField("age", FORM.age.y, FORM.age.h, createData.age, "18")

    caption("GENERO", FORM.gender.y - 22)
    drawChoice("gender1", "gender2", "HOMBRE", "MUJER", createData.gender, FORM.gender.y, FORM.gender.h)

    caption("TONO DE PIEL", FORM.skin.y - 22)
    local swGap = 10
    local swW = math.floor((L.innerW - swGap * 5) / 6)
        for i, rgb in ipairs(SKINTONE_SWATCHES) do
        local swX = L.innerX + (i - 1) * (swW + swGap)
        dxDrawRectangle(px(swX), py(FORM.skin.y), ps(swW), ps(FORM.skin.h), tocolor(rgb[1], rgb[2], rgb[3], 255), true)
        if createData.skintone == i then
            local t = 2
            dxDrawRectangle(px(swX), py(FORM.skin.y), ps(swW), math.max(1, ps(t)), RED, true)
            dxDrawRectangle(px(swX), py(FORM.skin.y + FORM.skin.h - t), ps(swW), math.max(1, ps(t)), RED, true)
            dxDrawRectangle(px(swX), py(FORM.skin.y), math.max(1, ps(t)), ps(FORM.skin.h), RED, true)
            dxDrawRectangle(px(swX + swW - t), py(FORM.skin.y), math.max(1, ps(t)), ps(FORM.skin.h), RED, true)
        end
        if hit(swX, FORM.skin.y, swW, FORM.skin.h) then
                state.hoverCreate = "skintone_" .. i
            end
        end

    caption("APARIENCIA", FORM.color.y - 22)
    drawChoice("color1", "color2", "BLANCO", "NEGRO", createData.color, FORM.color.y, FORM.color.h)

    caption("PAIS DE ORIGEN", FORM.country.y - 22)
    local abierto = createData.countryOpen
    image(abierto and "files/field_on.png" or "files/field.png", L.innerX, FORM.country.y, L.innerW, FORM.country.h)
    text(createData.country or "Seleccionar", L.innerX + 16, FORM.country.y, L.innerW - 48, FORM.country.h, createData.country and TEXT or DIM, fontText, "left", "center")
    text(abierto and "-" or "+", L.innerX + L.innerW - 36, FORM.country.y, 24, FORM.country.h, MUTED, fontText, "center", "center")
    if hit(L.innerX, FORM.country.y, L.innerW, FORM.country.h) then
            state.hoverCreate = "country_toggle"
        end

    if abierto then
        local listY = FORM.country.y + FORM.country.h + 6
            local itemH = 36
        local visible = 5
        image("files/list.png", L.innerX, listY, L.innerW, itemH * visible)
            for i = 1, #countries do
                local iy = listY + (i - 1 - createData.countryScroll) * itemH
            if iy >= listY and iy <= listY + itemH * (visible - 1) then
                local selected = createData.country == countries[i]
                if hit(L.innerX, iy, L.innerW, itemH) then
                    dxDrawRectangle(px(L.innerX), py(iy), ps(L.innerW), ps(itemH), tocolor(255, 255, 255, 16), true)
                        state.hoverCreate = "country_" .. i
                    end
                text(countries[i], L.innerX + 16, iy, L.innerW - 32, itemH, selected and TEXT or MUTED, fontText, "left", "center")
            end
        end
    else
        image("files/btn.png", L.innerX, L.actionY, L.innerW, L.actionH)
        text("CREAR PERSONAJE", L.innerX, L.actionY, L.innerW, L.actionH, TEXT, fontText, "center", "center")
        if hit(L.innerX, L.actionY, L.innerW, L.actionH) then
            state.hoverCreate = "confirm"
                end
            end
        end

local function drawAviso()
    if not aviso.activa then return end
    local now = getTickCount()
    if now > aviso.t1 then
        aviso.activa = false
        return
    end
    local dur = math.max(1, aviso.t1 - aviso.t0)
    local t = now - aviso.t0
    local fade = math.min(1, t / 180) * (t > dur - 280 and (1 - math.min(1, (t - (dur - 280)) / 280)) or 1)
    local a = math.floor(255 * fade)
    if a < 1 then return end
    local x, y, w, h = 730, 980, 460, 52
    image("files/toast.png", x, y, w, h, a)
    local marca, mr, mg, mb = "ERROR", 239, 28, 49
    if aviso.tipo == "success" then
        marca, mr, mg, mb = "LISTO", 25, 200, 107
    elseif aviso.tipo == "warning" or aviso.tipo == "info" then
        marca, mr, mg, mb = "AVISO", 201, 162, 74
    end
    text(marca, x + 16, y, 84, h, tocolor(mr, mg, mb, a), fontText, "left", "center")
    text(aviso.texto, x + 104, y + 6, w - 120, h - 12, tocolor(236, 238, 241, a), fontValue, "left", "center", true)
end

renderSelector = function()
    enforceSelectorPlayerHidden()

    local currentSx, currentSy = guiGetScreenSize()
    if currentSx ~= lastSx or currentSy ~= lastSy then
        sx, sy = currentSx, currentSy
        lastSx, lastSy = sx, sy
        updateFonts()
    end

    state.hoverSlot = nil
    state.hoverCreate = nil
    state.playHover = false

    dxDrawImage(0, 0, sx, sy, "files/bg_shadow.png", 0, 0, 0, tocolor(255, 255, 255, 255), true)
    dibujarLogoAnimado()

    text("COLOMBIA REALS", 72, 56, 480, 18, RED, fontText, "left", "center")
    text("SELECCIONAR", 72, 78, 560, 40, TEXT, fontDisplay or fontTitle, "left", "center")
    text("PERSONAJE", 72, 116, 560, 40, TEXT, fontDisplay or fontTitle, "left", "center")
    text("Elige con quién entras a la ciudad.", 72, 162, 480, 22, MUTED, fontValue, "left", "center")

    for i, v in ipairs(state.characters) do
        local x, y, w, h = slotRect(i)
        local hover = hit(x, y, w, h)
        if hover then state.hoverSlot = i end
        local selected = state.selected == i and not state.creating
        image(selected and "files/slot_on.png" or "files/slot.png", x, y, w, h, (hover or selected) and 255 or 210)
        local nombre = v.characterName
        local col = TEXT
        if tonumber(v.ck2) == 1 then
            nombre = "[CK2] " .. nombre
            col = RED
        end
        text(nombre, x + 22, y + 8, w - 44, 30, col, fontText, "left", "center")
        text(identidadDe(v), x + 22, y + 36, w - 44, 22, MUTED, fontValue, "left", "center")
    end

    if #state.characters < 3 then
        local x, y, w, h = newRect()
        local hover = hit(x, y, w, h)
        if hover then state.hoverSlot = "create" end
        image(state.creating and "files/slot_on.png" or "files/slot.png", x, y, w, h, (hover or state.creating) and 255 or 200)
        text("NUEVO PERSONAJE", x, y, w, h, TEXT, fontText, "center", "center")
    end

    if state.creating then
        drawCrear()
    elseif state.selected and state.characters[state.selected] then
        drawFicha(state.characters[state.selected])
    elseif #state.characters == 0 then
        image("files/panel.png", L.panelX, L.panelY, L.panelW, L.panelH)
        text("REGISTRO", L.innerX, 178, L.innerW, 20, RED, fontText, "left", "center")
        text("SIN PERSONAJES", L.innerX, 214, L.innerW, 40, TEXT, fontDisplay or fontTitle, "left", "center")
        text("Crea el primero para entrar a la ciudad.", L.innerX, 262, L.innerW, 24, MUTED, fontValue, "left", "center")
    end

    drawAviso()

    if state.selected and not state.creating and not swap then
        updateCamera(state.selected)
    end
end

addEventHandler("onClientClick", root, function(b,s)
    if b~="left" or s~="down" or not state.open then return end

    for i = 1, #state.characters do
        local x, y, w, h = slotRect(i)
        if hit(x, y, w, h) then
            if state.locked then
                local c = state.characters[i]
                local forcedLocal = tonumber(getElementData(localPlayer, "tjailCharID")) or 0
                if forcedLocal > 0 and tonumber(c.characterID) ~= forcedLocal then
                    mostrarAviso("error", "Tienes jail activo. Solo puedes entrar con el personaje sancionado.")
                    return
                end
            end
            destroyCreatePreviewPed()
            state.creating = false
            createData.focus = nil
            moveCameraTo(i)
            return
        end
    end

    if #state.characters < 3 then
        local x, y, w, h = newRect()
        if hit(x, y, w, h) then
            if swap then return end
            if state.locked then
                mostrarAviso("error", "Tienes jail activo. No puedes crear personajes.")
                return
            end
            state.creating = true
            state.selected = nil
            createData = {
                name = "",
                age = "",
                gender = 1,
                color = 1,
                skintone = 1,
                country = nil,
                countryOpen = false,
                countryScroll = 0,
                focus = nil
            }
            updateCreatePreviewPed()
            return
        end
    end

    if state.playHover and state.selected and not state.creating then
        local c = state.characters[state.selected]
        if not c then
            return
        end
        if tonumber(c.ck2) == 1 then
            mostrarAviso("error", "Este personaje posee CK2 y no puede ser utilizado.")
            return
        end
        selectCharacterWithPositionSave(c.characterID, c.characterName)
        closeSelectorUI()

        local attempts = 0
        setTimer(function()
            attempts = attempts + 1
            local currentCharID = tonumber(getElementData(localPlayer, "characterID")) or 0
            if currentCharID == tonumber(c.characterID) then
                triggerServerEvent("selector:applySelectedCharacterSpawn", localPlayer, c.characterID)
                return
            end
            if attempts >= 12 then
                return
            end
        end, 250, 12)
        return
    end

    if state.hoverCreate == "name" or state.hoverCreate == "age" then
        createData.focus = state.hoverCreate
        return
    end

    if state.hoverCreate == "gender1" then
        createData.gender = 1
        updateCreatePreviewPed()
        return
    end
    if state.hoverCreate == "gender2" then
        createData.gender = 2
        updateCreatePreviewPed()
        return
    end
    if state.hoverCreate == "color1" then createData.color = 1 return end
    if state.hoverCreate == "color2" then createData.color = 2 return end

    if type(state.hoverCreate) == "string" and state.hoverCreate:find("^skintone_") then
        local tone = tonumber(state.hoverCreate:sub(10))
        if tone and tone >= 1 and tone <= #SKINTONE_SWATCHES then
            createData.skintone = tone
            updateCreatePreviewPed()
        end
        return
    end

    if state.hoverCreate == "country_toggle" then
        createData.countryOpen = not createData.countryOpen
        return
    end

    if type(state.hoverCreate) == "string" and state.hoverCreate:find("country_") then
        local id = tonumber(state.hoverCreate:sub(9))
        if countries[id] then
            createData.country = countries[id]
            createData.countryOpen = false
        end
        return
    end

    if state.hoverCreate == "confirm" then
        if createData.name == "" or createData.age == "" or createData.age == "0" then
            mostrarAviso("error", "Completa el nombre y la edad.")
            return
        end
        if not createData.country then
            mostrarAviso("warning", "Selecciona una nacionalidad antes de crear el personaje.")
            return
        end
        triggerServerEvent("gui:createCharacter", localPlayer,
            createData.name,
            tonumber(createData.age),
            createData.gender,
            createData.color,
            createData.country,
            createData.skintone
        )
        return
    end

    if state.creating and createData.focus then
        createData.focus = nil
    end
end)

addEventHandler("onClientCharacter", root, function(c)
    if not createData.focus then return end
    if createData.focus == "name" then
        if c:match("[%a%s]") and #createData.name < 30 then
            createData.name = createData.name .. c
        end
    elseif createData.focus == "age" then
        if c:match("[%d]") and #createData.age < 2 then
            createData.age = createData.age .. c
        end
    end
end)

addEventHandler("onClientKey", root, function(k,p)
    if not p then return end
    if createData.countryOpen then
        if k == "mouse_wheel_down" then
            createData.countryScroll = math.min(createData.countryScroll+1,#countries-5)
        elseif k == "mouse_wheel_up" then
            createData.countryScroll = math.max(createData.countryScroll-1,0)
        end
    end
    if state.open then cancelEvent() end
    if not createData.focus then return end
    cancelEvent()
    if k == "backspace" then
        if createData.focus == "name" then
            createData.name = createData.name:sub(1,-2)
        elseif createData.focus == "age" then
            createData.age = createData.age:sub(1,-2)
        end
    end
end)

addEvent("players:spawnscreen", true)
addEventHandler("players:spawnscreen", root, function()
    if state.open then
        closeSelectorUI(true)
    end
end)

addEvent("players:characters", true)
addEventHandler("players:characters", root, function(chars)
    local charID = tonumber(getElementData(localPlayer, "characterID")) or 0
    if not state.expecting and not state.open then
        return
    end
    state.expecting = false

    local normalized = {}
    for i, c in ipairs(chars or {}) do
        table.insert(normalized, {
            characterID = c.characterID,
            characterName = c.characterName,
            idUnico = c.idUnico,
            genero = c.genero,
            edad = c.edad,
            country = c.country or "N/A",
            money = tonumber(c.money) or 0,
            bankmoney = tonumber(c.banco) or tonumber(c.bank) or 0,
            ck2 = tonumber(c.ck2) or tonumber(c.CK2) or 0,
            lastLogin = c.lastLogin,
        })
    end

    state.characters = normalized
    state.selected = 1
    state.creating = false
    state.open = true
    state.alpha = 0
    applySelectorHudHidden(true)
    showCursor(true)
    applyAuthChat(true)

    lockLocalPlayerForSelector()

    removeEventHandler("onClientRender", root, renderSelector)
    addEventHandler("onClientRender", root, renderSelector)

    cancelSelectorOpenTimers()
    selectorOpenTimer = setTimer(function()
        selectorOpenTimer = nil
        if not state.open then
            return
        end

        fadeCamera(false, 0)
        destroyAllPeds()
        cancelPreviewLoadQueue()
        resetCameraState()
        setupSelectorCamera()

        local previewEntries = {}
        for i, c in ipairs(state.characters) do
            previewEntries[#previewEntries + 1] = { characterID = c.characterID, index = i }
        end
        triggerServerEvent("selector:requestAllCharacterPreviews", localPlayer, previewEntries)

        setTimer(function()
            if state.open then
                fadeCamera(true, 0.35)
            end
        end, 100, 1)
    end, SELECTOR_SCENE_SETUP_DELAY_MS, 1)

    local function handleForced(forcedChar)
        forcedChar = tonumber(forcedChar) or 0
        if forcedChar and forcedChar > 0 then
            for i, c in ipairs(state.characters) do
                if tonumber(c.characterID) == tonumber(forcedChar) then
                    state.selected = i
                    local sel = state.characters[i]
                    if sel then
                        selectCharacterWithPositionSave(sel.characterID, sel.characterName)
                        closeSelectorUI()

                        setTimer(function()
                            local attempts = 0
                            setTimer(function()
                                attempts = attempts + 1
                                local currentCharID = tonumber(getElementData(localPlayer, "characterID")) or 0
                                if currentCharID == tonumber(sel.characterID) then
                                    triggerServerEvent("selector:applySelectedCharacterSpawn", localPlayer, sel.characterID)
                                    return
                                end
                            end, 250, 12)
                        end, 100, 1)
                    end
                    break
                end
            end
        end
    end

    local forcedLocal = tonumber(getElementData(localPlayer, "tjailCharID")) or 0
    if forcedLocal and forcedLocal > 0 then
        handleForced(forcedLocal)
    else
        triggerServerEvent("sanciones:requestForcedChar", localPlayer)
    end
end)

addEvent("selector:receiveAllCharacterPreviews", true)
addEventHandler("selector:receiveAllCharacterPreviews", root, function(payloads)
    if not state.open then return end
    enqueueCharacterPreviews(payloads)
end)

addEvent("selector:receiveSkinAndClothes", true)
addEventHandler("selector:receiveSkinAndClothes", root, function(payloadOrSkin, legacyIndex, legacyClothes)
    if not state.open then return end
    local payload = normalizePreviewPayload(payloadOrSkin, legacyIndex, legacyClothes)
    local index = tonumber(payload.index)
    if not index or index < 1 or index > 3 then return end
    applyPreviewPedCore(payload, index == state.selected)
end)

addEvent("players:characterCreationResult", true)
addEventHandler("players:characterCreationResult", localPlayer, function(code, newChar)
    if code == 0 then
        createData = {
            name = "",
            age = "",
            gender = 1,
            color = 1,
            skintone = 1,
            country = nil,
            countryOpen = false,
            countryScroll = 0,
            focus = nil
        }
        state.creating = false
        mostrarAviso("success", "Personaje creado.")
        destroyCreatePreviewPed()

        if newChar and type(newChar) == "table" and newChar.characterID then
            table.insert(state.characters, newChar)
            local freeSlot = findNextFreeSlot()
            triggerServerEvent("selector:requestSkinAndClothes", localPlayer, newChar.characterID, freeSlot)
        else
            state.expecting = true
            attachSelectorHidePreRender()
            triggerServerEvent("players:requestCharacters", localPlayer)
        end
    elseif code == 3 then
        mostrarAviso("error", "No puedes crear más de 3 personajes.")
    elseif code == 1 then
        mostrarAviso("error", "Ese nombre de personaje ya existe. Elige otro.")
    elseif code == 2 then
        mostrarAviso("error", "No se pudo crear el personaje. Avisa a un administrador.")
    end
end)

function openCharacterSelector()
    if state.open then
        removeEventHandler("onClientRender", root, renderSelector)
        destroyAllPeds()
        cancelPreviewLoadQueue()
        resetCameraState()
        state.open = false
    end

    local tj = tonumber(getElementData(localPlayer, "tjail")) or 0
    local aj = tonumber(getElementData(localPlayer, "ajail")) or 0
    local forced = tonumber(getElementData(localPlayer, "tjailCharID")) or 0

    if (tj and tj > 0) or (aj and aj > 0) then
        if forced and forced > 0 then
            outputChatBox("Tienes jail activo. Ser?s conectado con el personaje sancionado.", 255, 140, 0)
            if exports.players and exports.players.selectCharacter then
                selectCharacterWithPositionSave(forced, "Personaje sancionado")
            else
                triggerServerEvent("sanciones:requestForcedChar", localPlayer)
            end
            return
        else
            outputChatBox("No puedes cambiar de personaje mientras est?s en jail.", 255, 0, 0)
            return
        end
    end

    applySelectorHudHidden(true)
    saveRealPositionBeforeCharSwitch()
    lockLocalPlayerForSelector()
    showCursor(false)
    applyAuthChat(true)

    state.expecting = true
    attachSelectorHidePreRender()
    triggerServerEvent("players:requestCharacters", localPlayer)
end

--addCommandHandler("changechar", function()
    --local tj = tonumber(getElementData(localPlayer, "tjail")) or 0
    --local aj = tonumber(getElementData(localPlayer, "ajail")) or 0
    --if (tj and tj > 0) or (aj and aj > 0) then
        --outputChatBox("No puedes cambiar de personaje mientras est?s en jail.", 255, 0, 0)
        --return
    --end
    --openCharacterSelector()
--end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    local charID = tonumber(getElementData(localPlayer, "characterID")) or 0
    if charID <= 0 then
        setTimer(function()
            if (tonumber(getElementData(localPlayer, "characterID")) or 0) <= 0 then
                openCharacterSelector()
            end
        end, 500, 1)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    cancelSelectorOpenTimers()
    cancelPreviewLoadQueue()
    unlockLocalPlayerAfterSelector()
    resetCameraState()
    destroyAllPeds()
end)
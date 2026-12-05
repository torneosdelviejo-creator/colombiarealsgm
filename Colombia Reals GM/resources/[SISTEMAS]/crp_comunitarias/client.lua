local C = ComunitariasConfig
local sw, sh = guiGetScreenSize()
local state = nil
local renderOn = false
local pickStarted = 0
local fontTitle = dxCreateFont(":crp_hud_pro/assets/fonts/hud-medium.ttf", 12, false, "cleartype") or "default-bold"
local fontCount = dxCreateFont(":crp_hud_pro/assets/fonts/hud-medium.ttf", 20, false, "cleartype") or "default-bold"
local fontHint = dxCreateFont(":crp_hud_pro/assets/fonts/hud-regular.ttf", 11, false, "cleartype") or "default"
local texPanel = dxCreateTexture("assets/panel.png", "argb", true, "clamp")
local texTrack = dxCreateTexture("assets/bar_track.png", "argb", true, "clamp")
local texFill = dxCreateTexture("assets/bar_fill.png", "argb", true, "clamp")
local texIcon = dxCreateTexture("assets/icon_trash.png", "argb", true, "clamp")

local function attachHandBag(obj)
    if not isElement(obj) or getElementData(obj, "comunitariaHand") ~= 1 then
        return
    end
    local ped = getElementData(obj, "comunitariaCarryPed")
    local cfg = C.hand or {}
    if not isElement(ped) then
        return
    end
    local res = getResourceFromName("crp_attach")
    if not res or getResourceState(res) ~= "running" or not exports.crp_attach or not exports.crp_attach.attach then
        return
    end
    if exports.crp_attach.isAttached and exports.crp_attach:isAttached(obj) then
        return
    end
    setElementInterior(obj, getElementInterior(ped))
    setElementDimension(obj, getElementDimension(ped))
    pcall(function()
        exports.crp_attach:attach(obj, ped, cfg.bone or "right-hand", cfg.x or 0.18, cfg.y or 0, cfg.z or 0.18, cfg.rx or -90, cfg.ry or 0, cfg.rz or 0)
    end)
end

local function refreshHandBags()
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        if getElementData(obj, "comunitariaHand") == 1 then
            attachHandBag(obj)
        end
    end
end

local function isOwnLitter(obj)
    return isElement(obj)
        and getElementData(obj, "crp_target:profile") == "bolsa_comunitaria"
        and getElementData(obj, "comunitariaOwner") == localPlayer
end

local function nearestLitter()
    local px, py, pz = getElementPosition(localPlayer)
    local best, bestDist = nil, nil
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        if isOwnLitter(obj) then
            local ox, oy, oz = getElementPosition(obj)
            local dist = getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz)
            if not bestDist or dist < bestDist then
                best = obj
                bestDist = dist
            end
        end
    end
    return best
end

local function drawGuide()
    if not state or state.picking or state.dumping then
        return
    end
    local tx, ty, tz
    if state.holding and C.bin then
        tx, ty, tz = C.bin.x, C.bin.y, C.bin.z + 0.7
    else
        local obj = nearestLitter()
        if not isElement(obj) then
            return
        end
        tx, ty, tz = getElementPosition(obj)
        tz = tz + 0.2
    end
    local px, py, pz = getPedBonePosition(localPlayer, 3)
    if not px then
        px, py, pz = getElementPosition(localPlayer)
        pz = pz + 0.9
    end
    dxDrawLine3D(px, py, pz, tx, ty, tz, tocolor(255, 42, 42, 180), 2.2)
    dxDrawLine3D(tx, ty, tz - 0.15, tx, ty, tz + 0.55, tocolor(255, 255, 255, 210), 3)
end

local function drawHud()
    if not state then
        return
    end
    drawGuide()
    local hint = "Recoge la basura. La línea te marca cuál."
    local busyMs = nil
    if state.dumping then
        hint = "Tirando la bolsa en el contenedor"
        busyMs = tonumber(C.dumpMs) or 3000
    elseif state.picking then
        hint = "Recogiendo basura"
        busyMs = tonumber(C.pickMs) or 5000
    elseif state.holding then
        hint = "Lleva la bolsa al contenedor"
    end
    local w, h = 462, 106
    local x = (sw - w) / 2
    local y = math.floor(sh * 0.17)
    if texPanel then
        dxDrawImage(x, y, w, h, texPanel, 0, 0, 0, tocolor(255, 255, 255, 245), true)
    end
    local icon = 40
    local iy = y + (h - icon) / 2 - (busyMs and 8 or 0)
    if texIcon then
        dxDrawImage(x + 18, iy, icon, icon, texIcon, 0, 0, 0, tocolor(255, 255, 255, 245), true)
    end
    local tx = x + 18 + icon + 14
    dxDrawText("COMUNITARIAS", tx, y + 14, x + w - 20, y + 32, tocolor(189, 189, 189, 235), 1, fontTitle, "left", "center", false, false, true)
    dxDrawText(tostring(state.left) .. "  /  " .. tostring(state.total), tx, y + 30, x + w - 20, y + 58, tocolor(255, 255, 255, 255), 1, fontCount, "left", "center", false, false, true)
    dxDrawText(hint, tx, y + 56, x + w - 20, y + 76, tocolor(189, 189, 189, 230), 1, fontHint, "left", "center", false, false, true)
    if busyMs and texTrack and texFill then
        local pct = math.max(0, math.min(1, (getTickCount() - pickStarted) / busyMs))
        local bw, bh = w - (tx - x) - 20, 8
        local bx, by = tx, y + h - 18
        dxDrawImage(bx, by, bw, bh, texTrack, 0, 0, 0, tocolor(255, 255, 255, 230), true)
        if pct > 0.02 then
            dxDrawImageSection(bx, by, bw * pct, bh, 0, 0, 560 * pct, 10, texFill, 0, 0, 0, tocolor(255, 255, 255, 245), true)
        end
    end
end

local function setRender(on)
    if on and not renderOn then
        addEventHandler("onClientRender", root, drawHud)
        renderOn = true
    elseif not on and renderOn then
        removeEventHandler("onClientRender", root, drawHud)
        renderOn = false
    end
end

local cancelBound = false
local moveKeys = { "forwards", "backwards", "left", "right", "jump" }

local function cancelPickup()
    if not state then
        return
    end
    if state.picking then
        triggerServerEvent("comunitaria:cancel", resourceRoot)
    elseif state.dumping then
        triggerServerEvent("comunitaria:cancelDump", resourceRoot)
    end
end

local function setCancelBinds(on)
    if on and not cancelBound then
        for i = 1, #moveKeys do
            bindKey(moveKeys[i], "down", cancelPickup)
        end
        cancelBound = true
    elseif not on and cancelBound then
        for i = 1, #moveKeys do
            unbindKey(moveKeys[i], "down", cancelPickup)
        end
        cancelBound = false
    end
end

addEvent("comunitaria:sync", true)
addEventHandler("comunitaria:sync", resourceRoot, function(data)
    local wasPicking = state and state.picking
    local wasDumping = state and state.dumping
    if type(data) ~= "table" then
        state = nil
        setRender(false)
        setCancelBinds(false)
        return
    end
    state = data
    if (state.picking and state.picking ~= wasPicking) or (state.dumping and not wasDumping) then
        pickStarted = getTickCount()
    elseif not state.picking and not state.dumping then
        pickStarted = 0
    end
    setCancelBinds((state.picking or state.dumping) and true or false)
    setRender(true)
end)

local PROFILE_ID = "bolsa_comunitaria"

local function registerProfile()
    local res = getResourceFromName("cr_target")
    if not res or getResourceState(res) ~= "running" or not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return false
    end
    local bagOk = exports.cr_target:registerTargetProfile(PROFILE_ID, {
        label = "Basura",
        subtitle = "Servicio comunitario",
        headerIcon = "icon_info",
        maxDistance = 3.2,
        options = {
            {
                id = "recoger_bolsa",
                label = "Recoger basura",
                description = "Tarda 5 segundos. La juntas en una bolsa.",
                icon = "icon_chevron",
                clientEvent = "comunitaria:pickup",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    }) == true
    local binOk = exports.cr_target:registerTargetProfile("contenedor_comunitario", {
        label = "Contenedor",
        subtitle = "Servicio comunitario",
        headerIcon = "icon_info",
        maxDistance = 3.4,
        options = {
            {
                id = "tirar_bolsa",
                label = "Tirar bolsa",
                description = "Tarda 3 segundos.",
                icon = "icon_chevron",
                clientEvent = "comunitaria:dump",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    }) == true
    return bagOk and binOk
end

addEvent("comunitaria:dump", true)
addEventHandler("comunitaria:dump", root, function()
    if not state or not state.holding or state.dumping or state.picking then
        outputChatBox("Primero recoge una bolsa.", 255, 180, 80)
        return
    end
    triggerServerEvent("comunitaria:tirar", resourceRoot)
end)

addEvent("comunitaria:pickup", true)
addEventHandler("comunitaria:pickup", root, function(element)
    if not state or state.picking or not isElement(element) then
        return
    end
    if state.holding or state.dumping then
        outputChatBox("Primero tira la bolsa en el contenedor.", 255, 180, 80)
        return
    end
    if getElementData(element, "comunitariaOwner") ~= localPlayer then
        outputChatBox("Esa basura no es tuya. Sigue la línea roja.", 255, 180, 80)
        return
    end
    local idx = tonumber(getElementData(element, "comunitariaIdx"))
    if not idx then
        return
    end
    triggerServerEvent("comunitaria:start", resourceRoot, idx)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    registerProfile()
    refreshHandBags()
end)

addEventHandler("onClientResourceStart", root, function(started)
    if getResourceName(started) == "cr_target" or getResourceName(started) == "crp_attach" then
        registerProfile()
        refreshHandBags()
    end
end)

local seatPending = {}
local seatTries = {}

local function requestSeat(obj)
    if not isElement(obj) or seatPending[obj] or getElementData(obj, "comunitariaSeated") == 1 then
        return
    end
    if getElementData(obj, "crp_target:profile") ~= "bolsa_comunitaria" then
        return
    end
    local spotZ = tonumber(getElementData(obj, "comunitariaSpotZ"))
    if not spotZ then
        return
    end
    local _, _, minZ, _, _, maxZ = getElementBoundingBox(obj)
    if not minZ or (minZ == 0 and maxZ == 0) then
        local tries = seatTries[obj] or 0
        if tries < 8 then
            seatTries[obj] = tries + 1
            setTimer(requestSeat, 300, 1, obj)
        end
        return
    end
    seatTries[obj] = nil
    seatPending[obj] = true
    triggerServerEvent("comunitaria:seat", resourceRoot, obj, spotZ - minZ)
end

local function seatStreamedLitter()
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        requestSeat(obj)
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(seatStreamedLitter, 500, 1)
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) ~= "object" then
        return
    end
    if getElementData(source, "comunitariaHand") == 1 then
        attachHandBag(source)
    end
    requestSeat(source)
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if getElementType(source) ~= "object" then
        return
    end
    if dataName == "comunitariaSeated" then
        seatPending[source] = nil
    elseif dataName == "crp_target:profile" then
        setTimer(requestSeat, 200, 1, source)
    elseif dataName == "comunitariaHand" or dataName == "comunitariaCarryPed" then
        attachHandBag(source)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    setRender(false)
    setCancelBinds(false)
end)

local alturaOpen = false
local alturaValue = 0
local alturaRender = false
local alturaHits = {}

local function drawAltura()
    if not alturaOpen then
        return
    end
    local w, h = 300, 156
    local x = (sw - w) / 2
    local y = math.floor(sh * 0.58)
    dxDrawRectangle(x, y, w, h, tocolor(18, 18, 18, 240), true)
    dxDrawRectangle(x, y, w, 2, tocolor(255, 42, 42, 255), true)
    dxDrawText("Altura de la basura", x, y + 10, x + w, y + 30, tocolor(255, 255, 255, 255), 1, fontTitle, "center", "center", false, false, true)
    dxDrawText(string.format("%+.0f cm", alturaValue * 100), x, y + 32, x + w, y + 64, tocolor(255, 42, 42, 255), 1, fontCount, "center", "center", false, false, true)
    local labels = { { "-5 cm", -0.05 }, { "-1 cm", -0.01 }, { "+1 cm", 0.01 }, { "+5 cm", 0.05 } }
    alturaHits = {}
    local bw, gap = 64, 8
    local total = #labels * bw + (#labels - 1) * gap
    local bx = x + (w - total) / 2
    local by = y + 74
    for i = 1, #labels do
        local rx = bx + (i - 1) * (bw + gap)
        dxDrawRectangle(rx, by, bw, 28, tocolor(30, 30, 30, 255), true)
        dxDrawRectangle(rx, by + 27, bw, 1, tocolor(255, 42, 42, 200), true)
        dxDrawText(labels[i][1], rx, by, rx + bw, by + 28, tocolor(255, 255, 255, 255), 1, fontHint, "center", "center", false, false, true)
        alturaHits[#alturaHits + 1] = { rx, by, bw, 28, labels[i][2] }
    end
    local cx, cy, cw, ch = x + 16, y + 114, w - 32, 28
    dxDrawRectangle(cx, cy, cw, ch, tocolor(30, 30, 30, 255), true)
    dxDrawText("Cerrar", cx, cy, cx + cw, cy + ch, tocolor(189, 189, 189, 255), 1, fontHint, "center", "center", false, false, true)
    alturaHits[#alturaHits + 1] = { cx, cy, cw, ch, "close" }
end

local function setAlturaRender(on)
    if on and not alturaRender then
        addEventHandler("onClientRender", root, drawAltura)
        alturaRender = true
    elseif not on and alturaRender then
        removeEventHandler("onClientRender", root, drawAltura)
        alturaRender = false
    end
end

addEvent("comunitaria:altura", true)
addEventHandler("comunitaria:altura", resourceRoot, function(value)
    alturaValue = tonumber(value) or 0
    alturaOpen = true
    showCursor(true)
    setAlturaRender(true)
end)

addEventHandler("onClientClick", root, function(button, stateClick)
    if not alturaOpen or button ~= "left" or stateClick ~= "down" then
        return
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return
    end
    cx, cy = cx * sw, cy * sh
    for i = 1, #alturaHits do
        local hit = alturaHits[i]
        if cx >= hit[1] and cx <= hit[1] + hit[3] and cy >= hit[2] and cy <= hit[2] + hit[4] then
            if hit[5] == "close" then
                alturaOpen = false
                showCursor(false)
                setAlturaRender(false)
            else
                triggerServerEvent("comunitaria:altura:set", resourceRoot, hit[5])
            end
            cancelEvent()
            return
        end
    end
end)

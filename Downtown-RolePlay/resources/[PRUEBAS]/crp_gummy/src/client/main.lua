local RES = getResourceName(getThisResource())

local function asset(rel)
    return ":" .. RES .. "/assets/images/" .. rel
end

local UI = {
    panelBackground = asset("fondo_gummy.png"),
    chipActive = asset("chip_active.png"),
    chipIdle = asset("chip_idle.png"),
    chipDone = asset("chip_done.png"),
    slotTray = asset("slot_tray.png"),
    slotPaper = asset("slot_paper.png"),
    slotTargetTray = asset("slot_target_tray.png"),
    slotTargetPaper = asset("slot_target_paper.png"),
    slotInv = asset("slot_inv.png"),
    slotInvHover = asset("slot_inv_hover.png"),
    slotInvActive = asset("slot_inv_active.png"),
    btnClose = asset("btn_close.png"),
    btnCloseHover = asset("btn_close_hover.png"),
}

local ASSET = {
    trituradora = asset("trituradora.png"),
    mezcladora = asset("mezcladora.png"),
    refrigerador = asset("refrigerador.png"),
    selladora = asset("selladora.png"),
    bandeja = asset("bandeja.png"),
    paca = asset("paca_weed.png"),
    trituradora_llena = asset("trituradora_llena.png"),
    trituradora_llena_bandeja = asset("trituradora_llena_bandeja.png"),
    trituradora_produciendo = asset("trituradora_produciendo.png"),
    trituradora_final = asset("trituradora_producido_final.png"),
    bandeja_ground = asset("bandeja_weed_triturado.png"),
    mezcladora_material = asset("mezcladora_material.png"),
    saborizante = asset("saborizante.png"),
    gelatina = asset("gelatina.png"),
    molde = asset("molde.png"),
    cuchara_vacia = asset("cuchara_vacia.png"),
    cuchara_llena = asset("cuchara_llena.png"),
    bolsa_vacia = asset("gomitas_bolsa_vacia.png"),
    unidad_gomita = asset("unidad_gomita.png"),
}

local C = GummyConfig
local COOLING_BATCH_SIZE = C.COOLING_BATCH_SIZE
local COOLING_MAX_UNITS = C.COOLING_MAX_UNITS
local MOLDS_PER_PACA = C.MOLDS_PER_PACA
local MAX_MOLDS = C.MAX_MOLDS
local BAG_MAX_UNITS = C.BAG_MAX_UNITS

local function coolingHasBatchRoom(s)
    return (s.coolingUnits or 0) + COOLING_BATCH_SIZE <= COOLING_MAX_UNITS
end

for i = 0, COOLING_MAX_UNITS do
    ASSET["estacion_" .. i] = asset("estacion_enfriamiento_" .. i .. "_unidades.png")
end

for i = 1, BAG_MAX_UNITS do
    ASSET["bolsa_" .. i] = asset("gomitas_bolsa_unidad_" .. i .. ".png")
    ASSET["selladora_bolsa_" .. i] = asset("selladora_bolsa_" .. i .. "_unidad.png")
    ASSET["selladora_sellada_" .. i] = asset("selladora_bolsa_sellada_" .. i .. "_unidad.png")
end

for i = 1, 4 do
    ASSET["refrigerador_" .. i] = asset("refrigerador_bandeja_" .. i .. ".png")
end

for i = 1, 12 do
    ASSET["molde_llenando_" .. i] = asset("molde_llenando_puesto_" .. i .. ".png")
    ASSET["molde_lleno_" .. i] = asset("molde_lleno_puesto_" .. i .. ".png")
end

local SPOON_CURSOR_SIZE = 56
local GUMMY_DRAG_SIZE = 52
local MOLD_DRAG_W = 100
local MOLD_DRAG_H = 68

local BASE_PANEL_W = 800
local BASE_PANEL_H = 673
local BASE_BAG_SLOT_W = 108
local SCREEN_FIT = 0.88
local UI_SIZE_MULT = 1.0
local MIN_UI_SCALE = 0.5
local MAX_UI_SCALE = 1.06

local COL = {
    white = tocolor(255, 255, 255, 255),
    bg150 = tocolor(0, 0, 0, 150),
    text = tocolor(230, 255, 230, 255),
    textDim = tocolor(180, 190, 180, 255),
    textTeam = tocolor(120, 200, 255, 255),
    textHint = tocolor(120, 255, 160, 255),
    textStep = tocolor(255, 210, 90, 255),
    card = tocolor(25, 28, 33, 220),
    accent = tocolor(220, 50, 50, 240),
    progressBg = tocolor(35, 18, 18, 220),
    progressFill = tocolor(220, 45, 45, 255),
    labelInv = tocolor(185, 195, 185, 255),
    labelInvDim = tocolor(110, 120, 110, 255),
}

local ITEM_LABELS = {
    paca = "Paca de weed",
    saborizante = "Saborizante",
    gelatina = "Gelatina",
    bolsa_vacia = "Bolsa vacía",
}

local ITEM_SHORT = {
    paca = "Paca",
    saborizante = "Sabor",
    gelatina = "Gela",
    bolsa_vacia = "Bolsa",
}

local function inBox(mx, my, x, y, w, h)
    return mx and my and mx >= x and mx <= x + w and my >= y and my <= y + h
end

local fileExistsCache = {}
local uiReady = {}
local renderHooked = false

local ui = {
    active = false,
    scale = 1,
    _fontTitleSize = nil,
    _fontSmallSize = nil,
    layout = {},
    scaled = {},
    stationId = nil,
    tableElement = nil,
    fontTitle = nil,
    fontSmall = nil,
    px = 0, py = 0, pw = 0, ph = 0,
    sw = 0, sh = 0,
    closeX = 0, closeY = 0, closeS = 28,
    slots = {},
    drag = { active = false, key = nil, ox = 0, oy = 0 },
    progressDisplay = nil,
    fillAnimUntil = 0,
    fillAnimSlot = nil,
    syncServerTick = 0,
    syncClientTick = 0,
    state = {},
    hoverInv = nil,
    animMode = nil,
    mouseHeld = false,
    bagEject = nil,
}

local function uiScale(v)
    return math.max(1, math.floor(v * (ui.scale or 1) + 0.5))
end

local function ensureLayoutFonts()
    local titleSize = math.max(8, math.floor(12 * (ui.scale or 1) + 0.5))
    local smallSize = math.max(7, math.floor(10 * (ui.scale or 1) + 0.5))
    if ui._fontTitleSize ~= titleSize then
        if isElement(ui.fontTitle) then destroyElement(ui.fontTitle) end
        ui.fontTitle = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", titleSize) or "default-bold"
        ui._fontTitleSize = titleSize
    end
    if ui._fontSmallSize ~= smallSize then
        if isElement(ui.fontSmall) then destroyElement(ui.fontSmall) end
        ui.fontSmall = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", smallSize) or "default-bold"
        ui._fontSmallSize = smallSize
    end
end

local function now() return getTickCount() end

local function cachedFileExists(path)
    path = tostring(path or "")
    if path == "" then return false end
    local cached = fileExistsCache[path]
    if cached == nil then
        cached = fileExists(path) == true
        fileExistsCache[path] = cached
    end
    return cached
end

local function postGui(postGUI)
    return postGUI ~= false
end

local function fastRect(x, y, w, h, color, postGUI)
    dxDrawRectangle(x, y, w, h, color, postGui(postGUI))
end

local function drawText(text, x1, y1, x2, y2, color, font, alignX, alignY, clip)
    if not text or text == "" then return end
    dxDrawText(text, x1, y1, x2, y2, color, 1, font or "default-bold", alignX or "left", alignY or "center", clip == true, false, postGui(true))
end

local function drawImage(path, x, y, w, h, alpha, postGUI)
    alpha = alpha or 255
    if cachedFileExists(path) then
        dxDrawImage(x, y, w, h, path, 0, 0, 0, tocolor(255, 255, 255, alpha), postGui(postGUI))
        return true
    end
    fastRect(x, y, w, h, COL.card, postGUI)
    return false
end

local function drawImageFit(path, x, y, w, h, alpha, postGUI)
    local pad = (ui.scaled and ui.scaled.imagePad) or uiScale(6)
    local size = math.max(uiScale(16), math.min(w, h) - pad * 2)
    return drawImage(path, x + (w - size) * 0.5, y + (h - size) * 0.5, size, size, alpha, postGUI)
end

local BAG_EJECT_MS = 1200

local function easeOutQuad(t)
    return 1 - (1 - t) * (1 - t)
end

local function easeInQuad(t)
    return t * t
end

local function startBagEject(units)
    if not ui.active or not ui.slots.sealer then
        return
    end
    local sl = ui.slots.sealer
    ui.bagEject = {
        start = now(),
        duration = BAG_EJECT_MS,
        units = math.max(1, math.min(BAG_MAX_UNITS, tonumber(units) or 1)),
        sx = sl.x + sl.w * 0.5,
        sy = sl.y + sl.h * 0.42,
    }
end

local function drawBagEject()
    local e = ui.bagEject
    if not e then
        return
    end
    local t = (now() - e.start) / e.duration
    if t >= 1 then
        ui.bagEject = nil
        return
    end

    local x, y
    local size = (ui.scaled and ui.scaled.bagEject) or uiScale(54)
    local lift = uiScale(72)
    local drop = uiScale(88)
    local wobble = uiScale(10)
    if t < 0.42 then
        local p = easeOutQuad(t / 0.42)
        x = e.sx
        y = e.sy - lift * p
    else
        local p = easeInQuad((t - 0.42) / 0.58)
        x = e.sx + math.sin(p * math.pi) * wobble
        y = e.sy - lift + drop * p
    end

    local alpha = 255
    if t > 0.82 then
        alpha = math.floor(255 * (1 - (t - 0.82) / 0.18))
    end

    local img = ASSET["bolsa_" .. e.units] or ASSET.bolsa_vacia
    drawImageFit(img, x - size * 0.5, y - size * 0.5, size, size, alpha, true)
end

local function drawUiTexture(readyKey, path, x, y, w, h, alpha)
    if uiReady[readyKey] and path then
        dxDrawImage(x, y, w, h, path, 0, 0, 0, tocolor(255, 255, 255, alpha or 255), postGui(true))
        return true
    end
    return false
end

local function cursorPos()
    if not isCursorShowing() then return nil, nil end
    local cx, cy = getCursorPosition()
    if not cx then return nil, nil end
    return cx * ui.sw, cy * ui.sh
end

local function warmupAssets()
    for key, path in pairs(UI) do
        uiReady[key] = cachedFileExists(path)
    end
    for _, path in pairs(ASSET) do
        cachedFileExists(path)
    end
end

local function requestAction(action, arg)
    if not ui.stationId then return end
    triggerServerEvent("crp_gummy:action", localPlayer, ui.stationId, action, arg)
end

local function serverNow()
    if not ui.syncServerTick then return now() end
    return ui.syncServerTick + (now() - (ui.syncClientTick or now()))
end

local function actionBlockedByProgress(action, progress)
    if not progress then return false end
    local t = progress.type
    if t == "grind" then return action == "start_grind" or action == "load_paca" or action == "attach_tray_grinder" end
    if t == "mix" then return action == "start_mix" end
    if t == "pour" then return action == "pour_mold" end
    if t == "seal" then return action == "start_seal" end
    return false
end

local function liveProgress()
    local progress = ui.state and ui.state.progress
    if not progress then
        return nil
    end
    local shown = ui.progressDisplay
    if shown and shown.endTick and serverNow() >= shown.endTick then
        return nil
    end
    return progress
end

local function isActionBlocked(action)
    return actionBlockedByProgress(action, liveProgress())
end

local function stopGummyAnim()
    ui.animMode = nil
    setPedAnimation(localPlayer)
end

local function setGummyAnimIdle()
    if ui.animMode == "idle" then
        return
    end
    ui.animMode = "idle"
    setPedAnimation(localPlayer, C.ANIM_IDLE_BLOCK, C.ANIM_IDLE_NAME, -1, true, false, false, false)
end

local function setGummyAnimActive()
    if ui.animMode == "active" then
        return
    end
    ui.animMode = "active"
    setPedAnimation(localPlayer, C.ANIM_ACTIVE_BLOCK, C.ANIM_ACTIVE_NAME, -1, true, false, false, false)
end

local function isGummyWorking()
    if not ui.active then
        return false
    end
    if ui.mouseHeld or ui.drag.active then
        return true
    end
    if ui.progressDisplay then
        return true
    end
    if ui.fillAnimSlot and ui.progressDisplay and ui.progressDisplay.endTick then
        return true
    end
    if ui.bagEject then
        return true
    end
    return false
end

local function refreshGummyAnim()
    if not ui.active then
        return
    end
    if isGummyWorking() then
        setGummyAnimActive()
    else
        setGummyAnimIdle()
    end
end

local function applySync(payload)
    if not payload then return end
    ui.state = payload
    ui.state.workers = payload.workers or {}
    ui.state.materials = payload.materials or {}
    ui.syncServerTick = payload.serverTick or now()
    ui.syncClientTick = now()

    if payload.progress and payload.progress.endTick then
        local prog = payload.progress
        local endTick = tonumber(prog.endTick) or 0
        local startTick = tonumber(prog.startTick)
        local duration = tonumber(prog.duration)
        if not startTick or not duration then
            local remaining = math.max(1, endTick - (payload.serverTick or ui.syncServerTick or now()))
            duration = duration or remaining
            startTick = endTick - duration
        end

        if not ui.progressDisplay or ui.progressDisplay.endTick ~= endTick then
            ui.progressDisplay = {
                label = prog.label or "",
                endTick = endTick,
                startTick = startTick,
                duration = duration,
                type = prog.type,
            }
            if prog.type == "pour" and prog.extra then
                ui.fillAnimSlot = prog.extra.slot
            end
        else
            ui.progressDisplay.label = prog.label or ui.progressDisplay.label
        end
    else
        ui.progressDisplay = nil
        ui.fillAnimSlot = nil
    end
    refreshGummyAnim()
end

local function syncHandlers(attach)
    if attach and not renderHooked then
        addEventHandler("onClientRender", root, onRender)
        addEventHandler("onClientClick", root, onClick)
        addEventHandler("onClientKey", root, onKey)
        renderHooked = true
    elseif not attach and renderHooked then
        removeEventHandler("onClientRender", root, onRender)
        removeEventHandler("onClientClick", root, onClick)
        removeEventHandler("onClientKey", root, onKey)
        renderHooked = false
    end
end

local function setupCamera()
    if not isElement(ui.tableElement) then
        return
    end
    local px, py, pz = getElementPosition(localPlayer)
    local tx, ty, tz = getElementPosition(ui.tableElement)
    local dx, dy = tx - px, ty - py
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist > 0.01 then
        dx, dy = dx / dist, dy / dist
    else
        local rot = math.rad(getPedRotation(localPlayer))
        dx, dy = -math.sin(rot), math.cos(rot)
    end
    local forward = C.CAMERA_FORWARD_OFFSET or 0.18
    local side = C.CAMERA_SIDE_OFFSET or 0.22
    local perpX, perpY = -dy, dx
    local camX = px + dx * forward + perpX * side
    local camY = py + dy * forward + perpY * side
    local camZ = pz + (C.CAMERA_HEIGHT_OFFSET or 1.08)
    local edgePull = C.CAMERA_LOOK_EDGE_OFFSET or 0.72
    local lookX = tx - dx * edgePull
    local lookY = ty - dy * edgePull
    local lookZ = tz + (C.CAMERA_LOOK_Z_OFFSET or 0.48)
    setCameraMatrix(camX, camY, camZ, lookX, lookY, lookZ)
end

local function restoreCamera()
    setCameraTarget(localPlayer)
end

local function closeUI()
    if ui.stationId then
        triggerServerEvent("crp_gummy:leave", localPlayer)
    end
    ui.active = false
    ui.stationId = nil
    ui.tableElement = nil
    ui.progressDisplay = nil
    ui.drag.active = false
    ui.hoverInv = nil
    ui.mouseHeld = false
    ui.bagEject = nil
    syncHandlers(false)
    showCursor(false)
    guiSetInputMode("allow_binds")
    restoreCamera()
    stopGummyAnim()
end

local function buildLayout()
    local sw, sh = guiGetScreenSize()
    local scaleW = (sw * SCREEN_FIT) / BASE_PANEL_W
    local scaleH = (sh * SCREEN_FIT) / BASE_PANEL_H
    local fitScale = math.min(scaleW, scaleH)
    ui.scale = math.max(MIN_UI_SCALE, math.min(MAX_UI_SCALE, fitScale)) * UI_SIZE_MULT
    ensureLayoutFonts()

    local pw = uiScale(BASE_PANEL_W)
    local ph = uiScale(BASE_PANEL_H)
    local px, py = (sw - pw) / 2, (sh - ph) / 2
    local pad = uiScale(28)
    local gap = uiScale(14)
    local innerW = pw - pad * 2
    local row1W = innerW

    local bottomPad = uiScale(16)
    local sectGap = uiScale(12)
    local invLabelH = uiScale(18)
    local invSlotS = uiScale(52)
    local invItemLabelH = uiScale(20)
    local invBlockH = invLabelH + invSlotS + invItemLabelH + uiScale(10)
    local progBarH = uiScale(10)
    local progLabelH = uiScale(18)
    local progBlockH = progLabelH + progBarH + uiScale(8)
    local footerH = bottomPad + invBlockH + sectGap + progBlockH

    local invTop = py + ph - bottomPad - invBlockH
    local invSlotY = invTop + invLabelH + uiScale(2)
    local progTop = invTop - sectGap - progBlockH
    local barY = progTop + progLabelH

    local headerEndY = py + uiScale(98)
    local contentH = (py + ph - footerH) - headerEndY
    local rowGap = uiScale(18) + uiScale(42)
    local machineLabelH = uiScale(22)
    local mixerRecipeH = uiScale(36)

    local mSFromWidth = math.floor((row1W - gap * 3) / 4)
    local mSFromHeight = math.floor((contentH - rowGap - machineLabelH * 2 - mixerRecipeH) / 2)
    local mS = math.min(mSFromWidth, mSFromHeight)
    mS = math.max(uiScale(72), mS)

    local mainX = px + pad
    local row1Y = headerEndY
    local row2Y = row1Y + mS + uiScale(18) + uiScale(42)

    local mixerX = mainX + mS + gap
    local fridgeX = mixerX + mS + gap
    local sealerX = fridgeX + mS + gap

    ui.sw, ui.sh = sw, sh
    ui.px, ui.py, ui.pw, ui.ph = px, py, pw, ph
    ui.closeS = uiScale(28)
    ui.closeX = px + pw - uiScale(40)
    ui.closeY = py + uiScale(14)

    ui.layout = {
        title = { px + uiScale(20), py + uiScale(12), px + pw - uiScale(48), py + uiScale(36) },
        subtitle = { px + uiScale(20), py + uiScale(36), px + pw - uiScale(48), py + uiScale(54) },
        team = { px + uiScale(20), py + uiScale(58), px + pw - uiScale(20), py + uiScale(76) },
        hint = { px + uiScale(20), py + uiScale(76), px + pw - uiScale(20), py + uiScale(94) },
    }

    ui.scaled = {
        spoon = uiScale(SPOON_CURSOR_SIZE),
        gummy = uiScale(GUMMY_DRAG_SIZE),
        moldW = uiScale(MOLD_DRAG_W),
        moldH = uiScale(MOLD_DRAG_H),
        bagEject = uiScale(54),
        imagePad = uiScale(6),
        invLabelPad = uiScale(10),
        invCountH = uiScale(18),
    }

    ui.slots = {
        close = { x = ui.closeX, y = ui.closeY, w = ui.closeS, h = ui.closeS },
        grinder = { x = mainX, y = row1Y, w = mS, h = mS },
        mixer = { x = mixerX, y = row1Y, w = mS, h = mS },
        fridge = { x = fridgeX, y = row1Y, w = mS, h = mS },
        sealer = { x = sealerX, y = row1Y, w = mS, h = mS },
        tray = { x = mainX, y = row2Y, w = mS, h = mS },
        mold = { x = mixerX, y = row2Y, w = mS, h = mS },
        cooling = { x = fridgeX, y = row2Y, w = mS, h = mS },
        packBag = { x = sealerX, y = row2Y, w = mS, h = mS },
        bar = { x = mainX, y = barY, w = innerW, h = progBarH },
        inv = { x = mainX, y = invTop, w = innerW, h = invBlockH },
    }

    ui.footer = {
        progTop = progTop,
        progLabelH = progLabelH,
        invTop = invTop,
        invLabelH = invLabelH,
        invItemLabelH = invItemLabelH,
    }

    local invItems = {
        "paca", "saborizante", "gelatina", "bolsa_vacia",
    }
    ui.slots.invItems = {}
    local invGap = uiScale(20)
    local totalW = #invItems * invSlotS + (#invItems - 1) * invGap
    local startX = mainX + math.max(0, (innerW - totalW) / 2)

    for i, key in ipairs(invItems) do
        ui.slots.invItems[i] = {
            key = key,
            name = ITEM_LABELS[key] or key,
            short = ITEM_SHORT[key] or key,
            x = startX + (i - 1) * (invSlotS + invGap),
            y = invSlotY,
            w = invSlotS,
            h = invSlotS,
        }
    end
end

local function checkLayoutResize()
    if not ui.active then
        return
    end
    local sw, sh = guiGetScreenSize()
    if sw ~= ui.sw or sh ~= ui.sh then
        buildLayout()
    end
end

local function trayImage()
    local s = ui.state
    if not s.trayPlaced then return nil end
    if s.trayState == "ground" then return ASSET.bandeja_ground end
    return ASSET.bandeja
end

local function grinderImage()
    local s = ui.state.grinderState
    if s == "loaded" then return ASSET.trituradora_llena end
    if s == "with_tray" then return ASSET.trituradora_llena_bandeja end
    if s == "processing" then return ASSET.trituradora_produciendo end
    if s == "done" then return ASSET.trituradora_final end
    return ASSET.trituradora
end

local function mixerImage()
    if ui.state.mixerHasMaterial then return ASSET.mezcladora_material end
    return ASSET.mezcladora
end

local function fridgeMoldCount()
    return #(ui.state.fridgeMolds or {})
end

local function isFridgeMoldReady(m)
    if not m then return false end
    if m.ready then return true end
    return m.readyAt and serverNow() >= m.readyAt
end

local function hasReadyFridgeMold()
    for _, m in ipairs(ui.state.fridgeMolds or {}) do
        if isFridgeMoldReady(m) then
            return true
        end
    end
    return false
end

local function fridgeTitle()
    local count = fridgeMoldCount()
    local ready = 0
    for _, m in ipairs(ui.state.fridgeMolds or {}) do
        if isFridgeMoldReady(m) then
            ready = ready + 1
        end
    end
    if ready > 0 then
        return string.format("Frío %d/%d · %d listo", count, MAX_MOLDS, ready)
    end
    for _, m in ipairs(ui.state.fridgeMolds or {}) do
        if m.readyAt and not isFridgeMoldReady(m) then
            local sec = math.ceil(math.max(0, m.readyAt - serverNow()) / 1000)
            return string.format("Frío %d/%d · %ds", count, MAX_MOLDS, sec)
        end
    end
    return "Frío " .. count .. "/" .. MAX_MOLDS
end

local function fridgeImage()
    local n = fridgeMoldCount()
    if n <= 0 then return ASSET.refrigerador end
    return ASSET["refrigerador_" .. math.min(n, MAX_MOLDS)]
end

local function tableMoldCanFill()
    return ui.state.moldOnTable == true and (ui.state.moldFill or 0) < 12
end

local function moldTitle()
    local fill = ui.state.moldFill or 0
    local stored = ui.state.moldsStored or 0
    local title = "Molde · " .. fill .. "/12"
    if stored > 0 then
        title = title .. " · " .. stored .. " guardados"
    end
    return title
end

local function moldImage()
    if not ui.state.moldOnTable then return nil end
    if ui.fillAnimSlot and ui.progressDisplay and serverNow() < ui.progressDisplay.endTick then
        return ASSET["molde_llenando_" .. ui.fillAnimSlot]
    end
    local fill = ui.state.moldFill or 0
    if fill >= 1 and fill <= 12 then
        return ASSET["molde_lleno_" .. fill]
    end
    return ASSET.molde
end

local function mixerBatchActive()
    local s = ui.state
    return (s.moldsFromCurrentPaca or 0) > 0 or s.mixerHasMaterial or s.mixReady
end

local function canDropGrindProduct(s)
    return s.grinderState == "done"
end

local function canDropGrindToTray(s)
    if not canDropGrindProduct(s) then return false end
    if not s.trayPlaced then return true end
    return s.trayState == "empty"
end

local function canLoadPaca()
    local s = ui.state
    return s.grinderPlaced and s.grinderState == "empty"
end

local function coolingImage()
    local units = math.max(0, math.min(COOLING_MAX_UNITS, ui.state.coolingUnits or 0))
    return ASSET["estacion_" .. units]
end

local function packBagImage()
    local s = ui.state
    if not s.bagPlaced then return nil end
    if (s.bagUnits or 0) <= 0 then return ASSET.bolsa_vacia end
    return ASSET["bolsa_" .. math.min(BAG_MAX_UNITS, s.bagUnits)]
end

local function sealerImage()
    local s = ui.state
    local state = s.sealerState or "empty"
    local units = math.max(1, math.min(BAG_MAX_UNITS, s.sealerBagUnits or 1))
    if state == "sealing" then
        return ASSET["selladora_sellada_" .. units]
    end
    if state == "bag" then
        return ASSET["selladora_bolsa_" .. units]
    end
    return ASSET.selladora
end

local function drawBenchSlot(slot, kind, isTarget)
    if not isTarget or not slot or slot.w <= 0 then
        return
    end
    local x, y, w, h = slot.x, slot.y, slot.w, slot.h
    local path, readyKey
    if kind == "paper" then
        path, readyKey = UI.slotTargetPaper, "slotTargetPaper"
    else
        path, readyKey = UI.slotTargetTray, "slotTargetTray"
    end
    if not drawUiTexture(readyKey, path, x, y, w, h) then
        fastRect(x, y, w, h, tocolor(220, 50, 50, 80), true)
    end
end

local function drawInvSlot(slot, hover, active)
    if not slot then return end
    if not hover and not active then
        return
    end
    local x, y, w, h = slot.x, slot.y, slot.w, slot.h
    if active then
        if hover and drawUiTexture("slotInvHover", UI.slotInvHover, x, y, w, h) then return end
        if drawUiTexture("slotInvActive", UI.slotInvActive, x, y, w, h) then return end
        fastRect(x, y, w, h, COL.accent, true)
        return
    end
    if hover and drawUiTexture("slotInvHover", UI.slotInvHover, x, y, w, h) then return end
end

local function drawPanelBackground(px, py, pw, ph)
    if drawUiTexture("panelBackground", UI.panelBackground, px, py, pw, ph) then
        return
    end
    fastRect(px, py, pw, ph, tocolor(18, 20, 24, 245), true)
end

local function drawPanelHeader(px, py, pw)
    local chrome = ui.layout or {}
    local title = chrome.title
    local subtitle = chrome.subtitle
    if title then
        drawText("PROCESAMIENTO DE GOMITAS", title[1], title[2], title[3], title[4], COL.text, ui.fontTitle, "left", "center")
    end
    if subtitle then
        drawText("Hasta 3 personas · arrastra paca, ingredientes y bolsas", subtitle[1], subtitle[2], subtitle[3], subtitle[4], COL.textDim, ui.fontSmall, "left", "center")
    end

    if not drawUiTexture("btnClose", UI.btnClose, ui.closeX, ui.closeY, ui.closeS, ui.closeS) then
        fastRect(ui.closeX, ui.closeY, ui.closeS, ui.closeS, COL.accent, true)
        drawText("×", ui.closeX, ui.closeY, ui.closeX + ui.closeS, ui.closeY + ui.closeS, COL.white, ui.fontTitle, "center", "center")
    end
end

local function drawPanelFooter(px, pw)
    local foot = ui.footer or {}
    local invTop = foot.invTop or ui.slots.inv.y

    drawText(
        "Materiales",
        px + uiScale(24),
        invTop,
        px + pw - uiScale(24),
        invTop + (foot.invLabelH or uiScale(18)),
        COL.textDim,
        ui.fontSmall,
        "left",
        "center"
    )
end

local function drawMachineArea(slot, title, imgPath, placed, kind, isTarget)
    drawBenchSlot(slot, kind or "tray", isTarget)
    if imgPath and placed ~= false then
        drawImageFit(imgPath, slot.x, slot.y, slot.w, slot.h, placed and 255 or 150, true)
    end
    local labelPad = uiScale(2)
    local labelH = uiScale(20)
    drawText(title, slot.x, slot.y + slot.h + labelPad, slot.x + slot.w, slot.y + slot.h + labelPad + labelH, COL.textDim, ui.fontSmall, "center", "center")
end

local function canTakeEmptySpoon()
    local s = ui.state
    return s.mixReady and s.mixerHasMaterial and s.mixerPlaced and not s.spoonEquipped and tableMoldCanFill()
end

local function materialCount(key)
    local materials = ui.state.materials or {}
    return tonumber(materials[key]) or 0
end

local function canDragInv(key)
    local s = ui.state
    if key == "paca" then
        return canLoadPaca() and materialCount("paca") > 0
    end
    if key == "saborizante" then
        return materialCount("saborizante") > 0
    end
    if key == "gelatina" then
        return materialCount("gelatina") > 0
    end
    if key == "bolsa_vacia" then
        return not s.bagPlaced and materialCount("bolsa_vacia") > 0
    end
    return false
end

local function isInvStepActive(key)
    local s = ui.state
    if key == "paca" and canLoadPaca() and materialCount("paca") > 0 then return true end
    if key == "saborizante" and s.mixerHasMaterial and not s.mixerHasFlavor and materialCount("saborizante") > 0 then return true end
    if key == "gelatina" and s.mixerHasMaterial and s.mixerHasFlavor and not s.mixerHasGelatin and materialCount("gelatina") > 0 then return true end
    if key == "bolsa_vacia" and not s.bagPlaced and materialCount("bolsa_vacia") > 0 then return true end
    return false
end

local function mixerNeedsDrop()
    local s = ui.state
    if not s.mixerPlaced then return false end
    if s.mixerHasMaterial and (not s.mixerHasFlavor or not s.mixerHasGelatin) then return true end
    if s.mixerHasMaterial and s.mixerHasFlavor and s.mixerHasGelatin and not s.mixReady then return true end
    return false
end

local function workflowHint()
    local s = ui.state
    if ui.progressDisplay then return nil end

    if s.spoonEquipped then
        if s.spoonFull then
            return "Cuchara llena — clic en el molde para verter."
        end
        return "Clic en la mezcladora para cargar la cuchara."
    end

    if s.grinderPlaced and s.grinderState == "empty" and canLoadPaca() then
        return "Arrastra la paca a la trituradora."
    end
    if s.grinderState == "loaded" and s.trayPlaced and s.trayState == "empty" then
        return "Arrastra la bandeja a la trituradora."
    end
    if s.grinderState == "with_tray" then
        return "Clic en la trituradora para triturar."
    end
    if s.grinderState == "done" then
        if s.trayPlaced and s.trayState ~= "ground" and not mixerBatchActive() then
            return "Arrastra el triturado a la bandeja o directo a la mezcladora."
        end
        if not mixerBatchActive() then
            return "Arrastra el triturado a la mezcladora."
        end
    end
    if s.trayState == "ground" and s.mixerPlaced and not mixerBatchActive() then
        return "Arrastra la bandeja con triturado a la mezcladora."
    end
    if s.mixerHasMaterial and not s.mixerHasFlavor then
        return "Paso 2/4: arrastra saborizante a la mezcladora."
    end
    if s.mixerHasMaterial and s.mixerHasFlavor and not s.mixerHasGelatin then
        return "Paso 3/4: arrastra gelatina a la mezcladora."
    end
    if s.mixerHasMaterial and s.mixerHasFlavor and s.mixerHasGelatin and not s.mixReady then
        return "Paso 4/4: clic en la mezcladora para mezclar."
    end
    if s.mixReady and tableMoldCanFill() and not s.spoonEquipped then
        return "Toma la cuchara (clic en mezcladora) y llénala."
    end
    if s.moldOnTable and (s.moldFill or 0) >= 12 and fridgeMoldCount() < MAX_MOLDS then
        return "Arrastra el molde lleno al refrigerador."
    end
    if hasReadyFridgeMold() and coolingHasBatchRoom(s) then
        return "Saca un molde del frío hacia enfriamiento."
    end
    if hasReadyFridgeMold() and not coolingHasBatchRoom(s) then
        return "Enfriamiento sin espacio para un molde completo (" .. COOLING_BATCH_SIZE .. " gomitas)."
    end
    if (s.coolingUnits or 0) > 0 and s.bagPlaced and (s.bagUnits or 0) < BAG_MAX_UNITS then
        return "Arrastra gomitas enfriadas a la bolsa."
    end
    if not s.bagPlaced then
        return "Coloca una bolsa vacía en su ranura."
    end
    if s.bagPlaced and (s.bagUnits or 0) >= 1 and s.sealerPlaced and s.sealerState == "empty" then
        return "Arrastra la bolsa a la selladora."
    end
    if s.sealerPlaced and s.sealerState == "bag" then
        return "Clic en la selladora para sellar."
    end
    if ui.bagEject then
        return "¡Bolsa lista! Revisa tu inventario."
    end
    return nil
end

local MIXER_RECIPE_LABELS = { "Weed", "Sabor", "Gela", "Mezcla" }

local function drawMixerRecipe(slot)
    local s = ui.state
    if not s.mixerPlaced or not s.mixerHasMaterial then
        return
    end

    local flags = {
        s.mixerHasMaterial,
        s.mixerHasFlavor,
        s.mixerHasGelatin,
        s.mixReady,
    }

    local baseY = slot.y + slot.h + uiScale(22)
    local cols = 2
    local cellW = slot.w / cols
    local cellH = uiScale(16)
    local rowGap = uiScale(2)

    for i = 1, 4 do
        local done = flags[i] == true
        local nextStep = not done and (i == 1 or flags[i - 1] == true)
        local label = MIXER_RECIPE_LABELS[i] or "?"
        local text = done and (label .. " ✓") or label
        local color = done and COL.textHint or (nextStep and COL.textStep or COL.textDim)
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local x1 = slot.x + col * cellW
        local y1 = baseY + row * (cellH + rowGap)
        drawText(text, x1, y1, x1 + cellW, y1 + cellH, color, ui.fontSmall, "center", "center")
    end
end

local function drawProgress()
    local p = ui.progressDisplay
    if not p or not p.endTick then return end
    local b = ui.slots.bar
    local duration = math.max(1, tonumber(p.duration) or 1)
    local elapsed = serverNow() - (tonumber(p.startTick) or 0)
    local t = math.min(1, math.max(0, elapsed / duration))
    fastRect(b.x, b.y, b.w, b.h, COL.progressBg, true)
    fastRect(b.x + 1, b.y + 1, math.max(1, (b.w - 2) * t), b.h - 2, COL.progressFill, true)
    drawText(p.label, b.x, b.y - uiScale(20), b.x + b.w, b.y - uiScale(2), COL.white, ui.fontSmall, "center", "bottom")
end

local function drawSpoonCursor()
    if not ui.state.spoonEquipped or ui.drag.active then return end
    local mx, my = cursorPos()
    if not mx then return end
    local size = (ui.scaled and ui.scaled.spoon) or uiScale(SPOON_CURSOR_SIZE)
    local half = size * 0.5
    local img = ui.state.spoonFull and ASSET.cuchara_llena or ASSET.cuchara_vacia
    drawImage(img, mx - half, my - half, size, size, 255, true)
end

local releasePointer

function onRender()
    if not ui.active then return end
    checkLayoutResize()
    local mx, my = cursorPos()
    if mx then
        ui.cursorX, ui.cursorY = mx, my
    end
    if ui.drag.active or ui.mouseHeld then
        if getKeyState("mouse1") then
            ui.pointerUpSince = nil
        else
            ui.pointerUpSince = ui.pointerUpSince or getTickCount()
            if getTickCount() - ui.pointerUpSince > 80 then
                releasePointer(mx or ui.cursorX, my or ui.cursorY)
                ui.pointerUpSince = nil
            end
        end
    else
        ui.pointerUpSince = nil
    end

    local px, py, pw, ph = ui.px, ui.py, ui.pw, ui.ph
    local s = ui.state

    fastRect(0, 0, ui.sw, ui.sh, COL.bg150, true)
    drawPanelBackground(px, py, pw, ph)
    drawPanelHeader(px, py, pw)
    drawPanelFooter(px, pw)

    if s.workers and #s.workers > 0 then
        local team = ui.layout.team
        if team then
            drawText("Equipo (" .. #s.workers .. "/3): " .. table.concat(s.workers, ", "), team[1], team[2], team[3], team[4], COL.textTeam, ui.fontSmall, "left", "center")
        end
    end

    local closeHover = inBox(mx, my, ui.closeX, ui.closeY, ui.closeS, ui.closeS)
    if closeHover then
        if not drawUiTexture("btnCloseHover", UI.btnCloseHover, ui.closeX, ui.closeY, ui.closeS, ui.closeS) then
            fastRect(ui.closeX, ui.closeY, ui.closeS, ui.closeS, COL.accent, true)
            drawText("×", ui.closeX, ui.closeY, ui.closeX + ui.closeS, ui.closeY + ui.closeS, COL.white, ui.fontTitle, "center", "center")
        end
    end

    local moldsLeft = s.moldsFromCurrentPaca or 0
    local mixerTitle = moldsLeft > 0 and ("Mezcladora (" .. moldsLeft .. ")") or "Mezcladora"

    drawMachineArea(ui.slots.grinder, "Trituradora", grinderImage(), s.grinderPlaced)
    drawMachineArea(ui.slots.mixer, mixerTitle, mixerImage(), s.mixerPlaced, "tray", mixerNeedsDrop())
    drawMixerRecipe(ui.slots.mixer)
    drawMachineArea(ui.slots.fridge, fridgeTitle(), fridgeImage(), s.fridgePlaced)
    drawMachineArea(ui.slots.sealer, "Selladora", sealerImage(), s.sealerPlaced)

    local trayImg = trayImage()
    if trayImg then
        drawMachineArea(ui.slots.tray, "Bandeja", trayImg, true, "paper")
    else
        drawMachineArea(ui.slots.tray, "Bandeja", nil, false, "paper", true)
    end

    local mImg = moldImage()
    if s.moldOnTable and mImg then
        drawMachineArea(ui.slots.mold, moldTitle(), mImg, true)
    else
        local stored = s.moldsStored or 0
        local emptyTitle = stored > 0 and ("Molde · " .. stored .. " guardados") or "Molde"
        drawMachineArea(ui.slots.mold, emptyTitle, nil, false, "tray", true)
    end

    drawMachineArea(ui.slots.cooling, "Enfriamiento " .. (s.coolingUnits or 0) .. "/" .. COOLING_MAX_UNITS, coolingImage(), true)

    local bagImg = packBagImage()
    if bagImg then
        drawMachineArea(ui.slots.packBag, "Bolsa " .. (s.bagUnits or 0) .. "/" .. BAG_MAX_UNITS, bagImg, true, "paper")
    else
        drawMachineArea(ui.slots.packBag, "Bolsa", ASSET.bolsa_vacia, false, "paper", true)
    end

    local hint = workflowHint()
    if hint then
        local hintBox = ui.layout.hint
        if hintBox then
            drawText(hint, hintBox[1], hintBox[2], hintBox[3], hintBox[4], COL.textHint, ui.fontSmall, "left", "center", true)
        end
    end

    ui.hoverInv = nil
    local scaled = ui.scaled or {}
    for _, slot in ipairs(ui.slots.invItems or {}) do
        local hover = inBox(mx, my, slot.x, slot.y, slot.w, slot.h)
        local active = canDragInv(slot.key)
        local stepActive = isInvStepActive(slot.key)
        if hover then ui.hoverInv = slot.key end
        drawInvSlot(slot, hover, active or stepActive)
        drawImageFit(ASSET[slot.key], slot.x, slot.y, slot.w, slot.h, (active or stepActive) and 255 or 200, true)
        local count = materialCount(slot.key)
        local countColor = count > 0 and COL.white or COL.labelInvDim
        drawText(
            tostring(count),
            slot.x + uiScale(2),
            slot.y + uiScale(2),
            slot.x + slot.w - uiScale(2),
            slot.y + (scaled.invCountH or uiScale(18)),
            countColor,
            ui.fontSmall,
            "right",
            "center"
        )
        local labelColor = stepActive and COL.textStep or (active and COL.labelInv or COL.labelInvDim)
        local labelText = slot.short or slot.name or slot.key
        local labelH = (ui.footer and ui.footer.invItemLabelH) or uiScale(20)
        local labelY = slot.y + slot.h + uiScale(4)
        local labelPad = scaled.invLabelPad or uiScale(10)
        drawText(
            labelText,
            slot.x - labelPad,
            labelY,
            slot.x + slot.w + labelPad,
            labelY + labelH,
            labelColor,
            ui.fontSmall,
            "center",
            "center"
        )
    end

    if ui.drag.active and mx and my then
        local x, y = mx - ui.drag.ox, my - ui.drag.oy
        local dragKey = ui.drag.key
        local dragAsset = ASSET[dragKey]
        if dragKey == "cuchara_vacia" then dragAsset = ASSET.cuchara_vacia end
        if dragKey == "bolsa_vacia" then dragAsset = ASSET.bolsa_vacia end
        if dragKey == "gomita_enfriada" then
            local gummySize = scaled.gummy or uiScale(GUMMY_DRAG_SIZE)
            local half = gummySize * 0.5
            drawImage(ASSET.unidad_gomita, mx - half, my - half, gummySize, gummySize, 230, true)
            dragAsset = nil
        end
        if dragKey == "molde_lleno" or dragKey == "molde_fridge" then
            local moldW = scaled.moldW or uiScale(MOLD_DRAG_W)
            local moldH = scaled.moldH or uiScale(MOLD_DRAG_H)
            drawImage(ASSET.molde_lleno_12, mx - moldW * 0.5, my - moldH * 0.5, moldW, moldH, 235, true)
            dragAsset = nil
        end
        if dragKey == "grind_product" or dragKey == "bandeja_ground" then
            drawImageFit(ASSET.bandeja_ground, mx - uiScale(36), my - uiScale(28), uiScale(72), uiScale(56), 230, true)
            dragAsset = nil
        end
        if dragKey == "bolsa_pack" then
            dragAsset = ASSET["bolsa_" .. math.max(1, math.min(BAG_MAX_UNITS, s.bagUnits or 1))]
        end
        if dragAsset then
            drawImageFit(dragAsset, x, y, uiScale(52), uiScale(52), 230, true)
        end
    end

    drawSpoonCursor()
    drawProgress()
    drawBagEject()
    refreshGummyAnim()

    local shown = ui.progressDisplay
    local machineStuck = (s.grinderState == "processing" or s.sealerState == "sealing") and not liveProgress()
    if machineStuck or (shown and shown.endTick and serverNow() >= shown.endTick + 200) then
        local tick = getTickCount()
        if not ui.syncAsked or tick - ui.syncAsked > 600 then
            ui.syncAsked = tick
            triggerServerEvent("crp_gummy:requestSync", localPlayer)
        end
    end
end

local function startDrag(key, mx, my, slot)
    ui.drag.active = true
    ui.drag.key = key
    ui.drag.ox = mx - slot.x
    ui.drag.oy = my - slot.y
end

local function clearDrag()
    ui.drag.active = false
    ui.drag.key = nil
end

local function tryDrop(action, arg)
    if isActionBlocked(action) then return false end
    requestAction(action, arg)
    return true
end

local function handleDrop(key, mx, my)
    local sl = ui.slots
    local s = ui.state

    if key == "paca" and canLoadPaca()
        and inBox(mx, my, sl.grinder.x, sl.grinder.y, sl.grinder.w, sl.grinder.h) then
        tryDrop("load_paca")
        return
    end
    if key == "bandeja" and s.grinderState == "loaded" and s.trayPlaced and s.trayState == "empty"
        and inBox(mx, my, sl.grinder.x, sl.grinder.y, sl.grinder.w, sl.grinder.h) then
        tryDrop("attach_tray_grinder")
        return
    end
    if key == "grind_product" and canDropGrindToTray(s)
        and inBox(mx, my, sl.tray.x, sl.tray.y, sl.tray.w, sl.tray.h) then
        tryDrop("grind_to_tray")
        return
    end
    if key == "grind_product" and canDropGrindProduct(s) and s.mixerPlaced and not mixerBatchActive()
        and inBox(mx, my, sl.mixer.x, sl.mixer.y, sl.mixer.w, sl.mixer.h) then
        tryDrop("grind_to_mixer")
        return
    end
    if key == "bandeja_ground" and s.mixerPlaced and s.trayState == "ground" and not mixerBatchActive()
        and inBox(mx, my, sl.mixer.x, sl.mixer.y, sl.mixer.w, sl.mixer.h) then
        tryDrop("mixer_add_ground")
        return
    end
    if key == "saborizante" and s.mixerHasMaterial and inBox(mx, my, sl.mixer.x, sl.mixer.y, sl.mixer.w, sl.mixer.h) then tryDrop("add_flavor") return end
    if key == "gelatina" and s.mixerHasMaterial and inBox(mx, my, sl.mixer.x, sl.mixer.y, sl.mixer.w, sl.mixer.h) then tryDrop("add_gelatin") return end
    if key == "molde_lleno" and s.moldOnTable and (s.moldFill or 0) >= 12 and fridgeMoldCount() < MAX_MOLDS
        and inBox(mx, my, sl.fridge.x, sl.fridge.y, sl.fridge.w, sl.fridge.h) then
        tryDrop("mold_to_fridge")
        return
    end
    if key == "molde_fridge" and hasReadyFridgeMold() and coolingHasBatchRoom(s)
        and inBox(mx, my, sl.cooling.x, sl.cooling.y, sl.cooling.w, sl.cooling.h) then
        tryDrop("fridge_to_cooling")
        return
    end
    if key == "bolsa_vacia" and not s.bagPlaced and inBox(mx, my, sl.packBag.x, sl.packBag.y, sl.packBag.w, sl.packBag.h) then
        tryDrop("place_bag")
        return
    end
    if key == "gomita_enfriada" and s.bagPlaced and (s.bagUnits or 0) < BAG_MAX_UNITS
        and inBox(mx, my, sl.packBag.x, sl.packBag.y, sl.packBag.w, sl.packBag.h) then
        tryDrop("gummy_to_bag")
        return
    end
    if key == "bolsa_pack" and (s.bagUnits or 0) >= 1 and s.sealerPlaced and s.sealerState == "empty"
        and inBox(mx, my, sl.sealer.x, sl.sealer.y, sl.sealer.w, sl.sealer.h) then
        tryDrop("bag_to_sealer")
        return
    end
end

releasePointer = function(mx, my)
    if not ui.drag.active and not ui.mouseHeld then
        return
    end
    local key = ui.drag.key
    local wasDrag = ui.drag.active
    ui.mouseHeld = false
    clearDrag()
    if wasDrag and key and mx and my then
        handleDrop(key, mx, my)
    end
    refreshGummyAnim()
end

function onClick(button, state)
    if not ui.active or button ~= "left" then return end
    local mx, my = cursorPos()
    if mx then
        ui.cursorX, ui.cursorY = mx, my
    end

    if state == "up" then
        releasePointer(mx or ui.cursorX, my or ui.cursorY)
        return
    end

    if not mx then return end
    if ui.drag.active then
        return
    end

    local s = ui.state
    local sl = ui.slots

    ui.mouseHeld = true
    refreshGummyAnim()

    if state == "down" then
        if inBox(mx, my, ui.closeX, ui.closeY, ui.closeS, ui.closeS) then
            closeUI()
            return
        end

        if s.mixerHasMaterial and s.mixerHasFlavor and s.mixerHasGelatin and not s.mixReady
            and inBox(mx, my, sl.mixer.x, sl.mixer.y, sl.mixer.w, sl.mixer.h)
            and not isActionBlocked("start_mix") then
            requestAction("start_mix")
            return
        end

        if canTakeEmptySpoon() and inBox(mx, my, sl.mixer.x, sl.mixer.y, sl.mixer.w, sl.mixer.h) then
            requestAction("take_spoon")
            return
        end

        if s.spoonEquipped and not s.spoonFull and s.mixReady and s.mixerHasMaterial
            and inBox(mx, my, sl.mixer.x, sl.mixer.y, sl.mixer.w, sl.mixer.h) then
            requestAction("fill_spoon")
            return
        end

        if s.grinderState == "with_tray" and not isActionBlocked("start_grind")
            and inBox(mx, my, sl.grinder.x, sl.grinder.y, sl.grinder.w, sl.grinder.h) then
            requestAction("start_grind")
            return
        end

        if s.grinderState == "done"
            and inBox(mx, my, sl.grinder.x, sl.grinder.y, sl.grinder.w, sl.grinder.h) then
            startDrag("grind_product", mx, my, sl.grinder)
            return
        end

        if s.trayState == "ground" and s.trayPlaced
            and inBox(mx, my, sl.tray.x, sl.tray.y, sl.tray.w, sl.tray.h) then
            startDrag("bandeja_ground", mx, my, sl.tray)
            return
        end

        if s.grinderState == "loaded" and s.trayPlaced and s.trayState == "empty"
            and inBox(mx, my, sl.tray.x, sl.tray.y, sl.tray.w, sl.tray.h) then
            startDrag("bandeja", mx, my, sl.tray)
            return
        end

        if s.moldOnTable and (s.moldFill or 0) >= 12 and inBox(mx, my, sl.mold.x, sl.mold.y, sl.mold.w, sl.mold.h) then
            startDrag("molde_lleno", mx, my, sl.mold)
            return
        end

        if hasReadyFridgeMold() and coolingHasBatchRoom(s)
            and inBox(mx, my, sl.fridge.x, sl.fridge.y, sl.fridge.w, sl.fridge.h) then
            startDrag("molde_fridge", mx, my, sl.fridge)
            return
        end

        if s.sealerPlaced and s.sealerState == "bag" and not isActionBlocked("start_seal")
            and inBox(mx, my, sl.sealer.x, sl.sealer.y, sl.sealer.w, sl.sealer.h) then
            requestAction("start_seal")
            return
        end

        if s.bagPlaced and (s.bagUnits or 0) >= 1
            and inBox(mx, my, sl.packBag.x, sl.packBag.y, sl.packBag.w, sl.packBag.h) then
            startDrag("bolsa_pack", mx, my, sl.packBag)
            return
        end

        if (s.coolingUnits or 0) > 0 and s.bagPlaced and (s.bagUnits or 0) < BAG_MAX_UNITS
            and inBox(mx, my, sl.cooling.x, sl.cooling.y, sl.cooling.w, sl.cooling.h) then
            startDrag("gomita_enfriada", mx, my, sl.cooling)
            return
        end

        if s.spoonEquipped and s.spoonFull and s.moldOnTable and (s.moldFill or 0) < 12
            and inBox(mx, my, sl.mold.x, sl.mold.y, sl.mold.w, sl.mold.h) then
            if not isActionBlocked("pour_mold") then requestAction("pour_mold") end
            return
        end

        for _, slot in ipairs(sl.invItems or {}) do
            if inBox(mx, my, slot.x, slot.y, slot.w, slot.h) and canDragInv(slot.key) then
                startDrag(slot.key, mx, my, slot)
                return
            end
        end
    end
end

function onKey(key, down)
    if not ui.active or not down then return end
    if key == "escape" or key == "backspace" then
        closeUI()
        cancelEvent()
    end
end

addEvent("crp_gummy:openUI", true)
addEventHandler("crp_gummy:openUI", root, function(stationId, payload, tableElement)
    if source ~= localPlayer then return end
    warmupAssets()
    buildLayout()
    ui.stationId = stationId
    ui.tableElement = tableElement
    applySync(payload)
    setupCamera()
    ui.active = true
    showCursor(true)
    guiSetInputMode("no_binds")
    syncHandlers(true)
    setGummyAnimIdle()
end)

addEvent("crp_gummy:actionFailed", true)
local lastActionFailedMsg = 0
addEventHandler("crp_gummy:actionFailed", root, function(reason)
    if source ~= localPlayer then return end
    local now = getTickCount()
    if now - lastActionFailedMsg < 2500 then return end
    lastActionFailedMsg = now
    if reason == "cooling_no_room" then
        outputChatBox("No hay espacio en enfriamiento para un molde completo (" .. COOLING_BATCH_SIZE .. " gomitas).", 255, 80, 80)
    elseif reason == "inventory_full" then
        local used = 0
        local itemsRes = getResourceFromName("items")
        if itemsRes and getResourceState(itemsRes) == "running" and exports.items and exports.items.countNormalInventorySlots then
            used = select(1, exports.items:countNormalInventorySlots(localPlayer))
        end
        outputChatBox("Inventario lleno (" .. used .. "/100 slots). Cada pack ocupa 1 slot aunque se vean agrupados.", 255, 80, 80)
    end
end)

addEvent("crp_gummy:bagEject", true)
addEventHandler("crp_gummy:bagEject", root, function(units)
    if source ~= localPlayer then return end
    startBagEject(units)
end)

addEvent("crp_gummy:sync", true)
addEventHandler("crp_gummy:sync", root, function(payload)
    if source ~= localPlayer or not ui.active then return end
    applySync(payload)
end)

addEvent("crp_gummy:forceClose", true)
addEventHandler("crp_gummy:forceClose", root, function()
    if source ~= localPlayer then return end
    if ui.active then
        closeUI()
    end
end)

addEvent("crp_gummy:joinFailed", true)
addEventHandler("crp_gummy:joinFailed", root, function(reason)
    if source ~= localPlayer then return end
    if reason == "full" then
        outputChatBox("La mesa ya tiene 3 personas trabajando.", 255, 80, 80)
    elseif reason == "no_permission" then
        outputChatBox("Solo líder o directivo de la facción 36 puede abrir esta mesa.", 255, 80, 80)
    elseif reason == "no_faction" then
        outputChatBox("Solo miembros de la facción 36 pueden unirse a esta mesa.", 255, 80, 80)
    elseif reason == "too_far" then
        outputChatBox("Estás demasiado lejos de la mesa.", 255, 80, 80)
    elseif reason == "invalid_table" then
        outputChatBox("Esta mesa no está disponible para gomitas.", 255, 80, 80)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    ui.scale = 1
    ensureLayoutFonts()
    warmupAssets()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if isElement(ui.fontTitle) then destroyElement(ui.fontTitle) end
    if isElement(ui.fontSmall) then destroyElement(ui.fontSmall) end
    if ui.active then closeUI() end
end)

addEventHandler("onClientRestore", root, function()
    if ui.active then
        buildLayout()
        setupCamera()
    end
end)

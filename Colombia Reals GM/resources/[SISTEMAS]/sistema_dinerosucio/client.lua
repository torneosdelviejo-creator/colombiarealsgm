-- ============================================================
-- 🔥 LAVADO DE DINERO SUCIO — CLIENT
--   - UI de confirmación SVG con porcentajes preset
--   - Barra de progreso en la zona del lavadero (jugador libre fuera)
--   - Indicador de lavadero ocupado para otros en la zona
-- ============================================================

local sw, sh = guiGetScreenSize()

-- =====================================================================
-- 🔥 ESCALA RESPONSIVE (factor único, clamp pantallas extremas)
-- =====================================================================
local scaleRaw = math.min(sw / 1366, sh / 768)
local scale    = math.max(0.75, math.min(1.6, scaleRaw))
local function s(v) return v * scale end
local function fontSize(n) return math.max(7, math.floor(n * scale + 0.5)) end

-- =====================================================================
-- 🔥 FUENTES
-- =====================================================================
local fontTitle = dxCreateFont("assets/font/sfprodisplay-bold.ttf", fontSize(15)) or "default-bold"
local fontBody  = dxCreateFont("assets/font/sfprodisplay-bold.ttf", fontSize(10)) or "default-bold"
local fontMini  = dxCreateFont("assets/font/sfprodisplay-bold.ttf", fontSize(8))  or "default"
local fontBig   = dxCreateFont("assets/font/sfprodisplay-bold.ttf", fontSize(20)) or "default-bold"

-- =====================================================================
-- 🔥 COLORES
-- =====================================================================
local C_BG       = { 14, 16, 22, 245 }
local C_BG_TOP   = { 28, 32, 44, 250 }
local C_TEXT     = { 235, 235, 240 }
local C_SUB      = { 165, 168, 178 }
local C_DIRTY    = { 220, 90, 40 }
local C_CLEAN    = { 56, 180, 90 }
local C_LOSS     = { 200, 60, 60 }
local C_DIV      = { 255, 255, 255, 30 }
local C_BTN      = { 50, 55, 70 }
local C_BTN_HOV  = { 70, 78, 96 }
local C_BTN_SEL  = { 56, 180, 90 }
local C_ACCENT   = { 220, 90, 40 }
local C_WARN     = { 230, 170, 40 }

local function riskColor(r)
    if r == "Bajo"    then return { 56, 180, 90 }  end
    if r == "Medio"   then return { 230, 170, 40 } end
    if r == "Alto"    then return { 220, 90, 40 }  end
    if r == "Extremo" then return { 200, 40, 50 }  end
    return { 200, 200, 200 }
end

-- =====================================================================
-- 🔥 SVG ICONS
-- =====================================================================
local iconMoney = svgCreate(32, 32, [[
<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 24 24" fill="none">
  <rect x="3" y="6" width="18" height="12" rx="2" stroke="#FFFFFF" stroke-width="1.7"/>
  <circle cx="12" cy="12" r="3" stroke="#FFFFFF" stroke-width="1.7"/>
  <circle cx="6.5" cy="12" r="0.9" fill="#FFFFFF"/>
  <circle cx="17.5" cy="12" r="0.9" fill="#FFFFFF"/>
</svg>
]])

local iconClose = svgCreate(24, 24, [[
<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
  <path d="M6 6L18 18 M18 6L6 18" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round" fill="none"/>
</svg>
]])

local iconAlert = svgCreate(20, 20, [[
<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none">
  <path d="M12 3 22 20H2L12 3Z" stroke="#FFFFFF" stroke-width="1.8" stroke-linejoin="round"/>
  <path d="M12 10v4M12 17v.5" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/>
</svg>
]])

local iconClock = svgCreate(18, 18, [[
<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none">
  <circle cx="12" cy="12" r="9" stroke="#FFFFFF" stroke-width="1.8"/>
  <path d="M12 7v5l3 2" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/>
</svg>
]])

local iconCheck = svgCreate(20, 20, [[
<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none">
  <path d="M5 12l5 5 9-11" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
]])

-- =====================================================================
-- 🔥 DX HELPERS
-- =====================================================================
local function dxRoundedRect(x, y, w, h, color, radius)
    radius = radius or 8
    local rx = w - radius * 2
    local ry = h - radius * 2
    if rx < 0 or ry < 0 then return end
    local x2 = x + radius
    local y2 = y + radius
    dxDrawRectangle(x2, y2, rx, ry, color)
    dxDrawRectangle(x2, y2 - radius, rx, radius, color)
    dxDrawRectangle(x2, y2 + ry, rx, radius, color)
    dxDrawRectangle(x2 - radius, y2, radius, ry, color)
    dxDrawRectangle(x2 + rx, y2, radius, ry, color)
    dxDrawCircle(x2, y2, radius, 180, 270, color, color, 12)
    dxDrawCircle(x2 + rx, y2, radius, 270, 360, color, color, 12)
    dxDrawCircle(x2 + rx, y2 + ry, radius, 0, 90, color, color, 12)
    dxDrawCircle(x2, y2 + ry, radius, 90, 180, color, color, 12)
end

local function col(t, alpha)
    alpha = alpha or 1
    local a = (t[4] or 255) * alpha
    return tocolor(t[1], t[2], t[3], a)
end

local function ease(t) return 1 - (1 - t) ^ 3 end

local function isCursorOver(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function formatMoney(amount)
    local f = tostring(math.floor(tonumber(amount) or 0))
    while true do
        local k
        f, k = string.gsub(f, "^(-?%d+)(%d%d%d)", "%1,%2")
        if k == 0 then break end
    end
    return f
end

-- =====================================================================
-- 🔥 ESTADO UI CONFIRMACIÓN
-- =====================================================================
local uiData         = nil
local uiOpen         = false
local uiAnim         = false
local uiTick         = 0
local uiDur          = 350
local uiAlpha        = 0
local selectedPct    = nil
local click          = false
local actionLocked   = false

-- =====================================================================
-- 🔥 ESTADO PROGRESS / ZONA
-- =====================================================================
local progressActive = false
local progressMonto  = 0
local washTotalMs    = 0  -- duración total del lavado actual
local washEndAt      = 0  -- tick cliente en que termina
local stayDist       = 0
local stayMax        = 5

local estacionState  = { activo = false }

local syncLavadoPanelRender
local syncLavadoZoneRender

local function getStayRadius()
    return tonumber(Config.stayRadius) or 5
end

local function getDistToMarker2D()
    local m = Config.marker
    if not m then return 0 end
    local px, py = getElementPosition(localPlayer)
    return getDistanceBetweenPoints2D(px, py, m.x, m.y)
end

local function isInLavadoZone()
    local m = Config.marker
    if not m then return false end
    local px, py, pz = getElementPosition(localPlayer)
    local dist = getDistanceBetweenPoints3D(px, py, pz, m.x, m.y, m.z + 0.5)
    return dist <= (tonumber(m.size) or 1.5) + 1.2
end

local function isLocalWasher()
    return estacionState.activo
        and isElement(estacionState.washer)
        and estacionState.washer == localPlayer
end

local function setWashTiming(totalMs, remainingMs, monto, radius)
    progressActive = true
    washTotalMs = math.max(1, tonumber(totalMs) or washTotalMs or 1)
    local remain = math.max(0, tonumber(remainingMs) or washTotalMs)
    washEndAt = getTickCount() + remain
    if monto ~= nil then
        progressMonto = tonumber(monto) or 0
    end
    if radius ~= nil then
        stayMax = tonumber(radius) or getStayRadius()
    else
        stayMax = getStayRadius()
    end
    stayDist = getDistToMarker2D()
end

local function getWashRemainMs()
    return math.max(0, washEndAt - getTickCount())
end

local function getWashPct()
    if washTotalMs <= 0 then return 0 end
    return math.min(1, (washTotalMs - getWashRemainMs()) / washTotalMs)
end

local function clearWashTiming()
    progressActive = false
    washTotalMs = 0
    washEndAt = 0
    progressMonto = 0
    stayDist = 0
end

local function getEstacionRemainingMs()
    local base = tonumber(estacionState.remainingMs) or 0
    local at   = tonumber(estacionState.syncAt) or getTickCount()
    return math.max(0, base - (getTickCount() - at))
end

local function applyEstacionSync(data)
    estacionState = data
    estacionState.syncAt = getTickCount()
end

-- showCursor(true) desactiva controles en MTA; siempre liberar al cerrar panel
local function releaseGameplay()
    if isCursorShowing() then
        showCursor(false, true)
    end
    if guiGetInputEnabled() then
        guiSetInputEnabled(false)
    end
end

-- =====================================================================
-- 🔥 ABRIR / CERRAR UI
-- =====================================================================
local function openUI(d)
    uiData = d
    uiOpen = true
    uiAnim = true
    uiTick = getTickCount()
    uiAlpha = 0
    actionLocked = false
    click = true
    selectedPct = nil
    if d.previews and #d.previews > 0 then
        selectedPct = d.previews[1].percent
    end
    showCursor(true, true)
    syncLavadoPanelRender()
end

local function closeUI(instant)
    if not uiOpen and not uiAnim and not uiData then
        releaseGameplay()
        return
    end
    uiOpen = false
    uiAnim = not instant
    uiTick = getTickCount()
    actionLocked = true
    click = true

    if instant then
        uiData = nil
        uiAlpha = 0
        uiAnim = false
        actionLocked = false
        releaseGameplay()
        syncLavadoPanelRender()
        return
    end

    setTimer(function()
        uiData = nil
        uiAlpha = 0
        uiAnim = false
        actionLocked = false
        releaseGameplay()
        syncLavadoPanelRender()
    end, uiDur, 1)
end

addEvent("lavado:abrirUI", true)
addEventHandler("lavado:abrirUI", root, function(data)
    openUI(data)
end)

addEvent("lavado:cerrarUI", true)
addEventHandler("lavado:cerrarUI", root, function()
    closeUI()
end)

addEvent("lavado:finalizarVista", true)
addEventHandler("lavado:finalizarVista", root, function()
    clearWashTiming()
    if isLocalWasher() then
        estacionState.activo = false
    end
    releaseGameplay()
end)

addEvent("lavado:syncEstacion", true)
addEventHandler("lavado:syncEstacion", root, function(data)
    if type(data) ~= "table" then return end
    applyEstacionSync(data)
    syncLavadoZoneRender()
    if not data.activo then
        if isLocalWasher() or progressActive then
            clearWashTiming()
        end
    elseif isElement(data.washer) and data.washer == localPlayer then
        setWashTiming(data.timeMs, data.remainingMs, data.monto)
    end
end)

addEvent("lavado:continuarProgress", true)
addEventHandler("lavado:continuarProgress", root, function(totalMs, remainingMs, monto)
    setWashTiming(totalMs, remainingMs, monto)
end)

-- =====================================================================
-- 🔥 RENDER UI (idle-zero: attach solo con panel abierto)
-- =====================================================================
local panelRenderAttached = false
local zoneRenderAttached = false
local renderLavadoPanel
local renderLavadoZone

syncLavadoPanelRender = function()
    local need = uiData ~= nil
    if need and not panelRenderAttached then
        addEventHandler("onClientRender", root, renderLavadoPanel)
        panelRenderAttached = true
    elseif not need and panelRenderAttached then
        removeEventHandler("onClientRender", root, renderLavadoPanel)
        panelRenderAttached = false
    end
end

local function needsLavadoZoneRender()
    if progressActive or isLocalWasher() then return true end
    return isInLavadoZone() and estacionState.activo == true
end

syncLavadoZoneRender = function()
    local need = needsLavadoZoneRender()
    if need and not zoneRenderAttached then
        addEventHandler("onClientRender", root, renderLavadoZone)
        zoneRenderAttached = true
    elseif not need and zoneRenderAttached then
        removeEventHandler("onClientRender", root, renderLavadoZone)
        zoneRenderAttached = false
    end
end

local panelW = math.min(s(440), sw * 0.55)
local panelH = math.min(s(420), sh * 0.85)

renderLavadoPanel = function()
    if not uiData then return end

    local now = getTickCount()
    local progress = math.min((now - uiTick) / uiDur, 1)
    if uiAnim then
        local e = ease(progress)
        if uiOpen then
            uiAlpha = e
        else
            uiAlpha = 1 - e
        end
        if progress >= 1 then uiAnim = false end
    end

    if not isCursorShowing() then showCursor(true, true) end
    local mouse = (not actionLocked) and getKeyState("mouse1") and not guiGetInputEnabled()

    local px = (sw - panelW) / 2
    local py = (sh - panelH) / 2 - s(20) * (1 - uiAlpha)

    -- Fondo
    dxRoundedRect(px, py, panelW, panelH, col(C_BG, uiAlpha), s(14))

    -- Header
    local headerH = s(70)
    dxRoundedRect(px, py, panelW, headerH, col(C_BG_TOP, uiAlpha), s(14))
    dxDrawRectangle(px, py + headerH - 2, panelW, 2,
        tocolor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 220 * uiAlpha))

    dxDrawRectangle(px, py + s(12), 3, headerH - s(24),
        tocolor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 255 * uiAlpha))

    local mSize = s(28)
    dxDrawImage(px + s(14), py + (headerH - mSize) / 2, mSize, mSize, iconMoney, 0, 0, 0,
        tocolor(255, 255, 255, 255 * uiAlpha))

    dxDrawText("Lavado de Dinero",
        px + s(54), py + s(14),
        px + panelW, py + s(14) + s(22),
        col(C_TEXT, uiAlpha),
        1, fontTitle, "left", "center")
    dxDrawText("Convierte dinero sucio en limpio",
        px + s(54), py + s(38),
        px + panelW, py + s(38) + s(14),
        col(C_SUB, uiAlpha),
        1, fontMini, "left", "center")

    -- Cerrar
    local closeSize = s(24)
    local closeX = px + panelW - closeSize - s(12)
    local closeY = py + s(12)
    local hoverClose = isCursorOver(closeX, closeY, closeSize, closeSize)
    dxRoundedRect(closeX, closeY, closeSize, closeSize,
        tocolor(255, 60, 60, (hoverClose and 200 or 60) * uiAlpha), s(5))
    dxDrawImage(closeX, closeY, closeSize, closeSize, iconClose, 0, 0, 0,
        tocolor(255, 255, 255, 255 * uiAlpha))

    if mouse and not click and hoverClose then
        triggerServerEvent("lavado:cancelar", resourceRoot)
        closeUI()
        return
    end

    -- =====================================================================
    -- 🔥 STAT TOTAL SUCIO
    -- =====================================================================
    local stY = py + headerH + s(14)
    local stH = s(56)
    dxRoundedRect(px + s(14), stY, panelW - s(28), stH,
        tocolor(C_DIRTY[1], C_DIRTY[2], C_DIRTY[3], 30 * uiAlpha), s(8))
    dxDrawText("Dinero sucio disponible",
        px + s(24), stY + s(6),
        px + panelW - s(24), stY + s(6) + s(14),
        col(C_SUB, uiAlpha),
        1, fontMini, "left", "top")
    dxDrawText("$" .. formatMoney(uiData.dineroSucio or 0),
        px + s(24), stY + s(20),
        px + panelW - s(24), stY + stH - s(4),
        tocolor(C_DIRTY[1], C_DIRTY[2], C_DIRTY[3], 255 * uiAlpha),
        1, fontBig, "left", "center")

    -- Aviso policía si supera threshold (sólo informativo, depende del monto elegido)
    if uiData.alertAt then
        local alertY = stY + s(8)
        local alertX = px + panelW - s(140)
        dxDrawImage(alertX, alertY, s(18), s(18), iconAlert, 0, 0, 0,
            tocolor(C_WARN[1], C_WARN[2], C_WARN[3], 220 * uiAlpha))
        dxDrawText(("Alertas pol. ≥ $%s"):format(formatMoney(uiData.alertAt)),
            alertX + s(22), alertY,
            px + panelW - s(20), alertY + s(18),
            tocolor(C_WARN[1], C_WARN[2], C_WARN[3], 220 * uiAlpha),
            1, fontMini, "left", "center")
    end

    -- =====================================================================
    -- 🔥 SECCIÓN: ¿Cuánto quieres lavar?
    -- =====================================================================
    local sectY = stY + stH + s(14)
    dxDrawText("Elige cuánto lavar",
        px + s(20), sectY,
        px + panelW, sectY + s(14),
        col(C_TEXT, uiAlpha),
        1, fontBody, "left", "top")

    -- Botones de porcentaje
    local btnY = sectY + s(20)
    local btnH = s(50)
    local bx = px + s(14)
    local totalW = panelW - s(28)
    local previews = uiData.previews or {}
    local nBtns = #previews
    local gap = s(6)
    local btnW = (totalW - gap * math.max(0, nBtns - 1)) / math.max(1, nBtns)

    for i, p in ipairs(previews) do
        local thisX = bx + (i - 1) * (btnW + gap)
        local sel = (selectedPct == p.percent)
        local hov = isCursorOver(thisX, btnY, btnW, btnH)

        local bgColor = sel and C_BTN_SEL or (hov and C_BTN_HOV or C_BTN)
        dxRoundedRect(thisX, btnY, btnW, btnH,
            tocolor(bgColor[1], bgColor[2], bgColor[3], 255 * uiAlpha), s(8))

        dxDrawText(p.percent .. "%",
            thisX, btnY + s(6),
            thisX + btnW, btnY + s(6) + s(18),
            col(C_TEXT, uiAlpha),
            1, fontBody, "center", "center")
        dxDrawText("$" .. formatMoney(p.amount),
            thisX, btnY + s(26),
            thisX + btnW, btnY + btnH - s(4),
            col(sel and C_TEXT or C_SUB, uiAlpha),
            1, fontMini, "center", "center")

        if mouse and not click and hov then
            selectedPct = p.percent
            click = true
        end
    end

    -- =====================================================================
    -- 🔥 PREVIEW DE LO ELEGIDO
    -- =====================================================================
    local selPrev = nil
    for _, p in ipairs(previews) do
        if p.percent == selectedPct then selPrev = p break end
    end

    local prevY = btnY + btnH + s(14)
    local prevH = s(112)
    dxRoundedRect(px + s(14), prevY, panelW - s(28), prevH,
        tocolor(255, 255, 255, 12 * uiAlpha), s(8))

    if selPrev then
        local rowY = prevY + s(10)
        local labelX = px + s(24)
        local valueR = px + panelW - s(24)

        local rows = {
            { lbl = "Lavarás",      val = "$" .. formatMoney(selPrev.amount), c = C_DIRTY },
            { lbl = "Recibirás",    val = "$" .. formatMoney(selPrev.receive) .. " (" .. math.floor(selPrev.pct * 100) .. "%)", c = C_CLEAN },
            { lbl = "Se perderán",  val = "$" .. formatMoney(selPrev.lost), c = C_LOSS },
            { lbl = "Tiempo",       val = math.floor(selPrev.timeMs / 1000) .. " segundos", c = { 200, 200, 200 } },
            { lbl = "Riesgo",       val = selPrev.riesgo, c = riskColor(selPrev.riesgo) },
        }

        local rowH = (prevH - s(20)) / #rows
        for i, r in ipairs(rows) do
            local y = rowY + (i - 1) * rowH
            dxDrawText(r.lbl, labelX, y, labelX + s(140), y + rowH,
                col(C_SUB, uiAlpha), 1, fontMini, "left", "center")
            dxDrawText(r.val, labelX, y, valueR, y + rowH,
                tocolor(r.c[1], r.c[2], r.c[3], 255 * uiAlpha),
                1, fontBody, "right", "center")
        end

        -- Indicador si supera threshold de policía
        if uiData.gpsAt and selPrev.amount >= uiData.gpsAt then
            local ay = prevY + prevH - s(20)
            dxDrawText("⚠ Este monto pondrá GPS sobre ti",
                px + s(14), ay - s(2), px + panelW - s(14), ay + s(14),
                tocolor(C_LOSS[1], C_LOSS[2], C_LOSS[3], 220 * uiAlpha),
                1, fontMini, "center", "center")
        elseif uiData.alertAt and selPrev.amount >= uiData.alertAt then
            local ay = prevY + prevH - s(20)
            dxDrawText("⚠ Alertará a la policía",
                px + s(14), ay - s(2), px + panelW - s(14), ay + s(14),
                tocolor(C_WARN[1], C_WARN[2], C_WARN[3], 220 * uiAlpha),
                1, fontMini, "center", "center")
        end
    else
        dxDrawText("Selecciona un porcentaje",
            px + s(14), prevY, px + panelW - s(14), prevY + prevH,
            col(C_SUB, uiAlpha), 1, fontBody, "center", "center")
    end

    -- =====================================================================
    -- 🔥 BOTONES INFERIORES
    -- =====================================================================
    local btnsY = py + panelH - s(56)
    local btn2H = s(40)
    local btn2W = (panelW - s(28) - s(8)) / 2

    -- Cancelar
    local cX = px + s(14)
    local cHov = isCursorOver(cX, btnsY, btn2W, btn2H)
    dxRoundedRect(cX, btnsY, btn2W, btn2H,
        tocolor(70, 75, 90, (cHov and 255 or 180) * uiAlpha), s(8))
    dxDrawText("Cancelar", cX, btnsY, cX + btn2W, btnsY + btn2H,
        col(C_TEXT, uiAlpha), 1, fontBody, "center", "center")

    -- Iniciar
    local iX = cX + btn2W + s(8)
    local canStart = selPrev ~= nil
    local iHov = isCursorOver(iX, btnsY, btn2W, btn2H) and canStart
    local startColor = canStart and (iHov and { 76, 200, 110 } or C_CLEAN) or { 70, 75, 90 }
    dxRoundedRect(iX, btnsY, btn2W, btn2H,
        tocolor(startColor[1], startColor[2], startColor[3], (canStart and 255 or 140) * uiAlpha),
        s(8))

    local chkSize = s(18)
    dxDrawImage(iX + s(14), btnsY + (btn2H - chkSize) / 2, chkSize, chkSize,
        iconCheck, 0, 0, 0,
        tocolor(255, 255, 255, (canStart and 255 or 140) * uiAlpha))
    dxDrawText("Iniciar Lavado", iX + s(34), btnsY,
        iX + btn2W, btnsY + btn2H,
        col(C_TEXT, uiAlpha * (canStart and 1 or 0.5)),
        1, fontBody, "center", "center")

    if mouse and not click then
        if cHov then
            triggerServerEvent("lavado:cancelar", resourceRoot)
            closeUI()
            return
        elseif iHov and canStart then
            triggerServerEvent("lavado:iniciar", resourceRoot, selectedPct)
            actionLocked = true
            click = true
            return
        end
    end

    click = mouse
end

renderLavadoZone = function()
    if not needsLavadoZoneRender() then
        return
    end

    local bannerW = math.min(s(460), sw * 0.5)
    local bannerH = s(36)
    local bannerX = (sw - bannerW) / 2
    local bannerY = sh - s(200)

    local totalMs = math.max(1, tonumber(estacionState.timeMs) or washTotalMs or 1)
    local remainMs, pctZone, secsLeft

    if isLocalWasher() and progressActive and washEndAt > 0 then
        remainMs = getWashRemainMs()
        pctZone = getWashPct()
        secsLeft = math.max(0, math.ceil(remainMs / 1000))
    else
        remainMs = getEstacionRemainingMs()
        pctZone = math.min(1, (totalMs - remainMs) / totalMs)
        secsLeft = math.max(0, math.ceil(remainMs / 1000))
    end

    if isLocalWasher() and progressActive then
        local barW = math.min(s(420), sw * 0.45)
        local barH = s(28)
        local barX = (sw - barW) / 2
        local barY = bannerY + bannerH + s(10)

        dxRoundedRect(bannerX, bannerY, bannerW, bannerH,
            tocolor(C_DIRTY[1], C_DIRTY[2], C_DIRTY[3], 45), s(8))
        dxDrawText("TU LAVADO EN CURSO — puedes seguir jugando",
            bannerX, bannerY, bannerX + bannerW, bannerY + bannerH,
            tocolor(C_DIRTY[1], C_DIRTY[2], C_DIRTY[3], 255),
            1, fontBody, "center", "center")

        dxRoundedRect(barX, barY, barW, barH, tocolor(0, 0, 0, 200), s(6))
        if pctZone > 0 then
            dxRoundedRect(barX + 2, barY + 2,
                math.max(0, (barW - 4) * pctZone), barH - 4,
                tocolor(C_DIRTY[1], C_DIRTY[2], C_DIRTY[3], 230), s(5))
        end
        dxDrawText(
            ("$%s — %d%% · ~%ds restantes"):format(
                formatMoney(progressMonto), math.floor(pctZone * 100), secsLeft),
            barX, barY, barX + barW, barY + barH,
            tocolor(255, 255, 255, 255),
            1, fontBody, "center", "center"
        )

        local iconSize = s(20)
        dxDrawImage(barX + s(8), barY - s(28), iconSize, iconSize,
            iconClock, 0, 0, 0, tocolor(255, 255, 255, 255))
        dxDrawText("LAVADO EN PROGRESO",
            barX + s(32), barY - s(28),
            barX + barW, barY - s(28) + s(20),
            tocolor(C_DIRTY[1], C_DIRTY[2], C_DIRTY[3], 255),
            1, fontBody, "left", "center")
    else
        local nombre = estacionState.nombre or "Otro jugador"
        dxRoundedRect(bannerX, bannerY, bannerW, bannerH,
            tocolor(200, 60, 60, 50), s(8))
        dxDrawText(
            ("LAVADERO EN USO — %s está lavando (~%ds)"):format(nombre, secsLeft),
            bannerX, bannerY, bannerX + bannerW, bannerY + bannerH,
            tocolor(230, 100, 80, 255),
            1, fontBody, "center", "center"
        )
    end
end

-- =====================================================================
-- 🔥 BARRA DE PROGRESO DURANTE EL LAVADO
-- =====================================================================
addEvent("lavado:iniciarProgress", true)
addEventHandler("lavado:iniciarProgress", root, function(durMs, monto)
    setWashTiming(durMs, durMs, monto)
    closeUI(true)
    syncLavadoZoneRender()
end)

addEvent("lavado:cancelarProgress", true)
addEventHandler("lavado:cancelarProgress", root, function()
    clearWashTiming()
    if isElement(estacionState.washer) and estacionState.washer == localPlayer then
        estacionState.activo = false
    end
    releaseGameplay()
    syncLavadoZoneRender()
end)

setTimer(syncLavadoZoneRender, 200, 0)

-- =====================================================================
-- 🔥 LIMPIEZA AL DETENER RECURSO (no dejar la cámara colgada)
-- =====================================================================
addEventHandler("onClientResourceStart", resourceRoot, function()
    releaseGameplay()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if panelRenderAttached then
        removeEventHandler("onClientRender", root, renderLavadoPanel)
        panelRenderAttached = false
    end
    if zoneRenderAttached then
        removeEventHandler("onClientRender", root, renderLavadoZone)
        zoneRenderAttached = false
    end
    clearWashTiming()
    estacionState = { activo = false }
    uiData = nil
    releaseGameplay()
end)

--[[ crp_casino — Panel admin tesorería (/casinoadmin) ]]

local adminPanel = {
    visible = false,
    data = nil,
    hoverRefresh = false,
    hoverClose = false,
}

local function formatMoney(value)
    local n = math.floor(tonumber(value) or 0)
    local s = tostring(n)
    local out = s:match("^%-") and "-" or ""
    s = s:gsub("^%-", "")
    while #s > 3 do
        out = "," .. s:sub(-3) .. out
        s = s:sub(1, -4)
    end
    return "$" .. out .. s
end

local function formatPct(value)
    return string.format("%.2f%%", tonumber(value) or 0)
end

local function closeAdminPanel()
    if not adminPanel.visible then
        return
    end
    adminPanel.visible = false
    adminPanel.data = nil
    showCursor(false)
    removeEventHandler("onClientRender", root, renderAdminPanel)
    unbindKey("escape", "down", closeAdminPanel)
end

local function openAdminPanel(data)
    adminPanel.data = data or {}
    adminPanel.visible = true
    showCursor(true)
    addEventHandler("onClientRender", root, renderAdminPanel)
    bindKey("escape", "down", closeAdminPanel)
end

local function panelLayout()
    local sw, sh = guiGetScreenSize()
    local scale = math.min(0.85, (sw * 0.48) / 520, (sh * 0.82) / 560)
    local w, h = math.floor(520 * scale), math.floor(560 * scale)
    local x, y = (sw - w) / 2, (sh - h) / 2
    return x, y, w, h, scale
end

local function isInside(mx, my, x, y, w, h)
    return mx >= x and mx <= x + w and my >= y and my <= y + h
end

function renderAdminPanel()
    if not adminPanel.visible or not adminPanel.data then
        return
    end

    local d = adminPanel.data
    local today = d.today or {}
    local x, y, w, h, scale = panelLayout()
    local mx, my = getCursorPosition()
    if mx then
        mx, my = mx * guiGetScreenSize(), my * select(2, guiGetScreenSize())
    end

    local COL = CasinoUI and CasinoUI.COL or {
        glass = { 14, 12, 18 },
        accent = { 228, 188, 62 },
        text = { 244, 246, 250 },
        textDim = { 148, 150, 162 },
        green = { 46, 204, 113 },
        red = { 220, 48, 58 },
        card = { 26, 24, 34 },
    }

    local function c(t, a)
        return tocolor(t[1], t[2], t[3], a or 255)
    end

    dxDrawRectangle(0, 0, guiGetScreenSize(), select(2, guiGetScreenSize()), tocolor(0, 0, 0, 160))

    if casinoDxDrawRoundedRectangle then
        casinoDxDrawRoundedRectangle(x, y, w, h, 16 * scale, c(COL.glass, 248), true, c(COL.accent, 120))
    else
        dxDrawRectangle(x, y, w, h, c(COL.glass, 248), true)
    end

    local pad = 22 * scale
    local lineH = 24 * scale
    local ty = y + pad

    dxDrawText("TESORERIA CASINO", x + pad, ty, x + w - pad, ty + 28 * scale, c(COL.accent), 1, "default-bold", "left", "top", false, false, true)
    ty = ty + 34 * scale

    local status = d.lowReserve and "RESERVA BAJA" or "OPERATIVO"
    local statusCol = d.lowReserve and COL.red or COL.green
    dxDrawText(status, x + pad, ty, x + w - pad, ty + lineH, c(statusCol), 0.95 * scale, "default-bold", "right", "top", false, false, true)
    ty = ty + lineH + 4 * scale

    local rows = {
        { "Bankroll actual", formatMoney(d.bankroll) },
        { "Semilla inicial", formatMoney(d.seeded) },
        { "Reserva minima", formatMoney(d.minBankroll) },
        { "Apuesta max. efectiva", formatMoney(d.effectiveMaxBet) },
        { "Total apostado", formatMoney(d.totalWagered) },
        { "Total pagado", formatMoney(d.totalPaid) },
        { "Ganancia casa (historico)", formatMoney(d.houseProfit) },
        { "RTP historico", formatPct(d.rtp) },
        { "Apuestas / premios", tostring(d.totalBets or 0) .. " / " .. tostring(d.totalWins or 0) },
        { "Persistencia BD", d.persisted and "MySQL activo" or "Solo memoria" },
    }

    for _, row in ipairs(rows) do
        dxDrawText(row[1], x + pad, ty, x + w * 0.55, ty + lineH, c(COL.textDim), 0.92 * scale, "default", "left", "top", false, false, true)
        dxDrawText(row[2], x + w * 0.45, ty, x + w - pad, ty + lineH, c(COL.text), 0.92 * scale, "default-bold", "right", "top", false, false, true)
        ty = ty + lineH
    end

    ty = ty + 8 * scale
    dxDrawLine(x + pad, ty, x + w - pad, ty, c(COL.accent, 80), 1, true)
    ty = ty + 12 * scale

    dxDrawText("HOY (" .. tostring(today.date or "-") .. ")", x + pad, ty, x + w - pad, ty + lineH, c(COL.accent), 0.95 * scale, "default-bold", "left", "top", false, false, true)
    ty = ty + lineH + 4 * scale

    local todayRows = {
        { "Apostado hoy", formatMoney(today.wagered) },
        { "Pagado hoy", formatMoney(today.paid) },
        { "Ganancia hoy", formatMoney(today.profit) },
        { "RTP hoy", formatPct(today.rtp) },
        { "Apuestas / premios hoy", tostring(today.bets or 0) .. " / " .. tostring(today.wins or 0) },
    }

    for _, row in ipairs(todayRows) do
        dxDrawText(row[1], x + pad, ty, x + w * 0.55, ty + lineH, c(COL.textDim), 0.92 * scale, "default", "left", "top", false, false, true)
        dxDrawText(row[2], x + w * 0.45, ty, x + w - pad, ty + lineH, c(COL.text), 0.92 * scale, "default-bold", "right", "top", false, false, true)
        ty = ty + lineH
    end

    local btnH = 36 * scale
    local btnW = (w - pad * 3) / 2
    local btnY = y + h - pad - btnH
    local refreshX = x + pad
    local closeX = x + pad * 2 + btnW

    adminPanel.hoverRefresh = mx and isInside(mx, my, refreshX, btnY, btnW, btnH) or false
    adminPanel.hoverClose = mx and isInside(mx, my, closeX, btnY, btnW, btnH) or false

    local refreshCol = adminPanel.hoverRefresh and c(COL.green) or c(COL.card)
    local closeCol = adminPanel.hoverClose and c(COL.red) or c(COL.card)

    if casinoDxDrawRoundedRectangle then
        casinoDxDrawRoundedRectangle(refreshX, btnY, btnW, btnH, 8 * scale, refreshCol, true)
        casinoDxDrawRoundedRectangle(closeX, btnY, btnW, btnH, 8 * scale, closeCol, true)
    else
        dxDrawRectangle(refreshX, btnY, btnW, btnH, refreshCol, true)
        dxDrawRectangle(closeX, btnY, btnW, btnH, closeCol, true)
    end

    dxDrawText("Actualizar", refreshX, btnY, refreshX + btnW, btnY + btnH, c(COL.text), 0.9 * scale, "default-bold", "center", "center", false, false, true)
    dxDrawText("Cerrar", closeX, btnY, closeX + btnW, btnY + btnH, c(COL.text), 0.9 * scale, "default-bold", "center", "center", false, false, true)

    dxDrawText("/casinoadmin  ·  ESC cerrar", x + pad, y + h - pad - btnH - 18 * scale, x + w - pad, y + h - pad - btnH, c(COL.textDim), 0.78 * scale, "default", "center", "bottom", false, false, true)
end

addEvent("casino:adminOpen", true)
addEventHandler("casino:adminOpen", resourceRoot, function(data)
    openAdminPanel(data)
end)

addEvent("casino:adminData", true)
addEventHandler("casino:adminData", resourceRoot, function(data)
    if adminPanel.visible then
        adminPanel.data = data or adminPanel.data
    end
end)

addEventHandler("onClientClick", root, function(button, state)
    if button ~= "left" or state ~= "down" or not adminPanel.visible then
        return
    end

    local mx, my = getCursorPosition()
    if not mx then
        return
    end
    mx, my = mx * guiGetScreenSize(), my * select(2, guiGetScreenSize())

    local x, y, w, h, scale = panelLayout()
    local pad = 22 * scale
    local btnH = 36 * scale
    local btnW = (w - pad * 3) / 2
    local btnY = y + h - pad - btnH

    if isInside(mx, my, x + pad, btnY, btnW, btnH) then
        triggerServerEvent("casino:adminRefresh", resourceRoot)
        return
    end

    if isInside(mx, my, x + pad * 2 + btnW, btnY, btnW, btnH) then
        closeAdminPanel()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    closeAdminPanel()
end)

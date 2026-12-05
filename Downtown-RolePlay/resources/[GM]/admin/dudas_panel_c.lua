local sx, sy = guiGetScreenSize()

-- Pre-calculamos colores UNA SOLA VEZ (no cada frame)
local colors = {
    panelBg = tocolor(18, 22, 28, 245),
    panelBorder = tocolor(70, 95, 120, 220),
    headerBg = tocolor(27, 34, 42, 240),
    headerBorder = tocolor(52, 72, 92, 220),
    titleText = tocolor(230, 235, 240, 255),
    subtitleText = tocolor(160, 175, 190, 255),
    filterBg = tocolor(24, 30, 37, 235),
    filterBorder = tocolor(50, 68, 84, 220),
    labelText = tocolor(185, 196, 208, 255),
    inputBg = tocolor(30, 38, 48, 240),
    inputActive = tocolor(36, 52, 72, 250),
    inputBorder = tocolor(72, 96, 120, 220),
    inputText = tocolor(240, 240, 240, 255),
    tableBg = tocolor(20, 25, 31, 235),
    tableHeaderBg = tocolor(36, 46, 58, 245),
    tableHeaderBorder = tocolor(64, 84, 106, 220),
    tableHeaderText = tocolor(226, 232, 240, 255),
    rowEven = tocolor(30, 37, 46, 180),
    rowOdd = tocolor(24, 30, 38, 180),
    rowBorder = tocolor(40, 54, 70, 120),
    cellText = tocolor(220, 228, 236, 245),
    infoText = tocolor(196, 208, 222, 255),
    infoSubtext = tocolor(168, 182, 198, 255),
    scrollBg = tocolor(38, 48, 60, 220),
    scrollThumb = tocolor(90, 142, 210, 235),
    scrollThumbBorder = tocolor(120, 170, 230, 220),
    btnClose = tocolor(150, 60, 60, 220),
    btnCloseHover = tocolor(170, 80, 80, 230),
    btnApply = tocolor(60, 130, 90, 220),
    btnApplyHover = tocolor(80, 150, 110, 230),
    btnRefresh = tocolor(64, 104, 158, 220),
    btnRefreshHover = tocolor(84, 124, 178, 230),
    btnTabActive = tocolor(65, 120, 190, 220),
    btnTabInactive = tocolor(55, 70, 90, 220),
    btnTabActiveHover = tocolor(85, 140, 210, 230),
    btnTabInactiveHover = tocolor(75, 90, 110, 230),
    btnText = tocolor(240, 240, 240, 255),
    transparent = tocolor(25, 25, 25, 220)
}

local ui = {
    visible = false,
    x = (sx - 980) / 2,
    y = (sy - 600) / 2,
    w = 980,
    h = 600,
    rows = {},
    periodText = "Cargando...",
    summaryText = "",
    scroll = 0,
    activeInput = nil,
    inputs = {
        startDay = "",
        startMonth = "",
        startYear = "",
        endDay = "",
        endMonth = "",
        endYear = ""
    },
    fonts = {
        title = nil,
        bold = nil,
        regular = nil,
        small = nil
    },
    fontsLoaded = false
}

local columns = {
    { key = "displayName", label = "STAFF", width = 0.24, align = "left" },
    { key = "userID", label = "UID", width = 0.08, align = "center" },
    { key = "dutyTime", label = "TIEMPO", width = 0.11, align = "center" },
    { key = "dudasResueltas", label = "RESUELTAS", width = 0.12, align = "center" },
    { key = "dudasCalificadas", label = "CALIFICADAS", width = 0.13, align = "center" },
    { key = "dudasSinCalificar", label = "SIN CALIF.", width = 0.12, align = "center" },
    { key = "promedio", label = "PROMEDIO", width = 0.12, align = "center" }
}

local lastFilterPayload = nil

-- Tabla clickable REUTILIZADA (no recreada cada frame)
local clickable = {}
local clickableCount = 0

-- Cache de hover state para evitar calculos repetidos
local hoverCache = {}
local lastCursorX, lastCursorY = 0, 0

local function loadFonts()
    if ui.fontsLoaded then return end
    ui.fonts.title = dxCreateFont("fonts/bold.ttf", 16, false, "cleartype") or "default-bold"
    ui.fonts.bold = dxCreateFont("fonts/medium.ttf", 12, false, "cleartype") or "default-bold"
    ui.fonts.regular = dxCreateFont("fonts/regular.ttf", 10, false, "cleartype") or "default"
    ui.fonts.small = dxCreateFont("fonts/regular.ttf", 9, false, "cleartype") or "default-small"
    ui.fontsLoaded = true
end

local function formatNumber(value)
    local n = tonumber(value) or 0
    if n == math.floor(n) then
        return tostring(n)
    end
    return string.format("%.2f", n)
end

local function formatDutyTime(seconds)
    local totalSeconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local totalMinutes = math.floor(totalSeconds / 60)
    local hours = math.floor(totalMinutes / 60)
    local minutes = totalMinutes % 60
    return string.format("%02d:%02d", hours, minutes)
end

-- Optimizado: solo recalcula si el cursor se movio
local function updateCursorPosition()
    if not isCursorShowing() then 
        lastCursorX, lastCursorY = -1, -1
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then 
        lastCursorX, lastCursorY = -1, -1
        return false
    end
    lastCursorX, lastCursorY = cx * sx, cy * sy
    return true
end

local function isMouseInBox(x, y, w, h)
    return lastCursorX >= x and lastCursorX <= x + w and lastCursorY >= y and lastCursorY <= y + h
end

-- Dibuja rectangulo con borde (sin rounded rect para mejor rendimiento)
local function drawBox(x, y, w, h, bgColor, borderColor)
    dxDrawRectangle(x, y, w, h, bgColor)
    dxDrawRectangle(x, y, w, 1, borderColor)
    dxDrawRectangle(x, y + h - 1, w, 1, borderColor)
    dxDrawRectangle(x, y, 1, h, borderColor)
    dxDrawRectangle(x + w - 1, y, 1, h, borderColor)
end

local function parseDateParts(day, month, year, fixedHour)
    local d = tonumber(day)
    local m = tonumber(month)
    local y = tonumber(year)
    if not d or not m or not y then return nil end
    if d < 1 or d > 31 or m < 1 or m > 12 or y < 2000 or y > 2100 then return nil end
    return os.time({
        day = d,
        month = m,
        year = y,
        hour = fixedHour or 22,
        min = 0,
        sec = 0
    })
end

local function resetDefaultDates()
    local now = os.time()
    local baseStart = now - (24 * 60 * 60)
    local baseEnd = now
    ui.inputs.startDay = os.date("%d", baseStart)
    ui.inputs.startMonth = os.date("%m", baseStart)
    ui.inputs.startYear = os.date("%Y", baseStart)
    ui.inputs.endDay = os.date("%d", baseEnd)
    ui.inputs.endMonth = os.date("%m", baseEnd)
    ui.inputs.endYear = os.date("%Y", baseEnd)
end

local function buildFilterPayload()
    local startTs = parseDateParts(ui.inputs.startDay, ui.inputs.startMonth, ui.inputs.startYear, 22)
    local endTs = parseDateParts(ui.inputs.endDay, ui.inputs.endMonth, ui.inputs.endYear, 22)
    if not startTs or not endTs or endTs <= startTs then
        outputChatBox("[Panel Dudas] Fecha invalida. Usa dia/mes/ano y un rango valido. Hora fija: 22:00.", 255, 80, 80)
        return nil
    end
    return { mode = "custom", startTs = startTs, endTs = endTs }
end

local function requestStats(forceDefault)
    local payload = buildFilterPayload()
    if not payload then return end
    lastFilterPayload = payload
    triggerServerEvent("adminDudas:requestStats", localPlayer, payload)
end

local function renderStats(data)
    if type(data) ~= "table" then return end
    ui.rows = data.rows or {}
    ui.periodText = tostring(data.periodText or "N/D")
    ui.scroll = 0

    local totalDutySeconds, totalResolved, totalRated = 0, 0, 0
    for i = 1, #ui.rows do
        local row = ui.rows[i]
        totalDutySeconds = totalDutySeconds + (tonumber(row.dutySeconds) or 0)
        totalResolved = totalResolved + (tonumber(row.dudasResueltas) or 0)
        totalRated = totalRated + (tonumber(row.dudasCalificadas) or 0)
    end
    ui.summaryText = "Staff: " .. #ui.rows .. " | Tiempo duty: " .. formatDutyTime(totalDutySeconds) .. " | Resueltas: " .. totalResolved .. " | Calificadas: " .. totalRated
end

-- Registra area clickeable sin recrear tabla
local function registerClickable(id, x, y, w, h)
    clickableCount = clickableCount + 1
    local item = clickable[clickableCount]
    if not item then
        item = {}
        clickable[clickableCount] = item
    end
    item.id = id
    item.x = x
    item.y = y
    item.w = w
    item.h = h
end

-- Dibuja boton optimizado
local function drawButton(id, x, y, w, h, text, normalColor, hoverColor)
    local hover = isMouseInBox(x, y, w, h)
    drawBox(x, y, w, h, hover and hoverColor or normalColor, colors.transparent)
    dxDrawText(text, x, y, x + w, y + h, colors.btnText, 1, ui.fonts.bold, "center", "center")
    registerClickable(id, x, y, w, h)
end

local function renderPanel()
    -- Reset clickable count cada frame
    clickableCount = 0
    
    -- Actualizar posicion del cursor UNA vez por frame
    updateCursorPosition()
    
    local x, y, w, h = ui.x, ui.y, ui.w, ui.h

    -- Panel principal
    drawBox(x, y, w, h, colors.panelBg, colors.panelBorder)
    
    -- Header
    drawBox(x + 14, y + 14, w - 28, 64, colors.headerBg, colors.headerBorder)
    dxDrawText("Panel de Dudas Staff", x + 32, y + 30, x + 450, y + 60, colors.titleText, 1, ui.fonts.title, "left", "top")
    dxDrawText("Filtro por fecha (hora fija 22:00 -> 22:00)", x + 32, y + 52, x + 700, y + 74, colors.subtitleText, 1, ui.fonts.small, "left", "top")

    -- Boton cerrar
    drawButton("close", x + w - 150, y + 28, 118, 30, "Cerrar", colors.btnClose, colors.btnCloseHover)

    -- Filtros
    local filterY = y + 88
    drawBox(x + 20, filterY, w - 40, 82, colors.filterBg, colors.filterBorder)

    dxDrawText("Desde (dd/mm/aaaa)", x + 34, filterY + 10, x + 220, filterY + 28, colors.labelText, 1, ui.fonts.small, "left", "top")
    dxDrawText("Hasta (dd/mm/aaaa)", x + 300, filterY + 10, x + 480, filterY + 28, colors.labelText, 1, ui.fonts.small, "left", "top")
    dxDrawText("Hora fija: 22:00 -> 22:00", x + 560, filterY + 40, x + 780, filterY + 62, colors.infoSubtext, 1, ui.fonts.small, "left", "center")

    local boxW, boxH = 52, 28
    local rowY = filterY + 40

    local sdx, smx, syx = x + 34, x + 92, x + 150
    local edx, emx, eyx = x + 300, x + 358, x + 416

    drawBox(sdx, rowY, boxW, boxH, ui.activeInput == "startDay" and colors.inputActive or colors.inputBg, colors.inputBorder)
    drawBox(smx, rowY, boxW, boxH, ui.activeInput == "startMonth" and colors.inputActive or colors.inputBg, colors.inputBorder)
    drawBox(syx, rowY, 82, boxH, ui.activeInput == "startYear" and colors.inputActive or colors.inputBg, colors.inputBorder)
    drawBox(edx, rowY, boxW, boxH, ui.activeInput == "endDay" and colors.inputActive or colors.inputBg, colors.inputBorder)
    drawBox(emx, rowY, boxW, boxH, ui.activeInput == "endMonth" and colors.inputActive or colors.inputBg, colors.inputBorder)
    drawBox(eyx, rowY, 82, boxH, ui.activeInput == "endYear" and colors.inputActive or colors.inputBg, colors.inputBorder)

    dxDrawText(ui.inputs.startDay, sdx + 8, rowY, sdx + boxW - 6, rowY + boxH, colors.inputText, 1, ui.fonts.regular, "left", "center")
    dxDrawText(ui.inputs.startMonth, smx + 8, rowY, smx + boxW - 6, rowY + boxH, colors.inputText, 1, ui.fonts.regular, "left", "center")
    dxDrawText(ui.inputs.startYear, syx + 8, rowY, syx + 76, rowY + boxH, colors.inputText, 1, ui.fonts.regular, "left", "center")
    dxDrawText(ui.inputs.endDay, edx + 8, rowY, edx + boxW - 6, rowY + boxH, colors.inputText, 1, ui.fonts.regular, "left", "center")
    dxDrawText(ui.inputs.endMonth, emx + 8, rowY, emx + boxW - 6, rowY + boxH, colors.inputText, 1, ui.fonts.regular, "left", "center")
    dxDrawText(ui.inputs.endYear, eyx + 8, rowY, eyx + 76, rowY + boxH, colors.inputText, 1, ui.fonts.regular, "left", "center")

    registerClickable("input_startDay", sdx, rowY, boxW, boxH)
    registerClickable("input_startMonth", smx, rowY, boxW, boxH)
    registerClickable("input_startYear", syx, rowY, 82, boxH)
    registerClickable("input_endDay", edx, rowY, boxW, boxH)
    registerClickable("input_endMonth", emx, rowY, boxW, boxH)
    registerClickable("input_endYear", eyx, rowY, 82, boxH)

    drawButton("apply_filter", x + w - 170, filterY + 40, 130, 28, "Aplicar", colors.btnApply, colors.btnApplyHover)

    -- Info panel
    local infoY = y + 180
    drawBox(x + 20, infoY, w - 40, 54, colors.filterBg, colors.filterBorder)
    dxDrawText("Lapso: " .. ui.periodText, x + 30, infoY + 10, x + w - 40, infoY + 30, colors.infoText, 1, ui.fonts.regular, "left", "top", true)
    dxDrawText(ui.summaryText, x + 30, infoY + 30, x + w - 40, infoY + 50, colors.infoSubtext, 1, ui.fonts.small, "left", "top", true)

    -- Tabla
    local tableY = y + 244
    local tableH = h - 342
    drawBox(x + 20, tableY, w - 40, tableH, colors.tableBg, colors.filterBorder)

    local headX = x + 30
    local headW = w - 60
    local headH = 30
    drawBox(headX, tableY + 10, headW, headH, colors.tableHeaderBg, colors.tableHeaderBorder)

    -- Headers de columna
    local colX = headX + 8
    for i = 1, #columns do
        local col = columns[i]
        local cw = headW * col.width
        dxDrawText(col.label, colX, tableY + 10, colX + cw, tableY + 40, colors.tableHeaderText, 1, ui.fonts.small, col.align, "center")
        colX = colX + cw
    end

    -- Filas
    local rowAreaY = tableY + 46
    local rowH = 24
    local maxVisible = math.max(1, math.floor((tableH - 52) / rowH))
    local rowCount = #ui.rows
    local maxScroll = math.max(0, rowCount - maxVisible)
    
    if ui.scroll > maxScroll then ui.scroll = maxScroll end
    if ui.scroll < 0 then ui.scroll = 0 end

    for i = 1, maxVisible do
        local idx = i + ui.scroll
        local row = ui.rows[idx]
        if row then
            local ry = rowAreaY + ((i - 1) * rowH)
            local rowColor = (i % 2 == 0) and colors.rowEven or colors.rowOdd
            drawBox(headX, ry, headW, rowH - 1, rowColor, colors.rowBorder)

            local tx = headX + 8
            for j = 1, #columns do
                local col = columns[j]
                local cw = headW * col.width
                local value = row[col.key]
                if col.key == "dutyTime" then
                    value = formatDutyTime(row.dutySeconds)
                elseif col.key == "promedio" then
                    value = formatNumber(value)
                end
                dxDrawText(tostring(value or "0"), tx, ry, tx + cw, ry + rowH - 1, colors.cellText, 1, ui.fonts.regular, col.align, "center", true)
                tx = tx + cw
            end
        end
    end

    -- Scrollbar
    if maxScroll > 0 then
        local barX = x + w - 24
        local barY = rowAreaY
        local barH = maxVisible * rowH
        drawBox(barX, barY, 6, barH, colors.scrollBg, colors.filterBorder)
        local thumbH = math.max(20, (barH * maxVisible) / rowCount)
        local thumbY = barY + ((barH - thumbH) * (ui.scroll / maxScroll))
        drawBox(barX, thumbY, 6, thumbH, colors.scrollThumb, colors.scrollThumbBorder)
    end

    drawButton("refresh", x + 20, y + h - 36, 126, 24, "Actualizar", colors.btnRefresh, colors.btnRefreshHover)
end

local function handleClick()
    for i = 1, clickableCount do
        local item = clickable[i]
        if isMouseInBox(item.x, item.y, item.w, item.h) then
            local id = item.id
            if id == "close" then
                ui.visible = false
                ui.activeInput = nil
                showCursor(false)
                removeEventHandler("onClientRender", root, renderPanel)
            elseif id == "apply_filter" or id == "refresh" then
                requestStats(false)
            elseif id == "input_startDay" then
                ui.activeInput = "startDay"
            elseif id == "input_startMonth" then
                ui.activeInput = "startMonth"
            elseif id == "input_startYear" then
                ui.activeInput = "startYear"
            elseif id == "input_endDay" then
                ui.activeInput = "endDay"
            elseif id == "input_endMonth" then
                ui.activeInput = "endMonth"
            elseif id == "input_endYear" then
                ui.activeInput = "endYear"
            end
            return
        end
    end
    ui.activeInput = nil
end

addEventHandler("onClientClick", root, function(button, state)
    if not ui.visible or button ~= "left" or state ~= "down" then return end
    handleClick()
end)

addEventHandler("onClientCharacter", root, function(char)
    if not ui.visible or not ui.activeInput then return end
    local key = ui.activeInput
    local current = ui.inputs[key]
    
    if key == "startYear" or key == "endYear" then
        if char:match("%d") and #current < 4 then
            ui.inputs[key] = current .. char
        end
    elseif key == "startDay" or key == "startMonth" or key == "endDay" or key == "endMonth" then
        if char:match("%d") and #current < 2 then
            ui.inputs[key] = current .. char
        end
    end
end)

addEventHandler("onClientKey", root, function(key, press)
    if not ui.visible or not press then return end

    if key == "mouse_wheel_down" then
        ui.scroll = ui.scroll + 1
    elseif key == "mouse_wheel_up" then
        ui.scroll = ui.scroll - 1
    elseif key == "backspace" and ui.activeInput then
        local current = ui.inputs[ui.activeInput] or ""
        ui.inputs[ui.activeInput] = current:sub(1, -2)
        cancelEvent()
    elseif key == "escape" then
        ui.visible = false
        ui.activeInput = nil
        showCursor(false)
        removeEventHandler("onClientRender", root, renderPanel)
        cancelEvent()
    end
end)

addEvent("adminDudas:receiveStats", true)
addEventHandler("adminDudas:receiveStats", root, renderStats)

addEvent("adminDudas:togglePanel", true)
addEventHandler("adminDudas:togglePanel", root, function()
    if ui.inputs.startDay == "" or ui.inputs.endDay == "" then
        resetDefaultDates()
    end

    ui.visible = not ui.visible
    ui.activeInput = nil
    showCursor(ui.visible)

    if ui.visible then
        loadFonts()
        addEventHandler("onClientRender", root, renderPanel)
        if lastFilterPayload then
            triggerServerEvent("adminDudas:requestStats", localPlayer, lastFilterPayload)
        else
            requestStats(false)
        end
    else
        removeEventHandler("onClientRender", root, renderPanel)
    end
end)

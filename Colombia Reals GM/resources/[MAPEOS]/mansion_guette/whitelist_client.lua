local sx, sy = guiGetScreenSize()
local cfg = GuetteWhitelistUiCfg or {}

local ui = {
    open = false,
    assetsReady = false,
    guests = {},
    selected = nil,
    scroll = 0,
    hover = nil,
    message = "",
    messageOk = nil,
    focusField = "cid",
}

local hits = {}
local edits = { cid = nil, name = nil }
local controlsLocked = false

local function panelLayout()
    local scale = math.min(sx / 1920, sy / 1080, 1.15)
    local w = math.floor((cfg.panelW or 580) * scale + 0.5)
    local h = math.floor((cfg.panelH or 560) * scale + 0.5)
    w = math.min(w, math.floor(sx * 0.92))
    h = math.min(h, math.floor(sy * 0.9))
    w = math.max(460, w)
    h = math.max(480, h)

    local x = math.floor((sx - w) / 2)
    local y = math.floor((sy - h) / 2)
    local pad = math.max(16, math.floor(w * 0.042))
    local headerH = math.max(52, math.floor(h * 0.115))
    local innerW = w - pad * 2
    local rowH = math.max(28, math.floor(h * 0.06))
    local inputH = math.max(36, math.floor(h * 0.075))
    local btnH = math.max(34, math.floor(h * 0.072))
    local btnGap = math.max(8, math.floor(w * 0.018))
    local titleH = math.max(18, math.floor(h * 0.036))
    local labelH = math.max(16, math.floor(h * 0.03))
    local gap = math.max(8, math.floor(h * 0.016))
    local msgH = math.max(16, math.floor(h * 0.03))

    -- Zona inferior reservada (formulario + botones), de abajo hacia arriba
    local btnY = y + h - pad - btnH
    local msgY = btnY - gap - msgH
    local fieldY = msgY - gap - inputH
    local fieldLabelY = fieldY - labelH - 2
    local formTitleY = fieldLabelY - gap - titleH
    local listBottom = formTitleY - gap

    local listTop = y + headerH + gap + titleH + gap
    local listAvail = math.max(rowH * 3, listBottom - listTop)
    local listRows = math.max(3, math.min(cfg.listMaxRows or 6, math.floor(listAvail / rowH)))
    local listH = listRows * rowH
    local listY = listTop

    -- Si sobra espacio vertical, centrar un poco la lista hacia arriba y empujar form
    -- (ya está anclado el form abajo; la lista solo usa listH)

    return {
        x = x, y = y, w = w, h = h,
        pad = pad, headerH = headerH, innerW = innerW,
        rowH = rowH, inputH = inputH, btnH = btnH, btnGap = btnGap,
        titleH = titleH, labelH = labelH, gap = gap, msgH = msgH,
        listY = listY, listH = listH, listRows = listRows,
        formTitleY = formTitleY, fieldLabelY = fieldLabelY, fieldY = fieldY,
        msgY = msgY, btnY = btnY,
    }
end

local function drawTex(tex, x, y, w, h, color)
    if isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color or tocolor(255, 255, 255, 255), true)
        return true
    end
    return false
end

local function lockPlayerControls()
    if controlsLocked then return end
    toggleAllControls(false, true, false)
    controlsLocked = true
end

local function unlockPlayerControls()
    if not controlsLocked then return end
    toggleAllControls(true, true, false)
    controlsLocked = false
end

local function destroyEdits()
    for key, edit in pairs(edits) do
        if isElement(edit) then
            destroyElement(edit)
        end
        edits[key] = nil
    end
    ui.focusField = "cid"
end

local function getEditText(key)
    if isElement(edits[key]) then
        return guiGetText(edits[key]) or ""
    end
    return ""
end

local function setEditText(key, text)
    if isElement(edits[key]) then
        guiSetText(edits[key], tostring(text or ""))
    end
end

local function syncEdit(field, ix, iy, iw, ih, maxLen, masked)
    if not isElement(edits[field]) then
        edits[field] = guiCreateEdit(ix, iy, iw, ih, "", false)
        guiEditSetMaxLength(edits[field], maxLen or 48)
        if masked then
            guiEditSetMasked(edits[field], true)
        end
        guiSetAlpha(edits[field], 0.01)
        guiSetProperty(edits[field], "AlwaysOnTop", "True")
        addEventHandler("onClientGUIFocus", edits[field], function()
            ui.focusField = field
        end, false)
    else
        guiSetPosition(edits[field], ix, iy, false)
        guiSetSize(edits[field], iw, ih, false)
    end
    guiBringToFront(edits[field])
end

local function focusField(field)
    ui.focusField = field
    if isElement(edits[field]) then
        guiFocus(edits[field])
    end
end

local function pointIn(x, y, bx, by, bw, bh)
    return x >= bx and x <= bx + bw and y >= by and y <= by + bh
end

local function addHit(id, x, y, w, h, data)
    hits[id] = { x, y, w, h, data = data }
end

local function drawFallbackBtn(id, x, y, w, h, text, primary)
    local hot = ui.hover == id
    local bg = primary and (hot and { 214, 40, 40, 240 } or { 180, 28, 28, 230 })
        or (hot and { 45, 48, 58, 240 } or { 28, 30, 38, 230 })
    dxDrawRectangle(x, y, w, h, tocolor(bg[1], bg[2], bg[3], bg[4]), true)
    dxDrawText(text, x, y, x + w, y + h, tocolor(245, 245, 248, 255), 1, "default-bold", "center", "center", false, false, true)
    addHit(id, x, y, w, h)
end

local activeListRows = cfg.listMaxRows or 6

local function visibleGuests()
    local startIdx = ui.scroll + 1
    local endIdx = math.min(#ui.guests, startIdx + activeListRows - 1)
    local out = {}
    for i = startIdx, endIdx do
        out[#out + 1] = { index = i, row = ui.guests[i] }
    end
    return out
end

local function maxScroll()
    return math.max(0, #ui.guests - activeListRows)
end

local function closePanel()
    ui.open = false
    ui.hover = nil
    ui.message = ""
    ui.messageOk = nil
    ui.selected = nil
    ui.scroll = 0
    destroyEdits()
    unlockPlayerControls()
    showCursor(false)
    guiSetInputEnabled(false)
    guiSetInputMode("allow_binds")
    removeEventHandler("onClientRender", root, renderWhitelistPanel)
    removeEventHandler("onClientClick", root, clickWhitelistPanel)
    removeEventHandler("onClientKey", root, keyWhitelistPanel)
end

local function submitAdd()
    local gameId = tonumber(getEditText("cid"))
    if not gameId or gameId <= 0 then
        ui.message = "ID de juego inválido."
        ui.messageOk = false
        return
    end
    local name = getEditText("name"):gsub("^%s+", ""):gsub("%s+$", "")
    triggerServerEvent("mansion_guette:whitelistAdd", localPlayer, gameId, name)
end

local function submitRemove()
    if not ui.selected then
        ui.message = "Selecciona un invitado de la lista."
        ui.messageOk = false
        return
    end
    triggerServerEvent("mansion_guette:whitelistRemove", localPlayer, ui.selected)
end

function renderWhitelistPanel()
    if not ui.open then return end

    hits = {}
    dxDrawRectangle(0, 0, sx, sy, tocolor(0, 0, 0, 175), true)

    local L = panelLayout()
    activeListRows = L.listRows

    local x, y, w, h = L.x, L.y, L.w, L.h
    local pad, headerH = L.pad, L.headerH
    local innerW, rowH, inputH = L.innerW, L.rowH, L.inputH
    local btnH, btnGap = L.btnH, L.btnGap
    local titleH, labelH, gap = L.titleH, L.labelH, L.gap

    local useAssets = ui.assetsReady and GuetteDoorUi and GuetteDoorUi.isReady()

    if useAssets then
        drawTex(GuetteDoorUi.getTexture("panel"), x, y, w, h)
        drawTex(GuetteDoorUi.getTexture("header"), x, y, w, headerH)
    else
        dxDrawRectangle(x, y, w, h, tocolor(14, 16, 22, 245), true)
        dxDrawRectangle(x, y, w, headerH, tocolor(196, 30, 36, 255), true)
        dxDrawText("INVITADOS · MANSION GUETTE", x + pad, y, x + w - pad, y + headerH,
            tocolor(245, 245, 248, 255), 1.05, "default-bold", "left", "center", false, false, true)
    end

    -- Título de sección
    local sectionY = y + headerH + gap
    dxDrawText("Invitados con llave", x + pad, sectionY, x + w - pad, sectionY + titleH,
        tocolor(226, 232, 240, 255), 1, "default-bold", "left", "center", false, false, true)
    local countText = #ui.guests .. " registrado" .. (#ui.guests == 1 and "" or "s")
    dxDrawText(countText, x + pad, sectionY, x + w - pad, sectionY + titleH,
        tocolor(148, 163, 184, 255), 1, "default", "right", "center", false, false, true)

    -- Lista
    local listX, listY, listH = x + pad, L.listY, L.listH
    dxDrawRectangle(listX, listY, innerW, listH, tocolor(8, 10, 14, 240), true)
    dxDrawRectangle(listX, listY, innerW, 1, tocolor(75, 85, 99, 200), true)

    local visible = visibleGuests()
    if #ui.guests == 0 then
        dxDrawText("No hay invitados. Agrega uno abajo.", listX, listY, listX + innerW, listY + listH,
            tocolor(100, 116, 139, 255), 1, "default", "center", "center", false, false, true)
    else
        for i, item in ipairs(visible) do
            local row = item.row
            local ry = listY + (i - 1) * rowH
            local selected = ui.selected == row.characterId
            local hot = ui.hover == ("row_" .. row.characterId)
            if selected then
                dxDrawRectangle(listX, ry, innerW, rowH, tocolor(196, 30, 36, 55), true)
            elseif hot then
                dxDrawRectangle(listX, ry, innerW, rowH, tocolor(255, 255, 255, 12), true)
            end

            local label = tostring(row.label or "")
            local line = label ~= "" and label or ("Invitado #" .. tostring(row.characterId))
            if row.playerId then
                line = line .. "  ·  ID " .. tostring(row.playerId)
            end
            if row.online then
                line = line .. "  ·  en línea"
            end

            local textPad = math.floor(w * 0.02)
            dxDrawText(line, listX + textPad, ry, listX + innerW - textPad, ry + rowH,
                tocolor(selected and 255 or 220, selected and 235 or 230, selected and 235 or 245, 255),
                1, "default-bold", "left", "center", false, false, true)
            addHit("row_" .. row.characterId, listX, ry, innerW, rowH, row.characterId)
        end
    end

    -- Formulario (anclado abajo, sin solapar lista ni botones)
    dxDrawText("Agregar invitado", x + pad, L.formTitleY, x + w - pad, L.formTitleY + titleH,
        tocolor(226, 232, 240, 255), 1, "default-bold", "left", "center", false, false, true)

    local fieldGapX = math.max(10, math.floor(w * 0.018))
    local halfW = math.floor((innerW - fieldGapX) / 2)
    local cidX = x + pad
    local nameX = cidX + halfW + fieldGapX
    local fieldY = L.fieldY
    local textPadX = math.max(10, math.floor(w * 0.024))

    dxDrawText("ID del juego", cidX, L.fieldLabelY, cidX + halfW, L.fieldLabelY + labelH,
        tocolor(148, 163, 184, 255), 0.95, "default", "left", "center", false, false, true)
    dxDrawText("Nombre (opcional)", nameX, L.fieldLabelY, nameX + halfW, L.fieldLabelY + labelH,
        tocolor(148, 163, 184, 255), 0.95, "default", "left", "center", false, false, true)

    if useAssets then
        local cidFocus = ui.focusField == "cid"
        local nameFocus = ui.focusField == "name"
        drawTex(GuetteDoorUi.getTexture(cidFocus and "inputFocus" or "input"), cidX, fieldY, halfW, inputH)
        drawTex(GuetteDoorUi.getTexture(nameFocus and "inputFocus" or "input"), nameX, fieldY, halfW, inputH)
    else
        dxDrawRectangle(cidX, fieldY, halfW, inputH, tocolor(10, 12, 18, 255), true)
        dxDrawRectangle(nameX, fieldY, halfW, inputH, tocolor(10, 12, 18, 255), true)
    end

    syncEdit("cid", cidX, fieldY, halfW, inputH, 8, false)
    syncEdit("name", nameX, fieldY, halfW, inputH, 32, false)
    addHit("field_cid", cidX, fieldY, halfW, inputH)
    addHit("field_name", nameX, fieldY, halfW, inputH)

    local cidText = getEditText("cid")
    local nameText = getEditText("name")
    local caret = function(field)
        return ui.focusField == field and (math.floor(getTickCount() / 500) % 2 == 0 and "|" or "") or ""
    end
    dxDrawText((cidText ~= "" and cidText or "Ej: 12") .. caret("cid"),
        cidX + textPadX, fieldY, cidX + halfW - textPadX, fieldY + inputH,
        tocolor(cidText ~= "" and 241 or 100, cidText ~= "" and 245 or 116, cidText ~= "" and 249 or 139, 255),
        1, "default-bold", "left", "center", false, false, true)
    dxDrawText((nameText ~= "" and nameText or "Nombre del invitado") .. caret("name"),
        nameX + textPadX, fieldY, nameX + halfW - textPadX, fieldY + inputH,
        tocolor(nameText ~= "" and 241 or 100, nameText ~= "" and 245 or 116, nameText ~= "" and 249 or 139, 255),
        1, "default-bold", "left", "center", false, false, true)

    if ui.message ~= "" then
        local col = ui.messageOk and tocolor(74, 222, 128, 255) or tocolor(248, 113, 113, 255)
        dxDrawText(ui.message, x + pad, L.msgY, x + w - pad, L.msgY + L.msgH, col, 1, "default-bold", "left", "center", false, false, true)
    end

    local btnY = L.btnY
    local btnW = math.floor((innerW - btnGap * 2) / 3)
    drawFallbackBtn("add", x + pad, btnY, btnW, btnH, "Agregar", true)
    drawFallbackBtn("remove", x + pad + btnW + btnGap, btnY, btnW, btnH, "Quitar", false)
    drawFallbackBtn("close", x + pad + (btnW + btnGap) * 2, btnY, btnW, btnH, "Cerrar", false)

    local cx, cy = getCursorPosition()
    if cx then
        cx, cy = cx * sx, cy * sy
        ui.hover = nil
        for id, r in pairs(hits) do
            if pointIn(cx, cy, r[1], r[2], r[3], r[4]) then
                ui.hover = id
                break
            end
        end
    end
end

function clickWhitelistPanel(button, state)
    if not ui.open or button ~= "left" or state ~= "down" then return end
    local cx, cy = getCursorPosition()
    if not cx then return end
    cx, cy = cx * sx, cy * sy

    if hits.field_cid and pointIn(cx, cy, hits.field_cid[1], hits.field_cid[2], hits.field_cid[3], hits.field_cid[4]) then
        focusField("cid")
        cancelEvent()
        return
    end
    if hits.field_name and pointIn(cx, cy, hits.field_name[1], hits.field_name[2], hits.field_name[3], hits.field_name[4]) then
        focusField("name")
        cancelEvent()
        return
    end

    for id, r in pairs(hits) do
        if id:sub(1, 4) == "row_" and pointIn(cx, cy, r[1], r[2], r[3], r[4]) then
            ui.selected = r.data
            ui.message = ""
            cancelEvent()
            return
        end
    end

    if hits.add and pointIn(cx, cy, hits.add[1], hits.add[2], hits.add[3], hits.add[4]) then
        submitAdd()
        cancelEvent()
        return
    end
    if hits.remove and pointIn(cx, cy, hits.remove[1], hits.remove[2], hits.remove[3], hits.remove[4]) then
        submitRemove()
        cancelEvent()
        return
    end
    if hits.close and pointIn(cx, cy, hits.close[1], hits.close[2], hits.close[3], hits.close[4]) then
        closePanel()
        cancelEvent()
        return
    end
end

function keyWhitelistPanel(key, press)
    if not ui.open or not press then return end
    if key == "escape" then
        closePanel()
        cancelEvent()
        return
    end
    if key == "mouse_wheel_up" then
        ui.scroll = math.max(0, ui.scroll - 1)
        cancelEvent()
        return
    end
    if key == "mouse_wheel_down" then
        ui.scroll = math.min(maxScroll(), ui.scroll + 1)
        cancelEvent()
        return
    end
    cancelEvent()
end

local function applyGuestList(list)
    ui.guests = type(list) == "table" and list or {}
    table.sort(ui.guests, function(a, b)
        return tonumber(a.characterId) < tonumber(b.characterId)
    end)
    if ui.selected then
        local stillThere = false
        for _, row in ipairs(ui.guests) do
            if tonumber(row.characterId) == tonumber(ui.selected) then
                stillThere = true
                break
            end
        end
        if not stillThere then
            ui.selected = nil
        end
    end
    if ui.scroll > maxScroll() then
        ui.scroll = maxScroll()
    end
end

local function beginPanel(guests)
    ui.open = true
    ui.message = ""
    ui.messageOk = nil
    ui.selected = nil
    ui.scroll = 0
    ui.assetsReady = GuetteDoorUi and GuetteDoorUi.isReady() or false
    applyGuestList(guests)
    setEditText("cid", "")
    setEditText("name", "")

    lockPlayerControls()
    showCursor(true)
    guiSetInputEnabled(true)
    guiSetInputMode("no_binds_when_editing")

    addEventHandler("onClientRender", root, renderWhitelistPanel)
    addEventHandler("onClientClick", root, clickWhitelistPanel)
    addEventHandler("onClientKey", root, keyWhitelistPanel, true, "high")

    setTimer(function()
        if ui.open then
            focusField("cid")
        end
    end, 50, 1)
end

local function openWhitelistPanel(guests)
    if ui.open then
        closePanel()
    end
    if GuetteDoorUi and GuetteDoorUi.ensureLoaded then
        GuetteDoorUi.ensureLoaded(function(ok)
            ui.assetsReady = ok == true
            beginPanel(guests)
        end)
    else
        beginPanel(guests)
    end
end

addEvent("mansion_guette:whitelistOpenPanel", true)
addEventHandler("mansion_guette:whitelistOpenPanel", resourceRoot, function(guests)
    openWhitelistPanel(guests)
end)

addEvent("mansion_guette:whitelistPanelUpdate", true)
addEventHandler("mansion_guette:whitelistPanelUpdate", resourceRoot, function(guests, ok, msg)
    applyGuestList(guests)
    if msg and tostring(msg) ~= "" then
        ui.message = tostring(msg)
        ui.messageOk = ok == true
    end
    if ok == true then
        setEditText("cid", "")
        setEditText("name", "")
        focusField("cid")
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if ui.open then
        closePanel()
    else
        destroyEdits()
        unlockPlayerControls()
    end
end)

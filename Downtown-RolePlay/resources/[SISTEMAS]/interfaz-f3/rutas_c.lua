--[[
    Lista de conductores y sus rutas, dentro del F3.
]]

F3RutasUI = {
    enabled = false,
    factionId = 0,
    total = 0,
    fecha = "",
    drivers = {},
    scroll = 0,
    maxScroll = 0,
    query = "",
    edit = nil,
    searchHit = nil,
    lastRequest = 0,
}

addEvent("f3rutas:sync", true)
addEventHandler("f3rutas:sync", root, function(payload)
    if type(payload) ~= "table" then return end
    F3RutasUI.enabled = payload.enabled == true
    F3RutasUI.factionId = tonumber(payload.factionId) or 0
    F3RutasUI.total = tonumber(payload.total) or 0
    F3RutasUI.fecha = tostring(payload.fecha or "")
    F3RutasUI.drivers = type(payload.drivers) == "table" and payload.drivers or {}
end)

function F3Rutas_request(factionId)
    local now = getTickCount()
    if now - (F3RutasUI.lastRequest or 0) < 400 then return end
    F3RutasUI.lastRequest = now
    triggerServerEvent("f3rutas:request", localPlayer, factionId)
end

function F3Rutas_close()
    if isElement(F3RutasUI.edit) then
        destroyElement(F3RutasUI.edit)
    end
    F3RutasUI.edit = nil
    F3RutasUI.query = ""
    F3RutasUI.scroll = 0
    F3RutasUI.searchHit = nil
end

function F3Rutas_scroll(delta)
    local maxScroll = tonumber(F3RutasUI.maxScroll) or 0
    local nextOffset = (tonumber(F3RutasUI.scroll) or 0) + delta
    if nextOffset < 0 then nextOffset = 0 end
    if nextOffset > maxScroll then nextOffset = maxScroll end
    F3RutasUI.scroll = nextOffset
end

local function matches(name, query)
    if query == "" then return true end
    name = string.lower(tostring(name or "")):gsub("_", " ")
    return string.find(name, query, 1, true) ~= nil
end

local function filteredDrivers()
    local query = string.lower(tostring(F3RutasUI.query or "")):gsub("^%s+", ""):gsub("%s+$", "")
    local out = {}
    for _, driver in ipairs(F3RutasUI.drivers or {}) do
        if matches(driver.nombre, query) then
            out[#out + 1] = driver
        end
    end
    return out
end

function F3Rutas_draw(viewX, viewY, viewW, viewH, contentY)
    if type(F3) ~= "table" then return end
    local mine = tonumber(F3RutasUI.factionId) == (type(F3.factionId) == "function" and F3.factionId() or 0)
    local pad = 16
    local x = viewX + pad
    local w = viewW - pad * 2
    local y = contentY + 12

    if not isElement(F3RutasUI.edit) then
        F3RutasUI.edit = guiCreateEdit(-1000, -1000, 0, 0, F3RutasUI.query or "", false)
        addEventHandler("onClientGUIChanged", F3RutasUI.edit, function()
            F3RutasUI.query = guiGetText(source) or ""
            F3RutasUI.scroll = 0
        end)
    end
    local live = guiGetText(F3RutasUI.edit) or ""
    if live ~= (F3RutasUI.query or "") then
        F3RutasUI.query = live
        F3RutasUI.scroll = 0
    end

    local searchH = 36
    local focused = guiGetInputEnabled() and isElement(F3RutasUI.edit)
    local searchKey = focused and "inputs/search_focus" or "inputs/search"
    if not Components_draw(searchKey, x, y, w, searchH, 1) then
        dxDrawRectangle(x, y, w, searchH, tocolor(16, 12, 16, 230))
    end
    Components_draw("icons/ic_search", x + 12, y + 8, 20, 20, 0.9)
    local shown = F3RutasUI.query
    local textCol = F3.themeCol(F3.INK, 1)
    if shown == "" and not focused then
        shown = "Buscar conductor..."
        textCol = F3.themeCol(F3.MUTED, 1)
    elseif focused and (getTickCount() % 1000 < 500) then
        shown = shown .. "|"
    end
    dxDrawText(shown, x + 42, y, x + w - 12, y + searchH, textCol, 1, F3.fontRegular, "left", "center", true)
    F3RutasUI.searchHit = { x = x, y = y, w = w, h = searchH }

    local infoY = y + searchH + 10
    if not mine or not F3RutasUI.enabled then
        dxDrawText("Cargando rutas de la faccion...", x, infoY, x + w, infoY + 28, F3.themeCol(F3.MUTED, 1), 1, F3.fontBold, "left", "center")
        F3RutasUI.maxScroll = 0
        return
    end

    local fecha = F3RutasUI.fecha ~= "" and F3RutasUI.fecha or "Ninguna"
    dxDrawText(tostring(F3RutasUI.total) .. " rutas", x, infoY, x + 220, infoY + 24, F3.themeCol(F3.GREEN, 1), 1, F3.fontBold, "left", "center", true)
    dxDrawText("Ultima  " .. fecha, x + 220, infoY, x + w, infoY + 24, F3.themeCol(F3.MUTED, 1), 1, F3.fontRegular, "right", "center", true)

    local headY = infoY + 30
    dxDrawText("CONDUCTOR", x + 44, headY, x + w - 120, headY + 18, F3.themeCol(F3.MUTED, 1), 1, F3.fontKicker, "left", "center")
    dxDrawText("RUTAS", x + w - 120, headY, x + w - 16, headY + 18, F3.themeCol(F3.MUTED, 1), 1, F3.fontKicker, "right", "center")

    local list = filteredDrivers()
    local rowH, gap = 34, 6
    local rowY0 = headY + 24
    local listBottom = viewY + viewH - 16
    local listMax = math.max(1, math.floor((listBottom - rowY0) / (rowH + gap)))
    local maxScroll = math.max(0, #list - listMax)
    if F3RutasUI.scroll > maxScroll then F3RutasUI.scroll = maxScroll end
    if F3RutasUI.scroll < 0 then F3RutasUI.scroll = 0 end
    F3RutasUI.maxScroll = maxScroll

    if #list == 0 then
        local empty = (F3RutasUI.query or "") == "" and "Todavia no hay rutas registradas." or "No hay conductores con este filtro."
        dxDrawText(empty, x, rowY0 + 20, x + w, rowY0 + 60, F3.themeCol(F3.MUTED, 1), 1, F3.fontRegular, "center", "center")
        return
    end

    local shownRows = math.min(listMax, #list)
    for i = 1, shownRows do
        local index = i + F3RutasUI.scroll
        local driver = list[index]
        local rowY = rowY0 + (i - 1) * (rowH + gap)
        local hovered = isMouseInPosition(x, rowY, w - 10, rowH)
        Components_row(x, rowY, w - 12, rowH, 1, false, hovered)
        local numCol = index <= 3 and F3.themeCol(F3.ACCENT, 1) or F3.themeCol(F3.MUTED, 1)
        dxDrawText(tostring(index), x + 8, rowY, x + 36, rowY + rowH, numCol, 1, F3.fontBold, "center", "center")
        dxDrawText(tostring(driver.nombre or "Desconocido"):gsub("_", " "), x + 44, rowY, x + w - 130, rowY + rowH, F3.themeCol(F3.INK, 1), 1, F3.fontRegular, "left", "center", true)
        dxDrawText(tostring(driver.rutas or 0), x + w - 130, rowY, x + w - 28, rowY + rowH, F3.themeCol(F3.GREEN, 1), 1, F3.fontBold, "right", "center")
    end
    F3.drawScrollBar(x + w - 6, rowY0, shownRows * (rowH + gap) - gap, F3RutasUI.scroll, #list, listMax)
end

function F3Rutas_click()
    local hit = F3RutasUI.searchHit
    if not hit or not isMouseInPosition(hit.x, hit.y, hit.w, hit.h) then
        return false
    end
    if isElement(F3RutasUI.edit) then
        guiBringToFront(F3RutasUI.edit)
        guiSetInputEnabled(true)
    end
    return true
end

--[[
    panel_mdt.lua — /panel policial con tablet (funciones originales)
]]

local dxCreateFont = function(path, ...)
    return _G.dxCreateFont(PoliFile(path), ...)
end
local dxCreateTexture = function(path, ...)
    return _G.dxCreateTexture(PoliFile(path), ...)
end
local dxDrawImage = function(x, y, w, h, src, ...)
    if type(src) == "string" then src = PoliFile(src) end
    return _G.dxDrawImage(x, y, w, h, src, ...)
end

anchoPantalla, altoPantalla = guiGetScreenSize()
escaladoX, escaladoY = anchoPantalla / 1920, altoPantalla / 1080
panelAncho, panelAlto = 987 * escaladoX, 590 * escaladoY

texturas = texturas or {}
fuentes = fuentes or {}

local CONTENT_X, CONTENT_Y = 28, 78
local CONTENT_W, CONTENT_H = 931, 470
local ANIM_MS = 420
local TAB_ANIM_MS = 180

local estaVisible, enAnimacion = false, false
local inicioAnimacion = 0
local alphaPanel, escalaAnimacion = 0, 0.7
local renderOn = false

local S = {
    highAdmin = false,
    rows = {},
    names = {},
    selected = {},
    selectedIdx = 0,
    scroll = 0,
    maxScroll = 0,
    filter = "",
    filter2 = "",
    histDesde = "",
    histHasta = "",
    formNombre = "",
    formRazon = "",
    statusIndex = 2,
    overlay = nil,
    activeInput = nil,
    notifyText = nil,
    notifyUntil = 0,
    loading = false,
    ui = {},
}

local STATUS_LIST = { "Urgente", "Activa", "Suspendida" }
local APP_CODE = {
    ordenes = 1,
    arrestos = 2,
    deposito = 3,
    robados = 4,
    multas = 5,
    licencias = 6,
    depositoHist = 7,
}

local function easeOutQuad(t)
    return 1 - (1 - t) * (1 - t)
end

function comprobarPosicionPuntero(x, y, w, h, px, py)
    return px and py and px >= x and px <= x + w and py >= y and py <= y + h
end

function transformarRectangulo(relX, relY, relW, relH, centroX, centroY, escala)
    local relCentroX = relX - (panelAncho / 2)
    local relCentroY = relY - (panelAlto / 2)
    return centroX + relCentroX * escala, centroY + relCentroY * escala, relW * escala, relH * escala
end

local function aMul(a)
    return math.floor(255 * math.max(0, math.min(1, a or 1)))
end

local function ink(a)
    return Theme_tocolor("ink", a)
end

local function muted(a)
    return Theme_tocolor("muted", a)
end

local function trunc(s, n)
    s = tostring(s or "")
    if #s <= n then return s end
    return s:sub(1, n - 2) .. ".."
end

local function notify(msg, r, g, b)
    S.notifyText = tostring(msg or "")
    S.notifyColor = { r or 80, g or 200, b or 120 }
    S.notifyUntil = getTickCount() + 3500
end

local function storeHit(key, x, y, w, h)
    S.ui[key] = { x = x, y = y, w = w, h = h }
    return x, y, w, h
end

local function hit(key, px, py)
    local r = S.ui[key]
    if not r then return false end
    return comprobarPosicionPuntero(r.x, r.y, r.w, r.h, px, py)
end

local function getDefaultDepositoHistDateRange()
    local now = os.time()
    return os.date("%Y-%m-%d", now - 30 * 24 * 3600), os.date("%Y-%m-%d", now)
end

local function selectedCount()
    local n = 0
    for _ in pairs(S.selected) do n = n + 1 end
    return n
end

local function selectedIndices()
    local t = {}
    for i in pairs(S.selected) do
        table.insert(t, i)
    end
    table.sort(t)
    return t
end

local function lower(s)
    return string.lower(tostring(s or ""))
end

local function matchesFilter(row, app)
    local q = lower(S.filter)
    if q == "" then return true end
    if app == "ordenes" then
        return lower(row.nombre):find(q, 1, true) or lower(row.razon):find(q, 1, true) or lower(row.agente):find(q, 1, true) or tostring(row.ordenID):find(q, 1, true)
    elseif app == "arrestos" then
        return lower(row.nombre):find(q, 1, true) or lower(row.delitos):find(q, 1, true) or lower(row.dni):find(q, 1, true)
    elseif app == "robados" then
        return lower(row.objetoID):find(q, 1, true) or lower(row.modelName):find(q, 1, true) or lower(row.roboID):find(q, 1, true)
    elseif app == "multas" then
        return lower(row.razon):find(q, 1, true) or lower(row.agente):find(q, 1, true) or lower(row.characterID):find(q, 1, true)
    elseif app == "licencias" then
        return lower(row.titular):find(q, 1, true) or lower(row.arma):find(q, 1, true) or lower(row.agente):find(q, 1, true)
    elseif app == "deposito" or app == "depositoHist" then
        return lower(row.matricula):find(q, 1, true) or lower(row.propietario):find(q, 1, true) or lower(row.vehicleID):find(q, 1, true)
    end
    return true
end

local function filteredRows()
    local out = {}
    for _, row in ipairs(S.rows) do
        if matchesFilter(row, tabActiva) then
            table.insert(out, row)
        end
    end
    return out
end

local function firstSelected()
    local rows = filteredRows()
    return rows[S.selectedIdx]
end

local function applyEditText(txt)
    txt = tostring(txt or "")
    local k = S.activeInput
    if k == "filter" then S.filter = txt
    elseif k == "filter2" then S.filter2 = txt
    elseif k == "formNombre" then S.formNombre = txt
    elseif k == "formRazon" then S.formRazon = txt
    elseif k == "histDesde" then S.histDesde = txt
    elseif k == "histHasta" then S.histHasta = txt
    end
end

local function ensureEditBox()
    if isElement(cuadroEditBusqueda) then return end
    cuadroEditBusqueda = guiCreateEdit(0, 0, 1, 1, "", false)
    guiSetAlpha(cuadroEditBusqueda, 0)
    guiSetVisible(cuadroEditBusqueda, false)
    addEventHandler("onClientGUIChanged", cuadroEditBusqueda, function()
        if source == cuadroEditBusqueda then
            applyEditText(guiGetText(cuadroEditBusqueda))
        end
    end)
end

local function setActiveInput(key)
    S.activeInput = key
    busquedaEnfocada = key ~= nil
    ensureEditBox()
    if key and isElement(cuadroEditBusqueda) then
        local map = {
            filter = S.filter,
            filter2 = S.filter2,
            formNombre = S.formNombre,
            formRazon = S.formRazon,
            histDesde = S.histDesde,
            histHasta = S.histHasta,
        }
        guiSetText(cuadroEditBusqueda, tostring(map[key] or ""))
        guiSetVisible(cuadroEditBusqueda, true)
        guiBringToFront(cuadroEditBusqueda)
        guiSetInputEnabled(true)
        guiFocus(cuadroEditBusqueda)
    elseif isElement(cuadroEditBusqueda) then
        guiSetVisible(cuadroEditBusqueda, false)
        guiSetInputEnabled(false)
    end
end

local function requestData(app)
    local code = APP_CODE[app]
    if not code then return end
    S.loading = true
    notify("Cargando datos...", 96, 165, 250)
    if code == 3 then
        triggerServerEvent("onSolicitarDatosPanel", localPlayer, 3, S.filter, S.filter2)
    elseif code == 7 then
        triggerServerEvent("onSolicitarDatosPanel", localPlayer, 7, nil, nil, S.histDesde, S.histHasta)
    else
        triggerServerEvent("onSolicitarDatosPanel", localPlayer, code)
    end
end

local function attachRender(on)
    if on and not renderOn then
        addEventHandler("onClientRender", root, PanelMDT_render)
        renderOn = true
    elseif not on and renderOn then
        removeEventHandler("onClientRender", root, PanelMDT_render)
        renderOn = false
    end
end

local function resetAppState()
    S.selected = {}
    S.selectedIdx = 0
    S.scroll = 0
    S.filter = ""
    S.filter2 = ""
    S.formNombre, S.formRazon = "", ""
    S.statusIndex = 2
    S.overlay = nil
    S.activeInput = nil
    S.ui = {}
    setActiveInput(nil)
end

function PanelMDT_onHome()
    resetAppState()
end

function PanelMDT_onOpenApp(appId)
    if appId ~= "deposito" and appId ~= "depositoHist" and appId ~= "multas" then
        return
    end
    resetAppState()
    if appId == "depositoHist" then
        S.histDesde, S.histHasta = getDefaultDepositoHistDateRange()
    end
    requestData(appId)
end

function PanelMDT_setHighAdmin(show)
    S.highAdmin = show == true
end

function PanelMDT_refreshDeposito()
    if tabActiva == "deposito" then
        requestData("deposito")
    end
end

function PanelMDT_cerrar()
    if not estaVisible and not enAnimacion then return end
    estaVisible = false
    enAnimacion = true
    inicioAnimacion = getTickCount()
    setActiveInput(nil)
    showCursor(false)
    guiSetInputEnabled(false)
    setElementData(localPlayer, "GUIPol", false)
    setElementData(localPlayer, "nogui", false)
    toggleAllControls(true)
end

function cerrarPanel()
    PanelMDT_cerrar()
end

function PanelMDT_abrir(sql1)
    if estaVisible then
        return
    end
    ensureEditBox()
    S.rows = {}
    S.names = {}
    if type(sql1) == "table" then
        for _, v in ipairs(sql1) do
            table.insert(S.rows, v)
        end
    end
    resetAppState()
    S.histDesde, S.histHasta = getDefaultDepositoHistDateRange()
    datosPanel = {
        factionName = "Tránsito y Transporte de Colombia",
        factionID = 21,
        onDuty = true,
        prestige = { name = "MDT", color = { 96, 165, 250 } },
    }
    estaVisible = true
    enAnimacion = true
    inicioAnimacion = getTickCount()
    alphaPanel = 0
    escalaAnimacion = 0.7
    showCursor(true)
    setElementData(localPlayer, "GUIPol", true)
    setElementData(localPlayer, "nogui", true)
    if type(TabletChrome_reset) == "function" then
        TabletChrome_reset()
    end
    attachRender(true)
end

function PanelMDT_recibir(code, consulta, consulta2)
    S.loading = false
    S.names = consulta2 or {}
    S.rows = {}
    S.selected = {}
    S.selectedIdx = 0
    consulta = consulta or {}
    if code == 1 then
        for _, v in ipairs(consulta) do
            local st = tostring(v.estado or "")
            if st == "Activa" or st == "Urgente" or st == "Suspendida" or st == "Eliminada" then
                table.insert(S.rows, v)
            end
        end
    elseif code == 2 then
        for _, v in ipairs(consulta) do table.insert(S.rows, v) end
    elseif code == 3 or code == 7 then
        for _, v in ipairs(consulta) do table.insert(S.rows, v) end
    elseif code == 4 then
        for _, v in ipairs(consulta) do
            if v then
                local modelName = tostring(getVehicleNameFromModel(tonumber(v.model) or 0) or v.model or "?")
                v.modelName = modelName
                table.insert(S.rows, v)
            end
        end
    elseif code == 5 then
        for _, v in ipairs(consulta) do table.insert(S.rows, v) end
    elseif code == 6 then
        for _, v in ipairs(consulta) do
            local wid = tonumber(v.weapon)
            local arma = (wid and getWeaponNameFromID(wid) or "?") .. " - " .. tostring(v.weapon)
            local titular = consulta2 and consulta2[tonumber(v.cID)] or ""
            local agente = consulta2 and consulta2[tonumber(v.cIDJusticia)] or ""
            local estado = (tonumber(v.status) == 0) and "Válida" or ("Anulada (" .. tostring(consulta2 and consulta2[tonumber(v.cIDJusticiaNull)] or "?") .. ")")
            v.arma, v.titular, v.agente, v.estadoTxt = arma, titular, agente, estado
            table.insert(S.rows, v)
        end
    end
    notify(#S.rows .. " registros", 148, 163, 184)
end

local function drawBtn(x, y, w, h, label, a, hover, style)
    if type(Components_button) == "function" then
        Components_button(style or "dark", x, y, w, h, label, a, hover)
        return
    end
    UI_button(x, y, w, h, label, a, hover, style)
end

local function drawInput(x, y, w, h, text, placeholder, focused, a)
    if type(Components_input) == "function" then
        Components_input(x, y, w, h, text, placeholder, focused, a)
        return
    end
    dxDrawRectangle(x, y, w, h, tocolor(28, 34, 48, aMul(a)), false)
    dxDrawText((text ~= "" and text) or placeholder, x + 10, y, x + w - 10, y + h, muted(a), 1, fuentes.cuerpo, "left", "center", true)
end

local function drawRowBg(x, y, w, h, selected, a)
    if type(Components_row) == "function" and Components_row(x, y, w, h, selected, a) then
        return
    end
    UI_card(x, y, w, h, a, 10, selected)
end

local function estadoColor(estado, a)
    local st = tostring(estado or "")
    if st == "Activa" or st == "Válida" or st == "En deposito" then
        if st == "En deposito" then return tocolor(248, 113, 113, aMul(a)) end
        return tocolor(52, 199, 89, aMul(a))
    elseif st:find("Urgente") then
        return tocolor(251, 191, 36, aMul(a))
    elseif st:find("Suspendida") or st:find("Anulada") then
        return tocolor(248, 113, 113, aMul(a))
    elseif st:find("Eliminada") then
        return tocolor(96, 165, 250, aMul(a))
    end
    return tocolor(52, 199, 89, aMul(a))
end

local function drawActionBar(centroX, centroY, esc, a, px, py, buttons, relY)
    local startX = CONTENT_X + 8
    local gap, btnW = 8, 118
    for i, b in ipairs(buttons) do
        local x, y, w, h = transformarRectangulo((startX + (i - 1) * (btnW + gap)) * escaladoX, relY * escaladoY, btnW * escaladoX, 32 * escaladoY, centroX, centroY, esc)
        storeHit(b.id, x, y, w, h)
        drawBtn(x, y, w, h, b.label, a, hit(b.id, px, py), b.style or (b.accent and "accent" or "dark"))
    end
end

local function drawNotifyBar(centroX, centroY, esc, a)
    if not S.notifyText or getTickCount() > S.notifyUntil then return end
    local x, y, w, h = transformarRectangulo(CONTENT_X * escaladoX, (CONTENT_Y + CONTENT_H - 22) * escaladoY, CONTENT_W * escaladoX, 22 * escaladoY, centroX, centroY, esc)
    local c = S.notifyColor or { 148, 163, 184 }
    dxDrawText(S.notifyText, x, y, x + w, y + h, tocolor(c[1], c[2], c[3], aMul(a)), 1, fuentes.pequena, "left", "center", true)
end

local function rowLine(app, v)
    if app == "ordenes" then
        return string.format("#%s   %s   ·   %s", tostring(v.ordenID or "?"), trunc(v.nombre, 22), trunc(v.razon, 42)), tostring(v.estado or "-")
    elseif app == "arrestos" then
        return string.format("#%s   %s   ·   DNI %s   ·   %s", tostring(v.historialID or "?"), trunc(v.nombre, 20), tostring(v.dni or "-"), trunc(v.delitos, 36)), tostring(v.agente or "")
    elseif app == "robados" then
        return string.format("#%s   ID %s   ·   %s", tostring(v.roboID or "?"), tostring(v.objetoID or "?"), trunc(v.modelName or "?", 28)), "Robo"
    elseif app == "multas" then
        return string.format("#%s   $%s   ·   DNI %s   ·   %s", tostring(v.ind or "?"), tostring(v.cantidad or 0), tostring(v.characterID or "-"), trunc(v.razon, 36)), tostring(v.agente or "")
    elseif app == "licencias" then
        return string.format("#%s   %s   ·   %s", tostring(v.licenciaID or "?"), trunc(v.titular, 22), trunc(v.arma, 22)), tostring(v.estadoTxt or "")
    elseif app == "deposito" or app == "depositoHist" then
        return string.format("#%s   vID %s   %s   ·   %s   ·   %s", tostring(v.depositoID or "?"), tostring(v.vehicleID or "?"), trunc(v.matricula, 10), trunc(v.modelo, 14), trunc(v.propietario, 16)), tostring(v.estado or "")
    end
    return "?", ""
end

local function drawList(centroX, centroY, esc, a, px, py, listRelY, listH, rowH)
    local rows = filteredRows()
    local lx, ly, lw, lh = transformarRectangulo((CONTENT_X + 8) * escaladoX, listRelY * escaladoY, (CONTENT_W - 16) * escaladoX, listH * escaladoY, centroX, centroY, esc)
    storeHit("list", lx, ly, lw, lh)
    local rowPxH = rowH * escaladoY * esc
    local visible = math.max(1, math.floor(lh / math.max(1, rowPxH)))
    S.maxScroll = math.max(0, #rows - visible)
    S.scroll = math.min(S.scroll, S.maxScroll)
    local startIdx = S.scroll + 1
    local endIdx = math.min(#rows, startIdx + visible - 1)

    if #rows == 0 then
        dxDrawText(S.loading and "Cargando..." or "Sin registros.", lx, ly, lx + lw, ly + lh, muted(a), 1, fuentes.cuerpo, "center", "center")
        return rows
    end

    for i = startIdx, endIdx do
        local v = rows[i]
        local localY = listRelY + (i - startIdx) * rowH
        local rx, ry, rw, rh = transformarRectangulo((CONTENT_X + 8) * escaladoX, localY * escaladoY, (CONTENT_W - 16) * escaladoX, (rowH - 4) * escaladoY, centroX, centroY, esc)
        local selected = S.selected[i] == true or S.selectedIdx == i
        drawRowBg(rx, ry, rw, rh, selected, a)
        local line, badge = rowLine(tabActiva, v)
        dxDrawText(line, rx + 14 * escaladoX, ry, rx + rw - 120 * escaladoX, ry + rh, ink(a), 1, fuentes.cuerpo, "left", "center", true)
        dxDrawText(badge, rx + rw - 118 * escaladoX, ry, rx + rw - 12 * escaladoX, ry + rh, estadoColor(badge, a), 1, fuentes.pequena, "right", "center", true)
        storeHit("row_" .. i, rx, ry, rw, rh)
    end
    return rows
end

local function drawOverlay(centroX, centroY, esc, a, px, py)
    if not S.overlay then return end
    dxDrawRectangle(0, 0, anchoPantalla, altoPantalla, tocolor(0, 0, 0, aMul(a * 0.45)), false)
    local mx, my, mw, mh = transformarRectangulo((CONTENT_X + 140) * escaladoX, (CONTENT_Y + 70) * escaladoY, 650 * escaladoX, 300 * escaladoY, centroX, centroY, esc)
    if not Components_draw("panels/modal", mx, my, mw, mh, a) then
        UI_card(mx, my, mw, mh, a, 16)
    end

    local title = "Acción"
    if S.overlay == "create" then title = "Nueva orden de búsqueda"
    elseif S.overlay == "edit" then title = "Modificar orden"
    elseif S.overlay == "delete" then title = "Eliminar orden"
    elseif S.overlay == "retirar" then title = "Quitar cepo"
    elseif S.overlay == "orfano" then title = "Eliminar registro huérfano"
    end
    dxDrawText(title, mx, my + 18 * escaladoY, mx + mw, my + 48 * escaladoY, ink(a), 1, fuentes.grande, "center", "center")

    if S.overlay == "create" or S.overlay == "edit" then
        local ix, iy, iw, ih = mx + 40 * escaladoX, my + 70 * escaladoY, mw - 80 * escaladoX, 36 * escaladoY
        storeHit("formNombre", ix, iy, iw, ih)
        drawInput(ix, iy, iw, ih, S.formNombre, "Nombre o matrícula...", S.activeInput == "formNombre", a)
        ix, iy = mx + 40 * escaladoX, my + 118 * escaladoY
        storeHit("formRazon", ix, iy, iw, ih)
        drawInput(ix, iy, iw, ih, S.formRazon, "Razón...", S.activeInput == "formRazon", a)
        if S.overlay == "edit" then
            ix, iy, iw, ih = mx + 40 * escaladoX, my + 166 * escaladoY, 240 * escaladoX, 32 * escaladoY
            storeHit("statusCycle", ix, iy, iw, ih)
            drawBtn(ix, iy, iw, ih, "Estado: " .. (STATUS_LIST[S.statusIndex] or "Activa"), a, hit("statusCycle", px, py), "accent")
        end
    elseif S.overlay == "delete" then
        dxDrawText("¿Eliminar la orden seleccionada?\nEsta acción no se podrá deshacer.", mx + 24, my + 80 * escaladoY, mx + mw - 24, my + 150 * escaladoY, muted(a), 1, fuentes.cuerpo, "center", "center")
    elseif S.overlay == "retirar" then
        dxDrawText("¿Quitar el cepo y dejar el vehículo a tu lado?\nSi está inactivo, se activará automáticamente.", mx + 24, my + 80 * escaladoY, mx + mw - 24, my + 150 * escaladoY, muted(a), 1, fuentes.cuerpo, "center", "center")
    elseif S.overlay == "orfano" then
        dxDrawText("Seleccionadas: " .. tostring(selectedCount()) .. " fila(s).\nSolo si el ID ya no existe en la BD.", mx + 24, my + 80 * escaladoY, mx + mw - 24, my + 150 * escaladoY, tocolor(251, 146, 60, aMul(a)), 1, fuentes.cuerpo, "center", "center")
    end

    local cx, cy, cw, ch = mx + 70 * escaladoX, my + mh - 58 * escaladoY, 200 * escaladoX, 34 * escaladoY
    local ox, oy, ow, oh = mx + mw - 270 * escaladoX, my + mh - 58 * escaladoY, 200 * escaladoX, 34 * escaladoY
    storeHit("modalCancel", cx, cy, cw, ch)
    storeHit("modalOk", ox, oy, ow, oh)
    local okLabel = "Guardar"
    if S.overlay == "delete" then okLabel = "Eliminar"
    elseif S.overlay == "retirar" then okLabel = "Quitar cepo"
    elseif S.overlay == "orfano" then okLabel = "Confirmar"
    elseif S.overlay == "create" then okLabel = "Emitir"
    end
    drawBtn(cx, cy, cw, ch, "Cancelar", a, hit("modalCancel", px, py), "dark")
    drawBtn(ox, oy, ow, oh, okLabel, a, hit("modalOk", px, py), "accent")
end

local function drawAppBody(centroX, centroY, esc, a, px, py)
    local app = tabActiva
    local fx, fy, fw, fh = transformarRectangulo((CONTENT_X + 8) * escaladoX, CONTENT_Y * escaladoY, 420 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
    storeHit("filter", fx, fy, fw, fh)

    local placeholder = "Buscar..."
    if app == "ordenes" then placeholder = "Buscar nombre / razón / agente..."
    elseif app == "arrestos" then placeholder = "Buscar nombre / DNI / delitos..."
    elseif app == "robados" then placeholder = "Buscar denuncia / ID / modelo..."
    elseif app == "multas" then placeholder = "Buscar multa / DNI / razón..."
    elseif app == "licencias" then placeholder = "Buscar titular / arma..."
    elseif app == "deposito" then placeholder = "Filtrar matrícula..."
    elseif app == "depositoHist" then placeholder = "AAAA-MM-DD desde"
    end

    if app == "depositoHist" then
        drawInput(fx, fy, fw, fh, S.histDesde, placeholder, S.activeInput == "histDesde", a)
        storeHit("filter", fx, fy, fw, fh)
        local fx2, fy2, fw2, fh2 = transformarRectangulo((CONTENT_X + 440) * escaladoX, CONTENT_Y * escaladoY, 200 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
        storeHit("histHasta", fx2, fy2, fw2, fh2)
        drawInput(fx2, fy2, fw2, fh2, S.histHasta, "Hasta", S.activeInput == "histHasta", a)
    elseif app == "deposito" then
        drawInput(fx, fy, fw, fh, S.filter, placeholder, S.activeInput == "filter", a)
        local fx2, fy2, fw2, fh2 = transformarRectangulo((CONTENT_X + 440) * escaladoX, CONTENT_Y * escaladoY, 240 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
        storeHit("filter2", fx2, fy2, fw2, fh2)
        drawInput(fx2, fy2, fw2, fh2, S.filter2, "Propietario...", S.activeInput == "filter2", a)
    else
        drawInput(fx, fy, fw, fh, S.filter, placeholder, S.activeInput == "filter", a)
    end

    local thumb = texturas.mdt and texturas.mdt[app]
    if isElement(thumb) then
        local tx, ty, tw, th = transformarRectangulo((CONTENT_X + CONTENT_W - 40) * escaladoX, CONTENT_Y * escaladoY, 32 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
        dxDrawImage(tx, ty, tw, th, thumb, 0, 0, 0, tocolor(255, 255, 255, aMul(a)))
    end

    local buttons = { { id = "btnActualizar", label = "Actualizar", accent = true } }
    if app == "ordenes" then
        buttons = {
            { id = "btnNueva", label = "Nueva", accent = true },
            { id = "btnEditar", label = "Modificar" },
            { id = "btnEliminar", label = "Eliminar" },
            { id = "btnActualizar", label = "Actualizar" },
        }
    elseif app == "robados" then
        buttons = {
            { id = "btnRecuperar", label = "Recuperar", accent = true },
            { id = "btnActualizar", label = "Actualizar" },
        }
    elseif app == "deposito" then
        buttons = {
            { id = "btnFiltrar", label = "Filtrar", accent = true },
            { id = "btnRetirar", label = "Quitar cepo", accent = true },
            { id = "btnActualizar", label = "Actualizar" },
        }
        if S.highAdmin then
            table.insert(buttons, { id = "btnSpawn", label = "Spawn detrás" })
            table.insert(buttons, { id = "btnOrfano", label = "Eliminar BD" })
        end
    elseif app == "depositoHist" then
        buttons = {
            { id = "btnFiltrar", label = "Filtrar", accent = true },
            { id = "btnMes", label = "Último mes" },
            { id = "btnActualizar", label = "Actualizar" },
        }
    elseif app == "arrestos" then
        buttons = { { id = "btnActualizar", label = "Actualizar", accent = true } }
    end
    drawActionBar(centroX, centroY, esc, a, px, py, buttons, CONTENT_Y + 42)

    local hintY = CONTENT_Y + 42
    local hx, hy, hw, hh = transformarRectangulo((CONTENT_X + 520) * escaladoX, hintY * escaladoY, 400 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
    if app == "deposito" then
        dxDrawText("Ctrl + clic para varias filas", hx, hy, hx + hw, hy + hh, muted(a), 1, fuentes.pequena, "right", "center")
    elseif app == "arrestos" then
        dxDrawText("Solo consulta  ·  archivo institucional", hx - 200 * escaladoX, hy, hx + hw, hy + hh, muted(a), 1, fuentes.pequena, "right", "center")
    end

    drawList(centroX, centroY, esc, a, px, py, CONTENT_Y + 86, 330, 36)
    drawNotifyBar(centroX, centroY, esc, a)
    drawOverlay(centroX, centroY, esc, a, px, py)
end

function PanelMDT_render()
    if not estaVisible and not enAnimacion then
        attachRender(false)
        return
    end

    local progreso = math.min(1, (getTickCount() - inicioAnimacion) / ANIM_MS)
    if enAnimacion then
        if estaVisible then
            escalaAnimacion = interpolateBetween(0.72, 0, 0, 1.0, 0, 0, progreso, "OutBack")
            alphaPanel = easeOutQuad(progreso)
            if progreso >= 1 then enAnimacion = false end
        else
            escalaAnimacion = interpolateBetween(1.0, 0, 0, 0.72, 0, 0, progreso, "InQuad")
            alphaPanel = 1 - progreso
            if progreso >= 1 then
                enAnimacion = false
                estaVisible = false
                attachRender(false)
                return
            end
        end
    else
        escalaAnimacion = 1
        alphaPanel = 1
    end

    local a = alphaPanel
    local esc = escalaAnimacion
    local centroX, centroY = anchoPantalla / 2, altoPantalla / 2
    local punteroX, punteroY = getCursorPosition()
    if punteroX then punteroX, punteroY = punteroX * anchoPantalla, punteroY * altoPantalla end

    dxDrawRectangle(0, 0, anchoPantalla, altoPantalla, tocolor(0, 0, 0, 120 * a), false)

    local sx, sy, sw, sh = 0, 0, 0, 0
    if type(TabletChrome_dibujarMarco) == "function" then
        sx, sy, sw, sh = TabletChrome_dibujarMarco(centroX, centroY, esc, a)
    end

    if vistaTablet == VISTA_HOME or vistaTablet == nil then
        if type(TabletChrome_dibujarHome) == "function" then
            TabletChrome_dibujarHome(sx, sy, sw, sh, a)
        end
        if isElement(cuadroEditBusqueda) then guiSetVisible(cuadroEditBusqueda, false) end
        return
    end

    if type(TabletChrome_dibujarAppChrome) == "function" then
        TabletChrome_dibujarAppChrome(sx, sy, sw, sh, a, punteroX, punteroY)
    end

    local tabOff = 0
    if tabAnimStart and tabAnimStart > 0 then
        local t = (getTickCount() - tabAnimStart) / TAB_ANIM_MS
        if t >= 1 then
            tabAnimStart = 0
        else
            local p = easeOutQuad(math.max(0, math.min(1, t)))
            tabOff = (1 - p) * 24 * escaladoX
            a = a * (0.55 + 0.45 * p)
        end
    end
    drawAppBody(centroX + tabOff, centroY, esc, a, punteroX, punteroY)
end

local function confirmOverlay()
    local ov = S.overlay
    if ov == "create" then
        if S.formNombre == "" or S.formRazon == "" then
            notify("Completa nombre y razón", 248, 113, 113)
            return
        end
        triggerServerEvent("onOrdenBusqueda", localPlayer, S.formNombre, S.formRazon)
        S.overlay = nil
        setActiveInput(nil)
        setTimer(function() requestData("ordenes") end, 400, 1)
    elseif ov == "edit" then
        local r = firstSelected()
        if not r then notify("Selecciona una orden", 248, 113, 113) return end
        triggerServerEvent("onModificarOrdenBusqueda", localPlayer, STATUS_LIST[S.statusIndex] or "Activa", S.formRazon, tostring(r.ordenID))
        S.overlay = nil
        setActiveInput(nil)
        setTimer(function() requestData("ordenes") end, 400, 1)
    elseif ov == "delete" then
        local r = firstSelected()
        if not r then notify("Selecciona una orden", 248, 113, 113) return end
        triggerServerEvent("onEliminarOrden", localPlayer, tostring(r.ordenID))
        S.overlay = nil
        setTimer(function() requestData("ordenes") end, 400, 1)
    elseif ov == "retirar" then
        local r = firstSelected()
        if not r then notify("Selecciona un vehículo", 248, 113, 113) return end
        if tostring(r.estado or ""):find("etir") then
            notify("Ese vehículo ya fue retirado", 248, 113, 113)
            S.overlay = nil
            return
        end
        triggerServerEvent("onRetirarVehiculo", localPlayer, tostring(r.depositoID), tostring(r.vehicleID))
        S.overlay = nil
        setTimer(function() requestData("deposito") end, 500, 1)
    elseif ov == "orfano" then
        local payload = {}
        local seen = {}
        for _, i in ipairs(selectedIndices()) do
            local r = filteredRows()[i] or S.rows[i]
            if r and r.depositoID and r.vehicleID then
                local key = tostring(r.depositoID) .. ":" .. tostring(r.vehicleID)
                if not seen[key] then
                    seen[key] = true
                    table.insert(payload, { tostring(r.depositoID), tostring(r.vehicleID) })
                end
            end
        end
        if #payload == 1 then
            triggerServerEvent("onEliminarRegistroDepositoOrfano", localPlayer, payload[1][1], payload[1][2])
        elseif #payload > 1 then
            triggerServerEvent("onEliminarRegistroDepositoOrfano", localPlayer, payload)
        else
            notify("Selecciona filas", 248, 113, 113)
        end
        S.overlay = nil
    end
end

local function onAppClick(px, py)
    if S.overlay then
        if hit("modalCancel", px, py) then
            S.overlay = nil
            setActiveInput(nil)
            return
        end
        if hit("modalOk", px, py) then
            confirmOverlay()
            return
        end
        if S.overlay == "create" or S.overlay == "edit" then
            if hit("formNombre", px, py) then setActiveInput("formNombre") return end
            if hit("formRazon", px, py) then setActiveInput("formRazon") return end
            if S.overlay == "edit" and hit("statusCycle", px, py) then
                S.statusIndex = (S.statusIndex % #STATUS_LIST) + 1
                return
            end
        end
        return
    end

    if hit("filter", px, py) then
        setActiveInput(tabActiva == "depositoHist" and "histDesde" or "filter")
        return
    end
    if hit("filter2", px, py) then setActiveInput("filter2") return end
    if hit("histHasta", px, py) then setActiveInput("histHasta") return end

    if hit("btnActualizar", px, py) then requestData(tabActiva) return end
    if hit("btnFiltrar", px, py) then requestData(tabActiva) return end
    if hit("btnMes", px, py) then
        S.histDesde, S.histHasta = getDefaultDepositoHistDateRange()
        requestData("depositoHist")
        return
    end
    if hit("btnNueva", px, py) then
        S.formNombre, S.formRazon = "", ""
        S.overlay = "create"
        setActiveInput("formNombre")
        return
    end
    if hit("btnEditar", px, py) then
        local r = firstSelected()
        if not r then notify("Selecciona una orden", 248, 113, 113) return end
        S.formNombre = tostring(r.nombre or "")
        S.formRazon = tostring(r.razon or "")
        S.statusIndex = 2
        for i, st in ipairs(STATUS_LIST) do
            if tostring(r.estado) == st then S.statusIndex = i break end
        end
        S.overlay = "edit"
        setActiveInput("formRazon")
        return
    end
    if hit("btnEliminar", px, py) then
        if not firstSelected() then notify("Selecciona una orden", 248, 113, 113) return end
        S.overlay = "delete"
        return
    end
    if hit("btnRecuperar", px, py) then
        local r = firstSelected()
        if not r then notify("Selecciona una denuncia", 248, 113, 113) return end
        triggerServerEvent("onRecuperarVehiculo", localPlayer, tostring(r.roboID))
        setTimer(function() requestData("robados") end, 500, 1)
        return
    end
    if hit("btnRetirar", px, py) then
        if not firstSelected() then notify("Selecciona un vehículo", 248, 113, 113) return end
        S.overlay = "retirar"
        return
    end
    if hit("btnSpawn", px, py) then
        local ids, seen = {}, {}
        local rows = filteredRows()
        local idxs = selectedIndices()
        if #idxs == 0 and S.selectedIdx > 0 then idxs = { S.selectedIdx } end
        for _, i in ipairs(idxs) do
            local r = rows[i]
            if r and r.vehicleID and not seen[tostring(r.vehicleID)] then
                seen[tostring(r.vehicleID)] = true
                table.insert(ids, tostring(r.vehicleID))
            end
        end
        if #ids == 0 then notify("Selecciona filas del depósito", 248, 113, 113) return end
        if #ids == 1 then
            triggerServerEvent("onForzarSpawnVehiculoDeposito", localPlayer, ids[1])
        else
            triggerServerEvent("onForzarSpawnVehiculoDeposito", localPlayer, ids)
        end
        return
    end
    if hit("btnOrfano", px, py) then
        if selectedCount() == 0 and S.selectedIdx == 0 then
            notify("Selecciona filas", 248, 113, 113)
            return
        end
        if S.selectedIdx > 0 then S.selected[S.selectedIdx] = true end
        S.overlay = "orfano"
        return
    end

    local rows = filteredRows()
    for i = 1, #rows do
        if hit("row_" .. i, px, py) then
            local ctrl = getKeyState("lctrl") or getKeyState("rctrl")
            if ctrl and (tabActiva == "deposito") then
                S.selected[i] = not S.selected[i]
                S.selectedIdx = i
            else
                S.selected = { [i] = true }
                S.selectedIdx = i
            end
            return
        end
    end
    setActiveInput(nil)
end

addEventHandler("onClientClick", root, function(boton, estado)
    if boton ~= "left" or estado ~= "down" then return end
    if not estaVisible then return end
    local px, py = getCursorPosition()
    if not px then return end
    px, py = px * anchoPantalla, py * altoPantalla
    if type(TabletChrome_onClick) == "function" and TabletChrome_onClick(px, py) then
        return
    end
    if vistaTablet == VISTA_APP then
        onAppClick(px, py)
    end
end)

addEventHandler("onClientKey", root, function(tecla, presionada)
    if not estaVisible or not presionada then return end
    if tecla == "escape" then
        cancelEvent()
        if S.overlay then
            S.overlay = nil
            setActiveInput(nil)
            return
        end
        if vistaTablet == VISTA_APP then
            TabletChrome_irHome()
            return
        end
        PanelMDT_cerrar()
        return
    end
    if vistaTablet ~= VISTA_APP then return end
    local delta = 0
    if tecla == "mouse_wheel_up" then delta = -1
    elseif tecla == "mouse_wheel_down" then delta = 1 end
    if delta ~= 0 then
        S.scroll = math.max(0, math.min(S.maxScroll, S.scroll + delta))
    end
end)

addEvent("onVentanaPolicial", true)
addEventHandler("onVentanaPolicial", localPlayer, function(sql1)
    PanelMDT_abrir(sql1)
end)

addEvent("onPolPanelDepositoHighAdmin", true)
addEventHandler("onPolPanelDepositoHighAdmin", root, function(showBtn)
    PanelMDT_setHighAdmin(showBtn == true)
end)

addEvent("onDepositoOrfanoEliminado", true)
addEventHandler("onDepositoOrfanoEliminado", root, function()
    PanelMDT_refreshDeposito()
end)

addEvent("onEnviarDatosPanel", true)
addEventHandler("onEnviarDatosPanel", root, function(code, consulta, consulta2)
    PanelMDT_recibir(code, consulta, consulta2)
end)

local function cargarRecursosMDT()
    fuentes.titulo = dxCreateFont("fonts/bold.ttf", math.max(12, math.floor(20 * escaladoY))) or "default-bold"
    fuentes.pestana = dxCreateFont("fonts/bold.ttf", math.max(10, math.floor(13 * escaladoY))) or "default-bold"
    fuentes.cuerpo = dxCreateFont("fonts/Font1.ttf", math.max(10, math.floor(12 * escaladoY))) or "default"
    fuentes.pequena = dxCreateFont("fonts/Font2.otf", math.max(9, math.floor(10 * escaladoY))) or "default"
    fuentes.grande = dxCreateFont("fonts/bold.ttf", math.max(14, math.floor(16 * escaladoY))) or "default-bold"
    texturas.logoTransito = dxCreateTexture("img/logo_transito.png", "argb", true, "clamp") or dxCreateTexture("img/logo_transito.png", "dxt5")
    texturas.logoPolicia = texturas.logoTransito
    texturas.mdt = {}
    local mdtFiles = {
        ordenes = "img/mdt/OrdenDeBusqueda.png",
        robados = "img/mdt/VehiculosRobados.png",
        arrestos = "img/mdt/HistorialDeArresto.png",
        deposito = "img/mdt/ConsultarVehiculo.png",
        depositoHist = "img/mdt/ConsultarVehiculo.png",
        multas = "img/mdt/RegistroDeMultas.png",
        licencias = "img/mdt/LicenciaDeArmas.png",
    }
    for k, path in pairs(mdtFiles) do
        texturas.mdt[k] = dxCreateTexture(path, "dxt5")
    end
    if type(Components_cargar) == "function" then Components_cargar() end
    if type(TabletChrome_cargar) == "function" then TabletChrome_cargar() end
end

addEventHandler("onClientResourceStart", resourceRoot, cargarRecursosMDT)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if isElement(cuadroEditBusqueda) then destroyElement(cuadroEditBusqueda) end
    if estaVisible then
        showCursor(false)
        guiSetInputEnabled(false)
        toggleAllControls(true)
        setElementData(localPlayer, "GUIPol", false)
        setElementData(localPlayer, "nogui", false)
    end
end)

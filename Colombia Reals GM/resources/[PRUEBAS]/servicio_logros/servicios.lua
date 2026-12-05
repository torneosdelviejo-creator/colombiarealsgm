--[[
    SERVICIOS tab — MDT apps (sections + immersion) inside servicio_logros DX panel.
    Depends on client.lua globals: escaladoX/Y, anchoPantalla, altoPantalla,
    panelAncho/Alto, texturas, fuentes, transformarRectangulo, comprobarPosicionPuntero, datosPanel.
]]

local PAGE_SIZE = 25
local CONTENT_X, CONTENT_Y = 28, 86
local CONTENT_W, CONTENT_H = 931, 460
local ANIM_MS = 220
local OVERLAY_MS = 250
local PERFIL_W = 160

local SECTIONS = {
    {
        id = "historial",
        label = "Historial",
        desc = "Arrestos y multas",
        iconKey = "arrestos",
        subs = {
            { id = "arrestos", label = "Arrestos", file = "HistorialDeArresto.png", key = "arrestos" },
            { id = "multas", label = "Multas", file = "RegistroDeMultas.png", key = "multas" },
        },
    },
    {
        id = "ordenes",
        label = "Órdenes",
        desc = "Búsqueda y robados",
        iconKey = "busqueda",
        subs = {
            { id = "busqueda", label = "Orden de búsqueda", file = "OrdenDeBusqueda.png", key = "busqueda" },
            { id = "robados", label = "Vehículos robados", file = "VehiculosRobados.png", key = "robados" },
        },
    },
    {
        id = "licencias",
        label = "Licencias",
        desc = "Licencia de armas",
        iconKey = "licencias",
        directApp = "licencias",
    },
}

local APP_FILES = {
    busqueda = "OrdenDeBusqueda.png",
    robados = "VehiculosRobados.png",
    arrestos = "HistorialDeArresto.png",
    multas = "RegistroDeMultas.png",
    licencias = "LicenciaDeArmas.png",
}

Servicios = {
    section = nil,
    app = nil,
    scroll = 0,
    selected = 0,
    mode = "list",
    rows = {},
    page = 1,
    pageSize = PAGE_SIZE,
    totalCount = 0,
    filter = "",
    filterEstado = 3,
    formNombre = "",
    formRazon = "",
    formDni = "",
    formResidencia = "",
    formProfesion = "",
    formDelitos = "",
    formPlate = "",
    formTarget = "",
    formCantidad = "",
    formWeapon = "",
    activeInput = nil,
    ui = {},
    vehicleResult = nil,
    camerasMsg = nil,
    camerasAuth = nil,
    isLeader = false,
    factionID = 0,
    weaponOptions = { 24, 29, 31 },
    weaponIndex = 1,
    statusList = { "Urgente", "Activa", "Suspendida" },
    statusIndex = 2,
    filterStates = { "Todos", "Urgente", "Activa", "Suspendida", "Eliminada" },
    notifyText = nil,
    notifyColor = { 80, 200, 120 },
    notifyUntil = 0,
    maxScroll = 0,
    editBox = nil,
    animStart = 0,
    animFrom = 1,
    overlay = false,
    overlayAnimStart = 0,
    overlayClosing = false,
}

local C = {
    red = { 185, 40, 40 },
    redHover = { 220, 60, 60 },
    card = { 255, 255, 255 },
    muted = { 120, 130, 145 },
    white = { 20, 28, 40 },
    dark = { 245, 247, 250 },
    btn = { 36, 42, 54 },
}

local function syncThemeColors()
    if type(Theme_c) ~= "function" then return end
    C.white = Theme_c("ink")
    C.muted = Theme_c("muted")
    C.card = Theme_c("card")
    C.dark = Theme_c("screen")
    C.btn = Theme_c("btn")
    C.red = Theme_c("accent")
end

local function aMul(a)
    return math.floor(255 * math.max(0, math.min(1, a or 1)))
end

local function col(rgb, a)
    if type(rgb) ~= "table" then
        rgb = C.btn
    end
    local r = tonumber(rgb[1]) or 42
    local g = tonumber(rgb[2]) or 46
    local b = tonumber(rgb[3]) or 58
    return tocolor(r, g, b, aMul(a))
end

local function trunc(s, n)
    s = tostring(s or "")
    if #s <= n then return s end
    return s:sub(1, n - 2) .. ".."
end

local function hit(r, px, py)
    if not r then return false end
    return comprobarPosicionPuntero(r.x, r.y, r.w, r.h, px, py)
end

local function storeHit(key, x, y, w, h)
    Servicios.ui[key] = { x = x, y = y, w = w, h = h }
    return x, y, w, h
end

local function drawRect(x, y, w, h, rgb, a)
    dxDrawRectangle(x, y, w, h, col(rgb, a), false)
end

local function drawBorder(x, y, w, h, rgb, a, t)
    t = t or 1
    drawRect(x, y, w, t, rgb, a)
    drawRect(x, y + h - t, w, t, rgb, a)
    drawRect(x, y, t, h, rgb, a)
    drawRect(x + w - t, y, t, h, rgb, a)
end

local function drawBtn(x, y, w, h, label, a, hover, accent)
    local style = "dark"
    if accent == true then style = "accent"
    elseif type(accent) == "table" then
        if accent[2] and accent[2] > 150 and accent[1] < 100 then style = "success"
        else style = "accent" end
    end
    if type(Components_button) == "function" then
        Components_button(style, x, y, w, h, label, a, hover)
        return
    end
    if type(UI_button) == "function" then
        UI_button(x, y, w, h, label, a, hover, style)
        return
    end
    local useAccent = (accent == true) or (type(accent) == "table")
    local accentCol = type(accent) == "table" and accent or C.red
    local bg = hover and (useAccent and C.redHover or { 50, 56, 70 }) or (useAccent and accentCol or C.btn)
    drawRect(x, y, w, h, bg, a * (hover and 1 or 0.95))
    dxDrawText(label, x, y, x + w, y + h, tocolor(255, 255, 255, aMul(a)), 1, fuentes.pequena or "default", "center", "center")
end

local function drawInput(x, y, w, h, text, placeholder, focused, a)
    if type(Components_input) == "function" then
        Components_input(x, y, w, h, text, placeholder, focused, a)
        return
    end
    local aa = math.floor(255 * (a or 1))
    if type(UI_roundRect) == "function" then
        UI_roundRect(x, y, w, h, 255, 255, 255, aa, math.floor(h / 2))
    else
        drawRect(x, y, w, h, { 255, 255, 255 }, a * 0.95)
    end
    local shown = (text and text ~= "") and text or (placeholder or "...")
    local tc = (text and text ~= "") and C.white or C.muted
    dxDrawText(trunc(shown, 70), x + 12 * escaladoX, y, x + w - 12 * escaladoX, y + h, col(tc, a), 1, fuentes.cuerpo or "default", "left", "center", true)
end

local function drawRowBg(x, y, w, h, selected, a)
    if type(Components_row) == "function" and Components_row(x, y, w, h, selected, a) then
        return
    end
    if type(UI_card) == "function" then
        UI_card(x, y, w, h, a, math.min(12, math.floor(h / 2)), selected)
        return
    end
    drawRect(x, y, w, h, selected and { 235, 245, 240 } or { 255, 255, 255 }, a)
end

local function notify(msg, r, g, b)
    Servicios.notifyText = tostring(msg or "")
    Servicios.notifyColor = { r or 80, g or 200, b or 120 }
    Servicios.notifyUntil = getTickCount() + 4000
end

local function easeOutQuad(t)
    return 1 - (1 - t) * (1 - t)
end

local function easeInOutQuad(t)
    if t < 0.5 then return 2 * t * t end
    return 1 - ((-2 * t + 2) ^ 2) / 2
end

local function getContentAnim()
    if not Servicios.animStart or Servicios.animStart <= 0 then
        return 0, 1
    end
    local t = (getTickCount() - Servicios.animStart) / ANIM_MS
    if t >= 1 then
        Servicios.animStart = 0
        return 0, 1
    end
    local p = easeOutQuad(math.max(0, math.min(1, t)))
    local from = Servicios.animFrom or 1
    local offset = (1 - p) * 48 * escaladoX * from
    return offset, 0.35 + 0.65 * p
end

local function startAnim(fromDir)
    Servicios.animStart = getTickCount()
    Servicios.animFrom = fromDir or 1
end

local function getOverlayProgress()
    if not Servicios.overlay and not Servicios.overlayClosing then return 0 end
    local t = (getTickCount() - (Servicios.overlayAnimStart or 0)) / OVERLAY_MS
    t = math.max(0, math.min(1, t))
    local p = easeInOutQuad(t)
    if Servicios.overlayClosing then
        if t >= 1 then
            Servicios.overlayClosing = false
            Servicios.overlay = false
            return 0
        end
        return 1 - p
    end
    return p
end

local function openOverlay()
    Servicios.overlay = true
    Servicios.overlayClosing = false
    Servicios.overlayAnimStart = getTickCount()
end

local function closeOverlay()
    if not Servicios.overlay or Servicios.overlayClosing then return end
    Servicios.overlayClosing = true
    Servicios.overlayAnimStart = getTickCount()
end

local function syncEditBox()
    if not isElement(Servicios.editBox) then return end
    local focused = Servicios.activeInput ~= nil
    if focused and (Servicios.app or Servicios.mode == "create") then
        guiSetVisible(Servicios.editBox, true)
        guiBringToFront(Servicios.editBox)
        guiSetInputEnabled(true)
        local map = {
            filter = Servicios.filter,
            formNombre = Servicios.formNombre,
            formRazon = Servicios.formRazon,
            formDni = Servicios.formDni,
            formResidencia = Servicios.formResidencia,
            formProfesion = Servicios.formProfesion,
            formDelitos = Servicios.formDelitos,
            formPlate = Servicios.formPlate,
            formTarget = Servicios.formTarget,
            formCantidad = Servicios.formCantidad,
            vehiclePlate = Servicios.formPlate,
        }
        local v = map[Servicios.activeInput]
        if v ~= nil and guiGetText(Servicios.editBox) ~= tostring(v) then
            guiSetText(Servicios.editBox, tostring(v))
        end
    else
        guiSetVisible(Servicios.editBox, false)
        guiSetInputEnabled(false)
    end
end

local function setActiveInput(key)
    Servicios.activeInput = key
    if key and isElement(Servicios.editBox) then
        local map = {
            filter = Servicios.filter,
            formNombre = Servicios.formNombre,
            formRazon = Servicios.formRazon,
            formDni = Servicios.formDni,
            formResidencia = Servicios.formResidencia,
            formProfesion = Servicios.formProfesion,
            formDelitos = Servicios.formDelitos,
            formPlate = Servicios.formPlate,
            formTarget = Servicios.formTarget,
            formCantidad = Servicios.formCantidad,
            vehiclePlate = Servicios.formPlate,
        }
        guiSetText(Servicios.editBox, tostring(map[key] or ""))
        guiSetVisible(Servicios.editBox, true)
        guiBringToFront(Servicios.editBox)
        guiSetInputEnabled(true)
        guiFocus(Servicios.editBox)
    else
        syncEditBox()
    end
end

local function applyEditText(txt)
    local k = Servicios.activeInput
    if not k then return end
    txt = tostring(txt or "")
    if k == "filter" then Servicios.filter = txt
    elseif k == "formNombre" then Servicios.formNombre = txt
    elseif k == "formRazon" then Servicios.formRazon = txt
    elseif k == "formDni" then Servicios.formDni = txt
    elseif k == "formResidencia" then Servicios.formResidencia = txt
    elseif k == "formProfesion" then Servicios.formProfesion = txt
    elseif k == "formDelitos" then Servicios.formDelitos = txt
    elseif k == "formPlate" or k == "vehiclePlate" then Servicios.formPlate = txt
    elseif k == "formTarget" then Servicios.formTarget = txt
    elseif k == "formCantidad" then Servicios.formCantidad = txt
    end
end

local function ensureEditBox()
    if isElement(Servicios.editBox) then return end
    Servicios.editBox = guiCreateEdit(0, 0, 1, 1, "", false)
    guiSetAlpha(Servicios.editBox, 0)
    guiSetVisible(Servicios.editBox, false)
    addEventHandler("onClientGUIChanged", Servicios.editBox, function()
        if source == Servicios.editBox then
            applyEditText(guiGetText(Servicios.editBox))
        end
    end)
end

local function requestList(page)
    page = page or Servicios.page or 1
    Servicios.page = page
    local ps = Servicios.pageSize
    local app = Servicios.app
    if app == "busqueda" then
        triggerServerEvent("tablet-ui:orders:listRequest", localPlayer, page, ps, Servicios.filter, Servicios.filterEstado)
    elseif app == "robados" then
        triggerServerEvent("tablet-ui:stolen:listRequest", localPlayer, page, ps, Servicios.filter)
    elseif app == "arrestos" then
        triggerServerEvent("tablet-ui:arrest:listRequest", localPlayer, page, ps, Servicios.filter)
    elseif app == "multas" then
        triggerServerEvent("tablet-ui:fines:listRequest", localPlayer, page, ps, Servicios.filter)
    elseif app == "licencias" then
        triggerServerEvent("tablet-ui:weapons:listRequest", localPlayer, page, ps, Servicios.filter)
    end
end

local function resetFormFields()
    Servicios.formNombre, Servicios.formRazon = "", ""
    Servicios.formDni, Servicios.formResidencia, Servicios.formProfesion, Servicios.formDelitos = "", "", "", ""
    Servicios.formPlate, Servicios.formTarget, Servicios.formCantidad = "", "", ""
    Servicios.filterEstado = 3
    Servicios.statusIndex = 2
end

local function openApp(appId)
    Servicios.app = appId
    Servicios.scroll = 0
    Servicios.selected = 0
    Servicios.mode = "list"
    Servicios.rows = {}
    Servicios.page = 1
    Servicios.totalCount = 0
    Servicios.filter = ""
    Servicios.activeInput = nil
    Servicios.vehicleResult = nil
    Servicios.camerasMsg = nil
    Servicios.camerasAuth = nil
    Servicios.overlay = false
    Servicios.overlayClosing = false
    Servicios.ui = {}
    resetFormFields()
    ensureEditBox()
    syncEditBox()
    startAnim(1)
    requestList(1)
end

local function openSection(sectionId)
    local sec
    for _, s in ipairs(SECTIONS) do
        if s.id == sectionId then sec = s break end
    end
    if not sec then return end
    Servicios.section = sectionId
    Servicios.app = nil
    Servicios.mode = "list"
    Servicios.activeInput = nil
    Servicios.ui = {}
    Servicios.overlay = false
    startAnim(1)
    if sec.directApp then
        openApp(sec.directApp)
    end
    syncEditBox()
end

local function closeApp()
    local keepSection = Servicios.section
    local hadSubs = false
    for _, s in ipairs(SECTIONS) do
        if s.id == keepSection and s.subs then hadSubs = true break end
    end
    Servicios.app = nil
    Servicios.mode = "list"
    Servicios.activeInput = nil
    Servicios.ui = {}
    Servicios.overlay = false
    Servicios.overlayClosing = false
    Servicios.rows = {}
    startAnim(-1)
    if not hadSubs then
        Servicios.section = nil
    end
    syncEditBox()
end

local function closeSection()
    Servicios.section = nil
    Servicios.app = nil
    Servicios.mode = "list"
    Servicios.activeInput = nil
    Servicios.ui = {}
    startAnim(-1)
    syncEditBox()
end

local function selectedRow()
    return Servicios.rows[Servicios.selected]
end

local function totalPages()
    local ps = math.max(1, Servicios.pageSize or PAGE_SIZE)
    return math.max(1, math.ceil((Servicios.totalCount or 0) / ps))
end

-- ========== Public API ==========

function Servicios_cargarTexturas()
    texturas.mdtApps = texturas.mdtApps or {}
    for key, file in pairs(APP_FILES) do
        if not isElement(texturas.mdtApps[key]) then
            texturas.mdtApps[key] = dxCreateTexture("img/mdt/" .. file, "dxt5")
        end
    end
    texturas.ui = texturas.ui or {}
    local uiFiles = {
        perfil = "img/ui/perfil.png",
        clasificado = "img/ui/clasificado.png",
        navBack = "img/ui/nav_back.png",
        navNext = "img/ui/nav_next.png",
        vehiculo = "img/ui/vehiculo.png",
        papel = "img/ui/papel.png",
    }
    for k, path in pairs(uiFiles) do
        if not isElement(texturas.ui[k]) then
            texturas.ui[k] = dxCreateTexture(path, "dxt5")
        end
    end
end

function Servicios_reset()
    Servicios.section = nil
    Servicios.app = nil
    Servicios.scroll = 0
    Servicios.selected = 0
    Servicios.mode = "list"
    Servicios.rows = {}
    Servicios.page = 1
    Servicios.totalCount = 0
    Servicios.filter = ""
    Servicios.activeInput = nil
    Servicios.ui = {}
    Servicios.vehicleResult = nil
    Servicios.camerasMsg = nil
    Servicios.camerasAuth = nil
    Servicios.notifyText = nil
    Servicios.animStart = 0
    Servicios.overlay = false
    Servicios.overlayClosing = false
    resetFormFields()
    ensureEditBox()
    syncEditBox()
end

-- ========== Draw helpers ==========

local function drawNavImageBtn(x, y, w, h, texKey, a, hover, enabled)
    enabled = enabled ~= false
    local dir = (texKey == "navNext") and "next" or "prev"
    if type(Components_navBtn) == "function" and Components_navBtn(dir, x, y, w, h, a, hover, enabled) then
        return
    end
    local alpha = a * (enabled and (hover and 1 or 0.92) or 0.35)
    local label = (dir == "prev") and "‹" or "›"
    drawBtn(x, y, w, h, label, alpha, hover and enabled)
end

local function drawBackButton(centroX, centroY, esc, a, px, py, label)
    local x, y, w, h = transformarRectangulo(CONTENT_X * escaladoX, CONTENT_Y * escaladoY, 160 * escaladoX, 30 * escaladoY, centroX, centroY, esc)
    local hover = comprobarPosicionPuntero(x, y, w, h, px, py)
    storeHit("back", x, y, w, h)
    local iconS = 18 * escaladoY
    if type(Components_draw) == "function" then
        Components_draw("icons/ic_back", x, y + (h - iconS) / 2, iconS, iconS, a)
    end
    local link = (type(Theme_c) == "function") and (hover and Theme_c("linkHover") or Theme_c("link")) or (hover and { 185, 40, 40 } or { 37, 99, 235 })
    dxDrawText(label or "Servicios", x + iconS + 4 * escaladoX, y, x + w, y + h,
        tocolor(link[1], link[2], link[3], aMul(a)),
        1, fuentes.pestana or "default-bold", "left", "center")
end

local function drawNotify(centroX, centroY, esc, a)
    if not Servicios.notifyText or getTickCount() > Servicios.notifyUntil then return end
    local x, y, w, h = transformarRectangulo(CONTENT_X * escaladoX, (CONTENT_Y + CONTENT_H - 28) * escaladoY, CONTENT_W * escaladoX, 26 * escaladoY, centroX, centroY, esc)
    if type(UI_roundRect) == "function" then
        UI_roundRect(x, y, w, h, 255, 255, 255, aMul(a * 0.95), 8)
    else
        drawRect(x, y, w, h, C.card, a * 0.95)
    end
    dxDrawText(Servicios.notifyText, x + 10 * escaladoX, y, x + w - 10 * escaladoX, y + h, tocolor(Servicios.notifyColor[1], Servicios.notifyColor[2], Servicios.notifyColor[3], aMul(a)), 1, fuentes.pequena or "default", "left", "center", true)
end

local function drawDossierBg(cx, cy, cw, ch, a)
    a = a or 1
    local dark = type(Theme_isDark) == "function" and Theme_isDark()
    -- Base del área
    if type(UI_roundRect) == "function" then
        if dark then
            UI_roundRect(cx, cy, cw, ch, 18, 22, 30, aMul(a), 14)
        else
            UI_roundRect(cx, cy, cw, ch, 228, 230, 235, aMul(a), 14)
        end
    else
        drawRect(cx, cy, cw, ch, dark and { 18, 22, 30 } or { 228, 230, 235 }, a)
    end

    -- Preferir clasificado (papel + sello); si no, papel solo
    local clas = texturas.ui and texturas.ui.clasificado
    local papel = texturas.ui and texturas.ui.papel
    local tex = isElement(clas) and clas or papel
    if not isElement(tex) then return end

    local tw, th = dxGetMaterialSize(tex)
    tw, th = math.max(1, tonumber(tw) or 1), math.max(1, tonumber(th) or 1)
    local padX, padY = 36 * escaladoX, 8 * escaladoY
    local maxW, maxH = cw - padX * 2, ch - padY * 2
    if maxW < 48 or maxH < 48 then return end

    -- Contener: mantiene proporción (no se deforma a landscape)
    local scale = math.min(maxW / tw, maxH / th)
    local dw, dh = tw * scale, th * scale
    local dx = cx + (cw - dw) / 2
    local dy = cy + (ch - dh) / 2

    local tint = dark and tocolor(150, 155, 165, aMul(a * 0.78)) or tocolor(255, 255, 255, aMul(a * 0.95))
    dxDrawImage(dx, dy, dw, dh, tex, 0, 0, 0, tint, false)

    -- Si usamos papel sin sello, y existe clasificado, no lo estiramos encima (tiene fondo negro).
    -- El sello ya viene en clasificado.png cuando es la textura principal.
end

local function drawClasificadoBg(cx, cy, cw, ch, a)
    drawDossierBg(cx, cy, cw, ch, a)
end

local function drawPager(centroX, centroY, esc, a, px, py, relY)
    local tp = totalPages()
    local btnW, btnH = 40, 32
    local bx, by, bw, bh = transformarRectangulo((CONTENT_X + 12) * escaladoX, relY * escaladoY, btnW * escaladoX, btnH * escaladoY, centroX, centroY, esc)
    local nx, ny, nw, nh = transformarRectangulo((CONTENT_X + CONTENT_W - 12 - btnW) * escaladoX, relY * escaladoY, btnW * escaladoX, btnH * escaladoY, centroX, centroY, esc)
    local canPrev, canNext = Servicios.page > 1, Servicios.page < tp
    storeHit("pagePrev", bx, by, bw, bh)
    storeHit("pageNext", nx, ny, nw, nh)
    drawNavImageBtn(bx, by, bw, bh, "navBack", a, hit(Servicios.ui.pagePrev, px, py), canPrev)
    drawNavImageBtn(nx, ny, nw, nh, "navNext", a, hit(Servicios.ui.pageNext, px, py), canNext)
    local tx, ty, tw, th = transformarRectangulo((CONTENT_X + 60) * escaladoX, relY * escaladoY, (CONTENT_W - 120) * escaladoX, btnH * escaladoY, centroX, centroY, esc)
    dxDrawText(string.format("Pag. %d/%d  ·  %d registros", Servicios.page, tp, Servicios.totalCount or 0), tx, ty, tx + tw, ty + th, col(C.muted, a), 1, fuentes.pequena or "default", "center", "center")
end

local function drawActionBar(centroX, centroY, esc, a, px, py, buttons, relY)
    local startX = CONTENT_X + 12
    local gap = 10
    local btnW = 118
    for i, b in ipairs(buttons) do
        local x, y, w, h = transformarRectangulo((startX + (i - 1) * (btnW + gap)) * escaladoX, relY * escaladoY, btnW * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        storeHit(b.id, x, y, w, h)
        local hover = hit(Servicios.ui[b.id], px, py)
        drawBtn(x, y, w, h, b.label, a, hover, b.accent == true)
    end
end

local function drawPerfilSide(centroX, centroY, esc, a, listRelX, listRelY, listRelH)
    local tex = texturas.ui and texturas.ui.perfil
    local ix, iy, iw, ih = transformarRectangulo(listRelX * escaladoX, listRelY * escaladoY, PERFIL_W * escaladoX, listRelH * escaladoY, centroX, centroY, esc)
    if type(Components_draw) == "function" and Components_draw("panels/panel_dark", ix, iy, iw, ih, a) then
        -- ok
    elseif type(UI_card) == "function" then
        UI_card(ix, iy, iw, ih, a * 0.95, 16)
    else
        drawRect(ix, iy, iw, ih, { 245, 247, 250 }, a)
    end
    if isElement(tex) then
        local pad = 18 * escaladoX
        local size = math.min(iw - pad * 2, 130 * escaladoY)
        local imgX = ix + (iw - size) / 2
        local imgY = iy + 28 * escaladoY
        dxDrawImage(imgX, imgY, size, size, tex, 0, 0, 0, tocolor(255, 255, 255, aMul(a * 0.95)))
    end
    return listRelX + PERFIL_W + 12
end

local function drawListRows(centroX, centroY, esc, a, px, py, listRelX, listRelY, listRelW, listRelH, rowH, formatter)
    local lx, ly, lw, lh = transformarRectangulo(listRelX * escaladoX, listRelY * escaladoY, listRelW * escaladoX, listRelH * escaladoY, centroX, centroY, esc)
    storeHit("list", lx, ly, lw, lh)

    local rowPxH = rowH * escaladoY * esc
    local visible = math.max(1, math.floor(lh / math.max(1, rowPxH)))
    Servicios.maxScroll = math.max(0, #Servicios.rows - visible)
    Servicios.scroll = math.min(Servicios.scroll, Servicios.maxScroll)
    local startIdx = Servicios.scroll + 1
    local endIdx = math.min(#Servicios.rows, startIdx + visible - 1)
    local ink = C.white

    for i = startIdx, endIdx do
        local localY = listRelY + (i - startIdx) * rowH
        local rx, ry, rw, rh = transformarRectangulo(listRelX * escaladoX, localY * escaladoY, listRelW * escaladoX, (rowH - 4) * escaladoY, centroX, centroY, esc)
        local selected = (Servicios.selected == i)
        drawRowBg(rx, ry, rw, rh, selected, a)
        local txt = formatter(Servicios.rows[i], i)
        dxDrawText(txt, rx + 14 * escaladoX, ry, rx + rw - 14 * escaladoX, ry + rh, tocolor(ink[1], ink[2], ink[3], aMul(a)), 1, fuentes.cuerpo or "default", "left", "center", true)
        storeHit("row_" .. i, rx, ry, rw, rh)
    end
    if #Servicios.rows == 0 then
        dxDrawText("Sin registros.", lx, ly, lx + lw, ly + lh, col(C.muted, a), 1, fuentes.cuerpo or "default", "center", "center")
    end
    return visible
end

local function drawCard(x, y, w, h, a, hover, tex, label, desc)
    if type(Components_draw) == "function" and Components_draw("panels/service_card", x, y, w, h, a) then
        -- ok
    elseif type(Components_card) == "function" and Components_card(x, y, w, h, a) then
        -- ok
    elseif type(UI_card) == "function" then
        UI_card(x, y, w, h, a, 18, hover)
    else
        drawRect(x, y, w, h, { 255, 255, 255 }, a * 0.96)
    end

    local pad = 16 * escaladoX
    local imgH = h - 78 * escaladoY
    if isElement(tex) then
        dxDrawImage(x + pad, y + 14 * escaladoY, w - pad * 2, imgH, tex, 0, 0, 0, tocolor(255, 255, 255, aMul(a)))
    else
        if type(Components_draw) == "function" and Components_draw("panels/card", x + pad, y + 14 * escaladoY, w - pad * 2, imgH, a * 0.9) then
            -- ok
        elseif type(UI_roundRect) == "function" then
            UI_roundRect(x + pad, y + 14 * escaladoY, w - pad * 2, imgH, 230, 235, 242, aMul(a), 12)
        else
            drawRect(x + pad, y + 14 * escaladoY, w - pad * 2, imgH, { 230, 235, 242 }, a)
        end
    end
    dxDrawText(label, x + 12 * escaladoX, y + h - 56 * escaladoY, x + w - 12 * escaladoX, y + h - 32 * escaladoY,
        col(C.white, a), 1, fuentes.pestana or "default-bold", "center", "center", true)
    if desc then
        dxDrawText(desc, x + 12 * escaladoX, y + h - 32 * escaladoY, x + w - 12 * escaladoX, y + h - 12 * escaladoY,
            col(C.muted, a), 1, fuentes.pequena or "default", "center", "center", true)
    end
end

local function drawHome(centroX, centroY, esc, a, px, py)
    local cols = 3
    local gapX, gapY = 22, 18
    local cardW = (CONTENT_W - gapX * (cols - 1) - 24) / cols
    local cardH = 280
    local totalW = cols * cardW + (cols - 1) * gapX
    local startX = CONTENT_X + (CONTENT_W - totalW) / 2
    local startY = CONTENT_Y + 28

    for i, sec in ipairs(SECTIONS) do
        local colI = ((i - 1) % cols)
        local rowI = math.floor((i - 1) / cols)
        local relX = startX + colI * (cardW + gapX)
        local relY = startY + rowI * (cardH + gapY)
        local x, y, w, h = transformarRectangulo(relX * escaladoX, relY * escaladoY, cardW * escaladoX, cardH * escaladoY, centroX, centroY, esc)
        local hover = comprobarPosicionPuntero(x, y, w, h, px, py)
        storeHit("sec_" .. sec.id, x, y, w, h)

        local tex
        if sec.uiIcon and texturas.ui and isElement(texturas.ui[sec.uiIcon]) then
            tex = texturas.ui[sec.uiIcon]
        elseif texturas.mdtApps and sec.iconKey then
            tex = texturas.mdtApps[sec.iconKey]
        end
        -- Una sola etiqueta limpia (sin repetir HISTORIAL / Arrestos y multas de forma ruidosa)
        drawCard(x, y, w, h, a, hover, tex, sec.label, sec.desc)
    end
end

local function drawSectionMenu(centroX, centroY, esc, a, px, py)
    local sec
    for _, s in ipairs(SECTIONS) do
        if s.id == Servicios.section then sec = s break end
    end
    if not sec or not sec.subs then return end

    drawBackButton(centroX, centroY, esc, a, px, py, "SERVICIOS")
    local titleX, titleY, titleW, titleH = transformarRectangulo(200 * escaladoX, CONTENT_Y * escaladoY, 520 * escaladoX, 28 * escaladoY, centroX, centroY, esc)
    dxDrawText(sec.label, titleX, titleY, titleX + titleW, titleY + titleH, col(C.white, a), 1, fuentes.pestana or "default-bold", "left", "center")

    local n = #sec.subs
    local gapX = 24
    local cardW = math.min(280, (CONTENT_W - gapX * (n - 1) - 40) / n)
    local cardH = 240
    local totalW = n * cardW + (n - 1) * gapX
    local startX = CONTENT_X + (CONTENT_W - totalW) / 2

    for i, sub in ipairs(sec.subs) do
        local relX = startX + (i - 1) * (cardW + gapX)
        local relY = CONTENT_Y + 70
        local x, y, w, h = transformarRectangulo(relX * escaladoX, relY * escaladoY, cardW * escaladoX, cardH * escaladoY, centroX, centroY, esc)
        local hover = comprobarPosicionPuntero(x, y, w, h, px, py)
        storeHit("sub_" .. sub.id, x, y, w, h)
        local tex = texturas.mdtApps and texturas.mdtApps[sub.key]
        drawCard(x, y, w, h, a, hover, tex, sub.label)
    end
end

-- ========== Per-app UIs ==========

local function drawBusqueda(centroX, centroY, esc, a, px, py)
    drawBackButton(centroX, centroY, esc, a, px, py, "ORDENES")
    local titleX, titleY, titleW, titleH = transformarRectangulo(200 * escaladoX, CONTENT_Y * escaladoY, 520 * escaladoX, 28 * escaladoY, centroX, centroY, esc)
    dxDrawText("ORDEN DE BUSQUEDA", titleX, titleY, titleX + titleW, titleY + titleH, col(C.white, a), 1, fuentes.pestana or "default-bold", "left", "center")

    if Servicios.mode == "list" then
        local fx, fy, fw, fh = transformarRectangulo((CONTENT_X + 8) * escaladoX, (CONTENT_Y + 36) * escaladoY, 420 * escaladoX, 30 * escaladoY, centroX, centroY, esc)
        storeHit("filter", fx, fy, fw, fh)
        drawInput(fx, fy, fw, fh, Servicios.filter, "Buscar nombre / ID / razon...", Servicios.activeInput == "filter", a)

        local sx, sy, sw, sh = transformarRectangulo((CONTENT_X + 438) * escaladoX, (CONTENT_Y + 36) * escaladoY, 160 * escaladoX, 30 * escaladoY, centroX, centroY, esc)
        storeHit("filterEstado", sx, sy, sw, sh)
        drawBtn(sx, sy, sw, sh, "Estado: " .. (Servicios.filterStates[Servicios.filterEstado] or "Todos"), a, hit(Servicios.ui.filterEstado, px, py), true)

        drawActionBar(centroX, centroY, esc, a, px, py, {
            { id = "btnAplicar", label = "Filtrar", accent = true },
            { id = "btnNueva", label = "Nueva", accent = true },
            { id = "btnEditar", label = "Editar" },
            { id = "btnEliminar", label = "Eliminar" },
            { id = "btnActualizar", label = "Actualizar" },
        }, CONTENT_Y + 74)

        -- Dossier solo detrás de la lista (proporción correcta)
        local lx, ly, lw, lh = transformarRectangulo((CONTENT_X + 8) * escaladoX, (CONTENT_Y + 110) * escaladoY, (CONTENT_W - 16) * escaladoX, 280 * escaladoY, centroX, centroY, esc)
        drawDossierBg(lx, ly, lw, lh, a)

        drawListRows(centroX, centroY, esc, a, px, py, CONTENT_X + 48, CONTENT_Y + 118, CONTENT_W - 96, 264, 34, function(v)
            return string.format("#%s  |  %s  |  %s  |  %s", tostring(v.ordenID or "?"), trunc(v.nombre, 22), tostring(v.estado or "-"), trunc(v.razon, 40))
        end)
        drawPager(centroX, centroY, esc, a, px, py, CONTENT_Y + CONTENT_H - 36)
    else
        local mx, my, mw, mh = transformarRectangulo((CONTENT_X + 120) * escaladoX, (CONTENT_Y + 70) * escaladoY, 700 * escaladoX, 300 * escaladoY, centroX, centroY, esc)
        drawDossierBg(mx, my, mw, mh, a * 0.85)
        if type(UI_roundRect) == "function" then
            UI_roundRect(mx + 24 * escaladoX, my + 20 * escaladoY, mw - 48 * escaladoX, mh - 40 * escaladoY, C.card[1], C.card[2], C.card[3], aMul(a * 0.88), 12)
        else
            drawRect(mx + 24 * escaladoX, my + 20 * escaladoY, mw - 48 * escaladoX, mh - 40 * escaladoY, C.card, a * 0.88)
        end
        local title = Servicios.mode == "create" and "Nueva orden" or (Servicios.mode == "edit" and "Editar orden" or "Eliminar orden")
        dxDrawText(title, mx, my + 28 * escaladoY, mx + mw, my + 56 * escaladoY, col(C.white, a), 1, fuentes.pestana or "default-bold", "center", "center")

        if Servicios.mode ~= "confirmDelete" then
            local ix, iy, iw, ih = transformarRectangulo((CONTENT_X + 150) * escaladoX, (CONTENT_Y + 130) * escaladoY, 640 * escaladoX, 36 * escaladoY, centroX, centroY, esc)
            storeHit("formNombre", ix, iy, iw, ih)
            drawInput(ix, iy, iw, ih, Servicios.formNombre, "Nombre / matricula...", Servicios.activeInput == "formNombre", a)
            ix, iy, iw, ih = transformarRectangulo((CONTENT_X + 150) * escaladoX, (CONTENT_Y + 180) * escaladoY, 640 * escaladoX, 36 * escaladoY, centroX, centroY, esc)
            storeHit("formRazon", ix, iy, iw, ih)
            drawInput(ix, iy, iw, ih, Servicios.formRazon, "Razon...", Servicios.activeInput == "formRazon", a)
            if Servicios.mode == "edit" then
                ix, iy, iw, ih = transformarRectangulo((CONTENT_X + 150) * escaladoX, (CONTENT_Y + 230) * escaladoY, 280 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
                storeHit("statusCycle", ix, iy, iw, ih)
                drawBtn(ix, iy, iw, ih, "Estado: " .. (Servicios.statusList[Servicios.statusIndex] or "Activa"), a, hit(Servicios.ui.statusCycle, px, py), true)
            end
        else
            dxDrawText("¿Eliminar la orden seleccionada?", mx, my + 100 * escaladoY, mx + mw, my + 140 * escaladoY, col(C.muted, a), 1, fuentes.cuerpo or "default", "center", "center")
        end

        local cx, cy, cw, ch = transformarRectangulo((CONTENT_X + 180) * escaladoX, (CONTENT_Y + 300) * escaladoY, 200 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        local ox, oy, ow, oh = transformarRectangulo((CONTENT_X + 520) * escaladoX, (CONTENT_Y + 300) * escaladoY, 200 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        storeHit("modalCancel", cx, cy, cw, ch)
        storeHit("modalOk", ox, oy, ow, oh)
        drawBtn(cx, cy, cw, ch, "Cancelar", a, hit(Servicios.ui.modalCancel, px, py))
        drawBtn(ox, oy, ow, oh, Servicios.mode == "confirmDelete" and "Eliminar" or "Guardar", a, hit(Servicios.ui.modalOk, px, py), true)
    end
end

local function drawRobados(centroX, centroY, esc, a, px, py)
    drawBackButton(centroX, centroY, esc, a, px, py, "ORDENES")
    local titleX, titleY, titleW, titleH = transformarRectangulo(200 * escaladoX, CONTENT_Y * escaladoY, 520 * escaladoX, 28 * escaladoY, centroX, centroY, esc)
    dxDrawText("VEHICULOS ROBADOS", titleX, titleY, titleX + titleW, titleY + titleH, col(C.white, a), 1, fuentes.pestana or "default-bold", "left", "center")

    local fx, fy, fw, fh = transformarRectangulo((CONTENT_X + 8) * escaladoX, (CONTENT_Y + 36) * escaladoY, 620 * escaladoX, 30 * escaladoY, centroX, centroY, esc)
    storeHit("filter", fx, fy, fw, fh)
    drawInput(fx, fy, fw, fh, Servicios.filter, "Buscar placa / modelo / lugar...", Servicios.activeInput == "filter", a)

    drawActionBar(centroX, centroY, esc, a, px, py, {
        { id = "btnAplicar", label = "Filtrar", accent = true },
        { id = "btnRecuperar", label = "Recuperar", accent = true },
        { id = "btnActualizar", label = "Actualizar" },
    }, CONTENT_Y + 74)

    local lx, ly, lw, lh = transformarRectangulo((CONTENT_X + 8) * escaladoX, (CONTENT_Y + 110) * escaladoY, (CONTENT_W - 16) * escaladoX, 280 * escaladoY, centroX, centroY, esc)
    drawDossierBg(lx, ly, lw, lh, a)

    drawListRows(centroX, centroY, esc, a, px, py, CONTENT_X + 48, CONTENT_Y + 118, CONTENT_W - 96, 264, 34, function(v)
        local plate = v.matricula or v.numberplate or "?"
        return string.format("#%s  |  %s  |  %s  |  %s", tostring(v.roboID or "?"), tostring(plate), trunc(v.model or "N/A", 18), trunc(v.sospechoso or v.lugar or "-", 28))
    end)
    drawPager(centroX, centroY, esc, a, px, py, CONTENT_Y + CONTENT_H - 36)
end

local function drawArrestos(centroX, centroY, esc, a, px, py)
    drawBackButton(centroX, centroY, esc, a, px, py, "HISTORIAL")
    local titleX, titleY, titleW, titleH = transformarRectangulo(200 * escaladoX, CONTENT_Y * escaladoY, 520 * escaladoX, 28 * escaladoY, centroX, centroY, esc)
    dxDrawText("HISTORIAL DE ARRESTOS", titleX, titleY, titleX + titleW, titleY + titleH, col(C.white, a), 1, fuentes.pestana or "default-bold", "left", "center")

    local fx, fy, fw, fh = transformarRectangulo((CONTENT_X + 8) * escaladoX, (CONTENT_Y + 36) * escaladoY, 620 * escaladoX, 30 * escaladoY, centroX, centroY, esc)
    storeHit("filter", fx, fy, fw, fh)
    drawInput(fx, fy, fw, fh, Servicios.filter, "Buscar nombre / DNI / delitos...", Servicios.activeInput == "filter", a)

    drawActionBar(centroX, centroY, esc, a, px, py, {
        { id = "btnAplicar", label = "Filtrar", accent = true },
        { id = "btnActualizar", label = "Actualizar" },
    }, CONTENT_Y + 74)

    -- Hint a la derecha de los botones (no encima de Actualizar)
    local hintX, hintY, hintW, hintH = transformarRectangulo((CONTENT_X + 270) * escaladoX, (CONTENT_Y + 74) * escaladoY, 640 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
    dxDrawText("Automatico via Sistema-Arrestos (/arrestar)", hintX, hintY, hintX + hintW, hintY + hintH, col(C.muted, a), 1, fuentes.pequena or "default", "left", "center")

    local listX = CONTENT_X + 8
    local listY = CONTENT_Y + 110
    local listH = 280
    local rightX = drawPerfilSide(centroX, centroY, esc, a, listX, listY, listH)
    local listW = CONTENT_W - 16 - (rightX - listX)
    drawListRows(centroX, centroY, esc, a, px, py, rightX, listY, listW, listH, 34, function(v)
        return string.format("#%s  |  %s  |  %s  |  %s", tostring(v.historialID or "?"), trunc(v.nombre, 22), tostring(v.fecha or "-"), trunc(v.delitos, 36))
    end)
    drawPager(centroX, centroY, esc, a, px, py, CONTENT_Y + CONTENT_H - 36)
end

local function drawMultas(centroX, centroY, esc, a, px, py)
    drawBackButton(centroX, centroY, esc, a, px, py, "HISTORIAL")
    local titleX, titleY, titleW, titleH = transformarRectangulo(200 * escaladoX, CONTENT_Y * escaladoY, 520 * escaladoX, 28 * escaladoY, centroX, centroY, esc)
    dxDrawText("REGISTRO DE MULTAS", titleX, titleY, titleX + titleW, titleY + titleH, col(C.white, a), 1, fuentes.pestana or "default-bold", "left", "center")

    if Servicios.mode == "create" then
        local mx, my, mw, mh = transformarRectangulo((CONTENT_X + 120) * escaladoX, (CONTENT_Y + 70) * escaladoY, 700 * escaladoX, 300 * escaladoY, centroX, centroY, esc)
        drawRect(mx, my, mw, mh, C.card, a)
        drawBorder(mx, my, mw, mh, C.red, a * 0.7, 2)
        dxDrawText("Nueva multa (como /multar)", mx, my + 10 * escaladoY, mx + mw, my + 40 * escaladoY, col(C.white, a), 1, fuentes.pestana or "default-bold", "center", "center")

        local ix, iy, iw, ih = transformarRectangulo((CONTENT_X + 150) * escaladoX, (CONTENT_Y + 120) * escaladoY, 640 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        storeHit("formTarget", ix, iy, iw, ih)
        drawInput(ix, iy, iw, ih, Servicios.formTarget, "ID del jugador (playerid)...", Servicios.activeInput == "formTarget", a)

        ix, iy, iw, ih = transformarRectangulo((CONTENT_X + 150) * escaladoX, (CONTENT_Y + 168) * escaladoY, 280 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        storeHit("formCantidad", ix, iy, iw, ih)
        drawInput(ix, iy, iw, ih, Servicios.formCantidad, "Cantidad ($)...", Servicios.activeInput == "formCantidad", a)

        ix, iy, iw, ih = transformarRectangulo((CONTENT_X + 150) * escaladoX, (CONTENT_Y + 216) * escaladoY, 640 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        storeHit("formRazon", ix, iy, iw, ih)
        drawInput(ix, iy, iw, ih, Servicios.formRazon, "Razon...", Servicios.activeInput == "formRazon", a)

        local cx, cy, cw, ch = transformarRectangulo((CONTENT_X + 180) * escaladoX, (CONTENT_Y + 290) * escaladoY, 200 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        local ox, oy, ow, oh = transformarRectangulo((CONTENT_X + 520) * escaladoX, (CONTENT_Y + 290) * escaladoY, 200 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        storeHit("modalCancel", cx, cy, cw, ch)
        storeHit("modalOk", ox, oy, ow, oh)
        drawBtn(cx, cy, cw, ch, "Cancelar", a, hit(Servicios.ui.modalCancel, px, py))
        drawBtn(ox, oy, ow, oh, "Emitir", a, hit(Servicios.ui.modalOk, px, py), true)
        return
    end

    local fx, fy, fw, fh = transformarRectangulo((CONTENT_X + 8) * escaladoX, (CONTENT_Y + 36) * escaladoY, 620 * escaladoX, 30 * escaladoY, centroX, centroY, esc)
    storeHit("filter", fx, fy, fw, fh)
    drawInput(fx, fy, fw, fh, Servicios.filter, "Buscar multa / jugador / razon...", Servicios.activeInput == "filter", a)

    drawActionBar(centroX, centroY, esc, a, px, py, {
        { id = "btnAplicar", label = "Filtrar", accent = true },
        { id = "btnNueva", label = "Nueva", accent = true },
        { id = "btnActualizar", label = "Actualizar" },
    }, CONTENT_Y + 74)

    local listX = CONTENT_X + 8
    local listY = CONTENT_Y + 110
    local listH = 280
    local rightX = drawPerfilSide(centroX, centroY, esc, a, listX, listY, listH)
    local listW = CONTENT_W - 16 - (rightX - listX)
    drawListRows(centroX, centroY, esc, a, px, py, rightX, listY, listW, listH, 34, function(v)
        return string.format("#%s  |  $%s  |  %s  |  %s", tostring(v.ind or "?"), tostring(v.cantidad or 0), trunc(v.multadoNombre or v.characterID, 18), trunc(v.razon, 30))
    end)
    drawPager(centroX, centroY, esc, a, px, py, CONTENT_Y + CONTENT_H - 36)
end

local function drawLicencias(centroX, centroY, esc, a, px, py)
    drawBackButton(centroX, centroY, esc, a, px, py, "SERVICIOS")
    local titleX, titleY, titleW, titleH = transformarRectangulo(200 * escaladoX, CONTENT_Y * escaladoY, 520 * escaladoX, 28 * escaladoY, centroX, centroY, esc)
    dxDrawText("LICENCIAS DE ARMAS", titleX, titleY, titleX + titleW, titleY + titleH, col(C.white, a), 1, fuentes.pestana or "default-bold", "left", "center")

    if Servicios.mode == "grant" then
        local mx, my, mw, mh = transformarRectangulo((CONTENT_X + 160) * escaladoX, (CONTENT_Y + 90) * escaladoY, 620 * escaladoX, 240 * escaladoY, centroX, centroY, esc)
        drawRect(mx, my, mw, mh, C.card, a)
        drawBorder(mx, my, mw, mh, C.red, a * 0.7, 2)
        dxDrawText("Otorgar licencia", mx, my + 12 * escaladoY, mx + mw, my + 42 * escaladoY, col(C.white, a), 1, fuentes.pestana or "default-bold", "center", "center")
        local ix, iy, iw, ih = transformarRectangulo((CONTENT_X + 200) * escaladoX, (CONTENT_Y + 150) * escaladoY, 540 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        storeHit("formTarget", ix, iy, iw, ih)
        drawInput(ix, iy, iw, ih, Servicios.formTarget, "Nombre del personaje (conectado)...", Servicios.activeInput == "formTarget", a)
        ix, iy, iw, ih = transformarRectangulo((CONTENT_X + 200) * escaladoX, (CONTENT_Y + 200) * escaladoY, 280 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
        storeHit("weaponCycle", ix, iy, iw, ih)
        drawBtn(ix, iy, iw, ih, "Arma ID: " .. tostring(Servicios.weaponOptions[Servicios.weaponIndex] or 24), a, hit(Servicios.ui.weaponCycle, px, py), true)
        local cx, cy, cw, ch = transformarRectangulo((CONTENT_X + 220) * escaladoX, (CONTENT_Y + 260) * escaladoY, 180 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        local ox, oy, ow, oh = transformarRectangulo((CONTENT_X + 480) * escaladoX, (CONTENT_Y + 260) * escaladoY, 180 * escaladoX, 34 * escaladoY, centroX, centroY, esc)
        storeHit("modalCancel", cx, cy, cw, ch)
        storeHit("modalOk", ox, oy, ow, oh)
        drawBtn(cx, cy, cw, ch, "Cancelar", a, hit(Servicios.ui.modalCancel, px, py))
        drawBtn(ox, oy, ow, oh, "Otorgar", a, hit(Servicios.ui.modalOk, px, py), true)
        return
    end

    local fx, fy, fw, fh = transformarRectangulo((CONTENT_X + 8) * escaladoX, (CONTENT_Y + 36) * escaladoY, 420 * escaladoX, 30 * escaladoY, centroX, centroY, esc)
    storeHit("filter", fx, fy, fw, fh)
    drawInput(fx, fy, fw, fh, Servicios.filter, "Buscar licencia / arma...", Servicios.activeInput == "filter", a)

    drawActionBar(centroX, centroY, esc, a, px, py, {
        { id = "btnOtorgar", label = "Otorgar", accent = true },
        { id = "btnRevocar", label = "Revocar" },
        { id = "btnAplicar", label = "Filtrar", accent = true },
        { id = "btnActualizar", label = "Actualizar" },
    }, CONTENT_Y + 74)

    drawListRows(centroX, centroY, esc, a, px, py, CONTENT_X + 8, CONTENT_Y + 110, CONTENT_W - 16, 280, 34, function(v)
        return string.format("#%s  |  Arma %s  |  %s  |  %s", tostring(v.licenciaID or "?"), tostring(v.weapon or "?"), trunc(v.titularNombre or "?", 22), tostring(v.time or "-"))
    end)
    drawPager(centroX, centroY, esc, a, px, py, CONTENT_Y + CONTENT_H - 36)
end

local function drawPapelOverlay(centroX, centroY, esc, a, px, py)
    local p = getOverlayProgress()
    if p <= 0 then return end
    local dimA = a * 0.55 * p
    dxDrawRectangle(0, 0, anchoPantalla, altoPantalla, tocolor(0, 0, 0, aMul(dimA)), false)

    local scale = 0.88 + 0.12 * p
    local sheetW, sheetH = 480 * escaladoX * scale, 520 * escaladoY * scale
    local sx = centroX - sheetW / 2
    local sy = centroY - sheetH / 2
    storeHit("overlayClose", sx, sy, sheetW, sheetH)

    local tex = texturas.ui and (texturas.ui.papel or texturas.ui.clasificado)
    if isElement(tex) then
        local tw, th = dxGetMaterialSize(tex)
        tw, th = math.max(1, tonumber(tw) or 1), math.max(1, tonumber(th) or 1)
        local fit = math.min(sheetW / tw, sheetH / th)
        local dw, dh = tw * fit, th * fit
        local dx = sx + (sheetW - dw) / 2
        local dy = sy + (sheetH - dh) / 2
        dxDrawImage(dx, dy, dw, dh, tex, 0, 0, 0, tocolor(255, 255, 255, aMul(a * p)), false)
        -- zona de texto sobre el papel
        sx, sy, sheetW, sheetH = dx, dy, dw, dh
    else
        drawRect(sx, sy, sheetW, sheetH, { 245, 240, 225 }, a * p)
    end

    local r = Servicios.vehicleResult
    local pad = 42 * escaladoX * scale
    dxDrawText("EXPEDIENTE VEHICULAR", sx + pad, sy + 36 * escaladoY * scale, sx + sheetW - pad, sy + 64 * escaladoY * scale,
        tocolor(40, 30, 25, aMul(a * p)), 1, fuentes.pestana or "default-bold", "center", "center")

    if r then
        local lines = {
            { "ID", r.vehicleID },
            { "Modelo", string.format("%s (%s)", tostring(r.modelName or "?"), tostring(r.model or "?")) },
            { "Matricula", r.matricula },
            { "Propietario", r.propietario },
            { "Hurtos activos", (tonumber(r.hurtosActivos) or 0) > 0 and "SI" or "No" },
            { "Hurtos historicos", r.hurtosHistoricos },
            { "Deposito activo", (tonumber(r.depositoActivo) or 0) > 0 and "SI" or "No" },
            { "Cepo", (tonumber(r.cepo) or 0) > 0 and "SI" or "No" },
            { "Ultimo hurto", r.ultimoHurtoFecha or "N/A" },
            { "Lugar", r.ultimoHurtoLugar or "N/A" },
            { "Sospechoso", r.ultimoHurtoSospechoso or "N/A" },
        }
        for i, line in ipairs(lines) do
            local ly = sy + (78 + (i - 1) * 24) * escaladoY * scale
            dxDrawText(line[1] .. ":", sx + pad, ly, sx + pad + 140 * escaladoX, ly + 20 * escaladoY, tocolor(80, 60, 40, aMul(a * p)), 1, fuentes.pequena or "default", "left", "center")
            dxDrawText(tostring(line[2] or "N/A"), sx + pad + 145 * escaladoX, ly, sx + sheetW - pad, ly + 20 * escaladoY, tocolor(30, 25, 20, aMul(a * p)), 1, fuentes.cuerpo or "default", "left", "center", true)
        end
    else
        dxDrawText("Sin datos de consulta.", sx + pad, sy + sheetH / 2 - 20, sx + sheetW - pad, sy + sheetH / 2 + 20, tocolor(80, 60, 40, aMul(a * p)), 1, fuentes.cuerpo or "default", "center", "center")
    end

    local cx, cy, cw, ch = sx + sheetW / 2 - 70 * escaladoX, sy + sheetH - 52 * escaladoY * scale, 140 * escaladoX, 32 * escaladoY
    storeHit("overlayOk", cx, cy, cw, ch)
    local hover = hit(Servicios.ui.overlayOk, px, py)
    drawBtn(cx, cy, cw, ch, "Cerrar", a * p, hover, true)
end

local function drawVehiculos(centroX, centroY, esc, a, px, py)
    drawBackButton(centroX, centroY, esc, a, px, py, "SERVICIOS")
    local titleX, titleY, titleW, titleH = transformarRectangulo(200 * escaladoX, CONTENT_Y * escaladoY, 520 * escaladoX, 28 * escaladoY, centroX, centroY, esc)
    dxDrawText("CONSULTAR VEHICULO", titleX, titleY, titleX + titleW, titleY + titleH, col(C.white, a), 1, fuentes.pestana or "default-bold", "left", "center")

    local icon = texturas.ui and texturas.ui.vehiculo
    if isElement(icon) then
        local ix, iy, iw, ih = transformarRectangulo((CONTENT_X + CONTENT_W - 180) * escaladoX, (CONTENT_Y + 40) * escaladoY, 150 * escaladoX, 110 * escaladoY, centroX, centroY, esc)
        dxDrawImage(ix, iy, iw, ih, icon, 0, 0, 0, tocolor(255, 255, 255, aMul(a * 0.9)))
    end

    local fx, fy, fw, fh = transformarRectangulo((CONTENT_X + 8) * escaladoX, (CONTENT_Y + 50) * escaladoY, 520 * escaladoX, 36 * escaladoY, centroX, centroY, esc)
    storeHit("vehiclePlate", fx, fy, fw, fh)
    drawInput(fx, fy, fw, fh, Servicios.formPlate, "Matricula o ID del vehiculo...", Servicios.activeInput == "vehiclePlate", a)

    local bx, by, bw, bh = transformarRectangulo((CONTENT_X + 540) * escaladoX, (CONTENT_Y + 50) * escaladoY, 110 * escaladoX, 36 * escaladoY, centroX, centroY, esc)
    storeHit("btnBuscar", bx, by, bw, bh)
    drawBtn(bx, by, bw, bh, "Buscar", a, hit(Servicios.ui.btnBuscar, px, py), true)

    local ex, ey, ew, eh = transformarRectangulo((CONTENT_X + 660) * escaladoX, (CONTENT_Y + 50) * escaladoY, 120 * escaladoX, 36 * escaladoY, centroX, centroY, esc)
    storeHit("btnExpediente", ex, ey, ew, eh)
    local canExp = Servicios.vehicleResult ~= nil
    drawBtn(ex, ey, ew, eh, "Expediente", a * (canExp and 1 or 0.45), hit(Servicios.ui.btnExpediente, px, py) and canExp, true)

    local cx, cy, cw, ch = transformarRectangulo((CONTENT_X + 8) * escaladoX, (CONTENT_Y + 100) * escaladoY, (CONTENT_W - 16) * escaladoX, 300 * escaladoY, centroX, centroY, esc)
    drawRect(cx, cy, cw, ch, C.card, a * 0.9)
    drawBorder(cx, cy, cw, ch, C.muted, a * 0.3, 1)

    local r = Servicios.vehicleResult
    if r then
        local lines = {
            { "ID", r.vehicleID },
            { "Modelo", string.format("%s (%s)", tostring(r.modelName or "?"), tostring(r.model or "?")) },
            { "Matricula", r.matricula },
            { "Propietario", r.propietario },
            { "Hurtos activos", (tonumber(r.hurtosActivos) or 0) > 0 and "SI" or "No" },
            { "Deposito / Cepo", string.format("%s / %s", (tonumber(r.depositoActivo) or 0) > 0 and "SI" or "No", (tonumber(r.cepo) or 0) > 0 and "SI" or "No") },
        }
        for i, line in ipairs(lines) do
            local ly = cy + (12 + (i - 1) * 28) * escaladoY
            dxDrawText(line[1] .. ":", cx + 20 * escaladoX, ly, cx + 200 * escaladoX, ly + 24 * escaladoY, col(C.muted, a), 1, fuentes.pequena or "default", "left", "center")
            dxDrawText(tostring(line[2] or "N/A"), cx + 210 * escaladoX, ly, cx + cw - 20 * escaladoX, ly + 24 * escaladoY, col(C.white, a), 1, fuentes.cuerpo or "default", "left", "center", true)
        end
        dxDrawText("Pulsa Expediente para ver la hoja completa.", cx + 20 * escaladoX, cy + ch - 36 * escaladoY, cx + cw - 20 * escaladoX, cy + ch - 12 * escaladoY, col(C.muted, a), 1, fuentes.pequena or "default", "left", "center")
    else
        dxDrawText("Introduce una matricula o ID y pulsa Buscar.", cx, cy, cx + cw, cy + ch, col(C.muted, a), 1, fuentes.cuerpo or "default", "center", "center")
    end

    if Servicios.overlay or Servicios.overlayClosing then
        drawPapelOverlay(centroX, centroY, esc, a, px, py)
    end
end

local function drawCamaras(centroX, centroY, esc, a, px, py)
    drawBackButton(centroX, centroY, esc, a, px, py, "SERVICIOS")
    local titleX, titleY, titleW, titleH = transformarRectangulo(200 * escaladoX, CONTENT_Y * escaladoY, 520 * escaladoX, 28 * escaladoY, centroX, centroY, esc)
    dxDrawText("CAMARAS DE LA CIUDAD", titleX, titleY, titleX + titleW, titleY + titleH, col(C.white, a), 1, fuentes.pestana or "default-bold", "left", "center")

    local cx, cy, cw, ch = transformarRectangulo((CONTENT_X + 80) * escaladoX, (CONTENT_Y + 70) * escaladoY, 780 * escaladoX, 300 * escaladoY, centroX, centroY, esc)
    drawRect(cx, cy, cw, ch, C.card, a)
    drawBorder(cx, cy, cw, ch, C.red, a * 0.55, 2)

    local msg = Servicios.camerasMsg or "Proximamente integrado - autentica con tablet"
    dxDrawText("Modulo CCTV", cx, cy + 40 * escaladoY, cx + cw, cy + 80 * escaladoY, col(C.redHover, a), 1, fuentes.grande or "default-bold", "center", "center")
    dxDrawText(msg, cx + 40 * escaladoX, cy + 100 * escaladoY, cx + cw - 40 * escaladoX, cy + 180 * escaladoY, col(C.muted, a), 1, fuentes.cuerpo or "default", "center", "top", true, true)

    if Servicios.camerasAuth then
        dxDrawText("Usa /tabletcam o acercate a terminales CCTV.", cx + 40 * escaladoX, cy + 180 * escaladoY, cx + cw - 40 * escaladoX, cy + 220 * escaladoY, col(C.white, a), 1, fuentes.pequena or "default", "center", "center", true)
    end

    local bx, by, bw, bh = transformarRectangulo((CONTENT_X + 340) * escaladoX, (CONTENT_Y + 300) * escaladoY, 260 * escaladoX, 36 * escaladoY, centroX, centroY, esc)
    storeHit("btnCamAccess", bx, by, bw, bh)
    drawBtn(bx, by, bw, bh, "Solicitar acceso", a, hit(Servicios.ui.btnCamAccess, px, py), true)
end

function dibujarServicios(centroX, centroY, esc, a, punteroX, punteroY)
    syncThemeColors()
    Servicios.ui = {}
    local offX, animA = getContentAnim()
    local drawA = a * animA
    -- apply horizontal slide by shifting centroX during transition
    local cx = centroX + offX

    if not Servicios.section and not Servicios.app then
        drawHome(cx, centroY, esc, drawA, punteroX, punteroY)
    elseif Servicios.section and not Servicios.app then
        drawSectionMenu(cx, centroY, esc, drawA, punteroX, punteroY)
    elseif Servicios.app == "busqueda" then
        drawBusqueda(cx, centroY, esc, drawA, punteroX, punteroY)
    elseif Servicios.app == "robados" then
        drawRobados(cx, centroY, esc, drawA, punteroX, punteroY)
    elseif Servicios.app == "arrestos" then
        drawArrestos(cx, centroY, esc, drawA, punteroX, punteroY)
    elseif Servicios.app == "multas" then
        drawMultas(cx, centroY, esc, drawA, punteroX, punteroY)
    elseif Servicios.app == "licencias" then
        drawLicencias(cx, centroY, esc, drawA, punteroX, punteroY)
    end
    drawNotify(centroX, centroY, esc, a)
    syncEditBox()
end

-- ========== Input ==========

local function clickRows(px, py)
    for i = 1, #Servicios.rows do
        if hit(Servicios.ui["row_" .. i], px, py) then
            Servicios.selected = i
            return true
        end
    end
    return false
end

local function handlePagerClick(px, py)
    if hit(Servicios.ui.pagePrev, px, py) and Servicios.page > 1 then
        requestList(Servicios.page - 1)
        return true
    end
    if hit(Servicios.ui.pageNext, px, py) and Servicios.page < totalPages() then
        requestList(Servicios.page + 1)
        return true
    end
    return false
end

function Servicios_onClick(px, py, centroX, centroY, esc)
    -- overlay clicks first
    if Servicios.overlay and not Servicios.overlayClosing then
        if hit(Servicios.ui.overlayOk, px, py) then
            closeOverlay()
            return true
        end
        -- click outside sheet closes
        if not hit(Servicios.ui.overlayClose, px, py) then
            closeOverlay()
            return true
        end
        return true
    end

    if not Servicios.section and not Servicios.app then
        for _, sec in ipairs(SECTIONS) do
            if hit(Servicios.ui["sec_" .. sec.id], px, py) then
                openSection(sec.id)
                return true
            end
        end
        return false
    end

    if Servicios.section and not Servicios.app then
        if hit(Servicios.ui.back, px, py) then
            closeSection()
            return true
        end
        for _, s in ipairs(SECTIONS) do
            if s.id == Servicios.section and s.subs then
                for _, sub in ipairs(s.subs) do
                    if hit(Servicios.ui["sub_" .. sub.id], px, py) then
                        openApp(sub.id)
                        return true
                    end
                end
            end
        end
        return false
    end

    if hit(Servicios.ui.back, px, py) then
        closeApp()
        return true
    end

    local app = Servicios.app

    if hit(Servicios.ui.filter, px, py) then setActiveInput("filter"); return true end
    if hit(Servicios.ui.formNombre, px, py) then setActiveInput("formNombre"); return true end
    if hit(Servicios.ui.formRazon, px, py) then setActiveInput("formRazon"); return true end
    if hit(Servicios.ui.formDni, px, py) then setActiveInput("formDni"); return true end
    if hit(Servicios.ui.formResidencia, px, py) then setActiveInput("formResidencia"); return true end
    if hit(Servicios.ui.formProfesion, px, py) then setActiveInput("formProfesion"); return true end
    if hit(Servicios.ui.formDelitos, px, py) then setActiveInput("formDelitos"); return true end
    if hit(Servicios.ui.formPlate, px, py) then setActiveInput("formPlate"); return true end
    if hit(Servicios.ui.formTarget, px, py) then setActiveInput("formTarget"); return true end
    if hit(Servicios.ui.formCantidad, px, py) then setActiveInput("formCantidad"); return true end
    if hit(Servicios.ui.vehiclePlate, px, py) then setActiveInput("vehiclePlate"); return true end

    if hit(Servicios.ui.btnAplicar, px, py) then
        setActiveInput(nil)
        requestList(1)
        return true
    end
    if hit(Servicios.ui.btnActualizar, px, py) then
        requestList(Servicios.page)
        return true
    end
    if handlePagerClick(px, py) then return true end
    if clickRows(px, py) then return true end

    if app == "busqueda" then
        if hit(Servicios.ui.filterEstado, px, py) then
            Servicios.filterEstado = (Servicios.filterEstado % #Servicios.filterStates) + 1
            return true
        end
        if hit(Servicios.ui.statusCycle, px, py) then
            Servicios.statusIndex = (Servicios.statusIndex % #Servicios.statusList) + 1
            return true
        end
        if hit(Servicios.ui.btnNueva, px, py) then
            Servicios.mode = "create"
            Servicios.formNombre, Servicios.formRazon = "", ""
            setActiveInput("formNombre")
            return true
        end
        if hit(Servicios.ui.btnEditar, px, py) then
            local r = selectedRow()
            if not r then notify("[MDT] Selecciona una orden.", 220, 80, 80); return true end
            Servicios.mode = "edit"
            Servicios.formNombre = tostring(r.nombre or "")
            Servicios.formRazon = tostring(r.razon or "")
            for i, s in ipairs(Servicios.statusList) do
                if string.lower(tostring(r.estado or "")) == string.lower(s) then Servicios.statusIndex = i break end
            end
            setActiveInput("formRazon")
            return true
        end
        if hit(Servicios.ui.btnEliminar, px, py) then
            if not selectedRow() then notify("[MDT] Selecciona una orden.", 220, 80, 80); return true end
            Servicios.mode = "confirmDelete"
            setActiveInput(nil)
            return true
        end
        if hit(Servicios.ui.modalCancel, px, py) then
            Servicios.mode = "list"
            setActiveInput(nil)
            return true
        end
        if hit(Servicios.ui.modalOk, px, py) then
            if Servicios.mode == "create" then
                triggerServerEvent("tablet-ui:orders:create", localPlayer, Servicios.formNombre, Servicios.formRazon)
            elseif Servicios.mode == "edit" then
                local r = selectedRow()
                if r then
                    triggerServerEvent("tablet-ui:orders:update", localPlayer, r.ordenID, Servicios.statusList[Servicios.statusIndex], Servicios.formRazon)
                end
            elseif Servicios.mode == "confirmDelete" then
                local r = selectedRow()
                if r then triggerServerEvent("tablet-ui:orders:delete", localPlayer, r.ordenID) end
            end
            Servicios.mode = "list"
            setActiveInput(nil)
            setTimer(function() requestList(Servicios.page) end, 250, 1)
            return true
        end
    elseif app == "robados" then
        if hit(Servicios.ui.btnRecuperar, px, py) then
            local r = selectedRow()
            if not r then notify("[MDT] Selecciona un vehiculo.", 220, 80, 80); return true end
            triggerServerEvent("tablet-ui:stolen:recover", localPlayer, r.roboID)
            setTimer(function() requestList(Servicios.page) end, 250, 1)
            return true
        end
    elseif app == "arrestos" then
        -- Historial automatico (Sistema-Arrestos). Solo filtrar/actualizar.
    elseif app == "multas" then
        if hit(Servicios.ui.btnNueva, px, py) then
            Servicios.mode = "create"
            Servicios.formTarget, Servicios.formCantidad, Servicios.formRazon = "", "", ""
            setActiveInput("formTarget")
            return true
        end
        if hit(Servicios.ui.modalCancel, px, py) then
            Servicios.mode = "list"
            setActiveInput(nil)
            return true
        end
        if hit(Servicios.ui.modalOk, px, py) then
            local cantidad = tonumber(Servicios.formCantidad)
            if not cantidad or cantidad <= 0 then
                notify("[MDT] Cantidad invalida.", 220, 80, 80)
                return true
            end
            if tostring(Servicios.formTarget or "") == "" then
                notify("[MDT] Indica el ID del jugador.", 220, 80, 80)
                return true
            end
            triggerServerEvent("tablet-ui:fines:create", localPlayer, Servicios.formTarget, cantidad, Servicios.formRazon)
            Servicios.mode = "list"
            setActiveInput(nil)
            setTimer(function() requestList(Servicios.page) end, 250, 1)
            return true
        end
    elseif app == "licencias" then
        if hit(Servicios.ui.btnOtorgar, px, py) then
            Servicios.mode = "grant"
            Servicios.formTarget = ""
            setActiveInput("formTarget")
            return true
        end
        if hit(Servicios.ui.btnRevocar, px, py) then
            local r = selectedRow()
            if not r then notify("[MDT] Selecciona una licencia.", 220, 80, 80); return true end
            triggerServerEvent("tablet-ui:weapons:revoke", localPlayer, r.licenciaID)
            setTimer(function() requestList(Servicios.page) end, 250, 1)
            return true
        end
        if hit(Servicios.ui.weaponCycle, px, py) then
            Servicios.weaponIndex = (Servicios.weaponIndex % #Servicios.weaponOptions) + 1
            return true
        end
        if hit(Servicios.ui.modalCancel, px, py) then
            Servicios.mode = "list"
            setActiveInput(nil)
            return true
        end
        if hit(Servicios.ui.modalOk, px, py) then
            local wid = Servicios.weaponOptions[Servicios.weaponIndex] or 24
            triggerServerEvent("tablet-ui:weapons:grant", localPlayer, Servicios.formTarget, wid)
            Servicios.mode = "list"
            setActiveInput(nil)
            setTimer(function() requestList(Servicios.page) end, 250, 1)
            return true
        end
    end

    if hit(Servicios.ui.btnAplicar, px, py) then
        requestList(1)
        return true
    end
    if hit(Servicios.ui.btnActualizar, px, py) then
        requestList(Servicios.page)
        return true
    end

    if Servicios.activeInput then
        setActiveInput(nil)
        return true
    end
    return false
end

function Servicios_onScroll(delta)
    if not Servicios.app or Servicios.mode ~= "list" then return end
    if Servicios.overlay then return end
    if delta > 0 then
        Servicios.scroll = math.max(0, Servicios.scroll - 1)
    else
        Servicios.scroll = math.min(Servicios.maxScroll or 0, Servicios.scroll + 1)
    end
end

function Servicios_onKey(tecla)
    if Servicios.overlay and tecla == "escape" then
        closeOverlay()
        return true
    end
    if not Servicios.app and not Servicios.section then return false end
    if tecla == "backspace" and Servicios.activeInput and (not isElement(Servicios.editBox) or not guiGetInputEnabled()) then
        local map = {
            filter = "filter", formNombre = "formNombre", formRazon = "formRazon",
            formDni = "formDni", formResidencia = "formResidencia", formProfesion = "formProfesion",
            formDelitos = "formDelitos", formPlate = "formPlate", formTarget = "formTarget",
            formCantidad = "formCantidad", vehiclePlate = "formPlate",
        }
        local field = map[Servicios.activeInput]
        if field and Servicios[field] then
            Servicios[field] = string.sub(Servicios[field], 1, math.max(0, #Servicios[field] - 1))
            return true
        end
    end
    if tecla == "enter" or tecla == "return" then
        if Servicios.app == "vehiculos" and Servicios.activeInput == "vehiclePlate" then
            triggerServerEvent("tablet-ui:vehicle:lookup", localPlayer, Servicios.formPlate)
            return true
        end
        if Servicios.activeInput == "filter" then
            requestList(1)
            return true
        end
    end
    if tecla == "escape" then
        if Servicios.mode ~= "list" then
            Servicios.mode = "list"
            setActiveInput(nil)
            return true
        end
        if Servicios.app then
            closeApp()
            return true
        end
        if Servicios.section then
            closeSection()
            return true
        end
    end
    return false
end

-- ========== Events ==========

local function applyList(rows, total, page, pageSize)
    Servicios.rows = type(rows) == "table" and rows or {}
    Servicios.totalCount = tonumber(total) or 0
    Servicios.page = tonumber(page) or 1
    Servicios.pageSize = tonumber(pageSize) or PAGE_SIZE
    Servicios.selected = 0
    Servicios.scroll = 0
end

addEvent("tablet-ui:orders:listResponse", true)
addEventHandler("tablet-ui:orders:listResponse", root, function(rows, total, page, pageSize)
    if Servicios.app ~= "busqueda" then return end
    applyList(rows, total, page, pageSize)
end)

addEvent("tablet-ui:orders:notify", true)
addEventHandler("tablet-ui:orders:notify", root, function(msg, r, g, b)
    notify(msg, r, g, b)
end)

addEvent("tablet-ui:stolen:listResponse", true)
addEventHandler("tablet-ui:stolen:listResponse", root, function(rows, total, page, pageSize)
    if Servicios.app ~= "robados" then return end
    applyList(rows, total, page, pageSize)
end)

addEvent("tablet-ui:stolen:notify", true)
addEventHandler("tablet-ui:stolen:notify", root, function(msg, r, g, b)
    notify(msg, r, g, b)
end)

addEvent("tablet-ui:arrest:listResponse", true)
addEventHandler("tablet-ui:arrest:listResponse", root, function(rows, total, page, pageSize)
    if Servicios.app ~= "arrestos" then return end
    applyList(rows, total, page, pageSize)
end)

addEvent("tablet-ui:arrest:notify", true)
addEventHandler("tablet-ui:arrest:notify", root, function(msg, r, g, b)
    notify(msg, r, g, b)
end)

addEvent("tablet-ui:fines:listResponse", true)
addEventHandler("tablet-ui:fines:listResponse", root, function(rows, total, page, pageSize)
    if Servicios.app ~= "multas" then return end
    applyList(rows, total, page, pageSize)
end)

addEvent("tablet-ui:fines:notify", true)
addEventHandler("tablet-ui:fines:notify", root, function(msg, r, g, b)
    notify(msg, r, g, b)
end)

addEvent("tablet-ui:weapons:listResponse", true)
addEventHandler("tablet-ui:weapons:listResponse", root, function(rows, total, page, pageSize, actorFaction, isLeader)
    if Servicios.app ~= "licencias" then return end
    applyList(rows, total, page, pageSize)
    Servicios.factionID = tonumber(actorFaction) or 0
    Servicios.isLeader = isLeader and true or false
end)

addEvent("tablet-ui:weapons:notify", true)
addEventHandler("tablet-ui:weapons:notify", root, function(msg, r, g, b)
    notify(msg, r, g, b)
end)

addEvent("tablet-ui:vehicle:response", true)
addEventHandler("tablet-ui:vehicle:response", root, function(payload)
    if Servicios.app ~= "vehiculos" then return end
    Servicios.vehicleResult = payload
end)

addEvent("tablet-ui:vehicle:notify", true)
addEventHandler("tablet-ui:vehicle:notify", root, function(msg, r, g, b)
    notify(msg, r, g, b)
end)

addEvent("tablet-ui:openAuthorized", true)
addEventHandler("tablet-ui:openAuthorized", root, function()
    if Servicios.app ~= "camaras" then return end
    Servicios.camerasAuth = true
    Servicios.camerasMsg = "Modulo camaras: usa /tabletcam o acerca a camaras CCTV"
    notify("[MDT] Acceso a camaras autorizado.", 80, 200, 120)
end)

addEvent("tablet-ui:openDenied", true)
addEventHandler("tablet-ui:openDenied", root, function(msg)
    if Servicios.app ~= "camaras" then return end
    Servicios.camerasAuth = false
    Servicios.camerasMsg = tostring(msg or "Acceso denegado")
    notify(Servicios.camerasMsg, 220, 80, 80)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    ensureEditBox()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if isElement(Servicios.editBox) then destroyElement(Servicios.editBox) end
    if texturas.mdtApps then
        for _, tex in pairs(texturas.mdtApps) do
            if isElement(tex) then destroyElement(tex) end
        end
    end
    if texturas.ui then
        for _, tex in pairs(texturas.ui) do
            if isElement(tex) then destroyElement(tex) end
        end
    end
end)

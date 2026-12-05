local visible = false
local codigoGenerado = ""
local esperandoVerificacion = false

local fontText, fontValue, fontDisplay, fontCode
local texPanel, texField, texBtn, texGhost, texKey, texCopy, texDiscord
local lastW, lastH = 0, 0

local PANEL_W, PANEL_H = 440, 420
local PAD = 28
local BASE_W, BASE_H = 1920, 1080

local RED = tocolor(239, 28, 49)
local TEXT = tocolor(242, 244, 245)
local MUTED = tocolor(174, 179, 189)
local DIM = tocolor(109, 118, 130)
local GOLD = tocolor(201, 162, 74)
local DISCORD_URL = "https://discord.gg/ZksSXyu3"
local DISCORD_LABEL = "discord.gg/colombiarealsrp"
local CANAL_URL = "https://discord.com/channels/1343343204740894742/1521915880093646858"
local CANAL_LABEL = "Verificacion"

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

local function hit(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    if not cx then return false end
    local sw, sh = guiGetScreenSize()
    cx, cy = cx * sw, cy * sh
    local ax, ay, aw, ah = px(x), py(y), ps(w), ps(h)
    return cx >= ax and cx <= ax + aw and cy >= ay and cy <= ay + ah
end

local function plate(tex, x, y, w, h, alpha)
    if not isElement(tex) then return end
    dxDrawImage(px(x), py(y), ps(w), ps(h), tex, 0, 0, 0, tocolor(255, 255, 255, alpha or 255), true)
end

local function text(str, x, y, w, h, color, font, ax, ay, wrap)
    local pad = ps(3)
    dxDrawText(tostring(str or ""), px(x), py(y) - pad, px(x + w), py(y + h) + pad, color, 1, font or fontText, ax or "left", ay or "center", true, wrap and true or false, true)
end

local function line(x, y, w)
    dxDrawRectangle(px(x), py(y), ps(w), math.max(1, ps(1)), tocolor(74, 23, 34, 210), true)
end

local function layout()
    local x = (BASE_W - PANEL_W) / 2
    local y = (BASE_H - PANEL_H) / 2
    local innerX = x + PAD
    local innerW = PANEL_W - PAD * 2
    return {
        x = x, y = y,
        innerX = innerX, innerW = innerW,
        titleY = y + 18,
        subY = y + 46,
        line1 = y + 72,
        labelY = y + 82,
        genY = y + 104,
        fieldY = y + 154,
        copyY = y + 208,
        linksLabelY = y + 258,
        linksY = y + 278,
        statusY = y + 334,
        line2 = y + 356,
        footY = y + 366,
        btnH = 42,
        fieldH = 46,
    }
end

local function updateFonts()
    local _, _, scale = uiMetrics()
    if fontText and isElement(fontText) then destroyElement(fontText) end
    if fontValue and isElement(fontValue) then destroyElement(fontValue) end
    if fontDisplay and isElement(fontDisplay) then destroyElement(fontDisplay) end
    if fontCode and isElement(fontCode) then destroyElement(fontCode) end
    fontText = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", math.max(8, math.floor(13 * scale))) or "default-bold"
    fontValue = dxCreateFont("assets/fonts/sfprodisplaylight.otf", math.max(8, math.floor(12 * scale))) or "default"
    fontDisplay = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", math.max(10, math.floor(22 * scale))) or "default-bold"
    fontCode = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", math.max(9, math.floor(18 * scale))) or "default-bold"
end

local function drawAction(x, y, w, h, tex, label, icon, alpha)
    plate(tex, x, y, w, h, alpha)
    local tw = dxGetTextWidth(label, 1, fontText or "default-bold")
    local iconSize = ps(16)
    local gap = ps(8)
    local total = iconSize + gap + tw
    local start = px(x) + (ps(w) - total) / 2
    local iy = py(y) + (ps(h) - iconSize) / 2
    if isElement(icon) then
        dxDrawImage(start, iy, iconSize, iconSize, icon, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    end
    dxDrawText(label, start + iconSize + gap, py(y) - ps(4), start + iconSize + gap + tw, py(y) + ps(h) + ps(4), tocolor(255, 255, 255, alpha), 1, fontText or "default-bold", "left", "center", false, false, true)
end

local function drawLink(x, y, w, h, label)
    local hover = hit(x, y, w, h)
    local icon = 18
    local tint = hover and tocolor(255, 255, 255, 255) or tocolor(210, 214, 220, 255)
    local color = hover and TEXT or MUTED
    if isElement(texDiscord) then
        dxDrawImage(px(x), py(y + (h - icon) / 2), ps(icon), ps(icon), texDiscord, 0, 0, 0, tint, true)
    end
    local textX = x + icon + 10
    text(label, textX, y, w - icon - 10, h, color, fontValue, "left", "center")
    if hover then
        local tw = dxGetTextWidth(label, 1, fontValue or "default")
        local maxW = ps(w - icon - 10)
        if tw > maxW then tw = maxW end
        dxDrawLine(px(textX), py(y + h - 4), px(textX) + tw, py(y + h - 4), color, 1, true)
    end
end

local function renderizarVerificacion()
    if not visible then return end

    local sw, sh = guiGetScreenSize()
    if sw ~= lastW or sh ~= lastH then
        lastW, lastH = sw, sh
        updateFonts()
    end

    local L = layout()
    dxDrawRectangle(0, 0, sw, sh, tocolor(6, 8, 12, 150), true)
    plate(texPanel, L.x, L.y, PANEL_W, PANEL_H, 255)

    text("CÓDIGO DE DISCORD", L.innerX, L.titleY, L.innerW, 26, TEXT, fontDisplay, "left", "center")
    text("Vincula tu Discord para entrar a la ciudad.", L.innerX, L.subY, L.innerW, 20, MUTED, fontValue, "left", "center", true)

    line(L.innerX, L.line1, L.innerW)
    text("TU CÓDIGO", L.innerX, L.labelY, L.innerW, 18, RED, fontText, "left", "center")

    local hoverGen = hit(L.innerX, L.genY, L.innerW, L.btnH)
    drawAction(L.innerX, L.genY, L.innerW, L.btnH, texBtn, "GENERAR CÓDIGO", texKey, hoverGen and 255 or 230)

    plate(texField, L.innerX, L.fieldY, L.innerW, L.fieldH, 255)
    local glyph = 20
    if isElement(texKey) then
        dxDrawImage(px(L.innerX + 16), py(L.fieldY + (L.fieldH - glyph) / 2), ps(glyph), ps(glyph), texKey, 0, 0, 0, tocolor(255, 255, 255, codigoGenerado ~= "" and 255 or 140), true)
    end
    if codigoGenerado ~= "" then
        text(codigoGenerado, L.innerX + 44, L.fieldY, L.innerW - 60, L.fieldH, TEXT, fontCode, "left", "center")
    else
        text("SIN CÓDIGO", L.innerX + 44, L.fieldY, L.innerW - 60, L.fieldH, DIM, fontText, "left", "center")
    end

    local tiene = codigoGenerado ~= ""
    local hoverCopy = hit(L.innerX, L.copyY, L.innerW, L.btnH)
    local copyAlpha = tiene and (hoverCopy and 255 or 210) or 120
    drawAction(L.innerX, L.copyY, L.innerW, L.btnH, texGhost, "COPIAR CÓDIGO", texCopy, copyAlpha)

    text("ENLACES", L.innerX, L.linksLabelY, L.innerW, 16, RED, fontText, "left", "center")
    drawLink(L.innerX, L.linksY, L.innerW, 24, DISCORD_LABEL)
    drawLink(L.innerX, L.linksY + 26, L.innerW, 24, "Canal Verificacion")

    if esperandoVerificacion and tiene then
        text("ESPERANDO VERIFICACIÓN", L.innerX, L.statusY, L.innerW, 18, GOLD, fontValue, "left", "center")
    end

    line(L.innerX, L.line2, L.innerW)
    text("Un clic copia el enlace. Se cierra al verificar.", L.innerX, L.footY, L.innerW, 22, MUTED, fontValue, "left", "center", true)
end

local function clickVerificacion(boton, estado)
    if not visible or boton ~= "left" or estado ~= "down" then return end
    local L = layout()

    if hit(L.innerX, L.linksY, L.innerW, 24) then
        setClipboard(DISCORD_URL)
        exports.crp_notify:AddSuccess("Discord", "Enlace copiado al portapapeles.")
        return
    end

    if hit(L.innerX, L.linksY + 26, L.innerW, 24) then
        setClipboard(CANAL_URL)
        exports.crp_notify:AddSuccess("Discord", "Enlace del canal copiado al portapapeles.")
        return
    end

    if hit(L.innerX, L.genY, L.innerW, L.btnH) then
        triggerServerEvent("verificacion:generarCodigo", localPlayer)
        return
    end

    if hit(L.innerX, L.copyY, L.innerW, L.btnH) then
        if codigoGenerado ~= "" then
            setClipboard(codigoGenerado)
            exports.crp_notify:AddSuccess("Discord", "Codigo copiado al portapapeles.")
        else
            exports.crp_notify:AddWarning("Discord", "Primero genera un codigo.")
        end
    end
end

local function recibirCodigo(codigo)
    codigoGenerado = tostring(codigo)
    esperandoVerificacion = true
end
addEvent("verificacion:recibirCodigo", true)
addEventHandler("verificacion:recibirCodigo", root, recibirCodigo)

local function cuentaVerificada()
    visible = false
    esperandoVerificacion = false
    codigoGenerado = ""
    showCursor(false)
    removeEventHandler("onClientRender", root, renderizarVerificacion)
    removeEventHandler("onClientClick", root, clickVerificacion)
    exports.crp_notify:AddSuccess("Discord", "Cuenta verificada correctamente. Bienvenido!")
end
addEvent("verificacion:cuentaVerificada", true)
addEventHandler("verificacion:cuentaVerificada", root, cuentaVerificada)

local function mostrarPanelVerificacion()
    if visible then return end
    visible = true
    codigoGenerado = ""
    esperandoVerificacion = false
    showCursor(true)
    addEventHandler("onClientRender", root, renderizarVerificacion)
    addEventHandler("onClientClick", root, clickVerificacion)
end
addEvent("verificacion:mostrarPanel", true)
addEventHandler("verificacion:mostrarPanel", root, mostrarPanelVerificacion)

local function iniciarVerificacion()
    updateFonts()
    lastW, lastH = guiGetScreenSize()
    texPanel = dxCreateTexture("files/panel.png", "argb", false, "clamp")
    texField = dxCreateTexture("files/field.png", "argb", false, "clamp")
    texBtn = dxCreateTexture("files/btn.png", "argb", false, "clamp")
    texGhost = dxCreateTexture("files/btn_ghost.png", "argb", false, "clamp")
    texKey = dxCreateTexture("files/icon_key.png", "argb", false, "clamp")
    texCopy = dxCreateTexture("files/icon_copy.png", "argb", false, "clamp")
    texDiscord = dxCreateTexture("assets/imgs/logo_discord.png", "argb", false, "clamp")
end
addEventHandler("onClientResourceStart", resourceRoot, iniciarVerificacion)

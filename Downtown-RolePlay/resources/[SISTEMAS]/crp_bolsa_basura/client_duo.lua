--[[ Invitacion duo — mismo tema que panel de trabajo (BolsaUI + PanelAyuda) ]]

local NPC_NAME = (BASURERO_JOB and BASURERO_JOB.Npc and BASURERO_JOB.Npc.name) or "Aureliano Buendia"

local PANEL_W, PANEL_H = 480, 420
local PAD = 24
local HEADER_H = 102
local BTN_H = 38
local FOOTER_H = 62
local ANIM_MS = 380

local invite = {
    active = false,
    data = nil,
    hoverAccept = false,
    hoverReject = false,
    render = false,
    click = false,
    key = false,
}

local animState = "closed"
local animStart = 0
local animAlpha = 0

local fonts = {
    title = nil,
    bold = nil,
    body = nil,
    small = nil,
}

local function screenScale()
    local sw, sh = guiGetScreenSize()
    return math.min(sw / 1920, sh / 1080)
end

local function loadInviteFonts()
    BolsaUI.updateMetrics()
    local fs = screenScale()
    fonts.title = dxCreateFont("assets/fonts/bold.ttf", math.max(14, math.floor(20 * fs)), false, "cleartype") or "default-bold"
    fonts.bold = dxCreateFont("assets/fonts/bold.ttf", math.max(11, math.floor(13 * fs)), false, "cleartype") or "default-bold"
    fonts.body = dxCreateFont("assets/fonts/medium.ttf", math.max(10, math.floor(12 * fs)), false, "cleartype") or "default"
    fonts.small = dxCreateFont("assets/fonts/medium.ttf", math.max(9, math.floor(11 * fs)), false, "cleartype") or "default"
end

local function unloadInviteFonts()
    for k, font in pairs(fonts) do
        if isElement(font) then
            destroyElement(font)
        end
        fonts[k] = nil
    end
end

local function getInviteLayout()
    local px, py = BolsaUI.panelRect(PANEL_W, PANEL_H)
    local btnY = py + PANEL_H - PAD - BTN_H
    local btnGap = 14
    local btnW = (PANEL_W - PAD * 2 - btnGap) / 2
    return {
        px = px,
        py = py,
        btnY = btnY,
        btnW = btnW,
        btnGap = btnGap,
        acceptX = px + PAD,
        rejectX = px + PAD + btnW + btnGap,
        contentX = px + PAD,
        contentW = PANEL_W - PAD * 2,
        contentY = py + HEADER_H,
        contentH = PANEL_H - HEADER_H - FOOTER_H,
    }
end

local function getInviteSecondsLeft()
    local d = invite.data
    if not d then
        return 0
    end
    local tick = tonumber(d.tick) or 0
    local duration = tonumber(d.durationMs) or 60000
    return math.max(0, math.ceil((tick + duration - getTickCount()) / 1000))
end

local function detachInviteHandlers(which)
    if (which == "all" or which == "input") and invite.click then
        removeEventHandler("onClientClick", root, onDuoInviteClick)
        invite.click = false
    end
    if (which == "all" or which == "input") and invite.key then
        removeEventHandler("onClientKey", root, onDuoInviteKey)
        invite.key = false
    end
    if (which == "all" or which == "render") and invite.render then
        removeEventHandler("onClientRender", root, renderDuoInvite)
        invite.render = false
    end
end

local function attachInviteHandlers()
    if not invite.render then
        addEventHandler("onClientRender", root, renderDuoInvite)
        invite.render = true
    end
    if not invite.click then
        addEventHandler("onClientClick", root, onDuoInviteClick)
        invite.click = true
    end
    if not invite.key then
        addEventHandler("onClientKey", root, onDuoInviteKey)
        invite.key = true
    end
end

local function closeInvite(sendCancel)
    if not invite.active and animState == "closed" then
        return
    end
    invite.active = false
    invite.data = nil
    invite.hoverAccept = false
    invite.hoverReject = false
    animState = "closing"
    animStart = getTickCount()
    detachInviteHandlers("input")
    if sendCancel then
        triggerServerEvent("crp_bolsa_basura:cancelInvite", resourceRoot)
    end
end

local function openInvite(payload)
    invite.data = payload
    invite.active = true
    animState = "opening"
    animStart = getTickCount()
    animAlpha = 0
    showCursor(true)
    attachInviteHandlers()
end

local function drawInfoCard(x, y, w, h, alpha, title, body, accent)
    BolsaUI.drawRounded(x, y, w, h, 10, BolsaUI.withAlpha(BolsaUI.COL_CARD, alpha))
    local barCol = accent and BolsaUI.COL_RED_HOVER or BolsaUI.COL_RED
    BolsaUI.drawRounded(x, y, 5, h, 3, BolsaUI.withAlpha(barCol, alpha))
    BolsaUI.drawText(title, x + 16, y + 12, w - 28, 22,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, alpha), fonts.bold, "left", "top")
    BolsaUI.drawText(body, x + 16, y + 34, w - 28, h - 42,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT_DIM, alpha), fonts.small, "left", "top", true)
end

function renderDuoInvite()
    BolsaUI.updateMetrics()
    local now = getTickCount()

    if animState == "opening" then
        local p = math.min((now - animStart) / ANIM_MS, 1)
        animAlpha = p
        if p >= 1 then
            animState = "open"
            animAlpha = 1
        end
    elseif animState == "closing" then
        local p = math.min((now - animStart) / ANIM_MS, 1)
        animAlpha = 1 - p
        if p >= 1 then
            animState = "closed"
            showCursor(false)
            detachInviteHandlers("render")
            return
        end
    elseif animState == "closed" then
        return
    end

    if invite.active and getInviteSecondsLeft() <= 0 then
        closeInvite(false)
        return
    end

    local a = animAlpha
    invite.hoverAccept = false
    invite.hoverReject = false

    local sw, sh = guiGetScreenSize()
    dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, math.floor(150 * a)), true)

    local L = getInviteLayout()
    local px, py = L.px, L.py
    local d = invite.data or {}

    BolsaUI.drawRounded(px, py, PANEL_W, PANEL_H, 12, BolsaUI.withAlpha(BolsaUI.COL_PANEL, a))

    BolsaUI.drawText("Trabajo Basurero", px + PAD, py + 20, PANEL_W - PAD * 2, 28,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, a), fonts.title, "left", "top")
    BolsaUI.drawText(NPC_NAME, px + PAD, py + 46, PANEL_W - PAD * 2, 20,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT_DIM, a), fonts.bold, "left", "top")

    local fromName = tostring(d.fromName or "?")
    local zoneLabel = tostring(d.zoneLabel or d.zoneId or "?")
    local teamMode = tostring(d.teamMode or "duo")
    local isTrio = teamMode == "trio"
    local estMin = tonumber(d.estMinutes) or 0
    local bagCount = tonumber(d.bagCount) or 0
    local teamPayTxt = formatMoney(tonumber(d.duoPay) or 0)
    local secondsLeft = getInviteSecondsLeft()
    local modeLabel = isTrio and "equipo de 3" or "duo"

    BolsaUI.drawText(
        ("%s te invita a una ruta en %s. Tienes %d s para responder."):format(fromName, modeLabel, secondsLeft),
        px + PAD, py + 68, PANEL_W - PAD * 2, 36,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT_MUTED, a), fonts.body, "left", "top", true
    )

    BolsaUI.drawRect(px + PAD, py + HEADER_H - 10, PANEL_W - PAD * 2, 1, BolsaUI.withAlpha(tocolor(55, 55, 60, 200), a))

    local cardH = 92
    local cardY = L.contentY + 8
    drawInfoCard(
        L.contentX, cardY, L.contentW, cardH, a,
        ("Ruta: %s"):format(zoneLabel),
        ("%d bolsas  |  ~%d min  |  pago ~$%s c/u al completar"):format(bagCount, estMin, teamPayTxt),
        true
    )

    local roleY = cardY + cardH + 14
    local roleH = 78
    local roleBody = isTrio
        and ("%s conducira el camion.\nTu eres recogedor: recoge bolsas a pie y depositalas en la parte trasera."):format(fromName)
        or ("%s conducira el camion y vera el GPS.\nTu recoges las bolsas a pie y las depositas en la parte trasera."):format(fromName)
    drawInfoCard(
        L.contentX, roleY, L.contentW, roleH, a,
        "Tu rol en el turno",
        roleBody,
        false
    )

    local trackY = roleY + roleH + 16
    local trackH = 6
    local duration = tonumber(d.durationMs) or 60000
    local tick = tonumber(d.tick) or now
    local progress = math.max(0, math.min(1, (now - tick) / duration))
    BolsaUI.drawRounded(L.contentX, trackY, L.contentW, trackH, 3, BolsaUI.withAlpha(tocolor(28, 28, 32, 180), a))
    BolsaUI.drawRounded(L.contentX, trackY, L.contentW * (1 - progress), trackH, 3, BolsaUI.withAlpha(BolsaUI.COL_RED_DIM, a))

    invite.hoverAccept = BolsaUI.cursorInZone(L.acceptX, L.btnY, L.btnW, BTN_H)
    invite.hoverReject = BolsaUI.cursorInZone(L.rejectX, L.btnY, L.btnW, BTN_H)

    local acceptBg = invite.hoverAccept and BolsaUI.COL_RED_HOVER or BolsaUI.COL_RED_DIM
    BolsaUI.drawRounded(L.acceptX, L.btnY, L.btnW, BTN_H, 8, BolsaUI.withAlpha(acceptBg, a))
    BolsaUI.drawText("Aceptar", L.acceptX, L.btnY, L.btnW, BTN_H,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, a), fonts.bold, "center", "center")

    local rejectBg = invite.hoverReject and BolsaUI.COL_BTN_CANCEL_HOV or BolsaUI.COL_BTN_CANCEL
    BolsaUI.drawRounded(L.rejectX, L.btnY, L.btnW, BTN_H, 8, BolsaUI.withAlpha(rejectBg, a))
    BolsaUI.drawText("Rechazar", L.rejectX, L.btnY, L.btnW, BTN_H,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, a), fonts.bold, "center", "center")
end

function onDuoInviteClick(button, state)
    if not invite.active or button ~= "left" or state ~= "down" or animState ~= "open" then
        return
    end
    cancelEvent()
    if invite.hoverAccept then
        triggerServerEvent("crp_bolsa_basura:respondInvite", resourceRoot, true)
        closeInvite(false)
    elseif invite.hoverReject then
        triggerServerEvent("crp_bolsa_basura:respondInvite", resourceRoot, false)
        closeInvite(false)
    end
end

function onDuoInviteKey(button, press)
    if not invite.active or not press or animState ~= "open" then
        return
    end
    if button == "escape" then
        triggerServerEvent("crp_bolsa_basura:respondInvite", resourceRoot, false)
        closeInvite(false)
    end
end

addEvent("crp_bolsa_basura:duoInvite", true)
addEventHandler("crp_bolsa_basura:duoInvite", resourceRoot, function(payload)
    if not payload then
        closeInvite(false)
        return
    end
    openInvite(payload)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadInviteFonts()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    invite.active = false
    animState = "closed"
    showCursor(false)
    detachInviteHandlers("all")
    unloadInviteFonts()
end)

function isDuoInviteBlockingWorld()
    return invite.active or animState ~= "closed"
end

--[[
    Panel de rutas basurero — tema PanelAyuda (oscuro + rojo Reals).
]]

local NPC_NAME = (BASURERO_JOB and BASURERO_JOB.Npc and BASURERO_JOB.Npc.name) or "Aureliano Buendia"

local PANEL_W, PANEL_H = 540, 560
local PAD = 24
local HEADER_H = 102
local ROW_H = 58
local BTN_H = 38
local FOOTER_H = 62
local ANIM_MS = 380

local zoneMenu = {
    open = false,
    step = "routes",
    teamMode = "solo",
    zones = {},
    onShift = false,
    shiftZone = "",
    scroll = 0,
    selected = nil,
    nearbyList = {},
    nearbyRadius = 25,
    truckList = {},
    selectedTruck = nil,
    trioAccepted = 0,
    trioNames = {},
    hoverItem = nil,
    hoverAccept = false,
    hoverCancel = false,
    hoverSolo = false,
    hoverDuo = false,
    hoverTrio = false,
    hoverBack = false,
    hoverInvite = nil,
    hoverTruckContinue = false,
}

local animState = "closed"
local animStart = 0
local animAlpha = 0

local menuHandlers = {
    render = false,
    click = false,
    key = false,
}

local fonts = {
    title = nil,
    bold = nil,
    body = nil,
    small = nil,
}

local function getPanelLayout()
    local px, py = BolsaUI.panelRect(PANEL_W, PANEL_H)
    local listY = py + HEADER_H
    local listH = PANEL_H - HEADER_H - FOOTER_H
    local visible = math.max(1, math.floor(listH / ROW_H))
    local btnY = py + PANEL_H - PAD - BTN_H
    local btnGap = 14
    local btnW = (PANEL_W - PAD * 2 - btnGap) / 2

    return {
        px = px,
        py = py,
        listY = listY,
        listH = listH,
        visible = visible,
        btnY = btnY,
        btnW = btnW,
        btnGap = btnGap,
        acceptX = px + PAD,
        cancelX = px + PAD + btnW + btnGap,
        listX = px + PAD,
        listW = PANEL_W - PAD * 2,
    }
end

local function screenScale()
    local sw, sh = guiGetScreenSize()
    return math.min(sw / 1920, sh / 1080)
end

local function loadUiAssets()
    BolsaUI.updateMetrics()
    local fs = screenScale()
    fonts.title = dxCreateFont("assets/fonts/bold.ttf", math.max(14, math.floor(20 * fs)), false, "cleartype") or "default-bold"
    fonts.bold = dxCreateFont("assets/fonts/bold.ttf", math.max(11, math.floor(13 * fs)), false, "cleartype") or "default-bold"
    fonts.body = dxCreateFont("assets/fonts/medium.ttf", math.max(10, math.floor(12 * fs)), false, "cleartype") or "default"
    fonts.small = dxCreateFont("assets/fonts/medium.ttf", math.max(9, math.floor(11 * fs)), false, "cleartype") or "default"
end

local function unloadUiAssets()
    for k, font in pairs(fonts) do
        if isElement(font) then
            destroyElement(font)
        end
        fonts[k] = nil
    end
    destroyBasuraRoundedCache()
end

local function detachMenuHandlers(which)
    if (which == "all" or which == "input") and menuHandlers.click then
        removeEventHandler("onClientClick", root, onZoneMenuClick)
        menuHandlers.click = false
    end
    if (which == "all" or which == "input") and menuHandlers.key then
        removeEventHandler("onClientKey", root, onZoneMenuKey)
        menuHandlers.key = false
    end
    if (which == "all" or which == "render") and menuHandlers.render then
        removeEventHandler("onClientRender", root, renderZoneMenu)
        menuHandlers.render = false
    end
end

local function attachMenuHandlers()
    if not menuHandlers.render then
        addEventHandler("onClientRender", root, renderZoneMenu)
        menuHandlers.render = true
    end
    if not menuHandlers.click then
        addEventHandler("onClientClick", root, onZoneMenuClick)
        menuHandlers.click = true
    end
    if not menuHandlers.key then
        addEventHandler("onClientKey", root, onZoneMenuKey)
        menuHandlers.key = true
    end
end

local function resetMenuSelections()
    zoneMenu.selected = nil
    zoneMenu.nearbyList = {}
    zoneMenu.truckList = {}
    zoneMenu.selectedTruck = nil
    zoneMenu.trioAccepted = 0
    zoneMenu.trioNames = {}
    zoneMenu.teamMode = "solo"
    zoneMenu.step = "routes"
end

local function closeZoneMenu()
    if not zoneMenu.open then
        return
    end
    if zoneMenu.step == "invite" and zoneMenu.teamMode == "trio" and zoneMenu.trioAccepted > 0 then
        triggerServerEvent("crp_bolsa_basura:cancelPendingTeam", resourceRoot)
    end
    zoneMenu.open = false
    resetMenuSelections()
    zoneMenu.hoverItem = nil
    zoneMenu.hoverAccept = false
    zoneMenu.hoverCancel = false
    zoneMenu.hoverSolo = false
    zoneMenu.hoverDuo = false
    zoneMenu.hoverTrio = false
    zoneMenu.hoverBack = false
    zoneMenu.hoverInvite = nil
    animState = "closing"
    animStart = getTickCount()
    showCursor(false)
    detachMenuHandlers("input")
end

local function openZoneMenu(zones, onShift, shiftZone)
    zoneMenu.zones = zones or {}
    zoneMenu.onShift = onShift == true
    zoneMenu.shiftZone = tostring(shiftZone or "")
    zoneMenu.scroll = 0
    resetMenuSelections()
    zoneMenu.open = true
    animState = "opening"
    animStart = getTickCount()
    animAlpha = 0
    showCursor(true)
    attachMenuHandlers()
end

local function getSelectedZone()
    if not zoneMenu.selected then
        return nil
    end
    return zoneMenu.zones[zoneMenu.selected]
end

local function openTruckStep()
    zoneMenu.step = "trucks"
    zoneMenu.scroll = 0
    zoneMenu.selectedTruck = nil
    triggerServerEvent("crp_bolsa_basura:requestAvailableTrucks", resourceRoot)
end

local function openInviteStep()
    zoneMenu.step = "invite"
    zoneMenu.scroll = 0
    triggerServerEvent("crp_bolsa_basura:requestNearbyTeammates", resourceRoot, zoneMenu.teamMode)
end

local function startSoloShift()
    local zone = getSelectedZone()
    if zone and zoneMenu.selectedTruck then
        triggerServerEvent("crp_bolsa_basura:startShift", resourceRoot, zone.id, zoneMenu.selectedTruck)
        closeZoneMenu()
    end
end

local function getScrollList()
    if zoneMenu.step == "invite" then
        return zoneMenu.nearbyList
    end
    if zoneMenu.step == "trucks" then
        return zoneMenu.truckList
    end
    return zoneMenu.zones
end

function onZoneMenuKey(button, press)
    if not zoneMenu.open or not press then
        return
    end
    local scrollList = getScrollList()
    local L = getPanelLayout()
    local maxScroll = math.max(0, #scrollList - L.visible)
    if button == "mouse_wheel_up" then
        zoneMenu.scroll = math.max(0, zoneMenu.scroll - 1)
    elseif button == "mouse_wheel_down" then
        zoneMenu.scroll = math.min(maxScroll, zoneMenu.scroll + 1)
    elseif button == "escape" then
        closeZoneMenu()
    end
end

function onZoneMenuClick(button, state)
    if not zoneMenu.open or button ~= "left" or state ~= "down" or animState ~= "open" then
        return
    end

    cancelEvent()
    if zoneMenu.hoverCancel then
        closeZoneMenu()
        return
    end

    if zoneMenu.hoverTruckContinue then
        if zoneMenu.teamMode == "solo" then
            startSoloShift()
        else
            openInviteStep()
        end
        return
    end

    if zoneMenu.hoverAccept then
        if zoneMenu.onShift then
            triggerServerEvent("crp_bolsa_basura:endShift", resourceRoot)
            closeZoneMenu()
            return
        end
        if zoneMenu.step == "routes" and zoneMenu.selected then
            zoneMenu.step = "mode"
            return
        end
        return
    end

    if zoneMenu.step == "mode" then
        if zoneMenu.hoverSolo then
            zoneMenu.teamMode = "solo"
            openTruckStep()
            return
        end
        if zoneMenu.hoverDuo then
            zoneMenu.teamMode = "duo"
            openTruckStep()
            return
        end
        if zoneMenu.hoverTrio then
            zoneMenu.teamMode = "trio"
            openTruckStep()
            return
        end
        return
    end

    if zoneMenu.hoverBack then
        if zoneMenu.step == "invite" then
            if zoneMenu.teamMode == "trio" and zoneMenu.trioAccepted > 0 then
                triggerServerEvent("crp_bolsa_basura:cancelPendingTeam", resourceRoot)
                zoneMenu.trioAccepted = 0
                zoneMenu.trioNames = {}
            end
            zoneMenu.step = "trucks"
        elseif zoneMenu.step == "trucks" then
            zoneMenu.step = "mode"
        elseif zoneMenu.step == "mode" then
            zoneMenu.step = "routes"
        end
        return
    end

    if zoneMenu.step == "invite" and zoneMenu.hoverInvite then
        local entry = zoneMenu.nearbyList[zoneMenu.hoverInvite]
        local zone = getSelectedZone()
        if entry and zone and zoneMenu.selectedTruck then
            triggerServerEvent(
                "crp_bolsa_basura:invitePartner",
                resourceRoot,
                entry.username or entry.name,
                zone.id,
                zoneMenu.teamMode,
                zoneMenu.selectedTruck
            )
        end
        return
    end

    if zoneMenu.step == "trucks" and zoneMenu.hoverItem then
        local truck = zoneMenu.truckList[zoneMenu.hoverItem]
        if truck then
            zoneMenu.selectedTruck = truck.plate
        end
        return
    end

    if zoneMenu.step ~= "routes" then
        return
    end

    if zoneMenu.hoverItem then
        zoneMenu.selected = zoneMenu.hoverItem
        return
    end

    local L = getPanelLayout()
    local maxScroll = math.max(0, #zoneMenu.zones - L.visible)
    if zoneMenu.scroll > maxScroll then
        zoneMenu.scroll = maxScroll
    end

    for i = 1, L.visible do
        local idx = i + zoneMenu.scroll
        if zoneMenu.zones[idx] then
            local ry = L.listY + (i - 1) * ROW_H
            if BolsaUI.cursorInZone(L.listX, ry, L.listW, ROW_H - 6) then
                zoneMenu.selected = idx
                return
            end
        end
    end
end

local function drawRouteRow(L, idx, slot, alpha)
    local zone = zoneMenu.zones[idx]
    if not zone then
        return
    end

    local ry = L.listY + (slot - 1) * ROW_H
    local ih = ROW_H - 6
    local selected = zoneMenu.selected == idx
    local hovered = BolsaUI.cursorInZone(L.listX, ry, L.listW, ih)

    if hovered then
        zoneMenu.hoverItem = idx
    end

    local cardBg = selected and BolsaUI.COL_CARD_SEL or (hovered and BolsaUI.COL_CARD_HOV or BolsaUI.COL_CARD)
    BolsaUI.drawRounded(L.listX, ry, L.listW, ih, 10, BolsaUI.withAlpha(cardBg, alpha))

    local barCol = (selected or hovered) and BolsaUI.COL_RED_HOVER or BolsaUI.COL_RED
    BolsaUI.drawRounded(L.listX, ry, 5, ih, 3, BolsaUI.withAlpha(barCol, alpha))

    local badge = 42
    local badgeY = ry + (ih - badge) / 2
    local badgeCol = (selected or hovered) and BolsaUI.COL_RED_HOVER or BolsaUI.COL_RED_DIM
    BolsaUI.drawRounded(L.listX + 14, badgeY, badge, badge, 8, BolsaUI.withAlpha(badgeCol, alpha))
    BolsaUI.drawText(
        ("~%d"):format(zone.estMinutesDuo or zone.estMinutes or 2),
        L.listX + 14, badgeY, badge, badge,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, alpha),
        fonts.bold, "center", "center"
    )

    local textX = L.listX + 66
    local textW = L.listW - 78
    local payTxt = formatMoney(zone.soloPay or zone.totalPay or 0)
    local teamPayTxt = formatMoney(zone.trioPay or zone.duoPay or 0)

    BolsaUI.drawText(zone.label or zone.id, textX, ry + 10, textW, 22,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, alpha), fonts.bold, "left", "top")
    BolsaUI.drawText(
        ("%d bolsas  |  solo ~%d min  |  duo ~%d min  |  trio ~%d min (%d bolsas)"):format(
            zone.bagCount or 0,
            zone.estMinutes or 2,
            zone.estMinutesDuo or zone.estMinutes or 2,
            zone.estMinutesTrio or zone.estMinutesDuo or 8,
            zone.bagCountTrio or zone.bagCount or 0
        ),
        textX, ry + 28, textW, 18,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT_DIM, alpha),
        fonts.small, "left", "top"
    )
    BolsaUI.drawText(
        ("Solo: ~$%s  |  Duo/Trio c/u: ~$%s"):format(payTxt, teamPayTxt),
        textX, ry + 42, textW, 16,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT_MUTED, alpha),
        fonts.small, "left", "top"
    )
end

local function drawTruckRow(L, idx, slot, alpha)
    local truck = zoneMenu.truckList[idx]
    if not truck then
        return
    end

    local ry = L.listY + (slot - 1) * ROW_H
    local ih = ROW_H - 6
    local selected = zoneMenu.selectedTruck == truck.plate
    local hovered = BolsaUI.cursorInZone(L.listX, ry, L.listW, ih)
    if hovered then
        zoneMenu.hoverItem = idx
    end

    local cardBg = selected and BolsaUI.COL_CARD_SEL or (hovered and BolsaUI.COL_CARD_HOV or BolsaUI.COL_CARD)
    BolsaUI.drawRounded(L.listX, ry, L.listW, ih, 10, BolsaUI.withAlpha(cardBg, alpha))
    BolsaUI.drawRounded(L.listX, ry, 5, ih, 3, BolsaUI.withAlpha(selected and BolsaUI.COL_RED_HOVER or BolsaUI.COL_RED, alpha))
    BolsaUI.drawText(("Matricula: %s"):format(truck.plate or "?"), L.listX + 16, ry + 12, L.listW - 32, 22,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, alpha), fonts.bold, "left", "top")
    local detail = truck.dist and ("Disponible  |  %d m de ti"):format(truck.dist) or "Disponible"
    if truck.recommended then
        detail = detail .. "  |  Recomendado (ultima ruta)"
    end
    BolsaUI.drawText(
        detail,
        L.listX + 16, ry + 34, L.listW - 32, 18,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT_DIM, alpha),
        fonts.small, "left", "top"
    )
end

local function drawInviteRow(L, idx, slot, alpha)
    local entry = zoneMenu.nearbyList[idx]
    if not entry then
        return
    end

    local ry = L.listY + (slot - 1) * ROW_H
    local ih = ROW_H - 6
    BolsaUI.drawRounded(L.listX, ry, L.listW, ih, 10, BolsaUI.withAlpha(BolsaUI.COL_CARD, alpha))
    local distTxt = entry.dist and ("  ·  %d m"):format(entry.dist) or ""
    BolsaUI.drawText((entry.name or "?") .. distTxt, L.listX + 14, ry + 10, L.listW - 130, ih - 12,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, alpha), fonts.bold, "left", "top")

    local btnW, btnH = 96, 28
    local btnX = L.listX + L.listW - btnW - 10
    local btnY = ry + (ih - btnH) / 2
    local hovered = BolsaUI.cursorInZone(btnX, btnY, btnW, btnH)
    if hovered then
        zoneMenu.hoverInvite = idx
    end
    local bg = hovered and BolsaUI.COL_RED_HOVER or BolsaUI.COL_RED_DIM
    BolsaUI.drawRounded(btnX, btnY, btnW, btnH, 8, BolsaUI.withAlpha(bg, alpha))
    BolsaUI.drawText("Invitar", btnX, btnY, btnW, btnH,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, alpha), fonts.bold, "center", "center")
end

function renderZoneMenu()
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
            zoneMenu.open = false
            detachMenuHandlers("render")
            return
        end
    elseif animState == "closed" then
        return
    end

    local a = animAlpha
    zoneMenu.hoverItem = nil
    zoneMenu.hoverAccept = false
    zoneMenu.hoverCancel = false
    zoneMenu.hoverSolo = false
    zoneMenu.hoverDuo = false
    zoneMenu.hoverTrio = false
    zoneMenu.hoverBack = false
    zoneMenu.hoverInvite = nil
    zoneMenu.hoverTruckContinue = false

    local sw, sh = guiGetScreenSize()
    dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, math.floor(150 * a)), true)

    local L = getPanelLayout()
    local px, py = L.px, L.py
    local zone = getSelectedZone()

    BolsaUI.drawRounded(px, py, PANEL_W, PANEL_H, 12, BolsaUI.withAlpha(BolsaUI.COL_PANEL, a))

    BolsaUI.drawText("Trabajo Basurero", px + PAD, py + 20, PANEL_W - PAD * 2, 28,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, a), fonts.title, "left", "top")
    BolsaUI.drawText(NPC_NAME, px + PAD, py + 46, PANEL_W - PAD * 2, 20,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT_DIM, a), fonts.bold, "left", "top")

    local sub = "Selecciona una ruta y pulsa Continuar."
    if zoneMenu.onShift then
        sub = ("Turno activo: %s. Confirma para ver el deposito."):format(
            zoneMenu.shiftZone ~= "" and zoneMenu.shiftZone or "?"
        )
    elseif zoneMenu.step == "mode" and zone then
        sub = ("Ruta: %s. Elige como quieres trabajar." ):format(zone.label or zone.id)
    elseif zoneMenu.step == "trucks" and zone then
        sub = "Selecciona el camion de la empresa. Si tienes playlist, usa el recomendado (ultima ruta)."
    elseif zoneMenu.step == "invite" and zone then
        if zoneMenu.teamMode == "trio" then
            sub = ("Invita recogedores cerca (%d/2 aceptados). Tu conduces con matricula %s."):format(
                zoneMenu.trioAccepted or 0,
                zoneMenu.selectedTruck or "?"
            )
        else
            sub = ("Invita a un basurero cerca (max. %d m). Camion: %s."):format(
                zoneMenu.nearbyRadius or 25,
                zoneMenu.selectedTruck or "?"
            )
        end
    end
    BolsaUI.drawText(sub, px + PAD, py + 68, PANEL_W - PAD * 2, 36,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT_MUTED, a), fonts.body, "left", "top", true)

    BolsaUI.drawRect(px + PAD, py + HEADER_H - 10, PANEL_W - PAD * 2, 1, BolsaUI.withAlpha(tocolor(55, 55, 60, 200), a))

    if zoneMenu.step == "routes" and not zoneMenu.onShift then
        local maxScroll = math.max(0, #zoneMenu.zones - L.visible)
        if zoneMenu.scroll > maxScroll then
            zoneMenu.scroll = maxScroll
        end
        for i = 1, L.visible do
            drawRouteRow(L, i + zoneMenu.scroll, i, a)
        end
    elseif zoneMenu.step == "mode" and zone then
        local cardH = 72
        local gap = 12
        local cardY = L.listY + 8
        local cards = {
            { key = "solo", hover = "hoverSolo", title = "Trabajar solo", body = ("~%d min  |  pago ~$%s"):format(
                zone.estMinutes or 2, formatMoney(zone.soloPay or zone.totalPay or 0)) },
            { key = "duo", hover = "hoverDuo", title = "Duo (conductor + 1)", body = ("~%d min  |  $%s c/u  |  tu conduces"):format(
                zone.estMinutesDuo or zone.estMinutes or 2, formatMoney(zone.duoPay or 0)) },
            { key = "trio", hover = "hoverTrio", title = "Equipo de 3", body = ("~%d min  |  $%s c/u  |  %d bolsas (ruta extendida)"):format(
                zone.estMinutesTrio or zone.estMinutesDuo or 8, formatMoney(zone.trioPay or zone.duoPay or 0), zone.bagCountTrio or zone.bagCount or 0) },
        }
        for i, card in ipairs(cards) do
            local y = cardY + (i - 1) * (cardH + gap)
            zoneMenu[card.hover] = BolsaUI.cursorInZone(L.listX, y, L.listW, cardH)
            BolsaUI.drawRounded(L.listX, y, L.listW, cardH, 10,
                BolsaUI.withAlpha(zoneMenu[card.hover] and BolsaUI.COL_CARD_SEL or BolsaUI.COL_CARD, a))
            BolsaUI.drawText(card.title, L.listX + 16, y + 12, L.listW - 32, 22,
                BolsaUI.withAlpha(BolsaUI.COL_TEXT, a), fonts.bold, "left", "top")
            BolsaUI.drawText(card.body, L.listX + 16, y + 34, L.listW - 32, 30,
                BolsaUI.withAlpha(BolsaUI.COL_TEXT_DIM, a), fonts.small, "left", "top", true)
        end
    elseif zoneMenu.step == "trucks" then
        local maxScroll = math.max(0, #zoneMenu.truckList - L.visible)
        if zoneMenu.scroll > maxScroll then
            zoneMenu.scroll = maxScroll
        end
        if #zoneMenu.truckList == 0 then
            BolsaUI.drawText(
                "No hay camiones de la empresa disponibles. Espera a que liberen uno.",
                L.listX, L.listY + 40, L.listW, 60,
                BolsaUI.withAlpha(BolsaUI.COL_TEXT_DIM, a), fonts.body, "left", "top", true
            )
        else
            for i = 1, L.visible do
                drawTruckRow(L, i + zoneMenu.scroll, i, a)
            end
        end
    elseif zoneMenu.step == "invite" then
        if zoneMenu.teamMode == "trio" and #zoneMenu.trioNames > 0 then
            BolsaUI.drawText(
                ("Aceptados: %s"):format(table.concat(zoneMenu.trioNames, ", ")),
                L.listX, L.listY + 4, L.listW, 20,
                BolsaUI.withAlpha(BolsaUI.COL_TEXT_DIM, a), fonts.small, "left", "top", true
            )
        end
        local maxScroll = math.max(0, #zoneMenu.nearbyList - L.visible)
        if zoneMenu.scroll > maxScroll then
            zoneMenu.scroll = maxScroll
        end
        local listY = L.listY + (zoneMenu.teamMode == "trio" and #zoneMenu.trioNames > 0 and 24 or 0)
        if #zoneMenu.nearbyList == 0 then
            BolsaUI.drawText(
                ("No hay basureros cerca (max. %d m). Pide a tu equipo que se acerque."):format(zoneMenu.nearbyRadius or 25),
                L.listX, listY + 40, L.listW, 60,
                BolsaUI.withAlpha(BolsaUI.COL_TEXT_DIM, a), fonts.body, "left", "top", true
            )
        else
            for i = 1, L.visible do
                local idx = i + zoneMenu.scroll
                local entry = zoneMenu.nearbyList[idx]
                if entry then
                    local ry = listY + (i - 1) * ROW_H
                    local ih = ROW_H - 6
                    BolsaUI.drawRounded(L.listX, ry, L.listW, ih, 10, BolsaUI.withAlpha(BolsaUI.COL_CARD, a))
                    local distTxt = entry.dist and ("  ·  %d m"):format(entry.dist) or ""
                    BolsaUI.drawText((entry.name or "?") .. distTxt, L.listX + 14, ry + 10, L.listW - 130, ih - 12,
                        BolsaUI.withAlpha(BolsaUI.COL_TEXT, a), fonts.bold, "left", "top")
                    local btnW, btnH = 96, 28
                    local btnX = L.listX + L.listW - btnW - 10
                    local btnY = ry + (ih - btnH) / 2
                    local hovered = BolsaUI.cursorInZone(btnX, btnY, btnW, btnH)
                    if hovered then
                        zoneMenu.hoverInvite = idx
                    end
                    local bg = hovered and BolsaUI.COL_RED_HOVER or BolsaUI.COL_RED_DIM
                    BolsaUI.drawRounded(btnX, btnY, btnW, btnH, 8, BolsaUI.withAlpha(bg, a))
                    BolsaUI.drawText("Invitar", btnX, btnY, btnW, btnH,
                        BolsaUI.withAlpha(BolsaUI.COL_TEXT, a), fonts.bold, "center", "center")
                end
            end
        end
    end

    zoneMenu.hoverCancel = BolsaUI.cursorInZone(L.cancelX, L.btnY, L.btnW, BTN_H)

    local showBack = zoneMenu.step == "mode" or zoneMenu.step == "trucks" or zoneMenu.step == "invite"
    local backX = L.acceptX
    if showBack then
        zoneMenu.hoverBack = BolsaUI.cursorInZone(backX, L.btnY, L.btnW, BTN_H)
        local backBg = zoneMenu.hoverBack and BolsaUI.COL_BTN_CANCEL_HOV or BolsaUI.COL_BTN_CANCEL
        BolsaUI.drawRounded(backX, L.btnY, L.btnW, BTN_H, 8, BolsaUI.withAlpha(backBg, a))
        BolsaUI.drawText("Volver", backX, L.btnY, L.btnW, BTN_H,
            BolsaUI.withAlpha(BolsaUI.COL_TEXT, a), fonts.bold, "center", "center")
    else
        local canAccept = zoneMenu.onShift or zoneMenu.selected ~= nil
        zoneMenu.hoverAccept = BolsaUI.cursorInZone(L.acceptX, L.btnY, L.btnW, BTN_H)
        local acceptLabel = zoneMenu.onShift and "Ver deposito" or "Continuar"
        local acceptBg = canAccept
            and (zoneMenu.hoverAccept and BolsaUI.COL_RED_HOVER or BolsaUI.COL_RED_DIM)
            or BolsaUI.COL_BTN_CANCEL
        BolsaUI.drawRounded(L.acceptX, L.btnY, L.btnW, BTN_H, 8, BolsaUI.withAlpha(acceptBg, canAccept and a or a * 0.55))
        BolsaUI.drawText(acceptLabel, L.acceptX, L.btnY, L.btnW, BTN_H,
            BolsaUI.withAlpha(BolsaUI.COL_TEXT, canAccept and a or a * 0.5),
            fonts.bold, "center", "center")
    end

    if zoneMenu.step == "trucks" then
        local truckBtnX = L.cancelX
        local truckBtnY = L.btnY - BTN_H - 10
        local canTruck = zoneMenu.selectedTruck ~= nil
        zoneMenu.hoverTruckContinue = canTruck and BolsaUI.cursorInZone(truckBtnX, truckBtnY, L.btnW, BTN_H)
        local truckBg = canTruck
            and (zoneMenu.hoverTruckContinue and BolsaUI.COL_RED_HOVER or BolsaUI.COL_RED_DIM)
            or BolsaUI.COL_BTN_CANCEL
        BolsaUI.drawRounded(truckBtnX, truckBtnY, L.btnW, BTN_H, 8, BolsaUI.withAlpha(truckBg, canTruck and a or a * 0.55))
        BolsaUI.drawText("Continuar", truckBtnX, truckBtnY, L.btnW, BTN_H,
            BolsaUI.withAlpha(BolsaUI.COL_TEXT, canTruck and a or a * 0.5),
            fonts.bold, "center", "center")
    end

    local cancelBg = zoneMenu.hoverCancel and BolsaUI.COL_BTN_CANCEL_HOV or BolsaUI.COL_BTN_CANCEL
    BolsaUI.drawRounded(L.cancelX, L.btnY, L.btnW, BTN_H, 8, BolsaUI.withAlpha(cancelBg, a))
    BolsaUI.drawText("Cancelar", L.cancelX, L.btnY, L.btnW, BTN_H,
        BolsaUI.withAlpha(BolsaUI.COL_TEXT, a), fonts.bold, "center", "center")
end

addEvent("crp_bolsa_basura:availableTrucks", true)
addEventHandler("crp_bolsa_basura:availableTrucks", resourceRoot, function(list, recommendedPlate)
    zoneMenu.truckList = list or {}
    if zoneMenu.step == "trucks" then
        zoneMenu.scroll = 0
        zoneMenu.selectedTruck = nil
        if recommendedPlate and recommendedPlate ~= "" then
            zoneMenu.selectedTruck = recommendedPlate
        else
            for _, truck in ipairs(zoneMenu.truckList) do
                if truck.recommended then
                    zoneMenu.selectedTruck = truck.plate
                    break
                end
            end
        end
        if not zoneMenu.selectedTruck and zoneMenu.truckList[1] then
            -- sin recomendacion: no auto-seleccionar para que elijan conscientemente
        end
    end
end)

addEvent("crp_bolsa_basura:nearbyTeammates", true)
addEventHandler("crp_bolsa_basura:nearbyTeammates", resourceRoot, function(list, radius, teamMode, accepted)
    zoneMenu.nearbyList = list or {}
    zoneMenu.nearbyRadius = tonumber(radius) or (BASURERO_JOB and BASURERO_JOB.DuoInviteRadius) or 25
    if teamMode then
        zoneMenu.teamMode = tostring(teamMode)
    end
    zoneMenu.trioAccepted = tonumber(accepted) or zoneMenu.trioAccepted or 0
    if zoneMenu.step == "invite" then
        zoneMenu.scroll = 0
    end
end)

addEvent("crp_bolsa_basura:trioPendingUpdate", true)
addEventHandler("crp_bolsa_basura:trioPendingUpdate", resourceRoot, function(payload)
    if not payload then
        zoneMenu.trioAccepted = 0
        zoneMenu.trioNames = {}
        return
    end
    zoneMenu.trioAccepted = tonumber(payload.count) or 0
    zoneMenu.trioNames = payload.names or {}
    if zoneMenu.open and zoneMenu.step == "invite" then
        triggerServerEvent("crp_bolsa_basura:requestNearbyTeammates", resourceRoot, "trio")
    end
end)

addEvent("crp_bolsa_basura:closeZoneMenu", true)
addEventHandler("crp_bolsa_basura:closeZoneMenu", resourceRoot, function()
    closeZoneMenu()
end)

addEvent("crp_bolsa_basura:openZoneMenu", true)
addEventHandler("crp_bolsa_basura:openZoneMenu", resourceRoot, function(zones, onShift, shiftZone)
    openZoneMenu(zones, onShift, shiftZone)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadUiAssets()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    zoneMenu.open = false
    animState = "closed"
    showCursor(false)
    detachMenuHandlers("all")
    unloadUiAssets()
end)

local function isZoneMenuBlockingWorld()
    if type(isDuoInviteBlockingWorld) == "function" and isDuoInviteBlockingWorld() then
        return true
    end
    return zoneMenu.open or animState ~= "closed"
end

local lastNpcClickAt = 0
local NPC_CLICK_MS = tonumber(BASURERO_JOB and BASURERO_JOB.NpcClickCooldownMs) or 1500

addEventHandler("onClientClick", root, function(button, state, _, _, _, _, _, clicked)
    if isZoneMenuBlockingWorld() then
        return
    end
    if button ~= "left" or state ~= "up" or not isElement(clicked) or getElementType(clicked) ~= "ped" then
        return
    end
    if getElementData(clicked, "crp_bolsa_basura:npc") ~= true then
        return
    end
    local px, py, pz = getElementPosition(localPlayer)
    local nx, ny, nz = getElementPosition(clicked)
    if getDistanceBetweenPoints3D(px, py, pz, nx, ny, nz) > 6 then
        return
    end
    local now = getTickCount()
    if now - lastNpcClickAt < NPC_CLICK_MS then
        return
    end
    lastNpcClickAt = now
    triggerServerEvent("crp_bolsa_basura:requestNpc", resourceRoot)
end)

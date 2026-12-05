local sx, sy = guiGetScreenSize()
local cfg = CossiAscUiCfg or {}
local assetsReady = false
local controlsLocked = false

local function scaleFactor()
    return math.min(sx / 1920, sy / 1080, 1.12)
end

local function S(v)
    return math.floor(v * scaleFactor() + 0.5)
end

local function useAssets()
    return assetsReady and CossiAscUi and CossiAscUi.isReady()
end

local function getTex(key)
    return useAssets() and CossiAscUi.getTexture(key) or nil
end

local state = {
    open = false,
    mode = "elevator", -- elevator | owner | call | buy
    data = nil,
    selectedFloor = nil,
    password = "",
    hover = nil,
    scroll = 0,
    nearFloor = nil, -- label del piso donde estás frente al hueco
    buyOffer = nil,
    sellTarget = nil,
    sellPrice = "",
    coOwnerTarget = nil,
    inputFocus = nil, -- password | sellPrice | sellTarget | coOwnerTarget
    listScrollMax = 0,
}

local fonts = {}
local hits = {}
local bellSound = nil
local lastUiActionAt = 0
local UI_ACTION_COOLDOWN_MS = 650

local function loadFonts()
    if not fonts._loaded then
        fonts.title = dxCreateFont("assets/fonts/bold.ttf", S(18), false, "antialiased") or "default-bold"
        fonts.body = dxCreateFont("assets/fonts/medium.ttf", S(14), false, "antialiased") or "default"
        fonts.small = dxCreateFont("assets/fonts/regular.ttf", S(12), false, "antialiased") or "default"
        fonts._loaded = true
    end
end

local function playBell()
    if isElement(bellSound) then
        destroyElement(bellSound)
        bellSound = nil
    end
    bellSound = playSound("assets/sound/campana.mp3", false)
    if isElement(bellSound) then
        setSoundVolume(bellSound, 0.85)
    end
end

local function lockPlayerControls()
    if controlsLocked then
        return
    end
    toggleAllControls(false, true, false)
    controlsLocked = true
end

local function unlockPlayerControls()
    if not controlsLocked then
        return
    end
    toggleAllControls(true, true, false)
    controlsLocked = false
end

local function destroyUi()
    state.open = false
    state.password = ""
    state.selectedFloor = nil
    state.inputFocus = nil
    state.hover = nil
    unlockPlayerControls()
    showCursor(false)
    guiSetInputEnabled(false)
    guiSetInputMode("allow_binds")
end

local function openUi(mode, data)
    loadFonts()
    state.open = true
    state.mode = mode or "elevator"
    state.data = data
    state.password = ""
    state.selectedFloor = (data and data.currentFloor) or state.nearFloor or nil
    state.scroll = 0
    state.sellPrice = tostring((AptosCfg and AptosCfg.defaultSalePrice) or 250000)
    state.sellTarget = nil
    state.coOwnerTarget = nil
    state.inputFocus = nil
    if (mode or "elevator") == "owner" then
        state.scroll = 0
    end
    lockPlayerControls()
    showCursor(true)
    guiSetInputEnabled(true)
    guiSetInputMode("no_binds")
end

local function panelLayout(baseW, baseH)
    local scale = scaleFactor()
    local w = math.floor((baseW or cfg.panelW or 580) * scale + 0.5)
    local h = math.floor((baseH or cfg.panelH or 760) * scale + 0.5)
    w = math.min(w, math.floor(sx * 0.92))
    h = math.min(h, math.floor(sy * 0.9))
    w = math.max(460, w)
    h = math.max(520, h)

    local x = math.floor((sx - w) / 2)
    local y = math.floor((sy - h) / 2)
    local pad = math.max(16, math.floor((cfg.pad or 28) * scale + 0.5))
    local headerH = math.max(52, math.floor((cfg.headerH or 76) * scale + 0.5))
    local innerW = w - pad * 2
    local inputH = math.max(40, math.floor((cfg.inputH or 56) * scale + 0.5))
    local btnH = math.max(36, math.floor((cfg.btnH or 44) * scale + 0.5))
    local btnGap = math.max(8, math.floor((cfg.btnGap or 12) * scale + 0.5))
    local rowH = math.max(38, math.floor((cfg.rowH or 48) * scale + 0.5))
    local gap = math.max(8, math.floor(h * 0.014))

    return {
        x = x, y = y, w = w, h = h,
        pad = pad, headerH = headerH, innerW = innerW,
        inputH = inputH, btnH = btnH, btnGap = btnGap,
        rowH = rowH, gap = gap,
    }
end

local function drawOverlay()
    dxDrawRectangle(0, 0, sx, sy, tocolor(0, 0, 0, 175), true)
end

local function drawTex(texKey, x, y, w, h, color)
    local tex = getTex(texKey)
    if isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color or tocolor(255, 255, 255, 255), true)
        return true
    end
    dxDrawRectangle(x, y, w, h, color or tocolor(14, 18, 26, 235), true)
    return false
end

local function drawPanelChrome(x, y, w, h, L, title, subtitle, panelKey)
    local frameKey = panelKey or "panel"
    if not drawTex(frameKey, x, y, w, h) then
        dxDrawRectangle(x, y, w, h, tocolor(14, 16, 22, 245), true)
    end
    if not drawTex("header", x, y, w, L.headerH) then
        dxDrawRectangle(x, y, w, L.headerH, tocolor(196, 30, 36, 255), true)
    end
    dxDrawText(title, x + L.pad, y, x + w - L.pad, y + L.headerH,
        tocolor(245, 245, 248, 255), 1.05, fonts.title, "left", "center", false, false, true)
    local contentY = y + L.headerH + L.gap
    if subtitle then
        dxDrawText(subtitle, x + L.pad, contentY, x + w - L.pad, contentY + S(20),
            tocolor(148, 163, 184, 255), 1, fonts.small, "left", "top", true, true, true)
        contentY = contentY + S(24)
    end
    return contentY
end

local function addHit(id, x, y, w, h, meta)
    hits[#hits + 1] = { id = id, x = x, y = y, w = w, h = h, meta = meta }
end

local function hitTest(cx, cy)
    for i = #hits, 1, -1 do
        local h = hits[i]
        if cx >= h.x and cx <= h.x + h.w and cy >= h.y and cy <= h.y + h.h then
            return h
        end
    end
    return nil
end

local function isHover(id)
    return state.hover == id or state.hover == (id .. ":")
end

local function drawFallbackBtn(hoverId, x, y, w, h, label, primary, hitId, meta)
    local hot = isHover(hoverId)
    local bg = primary
        and (hot and { 214, 40, 40, 240 } or { 180, 28, 28, 230 })
        or (hot and { 45, 48, 58, 240 } or { 28, 30, 38, 230 })
    dxDrawRectangle(x, y, w, h, tocolor(bg[1], bg[2], bg[3], bg[4]), true)
    dxDrawText(label, x, y, x + w, y + h, tocolor(241, 245, 249, 255), 1, fonts.body or "default-bold", "center", "center", false, false, true)
    addHit(hitId or hoverId, x, y, w, h, meta)
end

local function drawBtn(hoverId, x, y, w, h, label, primary, hitId, meta)
    local hot = isHover(hoverId)
    local texKey = primary and (hot and "btnPrimaryHot" or "btnPrimary") or (hot and "btnSecondaryHot" or "btnSecondary")
    if not drawTex(texKey, x, y, w, h) then
        drawFallbackBtn(hoverId, x, y, w, h, label, primary, hitId, meta)
        return
    end
    dxDrawText(label, x, y, x + w, y + h, tocolor(241, 245, 249, 255), 1, fonts.body, "center", "center", false, false, true)
    addHit(hitId or hoverId, x, y, w, h, meta)
end

local function panelRect()
    local L = panelLayout(cfg.panelW, cfg.panelH)
    return L.x, L.y, L.w, L.h, L
end

local function drawPasswordField(x, y, fieldW, inputH)
    fieldW = fieldW or S(420)
    inputH = inputH or S(48)
    dxDrawText("Contraseña del apartamento", x, y, x + fieldW, y + S(20), tocolor(148, 163, 184, 255), 1, fonts.small, "left", "top", false, false, true)
    local iy = y + S(22)
    local inputKey = state.inputFocus == "password" and "inputFocus" or "input"
    drawTex(inputKey, x, iy, fieldW, inputH)
    local mask = string.rep("•", #state.password)
    if state.inputFocus == "password" then
        mask = mask .. (math.floor(getTickCount() / 500) % 2 == 0 and "|" or "")
    end
    dxDrawText(mask ~= "" and mask or "Escribe la clave...", x + S(14), iy, x + fieldW - S(14), iy + inputH, tocolor(226, 232, 240, 255), 1, fonts.body, "left", "center", true, false, true)
    addHit("password_input", x, iy, fieldW, inputH)
end

local function drawCallPanel()
    local L = panelLayout(cfg.modalW or 520, cfg.modalH or 460)
    local x, y, w, h = L.x, L.y, L.w, L.h
    local pad, btnH, btnGap = L.pad, L.btnH, L.btnGap
    local floor = state.selectedFloor or state.nearFloor or (state.data and state.data.currentFloor) or "?"

    local contentY = drawPanelChrome(x, y, w, h, L,
        "LLAMAR ASCENSOR",
        AptosShared.displayFloor(floor) .. " — Abre puertas o llama el ascensor con tu clave.",
        "modal")

    local fieldW = L.innerW
    drawPasswordField(x + pad, contentY, fieldW, L.inputH)

    local btnW = math.floor((fieldW - btnGap) / 2)
    local row1 = contentY + L.inputH + L.gap * 2 + S(22)
    local row2 = row1 + btnH + btnGap

    drawBtn("open_doors", x + pad, row1, btnW, btnH, "Abrir puertas", true, "open_doors")
    drawBtn("goto_floors", x + pad + btnW + btnGap, row1, btnW, btnH, "Otro piso", false, "goto_floors")
    drawBtn("call_here", x + pad, row2, btnW, btnH, "Llamar aquí", true, "call_here")
    drawBtn("close", x + pad + btnW + btnGap, row2, btnW, btnH, "Cerrar", false, "close")

    dxDrawText("Si el ascensor va de paso, te encola y te recoge.", x + pad, y + h - pad - S(22), x + w - pad, y + h - pad, tocolor(100, 116, 139, 255), 1, fonts.small, "center", "center", true, false, true)
end

local function drawElevatorPanel()
    local x, y, w, h, L = panelRect()
    local pad, btnH, btnGap = L.pad, L.btnH, L.btnGap
    local contentY = drawPanelChrome(x, y, w, h, L,
        "EDIFICIO CARTIER",
        "Elige piso. Clave solo si el depto la pide para abrir puertas.")

    local footerTop = y + h - pad - btnH - L.gap - L.inputH - S(32)
    local startX, startY = x + pad, contentY
    local gap = math.max(6, math.floor(L.gap * 0.75))
    local cols = 5
    local floors = (state.data and state.data.floors) or AptosShared.getFloorOrder()
    local rows = math.ceil(#floors / cols)
    local availH = footerTop - startY - gap
    local bw = math.floor((L.innerW - gap * (cols - 1)) / cols)
    local bh = math.max(S(32), math.floor((availH - gap * (rows - 1)) / rows))

    for i, floor in ipairs(floors) do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local bx = startX + col * (bw + gap)
        local by = startY + row * (bh + gap)
        if by + bh <= footerTop then
            local hot = state.selectedFloor == floor or state.hover == ("floor:" .. tostring(floor))
            local texKey = hot and "btnFloorHot" or "btnFloor"
            if not drawTex(texKey, bx, by, bw, bh) then
                local bg = hot and { 214, 40, 40, 235 } or { 26, 30, 38, 235 }
                dxDrawRectangle(bx, by, bw, bh, tocolor(bg[1], bg[2], bg[3], bg[4]), true)
            end
            dxDrawText(AptosShared.displayFloor(floor), bx, by, bx + bw, by + bh, tocolor(241, 245, 249, 255), 1, fonts.small, "center", "center", false, false, true)
            addHit("floor", bx, by, bw, bh, floor)
        end
    end

    local passLabelY = footerTop + L.gap
    dxDrawText("Contraseña (si aplica)", x + pad, passLabelY, x + w - pad, passLabelY + S(16), tocolor(148, 163, 184, 255), 1, fonts.small, "left", "top", false, false, true)
    local passY = passLabelY + S(18)
    local inputKey = state.inputFocus == "password" and "inputFocus" or "input"
    drawTex(inputKey, x + pad, passY, L.innerW, L.inputH)
    local mask = string.rep("•", #state.password)
    if state.inputFocus == "password" then
        mask = mask .. (math.floor(getTickCount() / 500) % 2 == 0 and "|" or "")
    end
    dxDrawText(mask ~= "" and mask or "Escribe la clave...", x + pad + S(12), passY, x + pad + L.innerW - S(8), passY + L.inputH, tocolor(226, 232, 240, 255), 1, fonts.body, "left", "center", true, false, true)
    addHit("password_input", x + pad, passY, L.innerW, L.inputH)

    local btnY = y + h - pad - btnH
    local confirmW = math.floor(L.innerW * 0.58)
    local closeW = L.innerW - confirmW - btnGap
    drawBtn("confirm_trip", x + pad, btnY, confirmW, btnH, "Confirmar viaje", true, "confirm_trip")
    drawBtn("close", x + pad + confirmW + btnGap, btnY, closeW, btnH, "Cerrar", false, "close")
end

local function textWidth(text, scale, font)
    if dxGetTextWidth then
        return dxGetTextWidth(text, scale or 1, font or "default")
    end
    return #tostring(text) * S(7)
end

local function drawOwnerPanel()
    local x, y, w, h, L = panelRect()
    local pad, btnH, btnGap, rowH = L.pad, L.btnH, L.btnGap, L.rowH
    local data = state.data or {}
    local ownerLine = "Dueño: " .. (data.buildingOwnerName or "Libre")
    local managers = data.buildingManagers or {}
    if #managers > 0 then
        local names = {}
        for _, m in ipairs(managers) do
            names[#names + 1] = m.name
        end
        ownerLine = ownerLine .. "  ·  Co-dueños: " .. table.concat(names, ", ")
    end
    local contentY = drawPanelChrome(x, y, w, h, L, "PANEL · EDIFICIO CARTIER", ownerLine)
    local infoY = contentY

    if not data.buildingOwnerID or data.buildingOwnerID <= 0 then
        drawBtn("claim", x + pad, infoY + S(8), math.min(L.innerW, S(300)), btnH, "Reclamar edificio", true, "claim")
    elseif data.isBuildingOwner then
        local extraH = 0
        if data.isPrimaryBuildingOwner then
            dxDrawText("Agregar co-dueño (debe estar en línea)", x + pad, infoY + S(2), x + w - pad, infoY + S(18), tocolor(148, 163, 184, 255), 1, fonts.small, "left", "top", false, false, true)
            local coY = infoY + S(20)
            local coInputW = math.floor(L.innerW * 0.55)
            local coKey = state.inputFocus == "coOwnerTarget" and "inputFocus" or "input"
            drawTex(coKey, x + pad, coY, coInputW, L.inputH - S(6))
            local coShow = tostring(state.coOwnerTarget or "")
            if state.inputFocus == "coOwnerTarget" then
                coShow = coShow .. (math.floor(getTickCount() / 500) % 2 == 0 and "|" or "")
            end
            dxDrawText(coShow ~= "" and coShow or "ID o nombre", x + pad + S(10), coY, x + pad + coInputW - S(8), coY + L.inputH - S(6), tocolor(226, 232, 240, 255), 1, fonts.body, "left", "center", true, false, true)
            addHit("co_owner_target", x + pad, coY, coInputW, L.inputH - S(6))
            local coBtnW = L.innerW - coInputW - btnGap
            drawBtn("add_coowner", x + pad + coInputW + btnGap, coY, coBtnW, L.inputH - S(6), "Agregar", true, "add_coowner")
            extraH = S(20) + L.inputH + S(4)
            if #managers > 0 then
                local mx = x + pad
                local my = coY + L.inputH - S(2)
                dxDrawText("Clic para quitar co-dueño:", x + pad, my, x + w - pad, my + S(14), tocolor(100, 116, 139, 255), 1, fonts.small, "left", "top", false, false, true)
                my = my + S(16)
                for _, m in ipairs(managers) do
                    local chip = m.name .. "  ×"
                    local cw = textWidth(chip, 1, fonts.small) + S(16)
                    dxDrawRectangle(mx, my, cw, S(22), tocolor(30, 34, 44, 220), true)
                    dxDrawText(chip, mx, my, mx + cw, my + S(22), tocolor(248, 113, 113, 255), 1, fonts.small, "center", "center", false, false, true)
                    addHit("remove_coowner", mx, my, cw, S(22), m.id)
                    mx = mx + cw + S(6)
                end
                extraH = extraH + S(40)
            end
        end

        dxDrawText("Selecciona un piso libre, ID/nombre del jugador y vende. Rueda = scroll.", x + pad, infoY + extraH + S(2), x + w - pad, infoY + extraH + S(20), tocolor(148, 163, 184, 255), 1, fonts.small, "left", "top", true, true, true)

        local formH = L.inputH + btnH + L.gap * 3 + S(36)
        local footerTop = y + h - pad - formH
        local listTop = infoY + extraH + S(26)
        local rowGap = math.max(4, math.floor(L.gap * 0.6))
        local listH = footerTop - listTop
        local visible = math.max(4, math.floor(listH / (rowH + rowGap)))
        state.listVisibleRows = visible
        local list = data.apartments or {}
        local maxScroll = math.max(0, #list - visible)
        state.listScrollMax = maxScroll
        state.scroll = math.max(0, math.min(state.scroll, maxScroll))

        local listW = L.innerW - S(10)
        addHit("apt_list_zone", x + pad, listTop, listW, listH)

        for i = 1, visible do
            local idx = i + state.scroll
            local apt = list[idx]
            if apt then
                local ry = listTop + (i - 1) * (rowH + rowGap)
                if ry + rowH <= footerTop then
                    drawTex("row", x + pad, ry, listW, rowH)
                    local status = apt.ownerID > 0 and ("Inquilino: " .. apt.ownerName) or "LIBRE"
                    local priceTxt = "$" .. tostring(apt.price)
                    dxDrawText(apt.label, x + pad + S(12), ry, x + S(200), ry + rowH, tocolor(241, 245, 249, 255), 1, fonts.body, "left", "center", false, false, true)
                    dxDrawText(status, x + S(200), ry, x + w - S(170), ry + rowH, tocolor(148, 163, 184, 255), 1, fonts.small, "left", "center", true, false, true)
                    dxDrawText(priceTxt, x + w - S(160), ry, x + pad + listW - S(8), ry + rowH, tocolor(110, 231, 183, 255), 1, fonts.small, "right", "center", false, false, true)
                    addHit("apt_row", x + pad, ry, listW, rowH, apt.floor)
                    if state.selectedFloor == apt.floor then
                        dxDrawRectangle(x + pad, ry, S(4), rowH, tocolor(196, 30, 36, 255), true)
                    end
                end
            end
        end

        if maxScroll > 0 then
            local trackX = x + pad + listW + S(2)
            local trackW = S(4)
            dxDrawRectangle(trackX, listTop, trackW, listH, tocolor(30, 34, 44, 200), true)
            local thumbH = math.max(S(18), math.floor(listH * (visible / #list)))
            local thumbY = listTop + (listH - thumbH) * (state.scroll / maxScroll)
            dxDrawRectangle(trackX, thumbY, trackW, thumbH, tocolor(196, 30, 36, 220), true)
            dxDrawText((state.scroll + 1) .. "-" .. math.min(#list, state.scroll + visible) .. " / " .. #list,
                x + pad, footerTop - S(16), x + pad + listW, footerTop, tocolor(100, 116, 139, 255), 1, fonts.small, "right", "bottom", false, false, true)
            addHit("scroll_up", trackX - S(2), listTop, trackW + S(4), S(16))
            addHit("scroll_down", trackX - S(2), listTop + listH - S(16), trackW + S(4), S(16))
        end

        local fy = footerTop + L.gap
        dxDrawText("ID / nombre", x + pad, fy, x + S(260), fy + S(14), tocolor(148, 163, 184, 255), 1, fonts.small, "left", "top", false, false, true)
        local targetKey = state.inputFocus == "sellTarget" and "inputFocus" or "input"
        drawTex(targetKey, x + pad, fy + S(16), S(200), L.inputH)
        local tShow = tostring(state.sellTarget or "")
        if state.inputFocus == "sellTarget" then
            tShow = tShow .. (math.floor(getTickCount() / 500) % 2 == 0 and "|" or "")
        end
        dxDrawText(tShow ~= "" and tShow or "Ej: 12", x + pad + S(10), fy + S(16), x + pad + S(190), fy + S(16) + L.inputH, tocolor(226, 232, 240, 255), 1, fonts.body, "left", "center", true, false, true)
        addHit("sell_target", x + pad, fy + S(16), S(200), L.inputH)

        dxDrawText("Precio", x + pad + S(220), fy, x + pad + S(400), fy + S(14), tocolor(148, 163, 184, 255), 1, fonts.small, "left", "top", false, false, true)
        local priceKey = state.inputFocus == "sellPrice" and "inputFocus" or "input"
        drawTex(priceKey, x + pad + S(220), fy + S(16), S(160), L.inputH)
        local pShow = tostring(state.sellPrice or "")
        if state.inputFocus == "sellPrice" then
            pShow = pShow .. (math.floor(getTickCount() / 500) % 2 == 0 and "|" or "")
        end
        dxDrawText(pShow, x + pad + S(230), fy + S(16), x + pad + S(370), fy + S(16) + L.inputH, tocolor(226, 232, 240, 255), 1, fonts.body, "left", "center", true, false, true)
        addHit("sell_price", x + pad + S(220), fy + S(16), S(160), L.inputH)

        local btnY = y + h - pad - btnH
        local sellW = math.floor(L.innerW * 0.5)
        drawBtn("sell", x + pad, btnY, sellW, btnH, "Vender depto", true, "sell")

        if state.selectedFloor then
            dxDrawText("Clic derecho en fila = recuperar", x + pad + sellW + btnGap, btnY, x + w - pad - S(150) - btnGap, btnY + btnH, tocolor(251, 191, 36, 220), 1, fonts.small, "left", "center", true, false, true)
        end
    else
        dxDrawText("Solo el dueño del edificio gestiona ventas aquí.\nSi tienes depto: /" .. (AptosCfg.passwordCommand or "aptoclave") .. " [piso] [clave]", x + pad, infoY + S(40), x + w - pad, infoY + S(140), tocolor(148, 163, 184, 255), 1, fonts.body, "left", "top", true, true, true)
    end

    local closeW = math.min(S(150), math.floor(L.innerW * 0.28))
    drawBtn("close", x + w - pad - closeW, y + h - pad - btnH, closeW, btnH, "Cerrar", false, "close")
end

local function drawBuyModal()
    local offer = state.buyOffer
    if not offer then
        return
    end
    local L = panelLayout(cfg.buyW or 500, cfg.buyH or 340)
    local x, y, w, h = L.x, L.y, L.w, L.h
    local pad, btnH, btnGap = L.pad, L.btnH, L.btnGap
    local contentY = drawPanelChrome(x, y, w, h, L, "OFERTA DE APARTAMENTO", offer.buildingName or "Edificio", "buyModal")
    dxDrawText((offer.label or "") .. "  ·  $" .. tostring(offer.price or 0), x + pad, contentY, x + w - pad, contentY + S(28), tocolor(241, 245, 249, 255), 1, fonts.body, "center", "top", false, false, true)
    dxDrawText("Vendedor: " .. tostring(offer.sellerName or ""), x + pad, contentY + S(34), x + w - pad, contentY + S(58), tocolor(226, 232, 240, 255), 1, fonts.small, "center", "top", false, false, true)

    local btnY = y + h - pad - btnH
    local btnW = math.floor((L.innerW - btnGap) / 2)
    drawBtn("buy_yes", x + pad, btnY, btnW, btnH, "Comprar", true, "buy_yes")
    drawBtn("buy_no", x + pad + btnW + btnGap, btnY, btnW, btnH, "Rechazar", false, "buy_no")
end

local function drawNearFloorHint(floorLabel)
    loadFonts()
    local keyChar = string.upper(tostring(AptosCfg.openKey or "e"))
    local action = "Llamar ascensor  ·  Abrir puertas"
    local padX = S(12)
    local gap = S(10)
    local barH = S(48)
    local keyW, keyH = S(38), S(34)
    local floorZoneW = math.max(S(104), textWidth(floorLabel, 1, fonts.small) + S(16))
    local actionW = textWidth(action, 1, fonts.body) + S(8)
    local barW = math.min(S(580), math.max(S(500), padX + keyW + gap + actionW + S(20) + floorZoneW + padX))
    local x = math.floor((sx - barW) / 2)
    local y = sy - S(118)

    if not drawTex("hintBar", x, y, barW, barH) then
        dxDrawRectangle(x + S(2), y + S(3), barW, barH, tocolor(0, 0, 0, 110), true)
        dxDrawRectangle(x, y, barW, barH, tocolor(14, 16, 22, 238), true)
    end

    local ky = y + math.floor((barH - keyH) / 2)
    local kx = x + padX
    if not drawTex("hintKey", kx, ky, keyW, keyH) then
        dxDrawRectangle(kx, ky, keyW, keyH, tocolor(214, 40, 40, 240), true)
    end
    dxDrawText(keyChar, kx, ky, kx + keyW, ky + keyH, tocolor(255, 255, 255, 255), 1, fonts.title, "center", "center", false, false, true)

    local ax = kx + keyW + gap
    local floorX = x + barW - padX - floorZoneW
    local sepX = floorX - S(10)
    dxDrawText(action, ax, y, sepX, y + barH, tocolor(226, 232, 240, 255), 1, fonts.body, "left", "center", false, false, true)
    dxDrawRectangle(sepX, y + S(10), S(1), barH - S(20), tocolor(63, 70, 84, 140), true)
    dxDrawText(floorLabel, floorX, y, x + barW - padX, y + barH, tocolor(248, 113, 113, 255), 1, fonts.small, "right", "center", false, false, true)
end

local function onRender()
    if not state.open and not state.buyOffer then
        if state.nearFloor then
            drawNearFloorHint(AptosShared.displayFloor(state.nearFloor))
        end
        return
    end
    hits = {}
    drawOverlay()
    if state.buyOffer and not state.open then
        drawBuyModal()
        return
    end
    if state.mode == "owner" then
        drawOwnerPanel()
    elseif state.mode == "call" then
        drawCallPanel()
    else
        drawElevatorPanel()
    end
    if state.buyOffer then
        drawBuyModal()
    end
end

local function resolveTargetPlayer(query)
    query = tostring(query or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if query == "" then
        return nil
    end
    local asId = tonumber(query)
    if asId then
        for _, p in ipairs(getElementsByType("player")) do
            if getElementData(p, "playerid") == asId or getElementData(p, "id") == asId then
                return p
            end
        end
        -- fallback: slot id sometimes matches
        for _, p in ipairs(getElementsByType("player")) do
            if getPlayerID and getPlayerID(p) == asId then
                return p
            end
        end
    end
    for _, p in ipairs(getElementsByType("player")) do
        local name = getPlayerName(p):gsub("_", " "):lower()
        if name:find(query, 1, true) then
            return p
        end
    end
    return nil
end

local function onClick(btn, press)
    if not press then
        return
    end
    if btn ~= "left" and btn ~= "right" then
        return
    end
    if not state.open and not state.buyOffer then
        return
    end

    local now = getTickCount()
    if now - lastUiActionAt < UI_ACTION_COOLDOWN_MS then
        return
    end

    local cx, cy = getCursorPosition()
    if not cx then
        return
    end
    cx, cy = cx * sx, cy * sy
    local hit = hitTest(cx, cy)
    if not hit then
        state.inputFocus = nil
        return
    end

    -- Acciones que pegan al servidor: un solo disparo
    local serverAction = hit.id == "confirm_trip"
        or hit.id == "open_doors"
        or hit.id == "call_here"
        or hit.id == "claim"
        or hit.id == "sell"
        or hit.id == "add_coowner"
        or hit.id == "remove_coowner"
        or hit.id == "buy_yes"
        or hit.id == "buy_no"
        or (hit.id == "apt_row" and btn == "right")

    if serverAction then
        lastUiActionAt = now
    end

    if hit.id == "close" then
        destroyUi()
        return
    end
    if hit.id == "buy_yes" then
        triggerServerEvent("crp_isla_cossi_aptos:acceptBuy", localPlayer, true)
        state.buyOffer = nil
        return
    end
    if hit.id == "buy_no" then
        triggerServerEvent("crp_isla_cossi_aptos:acceptBuy", localPlayer, false)
        state.buyOffer = nil
        return
    end
    if hit.id == "floor" then
        state.selectedFloor = hit.meta
        return
    end
    if hit.id == "password_input" then
        state.inputFocus = "password"
        return
    end
    if hit.id == "confirm_trip" then
        if not state.selectedFloor then
            outputChatBox("Selecciona un piso.", 255, 200, 80)
            return
        end
        triggerServerEvent("crp_isla_cossi_aptos:requestTrip", localPlayer, state.selectedFloor, state.password)
        return
    end
    if hit.id == "open_doors" then
        local floor = state.selectedFloor or state.nearFloor
        if not floor then
            outputChatBox("No se detectó el piso.", 255, 200, 80)
            return
        end
        triggerServerEvent("crp_isla_cossi_aptos:openDoorsHere", localPlayer, floor, state.password)
        return
    end
    if hit.id == "call_here" then
        local floor = state.selectedFloor or state.nearFloor
        if not floor then
            outputChatBox("No se detectó el piso.", 255, 200, 80)
            return
        end
        triggerServerEvent("crp_isla_cossi_aptos:requestTrip", localPlayer, floor, state.password)
        return
    end
    if hit.id == "goto_floors" then
        if state.data and state.data.onCab then
            state.mode = "elevator"
        else
            outputChatBox("Entra a la cabina para elegir otro piso.", 255, 200, 80)
        end
        return
    end
    if hit.id == "claim" then
        triggerServerEvent("crp_isla_cossi_aptos:claimBuilding", localPlayer)
        return
    end
    if hit.id == "apt_row" then
        state.selectedFloor = hit.meta
        if btn == "right" then
            triggerServerEvent("crp_isla_cossi_aptos:reclaimApartment", localPlayer, hit.meta)
        end
        return
    end
    if hit.id == "sell_target" then
        state.inputFocus = "sellTarget"
        return
    end
    if hit.id == "co_owner_target" then
        state.inputFocus = "coOwnerTarget"
        return
    end
    if hit.id == "add_coowner" then
        triggerServerEvent("crp_isla_cossi_aptos:addBuildingManager", localPlayer, tostring(state.coOwnerTarget or ""))
        return
    end
    if hit.id == "remove_coowner" and btn == "left" then
        triggerServerEvent("crp_isla_cossi_aptos:removeBuildingManager", localPlayer, hit.meta)
        return
    end
    if hit.id == "scroll_up" then
        state.scroll = math.max(0, state.scroll - 1)
        return
    end
    if hit.id == "scroll_down" then
        state.scroll = math.min(state.listScrollMax or 0, state.scroll + 1)
        return
    end
    if hit.id == "apt_list_zone" and btn == "left" then
        state.inputFocus = nil
        return
    end
    if hit.id == "sell_price" then
        state.inputFocus = "sellPrice"
        return
    end
    if hit.id == "sell" then
        if not state.selectedFloor then
            outputChatBox("Selecciona un piso libre.", 255, 200, 80)
            return
        end
        triggerServerEvent("crp_isla_cossi_aptos:sellApartment", localPlayer, state.selectedFloor, tostring(state.sellTarget or ""), tonumber(state.sellPrice) or 0)
        return
    end
end

local function onKey(key, press)
    if not press then
        return
    end
    if key == (AptosCfg.openKey or "e") and state.nearFloor and not state.open and not isChatBoxInputActive() then
        -- El servidor decide call vs elevator según si estás en la cabina
        triggerServerEvent("crp_isla_cossi_aptos:requestPanel", localPlayer, "auto", state.nearFloor)
        return
    end
    if key == "escape" and (state.open or state.buyOffer) then
        destroyUi()
        state.buyOffer = nil
        cancelEvent()
        return
    end
    if not state.open then
        return
    end
    if state.mode == "owner" and (key == "mouse_wheel_up" or key == "mouse_wheel_down") then
        local delta = key == "mouse_wheel_up" and -1 or 1
        state.scroll = math.max(0, math.min(state.listScrollMax or 0, state.scroll + delta))
        cancelEvent()
        return
    end
    if key == "backspace" and state.inputFocus then
        if state.inputFocus == "password" then
            state.password = state.password:sub(1, -2)
        elseif state.inputFocus == "sellTarget" then
            state.sellTarget = tostring(state.sellTarget or ""):sub(1, -2)
        elseif state.inputFocus == "sellPrice" then
            state.sellPrice = tostring(state.sellPrice or ""):sub(1, -2)
        elseif state.inputFocus == "coOwnerTarget" then
            state.coOwnerTarget = tostring(state.coOwnerTarget or ""):sub(1, -2)
        end
        cancelEvent()
    end
end

local function onCharacter(ch)
    if not state.open or not state.inputFocus then
        return
    end
    if state.inputFocus == "password" then
        if #state.password < (AptosCfg.maxPasswordLen or 24) then
            state.password = state.password .. ch
        end
        cancelEvent()
    elseif state.inputFocus == "sellTarget" then
        state.sellTarget = tostring(state.sellTarget or "") .. ch
        cancelEvent()
    elseif state.inputFocus == "sellPrice" then
        if ch:match("%d") then
            state.sellPrice = tostring(state.sellPrice or "") .. ch
        end
        cancelEvent()
    elseif state.inputFocus == "coOwnerTarget" then
        state.coOwnerTarget = tostring(state.coOwnerTarget or "") .. ch
        cancelEvent()
    end
end

addEvent("crp_isla_cossi_aptos:openPanel", true)
addEventHandler("crp_isla_cossi_aptos:openPanel", root, function(mode, data)
    openUi(mode, data)
end)

addEvent("crp_isla_cossi_aptos:buyOffer", true)
addEventHandler("crp_isla_cossi_aptos:buyOffer", root, function(offer)
    state.buyOffer = offer
    showCursor(true)
end)

addEvent("crp_isla_cossi_aptos:tripResult", true)
addEventHandler("crp_isla_cossi_aptos:tripResult", root, function(ok)
    if ok then
        destroyUi()
    end
end)

addEvent("crp_isla_cossi_aptos:doorResult", true)
addEventHandler("crp_isla_cossi_aptos:doorResult", root, function(ok)
    if ok then
        playBell()
        destroyUi()
    end
end)

addEvent("crp_isla_cossi_aptos:playBell", true)
addEventHandler("crp_isla_cossi_aptos:playBell", root, function()
    playBell()
end)

local function setupFloorColshapes()
    local floors = AptosCfg.floors or {}
    local radius = tonumber(AptosCfg.shaftRadius) or 4.5
    local int = tonumber(AptosCfg.interior) or 0
    local dim = tonumber(AptosCfg.dimension) or 0
    local df = AptosCfg.doorFront or { midX = 0.3, midY = -0.74, push = 1.6 }
    local mx, my = tonumber(df.midX) or 0.3, tonumber(df.midY) or -0.74
    local push = tonumber(df.push) or 1.6
    local len = math.sqrt(mx * mx + my * my)
    if len < 0.01 then
        len = 1
    end
    local ox = mx + (mx / len) * push
    local oy = my + (my / len) * push

    for label, pos in pairs(floors) do
        local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)
        if x and y and z then
            -- Centro frente a las puertas (lado pasillo), no detrás del hueco
            local col = createColSphere(x + ox, y + oy, z + 0.5, radius)
            if isElement(col) then
                setElementInterior(col, int)
                setElementDimension(col, dim)
                setElementData(col, "isla_cossi:floor", tostring(label), false)
                addEventHandler("onClientColShapeHit", col, function(el, matchingDim)
                    if el == localPlayer and matchingDim then
                        state.nearFloor = tostring(label)
                    end
                end)
                addEventHandler("onClientColShapeLeave", col, function(el)
                    if el == localPlayer and state.nearFloor == tostring(label) then
                        state.nearFloor = nil
                    end
                end)
            end
        end
    end
end

-- Fallback por distancia: si el colshape falla, igual detecta el piso
local function updateNearFloorByDistance()
    if state.open then
        return
    end
    local px, py, pz = getElementPosition(localPlayer)
    local bestLabel, bestDist
    local radius = (tonumber(AptosCfg.shaftRadius) or 4.5) + 1.5
    local zTol = tonumber(AptosCfg.floorZTolerance) or 4.0
    local df = AptosCfg.doorFront or { midX = 0.3, midY = -0.74, push = 1.6 }
    local mx, my = tonumber(df.midX) or 0.3, tonumber(df.midY) or -0.74
    local push = tonumber(df.push) or 1.6
    local len = math.sqrt(mx * mx + my * my)
    if len < 0.01 then len = 1 end
    local ox = mx + (mx / len) * push
    local oy = my + (my / len) * push

    for label, pos in pairs(AptosCfg.floors or {}) do
        local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)
        if x and math.abs(pz - z) <= zTol then
            local d = getDistanceBetweenPoints2D(px, py, x + ox, y + oy)
            local dShaft = getDistanceBetweenPoints2D(px, py, x, y)
            local use = math.min(d, dShaft)
            if use <= radius and (not bestDist or use < bestDist) then
                bestDist = use
                bestLabel = tostring(label)
            end
        end
    end
    state.nearFloor = bestLabel
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadFonts()
    if CossiAscUi and CossiAscUi.ensureLoaded then
        CossiAscUi.ensureLoaded(function(ok)
            assetsReady = ok == true
        end)
    end
    addEventHandler("onClientRender", root, onRender)
    addEventHandler("onClientClick", root, onClick)
    addEventHandler("onClientKey", root, onKey)
    addEventHandler("onClientCharacter", root, onCharacter)
    setupFloorColshapes()
    setTimer(updateNearFloorByDistance, 250, 0)
end)

addEventHandler("onClientCursorMove", root, function(_, _, x, y)
    if not state.open then
        return
    end
    local hit = hitTest(x, y)
    state.hover = hit and (hit.id .. ":" .. tostring(hit.meta or "")) or nil
end)

addEventHandler("onClientMouseWheel", root, function(up)
    if not state.open or state.mode ~= "owner" then
        return
    end
    state.scroll = state.scroll - (up and 1 or -1)
    state.scroll = math.max(0, math.min(state.listScrollMax or 0, state.scroll))
    cancelEvent()
end)


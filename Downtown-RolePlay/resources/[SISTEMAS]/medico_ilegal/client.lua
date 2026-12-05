local cfg = MedicoIlegalCfg or {}

local sx, sy = guiGetScreenSize()
local scale = math.min(sx / 1920, sy / 1080)

local function S(v)
    return math.floor(v * scale + 0.5)
end

local TEX = {}
local texFiles = {
    panel = "assets/ui/panel_bg.png",
    header = "assets/ui/header_bar.png",
    row = "assets/ui/row_info.png",
    btnConfirm = "assets/ui/btn_confirm.png",
    btnConfirmHot = "assets/ui/btn_confirm_hot.png",
    btnCancel = "assets/ui/btn_cancel.png",
    btnCancelHot = "assets/ui/btn_cancel_hot.png",
    progressBg = "assets/ui/progress_bg.png",
    progressFill = "assets/ui/progress_fill.png",
    veil = "assets/ui/overlay_veil.png",
}

local fonts = {
    title = "default-bold",
    body = "default",
    btn = "default-bold",
}

local modalOpen = false
local selectedPed = nil
local procedureActive = false
local procStartTick = 0
local procDuration = 0
local procTitle = ""
local procToken = nil
local HIT = {}
local renderAttached = false
local texturesReady = false
local clearProcedureUi

-- Cache de textos del modal (no recalcular wrap/format cada frame).
local modalCache = {
    ped = nil,
    dead = nil,
    hpBucket = nil,
    infoLines = nil,
    npcName = nil,
}

local PANEL_W, PANEL_H = 480, 268
local PANEL_PAD = 24
local BTN_GAP = 12

local ensureRender, detachRender

local function formatMoney(amount)
    local n = math.floor(tonumber(amount) or 0)
    local sign = n < 0 and "-" or ""
    local s = tostring(math.abs(n))
    local grouped = s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
    return sign .. grouped
end

local function ensureTextures()
    if texturesReady then
        return
    end
    for k, path in pairs(texFiles) do
        if not isElement(TEX[k]) then
            TEX[k] = dxCreateTexture(path, "argb", true, "clamp")
        end
    end
    texturesReady = true
end

local function destroyTextures()
    for k, tex in pairs(TEX) do
        if isElement(tex) then
            destroyElement(tex)
        end
        TEX[k] = nil
    end
    texturesReady = false
end

local function drawTex(key, x, y, w, h, color, postGui)
    local tex = TEX[key]
    if isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color or tocolor(255, 255, 255, 255), postGui == true)
        return true
    end
    dxDrawRectangle(x, y, w, h, color or tocolor(20, 22, 28, 235), postGui == true)
    return false
end

local function isShopPed(element)
    if not isElement(element) or getElementType(element) ~= "ped" then
        return false
    end
    if getElementData(element, "crp_shop:npc") == true then
        return true
    end
    if tonumber(getElementData(element, "shopID")) then
        return true
    end
    return false
end

local function isMedicoIlegalPed(element)
    if not isElement(element) or getElementType(element) ~= "ped" then
        return false
    end
    if isShopPed(element) then
        return false
    end
    -- MTA: dato ausente = false (no nil). Solo IDs reales (string/number).
    local id = getElementData(element, "medico_ilegal:id")
    return id and id ~= true and id ~= false
end

local function isLocalDead()
    return getElementData(localPlayer, "muerto") == true or isPedDead(localPlayer)
end

local function isNearPed(ped)
    if not isElement(ped) then
        return false
    end
    if getElementInterior(localPlayer) ~= getElementInterior(ped) then
        return false
    end
    if getElementDimension(localPlayer) ~= getElementDimension(ped) then
        return false
    end
    local px, py, pz = getElementPosition(localPlayer)
    local ex, ey, ez = getElementPosition(ped)
    return getDistanceBetweenPoints3D(px, py, pz, ex, ey, ez) <= (tonumber(cfg.interactDistance) or 4)
end

local function isShopUiBlocking()
    if type(isShopPanelOpen) == "function" and isShopPanelOpen() then
        return true
    end
    return false
end

local function cursorZone(x, y, w, h)
    if not isCursorShowing() then
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    cx, cy = cx * sx, cy * sy
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function wrapText(text, maxWidth, font, scaleVal)
    font = font or "default"
    scaleVal = scaleVal or 1
    local words = {}
    for word in tostring(text):gmatch("%S+") do
        words[#words + 1] = word
    end
    local lines, line = {}, ""
    for _, word in ipairs(words) do
        local test = line == "" and word or (line .. " " .. word)
        if dxGetTextWidth(test, scaleVal, font) <= maxWidth then
            line = test
        else
            if line ~= "" then
                lines[#lines + 1] = line
            end
            line = word
        end
    end
    if line ~= "" then
        lines[#lines + 1] = line
    end
    return lines
end

local function panelRect()
    local pw, ph = S(PANEL_W), S(PANEL_H)
    return (sx - pw) / 2, (sy - ph) / 2, pw, ph
end

local function refreshModalCache(force)
    if not modalOpen or not isElement(selectedPed) then
        return
    end

    local dead = isLocalDead()
    local hp = math.floor(getElementHealth(localPlayer) or 0)
    local hpBucket = math.floor(hp / 5) -- solo refrescar texto cada ~5 HP
    local ped = selectedPed

    if not force
        and modalCache.ped == ped
        and modalCache.dead == dead
        and modalCache.hpBucket == hpBucket
        and modalCache.infoLines then
        return
    end

    local px, py, pw, ph = panelRect()
    local pad = S(PANEL_PAD)
    local innerW = pw - pad * 2
    local costCurar = formatMoney(cfg.precioCurar or 2000000)
    local costReanimar = formatMoney(cfg.precioReanimar or 4000000)
    local infoText
    if dead then
        infoText = "Estás inconsciente. Reanimación completa por $" .. costReanimar .. "."
    else
        infoText = "Salud: " .. hp .. "/100 · Curación completa por $" .. costCurar .. "."
    end

    modalCache.ped = ped
    modalCache.dead = dead
    modalCache.hpBucket = hpBucket
    modalCache.npcName = getElementData(selectedPed, "name") or "Médico clandestino"
    modalCache.infoLines = wrapText(infoText, innerW - S(28), fonts.body, 1)
end

local function drawModal()
    if not modalOpen or not isElement(selectedPed) then
        return
    end

    refreshModalCache(false)

    local px, py, pw, ph = panelRect()
    local pad = S(PANEL_PAD)
    local gap = S(BTN_GAP)
    local innerW = pw - pad * 2
    local dead = modalCache.dead
    local npcName = modalCache.npcName or "Médico clandestino"
    local lines = modalCache.infoLines or {}

    drawTex("veil", 0, 0, sx, sy, tocolor(255, 255, 255, 180), true)
    drawTex("panel", px, py, pw, ph, tocolor(255, 255, 255, 255), true)

    local headerH = S(50)
    drawTex("header", px + pad, py + pad, innerW, headerH, tocolor(255, 255, 255, 255), true)
    dxDrawText(
        npcName,
        px + pad + S(14), py + pad, px + pad + innerW - S(14), py + pad + headerH,
        tocolor(255, 255, 255, 255), 1, 1, fonts.title, "left", "center", false, false, true
    )

    local rowY = py + pad + headerH + S(12)
    local rowH = S(72)
    drawTex("row", px + pad, rowY, innerW, rowH, tocolor(255, 255, 255, 255), true)

    local lineY = rowY + S(14)
    for i = 1, math.min(#lines, 3) do
        dxDrawText(
            lines[i],
            px + pad + S(14), lineY, px + pad + innerW - S(14), lineY + S(20),
            tocolor(226, 232, 240, 255), 1, 1, fonts.body, "left", "top", false, false, true
        )
        lineY = lineY + S(20)
    end

    local btnH = S(46)
    local btnW = math.floor((innerW - gap) / 2)
    local btnY = py + ph - pad - btnH
    local cancelX = px + pad
    local confirmX = cancelX + btnW + gap

    local hCancel = cursorZone(cancelX, btnY, btnW, btnH)
    local hConfirm = cursorZone(confirmX, btnY, btnW, btnH)

    drawTex(hCancel and "btnCancelHot" or "btnCancel", cancelX, btnY, btnW, btnH, tocolor(255, 255, 255, 255), true)
    drawTex(hConfirm and "btnConfirmHot" or "btnConfirm", confirmX, btnY, btnW, btnH, tocolor(255, 255, 255, 255), true)

    dxDrawText(
        "Cancelar", cancelX, btnY, cancelX + btnW, btnY + btnH,
        tocolor(240, 244, 248, 255), 1, 1, fonts.btn, "center", "center", false, false, true
    )
    dxDrawText(
        dead and "Reanimar" or "Curar", confirmX, btnY, confirmX + btnW, btnY + btnH,
        tocolor(255, 255, 255, 255), 1, 1, fonts.btn, "center", "center", false, false, true
    )

    HIT.panel = { px, py, pw, ph }
    HIT.cancel = { cancelX, btnY, btnW, btnH }
    HIT.confirm = { confirmX, btnY, btnW, btnH }
end

local function drawProcedureBar()
    if not procedureActive or procDuration <= 0 then
        return
    end

    local elapsed = getTickCount() - procStartTick
    local progress = math.min(1, elapsed / procDuration)
    if progress >= 1 and elapsed >= procDuration + 250 then
        clearProcedureUi()
        return
    end

    local barW, barH = S(360), S(14)
    local x = (sx - barW) / 2
    local y = sy * 0.82
    drawTex("progressBg", x, y, barW, barH, tocolor(255, 255, 255, 255), true)
    if progress > 0 then
        drawTex("progressFill", x, y, math.max(S(8), barW * progress), barH, tocolor(255, 255, 255, 255), true)
    end
    dxDrawText(
        procTitle, x, y - S(28), x + barW, y - S(6),
        tocolor(240, 244, 248, 245), 1, 1, fonts.title, "center", "bottom", false, false, true
    )
end

local function onRender()
    if modalOpen then
        drawModal()
    end
    if procedureActive then
        drawProcedureBar()
    end
end

ensureRender = function()
    if renderAttached then
        return
    end
    if not (modalOpen or procedureActive) then
        return
    end
    addEventHandler("onClientRender", root, onRender)
    renderAttached = true
end

detachRender = function()
    if not renderAttached then
        return
    end
    if modalOpen or procedureActive then
        return
    end
    removeEventHandler("onClientRender", root, onRender)
    renderAttached = false
end

local function closeModal()
    if not modalOpen then
        HIT = {}
        showCursor(false)
        return
    end
    modalOpen = false
    selectedPed = nil
    HIT = {}
    modalCache = { ped = nil, dead = nil, hpBucket = nil, infoLines = nil, npcName = nil }
    showCursor(false)
    if isElement(localPlayer) then
        setElementData(localPlayer, "medico_ilegal:uiOpen", false, false)
    end
    detachRender()
end

local function openModal(ped)
    if procedureActive then
        return
    end
    if isShopUiBlocking() then
        return
    end
    if not isNearPed(ped) then
        return
    end
    ensureTextures()
    selectedPed = ped
    modalOpen = true
    setElementData(localPlayer, "medico_ilegal:uiOpen", true, false)
    showCursor(true)
    refreshModalCache(true)
    ensureRender()
end

local function hitBox(zone)
    return zone and cursorZone(zone[1], zone[2], zone[3], zone[4])
end

local function confirmService()
    if not isElement(selectedPed) or not isNearPed(selectedPed) then
        closeModal()
        return
    end
    if procedureActive then
        return
    end
    local service = isLocalDead() and "reanimar" or "curar"
    triggerServerEvent("medicoIlegal:requestService", resourceRoot, service, selectedPed)
    closeModal()
end

clearProcedureUi = function()
    if not procedureActive and procDuration <= 0 then
        detachRender()
        return
    end
    procedureActive = false
    procDuration = 0
    procTitle = ""
    procToken = nil
    setPedAnimation(localPlayer, false)
    detachRender()
end

addEvent("medicoIlegal:procedureStart", true)
addEventHandler("medicoIlegal:procedureStart", resourceRoot, function(data)
    if type(data) ~= "table" or type(data.token) ~= "string" or data.token == "" then
        return
    end
    closeModal()
    ensureTextures()
    procToken = data.token
    procedureActive = true
    procStartTick = getTickCount()
    procDuration = tonumber(data.duration) or 8000
    procTitle = data.mode == "reanimacion" and "Reanimación en curso..." or "Tratamiento en curso..."
    if data.mode == "reanimacion" then
        setPedAnimation(localPlayer, "CRACK", "crckidle4", procDuration, true, false, false, false)
    else
        setPedAnimation(localPlayer, "CRACK", "crckdeth2", procDuration, true, false, false, false)
    end
    ensureRender()
end)

addEvent("medicoIlegal:procedureEnd", true)
addEventHandler("medicoIlegal:procedureEnd", resourceRoot, function(token)
    if procedureActive and (token == nil or token == procToken or procToken == nil) then
        clearProcedureUi()
        return
    end
    if type(token) == "string" and token ~= "" and token == procToken then
        clearProcedureUi()
    end
end)

addEvent("medicoIlegal:npcAnim", true)
addEventHandler("medicoIlegal:npcAnim", resourceRoot, function(ped, block)
    if not isMedicoIlegalPed(ped) then
        return
    end
    if type(block) == "table" and block.dur then
        setPedAnimation(ped, "MEDIC", "CPR", block.dur, true, false, false, false)
    else
        setPedAnimation(ped, false)
    end
end)

addEventHandler("onClientClick", root, function(button, state, _, _, _, _, _, clickedElement)
    if button ~= "left" or state ~= "down" then
        return
    end
    if procedureActive then
        return
    end

    if modalOpen then
        cancelEvent()
        if hitBox(HIT.confirm) then
            confirmService()
            return
        end
        if hitBox(HIT.cancel) then
            closeModal()
            return
        end
        if HIT.panel and not hitBox(HIT.panel) then
            closeModal()
        end
        return
    end

    if isShopPed(clickedElement) or isShopUiBlocking() then
        return
    end

    if isMedicoIlegalPed(clickedElement) and isNearPed(clickedElement) then
        cancelEvent()
        openModal(clickedElement)
    end
end)

addEventHandler("onClientKey", root, function(button, press)
    if press and button == "escape" and modalOpen and not procedureActive then
        closeModal()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    modalOpen = false
    procedureActive = false
    selectedPed = nil
    procToken = nil
    HIT = {}
    showCursor(false)
    if isElement(localPlayer) then
        setElementData(localPlayer, "medico_ilegal:uiOpen", false, false)
    end
    setPedAnimation(localPlayer, false)
    if renderAttached then
        removeEventHandler("onClientRender", root, onRender)
        renderAttached = false
    end
    destroyTextures()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    sx, sy = guiGetScreenSize()
    scale = math.min(sx / 1920, sy / 1080)
    -- Limpiar flag pegado de sesiones anteriores.
    if isElement(localPlayer) then
        setElementData(localPlayer, "medico_ilegal:uiOpen", false, false)
    end
    showCursor(false)
end)

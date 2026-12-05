--[[
    crp_hud_pro — HUD superior + hexágonos (vida, chaleco, sed, hambre)
]]

local CONFIG = {
    refWidth = 1920,
    refHeight = 1080,
    hexSize = 54,
    hexSpacing = 12,
    marginX = 42,
    marginY = 6,
    placasGap = 6,
    placasReserveFallback = 39, -- crp_placas: y=4 + h=35
    iconSize = 30,
    animSpeed = 10,
    pollMs = 400,
    moneyPollMs = 500,
    trackColor = { 255, 255, 255 },
    trackAlpha = 160,
    infoColMinW = { 110, 118 },
    infoColGap = 3,
    idRowGap = 3,
    infoRowH = 38,
    infoRowGap = 5,
    infoGapHex = 8,
    weaponRowH = 38,
    weaponGap = 5,
    hexValueEdgeT = 0.52,
    hexValueOutward = 9,
    hexValueSize = 12,
    infoIconSize = 15,
    infoIconZoneW = 24,
    infoPadX = 6,
    infoPadY = 3,
    infoDividerAlpha = 55,
    labelAlpha = 140,
    bankDataKeys = { "AlveSCR:Bank", "bankmoney", "banco" },
    voiceBlue = { 72, 168, 255 },
    voiceActive = { 255, 255, 255 },
    voiceIdle = { 255, 255, 255 },
    voiceLabelIdle = { 200, 200, 208 },
    clockIconColor = { 255, 30, 30 },
    fontQuality = "cleartype",
    fontSizes = { label = 8, value = 10, date = 10, dateSub = 8, stat = 10 },
    fontMin = { label = 7, value = 9, date = 9, dateSub = 7, stat = 9 },
    textShadowAlpha = 0,
}

local INFO_BACKGROUNDS = {
    datetime = "bg_fecha",
    banco = "bg_banco",
    id = "bg_id",
    dinero = "bg_dinero",
    voice = "bg_voz",
    voiceOn = "bg_voz_on",
}

local CELL_BG_FILES = {
    bg_fecha = "bg_fecha.png",
    bg_banco = "bg_banco.png",
    bg_id = "bg_id.png",
    bg_dinero = "bg_dinero.png",
    bg_voz = "bg_voz.png",
    bg_voz_on = "bg_voz_on.png",
}

local STATS = {
    { id = "health", icon = "health.png", color = { 232, 58, 68 }, keys = nil },
    { id = "armor", icon = "armor.png", color = { 255, 255, 255 }, keys = nil },
    { id = "thirst", icon = "seed.png", color = { 72, 168, 255 }, keys = { "sed", "sede", "thirst" } },
    { id = "hunger", icon = "foot.png", color = { 246, 188, 58 }, keys = { "hambre", "hunger", "fome" } },
}

local INFO_ICONS = {
    calendario = "calendario.png",
    zona = "zona.png",
    radio = "radio.png",
    banco = "banco.png",
    dinero = "dinero.png",
    id = "id.png",
    voice = "voice.png",
}

local screenW, screenH = guiGetScreenSize()
local uiScale = 1
local lastScreenW, lastScreenH = 0, 0
local lastFontScaleKey = ""
local visible = true
local textures = {}
local fonts = { label = nil, value = nil, date = nil, dateSub = nil, stat = nil }
local lastPoll = 0
local lastMoneyPoll = 0
local isSpeaking = false
local moneyCache = { cash = 0, bank = 0, cashFmt = "$ 0,00", bankFmt = "$ 0,00" }
local cachedLayout = nil
local layoutDirty = true
local hudVisibleCache = false
local hudVisibleDirty = true
local lastScreenCheck = 0
local dateTimeCache = { key = "", zone = "", radio = "RADIO  OFF", radioOn = false, lastX = 99999, lastY = 99999 }
local voiceEstadoNombre = "Normal"
local voiceCache = {
    text = "Normal",
    color = { 255, 255, 255 },
    iconColor = { 255, 255, 255 },
    labelColor = { 200, 200, 208 },
    speaking = false,
}
local hexValueCache = {}
local SCREEN_CHECK_MS = 1500
local WHITE = tocolor(255, 255, 255, 255)

-- Cache RT: en idle solo 1 dxDrawImage/frame
local hudRT, scaledRow
local hudRTW, hudRTH, scaledRowSize = 0, 0, 0
local hudScreenX, hudScreenY = 0, 0
local hudContentDirty = true
local drawingToRT = false
local rtOffsetX, rtOffsetY = 0, 0
local updateTimer = nil
local statusRenderAttached = false

-- PING / FPS / fecha: misma Tahoma y alpha 0.5 que la etiqueta nativa "MTA:SA 1.6"
local STATUS_FONT = "default"
local STATUS_SCALE = 1
local STATUS_GAP = "  "
local STATUS_MTA = "MTA:SA 1.6"
local statusFontElement = nil
local statusBar = {
    ping = 0,
    fps = 0,
    frames = 0,
    fpsTick = 0,
    pingTick = 0,
    timeTick = 0,
    timeText = "",
    line = "",
    color = tocolor(255, 255, 255, 128),
    y = 0,
    x2 = 0,
    h = 0,
}

local function destroyStatusFont()
    if isElement(statusFontElement) then
        destroyElement(statusFontElement)
    end
    statusFontElement = nil
    STATUS_FONT = "default"
    STATUS_SCALE = 1
end

local function loadStatusFont()
    destroyStatusFont()
    -- CEGUI nativo: Tahoma ~9px, alpha 0.5. dx 10 se veía más grande y más blanco.
    local created = dxCreateFont("assets/fonts/tahoma.ttf", 9, false, "proof")
    if created then
        statusFontElement = created
        STATUS_FONT = created
        STATUS_SCALE = 1
    else
        STATUS_FONT = "default"
        STATUS_SCALE = 0.6
    end
end

local function layoutStatusBar()
    local sw, sh = guiGetScreenSize()
    statusBar.h = 15
    -- Misma franja que CLocalGUI: ScreenSize.fY - 15
    statusBar.y = sh - 15
    local reserve = dxGetTextWidth(STATUS_GAP .. STATUS_MTA, STATUS_SCALE, STATUS_FONT) or 70
    statusBar.x2 = sw - 5 - reserve
end

local function rebuildStatusLine()
    statusBar.line = "PING: " .. tostring(statusBar.ping)
        .. STATUS_GAP .. "FPS: " .. tostring(statusBar.fps)
        .. STATUS_GAP .. statusBar.timeText
end

local function tickStatusBar(now)
    statusBar.frames = statusBar.frames + 1
    local lineDirty = false

    if now - statusBar.fpsTick >= 1000 then
        local elapsed = now - statusBar.fpsTick
        if elapsed < 1 then
            elapsed = 1
        end
        statusBar.fps = math.max(0, math.floor(statusBar.frames * 1000 / elapsed))
        statusBar.frames = 0
        statusBar.fpsTick = now
        lineDirty = true
    end

    if now - statusBar.pingTick >= 400 then
        statusBar.pingTick = now
        local ping = getPlayerPing(localPlayer) or 0
        if ping ~= statusBar.ping then
            statusBar.ping = ping
            lineDirty = true
        end
    end

    if now - statusBar.timeTick >= 1000 then
        statusBar.timeTick = now
        local rt = getRealTime()
        statusBar.timeText = string.format(
            "%02d/%02d/%04d %02d:%02d:%02d",
            rt.monthday or 1,
            (rt.month or 0) + 1,
            (rt.year or 0) + 1900,
            rt.hour or 0,
            rt.minute or 0,
            rt.second or 0
        )
        lineDirty = true
    end

    if lineDirty then
        rebuildStatusLine()
    end
end

local function drawStatusBar()
    local now = getTickCount()
    tickStatusBar(now)
    if statusBar.line == "" then
        return
    end
    dxDrawText(
        statusBar.line,
        0, statusBar.y, statusBar.x2, statusBar.y + statusBar.h,
        statusBar.color, STATUS_SCALE, STATUS_FONT,
        "right", "bottom", false, false, true
    )
end

local function onStatusRender()
    drawStatusBar()
end

local _dxDrawImage = dxDrawImage
local _dxDrawImageSection = dxDrawImageSection
local _dxDrawText = dxDrawText
local _dxDrawRectangle = dxDrawRectangle

local function dxDrawImage(x, y, w, h, ...)
    if drawingToRT then
        return _dxDrawImage(x - rtOffsetX, y - rtOffsetY, w, h, ...)
    end
    return _dxDrawImage(x, y, w, h, ...)
end

local function dxDrawImageSection(x, y, w, h, u, v, uw, uh, ...)
    if drawingToRT then
        return _dxDrawImageSection(x - rtOffsetX, y - rtOffsetY, w, h, u, v, uw, uh, ...)
    end
    return _dxDrawImageSection(x, y, w, h, u, v, uw, uh, ...)
end

local function dxDrawText(text, x1, y1, x2, y2, ...)
    if drawingToRT then
        return _dxDrawText(text, x1 - rtOffsetX, y1 - rtOffsetY, x2 - rtOffsetX, y2 - rtOffsetY, ...)
    end
    return _dxDrawText(text, x1, y1, x2, y2, ...)
end

local function dxDrawRectangle(x, y, w, h, ...)
    if drawingToRT then
        return _dxDrawRectangle(x - rtOffsetX, y - rtOffsetY, w, h, ...)
    end
    return _dxDrawRectangle(x, y, w, h, ...)
end

local function markHudDirty()
    hudContentDirty = true
end

local function markLayoutDirty()
    layoutDirty = true
    hudContentDirty = true
end

local function markHudVisibilityDirty()
    hudVisibleDirty = true
end

local values = {
    health = { current = 100, target = 100 },
    armor = { current = 0, target = 0 },
    thirst = { current = 100, target = 100 },
    hunger = { current = 100, target = 100 },
}

local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

local function snap(v)
    return math.floor(v + 0.5)
end

local function fontPx(refSize, minSize)
    local scaled = refSize * uiScale
    if uiScale < 0.8 then
        scaled = scaled + 1
    elseif uiScale < 0.95 then
        scaled = scaled + 0.5
    end
    return math.max(minSize or 8, snap(scaled))
end

local function drawHudText(text, left, top, right, bottom, font, alignX, alignY, color, clip, scale)
    if not text or text == "" then
        return
    end

    local x1 = snap(left)
    local y1 = snap(top)
    local x2 = snap(right)
    local y2 = snap(bottom)
    local drawFont = font or "default"
    local drawColor = color or WHITE
    local doClip = clip == true
    local drawScale = tonumber(scale) or 1
    if drawScale < 0.55 then
        drawScale = 0.55
    end
    local shadowA = CONFIG.textShadowAlpha
    if shadowA and shadowA > 0 then
        dxDrawText(text, x1 + 1, y1 + 1, x2 + 1, y2 + 1, tocolor(0, 0, 0, shadowA), drawScale, drawFont, alignX, alignY, doClip, false, false)
    end
    dxDrawText(text, x1, y1, x2, y2, drawColor, drawScale, drawFont, alignX, alignY, doClip, false, false)
end

local function updateScale()
    screenW, screenH = guiGetScreenSize()
    local byH = screenH / CONFIG.refHeight
    local byW = screenW / CONFIG.refWidth
    local scale = math.min(byH, byW)

    -- Que el bloque de 4 hex + margen quepa en pantallas angostas
    local blockRef = (CONFIG.hexSize * #STATS) + (CONFIG.hexSpacing * (#STATS - 1)) + CONFIG.marginX
    local maxByHud = (screenW * 0.5) / math.max(1, blockRef)
    scale = math.min(scale, maxByHud)

    uiScale = clamp(scale, 0.5, 1.35)
end

local function rgba(c, a)
    return tocolor(c[1], c[2], c[3], a or 255)
end

local function formatAbbrevNumber(value)
    value = tonumber(value) or 0
    if value >= 100 then
        return string.format("%.0f", value)
    end
    if value >= 10 then
        return string.format("%.1f", value):gsub("%.", ",")
    end
    local formatted = string.format("%.2f", value)
    formatted = formatted:gsub("(%..-)0+$", "%1"):gsub("%.$", "")
    return formatted:gsub("%.", ",")
end

local function formatMoneyCol(amount)
    amount = tonumber(amount) or 0
    local negative = amount < 0
    amount = math.abs(amount)
    local prefix = negative and "- $ " or "$ "

    if amount >= 1000000000 then
        return prefix .. formatAbbrevNumber(amount / 1000000000) .. " B"
    end
    if amount >= 1000000 then
        return prefix .. formatAbbrevNumber(amount / 1000000) .. " MM"
    end
    if amount >= 1000 then
        return prefix .. formatAbbrevNumber(amount / 1000) .. " M"
    end

    local whole = math.floor(amount)
    local cents = math.floor((amount - whole) * 100 + 0.5)
    if cents >= 100 then
        whole = whole + 1
        cents = 0
    end
    return prefix .. tostring(whole) .. "," .. string.format("%02d", cents)
end

local function getBankBalance()
    for i = 1, #CONFIG.bankDataKeys do
        local value = tonumber(getElementData(localPlayer, CONFIG.bankDataKeys[i]))
        if value ~= nil then
            return value
        end
    end
    return 0
end

local function pollMoney()
    local cash = tonumber(getPlayerMoney(localPlayer)) or 0
    local bank = getBankBalance()
    if cash ~= moneyCache.cash then
        moneyCache.cash = cash
        moneyCache.cashFmt = formatMoneyCol(cash)
        markLayoutDirty()
    end
    if bank ~= moneyCache.bank then
        moneyCache.bank = bank
        moneyCache.bankFmt = formatMoneyCol(bank)
        markLayoutDirty()
    end
end

local function getZoneRadioParts(force)
    local x, y, z = getElementPosition(localPlayer)
    local radioOn = getElementData(localPlayer, "radio:Estado") == true
    local freq = tonumber(getElementData(localPlayer, "radio:FrecuenciaActiva"))
    local radioText
    if radioOn and freq then
        radioText = "RADIO  " .. tostring(math.floor(freq + 0.5))
    elseif radioOn then
        radioText = "RADIO  —"
    else
        radioText = "RADIO  OFF"
    end

    local moved = force
        or math.abs(x - dateTimeCache.lastX) > 8
        or math.abs(y - dateTimeCache.lastY) > 8
        or dateTimeCache.zone == ""

    if moved then
        dateTimeCache.lastX, dateTimeCache.lastY = x, y
        local zone = getZoneName(x, y, z, false)
        if not zone or zone == "" or zone == "Unknown" then
            zone = getZoneName(x, y, z, true) or "San Andreas"
        end
        dateTimeCache.zone = zone
    end

    dateTimeCache.radio = radioText
    dateTimeCache.radioOn = radioOn
    local key = dateTimeCache.zone .. "|" .. radioText
    if dateTimeCache.key ~= key then
        dateTimeCache.key = key
        markLayoutDirty()
    end
    return dateTimeCache.zone, dateTimeCache.radio, dateTimeCache.radioOn
end

local function getDateTimeParts()
    return getZoneRadioParts(false)
end

local playerIdCache = "-"

local function getPlayerIdText()
    local id = tonumber(getElementData(localPlayer, "playerid")) or 0
    local text = id > 0 and tostring(id) or "-"
    if text ~= playerIdCache then
        playerIdCache = text
        markLayoutDirty()
    end
    return playerIdCache
end

local function getVoiceLabel()
    local nombre = voiceEstadoNombre
    if voiceCache.text ~= nombre then
        voiceCache.text = nombre
        markLayoutDirty()
    end

    if isSpeaking then
        voiceCache.speaking = true
        voiceCache.color = CONFIG.voiceActive
        voiceCache.iconColor = CONFIG.voiceActive
        voiceCache.labelColor = CONFIG.voiceActive
    else
        voiceCache.speaking = false
        voiceCache.color = CONFIG.voiceIdle
        voiceCache.iconColor = CONFIG.voiceIdle
        voiceCache.labelColor = CONFIG.voiceLabelIdle or CONFIG.voiceIdle
    end
    return voiceCache.text, voiceCache.color, voiceCache.iconColor, voiceCache.labelColor
end

local function syncVoiceEstadoFromData()
    local est = getElementData(localPlayer, "voice:Estado")
    voiceEstadoNombre = (type(est) == "table" and est.nombre) and tostring(est.nombre) or "Normal"
end

local function measureTextWidth(text, font)
    if not text or text == "" then
        return 0
    end
    return dxGetTextWidth(tostring(text), 1, font or "default", true) or 0
end

local function getCellContentWidth(label, value, labelFont, valueFont, scale)
    local iconZoneW = snap(CONFIG.infoIconZoneW * scale)
    local padX = snap(CONFIG.infoPadX * scale)
    local textW = math.max(
        measureTextWidth(label, labelFont),
        measureTextWidth(value, valueFont)
    )
    -- +12 de margen: tipografías dx a veces miden un poco corto
    return snap(textW + iconZoneW + padX * 2 + 12)
end

-- Ancho VOZ: reservar el modo más largo para que "Susurrando" no se salga
local VOICE_WIDTH_SAMPLES = {
    "Susurrando", "Hablando", "Gritando", "Llamada", "Radio", "Normal",
}

local function getVoiceCellWidth(scale)
    local voiceText = select(1, getVoiceLabel())
    local maxValueW = measureTextWidth(voiceText, fonts.value)
    for i = 1, #VOICE_WIDTH_SAMPLES do
        maxValueW = math.max(maxValueW, measureTextWidth(VOICE_WIDTH_SAMPLES[i], fonts.value))
    end
    local iconZoneW = snap(CONFIG.infoIconZoneW * scale)
    local padX = snap(CONFIG.infoPadX * scale)
    local labelW = measureTextWidth("VOZ", fonts.label)
    return snap(math.max(labelW, maxValueW) + iconZoneW + padX * 2 + 12)
end

local function computeColWidths(scale, maxPanelW)
    local idText = getPlayerIdText()
    local idRowGap = snap(CONFIG.idRowGap * scale)
    local colGap = snap(CONFIG.infoColGap * scale)
    local zoneText, radioText = getDateTimeParts()

    local idW = getCellContentWidth("ID", idText, fonts.label, fonts.value, scale)
    local dineroW = getCellContentWidth("DINERO", moneyCache.cashFmt, fonts.label, fonts.value, scale)
    local dateW = snap(
        math.max(measureTextWidth(zoneText, fonts.date), measureTextWidth(radioText, fonts.dateSub or fonts.label))
        + CONFIG.infoIconZoneW * scale + CONFIG.infoPadX * scale * 2 + 12
    )
    local bancoW = getCellContentWidth("BANCO", moneyCache.bankFmt, fonts.label, fonts.value, scale)
    local vozW = getVoiceCellWidth(scale)

    local minLeft = snap(CONFIG.infoColMinW[1] * scale)
    local minRight = snap(CONFIG.infoColMinW[2] * scale)
    local leftW = math.max(minLeft, dateW, idW + idRowGap + dineroW)
    local rightW = math.max(minRight, bancoW, vozW)

    maxPanelW = tonumber(maxPanelW) or 0
    if maxPanelW > 0 then
        local avail = math.max(40, maxPanelW - colGap)
        local need = leftW + rightW
        if need > avail then
            local f = avail / need
            leftW = math.max(48, snap(leftW * f))
            rightW = avail - leftW
        else
            -- repartir sobrante para llenar el ancho de los hex sin pasarse
            local extra = avail - need
            leftW = leftW + snap(extra * 0.52)
            rightW = avail - leftW
        end

        -- ID + dinero deben caber en la columna izquierda
        local row2Avail = math.max(40, leftW - idRowGap)
        local idDineroNeed = idW + dineroW
        if idDineroNeed > row2Avail then
            local f2 = row2Avail / idDineroNeed
            idW = math.max(28, snap(idW * f2))
            dineroW = row2Avail - idW
        else
            local extra2 = row2Avail - idDineroNeed
            idW = idW + snap(extra2 * 0.35)
            dineroW = row2Avail - idW
        end
    end

    return { snap(leftW), snap(rightW) }, snap(idW), snap(dineroW), idRowGap
end

local function getNeedPercent(keys)
    if not keys then
        return 100
    end
    for i = 1, #keys do
        local value = tonumber(getElementData(localPlayer, keys[i]))
        if value ~= nil then
            return clamp(value, 0, 100)
        end
    end
    return 100
end

local function getHealthPercent()
    local hp = tonumber(getElementHealth(localPlayer)) or 0
    if hp > 100 then
        hp = hp * 0.1
    end
    return clamp(hp, 0, 100)
end

local function pollStats(doSnap)
    local h = getHealthPercent()
    local a = clamp(getPedArmor(localPlayer) or 0, 0, 100)
    local t = getNeedPercent(STATS[3].keys)
    local g = getNeedPercent(STATS[4].keys)
    local changed = false

    if values.health.target ~= h then values.health.target = h; changed = true end
    if values.armor.target ~= a then values.armor.target = a; changed = true end
    if values.thirst.target ~= t then values.thirst.target = t; changed = true end
    if values.hunger.target ~= g then values.hunger.target = g; changed = true end

    if doSnap then
        for i = 1, #STATS do
            local data = values[STATS[i].id]
            if data then
                data.current = data.target
            end
        end
        markHudDirty()
    elseif changed then
        markHudDirty()
    end
end

local function animateStats(dt)
    local dirty = false
    for i = 1, #STATS do
        local data = values[STATS[i].id]
        if data then
            local before = snap(data.current)
            local diff = data.target - data.current
            if math.abs(diff) < 0.2 then
                data.current = data.target
            else
                data.current = clamp(data.current + diff * CONFIG.animSpeed * dt, 0, 100)
            end
            if snap(data.current) ~= before then
                dirty = true
            end
        end
    end
    if dirty then
        markHudDirty()
    end
    return dirty
end

local function shouldShowHud()
    if not visible then
        return false
    end
    if (tonumber(getElementData(localPlayer, "characterID")) or 0) <= 0 then
        return false
    end
    if getElementData(localPlayer, "selector:visible") == true then
        return false
    end
    if getElementData(localPlayer, "login:visible") == true then
        return false
    end
    if getElementData(localPlayer, "crp:blockGameplayHud") == true then
        return false
    end
    return true
end

local function isHudVisible()
    if hudVisibleDirty then
        hudVisibleCache = shouldShowHud()
        hudVisibleDirty = false
    end
    return hudVisibleCache
end

local function destroyFonts()
    for key, font in pairs(fonts) do
        if isElement(font) then
            destroyElement(font)
        end
        fonts[key] = nil
    end
    lastFontScaleKey = ""
end

local function destroyTextures()
    for key, tex in pairs(textures) do
        if isElement(tex) then
            destroyElement(tex)
        end
        textures[key] = nil
    end
end

local function destroyRenderCaches()
    if isElement(hudRT) then
        destroyElement(hudRT)
    end
    hudRT = nil
    hudRTW, hudRTH = 0, 0
    if isElement(scaledRow) then
        destroyElement(scaledRow)
    end
    scaledRow = nil
    scaledRowSize = 0
    hudContentDirty = true
end

local function destroyResources()
    destroyRenderCaches()
    destroyFonts()
    destroyTextures()
    destroyStatusFont()
    if WeaponHud and WeaponHud.unload then
        WeaponHud.unload()
    end
end

local function loadTextures()
    if textures.row and isElement(textures.row) then
        return
    end
    destroyTextures()
    textures.row = dxCreateTexture("assets/images/row.png", "argb", true, "clamp")
    for key, file in pairs(CELL_BG_FILES) do
        textures[key] = dxCreateTexture("assets/images/" .. file, "argb", true, "clamp")
    end
    for i = 1, #STATS do
        local stat = STATS[i]
        textures[stat.id] = dxCreateTexture("assets/images/" .. stat.icon, "argb", true, "clamp")
    end
    for key, file in pairs(INFO_ICONS) do
        textures[key] = dxCreateTexture("assets/images/" .. file, "argb", true, "clamp")
    end
    destroyRenderCaches()
end

local function ensureScaledRow(size)
    size = snap(size)
    if size < 8 then
        size = 8
    end
    if scaledRow and isElement(scaledRow) and scaledRowSize == size then
        return true
    end
    if isElement(scaledRow) then
        destroyElement(scaledRow)
    end
    scaledRow = nil
    scaledRowSize = 0
    if not textures.row or not isElement(textures.row) then
        return false
    end
    scaledRow = dxCreateRenderTarget(size, size, true)
    if not scaledRow then
        return false
    end
    scaledRowSize = size
    dxSetRenderTarget(scaledRow, true)
    -- modulate_add conserva alpha al pintar en RT (blend “aplana” el blanco transparente)
    dxSetBlendMode("modulate_add")
    _dxDrawImage(0, 0, size, size, textures.row, 0, 0, 0, WHITE, false)
    dxSetBlendMode("blend")
    dxSetRenderTarget()
    return true
end

local function ensureHudRT(w, h)
    w = snap(w)
    h = snap(h)
    if w < 8 then w = 8 end
    if h < 8 then h = 8 end
    if hudRT and isElement(hudRT) and hudRTW == w and hudRTH == h then
        return true
    end
    if isElement(hudRT) then
        destroyElement(hudRT)
    end
    hudRT = dxCreateRenderTarget(w, h, true)
    hudRTW, hudRTH = w, h
    hudContentDirty = true
    return hudRT and true or false
end

local function loadFonts()
    local labelSize = fontPx(CONFIG.fontSizes.label, CONFIG.fontMin.label)
    local valueSize = fontPx(CONFIG.fontSizes.value, CONFIG.fontMin.value)
    local dateSize = fontPx(CONFIG.fontSizes.date, CONFIG.fontMin.date)
    local dateSubSize = fontPx(CONFIG.fontSizes.dateSub, CONFIG.fontMin.dateSub)
    local statSize = fontPx(CONFIG.fontSizes.stat, CONFIG.fontMin.stat)
    local key = labelSize .. ":" .. valueSize .. ":" .. dateSize .. ":" .. dateSubSize .. ":" .. statSize
    if key == lastFontScaleKey and fonts.label and isElement(fonts.label) then
        return
    end

    destroyFonts()
    local fontQuality = CONFIG.fontQuality
    fonts.label = dxCreateFont("assets/fonts/hud-regular.ttf", labelSize, false, fontQuality)
        or dxCreateFont("assets/fonts/hud-medium.ttf", labelSize, false, fontQuality)
    fonts.value = dxCreateFont("assets/fonts/hud-medium.ttf", valueSize, false, fontQuality)
        or dxCreateFont("assets/fonts/hud-regular.ttf", valueSize, false, fontQuality)
    fonts.date = dxCreateFont("assets/fonts/hud-medium.ttf", dateSize, false, fontQuality)
        or dxCreateFont("assets/fonts/hud-regular.ttf", dateSize, false, fontQuality)
    fonts.dateSub = dxCreateFont("assets/fonts/hud-regular.ttf", dateSubSize, false, fontQuality)
        or fonts.label
    fonts.stat = dxCreateFont("assets/fonts/hud-medium.ttf", statSize, false, fontQuality)
        or dxCreateFont("assets/fonts/hud-semibold.ttf", statSize, false, fontQuality)
    lastFontScaleKey = key
    markLayoutDirty()
end

local function loadResources()
    loadTextures()
    loadFonts()
end

local function refreshResponsive(force)
    local now = getTickCount()
    if not force and (now - lastScreenCheck) < SCREEN_CHECK_MS then
        return false
    end
    lastScreenCheck = now

    local prevW, prevH = screenW, screenH
    local prevScale = uiScale
    updateScale()
    if force
        or screenW ~= prevW
        or screenH ~= prevH
        or screenW ~= lastScreenW
        or screenH ~= lastScreenH
        or math.abs(uiScale - prevScale) > 0.001
        or not textures.row
        or not isElement(textures.row) then
        lastScreenW = screenW
        lastScreenH = screenH
        loadTextures()
        loadFonts()
        destroyRenderCaches()
        layoutStatusBar()
        return true
    end
    return false
end

local function computeHexBadgeOffset(hexSize, scale)
    local x1 = hexSize * 0.25
    local y1 = -hexSize * 0.5
    local x2 = hexSize * 0.5
    local t = CONFIG.hexValueEdgeT
    local bx = x1 + (x2 - x1) * t
    local by = y1 + (0 - y1) * t
    local edx = x2 - x1
    local edy = 0 - y1
    local len = math.sqrt(edx * edx + edy * edy)
    if len < 0.001 then
        len = 1
    end
    local outward = snap(CONFIG.hexValueOutward * scale)
    return bx + (edy / len) * outward, by + (-edx / len) * outward
end

local function getPlacasTopReserve()
    local gap = snap((CONFIG.placasGap or 6) * uiScale)
    local bottom = CONFIG.placasReserveFallback or 39
    -- Misma resource: placas.lua exporta getPlacasHudIconsBottom
    if type(getPlacasHudIconsBottom) == "function" then
        local value = getPlacasHudIconsBottom()
        if tonumber(value) then
            bottom = tonumber(value)
        end
    else
        local res = getResourceFromName("crp_placas")
        if res and getResourceState(res) == "running" then
            local ok, value = pcall(function()
                return exports.crp_placas:getPlacasHudIconsBottom()
            end)
            if ok and tonumber(value) then
                bottom = tonumber(value)
            end
        end
    end
    return bottom + gap
end

local function getLayout()
    local hexSize = snap(CONFIG.hexSize * uiScale)
    if hexSize % 2 ~= 0 then
        hexSize = hexSize + 1
    end
    local spacing = snap(CONFIG.hexSpacing * uiScale)
    local hexTotalW = (#STATS * hexSize) + ((#STATS - 1) * spacing)
    local marginX = snap(CONFIG.marginX * uiScale)
    local marginY = math.max(snap(CONFIG.marginY * uiScale), getPlacasTopReserve())
    local colGap = snap(CONFIG.infoColGap * uiScale)
    local panelW = hexTotalW
    local colWidths, idW, dineroW, idRowGap = computeColWidths(uiScale, panelW)
    local rowH = snap(CONFIG.infoRowH * uiScale)
    local rowGap = snap(CONFIG.infoRowGap * uiScale)
    local panelH = rowH * 2 + rowGap
    local weaponGap = snap(CONFIG.weaponGap * uiScale)
    local weaponH = snap(CONFIG.weaponRowH * uiScale)
    local gapHex = snap(CONFIG.infoGapHex * uiScale)
    local rightEdge = snap(screenW - marginX)
    local blockX = rightEdge - hexTotalW
    -- Safe area: no salir por la izquierda en resoluciones raras
    if blockX < marginX then
        blockX = marginX
        rightEdge = blockX + hexTotalW
    end
    local panelX = blockX
    local infoTop = marginY
    local weaponY = infoTop + panelH + weaponGap
    local hexCenterY = weaponY + weaponH + gapHex + hexSize * 0.5
    local hexStartX = blockX + hexSize * 0.5
    local iconZoneW = snap(CONFIG.infoIconZoneW * uiScale)
    local hexBadgeOffsetX, hexBadgeOffsetY = computeHexBadgeOffset(hexSize, uiScale)
    local blockBottom = snap(hexCenterY + hexSize * 0.5 + math.max(0, hexBadgeOffsetY) + snap(6 * uiScale))

    return {
        hexSize = hexSize,
        iconSize = snap(CONFIG.iconSize * uiScale),
        spacing = spacing,
        hexStartX = hexStartX,
        hexCenterY = hexCenterY,
        rightEdge = rightEdge,
        panelX = panelX,
        panelY = infoTop,
        panelW = panelW,
        panelH = panelH,
        weaponX = panelX,
        weaponY = weaponY,
        weaponW = panelW,
        weaponH = weaponH,
        blockBottom = blockBottom,
        rowH = rowH,
        rowGap = rowGap,
        colGap = colGap,
        colWidths = colWidths,
        idW = idW,
        dineroW = dineroW,
        idRowGap = idRowGap,
        infoIconSize = snap(CONFIG.infoIconSize * uiScale),
        iconZoneW = iconZoneW,
        padX = snap(CONFIG.infoPadX * uiScale),
        padY = snap(CONFIG.infoPadY * uiScale),
        hexBadgeOffsetX = hexBadgeOffsetX,
        hexBadgeOffsetY = hexBadgeOffsetY,
        hexValuePad = snap(hexSize * 0.22),
    }
end

local function getLayoutCached()
    if layoutDirty or not cachedLayout then
        cachedLayout = getLayout()
        layoutDirty = false
    end
    return cachedLayout
end

local function drawInfoIcon(tex, x, y, size, color)
    if not tex or not isElement(tex) then
        return
    end
    dxDrawImage(x, y, size, size, tex, 0, 0, 0, rgba(color, 255), false)
end

local function drawCellBackground(x, y, w, h, bgKey, tint)
    local tex = bgKey and textures[bgKey]
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, tint or WHITE, false)
    end
end

local function drawInfoCellRect(layout, x, y, w, h, label, value, iconKey, bgKey, bgTint, valueColor, iconColor, labelColor)
    x = snap(x)
    y = snap(y)
    w = snap(w)
    h = snap(h)

    drawCellBackground(x, y, w, h, bgKey, bgTint)

    local iconZoneW = layout.iconZoneW
    local iconSize = layout.infoIconSize
    local iconX = snap(x + w - iconZoneW + (iconZoneW - iconSize) * 0.5)
    local iconY = snap(y + (h - iconSize) * 0.5)
    local dividerX = snap(x + w - iconZoneW)
    local textLeft = snap(x + layout.padX)
    local textRight = snap(dividerX - math.max(2, layout.padX))
    local midY = snap(y + h * 0.5)
    local bottomY = snap(y + h - layout.padY)
    local textCol = valueColor or { 255, 255, 255 }
    local labCol = labelColor or textCol
    local icCol = iconColor or { 255, 255, 255 }
    local labelText = label and tostring(label) or ""
    if labelText ~= "" then
        labelText = string.upper(labelText)
    end

    dxDrawRectangle(dividerX, snap(y + layout.padY), 1, h - layout.padY * 2, rgba(icCol, CONFIG.infoDividerAlpha), false)

    if labelText ~= "" then
        local labAlpha = labelColor and 255 or CONFIG.labelAlpha
        drawHudText(
            labelText,
            textLeft, snap(y + layout.padY),
            textRight, midY,
            fonts.label or "default",
            "right", "bottom",
            rgba(labCol, labAlpha),
            false
        )
    end

    if value and value ~= "" then
        local font = (labelText == "") and (fonts.date or fonts.value) or (fonts.value or fonts.label)
        local top = (labelText ~= "") and midY or snap(y + layout.padY)
        local alignY = (labelText ~= "") and "top" or "center"
        local availW = math.max(8, textRight - textLeft)
        local fullW = measureTextWidth(value, font)
        local textScale = 1
        if fullW > availW and fullW > 0 then
            textScale = math.max(0.72, availW / fullW)
        end
        drawHudText(
            value,
            textLeft, top,
            textRight, bottomY,
            font or "default",
            "right", alignY,
            rgba(textCol, 255),
            false,
            textScale
        )
    end

    drawInfoIcon(textures[iconKey], iconX, iconY, iconSize, icCol)
end

--- Zona + frecuencia de radio (aprovecha el recuadro de fecha)
local function drawDateTimeCell(layout)
    local x = snap(layout.panelX)
    local y = snap(layout.panelY)
    local w = snap(layout.colWidths[1])
    local h = snap(layout.rowH)
    local zoneText, radioText, radioOn = getDateTimeParts()

    drawCellBackground(x, y, w, h, INFO_BACKGROUNDS.datetime)

    local iconSize = snap(math.max(layout.infoIconSize, 18 * uiScale))
    local iconX = snap(x + layout.padX)
    local iconY = snap(y + (h - iconSize) * 0.5)
    local textLeft = snap(iconX + iconSize + 6)
    local textRight = snap(x + w - layout.padX)
    local midY = snap(y + h * 0.5)
    local availW = math.max(8, textRight - textLeft)

    local iconTex = (radioOn and textures.radio) or textures.zona or textures.calendario
    drawInfoIcon(iconTex, iconX, iconY, iconSize, CONFIG.clockIconColor)

    local zoneFont = fonts.date or fonts.value or "default"
    local radioFont = fonts.dateSub or fonts.label or "default"
    local zoneScale = 1
    local zoneW = measureTextWidth(zoneText, zoneFont)
    if zoneW > availW and zoneW > 0 then
        zoneScale = math.max(0.72, availW / zoneW)
    end

    drawHudText(
        zoneText,
        textLeft, snap(y + layout.padY - 1),
        textRight, midY,
        zoneFont,
        "left", "bottom",
        tocolor(255, 255, 255, 245),
        false,
        zoneScale
    )
    drawHudText(
        radioText,
        textLeft, midY,
        textRight, snap(y + h - layout.padY + 1),
        radioFont,
        "left", "top",
        radioOn and tocolor(120, 200, 255, 230) or tocolor(170, 170, 176, 200)
    )
end

local function drawInfoCell(layout, col, row, label, value, iconKey, bgKey, bgTint, valueColor, iconColor, labelColor)
    local colIndex = col + 1
    local x = layout.panelX
    if col == 1 then
        x = x + layout.colWidths[1] + layout.colGap
    end
    local y = layout.panelY + row * (layout.rowH + layout.rowGap)
    local w = layout.colWidths[colIndex]
    local h = layout.rowH
    drawInfoCellRect(layout, x, y, w, h, label, value, iconKey, bgKey, bgTint, valueColor, iconColor, labelColor)
end

local function drawInfoPanel(layout)
    local voiceText, voiceColor, voiceIconColor, voiceLabelColor = getVoiceLabel()
    local row1Y = layout.panelY + layout.rowH + layout.rowGap
    local voiceBg = isSpeaking and INFO_BACKGROUNDS.voiceOn or INFO_BACKGROUNDS.voice

    drawDateTimeCell(layout)
    drawInfoCell(layout, 1, 0, "Banco", moneyCache.bankFmt, "banco", INFO_BACKGROUNDS.banco)
    drawInfoCellRect(layout, layout.panelX, row1Y, layout.idW, layout.rowH, "ID", getPlayerIdText(), "id", INFO_BACKGROUNDS.id)
    drawInfoCellRect(layout, layout.panelX + layout.idW + layout.idRowGap, row1Y, layout.dineroW, layout.rowH, "Dinero", moneyCache.cashFmt, "dinero", INFO_BACKGROUNDS.dinero)
    drawInfoCell(layout, 1, 1, "Voz", voiceText, "voice", voiceBg, nil, voiceColor, voiceIconColor, voiceLabelColor)
end

local function drawHexValueOnEdge(text, cx, cy, layout)
    local pad = layout.hexValuePad
    drawHudText(
        text,
        snap(cx - pad), snap(cy - pad),
        snap(cx + pad), snap(cy + pad),
        fonts.stat or fonts.value or "default",
        "center", "center"
    )
end

local function drawHexStat(stat, cx, cy, layout, percent)
    local hexSize = layout.hexSize
    local progress = clamp(percent, 0, 100) * 0.01
    local value = clamp(math.floor(percent + 0.5), 0, 100)
    local x = snap(cx - hexSize * 0.5)
    local y = snap(cy - hexSize * 0.5)
    local row = (scaledRow and isElement(scaledRow)) and scaledRow or textures.row

    if row then
        dxDrawImage(x, y, hexSize, hexSize, row, 0, 0, 0, rgba(CONFIG.trackColor, CONFIG.trackAlpha), false)

        local fillH = snap(hexSize * progress)
        if fillH >= hexSize then
            dxDrawImage(x, y, hexSize, hexSize, row, 0, 0, 0, rgba(stat.color, 255), false)
        elseif fillH > 0 then
            -- Section 1:1 sobre row ya escalado → sin blur por filtrado
            dxDrawImageSection(
                x, y + hexSize - fillH, hexSize, fillH,
                0, hexSize - fillH, hexSize, fillH,
                row, 0, 0, 0, rgba(stat.color, 255), false
            )
        end
    end

    local icon = textures[stat.id]
    if icon then
        local iconSize = layout.iconSize
        local ix = snap(cx - iconSize * 0.5)
        local iy = snap(cy - iconSize * 0.5)
        dxDrawImage(ix, iy, iconSize, iconSize, icon, 0, 0, 0, rgba(stat.color, 255), false)
    end

    if hexValueCache[stat.id] ~= value then
        hexValueCache[stat.id] = value
        hexValueCache[stat.id .. "_s"] = tostring(value)
    end
    drawHexValueOnEdge(
        hexValueCache[stat.id .. "_s"] or tostring(value),
        cx + layout.hexBadgeOffsetX,
        cy + layout.hexBadgeOffsetY,
        layout
    )
end

local function drawHudContent(layout, skipWeapon)
    drawInfoPanel(layout)

    if not skipWeapon and WeaponHud and WeaponHud.draw then
        WeaponHud.draw(
            layout.weaponX, layout.weaponY, layout.weaponW, layout.weaponH,
            fonts.value or fonts.date, WHITE
        )
    end

    local x = layout.hexStartX
    for i = 1, #STATS do
        local stat = STATS[i]
        local data = values[stat.id]
        drawHexStat(stat, x, layout.hexCenterY, layout, data and data.current or 0)
        x = x + layout.hexSize + layout.spacing
    end
end

local function rebuildHudRT()
    local layout = getLayoutCached()
    ensureScaledRow(layout.hexSize)

    local pad = snap(16 * uiScale)
    local x0 = layout.panelX
    local y0 = layout.panelY
    local hexRight = layout.hexStartX
        + (#STATS - 1) * (layout.hexSize + layout.spacing)
        + layout.hexSize * 0.5
        + pad
    local x1 = math.max(layout.rightEdge + pad, hexRight)
    local y1 = layout.hexCenterY + layout.hexSize * 0.5 + pad
    local w = snap(x1 - x0)
    local h = snap(y1 - y0)

    if not ensureHudRT(w, h) then
        -- Fallback sin RT
        drawingToRT = false
        rtOffsetX, rtOffsetY = 0, 0
        drawHudContent(layout, false)
        hudContentDirty = false
        return false
    end

    hudScreenX, hudScreenY = x0, y0
    dxSetRenderTarget(hudRT, true)
    dxSetBlendMode("modulate_add")
    drawingToRT = true
    rtOffsetX, rtOffsetY = x0, y0
    -- WeaponHud usa dx globales (sin offset RT); se pinta en pantalla tras el blit.
    drawHudContent(layout, true)
    drawingToRT = false
    rtOffsetX, rtOffsetY = 0, 0
    dxSetBlendMode("blend")
    dxSetRenderTarget()
    hudContentDirty = false
    return true
end

local function drawWeaponBarScreen()
    if not (WeaponHud and WeaponHud.draw) then
        return
    end
    local layout = getLayoutCached()
    if not layout or not layout.weaponW then
        return
    end
    WeaponHud.draw(
        layout.weaponX, layout.weaponY, layout.weaponW, layout.weaponH,
        fonts.value or fonts.date, WHITE
    )
end

local function drawHud()
    if not textures.row or not isElement(textures.row) then
        return
    end

    if hudRT and isElement(hudRT) then
        -- El RT ya tiene alpha premultiplicado vía modulate_add
        dxSetBlendMode("blend")
        _dxDrawImage(hudScreenX, hudScreenY, hudRTW, hudRTH, hudRT, 0, 0, 0, WHITE, false)
        drawWeaponBarScreen()
    else
        -- Fallback si el RT no pudo crearse
        drawHudContent(getLayoutCached(), false)
    end
end

local lastTick = getTickCount()

local function tickLogic()
    local now = getTickCount()

    if (now - lastScreenCheck) >= SCREEN_CHECK_MS then
        if refreshResponsive(false) then
            markHudDirty()
        end
    end

    if not isHudVisible() then
        lastTick = now
        return false
    end

    local dt = (now - lastTick) * 0.001
    if dt > 0.15 then
        dt = 0.15
    end
    lastTick = now

    if (now - lastMoneyPoll) >= CONFIG.moneyPollMs then
        pollMoney()
        lastMoneyPoll = now
    end

    if (now - lastPoll) >= CONFIG.pollMs then
        pollStats(false)
        lastPoll = now
    end

    getDateTimeParts()
    animateStats(dt)

    if WeaponHud and WeaponHud.update then
        WeaponHud.update()
    end

    if layoutDirty or hudContentDirty or not hudRT or not isElement(hudRT) then
        rebuildHudRT()
    end
    return true
end

addEventHandler("onClientPlayerWeaponSwitch", localPlayer, function()
    if WeaponHud and WeaponHud.forceUpdate then
        WeaponHud.forceUpdate()
    end
    markHudDirty()
end)

local function onRender()
    if not isHudVisible() then
        return
    end
    drawHud()
end

local function onLogicTimer()
    tickLogic()
end

local function hideNativeHud()
    setPlayerHudComponentVisible("health", false)
    setPlayerHudComponentVisible("armour", false)
    setPlayerHudComponentVisible("breath", false)
    setPlayerHudComponentVisible("money", false)
    setPlayerHudComponentVisible("clock", false)
    setPlayerHudComponentVisible("weapon", false)
    setPlayerHudComponentVisible("ammo", false)
end

function setHudAvanzadoVisible(state)
    visible = state and true or false
    markHudVisibilityDirty()
    markHudDirty()
    return true
end

function getHudAvanzadoVisible()
    return visible
end

--- Visibilidad real (login/selector/block + flag manual). Usado por el velocímetro.
function isHudAvanzadoShowing()
    return isHudVisible()
end

function setHudAvanzadoStat(statId, percent)
    local data = values[statId]
    if not data then
        return false
    end
    data.target = clamp(tonumber(percent) or 0, 0, 100)
    markHudDirty()
    return true
end

--- Rect del bloque HUD (para anclar inventario vertical_right, etc.)
function getHudAvanzadoRect()
    local layout = getLayoutCached()
    if not layout then
        return false
    end
    local x = layout.panelX
    local y = layout.panelY
    local w = layout.panelW
    local h = (layout.blockBottom or (layout.hexCenterY + layout.hexSize * 0.5)) - y
    return x, y, w, math.max(1, snap(h))
end

function getHudAvanzadoBottomY()
    local layout = getLayoutCached()
    if not layout then
        return false
    end
    return layout.blockBottom or snap(layout.hexCenterY + layout.hexSize * 0.5)
end

--[[
  Aliases HudPro — selector, ruleta, conce, paintball, inventory, etc.
  Mantienen compatibilidad con el nombre antiguo del HUD.
]]
function setHudProVisible(state)
    return setHudAvanzadoVisible(state)
end

function getHudProVisible()
    return getHudAvanzadoVisible()
end

function isHudProShowing()
    return isHudAvanzadoShowing()
end

function getHudProFullRect()
    return getHudAvanzadoRect()
end

--- Barra superior de info (fecha/banco/id/dinero/voz)
function getHudProBarRect()
    local layout = getLayoutCached()
    if not layout then
        return false
    end
    return layout.panelX, layout.panelY, layout.panelW, layout.panelH or layout.rowH
end

--- Barra de arma / puño (bajo los rows de info)
function getHudProWeaponRect()
    local layout = getLayoutCached()
    if not layout then
        return false
    end
    return layout.weaponX or layout.panelX,
        layout.weaponY or layout.panelY,
        layout.weaponW or layout.panelW,
        layout.weaponH or layout.rowH or 1
end

function setHudProStat(statId, percent)
    return setHudAvanzadoStat(statId, percent)
end

local function onHudSetVisibleEvent(state)
    setHudAvanzadoVisible(state ~= false)
end

addEvent("hudPro:setVisible", true)
addEventHandler("hudPro:setVisible", root, onHudSetVisibleEvent)

addEvent("hudavanzado:setVisible", true)
addEventHandler("hudavanzado:setVisible", root, onHudSetVisibleEvent)

addEvent("hudPro:refreshWallet", true)
addEventHandler("hudPro:refreshWallet", root, function()
    pollMoney()
    markHudDirty()
end)

addEventHandler("onClientPlayerVoiceStart", root, function()
    if source == localPlayer then
        isSpeaking = true
        markLayoutDirty()
    end
end)

addEventHandler("onClientPlayerVoiceStop", root, function()
    if source == localPlayer then
        if not (getKeyState("z") or getKeyState("Z")) then
            isSpeaking = false
            markLayoutDirty()
        end
    end
end)

bindKey("z", "down", function()
    isSpeaking = true
    markLayoutDirty()
end)
bindKey("z", "up", function()
    isSpeaking = false
    markLayoutDirty()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    syncVoiceEstadoFromData()
    refreshResponsive(true)
    pollStats(true)
    pollMoney()
    hideNativeHud()
    loadStatusFont()
    layoutStatusBar()
    statusBar.fpsTick = getTickCount()
    statusBar.pingTick = 0
    statusBar.timeTick = 0
    tickStatusBar(statusBar.fpsTick)
    if WeaponHud then
        if WeaponHud.setDirtyCallback then
            WeaponHud.setDirtyCallback(markHudDirty)
        end
        if WeaponHud.load then
            WeaponHud.load()
        end
        if WeaponHud.update then
            WeaponHud.update()
        end
    end
    markHudDirty()
    if isTimer(updateTimer) then
        killTimer(updateTimer)
    end
    -- Lógica fuera del render (poll/anim); el render solo blitea el RT
    updateTimer = setTimer(onLogicTimer, 180, 0)
    addEventHandler("onClientRender", root, onRender, false, "low-5")
    if not statusRenderAttached then
        addEventHandler("onClientRender", root, onStatusRender, false, "low-9")
        statusRenderAttached = true
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    removeEventHandler("onClientRender", root, onRender)
    if statusRenderAttached then
        removeEventHandler("onClientRender", root, onStatusRender)
        statusRenderAttached = false
    end
    if isTimer(updateTimer) then
        killTimer(updateTimer)
    end
    updateTimer = nil
    destroyResources()
end)

addEventHandler("onClientRestore", root, function(didClear)
    destroyRenderCaches()
    loadStatusFont()
    layoutStatusBar()
    refreshResponsive(true)
    markHudDirty()
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
    if dataName == "characterID"
        or dataName == "selector:visible"
        or dataName == "login:visible"
        or dataName == "crp:blockGameplayHud" then
        markHudVisibilityDirty()
        markHudDirty()
    end
    if dataName == "characterID" or dataName == "playerid"
        or dataName == "hambre" or dataName == "hunger" or dataName == "fome"
        or dataName == "sed" or dataName == "sede" or dataName == "thirst"
        or dataName == "voice:Estado" then
        pollStats(false)
        markHudDirty()
    end
    if dataName == "voice:Estado" then
        syncVoiceEstadoFromData()
        markLayoutDirty()
    end
    if dataName == "radio:Estado" or dataName == "radio:FrecuenciaActiva" then
        getZoneRadioParts(true)
        markHudDirty()
    end
    if dataName == "playerid" then
        markLayoutDirty()
    end
    for i = 1, #CONFIG.bankDataKeys do
        if dataName == CONFIG.bankDataKeys[i] then
            pollMoney()
            break
        end
    end
end)

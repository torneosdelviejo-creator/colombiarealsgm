--[[ crp_chat — chat custom (IPB-friendly) + selector de canal ]]

local CFG = ChatConfig
local D = CFG.design
local CHANNELS = {}

local sx, sy = guiGetScreenSize()
local scale = 1
local userChatScaleMul = 1
local userTextScaleMul = 1
local userAlwaysVisible = false
local userPosition = "topleft"
local userFontPack = nil

local messages = {}
local messageLog = {} -- mensajes originales para re-envolver al cambiar escala/fuente
local scrollOffset = 0
local inputOpen = false
local inputBuffer = ""
local caretPos = 1
local chatVisible = false -- oculto hasta tener personaje (login/selector)
local hiddenByAuth = true -- true hasta salir de login/selector con personaje
local lastActivity = 0
local caretBlink = 0

local sentHistory = {}
local historyIndex = 0
local historyDraft = ""
local HISTORY_MAX = 40

local renderBound = false
local ASSET = "assets/"
local MAX_LEN = 128
local FONT_MSG = "default"
local FONT_ICON = "default-bold"
local FONT_CH = "default"
local fontElems = {}
local swallowOpenChar = nil
local swallowUntil = 0
local acceptChars = false
local acceptCharsTimer = nil

local channelIndex = 1
local channelMenuOpen = false
local channelMenuScroll = 0
local inputScrollX = 0
local channelBeforeSlash = nil
local ephemeralChannelId = nil

-- Forward decls (evita setBuffer nil al elegir canal)
local setBuffer
local renderChat
local maxScroll
local rebuildLayout
local loadFonts
local applyUserPrefs
local rebuildWrappedMessages

local L = nil
local tex = {}
local visLines = 1
local lastFontScale = -1

-- Cache idle: un solo blit/frame (misma UI, mucho menos IPB)
local chatRT = nil
local chatDirty = true
local rtW, rtH = 0, 0
-- Cache del menú de canales (solo se rebakea al abrir / scroll / cambio de lista)
local dropRT = nil
local dropDirty = true
local dropRtW, dropRtH = 0, 0
local dropBlit = nil -- { x,y,w,h }
local COL_WHITE = tocolor(255, 255, 255, 255)
local inputViewKey = nil
local inputViewText = ""
local inputViewCol = COL_WHITE
local inputSliceStart = 1
local holdAction = nil
local holdNext = 0
local hoverCache = { ch = false, send = false, tick = 0 }

ChatUI = ChatUI or {}

local function markChatDirty()
    chatDirty = true
end

local function markDropDirty()
    dropDirty = true
end

ChatUI.markDirty = markChatDirty

local function destroyChatRT()
    if isElement(chatRT) then
        destroyElement(chatRT)
    end
    chatRT = nil
    rtW, rtH = 0, 0
    chatDirty = true
end

local function destroyDropRT()
    if isElement(dropRT) then
        destroyElement(dropRT)
    end
    dropRT = nil
    dropRtW, dropRtH = 0, 0
    dropBlit = nil
    dropDirty = true
end

local function ensureChatRT()
    if not L then return nil end
    if isElement(chatRT) and rtW == L.w and rtH == L.h then
        return chatRT
    end
    destroyChatRT()
    chatRT = dxCreateRenderTarget(L.w, L.h, true)
    rtW, rtH = L.w, L.h
    chatDirty = true
    return chatRT
end

local function findChannelIndex(id)
    if not id then return 1 end
    for i = 1, #CHANNELS do
        if CHANNELS[i].id == id then
            return i
        end
    end
    return 1
end

local function currentChannel()
    return CHANNELS[channelIndex] or CHANNELS[1]
end

--- Si el texto empieza con /, es comando (en IC, Facebook, etc.)
local function isSlashCommand(text)
    text = tostring(text or ""):gsub("^%s+", "")
    return text:sub(1, 1) == "/"
end

--- Al escribir "/" en IC u otro canal, muestra "Comando" en el selector
local function syncCommandChannelFromBuffer()
    if not inputOpen then return end
    if isSlashCommand(inputBuffer) then
        if not channelBeforeSlash then
            channelBeforeSlash = channelIndex
        end
        local idx = findChannelIndex("cmd")
        if idx and CHANNELS[idx] and channelIndex ~= idx then
            channelIndex = idx
            inputViewKey = nil
        end
    elseif channelBeforeSlash then
        channelIndex = channelBeforeSlash
        channelBeforeSlash = nil
        inputViewKey = nil
    end
end

local function applyChannelPrefix()
    local ch = currentChannel()
    if not ch then return end
    local pref = tostring(ch.prefix or "")
    if pref ~= "" then
        if inputBuffer == "" or inputBuffer == "/" then
            setBuffer(pref)
        end
    end
end

local function setChannelById(id)
    channelIndex = findChannelIndex(id or CFG.defaultChannel or "ic")
    channelMenuOpen = false
    channelBeforeSlash = nil
    if inputOpen then
        applyChannelPrefix()
    end
end

local function touchActivity()
    lastActivity = getTickCount()
    if chatVisible or inputOpen then
        if not renderBound then
            addEventHandler("onClientRender", root, renderChat, true, "low-5")
            renderBound = true
        end
    end
end

local function cycleChannel(dir)
    if #CHANNELS == 0 then return end
    channelIndex = channelIndex + (dir or 1)
    if channelIndex < 1 then channelIndex = #CHANNELS end
    if channelIndex > #CHANNELS then channelIndex = 1 end
    channelMenuOpen = false
    channelBeforeSlash = nil
    if inputOpen then
        local ch = currentChannel()
        if ch and ch.prefix then
            setBuffer(tostring(ch.prefix))
        elseif inputBuffer == "/" then
            setBuffer("")
        end
    end
    touchActivity()
end

local function rebuildChannels()
    local prevId = (CHANNELS[channelIndex] and CHANNELS[channelIndex].id) or (CFG.defaultChannel or "ic")
    if ChatPrefs and ChatPrefs.buildChannelList then
        CHANNELS = ChatPrefs.buildChannelList()
    else
        CHANNELS = CFG.channels or {}
    end
    if #CHANNELS == 0 then
        CHANNELS = CFG.channels or {}
    end
    if ephemeralChannelId then
        local found = false
        for i = 1, #CHANNELS do
            if CHANNELS[i].id == ephemeralChannelId then
                found = true
                break
            end
        end
        if not found then
            local src = CFG.channels or {}
            for i = 1, #src do
                if src[i].id == ephemeralChannelId then
                    local cmdIdx = findChannelIndex("cmd")
                    if CHANNELS[cmdIdx] and CHANNELS[cmdIdx].id == "cmd" then
                        table.insert(CHANNELS, cmdIdx, src[i])
                    else
                        CHANNELS[#CHANNELS + 1] = src[i]
                    end
                    break
                end
            end
        end
    end
    channelIndex = findChannelIndex(prevId)
    if channelIndex < 1 or channelIndex > #CHANNELS then
        channelIndex = findChannelIndex(CFG.defaultChannel or "ic")
    end
    local visible = L and L.dropMax or 8
    channelMenuScroll = math.max(0, math.min(channelMenuScroll, math.max(0, #CHANNELS - visible)))
end

local function ensureHotkeyChannel(id)
    id = tostring(id or "")
    if id == "" then
        return
    end
    ephemeralChannelId = id
    local found = false
    for i = 1, #CHANNELS do
        if CHANNELS[i].id == id then
            found = true
            break
        end
    end
    if not found then
        local src = CFG.channels or {}
        for i = 1, #src do
            if src[i].id == id then
                local cmdIdx = findChannelIndex("cmd")
                if CHANNELS[cmdIdx] and CHANNELS[cmdIdx].id == "cmd" then
                    table.insert(CHANNELS, cmdIdx, src[i])
                else
                    CHANNELS[#CHANNELS + 1] = src[i]
                end
                break
            end
        end
    end
end

local function resolveChatPosition(posId, sw, sh, w, h)
    local m = math.max(8, math.floor(28 * scale + 0.5))
    posId = tostring(posId or "topleft")
    if posId == "topcenter" then
        return math.floor((sw - w) * 0.5), m
    elseif posId == "topright" then
        return sw - w - m, m
    elseif posId == "midleft" then
        return m, math.floor((sh - h) * 0.5)
    elseif posId == "bottomleft" then
        return m, sh - h - m
    end
    return m, m
end

applyUserPrefs = function()
    if not ChatPrefs then
        return
    end
    userChatScaleMul = ChatPrefs.getChatScaleMul and ChatPrefs.getChatScaleMul() or 1
    userTextScaleMul = ChatPrefs.getTextScaleMul and ChatPrefs.getTextScaleMul() or 1
    userAlwaysVisible = ChatPrefs.isAlwaysVisible and ChatPrefs.isAlwaysVisible() or false
    userPosition = ChatPrefs.getPositionId and ChatPrefs.getPositionId() or "topleft"
    userFontPack = ChatPrefs.getFontPack and ChatPrefs.getFontPack() or nil
    rebuildChannels()
    lastFontScale = -1
    rebuildLayout()
    loadFonts()
    destroyChatRT()
    markChatDirty()
    touchActivity()
end

channelIndex = 1

local function utf8Next(s, i)
    if i > #s then return i end
    local b = s:byte(i)
    if not b then return i end
    if b < 0x80 then return i + 1
    elseif b < 0xE0 then return i + 2
    elseif b < 0xF0 then return i + 3 end
    return i + 4
end

local function utf8Prev(s, i)
    if i <= 1 then return 1 end
    i = i - 1
    while i > 1 do
        local b = s:byte(i)
        if not b or b < 0x80 or b >= 0xC0 then break end
        i = i - 1
    end
    return i
end

local function clampCaret()
    local maxPos = #inputBuffer + 1
    if caretPos < 1 then caretPos = 1
    elseif caretPos > maxPos then caretPos = maxPos end
end

setBuffer = function(text, caret)
    inputBuffer = tostring(text or "")
    if #inputBuffer > MAX_LEN then
        inputBuffer = inputBuffer:sub(1, MAX_LEN)
    end
    caretPos = caret or (#inputBuffer + 1)
    clampCaret()
    caretBlink = getTickCount()
    inputScrollX = 0
    inputViewKey = nil
    syncCommandChannelFromBuffer()
end

local function insertAtCaret(char)
    if #inputBuffer + #char > MAX_LEN then return end
    inputBuffer = inputBuffer:sub(1, caretPos - 1) .. char .. inputBuffer:sub(caretPos)
    caretPos = caretPos + #char
    clampCaret()
    caretBlink = getTickCount()
    inputViewKey = nil
    syncCommandChannelFromBuffer()
end

local function backspaceAtCaret()
    if caretPos <= 1 then return end
    local prev = utf8Prev(inputBuffer, caretPos)
    inputBuffer = inputBuffer:sub(1, prev - 1) .. inputBuffer:sub(caretPos)
    caretPos = prev
    clampCaret()
    caretBlink = getTickCount()
    inputViewKey = nil
    syncCommandChannelFromBuffer()
end

local function deleteAtCaret()
    if caretPos > #inputBuffer then return end
    local nxt = utf8Next(inputBuffer, caretPos)
    inputBuffer = inputBuffer:sub(1, caretPos - 1) .. inputBuffer:sub(nxt)
    clampCaret()
    caretBlink = getTickCount()
    inputViewKey = nil
    syncCommandChannelFromBuffer()
end

local function beginHold(action)
    holdAction = action
    holdNext = getTickCount() + 380
end

local function tickInputHold()
    if not inputOpen or not holdAction or channelMenuOpen then
        return
    end
    local down = false
    if holdAction == "backspace" then
        down = getKeyState("backspace")
    elseif holdAction == "delete" then
        down = getKeyState("delete")
    elseif holdAction == "left" then
        down = getKeyState("arrow_l") or getKeyState("left")
    elseif holdAction == "right" then
        down = getKeyState("arrow_r") or getKeyState("right")
    end
    if not down then
        holdAction = nil
        return
    end
    local now = getTickCount()
    if now < holdNext then
        return
    end
    if holdAction == "backspace" then
        backspaceAtCaret()
        historyIndex = 0
    elseif holdAction == "delete" then
        deleteAtCaret()
        historyIndex = 0
    elseif holdAction == "left" then
        caretPos = utf8Prev(inputBuffer, caretPos)
        clampCaret()
        caretBlink = now
        inputViewKey = nil
    elseif holdAction == "right" then
        if caretPos <= #inputBuffer then
            caretPos = utf8Next(inputBuffer, caretPos)
        end
        clampCaret()
        caretBlink = now
        inputViewKey = nil
    end
    holdNext = now + 32
    touchActivity()
end

local function pushHistory(text)
    if text == "" or sentHistory[1] == text then return end
    table.insert(sentHistory, 1, text)
    while #sentHistory > HISTORY_MAX do
        sentHistory[#sentHistory] = nil
    end
end

local function historyUp()
    if #sentHistory == 0 then return end
    if historyIndex == 0 then historyDraft = inputBuffer end
    if historyIndex < #sentHistory then
        historyIndex = historyIndex + 1
        setBuffer(sentHistory[historyIndex])
    end
end

local function historyDown()
    if historyIndex <= 0 then return end
    historyIndex = historyIndex - 1
    if historyIndex == 0 then
        setBuffer(historyDraft)
    else
        setBuffer(sentHistory[historyIndex])
    end
end

local function px(v)
    return math.floor(v * scale + 0.5)
end

rebuildLayout = function()
    sx, sy = guiGetScreenSize()
    local base = math.max(0.7, math.min(1.35, math.min(sx / D.refW, sy / D.refH)))
    scale = math.max(0.55, math.min(1.55, base * (userChatScaleMul or 1)))
    local w, h = px(D.w), px(D.h)
    local x, y = resolveChatPosition(userPosition, sx, sy, w, h)
    local pad, inputH = px(D.pad), px(D.inputH)
    local btnSend, gap = px(D.btnSend), px(D.gap)
    local channelW = px(D.channelW or 108)
    local barY = y + h - pad - inputH
    local sendX = x + w - pad - btnSend
    local channelX = x + pad
    local inputX = channelX + channelW + gap
    local inputW = sendX - gap - inputX
    local msgY = y + pad
    local msgH = barY - gap - msgY
    local lineH = px(CFG.lineHeight)
    local av = CFG.avatars or {}
    local avatarSize = (av.enabled ~= false) and px(tonumber(av.size) or 20) or 0
    local avatarGap = (avatarSize > 0) and px(tonumber(av.gap) or 6) or 0
    L = {
        x = x, y = y, w = w, h = h,
        msgX = x + pad, msgY = msgY, msgW = w - pad * 2 - px(10), msgH = msgH,
        inputX = inputX, inputY = barY, inputW = inputW, inputH = inputH,
        sendX = sendX, sendY = barY, sendW = btnSend, sendH = inputH,
        channelX = channelX, channelY = barY, channelW = channelW, channelH = inputH,
        scrollX = x + w - pad - px(4), scrollY = msgY, scrollH = msgH,
        lineH = lineH,
        inputPad = px(10),
        avatarSize = avatarSize,
        avatarGap = avatarGap,
        dropRowH = px(D.dropdownRowH or 28),
        dropMax = tonumber(D.dropdownMax) or 8,
    }
    visLines = math.max(1, math.floor(msgH / lineH))
    if rebuildWrappedMessages then
        rebuildWrappedMessages()
    end
    markChatDirty()
    if isElement(chatRT) and (rtW ~= L.w or rtH ~= L.h) then
        destroyChatRT()
    end
end

local function destroyFonts()
    for _, f in pairs(fontElems) do
        if isElement(f) then
            destroyElement(f)
        end
    end
    fontElems = {}
    FONT_MSG = "default"
    FONT_ICON = "default-bold"
    FONT_CH = "default"
    lastFontScale = -1
end

loadFonts = function()
    local F = CFG.fonts or {}
    local pack = userFontPack
    local msgPath = (pack and pack.message) or F.message
    local chPath = (pack and pack.channel) or F.channel
    local boldPath = (pack and pack.bold) or F.bold
    local textMul = userTextScaleMul or 1
    local fontKey = scale * 1000 + textMul * 100 + (#tostring(msgPath or ""))
    local function make(path, size, fallback)
        if not path or path == "" or not fileExists(path) then
            return fallback
        end
        local pxSize = math.max(8, math.floor((tonumber(size) or 11) * scale * textMul + 0.5))
        local f = dxCreateFont(path, pxSize, false, "antialiased")
        if isElement(f) then
            fontElems[#fontElems + 1] = f
            return f
        end
        return fallback
    end
    if math.abs(fontKey - lastFontScale) <= 0.5 and FONT_MSG ~= "default" then
        return
    end
    destroyFonts()
    FONT_MSG = make(msgPath, F.messageSize, "default")
    FONT_CH = make(chPath, F.channelSize, FONT_MSG)
    FONT_ICON = make(boldPath, F.boldSize, "default-bold")
    lastFontScale = fontKey
    if rebuildWrappedMessages then
        rebuildWrappedMessages()
    end
end

local function loadTextures()
    local names = {
        "panel", "messages_bg", "input", "input_focus",
        "btn_send", "btn_send_hover", "btn_extra", "btn_extra_hover",
        "scroll_track", "scroll_thumb",
        "select_btn", "select_btn_hover", "select_btn_open",
        "select_menu", "select_row", "select_row_hover", "select_row_active",
        "select_chevron", "select_arrow_up", "select_arrow_down",
        "icon_send", "icon_scroll_up", "icon_scroll_down",
    }
    for i = 1, #names do
        local n = names[i]
        local path = ASSET .. n .. ".png"
        if fileExists(path) then
            if isElement(tex[n]) then destroyElement(tex[n]) end
            tex[n] = dxCreateTexture(path, "argb", false, "clamp")
        end
    end
end

local function destroyTextures()
    for k, t in pairs(tex) do
        if isElement(t) then destroyElement(t) end
        tex[k] = nil
    end
    destroyChatRT()
    destroyDropRT()
end

local function img(name, x, y, w, h, color)
    local t = tex[name]
    if t then
        dxDrawImage(x, y, w, h, t, 0, 0, 0, color, false)
        return true
    end
    return false
end

local function stripColorCodes(text)
    return tostring(text or ""):gsub("#%x%x%x%x%x%x", "")
end

local function lastColorCode(text)
    local last = ""
    for code in tostring(text or ""):gmatch("#%x%x%x%x%x%x") do
        last = code
    end
    return last
end

local function measureChatText(text)
    return dxGetTextWidth(tostring(text or ""), 1, FONT_MSG or "default", true)
end

--- Avanza un carácter UTF-8 o un bloque #RRGGBB completo (no partir códigos de color).
local function nextChatToken(s, i)
    if i > #s then
        return i
    end
    if s:sub(i, i) == "#" then
        local code = s:sub(i, i + 6)
        if code:match("^#%x%x%x%x%x%x$") then
            return i + 7
        end
    end
    return utf8Next(s, i)
end

local function wrapText(text, maxWidth)
    text = tostring(text or "")
    maxWidth = math.max(12, tonumber(maxWidth) or 12)
    if text == "" then
        return { "" }
    end
    if measureChatText(text) <= maxWidth then
        return { text }
    end

    local lines = {}
    local current = ""
    local i = 1
    local n = #text

    while i <= n do
        local nxt = nextChatToken(text, i)
        local token = text:sub(i, nxt - 1)
        local trial = current .. token

        if current ~= "" and measureChatText(trial) > maxWidth then
            -- Preferir cortar en el último espacio de la línea actual
            local spacePos = current:match("^.*()%s")
            if spacePos and spacePos > 1 then
                local left = current:sub(1, spacePos - 1)
                local right = current:sub(spacePos + 1)
                lines[#lines + 1] = left
                local carry = lastColorCode(left)
                current = (carry ~= "" and carry or "") .. right .. token
            else
                lines[#lines + 1] = current
                local carry = lastColorCode(current)
                if token:match("^%s+$") then
                    current = carry ~= "" and carry or ""
                else
                    current = (carry ~= "" and carry or "") .. token
                end
            end

            -- Si tras el corte sigue sin caber (palabra muy larga), partir por tokens
            while current ~= "" and measureChatText(current) > maxWidth do
                local chunk = ""
                local ci = 1
                while ci <= #current do
                    local cn = nextChatToken(current, ci)
                    local part = current:sub(ci, cn - 1)
                    local try = chunk .. part
                    if chunk ~= "" and measureChatText(try) > maxWidth then
                        break
                    end
                    chunk = try
                    ci = cn
                end
                if chunk == "" then
                    -- Evitar bucle: forzar al menos un token
                    local cn = nextChatToken(current, 1)
                    chunk = current:sub(1, cn - 1)
                    current = current:sub(cn)
                else
                    current = current:sub(#chunk + 1)
                end
                lines[#lines + 1] = chunk
                local carry = lastColorCode(chunk)
                if carry ~= "" and current ~= "" and not current:match("^#%x%x%x%x%x%x") then
                    current = carry .. current
                end
            end
        else
            current = trial
        end
        i = nxt
    end

    if current ~= "" then
        lines[#lines + 1] = current
    end
    if #lines == 0 then
        lines[1] = text
    end
    return lines
end

local function detachRender()
    if renderBound then
        removeEventHandler("onClientRender", root, renderChat)
        renderBound = false
    end
end

--- /an, /ann, /entorno: nunca avatar de Discord de una persona
local function shouldSkipPersonAvatar(text)
    local plain = tostring(text or ""):gsub("#%x%x%x%x%x%x", "")
    if plain == "" then
        return false
    end
    local upper = plain:upper()
    -- /an: "[ ANONIMO]:" o "[VISTA STAFF ANONIMO]"
    if upper:find("ANONIMO", 1, true) and plain:find("[", 1, true) then
        return true
    end
    -- /ann: "[Anuncio] Nombre: ..."
    if plain:find("[Anuncio]", 1, true) or upper:find("[ANUNCIO]", 1, true) then
        return true
    end
    -- /ann público: "*** mensaje ***"
    if plain:match("^%*%*%*.+%*%*%*%s*$") then
        return true
    end
    -- /entorno: "[ENTORNOS STAFF]" o "[Vieja Chismosa]"
    if upper:find("ENTORNOS STAFF", 1, true) or plain:find("Vieja Chismosa", 1, true) then
        return true
    end
    return false
end

local NEAR_SPEAK_SQ = 45 * 45

local function viewerKnowsCharacter(characterID)
    characterID = tonumber(characterID)
    if not characterID then
        return false
    end
    local known = getElementData(localPlayer, "crp_known")
    if type(known) ~= "table" then
        return false
    end
    return known[characterID] == true or known[tostring(characterID)] == true
end

local function playerIsNear(player)
    if getElementDimension(player) ~= getElementDimension(localPlayer) then
        return false
    end
    if getElementInterior(player) ~= getElementInterior(localPlayer) then
        return false
    end
    local x, y, z = getElementPosition(localPlayer)
    local px, py, pz = getElementPosition(player)
    local dx, dy, dz = px - x, py - y, pz - z
    return (dx * dx + dy * dy + dz * dz) <= NEAR_SPEAK_SQ
end

local function hashOf(player)
    local code = tostring(getElementData(player, "idUnico") or ""):upper()
    if code:match("^[A-Z][A-Z][A-Z]$") then
        return "#" .. code
    end
    local cid = tonumber(getElementData(player, "characterID"))
    if cid then
        return "#" .. tostring(cid)
    end
    return nil
end

local function speakerUsesName(plain, name)
    if plain:find("[ IC ] " .. name .. " dice:", 1, true) then
        return true
    end
    if plain:find(name .. " susurra:", 1, true) then
        return true
    end
    if plain:find(name .. " grita:", 1, true) then
        return true
    end
    if plain:find("[OOC -", 1, true) or plain:find("[STAFF - OOC", 1, true) then
        if plain:find("] " .. name .. ": ((", 1, true) then
            return true
        end
        if plain:find("] " .. name .. " [", 1, true) then
            return true
        end
    end
    return false
end

local function maskUnknownSpeakers(text)
    local plain = text:gsub("#%x%x%x%x%x%x", "")
    local localSpeech = plain:find("[ IC ]", 1, true)
        or plain:find(" susurra:", 1, true)
        or plain:find(" grita:", 1, true)
        or plain:find("[OOC -", 1, true)
        or plain:find("[STAFF - OOC", 1, true)
    if not localSpeech or plain:find("ANUNCIO GLOBAL", 1, true) then
        return text
    end

    local list = {}
    for _, player in ipairs(getElementsByType("player", root, true)) do
        if player ~= localPlayer and playerIsNear(player) and not viewerKnowsCharacter(getElementData(player, "characterID")) then
            local name = (getPlayerName(player) or ""):gsub("_", " ")
            local hash = hashOf(player)
            if #name >= 2 and hash and speakerUsesName(plain, name) then
                list[#list + 1] = { name = name, hash = hash, len = #name }
            end
        end
    end
    table.sort(list, function(a, b)
        return a.len > b.len
    end)
    for i = 1, #list do
        local entry = list[i]
        local at = text:find(entry.name, 1, true)
        if at then
            text = text:sub(1, at - 1) .. entry.hash .. text:sub(at + entry.len)
            plain = text:gsub("#%x%x%x%x%x%x", "")
        end
    end
    return text
end

local function addMessage(text, r, g, b)
    if not L then rebuildLayout() end
    text = maskUnknownSpeakers(tostring(text or ""))
    r = tonumber(r) or 255
    g = tonumber(g) or 255
    b = tonumber(b) or 255

    local userID = nil
    if not shouldSkipPersonAvatar(text) then
        userID = ChatAvatars and ChatAvatars.resolveUserID and ChatAvatars.resolveUserID(text) or nil
    end
    if userID and L.avatarSize and L.avatarSize > 0 and ChatAvatars.request then
        ChatAvatars.request(userID)
    end

    local maxM = CFG.maxMessages or 80
    messageLog[#messageLog + 1] = { text = text, r = r, g = g, b = b, userID = userID }
    while #messageLog > maxM do
        table.remove(messageLog, 1)
    end

    local indent = 0
    if userID and L.avatarSize and L.avatarSize > 0 then
        indent = L.avatarSize + (L.avatarGap or 0)
    end
    local lines = wrapText(text, L.msgW - 4 - indent)
    for i = 1, #lines do
        messages[#messages + 1] = {
            text = lines[i],
            r = r, g = g, b = b,
            userID = (i == 1) and userID or nil,
        }
    end
    while #messages > maxM * 3 do
        table.remove(messages, 1)
    end
    markChatDirty()
    touchActivity()
end

rebuildWrappedMessages = function()
    if not L then return end
    messages = {}
    for _, entry in ipairs(messageLog) do
        local indent = 0
        if entry.userID and L.avatarSize and L.avatarSize > 0 then
            indent = L.avatarSize + (L.avatarGap or 0)
        end
        local lines = wrapText(entry.text, L.msgW - 4 - indent)
        for i = 1, #lines do
            messages[#messages + 1] = {
                text = lines[i],
                r = entry.r, g = entry.g, b = entry.b,
                userID = (i == 1) and entry.userID or nil,
            }
        end
    end
    markChatDirty()
end

maxScroll = function()
    return math.max(0, #messages - visLines)
end

local function cursorIn(cx, cy, x, y, w, h)
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function colRGB(key, a)
    local c = CFG.colors and CFG.colors[key]
    if not c then return tocolor(255, 255, 255, a or 255) end
    return tocolor(c[1], c[2], c[3], a or 255)
end

local function setInputOpen(state, openKey)
    inputOpen = state == true
    channelMenuOpen = false
    channelBeforeSlash = nil
    if isTimer(acceptCharsTimer) then
        killTimer(acceptCharsTimer)
        acceptCharsTimer = nil
    end
    if inputOpen then
        setBuffer("")
        historyIndex = 0
        historyDraft = ""
        holdAction = nil
        acceptChars = false
        markChatDirty()
        destroyDropRT()
        if type(openKey) == "string" and openKey ~= "" then
            swallowOpenChar = openKey:lower():sub(1, 1)
            swallowUntil = getTickCount() + 150
        else
            swallowOpenChar = nil
            swallowUntil = 0
        end
        acceptCharsTimer = setTimer(function()
            acceptChars = true
            acceptCharsTimer = nil
        end, 50, 1)
        guiSetInputMode("no_binds")
        showCursor(true)
        touchActivity()
    else
        acceptChars = false
        swallowOpenChar = nil
        swallowUntil = 0
        holdAction = nil
        setBuffer("")
        historyIndex = 0
        historyDraft = ""
        guiSetInputMode("allow_binds")
        showCursor(false)
        destroyDropRT()
        if ephemeralChannelId then
            ephemeralChannelId = nil
            rebuildChannels()
            markChatDirty()
        end
        touchActivity()
    end
end

local function buildOutgoing(text)
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    -- Cualquier canal (IC incluido): si empieza con / es comando puro
    if isSlashCommand(text) then
        return text, 0
    end
    local ch = currentChannel()
    if not ch then
        return text, 0
    end
    if ch.raw then
        local pref = tostring(ch.prefix or "")
        if pref ~= "" and text:sub(1, #pref) ~= pref then
            return pref .. text, 0
        end
        return text, 0
    end
    if ch.command and ch.command ~= "" then
        return "/" .. tostring(ch.command) .. " " .. text, 0
    end
    local mode = tonumber(ch.mode) or 0
    if mode ~= 0 and mode ~= 1 and mode ~= 2 then
        mode = 0
    end
    return text, mode
end

function ChatUI.submit()
    if not inputOpen then return end
    local text = (inputBuffer or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local out, mode = buildOutgoing(text)
    setInputOpen(false)
    channelBeforeSlash = nil
    if text == "" then return end
    pushHistory(text)

    -- Comando: nunca se manda como IC
    if isSlashCommand(out) then
        local cmd, rest = out:match("^/(%S+)%s*(.*)$")
        if not cmd or cmd == "" then
            touchActivity()
            return
        end
        -- 1) cliente (/antilag, /fpsboost, …)
        if executeCommandHandler(cmd, rest or "") then
            touchActivity()
            return
        end
        -- 2) server (/b, /me, /entorno, …)
        triggerServerEvent("crp_chat:send", resourceRoot, out, 0)
        touchActivity()
        return
    end

    triggerServerEvent("crp_chat:send", resourceRoot, out, mode)
    touchActivity()
end

local function computeAlpha()
    if inputOpen then return 255 end
    if not chatVisible then return 0 end
    if userAlwaysVisible then return 255 end
    local idle = getTickCount() - lastActivity
    local fadeIdle = CFG.fadeIdleMs or 8000
    local fadeAnim = CFG.fadeAnimMs or 350
    if idle < fadeIdle then return 255 end
    local t = (idle - fadeIdle) / fadeAnim
    if t >= 1 then return 0 end
    return math.floor(255 * (1 - t))
end

local function scrollChannelMenu(dir)
    if not channelMenuOpen then return false end
    local visible = L and L.dropMax or 8
    local maxS = math.max(0, #CHANNELS - visible)
    local step = tonumber(dir) or 0
    if step == 0 then return true end
    local prev = channelMenuScroll
    channelMenuScroll = math.max(0, math.min(maxS, channelMenuScroll + step))
    if channelMenuScroll ~= prev then
        markDropDirty()
    end
    touchActivity()
    return true
end

--- Bake del dropdown (sin hover). Se rebakea poco; el hover va encima barato.
local function rebuildDropRT()
    if not L or not channelMenuOpen then
        destroyDropRT()
        return false
    end
    local n = #CHANNELS
    if n == 0 then
        destroyDropRT()
        return false
    end
    local visible = math.min(n, L.dropMax or 8)
    local rowH = L.dropRowH
    local pad = px(6)
    local arrowH = px(22)
    local maxScrollMenu = math.max(0, n - visible)
    if channelMenuScroll > maxScrollMenu then channelMenuScroll = maxScrollMenu end
    if channelMenuScroll < 0 then channelMenuScroll = 0 end

    local boxW = math.max(L.channelW + px(24), px(170))
    local boxH = visible * rowH + pad * 2 + (maxScrollMenu > 0 and arrowH * 2 or 0)

    if not isElement(dropRT) or dropRtW ~= boxW or dropRtH ~= boxH then
        destroyDropRT()
        dropRT = dxCreateRenderTarget(boxW, boxH, true)
        dropRtW, dropRtH = boxW, boxH
        if not isElement(dropRT) then
            return false
        end
    end

    dxSetRenderTarget(dropRT, true)
    local a = 255
    local col = tocolor(255, 255, 255, a)
    if not img('select_menu', 0, 0, boxW, boxH, col) then
        dxDrawRectangle(0, 0, boxW, boxH, colRGB('dropdownBg', math.floor(a * 0.96)), false)
        dxDrawRectangle(0, 0, boxW, 2, colRGB('accent', a), false)
    end

    local listY = pad
    L.dropArrowUp = nil
    L.dropArrowDown = nil
    if maxScrollMenu > 0 then
        L.dropArrowUp = { x = 0, y = 2, w = boxW, h = arrowH }
        if not img('select_arrow_up', 2, 2, boxW - 4, arrowH, col) then
            dxDrawRectangle(2, 2, boxW - 4, arrowH, tocolor(40, 40, 48, a), false)
            img('icon_scroll_up', boxW / 2 - px(8), 4, px(16), px(16), col)
        end
        listY = 2 + arrowH
        L.dropArrowDown = { x = 0, y = boxH - arrowH - 2, w = boxW, h = arrowH }
        if not img('select_arrow_down', 2, boxH - arrowH - 2, boxW - 4, arrowH, col) then
            dxDrawRectangle(2, boxH - arrowH - 2, boxW - 4, arrowH, tocolor(40, 40, 48, a), false)
            img('icon_scroll_down', boxW / 2 - px(8), boxH - arrowH + 2, px(16), px(16), col)
        end
    end

    for i = 1, visible do
        local idx = i + channelMenuScroll
        local ch = CHANNELS[idx]
        if not ch then break end
        local ry = listY + (i - 1) * rowH
        local rx = pad
        local rw = boxW - pad * 2 - (maxScrollMenu > 0 and px(8) or 0)
        local selected = idx == channelIndex
        local rowPlate = selected and "select_row_active" or "select_row"
        if not img(rowPlate, rx, ry, rw, rowH - 2, col) and selected then
            dxDrawRectangle(rx, ry, rw, rowH - 2, tocolor(239, 28, 49, 70), false)
        end
        dxDrawText(
            tostring(ch.label or ch.id or '?'),
            rx + 10, ry, rx + rw - 8, ry + rowH - 2,
            tocolor(235, 235, 238, a), 1, FONT_CH,
            'left', 'center', true, false, false
        )
    end
    dxSetRenderTarget()

    local boxX = L.channelX
    local boxY = L.channelY + L.channelH + px(4)
    dropBlit = { x = boxX, y = boxY, w = boxW, h = boxH }
    L.dropX, L.dropY, L.dropW, L.dropH = boxX, boxY, boxW, boxH
    L.dropListY = boxY + listY
    L.dropListH = visible * rowH
    L.dropPad = pad
    L.dropRowH = rowH
    if L.dropArrowUp then
        L.dropArrowUp.x = boxX + L.dropArrowUp.x
        L.dropArrowUp.y = boxY + L.dropArrowUp.y
    end
    if L.dropArrowDown then
        L.dropArrowDown.x = boxX + L.dropArrowDown.x
        L.dropArrowDown.y = boxY + L.dropArrowDown.y
    end
    dropDirty = false
    return true
end

local function drawChannelDropdown(a)
    if not channelMenuOpen or not L then return end
    if dropDirty or not isElement(dropRT) or not dropBlit then
        if not rebuildDropRT() then
            return
        end
    end
    local b = dropBlit
    dxDrawImage(b.x, b.y, b.w, b.h, dropRT, 0, 0, 0, tocolor(255, 255, 255, a or 255), false)

    if isCursorShowing() and L.dropListY and L.dropRowH then
        local cx, cy = getCursorPosition()
        if cx then
            local mx, my = cx * sx, cy * sy
            if cursorIn(mx, my, L.dropX, L.dropListY, L.dropW, L.dropListH) then
                local row = math.floor((my - L.dropListY) / L.dropRowH)
                if row >= 0 and row < (L.dropMax or 8) then
                    local ry = L.dropListY + row * L.dropRowH
                    local pad = L.dropPad or 6
                    dxDrawRectangle(L.dropX + pad, ry, L.dropW - pad * 2, L.dropRowH - 2, tocolor(255, 255, 255, 28), false)
                end
            end
        end
    end
end

--- Dibuja panel + mensajes. originX/Y = esquina del panel (0,0 en RT).
local function drawMessagesOnly(a, originX, originY)
    originX = originX or 0
    originY = originY or 0
    local function sx_(x) return x - originX end
    local function sy_(y) return y - originY end

    -- Sin fondo: solo mensajes (texto sobre el juego)
    local col = tocolor(255, 255, 255, a)

    local maxOff = maxScroll()
    if scrollOffset > maxOff then scrollOffset = maxOff end
    local startIdx = math.max(1, #messages - visLines - scrollOffset + 1)
    local endIdx = math.min(#messages, startIdx + visLines - 1)
    local row = 0
    local msgX4 = L.msgX + 4
    local msgRight = L.msgX + L.msgW
    local lineH = L.lineH
    local avSize = L.avatarSize or 0
    local avGap = L.avatarGap or 0
    local getAv = ChatAvatars and ChatAvatars.getTexture

    for i = startIdx, endIdx do
        local m = messages[i]
        local yy = L.msgY + row * lineH + 2
        local textX = msgX4
        if m.userID and avSize > 0 then
            -- Reservar espacio aunque el avatar aún no cargue (evita recortes)
            textX = msgX4 + avSize + avGap
            if getAv then
                local avTex = getAv(m.userID)
                if avTex then
                    local ay = yy + math.floor((lineH - avSize) * 0.5)
                    dxDrawImage(sx_(msgX4), sy_(ay), avSize, avSize, avTex, 0, 0, 0, col, false)
                end
            end
        end
        dxDrawText(
            m.text,
            sx_(textX), sy_(yy), sx_(msgRight + px(6)), sy_(yy + lineH),
            tocolor(m.r, m.g, m.b, a),
            1, FONT_MSG,
            "left", "center", false, false, false, true
        )
        row = row + 1
    end

    if maxOff > 0 then
        img("scroll_track", sx_(L.scrollX), sy_(L.scrollY), 3, L.scrollH, tocolor(255, 255, 255, math.floor(a * 0.45)))
        local thumbH = math.max(20, math.floor(L.scrollH * (visLines / math.max(visLines, #messages))))
        local travel = L.scrollH - thumbH
        local thumbY = L.scrollY + travel * (1 - (scrollOffset / maxOff))
        img("scroll_thumb", sx_(L.scrollX), sy_(thumbY), 3, thumbH, col)
    end
end

local function rebuildIdleRT()
    local rt = ensureChatRT()
    if not isElement(rt) then return false end
    dxSetRenderTarget(rt, true)
    drawMessagesOnly(255, L.x, L.y)
    dxSetRenderTarget()
    chatDirty = false
    return true
end

local function getInputView(ch)
    local typed = inputBuffer
    local showCaret = ((getTickCount() - caretBlink) % 900) < 450
    local key = typed .. "\0" .. tostring(caretPos) .. "\0" .. (showCaret and "1" or "0") .. "\0" .. tostring(channelIndex)
    if key == inputViewKey then
        return inputViewText, inputViewCol
    end
    inputViewKey = key
    local leftPad = L.inputX + L.inputPad
    local rightPad = L.inputX + L.inputW - 8
    local maxTextW = rightPad - leftPad
    if typed == "" then
        inputSliceStart = 1
        inputViewText = (ch and ch.placeholder) or "Escribe un mensaje..."
        inputViewCol = colRGB("placeholder", 220)
        return inputViewText, inputViewCol
    end
    local start = 1
    while start < caretPos do
        if dxGetTextWidth(typed:sub(start, caretPos - 1), 1, FONT_MSG, false) <= maxTextW - 10 then
            break
        end
        start = utf8Next(typed, start)
    end
    local slice = typed:sub(start)
    local caretInSlice = caretPos - start + 1
    local showText
    if showCaret then
        showText = slice:sub(1, caretInSlice - 1) .. "|" .. slice:sub(caretInSlice)
    else
        showText = slice
    end
    while #showText > 1 and dxGetTextWidth(showText, 1, FONT_MSG, false) > maxTextW do
        start = utf8Next(typed, start)
        slice = typed:sub(start)
        caretInSlice = caretPos - start + 1
        if caretInSlice < 1 then break end
        if showCaret then
            showText = slice:sub(1, caretInSlice - 1) .. "|" .. slice:sub(caretInSlice)
        else
            showText = slice
        end
    end
    inputSliceStart = start
    inputViewText = showText
    inputViewCol = colRGB("text", 255)
    return inputViewText, inputViewCol
end

local function placeCaretAt(mx)
    if not L then
        return
    end
    local left = L.inputX + (L.inputPad or 10)
    local rel = mx - left
    local start = inputSliceStart or 1
    if inputBuffer == "" or rel <= 0 then
        caretPos = start
        clampCaret()
        caretBlink = getTickCount()
        inputViewKey = nil
        return
    end
    local best = start
    local bestDist = math.huge
    local i = start
    while true do
        local width = dxGetTextWidth(inputBuffer:sub(start, math.max(start, i) - 1), 1, FONT_MSG or "default", false)
        local dist = math.abs(width - rel)
        if dist < bestDist then
            bestDist = dist
            best = i
        end
        if i > #inputBuffer or width > rel + 12 then
            break
        end
        local nxt = utf8Next(inputBuffer, i)
        if nxt <= i then
            break
        end
        i = nxt
    end
    caretPos = best
    clampCaret()
    caretBlink = getTickCount()
    inputViewKey = nil
end

function renderChat()
    tickInputHold()
    if CrpChatPerf and CrpChatPerf.shouldRun and not CrpChatPerf.shouldRun("crp_chat.main", 1) then
        return
    end

    if not inputOpen then
        if not chatVisible then
            detachRender()
            return
        end
        if not userAlwaysVisible then
            local idle = getTickCount() - lastActivity
            if idle >= (CFG.fadeIdleMs or 8000) + (CFG.fadeAnimMs or 350) then
                detachRender()
                return
            end
        end
    end

    if not L then rebuildLayout() end

    local a = computeAlpha()
    if a <= 0 and not inputOpen then
        detachRender()
        return
    end

    -- IDLE: bake a RT y un solo blit (misma UI visual)
    if not inputOpen then
        if chatDirty or not isElement(chatRT) then
            rebuildIdleRT()
        end
        if isElement(chatRT) then
            dxDrawImage(L.x, L.y, L.w, L.h, chatRT, 0, 0, 0, tocolor(255, 255, 255, a), false)
        else
            drawMessagesOnly(a, 0, 0)
        end
        return
    end

    -- INPUT abierto: mensajes desde RT (barato) + barra/input encima
    if chatDirty or not isElement(chatRT) then
        rebuildIdleRT()
    end
    if isElement(chatRT) then
        dxDrawImage(L.x, L.y, L.w, L.h, chatRT, 0, 0, 0, COL_WHITE, false)
    else
        drawMessagesOnly(255, 0, 0)
    end

    local ch = currentChannel()
    local now = getTickCount()
    if now - hoverCache.tick > 50 then
        hoverCache.tick = now
        hoverCache.ch, hoverCache.send = false, false
        if isCursorShowing() then
            local cx, cy = getCursorPosition()
            if cx then
                local mx, my = cx * sx, cy * sy
                hoverCache.ch = cursorIn(mx, my, L.channelX, L.channelY, L.channelW, L.channelH)
                hoverCache.send = cursorIn(mx, my, L.sendX, L.sendY, L.sendW, L.sendH)
            end
        end
    end
    local chHover, sendHover = hoverCache.ch, hoverCache.send

    local btnName = "select_btn"
    if channelMenuOpen then
        btnName = "select_btn_open"
    elseif chHover then
        btnName = "select_btn_hover"
    end
    if not img(btnName, L.channelX, L.channelY, L.channelW, L.channelH, COL_WHITE) then
        dxDrawRectangle(
            L.channelX, L.channelY, L.channelW, L.channelH,
            chHover and colRGB("channelHover", 255) or colRGB("channelBg", 255),
            false
        )
        dxDrawRectangle(L.channelX, L.channelY, 2, L.channelH, colRGB("accent", 255), false)
    end
    local chev = px(12)
    dxDrawText(
        tostring((ch and ch.label) or "IC"),
        L.channelX + 10, L.channelY,
        L.channelX + L.channelW - chev - 10, L.channelY + L.channelH,
        tocolor(235, 235, 238, 255), 1, FONT_CH,
        "left", "center", true, false, false
    )
    local cx0 = L.channelX + L.channelW - chev - 8
    local cy0 = L.channelY + math.floor((L.channelH - chev) * 0.5)
    if not img("select_chevron", cx0, cy0, chev, chev, COL_WHITE) then
        dxDrawText("▼", cx0 - 2, L.channelY, L.channelX + L.channelW - 4, L.channelY + L.channelH,
            tocolor(220, 80, 80, 255), 1, FONT_CH, "center", "center", false, false, false)
    end

    if not img("input_focus", L.inputX, L.inputY, L.inputW, L.inputH, COL_WHITE) then
        img("input", L.inputX, L.inputY, L.inputW, L.inputH, COL_WHITE)
    end

    local showText, textCol = getInputView(ch)
    dxDrawText(
        showText,
        L.inputX + L.inputPad, L.inputY,
        L.inputX + L.inputW - 8, L.inputY + L.inputH,
        textCol, 1, FONT_MSG,
        "left", "center", true, false, false, false
    )

    img(sendHover and "btn_send_hover" or "btn_send", L.sendX, L.sendY, L.sendW, L.sendH, COL_WHITE)
    local isz = math.floor(math.min(L.sendW, L.sendH) * 0.42)
    img("icon_send", L.sendX + (L.sendW - isz) / 2, L.sendY + (L.sendH - isz) / 2, isz, isz, COL_WHITE)

    drawChannelDropdown(255)
end

local function onChatMessage(text, r, g, b)
    if type(text) ~= "string" or text == "" then return end
    addMessage(text, r, g, b)
end

local function openSay()
    if not chatVisible or inputOpen then return end
    if isConsoleActive and isConsoleActive() then return end
    if isChatBoxInputActive and isChatBoxInputActive() then return end
    if getElementData(localPlayer, "nogui") == true then return end
    ephemeralChannelId = nil
    rebuildChannels()
    setChannelById(CFG.defaultChannel or "ic")
    setInputOpen(true, CFG.openKey or "t")
end

local function openTeam()
    if not chatVisible or inputOpen then return end
    ensureHotkeyChannel("fac")
    setChannelById("fac")
    setInputOpen(true, CFG.teamKey or "y")
end

local function openChannel(id, openKey)
    if not chatVisible or inputOpen then return end
    ensureHotkeyChannel(id)
    setChannelById(id)
    setInputOpen(true, openKey)
end

local channelHotkeyHandlers = {}

local function unbindChannelHotkeys()
    for key, handler in pairs(channelHotkeyHandlers) do
        unbindKey(key, "down", handler)
    end
    channelHotkeyHandlers = {}
end

local function bindChannelHotkeys()
    unbindChannelHotkeys()
    local map = CFG.channelHotkeys
    if type(map) ~= "table" then
        return
    end
    for key, channelId in pairs(map) do
        if type(key) == "string" and key ~= "" and type(channelId) == "string" and channelId ~= "" then
            local handler = function()
                openChannel(channelId, key)
            end
            bindKey(key, "down", handler)
            channelHotkeyHandlers[key] = handler
        end
    end
end

--- ¿El jugador está en login/selector o sin personaje? → chat custom oculto
local function shouldHideForAuthUI()
    if getElementData(localPlayer, "login:visible") == true then
        return true
    end
    if getElementData(localPlayer, "selector:visible") == true then
        return true
    end
    local cid = tonumber(getElementData(localPlayer, "characterID")) or 0
    if cid <= 0 then
        return true
    end
    return false
end

local function toggleVisible()
    if shouldHideForAuthUI() then
        return
    end
    chatVisible = not chatVisible
    hiddenByAuth = false
    if not chatVisible and inputOpen then
        setInputOpen(false)
    end
    if chatVisible then
        touchActivity()
        showChat(false)
        outputChatBox("Chat custom activado.", 80, 220, 120)
    else
        detachRender()
        showChat(false)
        outputChatBox("Chat custom oculto. /cchat para mostrar.", 255, 160, 80)
    end
end

-- Solo capturar rueda al escribir / menú de canal / cursor sobre el chat.
-- Si no, la rueda queda libre para next_weapon / previous_weapon (sacar/guardar).
local function shouldCaptureWheel()
    if not chatVisible then return false end
    if inputOpen or channelMenuOpen then return true end
    if not isCursorShowing() or not L then return false end
    local mx, my = getCursorPosition()
    if not mx then return false end
    mx, my = mx * sx, my * sy
    return cursorIn(mx, my, L.x, L.y, L.w, L.h)
end

local function wheelChannelOrChat(dir)
    if not shouldCaptureWheel() then return false end
    if scrollChannelMenu(dir) then
        return true
    end
    local prev = scrollOffset
    if dir < 0 then
        scrollOffset = math.min(maxScroll(), scrollOffset + 1)
    else
        scrollOffset = math.max(0, scrollOffset - 1)
    end
    if scrollOffset ~= prev then
        markChatDirty()
    end
    touchActivity()
    return true
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    showChat(false)
    clearChatBox()
    chatVisible = false
    if ChatPrefs and ChatPrefs.load then
        ChatPrefs.load()
        ChatPrefs.onApply = applyUserPrefs
    end
    applyUserPrefs()
    loadTextures()
    guiSetInputMode("allow_binds")
    setChannelById(CFG.defaultChannel or "ic")
    touchActivity()

    addEventHandler("onClientChatMessage", root, onChatMessage)

    unbindKey("t", "down", "chatbox")
    unbindKey("y", "down", "chatbox")
    bindKey(CFG.openKey, "down", openSay)
    bindKey(CFG.teamKey, "down", openTeam)
    unbindKey("b", "down", "chatbox")
    unbindKey("o", "down", "chatbox")
    bindChannelHotkeys()

    setTimer(function()
        unbindKey("t", "down", "chatbox")
        unbindKey("y", "down", "chatbox")
        unbindKey("b", "down", "chatbox")
        unbindKey("o", "down", "chatbox")
        bindChannelHotkeys()
        showChat(false)
        syncAuthChatVisibility()
    end, 1500, 1)

    -- Safety net: solo si otro resource reactivó el chat GTA (antes cada 2s siempre).
    setTimer(function()
        if isChatVisible and isChatVisible() then
            showChat(false)
        end
    end, 8000, 0)

    addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
        if dataName == "login:visible" or dataName == "selector:visible" or dataName == "characterID" then
            syncAuthChatVisibility()
        end
    end)

    addCommandHandler("cchat", toggleVisible, false, false)
    addMessage("[Colombia Reals] Chat listo. T hablar · click canal / Tab · Enter enviar.", 80, 200, 220)
    -- No bindKey de mouse_wheel: en MTA roba next_weapon / previous_weapon.
    -- El scroll del chat se maneja en onClientKey solo cuando shouldCaptureWheel().

    syncAuthChatVisibility()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if inputOpen then setInputOpen(false) end
    detachRender()
    removeEventHandler("onClientChatMessage", root, onChatMessage)
    destroyTextures()
    destroyFonts()
    if ChatAvatars and ChatAvatars.destroy then
        ChatAvatars.destroy()
    end
    guiSetInputMode("allow_binds")
    showCursor(false)
    showChat(true)
    unbindChannelHotkeys()
    bindKey("t", "down", "chatbox")
    bindKey("y", "down", "chatbox")
end)

addEventHandler("onClientCharacter", root, function(char)
    if not inputOpen then return end
    if channelMenuOpen then
        cancelEvent()
        return
    end
    if type(char) ~= "string" or char == "" then return end
    if not acceptChars then
        cancelEvent()
        return
    end
    if swallowOpenChar and getTickCount() <= swallowUntil then
        if char:lower() == swallowOpenChar then
            swallowOpenChar = nil
            swallowUntil = 0
            cancelEvent()
            return
        end
    elseif swallowOpenChar then
        swallowOpenChar = nil
        swallowUntil = 0
    end
    if #inputBuffer >= MAX_LEN then cancelEvent() return end
    insertAtCaret(char)
    historyIndex = 0
    touchActivity()
    cancelEvent()
end)

addEventHandler("onClientKey", root, function(key, press)
    -- La rueda a veces llega con press=false; procesarla siempre
    if key == "mouse_wheel_up" or key == "mouse_wheel_down" then
        if shouldCaptureWheel() then
            wheelChannelOrChat(key == "mouse_wheel_up" and -1 or 1)
            cancelEvent()
        end
        return
    end
    if not press then return end

    if inputOpen then
        if channelMenuOpen then
            if key == "escape" then
                channelMenuOpen = false
                cancelEvent()
                return
            end
            if key == "arrow_u" or key == "up" then
                channelIndex = channelIndex - 1
                if channelIndex < 1 then channelIndex = #CHANNELS end
                if channelIndex <= channelMenuScroll then
                    channelMenuScroll = math.max(0, channelIndex - 1)
                end
                touchActivity()
                cancelEvent()
                return
            end
            if key == "arrow_d" or key == "down" then
                channelIndex = channelIndex + 1
                if channelIndex > #CHANNELS then channelIndex = 1 end
                local visible = L and L.dropMax or 8
                if channelIndex > channelMenuScroll + visible then
                    channelMenuScroll = channelIndex - visible
                end
                touchActivity()
                cancelEvent()
                return
            end
            if key == "enter" or key == "num_enter" or key == "tab" then
                channelMenuOpen = false
                touchActivity()
                cancelEvent()
                return
            end
            cancelEvent()
            return
        end

        if key == "tab" then
            local back = getKeyState("lshift") or getKeyState("rshift")
            cycleChannel(back and -1 or 1)
            cancelEvent()
            return
        end
        if key == "enter" or key == "num_enter" then
            ChatUI.submit(); cancelEvent(); return
        end
        if key == "escape" then
            setInputOpen(false); cancelEvent(); return
        end
        if key == "backspace" then
            backspaceAtCaret(); historyIndex = 0; beginHold("backspace"); touchActivity(); cancelEvent(); return
        end
        if key == "delete" then
            deleteAtCaret(); historyIndex = 0; beginHold("delete"); touchActivity(); cancelEvent(); return
        end
        if key == "arrow_l" or key == "left" then
            caretPos = utf8Prev(inputBuffer, caretPos); clampCaret()
            caretBlink = getTickCount(); beginHold("left"); touchActivity(); cancelEvent(); return
        end
        if key == "arrow_r" or key == "right" then
            if caretPos <= #inputBuffer then caretPos = utf8Next(inputBuffer, caretPos) end
            clampCaret(); caretBlink = getTickCount(); beginHold("right"); touchActivity(); cancelEvent(); return
        end
        if key == "arrow_u" or key == "up" then
            historyUp(); touchActivity(); cancelEvent(); return
        end
        if key == "arrow_d" or key == "down" then
            historyDown(); touchActivity(); cancelEvent(); return
        end
        if key == "home" then
            caretPos = 1; caretBlink = getTickCount(); touchActivity(); cancelEvent(); return
        end
        if key == "end" then
            caretPos = #inputBuffer + 1; caretBlink = getTickCount(); touchActivity(); cancelEvent(); return
        end
        if key == "t" or key == "y" or key == "b" or key == "o" then
            cancelEvent(); return
        end
    end

    if not chatVisible then return end
    -- PgUp / PgDn: pocas líneas (no página entera) para scrollear suave
    local pageStep = 2
    if key == "pgup" then
        if channelMenuOpen then
            scrollChannelMenu(-pageStep)
        else
            local prev = scrollOffset
            scrollOffset = math.min(maxScroll(), scrollOffset + pageStep)
            if scrollOffset ~= prev then markChatDirty() end
            touchActivity()
        end
        cancelEvent()
    elseif key == "pgdn" then
        if channelMenuOpen then
            scrollChannelMenu(pageStep)
        else
            local prev = scrollOffset
            scrollOffset = math.max(0, scrollOffset - pageStep)
            if scrollOffset ~= prev then markChatDirty() end
            touchActivity()
        end
        cancelEvent()
    end
end)

addEventHandler("onClientClick", root, function(btn, state)
    if btn ~= "left" or state ~= "down" or not inputOpen or not isCursorShowing() or not L then
        return
    end
    local cx, cy = getCursorPosition()
    if not cx then return end
    local mx, my = cx * sx, cy * sy

    if channelMenuOpen and L.dropX then
        -- Botones ▲ / ▼
        if L.dropArrowUp and cursorIn(mx, my, L.dropArrowUp.x, L.dropArrowUp.y, L.dropArrowUp.w, L.dropArrowUp.h) then
            scrollChannelMenu(-1)
            return
        end
        if L.dropArrowDown and cursorIn(mx, my, L.dropArrowDown.x, L.dropArrowDown.y, L.dropArrowDown.w, L.dropArrowDown.h) then
            scrollChannelMenu(1)
            return
        end
        if cursorIn(mx, my, L.dropX, L.dropY, L.dropW, L.dropH) then
            local listY = L.dropListY or (L.dropY + (L.dropPad or 4))
            local rel = my - listY
            if rel >= 0 and rel <= (L.dropListH or L.dropH) then
                local row = math.floor(rel / L.dropRowH) + 1
                local idx = row + channelMenuScroll
                if CHANNELS[idx] then
                    channelIndex = idx
                    channelMenuOpen = false
                    destroyDropRT()
                    applyChannelPrefix()
                    touchActivity()
                end
            end
            return
        else
            channelMenuOpen = false
            destroyDropRT()
        end
    end

    if cursorIn(mx, my, L.sendX, L.sendY, L.sendW, L.sendH) then
        ChatUI.submit()
    elseif cursorIn(mx, my, L.inputX, L.inputY, L.inputW, L.inputH) then
        placeCaretAt(mx)
        touchActivity()
    elseif cursorIn(mx, my, L.channelX, L.channelY, L.channelW, L.channelH) then
        channelMenuOpen = not channelMenuOpen
        if channelMenuOpen then
            local visible = L.dropMax or 8
            local maxS = math.max(0, #CHANNELS - visible)
            channelMenuScroll = math.max(0, math.min(maxS, channelIndex - 1))
            markDropDirty()
        else
            destroyDropRT()
        end
        touchActivity()
    end
end)

addEventHandler("onClientRestore", root, function()
    lastFontScale = -1
    rebuildLayout()
    loadFonts()
    loadTextures()
    if inputOpen then
        guiSetInputMode("no_binds")
        showCursor(true)
    else
        guiSetInputMode("allow_binds")
    end
end)

function setCustomChatVisible(state)
    chatVisible = state == true
    if not chatVisible then
        if inputOpen then setInputOpen(false) end
        detachRender()
    else
        touchActivity()
    end
    -- Nunca mostrar el chat default de GTA mientras crp_chat esté activo
    showChat(false)
end

function isCustomChatVisible()
    return chatVisible == true
end

function isCustomChatInputOpen()
    return inputOpen == true
end

function syncAuthChatVisibility()
    showChat(false)
    if shouldHideForAuthUI() then
        if chatVisible then
            setCustomChatVisible(false)
        end
        hiddenByAuth = true
        showChat(false)
    else
        showChat(false)
        if hiddenByAuth then
            setCustomChatVisible(true)
            hiddenByAuth = false
        end
    end
end

--- Preview del chat para PanelAyuda (coords en píxeles de pantalla).
function drawChatPreviewForPanel(x, y, w, h)
    x = tonumber(x) or 0
    y = tonumber(y) or 0
    w = tonumber(w) or 280
    h = tonumber(h) or 260
    if w < 80 or h < 80 then
        return
    end

    local post = true
    dxDrawRectangle(x, y, w, h, tocolor(9, 9, 11, 235), post)
    dxDrawRectangle(x, y, w, 2, tocolor(239, 28, 49, 255), post)
    dxDrawText("Vista previa", x + 10, y, x + w - 10, y + 28, tocolor(255, 255, 255, 255), 1, "default-bold", "left", "center", true, false, post)

    local pad = 10
    local areaX, areaY = x + pad, y + 34
    local areaW, areaH = w - pad * 2, h - 34 - pad
    dxDrawRectangle(areaX, areaY, areaW, areaH, tocolor(8, 8, 12, 255), post)

    local miniW, miniH = math.floor(areaW * 0.92), math.floor(areaH * 0.38)
    local miniX = areaX + math.floor((areaW - miniW) * 0.5)
    local miniY = areaY + 8
    dxDrawRectangle(miniX, miniY, miniW, miniH, tocolor(22, 22, 28, 255), post)
    dxDrawRectangle(miniX, miniY, miniW, 2, tocolor(239, 28, 49, 220), post)

    local chatW = math.max(40, math.floor(miniW * 0.42 * (userChatScaleMul or 1)))
    local chatH = math.max(28, math.floor(miniH * 0.55 * (userChatScaleMul or 1)))
    local m = 6
    local pos = tostring(userPosition or "topleft")
    local cx, cy = miniX + m, miniY + m
    if pos == "topcenter" then
        cx = miniX + math.floor((miniW - chatW) * 0.5)
        cy = miniY + m
    elseif pos == "topright" then
        cx = miniX + miniW - chatW - m
        cy = miniY + m
    elseif pos == "midleft" then
        cx = miniX + m
        cy = miniY + math.floor((miniH - chatH) * 0.5)
    elseif pos == "bottomleft" then
        cx = miniX + m
        cy = miniY + miniH - chatH - m
    end
    if isElement(tex.panel) then
        dxDrawImage(cx, cy, chatW, chatH, tex.panel, 0, 0, 0, tocolor(255, 255, 255, 230), post)
    else
        dxDrawRectangle(cx, cy, chatW, chatH, tocolor(28, 28, 34, 240), post)
        dxDrawRectangle(cx, cy, 3, chatH, tocolor(220, 20, 20, 255), post)
    end

    local msgFont = FONT_MSG or "default"
    local chFont = FONT_CH or "default-bold"
    local lineH = math.max(14, math.floor(16 * (userTextScaleMul or 1) + 0.5))
    local msgY = miniY + miniH + 12
    local samples = {
        { "* Carlos saluda a todos.", 210, 140, 230 },
        { "Qué más parce, ¿todo bien?", 235, 235, 238 },
        { "[OOC] Preview del chat custom", 150, 150, 160 },
        { "Entorno: suena música lejana.", 120, 200, 160 },
    }
    for i = 1, #samples do
        local s = samples[i]
        local ly = msgY + (i - 1) * lineH
        if ly + lineH > areaY + areaH - 40 then
            break
        end
        dxDrawText(
            s[1],
            areaX + 8, ly,
            areaX + areaW - 8, ly + lineH,
            tocolor(s[2], s[3], s[4], 255),
            1, msgFont, "left", "center", true, false, post
        )
    end

    local barH = 28
    local barY = areaY + areaH - barH - 4
    local chW = 56
    if isElement(tex.select_btn) then
        dxDrawImage(areaX + 4, barY, chW, barH, tex.select_btn, 0, 0, 0, tocolor(255, 255, 255, 255), post)
    else
        dxDrawRectangle(areaX + 4, barY, chW, barH, tocolor(40, 40, 48, 255), post)
    end
    dxDrawText("IC", areaX + 4, barY, areaX + 4 + chW, barY + barH, tocolor(235, 235, 238, 255), 1, chFont, "center", "center", true, false, post)

    local inX = areaX + 4 + chW + 6
    local inW = areaW - chW - 14 - 30
    if isElement(tex.input) then
        dxDrawImage(inX, barY, inW, barH, tex.input, 0, 0, 0, tocolor(255, 255, 255, 255), post)
    else
        dxDrawRectangle(inX, barY, inW, barH, tocolor(32, 32, 38, 255), post)
    end
    dxDrawText("Hablar en IC...", inX + 8, barY, inX + inW - 8, barY + barH, tocolor(120, 120, 128, 255), 1, msgFont, "left", "center", true, false, post)

    local sendX = inX + inW + 4
    if isElement(tex.btn_send) then
        dxDrawImage(sendX, barY, barH, barH, tex.btn_send, 0, 0, 0, tocolor(255, 255, 255, 255), post)
    else
        dxDrawRectangle(sendX, barY, barH, barH, tocolor(220, 20, 20, 255), post)
    end
    if isElement(tex.icon_send) then
        local isz = math.floor(barH * 0.42)
        dxDrawImage(sendX + (barH - isz) / 2, barY + (barH - isz) / 2, isz, isz, tex.icon_send, 0, 0, 0, tocolor(255, 255, 255, 255), post)
    end

    local modeLabel = userAlwaysVisible and "Modo: fijo" or "Modo: se oculta"
    dxDrawText(modeLabel, areaX + 6, areaY + 2, areaX + areaW - 6, areaY + 16, tocolor(160, 160, 168, 220), 1, "default", "right", "top", true, false, post)
end

ChatUI.open = openSay
ChatUI.openTeam = openTeam
ChatUI.openChannel = openChannel
ChatUI.setVisible = setCustomChatVisible
ChatUI.setChannel = setChannelById

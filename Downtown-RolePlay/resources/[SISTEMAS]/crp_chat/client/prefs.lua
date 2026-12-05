--[[ Preferencias de usuario del chat (XML local) ]]

ChatPrefs = ChatPrefs or {}

local XML_PATH = "prefs.xml"

local DEFAULT_ENABLED = {
    ic = true,
    duda = true,
    fb = true,
    ig = true,
    ml = true,
    ct = true,
    an = true,
    entorno = true,
    cmd = true,
}

local FONT_PACKS = {
    { id = "reals", label = "Colombia Reals", message = "fonts/ui-regular.ttf", channel = "fonts/ui-bold.ttf", bold = "fonts/ui-bold.ttf" },
    { id = "bold", label = "Negrita", message = "fonts/bold.ttf", channel = "fonts/bold.ttf", bold = "fonts/bold.ttf" },
    { id = "clasica", label = "Clásica MTA", message = "", channel = "", bold = "" },
}

local POSITIONS = {
    { id = "topleft", label = "Arriba izq." },
    { id = "topcenter", label = "Arriba centro" },
    { id = "topright", label = "Arriba der." },
    { id = "midleft", label = "Centro izq." },
    { id = "bottomleft", label = "Abajo izq." },
}

local prefs = {
    chatScale = 100,
    textScale = 100,
    fontId = "reals",
    position = "topleft",
    alwaysVisible = false,
    channels = {},
}

local function clamp(v, a, b)
    v = tonumber(v) or a
    if v < a then return a end
    if v > b then return b end
    return v
end

local function copyChannels(src)
    local out = {}
    for id, on in pairs(src or {}) do
        out[id] = on and true or false
    end
    out.cmd = true
    return out
end

local function defaultChannels()
    local out = {}
    local list = (ChatConfig and ChatConfig.channels) or {}
    for i = 1, #list do
        local id = list[i].id
        if id then
            out[id] = DEFAULT_ENABLED[id] == true
        end
    end
    out.cmd = true
    return out
end

local function resetPrefsTable()
    prefs.chatScale = 100
    prefs.textScale = 100
    prefs.fontId = "reals"
    prefs.position = "topleft"
    prefs.alwaysVisible = false
    prefs.channels = defaultChannels()
end

local function normalizePrefs()
    prefs.chatScale = clamp(prefs.chatScale, 75, 135)
    prefs.textScale = clamp(prefs.textScale, 80, 140)
    local okFont = false
    for i = 1, #FONT_PACKS do
        if FONT_PACKS[i].id == prefs.fontId then
            okFont = true
            break
        end
    end
    if not okFont then
        prefs.fontId = "reals"
    end
    local okPos = false
    for i = 1, #POSITIONS do
        if POSITIONS[i].id == prefs.position then
            okPos = true
            break
        end
    end
    if not okPos then
        prefs.position = "topleft"
    end
    prefs.alwaysVisible = prefs.alwaysVisible == true
    if type(prefs.channels) ~= "table" then
        prefs.channels = defaultChannels()
    end
    prefs.channels.cmd = true
    local list = (ChatConfig and ChatConfig.channels) or {}
    for i = 1, #list do
        local id = list[i].id
        if id and prefs.channels[id] == nil then
            prefs.channels[id] = DEFAULT_ENABLED[id] == true
        end
    end
end

function ChatPrefs.load()
    resetPrefsTable()
    local xml = xmlLoadFile(XML_PATH)
    if not xml then
        normalizePrefs()
        return
    end
    local function ga(attr, fallback)
        local s = xmlNodeGetAttribute(xml, attr)
        if s == nil or s == false then
            return fallback
        end
        return s
    end
    prefs.chatScale = tonumber(ga("chatScale", prefs.chatScale)) or prefs.chatScale
    prefs.textScale = tonumber(ga("textScale", prefs.textScale)) or prefs.textScale
    prefs.fontId = tostring(ga("fontId", prefs.fontId))
    prefs.position = tostring(ga("position", prefs.position))
    prefs.alwaysVisible = ga("alwaysVisible", "0") == "1"
    local raw = tostring(ga("channels", ""))
    if raw ~= "" then
        local set = {}
        for id in string.gmatch(raw, "[^,]+") do
            set[id] = true
        end
        local list = (ChatConfig and ChatConfig.channels) or {}
        prefs.channels = {}
        for i = 1, #list do
            local id = list[i].id
            if id then
                prefs.channels[id] = set[id] == true
            end
        end
        prefs.channels.cmd = true
    end
    xmlUnloadFile(xml)
    normalizePrefs()
end

function ChatPrefs.save()
    normalizePrefs()
    local xml = xmlLoadFile(XML_PATH)
    if not xml then
        xml = xmlCreateFile(XML_PATH, "crp_chat")
    end
    if not xml then
        return
    end
    xmlNodeSetAttribute(xml, "chatScale", tostring(prefs.chatScale))
    xmlNodeSetAttribute(xml, "textScale", tostring(prefs.textScale))
    xmlNodeSetAttribute(xml, "fontId", tostring(prefs.fontId))
    xmlNodeSetAttribute(xml, "position", tostring(prefs.position))
    xmlNodeSetAttribute(xml, "alwaysVisible", prefs.alwaysVisible and "1" or "0")
    local parts = {}
    for id, on in pairs(prefs.channels) do
        if on then
            parts[#parts + 1] = id
        end
    end
    table.sort(parts)
    xmlNodeSetAttribute(xml, "channels", table.concat(parts, ","))
    xmlSaveFile(xml)
    xmlUnloadFile(xml)
end

function ChatPrefs.get()
    normalizePrefs()
    return {
        chatScale = prefs.chatScale,
        textScale = prefs.textScale,
        fontId = prefs.fontId,
        position = prefs.position,
        alwaysVisible = prefs.alwaysVisible,
        channels = copyChannels(prefs.channels),
    }
end

function ChatPrefs.getFontPack()
    for i = 1, #FONT_PACKS do
        if FONT_PACKS[i].id == prefs.fontId then
            return FONT_PACKS[i]
        end
    end
    return FONT_PACKS[1]
end

function ChatPrefs.getPositionId()
    return prefs.position or "topleft"
end

function ChatPrefs.getChatScaleMul()
    return clamp(prefs.chatScale, 75, 135) / 100
end

function ChatPrefs.getTextScaleMul()
    return clamp(prefs.textScale, 80, 140) / 100
end

function ChatPrefs.isAlwaysVisible()
    return prefs.alwaysVisible == true
end

function ChatPrefs.isChannelEnabled(id)
    if id == "cmd" then
        return true
    end
    return prefs.channels and prefs.channels[id] == true
end

function ChatPrefs.buildChannelList()
    local src = (ChatConfig and ChatConfig.channels) or {}
    local out = {}
    for i = 1, #src do
        local ch = src[i]
        if ch and ch.id and (ch.id == "cmd" or prefs.channels[ch.id] == true) then
            out[#out + 1] = ch
        end
    end
    if #out == 0 then
        for i = 1, #src do
            if src[i] and src[i].id == "cmd" then
                out[1] = src[i]
                break
            end
        end
    end
    return out
end

local function notifyApply()
    if ChatPrefs.onApply then
        ChatPrefs.onApply()
    end
end

function ChatPrefs.setNumber(key, value)
    if key == "chatScale" then
        prefs.chatScale = clamp(value, 75, 135)
    elseif key == "textScale" then
        prefs.textScale = clamp(value, 80, 140)
    else
        return false
    end
    ChatPrefs.save()
    notifyApply()
    return true
end

function ChatPrefs.setBool(key, value)
    if key == "alwaysVisible" then
        prefs.alwaysVisible = value == true
    else
        return false
    end
    ChatPrefs.save()
    notifyApply()
    return true
end

function ChatPrefs.setString(key, value)
    value = tostring(value or "")
    if key == "fontId" then
        prefs.fontId = value
    elseif key == "position" then
        prefs.position = value
    else
        return false
    end
    normalizePrefs()
    ChatPrefs.save()
    notifyApply()
    return true
end

function ChatPrefs.setChannelEnabled(id, enabled)
    id = tostring(id or "")
    if id == "" or id == "cmd" then
        return false
    end
    if not prefs.channels then
        prefs.channels = defaultChannels()
    end
    prefs.channels[id] = enabled == true
    prefs.channels.cmd = true
    ChatPrefs.save()
    notifyApply()
    return true
end

function ChatPrefs.reset()
    resetPrefsTable()
    normalizePrefs()
    ChatPrefs.save()
    notifyApply()
end

function ChatPrefs.getForPanel()
    normalizePrefs()
    local channelRows = {}
    local src = (ChatConfig and ChatConfig.channels) or {}
    for i = 1, #src do
        local ch = src[i]
        if ch and ch.id then
            channelRows[#channelRows + 1] = {
                id = ch.id,
                label = ch.label or ch.id,
                locked = ch.id == "cmd",
                enabled = ch.id == "cmd" or prefs.channels[ch.id] == true,
            }
        end
    end
    return {
        chatScale = prefs.chatScale,
        textScale = prefs.textScale,
        fontId = prefs.fontId,
        position = prefs.position,
        alwaysVisible = prefs.alwaysVisible,
        channels = channelRows,
        fonts = FONT_PACKS,
        positions = POSITIONS,
    }
end

-- Exports para PanelAyuda
function getChatPrefsForPanel()
    return ChatPrefs.getForPanel()
end

function applyChatPrefNumber(key, value)
    return ChatPrefs.setNumber(key, value)
end

function applyChatPrefBool(key, value)
    return ChatPrefs.setBool(key, value)
end

function applyChatPrefString(key, value)
    return ChatPrefs.setString(key, value)
end

function applyChatChannelEnabled(id, enabled)
    return ChatPrefs.setChannelEnabled(id, enabled)
end

function resetChatPrefsForPanel()
    ChatPrefs.reset()
    return true
end

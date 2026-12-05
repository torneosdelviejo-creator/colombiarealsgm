--[[
    Colombia Reals — scoreboard
    Hoja vertical. Muestra lo mismo que el tab: perfil, AK, actos,
    policia, SURA, mecanicos, ejercito, y la lista ID / nombre / ping.
    Tab abre y cierra. El cursor lo saca la M del servidor.
]]

addEvent("tab:recibirAvatar", true)

local BASE_W, BASE_H = 440, 740
local ACCENT = { 239, 28, 49 }
local INK = { 242, 244, 245 }
local MUTED = { 125, 133, 142 }
local MUTED2 = { 90, 96, 104 }
local GREEN = { 25, 200, 107 }
local WARM = { 201, 162, 74 }
local LINE = { 44, 24, 30 }

local ASSET = (TabRoot and TabRoot ~= "" and TabRoot) or "modules/tab/"
local function A(p)
    return ASSET .. p
end

local fontTitle, fontKicker, fontBold, fontRegular
local avatarFallback, avatarDiscord, avatarShader
local iconVip, iconPd, iconSura, iconMeca, iconEjc, iconAk, iconActos, iconPing

local open = false
local shown = false
local slideT = 0
local slideFrom = 0
local slideTo = 0
local slideStart = 0
local slideDur = 170
local sliding = false
local SLIDE_OPEN_MS = 170
local SLIDE_CLOSE_MS = 150
local search = ""
local searchFocus = false
local scroll = 0
local box = { x = 0, y = 0, w = BASE_W, h = BASE_H, s = 1 }
local searchHit = nil
local closeHit = nil
local textScale = 1
local builtFont = 0

local CIRCLE = [[
texture gTexture;
sampler2D TextureSampler = sampler_state
{
    Texture = <gTexture>;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
};
float4 PixelShaderFunction(float2 TexCoord : TEXCOORD0, float4 Color : COLOR0) : COLOR0
{
    float2 uv = TexCoord - 0.5;
    float alpha = smoothstep(0.5, 0.47, length(uv));
    float4 texColor = tex2D(TextureSampler, TexCoord);
    texColor.a *= alpha;
    return texColor * Color;
}
technique Tech
{
    pass Pass1
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
]]

local function col(rgb, a)
    return tocolor(rgb[1], rgb[2], rgb[3], a or 255)
end

local function clamp01(v)
    if v < 0 then return 0 end
    if v > 1 then return 1 end
    return v
end

local function easeOutCubic(t)
    t = 1 - t
    return 1 - t * t * t
end

local function easeInCubic(t)
    return t * t * t
end

local setTabRender

local function currentSlide()
    if not sliding then
        return slideT
    end
    local p = clamp01((getTickCount() - slideStart) / math.max(1, slideDur))
    local e = (slideTo >= slideFrom) and easeOutCubic(p) or easeInCubic(p)
    local t = slideFrom + (slideTo - slideFrom) * e
    if p >= 1 then
        sliding = false
        slideT = slideTo
        t = slideTo
        if t <= 0 then
            shown = false
            setTabRender(false)
        end
    end
    return t
end

local function startSlide(to)
    slideFrom = currentSlide()
    slideTo = to
    slideStart = getTickCount()
    slideDur = to > slideFrom and SLIDE_OPEN_MS or SLIDE_CLOSE_MS
    sliding = true
    shown = true
    setTabRender(true)
end

local function s(v)
    return v * box.s
end

local function hit(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    if not cx then return false end
    local sw, sh = guiGetScreenSize()
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function text(str, x, y, w, h, color, font, ax, ay)
    dxDrawText(tostring(str), x, y, x + w, y + h, color, textScale, font or fontRegular, ax or "left", ay or "center", true, false, false)
end

local function destroyFont(font)
    if isElement(font) then
        destroyElement(font)
    end
end

local function ensureFonts()
    local size = math.max(8, math.floor(16 * box.s + 0.5))
    if size == builtFont and isElement(fontTitle) then
        textScale = 1
        return
    end
    builtFont = size
    destroyFont(fontTitle)
    destroyFont(fontKicker)
    destroyFont(fontBold)
    destroyFont(fontRegular)
    fontTitle = dxCreateFont(A("fonts/title-italic.ttf"), size, false, "cleartype") or "default-bold"
    fontKicker = dxCreateFont(A("fonts/title-italic.ttf"), math.max(8, math.floor(11 * box.s + 0.5)), false, "cleartype") or "default-bold"
    fontBold = dxCreateFont(A("fonts/bold.ttf"), math.max(8, math.floor(10 * box.s + 0.5)), false, "cleartype") or "default-bold"
    fontRegular = dxCreateFont(A("fonts/regular.ttf"), math.max(8, math.floor(10 * box.s + 0.5)), false, "cleartype") or "default"
    textScale = isElement(fontTitle) and 1 or box.s
end

local function logoBottom(sw, sh)
    local bottom = 0
    if exports.crp_hud_pro and exports.crp_hud_pro.getLogoBottom then
        local ok, value = pcall(function()
            return exports.crp_hud_pro:getLogoBottom()
        end)
        if ok and type(value) == "number" then
            bottom = value
        end
    end
    if bottom > 8 then
        return bottom
    end
    local scale = math.min(sw, sh) / 1080
    return (16 * scale) + (128 * scale * (407 / 512))
end

local function zoneTop(sw, sh)
    if SafeZoneUI and SafeZoneUI.layout then
        local ok, panel = pcall(SafeZoneUI.layout)
        if ok and type(panel) == "table" and type(panel.y) == "number" then
            return panel.y
        end
    end
    local s = math.min(sw / 1920, sh / 1080)
    if s < 0.01 then s = 0.01 end
    local oy = (sh - 1080 * s) / 2
    return oy + (1080 * s) - (120 * s)
end

local function layout()
    local sw, sh = guiGetScreenSize()
    local gap = math.max(8, math.floor(math.min(sw, sh) * 0.012))
    local top = logoBottom(sw, sh) + gap
    local bottom = zoneTop(sw, sh) - gap
    if bottom - top < 160 then
        top = gap
        bottom = sh - gap
    end
    local availH = bottom - top
    local availW = sw - gap * 2
    local scale = math.min(1, availW / BASE_W, availH / BASE_H)
    if scale < 0.01 then scale = 0.01 end
    box.s = scale
    box.w = math.floor(BASE_W * scale)
    box.h = math.floor(BASE_H * scale)
    box.x = math.floor((sw - box.w) / 2)
    box.y = math.floor(top + (availH - box.h) / 2)
end

local function dummy()
    local list = getElementsByType("scoreboard")
    return list and list[1] or nil
end

local function cleanName(name)
    return (name or ""):gsub("#%x%x%x%x%x%x", ""):gsub("_", " ")
end

local function vipCount(player)
    local total = tonumber(getElementData(player, "vip_insignias"))
    if total and total > 0 then return math.floor(total) end
    if getElementData(player, "vip_colocado") == true then return 1 end
    return 0
end

local function pingRgb(ping)
    if ping >= 200 then return ACCENT end
    if ping >= 100 then return WARM end
    return GREEN
end

local function drawNameVip(name, x, y, w, h, color, count, font)
    text(name, x, y, w, h, color, font, "left", "center")
    if count <= 0 or not isElement(iconVip) then return end
    local tw = dxGetTextWidth(name, textScale, font) or 0
    if tw > w then tw = w end
    local icon = s(12)
    local gap = s(4)
    local step = icon + s(2)
    local room = w - tw - gap
    local n = math.max(0, math.min(count, math.floor(room / step)))
    local ix = x + tw + gap
    local iy = y + (h - icon) / 2
    for i = 1, n do
        dxDrawImage(ix + (i - 1) * step, iy, icon, icon, iconVip)
    end
end

local function viewerSeesIds()
    return getElementData(localPlayer, "account:gmduty") == true
end

local function collect()
    local rows = {}
    local q = search:lower()
    local seesIds = viewerSeesIds()
    for _, player in ipairs(getElementsByType("player")) do
        local id = tonumber(getElementData(player, "playerid")) or 0
        local name = cleanName(getPlayerName(player))
        local idHit = seesIds and tostring(id):find(q, 1, true)
        if q == "" or idHit or name:lower():find(q, 1, true) then
            local r, g, b = getPlayerNametagColor(player)
            rows[#rows + 1] = {
                id = id,
                name = name,
                ping = getPlayerPing(player) or 0,
                vip = vipCount(player),
                staff = getElementData(player, "account:gmduty") and true or false,
                color = tocolor(r or 255, g or 255, b or 255, 255),
                self = player == localPlayer,
            }
        end
    end
    table.sort(rows, function(a, b)
        if a.self ~= b.self then return a.self end
        if seesIds then return a.id < b.id end
        return a.name:lower() < b.name:lower()
    end)
    return rows
end

local function drawTicks()
    local x, y, w, h = box.x, box.y, box.w, box.h
    local c = col(ACCENT, 210)
    local a = math.max(8, s(14))
    dxDrawLine(x + s(8), y + s(8), x + s(8) + a, y + s(8), c, 1)
    dxDrawLine(x + s(8), y + s(8), x + s(8), y + s(8) + a, c, 1)
    dxDrawLine(x + w - s(8) - a, y + h - s(8), x + w - s(8), y + h - s(8), c, 1)
    dxDrawLine(x + w - s(8), y + h - s(8) - a, x + w - s(8), y + h - s(8), c, 1)
end

local function drawAvatar(x, y, size)
    local texture = isElement(avatarDiscord) and avatarDiscord or avatarFallback
    if isElement(avatarShader) and isElement(texture) then
        dxSetShaderValue(avatarShader, "gTexture", texture)
        dxDrawImage(x, y, size, size, avatarShader)
    elseif isElement(texture) then
        dxDrawImage(x, y, size, size, texture)
    else
        dxDrawRectangle(x, y, size, size, tocolor(22, 18, 22, 255))
    end
end

local function draw()
    if not shown then return end
    local rows = collect()
    layout()
    local t = currentSlide()
    if not shown then return end
    box.y = math.floor(box.y - (1 - t) * (box.y + box.h))
    ensureFonts()
    local x, y, w = box.x, box.y, box.w
    local pad = s(20)
    local innerX = x + pad
    local innerW = w - pad * 2
    local board = dummy()

    dxDrawImage(x, y, w, box.h, A("img/shell.png"))
    drawTicks()

    local titleY = y + s(16)
    text("COLOMBIA REALS", innerX, titleY, innerW - s(72), s(18), col(INK), fontTitle, "left", "center")
    text("CR  /  03", innerX, titleY, innerW - s(40), s(18), col(MUTED2), fontKicker, "right", "center")
    text("SCOREBOARD", innerX, titleY + s(16), innerW, s(16), col(ACCENT), fontTitle, "left", "center")

    local rule1 = titleY + s(40)
    dxDrawLine(innerX, rule1, innerX + innerW, rule1, col(LINE), 1)

    local searchH = s(28)
    local searchY = rule1 + s(10)
    dxDrawImage(innerX, searchY, innerW, searchH, searchFocus and A("img/search_focus.png") or A("img/search.png"))
    local shown = search
    local shownCol = INK
    if shown == "" then
        shown = "BUSCAR"
        shownCol = MUTED2
    elseif searchFocus then
        shown = shown .. "|"
    end
    text(shown, innerX + s(12), searchY, innerW - s(20), searchH, col(shownCol), fontRegular, "left", "center")
    searchHit = { innerX, searchY, innerW, searchH }

    local profileY = searchY + searchH + s(12)
    local avatarS = s(44)
    drawAvatar(innerX, profileY, avatarS)

    local nameX = innerX + avatarS + s(12)
    local nameW = innerW - avatarS - s(12)
    local localName = cleanName(getPlayerName(localPlayer))
    drawNameVip(localName, nameX, profileY, nameW, s(20), col(INK), vipCount(localPlayer), fontBold)

    local idLocal = tonumber(getElementData(localPlayer, "playerid")) or 0
    local pingLocal = getPlayerPing(localPlayer) or 0
    local seesIds = viewerSeesIds()
    local pingXOff = seesIds and s(96) or 0
    if seesIds then
        text("ID  " .. idLocal, nameX, profileY + s(22), s(90), s(18), col(MUTED), fontRegular, "left", "center")
    end
    if isElement(iconPing) then
        dxDrawImage(nameX + pingXOff, profileY + s(24), s(14), s(14), iconPing, 0, 0, 0, col(pingRgb(pingLocal)))
    end
    text(tostring(pingLocal), nameX + pingXOff + s(18), profileY + s(22), s(40), s(18), col(MUTED), fontBold, "left", "center")

    local online = #getElementsByType("player")
    local maxp = board and tonumber(getElementData(board, "maxPlayers")) or 0
    text(online .. " / " .. tostring(maxp), nameX, profileY + s(22), nameW, s(18), col(MUTED), fontBold, "right", "center")

    local akOn = board and getElementData(board, "f7_ak") == true
    local actosOn = board and getElementData(board, "f7_actos") == true
    local bandY = profileY + avatarS + s(12)
    local rowH = s(40)
    local bandH = rowH * 2
    dxDrawImage(innerX, bandY, innerW, bandH, A("img/status.png"))
    dxDrawLine(innerX + s(14), bandY + rowH, innerX + innerW - s(14), bandY + rowH, col(LINE), 1)

    local function metric(mx, my, mw, label, value, valueRgb)
        text(label, mx, my + s(3), mw, s(14), col(MUTED2), fontKicker, "center", "center")
        text(value, mx, my + s(17), mw, s(18), col(valueRgb), fontBold, "center", "center")
    end

    local half = innerW / 2
    metric(innerX, bandY, half, "AK-47", akOn and "ON" or "OFF", akOn and GREEN or ACCENT)
    metric(innerX + half, bandY, half, "ACTOS", actosOn and "ON" or "OFF", actosOn and GREEN or ACCENT)
    dxDrawLine(innerX + half, bandY + s(8), innerX + half, bandY + rowH - s(8), col(LINE), 1)

    local counts = {
        { "SURA", board and getElementData(board, "f7_med") or 0 },
        { "TRANSITO", board and getElementData(board, "f7_transito") or 0 },
        { "PD", board and getElementData(board, "f7_pd") or 0 },
        { "MECA", board and getElementData(board, "f7_mec") or 0 },
        { "EJERCITO", board and getElementData(board, "f7_ejer") or 0 },
    }
    local cell = innerW / #counts
    local row2 = bandY + rowH
    for i, item in ipairs(counts) do
        local n = tonumber(item[2]) or 0
        metric(innerX + (i - 1) * cell, row2, cell, item[1], tostring(n), n > 0 and INK or MUTED2)
    end

    local headY = bandY + bandH + s(10)
    dxDrawLine(innerX, headY, innerX + innerW, headY, col(LINE), 1)
    local gutter = s(10)
    local tableW = innerW - gutter
    local inset = s(10)
    local seesIds = viewerSeesIds()
    local colId, colAct, colPing = seesIds and s(44) or 0, s(84), s(40)
    local idX = innerX + inset
    local nameColX = idX + colId
    local pingX = innerX + tableW - colPing
    local actX = nameColX + ((pingX - nameColX) - colAct) / 2
    local colName = actX - nameColX - s(6)
    if seesIds then
        text("ID", idX, headY + s(4), colId, s(16), col(MUTED2), fontKicker, "left", "center")
    end
    text("NOMBRE", nameColX, headY + s(4), colName, s(16), col(MUTED2), fontKicker, "left", "center")
    text("ACTIVIDAD", actX, headY + s(4), colAct, s(16), col(MUTED2), fontKicker, "center", "center")
    text("PING", pingX, headY + s(4), colPing, s(16), col(MUTED2), fontKicker, "right", "center")

    local listTop = headY + s(24)
    local rowH = s(26)
    local listBottom = y + box.h - s(36)
    local visible = math.max(1, math.floor((listBottom - listTop) / rowH))
    local maxScroll = math.max(0, #rows - visible)
    if scroll > maxScroll then scroll = maxScroll end
    if scroll < 0 then scroll = 0 end

    for i = 1, visible do
        local row = rows[scroll + i]
        if not row then break end
        local ry = listTop + (i - 1) * rowH
        if row.self then
            dxDrawRectangle(innerX, ry + s(6), s(2), rowH - s(12), col(ACCENT, 220))
        elseif hit(innerX, ry, tableW, rowH) then
            dxDrawRectangle(innerX, ry, tableW, rowH - s(2), tocolor(255, 255, 255, 12))
        end
        if seesIds then
            text(string.format("%03d", row.id), idX, ry, colId, rowH, col(MUTED), fontRegular, "left", "center")
        end
        drawNameVip(row.name, nameColX, ry, colName - s(8), rowH, row.color, row.vip, fontBold)
        text(row.staff and "Staff" or "Civil", actX, ry, colAct, rowH, col(row.staff and GREEN or MUTED), fontBold, "center", "center")
        text(tostring(row.ping), pingX, ry, colPing, rowH, col(INK), fontBold, "right", "center")
    end

    if #rows == 0 then
        text("SIN RESULTADOS", innerX, listTop, tableW, s(32), col(MUTED), fontRegular, "center", "center")
    elseif #rows > visible then
        local trackX = innerX + tableW + s(4)
        local trackH = visible * rowH - s(4)
        dxDrawRectangle(trackX, listTop, s(3), trackH, tocolor(40, 24, 30, 160))
        local thumbH = math.max(s(16), trackH * (visible / #rows))
        local travel = trackH - thumbH
        local thumbY = listTop
        if maxScroll > 0 then thumbY = listTop + travel * (scroll / maxScroll) end
        dxDrawRectangle(trackX, thumbY, s(3), thumbH, col(ACCENT, 210))
    end

    text("COLOMBIA REALS", innerX, y + box.h - s(26), innerW, s(16), col(MUTED2), fontKicker, "center", "center")

    local closeS = s(26)
    local sw, sh = guiGetScreenSize()
    local closeX = math.max(4, math.min(x + w - closeS - s(12), sw - closeS - 4))
    local closeY = math.max(4, math.min(y + s(12), sh - closeS - 4))
    closeHit = { closeX, closeY, closeS, closeS }
    local closeHot = hit(closeX, closeY, closeS, closeS)
    dxDrawImage(closeX, closeY, closeS, closeS, closeHot and A("img/close_hot.png") or A("img/close.png"))
    local pad = s(7)
    dxDrawImage(closeX + pad, closeY + pad, closeS - pad * 2, closeS - pad * 2, A("img/icon_close.png"), 0, 0, 0, closeHot and col(INK) or col(MUTED))
end

local tabRenderOn = false
setTabRender = function(on)
    if on and not tabRenderOn then
        addEventHandler("onClientRender", root, draw, true, "low-9999")
        tabRenderOn = true
    elseif not on and tabRenderOn then
        removeEventHandler("onClientRender", root, draw)
        tabRenderOn = false
    end
end

local function setSearch(state)
    searchFocus = state and true or false
    guiSetInputMode(searchFocus and "no_binds" or "allow_binds")
end

local function setOpen(state)
    if state then
        local board = dummy()
        if board and getElementData(board, "allow") == false then return end
        if open and not sliding then return end
        if open and sliding and slideTo == 1 then return end
        open = true
        scroll = 0
        startSlide(1)
        triggerServerEvent("tab:pedirAvatar", localPlayer)
    else
        if not shown then return end
        if not open and slideTo == 0 then return end
        open = false
        search = ""
        closeHit = nil
        setSearch(false)
        startSlide(0)
    end
end

function isVisible()
    return shown
end

local function toggle()
    if isChatBoxInputActive() or isConsoleActive() then return end
    setOpen(not open)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    avatarFallback = dxCreateTexture(A("img/avatar.png"))
    iconVip = dxCreateTexture(A("img/vip.png"))
    iconPd = dxCreateTexture(A("img/icon_pd.png"))
    iconSura = dxCreateTexture(A("img/icon_sura.png"))
    iconMeca = dxCreateTexture(A("img/icon_meca.png"))
    iconEjc = dxCreateTexture(A("img/icon_ejc.png"))
    iconAk = dxCreateTexture(A("img/ak.png"))
    iconActos = dxCreateTexture(A("img/actos.png"))
    iconPing = dxCreateTexture(A("img/ping.png"))
    avatarShader = dxCreateShader(CIRCLE)
    toggleControl("scoreboard", false)
    setTimer(function()
        triggerServerEvent("tab:pedirAvatar", localPlayer)
    end, 2500, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    guiSetInputMode("allow_binds")
    toggleControl("scoreboard", true)
    if isElement(avatarDiscord) then destroyElement(avatarDiscord) end
end)

addEventHandler("tab:recibirAvatar", localPlayer, function(datos)
    if type(datos) ~= "string" or #datos == 0 then return end
    if isElement(avatarDiscord) then destroyElement(avatarDiscord) end
    local file = fileCreate("avatar_temp.png")
    if not file then return end
    fileWrite(file, datos)
    fileClose(file)
    avatarDiscord = dxCreateTexture("avatar_temp.png", "argb", false, "clamp")
    fileDelete("avatar_temp.png")
end)

addEventHandler("onClientClick", root, function(button, state)
    if not open or button ~= "left" or state ~= "down" then return end
    if closeHit and hit(closeHit[1], closeHit[2], closeHit[3], closeHit[4]) then
        setOpen(false)
        cancelEvent()
        return
    end
    if not searchHit then return end
    if hit(searchHit[1], searchHit[2], searchHit[3], searchHit[4]) then
        setSearch(true)
    else
        setSearch(false)
    end
end)

addEventHandler("onClientCharacter", root, function(ch)
    if not open or not searchFocus then return end
    if utf8.len(search) >= 20 then return end
    search = search .. ch
    scroll = 0
end)

addEventHandler("onClientKey", root, function(key, press)
    if key == "tab" then
        if isChatBoxInputActive() or isConsoleActive() then return end
        if press then toggle() end
        cancelEvent()
        return
    end
    if not open or not press then return end
    if key == "escape" then
        setOpen(false)
        cancelEvent()
        return
    end
    if key == "mouse_wheel_up" then
        scroll = math.max(0, scroll - 1)
        return
    elseif key == "mouse_wheel_down" then
        scroll = scroll + 1
        return
    end
    if not searchFocus then return end
    if key == "backspace" then
        local len = utf8.len(search)
        if len > 0 then search = utf8.sub(search, 1, len - 1) end
        scroll = 0
        cancelEvent()
    elseif key == "enter" then
        setSearch(false)
        cancelEvent()
    end
end)

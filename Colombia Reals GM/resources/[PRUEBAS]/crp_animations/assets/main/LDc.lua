---[[

    --» sᴄʀɪᴘᴛ ғᴇɪᴛᴏ ᴘᴏʀ » Pedro Developer

---]]



local screenW, screenH = guiGetScreenSize()

-- Layout lógico del panel (bg.png / coords DX).
local DESIGN_W, DESIGN_H = 460, 960

-- Escala y posición: debajo de crp_chat, dentro de la pantalla.
local screenScale = 1
local parentW, parentH = DESIGN_W, DESIGN_H
local parentX, parentY = 20, 100

local function chatBoxBounds()
    local sw, sh = guiGetScreenSize()
    local base = math.max(0.7, math.min(1.35, math.min(sw / 1920, sh / 1080)))
    local mul, pos = 1, "topleft"
    local res = getResourceFromName("crp_chat")
    if res and getResourceState(res) == "running" and exports.crp_chat and exports.crp_chat.getChatPrefsForPanel then
        local ok, prefs = pcall(function()
            return exports.crp_chat:getChatPrefsForPanel()
        end)
        if ok and type(prefs) == "table" then
            mul = (tonumber(prefs.chatScale) or 100) / 100
            if mul < 0.75 then mul = 0.75 end
            if mul > 1.35 then mul = 1.35 end
            pos = tostring(prefs.position or "topleft")
        end
    end
    local scale = math.max(0.55, math.min(1.55, base * mul))
    local w = math.floor(520 * scale + 0.5)
    local h = math.floor(320 * scale + 0.5)
    local m = math.max(8, math.floor(28 * scale + 0.5))
    local x, y
    if pos == "topcenter" then
        x, y = math.floor((sw - w) * 0.5), m
    elseif pos == "topright" then
        x, y = sw - w - m, m
    elseif pos == "midleft" then
        x, y = m, math.floor((sh - h) * 0.5)
    elseif pos == "bottomleft" then
        x, y = m, sh - h - m
    else
        x, y = m, m
    end
    return x, y, w, h, pos, m
end

function rebuildAnimationPanelLayout()
    screenW, screenH = guiGetScreenSize()
    local _, chatY, _, chatH, pos, chatMargin = chatBoxBounds()
    local gap = math.max(8, math.floor(screenH * 0.012))
    local margin = chatMargin or gap
    local top = margin
    local bottom = screenH - margin
    if pos == "bottomleft" then
        bottom = chatY - gap
    elseif pos ~= "topright" then
        top = chatY + chatH + gap
    end
    if bottom - top < 200 then
        top = margin
        bottom = screenH - margin
    end
    local availH = math.max(1, bottom - top)
    local hud = math.max(0.55, math.min(1.55, math.min(screenW / 1920, screenH / 1080)))
    screenScale = math.min(availH / DESIGN_H, (screenW * 0.32) / DESIGN_W, hud)
    parentW = DESIGN_W * screenScale
    parentH = DESIGN_H * screenScale
    parentX = margin
        parentY = top
    if parentY + parentH > bottom then
        parentY = math.max(top, bottom - parentH)
    end
    if refreshVisibleAnimRows then
        refreshVisibleAnimRows()
    end
end

rebuildAnimationPanelLayout()



------------------------------------------------

local function respX (x)

    return (parentX + (x * screenScale));

end

    

local function respY (y)

    return (parentY + (y * screenScale));

end

    

local function respC (scale)

    return (scale * screenScale);

end



local _dxDrawText = dxDrawText;

local function dxDrawText(text, x, y, width, height, ...)

    return _dxDrawText(text, respX(x+(animationY or 0)), respY(y), (respX(x) + respC(width+(animationY or 0))), (respY(y) + respC(height)), ...);

end



local _dxDrawRectangle = dxDrawRectangle;

local function dxDrawRectangle(x, y, width, height, ...)

    return _dxDrawRectangle(respX(x+(animationY or 0)), respY(y), respC(width), respC(height), ...);

end



local _dxDrawImage = dxDrawImage;

local function dxDrawImage(x, y, width, height, ...)

    return _dxDrawImage(respX(x+(animationY or 0)), respY(y), respC(width), respC(height), ...);

end



local cursor = {}

local function isMouseInPosition (x, y, width, height)

    if (not cursor.state) then

        return false

    end

    if not (cursor.x and cursor.y) then

        return false;

    end

    x, y, width, height = respX(x), respY(y), respC(width), respC(height);

    return ((cursor.x >= x and cursor.x <= x + width) and (cursor.y >= y and cursor.y <= y + height));

end



local size = {}

local function drawBorder ( radius, x, y, width, height, color, colorStroke, sizeStroke, postGUI )



    colorStroke = tostring(colorStroke)

    sizeStroke = tostring(sizeStroke)

    if (not size[height..':'..width]) then

        local raw = string.format([[

            <svg width='%s' height='%s' fill='none' xmlns='http://www.w3.org/2000/svg'>

                <mask id='path_inside' fill='#FFFFFF' >

                    <rect width='%s' height='%s' rx='%s' />

                </mask>

                <rect opacity='1' width='%s' height='%s' rx='%s' fill='#FFFFFF' stroke='%s' stroke-width='%s' mask='url(#path_inside)'/>

            </svg>

        ]], width, height, width, height, radius, width, height, radius, colorStroke, sizeStroke)

        size[height..':'..width] = svgCreate(width, height, raw)

    end



    if (size[height..':'..width]) then

        dxDrawImage(x, y, width, height, size[height..':'..width], 0, 0, 0, color, postGUI)

    end



end



local function isEventHandlerAdded( sEventName, pElementAttachedTo, func )

    if type( sEventName ) == 'string' and isElement( pElementAttachedTo ) and type( func ) == 'function' then

        local aAttachedFunctions = getEventHandlers( sEventName, pElementAttachedTo )

        if type( aAttachedFunctions ) == 'table' and #aAttachedFunctions > 0 then

            for i, v in ipairs( aAttachedFunctions ) do

                if v == func then

                    return true

                end

            end

        end

    end

    return false

end

------------------------------------------------    



local effects = {}

favorites = {}
local invitePopup = nil

local function getNearbyDanceTargets(maxDistance)
    local result = {}
    local px, py, pz = getElementPosition(localPlayer)
    local interior = getElementInterior(localPlayer)
    local dimension = getElementDimension(localPlayer)
    for _, player in ipairs(getElementsByType("player")) do
        if player ~= localPlayer and getElementInterior(player) == interior and getElementDimension(player) == dimension then
            local x, y, z = getElementPosition(player)
            local dist = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
            if dist <= (maxDistance or 5) then
                table.insert(result, {
                    element = player,
                    id = tonumber(getElementData(player, "ID")),
                    name = getPlayerName(player) or "Jugador",
                    dist = dist
                })
            end
        end
    end
    table.sort(result, function(a, b)
        return a.dist < b.dist
    end)
    return result
end

local function sendDanceInviteWithSelection(danceCmd, danceName)
    local targets = getNearbyDanceTargets(5)
    if #targets == 0 then
        outputChatBox("No hay jugadores cerca para invitar.", 255, 120, 120)
        return
    end
    if #targets == 1 and targets[1].id then
        triggerServerEvent("onPlayerInviteReceiverToDance", localPlayer, localPlayer, danceCmd, danceName, targets[1].id)
        return
    end

    invitePopup = {
        danceCmd = danceCmd,
        danceName = danceName,
        targets = targets
    }
end

-- Tras toJSON/fromJSON a veces vienen claves numéricas o string; unificar para comparar.
local function getFavoriteAnimName(entry)
    if type(entry) ~= "table" then
        return nil
    end
    return entry[1] or entry["1"]
end



local LIST_TOP = 360
local ROW_STEP = 50
local ROW_H = 48
local FOOTER_RESERVE = 16
local animationsPositions = {}
local visibleAnimRows = 6

function getAnimListHeight()
    return visibleAnimRows * ROW_STEP
end

function refreshVisibleAnimRows()
    local listBottom = DESIGN_H - FOOTER_RESERVE
    local avail = math.max(ROW_STEP * 6, listBottom - LIST_TOP)
    visibleAnimRows = math.max(6, math.min(14, math.floor(avail / ROW_STEP)))
    animationsPositions = {}
    for i = 1, visibleAnimRows do
        animationsPositions[i] = {0, 0, 0, 0}
    end
    if type(pages) == "table" and type(window) == "string"
        and type(config) == "table" and type(config.Animations) == "table"
        and type(config.Animations[window]) == "table" then
        pages[3] = math.max(0, #config.Animations[window] - visibleAnimRows)
        if pages[1] > pages[3] then pages[1] = pages[3] end
        if pages[2] > pages[3] then pages[2] = pages[3] end
    end
end

local barPositions, barTick, window = {15, 15}, getTickCount(), 'Todos'

local pages = {0, 0, 0}
refreshVisibleAnimRows()
pages[3] = 0

local windowEffects = {}

local windows = {
    {78, 231, 14, 20, 'Estilo de marcha'};
    {78, 181, 14, 18, 'Interacciones'};
    {77, 284, 16, 16, 'Social'};
    {77, 335, 16, 16, 'Bailes'};
    {76, 385, 18, 18, 'Objetos'};
    {76, 436, 18, 18, 'Otros'};
    {76, 487, 18, 18, 'Estilo de combate'};
    {76, 538, 18, 18, 'Clasicas'};
    {76, 589, 18, 18, 'Mecanico'};
    {76, 640, 18, 18, 'VIP'};
}

local windowsIndex = {
    ['Estilo de marcha'] = 1;
    ['Interacciones'] = 2;
    ['Social'] = 3;
    ['Bailes'] = 4;
    ['Objetos'] = 5;
    ['Otros'] = 6;
    ['Estilo de combate'] = 7;
    ['Clasicas'] = 8;
    ['Mecanico'] = 9;
    ['VIP'] = 10;
}

local chips = {
    { "Todos", "Todos", "todos" },
    { "Estilo de marcha", "Caminar", "walk" },
    { "Interacciones", "Social", "hands" },
    { "Social", "Charla", "chat" },
    { "Bailes", "Bailes", "dance" },
    { "Objetos", "Objetos", "box" },
    { "Otros", "Otros", "spark" },
    { "Estilo de combate", "Combate", "fight" },
    { "Clasicas", "Clasicas", "classic" },
    { "Mecanico", "Mecanico", "wrench" },
    { "VIP", "VIP", "crown" },
}

local PAD = 18
local CHIP_TOP = 84
local CHIP_W = 136
local CHIP_H = 44
local CHIP_GAP = 8
local CHIP_COLS = 3
local SEARCH_Y = 300
local SEARCH_H = 44
local SEARCH_W = 320
local BTN = 44
local searchFocused = false
local lastSearchQuery = ""

local function chipBox(index)
    local col = (index - 1) % CHIP_COLS
    local row = math.floor((index - 1) / CHIP_COLS)
    local x = PAD + col * (CHIP_W + CHIP_GAP)
    local y = CHIP_TOP + row * (CHIP_H + CHIP_GAP)
    return x, y, CHIP_W, CHIP_H
end

local function searchButtonBox(index)
    local x = PAD + SEARCH_W + 8 + ((index - 1) * (BTN + 8))
    return x, SEARCH_Y, BTN, BTN
end

local function rowBox(line)
    local y = LIST_TOP + ((line - 1) * ROW_STEP)
    return PAD, y, 408, ROW_H
end

local coupleCmds

local function isCoupleCmd(cmd)
    if not coupleCmds then
        coupleCmds = {}
        if type(config) == "table" and type(config.CoupleDances) == "table" then
            for _, dance in pairs(config.CoupleDances) do
                if type(dance) == "table" then
                    if dance.maleCmd then coupleCmds[dance.maleCmd] = true end
                    if dance.femaleCmd then coupleCmds[dance.femaleCmd] = true end
                end
            end
        end
    end
    return coupleCmds[tostring(cmd or "")] == true
end

local function searchQuery()
    if not isElement(searchEdit) then
        return ""
    end
    local text = guiGetText(searchEdit) or ""
    if text == "" or text == "Buscar..." then
        return ""
    end
    return text
end

local browseCache
local browseKey = ""

local function buildAnimBrowse()
    local query = searchQuery()
    if query ~= lastSearchQuery then
        lastSearchQuery = query
        pages[1], pages[2] = 0, 0
    end
    local key = tostring(window) .. "\n" .. query
    if browseCache and browseKey == key then
        pages[3] = math.max(0, #browseCache - #animationsPositions)
        if pages[1] > pages[3] then pages[1] = pages[3] end
        if pages[2] > pages[3] then pages[2] = pages[3] end
        return browseCache
    end
    local q = string.upper(query)
    local searching = query ~= ""
    local out = {}
    local function consider(row, cat)
        if type(row) ~= "table" then
            return
        end
        local name = string.upper(tostring(row[1] or ""))
        if searching and not string.find(name, q, 1, true) then
            return
        end
        out[#out + 1] = { row, cat }
    end
    if window == "Todos" then
        for i = 1, #windows do
            local cat = windows[i][5]
            local list = config.Animations[cat]
            if type(list) == "table" then
                for j = 1, #list do
                    consider(list[j], cat)
                end
            end
        end
    else
        local list = config.Animations[window]
        if type(list) == "table" then
            for j = 1, #list do
                consider(list[j], window)
            end
        end
    end
    pages[3] = math.max(0, #out - #animationsPositions)
    if pages[1] > pages[3] then pages[1] = pages[3] end
    if pages[2] > pages[3] then pages[2] = pages[3] end
    browseKey = key
    browseCache = out
    return out
end

local function selectChip(cat)
    if window == cat then
        return
    end
    window = cat
    pages = { 0, 0, 0 }
    lastSearchQuery = searchQuery()
    buildAnimBrowse()
end

-- Escritura permitida (no declarar este archivo en meta.xml como <file>).
local FAVORITES_STORAGE_XML = 'assets/xml/favorites_storage.xml'
local FAVORITES_LEGACY_XML = 'assets/xml/savedata.xml'

local function normalizeFavoriteEntry(entry)
    if type(entry) ~= "table" then
        return nil
    end
    local n1 = entry[1] ~= nil and entry[1] or entry["1"]
    local n2 = entry[2] ~= nil and entry[2] or entry["2"]
    local n3 = entry[3] ~= nil and entry[3] or entry["3"]
    local n4 = entry[4] ~= nil and entry[4] or entry["4"]
    if n1 == nil then
        return nil
    end
    if type(n3) == "table" then
        local t = {}
        for k, val in pairs(n3) do
            t[k] = val
        end
        n3 = t
    end
    local win = entry.window or entry["window"]
    local icon = entry.icon or entry["icon"]
    local out = { n1, n2, n3, n4 }
    out.window = win
    if icon then
        out.icon = icon
    elseif win and windowsIndex[win] then
        out.icon = windowsIndex[win]
    end
    return out
end

local function normalizeFavoritesList(list)
    if type(list) ~= "table" then
        return {}
    end
    local out = {}
    for i = 1, #list do
        local e = normalizeFavoriteEntry(list[i])
        if e then
            out[#out + 1] = e
        end
    end
    return out
end

local function copyAnimRowForFavorite(v)
    local n1, n2, n3, n4 = v[1], v[2], v[3], v[4]
    if type(n3) == "table" then
        local t = {}
        for k, val in pairs(n3) do
            t[k] = val
        end
        n3 = t
    end
    return { n1, n2, n3, n4 }
end

local function favoritesEntryMatches(entry, animName, animWindow)
    if type(entry) ~= "table" then
        return false
    end
    if getFavoriteAnimName(entry) ~= animName then
        return false
    end
    local w = entry.window or entry["window"]
    return w == animWindow
end

local function findFavoriteIndexForAnim(animName, animWindow)
    for i = 1, #favorites do
        if favoritesEntryMatches(favorites[i], animName, animWindow) then
            return i
        end
    end
    return nil
end

local createdFonts = {}
local cachedFonts = {}

-- crp_assets_02 exporta loadFont(nombreSinExtension, tamaño), no useFont.
-- Nombres = archivos en crp_assets_02/assets/fonts/<nombre>.ttf (ajusta si tus .ttf se llaman distinto).
local panelFontFile = {
    bold = 'sf-bold',
    regular = 'sf-regular',
}

local localFontFile = {
    title = 'assets/fonts/inter28pt_extrabold.ttf',
    subtitle = 'assets/fonts/Inter_28pt-ExtraLightItalic.ttf',
    medium = 'assets/fonts/Inter_24pt-MediumItalic.ttf',
}

local function getFont(font, size)

    if not cachedFonts[font..':'..size] then
        cachedFonts[font..':'..size] = {font, size}
    end

    local key = font .. ':' .. size .. ':' .. tostring(screenScale)

    if createdFonts[key] then
        return createdFonts[key]
    end

    local localPath = localFontFile[font]
    if localPath then
        local px = math.max(8, math.floor((size * screenScale) + 0.5))
        local face = dxCreateFont(localPath, px, false, 'cleartype') or 'default-bold'
        createdFonts[key] = face
        return face
    end

    local stem = panelFontFile[font] or panelFontFile.regular or 'sf-regular'
    local px = math.max(1, math.floor(respC(size / 1.25) + 0.5))
    local assetsRes = getResourceFromName('crp_assets_02')
    local face = 'default'

    if assetsRes and getResourceState(assetsRes) == 'running' then
        local ok, result = pcall(function()
            return exports.crp_assets_02:loadFont(stem, px)
        end)
        if ok and result then
            face = result
        end
    end

    createdFonts[key] = face
    return createdFonts[key]
end

addEventHandler("onClientResourceStart", root, function(res)
    if getResourceName(res) == "crp_assets_02" then
        for i,v in pairs(cachedFonts) do
            getFont(v[1], v[2])
            createdFonts = {}
        end
    end
end)

function drawAnimations()
    cursor.state = isCursorShowing()
    if cursor.state then
        local cursorX, cursorY = getCursorPosition()
        cursor.x, cursor.y = cursorX * screenW, cursorY * screenH
    end

    local elapsed = getTickCount() - tick
    local alpha
    if elapsed >= 150 then
        alpha = interpolate[2]
        animationY = animation[2]
    else
        local t = elapsed / 150
        alpha = interpolateBetween(interpolate[1], 0, 0, interpolate[2], 0, 0, t, "Linear")
        animationY = interpolateBetween(animation[1], 0, 0, animation[2], 0, 0, t, "InOutQuad")
    end

    local titleFont = getFont("title", 28)
    local subFont = getFont("subtitle", 13)
    local mediumFont = getFont("medium", 13)
    dxDrawText("ANIMACIONES", PAD, 16, 280, 34, animationUiToColor("accent", alpha), 1, titleFont, "left", "center")
    dxDrawText("HAZ CLIC EN EL BOTÓN PARA VER LA ANIMACIÓN", PAD, 50, 420, 20, animationUiToColor("textMain", alpha), 1, subFont, "left", "center")

    for i = 1, #chips do
        local cat, label, icon = chips[i][1], chips[i][2], chips[i][3]
        local x, y, w, h = chipBox(i)
        local selected = window == cat
        local hover = isMouseInPosition(x, y, w, h)
        dxDrawImage(x, y, w, h, (selected or hover) and "assets/images/chip_on.png" or "assets/images/chip.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
        dxDrawImage(x + 10, y + 13, 18, 18, "assets/images/cats/" .. icon .. ".png", 0, 0, 0, tocolor(255, 255, 255, alpha))
        dxDrawText(label, x + 34, y, w - 42, h, animationUiToColor("textMain", alpha), 1, mediumFont, "left", "center")
    end

    dxDrawImage(PAD, SEARCH_Y, SEARCH_W, SEARCH_H, "assets/images/search_bar.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
    dxDrawImage(PAD + 12, SEARCH_Y + 13, 18, 18, "assets/images/cats/search.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
    local typed = ""
    if isElement(searchEdit) then
        typed = guiGetText(searchEdit) or ""
    end
    local showPlaceholder = typed == "" or typed == "Buscar..."
    dxDrawText(showPlaceholder and "Buscar..." or typed, PAD + 38, SEARCH_Y, SEARCH_W - 50, SEARCH_H, showPlaceholder and animationUiToColor("textMuted", alpha * 0.75) or animationUiToColor("textMain", alpha), 1, mediumFont, "left", "center")

    local usersX = searchButtonBox(1)
    local gearX = searchButtonBox(2)
    dxDrawImage(usersX, SEARCH_Y, BTN, BTN, "assets/images/icon_btn.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
    dxDrawImage(usersX + 12, SEARCH_Y + 12, 20, 20, "assets/images/cats/users.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
    dxDrawImage(gearX, SEARCH_Y, BTN, BTN, "assets/images/icon_btn.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
    dxDrawImage(gearX + 12, SEARCH_Y + 12, 20, 20, "assets/images/cats/gear.png", 0, 0, 0, tocolor(255, 255, 255, alpha))

    local list = buildAnimBrowse()
    local nameFont = getFont("title", 16)
    local favOn = {}
    for fi = 1, #favorites do
        local fav = favorites[fi]
        local favName = getFavoriteAnimName(fav)
        local favWin = fav and (fav.window or fav["window"])
        if favName and favWin then
            favOn[tostring(favWin) .. "\0" .. tostring(favName)] = true
        end
    end
    local from = (pages[1] or 0) + 1
    local to = math.min(#list, from + #animationsPositions - 1)
    for i = from, to do
        local line = i - pages[1]
        do
            local entry, cat = list[i][1], list[i][2]
            local rx, ry, rw, rh = rowBox(line)
            local hover = isMouseInPosition(rx, ry, rw, rh)
            dxDrawImage(rx, ry, rw, rh, hover and "assets/images/row_on.png" or "assets/images/row.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
            dxDrawImage(rx + 12, ry + 14, 20, 20, "assets/images/cats/user.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
            dxDrawText(tostring(entry[1] or ""), rx + 42, ry, 250, rh, tocolor(255, 255, 255, alpha), 1, nameFont, "left", "center")

            local starred = favOn[tostring(cat) .. "\0" .. tostring(entry[1] or "")] == true
            local starX, starY = rx + rw - 32, ry + 15
            if isCoupleCmd(entry[2]) then
                dxDrawImage(starX - 26, starY, 18, 18, "assets/images/invite.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
            end
            dxDrawImage(starX, starY, 18, 18, starred and "assets/images/cats/star_on.png" or "assets/images/cats/star.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
        end
    end

    local listH = math.max(ROW_H, DESIGN_H - LIST_TOP - 18)
    local barW = 8
    local barX = DESIGN_W - 16
    local function drawRoundBar(x, y, w, h, color)
        local cap = w
        if h <= cap then
            dxDrawImage(x, y, w, cap, "assets/images/scroll_cap.png", 0, 0, 0, color)
            return
        end
        dxDrawImage(x, y, cap, cap, "assets/images/scroll_cap.png", 0, 0, 0, color)
        dxDrawImage(x, y + h - cap, cap, cap, "assets/images/scroll_cap.png", 0, 0, 0, color)
        dxDrawImage(x, y + cap * 0.5, w, math.max(1, h - cap), "assets/images/scroll_body.png", 0, 0, 0, color)
    end
    drawRoundBar(barX, LIST_TOP, barW, listH, tocolor(90, 16, 16, math.floor(alpha * 0.55)))
    if pages[3] > 0 then
        local thumbH = math.max(36, listH * (#animationsPositions / math.max(1, #list)))
        local travel = math.max(1, listH - thumbH)
        local thumbY = LIST_TOP + (travel * (pages[2] / math.max(1, pages[3])))
        drawRoundBar(barX, thumbY, barW, thumbH, animationUiToColor("accent", alpha))
        if moving then
            local start = parentY + (LIST_TOP * screenScale)
            local finish = parentY + ((LIST_TOP + listH) * screenScale)
            local _, cy = getCursorPosition()
            local my = cy * screenH
            if my < start then
                pages[1], pages[2] = 0, 0 
            elseif my > finish then
                pages[1], pages[2] = pages[3], pages[3] 
            else
                local percentage = ((my - start) / math.max(1, screenScale * listH)) * 100
                local newPage = (pages[3] / 100) * percentage
                pages[1], pages[2] = math.floor(newPage), newPage
            end
            if not getKeyState("mouse1") then
                moving = nil 
            end
        end
    else
        drawRoundBar(barX, LIST_TOP, barW, listH, animationUiToColor("accent", alpha))
    end

    if invitePopup and invitePopup.targets then
        local popupX, popupY, popupW = 48, LIST_TOP, 300
        drawBorder(5, popupX, popupY, popupW, 195, animationUiToColor("popupBg", alpha * 0.96))
        dxDrawText("Elegir jugador para invitar", popupX + 10, popupY + 8, popupW - 30, 14, animationUiToColor("textMain", alpha), 1, getFont("bold", 10))
        dxDrawText("X", popupX + popupW - 16, popupY + 7, 12, 12, animationUiToColor("closeBtn", alpha), 1, getFont("bold", 10))
        local allRowY = popupY + 30
        if isMouseInPosition(popupX + 8, allRowY, popupW - 16, 20) then
            drawBorder(3, popupX + 8, allRowY, popupW - 16, 20, animationUiToColor("accent", alpha * 0.28))
        end
        dxDrawText("Invitar a todos", popupX + 14, allRowY + 2, popupW - 20, 16, animationUiToColor("accentCyanSoft", alpha), 1, getFont("bold", 9))
        local maxRows = math.min(#invitePopup.targets, 5)
        for row = 1, maxRows do
            local target = invitePopup.targets[row]
            local rowY = popupY + 55 + ((row - 1) * 25)
            if target and target.id then
                if isMouseInPosition(popupX + 8, rowY, popupW - 16, 20) then
                    drawBorder(3, popupX + 8, rowY, popupW - 16, 20, animationUiToColor("rowHover", alpha * 0.22))
                end
                dxDrawText(target.name, popupX + 14, rowY + 2, popupW - 20, 16, animationUiToColor("textMuted", alpha), 1, getFont("regular", 9))
            end
        end
    end
end


addEventHandler('onClientKey', root, 



    function(key, press) 



        if (isEventHandlerAdded('onClientRender', root, drawAnimations) and press) then 



            if (key == 'mouse_wheel_down') then 



                if (pages[1] < pages[3]) then 



                    pages[1] = pages[1] + 1

                    pages[2] = pages[1]



                end



                if (pages[2] > pages[3]) then 



                    pages[2] = pages[3]



                end



            elseif (key == 'mouse_wheel_up') then 



                if (pages[1] > 0) then



                    pages[1] = pages[1] - 1

                    pages[2] = pages[1]



                end



                if (pages[2] > pages[3]) then 



                    pages[2] = pages[3]



                end



            end



        end



    end



)



addEventHandler('onClientClick', root, 
    function(b, s)
        if b ~= "left" or s ~= "down" then
            return
        end
        if not isEventHandlerAdded("onClientRender", root, drawAnimations) then
            return
        end

        if isMouseInPosition(DESIGN_W - 18, LIST_TOP, 16, DESIGN_H - LIST_TOP - 18) then
                    moving = true
            return
        end

                    if invitePopup and invitePopup.targets then
            local popupX, popupY, popupW = 48, LIST_TOP, 300
            if isMouseInPosition(popupX + popupW - 20, popupY + 4, 18, 18) then
                            invitePopup = nil
                            return
                        end
            if isMouseInPosition(popupX + 8, popupY + 30, popupW - 16, 20) then
                            for _, target in ipairs(invitePopup.targets) do
                                if target and target.id then
                                    triggerServerEvent("onPlayerInviteReceiverToDance", localPlayer, localPlayer, invitePopup.danceCmd, invitePopup.danceName, target.id)
                                end
                            end
                            invitePopup = nil
                            return
                        end
                        local maxRows = math.min(#invitePopup.targets, 5)
                        for row = 1, maxRows do
                            local target = invitePopup.targets[row]
                            local rowY = popupY + 55 + ((row - 1) * 25)
                if target and target.id and isMouseInPosition(popupX + 8, rowY, popupW - 16, 20) then
                                triggerServerEvent("onPlayerInviteReceiverToDance", localPlayer, localPlayer, invitePopup.danceCmd, invitePopup.danceName, target.id)
                                invitePopup = nil
                                return
                            end
                        end
                        return
                    end

        if isMouseInPosition(PAD, SEARCH_Y, SEARCH_W, SEARCH_H) then
            searchFocused = true
            if isElement(searchEdit) then
                if guiGetText(searchEdit) == "Buscar..." then
                    guiSetText(searchEdit, "")
                end
                guiBringToFront(searchEdit)
            end
            guiSetInputEnabled(true)
            return
        end

        searchFocused = false
        guiSetInputEnabled(false)
        if isElement(searchEdit) and guiGetText(searchEdit) == "" then
            guiSetText(searchEdit, "Buscar...")
        end

        local usersX, usersY, usersW, usersH = searchButtonBox(1)
        if isMouseInPosition(usersX, usersY, usersW, usersH) then
            removeAnimations()
            setTimer(function()
                if type(openFavoritesPanel) == "function" then
                    openFavoritesPanel()
                end
            end, 180, 1)
            return
        end
        local gearX, gearY, gearW, gearH = searchButtonBox(2)
        if isMouseInPosition(gearX, gearY, gearW, gearH) then
            if type(openFavoritesPanel) == "function" then
                openFavoritesPanel()
            end
            return
        end

        for i = 1, #chips do
            local x, y, w, h = chipBox(i)
            if isMouseInPosition(x, y, w, h) then
                selectChip(chips[i][1])
                return
            end
        end

        local list = buildAnimBrowse()
                    local line = 0 
        for i = 1, #list do
            if i > pages[1] and line < #animationsPositions then
                line = line + 1
                local rx, ry, rw, rh = rowBox(line)
                if isMouseInPosition(rx, ry, rw, rh) then
                    local entry, cat = list[i][1], list[i][2]
                    local starX, starY = rx + rw - 32, ry + 15
                    if isMouseInPosition(starX, starY, 22, 22) then
                        toggleFavoriteForAnim(entry, cat)
                    elseif isCoupleCmd(entry[2]) and isMouseInPosition(starX - 26, starY, 22, 22) then
                        sendDanceInviteWithSelection(entry[2], entry[1])
                    else
                        triggerServerEvent("Schootz.setAnim", localPlayer, localPlayer, entry[1], entry[3], cat, entry[4])
                    end
                    return
                end
            end
                        end
                    end
)

local function isPlayerUnconsciousLocal()
    return getElementData(localPlayer, "muerto") == true or isPedDead(localPlayer)
end

local animRadarTaken = false

local function hideRadarForAnimations()
    if animRadarTaken then
        return
    end
    local res = getResourceFromName("sistema-radarT")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    local visible = false
    pcall(function()
        visible = exports["sistema-radarT"]:isCustomRadarVisible() == true
    end)
    if not visible then
        return
    end
    animRadarTaken = true
    pcall(function()
        exports["sistema-radarT"]:setCustomRadarVisible(false)
    end)
end

local function restoreRadarAfterAnimations()
    if not animRadarTaken then
        return
    end
    animRadarTaken = false
    local res = getResourceFromName("sistema-radarT")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    pcall(function()
        exports["sistema-radarT"]:setCustomRadarVisible(true)
    end)
end

function openAnimations ()



        if not (isEventHandlerAdded('onClientRender', root, drawAnimations)) then 



            if (isPedInVehicle(localPlayer)) then 



                return 



            end

            if isPlayerUnconsciousLocal() then
                return
            end



            if rebuildAnimationPanelLayout then
                rebuildAnimationPanelLayout()
            end



            tick, interpolate, animation, invitePopup = getTickCount(), {0, 255}, {-DESIGN_W, 0}, nil

            addEventHandler('onClientRender', root, drawAnimations)
            hideRadarForAnimations()

            showCursor(true)




            searchEdit = guiCreateEdit(0, 0, 0, 0, 'Buscar...', false)

            guiEditSetMaxLength(searchEdit, 30)



        else



            removeAnimations()



        end



    end



local function getAnimationPanelKeys()
    local keys = {}
    local seen = {}
    if type(config) ~= "table" then
        return keys
    end
    for _, keyName in ipairs({ config.key2, config.key }) do
        if type(keyName) == "string" and keyName ~= "" and not seen[keyName] then
            seen[keyName] = true
            keys[#keys + 1] = keyName
        end
    end
    return keys
end

local animKeyHoldTimer = nil
local animKeyLongOpened = false
local animKeyIgnoreUp = false

local function isAnimationsListOpen()
    return type(isEventHandlerAdded) == "function"
        and type(drawAnimations) == "function"
        and isEventHandlerAdded("onClientRender", root, drawAnimations)
end

local function isFavoritesOpen()
    return type(isEventHandlerAdded) == "function"
        and type(drawFavorites) == "function"
        and isEventHandlerAdded("onClientRender", root, drawFavorites)
end

local function closeAllAnimationMenus()
    if isAnimationsListOpen() and type(removeAnimations) == "function" then
        removeAnimations()
    end
    if isFavoritesOpen() and type(removeFavorites) == "function" then
        removeFavorites()
    end
end

local function onAnimationHotkeyDown()
    if isPedInVehicle(localPlayer) then
        return
    end
    if isPlayerUnconsciousLocal() then
        return
    end
    if isAnimationsListOpen() or isFavoritesOpen() then
        closeAllAnimationMenus()
        animKeyIgnoreUp = true
        animKeyLongOpened = false
        if isTimer(animKeyHoldTimer) then
            killTimer(animKeyHoldTimer)
            animKeyHoldTimer = nil
        end
        return
    end

    animKeyIgnoreUp = false
    animKeyLongOpened = false
    if isTimer(animKeyHoldTimer) then
        killTimer(animKeyHoldTimer)
    end
    local holdMs = tonumber(config and config.keyHoldMs) or 700
    if holdMs < 300 then holdMs = 300 end
    animKeyHoldTimer = setTimer(function()
        animKeyHoldTimer = nil
        animKeyLongOpened = true
        if type(openAnimations) == "function" then
            openAnimations()
        end
    end, holdMs, 1)
end

local function onAnimationHotkeyUp()
    if isTimer(animKeyHoldTimer) then
        killTimer(animKeyHoldTimer)
        animKeyHoldTimer = nil
    end
    if animKeyIgnoreUp then
        animKeyIgnoreUp = false
        return
    end
    if animKeyLongOpened then
        animKeyLongOpened = false
        return
    end
    if isPedInVehicle(localPlayer) then
        return
    end
    if isPlayerUnconsciousLocal() then
        return
    end
    if isAnimationsListOpen() then
        return
    end
    if type(openFavoritesPanel) == "function" then
        openFavoritesPanel()
    end
end

local function bindAnimationPanelKeys()
    for _, keyName in ipairs(getAnimationPanelKeys()) do
        bindKey(keyName, "down", onAnimationHotkeyDown)
        bindKey(keyName, "up", onAnimationHotkeyUp)
    end
end

local function unbindAnimationPanelKeys()
    if isTimer(animKeyHoldTimer) then
        killTimer(animKeyHoldTimer)
        animKeyHoldTimer = nil
    end
    for _, keyName in ipairs(getAnimationPanelKeys()) do
        unbindKey(keyName, "down", onAnimationHotkeyDown)
        unbindKey(keyName, "up", onAnimationHotkeyUp)
    end
end



function removeAnimations()

    

    if (isEventHandlerAdded('onClientRender', root, drawAnimations)) then 
        invitePopup = nil

    

        if (interpolate[1] == 0) then 

    

            tick, interpolate, animation = getTickCount(), {255, 0}, {0, -DESIGN_W}

            showCursor(false)
            restoreRadarAfterAnimations()

            setTimer(function()

                removeEventHandler('onClientRender', root, drawAnimations)




                searchFocused = false
                guiSetInputEnabled(false)
                if (isElement(searchEdit)) then 
                    destroyElement(searchEdit) 
                end 



            end, 150, 1)

    

        end



    end



end



function isFavoriteAnimation(animation, animWindow)
    for i = 1, #favorites do
        local entry = favorites[i]
        if animWindow ~= nil then
            if favoritesEntryMatches(entry, animation, animWindow) then
                return true
            end
        else
            if getFavoriteAnimName(entry) == animation then
                return true
            end
        end
    end
    return false
end



ossos = {}

posNaTabela = {}

playersAnim = {}



bindKey("space", 'down', function()
    -- Llevar paca (crp_craft_marihuana): Espacio debe poder usarse para sprint/correr sin soltar la paca.
    if getElementData(localPlayer, 'crp_carry_paca') then
        return
    end
    triggerServerEvent('Caio.onPararAnimation', localPlayer)
end)



addEvent('JOAO.stopAnimationsClient', true)

local boneProcessActive = false

local function syncBoneProcessHandler()
	local has = false
	for i = 1, #playersAnim do
		if playersAnim[i] and isElement(playersAnim[i]) then
			has = true
			break
		end
	end
	if has and not boneProcessActive then
		addEventHandler('onClientPedsProcessed', root, processBoneAnimations, false, 'low')
		boneProcessActive = true
	elseif not has and boneProcessActive then
		removeEventHandler('onClientPedsProcessed', root, processBoneAnimations)
		boneProcessActive = false
	end
end

function processBoneAnimations()
	for indx = #playersAnim, 1, -1 do
		local thePlayersAnim = playersAnim[indx]
		if thePlayersAnim and isElement(thePlayersAnim) then
			local near = thePlayersAnim == localPlayer
			if not near then
				local px, py, pz = getElementPosition(localPlayer)
				local x, y, z = getElementPosition(thePlayersAnim)
				near = getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= 30
			end
			if near and isElementStreamedIn(thePlayersAnim) then
				local bones = ossos[thePlayersAnim]
				if bones and #bones > 0 then
					for i = 1, #bones do
						local v = bones[i]
						setElementBoneRotation(thePlayersAnim, v[1], v[2], v[3], v[4])
					end
					updateElementRpHAnim(thePlayersAnim)
				else
					table.remove(playersAnim, indx)
					posNaTabela[thePlayersAnim] = nil
				end
			end
		else
			table.remove(playersAnim, indx)
		end
	end
	if #playersAnim == 0 then
		syncBoneProcessHandler()
	end
end

local upperToken = 0
local upperBodyActive = false

addEventHandler('JOAO.stopAnimationsClient', root, function(player)
	if player == localPlayer then
		upperToken = upperToken + 1
		upperBodyActive = false
	end

	if ossos[player] then
		ossos[player] = nil
		for i = #playersAnim, 1, -1 do
			if playersAnim[i] == player then
				table.remove(playersAnim, i)
			end
		end
		posNaTabela[player] = nil
		if isElement(player) then
			updateElementRpHAnim(player)
		end
		syncBoneProcessHandler()
	end

end)



addEvent('Caio.onSetBonePosition', true)
addEventHandler('Caio.onSetBonePosition', root, function (player, position)
	if not isElement(player) or type(position) ~= "table" then
		return
	end
	local list = {}
	for i, v in pairs(position) do
		local id = tonumber(i)
		if id and type(v) == "table" then
			local x, y, z = tonumber(v[1]), tonumber(v[2]), tonumber(v[3])
			if x and y and z then
				list[#list + 1] = { id, x, y, z, player }
			end
		end
	end
	if #list == 0 then
		return
	end
	ossos[player] = list
	if not posNaTabela[player] then
		playersAnim[#playersAnim + 1] = player
		posNaTabela[player] = #playersAnim
	end
	syncBoneProcessHandler()
end)



addEvent('Caio.onSetAnimation', true)
addEventHandler('Caio.onSetAnimation', root, function (player, animation)
	applyPedAnimation(player, animation)
end)

local UPPER_BONES = { 2, 3, 4, 5, 6, 7, 8, 21, 22, 23, 24, 32, 33, 34 }
local ARM_BONES = { 22, 23, 24, 32, 33, 34 }
local UPPER_SAMPLE_MS = { 800, 1200, 1600, 2000 }

local function readUpperBones(ped)
	local out = {}
	local count = 0
	for i = 1, #UPPER_BONES do
		local id = UPPER_BONES[i]
		local rx, ry, rz = getElementBoneRotation(ped, id)
		if rx then
			out[id] = { rx, ry, rz }
			count = count + 1
		end
	end
	return out, count
end

local function armPoseScore(bones, base)
	local score = 0
	for i = 1, #ARM_BONES do
		local id = ARM_BONES[i]
		local pose = bones[id]
		local origin = base[id]
		if pose and origin then
			score = score + math.abs(pose[1] - origin[1]) + math.abs(pose[2] - origin[2]) + math.abs(pose[3] - origin[3])
		end
	end
	return score
end

local function releaseUpperAim()
	setPedControlState(localPlayer, "aim_weapon", false)
	setPedControlState(localPlayer, "fire", false)
end

local function startUpperCapture(animation, attempt)
	upperToken = upperToken + 1
	local token = upperToken
	attempt = attempt or 1
	upperBodyActive = true
	releaseUpperAim()
	if not isElement(localPlayer) or type(animation) ~= "table" then
		return
	end
	applyPedAnimation(localPlayer, animation)
	local state = { base = nil, best = nil, bestScore = -1 }
	for i = 1, #UPPER_SAMPLE_MS do
		local isLast = i == #UPPER_SAMPLE_MS
		setTimer(function()
			if token ~= upperToken or not isElement(localPlayer) then
				return
			end
			local bones, count = readUpperBones(localPlayer)
			if count >= 6 then
				if not state.base then
					state.base = bones
				else
					local score = armPoseScore(bones, state.base)
					if score >= state.bestScore then
						state.bestScore = score
						state.best = bones
					end
				end
			end
			if not isLast then
				return
			end
			setPedAnimation(localPlayer, nil)
			local payload = state.best or state.base
			if payload then
				triggerServerEvent("Caio.onUpperBodyReady", localPlayer, payload)
			elseif attempt < 3 then
				startUpperCapture(animation, attempt + 1)
			end
		end, UPPER_SAMPLE_MS[i], 1)
	end
end

addEventHandler("onClientKey", root, function(button, press)
	if not upperBodyActive or not press then
		return
	end
	if button == "mouse1" or button == "mouse2" then
		releaseUpperAim()
		cancelEvent()
	end
end, true, "high")

addEvent("Caio.onSetUpperBodyAnim", true)
addEventHandler("Caio.onSetUpperBodyAnim", root, function(player, animation)
	if player ~= localPlayer then
		return
	end
	startUpperCapture(animation, 1)
end)

ifp = {}

local function resolveIfpPath(name)
    local rel = "assets/ifp/" .. name .. ".ifp"
    local resName = getResourceName(getThisResource())
    local colon = ":" .. resName .. "/" .. rel
    if fileExists(rel) then
        return rel
    end
    if fileExists(colon) then
        return colon
    end
    return nil
end

local function tryLoadIfpHandle(path, ifpName)
    -- En esta version de MTA el segundo parametro es obligatorio.
    if type(ifpName) ~= "string" or ifpName == "" then
        return nil, nil
    end

    local handle = engineLoadIFP(path, ifpName)
    if handle then
        return handle, "engineLoadIFP(path, ifpName)"
    end

    return nil, nil
end

local function getIfpNamesFromMeta()
    local ifpNames = {}
    local ifpSeen = {}
    local resName = getResourceName(getThisResource())
    local metaCandidates = {
        ":" .. resName .. "/meta.xml",
        "meta.xml",
    }

    for _, metaPath in ipairs(metaCandidates) do
        local metaXml = xmlLoadFile(metaPath)
        if metaXml then
            local idx = 0
            while true do
                local fileNode = xmlFindChild(metaXml, "file", idx)
                if not fileNode then
                    break
                end

                local src = xmlNodeGetAttribute(fileNode, "src")
                if type(src) == "string" then
                    local normalized = src:gsub("\\", "/")
                    local ifpName = normalized:match("^assets/ifp/(.+)%.ifp$")
                    if ifpName and not ifpSeen[ifpName] then
                        ifpSeen[ifpName] = true
                        table.insert(ifpNames, ifpName)
                    end
                end

                idx = idx + 1
            end
            xmlUnloadFile(metaXml)

            if #ifpNames > 0 then
                return ifpNames
            end
        end
    end

    return ifpNames
end

local function getIfpNamesToLoad()
    local names = getIfpNamesFromMeta()

    -- Compatibilidad con configuraciones antiguas: si no se pudo leer meta.xml
    -- se conserva el comportamiento previo usando la tabla IFPS de LDg.lua.
    if #names == 0 and type(IFPS) == "table" then
        local seen = {}
        for _, ifpName in ipairs(IFPS) do
            if type(ifpName) == "string" and not seen[ifpName] then
                seen[ifpName] = true
                table.insert(names, ifpName)
            end
        end
    end

    return names
end

local missingIfpValidationDone = false

local function warnMissingIfpsInConfig(declaredIfpNames)
    if missingIfpValidationDone then
        return
    end
    missingIfpValidationDone = true

    local declared = {}
    for _, ifpName in ipairs(declaredIfpNames) do
        declared[ifpName] = true
    end

    if type(config) ~= "table" or type(config.Animations) ~= "table" then
        return
    end

    local warned = {}
    for categoryName, entries in pairs(config.Animations) do
        if type(entries) == "table" then
            for _, entry in ipairs(entries) do
                local isIfp = type(entry) == "table" and entry[4] == "IFP"
                local ifpName = isIfp and type(entry[3]) == "table" and entry[3][1] or nil
                if type(ifpName) == "string" and not declared[ifpName] and not warned[ifpName] then
                    warned[ifpName] = true
                    outputDebugString(string.format(
                        "[LDc] Aviso: la animacion IFP '%s' (%s) no tiene <file src='assets/ifp/%s.ifp' /> en meta.xml",
                        tostring(entry[1] or "sin_nombre"),
                        tostring(categoryName),
                        tostring(ifpName)
                    ), 2)
                end
            end
        end
    end
end

local function tryLoadAllIfps()
    local ifpNames = getIfpNamesToLoad()
    warnMissingIfpsInConfig(ifpNames)

    for _, ifpName in ipairs(ifpNames) do
        if not ifp[ifpName] then
            local path = resolveIfpPath(ifpName)
            if path then
                local elem, mode = tryLoadIfpHandle(path, ifpName)
                if elem then
                    ifp[ifpName] = elem
                    outputDebugString(string.format("[LDc] Loaded IFP '%s' from '%s' using %s", tostring(ifpName), tostring(path), tostring(mode)))
                else
                    outputDebugString(string.format("[LDc] Failed to engineLoadIFP for '%s' (path: %s)", tostring(ifpName), tostring(path)), 2)
                end
            end
        end
    end
end

setTimer(tryLoadAllIfps, 800, 1)

addEventHandler("onClientResourceFileDownloadComplete", root, function(a, b)
    local theResource, fileName = a, b
    if type(a) == "string" then
        theResource, fileName = getThisResource(), a
    end
    if theResource ~= getThisResource() or type(fileName) ~= "string" then
        return
    end
    if string.find(fileName, "assets/ifp", 1, true) or string.find(fileName, "assets\\ifp", 1, true) then
        setTimer(tryLoadAllIfps, 150, 1)
    end
end, false)

-- Modelos de objetos: rutas con prefijo :recurso/ (recomendado en cliente MTA) + reintentos hasta que los <file> estén en caché.
local CUSTOM_OBJECT_MODELS = {
    { txd = "assets/object/prancheta.txd", dff = "assets/object/prancheta.dff", id = 1933 },
    { txd = "assets/object/maleta.txd", dff = "assets/object/maleta.dff", id = 1934 },
    { txd = "assets/object/umbrella.txd", dff = "assets/object/umbrella.dff", id = 14864 },
    { txd = "assets/object/camera.txd", dff = "assets/object/camera.dff", id = 367 },
    { txd = "assets/object/microfono.txd", dff = "assets/object/microfono.dff", id = 2966 },

}

local customObjectModelsLoaded = false
local customObjectLoadAttempts = 0

local function objectFilePathCandidates(relativePath)
    local resName = getResourceName(getThisResource())
    return {
        ":" .. resName .. "/" .. relativePath,
        relativePath,
    }
end

local function resolveClientFile(relativePath)
    for _, p in ipairs(objectFilePathCandidates(relativePath)) do
        if fileExists(p) then
            return p
        end
    end
    return nil
end

local function allObjectFilesOnDisk()
    for _, m in ipairs(CUSTOM_OBJECT_MODELS) do
        if not resolveClientFile(m.txd) or not resolveClientFile(m.dff) then
            return false
        end
    end
    return true
end

local function loadCustomObjectModels()
    if customObjectModelsLoaded then
        return true
    end
    if not allObjectFilesOnDisk() then
        return false
    end
    for _, m in ipairs(CUSTOM_OBJECT_MODELS) do
        local txdPath = resolveClientFile(m.txd)
        local dffPath = resolveClientFile(m.dff)
        local txdElem = engineLoadTXD(txdPath)
        if txdElem then
            engineImportTXD(txdElem, m.id)
        else
            outputDebugString("[crp_animations] No se pudo cargar TXD: " .. tostring(txdPath), 1)
        end
        local dffElem = engineLoadDFF(dffPath, m.id)
        if dffElem then
            engineReplaceModel(dffElem, m.id)
        else
            outputDebugString("[crp_animations] No se pudo cargar DFF: " .. tostring(dffPath), 1)
        end
    end
    if type(engineStreamingRequestModel) == "function" then
        for _, m in ipairs(CUSTOM_OBJECT_MODELS) do
            engineStreamingRequestModel(m.id, false)
        end
    end
    customObjectModelsLoaded = true
    return true
end

local function pollLoadCustomObjectModels()
    if customObjectModelsLoaded then
        return
    end
    customObjectLoadAttempts = customObjectLoadAttempts + 1
    if loadCustomObjectModels() then
        return
    end
    if customObjectLoadAttempts < 100 then
        setTimer(pollLoadCustomObjectModels, 300, 1)
    else
        outputDebugString("[crp_animations] Tiempo de espera cargando texturas de objetos (comprueba que existan los .txd/.dff en el recurso).", 2)
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    customObjectLoadAttempts = 0
    setTimer(pollLoadCustomObjectModels, 200, 1)
end, false)

addEventHandler("onClientResourceFileDownloadComplete", root, function(a, b)
    local theResource, fileName = a, b
    if type(a) == "string" then
        theResource, fileName = getThisResource(), a
    end
    if theResource ~= getThisResource() or customObjectModelsLoaded then
        return
    end
    if type(fileName) ~= "string" then
        return
    end
    local isObjectFile = string.find(fileName, "assets/object", 1, true)
        or string.find(fileName, "assets\\object", 1, true)
    if isObjectFile then
        setTimer(loadCustomObjectModels, 100, 1)
    end
end, false)

function loadDataFromXML()
    local function tryLoad(path)
        local xmlFile = xmlLoadFile(path)
        if not xmlFile then
            return nil
        end
        local favoritesNode = xmlFindChild(xmlFile, 'favoritesTable', 0)
        local raw = favoritesNode and xmlNodeGetValue(favoritesNode)
        xmlUnloadFile(xmlFile)
        if type(raw) == "string" and raw ~= "" then
            local ok, decoded = pcall(fromJSON, raw)
            if ok and type(decoded) == "table" then
                return decoded
            end
        end
        return nil
    end
    local list = tryLoad(FAVORITES_STORAGE_XML) or tryLoad(FAVORITES_LEGACY_XML)
    favorites = normalizeFavoritesList(list or {})
end

loadDataFromXML()

function saveFavorites()
    local xmlFile = xmlLoadFile(FAVORITES_STORAGE_XML)
    if not xmlFile then
        xmlFile = xmlCreateFile(FAVORITES_STORAGE_XML, 'favorites')
    end
    if not xmlFile then
        return
    end
    local favoritesNode = xmlFindChild(xmlFile, 'favoritesTable', 0)
    if not favoritesNode then
        favoritesNode = xmlCreateChild(xmlFile, 'favoritesTable')
    end
    xmlNodeSetValue(favoritesNode, toJSON(favorites))
    xmlSaveFile(xmlFile)
    xmlUnloadFile(xmlFile)
end

function toggleFavoriteForAnim(v, animWindow)
    local idx = findFavoriteIndexForAnim(v[1], animWindow)
    if idx then
        table.remove(favorites, idx)
        saveFavorites()
        return
    end
    if #favorites > 6 then
        table.remove(favorites, 1)
    end
    local row = copyAnimRowForFavorite(v)
    row.icon = windowsIndex[animWindow]
    row.window = animWindow
    table.insert(favorites, row)
    saveFavorites()
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    rebuildAnimationPanelLayout()
    loadDataFromXML()
    bindAnimationPanelKeys()
end, false)

addEventHandler("onClientRestore", root, function()
    rebuildAnimationPanelLayout()
end, false)

addEventHandler("onClientResourceStop", resourceRoot, function()
    unbindAnimationPanelKeys()
    restoreRadarAfterAnimations()
end, false)
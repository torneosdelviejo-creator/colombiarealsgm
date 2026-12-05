---[[

    --» sᴄʀɪᴘᴛ ғᴇɪᴛᴏ ᴘᴏʀ » Pedro Developer

---]]



local screenW, screenH = guiGetScreenSize()

local FAV_DESIGN = 270
local screenScale = 1
local parentW, parentH = FAV_DESIGN, FAV_DESIGN
local parentX, parentY = 20, 100

local function favoritesChatTop()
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
    local h = math.floor(320 * scale + 0.5)
    local m = math.max(8, math.floor(28 * scale + 0.5))
    if pos == "topright" then
        return m + math.max(8, math.floor(sh * 0.012))
    end
    if pos == "bottomleft" then
        return m
    end
    local y = (pos == "midleft") and math.floor((sh - h) * 0.5) or m
    return y + h + math.max(8, math.floor(sh * 0.012))
end

local function rebuildFavoritesPanelLayout()
    screenW, screenH = guiGetScreenSize()
    local topLimit = favoritesChatTop()
    local margin = math.max(8, math.floor(screenH * 0.012))
    local availH = math.max(180, screenH - topLimit - margin)
    local hud = math.min(screenW / 1920, screenH / 1080)
    screenScale = math.min(1.55, math.max(0.72, hud * 1.15))
    if FAV_DESIGN * screenScale > availH then
        screenScale = availH / FAV_DESIGN
    end
    if FAV_DESIGN * screenScale > screenW * 0.7 then
        screenScale = (screenW * 0.7) / FAV_DESIGN
    end
    parentW = FAV_DESIGN * screenScale
    parentH = FAV_DESIGN * screenScale
    parentX = (screenW - parentW) * 0.5
    parentY = topLimit + math.max(0, (availH - parentH) * 0.5)
    if parentY < topLimit then
        parentY = topLimit
    end
end

rebuildFavoritesPanelLayout()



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

    return _dxDrawText(text, respX(x), respY(y+(animationY or 0)), (respX(x) + respC(width)), (respY(y+(animationY or 0)) + respC(height)), ...);

end



local _dxDrawRectangle = dxDrawRectangle;

local function dxDrawRectangle(x, y, width, height, ...)

    return _dxDrawRectangle(respX(x), respY(y+(animationY or 0)), respC(width), respC(height), ...);

end



local _dxDrawImage = dxDrawImage;

local function dxDrawImage(x, y, width, height, ...)

    return _dxDrawImage(respX(x), respY(y+(animationY or 0)), respC(width), respC(height), ...);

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



local createdFonts = {}

local localFontFile = {
    title = 'assets/fonts/inter28pt_extrabold.ttf',
    subtitle = 'assets/fonts/Inter_28pt-ExtraLightItalic.ttf',
    medium = 'assets/fonts/Inter_24pt-MediumItalic.ttf',
}

local panelFontFile = {
    bold = 'sf-bold',
    regular = 'sf-regular',
}

local function getFont(font, size)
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





local favoritePositions = {
    {121, 20, 26, 26};
    {194, 44, 26, 26};
    {224, 118, 26, 26};
    {194, 198, 26, 26};
    {52, 199, 26, 26};
    {20, 118, 26, 26};
    {52, 45, 26, 26};
}

local favoriteRectangles = {
    {103, 0, 60, 69};
    {174, 26, 60, 69};
    {210, 96, 60, 69};
    {174, 171, 76, 85};
    {35, 176, 60, 69};
    {3, 97, 60, 69};
    {23, 18, 72, 78};
}

local trianglePositions = {
    {128, 59, 12, 12, 0};
    {177, 78, 12, 12, -45};
    {199, 128, 12, 12, -90};
    {176, 180, 12, 12, -135};
    {79, 178, 12, 12, 135};
    {59, 125, 12, 12, 90};
    {81, 77, 12, 12, 45};
}

local centerCloseButton = {121, 121, 28, 28}

-- 8 segmentos del wheel (circle.png). El de abajo (5) es el botón +.
local SEGMENT_COUNT = 8
local WHEEL_CENTER = 135
local PLUS_SEGMENT = 5
local SEG_X, SEG_Y, SEG_W, SEG_H = 92, 7, 85, 72

local function favoriteIndexFromSegment(seg)
    if not seg or seg == PLUS_SEGMENT then
        return nil
    end
    if seg < PLUS_SEGMENT then
        return seg
    end
    return seg - 1
end

local function getHoveredWheelSegment()
    if not cursor.state or not cursor.x or not cursor.y then
        return nil
    end
    local scx = respX(WHEEL_CENTER)
    local scy = respY(WHEEL_CENTER + (animationY or 0))
    local dx = cursor.x - scx
    local dy = cursor.y - scy
    local dist = math.sqrt(dx * dx + dy * dy)
    local outer = respC(134)
    local inner = respC(50)
    if dist < inner or dist > outer * 1.08 then
        return nil
    end
    -- 0° = arriba; sentido horario
    local ang = math.deg(math.atan2(dx, -dy))
    if ang < 0 then
        ang = ang + 360
    end
    return (math.floor((ang + 22.5) / 45) % SEGMENT_COUNT) + 1
end

local function triggerFavoriteAnim(entry)
    if type(entry) ~= "table" then
        return
    end
    if entry[1] then
        triggerServerEvent('Schootz.setAnim', localPlayer, localPlayer, entry[1], entry[3], entry.window, entry[4])
    else
        triggerServerEvent('Schootz.setAnim', localPlayer, localPlayer, entry['1'], entry['3'], entry.window, entry['4'])
    end
end

-- Nombre actual desde config (por cmd), por si el favorito quedó con un nombre viejo.
local function getFavoriteDisplayName(entry)
    if type(entry) ~= "table" then
        return ""
    end
    local stored = entry[1] or entry["1"] or ""
    local cmd = entry[2] or entry["2"]
    local win = entry.window or entry["window"]
    if cmd and win and config and config.Animations and config.Animations[win] then
        for _, row in ipairs(config.Animations[win]) do
            if row[2] == cmd then
                return row[1] or stored
            end
        end
    end
    return stored
end

-- Etiqueta arriba del círculo (no en el centro sobre el personaje).
local function drawFavoritesHoverLabel(title, subtitle, alpha)
    local x, w = 10, 250
    dxDrawText(title or "", x, -52, w, 18, tocolor(255, 255, 255, alpha), 1, getFont("title", 15), "center", "center", false, false, false, true)
    dxDrawText(subtitle or "", x, -30, w, 18, tocolor(189, 189, 189, math.floor(alpha * 0.95)), 1, getFont("subtitle", 12), "center", "center", false, false, false, true)
end

function drawFavorites()

    

    cursor.state = isCursorShowing ();

    if (cursor.state) then



        local cursorX, cursorY = getCursorPosition ();

        cursor.x, cursor.y = cursorX * screenW, cursorY * screenH;



    end



    local elapsed = getTickCount() - tick2
    local alpha
    if elapsed >= 150 then
        alpha = interpolate2[2]
        animationY = animation2[2]
    else
        local t = elapsed / 150
        alpha = interpolateBetween(interpolate2[1], 0, 0, interpolate2[2], 0, 0, t, 'Linear')
        animationY = interpolateBetween(animation2[1], 0, 0, animation2[2], 0, 0, t, 'InOutQuad')
    end

    local hoveredSeg = getHoveredWheelSegment()
    local hoveredFav = favoriteIndexFromSegment(hoveredSeg)
    local hoverTitle, hoverSubtitle
    local segOx = (WHEEL_CENTER - (SEG_X + SEG_W * 0.5)) * screenScale
    local segOy = (WHEEL_CENTER - (SEG_Y + SEG_H * 0.5)) * screenScale
    local segDrawX = respX(SEG_X)
    local segDrawY = respY(SEG_Y + (animationY or 0))
    local segDrawW = SEG_W * screenScale
    local segDrawH = SEG_H * screenScale

    for seg = 1, SEGMENT_COUNT do
        local rot = (seg - 1) * 45
        local isPlus = (seg == PLUS_SEGMENT)
        local hasFav = (not isPlus) and favorites[favoriteIndexFromSegment(seg)]
        local img = (hoveredSeg == seg) and 'assets/images/circle_seg_on.png' or 'assets/images/circle_seg.png'
        local col
        if hoveredSeg == seg then
            col = tocolor(255, 255, 255, alpha)
        elseif hasFav or isPlus then
            col = tocolor(255, 255, 255, math.floor(alpha * 0.92))
        else
            col = tocolor(255, 255, 255, math.floor(alpha * 0.42))
        end
        _dxDrawImage(segDrawX, segDrawY, segDrawW, segDrawH, img, rot, segOx, segOy, col)
    end

    for i, v in ipairs(favoritePositions) do

        if (favorites[i]) then
            local hover = (hoveredFav == i) or isMouseInPosition(unpack(favoriteRectangles[i]))
            local iconScale = hover and 1.18 or 1
            local iw, ih = v[3] * iconScale, v[4] * iconScale
            local ix = v[1] - (iw - v[3]) * 0.5
            local iy = v[2] - (ih - v[4]) * 0.5
            dxDrawImage(ix, iy, iw, ih, 'assets/images/windows/'..favorites[i].icon..'.png', 0, 0, 0, (hover and tocolor(255, 42, 42, alpha) or tocolor(255, 255, 255, math.floor(alpha * 0.92))))
            if hover then
                hoverTitle = getFavoriteDisplayName(favorites[i])
                hoverSubtitle = "Clic para verla  ·  Derecho para quitar"
            end
            dxDrawImage(trianglePositions[i][1], trianglePositions[i][2], trianglePositions[i][3], trianglePositions[i][4], 'assets/images/triangle.png', - trianglePositions[i][5], 0, 0, hover and tocolor(255, 42, 42, alpha) or tocolor(255, 255, 255, 0))
        end


    end 

    local plusHover = (hoveredSeg == PLUS_SEGMENT) or isMouseInPosition(103, 201, 62, 69)
    local plusScale = plusHover and 1.2 or 1
    local pw, ph = 32 * plusScale, 32 * plusScale
    dxDrawImage(118 - (pw - 32) * 0.5, 220 - (ph - 32) * 0.5, pw, ph, 'assets/images/empty.png', 0, 0, 0, (plusHover and tocolor(255, 42, 42, alpha) or tocolor(255, 255, 255, math.floor(alpha * 0.9))))
    dxDrawImage(129, 199, 12, 12, 'assets/images/triangle.png', - 180, 0, 0, plusHover and tocolor(255, 42, 42, alpha) or tocolor(255, 255, 255, 0))

    local closeHover = isMouseInPosition(unpack(centerCloseButton))
    local closeBg = closeHover and tocolor(26, 8, 8, math.floor(alpha * 0.9)) or tocolor(8, 8, 8, math.floor(alpha * 0.72))
    local closeStroke = closeHover and tocolor(255, 42, 42, alpha) or tocolor(255, 255, 255, math.floor(alpha * 0.22))
    drawBorder(8, centerCloseButton[1], centerCloseButton[2], centerCloseButton[3], centerCloseButton[4], closeBg, closeStroke, 1.2)
    local iconColor = closeHover and tocolor(255, 42, 42, alpha) or tocolor(255, 255, 255, math.floor(alpha * 0.92))
    dxDrawImage(centerCloseButton[1] + 6, centerCloseButton[2] + 6, 16, 16, 'assets/images/x.png', 0, 0, 0, iconColor)

    if closeHover then
        hoverTitle = "Favoritos"
        hoverSubtitle = "Cerrar"
    elseif plusHover then
        hoverTitle = "Agregar"
        hoverSubtitle = "Abre la lista y márcala con la estrella"
    end

    if hoverTitle or hoverSubtitle then
        drawFavoritesHoverLabel(hoverTitle, hoverSubtitle, alpha)
    end

end



addEventHandler('onClientClick', root, 



    function(b, s)



        if (b == 'left' and s == 'down') then 



            if (isEventHandlerAdded('onClientRender', root, drawFavorites)) then 

                if isMouseInPosition(unpack(centerCloseButton)) then
                    removeFavorites()
                    return
                end

                local seg = getHoveredWheelSegment()
                if seg == PLUS_SEGMENT or (not seg and isMouseInPosition(103, 201, 62, 69)) then
                    local listOpen = type(drawAnimations) == "function" and isEventHandlerAdded("onClientRender", root, drawAnimations)
                    removeFavorites()
                    if not listOpen and type(openAnimations) == "function" then
                        openAnimations()
                    end
                    return
                end

                local favIdx = favoriteIndexFromSegment(seg)
                if favIdx and favorites[favIdx] then
                    triggerFavoriteAnim(favorites[favIdx])
                    return
                end

                for i, v in ipairs(favoritePositions) do 
                    if favorites[i] and isMouseInPosition(unpack(favoriteRectangles[i])) then
                        triggerFavoriteAnim(favorites[i])
                        return
                    end
                end

            end



        elseif (b == 'right' and s == 'down') then

            if (isEventHandlerAdded('onClientRender', root, drawFavorites)) then
                local seg = getHoveredWheelSegment()
                local favIdx = favoriteIndexFromSegment(seg)
                if favIdx and favorites[favIdx] then
                    table.remove(favorites, favIdx)
                    if saveFavorites then
                        saveFavorites()
                    end
                    return
                end
                for i, v in ipairs(favoritePositions) do
                    if favorites[i] and isMouseInPosition(unpack(favoriteRectangles[i])) then
                        table.remove(favorites, i)
                        if saveFavorites then
                            saveFavorites()
                        end
                        return
                    end
                end
            end

        end



    end



)



setElementData(localPlayer, 'painelAberto', false, false)
function openFavoritesPanel()
    rebuildFavoritesPanelLayout()
    if (isEventHandlerAdded('onClientRender', root, drawFavorites)) then
        removeFavorites()
        return
    end

    if getElementData(localPlayer, "muerto") == true or isPedDead(localPlayer) then
        return
    end

    if getElementData(localPlayer, 'desanimado') then
        if exports.crp_notify and exports.crp_notify.AddWarning then
            exports.crp_notify:AddWarning("Animaciones", "No puedes abrir el menú de animaciones en este estado.")
        else
            outputChatBox("No puedes abrir el menú de animaciones en este estado.", 255, 180, 80)
        end
        return
    end

    if (isPedInVehicle(localPlayer)) then
        return
    end

    if getElementData(localPlayer, 'painelAberto') then
        return
    end

    tick2, interpolate2, animation2, invitePopup = getTickCount(), {0, 255}, {150, 0}, nil
    addEventHandler('onClientRender', root, drawFavorites)
    setElementData(localPlayer, 'painelAberto', true, false)
    showCursor(true)
end

addEvent('crp_animations:openFavorites', true)
addEventHandler('crp_animations:openFavorites', root, function()
    openFavoritesPanel()
end)



function removeFavorites()

    

    if (isEventHandlerAdded('onClientRender', root, drawFavorites)) then 

    

        if (interpolate2[1] == 0) then 

    

            tick2, interpolate2, animation2 = getTickCount(), {255, 0}, {0, 150}

            local listOpen = type(drawAnimations) == "function" and isEventHandlerAdded("onClientRender", root, drawAnimations)
            if not listOpen then
                showCursor(false)
            end

            setTimer(function()

                removeEventHandler('onClientRender', root, drawFavorites)

                setElementData(localPlayer, 'painelAberto', false, false)




            end, 150, 1)

    

        end



    end



end
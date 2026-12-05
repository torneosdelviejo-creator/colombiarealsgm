--[[
    Taller AK/M4 — tienda estilo CS/Fortnite (fondo azul, grid de armas, descripción).
]]

local sw, sh = guiGetScreenSize()
local scale = math.max(0.75, math.min(1.45, math.min(sw / 1366, sh / 768)))
local function s(v) return v * scale end
local function fontSize(n) return math.max(8, math.floor(n * scale + 0.5)) end

local fontTitle = dxCreateFont(AKSkin_asset("assets/font/sfprodisplay-bold.ttf"), fontSize(20)) or "default-bold"
local fontBody  = dxCreateFont(AKSkin_asset("assets/font/sfprodisplay-bold.ttf"), fontSize(12)) or "default-bold"
local fontMini  = dxCreateFont(AKSkin_asset("assets/font/sfprodisplay-bold.ttf"), fontSize(10)) or "default"
local fontBig   = dxCreateFont(AKSkin_asset("assets/font/sfprodisplay-bold.ttf"), fontSize(26)) or "default-bold"

local pinTex, ringTex, bgTex, backTex
local shopOpen = false
local ownedSet = {}
local moneyNow = 0
local selected = 0
local scroll = 0
local tab = "shop"
local weap = "ak"
local searchText = ""
local searchFocus = false
local hover = nil
local clickLock = false
local filtered = {}
local thumbCache = {}
local caretTick = 0
local previewObj
local previewYaw = 92
local previewPitch = -6
local dragging = false
local lastMx, lastMy
local claim = { on = false, skin = nil, weap = "ak" }

local prod = { active = false, key = nil, label = "", start = 0, ms = 1, price = 0 }
local renderOn = false
local nearShop = false

local COLS = 4
local BLUE = { 22, 98, 210 }
local BLUE_H = { 48, 128, 235 }

local function rr(x, y, w, h, color, radius)
    radius = math.min(radius or 8, math.floor(w / 2), math.floor(h / 2))
    if w < 2 or h < 2 then return end
    if radius <= 1 then
        dxDrawRectangle(x, y, w, h, color, false)
        return
    end
    dxDrawRectangle(x + radius, y, w - radius * 2, h, color, false)
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, color, false)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, color, false)
    dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color, 8)
    dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color, 8)
    dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color, 8)
    dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color, 8)
end

local function inBox(px, py, x, y, w, h)
    return px >= x and py >= y and px <= x + w and py <= y + h
end

local function cursorXY()
    if not isCursorShowing() then return -1, -1 end
    local cx, cy = getCursorPosition()
    if not cx then return -1, -1 end
    return cx * sw, cy * sh
end

local function dataKey()
    return weap == "m4" and AKSKIN.DATA_M4 or AKSKIN.DATA_KEY
end

local function equippedKey()
    return tostring(getElementData(localPlayer, dataKey()) or "default")
end

local function defaultSkin()
    return AKSkin_byKey("default")
end

local function currentSkin()
    if selected == 0 then return defaultSkin() end
    return AKSkin_byId(selected) or defaultSkin()
end

local function displayName(skin)
    local n = skin.listName or skin.label or "SKIN"
    if weap == "m4" then
        n = tostring(n):gsub("AK%-47", "M4")
    end
    return n
end

local function displayDesc(skin)
    local d = skin.desc or ("Aspecto de la " .. (weap == "m4" and "M4" or "AK-47") .. ".")
    if weap == "m4" then
        d = tostring(d):gsub("AK%-47", "M4")
    end
    return d
end

local function getThumb(key)
    local cacheKey = (weap == "m4" and "m4_" or "ak_") .. tostring(key or "default")
    local cached = thumbCache[cacheKey]
    if cached and isElement(cached) then
        return cached
    end
    local path = AKSkin_previewPath(key, weap)
    if not fileExists(path) then
        path = AKSkin_previewPath(key, "ak")
    end
    if not fileExists(path) then
        path = AKSkin_asset("previews/default.png")
    end
    if not fileExists(path) then
        return nil
    end
    local tex = dxCreateTexture(path, "argb", false, "clamp") or dxCreateTexture(path)
    if tex then
        thumbCache[cacheKey] = tex
    end
    return tex
end

local function rebuildFiltered()
    filtered = {}
    local q = tostring(searchText or ""):lower()
    if tab == "locker" then
        filtered[#filtered + 1] = defaultSkin()
    end
    for i = 1, #AKSKIN.SKINS do
        local sk = AKSKIN.SKINS[i]
        if tab ~= "locker" or ownedSet[sk.key] then
            local hay = (sk.label or "") .. " " .. (sk.listName or "") .. " " .. (sk.key or "") .. " " .. (sk.desc or "") .. " " .. AKSkin_season(sk)
            if q == "" or hay:lower():find(q, 1, true) then
                filtered[#filtered + 1] = sk
            end
        end
    end
end

local function lockShopCamera()
    local m = Config.marker
    setCameraMatrix(m.x - 0.15, m.y - 0.05, 2470.22, m.x + 0.55, m.y + 2.85, 2470)
end

local function destroyPreview()
    if isElement(previewObj) then
        if AKSkin_clearObjectSkin then AKSkin_clearObjectSkin(previewObj) end
        destroyElement(previewObj)
    end
    previewObj = nil
    dragging = false
end

local function applyPreviewSkin()
    if not isElement(previewObj) then return end
    if AKSkin_clearObjectSkin then AKSkin_clearObjectSkin(previewObj) end
    local skin = currentSkin()
    if AKSkin_setObjectSkin then
        AKSkin_setObjectSkin(previewObj, skin.key, weap == "m4" and AKSKIN.WEAPON_M4 or AKSKIN.WEAPON_ID, true)
    end
end

local function createPreview()
    destroyPreview()
    local m = Config.marker
    local model = weap == "m4" and AKSKIN.MODEL_M4 or AKSKIN.MODEL_ID
    previewObj = createObject(model, m.x, m.y, 2470)
    if not isElement(previewObj) then return end
    setElementCollisionsEnabled(previewObj, false)
    setElementFrozen(previewObj, true)
    setElementInterior(previewObj, 0)
    setElementDimension(previewObj, m.dimension or 0)
    previewYaw = (m.rotZ or 92) + 18
    previewPitch = -4
    applyPreviewSkin()
    setTimer(applyPreviewSkin, 80, 1)
    setTimer(applyPreviewSkin, 350, 1)
end

local function updatePreviewPos()
    if not isElement(previewObj) then return end
    local cx, cy, cz, lx, ly, lz = getCameraMatrix()
    local fx, fy, fz = lx - cx, ly - cy, lz - cz
    local fl = math.sqrt(fx * fx + fy * fy + fz * fz)
    if fl < 0.001 then return end
    fx, fy, fz = fx / fl, fy / fl, fz / fl
    local rx, ry = fy, -fx
    local rl = math.sqrt(rx * rx + ry * ry)
    if rl > 0.001 then rx, ry = rx / rl, ry / rl end
    local dist, rightOff, upOff = claim.on and 2.15 or 2.55, claim.on and -0.05 or 0.92, claim.on and 0.02 or -0.02
    setElementPosition(previewObj,
        cx + fx * dist + rx * rightOff,
        cy + fy * dist + ry * rightOff,
        cz + fz * dist + upOff)
    setElementRotation(previewObj, previewPitch, 0, previewYaw)
end

local function drawPreviewBackdrop()
    if not shopOpen or not isElement(previewObj) then return end
    local tex = backTex or bgTex
    if not tex then return end
    local cx, cy, cz, lx, ly, lz = getCameraMatrix()
    local fx, fy, fz = lx - cx, ly - cy, lz - cz
    local fl = math.sqrt(fx * fx + fy * fy + fz * fz)
    if fl < 0.001 then return end
    fx, fy, fz = fx / fl, fy / fl, fz / fl
    local rx, ry = fy, -fx
    local rl = math.sqrt(rx * rx + ry * ry)
    if rl > 0.001 then rx, ry = rx / rl, ry / rl end
    local dist, rightOff = claim.on and 3.15 or 3.45, claim.on and -0.05 or 0.92
    local px = cx + fx * dist + rx * rightOff
    local py = cy + fy * dist + ry * rightOff
    local pz = cz + fz * dist
    local h = claim.on and 3.6 or 3.2
    local w = claim.on and 5.2 or 4.4
    dxDrawMaterialLine3D(px, py, pz + h * 0.5, px, py, pz - h * 0.5, tex, w, tocolor(255, 255, 255, 255), cx, cy, cz)
end

local HUD_HIDE = { "ammo", "armour", "breath", "clock", "health", "money", "radar", "weapon", "area_name", "vehicle_name", "radio", "wanted" }

local function setShopHud(hidden)
    for i = 1, #HUD_HIDE do
        setPlayerHudComponentVisible(HUD_HIDE[i], not hidden)
    end
    if setCloudsEnabled then setCloudsEnabled(not hidden) end
end

local function closeShop()
    if not shopOpen then return end
    shopOpen = false
    claim.on = false
    searchFocus = false
    destroyPreview()
    showCursor(false)
    setElementFrozen(localPlayer, false)
    toggleAllControls(true)
    setCameraTarget(localPlayer)
    if resetSkyGradient then resetSkyGradient() end
    setShopHud(false)
end

local function openShop(owned, money)
    ownedSet = { default = true }
    if type(owned) == "table" then
        for i = 1, #owned do ownedSet[owned[i]] = true end
    end
    moneyNow = tonumber(money) or 0
    tab = "shop"
    weap = (getPedWeapon(localPlayer) == 31) and "m4" or "ak"
    searchText = ""
    searchFocus = false
    claim.on = false
    selected = 0
    scroll = 0
    rebuildFiltered()
    if #filtered > 0 then
        selected = filtered[1].id or 0
    end
    shopOpen = true
    showCursor(true)
    setElementFrozen(localPlayer, true)
    toggleAllControls(false)
    if setSkyGradient then setSkyGradient(10, 48, 132, 10, 48, 132) end
    setShopHud(true)
    lockShopCamera()
    createPreview()
end

local function layout()
    local leftX = s(36)
    local searchY = s(78)
    local searchH = s(38)
    local leftY = searchY + searchH + s(16)
    local leftW = sw * 0.48
    local leftH = sh - leftY - s(36)
    local gap = s(10)
    local cardW = (leftW - gap * (COLS - 1)) / COLS
    local cardH = cardW * 0.72
    local rightX = leftX + leftW + s(28)
    local rightW = sw - rightX - s(36)
    local btnW, btnH = s(250), s(50)
    local panelX = rightX - s(8)
    local panelW = sw - panelX
    local panelH = s(248)
    local panelY = sh - panelH
    return {
        leftX = leftX, leftY = leftY, leftW = leftW, leftH = leftH,
        cardW = cardW, cardH = cardH, gap = gap,
        rightX = rightX, rightW = rightW,
        searchX = leftX, searchY = searchY, searchW = math.min(s(420), leftW), searchH = searchH,
        btnW = btnW, btnH = btnH,
        btnX = rightX + s(16),
        btnY = sh - s(70),
        panelX = panelX, panelY = panelY, panelW = panelW, panelH = panelH,
        rows = math.max(1, math.floor((leftH) / (cardH + gap))),
    }
end

local function drawCard(x, y, w, h, skin, sel, hovered)
    local rar = AKSkin_rarity(skin)
    local fill = hovered and tocolor(20, 70, 150, 200) or tocolor(12, 48, 110, 170)
    dxDrawRectangle(x, y, w, h, fill, false)
    dxDrawRectangle(x, y, w, 4, tocolor(rar.rgb[1], rar.rgb[2], rar.rgb[3], 255), false)
    local border = sel and tocolor(255, 255, 255, 230) or tocolor(170, 200, 240, 90)
    dxDrawRectangle(x, y, w, 1, border, false)
    dxDrawRectangle(x, y + h - 1, w, 1, border, false)
    dxDrawRectangle(x, y, 1, h, border, false)
    dxDrawRectangle(x + w - 1, y, 1, h, border, false)
    local thumb = getThumb(skin.key)
    if thumb then
        local tw, th = w - s(12), h - s(16)
        dxDrawImage(x + s(6), y + s(10), tw, th, thumb, 0, 0, 0, tocolor(255, 255, 255, 255), false)
    end
end

local function drawShop()
    local L = layout()
    local mx, my = cursorXY()
    hover = nil

    if bgTex then
        dxDrawImageSection(0, 0, L.rightX - s(8), sh, 0, 0, 640, 720, bgTex, 0, 0, 0, tocolor(255, 255, 255, 255), false)
    else
        dxDrawRectangle(0, 0, L.rightX - s(8), sh, tocolor(12, 58, 150, 255), false)
    end

    local t1x, t1y = s(36), s(22)
    local t1w, t1h = s(210), s(28)
    local t2x = t1x + t1w + s(18)
    local t2w = s(170)
    dxDrawText("TODOS LOS ASPECTOS", t1x, t1y, t1x + t1w, t1y + t1h,
        tab == "shop" and tocolor(255, 255, 255, 255) or tocolor(180, 200, 230, 180), 1, fontBody, "left", "center")
    dxDrawText("MI COLECCIÓN", t2x, t1y, t2x + t2w, t1y + t1h,
        tab == "locker" and tocolor(255, 255, 255, 255) or tocolor(180, 200, 230, 180), 1, fontBody, "left", "center")
    if tab == "shop" then
        dxDrawRectangle(t1x, t1y + t1h - 2, s(118), 2, tocolor(255, 255, 255, 255), false)
    else
        dxDrawRectangle(t2x, t1y + t1h - 2, s(92), 2, tocolor(255, 255, 255, 255), false)
    end
    if inBox(mx, my, t1x, t1y, t1w, t1h) then hover = { t = "tab", v = "shop" } end
    if inBox(mx, my, t2x, t1y, t2w, t1h) then hover = { t = "tab", v = "locker" } end

    local w1x = t2x + t2w + s(24)
    dxDrawText("AK-47", w1x, t1y, w1x + s(54), t1y + t1h,
        weap == "ak" and tocolor(255, 255, 255, 255) or tocolor(180, 200, 230, 160), 1, fontMini, "left", "center")
    dxDrawText("M4", w1x + s(64), t1y, w1x + s(110), t1y + t1h,
        weap == "m4" and tocolor(255, 255, 255, 255) or tocolor(180, 200, 230, 160), 1, fontMini, "left", "center")
    if inBox(mx, my, w1x, t1y, s(54), t1h) then hover = { t = "weap", v = "ak" } end
    if inBox(mx, my, w1x + s(64), t1y, s(46), t1h) then hover = { t = "weap", v = "m4" } end

    rr(L.searchX, L.searchY, L.searchW, L.searchH, tocolor(10, 28, 70, 230), 10)
    dxDrawRectangle(L.searchX, L.searchY, L.searchW, 1, tocolor(80, 120, 190, 80), false)
    local padX, padY = L.searchX + s(16), L.searchY
    local lineH = L.searchH
    if searchText == "" and not searchFocus then
        dxDrawText("BUSCAR", padX, padY, L.searchX + L.searchW - s(40), padY + lineH,
            tocolor(150, 170, 200, 220), 1, fontMini, "left", "center")
    else
        local shown = searchText
        if searchFocus and (getTickCount() % 900) < 450 then
            shown = shown .. "|"
        end
        dxDrawText(shown, padX, padY, L.searchX + L.searchW - s(40), padY + lineH,
            tocolor(255, 255, 255, 255), 1, fontMini, "left", "center")
    end
    dxDrawCircle(L.searchX + L.searchW - s(22), L.searchY + L.searchH * 0.5, s(7), 0, 360, tocolor(190, 210, 235, 200), tocolor(190, 210, 235, 200), 10)
    if inBox(mx, my, L.searchX, L.searchY, L.searchW, L.searchH) then hover = { t = "search" } end

    local vis = L.rows * COLS
    local maxScroll = math.max(0, #filtered - vis)
    if maxScroll % COLS ~= 0 then
        maxScroll = maxScroll + (COLS - (maxScroll % COLS))
    end
    if scroll > maxScroll then scroll = maxScroll end
    if scroll < 0 then scroll = 0 end
    scroll = scroll - (scroll % COLS)

    for n = 0, vis - 1 do
        local idx = scroll + n + 1
        local skin = filtered[idx]
        if skin then
            local col = n % COLS
            local row = math.floor(n / COLS)
            local cx = L.leftX + col * (L.cardW + L.gap)
            local cy = L.leftY + row * (L.cardH + L.gap)
            local sel = (skin.id == selected)
            local hovered = inBox(mx, my, cx, cy, L.cardW, L.cardH)
            if hovered then hover = { t = "card", id = skin.id } end
            drawCard(cx, cy, L.cardW, L.cardH, skin, sel, hovered)
        end
    end

    local skin = currentSkin()
    local rar = AKSkin_rarity(skin)
    local own = skin.key == "default" or ownedSet[skin.key]
    local equipped = equippedKey() == skin.key
    local weapLabel = weap == "m4" and "M4" or "AK-47"
    local luxury = (skin.category == "lujo")
    local name = displayName(skin)
    local px, py, pw, ph = L.panelX, L.panelY, L.panelW, L.panelH
    local barH = s(46)
    local pad = s(18)

    if luxury then
        dxDrawRectangle(px, py, pw, ph, tocolor(18, 6, 42, 252), false)
        dxDrawRectangle(px, py, pw, s(6), tocolor(70, 130, 255, 255), false)
        dxDrawRectangle(px, py + s(6), pw, barH, tocolor(148, 42, 220, 255), false)
    else
        dxDrawRectangle(px, py, pw, ph, tocolor(8, 18, 38, 250), false)
        dxDrawRectangle(px, py, pw, barH, tocolor(rar.rgb[1], rar.rgb[2], rar.rgb[3], 255), false)
    end

    dxDrawText(name, px + pad, py + (luxury and s(6) or 0), px + pw - pad, py + barH + (luxury and s(6) or 0),
        tocolor(255, 255, 255, 255), 1, fontTitle, "left", "center", true)

    local descY = py + barH + s(12)
    local descCol = luxury and tocolor(220, 190, 255, 255) or tocolor(230, 235, 245, 255)
    dxDrawText(displayDesc(skin), px + pad, descY, px + pw - pad, descY + s(28),
        descCol, 1, fontMini, "left", "top", true)

    local metaY = descY + s(32)
    local metaLabel = luxury and tocolor(180, 150, 255, 255) or tocolor(190, 205, 225, 255)
    dxDrawText("Rareza", px + pad, metaY, px + pad + s(180), metaY + s(16),
        metaLabel, 1, fontMini, "left", "center")
    dxDrawText(rar.name, px + pad, metaY + s(16), px + pad + s(180), metaY + s(38),
        tocolor(255, 255, 255, 255), 1, fontBody, "left", "center")
    dxDrawText("Temporada", px + pad + s(210), metaY, px + pw - pad, metaY + s(16),
        metaLabel, 1, fontMini, "left", "center")
    dxDrawText(AKSkin_season(skin), px + pad + s(210), metaY + s(16), px + pw - pad, metaY + s(38),
        tocolor(255, 255, 255, 255), 1, fontBody, "left", "center")

    local sub
    if equipped then
        sub = "Equipada en tu " .. weapLabel
    elseif own then
        sub = "En tu casillero"
    else
        sub = "$" .. AKSkin_formatMoney(skin.price or 0)
    end
    local priceCol = own and tocolor(180, 220, 255, 255) or (luxury and tocolor(210, 170, 255, 255) or tocolor(255, 220, 90, 255))
    dxDrawText(sub, px + pad, L.btnY - s(28), px + pw - pad, L.btnY - s(6),
        priceCol, 1, fontMini, "left", "center")

    local btn = (tab == "locker" or own) and (equipped and "EQUIPADA" or "EQUIPAR") or "COMPRAR"
    local hoveredBtn = inBox(mx, my, L.btnX, L.btnY, L.btnW, L.btnH)
    if hoveredBtn then hover = { t = "buy" } end
    local bc
    if luxury then
        bc = hoveredBtn and { 98, 62, 230 } or { 72, 38, 196 }
    else
        bc = hoveredBtn and BLUE_H or BLUE
    end
    rr(L.btnX, L.btnY, L.btnW, L.btnH, tocolor(bc[1], bc[2], bc[3], 255), 8)
    dxDrawText(btn, L.btnX, L.btnY, L.btnX + L.btnW, L.btnY + L.btnH, tocolor(255, 255, 255, 255), 1, fontTitle, "center", "center")
end

local function drawClaim()
    local mx, my = cursorXY()
    hover = nil
    local skin = claim.skin or currentSkin()
    local rar = AKSkin_rarity(skin)
    local luxury = (skin.category == "lujo")
    local weapLabel = claim.weap == "m4" and "M4" or "AK-47"
    local name = displayName(skin)
    local px = sw * 0.55
    local pw = sw - px
    local py = sh * 0.34
    local barH = s(48)
    local ph = s(210)

    if luxury then
        dxDrawRectangle(px, py, pw, ph, tocolor(18, 6, 42, 250), false)
        dxDrawRectangle(px, py, pw, s(6), tocolor(70, 130, 255, 255), false)
        dxDrawRectangle(px, py + s(6), pw, barH, tocolor(148, 42, 220, 255), false)
    else
        dxDrawRectangle(px, py, pw, ph, tocolor(8, 18, 38, 248), false)
        dxDrawRectangle(px, py, pw, barH, tocolor(rar.rgb[1], rar.rgb[2], rar.rgb[3], 255), false)
    end
    dxDrawText(rar.name .. "  |  " .. weapLabel, px + s(18), py - s(28), px + pw - s(18), py,
        tocolor(rar.rgb[1], rar.rgb[2], rar.rgb[3], 255), 1, fontMini, "left", "center")
    dxDrawText(name, px + s(18), py + (luxury and s(6) or 0), px + pw - s(18), py + barH + (luxury and s(6) or 0),
        tocolor(255, 255, 255, 255), 1, fontTitle, "left", "center", true)
    dxDrawText(displayDesc(skin), px + s(18), py + barH + s(14), px + pw - s(18), py + barH + s(48),
        luxury and tocolor(220, 190, 255, 255) or tocolor(230, 235, 245, 255), 1, fontMini, "left", "top", true)
    dxDrawText(AKSkin_season(skin), px + s(18), py + barH + s(52), px + pw - s(18), py + barH + s(78),
        luxury and tocolor(180, 150, 255, 255) or tocolor(200, 210, 230, 255), 1, fontMini, "left", "center")

    local bw, bh = s(220), s(52)
    local bx = (sw - bw) / 2
    local by = sh - s(86)
    local hovered = inBox(mx, my, bx, by, bw, bh)
    if hovered then hover = { t = "claim" } end
    local bc = hovered and { 48, 128, 235 } or { 22, 98, 210 }
    if luxury then bc = hovered and { 98, 62, 230 } or { 72, 38, 196 } end
    rr(bx, by, bw, bh, tocolor(bc[1], bc[2], bc[3], 255), 8)
    dxDrawText("RECLAMAR", bx, by, bx + bw, by + bh, tocolor(255, 255, 255, 255), 1, fontTitle, "center", "center")
end

local function groundZOfMarker()
    local m = Config.marker
    local gz = getGroundPosition(m.x, m.y, m.z + 6)
    if gz and gz > -2000 then return gz + 0.035 end
    return m.z + 1.02
end

local function drawMarkerWorld()
    if shopOpen or not nearShop then return end
    local m = Config.marker
    local ic = Config.icon or {}
    local px, py, pz = getElementPosition(localPlayer)
    local groundZ = groundZOfMarker()
    local ring = ic.ringSize or 1.65
    if ringTex then
        dxDrawMaterialLine3D(m.x, m.y - ring * 0.5, groundZ, m.x, m.y + ring * 0.5, groundZ, ringTex, ring, tocolor(255, 255, 255, 235), m.x, m.y, groundZ + 2)
    end
    local tick = getTickCount()
    local bob = math.sin(tick * (ic.bobSpeed or 0.0032)) * (ic.bobAmount or 0.10)
    local pinH = ic.pinSize or 1.18
    local pinZ = groundZ + (ic.height or 1.28) + bob
    if pinTex then
        dxDrawMaterialLine3D(m.x, m.y, pinZ + pinH * 0.55, m.x, m.y, pinZ - pinH * 0.55, pinTex, pinH * 0.92, tocolor(255, 255, 255, 255), px, py, pz)
    end
end

local function drawProd()
    if not prod.active then return end
    local now = getTickCount()
    local pct = math.max(0, math.min(1, (now - prod.start) / math.max(1, prod.ms)))
    local remain = math.max(0, math.ceil((prod.ms - (now - prod.start)) / 1000))
    local barW, barH = math.min(s(220), sw * 0.24), s(12)
    local bx, by = (sw - barW) / 2, sh - s(78)
    rr(bx - s(6), by - s(22), barW + s(12), barH + s(30), tocolor(8, 12, 24, 220), 8)
    dxDrawText("PRODUCIENDO  ·  " .. (prod.label or "Skin"), bx, by - s(20), bx + barW, by - s(4), tocolor(255, 176, 36, 255), 1, fontMini, "center", "center")
    rr(bx, by, barW, barH, tocolor(28, 32, 44, 255), barH / 2)
    local fw = math.floor((barW - 4) * pct)
    if fw > 2 then
        dxDrawRectangle(bx + 2, by + 2, fw, barH - 4, tocolor(20, 92, 196, 240), false)
    end
    dxDrawText(("%d%%  ·  %ds"):format(math.floor(pct * 100), remain), bx, by + barH + s(1), bx + barW, by + barH + s(16), tocolor(230, 230, 230, 255), 1, fontMini, "center", "top")
end

local function render()
    if shopOpen then
        lockShopCamera()
        updatePreviewPos()
        drawPreviewBackdrop()
        if claim.on then
            drawClaim()
        else
            drawShop()
        end
    end
    drawMarkerWorld()
    drawProd()
    if not shopOpen and not prod.active and not nearShop then
        if renderOn then
            removeEventHandler("onClientRender", root, render)
            renderOn = false
        end
    end
end

local function ensureRender()
    if not renderOn then
        addEventHandler("onClientRender", root, render)
        renderOn = true
    end
end

local function refreshNear()
    local m = Config.marker
    if not m then nearShop = false return end
    local px, py, pz = getElementPosition(localPlayer)
    local dx, dy, dz = px - m.x, py - m.y, pz - (m.z + 1)
    local range = (Config.icon and Config.icon.range) or 38
    nearShop = (dx * dx + dy * dy + dz * dz) <= (range * range)
        and getElementInterior(localPlayer) == (m.interior or 0)
        and getElementDimension(localPlayer) == (m.dimension or 0)
    if nearShop or shopOpen or prod.active then
        ensureRender()
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    if fileExists(AKSkin_asset("assets/marker_pin.png")) then
        pinTex = dxCreateTexture(AKSkin_asset("assets/marker_pin.png"), "argb", false, "clamp")
    end
    if fileExists(AKSkin_asset("assets/marker_ring.png")) then
        ringTex = dxCreateTexture(AKSkin_asset("assets/marker_ring.png"), "argb", false, "clamp")
    end
    if fileExists(AKSkin_asset("assets/shop_bg.png")) then
        bgTex = dxCreateTexture(AKSkin_asset("assets/shop_bg.png"), "dxt1", false, "clamp") or dxCreateTexture(AKSkin_asset("assets/shop_bg.png"))
    end
    if fileExists(AKSkin_asset("assets/preview_back.png")) then
        backTex = dxCreateTexture(AKSkin_asset("assets/preview_back.png"), "argb", false, "clamp") or dxCreateTexture(AKSkin_asset("assets/preview_back.png"))
    end
    setTimer(refreshNear, 450, 0)
    refreshNear()
end)

addEvent("AKSkin.shopOpen", true)
addEventHandler("AKSkin.shopOpen", root, function(owned, money)
    if source ~= localPlayer then return end
    openShop(owned, money)
    ensureRender()
end)

addEvent("AKSkin.shopClose", true)
addEventHandler("AKSkin.shopClose", root, function()
    if source ~= localPlayer then return end
    closeShop()
end)

addEvent("AKSkin.shopOwnedApply", true)
addEventHandler("AKSkin.shopOwnedApply", root, function(key)
    if source ~= localPlayer then return end
    ownedSet[key] = true
    rebuildFiltered()
end)

addEvent("AKSkin.prodStart", true)
addEventHandler("AKSkin.prodStart", root, function(key, ms, price, label)
    if source ~= localPlayer then return end
    closeShop()
    prod.active = true
    prod.key, prod.label = key, label or key
    prod.start, prod.ms = getTickCount(), tonumber(ms) or 60000
    prod.price = tonumber(price) or 0
    ensureRender()
end)

addEvent("AKSkin.prodDone", true)
addEventHandler("AKSkin.prodDone", root, function(key)
    if source ~= localPlayer then return end
    prod.active = false
    ownedSet[key] = true
end)

addEvent("AKSkin.prodCancel", true)
addEventHandler("AKSkin.prodCancel", root, function()
    if source ~= localPlayer then return end
    prod.active = false
end)

addEventHandler("onClientClick", root, function(btn, state)
    if btn ~= "left" then
        if state ~= "down" then dragging = false end
        return
    end
    if not shopOpen then dragging = false return end
    local mx, my = cursorXY()
    local L = layout()
    if state ~= "down" then dragging = false return end

    if claim.on then
        if hover and hover.t == "claim" and not clickLock then
            clickLock = true
            setTimer(function() clickLock = false end, 600, 1)
            local skin = claim.skin or currentSkin()
            local w = claim.weap or weap
            claim.on = false
            triggerServerEvent("AKSkin.shopBuy", localPlayer, skin.key, w)
        end
        return
    end

    if hover and hover.t == "tab" then
        tab = hover.v
        searchFocus = false
        scroll = 0
        rebuildFiltered()
        return
    end
    if hover and hover.t == "weap" then
        weap = hover.v
        searchFocus = false
        createPreview()
        return
    end
    if hover and hover.t == "search" then
        searchFocus = true
        return
    end
    searchFocus = false
    if hover and hover.t == "card" then
        selected = hover.id
        applyPreviewSkin()
        return
    end
    if hover and hover.t == "buy" and not clickLock then
        local skin = currentSkin()
        clickLock = true
        setTimer(function() clickLock = false end, 500, 1)
        local own = skin.key == "default" or ownedSet[skin.key]
        if tab == "locker" or own then
            triggerServerEvent("AKSkin.shopEquip", localPlayer, skin.key, weap)
        else
            claim.on = true
            claim.skin = skin
            claim.weap = weap
        end
        return
    end
    if mx > L.rightX and my < L.panelY then
        dragging = true
        lastMx, lastMy = mx, my
    end
end)

addEventHandler("onClientCursorMove", root, function(_, _, ax, ay)
    if not shopOpen or not dragging then return end
    if lastMx then
        previewYaw = previewYaw - (ax - lastMx) * 0.45
        previewPitch = math.max(-35, math.min(35, previewPitch + (ay - lastMy) * 0.28))
    end
    lastMx, lastMy = ax, ay
end)

addEventHandler("onClientCharacter", root, function(ch)
    if not shopOpen or not searchFocus then return end
    if not ch or ch == "" or ch == "\n" or ch == "\r" then return end
    if #searchText >= 24 then return end
    searchText = searchText .. ch
    rebuildFiltered()
    scroll = 0
    cancelEvent()
end)

addEventHandler("onClientKey", root, function(key, down)
    if not down then return end
    if shopOpen and searchFocus and key == "backspace" then
        searchText = searchText:sub(1, math.max(0, #searchText - 1))
        rebuildFiltered()
        scroll = 0
        cancelEvent()
        return
    end
    if key == "mouse_wheel_down" and shopOpen then
        scroll = scroll + COLS
        cancelEvent()
    elseif key == "mouse_wheel_up" and shopOpen then
        scroll = math.max(0, scroll - COLS)
        cancelEvent()
    elseif key == "escape" and shopOpen then
        if claim.on then
            claim.on = false
        elseif searchFocus then
            searchFocus = false
        else
            closeShop()
        end
        cancelEvent()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    closeShop()
    destroyPreview()
    if isElement(pinTex) then destroyElement(pinTex) end
    if isElement(ringTex) then destroyElement(ringTex) end
    if isElement(bgTex) then destroyElement(bgTex) end
    if isElement(backTex) then destroyElement(backTex) end
    for _, tex in pairs(thumbCache) do
        if isElement(tex) then destroyElement(tex) end
    end
end)

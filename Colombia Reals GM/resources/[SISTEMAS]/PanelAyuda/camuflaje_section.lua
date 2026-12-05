--[[ Sección TIENDA + CAMUFLAJES en PanelAyuda (mismo diseño que el taller AK/M4) ]]

CamuflajeSection = {
    res = "ak_skins",
    weap = "ak",
    tab = "shop",
    selectedKey = "default",
    data = nil,
    catalog = nil,
    ownedLookup = { default = true },
    labelByKey = {},
    zones = {},
    scroll = 0,
    thumbs = {},
    thumbQueue = {},
    thumbQueued = {},
    waiting = false,
    clickLock = false,
    scrollRow = 0,
    ui = {
        titleX = 522,
        titleY = 154,
        contentX = 522,
        contentW = 800,
        tabY = 210,
        tabH = 34,
        tabW = 190,
        gridTop = 262,
        gridBottom = 990,
        gridW = 500,
        cols = 3,
        gap = 10,
        cardH = 172,
        sideX = 1038,
        sideW = 284,
        previewY = 262,
        previewHeadH = 40,
        previewH = 250,
        detailY = 524,
        detailH = 466,
    },
}

local H = {}
local RARITY_RGB = {
    comun = { 158, 158, 162 },
    rara = { 58, 162, 234 },
    exclusiva = { 177, 76, 237 },
    legendaria = { 255, 176, 36 },
}
local RARITY_LABEL = {
    comun = "COMÚN",
    rara = "RARA",
    exclusiva = "ÉPICA",
    legendaria = "LEGENDARIA",
}
local COL_CARD = tocolor(20, 20, 24, 205)
local COL_CARD_HOVER = tocolor(30, 30, 35, 230)
local COL_CARD_SEL = tocolor(24, 24, 28, 245)
local COL_INNER = tocolor(8, 8, 12, 255)
local COL_TAB = tocolor(22, 22, 26, 205)
local COL_TAB_HOVER = tocolor(44, 44, 50, 235)
local COL_BTN_OFF = tocolor(34, 34, 40, 220)
local COL_LINE = tocolor(255, 255, 255, 22)
local COL_WHITE = tocolor(255, 255, 255, 255)
local COL_DIM = tocolor(160, 160, 168, 255)
local COL_MUTED = tocolor(110, 110, 118, 255)
local COL_GREEN = tocolor(34, 219, 119, 255)

function CamuflajeSection.init(helpers)
    H = helpers or {}
end

function CamuflajeSection.running()
    local res = getResourceFromName(CamuflajeSection.res)
    return res and getResourceState(res) == "running"
end

function CamuflajeSection.onData(data)
    if data == false then
        CamuflajeSection.data = false
        CamuflajeSection.waiting = false
        return
    end
    if type(data) ~= "table" then
        return
    end
    CamuflajeSection.data = data
    if type(data.catalog) == "table" then
        CamuflajeSection.catalog = data.catalog
    end
    local lookup = { default = true }
    local labels = { default = "Original" }
    local list = data.owned or {}
    for i = 1, #list do
        lookup[list[i]] = true
    end
    local cat = CamuflajeSection.catalog or {}
    for i = 1, #cat do
        local s = cat[i]
        if s and s.key then
            labels[s.key] = s.label or s.listName or s.key
        end
    end
    CamuflajeSection.ownedLookup = lookup
    CamuflajeSection.labelByKey = labels
    CamuflajeSection.waiting = false
    for k, tex in pairs(CamuflajeSection.thumbs or {}) do
        if tex == false or not isElement(tex) then
            CamuflajeSection.thumbs[k] = nil
            CamuflajeSection.thumbQueued[k] = nil
        end
    end
end

function CamuflajeSection.refresh()
    CamuflajeSection.scroll = 0
    CamuflajeSection.scrollRow = 0
    CamuflajeSection.waiting = true
    triggerEvent("AKSkin.helpClientRequest", localPlayer)
    if CamuflajeSection.data then
        CamuflajeSection.waiting = false
    else
        triggerServerEvent("PanelAyuda:camuflajeRequest", localPlayer)
    end
end

function CamuflajeSection.getPreviewHole()
    return nil
end

function CamuflajeSection.onEnter()
    CamuflajeSection.refresh()
end

function CamuflajeSection.onLeave()
    triggerEvent("AKSkin.helpPreviewClear", localPlayer)
end

function CamuflajeSection.onPanelClose()
    triggerEvent("AKSkin.helpPreviewClear", localPlayer)
end

local function offsetY()
    return H.getOffsetAnimY and H.getOffsetAnimY() or 0
end

local function animOpened()
    return H.getAnimState and H.getAnimState() == "opened"
end

local function inZone(x, y, w, h)
    if H.cursorInZone then
        return H.cursorInZone(x, y + offsetY(), w, h)
    end
    return false
end

local function drawText(text, x, y, w, h, color, font, ax, ay)
    if H.drawText then
        H.drawText(text, x, y + offsetY(), w, h, color, font, ax, ay)
    end
end

local function drawRounded(x, y, w, h, r, color)
    if H.drawPanelRounded then
        H.drawPanelRounded(x, y + offsetY(), w, h, r, color)
    end
end

local function drawImage(x, y, w, h, tex, color)
    if H.drawImage and isElement(tex) then
        H.drawImage(x, y + offsetY(), w, h, tex, color)
    end
end

local function drawImageContain(x, y, w, h, tex, color)
    if H.drawImageContain and isElement(tex) then
        H.drawImageContain(x, y + offsetY(), w, h, tex, color)
    elseif H.drawImage and isElement(tex) then
        H.drawImage(x, y + offsetY(), w, h, tex, color)
    end
end

local function colRed()
    return H.COL_REALS_RED or tocolor(220, 20, 20, 255)
end

local function colRedHover()
    return H.COL_REALS_RED_HOVER or tocolor(235, 32, 28, 255)
end

local function drawWrapped(text, x, y, w, h, color, font)
    if drawTextWrapped then
        drawTextWrapped(text, x, y + offsetY(), w, h, color, font, "left", "top")
    else
        drawText(text, x, y, w, h, color, font, "left", "top")
    end
end

local function fontValues()
    if H.getFuenteValores then return H.getFuenteValores() end
    return "default-bold"
end

local function fontNormal()
    if H.getFuente1 then return H.getFuente1() end
    return "default"
end

local function fontTitle()
    if H.getFuente3 then return H.getFuente3() end
    return "default-bold"
end

local function toast(kind, title, msg)
    local res = getResourceFromName("crp_notify")
    if not res or getResourceState(res) ~= "running" or not exports.crp_notify then
        return
    end
    pcall(function()
        if kind == "error" and exports.crp_notify.AddError then
            exports.crp_notify:AddError(title, msg)
        elseif kind == "success" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(title, msg)
        elseif exports.crp_notify.AddInfo then
            exports.crp_notify:AddInfo(title, msg)
        end
    end)
end

local function previewPath(key, weap)
    key = tostring(key or "default")
    if weap == "m4" then
        return ":ak_skins/previews/m4_" .. key .. ".png"
    end
    return ":ak_skins/previews/" .. key .. ".png"
end

local function catalogImg(key, weap)
    local cat = CamuflajeSection.catalog or {}
    for i = 1, #cat do
        local s = cat[i]
        if s and s.key == key then
            if weap == "m4" then
                return s.imgM4 or s.previewM4 or s.img
            end
            return s.img or s.preview
        end
    end
    return nil
end

local function tryTexture(path)
    if type(path) ~= "string" or path == "" then
        return nil
    end
    local tex = dxCreateTexture(path, "argb", false, "clamp") or dxCreateTexture(path)
    if isElement(tex) then
        return tex
    end
    return nil
end

local function loadThumb(key, weap)
    return tryTexture(catalogImg(key, weap))
        or tryTexture(previewPath(key, weap))
        or tryTexture(previewPath(key, "ak"))
        or tryTexture(weap == "m4" and ":ak_skins/previews/m4_default.png" or ":ak_skins/previews/default.png")
end

local function queueThumb(key, weap)
    local cacheKey = tostring(weap) .. ":" .. tostring(key)
    local cached = CamuflajeSection.thumbs[cacheKey]
    if isElement(cached) then
        return cached
    end
    if cached == false then
        return nil
    end
    CamuflajeSection.thumbs[cacheKey] = nil
    if CamuflajeSection.thumbQueued[cacheKey] then
        local stillQueued = false
        local q = CamuflajeSection.thumbQueue
        for i = 1, #q do
            if q[i].cacheKey == cacheKey then
                stillQueued = true
                break
            end
        end
        if stillQueued then
            return nil
        end
        CamuflajeSection.thumbQueued[cacheKey] = nil
    end
    CamuflajeSection.thumbQueued[cacheKey] = true
    local q = CamuflajeSection.thumbQueue
    q[#q + 1] = { key = key, weap = weap, cacheKey = cacheKey }
    return nil
end

local function pumpThumbs()
    local q = CamuflajeSection.thumbQueue
    local n = 0
    while #q > 0 and n < 4 do
        local item = table.remove(q, 1)
        if isElement(CamuflajeSection.thumbs[item.cacheKey]) then
            CamuflajeSection.thumbQueued[item.cacheKey] = true
        else
            local tex = loadThumb(item.key, item.weap)
            if isElement(tex) then
                CamuflajeSection.thumbs[item.cacheKey] = tex
                CamuflajeSection.thumbQueued[item.cacheKey] = true
            else
                CamuflajeSection.thumbs[item.cacheKey] = false
                CamuflajeSection.thumbQueued[item.cacheKey] = true
            end
        end
        n = n + 1
    end
end

local function thumb(key, weap)
    return queueThumb(key, weap)
end

function CamuflajeSection.destroyThumbs()
    for k, tex in pairs(CamuflajeSection.thumbs or {}) do
        if isElement(tex) then
            destroyElement(tex)
        end
        CamuflajeSection.thumbs[k] = nil
    end
    CamuflajeSection.thumbs = {}
    CamuflajeSection.thumbQueue = {}
    CamuflajeSection.thumbQueued = {}
end

local function ownedSet()
    return CamuflajeSection.ownedLookup or { default = true }
end

local function moneyNow()
    local data = CamuflajeSection.data or {}
    return tonumber(data.money) or 0
end

local function moneyStr(amount)
    amount = tonumber(amount) or 0
    if AKSkin_formatMoney then
        return "$" .. AKSkin_formatMoney(amount)
    end
    local formatted = tostring(math.floor(amount))
    while true do
        local k
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then break end
    end
    return "$" .. formatted
end

local function seasonLabel(skin)
    if type(AKSkin_season) == "function" then
        return AKSkin_season(skin)
    end
    if skin and skin.season == "halloween" then
        return "Temporada 1 de Halloween"
    end
    return "Temporada Reals II"
end

local function displayName(skin)
    local n = (skin and (skin.listName or skin.label or skin.key)) or "SKIN"
    if CamuflajeSection.weap == "m4" then
        n = tostring(n):gsub("AK%-47", "M4")
    end
    return n
end

local function displayDesc(skin)
    local d = (skin and skin.desc) or ("Aspecto de la " .. (CamuflajeSection.weap == "m4" and "M4" or "AK-47") .. ".")
    if CamuflajeSection.weap == "m4" then
        d = tostring(d):gsub("AK%-47", "M4")
    end
    return d
end

local function catalogList()
    local cat = CamuflajeSection.catalog or {}
    local own = ownedSet()
    local rows = {}
    if CamuflajeSection.tab == "locker" then
        for i = 1, #cat do
            local s = cat[i]
            if s and s.key and (s.key == "default" or own[s.key]) then
                rows[#rows + 1] = s
            end
        end
        return rows
    end
    for i = 1, #cat do
        if cat[i] and cat[i].key then
            rows[#rows + 1] = cat[i]
        end
    end
    return rows
end

local function findSkin(key)
    local cat = CamuflajeSection.catalog or {}
    for i = 1, #cat do
        if cat[i] and cat[i].key == key then
            return cat[i]
        end
    end
    return cat[1]
end

local function weaponInfo(weap)
    local data = CamuflajeSection.data or {}
    local weapons = data.weapons or {}
    return weapons[weap] or { name = weap == "m4" and "M4" or "AK-47", has = false, equipped = "default" }
end

local function rarityRgb(ex)
    return RARITY_RGB[ex or "comun"] or RARITY_RGB.comun
end

local function rarityLabel(ex)
    return RARITY_LABEL[ex or "comun"] or RARITY_LABEL.comun
end

local function fitFont(text, w)
    local font = fontValues()
    local sc = H.getScale and H.getScale() or 1
    if dxGetTextWidth(tostring(text or ""), 1, font) > w * sc then
        return fontNormal()
    end
    return font
end

local function addZone(z)
    CamuflajeSection.zones[#CamuflajeSection.zones + 1] = z
end

local function visibleRows()
    local ui = CamuflajeSection.ui
    return math.max(1, math.floor((ui.gridBottom - ui.gridTop + ui.gap) / (ui.cardH + ui.gap)))
end

local function drawTabs()
    local ui = CamuflajeSection.ui
    local tabs = { { v = "shop", label = "Tienda" }, { v = "locker", label = "Mis camuflajes" } }
    for i, t in ipairs(tabs) do
        local tx = ui.contentX + (i - 1) * (ui.tabW + 8)
        local active = CamuflajeSection.tab == t.v
        local hover = animOpened() and inZone(tx, ui.tabY, ui.tabW, ui.tabH)
        drawRounded(tx, ui.tabY, ui.tabW, ui.tabH, 8, active and colRed() or (hover and COL_TAB_HOVER or COL_TAB))
        drawText(t.label, tx, ui.tabY, ui.tabW, ui.tabH, tocolor(255, 255, 255, active and 255 or 205), fontValues(), "center", "center")
        addZone({ k = "tab", v = t.v, x = tx, y = ui.tabY, w = ui.tabW, h = ui.tabH })
    end

    local segX = ui.contentX + 2 * ui.tabW + 8 + 20
    local segW, segPad = 84, 3
    drawRounded(segX, ui.tabY, segW * 2 + segPad * 2, ui.tabH, 8, COL_TAB)
    local weaps = { { v = "ak", label = "AK-47" }, { v = "m4", label = "M4" } }
    for i, wp in ipairs(weaps) do
        local bx = segX + segPad + (i - 1) * segW
        local active = CamuflajeSection.weap == wp.v
        local hover = animOpened() and inZone(bx, ui.tabY, segW, ui.tabH)
        if active then
            drawRounded(bx, ui.tabY + segPad, segW, ui.tabH - segPad * 2, 6, COL_TAB_HOVER)
            drawRounded(bx + 18, ui.tabY + ui.tabH - segPad - 3, segW - 36, 2, 1, colRed())
        elseif hover then
            drawRounded(bx, ui.tabY + segPad, segW, ui.tabH - segPad * 2, 6, tocolor(34, 34, 40, 200))
        end
        drawText(wp.label, bx, ui.tabY, segW, ui.tabH, active and COL_WHITE or COL_DIM, fontValues(), "center", "center")
        addZone({ k = "weap", weap = wp.v, x = bx, y = ui.tabY, w = segW, h = ui.tabH })
    end

    local mw = 196
    local mx = ui.contentX + ui.contentW - mw
    drawRounded(mx, ui.tabY, mw, ui.tabH, 8, COL_TAB)
    drawText("Saldo", mx + 12, ui.tabY, 60, ui.tabH, COL_DIM, fontNormal(), "left", "center")
    local known = tonumber((CamuflajeSection.data or {}).money) ~= nil
    drawText(known and moneyStr(moneyNow()) or "...", mx + 60, ui.tabY, mw - 72, ui.tabH, COL_WHITE, fontValues(), "right", "center")
end

local function drawSkinCard(skin, x, y, w, h, own, equipped, selected)
    local hover = animOpened() and inZone(x, y, w, h)
    if selected then
        drawRounded(x, y, w, h, 10, colRed())
        drawRounded(x + 2, y + 2, w - 4, h - 4, 9, COL_CARD_SEL)
    else
        drawRounded(x, y, w, h, 10, hover and COL_CARD_HOVER or COL_CARD)
    end

    local ix, iy, iw, ih = x + 8, y + 8, w - 16, h - 62
    drawRounded(ix, iy, iw, ih, 8, COL_INNER)
    local tex = thumb(skin.key, CamuflajeSection.weap)
    if tex then
        drawImageContain(ix + 6, iy + 6, iw - 12, ih - 12, tex, tocolor(255, 255, 255, 255))
    end
    local rgb = rarityRgb(skin.exclusivity)
    drawRounded(ix, iy + ih - 3, iw, 3, 1, tocolor(rgb[1], rgb[2], rgb[3], 230))

    if equipped then
        drawRounded(ix + 6, iy + 6, 58, 20, 6, colRed())
        drawText("EN USO", ix + 6, iy + 6, 58, 20, COL_WHITE, fontNormal(), "center", "center")
    end
    local rw = 76
    drawRounded(ix + iw - rw - 6, iy + 6, rw, 20, 6, tocolor(rgb[1], rgb[2], rgb[3], 40))
    drawText(rarityLabel(skin.exclusivity), ix + iw - rw - 6, iy + 6, rw, 20, tocolor(rgb[1], rgb[2], rgb[3], 255), fontNormal(), "center", "center")

    local name = displayName(skin)
    drawText(name, x + 12, y + h - 50, w - 24, 20, COL_WHITE, fitFont(name, w - 24), "left", "center")

    local status, statusCol
    if equipped then
        status, statusCol = "Equipada", COL_GREEN
    elseif skin.key == "default" then
        status, statusCol = "Gratis", COL_DIM
    elseif own then
        status, statusCol = "Adquirida", COL_GREEN
    else
        status, statusCol = moneyStr(skin.price or 0), COL_WHITE
    end
    drawText(status, x + 12, y + h - 28, w - 24, 18, statusCol, fontNormal(), "left", "center")

    addZone({ k = "card", key = skin.key, x = x, y = y, w = w, h = h })
end

local function drawPreview(selectedKey)
    local ui = CamuflajeSection.ui
    local x, y, w, h = ui.sideX, ui.previewY, ui.sideW, ui.previewH
    local headH = ui.previewHeadH
    drawRounded(x, y, w, headH, 10, COL_CARD)
    drawText("Vista previa", x + 14, y, w - 28, headH, COL_WHITE, fontValues(), "left", "center")
    drawText(CamuflajeSection.weap == "m4" and "M4" or "AK-47", x + 14, y, w - 28, headH, COL_DIM, fontNormal(), "right", "center")

    local hy, hh = y + headH + 8, h - headH - 8
    drawRounded(x, hy, w, hh, 10, COL_INNER)
    local tex = thumb(selectedKey, CamuflajeSection.weap)
    if tex then
        drawImageContain(x + 12, hy + 12, w - 24, hh - 24, tex, tocolor(255, 255, 255, 255))
    end
end

local function infoRow(label, value, x, y, w, valueCol)
    drawText(label, x, y, w, 26, COL_DIM, fontNormal(), "left", "center")
    drawText(value, x, y, w, 26, valueCol or COL_WHITE, fontValues(), "right", "center")
    return y + 30
end

local function drawDetail(skin, info, ownsSkin, equipped, hasWeapon)
    local ui = CamuflajeSection.ui
    local x, y, w, h = ui.sideX, ui.detailY, ui.sideW, ui.detailH
    local px, pw = x + 16, w - 32
    drawRounded(x, y, w, h, 12, COL_CARD)

    drawText(displayName(skin), px, y + 12, pw, 26, COL_WHITE, fontValues(), "left", "center")

    local rgb = rarityRgb(skin.exclusivity)
    drawRounded(px, y + 44, 104, 22, 6, tocolor(rgb[1], rgb[2], rgb[3], 45))
    drawText(rarityLabel(skin.exclusivity), px, y + 44, 104, 22, tocolor(rgb[1], rgb[2], rgb[3], 255), fontNormal(), "center", "center")

    drawWrapped(displayDesc(skin), px, y + 76, pw, 62, COL_DIM, fontNormal())
    drawRounded(px, y + 146, pw, 1, 0, COL_LINE)

    local ry = y + 154
    ry = infoRow("Temporada", seasonLabel(skin), px, ry, pw)
    local price = tonumber(skin.price) or 0
    if equipped then
        ry = infoRow("Estado", "Equipada", px, ry, pw, COL_GREEN)
    elseif ownsSkin then
        ry = infoRow("Estado", skin.key == "default" and "Disponible" or "Adquirida", px, ry, pw, COL_GREEN)
    else
        ry = infoRow("Precio", moneyStr(price), px, ry, pw)
    end
    infoRow(info.name or "Arma", hasWeapon and "En tu inventario" or "No la tienes", px, ry, pw, hasWeapon and COL_WHITE or COL_MUTED)

    local label, kind, enabled
    if not hasWeapon then
        label, kind, enabled = "SIN " .. tostring(info.name or "ARMA"), "noweapon", false
    elseif equipped then
        label, kind, enabled = "EQUIPADA", "equipped", false
    elseif ownsSkin then
        label, kind, enabled = "EQUIPAR", "equip", true
    elseif tonumber((CamuflajeSection.data or {}).money) and moneyNow() < price then
        label, kind, enabled = "SALDO INSUFICIENTE", "nomoney", false
    else
        label, kind, enabled = "COMPRAR  " .. moneyStr(price), "buy", true
    end
    local bh = 46
    local by = y + h - bh - 16
    local hv = enabled and animOpened() and inZone(px, by, pw, bh)
    drawRounded(px, by, pw, bh, 9, enabled and (hv and colRedHover() or colRed()) or COL_BTN_OFF)
    drawText(label, px, by, pw, bh, enabled and COL_WHITE or COL_MUTED, fontValues(), "center", "center")
    addZone({ k = "action", kind = kind, key = skin.key, x = px, y = by, w = pw, h = bh })
end

local function drawMessage(text, color)
    local ui = CamuflajeSection.ui
    drawRounded(ui.contentX, ui.gridTop, ui.contentW, 64, 10, COL_CARD)
    drawText(text, ui.contentX + 18, ui.gridTop, ui.contentW - 36, 64, color or COL_DIM, fontValues(), "left", "center")
end

function CamuflajeSection.draw()
    local ui = CamuflajeSection.ui
    local title = (PanelAyudaConfig and PanelAyudaConfig.ui and PanelAyudaConfig.ui.tituloCamuflaje) or "Tienda de camuflajes"
    if H.drawSectionTitle then
        H.drawSectionTitle("camuflaje", title, ui.titleX, ui.titleY, 800, 40, fontTitle())
    else
        drawText(title, ui.titleX, ui.titleY, 800, 40, COL_WHITE, fontTitle(), "left", "center")
    end

    CamuflajeSection.zones = {}
    pumpThumbs()

    if not CamuflajeSection.running() or CamuflajeSection.data == false then
        if not CamuflajeSection.previewCleared then
            CamuflajeSection.previewCleared = true
            triggerEvent("AKSkin.helpPreviewClear", localPlayer)
        end
        drawMessage("El sistema de camuflajes no está disponible.", tocolor(220, 130, 130, 255))
        return
    end
    CamuflajeSection.previewCleared = false

    if not CamuflajeSection.data then
        if not CamuflajeSection.waiting then
            CamuflajeSection.refresh()
        end
        drawMessage("Cargando tienda...")
        return
    end

    drawTabs()

    local list = catalogList()
    local info = weaponInfo(CamuflajeSection.weap)
    local own = ownedSet()
    local equippedKey = info.equipped or "default"
    local selectedKey = CamuflajeSection.selectedKey or "default"
    local selectedOk = false
    for i = 1, #list do
        if list[i].key == selectedKey then
            selectedOk = true
            break
        end
    end
    if not selectedOk and list[1] then
        selectedKey = list[1].key
        CamuflajeSection.selectedKey = selectedKey
    end

    local cols, g = ui.cols, ui.gap
    local cellW = (ui.gridW - g * (cols - 1)) / cols
    local cellH = ui.cardH
    local vis = visibleRows()
    local rows = math.max(1, math.ceil(#list / cols))
    local maxRow = math.max(0, rows - vis)
    CamuflajeSection.scrollRow = math.max(0, math.min(CamuflajeSection.scrollRow or 0, maxRow))
    local firstRow = CamuflajeSection.scrollRow

    if #list == 0 then
        drawRounded(ui.contentX, ui.gridTop, ui.gridW, 64, 10, COL_CARD)
        drawText("Aún no tienes camuflajes. Cómpralos en la pestaña Tienda.", ui.contentX + 16, ui.gridTop, ui.gridW - 32, 64, COL_DIM, fontNormal(), "left", "center")
    end

    for i = 1, #list do
        local row = math.floor((i - 1) / cols) - firstRow
        if row >= 0 and row < vis then
            local col = (i - 1) % cols
            local s = list[i]
            local x = ui.contentX + col * (cellW + g)
            local y = ui.gridTop + row * (cellH + g)
            drawSkinCard(s, x, y, cellW, cellH, own[s.key] == true or s.key == "default", equippedKey == s.key, s.key == selectedKey)
        end
    end

    if maxRow > 0 then
        local trackX = ui.contentX + ui.gridW + 6
        local trackH = vis * (cellH + g) - g
        drawRounded(trackX, ui.gridTop, 4, trackH, 2, tocolor(255, 255, 255, 25))
        local thumbH = math.max(36, trackH * (vis / rows))
        local thumbY = ui.gridTop + (trackH - thumbH) * (firstRow / maxRow)
        drawRounded(trackX, thumbY, 4, thumbH, 2, colRed())
    end

    drawPreview(selectedKey)

    local skin = findSkin(selectedKey)
    if skin then
        local ownsSkin = skin.key == "default" or own[skin.key] == true
        drawDetail(skin, info, ownsSkin, equippedKey == skin.key, info.has == true)
    end
end

function CamuflajeSection.click()
    if not CamuflajeSection.running() then
        return
    end
    for _, z in ipairs(CamuflajeSection.zones or {}) do
        if inZone(z.x, z.y, z.w, z.h) then
            if z.k == "tab" then
                CamuflajeSection.tab = z.v
                CamuflajeSection.scrollRow = 0
            elseif z.k == "weap" then
                CamuflajeSection.weap = z.weap
                CamuflajeSection.scrollRow = 0
            elseif z.k == "card" then
                CamuflajeSection.selectedKey = z.key
            elseif z.k == "action" then
                local info = weaponInfo(CamuflajeSection.weap)
                if z.kind == "noweapon" then
                    toast("error", "Tienda", "No tienes " .. (info.name or "esta arma") .. " en tu inventario.")
                elseif z.kind == "nomoney" then
                    toast("error", "Tienda", "No tienes dinero suficiente para este camuflaje.")
                elseif not CamuflajeSection.clickLock and (z.kind == "equip" or z.kind == "buy") then
                    CamuflajeSection.clickLock = true
                    setTimer(function() CamuflajeSection.clickLock = false end, z.kind == "buy" and 800 or 600, 1)
                    if z.kind == "equip" then
                        if not triggerEvent("AKSkin.helpClientEquip", localPlayer, CamuflajeSection.weap, z.key) then
                            triggerServerEvent("PanelAyuda:camuflajeEquip", localPlayer, CamuflajeSection.weap, z.key)
                        end
                    else
                        triggerServerEvent("PanelAyuda:camuflajeBuy", localPlayer, CamuflajeSection.weap, z.key)
                    end
                end
            end
            break
        end
    end
end

function CamuflajeSection.scrollBy(delta)
    local now = getTickCount()
    if now - (CamuflajeSection.lastWheel or 0) < 30 then
        return true
    end
    CamuflajeSection.lastWheel = now
    CamuflajeSection.scrollRow = math.max(0, (CamuflajeSection.scrollRow or 0) + (delta > 0 and 1 or -1))
    return true
end

addEvent("PanelAyuda:camuflajeData", true)
addEventHandler("PanelAyuda:camuflajeData", root, function(data)
    CamuflajeSection.onData(data)
end)

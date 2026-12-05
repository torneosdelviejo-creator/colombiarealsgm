--[[ Dark Web — UI cliente (Phone) ]]

DarkWebUI = DarkWebUI or {}

addEvent("DGPhone:darkweb:requestCatalog", true)
addEvent("DGPhone:darkweb:checkout", true)
addEvent("DGPhone:darkweb:collectOrder", true)

local drawImage = function(...)
    if PhoneUI and PhoneUI.drawImage then return PhoneUI.drawImage(...) end
    return dxDrawImage(...)
end
local drawText = function(...)
    if PhoneUI and PhoneUI.drawText then return PhoneUI.drawText(...) end
    return dxDrawText(...)
end
local drawRectangle = function(...)
    if PhoneUI and PhoneUI.drawRectangle then return PhoneUI.drawRectangle(...) end
    return dxDrawRectangle(...)
end

local state = {
    catalog = {},
    cart = {},
    order = nil,
    view = "shop",
    category = "all",
    blip = nil,
    checkoutBusy = false,
}

local roundSvg = {}

local ASSET_DIR = "assets/archives/imgs/apps/dark/ui/"

local UI = {
    x = 40,
    y = 62,
    w = 246,
    h = 458,
    pad = 10,
    headerH = 44,
    contentX = 50,
    contentW = 226,
    accent = {208, 50, 60},
    accentDark = {138, 24, 32},
    bg = {10, 10, 14},
    card = {26, 26, 34},
    price = {78, 210, 140},
}

local CHECKOUT_BAR_H = 84
local CHECKOUT_GAP = 6
local TAB_H = 26
local TAB_CONTENT_GAP = 8
local QTY_MAX = 100

local function asset(name)
    return ASSET_DIR .. name
end

local function drawAsset(name, x, y, w, h, alpha, fallbackColor)
    local path = asset(name)
    if fileExists(path) then
        drawImage(x, y, w, h, path, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        return true
    end
    if fallbackColor then
        drawRectangle(x, y, w, h, fallbackColor, true)
    end
    return false
end

local qtyEdit = {
    active = false,
    productId = nil,
    element = nil,
}

local function listTopAfterTabs(tabY)
    return tabY + TAB_H + TAB_CONTENT_GAP
end

function DarkWebUI.getListLayout(view, tabY)
    tabY = tabY or (UI.y + UI.headerH + 8)
    local layout = {
        scrollX = 271,
        scrollW = 3,
    }

    if view == "cart" then
        layout.itemH = 58
        layout.rowGap = 5
        layout.listY = listTopAfterTabs(tabY)
        layout.checkoutY = UI.y + UI.h - CHECKOUT_BAR_H - 8
        local listBottom = layout.checkoutY - CHECKOUT_GAP
        layout.scrollY = layout.listY
        layout.scrollH = math.max(40, listBottom - layout.listY)
        local rowStep = layout.itemH + layout.rowGap
        layout.max = math.max(1, math.floor(layout.scrollH / rowStep))
    else
        layout.itemH = 62
        layout.rowGap = 5
        local catY = tabY + 34
        layout.listY = catY + 28
        layout.checkoutY = nil
        layout.scrollY = layout.listY
        layout.scrollH = math.max(40, (UI.y + UI.h - 10) - layout.listY)
        local rowStep = layout.itemH + layout.rowGap
        layout.max = math.max(1, math.floor(layout.scrollH / rowStep))
    end

    return layout
end

local function applyScrollLayout(resource, functions, layout)
    resource['phone']['scroll'].max = layout.max
    resource['phone']['scroll'].element = false
end

local function drawListBackdrop(listY, height, alpha)
    if not listY or not height or height <= 0 then
        return
    end
    drawRectangle(UI.contentX, listY, UI.contentW, height, tocolor(8, 8, 12, alpha * 0.92), true)
end

local function drawItemTitle(text, x, y, w, alpha, resource)
    drawText(
        tostring(text or "?"),
        x, y, w, 20,
        tocolor(245, 245, 247, alpha),
        0.86, resource['libs']['fonts'][4],
        "left", "center",
        true, false, true, false, false
    )
end

local function notifyLocal(msg, kind)
    kind = kind or "info"
    if geral and geral.cNotify then
        geral.cNotify(localPlayer, msg, kind)
    elseif exports.crp_notify and exports.crp_notify.AddInfo then
        exports.crp_notify:AddInfo("Dark Web", msg)
    else
        outputChatBox("[Dark Web] " .. tostring(msg), 255, 200, 120)
    end
end

local function drawRoundRect(x, y, w, h, radius, color, post)
    post = post ~= false
    w, h = math.floor(w + 0.5), math.floor(h + 0.5)
    if w <= 0 or h <= 0 then return end
    radius = math.floor(math.min(radius or 10, w * 0.5, h * 0.5))
    local key = w .. "x" .. h .. "x" .. radius
    if not roundSvg[key] then
        roundSvg[key] = svgCreate(w, h, string.format(
            '<svg width="%d" height="%d" xmlns="http://www.w3.org/2000/svg"><rect width="%d" height="%d" rx="%d" ry="%d" fill="#FFFFFF"/></svg>',
            w, h, w, h, radius, radius
        ))
    end
    if roundSvg[key] then
        drawImage(x, y, w, h, roundSvg[key], 0, 0, 0, color, post)
    else
        drawRectangle(x, y, w, h, color, post)
    end
end

local function buildCartPayload()
    local payload = {}
    for _, row in ipairs(state.cart) do
        payload[#payload + 1] = {
            id = tostring(row.id),
            qty = tonumber(row.qty) or 1,
        }
    end
    return payload
end

local CATEGORY_LABELS = {
    all = "Todos",
    cultivo = "Cultivo",
    materiales = "Mats",
    armas = "Armas",
    robos = "Robos",
}

local function money(n)
    if formatNumber then
        return "$" .. formatNumber(tonumber(n) or 0)
    end
    return "$" .. tostring(tonumber(n) or 0)
end

local function cartQty(productId)
    productId = tostring(productId)
    for _, row in ipairs(state.cart) do
        if tostring(row.id) == productId then
            return tonumber(row.qty) or 0
        end
    end
    return 0
end

local function cartTotal()
    local total = 0
    for _, row in ipairs(state.cart) do
        total = total + (tonumber(row.price) or 0) * (tonumber(row.qty) or 0)
    end
    return total
end

local function cartCount()
    local n = 0
    for _, row in ipairs(state.cart) do
        n = n + (tonumber(row.qty) or 0)
    end
    return n
end

local function findCatalogProduct(id)
    id = tostring(id)
    for _, row in ipairs(state.catalog) do
        if tostring(row.id) == id then
            return row
        end
    end
    return nil
end

local function setCartQty(productId, qty)
    productId = tostring(productId)
    qty = math.max(0, math.min(QTY_MAX, tonumber(qty) or 0))

    for i, row in ipairs(state.cart) do
        if tostring(row.id) == productId then
            if qty <= 0 then
                table.remove(state.cart, i)
            else
                row.qty = qty
            end
            return
        end
    end

    if qty > 0 then
        local product = findCatalogProduct(productId)
        if product then
            state.cart[#state.cart + 1] = {
                id = product.id,
                name = product.name,
                price = product.price,
                qty = qty,
                itemID = product.itemID,
                itemValue = product.itemValue,
            }
        end
    end
end

local uiResource = nil
local uiFunctions = nil

local function mapCatalogRows(rows)
    local list = {}
    for _, row in ipairs(rows or {}) do
        list[#list + 1] = {
            id = row.id,
            name = row.name,
            description = row.description or "",
            price = tonumber(row.price) or 0,
            category = row.category or "general",
            itemID = tonumber(row.itemID),
            itemValue = row.itemValue,
        }
    end
    return list
end

local function getItemImagePath(itemID, itemValue, name)
    itemID = tonumber(itemID)
    if not itemID then
        return nil
    end
    local itemsRes = getResourceFromName("items")
    if itemsRes and getResourceState(itemsRes) == "running" and exports.items and exports.items.getImage then
        local ok, path = pcall(function()
            return exports.items:getImage(itemID, itemValue, name)
        end)
        if ok and path and tostring(path) ~= "" then
            return tostring(path)
        end
    end
    return ":items/images/" .. tostring(itemID) .. ".png"
end

local function drawItemIcon(x, y, size, itemID, itemValue, name, alpha, resource)
    if not drawAsset("icon_slot.png", x, y, size, size, alpha, tocolor(18, 18, 24, alpha)) then
        drawRoundRect(x, y, size, size, 10, tocolor(16, 16, 20, alpha), true)
    end
    local path = getItemImagePath(itemID, itemValue, name)
    local inset = math.max(4, math.floor(size * 0.12))
    if path and fileExists(path) then
        drawImage(x + inset, y + inset, size - inset * 2, size - inset * 2, path, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    else
        drawText("?", x, y, size, size, tocolor(110, 110, 110, alpha), 1.00, resource['libs']['fonts'][8], "center", "center", false, false, true, false, false)
    end
end

local function ensureQtyEditElement()
    if qtyEdit.element and isElement(qtyEdit.element) then
        return
    end

    qtyEdit.element = guiCreateEdit(9999, 9999, 0, 0, "", false)
    guiEditSetMaxLength(qtyEdit.element, 3)

    addEventHandler("onClientGUIAccepted", qtyEdit.element, function()
        if qtyEdit.active then
            DarkWebUI.commitQtyEdit()
        end
    end, false)
end

local function commitQtyEdit()
    if not qtyEdit.active then
        return
    end

    local pid = qtyEdit.productId
    local text = (guiGetText(qtyEdit.element) or ""):gsub("%s+", "")

    if text ~= "" then
        local n = tonumber(text)
        if n then
            n = math.max(0, math.min(QTY_MAX, math.floor(n)))
            setCartQty(pid, n)
        end
    end

    qtyEdit.active = false
    qtyEdit.productId = nil
    guiSetText(qtyEdit.element, "")
    -- Restaurar binds del rol tras editar cantidad
    guiSetInputMode("allow_binds")
end

function DarkWebUI.isEditActive()
    return qtyEdit.active == true
end

function DarkWebUI.commitQtyEdit()
    commitQtyEdit()
end

function DarkWebUI.openQtyEdit(pid)
    ensureQtyEditElement()

    if qtyEdit.active and qtyEdit.productId ~= pid then
        commitQtyEdit()
    end

    local current = cartQty(pid)
    guiSetText(qtyEdit.element, current > 0 and tostring(current) or "")

    if guiEditSetCaretIndex(qtyEdit.element, string.len(guiGetText(qtyEdit.element))) then
        guiEditSetMaxLength(qtyEdit.element, 3)
        guiBringToFront(qtyEdit.element)
        qtyEdit.active = true
        qtyEdit.productId = tostring(pid)
        -- no_binds: los edits ocultos no activan bien no_binds_when_editing
        guiSetInputMode("no_binds")
    end
end

local function drawQtyControls(buttons, pid, posY, rowH, alpha, resource, xBase)
    xBase = xBase or 200
    local btn = 20
    local gap = 2
    local qtyW = 28
    local btnY = posY + math.floor((rowH - btn) / 2)
    local pidStr = tostring(pid)
    local isEditing = qtyEdit.active and qtyEdit.productId == pidStr
    local qtyValue = cartQty(pid)
    local qtyLabel = isEditing and (guiGetText(qtyEdit.element) or "") or tostring(qtyValue)

    local minusHover = resource.activeButton == "darkweb:minus:" .. pidStr
    drawAsset("btn_minus.png", xBase, btnY, btn, btn, alpha, tocolor(45, 45, 50, alpha))
    if minusHover then
        drawRectangle(xBase, btnY, btn, btn, tocolor(255, 255, 255, alpha * 0.08), true)
    end
    drawText("−", xBase, btnY, btn, btn, tocolor(255, 255, 255, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    buttons["darkweb:minus:" .. pidStr] = {xBase, btnY, btn, btn}

    local qtyX = xBase + btn + gap
    local qtyHover = resource.activeButton == "darkweb:qty:" .. pidStr
    drawAsset("btn_qty.png", qtyX, btnY, qtyW, btn, alpha, tocolor(32, 32, 38, alpha))
    if isEditing or qtyHover then
        drawRectangle(qtyX, btnY, qtyW, btn, tocolor(255, 255, 255, alpha * (isEditing and 0.12 or 0.06)), true)
    end
    if isEditing then
        drawText(qtyLabel .. "|", qtyX, btnY, qtyW, btn, tocolor(255, 255, 255, alpha), 0.95, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
    else
        drawText(qtyLabel, qtyX, btnY, qtyW, btn, tocolor(255, 255, 255, alpha), 0.95, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
    end
    buttons["darkweb:qty:" .. pidStr] = {qtyX, btnY, qtyW, btn}

    local plusX = qtyX + qtyW + gap
    local plusHover = resource.activeButton == "darkweb:plus:" .. pidStr
    drawAsset("btn_plus.png", plusX, btnY, btn, btn, alpha, tocolor(UI.accentDark[1], UI.accentDark[2], UI.accentDark[3], alpha))
    if plusHover then
        drawRectangle(plusX, btnY, btn, btn, tocolor(255, 255, 255, alpha * 0.1), true)
    end
    drawText("+", plusX, btnY, btn, btn, tocolor(255, 255, 255, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    buttons["darkweb:plus:" .. pidStr] = {plusX, btnY, btn, btn}

    return btn + gap + qtyW + gap + btn
end

local function drawCheckoutBar(resource, alpha, buttons, checkoutY)
    if state.view ~= "cart" or #state.cart == 0 or state.order then
        return
    end

    checkoutY = checkoutY or (UI.y + UI.h - CHECKOUT_BAR_H - 8)
    local y = checkoutY
    drawAsset("checkout_bar.png", UI.contentX, y, UI.contentW, CHECKOUT_BAR_H, alpha, tocolor(14, 14, 18, alpha * 0.98))

    drawText(getSystemLanguage("panel", "darkweb", "total"), UI.contentX + 12, y + 8, 80, 16, tocolor(160, 160, 165, alpha), 0.9, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
    drawText(money(cartTotal()), UI.contentX + 12, y + 24, UI.contentW - 24, 18, tocolor(UI.price[1], UI.price[2], UI.price[3], alpha), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)

    local btnW = math.floor((UI.contentW - 16) / 2)
    local btnH = 34
    local btnY = y + CHECKOUT_BAR_H - btnH - 10

    local cashHover = resource.activeButton == "darkweb:pay:cash"
    drawAsset("btn_cash.png", UI.contentX + 4, btnY, btnW, btnH, alpha, tocolor(90, 60, 30, alpha))
    if cashHover then
        drawRectangle(UI.contentX + 4, btnY, btnW, btnH, tocolor(255, 255, 255, alpha * 0.1), true)
    end
    drawText(getSystemLanguage("panel", "darkweb", "pay cash"), UI.contentX + 4, btnY, btnW, btnH, tocolor(255, 255, 255, alpha), 0.9, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
    buttons["darkweb:pay:cash"] = {UI.contentX + 4, btnY, btnW, btnH}

    local trX = UI.contentX + 8 + btnW
    local trHover = resource.activeButton == "darkweb:pay:transfer"
    drawAsset("btn_transfer.png", trX, btnY, btnW, btnH, alpha, tocolor(25, 90, 140, alpha))
    if trHover then
        drawRectangle(trX, btnY, btnW, btnH, tocolor(255, 255, 255, alpha * 0.1), true)
    end
    drawText(getSystemLanguage("panel", "darkweb", "pay transfer"), trX, btnY, btnW, btnH, tocolor(255, 255, 255, alpha), 0.88, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
    buttons["darkweb:pay:transfer"] = {trX, btnY, btnW, btnH}

    if state.checkoutBusy then
        drawText(getSystemLanguage("panel", "darkweb", "processing"), UI.contentX + 10, y + 42, UI.contentW - 20, 14, tocolor(180, 180, 180, alpha), 0.85, resource['libs']['fonts'][8], "center", "center", false, false, true, false, false)
    end
end

local function loadLocalCatalog(force)
    if not DarkWebCatalog or not DarkWebCatalog.getProducts then
        return
    end
    if not force and #state.catalog > 0 then
        return
    end
    state.catalog = mapCatalogRows(DarkWebCatalog.getProducts())
end

local function filteredCatalog()
    local list = {}
    for _, row in ipairs(state.catalog) do
        if state.category == "all" or tostring(row.category) == state.category then
            list[#list + 1] = row
        end
    end
    return list
end

local function destroyBlip()
    if state.blip and isElement(state.blip) then
        destroyElement(state.blip)
    end
    state.blip = nil
end

local function updateBlip(order)
    destroyBlip()
    if not order or not order.drop then
        return
    end
    local drop = order.drop
    state.blip = createBlip(drop.x, drop.y, drop.z, 41, 2, 255, 80, 80, 255, 0, 99999)
    if state.blip then
        setBlipVisibleDistance(state.blip, 9999)
    end
end

local function zoneLabel(drop)
    if not drop then
        return "desconocida"
    end
    return getZoneName(drop.x, drop.y, drop.z) .. ", " .. getZoneName(drop.x, drop.y, drop.z, true)
end

function DarkWebUI.getState()
    return state
end

function DarkWebUI.clearOrder()
    state.order = nil
    destroyBlip()
end

function DarkWebUI.openPhone(resource)
    if qtyEdit.active then
        commitQtyEdit()
    end

    resource.darkweb = resource.darkweb or {}
    resource.darkweb.view = state.view
    resource['phone']['scroll'].element = false
    loadLocalCatalog(true)
    triggerServerEvent("DGPhone:darkweb:requestCatalog", resourceRoot)
    resource.loadings = getTickCount()
    resource.window = "[load] darkweb"
end

function DarkWebUI.onCatalog(list)
    if type(list) == "table" and #list > 0 then
        state.catalog = list
    else
        loadLocalCatalog()
    end
    if uiResource and uiFunctions and uiResource.window == "[home] darkweb" then
        DarkWebUI.refreshScroll(uiResource, uiFunctions)
    end
end

function DarkWebUI.onOrderUpdate(order)
    state.order = order
    if order and order.drop then
        updateBlip(order)
        state.view = "order"
    else
        destroyBlip()
    end
end

function DarkWebUI.onCheckoutOk(order)
    state.order = order
    state.cart = {}
    state.checkoutBusy = false
    updateBlip(order)
    state.view = "order"
    notifyLocal(getSystemLanguage("panel", "darkweb", "order created"), "success")
end

function DarkWebUI.onOrderComplete()
    DarkWebUI.clearOrder()
    state.view = "shop"
    state.checkoutBusy = false
end

function DarkWebUI.finishLoad(resource, functions)
    uiResource = resource
    uiFunctions = functions
    loadLocalCatalog(false)
    local list = filteredCatalog()
    resource['phone']['scroll'].list = list
    resource['phone']['scroll'].offSet = 0
    local tabY = UI.y + UI.headerH + 8
    local layout = DarkWebUI.getListLayout("shop", tabY)
    applyScrollLayout(resource, functions, layout)
    resource.window = "[home] darkweb"
end

function DarkWebUI.refreshScroll(resource, functions)
    if resource.window ~= "[home] darkweb" then
        return
    end
    local list = (state.view == "shop") and filteredCatalog() or state.cart
    resource['phone']['scroll'].list = list
    resource['phone']['scroll'].offSet = 0
    local tabY = UI.y + UI.headerH + 8
    local layout = DarkWebUI.getListLayout(state.view, tabY)
    applyScrollLayout(resource, functions, layout)
end

function DarkWebUI.drawLoad(alpha, resource, realAlpha, realDirection)
    if ((getTickCount() - resource.loadings) > 800) then
        return "ready"
    end

    realAlpha = (realAlpha + realDirection)
    if realAlpha >= 100 then
        realAlpha = 100
        realDirection = -1
    elseif realAlpha <= 30 then
        realDirection = 1
        realAlpha = 30
    end

    drawAsset("header.png", UI.x, UI.y, UI.w, UI.headerH, alpha, tocolor(UI.accent[1], UI.accent[2], UI.accent[3], alpha * 0.92))
    drawText("Dark Web", UI.x + UI.pad, UI.y + 8, UI.w - (UI.pad * 2), 28, tocolor(255, 255, 255, alpha), 1.00, resource['libs']['fonts'][10], "left", "center", false, false, true, false, false)
    drawText("Conectando...", UI.x + UI.pad, UI.y + 190, UI.w - (UI.pad * 2), 18, tocolor(160, 160, 165, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    drawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)
    return nil, realAlpha, realDirection
end

function DarkWebUI.renderHome(resource, alpha, buttons)
    drawAsset("header.png", UI.x, UI.y, UI.w, UI.headerH, alpha, tocolor(UI.accent[1], UI.accent[2], UI.accent[3], alpha * 0.92))
    drawText("Dark Web", UI.x + UI.pad, UI.y + 8, UI.w - 90, 28, tocolor(255, 255, 255, alpha), 1.00, resource['libs']['fonts'][10], "left", "center", false, false, true, false, false)

    local backCol = (resource.activeButton == "darkweb:back") and fadeButton("darkweb:back", 400, 255, 200, 200, alpha, alpha) or fadeButton("darkweb:back", 400, 255, 255, 255, alpha * 0.8, alpha)
    drawText("< " .. getSystemLanguage("panel", "bank", "back"), UI.x + UI.w - 78, UI.y + 12, 70, 20, backCol, 0.95, resource['libs']['fonts'][4], "right", "center", false, false, true, false, false)
    buttons["darkweb:back"] = {UI.x + UI.w - 78, UI.y + 8, 70, 28}

    local tabY = UI.y + UI.headerH + 8
    local layout = DarkWebUI.getListLayout(state.view, tabY)
    resource['phone']['scroll'].max = layout.max

    if state.view == "shop" then
        DarkWebUI.renderShop(resource, alpha, buttons, tabY, layout)
    elseif state.view == "cart" then
        DarkWebUI.renderCart(resource, alpha, buttons, tabY, layout)
        drawCheckoutBar(resource, alpha, buttons, layout.checkoutY)
    else
        DarkWebUI.renderOrder(resource, alpha, buttons, tabY)
    end

    local tabs = {
        { id = "shop", label = getSystemLanguage("panel", "darkweb", "shop") },
        { id = "cart", label = getSystemLanguage("panel", "darkweb", "cart"), badge = cartCount() },
        { id = "order", label = getSystemLanguage("panel", "darkweb", "order") },
    }
    local tabGap = 4
    local tabW = math.floor((UI.contentW - tabGap * 2) / 3)

    for i, tab in ipairs(tabs) do
        local tx = UI.contentX + (i - 1) * (tabW + tabGap)
        local active = state.view == tab.id
        local hover = resource.activeButton == ("darkweb:tab:" .. tab.id)
        drawAsset(active and "tab_active.png" or "tab_idle.png", tx, tabY, tabW, TAB_H, alpha, active and tocolor(UI.accentDark[1], UI.accentDark[2], UI.accentDark[3], alpha) or tocolor(26, 26, 30, alpha))
        if hover and not active then
            drawRectangle(tx, tabY, tabW, TAB_H, tocolor(255, 255, 255, alpha * 0.06), true)
        end
        local labelW = tabW
        if tab.badge and tab.badge > 0 then
            labelW = tabW - 16
            local bx = tx + tabW - 16
            local by = tabY + 4
            drawAsset("badge.png", bx, by, 14, 14, alpha, tocolor(UI.accent[1], UI.accent[2], UI.accent[3], alpha))
            drawText(tostring(math.min(99, tab.badge)), bx, by, 14, 14, tocolor(255, 255, 255, alpha), 0.7, resource['libs']['fonts'][8], "center", "center", false, false, true, false, false)
        end
        drawText(tab.label, tx, tabY, labelW, TAB_H, tocolor(245, 245, 247, alpha), 0.9, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        buttons["darkweb:tab:" .. tab.id] = {tx, tabY, tabW, TAB_H}
    end

    drawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, tocolor(255, 255, 255, alpha * 0.85), true)
    buttons.footer = {98, 527, 130, 6}
end

function DarkWebUI.renderShop(resource, alpha, buttons, tabY, layout)
    tabY = tabY or (UI.y + UI.headerH + 8)
    layout = layout or DarkWebUI.getListLayout("shop", tabY)
    local cats = {"all", "cultivo", "materiales", "armas", "robos"}
    local catGap = 4
    local catW = math.floor((UI.contentW - catGap * (#cats - 1)) / #cats)
    local catY = tabY + 34
    for i, cat in ipairs(cats) do
        local label = CATEGORY_LABELS[cat] or cat
        local tx = UI.contentX + (i - 1) * (catW + catGap)
        local active = state.category == cat
        local hover = resource.activeButton == ("darkweb:cat:" .. cat)
        drawAsset(active and "chip_active.png" or "chip_idle.png", tx, catY, catW, 24, alpha, active and tocolor(UI.accentDark[1], UI.accentDark[2], UI.accentDark[3], alpha) or tocolor(24, 24, 28, alpha))
        if hover and not active then
            drawRectangle(tx, catY, catW, 24, tocolor(255, 255, 255, alpha * 0.06), true)
        end
        drawText(label, tx, catY, catW, 24, tocolor(235, 235, 238, alpha), 0.82, resource['libs']['fonts'][8], "center", "center", false, false, true, false, false)
        buttons["darkweb:cat:" .. cat] = {tx, catY, catW, 24}
    end

    local list = filteredCatalog()
    resource['phone']['scroll'].list = list
    local listY = layout.listY
    local itemH = layout.itemH
    local rowGap = layout.rowGap
    drawListBackdrop(listY, layout.scrollH, alpha)

    if #list == 0 then
        drawText(getSystemLanguage("panel", "darkweb", "empty shop"), UI.contentX, listY + 40, UI.contentW, 30, tocolor(140, 140, 140, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        return
    end

    local iconSize = 36
    local qtyClusterW = 20 + 2 + 28 + 2 + 20

    for i = (1 + resource['phone']['scroll'].offSet), math.min(#list, (resource['phone']['scroll'].max + resource['phone']['scroll'].offSet)) do
        local p = list[i]
        local posY = listY + (i - 1 - resource['phone']['scroll'].offSet) * (itemH + rowGap)
        local pid = tostring(p.id)

        drawAsset("card.png", UI.contentX, posY, UI.contentW, itemH, alpha, tocolor(UI.card[1], UI.card[2], UI.card[3], alpha))

        local iconX = UI.contentX + 8
        drawItemIcon(iconX, posY + math.floor((itemH - iconSize) / 2), iconSize, p.itemID, p.itemValue, p.name, alpha, resource)

        local textX = iconX + iconSize + 8
        local nameW = UI.contentX + UI.contentW - 8 - textX
        drawItemTitle(p.name, textX, posY + 8, nameW, alpha, resource)

        local qtyX = UI.contentX + UI.contentW - 8 - qtyClusterW
        drawText(money(p.price), textX, posY + 34, math.max(40, qtyX - textX - 6), 18, tocolor(UI.price[1], UI.price[2], UI.price[3], alpha), 0.92, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)

        -- Qty solo en la fila inferior (no centrar en toda la card)
        drawQtyControls(buttons, pid, posY + 30, 26, alpha, resource, qtyX)
    end
end

function DarkWebUI.renderCart(resource, alpha, buttons, tabY, layout)
    tabY = tabY or (UI.y + UI.headerH + 8)
    layout = layout or DarkWebUI.getListLayout("cart", tabY)
    local list = state.cart
    resource['phone']['scroll'].list = list
    local listY = layout.listY
    local itemH = layout.itemH
    local rowGap = layout.rowGap
    drawListBackdrop(listY, layout.scrollH, alpha)

    if #list == 0 then
        drawText(getSystemLanguage("panel", "darkweb", "empty cart"), UI.contentX, listY + 60, UI.contentW, 30, tocolor(140, 140, 140, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        return
    end

    local iconSize = 34

    for i = (1 + resource['phone']['scroll'].offSet), math.min(#list, (resource['phone']['scroll'].max + resource['phone']['scroll'].offSet)) do
        local row = list[i]
        local posY = listY + (i - 1 - resource['phone']['scroll'].offSet) * (itemH + rowGap)
        local pid = tostring(row.id)

        drawAsset("card.png", UI.contentX, posY, UI.contentW, itemH, alpha, tocolor(UI.card[1], UI.card[2], UI.card[3], alpha))

        local iconX = UI.contentX + 8
        drawItemIcon(iconX, posY + math.floor((itemH - iconSize) / 2), iconSize, row.itemID, row.itemValue, row.name, alpha, resource)

        local removeW, removeH = 28, 24
        local removeX = UI.contentX + UI.contentW - 8 - removeW
        local removeY = posY + math.floor((itemH - removeH) / 2)
        local textX = iconX + iconSize + 8
        local textW = removeX - textX - 8

        drawItemTitle(row.name, textX, posY + 8, textW, alpha, resource)
        drawText(
            "x" .. tostring(row.qty) .. "  ·  " .. money((row.price or 0) * (row.qty or 0)),
            textX, posY + 32, textW, 16,
            tocolor(160, 160, 165, alpha), 0.9, resource['libs']['fonts'][8],
            "left", "center", false, false, true, false, false
        )

        local removeHover = resource.activeButton == "darkweb:remove:" .. pid
        drawAsset("btn_remove.png", removeX, removeY, removeW, removeH, alpha, tocolor(100, 30, 30, alpha))
        if removeHover then
            drawRectangle(removeX, removeY, removeW, removeH, tocolor(255, 255, 255, alpha * 0.1), true)
        end
        drawText("✕", removeX, removeY, removeW, removeH, tocolor(255, 255, 255, alpha), 0.9, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        buttons["darkweb:remove:" .. pid] = {removeX, removeY, removeW, removeH}
    end
end

function DarkWebUI.renderOrder(resource, alpha, buttons, tabY)
    tabY = tabY or (UI.y + UI.headerH + 8)
    local order = state.order
    if not order then
        drawText(getSystemLanguage("panel", "darkweb", "no order"), UI.contentX, tabY + 80, UI.contentW, 40, tocolor(140, 140, 140, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        return
    end

    local y = listTopAfterTabs(tabY) + 8
    drawAsset("order_card.png", UI.contentX, y, UI.contentW, 118, alpha, tocolor(UI.card[1], UI.card[2], UI.card[3], alpha))
    drawText(getSystemLanguage("panel", "darkweb", "delivery"), UI.contentX + 12, y + 12, UI.contentW - 24, 16, tocolor(230, 100, 100, alpha), 1.00, resource['libs']['fonts'][4], "left", "top", false, true, true, false, false)
    drawText(zoneLabel(order.drop), UI.contentX + 12, y + 34, UI.contentW - 24, 36, tocolor(235, 235, 238, alpha), 0.95, resource['libs']['fonts'][8], "left", "top", false, true, true, false, false)

    local payTxt
    if order.payMethod == "cash" and not order.paid then
        payTxt = getSystemLanguage("panel", "darkweb", "pay on delivery") .. " " .. money(order.total)
    elseif order.paid then
        payTxt = getSystemLanguage("panel", "darkweb", "paid") .. " " .. money(order.total)
    else
        payTxt = getSystemLanguage("panel", "darkweb", "awaiting pickup")
    end
    drawText(payTxt, UI.contentX + 12, y + 78, UI.contentW - 24, 28, tocolor(UI.price[1], UI.price[2], UI.price[3], alpha), 0.95, resource['libs']['fonts'][8], "left", "top", false, true, true, false, false)

    local collectY = y + 132
    local collectHover = resource.activeButton == "darkweb:collect"
    drawAsset("btn_collect.png", UI.contentX, collectY, UI.contentW, 40, alpha, tocolor(UI.accentDark[1], UI.accentDark[2], UI.accentDark[3], alpha))
    if collectHover then
        drawRectangle(UI.contentX, collectY, UI.contentW, 40, tocolor(255, 255, 255, alpha * 0.1), true)
    end
    drawText(getSystemLanguage("panel", "darkweb", "collect"), UI.contentX, collectY, UI.contentW, 40, tocolor(255, 255, 255, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    buttons["darkweb:collect"] = {UI.contentX, collectY, UI.contentW, 40}

    drawText(getSystemLanguage("panel", "darkweb", "collect hint"), UI.contentX, collectY + 48, UI.contentW, 50, tocolor(130, 130, 135, alpha), 0.88, resource['libs']['fonts'][8], "center", "top", false, true, true, false, false)
end

local function tryCheckout(payMethod)
    if state.checkoutBusy then
        return
    end
    if #state.cart == 0 then
        notifyLocal(getSystemLanguage("panel", "darkweb", "empty cart"), "warning")
        return
    end
    if state.order then
        notifyLocal(getSystemLanguage("panel", "darkweb", "active order"), "warning")
        return
    end
    state.checkoutBusy = true
    triggerServerEvent("DGPhone:darkweb:checkout", resourceRoot, buildCartPayload(), payMethod)
    setTimer(function()
        if state.checkoutBusy then
            state.checkoutBusy = false
        end
    end, 8000, 1)
end

function DarkWebUI.handleClick(activeButton, resource, functions)
    if type(activeButton) ~= "string" then
        return false
    end

    local qtyFieldId = activeButton:match("^darkweb:qty:(.+)$")
    if qtyFieldId then
        if qtyEdit.active and qtyEdit.productId == qtyFieldId then
            return true
        end
        DarkWebUI.openQtyEdit(qtyFieldId)
        return true
    end

    if qtyEdit.active then
        commitQtyEdit()
    end

    if activeButton == "darkweb:back" or activeButton == "footer" then
        resource.window = "inicio"
        return true
    end

    local tabId = activeButton:match("^darkweb:tab:(.+)$")
    if tabId then
        state.view = tabId
        DarkWebUI.refreshScroll(resource, functions)
        return true
    end

    local catId = activeButton:match("^darkweb:cat:(.+)$")
    if catId then
        state.category = catId
        DarkWebUI.refreshScroll(resource, functions)
        return true
    end

    local plusId = activeButton:match("^darkweb:plus:(.+)$")
    if plusId then
        setCartQty(plusId, math.min(QTY_MAX, cartQty(plusId) + 1))
        return true
    end

    local minusId = activeButton:match("^darkweb:minus:(.+)$")
    if minusId then
        setCartQty(minusId, cartQty(minusId) - 1)
        return true
    end

    local removeId = activeButton:match("^darkweb:remove:(.+)$")
    if removeId then
        setCartQty(removeId, 0)
        DarkWebUI.refreshScroll(resource, functions)
        return true
    end

    if activeButton == "darkweb:pay:cash" then
        tryCheckout("cash")
        return true
    end

    if activeButton == "darkweb:pay:transfer" then
        tryCheckout("transfer")
        return true
    end

    if activeButton == "darkweb:collect" then
        triggerServerEvent("DGPhone:darkweb:collectOrder", resourceRoot)
        return true
    end

    return false
end

function DarkWebUI.handleScroll(button, stateKey, resource)
    if resource.window ~= "[home] darkweb" then
        return
    end
    if DarkWebUI.isEditActive() then
        return
    end
    if state.view == "order" then
        return
    end

    local scroll = resource['phone']['scroll']
    local list = scroll.list or {}
    local maxOff = math.max(0, #list - scroll.max)

    if button == "mouse_wheel_up" and stateKey then
        if scroll.offSet > 0 then
            scroll.offSet = scroll.offSet - 1
            if scroll.element then
                scroll.element:setScrollOffset(scroll.offSet)
            end
        end
    elseif button == "mouse_wheel_down" and stateKey then
        if maxOff > 0 and scroll.offSet < maxOff then
            scroll.offSet = scroll.offSet + 1
            if scroll.element then
                scroll.element:setScrollOffset(scroll.offSet)
            end
        end
    end
end

addEvent("DGPhone:darkweb:catalog", true)
addEvent("DGPhone:darkweb:orderUpdate", true)
addEvent("DGPhone:darkweb:checkoutOk", true)
addEvent("DGPhone:darkweb:orderComplete", true)
addEvent("DGPhone:darkweb:checkoutError", true)

addEventHandler("DGPhone:darkweb:catalog", resourceRoot, function(list)
    DarkWebUI.onCatalog(list)
end)

addEventHandler("DGPhone:darkweb:orderUpdate", resourceRoot, function(order)
    DarkWebUI.onOrderUpdate(order)
end)

addEventHandler("DGPhone:darkweb:checkoutOk", resourceRoot, function(order)
    DarkWebUI.onCheckoutOk(order)
    if uiResource and uiFunctions then
        DarkWebUI.refreshScroll(uiResource, uiFunctions)
    end
end)

addEventHandler("DGPhone:darkweb:checkoutError", resourceRoot, function(msg)
    state.checkoutBusy = false
    notifyLocal(tostring(msg or "No se pudo procesar el pedido."), "warning")
end)

addEventHandler("DGPhone:darkweb:orderComplete", resourceRoot, function()
    DarkWebUI.onOrderComplete()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    destroyBlip()
end)

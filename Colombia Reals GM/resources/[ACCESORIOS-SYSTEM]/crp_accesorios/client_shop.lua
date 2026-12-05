--[[
    Tienda de Accesorios - UI Moderna
    CategorÃ­as y carrusel; vista previa en 3D del personaje (sin iconos PNG ni dibujos de Ã­tem en la tarjeta).
]]

local resName = getResourceName(getThisResource())
local screenW, screenH = guiGetScreenSize()

local function formatMoneyAmount(n)
    n = math.floor(tonumber(n) or 0)
    local neg = n < 0
    local s = tostring(math.abs(n))
    local k = #s % 3
    if k == 0 then
        k = 3
    end
    local out = s:sub(1, k)
    while k < #s do
        out = out .. "." .. s:sub(k + 1, k + 3)
        k = k + 3
    end
    return (neg and "-" or "") .. out
end

local function getClientWalletTotal()
    local pocket = tonumber(getPlayerMoney(localPlayer)) or 0
    local b =
        tonumber(getElementData(localPlayer, "banco"))
        or tonumber(getElementData(localPlayer, "AlveSCR:Bank"))
        or 0
    return pocket + b
end

-- =============================================================================
-- CATEGORÍAS (agrupadas por slot) — según catálogo de la ubicación
-- =============================================================================
local CategoriesAccessories = {
    { id = "nuevos", label = "NUEVOS",  shopCategory = "nuevos", slots = { "head", "face" } },
    { id = "head",  label = "GORRAS",   slots = { "head" } },
    { id = "casco", label = "CASCOS",   slots = { "casco" } },
    { id = "neck",  label = "CADENAS",  slots = { "neck" } },
    { id = "face",  label = "MASCARAS", slots = { "face" } },
    { id = "torso",    label = "CHALECOS",  slots = { "torso" } },
    { id = "backpack", label = "MOCHILAS",  slots = { "backpack" } },
    { id = "top",      label = "TOPS",      slots = { "top" } },
    { id = "panuelo",  label = "PANUELOS",  slots = { "panuelo" } },
    { id = "misc",  label = "GAFAS",    slots = { "misc_versace" } },
}

local CategoriesJewelry = {
    { id = "ears",     label = "ARETAS",   slots = { "ears" } },
    { id = "ring",     label = "ANILLOS",  slots = { "ring" } },
    { id = "watch",    label = "RELOJES",  slots = { "wrist" } },
    { id = "bracelet", label = "MANILLAS", slots = { "wrist_r" } },
}

local Categories = CategoriesAccessories

-- =============================================================================
-- ESTADO DE LA UI
-- =============================================================================
local shopState = {
    open = false,
    catalog = "accessories",
    location = nil,
    categoryIndex = 1,
    itemIndex = 1,
    scroll = 0,
    items = {},
    allItems = {},
    savedState = nil,
    buyPending = false,
}

local ORBIT_KEY_STEP = 6

local markers = {}
local markerLookup = {} -- marker -> location table
local nearShopMarker = false
local nearShopLoc = nil

local function getActiveCategories()
    if shopState.catalog == "jewelry" then
        return CategoriesJewelry
    end
    return CategoriesAccessories
end

local function getItemCatalog(def)
    if not def then
        return "accessories"
    end
    local c = tostring(def.catalog or ""):lower()
    if c == "jewelry" or c == "joyeria" then
        return "jewelry"
    end
    return "accessories"
end

local function getShopTexts()
    local cfg = ConfigAccesorios or {}
    local shop = cfg.Shop or {}
    if shopState.catalog == "jewelry" then
        local j = shop.Text_Jewelry or {}
        local base = cfg.Text_Shop or {}
        return {
            panel_title = j.panel_title or "JOYERÍA",
            value_symbol = j.value_symbol or base.value_symbol or "$",
            hint_bind_bar = j.hint_bind_bar or "[%s] Joyería",
            notify_buy = j.notify_buy or base.notify_buy,
            notify_remove = j.notify_remove or base.notify_remove,
            notify_money = j.notify_money or base.notify_money,
            notify_skin_restricted = j.notify_skin_restricted or base.notify_skin_restricted,
            world_marker_label = j.world_marker_label or "Joyería",
        }
    end
    return cfg.Text_Shop or {}
end

local function applyShopThemeForCatalog()
    local cfg = ConfigAccesorios or {}
    local shop = cfg.Shop or {}
    if shopState.catalog == "jewelry" and type(shop.JewelryTheme) == "table" then
        AccShopUI.setThemeOverride(shop.JewelryTheme)
    else
        AccShopUI.setThemeOverride(nil)
    end
end

local function isCCoreRunning()
    local res = getResourceFromName("c_core")
    return res and getResourceState(res) == "running"
end

local accBindE = {
    renderHandler = false,
    tickElement = 0,
    animFrom = -1920,
    animTo = 0,
    pendingRemove = nil,
}

local function drawAccShopBindEBar()
    if not accBindE.renderHandler then
        return
    end
    local sx, sy = guiGetScreenSize()
    local sc = math.min(sx / 1920, sy / 1080)
    local slide = interpolateBetween(
        accBindE.animFrom,
        0,
        0,
        accBindE.animTo,
        0,
        0,
        math.min(1, (getTickCount() - accBindE.tickElement) / 800),
        "OutQuad"
    )
    local barW = math.floor(268 * sc)
    local barH = math.floor(52 * sc)
    local barY = math.floor((sy - barH) / 2)
    local barX = slide + math.floor(72 * sc)
    local cfg = ConfigAccesorios or {}
    local shop = cfg.Shop or {}
    local C = shop.theme or {}
    local catalog = (nearShopLoc and nearShopLoc.catalog) or "accessories"
    if catalog == "jewelry" and type(shop.JewelryTheme) == "table" then
        C = shop.JewelryTheme
    end
    local accent = C.accent or { 220, 20, 20 }
    local panel = C.panel or { 14, 14, 17 }
    local text = C.text or { 245, 245, 248 }
    local rbar = math.max(10, math.floor(12 * sc))
    local ox = math.floor(5 * sc)
    AccShopUI.roundedRect(barX + ox, barY + ox, barW, barH, rbar + 3, AccShopUI.rgba({ 0, 0, 0 }, 80))
    AccShopUI.roundedRect(barX, barY, barW, barH, rbar, AccShopUI.rgba(panel, 236))
    AccShopUI.roundedRect(barX + ox, barY + math.floor(9 * sc), math.max(3, math.floor(5 * sc)), barH - math.floor(18 * sc), 2, AccShopUI.rgba(accent, 255))
    local key = tostring(shop.InteractionKey or "E")
    local ts = cfg.Text_Shop or {}
    local fmt = ts.hint_bind_bar or "[%s] Tienda de accesorios"
    if catalog == "jewelry" then
        local j = shop.Text_Jewelry or {}
        fmt = j.hint_bind_bar or "[%s] Joyería · ver de cerca"
    end
    local hintStr = string.format(fmt, key)
    dxDrawText(
        hintStr,
        barX + math.floor(18 * sc),
        barY,
        barX + barW - math.floor(10 * sc),
        barY + barH,
        AccShopUI.rgba(text, 255),
        sc,
        AccShopUI.font("body"),
        "left",
        "center",
        false,
        false,
        false,
        false,
        false
    )
end

local function showAccShopMarkerHint()
    if isCCoreRunning() then
        triggerEvent("c_core:hideText", localPlayer)
    end
    local sx = guiGetScreenSize()
    accBindE.animFrom = -sx
    accBindE.animTo = 0
    accBindE.tickElement = getTickCount()
    if accBindE.pendingRemove and isTimer(accBindE.pendingRemove) then
        killTimer(accBindE.pendingRemove)
        accBindE.pendingRemove = nil
    end
    if not accBindE.renderHandler then
        accBindE.renderHandler = true
        addEventHandler("onClientRender", root, drawAccShopBindEBar, false, "high")
    end
end

local function hideAccShopMarkerHint()
    if isCCoreRunning() then
        triggerEvent("c_core:hideText", localPlayer)
    end
    if not accBindE.renderHandler then
        return
    end
    local sx = guiGetScreenSize()
    accBindE.animFrom = 0
    accBindE.animTo = -sx
    accBindE.tickElement = getTickCount()
    if accBindE.pendingRemove and isTimer(accBindE.pendingRemove) then
        killTimer(accBindE.pendingRemove)
    end
    accBindE.pendingRemove = setTimer(function()
        if accBindE.renderHandler then
            removeEventHandler("onClientRender", root, drawAccShopBindEBar)
            accBindE.renderHandler = false
        end
        accBindE.pendingRemove = nil
    end, 800, 1)
end

-- =============================================================================
-- UTILIDADES
-- =============================================================================
local function isInRect(mx, my, x, y, w, h)
    return mx >= x and mx <= x + w and my >= y and my <= y + h
end

local function isClickOnPanel(mx, my, layout)
    local panel = layout.panel
    return isInRect(mx, my, panel.x, panel.y, panel.w, panel.h)
end

local function isClickOnPreview(mx, my, layout)
    if layout.preview then
        return isInRect(mx, my, layout.preview.x, layout.preview.y, layout.preview.w, layout.preview.h)
    end
    return not isClickOnPanel(mx, my, layout)
end

local function lerp(a, b, t)
    return a + (b - a) * math.min(1, math.max(0, t))
end

local function smoothStep(t)
    return t * t * (3 - 2 * t)
end

local function getSlotDataKey(slot)
    return "accesorio:slot:" .. tostring(slot)
end

local function getAllSlotsFromConfig()
    local cfg = ConfigAccesorios or {}
    local slots, seen = {}, {}
    for _, vk in ipairs(cfg.variantOrder or {}) do
        local def = cfg.variants and cfg.variants[vk]
        local s = def and def.slot
        if type(s) == "string" and s ~= "" and not seen[s] then
            seen[s] = true
            slots[#slots + 1] = s
        end
    end
    return slots
end

local function snapshotState()
    local s = {}
    for _, slot in ipairs(getAllSlotsFromConfig()) do
        local v = getElementData(localPlayer, getSlotDataKey(slot), true)
        s[slot] = (v ~= nil and v ~= false and tostring(v) ~= "") and tostring(v) or ""
    end
    return toJSON({ v = 2, s = s })
end

--- Devuelve el mapa { slot = key } del savedState (el estado ANTES de
--- abrir la tienda). Lo usamos para revertir slots que estamos
--- "probando" cuando el usuario cambia de categorÃ­a o de item.
local function getSavedSlots()
    if not shopState.savedState then return {} end
    local decoded = fromJSON(shopState.savedState)
    if type(decoded) ~= "table" or type(decoded.s) ~= "table" then return {} end
    return decoded.s
end

--- Restaura un slot concreto al valor que tenÃ­a cuando se abriÃ³ la
--- tienda: si estaba vacÃ­o â†’ quitar; si tenÃ­a algo â†’ volver a poner.
local function restoreSlotToSaved(slot)
    if not slot or slot == "" then return end
    local saved = getSavedSlots()
    local origKey = saved[slot]
    if not origKey or tostring(origKey) == "" then
        triggerServerEvent("crp_accesorios:serverSetVariant", resourceRoot, "quitar", slot)
    else
        triggerServerEvent("crp_accesorios:serverSetVariant", resourceRoot, tostring(origKey), slot)
    end
end

--- Restaura todos los slots de una categorÃ­a a su estado original
--- (savedState). Se llama al ABANDONAR una categorÃ­a: asÃ­ no quedan
--- prendas probadas pegadas si el usuario solo querÃ­a ver, no comprar.
local function restoreCategorySlots(catIndex)
    local cat = Categories[catIndex]
    if not cat or type(cat.slots) ~= "table" then return end
    for _, slot in ipairs(cat.slots) do
        restoreSlotToSaved(slot)
    end
end

--- Restaura TODOS los slots conocidos al estado original (savedState),
--- de una sola pasada usando `serverShopRestore`. Lo usamos al cambiar
--- de categorÃ­a para garantizar que las reglas de exclusiÃ³n
--- (mÃ¡scara â†” gorra) no dejen estados "fantasma" en otros slots.
local function restoreAllSlotsToSaved()
    if not shopState.savedState then return end
    triggerServerEvent("crp_accesorios:serverShopRestore", resourceRoot, shopState.savedState)
end

-- =============================================================================
-- CONSTRUIR ITEMS POR CATEGORÃA
-- =============================================================================
local function isShowcaseMode()
    return shopState.catalog == "jewelry" or (shopState.location and shopState.location.mode == "showcase")
end

local function buildItemsByCategory()
    local cfg = ConfigAccesorios or {}
    local result = {}
    local catalog = shopState.catalog or "accessories"
    Categories = getActiveCategories()

    for _, cat in ipairs(Categories) do
        result[cat.id] = {}
    end

    for _, key in ipairs(cfg.variantOrder or {}) do
        local def = cfg.variants and cfg.variants[key]
        local listed = def and (
            (catalog == "jewelry" and (def.showroom == true or def.shop == true) and getItemCatalog(def) == "jewelry")
            or (catalog ~= "jewelry" and def.shop == true and getItemCatalog(def) == catalog)
        )
        if listed and (not isAccessoryAllowedForPlayer or isAccessoryAllowedForPlayer(localPlayer, def)) then
            local slot = def.slot or ""
            local price = tonumber(def.price) or tonumber(cfg.Shop and cfg.Shop.DefaultPrice) or 0

            for _, cat in ipairs(Categories) do
                if cat.shopCategory then
                    if def.shopCategory == cat.shopCategory then
                        table.insert(result[cat.id], {
                            key = key,
                            label = def.label or key,
                            price = price,
                            slot = slot,
                        })
                        break
                    end
                elseif not def.shopCategory and type(cat.slots) == "table" then
                    for _, catSlot in ipairs(cat.slots) do
                        if slot == catSlot then
                            table.insert(result[cat.id], {
                                key = key,
                                label = def.label or key,
                                price = price,
                                slot = slot,
                            })
                            break
                        end
                    end
                end
            end
        end
    end

    return result
end

local function updateCurrentItems()
    local cat = Categories[shopState.categoryIndex]
    if cat then
        shopState.items = shopState.allItems[cat.id] or {}
        shopState.itemIndex = math.max(1, math.min(shopState.itemIndex, #shopState.items))
    end
end

-- =============================================================================
-- PREVIEW
-- =============================================================================
local function notifySkinRestricted(item)
    local cfg = ConfigAccesorios or {}
    local def = item and item.key and cfg.variants and cfg.variants[tostring(item.key)]
    local msg = getAccessorySkinRestrictedMessage and getAccessorySkinRestrictedMessage(def)
        or (cfg.Text_Shop and cfg.Text_Shop.notify_skin_restricted)
        or "Este accesorio no esta disponible para tu skin actual."
    if InfoboxMessage then
        InfoboxMessage(localPlayer, msg, "error")
    else
        outputChatBox("[Accesorios] " .. msg, 239, 68, 68)
    end
end

local function isShopItemAllowed(item)
    if not item or not item.key then
        return false
    end
    local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants[item.key]
    if not def then
        return false
    end
    return not isAccessoryAllowedForPlayer or isAccessoryAllowedForPlayer(localPlayer, def)
end

local function categoryAutoPreviews()
    local cat = Categories[shopState.categoryIndex]
    return not (cat and cat.shopCategory)
end

local function applyPreview()
    local item = shopState.items[shopState.itemIndex]
    if not item then
        return
    end
    if isShowcaseMode() then
        if AccShopPreview and AccShopPreview.showShowcaseObject then
            AccShopPreview.showShowcaseObject(item.key)
        end
        return
    end
    if not isShopItemAllowed(item) then
        notifySkinRestricted(item)
        return
    end
    if applyAccessoryVariant then
        applyAccessoryVariant(item.key)
    end
end

-- =============================================================================
-- PANEL UI (estilo crp_mesh_shop / tattoo_shop)
-- =============================================================================
local function shopLayout()
    local sw, sh = AccShopUI.screenW, AccShopUI.screenH
    local base = math.max(0.7, math.min(1.35, math.min(sw / 1920, sh / 1080)))
    local chatS = math.max(0.55, math.min(1.55, base))
    local margin = math.max(8, math.floor(28 * chatS + 0.5))
    local chatH = math.floor(320 * chatS + 0.5)
    local top = margin + chatH + 10
    local availH = math.max(220, sh - top - 12)
    local availW = math.max(220, math.min(sw - margin - 24, 460))
    local s = math.min(1, availH / 520, availW / 420)
    local function S(n)
        return math.max(1, math.floor(n * s + 0.5))
    end
    local px, py = margin, top
    return {
        s = s,
        px = px,
        py = py,
        pw = S(420),
        ph = S(520),
        sideX = px + S(12),
        sideW = S(104),
        tabH = S(32),
        tabStep = S(36),
        listTop = py + S(82),
        contentX = px + S(128),
        contentW = S(276),
        rowH = S(52),
        rowPlate = S(48),
        listH = S(376),
        footY = py + S(468),
        cancelX = px + S(14),
        cancelW = S(112),
        buyX = px + S(238),
        buyW = S(168),
        wideX = px + S(14),
        wideW = S(392),
        btnH = S(40),
        closeX = px + S(376),
        closeY = py + S(18),
        closeS = S(28),
    }
end

local function panelX()
    return shopLayout().px
end

local function panelY()
    return shopLayout().py
end

local function panelH()
    return shopLayout().ph
end

local function listTop()
    return shopLayout().listTop
end

local function listHeight()
    return shopLayout().listH
end

local function getCategoryEquippedKey(cat)
    if not cat or type(cat.slots) ~= "table" then
        return nil
    end
    for _, slot in ipairs(cat.slots) do
        local v = getElementData(localPlayer, getSlotDataKey(slot), true)
        if v ~= nil and v ~= false and tostring(v) ~= "" then
            return tostring(v)
        end
    end
    return nil
end

local function isItemActive(item)
    if not item then
        return false
    end
    local cat = Categories[shopState.categoryIndex]
    return getCategoryEquippedKey(cat) == item.key
end

--- ¿El accesorio estaba equipado (y por tanto comprado) cuando abrimos la
--- tienda? Si es así, un clic lo QUITA de forma permanente. Si no, solo
--- estamos previsualizándolo y el clic deshace la prueba.
local function isItemOwned(item)
    if not item or not item.slot then
        return false
    end
    local saved = getSavedSlots()
    return tostring(saved[item.slot] or "") == tostring(item.key)
end

local function itemSubtitle(item)
    if isShowcaseMode() then
        local ts = getShopTexts()
        if shopState.items[shopState.itemIndex] and shopState.items[shopState.itemIndex].key == item.key then
            return ts.showcase_item_active or "en vitrina · A/D girar · rueda zoom"
        end
        return ts.showcase_item_hint or "clic para ver en vitrina"
    end
    local cfg = ConfigAccesorios or {}
    local sym = (cfg.Text_Shop and cfg.Text_Shop.value_symbol) or "$"
    local price = sym .. formatMoneyAmount(item.price or 0)
    if isItemOwned(item) then
        return price .. " · comprado · clic para quitar"
    end
    if isItemActive(item) then
        return price .. " · en prueba · clic para quitar"
    end
    return price .. " · clic para probar"
end

local function selectCategory(index)
    if shopState.categoryIndex == index then
        return
    end
    if not isShowcaseMode() then
        restoreAllSlotsToSaved()
    end
    shopState.categoryIndex = index
    shopState.itemIndex = 1
    shopState.scroll = 0
    updateCurrentItems()
    if not categoryAutoPreviews() then
        return
    end
    setTimer(function()
        if shopState.open then
            applyPreview()
        end
    end, 80, 1)
end

local function selectItem(index)
    shopState.itemIndex = index
    local item = shopState.items[index]
    if not item then
        return
    end
    if isShowcaseMode() then
        applyPreview()
        return
    end
    if isItemActive(item) then
        if isItemOwned(item) then
            --- Accesorio ya comprado: quitarlo definitivamente (persistido).
            if not shopState.buyPending then
                shopState.buyPending = true
                triggerServerEvent("crp_accesorios:serverShopRemove", resourceRoot, item.slot)
            end
        else
            --- Solo era una prueba: deshacerla volviendo al estado guardado.
            local cat = Categories[shopState.categoryIndex]
            if cat and cat.slots then
                for _, slot in ipairs(cat.slots) do
                    restoreSlotToSaved(slot)
                end
            end
        end
        return
    end
    applyPreview()
end

local function renderShopPanel()
    if not shopState.open then
        return
    end

    AccShopPreview.updateCamera()

    local L = shopLayout()
    AccShopUI.scale = L.s
    AccShopUI.loadPlates()
    local px, py = L.px, L.py
    local t = AccShopUI.theme()
    local ts = getShopTexts()

    AccShopUI.panel(px, py, L.pw, L.ph, 250)

    local title = ts.panel_title or "Tienda de accesorios"
    local sym = ts.value_symbol or "$"
    local subtitle
    if isShowcaseMode() then
        subtitle = ts.showcase_subtitle or "Clic en una pieza para verla de cerca"
    else
        subtitle = "Disponible  " .. sym .. formatMoneyAmount(getClientWalletTotal())
    end

    dxDrawText(title, px + L.s * 22, py + L.s * 16, px + L.pw - L.closeS - 16, py + L.s * 42, AccShopUI.rgba(t.text, 255), 1, AccShopUI.font("title"), "left", "center", true, false, true)
    dxDrawText(subtitle, px + L.s * 22, py + L.s * 40, px + L.pw - 20, py + L.s * 68, AccShopUI.rgba(t.textDim, 255), 1, AccShopUI.font("small"), "left", "center", true, false, true)

    AccShopUI.chip(L.closeX, L.closeY, L.closeS, L.closeS, "X", AccShopUI.isMouseIn(L.closeX, L.closeY, L.closeS, L.closeS))

    for i, cat in ipairs(Categories) do
        local ty = L.listTop + (i - 1) * L.tabStep
        if ty + L.tabH <= L.footY - 6 then
            AccShopUI.tab(L.sideX, ty, L.sideW, L.tabH, cat.label, shopState.categoryIndex == i, AccShopUI.isMouseIn(L.sideX, ty, L.sideW, L.tabH))
        end
    end

    local items = shopState.items
    local maxVisible = math.max(1, math.floor(L.listH / L.rowH))
    local startIdx = math.max(1, math.min(shopState.scroll + 1, math.max(1, #items - maxVisible + 1)))

    for row = 0, maxVisible - 1 do
        local idx = startIdx + row
        local item = items[idx]
        if not item then
            break
        end
        local ry = L.listTop + row * L.rowH
        local active
        if isShowcaseMode() then
            active = shopState.itemIndex == idx
        else
            active = isItemActive(item)
        end
        local selected = active or shopState.itemIndex == idx
        local hovered = AccShopUI.isMouseIn(L.contentX, ry, L.contentW, L.rowPlate)
        AccShopUI.itemRow(L.contentX, ry, L.contentW, L.rowPlate, item.label, itemSubtitle(item), selected, hovered, 8)
    end

    if #items == 0 then
        dxDrawText(
            "Sin articulos en esta categoria.",
            L.contentX, L.listTop + 24, L.contentX + L.contentW, L.listTop + 70,
            AccShopUI.rgba(t.textDim, 255), 1, AccShopUI.font("body"), "center", "top", true, false, true
        )
    end

    if isShowcaseMode() then
        AccShopUI.button(L.wideX, L.footY, L.wideW, L.btnH, "Cerrar", "primary", AccShopUI.isMouseIn(L.wideX, L.footY, L.wideW, L.btnH), true)
    else
        AccShopUI.button(L.cancelX, L.footY, L.cancelW, L.btnH, "Cancelar", "ghost", AccShopUI.isMouseIn(L.cancelX, L.footY, L.cancelW, L.btnH))
        local buyLabel = shopState.buyPending and "..." or "Comprar"
        AccShopUI.button(L.buyX, L.footY, L.buyW, L.btnH, buyLabel, "primary", AccShopUI.isMouseIn(L.buyX, L.footY, L.buyW, L.btnH) and not shopState.buyPending)
    end

    AccShopPreview.drawHints(px, L.pw)
end

addEventHandler("onClientRender", root, function()
    renderShopPanel()
end)

addEventHandler("onClientClick", root, function(button, state, mx, my)
    if not shopState.open or button ~= "left" then
        return
    end

    local L = shopLayout()
    local px, py = L.px, L.py

    if state == "down" and AccShopPreview.isOnViewport(px, L.pw) then
        AccShopPreview.dragging = true
        AccShopPreview.lastCursor = nil
        return
    end
    if state == "up" then
        AccShopPreview.dragging = false
        AccShopPreview.lastCursor = nil
        return
    end
    if state ~= "down" then
        return
    end

    if AccShopUI.isMouseIn(L.closeX, L.closeY, L.closeS, L.closeS) then
        closeShop(not isShowcaseMode())
        return
    end

    if isShowcaseMode() then
        if AccShopUI.isMouseIn(L.wideX, L.footY, L.wideW, L.btnH) then
            closeShop(false)
            return
        end
    else
        if AccShopUI.isMouseIn(L.cancelX, L.footY, L.cancelW, L.btnH) then
            closeShop(true)
            return
        end
        if AccShopUI.isMouseIn(L.buyX, L.footY, L.buyW, L.btnH) and not shopState.buyPending then
            local buyItem = shopState.items[shopState.itemIndex]
            if buyItem then
                if not isShopItemAllowed(buyItem) then
                    notifySkinRestricted(buyItem)
                    return
                end
                shopState.buyPending = true
                triggerServerEvent("crp_accesorios:serverShopBuy", resourceRoot, buyItem.key)
            end
            return
        end
    end

    for i, _ in ipairs(Categories) do
        local ty = L.listTop + (i - 1) * L.tabStep
        if AccShopUI.isMouseIn(L.sideX, ty, L.sideW, L.tabH) then
            selectCategory(i)
            return
        end
    end

    local items = shopState.items
    local maxVisible = math.max(1, math.floor(L.listH / L.rowH))
    local startIdx = math.max(1, math.min(shopState.scroll + 1, math.max(1, #items - maxVisible + 1)))

    for row = 0, maxVisible - 1 do
        local idx = startIdx + row
        local item = items[idx]
        if not item then
            break
        end
        local ry = L.listTop + row * L.rowH
        if AccShopUI.isMouseIn(L.contentX, ry, L.contentW, L.rowPlate) then
            selectItem(idx)
            return
        end
    end
end)

addEventHandler("onClientCursorMove", root, function()
    if not shopState.open then
        return
    end
    AccShopPreview.onCursorMove()
end)

addEventHandler("onClientKey", root, function(key, press)
    if not shopState.open or not press then
        return
    end

    if key == "mouse_wheel_up" or key == "mouse_wheel_down" then
        local delta = key == "mouse_wheel_up" and -1 or 1
        local L = shopLayout()
        if AccShopPreview.isOnViewport(L.px, L.pw) then
            AccShopPreview.onWheel(delta, L.px, L.pw)
        elseif AccShopUI.isMouseIn(L.contentX, L.listTop, L.contentW, L.listH) then
            local items = shopState.items
            local maxVisible = math.max(1, math.floor(L.listH / L.rowH))
            local maxScroll = math.max(0, #items - maxVisible)
            shopState.scroll = math.max(0, math.min(maxScroll, shopState.scroll + delta))
        end
        return
    end

    if key == "q" or key == "a" or key == "arrow_l" then
        AccShopPreview.rotateByKey(-ORBIT_KEY_STEP)
    elseif key == "d" or key == "arrow_r" then
        AccShopPreview.rotateByKey(ORBIT_KEY_STEP)
    elseif key == "e" and not AccShopUI.isMouseIn(panelX(), panelY(), shopLayout().pw, panelH()) then
        AccShopPreview.rotateByKey(ORBIT_KEY_STEP)
    elseif key == "escape" then
        closeShop(not isShowcaseMode())
    end
end)

-- =============================================================================
-- ABRIR/CERRAR
-- =============================================================================
local function openShop()
    if shopState.open then return end

    local loc = nearShopLoc
    shopState.location = loc
    shopState.catalog = tostring((loc and loc.catalog) or "accessories"):lower()
    if shopState.catalog == "joyeria" then
        shopState.catalog = "jewelry"
    end
    Categories = getActiveCategories()
    applyShopThemeForCatalog()

    local showcase = isShowcaseMode()
    if AccShopPreview then
        if AccShopPreview.setMode then
            AccShopPreview.setMode(showcase and "showcase" or "player")
        end
        if AccShopPreview.setLocationCamera then
            AccShopPreview.setLocationCamera((not showcase) and loc and loc.previewCamera or nil)
        end
    end

    hideAccShopMarkerHint()
    if isCCoreRunning() then
        triggerEvent("c_core:setTextKeyPressed", localPlayer)
    end

    shopState.allItems = buildItemsByCategory()
    shopState.categoryIndex = 1
    shopState.itemIndex = 1
    shopState.scroll = 0
    updateCurrentItems()

    shopState.savedState = showcase and nil or snapshotState()
    shopState.open = true
    shopState.buyPending = false
    AccShopUI.loadFonts()

    showCursor(true)
    guiSetInputMode("no_binds_when_editing")
    unbindKey(shopBindKey, "down", onShopKey)
    AccShopPreview.start()

    if categoryAutoPreviews() then
        applyPreview()
    end
end

function closeShop(restore)
    if not shopState.open then return end

    local wasShowcase = isShowcaseMode()
    shopState.open = false
    shopState.buyPending = false
    showCursor(false)
    guiSetInputMode("allow_binds")
    AccShopPreview.stop()
    if AccShopPreview and AccShopPreview.setLocationCamera then
        AccShopPreview.setLocationCamera(nil)
    end
    if AccShopPreview and AccShopPreview.setMode then
        AccShopPreview.setMode("player")
    end
    AccShopUI.setThemeOverride(nil)
    shopState.location = nil
    shopState.catalog = "accessories"

    if restore and not wasShowcase and shopState.savedState then
        triggerServerEvent("crp_accesorios:serverShopRestore", resourceRoot, shopState.savedState)
    end
    shopState.savedState = nil

    if nearShopMarker then
        bindKey(shopBindKey, "down", onShopKey)
        showAccShopMarkerHint()
    end
end

-- =============================================================================
-- EVENTOS DEL SERVIDOR
-- =============================================================================
addEvent("crp_accesorios:shopBuyResult", true)
addEventHandler("crp_accesorios:shopBuyResult", root, function(success, reason, variantKey)
    shopState.buyPending = false
    local cfg = ConfigAccesorios or {}
    local ts = getShopTexts()
    if success then
        shopState.savedState = snapshotState()
        local msg = ts.notify_buy or "Compra realizada."
        if InfoboxMessage then
            InfoboxMessage(localPlayer, msg, "success")
        else
            outputChatBox("[Accesorios] " .. msg, 34, 197, 94)
        end
    else
        local msg
        if reason == "skin" then
            local def = variantKey and cfg.variants and cfg.variants[tostring(variantKey)]
            msg = getAccessorySkinRestrictedMessage and getAccessorySkinRestrictedMessage(def)
                or ts.notify_skin_restricted
                or "Este accesorio no esta disponible para tu skin actual."
        else
            msg = ts.notify_money or "No tienes suficiente dinero."
        end
        if InfoboxMessage then
            InfoboxMessage(localPlayer, msg, "error")
        else
            outputChatBox("[Accesorios] " .. msg, 239, 68, 68)
        end
    end
end)

addEvent("crp_accesorios:shopRemoveResult", true)
addEventHandler("crp_accesorios:shopRemoveResult", root, function(success)
    shopState.buyPending = false
    if not success then
        return
    end
    local ts = getShopTexts()
    shopState.savedState = snapshotState()
    local msg = ts.notify_remove or "Te has quitado el accesorio."
    if InfoboxMessage then
        InfoboxMessage(localPlayer, msg, "success")
    else
        outputChatBox("[Accesorios] " .. msg, 34, 197, 94)
    end
end)

-- =============================================================================
-- MARCADORES Y TECLA
-- =============================================================================
local shopBindKey = "E"

local function onShopKey()
    if not nearShopMarker then return end
    if shopState.open then
        closeShop(not isShowcaseMode())
    else
        openShop()
    end
end

--- Usar `exports.dx_world_markers:attachWorldIcon` con reintentos si el recurso aÃºn no estÃ¡ listo.
local accShopWorldAttached = {}

local function dxWorldMarkersResource()
    local r = getResourceFromName("dx_world_markers")
    if r and getResourceState(r) == "running" then
        return r
    end
    return nil
end

local function buildAccShopWorldMarkerOpts(loc)
    local cfg = ConfigAccesorios or {}
    local shop = cfg.Shop or {}
    local catalog = tostring((loc and loc.catalog) or "accessories"):lower()
    local wm = (loc and loc.WorldMarkers) or shop.WorldMarkers
    local ts = cfg.Text_Shop or {}
    local label = (wm and wm.Label) or (loc and loc.label) or ts.world_marker_label or "Accesorios"
    if catalog == "jewelry" then
        local j = shop.Text_Jewelry or {}
        label = (wm and wm.Label) or (loc and loc.label) or j.world_marker_label or "Joyería"
    end
    local lc = (wm and wm.labelColor) or { 255, 255, 255, 245 }
    local aura = (wm and wm.auraRGB) or { 255, 26, 26 }
    if catalog == "jewelry" and not (wm and wm.auraRGB) then
        aura = { 212, 175, 106 }
    end
    return {
        label = tostring(label),
        labelScale = tonumber(wm and wm.labelScale) or 1.05,
        labelColor = lc,
        auraRGB = aura,
        maxDrawDist = tonumber(wm and wm.maxDrawDist) or 38,
        floorAuraDist = tonumber(wm and wm.floorAuraDist) or 26,
        zOffset = tonumber(wm and wm.zOffset) or 1.35,
        bounce = wm and tonumber(wm.bounce) or 0.18,
        showFloorAura = wm == nil or wm.showFloorAura ~= false,
    }
end

local function attachAccShopWorldMarker(marker, retriesLeft)
    if not isElement(marker) or getElementType(marker) ~= "marker" then
        return
    end
    if not markerLookup[marker] then
        return
    end
    if accShopWorldAttached[marker] then
        return
    end

    local loc = markerLookup[marker]
    local wm = (loc and loc.WorldMarkers) or ((ConfigAccesorios or {}).Shop or {}).WorldMarkers
    if wm and wm.Enabled == false then
        return
    end

    local dxRes = dxWorldMarkersResource()
    if not dxRes then
        retriesLeft = retriesLeft or 8
        if retriesLeft > 0 then
            setTimer(attachAccShopWorldMarker, 500, 1, marker, retriesLeft - 1)
        else
            outputDebugString("[crp_accesorios] dx_world_markers no está running.", 1)
        end
        return
    end

    local dxw = exports.dx_world_markers
    if not dxw or not dxw.attachWorldIcon then
        retriesLeft = retriesLeft or 8
        if retriesLeft > 0 then
            setTimer(attachAccShopWorldMarker, 500, 1, marker, retriesLeft - 1)
        end
        return
    end

    local ok = dxw:attachWorldIcon(marker, buildAccShopWorldMarkerOpts(loc))
    if ok then
        accShopWorldAttached[marker] = true
    else
        retriesLeft = retriesLeft or 3
        if retriesLeft > 0 then
            setTimer(attachAccShopWorldMarker, 500, 1, marker, retriesLeft - 1)
        else
            outputDebugString("[crp_accesorios] attachWorldIcon devolvió false.", 2)
        end
    end
end

local function detachAccShopWorldMarker(marker)
    if marker == nil then
        return
    end
    local dxw = exports.dx_world_markers
    if dxw and dxw.detachWorldIcon then
        dxw:detachWorldIcon(marker)
    end
    accShopWorldAttached[marker] = nil
end

local function attachAllAccShopWorldMarkers()
    for _, marker in ipairs(markers) do
        if isElement(marker) and markerLookup[marker] then
            accShopWorldAttached[marker] = nil
            attachAccShopWorldMarker(marker)
        end
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    AccShopUI.loadFonts()
    AccShopBUI.applyMenuColorFromConfig()
    
    local cfg = ConfigAccesorios or {}
    local shop = cfg.Shop or {}
    
    for _, loc in ipairs(shop.Locations or {}) do
        if loc.x and loc.y and loc.z then
            local r, g, b, a = 0, 0, 0, 0
            if type(loc.color) == "table" then
                r, g, b, a = loc.color[1] or 0, loc.color[2] or 0, loc.color[3] or 0, loc.color[4] or 0
            end
            local mk = createMarker(loc.x, loc.y, loc.z, "cylinder", loc.radius or 2, r, g, b, a)
            if mk then
                setElementDimension(mk, loc.dimension or 0)
                setElementInterior(mk, loc.interior or 0)
                markerLookup[mk] = loc
                markers[#markers + 1] = mk
                attachAccShopWorldMarker(mk)
            end
        end
    end
    
    shopBindKey = tostring(shop.InteractionKey or "E")
    bindKey(shopBindKey, "down", onShopKey)

    setTimer(attachAllAccShopWorldMarkers, 400, 1)
end)

addEventHandler("onClientResourceStart", root, function(startedRes)
    if getResourceName(startedRes) == "dx_world_markers" then
        setTimer(attachAllAccShopWorldMarkers, 200, 1)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    unbindKey(shopBindKey, "down", onShopKey)
    
    if accBindE.pendingRemove and isTimer(accBindE.pendingRemove) then
        killTimer(accBindE.pendingRemove)
        accBindE.pendingRemove = nil
    end
    if accBindE.renderHandler then
        removeEventHandler("onClientRender", root, drawAccShopBindEBar)
        accBindE.renderHandler = false
    end
    
    for _, m in ipairs(markers) do
        if isElement(m) then
            detachAccShopWorldMarker(m)
            destroyElement(m)
        end
    end
    markers = {}
    markerLookup = {}
    accShopWorldAttached = {}
    
    if shopState.open then closeShop(true) end
    
    AccShopBUI.destroy()
end)

addEventHandler("onClientMarkerHit", root, function(element, matchingDimension)
    if element ~= localPlayer or not matchingDimension or not markerLookup[source] then return end
    nearShopMarker = true
    nearShopLoc = markerLookup[source]
    if not shopState.open then
        showAccShopMarkerHint()
    end
end)

addEventHandler("onClientMarkerLeave", root, function(element)
    if element ~= localPlayer or not markerLookup[source] then return end
    hideAccShopMarkerHint()
    nearShopMarker = false
    nearShopLoc = nil
    if shopState.open then closeShop(false) end
end)

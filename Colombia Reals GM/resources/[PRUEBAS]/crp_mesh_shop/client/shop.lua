--[[ Panel principal de tienda mesh ]]

local shop = {
    open = false,
    mode = "shop",
    category = 1,
    scroll = 0,
    gender = "male",
    saving = false,
    pricePerSlot = 400000,
    firstSetup = false,
    owned = {},
    ownedCount = 0,
    wardrobeCache = nil,
    wardrobeCacheN = -1,
}

local CARD_COLS = 2

local lastClickAt = 0
local itemsCacheCat, itemsCacheRef

local function stepperGeometry(L, ry)
    local sx0 = L.contentX + L.contentW - L.stepperW - L.stepperPad
    local cy = ry + math.floor((L.rowH - L.arrow) / 2)
    local valX = sx0 + L.arrow + L.chipGap
    return cy, sx0, valX, valX + L.chipVal + L.chipGap
end

local function meshExports()
    local res = getResourceFromName("crp_mesh_character")
    if res and getResourceState(res) == "running" then
        return exports.crp_mesh_character
    end
    return nil
end

local function isCreateMode()
    return shop.mode == "create"
end

local function getCategories()
    return MeshShopCatalog.getCategories(shop.gender)
end

local function getCategoryId()
    local cats = getCategories()
    local cat = cats[shop.category]
    return cat and cat.id or "torso"
end

local function isWardrobe()
    return getCategoryId() == "wardrobe"
end

local function countOwned()
    local n = 0
    for _, flag in pairs(shop.owned) do
        if flag then n = n + 1 end
    end
    return n
end

local function getItems()
    local cat = getCategoryId()
    if cat == "wardrobe" then
        local n = countOwned()
        if shop.wardrobeCache and shop.wardrobeCacheN == n then
            return shop.wardrobeCache
        end
        shop.wardrobeCache = MeshShopCatalog.getItems(cat, shop.gender, shop.owned)
        shop.wardrobeCacheN = n
        return shop.wardrobeCache
    end
    if itemsCacheCat == cat and itemsCacheRef then
        return itemsCacheRef
    end
    itemsCacheCat = cat
    itemsCacheRef = MeshShopCatalog.getItems(cat, shop.gender, shop.owned)
    return itemsCacheRef
end

local function invalidateLists()
    shop.wardrobeCache = nil
    shop.wardrobeCacheN = -1
    itemsCacheCat, itemsCacheRef = nil, nil
end

local function playClick()
    local now = getTickCount()
    if now - lastClickAt < 35 then
        return
    end
    lastClickAt = now
    playSound("sounds/click.mp3")
end

local function getLocalAppearance()
    if not localPlayer or not isElement(localPlayer) then
        return {}
    end
    local raw = getElementData(localPlayer, "crp_mesh_appearance")
    if type(raw) == "table" then
        return raw
    end
    if type(raw) == "string" and raw ~= "" then
        local ok, data = pcall(fromJSON, raw)
        if ok and type(data) == "table" then
            return data
        end
    end
    return {}
end

local function formatMoney(n)
    n = math.floor(tonumber(n) or 0)
    local s = tostring(n)
    while true do
        local k
        s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then break end
    end
    return "$" .. s
end

local function isOwnedTex(model, tex)
    tex = tonumber(tex) or 0
    if tex <= 0 or not model then
        return false
    end
    return shop.owned[MeshShopCatalog.itemKey(model, tex)] == true
end

local function isAllowed(gender, model, tex)
    local exp = meshExports()
    if exp and exp.isMeshClothingAllowed then
        local ok = exp.isMeshClothingAllowed(gender, model, tex)
        if ok == false then
            return false
        end
    end
    if MeshShopCatalog.requiresVip1(model, tex) then
        return getElementData(localPlayer, "vip_tier1") == true
            or getElementData(localPlayer, "vip_colocado") == true
    end
    return true
end

local function getEquippedTex(item)
    if item.action == "face" then
        local app = getLocalAppearance()
        local face = type(app.face) == "table" and app.face or {}
        return tonumber(face[item.key]) or 0
    end
    if item.action ~= "slot" or not item.model or item.model == "0" then
        return 0
    end
    local app = getLocalAppearance()
    local slot = app[item.slot]
    if type(slot) ~= "table" then
        return 0
    end
    if tostring(slot.model or "0") ~= tostring(item.model) then
        return 0
    end
    return tonumber(slot.tex) or 0
end

local function isActive(item)
    if item.ownedOnly then
        return getEquippedTex(item) == (tonumber(item.tex) or 0)
    end
    return getEquippedTex(item) > 0
end

local function getVariantList(item)
    if type(item.texList) == "table" and #item.texList > 0 then
        return item.texList
    end
    if item.ownedOnly then
        return { tonumber(item.tex) or 1 }
    end
    local minTex, maxTex = MeshShopCatalog.getTexRange(item)
    local list = {}
    for i = minTex, maxTex do
        if isAllowed(shop.gender, item.model, i) then
            list[#list + 1] = i
        end
    end
    return list
end

local function variantIndex(item, tex)
    for i, v in ipairs(getVariantList(item)) do
        if v == tex then
            return i
        end
    end
    return 0
end

local function itemSubtitle(item)
    if item.action == "slot" and item.model and item.model ~= "0" then
        local variants = getVariantList(item)
        local count = #variants
        local tex = getEquippedTex(item)
        local priceTex = tex
        if priceTex <= 0 then
            priceTex = MeshShopCatalog.getTexRange(item)
        end
        local price = MeshShopCatalog.getPrice(shop.gender, item.model, priceTex)
        if item.ownedOnly then
            if isActive(item) then
                return "Equipada · gratis"
            end
            return "En armario · clic para poner"
        end
        if isActive(item) then
            local idx = variantIndex(item, tex)
            if isOwnedTex(item.model, tex) then
                return string.format("Equipada %d/%d · en armario", idx > 0 and idx or 1, count)
            end
            return string.format("Vista %d/%d · %s al guardar", idx > 0 and idx or 1, count, formatMoney(price))
        end
        local tag = item.nuevo and "NUEVO · " or ""
        return string.format("%s%s · %d estilo(s)", tag, formatMoney(price), count)
    end
    if item.action == "face" then
        local maxTex = tonumber(item.texMax) or 0
        if maxTex > 0 then
            local cur = getEquippedTex(item)
            if cur > 0 then
                return string.format("Estilo %d/%d · clic para quitar", cur, maxTex)
            end
            return string.format("Sin maquillaje · %d estilos", maxTex)
        end
        return ("%s = %s"):format(item.key or "face", tostring(item.value))
    end
    return ""
end

local function firstAllowedTex(item)
    for _, tex in ipairs(getVariantList(item)) do
        if isAllowed(shop.gender, item.model, tex) then
            return tex
        end
    end
    return nil
end

local function sendApply(payload)
    triggerServerEvent("crp_mesh_shop:apply", localPlayer, payload)
end

local function applyItem(item, texOverride)
    if item.action == "noop" then return end
    if item.action == "skintone" then
        sendApply({ type = "skintone", value = item.value })
        return
    end
    if item.action == "face" then
        local value = texOverride
        if value == nil then
            value = item.value
        end
        sendApply({ type = "face", key = item.key, value = tonumber(value) or 0 })
        return
    end
    if item.action == "slot" then
        local tex = texOverride
        if tex == nil then
            tex = firstAllowedTex(item) or tonumber(item.tex) or 1
        end
        if tex > 0 and not isAllowed(shop.gender, item.model, tex) then
            outputChatBox("[Tienda] Esa prenda es exclusiva VIP 1.", 255, 120, 80)
            return
        end
        sendApply({ type = "slot", slot = item.slot, model = item.model, tex = tex })
        return
    end
end

local function toggleItem(item)
    if item.action == "face" and tonumber(item.texMax) and tonumber(item.texMax) > 0 then
        if isActive(item) then
            applyItem(item, 0)
        else
            applyItem(item, 1)
        end
        return
    end
    if item.action ~= "slot" then
        applyItem(item)
        return
    end
    if item.ownedOnly then
        applyItem(item, tonumber(item.tex) or 1)
        return
    end
    if isActive(item) then
        applyItem(item, 0)
    else
        applyItem(item, firstAllowedTex(item))
    end
end

local function cycleTex(item, delta)
    local list = getVariantList(item)
    if #list == 0 then
        return
    end
    local total = #list + 1
    local cur = getEquippedTex(item)
    local pos = (cur <= 0) and 1 or (variantIndex(item, cur) + 1)
    pos = pos + delta
    if pos < 1 then pos = total end
    if pos > total then pos = 1 end
    local attempts = 0
    while attempts < total do
        local tex = (pos == 1) and 0 or list[pos - 1]
        if tex == 0 or item.action == "face" or isAllowed(shop.gender, item.model, tex) then
            applyItem(item, tex)
            return
        end
        pos = pos + delta
        if pos < 1 then pos = total end
        if pos > total then pos = 1 end
        attempts = attempts + 1
    end
end

local function hasStepper(item)
    if item.ownedOnly then
        return false
    end
    if item.action == "face" then
        return (tonumber(item.texMax) or 0) > 0
    end
    return item.action == "slot" and item.model and item.model ~= "0"
end

local function wardrobeMaxVisible(L)
    return math.max(1, math.floor(L.listH / L.cardStep)) * CARD_COLS
end

local function wardrobeStart(items, maxVisible)
    local startIdx = math.max(1, math.min(shop.scroll + 1, math.max(1, #items - maxVisible + 1)))
    return startIdx - ((startIdx - 1) % CARD_COLS)
end

local function cardRect(L, n)
    local col = n % CARD_COLS
    local row = math.floor(n / CARD_COLS)
    return L.contentX + col * (L.cardW + L.cardGap), L.listTop + row * L.cardStep
end

local function listMaxVisible(L)
    return math.max(1, math.floor(L.listH / L.rowStep))
end

local function render()
    if not shop.open then return end
    ShopPreview.updateCamera()

    local L = ShopUI.layout()
    local px, py = L.px, L.py
    local t = MeshShopConfig.theme

    dxDrawRectangle(0, 0, ShopUI.screenW, ShopUI.screenH, tocolor(0, 0, 0, 140), true)
    if not isCreateMode() then
        ShopUI.patchNotes(L.notesX, py)
    end
    ShopUI.panel(px, py, L.pw, L.ph)

    local title = isCreateMode() and "Crear personaje" or "Tienda de ropa"
    local ownedN = countOwned()
    local subtitle = isCreateMode()
        and "Configura rostro y ropa · primer guardado gratis"
        or ("Armario " .. ownedN .. " prendas · re-equipar es gratis")

    local S = ShopUI.S
    dxDrawText(title, px + S(22), py + S(16), L.closeX - S(8), py + S(42), ShopUI.rgba(t.text, 255), 1, ShopUI.font("title"), "left", "center", true, false, true)
    dxDrawText(subtitle, px + S(22), py + S(40), px + L.pw - S(20), py + S(68), ShopUI.rgba(t.textDim, 255), 1, ShopUI.font("small"), "left", "center", true, false, true)

    ShopUI.close(L.closeX, L.closeY, ShopUI.isMouseIn(L.closeX, L.closeY, L.closeS, L.closeS))

    local cats = getCategories()
    for i, cat in ipairs(cats) do
        local ty = L.listTop + (i - 1) * L.tabStep
        if ty + L.tabH <= L.footY - 6 then
            ShopUI.tab(L.sideX, ty, L.tabW, L.tabH, cat.label, shop.category == i, ShopUI.isMouseIn(L.sideX, ty, L.tabW, L.tabH))
        end
    end

    local items = getItems()

    if isWardrobe() then
        local maxVisible = wardrobeMaxVisible(L)
        local startIdx = wardrobeStart(items, maxVisible)
        for n = 0, maxVisible - 1 do
            local item = items[startIdx + n]
            if not item then break end
            local cx, cy = cardRect(L, n)
            local active = isActive(item)
            local hovered = ShopUI.isMouseIn(cx, cy, L.cardW, L.cardH)
            local sub = active and "Puesta ahora" or "Clic para vestir"
            ShopUI.wardrobeCard(cx, cy, L.cardW, L.cardH, item.label, sub, nil, active, hovered, true)
        end
    else
        local maxVisible = listMaxVisible(L)
        local startIdx = math.max(1, math.min(shop.scroll + 1, math.max(1, #items - maxVisible + 1)))
        for row = 0, maxVisible - 1 do
            local item = items[startIdx + row]
            if not item then break end
            local ry = L.listTop + row * L.rowStep
            local active = isActive(item)
            local hovered = ShopUI.isMouseIn(L.contentX, ry, L.contentW, L.rowH)
            local stepper = hasStepper(item)
            local reserve = stepper and (L.stepperW + L.stepperPad + S(6)) or 0
            ShopUI.itemRow(L.contentX, ry, L.contentW, L.rowH, item.label, itemSubtitle(item), active, hovered, reserve)
            if stepper then
                local cy, leftX, valX, rightX = stepperGeometry(L, ry)
                ShopUI.arrow(leftX, cy, "<", ShopUI.isMouseIn(leftX, cy, L.arrow, L.arrow))
                ShopUI.valueChip(valX, cy, tostring(getEquippedTex(item)))
                ShopUI.arrow(rightX, cy, ">", ShopUI.isMouseIn(rightX, cy, L.arrow, L.arrow))
            end
        end
    end

    if #items == 0 then
        local empty = isWardrobe()
            and "Tu armario está vacío.\nCompra una prenda y queda guardada para siempre."
            or "Sin artículos en esta categoría."
        dxDrawText(empty, L.contentX, L.listTop + S(50), L.contentX + L.contentW, L.listTop + S(140), ShopUI.rgba(t.muted, 255), 1, ShopUI.font("body"), "center", "top", true, true, true)
    end

    ShopUI.button(L.cancelX, L.footY, L.cancelW, L.btnH, "Cancelar", "ghost", ShopUI.isMouseIn(L.cancelX, L.footY, L.cancelW, L.btnH))
    local saveLabel = shop.saving and "Guardando..." or (isCreateMode() and "Guardar gratis" or "Comprar y guardar")
    ShopUI.button(L.buyX, L.footY, L.buyW, L.btnH, saveLabel, "primary", ShopUI.isMouseIn(L.buyX, L.footY, L.buyW, L.btnH) and not shop.saving)
    ShopPreview.drawHints(px)
end

local function onClick(btn, state)
    if not shop.open or btn ~= "left" then return end
    local L = ShopUI.layout()
    local px = L.px

    if state == "down" and ShopPreview.isOnViewport(px) then
        ShopPreview.dragging = true
        ShopPreview.lastCursor = nil
        return
    end
    if state == "up" then
        ShopPreview.dragging = false
        ShopPreview.lastCursor = nil
    end
    if state ~= "down" then return end
    playClick()

    if ShopUI.isMouseIn(L.closeX, L.closeY, L.closeS, L.closeS) then
        closeShop(true)
        return
    end

    if ShopUI.isMouseIn(L.cancelX, L.footY, L.cancelW, L.btnH) then
        closeShop(true)
        return
    end
    if ShopUI.isMouseIn(L.buyX, L.footY, L.buyW, L.btnH) and not shop.saving then
        shop.saving = true
        triggerServerEvent("crp_mesh_shop:save", localPlayer)
        return
    end

    local cats = getCategories()
    for i, cat in ipairs(cats) do
        local ty = L.listTop + (i - 1) * L.tabStep
        if ty + L.tabH <= L.footY - 6 and ShopUI.isMouseIn(L.sideX, ty, L.tabW, L.tabH) then
            shop.category = i
            shop.scroll = 0
            invalidateLists()
            ShopPreview.setTryOnPose(cat.id)
            return
        end
    end

    local items = getItems()

    if isWardrobe() then
        local maxVisible = wardrobeMaxVisible(L)
        local startIdx = wardrobeStart(items, maxVisible)
        for n = 0, maxVisible - 1 do
            local item = items[startIdx + n]
            if not item then break end
            local cx, cy = cardRect(L, n)
            if ShopUI.isMouseIn(cx, cy, L.cardW, L.cardH) then
                toggleItem(item)
                return
            end
        end
        return
    end

    local maxVisible = listMaxVisible(L)
    local startIdx = math.max(1, math.min(shop.scroll + 1, math.max(1, #items - maxVisible + 1)))
    for row = 0, maxVisible - 1 do
        local item = items[startIdx + row]
        if not item then break end
        local ry = L.listTop + row * L.rowStep
        local stepper = hasStepper(item)
        if stepper then
            local cy, leftX, _, rightX = stepperGeometry(L, ry)
            if ShopUI.isMouseIn(leftX, cy, L.arrow, L.arrow) then
                cycleTex(item, -1)
                return
            end
            if ShopUI.isMouseIn(rightX, cy, L.arrow, L.arrow) then
                cycleTex(item, 1)
                return
            end
        end
        local rowW = stepper and (L.contentW - L.stepperW - L.stepperPad - ShopUI.S(6)) or L.contentW
        if ShopUI.isMouseIn(L.contentX, ry, rowW, L.rowH) then
            toggleItem(item)
            return
        end
    end
end

local function onKey(key, press)
    if not shop.open then return end
    local L = ShopUI.layout()
    if key == "mouse_wheel_up" or key == "mouse_wheel_down" then
        local delta = key == "mouse_wheel_up" and -1 or 1
        if ShopUI.isMouseIn(L.contentX, L.listTop, L.contentW, L.listH) then
            local items = getItems()
            local maxVisible = isWardrobe() and wardrobeMaxVisible(L) or listMaxVisible(L)
            local maxScroll = math.max(0, #items - maxVisible)
            local step = isWardrobe() and CARD_COLS or 1
            shop.scroll = math.max(0, math.min(maxScroll, shop.scroll + delta * step))
        else
            ShopPreview.onWheel(delta, L.px)
        end
        return
    end
    if not press then return end
    if key == "escape" then
        closeShop(true)
    elseif key == "q" then
        ShopPreview.extraRot = ShopPreview.extraRot - 6
        ShopPreview.updateCamera()
    elseif key == "e" and not ShopUI.isMouseIn(L.px, L.py, L.pw, L.ph) then
        ShopPreview.extraRot = ShopPreview.extraRot + 6
        ShopPreview.updateCamera()
    end
end

function openShop(opts)
    opts = opts or {}
    if shop.open then return end
    shop.open = true
    shop.mode = opts.mode or "shop"
    shop.category = 1
    shop.scroll = 0
    shop.saving = false
    shop.pricePerSlot = tonumber(opts.pricePerSlot) or MeshShopConfig.getPricePerSlot()
    shop.firstSetup = opts.firstSetup == true
    shop.gender = MeshShopCatalog.getGender()
    shop.owned = {}
    if type(opts.owned) == "table" then
        for _, key in ipairs(opts.owned) do
            shop.owned[tostring(key)] = true
        end
    end
    invalidateLists()
    ShopUI.loadFonts()
    ShopPreview.start()
    ShopPreview.setTryOnPose(getCategoryId())
    showCursor(true)
    addEventHandler("onClientRender", root, render)
    addEventHandler("onClientClick", root, onClick)
    addEventHandler("onClientKey", root, onKey)
    addEventHandler("onClientCursorMove", root, ShopPreview.onCursorMove)
    if isCreateMode() then
        outputChatBox("[Personaje] Configura tu aspecto y pulsa Guardar.", 120, 200, 120)
    end
end

function closeShop(cancel)
    if not shop.open then return end
    shop.open = false
    shop.saving = false
    invalidateLists()
    removeEventHandler("onClientRender", root, render)
    removeEventHandler("onClientClick", root, onClick)
    removeEventHandler("onClientKey", root, onKey)
    removeEventHandler("onClientCursorMove", root, ShopPreview.onCursorMove)
    showCursor(false)
    ShopPreview.stop()
    if cancel then
        triggerServerEvent("crp_mesh_shop:cancel", localPlayer)
    end
end

addEvent("crp_mesh_shop:open", true)
addEventHandler("crp_mesh_shop:open", root, function(opts)
    openShop(type(opts) == "table" and opts or { mode = "shop" })
end)

addEvent("crp_mesh_shop:saveResult", true)
addEventHandler("crp_mesh_shop:saveResult", root, function(ok, ownedKeys, paid)
    shop.saving = false
    if type(ownedKeys) == "table" then
        shop.owned = {}
        for _, key in ipairs(ownedKeys) do
            shop.owned[tostring(key)] = true
        end
        invalidateLists()
    end
    if ok then
        if (tonumber(paid) or 0) > 0 then
            playSound("sounds/buy.mp3")
        end
        closeShop(false)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if shop.open then
        closeShop(true)
    end
end)

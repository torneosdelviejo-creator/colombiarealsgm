--[[ Panel de tienda de tatuajes mesh (modelo por diseño, combinables) ]]

local shop = {
    open = false,
    area = 1,
    scroll = 0,
    areas = {},
    tattoos = {},
    saving = false,
    pricePerCategory = 800,
}

-- Devuelve y del stepper y x de cada chip (flecha, valor, flecha) para una fila
local function stepperGeometry(L, ry)
    local sx0 = L.contentX + L.contentW - L.stepperW - L.stepperPad
    local cy = ry + math.floor((L.rowH - L.arrow) / 2)
    local valX = sx0 + L.arrow + L.chipGap
    return cy, sx0, valX, valX + L.chipVal + L.chipGap
end

local function listMaxVisible(L)
    return math.max(1, math.floor(L.listH / L.rowStep))
end

local function getAreas()
    return shop.areas or {}
end

local function getDesigns()
    local area = getAreas()[shop.area]
    return area and area.designs or {}
end

local function variantIndex(design, variant)
    for i, v in ipairs(design.variants or {}) do
        if v == variant then
            return i
        end
    end
    return 0
end

local function designVariant(design)
    return tonumber(shop.tattoos[design.id]) or 0
end

local function isActive(design)
    return designVariant(design) > 0
end

local function designSubtitle(design)
    local count = #(design.variants or {})
    if isActive(design) then
        local idx = variantIndex(design, designVariant(design))
        return string.format("Variante %d/%d · clic para quitar", idx > 0 and idx or 1, count)
    end
    return string.format("Sin tatuaje · %d diseño(s)", count)
end

local function sendApply(designId, variant)
    triggerServerEvent("crp_mesh_tattoo_shop:apply", localPlayer, {
        design = designId,
        variant = variant,
    })
    if variant and variant > 0 then
        shop.tattoos[designId] = variant
    else
        shop.tattoos[designId] = nil
    end
end

local function toggleDesign(design)
    if isActive(design) then
        sendApply(design.id, 0)
    else
        local first = (design.variants or {})[1]
        if first then
            sendApply(design.id, first)
        end
    end
end

-- Ciclo incluyendo el 0 (= quitar tatuaje): 0, v1, v2, ..., vN
local function cycleVariant(design, delta)
    local list = design.variants or {}
    if #list == 0 then
        return
    end
    local total = #list + 1
    local cur = designVariant(design)
    local pos = (cur <= 0) and 1 or (variantIndex(design, cur) + 1)
    pos = pos + delta
    if pos < 1 then
        pos = total
    end
    if pos > total then
        pos = 1
    end
    local v = (pos == 1) and 0 or list[pos - 1]
    sendApply(design.id, v)
end

local function render()
    if not shop.open then
        return
    end

    TattooPreview.updateCamera()

    local L = TattooUI.layout()
    local S = TattooUI.S
    local px, py = L.px, L.py
    local t = MeshTattooShopConfig.theme

    dxDrawRectangle(0, 0, TattooUI.screenW, TattooUI.screenH, tocolor(0, 0, 0, 140), true)
    TattooUI.panel(px, py, L.pw, L.ph)

    dxDrawText("Estudio de tatuajes", px + S(22), py + S(16), L.closeX - S(8), py + S(42), TattooUI.rgba(t.text, 255), 1, TattooUI.font("title"), "left", "center", true, false, true)
    dxDrawText(
        "$" .. tostring(shop.pricePerCategory) .. " por cada tatuaje cambiado · combínalos",
        px + S(22), py + S(40), px + L.pw - S(20), py + S(68),
        TattooUI.rgba(t.textDim, 255), 1, TattooUI.font("small"), "left", "center", true, false, true
    )

    TattooUI.close(L.closeX, L.closeY, TattooUI.isMouseIn(L.closeX, L.closeY, L.closeS, L.closeS))

    local areas = getAreas()
    for i, area in ipairs(areas) do
        local ty = L.listTop + (i - 1) * L.tabStep
        if ty + L.tabH <= L.footY - 6 then
            TattooUI.tab(L.sideX, ty, L.tabW, L.tabH, area.label, shop.area == i, TattooUI.isMouseIn(L.sideX, ty, L.tabW, L.tabH))
        end
    end

    local designs = getDesigns()
    local maxVisible = listMaxVisible(L)
    local startIdx = math.max(1, math.min(shop.scroll + 1, math.max(1, #designs - maxVisible + 1)))

    for row = 0, maxVisible - 1 do
        local design = designs[startIdx + row]
        if not design then
            break
        end
        local ry = L.listTop + row * L.rowStep
        local active = isActive(design)
        local hovered = TattooUI.isMouseIn(L.contentX, ry, L.contentW, L.rowH)
        local hasStepper = #(design.variants or {}) > 0
        local reserve = hasStepper and (L.stepperW + L.stepperPad + S(6)) or 0
        TattooUI.itemRow(L.contentX, ry, L.contentW, L.rowH, design.label, designSubtitle(design), active, hovered, reserve)

        if hasStepper then
            local cy, leftX, valX, rightX = stepperGeometry(L, ry)
            TattooUI.arrow(leftX, cy, "<", TattooUI.isMouseIn(leftX, cy, L.arrow, L.arrow))
            TattooUI.valueChip(valX, cy, tostring(designVariant(design)))
            TattooUI.arrow(rightX, cy, ">", TattooUI.isMouseIn(rightX, cy, L.arrow, L.arrow))
        end
    end

    if #designs == 0 then
        dxDrawText(
            "Sin diseños en esta zona para tu personaje.",
            L.contentX, L.listTop + S(40), L.contentX + L.contentW, L.listTop + S(80),
            TattooUI.rgba(t.muted, 255), 1, TattooUI.font("body"), "center", "top", true, false, true
        )
    end

    TattooUI.button(L.cancelX, L.footY, L.cancelW, L.btnH, "Cancelar", "ghost", TattooUI.isMouseIn(L.cancelX, L.footY, L.cancelW, L.btnH))
    local saveLabel = shop.saving and "Guardando..." or "Comprar y guardar"
    TattooUI.button(L.buyX, L.footY, L.buyW, L.btnH, saveLabel, "primary", TattooUI.isMouseIn(L.buyX, L.footY, L.buyW, L.btnH) and not shop.saving)

    TattooPreview.drawHints(px)
end

local function onClick(btn, state)
    if not shop.open or btn ~= "left" then
        return
    end

    local L = TattooUI.layout()
    local px = L.px

    if state == "down" and TattooPreview.isOnViewport(px) then
        TattooPreview.dragging = true
        TattooPreview.lastCursor = nil
        return
    end
    if state == "up" then
        TattooPreview.dragging = false
        TattooPreview.lastCursor = nil
    end
    if state ~= "down" then
        return
    end

    if TattooUI.isMouseIn(L.closeX, L.closeY, L.closeS, L.closeS) then
        closeTattooShop(true)
        return
    end

    if TattooUI.isMouseIn(L.cancelX, L.footY, L.cancelW, L.btnH) then
        closeTattooShop(true)
        return
    end
    if TattooUI.isMouseIn(L.buyX, L.footY, L.buyW, L.btnH) and not shop.saving then
        shop.saving = true
        triggerServerEvent("crp_mesh_tattoo_shop:save", localPlayer)
        return
    end

    local areas = getAreas()
    for i in ipairs(areas) do
        local ty = L.listTop + (i - 1) * L.tabStep
        if ty + L.tabH <= L.footY - 6 and TattooUI.isMouseIn(L.sideX, ty, L.tabW, L.tabH) then
            shop.area = i
            shop.scroll = 0
            return
        end
    end

    local designs = getDesigns()
    local maxVisible = listMaxVisible(L)
    local startIdx = math.max(1, math.min(shop.scroll + 1, math.max(1, #designs - maxVisible + 1)))

    for row = 0, maxVisible - 1 do
        local design = designs[startIdx + row]
        if not design then
            break
        end
        local ry = L.listTop + row * L.rowStep
        local hasStepper = #(design.variants or {}) > 0

        if hasStepper then
            local cy, leftX, _, rightX = stepperGeometry(L, ry)
            if TattooUI.isMouseIn(leftX, cy, L.arrow, L.arrow) then
                cycleVariant(design, -1)
                return
            end
            if TattooUI.isMouseIn(rightX, cy, L.arrow, L.arrow) then
                cycleVariant(design, 1)
                return
            end
        end

        local rowW = hasStepper and (L.contentW - L.stepperW - L.stepperPad - TattooUI.S(6)) or L.contentW
        if TattooUI.isMouseIn(L.contentX, ry, rowW, L.rowH) then
            toggleDesign(design)
            return
        end
    end
end

local function onKey(key, press)
    if not shop.open then
        return
    end

    local L = TattooUI.layout()
    if key == "mouse_wheel_up" or key == "mouse_wheel_down" then
        local delta = key == "mouse_wheel_up" and -1 or 1
        if TattooUI.isMouseIn(L.contentX, L.listTop, L.contentW, L.listH) then
            local designs = getDesigns()
            local maxScroll = math.max(0, #designs - listMaxVisible(L))
            shop.scroll = math.max(0, math.min(maxScroll, shop.scroll + delta))
        else
            TattooPreview.onWheel(delta, L.px)
        end
        return
    end

    if not press then
        return
    end
    if key == "escape" then
        closeTattooShop(true)
    elseif key == "q" then
        TattooPreview.extraRot = TattooPreview.extraRot - 6
        TattooPreview.updateCamera()
    elseif key == "e" and not TattooUI.isMouseIn(L.px, L.py, L.pw, L.ph) then
        TattooPreview.extraRot = TattooPreview.extraRot + 6
        TattooPreview.updateCamera()
    end
end

function openTattooShopPanel(opts)
    opts = opts or {}
    if shop.open then
        return
    end

    shop.open = true
    shop.area = 1
    shop.scroll = 0
    shop.saving = false
    shop.pricePerCategory = tonumber(opts.pricePerCategory) or MeshTattooShopConfig.getPrice()

    -- Copia del mapa de tatuajes actuales (designName -> variant)
    shop.tattoos = {}
    if type(opts.tattoos) == "table" then
        for designId, variant in pairs(opts.tattoos) do
            local v = variant
            if type(variant) == "table" then
                v = variant.tex or variant[2]
            end
            v = tonumber(v) or 0
            if v > 0 then
                shop.tattoos[designId] = v
            end
        end
    end

    local catalog = MeshTattooCatalog.fetch(MeshTattooCatalog.getGender())
    shop.areas = catalog.areas or {}

    triggerEvent("crp_mesh_tattoo_shop:unbindE", localPlayer)
    TattooPreview.start()
    showCursor(true)

    addEventHandler("onClientRender", root, render)
    addEventHandler("onClientClick", root, onClick)
    addEventHandler("onClientKey", root, onKey)
    addEventHandler("onClientCursorMove", root, TattooPreview.onCursorMove)
end

function closeTattooShop(cancel)
    if not shop.open then
        return
    end
    shop.open = false
    shop.saving = false

    removeEventHandler("onClientRender", root, render)
    removeEventHandler("onClientClick", root, onClick)
    removeEventHandler("onClientKey", root, onKey)
    removeEventHandler("onClientCursorMove", root, TattooPreview.onCursorMove)

    showCursor(false)
    TattooPreview.stop()

    if cancel then
        triggerServerEvent("crp_mesh_tattoo_shop:cancel", localPlayer)
    end
end

addEvent("crp_mesh_tattoo_shop:open", true)
addEventHandler("crp_mesh_tattoo_shop:open", root, function(opts)
    openTattooShopPanel(type(opts) == "table" and opts or {})
end)

addEvent("crp_mesh_tattoo_shop:saveResult", true)
addEventHandler("crp_mesh_tattoo_shop:saveResult", root, function(ok)
    shop.saving = false
    if ok then
        closeTattooShop(false)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if shop.open then
        closeTattooShop(true)
    end
end)

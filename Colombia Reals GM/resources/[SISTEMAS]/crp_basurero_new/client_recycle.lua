--[[
    Panel de clasificación, misma estructura que el juego de reciclaje.
    Las fotos van en files/items y se dibujan en cuadrado, sin estirar.
]]

local sw, sh = guiGetScreenSize()
local sc = math.max(0.85, math.min(sw / 1920, sh / 1080))

local RED = { 239, 28, 49 }
local GREEN = { 34, 219, 119 }
local INK = { 244, 244, 245 }
local MUTED = { 155, 152, 148 }
local BIN_TEX = {
    organic = "files/ui/recycle_bin_organic.png",
    recyclable = "files/ui/recycle_bin_recyclable.png",
    reject = "files/ui/recycle_bin_reject.png",
    extract = "files/ui/recycle_bin_reject.png",
}
local BIN_CODE = { organic = "01", recyclable = "02", reject = "03", extract = "04" }

local open = false
local payload = nil
local selected = nil
local drag = nil
local scroll = 0
local note = nil
local noteOk = false
local noteAt = 0
local hits = {}
local panelBox = nil
local fonts = {}
local tex = {}

local function S(n)
    return math.floor(n * sc + 0.5)
end

local function col(rgb, a)
    return tocolor(rgb[1], rgb[2], rgb[3], a or 255)
end

local function ensureFonts()
    if fonts.title then
        return
    end
    fonts.title = dxCreateFont("files/fonts/bold.ttf", math.max(12, S(22)), false, "cleartype") or "default-bold"
    fonts.head = dxCreateFont("files/fonts/bold.ttf", math.max(11, S(16)), false, "cleartype") or "default-bold"
    fonts.body = dxCreateFont("files/fonts/regular.ttf", math.max(10, S(12)), false, "cleartype") or "default"
    fonts.small = dxCreateFont("files/fonts/bold.ttf", math.max(9, S(11)), false, "cleartype") or "default-bold"
    fonts.tiny = dxCreateFont("files/fonts/bold.ttf", math.max(8, S(10)), false, "cleartype") or "default-bold"
end

local function picture(path)
    if tex[path] ~= nil then
        return tex[path] or nil
    end
    if fileExists(path) then
        tex[path] = dxCreateTexture(path, "argb", false, "clamp")
    else
        tex[path] = false
    end
    return tex[path] or nil
end

local function cursorIn(x, y, w, h)
    if not isCursorShowing() then
        return false
    end
    local mx, my = getCursorPosition()
    if not mx then
        return false
    end
    mx, my = mx * sw, my * sh
    return mx >= x and mx <= x + w and my >= y and my <= y + h
end

local function leftSet()
    local set = {}
    local list = payload and payload.left or {}
    for i = 1, #list do
        set[list[i]] = true
    end
    return set
end

local function activeItems()
    local set = leftSet()
    local out = {}
    local items = payload and payload.items or {}
    for i = 1, #items do
        if set[items[i].id] then
            out[#out + 1] = items[i]
        end
    end
    return out
end

local function itemPhoto(item)
    if type(item) == "table" and item.image then
        return picture(item.image)
    end
    local id = type(item) == "table" and item.id or item
    return picture("files/items/" .. tostring(id or "") .. ".png")
end

local function isIllegal(item)
    if type(item) ~= "table" then
        return false
    end
    if item.illegal == true or tonumber(item.illegal) == 1 then
        return true
    end
    return tostring(item.image or ""):find("ilegal", 1, true) ~= nil
end

local function findItem(id)
    local items = payload and payload.items or {}
    for i = 1, #items do
        if items[i].id == id then
            return items[i]
        end
    end
    return nil
end

local function closePanel()
    if not open then
        return
    end
    open = false
    selected = nil
    drag = nil
    scroll = 0
    panelBox = nil
    showCursor(false)
    removeEventHandler("onClientClick", root, sortClick)
    removeEventHandler("onClientRender", root, drawSort)
    removeEventHandler("onClientKey", root, sortKey)
end

local function pointIn(ax, ay, x, y, w, h)
    return ax >= x and ax <= x + w and ay >= y and ay <= y + h
end

function drawSort()
    if not open or type(payload) ~= "table" then
        return
    end
    ensureFonts()
    sw, sh = guiGetScreenSize()
    hits = {}

    local bins = payload.bins or {}
    local pw, ph = S(1040), S(#bins > 3 and 820 or 700)
    local x = math.floor((sw - pw) / 2)
    local y = math.floor((sh - ph) / 2)
    panelBox = { x = x, y = y, w = pw, h = ph }
    local bg = picture("files/ui/recycle_bg.png")
    if bg then
        dxDrawImage(x, y, pw, ph, bg, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    else
        dxDrawRectangle(x, y, pw, ph, tocolor(9, 9, 11, 245), true)
    end

    dxDrawText("CENTRO DE GESTIÓN", x + S(28), y + S(16), x + S(520), y + S(40), col(INK), 1, fonts.head, "left", "center", true, false, true)
    dxDrawText("SEPARACIÓN SELECTIVA", x + S(28), y + S(40), x + S(520), y + S(64), col(RED), 1, fonts.small, "left", "center", true, false, true)
    local closeW, closeH = S(88), S(28)
    local closeX, closeY = x + pw - closeW - S(20), y + S(18)
    local closeHot = cursorIn(closeX, closeY, closeW, closeH)
    dxDrawRectangle(closeX, closeY, closeW, closeH, closeHot and col(RED) or tocolor(28, 14, 18, 255), true)
    dxDrawText("CERRAR", closeX, closeY, closeX + closeW, closeY + closeH, col(INK), 1, fonts.tiny, "center", "center", true, false, true)
    hits[#hits + 1] = { kind = "close", x = closeX, y = closeY, w = closeW, h = closeH }

    dxDrawText("CENTRO DE OPERACIONES   •   TURNO ACTIVO", x + S(28), y + S(90), x + S(640), y + S(110), col(MUTED), 1, fonts.tiny, "left", "center", true, false, true)
    local title = "CLASIFICACIÓN"
    local titleW = dxGetTextWidth(title, 1, fonts.title) or S(220)
    dxDrawText(title, x + S(28), y + S(108), x + S(28) + titleW, y + S(142), col(INK), 1, fonts.title, "left", "center", false, false, true)
    dxDrawText("Y RECICLAJE", x + S(36) + titleW, y + S(108), x + S(700), y + S(142), col(RED), 1, fonts.title, "left", "center", true, false, true)
    dxDrawText("Separa cada residuo en la zona correcta para completar la carga.", x + S(28), y + S(142), x + S(680), y + S(164), col(MUTED), 1, fonts.body, "left", "center", true, false, true)

    local items = activeItems()
    local total = tonumber(payload.total) or math.max(1, #items)
    local done = math.max(0, total - #items)
    dxDrawText("CARGA ACTIVA", x + pw - S(230), y + S(96), x + pw - S(90), y + S(116), col(MUTED), 1, fonts.tiny, "left", "center", true, false, true)
    dxDrawText(done .. "/" .. total, x + pw - S(86), y + S(92), x + pw - S(28), y + S(116), col(GREEN), 1, fonts.head, "right", "center", true, false, true)
    local barX, barW = x + pw - S(230), S(202)
    dxDrawRectangle(barX, y + S(122), barW, S(4), tocolor(42, 18, 22, 255), true)
    local fill = math.floor(barW * (done / total))
    if fill > 0 then
        dxDrawRectangle(barX, y + S(122), fill, S(4), col(RED), true)
    end

    dxDrawText("RESIDUOS DISPONIBLES", x + S(28), y + S(178), x + S(360), y + S(198), col(MUTED), 1, fonts.tiny, "left", "center", true, false, true)
    dxDrawText(tostring(#items), x + S(250), y + S(178), x + S(360), y + S(198), col(RED), 1, fonts.tiny, "left", "center", false, false, true)
    dxDrawText("ZONAS DE DISPOSICIÓN", x + pw - S(328), y + S(178), x + pw - S(28), y + S(198), col(MUTED), 1, fonts.tiny, "left", "center", true, false, true)

    local cardW, cardH, gap = S(156), S(168), S(10)
    local img = S(96)
    local gridX, gridY = x + S(28), y + S(206)
    local rows = math.ceil(#items / 4)
    local maxScroll = math.max(0, rows - 2)
    if scroll > maxScroll then
        scroll = maxScroll
    end
    if scroll < 0 then
        scroll = 0
    end
    local first = scroll * 4 + 1
    local shown = 0
    for i = first, #items do
        if shown >= 8 then
            break
        end
        shown = shown + 1
        local coln = (shown - 1) % 4
        local row = math.floor((shown - 1) / 4)
        local cx = gridX + coln * (cardW + gap)
        local cy = gridY + row * (cardH + gap)
        local item = items[i]
        local lifted = drag and drag.moved and drag.id == item.id
        local hot = (selected == item.id and not lifted) or cursorIn(cx, cy, cardW, cardH)
        local plate = picture(hot and "files/ui/recycle_card_on.png" or "files/ui/recycle_card.png")
        local fade = lifted and 60 or 255
        if plate then
            dxDrawImage(cx, cy, cardW, cardH, plate, 0, 0, 0, tocolor(255, 255, 255, fade), true)
        else
            dxDrawRectangle(cx, cy, cardW, cardH, tocolor(23, 19, 24, fade), true)
        end
        local photo = itemPhoto(item)
        if photo and not lifted then
            local ix = cx + math.floor((cardW - img) / 2)
            local iy = cy + S(8)
            dxDrawImage(ix, iy, img, img, photo, 0, 0, 0, tocolor(255, 255, 255, 255), true)
        end
        dxDrawText(item.name or "", cx + S(8), cy + cardH - S(42), cx + cardW - S(8), cy + cardH - S(22), col(INK), 1, fonts.tiny, "left", "center", true, false, true)
        dxDrawText("ID-" .. string.upper(string.sub(tostring(item.id or ""), 1, 3)), cx + S(8), cy + cardH - S(22), cx + cardW - S(8), cy + cardH - S(6), col(MUTED), 1, fonts.tiny, "left", "center", true, false, true)
        hits[#hits + 1] = { kind = "item", id = item.id, x = cx, y = cy, w = cardW, h = cardH }
    end

    local binW, binH = S(300), S(120)
    local binX = x + pw - S(28) - binW
    local binY = gridY
    for i = 1, #bins do
        local by = binY + (i - 1) * (binH + gap)
        local bin = bins[i]
        local plate = picture(BIN_TEX[bin.id] or BIN_TEX.reject)
        if plate then
            dxDrawImage(binX, by, binW, binH, plate, 0, 0, 0, tocolor(255, 255, 255, 255), true)
        else
            dxDrawRectangle(binX, by, binW, binH, tocolor(22, 18, 23, 255), true)
        end
        if cursorIn(binX, by, binW, binH) then
            dxDrawRectangle(binX, by, binW, S(2), col(RED), true)
        end
        dxDrawText(BIN_CODE[bin.id] or "0" .. i, binX + S(16), by, binX + S(52), by + binH, col(MUTED), 1, fonts.small, "left", "center", false, false, true)
        dxDrawText(bin.label or "", binX + S(64), by + S(28), binX + binW - S(36), by + S(56), col(INK), 1, fonts.small, "left", "center", true, false, true)
        dxDrawText(bin.hint or "", binX + S(64), by + S(56), binX + binW - S(36), by + S(84), col(MUTED), 1, fonts.body, "left", "center", true, false, true)
        dxDrawText(">", binX + binW - S(28), by, binX + binW - S(10), by + binH, col(MUTED), 1, fonts.head, "center", "center", false, false, true)
        hits[#hits + 1] = { kind = "bin", id = bin.id, x = binX, y = by, w = binW, h = binH }
    end

    local footY = y + ph - S(46)
    dxDrawText("ESTADO", x + S(28), footY, x + S(180), footY + S(16), col(MUTED), 1, fonts.tiny, "left", "center", true, false, true)
    dxDrawRectangle(x + S(28), footY + S(20), S(8), S(8), col(GREEN), true)
    dxDrawText("OPERATIVO", x + S(42), footY + S(14), x + S(220), footY + S(34), col(INK), 1, fonts.tiny, "left", "center", true, false, true)
    dxDrawText("PROGRESO", x + S(280), footY, x + S(460), footY + S(16), col(MUTED), 1, fonts.tiny, "left", "center", true, false, true)
    dxDrawText(done .. " / " .. total, x + S(280), footY + S(14), x + S(460), footY + S(34), col(INK), 1, fonts.small, "left", "center", true, false, true)
    dxDrawText("DESTINOS", x + S(520), footY, x + S(760), footY + S(16), col(MUTED), 1, fonts.tiny, "left", "center", true, false, true)
    dxDrawText(#bins .. " ZONAS ACTIVAS", x + S(520), footY + S(14), x + S(760), footY + S(34), col(INK), 1, fonts.small, "left", "center", true, false, true)

    if drag and drag.id then
        local mx, my = getCursorPosition()
        if mx then
            mx, my = mx * sw, my * sh
            if math.abs(mx - drag.sx) > 6 or math.abs(my - drag.sy) > 6 then
                drag.moved = true
            end
            local ghost = S(96)
            local photo = itemPhoto(findItem(drag.id) or drag.id)
            local gx, gy = mx - ghost / 2, my - ghost / 2
            dxDrawRectangle(gx - S(4), gy - S(4), ghost + S(8), ghost + S(8), tocolor(18, 12, 16, 230), true)
            if photo then
                dxDrawImage(gx, gy, ghost, ghost, photo, 0, 0, 0, tocolor(255, 255, 255, 255), true)
            end
        end
    end

    if note and getTickCount() - noteAt < 2800 then
        local tw, th = S(520), S(40)
        local tx = math.floor((sw - tw) / 2)
        local ty = y + ph - S(18)
        dxDrawRectangle(tx, ty, tw, th, tocolor(16, 12, 16, 242), true)
        dxDrawText(note, tx + S(14), ty, tx + tw - S(14), ty + th, noteOk and col(GREEN) or col(RED), 1, fonts.body, "left", "center", true, false, true)
    end
end

local function hitAt(ax, ay)
    for i = #hits, 1, -1 do
        local hit = hits[i]
        if pointIn(ax, ay, hit.x, hit.y, hit.w, hit.h) then
            return hit
        end
    end
    return nil
end

local function dropOnBin(ax, ay, itemId)
    local hit = hitAt(ax, ay)
    if hit and hit.kind == "bin" and itemId then
        triggerServerEvent("crp_basurero_new:sortPick", resourceRoot, itemId, hit.id)
        return true
    end
    return false
end

function sortKey(key, press)
    if not open or not press then
        return
    end
    if key == "mouse_wheel_up" then
        scroll = math.max(0, scroll - 1)
        cancelEvent()
        return
    end
    if key == "mouse_wheel_down" then
        scroll = scroll + 1
        cancelEvent()
        return
    end
    if key ~= "escape" and key ~= "backspace" then
        return
    end
    cancelEvent()
    if drag then
        drag = nil
        selected = nil
        return
    end
    closePanel()
end

function sortClick(button, state, ax, ay)
    if not open then
        return
    end
    ax, ay = tonumber(ax) or 0, tonumber(ay) or 0
    if button == "right" and state == "down" then
        if drag or selected then
            drag = nil
            selected = nil
            return
        end
        closePanel()
        return
    end
    if button ~= "left" then
        return
    end
    if state == "down" then
        local hit = hitAt(ax, ay)
        if hit and hit.kind == "close" then
            closePanel()
            return
        end
        if panelBox and not pointIn(ax, ay, panelBox.x, panelBox.y, panelBox.w, panelBox.h) then
            closePanel()
            return
        end
        if hit and hit.kind == "item" then
            selected = hit.id
            drag = { id = hit.id, sx = ax, sy = ay, moved = false }
            note = nil
            return
        end
        if not (hit and hit.kind == "bin" and selected) then
            selected = nil
            drag = nil
        end
        return
    end
    if state ~= "up" then
        return
    end
    if drag then
        local itemId = drag.id
        local moved = drag.moved == true
        drag = nil
        if dropOnBin(ax, ay, itemId) then
            return
        end
        if moved then
            selected = nil
        end
        return
    end
    if selected then
        dropOnBin(ax, ay, selected)
    end
end

local function openPanel(data)
    payload = data
    local keep = false
    if selected then
        local set = leftSet()
        keep = set[selected] == true
    end
    if not keep then
        selected = nil
    end
    if data and data.note then
        note = data.note
        noteOk = data.ok == true
        noteAt = getTickCount()
    end
    if open then
        return
    end
    open = true
    showCursor(true)
    addEventHandler("onClientRender", root, drawSort)
    addEventHandler("onClientClick", root, sortClick)
    addEventHandler("onClientKey", root, sortKey)
end

addEvent("crp_basurero_new:sortSync", true)
addEventHandler("crp_basurero_new:sortSync", resourceRoot, function(data)
    if type(data) ~= "table" then
        return
    end
    openPanel(data)
end)

addEvent("crp_basurero_new:sortClose", true)
addEventHandler("crp_basurero_new:sortClose", resourceRoot, function()
    closePanel()
end)

addEvent("crp_basurero_new:classify", true)
addEventHandler("crp_basurero_new:classify", root, function(element)
    if not isElement(element) then
        return
    end
    triggerServerEvent("crp_basurero_new:classify", resourceRoot, element)
end)

addEvent("crp_basurero_new:takeMaterial", true)
addEventHandler("crp_basurero_new:takeMaterial", root, function(element)
    if not isElement(element) then
        return
    end
    triggerServerEvent("crp_basurero_new:takeMaterial", resourceRoot, element)
end)

addEvent("crp_basurero_new:takeVanBag", true)
addEventHandler("crp_basurero_new:takeVanBag", root, function(element)
    if not isElement(element) then
        return
    end
    triggerServerEvent("crp_basurero_new:takeVanBag", resourceRoot, element)
end)

addEvent("crp_basurero_new:placeDrop", true)
addEventHandler("crp_basurero_new:placeDrop", root, function(element)
    if not isElement(element) then
        return
    end
    triggerServerEvent("crp_basurero_new:placeDrop", resourceRoot, element)
end)

addEvent("crp_basurero_new:loadVan", true)
addEventHandler("crp_basurero_new:loadVan", root, function(element)
    if not isElement(element) then
        return
    end
    triggerServerEvent("crp_basurero_new:loadVan", resourceRoot, element)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if open then
        showCursor(false)
        open = false
    end
    for _, image in pairs(tex) do
        if isElement(image) then
            destroyElement(image)
        end
    end
end)

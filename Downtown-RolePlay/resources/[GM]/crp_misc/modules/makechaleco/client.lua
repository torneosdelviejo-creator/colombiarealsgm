local RES = getResourceName(getThisResource())
local IMG = "modules/makechaleco/img/"

local sx, sy = guiGetScreenSize()
local fontB, fontR = "default-bold", "default-bold"
local tex = {}
local itemTex = {}
local craftMarker = nil
local markerAttached = false

local panel = false
local recipe = {}
local pool = {}
local info = { minutes = 1, police = 2, stay = 7 }
local drag = nil
local toast, toastUntil = nil, 0
local pendingStart, startSent = nil, false
local cursorOwned = false

local crafting = false
local prog = { elapsed = 0, total = 60000, paused = false }

local FILES = { "bg", "content", "btn_close", "field", "stat_card", "progress_bg", "progress_red", "barra", "chaleco", "caja" }

local function loadAssets()
    for _, name in ipairs(FILES) do
        if isElement(tex[name]) then
            destroyElement(tex[name])
        end
        local path = IMG .. name .. ".png"
        local image = dxCreateTexture(path, "argb", true, "clamp")
        if not image then
            image = dxCreateTexture(path, "dxt5", true, "clamp")
        end
        tex[name] = image
    end
    if isElement(fontB) then destroyElement(fontB) end
    if isElement(fontR) then destroyElement(fontR) end
    fontB = dxCreateFont("modules/cinematic_tour/fonts/Poppins-Bold.ttf", 16, false, "cleartype") or "default-bold"
    fontR = dxCreateFont("modules/cinematic_tour/fonts/Poppins-Regular.ttf", 12, false, "cleartype") or "default-bold"
end

local function F(f)
    if isElement(f) then
        return f
    end
    return "default-bold"
end

local function itemImage(id)
    id = tonumber(id)
    if not id then
        return nil
    end
    if isElement(itemTex[id]) then
        return itemTex[id]
    end
    local image = dxCreateTexture(":items/images/" .. id .. ".png", "argb", true, "clamp")
    itemTex[id] = image
    return image
end

local function cursorPos()
    if not isCursorShowing() then
        return nil
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return nil
    end
    return cx * sx, cy * sy
end

local function inside(cx, cy, r)
    return r and cx >= r.x and cy >= r.y and cx <= r.x + r.w and cy <= r.y + r.h
end

local function grabCursor()
    if not isCursorShowing() then
        showCursor(true)
        cursorOwned = true
    end
end

local function releaseCursor()
    if cursorOwned then
        showCursor(false)
        cursorOwned = false
    end
end

local function closePanel()
    panel = false
    drag = nil
    pendingStart = nil
    startSent = false
    releaseCursor()
end

local function shuffle(list)
    for i = #list, 2, -1 do
        local j = math.random(i)
        list[i], list[j] = list[j], list[i]
    end
end

local function openPanel(data)
    if crafting or type(data) ~= "table" then
        return
    end
    recipe = {}
    pool = {}
    for _, item in ipairs(data.items or {}) do
        recipe[#recipe + 1] = {
            id = tonumber(item.id),
            name = tostring(item.name or "Material"),
            placed = false,
            shake = 0,
        }
        pool[#pool + 1] = {
            id = tonumber(item.id),
            name = tostring(item.name or "Material"),
            have = item.have and true or false,
            used = false,
        }
    end
    shuffle(pool)
    info.minutes = tonumber(data.minutes) or 1
    info.police = tonumber(data.police) or 0
    info.stay = tonumber(data.stay) or 7
    drag = nil
    pendingStart = nil
    startSent = false
    toast = "Arrastra cada material a su barra."
    toastUntil = getTickCount() + 2400
    panel = true
    grabCursor()
end

local function scale()
    sx, sy = guiGetScreenSize()
    local s = math.min(sx / 1920, sy / 1080)
    if s < 0.72 then s = 0.72 end
    if s > 1.12 then s = 1.12 end
    return s
end

local function S(v, s)
    return math.floor(v * s + 0.5)
end

local function buildGeom()
    local s = scale()
    local n = math.max(#recipe, #pool, 1)
    local w = S(560, s)
    local h = S(228 + n * 156, s)
    if h > sy - 24 then
        s = s * ((sy - 24) / h)
        w = S(560, s)
        h = S(228 + n * 156, s)
    end
    local x = math.floor((sx - w) / 2)
    local y = math.floor((sy - h) / 2)
    local pad = S(18, s)
    local rowH = S(70, s)
    local gap = S(8, s)
    local g = {
        x = x, y = y, w = w, h = h, s = s, pad = pad, rowH = rowH,
        close = { x = x + w - S(50, s), y = y + S(16, s), w = S(34, s), h = S(34, s) },
        targets = {},
        pool = {},
    }
    local ry = y + S(132, s)
    for i = 1, #recipe do
        local row = { x = x + pad, y = ry, w = w - pad * 2, h = rowH, index = i }
        row.slot = { x = row.x + S(8, s), y = row.y + S(9, s), w = S(52, s), h = S(52, s) }
        g.targets[i] = row
        ry = ry + rowH + gap
    end
    ry = ry + S(28, s)
    for i = 1, #pool do
        local row = { x = x + pad, y = ry, w = w - pad * 2, h = rowH, index = i }
        row.slot = { x = row.x + S(8, s), y = row.y + S(9, s), w = S(52, s), h = S(52, s) }
        g.pool[i] = row
        ry = ry + rowH + gap
    end
    return g
end

local function drawImage(image, x, y, w, h, color)
    if isElement(image) then
        dxDrawImage(x, y, w, h, image, 0, 0, 0, color or tocolor(255, 255, 255, 255), true)
        return true
    end
    return false
end

local function text(str, x, y, w, h, color, font, ax, ay, scale)
    dxDrawText(str, x, y, x + w, y + h, color, scale or 1, F(font), ax or "left", ay or "center", true, false, true)
end

local function drawRow(row, title, sub, image, alpha, shake)
    local ox = 0
    if shake and shake > getTickCount() then
        ox = math.sin(getTickCount() / 28) * 7
    end
    local x = row.x + ox
    if not drawImage(tex.barra, x, row.y, row.w, row.h) then
        dxDrawRectangle(x, row.y, row.w, row.h, tocolor(42, 42, 42, 230), true)
    end
    if not drawImage(tex.field, row.slot.x + ox, row.slot.y, row.slot.w, row.slot.h, tocolor(255, 255, 255, alpha or 255)) then
        dxDrawRectangle(row.slot.x + ox, row.slot.y, row.slot.w, row.slot.h, tocolor(18, 18, 18, 200), true)
    end
    if isElement(image) then
        local p = math.floor(row.slot.w * 0.12)
        drawImage(image, row.slot.x + ox + p, row.slot.y + p, row.slot.w - p * 2, row.slot.h - p * 2, tocolor(255, 255, 255, alpha or 255))
    end
    local tx = row.slot.x + row.slot.w + 14
    text(title, tx + ox, row.y + 8, row.w - (tx - row.x) - 16, 28, tocolor(245, 245, 245, alpha or 255), fontB, "left", "center", 0.95)
    text(sub, tx + ox, row.y + 34, row.w - (tx - row.x) - 16, 24, tocolor(190, 196, 205, alpha or 230), fontR, "left", "center", 0.92)
end

local function allPlaced()
    if #recipe == 0 then
        return false
    end
    for _, item in ipairs(recipe) do
        if not item.placed then
            return false
        end
    end
    return true
end

local function drawPanel()
    if not panel then
        return
    end
    local g = buildGeom()
    local x, y, w, h, s = g.x, g.y, g.w, g.h, g.s
    dxDrawRectangle(0, 0, sx, sy, tocolor(0, 0, 0, 150), true)
    if not drawImage(tex.bg, x, y, w, h) then
        dxDrawRectangle(x, y, w, h, tocolor(16, 18, 24, 245), true)
    end
    drawImage(tex.content, x + S(12, s), y + S(118, s), w - S(24, s), h - S(132, s))
    drawImage(tex.stat_card, x + g.pad, y + S(16, s), w - g.pad * 2 - S(46, s), S(92, s))
    drawImage(tex.chaleco, x + g.pad + S(14, s), y + S(28, s), S(68, s), S(68, s))
    text("FABRICAR CHALECO", x + g.pad + S(96, s), y + S(28, s), w - S(180, s), S(32, s), tocolor(255, 255, 255, 255), fontB, "left", "center", 1)
    text(string.format("%s min  ·  %s policías  ·  quédate a %sm", tostring(info.minutes), tostring(info.police), tostring(info.stay)), x + g.pad + S(96, s), y + S(58, s), w - S(180, s), S(24, s), tocolor(255, 214, 120, 255), fontR, "left", "center", 0.92)

    text("ACOMODA AQUÍ", x + g.pad, g.targets[1] and (g.targets[1].y - S(24, s)) or y, w, S(22, s), tocolor(255, 255, 255, 230), fontB, "left", "center", 0.78)
    for i, row in ipairs(g.targets) do
        local item = recipe[i]
        local icon = item.placed and itemImage(item.id) or nil
        local sub = item.placed and "Colocado" or "Suelta el material aquí"
        drawRow(row, item.name, sub, icon, 255, item.shake)
    end

    if g.pool[1] then
        text("TUS MATERIALES", x + g.pad, g.pool[1].y - S(24, s), w, S(22, s), tocolor(255, 255, 255, 230), fontB, "left", "center", 0.78)
    end
    for i, row in ipairs(g.pool) do
        local item = pool[i]
        local alpha = item.have and 255 or 130
        local sub = "Arrástralo"
        if not item.have then
            sub = "No lo tienes"
        elseif item.used then
            sub = "Ya lo colocaste"
            alpha = 120
        end
        local icon = itemImage(item.id)
        if item.used or (drag and drag.from == "pool" and drag.index == i) then
            icon = nil
        end
        drawRow(row, item.name, sub, icon, alpha, 0)
    end

    drawImage(tex.btn_close, g.close.x, g.close.y, g.close.w, g.close.h)
    text("×", g.close.x, g.close.y - 1, g.close.w, g.close.h, tocolor(255, 255, 255, 255), fontB, "center", "center", 1.15)

    if toast and getTickCount() < toastUntil then
        text(toast, x + g.pad, y + h - S(36, s), w - g.pad * 2, S(24, s), tocolor(255, 230, 160, 255), fontR, "center", "center", 0.95)
    end
    if allPlaced() and not startSent then
        text("Materiales listos. Empezando...", x, y + h - S(36, s), w, S(24, s), tocolor(140, 255, 170, 255), fontB, "center", "center", 0.9)
    end

    if drag then
        local cx, cy = cursorPos()
        if cx then
            local icon = itemImage(drag.id)
            local z = S(58, s)
            if isElement(icon) then
                drawImage(icon, cx - z / 2, cy - z / 2, z, z)
            end
        end
    end

    if pendingStart and not startSent and getTickCount() >= pendingStart then
        startSent = true
        triggerServerEvent("crp_chaleco:start", localPlayer)
    end
end

local function fmtTime(ms)
    local sec = math.max(0, math.ceil((tonumber(ms) or 0) / 1000))
    return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end

local function drawProgress()
    if not crafting then
        return
    end
    local s = scale()
    local w, h = S(520, s), S(92, s)
    local x, y = math.floor((sx - w) / 2), sy - h - S(36, s)
    if not drawImage(tex.stat_card, x, y, w, h) then
        dxDrawRectangle(x, y, w, h, tocolor(16, 18, 24, 230), true)
    end
    drawImage(tex.chaleco, x + S(12, s), y + S(14, s), S(64, s), S(64, s))
    local title = prog.paused and "Vuelve al marker" or "Fabricando chaleco"
    local col = prog.paused and tocolor(255, 170, 70, 255) or tocolor(255, 255, 255, 255)
    text(title, x + S(88, s), y + S(12, s), w - S(160, s), S(28, s), col, fontB, "left", "center", 1)
    text(fmtTime((prog.total or 0) - (prog.elapsed or 0)), x + w - S(90, s), y + S(12, s), S(74, s), S(28, s), tocolor(255, 220, 120, 255), fontB, "right", "center", 1)
    local px, py, pw, ph = x + S(88, s), y + S(52, s), w - S(108, s), S(18, s)
    drawImage(tex.progress_bg, px, py, pw, ph)
    local frac = 0
    if (prog.total or 0) > 0 then
        frac = math.max(0, math.min(1, (prog.elapsed or 0) / prog.total))
    end
    local fill = tex.progress_red
    if isElement(fill) and frac > 0 then
        local tw, th = dxGetMaterialSize(fill)
        dxDrawImageSection(px, py, math.max(1, pw * frac), ph, 0, 0, tw * frac, th, fill, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    end
end

local function drawWorld()
    if not isElement(craftMarker) then
        return
    end
    if getElementInterior(localPlayer) ~= getElementInterior(craftMarker) or getElementDimension(localPlayer) ~= getElementDimension(craftMarker) then
        if panel then
            closePanel()
        end
        return
    end
    local x, y, z = getElementPosition(craftMarker)
    local px, py, pz = getElementPosition(localPlayer)
    local dx, dy, dz = px - x, py - y, pz - z
    if panel and (dx * dx + dy * dy + dz * dz) > 81 then
        closePanel()
    end
end

local function onRender()
    drawWorld()
    drawPanel()
    drawProgress()
end

local function onClick(button, state)
    if button ~= "left" or not panel then
        return
    end
    local cx, cy = cursorPos()
    if not cx then
        return
    end
    local g = buildGeom()
    if state == "down" then
        if inside(cx, cy, g.close) then
            drag = { close = true }
            return
        end
        for i, row in ipairs(g.pool) do
            local item = pool[i]
            if item and item.have and not item.used and inside(cx, cy, row) then
                drag = { id = item.id, name = item.name, from = "pool", index = i }
                return
            end
        end
        for i, row in ipairs(g.targets) do
            local item = recipe[i]
            if item and item.placed and inside(cx, cy, row) then
                item.placed = false
                for _, src in ipairs(pool) do
                    if src.id == item.id and src.used then
                        src.used = false
                        break
                    end
                end
                pendingStart = nil
                startSent = false
                drag = { id = item.id, name = item.name, from = "slot", index = i }
                return
            end
        end
        return
    end
    if drag and drag.close and inside(cx, cy, g.close) then
        drag = nil
        closePanel()
        return
    end
    if not drag or drag.close or not drag.id then
        drag = nil
        return
    end
    local dropped = false
    for i, row in ipairs(g.targets) do
        if inside(cx, cy, row) then
            local item = recipe[i]
            if item and not item.placed and item.id == drag.id then
                item.placed = true
                for _, src in ipairs(pool) do
                    if src.id == drag.id and not src.used then
                        src.used = true
                        break
                    end
                end
                dropped = true
                if allPlaced() then
                    pendingStart = getTickCount() + 420
                    toast = "Quedate junto al marker."
                    toastUntil = getTickCount() + 2000
                end
            elseif item and item.id ~= drag.id then
                item.shake = getTickCount() + 340
                toast = "Ese material no va en esa barra."
                toastUntil = getTickCount() + 1600
            end
            break
        end
    end
    if drag.from == "slot" and not dropped then
        for _, src in ipairs(pool) do
            if src.id == drag.id then
                src.used = false
                break
            end
        end
    end
    drag = nil
end

local function onKey(key, press)
    if press and panel and key == "escape" then
        closePanel()
        cancelEvent()
    end
end

local function markerOpts()
    return {
        image = ":" .. RES .. "/modules/makechaleco/img/caja.png",
        size = 64,
        iconColor = { 255, 255, 255, 255 },
        auraRGB = { 220, 32, 42 },
        maxDrawDist = 40,
        floorAuraDist = 28,
        showFloorAura = true,
        zOffset = 1.45,
        bounce = 0.22,
        timeScale = 480,
        floorRadius = 1.2,
        floorRadiusPulse = 0.32,
        rotationSpeed = 1.05,
        alphaPulseSpeed = 1.3,
    }
end

local function attachMarker(marker, retries)
    if not isElement(marker) or getElementData(marker, "chaleco:marker") ~= true then
        return
    end
    craftMarker = marker
    if markerAttached then
        return
    end
    local dxRes = getResourceFromName("dx_world_markers")
    if not dxRes or getResourceState(dxRes) ~= "running" then
        retries = retries or 6
        if retries > 0 then
            setTimer(attachMarker, 500, 1, marker, retries - 1)
        end
        return
    end
    local dxw = exports.dx_world_markers
    if not dxw or not dxw.attachWorldIcon then
        return
    end
    if dxw:attachWorldIcon(marker, markerOpts()) then
        markerAttached = true
    end
end

local function detachMarker(marker)
    local dxw = exports.dx_world_markers
    if dxw and dxw.detachWorldIcon and isElement(marker) then
        dxw:detachWorldIcon(marker)
    end
    if craftMarker == marker then
        craftMarker = nil
    end
    markerAttached = false
end

addEvent("crp_chaleco:open", true)
addEventHandler("crp_chaleco:open", resourceRoot, openPanel)

addEvent("crp_chaleco:begin", true)
addEventHandler("crp_chaleco:begin", resourceRoot, function(total)
    closePanel()
    crafting = true
    prog.elapsed = 0
    prog.total = tonumber(total) or 60000
    prog.paused = false
end)

addEvent("crp_chaleco:sync", true)
addEventHandler("crp_chaleco:sync", resourceRoot, function(elapsed, total, paused)
    crafting = true
    prog.elapsed = tonumber(elapsed) or 0
    prog.total = tonumber(total) or prog.total
    prog.paused = paused and true or false
end)

addEvent("crp_chaleco:done", true)
addEventHandler("crp_chaleco:done", resourceRoot, function()
    crafting = false
    prog.paused = false
end)

addEvent("crp_chaleco:denied", true)
addEventHandler("crp_chaleco:denied", resourceRoot, function(message)
    startSent = false
    pendingStart = nil
    toast = tostring(message or "No se pudo empezar.")
    toastUntil = getTickCount() + 2200
    panel = true
    grabCursor()
end)

addEventHandler("onClientRender", root, onRender)
addEventHandler("onClientClick", root, onClick)
addEventHandler("onClientKey", root, onKey)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "marker" and getElementData(source, "chaleco:marker") == true then
        attachMarker(source)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    if source == craftMarker then
        detachMarker(source)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadAssets()
    math.randomseed(getTickCount())
    setTimer(function()
        for _, marker in ipairs(getElementsByType("marker", root, true)) do
            if getElementData(marker, "chaleco:marker") == true then
                attachMarker(marker)
            end
        end
    end, 400, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if isElement(craftMarker) then
        detachMarker(craftMarker)
    end
    releaseCursor()
    for _, image in pairs(tex) do
        if isElement(image) then destroyElement(image) end
    end
    for _, image in pairs(itemTex) do
        if isElement(image) then destroyElement(image) end
    end
    if isElement(fontB) then destroyElement(fontB) end
    if isElement(fontR) then destroyElement(fontR) end
end)

local sw, sh = guiGetScreenSize()
local scale = math.max(0.78, math.min(1.12, sh / 1080))
local fontTitle, fontFat, fontBold, fontReg, fontSmall, fontCount

local texPico, texMat, texMarker = {}, {}, false
local state = {
    pico = 0, pico_vida = 0, pico_max = 1,
    stored_pico = 0, stored_pico_vida = 0, stored_pico_max = 1,
    bag = { carbon = 0, hierro = 0, oro = 0, gema = 0 },
    chest = { carbon = 0, hierro = 0, oro = 0, gema = 0 },
    mission = false,
}
local inZone = false
local mining = false
local ui = false
local hits = {}
local drop = false
local nearKind = false
local nearWorld = false
local labelsOn = false
local hudOn = false
local renderOn = false
local picoSnd
local picoSndTimer
local picoBusyUntil = 0

local MATS = { "carbon", "hierro", "oro", "gema" }
local C = {
    bg = tocolor(16, 18, 24, 238),
    card = tocolor(24, 28, 36, 245),
    card2 = tocolor(30, 35, 46, 245),
    dim = tocolor(0, 0, 0, 150),
    shadow = tocolor(0, 0, 0, 110),
    white = tocolor(245, 247, 250, 255),
    mute = tocolor(158, 166, 178, 240),
    mute2 = tocolor(120, 128, 140, 230),
    blue = tocolor(47, 124, 235, 255),
    blueSoft = tocolor(70, 160, 230, 255),
    green = tocolor(72, 214, 132, 255),
    greenTxt = tocolor(90, 220, 140, 255),
    gold = tocolor(240, 170, 55, 255),
    line = tocolor(255, 255, 255, 22),
}

local function A(p)
    return "assets/" .. p
end

local function money(n)
    n = tonumber(n) or 0
    local s = tostring(math.floor(n))
    local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
    return "$" .. out
end

local function loadFonts()
    fontTitle = dxCreateFont(A("fonts/bold.ttf"), math.floor(20 * scale), true, "cleartype") or "default-bold"
    fontFat = dxCreateFont(A("fonts/bold.ttf"), math.floor(16 * scale), true, "cleartype") or "default-bold"
    fontBold = dxCreateFont(A("fonts/bold.ttf"), math.floor(13 * scale), true, "cleartype") or "default-bold"
    fontReg = dxCreateFont(A("fonts/regular.ttf"), math.floor(12 * scale), false, "cleartype") or "default"
    fontSmall = dxCreateFont(A("fonts/regular.ttf"), math.floor(11 * scale), false, "cleartype") or "default"
    fontCount = dxCreateFont(A("fonts/bold.ttf"), math.floor(22 * scale), true, "cleartype") or "default-bold"
end

local function replacePicoModel()
    local model = Mineria.pico_model or 339
    local txd = engineLoadTXD(A("models/pico.txd"), true)
    if txd then
        engineImportTXD(txd, model)
    end
    local dff = engineLoadDFF(A("models/pico.dff"))
    if dff then
        engineReplaceModel(dff, model)
    end
end

local function picoCfg(id)
    id = tonumber(id) or 0
    for _, p in ipairs(Mineria.picos or {}) do
        if p.id == id then
            return p
        end
    end
    return Mineria.picos and Mineria.picos[1] or nil
end

local function picoWaitMs()
    local cfg = picoCfg(state.pico)
    return math.max(400, (cfg and tonumber(cfg.cooldown)) or Mineria.pico_sound_ms or 2000)
end

local function playPicoSound()
    local ms = picoWaitMs()
    if picoSndTimer and isTimer(picoSndTimer) then
        killTimer(picoSndTimer)
        picoSndTimer = nil
    end
    if picoSnd and isElement(picoSnd) then
        stopSound(picoSnd)
        picoSnd = nil
    end
    picoSnd = playSound(A("models/pico.mp3"), false)
    if picoSnd then
        setSoundVolume(picoSnd, 0.72)
    end
    picoBusyUntil = getTickCount() + ms
    picoSndTimer = setTimer(function()
        if picoSnd and isElement(picoSnd) then
            stopSound(picoSnd)
        end
        picoSnd = nil
        mining = false
        picoSndTimer = nil
    end, ms, 1)
end

local function equipPico()
    setPedWeaponSlot(localPlayer, 1)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadFonts()
    replacePicoModel()
    for i = 1, 3 do
        texPico[i] = dxCreateTexture(A("picos/" .. i .. ".png"), "argb", true, "clamp")
    end
    for _, k in ipairs(MATS) do
        texMat[k] = dxCreateTexture(A("minerales/" .. k .. ".png"), "argb", true, "clamp")
    end
    texMarker = dxCreateTexture(A("markers/pico.png"), "argb", true, "clamp")
end)

addEvent("mineria:sync", true)
addEventHandler("mineria:sync", root, function(data)
    if type(data) ~= "table" then return end
    state = data
    ensureHud()
end)

addEvent("mineria:zone", true)
addEventHandler("mineria:zone", root, function(on)
    inZone = on and true or false
    ensureHud()
end)

addEvent("mineria:drop", true)
addEventHandler("mineria:drop", root, function(mat, qty)
    drop = { mat = mat, qty = tonumber(qty) or 1, t = getTickCount() }
    ensureHud()
end)

addEvent("mineria:shop", true)
addEventHandler("mineria:shop", root, function(data)
    if type(data) == "table" then state = data end
    ui = "shop"
    showCursor(true)
    ensureHud()
end)

addEvent("mineria:boss", true)
addEventHandler("mineria:boss", root, function(data)
    if type(data) == "table" then state = data end
    ui = "boss"
    showCursor(true)
    ensureHud()
end)

addEvent("mineria:chest", true)
addEventHandler("mineria:chest", root, function(data)
    if type(data) == "table" then state = data end
    ui = "chest"
    showCursor(true)
    ensureHud()
end)

addEvent("mineria:equip", true)
addEventHandler("mineria:equip", root, function()
    setTimer(equipPico, 80, 1)
    setTimer(equipPico, 280, 1)
end)

local function closeUI()
    ui = false
    showCursor(false)
    ensureHud()
end

local function rr(x, y, w, h, color, r)
    r = r or math.floor(12 * scale)
    dxDrawRectangle(x + r, y, w - r * 2, h, color, false)
    dxDrawRectangle(x, y + r, w, h - r * 2, color, false)
    if dxDrawCircle then
        dxDrawCircle(x + r, y + r, r, 180, 270, color, color, 10)
        dxDrawCircle(x + w - r, y + r, r, 270, 360, color, color, 10)
        dxDrawCircle(x + w - r, y + h - r, r, 0, 90, color, color, 10)
        dxDrawCircle(x + r, y + h - r, r, 90, 180, color, color, 10)
    else
        dxDrawRectangle(x, y, r, r, color, false)
        dxDrawRectangle(x + w - r, y, r, r, color, false)
        dxDrawRectangle(x, y + h - r, r, r, color, false)
        dxDrawRectangle(x + w - r, y + h - r, r, r, color, false)
    end
end

local function card(x, y, w, h, color, r)
    rr(x + 4, y + 7, w, h, C.shadow, r or 14)
    rr(x, y, w, h, color or C.bg, r or 14)
end

local function hit(x, y, w, h, action, extra)
    hits[#hits + 1] = { x = x, y = y, w = w, h = h, action = action, extra = extra }
end

local function outlined(text, x, y, w, h, color, size, font, ax, ay)
    local black = tocolor(0, 0, 0, 210)
    for ox = -1, 1 do
        for oy = -1, 1 do
            if ox ~= 0 or oy ~= 0 then
                dxDrawText(text, x + ox, y + oy, x + w + ox, y + h + oy, black, size, font, ax, ay, false, false, false, false, true)
            end
        end
    end
    dxDrawText(text, x, y, x + w, y + h, color, size, font, ax, ay, false, false, false, false, true)
end

local function blueBtn(x, y, w, h, label, action, extra)
    rr(x + 3, y + 5, w, h, C.shadow, 10)
    rr(x, y, w, h, C.blue, 10)
    dxDrawText(label, x, y, x + w, y + h, C.white, 1, fontFat, "center", "center")
    hit(x, y, w, h, action, extra)
end

local function ghostBtn(x, y, w, h, label, action, extra)
    rr(x, y, w, h, C.card2, 8)
    dxDrawText(label, x, y, x + w, y + h, C.white, 1, fontBold, "center", "center")
    hit(x, y, w, h, action, extra)
end

local function closeX(px, py)
    local bx, by, bw, bh = px, py, math.floor(32 * scale), math.floor(32 * scale)
    rr(bx, by, bw, bh, tocolor(255, 80, 80, 36), 8)
    dxDrawText("X", bx, by, bx + bw, by + bh, tocolor(255, 150, 150, 255), 1, fontBold, "center", "center")
    hit(bx, by, bw, bh, "close")
end

local function progressBar(x, y, w, h, pct, fill)
    pct = math.max(0, math.min(1, pct))
    rr(x, y, w, h, tocolor(28, 34, 44, 240), math.max(3, math.floor(h / 2)))
    if pct > 0.02 then
        dxDrawRectangle(x + 2, y + 2, (w - 4) * pct, h - 4, fill, false)
    end
end

local function missionNeedTotal(m)
    local needTotal, haveTotal = 0, 0
    if not m then return 0, 0 end
    for _, k in ipairs(MATS) do
        local need = m.need[k] or 0
        needTotal = needTotal + need
        haveTotal = haveTotal + math.min(m.have[k] or 0, need)
    end
    return haveTotal, needTotal
end

local function worldLabel(x, y, z, title, sub)
    local sx, sy = getScreenFromWorldPosition(x, y, z + 1.12, 0.08, false)
    if not sx then return end
    outlined(title, sx - 180, sy - 20, 360, 22, tocolor(70, 200, 255, 255), 1, fontFat, "center", "center")
    outlined(sub, sx - 180, sy + 6, 360, 20, C.white, 1, fontBold, "center", "center")
end

local function drawLabels()
    local px, py, pz = getElementPosition(localPlayer)
    local function near(x, y, z)
        return getDistanceBetweenPoints3D(px, py, pz, x, y, z) < Mineria.label_dist
    end
    local v = Mineria.npcs.vendedor
    local j = Mineria.npcs.jefe
    local c = Mineria.cofre
    if near(v.x, v.y, v.z) then worldLabel(v.x, v.y, v.z, v.title, v.sub) end
    if near(j.x, j.y, j.z) then worldLabel(j.x, j.y, j.z, j.title, j.sub) end
    if near(c.x, c.y, c.z) then worldLabel(c.x, c.y, c.z, c.title, c.sub) end
end

local function drawMineIcons()
    if not texMarker then return end
    local px, py, pz = getElementPosition(localPlayer)
    local maxD = Mineria.icon_dist or 38
    for _, z in ipairs(Mineria.zonas) do
        local d = getDistanceBetweenPoints3D(px, py, pz, z.x, z.y, z.z)
        if d < maxD then
            local sx, sy = getScreenFromWorldPosition(z.x, z.y, z.z + 1.05, 0.08, false)
            if sx then
                local size = math.floor((52 * scale) * math.max(0.42, 1 - (d / maxD) * 0.55))
                local a = math.floor(230 * math.max(0.35, 1 - d / maxD))
                dxDrawImage(sx - size / 2, sy - size / 2, size, size, texMarker, 0, 0, 0, tocolor(255, 255, 255, a), false)
            end
        end
    end
end

local function closestKind()
    local px, py, pz = getElementPosition(localPlayer)
    local best, bestD = false, Mineria.interact
    local function consider(kind, x, y, z, extra)
        local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
        if d < bestD + (extra or 0) then
            best, bestD = kind, d
        end
    end
    consider("vendedor", Mineria.npcs.vendedor.x, Mineria.npcs.vendedor.y, Mineria.npcs.vendedor.z)
    consider("jefe", Mineria.npcs.jefe.x, Mineria.npcs.jefe.y, Mineria.npcs.jefe.z)
    consider("cofre", Mineria.cofre.x, Mineria.cofre.y, Mineria.cofre.z, 0.4)
    return best
end

local function drawHint(text)
    local w = math.floor(300 * scale)
    local h = math.floor(40 * scale)
    local x = math.floor(28 * scale)
    local hudH = math.floor(470 * scale)
    local y = math.floor(sh * 0.16) + hudH + math.floor(12 * scale)
    card(x, y, w, h, tocolor(12, 14, 18, 220), 8)
    outlined(text, x, y, w, h, C.white, 1, fontBold, "center", "center")
end

local function drawHud()
    if not state.mission and not inZone and not drop then
        return
    end
    local x = math.floor(22 * scale)
    local y = math.floor(sh * 0.16)
    local w = math.floor(360 * scale)
    local h = math.floor(470 * scale)
    card(x, y, w, h, C.bg, 16)

    local m = state.mission
    local title = m and "Jornada de Minero" or "Mineria"
    outlined(title, x + 18, y + 14, w - 36, 28, C.white, 1, fontTitle, "left", "center")
    if m then
        dxDrawText("(" .. tostring(m.label) .. ")", x + 18, y + 42, x + w - 18, y + 62, C.greenTxt, 1, fontFat, "left", "center")
        dxDrawText("Pica y entrega al jefe los minerales de la jornada.", x + 18, y + 64, x + w - 18, y + 86, C.mute, 1, fontSmall, "left", "center")
    else
        dxDrawText("Pica minerales con el pico en la zona.", x + 18, y + 46, x + w - 18, y + 70, C.mute, 1, fontSmall, "left", "center")
    end

    local haveTotal, needTotal = missionNeedTotal(m)
    local pct = needTotal > 0 and (haveTotal / needTotal) or 0
    local barY = m and (y + 94) or (y + 78)
    progressBar(x + 18, barY, w - 36, math.floor(12 * scale), pct, C.blueSoft)
    if m then
        dxDrawText(haveTotal .. " / " .. needTotal, x + 18, barY + 14, x + w - 18, barY + 36, C.white, 1, fontFat, "right", "center")
    end

    local footH = math.floor(108 * scale)
    local yy = barY + (m and 44 or 24)
    local pay = 0
    local rowH = math.floor(42 * scale)
    for _, k in ipairs(MATS) do
        local info = Mineria.materiales[k]
        local haveBag = state.bag[k] or 0
        local have = m and (m.have[k] or 0) or haveBag
        local need = m and (m.need[k] or 0) or 0
        local n = m and math.min(have, need) or have
        local linePay = n * (info.pay or 0)
        pay = pay + linePay
        if texMat[k] then
            dxDrawImage(x + 18, yy + 6, 28, 28, texMat[k], 0, 0, 0, tocolor(255, 255, 255, 255), false)
        end
        local label = (m and (n .. "x " .. info.name) or (haveBag .. "x " .. info.name))
        dxDrawText(label, x + 52, yy, x + w * 0.52, yy + rowH, C.white, 1, fontFat, "left", "center")
        if m then
            local left = math.max(0, need - have)
            local col = have >= need and C.green or C.white
            dxDrawText(have .. " / " .. need, x + w * 0.48, yy - 2, x + w - 18, yy + 22, col, 1, fontFat, "right", "center")
            local sub = left > 0 and ("faltan " .. left) or "completo"
            dxDrawText(sub .. "   " .. money(linePay), x + w * 0.40, yy + 18, x + w - 18, yy + rowH - 2, left > 0 and C.mute or C.green, 1, fontSmall, "right", "center")
        else
            dxDrawText(money(info.pay) .. " c/u", x + w * 0.52, yy, x + w - 18, yy + rowH, C.green, 1, fontBold, "right", "center")
        end
        yy = yy + rowH
    end

    local totalY = y + h - footH
    dxDrawRectangle(x + 18, totalY, w - 36, 1, C.line, false)
    dxDrawText("Total", x + 18, totalY + 8, x + w * 0.42, totalY + 40, C.white, 1, fontFat, "left", "center")
    dxDrawText(money(pay), x + w * 0.40, totalY + 8, x + w - 18, totalY + 40, C.green, 1, fontFat, "right", "center")

    local vidaPct = (state.pico_max or 1) > 0 and (state.pico_vida / state.pico_max) or 0
    dxDrawText("Vida util del pico", x + 18, y + h - 54, x + w - 18, y + h - 36, C.mute, 1, fontSmall, "left", "center")
    progressBar(x + 18, y + h - 30, w - 36, 12, vidaPct, C.gold)

    if inZone and not mining and not ui and not nearKind then
        drawHint("Usa E para picar.")
    end
end

local function drawDrop()
    if not drop then return end
    local elapsed = getTickCount() - drop.t
    if elapsed > Mineria.drop_ms then
        drop = false
        return
    end
    local a = 255
    if elapsed < 220 then
        a = math.floor(255 * (elapsed / 220))
    elseif elapsed > Mineria.drop_ms - 400 then
        a = math.floor(255 * ((Mineria.drop_ms - elapsed) / 400))
    end
    local pop = 1
    if elapsed < 280 then
        pop = 0.72 + 0.38 * (elapsed / 280)
    elseif elapsed < 420 then
        pop = 1.1 - 0.1 * ((elapsed - 280) / 140)
    end
    local info = Mineria.materiales[drop.mat]
    local size = math.floor(118 * scale * pop)
    local x = (sw - size) * 0.5
    local y = sh * 0.38
    rr(x - 18, y - 28, size + 36, size + 78, tocolor(10, 12, 16, math.floor(a * 0.72)), 14)
    if texMat[drop.mat] then
        dxDrawImage(x, y, size, size, texMat[drop.mat], 0, 0, 0, tocolor(255, 255, 255, a), false)
    end
    local label = (drop.qty > 1 and ("x" .. drop.qty .. "  ") or "") .. (info and info.name or drop.mat)
    outlined(label, x - 40, y + size + 6, size + 80, 24, tocolor(255, 255, 255, a), 1, fontFat, "center", "center")
    if drop.qty > 1 then
        outlined("x2", x - 40, y - 22, size + 80, 22, tocolor(255, 210, 70, a), 1, fontTitle, "center", "center")
    end
end

local function picoName(id)
    for _, p in ipairs(Mineria.picos) do
        if p.id == id then return p.name end
    end
    return "Pico"
end

local function drawShop()
    hits = {}
    local w = math.floor(980 * scale)
    local h = math.floor(640 * scale)
    local x = (sw - w) / 2
    local y = (sh - h) / 2
    dxDrawRectangle(0, 0, sw, sh, C.dim, false)
    card(x, y, w, h, C.bg, 18)
    outlined("Picos de mina", x, y + 18, w, 34, C.white, 1, fontTitle, "center", "center")
    dxDrawText("Compra, o entrega tu pico a Hector para guardarlo con la vida que le queda.", x, y + 54, x + w, y + 78, C.mute, 1, fontReg, "center", "center")
    closeX(x + w - 50, y + 16)

    local cardW = math.floor(286 * scale)
    local gap = math.floor(26 * scale)
    local startX = x + (w - (cardW * 3 + gap * 2)) / 2
    local cy = y + 92
    local ch = h - 230
    for i, cfg in ipairs(Mineria.picos) do
        local cx = startX + (i - 1) * (cardW + gap)
        local owned = state.pico == cfg.id and state.pico_vida > 0
        card(cx, cy, cardW, ch, C.card, 14)
        if owned then
            dxDrawRectangle(cx, cy + 12, 5, ch - 24, C.blueSoft, false)
        end
        dxDrawText(cfg.kicker, cx, cy + 16, cx + cardW, cy + 38, C.blueSoft, 1, fontBold, "center", "center")
        dxDrawText(cfg.name, cx + 10, cy + 38, cx + cardW - 10, cy + 68, C.white, 1, fontTitle, "center", "center")
        if texPico[i] then
            local iw = math.floor(cardW * 0.62)
            dxDrawImage(cx + (cardW - iw) / 2, cy + 66, iw, iw, texPico[i], 0, 0, 0, tocolor(255, 255, 255, 255), false)
        end
        dxDrawText("Golpes / mineral: " .. cfg.hits, cx, cy + ch - 118, cx + cardW, cy + ch - 98, C.mute, 1, fontReg, "center", "center")
        dxDrawText("Vida util: " .. cfg.vida, cx, cy + ch - 98, cx + cardW, cy + ch - 78, C.mute, 1, fontReg, "center", "center")
        local btnH = math.floor(42 * scale)
        local by = cy + ch - 62
        if owned then
            rr(cx + 22, by, cardW - 44, btnH, tocolor(36, 110, 78, 235), 10)
            dxDrawText("EQUIPADO", cx + 22, by, cx + cardW - 22, by + btnH, C.white, 1, fontFat, "center", "center")
        else
            blueBtn(cx + 22, by, cardW - 44, btnH, money(cfg.price), "buy", cfg.id)
        end
    end

    local barY = y + h - 118
    local barH = math.floor(96 * scale)
    local half = math.floor((w - 64) / 2)
    rr(x + 24, barY, half - 8, barH, C.card, 12)
    rr(x + 32 + half, barY, half - 8, barH, C.card, 12)

    local hasEquip = state.pico > 0 and state.pico_vida > 0
    dxDrawText("Llevas encima", x + 36, barY + 8, x + 16 + half, barY + 30, C.mute, 1, fontSmall, "left", "center")
    if hasEquip then
        dxDrawText(picoName(state.pico), x + 36, barY + 28, x + 16 + half, barY + 52, C.white, 1, fontFat, "left", "center")
        dxDrawText("Vida " .. tostring(state.pico_vida) .. " / " .. tostring(state.pico_max), x + 36, barY + 50, x + 16 + half, barY + 70, C.gold, 1, fontBold, "left", "center")
        ghostBtn(x + half - 150, barY + 28, 130, 42, "Guardar pico", "storePico")
    else
        dxDrawText("Ningun pico en la mano", x + 36, barY + 34, x + 16 + half, barY + 62, C.mute2, 1, fontBold, "left", "center")
    end

    local hasStore = (state.stored_pico or 0) > 0 and (state.stored_pico_vida or 0) > 0
    local rx = x + 40 + half
    dxDrawText("Guardado con Hector", rx, barY + 8, x + w - 36, barY + 30, C.mute, 1, fontSmall, "left", "center")
    if hasStore then
        dxDrawText(picoName(state.stored_pico), rx, barY + 28, x + w - 170, barY + 52, C.white, 1, fontFat, "left", "center")
        dxDrawText("Vida " .. tostring(state.stored_pico_vida) .. " / " .. tostring(state.stored_pico_max), rx, barY + 50, x + w - 170, barY + 70, C.blueSoft, 1, fontBold, "left", "center")
        blueBtn(x + w - 166, barY + 28, 130, 42, "Sacar pico", "takePico")
    else
        dxDrawText("Sin pico en deposito", rx, barY + 34, x + w - 36, barY + 62, C.mute2, 1, fontBold, "left", "center")
    end
end

local function missionText(tpl)
    local parts = {}
    for _, k in ipairs(MATS) do
        local n = tpl[k] or 0
        if n > 0 then
            parts[#parts + 1] = n .. " de " .. Mineria.materiales[k].name
        end
    end
    return "Pica y entrega al jefe " .. table.concat(parts, ", ") .. "."
end

local function drawBoss()
    hits = {}
    local m = state.mission
    local w = math.floor(560 * scale)
    local h = m and math.floor(670 * scale) or math.floor(340 * scale)
    local x = (sw - w) / 2
    local y = (sh - h) / 2
    dxDrawRectangle(0, 0, sw, sh, C.dim, false)
    card(x, y, w, h, C.bg, 18)
    closeX(x + w - 50, y + 16)

    outlined("JORNADA DE MINERO", x + 28, y + 22, w - 80, 34, C.white, 1, fontTitle, "left", "center")

    if not m then
        local tpl = Mineria.misiones[state.pico] or Mineria.misiones[1]
        dxDrawText("Nivel: " .. tostring(tpl.label), x + 28, y + 62, x + w - 28, y + 90, C.greenTxt, 1, fontFat, "left", "center")
        dxDrawText(missionText(tpl), x + 28, y + 98, x + w - 28, y + 170, C.mute, 1, fontReg, "left", "top", false, true)
        blueBtn(x + 28, y + h - 78, w - 56, math.floor(48 * scale), "✓   Si", "mission")
        return
    end

    dxDrawText("Nivel: " .. tostring(m.label), x + 28, y + 62, x + w - 28, y + 90, C.greenTxt, 1, fontFat, "left", "center")
    dxDrawText("Lleva lo pedido. Lo extra se puede vender aparte.", x + 28, y + 92, x + w - 28, y + 116, C.mute, 1, fontSmall, "left", "center")

    local haveTotal, needTotal = missionNeedTotal(m)
    progressBar(x + 28, y + 126, w - 56, 12, needTotal > 0 and (haveTotal / needTotal) or 0, C.blueSoft)
    dxDrawText(haveTotal .. " / " .. needTotal, x + 28, y + 142, x + w - 28, y + 168, C.white, 1, fontFat, "right", "center")

    local yy = y + 176
    local rowH = math.floor(62 * scale)
    for _, k in ipairs(MATS) do
        local info = Mineria.materiales[k]
        local have = m.have[k] or 0
        local need = m.need[k] or 0
        local left = math.max(0, need - have)
        rr(x + 28, yy, w - 56, rowH - 8, C.card, 12)
        if texMat[k] then
            dxDrawImage(x + 40, yy + 10, 34, 34, texMat[k], 0, 0, 0, tocolor(255, 255, 255, 255), false)
        end
        dxDrawText(info.name, x + 84, yy + 6, x + w * 0.5, yy + 28, C.white, 1, fontFat, "left", "center")
        dxDrawText(left > 0 and ("Te faltan " .. left) or "Listo para entregar", x + 84, yy + 28, x + w * 0.55, yy + 50, left > 0 and C.mute or C.green, 1, fontSmall, "left", "center")
        local col = have >= need and C.green or C.white
        dxDrawText(have .. " / " .. need, x + w * 0.52, yy, x + w - 44, yy + rowH - 8, col, 1, fontCount, "right", "center")
        yy = yy + rowH
    end

    local btnH = math.floor(44 * scale)
    blueBtn(x + 28, y + h - 160, w - 56, btnH, "Entregar jornada", "turnin")
    ghostBtn(x + 28, y + h - 108, w - 56, math.floor(36 * scale), "Vender extras", "sell")
    rr(x + 28, y + h - 64, w - 56, math.floor(36 * scale), tocolor(90, 36, 42, 240), 8)
    dxDrawText("Renunciar jornada", x + 28, y + h - 64, x + w - 28, y + h - 28, tocolor(255, 170, 170, 255), 1, fontBold, "center", "center")
    hit(x + 28, y + h - 64, w - 56, math.floor(36 * scale), "cancel")
end

local function drawChest()
    hits = {}
    local w = math.floor(760 * scale)
    local h = math.floor(680 * scale)
    local x = (sw - w) / 2
    local y = (sh - h) / 2
    dxDrawRectangle(0, 0, sw, sh, C.dim, false)
    card(x, y, w, h, C.bg, 18)
    outlined("Cofre de minerales", x + 28, y + 18, w - 90, 36, C.white, 1, fontTitle, "left", "center")
    dxDrawText("Mira cuanto tienes de cada uno: ENCIMA es lo que llevas, GUARDADO es lo del cofre.", x + 28, y + 54, x + w - 28, y + 78, C.mute, 1, fontReg, "left", "center")
    closeX(x + w - 50, y + 16)

    local inner = w - 56
    local boxW = math.floor((inner - 16) / 2)
    local yy = y + 90
    local rowH = math.floor(138 * scale)
    local bh = math.floor(30 * scale)
    local bw = math.floor((boxW - 28) / 3)

    for _, k in ipairs(MATS) do
        local info = Mineria.materiales[k]
        local bag = state.bag[k] or 0
        local stored = state.chest[k] or 0
        rr(x + 28, yy, inner, rowH - 10, C.card, 14)

        if texMat[k] then
            dxDrawImage(x + 40, yy + 10, 28, 28, texMat[k], 0, 0, 0, tocolor(255, 255, 255, 255), false)
        end
        dxDrawText(info.name, x + 74, yy + 8, x + inner, yy + 38, C.white, 1, fontFat, "left", "center")

        local leftX = x + 40
        local rightX = x + 40 + boxW + 12
        local boxY = yy + 42
        local boxH = math.floor(78 * scale)

        rr(leftX, boxY, boxW, boxH, C.card2, 10)
        dxDrawText(tostring(bag), leftX, boxY + 2, leftX + boxW, boxY + 40, C.white, 1, fontCount, "center", "center")
        dxDrawText("ENCIMA", leftX, boxY + 36, leftX + boxW, boxY + 54, C.mute, 1, fontSmall, "center", "center")
        ghostBtn(leftX + 8, boxY + boxH - bh - 8, bw, bh, "Guardar 1", "chest", { mat = k, dir = "in", amount = 1 })
        ghostBtn(leftX + 12 + bw, boxY + boxH - bh - 8, bw, bh, "Guardar 5", "chest", { mat = k, dir = "in", amount = 5 })
        ghostBtn(leftX + 16 + bw * 2, boxY + boxH - bh - 8, bw + 10, bh, "Todo", "chest", { mat = k, dir = "in", amount = math.max(1, bag) })

        rr(rightX, boxY, boxW, boxH, C.card2, 10)
        dxDrawText(tostring(stored), rightX, boxY + 2, rightX + boxW, boxY + 40, C.blueSoft, 1, fontCount, "center", "center")
        dxDrawText("GUARDADO", rightX, boxY + 36, rightX + boxW, boxY + 54, C.blueSoft, 1, fontSmall, "center", "center")
        ghostBtn(rightX + 8, boxY + boxH - bh - 8, bw, bh, "Sacar 1", "chest", { mat = k, dir = "out", amount = 1 })
        ghostBtn(rightX + 12 + bw, boxY + boxH - bh - 8, bw, bh, "Sacar 5", "chest", { mat = k, dir = "out", amount = 5 })
        ghostBtn(rightX + 16 + bw * 2, boxY + boxH - bh - 8, bw + 10, bh, "Todo", "chest", { mat = k, dir = "out", amount = math.max(1, stored) })

        yy = yy + rowH
    end
end

local function wantRender()
    return ui or inZone or drop or nearWorld or nearKind
end

local function drawAll()
    if ui then
        if ui == "shop" then drawShop()
        elseif ui == "boss" then drawBoss()
        elseif ui == "chest" then drawChest()
        end
        return
    end
    if inZone or drop then
        drawHud()
        drawDrop()
    end
    if nearWorld then
        drawLabels()
        drawMineIcons()
    end
    if nearKind then
        local txt = nearKind == "cofre" and "Usa E para abrir el cofre." or "Usa E para hablar."
        local w = math.floor(280 * scale)
        local h = math.floor(38 * scale)
        local x = (sw - w) / 2
        local y = sh * 0.78
        card(x, y, w, h, tocolor(12, 14, 18, 220), 8)
        outlined(txt, x, y, w, h, C.white, 1, fontBold, "center", "center")
    end
end

function ensureHud()
    local want = wantRender()
    if want and not renderOn then
        addEventHandler("onClientRender", root, drawAll, true, "low-9999")
        renderOn = true
        labelsOn = true
        hudOn = true
    elseif not want and renderOn then
        removeEventHandler("onClientRender", root, drawAll)
        renderOn = false
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(function()
        nearKind = closestKind()
        local px, py, pz = getElementPosition(localPlayer)
        local function near(x, y, z, d)
            return getDistanceBetweenPoints3D(px, py, pz, x, y, z) < d
        end
        nearWorld = near(Mineria.npcs.vendedor.x, Mineria.npcs.vendedor.y, Mineria.npcs.vendedor.z, Mineria.label_dist)
            or near(Mineria.npcs.jefe.x, Mineria.npcs.jefe.y, Mineria.npcs.jefe.z, Mineria.label_dist)
            or near(Mineria.cofre.x, Mineria.cofre.y, Mineria.cofre.z, Mineria.label_dist)
        if not nearWorld then
            local iconD = Mineria.icon_dist or 38
            for _, z in ipairs(Mineria.zonas) do
                if near(z.x, z.y, z.z, iconD) then
                    nearWorld = true
                    break
                end
            end
        end
        if drop and getTickCount() - drop.t > Mineria.drop_ms then
            drop = false
        end
        ensureHud()
    end, 400, 0)
end)

local function clickUI(cx, cy)
    for i = #hits, 1, -1 do
        local h = hits[i]
        if cx >= h.x and cx <= h.x + h.w and cy >= h.y and cy <= h.y + h.h then
            if h.action == "close" then closeUI()
            elseif h.action == "buy" then triggerServerEvent("mineria:buy", localPlayer, h.extra)
            elseif h.action == "storePico" then triggerServerEvent("mineria:storePico", localPlayer)
            elseif h.action == "takePico" then triggerServerEvent("mineria:takePico", localPlayer)
            elseif h.action == "mission" then triggerServerEvent("mineria:mission", localPlayer)
            elseif h.action == "turnin" then triggerServerEvent("mineria:turnin", localPlayer)
            elseif h.action == "cancel" then triggerServerEvent("mineria:cancel", localPlayer)
            elseif h.action == "sell" then triggerServerEvent("mineria:sellExtra", localPlayer)
            elseif h.action == "chest" then
                triggerServerEvent("mineria:chestMove", localPlayer, h.extra.mat, h.extra.dir, h.extra.amount)
            end
            return true
        end
    end
    return false
end

addEventHandler("onClientClick", root, function(btn, st, cx, cy)
    if btn ~= "left" or st ~= "down" or not ui then return end
    if clickUI(cx, cy) then cancelEvent() end
end)

addEventHandler("onClientKey", root, function(key, down)
    if not down then return end
    if key == "escape" and ui then
        closeUI()
        cancelEvent()
        return
    end
    if key ~= "e" then return end
    if ui then return end
    if isChatBoxInputActive() or isConsoleActive() then return end

    local kind = closestKind()
    if kind then
        triggerServerEvent("mineria:open", localPlayer, kind)
        cancelEvent()
        return
    end
    if not inZone then return end
    if mining or getTickCount() < picoBusyUntil then return end
    if getPedWeapon(localPlayer) ~= Mineria.shovel_weapon then
        setPedWeaponSlot(localPlayer, 1)
        if getPedWeapon(localPlayer) ~= Mineria.shovel_weapon then
            return
        end
    end
    mining = true
    playPicoSound()
    setPedAnimation(localPlayer, "BASEBALL", "Bat_4", 700, false, true, false, false)
    triggerServerEvent("mineria:hit", localPlayer)
    setTimer(function()
        if isElement(localPlayer) then
            setPedAnimation(localPlayer, false)
        end
    end, 720, 1)
    cancelEvent()
end)

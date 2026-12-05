local RED = tocolor(239, 28, 49)
local GREEN = tocolor(25, 200, 107)
local TEXT = tocolor(242, 244, 245)
local MUTED = tocolor(174, 179, 189)
local DIM = tocolor(109, 118, 130)

local function px(v)
    return v / 1920 * sx
end

local function py(v)
    return v / 1080 * sy
end

local function hit(x, y, w, h)
    return isCursorOn(px(x), py(y), px(w), py(h))
end

local L = {
    slotX = 72, slotY = 228, slotW = 400, slotH = 72, slotGap = 12,
    panelX = 1420, panelY = 150, panelW = 440, panelH = 760,
    innerX = 1448, innerW = 384,
    actionY = 836, actionH = 48,
}

local FORM = {
    name = { y = 292, h = 48 },
    age = { y = 372, h = 48 },
    gender = { y = 454, h = 44 },
    skin = { y = 530, h = 34 },
    color = { y = 596, h = 44 },
    country = { y = 674, h = 48 },
}

local function slotRect(i)
    local y = L.slotY + (i - 1) * (L.slotH + L.slotGap)
    return L.slotX, y, L.slotW, L.slotH
end

local function newRect()
    local y = L.slotY + (#state.characters * (L.slotH + L.slotGap))
    return L.slotX, y, L.slotW, 48
end

local function image(file, x, y, w, h, alpha)
    dxDrawImage(px(x), py(y), px(w), py(h), file, 0, 0, 0, tocolor(255, 255, 255, alpha or 255), true)
end

local function text(str, x, y, w, h, color, font, ax, ay, wrap)
    dxDrawText(tostring(str or ""), px(x), py(y), px(x + w), py(y + h), color, 1, font or fontText, ax or "left", ay or "center", true, wrap and true or false, true)
end

local function caption(str, y)
    text(str, L.innerX, y, L.innerW, 18, DIM, fontValue, "left", "center")
end

local function drawChoice(id1, id2, label1, label2, current, y, h)
    local gap = 12
    local half = (L.innerW - gap) / 2
    local x2 = L.innerX + half + gap
    image("files/btn_ghost.png", L.innerX, y, half, h, current == 1 and 255 or 170)
    image("files/btn_ghost.png", x2, y, half, h, current == 2 and 255 or 170)
    text(label1, L.innerX, y, half, h, current == 1 and TEXT or DIM, fontText, "center", "center")
    text(label2, x2, y, half, h, current == 2 and TEXT or DIM, fontText, "center", "center")
    local markX = current == 1 and L.innerX or x2
    dxDrawRectangle(px(markX + 18), py(y + h - 3), px(half - 36), math.max(1, py(2)), RED, true)
    if hit(L.innerX, y, half, h) then state.hoverCreate = id1 end
    if hit(x2, y, half, h) then state.hoverCreate = id2 end
end

local function drawField(id, y, h, value, placeholder)
    local focus = createData.focus == id
    image(focus and "files/field_on.png" or "files/field.png", L.innerX, y, L.innerW, h)
    local shown = value ~= "" and value or placeholder
    text(shown, L.innerX + 16, y, L.innerW - 32, h, value ~= "" and TEXT or DIM, fontText, "left", "center")
    if focus and (getTickCount() % 1000) < 550 then
        local tw = dxGetTextWidth(value, 1, fontText or "default-bold")
        dxDrawRectangle(px(L.innerX + 16) + tw + 2, py(y + 14), math.max(1, px(1)), py(math.max(8, h - 28)), TEXT, true)
    end
    if hit(L.innerX, y, L.innerW, h) then
        state.hoverCreate = id
    end
end

local function drawFicha(c)
    image("files/panel.png", L.panelX, L.panelY, L.panelW, L.panelH)
    text("FICHA", L.innerX, 178, L.innerW, 20, RED, fontText, "left", "center")
    local nombre = c.characterName
    local col = TEXT
    if tonumber(c.ck2) == 1 then
        nombre = "[CK2] " .. nombre
        col = RED
    end
    text(nombre, L.innerX, 206, L.innerW, 44, col, fontDisplay or fontTitle, "left", "center")
    if c.lastLogin and tostring(c.lastLogin) ~= "" and tostring(c.lastLogin) ~= "nil" then
        text("Ultima vez   " .. tostring(c.lastLogin), L.innerX, 254, L.innerW, 20, MUTED, fontValue, "left", "center")
    end

    local rows = {
        { "EFECTIVO", "$" .. formatNumber(c.money or 0), true },
        { "BANCO", "$" .. formatNumber(c.bankmoney or 0), true },
        { "IDENTIDAD", "#" .. tostring(c.characterID) .. "    ·    " .. (tonumber(c.genero) == 1 and "Hombre" or "Mujer"), false },
        { "NACIONALIDAD", tostring(c.country or "N/A"), false },
        { "EDAD", tostring(c.edad or 0) .. " años", false },
    }
    local y = 292
    for _, row in ipairs(rows) do
        image("files/row.png", L.innerX, y, L.innerW, 56)
        text(row[1], L.innerX + 16, y + 6, L.innerW - 32, 20, DIM, fontValue, "left", "center")
        text(row[2], L.innerX + 16, y + 26, L.innerW - 32, 24, row[3] and GREEN or TEXT, fontText, "left", "center")
        y = y + 66
    end

    local blocked = tonumber(c.ck2) == 1
    local hover = hit(L.innerX, L.actionY, L.innerW, L.actionH)
    if hover then state.playHover = true end
    image("files/btn.png", L.innerX, L.actionY, L.innerW, L.actionH, blocked and 110 or 255)
    text(blocked and "NO DISPONIBLE" or "JUGAR", L.innerX, L.actionY, L.innerW, L.actionH, TEXT, fontText, "center", "center")
end

local function drawCrear()
    image("files/panel.png", L.panelX, L.panelY, L.panelW, L.panelH)
    text("REGISTRO", L.innerX, 178, L.innerW, 20, RED, fontText, "left", "center")
    text("NUEVO PERSONAJE", L.innerX, 204, L.innerW, 40, TEXT, fontDisplay or fontTitle, "left", "center")
    text("Completa los datos para entrar a la ciudad.", L.innerX, 246, L.innerW, 22, MUTED, fontValue, "left", "center")

    caption("NOMBRE Y APELLIDO", FORM.name.y - 22)
    drawField("name", FORM.name.y, FORM.name.h, createData.name, "Nombre Apellido")
    caption("EDAD", FORM.age.y - 22)
    drawField("age", FORM.age.y, FORM.age.h, createData.age, "18")

    caption("GENERO", FORM.gender.y - 22)
    drawChoice("gender1", "gender2", "HOMBRE", "MUJER", createData.gender, FORM.gender.y, FORM.gender.h)

    caption("TONO DE PIEL", FORM.skin.y - 22)
    local swGap = 10
    local swW = math.floor((L.innerW - swGap * 5) / 6)
    for i, rgb in ipairs(SKINTONE_SWATCHES) do
        local swX = L.innerX + (i - 1) * (swW + swGap)
        dxDrawRectangle(px(swX), py(FORM.skin.y), px(swW), py(FORM.skin.h), tocolor(rgb[1], rgb[2], rgb[3], 255), true)
        if createData.skintone == i then
            local t = 2
            dxDrawRectangle(px(swX), py(FORM.skin.y), px(swW), math.max(1, py(t)), RED, true)
            dxDrawRectangle(px(swX), py(FORM.skin.y + FORM.skin.h - t), px(swW), math.max(1, py(t)), RED, true)
            dxDrawRectangle(px(swX), py(FORM.skin.y), math.max(1, px(t)), py(FORM.skin.h), RED, true)
            dxDrawRectangle(px(swX + swW - t), py(FORM.skin.y), math.max(1, px(t)), py(FORM.skin.h), RED, true)
        end
        if hit(swX, FORM.skin.y, swW, FORM.skin.h) then
            state.hoverCreate = "skintone_" .. i
        end
    end

    caption("APARIENCIA", FORM.color.y - 22)
    drawChoice("color1", "color2", "BLANCO", "NEGRO", createData.color, FORM.color.y, FORM.color.h)

    caption("PAIS DE ORIGEN", FORM.country.y - 22)
    local abierto = createData.countryOpen
    image(abierto and "files/field_on.png" or "files/field.png", L.innerX, FORM.country.y, L.innerW, FORM.country.h)
    text(createData.country or "Seleccionar", L.innerX + 16, FORM.country.y, L.innerW - 48, FORM.country.h, createData.country and TEXT or DIM, fontText, "left", "center")
    text(abierto and "-" or "+", L.innerX + L.innerW - 36, FORM.country.y, 24, FORM.country.h, MUTED, fontText, "center", "center")
    if hit(L.innerX, FORM.country.y, L.innerW, FORM.country.h) then
        state.hoverCreate = "country_toggle"
    end

    if abierto then
        local listY = FORM.country.y + FORM.country.h + 6
        local itemH = 36
        local visible = 5
        image("files/list.png", L.innerX, listY, L.innerW, itemH * visible)
        for i = 1, #countries do
            local iy = listY + (i - 1 - createData.countryScroll) * itemH
            if iy >= listY and iy <= listY + itemH * (visible - 1) then
                local selected = createData.country == countries[i]
                if hit(L.innerX, iy, L.innerW, itemH) then
                    dxDrawRectangle(px(L.innerX), py(iy), px(L.innerW), py(itemH), tocolor(255, 255, 255, 16), true)
                    state.hoverCreate = "country_" .. i
                end
                text(countries[i], L.innerX + 16, iy, L.innerW - 32, itemH, selected and TEXT or MUTED, fontText, "left", "center")
            end
        end
    else
        image("files/btn.png", L.innerX, L.actionY, L.innerW, L.actionH)
        text("CREAR PERSONAJE", L.innerX, L.actionY, L.innerW, L.actionH, TEXT, fontText, "center", "center")
        if hit(L.innerX, L.actionY, L.innerW, L.actionH) then
            state.hoverCreate = "confirm"
        end
    end
end

local function drawAviso()
    if not aviso.activa then return end
    local now = getTickCount()
    if now > aviso.t1 then
        aviso.activa = false
        return
    end
    local dur = math.max(1, aviso.t1 - aviso.t0)
    local t = now - aviso.t0
    local fade = math.min(1, t / 180) * (t > dur - 280 and (1 - math.min(1, (t - (dur - 280)) / 280)) or 1)
    local a = math.floor(255 * fade)
    if a < 1 then return end
    local x, y, w, h = 730, 980, 460, 52
    image("files/toast.png", x, y, w, h, a)
    local marca, mr, mg, mb = "ERROR", 239, 28, 49
    if aviso.tipo == "success" then
        marca, mr, mg, mb = "LISTO", 25, 200, 107
    elseif aviso.tipo == "warning" or aviso.tipo == "info" then
        marca, mr, mg, mb = "AVISO", 201, 162, 74
    end
    text(marca, x + 16, y, 84, h, tocolor(mr, mg, mb, a), fontText, "left", "center")
    text(aviso.texto, x + 104, y + 6, w - 120, h - 12, tocolor(236, 238, 241, a), fontValue, "left", "center", true)
end

renderSelector = function()
    enforceSelectorPlayerHidden()

    local currentSx, currentSy = guiGetScreenSize()
    if currentSx ~= lastSx or currentSy ~= lastSy then
        sx, sy = currentSx, currentSy
        lastSx, lastSy = sx, sy
        updateFonts()
    end

    state.hoverSlot = nil
    state.hoverCreate = nil
    state.playHover = false

    dxDrawImage(0, 0, sx, sy, "files/bg_shadow.png", 0, 0, 0, tocolor(255, 255, 255, 255), true)

    text("COLOMBIA REALS", 72, 56, 480, 18, RED, fontText, "left", "center")
    text("SELECCIONAR", 72, 78, 560, 40, TEXT, fontDisplay or fontTitle, "left", "center")
    text("PERSONAJE", 72, 116, 560, 40, TEXT, fontDisplay or fontTitle, "left", "center")
    text("Elige con quien entras a la ciudad.", 72, 162, 480, 22, MUTED, fontValue, "left", "center")

    for i, v in ipairs(state.characters) do
        local x, y, w, h = slotRect(i)
        local hover = hit(x, y, w, h)
        if hover then state.hoverSlot = i end
        local selected = state.selected == i and not state.creating
        image(selected and "files/slot_on.png" or "files/slot.png", x, y, w, h, (hover or selected) and 255 or 210)
        local nombre = v.characterName
        local col = TEXT
        if tonumber(v.ck2) == 1 then
            nombre = "[CK2] " .. nombre
            col = RED
        end
        text(nombre, x + 22, y + 8, w - 44, 30, col, fontText, "left", "center")
        text("#" .. tostring(v.characterID), x + 22, y + 36, w - 44, 22, MUTED, fontValue, "left", "center")
    end

    if #state.characters < 3 then
        local x, y, w, h = newRect()
        local hover = hit(x, y, w, h)
        if hover then state.hoverSlot = "create" end
        image(state.creating and "files/slot_on.png" or "files/slot.png", x, y, w, h, (hover or state.creating) and 255 or 200)
        text("NUEVO PERSONAJE", x, y, w, h, TEXT, fontText, "center", "center")
    end

    if state.creating then
        drawCrear()
    elseif state.selected and state.characters[state.selected] then
        drawFicha(state.characters[state.selected])
    elseif #state.characters == 0 then
        image("files/panel.png", L.panelX, L.panelY, L.panelW, L.panelH)
        text("REGISTRO", L.innerX, 178, L.innerW, 20, RED, fontText, "left", "center")
        text("SIN PERSONAJES", L.innerX, 214, L.innerW, 40, TEXT, fontDisplay or fontTitle, "left", "center")
        text("Crea el primero para entrar a la ciudad.", L.innerX, 262, L.innerW, 24, MUTED, fontValue, "left", "center")
    end

    drawAviso()

    if state.selected and not state.creating then
        updateCamera(state.selected)
    end
end

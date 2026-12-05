--[[ Recuadros UV por zona + catálogo del taller. ]]

VEH_STICKER_POS = {
    door  = { min = { 0.12, 0.12 }, max = { 0.38, 0.42 } },
    door2 = { min = { 0.50, 0.12 }, max = { 0.78, 0.42 } },
    hood  = { min = { 0.06, 0.46 }, max = { 0.40, 0.84 } },
    roof  = { min = { 0.36, 0.46 }, max = { 0.80, 0.90 } },
    rear  = { min = { 0.62, 0.08 }, max = { 0.94, 0.40 } },
    full  = { min = { 0.00, 0.00 }, max = { 1.00, 1.00 } },
}

VEH_STICKER_MAX_LAYERS = 6
VEH_STICKER_TITLE_ID = 100

VEH_STICKERS = {
    { id = 1,  name = "Garras negras", file = "img/01_garras.png", mix = 0.90, bright = 1.0 },
    { id = 5,  name = "Garras Monster", file = "img/05_monster.png", mix = 0.90, bright = 1.05, keyDark = true },
    { id = 7,  name = "Líneas rojas", file = "img/07_rojas.png", mix = 0.90, bright = 1.0, keyDark = true },
    { id = 11, name = "Garras rojas", file = "img/11_garras_rojas.png", mix = 0.95, bright = 1.08 },
    { id = 12, name = "Líneas negras", file = "img/07_rojas.png", mix = 0.92, bright = 1.0, blacken = true, keyDark = true },
    { id = 13, name = "Camo verde", file = "img/13_camo_verde.png", mix = 0.72, bright = 1.0, fullBody = true, tile = 3.2, kind = "camo" },
    { id = 14, name = "Camo rojo", file = "img/14_camo_rojo.png", mix = 0.72, bright = 1.0, fullBody = true, tile = 3.2, kind = "camo" },
    { id = 15, name = "Camo azul", file = "img/15_camo_azul.png", mix = 0.72, bright = 1.0, fullBody = true, tile = 3.2, kind = "camo" },
    { id = 100, name = "Título", file = "", mix = 0.95, bright = 1.0, kind = "title" },
}

VEH_STICKERS_MECA = { 5, 1, 11, 7, 12, 13, 14, 15, 100 }

function VehSticker_byId(id)
    id = tonumber(id)
    if not id then
        return nil
    end
    for i = 1, #VEH_STICKERS do
        if VEH_STICKERS[i].id == id then
            return VEH_STICKERS[i]
        end
    end
    return nil
end

function VehSticker_count()
    return #VEH_STICKERS
end

function VehSticker_isMeca(id)
    id = tonumber(id)
    if not id then
        return false
    end
    for i = 1, #VEH_STICKERS_MECA do
        if VEH_STICKERS_MECA[i] == id then
            return true
        end
    end
    return false
end

function VehSticker_pos(name)
    return VEH_STICKER_POS[name or "door"] or VEH_STICKER_POS.door
end

function VehSticker_normLayer(layer)
    if type(layer) ~= "table" then
        return nil
    end
    local id = tonumber(layer.id) or 0
    if id == 0 then
        return nil
    end
    local def = VehSticker_byId(id)
    if not def then
        return nil
    end
    local pos = tostring(layer.pos or "door")
    if not VEH_STICKER_POS[pos] then
        pos = def.fullBody and "full" or "door"
    end
    if def.fullBody then
        pos = "full"
    end
    local text = tostring(layer.text or "")
    if def.kind == "title" then
        text = text:gsub("[^%w%s%-%_%.áéíóúÁÉÍÓÚñÑ]", "")
        text = text:sub(1, 12)
        if text == "" then
            return nil
        end
    end
    return {
        id = id,
        kind = def.kind or "decal",
        text = text,
        ox = math.max(-0.55, math.min(0.55, tonumber(layer.ox) or 0)),
        oy = math.max(-0.55, math.min(0.55, tonumber(layer.oy) or 0)),
        sc = math.max(0.4, math.min(2.4, tonumber(layer.sc) or 1)),
        pos = pos,
    }
end

function VehSticker_normLayers(list)
    local out = {}
    if type(list) ~= "table" then
        return out
    end
    for i = 1, math.min(VEH_STICKER_MAX_LAYERS, #list) do
        local n = VehSticker_normLayer(list[i])
        if n then
            out[#out + 1] = n
        end
    end
    return out
end

--[[ Skins Tavor/M4 (mismas que AK) + gafas GTA. ]]

PD_RIFLE = {
    WEAPON_ID = 31,
    MODEL_ID = 356,
    DATA_M4 = "m4skin",
    DATA_TAVOR = "tavorskin",
    TEX_FALLBACK = { "wood", "upper", "PBS" },
}

PD_RIFLE.SKINS = {
    { id = 0,  key = "default",  label = "Original" },
    { id = 1,  key = "brazil",   label = "Bandera de Brasil" },
    { id = 2,  key = "colombia", label = "Bandera de Colombia" },
    { id = 3,  key = "juguete",  label = "Juguete (rosa/cyan)" },
    { id = 4,  key = "juguete2", label = "Juguete 2" },
    { id = 5,  key = "oro",      label = "Unicolor oro" },
    { id = 6,  key = "rojo",     label = "Unicolor rojo" },
    { id = 7,  key = "azul",     label = "Unicolor azul" },
    { id = 8,  key = "verde",    label = "Unicolor verde" },
    { id = 9,  key = "rosa",     label = "Unicolor rosa" },
    { id = 10, key = "blanco",   label = "Unicolor blanco" },
    { id = 11, key = "negro",    label = "Unicolor negro" },
    { id = 12, key = "morado",   label = "Unicolor morado" },
    { id = 13, key = "naranja",  label = "Unicolor naranja" },
    { id = 14, key = "cyan",     label = "Unicolor cyan" },
    { id = 15, key = "camo",     label = "Camuflaje militar" },
}

PD_RIFLE.GLASSES = {
    { id = 44, name = "Gafas nocturnas" },
    { id = 45, name = "Gafas infrarrojas" },
}

PD_RIFLE.MARKERS = {
    pd = {
        enabled = true,
        title = "ARMERÍA PD",
        faction = 1,
        x = 251.1806640625,
        y = 113.515625,
        z = 1003.21875,
        interior = 10,
        dimension = 981,
        size = 1.5,
    },
    ejc = {
        enabled = true,
        title = "ARMERÍA EJÉRCITO",
        faction = 13,
        x = 245.869140625,
        y = 143.060546875,
        z = 1003.0234375,
        interior = 3,
        dimension = 1771,
        size = 1.5,
    },
}

function PDRifle_byKey(key)
    key = tostring(key or "default"):lower()
    if key == "" or key == "0" or key == "off" then
        key = "default"
    end
    for i = 1, #PD_RIFLE.SKINS do
        if PD_RIFLE.SKINS[i].key == key then
            return PD_RIFLE.SKINS[i]
        end
    end
    return PD_RIFLE.SKINS[1]
end

function PDRifle_texPath(key, texName)
    return ":ak_skins/textures/" .. tostring(key) .. "/" .. tostring(texName) .. ".png"
end

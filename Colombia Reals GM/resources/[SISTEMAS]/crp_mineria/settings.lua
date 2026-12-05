--[[
    crp_mineria — El Corona, Los Santos
    Todo lo ajustable vive aqui.
]]

Mineria = {
    money_format = true,
}

-- Jornada: ~17 min pico 1, ~14 min pico 2, ~11 min pico 3 (media ~14).
-- Pago de entrega: 23M / 25M / 27M. Precio de picos: 2M / 7M / 19M.
Mineria.picos = {
    {
        id = 1,
        name = "Pico Desgastado",
        kicker = "NIVEL 1",
        price = 2000000,
        hits = 14,
        cooldown = 2600,
        vida = 400,
        probs = { carbon = 48, hierro = 30, oro = 15, gema = 7 },
    },
    {
        id = 2,
        name = "Pico Reforzado",
        kicker = "NIVEL 2",
        price = 7000000,
        hits = 13,
        cooldown = 2550,
        vida = 780,
        probs = { carbon = 45, hierro = 30, oro = 17, gema = 8 },
    },
    {
        id = 3,
        name = "Pico de Maestro",
        kicker = "NIVEL 3",
        price = 19000000,
        hits = 11,
        cooldown = 2400,
        vida = 1080,
        probs = { carbon = 38, hierro = 30, oro = 20, gema = 12 },
    },
}

Mineria.materiales = {
    carbon = { name = "Carbon",    pay = 500000,  color = { 160, 160, 165 } },
    hierro = { name = "Hierro",    pay = 800000,  color = { 190, 195, 200 } },
    oro    = { name = "Oro",       pay = 2000000, color = { 240, 190, 60 } },
    gema   = { name = "Gema Rara", pay = 5000000, color = { 70, 180, 255 } },
}

Mineria.doble_chance = 12

Mineria.misiones = {
    [1] = { label = "principiante", carbon = 6, hierro = 5, oro = 3, gema = 2 }, -- 23.000.000
    [2] = { label = "intermedio",   carbon = 6, hierro = 5, oro = 4, gema = 2 }, -- 25.000.000
    [3] = { label = "experto",      carbon = 4, hierro = 5, oro = 3, gema = 3 }, -- 27.000.000
}

Mineria.npcs = {
    vendedor = {
        title = "HECTOR HERNANDEZ",
        sub = "Vendedor De Picos",
        skin = 27,
        x = 1805.7890625,
        y = -2004.244140625,
        z = 13.540446281433,
        rot = 90.685272216797,
        interior = 0,
        dimension = 0,
    },
    jefe = {
        title = "CARLOS MENDOZA",
        sub = "Jefe De Mina",
        skin = 147,
        x = 1786.3781738281,
        y = -1999.2180175781,
        z = 14.268307685852,
        rot = 274.75854492188,
        interior = 0,
        dimension = 0,
    },
}

Mineria.cofre = {
    title = "COFRE",
    sub = "Almacen de minerales",
    x = 1785.693359375,
    y = -2006.853515625,
    z = 13.492142677307,
    rot = 274.9013671875,
    interior = 0,
    dimension = 0,
    object = 1271,
}

-- Cuadros de 5x5 centrados en cada pos de picar
Mineria.zonas = {
    { x = 1798.41796875,   y = -1992.4866943359, z = 14.963299751282, size = 5, h = 6 },
    { x = 1800.0788574219, y = -1999.5748291016, z = 14.880309104919, size = 5, h = 6 },
    { x = 1791.517578125,  y = -2011.208984375,  z = 15.820936203003, size = 5, h = 6 },
    { x = 1796.0751953125, y = -1977.1999511719, z = 14.421248435974, size = 5, h = 6 },
    { x = 1789.412109375,  y = -1984.9755859375, z = 13.524795532227, size = 5, h = 6 },
}
Mineria.icon_dist = 38

Mineria.interact = 2.4
Mineria.label_dist = 22
Mineria.drop_ms = 3000
Mineria.shovel_weapon = 8
Mineria.pico_model = 339
Mineria.pico_sound_ms = 2000

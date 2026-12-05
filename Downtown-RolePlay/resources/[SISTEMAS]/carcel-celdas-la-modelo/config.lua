--[[
  Celdas cárcel La Modelo: 2 filas x 8 celdas, 2 pisos.
  Kit extraído de crp_objetos_saved (uids 36-46 fila 1, 47-54 fila 2).
]]

-- UIDs en crp_objetos_saved que pasaron al .map (puertas 1492)
-- Zona de puertas 1491/1492 del mapa (solo facciones 1 y 13 vía cr_puertas_1492)
-- Perímetro cárcel La Modelo (si sales sin cumplir condena → vuelves a tu celda)
ConfigCeldasPrisonZone = {
    interior = 0,
    dimension = 0,
    minX = 3031.171875,
    maxX = 3114.6103515625,
    minY = -2014.8369140625,
    maxY = -1846.8984375,
    minZ = 10.5,
    maxZ = 17.8,
    evasionPenaltyMinutes = 20,
}

ConfigCeldasDoorZone = {
    id = "celdas_la_modelo",
    interior = 0,
    dimension = 0,
    -- Esquinas piso 1: (3109.53,-1889.33), (3076.38,-1889.76), (3077.67,-1849.44), (3108.33,-1849.26)
    minX = 3076.38,
    maxX = 3109.53,
    minY = -1889.77,
    maxY = -1849.25,
    minZ = 10.5,
    maxZ = 17.8,
    allowedFactions = { 1, 13 },
    defaultLocked = true,
    restrictPush = true,
}

ConfigCeldasArrest = {
    interior = 0,
    dimension = 0,
    preferFloor = 0,
    -- Ajuste fino del checkpoint (izquierda / abajo)
    markerOffset = { x = -0.72, y = 0, z = -0.22 },
    bedOffset = { x = 0.05, y = 0, z = 0.28 },
    bedRotOffset = 90,
    -- BED_In_L solo una vez; luego idle acostado
    lieAnimationEnter = { block = "INT_HOUSE", anim = "BED_In_L", duration = 2800 },
    lieAnimationIdle = { block = "INT_HOUSE", anim = "BED_Loop_L" },
}

ConfigCeldasDoorDbUids = {
    149, 155, 156, 158, 159, 161, 162, 163, 164, 165, 166, 167, 168, 169,
    170, 171, 172, 173, 174, 175, 176, 177, 178, 179, 180, 181, 182, 183,
    184, 185, 215, 217, 218, 219, 220,
}

ConfigCeldas = {
    interior = 0,
    dimension = 0,

    cellCount = 8,
    -- Z esquinas de celda piso 1 (coordenadas que marcaste en juego)
    floor1CellZ = 11.111769676208,
    floor1MarkerZ = 11.115891456604,
    -- Referencia kit piso 1 (offsets dz en kitRow1/2)
    floor1ZRef = 10.35,
    floor2Z = 16.322895050049,
    floor2MarkerZ = 16.322895050049,

    -- Centros eje Y de la celda 1 y celda 8 (fila larga)
    row1 = {
        centerX = 3106.2055,
        cellYStart = -1886.19625,
        cellYEnd = -1851.1955,
        kitRefX = 3106.2055,
        kitRefY = -1886.19625,
    },

    row2 = {
        centerX = 3079.776,
        cellYStart = -1886.259,
        cellYEnd = -1851.1955,
        kitRefX = 3079.776,
        kitRefY = -1886.259,
    },

    -- 8 piezas por celda (offsets desde kitRef de cada fila)
    kitRow1 = {
        { model = 941,  dx = -1.8329, dy = 1.23345,  dz = 0.221769, rx = 2.0734863, ry = 0, rz = 270.88354 },
        { model = 1812, dx = 0.0433,  dy = 1.43435,  dz = -0.222244, rx = 0, ry = 1.7998657, rz = 275.31018 },
        { model = 2514, dx = 2.0494,  dy = -1.97145, dz = -0.223234, rx = 0, ry = 359.99988, rz = 271.80011 },
        { model = 2813, dx = -1.8688, dy = 0.13895,  dz = 0.691756, rx = 0, ry = 0, rz = 0 },
        { model = 2812, dx = 2.0902,  dy = -0.08815, dz = -0.238231, rx = 0, ry = 0, rz = 109.79996 },
        { model = 2524, dx = 2.0728,  dy = -0.51205, dz = -0.22523, rx = 0, ry = 359.99988, rz = 272.43018 },
        { model = 2672, dx = 0.3135,  dy = -1.00185, dz = 0.052771, rx = 0, ry = 0, rz = 0 },
        { model = 1767, dx = -0.4955, dy = 1.66435,  dz = -0.093232, rx = 0, ry = 0, rz = 271.80017 },
    },

    kitRow2 = {
        { model = 941,  dx = 1.8795,  dy = 1.3972,  dz = 0.176769, rx = 0, ry = 0, rz = 268.2002 },
        { model = 1812, dx = -0.0436, dy = 1.8454,  dz = -0.228232, rx = 0, ry = 0, rz = 89.999817 },
        { model = 2514, dx = -1.9598, dy = -1.9886, dz = -0.27023, rx = 0, ry = 358.20001, rz = 91.799805 },
        { model = 2524, dx = -2.0094, dy = -1.3239, dz = -0.234236, rx = 0, ry = 0, rz = 91.799927 },
        { model = 2813, dx = 1.8778,  dy = 0.545,   dz = 0.652767, rx = 0, ry = 0, rz = 243.00049 },
        { model = 1767, dx = 0.3932,  dy = 1.0522,  dz = -0.363232, rx = 0, ry = 1.7999878, rz = 80.999817 },
        { model = 2812, dx = -1.9252, dy = 0.4876,  dz = -0.232232, rx = 0, ry = 0, rz = 61.19989 },
        { model = 2672, dx = -0.0245, dy = -0.7613, dz = 0.062767, rx = 0, ry = 0, rz = 43.199951 },
    },
}

--[[
  PuertasPack — config unificada
  access:
    { type = "faction", ids = { 1, 5 } }
    { type = "character", ids = { 5992 } }
    { type = "password", value = "250380" }
  objects: closed/open = { x, y, z, rx, ry, rz }
  syncGroup = true → un toggle mueve todos los objects del entry
]]

DoorsConfig = {
    -- ===================== Facciones estándar (980) =====================
    {
        id = "ballas",
        name = "Puerta Ballas",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 36 } },
        objects = {
            { model = 980, closed = { 1030.0322265625, -357.9658203125, 75.868746948242, 0, 0, 180 },
                           open   = { 1030.0322265625, -357.9658203125, 70.368746948242, 0, 0, 180 } },
        },
    },
    {
        id = "cdm",
        name = "Puerta CDM",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 63 } },
        objects = {
            { model = 980, closed = { 2831.787, -2136.086, 12.599, 0, 0, 55.012 },
                           open   = { 2831.787, -2136.086, 7.199, 0, 0, 55.012 } },
        },
    },
    {
        id = "cjng",
        name = "Puerta CJNG",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 70 } },
        objects = {
            { model = 980, closed = { 2967.036, -1084.220, 19.881, 0, 0, 270 },
                           open   = { 2967.036, -1084.220, 14.581, 0, 0, 270 } },
        },
    },
    {
        id = "cocacola",
        name = "Puerta Coca-Cola",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 9 } },
        objects = {
            { model = 980, closed = { 1811.708, -2072.488, 14.754, 0, 0, 270.343 },
                           open   = { 1811.708, -2072.488, 9.354, 0, 0, 270.343 } },
        },
    },
    {
        id = "prosegur",
        name = "Puerta Prosegur",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 22 } },
        objects = {
            { model = 980, closed = { 1534.823, -1033.288, 25.875, 0, 0, 155 },
                           open   = { 1534.823, -1033.288, 19.975, 0, 0, 155 } },
        },
    },
    {
        id = "quipitos",
        name = "Puerta Quipitos",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 39 } },
        objects = {
            { model = 980, closed = { 1158.605, -2514.012, 20.469, 0, 0, 151.012 },
                           open   = { 1158.605, -2514.012, 15.269, 0, 0, 151.012 } },
        },
    },
    {
        id = "avianca",
        name = "Puerta Avianca",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 26 } },
        objects = {
            { model = 980, closed = { 1961.534, -2189.746, 15.1, 0, 0, 179.875 },
                           open   = { 1961.534, -2189.746, 9.6, 0, 0, 179.875 } },
        },
    },
    {
        id = "catrina_simple",
        name = "Puerta Catrina",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 52 } },
        objects = {
            { model = 980, closed = { 2880.413, -321.191, 9.215, 0, 0, 270 },
                           open   = { 2880.413, -321.191, 3.815, 0, 0, 270 } },
        },
    },
    {
        id = "ejercito",
        name = "Puerta Ejército",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 13 } },
        objects = {
            { model = 980, closed = { 3248.069, -686.005, 2.769, 0, 0, 270.343 },
                           open   = { 3248.069, -686.005, -2.631, 0, 0, 270.343 } },
        },
    },
    {
        id = "carpintero",
        name = "Puerta Carpintero",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 24 } },
        objects = {
            -- Z corregida (antes spawn 38 vs toggle 634)
            { model = 2885, closed = { 2521.978, -1272.791, 38.927, 0, 0, 269.683 },
                            open   = { 2521.978, -1272.791, 33.927, 0, 0, 269.683 } },
        },
    },

    -- ===================== Taxis (nearest independiente) =====================
    {
        id = "taxis_1",
        name = "Puerta Taxis",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 19 } },
        objects = {
            { model = 980, closed = { 2424.4580078125, -2095.150390625, 14.846875, 0, 0, 90 },
                           open   = { 2424.4580078125, -2095.150390625, 9.446875, 0, 0, 90 } },
        },
    },
    {
        id = "taxis_2",
        name = "Puerta Taxis",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 19 } },
        objects = {
            { model = 980, closed = { 2424.5302734375, -2083.35546875, 14.846875, 0, 0, 90 },
                           open   = { 2424.5302734375, -2083.35546875, 9.446875, 0, 0, 90 } },
        },
    },

    -- ===================== Ciudad Limpia (nearest independiente) =====================
    {
        id = "ciudad_limpia_1",
        name = "Puerta Ciudad Limpia",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 65 } },
        objects = {
            { model = 980, closed = { 2201.970, -1983.705, 15.295, 0.0, 0.0, 90.2 },
                           open   = { 2201.970, -1983.705, 9.815, 0.0, 0.0, 90.2 } },
        },
    },
    {
        id = "ciudad_limpia_2",
        name = "Puerta Taxis",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 68 } },
        objects = {
            { model = 980, closed = { 2110.471, -1966.459, 15.323, 0.0, 0.0, 40.0 },
                           open   = { 2110.471, -1966.459, 9.802, 0.0, 0.0, 40.0 } },
        },
    },

    -- ===================== Cartel Cosa Nostra =====================
    {
        id = "ccn_1",
        name = "Puerta CCN 1",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 68 } },
        objects = {
            { model = 980, closed = { 238.781, 75.350, 6.367, 0.0, 0.0, 1.8 },
                           open   = { 238.781, 75.350, 0.697, 0.0, 0.0, 1.8 } },
        },
    },

    -- ===================== Villa Aurea (sync ambas) =====================
    {
        id = "villa_aurea",
        name = "Puertas Villa Áurea",
        moveTime = 1500,
        radius = 15,
        syncGroup = true,
        access = { type = "faction", ids = { 49 } },
        objects = {
            { model = 980, closed = { 1816.244140625, -2112.322265625, 15.1828125, 0, 0, 90 },
                           open   = { 1816.244140625, -2112.322265625, 9.5828125, 0, 0, 90 } },
            { model = 980, closed = { 1646.927734375, -2114.1474609375, 15.2546875, 0, 0, 90 },
                           open   = { 1646.927734375, -2114.1474609375, 9.6546875, 0, 0, 90 } },
        },
    },

    -- ===================== Vermelho =====================
    {
        id = "vermelho_fila",
        name = "Puertas Vermelho",
        moveTime = 1500,
        radius = 20,
        syncGroup = true,
        access = { type = "faction", ids = { 62 } },
        objects = {
            { model = 980, closed = { 2608.1514, -923.0039, 79.0, 0, 0, 179.154 },
                           open   = { 2608.1514, -923.0039, 74.0, 0, 0, 179.154 } },
            { model = 980, closed = { 2613.1514, -923.0039, 79.0, 0, 0, 179.154 },
                           open   = { 2613.1514, -923.0039, 74.0, 0, 0, 179.154 } },
            { model = 980, closed = { 2618.1514, -923.0039, 79.0, 0, 0, 179.154 },
                           open   = { 2618.1514, -923.0039, 74.0, 0, 0, 179.154 } },
            { model = 980, closed = { 2623.1514, -923.0039, 79.0, 0, 0, 179.154 },
                           open   = { 2623.1514, -923.0039, 74.0, 0, 0, 179.154 } },
        },
    },
    {
        id = "vermelho_2",
        name = "Puerta Vermelho",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 62 } },
        objects = {
            { model = 980, closed = { 2649.345703125, -765.5009765625, 85.060897827148, 0, 0, 11.066162109375 },
                           open   = { 2649.345703125, -765.5009765625, 79.760897827148, 0, 0, 11.066162109375 } },
        },
    },

    -- ===================== Los Z (triple sync) =====================
    {
        id = "losz",
        name = "Puerta Los Z",
        moveTime = 1500,
        radius = 15,
        syncGroup = true,
        access = { type = "faction", ids = { 57 } },
        objects = (function()
            local baseX, baseY, baseZ = 2412.2236, -795.9246, 126.2572
            local rotZ = 320.4019
            local offset = 4.5
            local leftX = baseX - math.cos(math.rad(rotZ)) * offset
            local leftY = baseY - math.sin(math.rad(rotZ)) * offset
            local rightX = baseX + math.cos(math.rad(rotZ)) * offset
            local rightY = baseY + math.sin(math.rad(rotZ)) * offset
            local openZ = baseZ - 5.3
            return {
                { model = 980, closed = { baseX, baseY, baseZ, 0, 0, rotZ }, open = { baseX, baseY, openZ, 0, 0, rotZ } },
                { model = 980, closed = { leftX, leftY, baseZ, 0, 0, rotZ }, open = { leftX, leftY, openZ, 0, 0, rotZ } },
                { model = 980, closed = { rightX, rightY, baseZ, 0, 0, rotZ }, open = { rightX, rightY, openZ, 0, 0, rotZ } },
            }
        end)(),
    },

    -- ===================== Taller (rotación: cerrado rx=0, abierto rx=-80) =====================
    {
        id = "taller_1",
        name = "Puerta Taller 1",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 3 } },
        objects = {
            { model = 5774, closed = { 1013.7399902344, -1010.200012207, 31.4, 0, 0, 1 },
                            open   = { 1013.7399902344, -1010.200012207, 33.4, -80, 0, 1 } },
        },
    },
    {
        id = "taller_2",
        name = "Puerta Taller 2",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 3 } },
        objects = {
            { model = 5774, closed = { 1022.799987793, -1009.799987793, 31.4, 0, 0, 2.5 },
                            open   = { 1022.799987793, -1009.799987793, 33.4, -80, 0, 2.5 } },
        },
    },
    {
        id = "taller_3",
        name = "Puerta Taller 3",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 3 } },
        objects = {
            { model = 5774, closed = { 1031.9000244141, -1009.4000244141, 31.4, 0, 0, 2.25 },
                            open   = { 1031.9000244141, -1009.4000244141, 33.4, -80, 0, 2.25 } },
        },
    },
    {
        id = "taller_4",
        name = "Puerta Taller 4",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 3 } },
        objects = {
            { model = 5774, closed = { 1041, -1009, 31.4, 0, 0, 2 },
                            open   = { 1041, -1009, 33.4, -80, 0, 2 } },
        },
    },
    {
        id = "taller_5",
        name = "Puerta Taller 5",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 3 } },
        objects = {
            { model = 5774, closed = { 1050, -1008.5999755859, 31.4, 0, 0, 2 },
                            open   = { 1050, -1008.5999755859, 33.4, -80, 0, 2 } },
        },
    },
    {
        id = "taller_6",
        name = "Puerta Taller Grande",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 3 } },
        objects = {
            { model = 1899, closed = { 1056, -994.59997558594, 31.4, 0, 0, 92 },
                            open   = { 1056, -994.59997558594, 33.5, -80, 0, 92 } },
        },
    },

    -- ===================== PD garajes =====================
    {
        id = "garaje_pd",
        name = "Garaje PD",
        moveTime = 2500,
        radius = 12,
        access = { type = "faction", ids = { 1 } },
        objects = {
            { model = 985, closed = { 1551.8000488281, -1627.0999755859, 14.1, 0, 0, 90 },
                           open   = { 1551.6999511719, -1635.0999755859, 14.1, 0, 0, 90 } },
        },
    },
    {
        id = "garaje_pd_barrera",
        name = "Barrera PD",
        moveTime = 2500,
        radius = 10,
        access = { type = "faction", ids = { 1 } },
        objects = {
            { model = 968, closed = { 1544.7001953125, -1630.7998046875, 13.1, 0, 90, 90 },
                           open   = { 1544.7001953125, -1630.7998046875, 13.1, 0, 0, 90 } },
        },
    },

    -- ===================== Cárcel PD (antes puerta-carcel-la-modelo) =====================
    -- Token puertapd vía crp_accesorios. Facciones 1, 13, 5.
    -- Antes: auto por colshape. Ahora: E para abrir/cerrar (radio 11).
    {
        id = "carcel_modelo",
        name = "Puerta Cárcel",
        moveTime = 1500,
        radius = 11,
        interior = 0,
        dimension = 0,
        access = { type = "faction", ids = { 1, 13, 5 } },
        objects = {
            {
                model = 51011,
                modelToken = "puertapd",
                closed = { 3030.363, -1948.917, 10.115, 0, 0, 269.7 },
                open   = { 3030.363, -1948.917, 4.215, 0, 0, 269.7 }, -- openOffsetZ -5.9
            },
        },
    },


    -- ===================== Catrina avanzada =====================
    {
        id = "catrina_1",
        name = "Puerta Catrina",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 52 } },
        objects = {
            { model = 980, closed = { -1043.365234375, -1337.7958984375, 129.90592956543, 0, 0, 0 },
                           open   = { -1043.365234375, -1337.7958984375, 124.40592956543, 0, 0, 0 } },
        },
    },
    {
        id = "catrina_2",
        name = "Puerta Catrina",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 52 } },
        objects = {
            { model = 980, closed = { -1055.1708984375, -1337.87890625, 129.90592956543, 0, 0, 0 },
                           open   = { -1055.1708984375, -1337.87890625, 124.70592956543, 0, 0, 0 } },
        },
    },
    {
        id = "catrina_5",
        name = "Puerta Catrina",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 52 } },
        objects = {
            { model = 980, closed = { 664.998046875, -1310.552734375, 14.4609375, 0, 0, 1.2387390136719 },
                           open   = { 664.998046875, -1310.552734375, 8.9609375, 0, 0, 1.2387390136719 } },
        },
    },
    {
        id = "catrina_6",
        name = "Puerta Catrina",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 52 } },
        objects = {
            { model = 980, closed = { 659.2173828125, -1226.9083984375, 16.249050140381, 0, 0, 63.971618652344 },
                           open   = { 659.2173828125, -1226.9083984375, 10.749050140381, 0, 0, 63.971618652344 } },
        },
    },
    {
        id = "catrina_7",
        name = "Puerta Catrina",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 52 } },
        objects = {
            { model = 980, closed = { 785.5736328125, -1152.5078125, 24.598434448242, 0, 0, 97.013488769531 },
                           open   = { 785.5736328125, -1152.5078125, 19.098434448242, 0, 0, 97.013488769531 } },
        },
    },
    
    {
        id = "crb",
        name = "Puerta CRB",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 69 } },
        objects = {
            { model = 980, closed = { 2424.931640625, -1658.8779296875, 14.88828125, 0, 0, 88.963488769531 },
                           open   = { 2424.931640625, -1658.8779296875, 9.5828125, 0, 0, 88.963488769531 } },
        },
    },
    {
        id = "catrina_laterales",
        name = "Puertas Laterales Catrina",
        moveTime = 3000,
        radius = 12,
        syncGroup = true,
        access = { type = "faction", ids = { 52 } }, -- antes /15306266 sin facción; ahora F52
        objects = {
            { model = 16775, closed = { 412, 2476.8000488281, 19.5, 0, 0, 179.99450683594 },
                             open   = { 420, 2476.8000488281, 19.5, 0, 0, 179.99450683594 } },
            { model = 16775, closed = { 397.39999389648, 2476.6999511719, 19.5, 0, 0, 180 },
                             open   = { 389.39999389648, 2476.6999511719, 19.5, 0, 0, 180 } },
        },
    },

    -- ===================== Gygh (character) =====================
    {
        id = "gygh",
        name = "Puerta privada",
        moveTime = 2500,
        radius = 12,
        syncGroup = true,
        access = { type = "character", ids = { 5992 } },
        objects = {
            { model = 980, closed = { 517.595703125, -2453.158203125, 12.629687309265, 0, 0, 180 },
                           open   = { 517.595703125, -2453.158203125, 18.629687309265, 0, 0, 180 } },
            { model = 980, closed = { 513.595703125, -2453.158203125, 12.629687309265, 0, 0, 180 },
                           open   = { 513.595703125, -2453.158203125, 18.629687309265, 0, 0, 180 } },
        },
    },

    -- ===================== Fabrica Manansalle =====================
    
    {
        id = "fab_manansalle",
        name = "Puerta Fabrica Manansalle",
        moveTime = 2500,
        radius = 12,
        syncGroup = true,
        access = { type = "character", ids = { 10232, 7662 } },
        objects = {
            { model = 980, closed = { 203.688, 250.238, -0.447, 0.0, 90.0, 358.1 },
                           open   = { 203.688, 250.238, -3.036, 0.0, 90.0, 358.1 } },
        },
    },

    -- ===================== Ganaderia FJ =====================

    {
        id = "ganaderia_fj",
        name = "Puerta Ganaderia FJ",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 72 } },
        objects = {
            { model = 980, closed = { 1432.872, -2717.663, 15.091, 0.0, 0.0, 0.0 },
                           open   = { 1432.872, -2717.663, 9.606, 0.0, 0.0, 0.0 } },
        },
    },
    
    -- ===================== Fabrica coca manansalle =====================
    
    {
        id = "fabrica_coca_manansalle",
        name = "fabrica coca manansalle",
        moveTime = 1500,
        radius = 10,
        access = { type = "faction", ids = { 68 } },
        objects = {
            { model = 3037, closed = { 2528.946, -1444.731, 25.176, 0.0, 0.0, 0.0 },
                           open   = { 2528.944, -1434.854, 25.176, 0.0, 0.0, 0.0 } },
        },
    },
    
    -- ===================== Mansión Cossi (password) =====================
    {
        id = "mansion_cossi_lateral",
        name = "Puerta Mansión",
        moveTime = 1500,
        radius = 12,
        access = { type = "password", value = "250380" },
        objects = {
            { model = 51011, modelToken = "puertapd",
              closed = { 1384.330, 29.556, 28.672, 0, 0, 36.4 },
              open   = { 1376.283, 23.619, 28.672, 0, 0, 36.4 } },
        },
    },
    {
        id = "mansion_cossi_vertical",
        name = "Reja Mansión",
        moveTime = 1500,
        radius = 10,
        access = { type = "password", value = "250380" },
        objects = {
            { model = 5020,
              closed = { 1348.9, 94.6, 26.335, 0, 0, 36.996 },
              open   = { 1348.9, 94.6, 29.0, 0, 0, 36.996 } },
        },
    },

    {
        id = "mansion_simon",
        name = "Reja Simon",
        moveTime = 1500,
        radius = 10,
        access = { type = "password", value = "trululumihijo" },
        objects = {
            { model = 986,
              closed = { 1281.344, -615.123, 103.606, 0.0, 0.0, 26.4 },
              open   = { 1274.628, -618.304, 103.606, 0.0, 0.0, 26.4 } },
        },
    },

    {
        id = "mansion_maicolgomez",
        name = "Reja Maicol Gomez",
        moveTime = 1500,
        radius = 11,
        interior = 0,
        dimension = 0,
        access = { type = "password", value = "sixseven" },
        objects = {
            {
                model = 51011,
                modelToken = "puertapd",
                closed = { -128.989, -1718.543, 2.304, 0.0, 0.0, 180.0 },
                open   = { -128.989, -1718.543, -2.785, 0.0, 0.0, 180.0 } }, -- openOffsetZ -5.9
            },
        },

    -- Puerta de entrega (fabrica_modelo / newmodels 51242). Cualquiera con E.
    -- Abierta baja 4.2 m, el alto del modelo, para dejar el hueco libre.
    {
        id = "entrega_fabrica",
        name = "Puerta de entrega",
        moveTime = 1500,
        radius = 8,
        access = { type = "none" },
        objects = {
            {
                model = 51242,
                modelToken = "puerta_entrega_fab",
                closed = { 2660.556, -1589.610, 16.599, 0.0, 0.0, 0.0},
                open   = { 2660.556, -1589.610, 20.271, 0.0, 0.0, 0.0 },
            },
        },
    },

}

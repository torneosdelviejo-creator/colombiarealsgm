settings = {
    garage_save = { -- Posiciones de los markers para guardar vehiculos
        {
            position = { 1251.58984375, -1422.5205078125, 13.520202636719-1 },
            type = "cylinder",
            size = 3,
            color = { 255, 0, 0, 255 },
        },
        {
            position = { 2120.55078125, -1771.8070068359, 13.393426895142-1 },
            type = "cylinder",
            size = 3,
            color = { 255, 0, 0, 255 },
        },
        {
            position = { 340.7080078125, -1809.0693359375, 4.7239510556194-1 },
            type = "cylinder",
            size = 3,
            color = { 255, 0, 0, 255 },
        },
        {
            position = { 1700.748046875, -1102.52734375, 24.114513397217-1 },
            type = "cylinder",
            size = 3,
            color = { 255, 0, 0, 255 },
        },
    },
    garage_take = { -- Posiciones de los markers para sacar vehiculos
        {
            position = { 1246.720703125, -1422.982421875, 13.513550758362-1 },
            type = "cylinder",
            size = 2,
            color = { 85, 100, 235, 255 },
        },
                {
            position = { 2120.279296875, -1778.5736083984, 13.39022064209-1 },
            type = "cylinder",
            size = 2,
            color = { 85, 100, 235, 255 },
        },
        {
            position = { 334.2822265625, -1808.8916015625, 4.6944548656873-1 },
            type = "cylinder",
            size = 2,
            color = { 85, 100, 235, 255 },
        },
        {
            position = { 1700.30859375, -1109.8330078125, 24.114513397217-1 },
            type = "cylinder",
            size = 2,
            color = { 85, 100, 235, 255 },
        },
    },

    -- Zonas donde /garagevehs NO guarda vehículos personales (mansión Cossi, etc.)
    garagevehs_exempt_zones = {
        {
            name = "Mansion Cossi",
            interior = 0,
            dimension = 0,
            minZ = 20.745311737061,
            polygon = {
                { x = 1277.2777099609, y = 79.109962463379 },
                { x = 1359.3782958984, y = 139.21835327148 },
                { x = 1416.4310302734, y = 55.998634338379 },
                { x = 1336.9427490234, y = -2.6156234741211 },
            },
        },
    },
}
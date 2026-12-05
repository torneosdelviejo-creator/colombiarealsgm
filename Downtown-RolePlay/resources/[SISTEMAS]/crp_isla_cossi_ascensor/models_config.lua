AscensorModelsCfg = {
    baseModelId = 1337,
    doorMoveMs = 900,
    doorSearchRadius = 8.0,

    -- Puertas del ascensor (IDs únicos vía newmodels_red, después de crp_accesorios 51023)
    list = {
        {
            key = "asc_puerta1",
            id = 51024,
            dff = "models/puerta_elevador_1.dff",
            txd = "models/puerta_elevador_1.txd",
            col = "models/puerta_elevador_1.col",
            name = "Puerta ascensor 1",
            -- Con RZ ~290, el eje Y local abre a los lados (X local = adelante/atrás)
            openOffset = { x = 0, y = -1.8, z = 0 },
        },
        {
            key = "asc_puerta2",
            id = 51025,
            dff = "models/puerta_elevador_2.dff",
            txd = "models/puerta_elevador_2.txd",
            col = "models/puerta_elevador_2.col",
            name = "Puerta ascensor 2",
            openOffset = { x = 0, y = 1.7, z = 0 },
        },
    },
}

MedicoIlegalCfg = {
    skin = 276, -- Paramédico / enfermero
    interactDistance = 4.0,
    precioCurar = 2000000,
    precioReanimar = 4000000,
    duracionCurarMs = 8000,
    duracionReanimarMs = 15000,
    vidaTrasReanimar = 100,
    notifyTitle = "Médico clandestino",

    -- Cada entrada = un NPC. factions = IDs que pueden usar ese NPC (vacío = cualquiera).
    npcs = {
        {
            id = "clinica_2158",
            name = "Médico clandestino",
            pos = { 1665.0732421875, -2519.3916015625, 44.539318084717 },
            rot = 270,
            interior = 3,
            dimension = 2158,
            factions = { 65 },
        },
        {
            id = "clinica_2140",
            name = "Médico clandestino",
            pos = { 259.04296875, 1294.14453125, 1080.2578125 },
            rot = 270,
            interior = 4,
            dimension = 2140,
            factions = { 68 },
        },
    },
}

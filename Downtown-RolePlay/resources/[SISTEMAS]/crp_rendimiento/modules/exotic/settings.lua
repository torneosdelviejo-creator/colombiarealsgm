----------------------------------------------------------------
-- crp_exotic — produccion de porro (18) y seta (19)
-- Edita recompensas, rutas, NPCs y radios aqui.
----------------------------------------------------------------

ExoticConfig = {

    -- Dealers por corrida.
    activeRoutes = 1,
    dealersPerRun = 4,
    interactRange = 12,

    vehicleModel = 459, -- Berkley's RC Van
    pacaModel = 1575,   -- paquete de droga en la mano

    rewards = {
        { item = 18, amount = 2, name = "Porro de marihuana" },
        { item = 19, amount = 2, name = "Seta Psicodelica" },
    },

    -- NPC que da la mision (Idlewood)
    missionNpc = {
        x = 2076.94140625,
        y = -1567.6884765625,
        z = 13.38932800293,
        rot = 190.58000183105,
        skin = 29,
        name = "Exotic",
    },

    -- NPC que presta el furgon (Willowfield)
    vanNpc = {
        x = 2075.634765625,
        y = -2027.0068359375,
        z = 13.546875,
        rot = 267.45251464844,
        skin = 271,
        name = "Furgon",
    },

    vanSpawn = {
        -- Si no spawnea bien, el server lo pone al lado del NPC (derecha).
        besideSide = 5.8,
        besideForward = 3.4,
        x = 2070.2,
        y = -2027.5,
        z = 13.85,
        rot = 357,
    },

    -- Cada ruta tiene un pool de dealers. Se eligen dealersPerRun al azar.
    -- hit = donde debe chocar el furgon | npc = donde se interactua
    routes = {
        {
            enabled = true,
            name = "Los Santos",
            dealers = {
                {
                    name = "Verona Beach",
                    hit = { x = 1043.0703125, y = -1667.38671875, z = 13.546875, rot = 343.62188720703 },
                    npc = { x = 1050.18359375, y = -1668.337890625, z = 13.571956634521, rot = 350.66421508789, skin = 28 },
                },
                {
                    name = "Jefferson",
                    hit = { x = 2167.0185546875, y = -1136.22265625, z = 25.288175582886, rot = 225.54452514648 },
                    npc = { x = 2139.3671875, y = -1156.833984375, z = 23.9921875, rot = 275.12658691406, skin = 30 },
                },
                {
                    name = "Ganton",
                    hit = { x = 2293.15234375, y = -1753.396484375, z = 13.384137153625, rot = 266.51864624023 },
                    npc = { x = 2302.7578125, y = -1766.9482421875, z = 13.669241905212, rot = 6.3034973144531, skin = 114 },
                },
                {
                    name = "East Beach",
                    hit = { x = 2843.75, y = -1576.419921875, z = 10.921875, rot = 54.825378417969 },
                    npc = { x = 2829.06640625, y = -1565.5986328125, z = 11.09907245636, rot = 182.18632507324, skin = 116 },
                },
                {
                    name = "Willowfield",
                    hit = { x = 2489.14453125, y = -1938.8623046875, z = 13.4296875, rot = 100.13916015625 },
                    npc = { x = 2489.0693359375, y = -1958.32421875, z = 13.584655761719, rot = 352.73516845703, skin = 173 },
                },
            },
        },
        -- Ruta extra (apagada). Copia el bloque y pon enabled = true.
        {
            enabled = false,
            name = "Ruta 2",
            dealers = {},
        },
    },
}

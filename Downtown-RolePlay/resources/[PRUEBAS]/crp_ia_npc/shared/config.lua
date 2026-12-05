--[[ crp_ia_npc — config multi-NPC ]]



Config = Config or {}



Config.Defaults = {

    skin = 37,

    walkSpeed = "walk",

    walkingStyle = 118,

    arriveDistance = 1.25,

    waitAtEndMs = 1800,

    frozen = false,

    waitRotation = 0,

    waitOnSpawn = true,

    -- "civil" | "trabajador"

    role = "civil",

    company = nil,

    waitAtStart = {

        { minMs = 6000, maxMs = 12000, weight = 25 },

        { minMs = 14000, maxMs = 28000, weight = 45 },

        { minMs = 30000, maxMs = 50000, weight = 22 },

        { minMs = 55000, maxMs = 90000, weight = 8 },

    },

}



Config.Reaction = {

    enabled = true,

    collaborateChance = 0.35,

    detectDistance = 18.0,

    storeDistance = 22.0,

    cooldownMs = 1800000,



    collab = {

        deliverDistance = 2.0,

        surrenderTimeoutMs = 45000,

        itemId = 157,

        -- itemValue lo define cada safe.keyValue (llave única por caja)

        itemName = "Llave Universal",

        afterDeliverWaitMs = 2000,

        resumePatrol = true,

    },



    loot = {

        enabled = true,

        distance = 2.2,

        key = "e",

        itemId = 157,

        itemName = "Llave Universal",

        -- Ventana para requisar antes de iniciar espera médica

        lootWindowMs = 120000,

        animMs = 1800,

    },



    combat = {
        weaponId = 22,
        ammo = 30,
        damagePerShot = 5,
        fireIntervalMs = 750,
        maxCombatMs = 60000,
        preferAimer = true,
        retargetMs = 900,
        engageDistance = 16.0,
        -- Vida del NPC (baja = cae en pocos tiros). No se regenera al sacar el arma.
        health = 35,
        armor = 0,
    },

}



-- Tras el robo: espera → aviso MD (como /avisarmd) → ventana SURA → revive o auto

Config.MedicalAssist = {

    enabled = true,

    waitAfterRobberyMs = 600000, -- 10 min tras el robo / fin de requisa

    suraResponseMs = 600000,     -- 10 min para que un SURA reanime

    payAmount = 5000000,         -- pago al SURA al reanimar

    factionId = 2,

    reviveDistance = 4.0,

    downedProfile = "crp_ia_npc_downed",

}



-- Perfiles cr_target

Config.SafeTarget = {

    doorProfile = "crp_ia_npc_safe_door",

    moneyProfile = "crp_ia_npc_safe_money",

    maxDistance = 3.2,

    dirtyItemId = 36,

    perStackAmount = 10000000,

    openMs = 1800,

    takeMs = 2800,

    doorAnimMs = 1400,

    cooldownMs = 1800000, -- 30 min

}



Config.NPCs = {

    {

        id = "calle_gasolinera",

        name = "Encargado Exito Gasolinera",

        role = "trabajador",

        company = "Exito",

        skin = 37,

        interior = 0,

        dimension = 0,

        waitRotation = 140,

        waypoints = {

            { x = 1924.8525390625, y = -1769.1220703125, z = 13.598438262939 },

            { x = 1927.6201171875, y = -1768.69140625, z = 13.598438262939 },

            { x = 1927.146484375, y = -1772.4580078125, z = 13.598438262939 },

            { x = 1916.2021484375, y = -1768.7724609375, z = 13.598438262939 },

            { x = 1918.181640625, y = -1778.3583984375, z = 13.598438262939 },

        },

        -- Caja fuerte de ESTE NPC (llave value = keyValue)

        safe = {

            keyValue = 91001,

            keyName = "Llave Universal (Exito Gasolinera)",

            interior = 0,

            dimension = 0,

            body = {

                model = 2003,

                x = 1918.6584, y = -1779.8159, z = 13.038412,

                rx = 0, ry = 0, rz = 270.00067,

                scale = 1,

            },

            doorClosed = {

                model = 2004,

                x = 1918.3964, y = -1779.4042, z = 13.027426,

                rx = 0, ry = 0, rz = 270.08948,

                scale = 1,

            },

            doorOpen = {

                model = 2004,

                x = 1918.3359, y = -1779.3973, z = 13.030412,

                rx = 0, ry = 0, rz = 164.25145,

                scale = 1,

            },

            money = {

                { model = 1212, x = 1918.5768, y = -1780.0033, z = 12.718397, rx = 0, ry = 0, rz = 0 },

                { model = 1212, x = 1918.6577, y = -1779.6761, z = 12.707443, rx = 0, ry = 0, rz = 0 },

                { model = 1212, x = 1918.6652, y = -1779.6747, z = 13.089449, rx = 0, ry = 0, rz = 0 },

                { model = 1212, x = 1918.7382, y = -1779.9963, z = 13.068434, rx = 0, ry = 0, rz = 0 },

            },

        },

    },

}



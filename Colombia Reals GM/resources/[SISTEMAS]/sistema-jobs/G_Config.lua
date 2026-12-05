ConfigJobs = {}



ConfigJobs.AccentColor = {0, 150, 255}

ConfigJobs.FontPath = "Assets/Fonts/FontSamu.ttf"

ConfigJobs.JobIcon = "Assets/Imgs/Job.png"



ConfigJobs.HeaderDesc = "Área de reinserción penitenciaria. Realiza labores esenciales dentro del recinto para reducir tu tiempo de condena IC (arresto). No aplica a jail OOC."



ConfigJobs.MaxWorkers = 3

-- Salida al pagar fianza / liberar arresto IC (La Modelo)
ConfigJobs.IcReleasePos = { 2846.5625, -1892.2548828125, 10.9296875, 0, 0 }
-- Con 5 minutos o menos de condena IC no se puede tomar ni continuar trabajos
ConfigJobs.minAjailMinutesForWork = 5

ConfigJobs.MarkerPositions = {

    {3147.6098632812, -2070.3078613281, 11.117812156677, int = 0, dim = 0},

    {3147.9248046875, -2079.322265625, 11.117812156677, int = 0, dim = 0},

    {3151.490234375, -2071.0009765625, 11.117812156677, int = 0, dim = 0},

    {3155.2236328125, -2070.84765625, 11.10781288147, int = 0, dim = 0}

}



ConfigJobs.LugarezBasurasz = {

    {3129.0639648438, -2060.1125488281, 11.117812156677, int = 0, dim = 0},

    {3131.95703125, -2087.021484375, 11.117812156677, int = 0, dim = 0}

}



ConfigJobs.Jobs = {

    {

        id = "comida",

        name = "Mesero",

        desc = "Recoge raciones en cocina (ojo + ALT) y entrégalas en las mesas de los pabellones. Cada entrega reduce 1 minuto de condena IC.",

        reward = "-1 Minuto De Condena IC",

        skin = 105

    },

    {

        id = "basura",

        name = "Recogedor de Basura",

        desc = "Encárgate de la recolección de desechos en los patios centrales y zonas comunes para evitar sanciones disciplinarias.",

        reward = "-1 Minuto De Condena IC",

        skin = 58

    }

}



--[[ Mesero: offsets locales respecto al centro de mesa 12842 (ejemplo uid 274 + platos 275-282) ]]

ConfigJobs.Mesero = {

    foodModel = 2219,

    tableModel = 12842,

    maxPlatesPerTable = 8,

    plateLifetimeMs = 60000,

    sentenceReductionMinutes = 1,

    targetDistance = 4.0,

    scanZone = {

        interior = 0,

        dimension = 0,

        minX = 3031,

        maxX = 3115,

        minY = -2015,

        maxY = -1846,

        minZ = 10,

        maxZ = 18,

    },

    pickupStation = {

        x = 3127.35,

        y = -2046.55,

        z = 11.35,

        interior = 0,

        dimension = 0,

    },

    plateSlots = {

        { dx = -1.7866, dy = 0.6927, dz = 0.287024, drx = 335.26501, dry = 23.358734, drz = 358.20752 },

        { dx = -1.8103, dy = 2.4259, dz = 0.299629, drx = 335.24622, dry = 19.203766, drz = 336.56628 },

        { dx = -1.7549, dy = -1.0796, dz = 0.290026, drx = 334.72498, dry = 22.698761, drz = 322.28998 },

        { dx = 1.5520, dy = 2.4342, dz = 0.288013, drx = 334.92749, dry = 23.804993, drz = 336.96753 },

        { dx = -1.4346, dy = -2.8423, dz = 0.319025, drx = 332.84253, dry = 19.203735, drz = 55.792461 },

        { dx = 1.6545, dy = 0.6934, dz = 0.296014, drx = 335.23499, dry = 23.460022, drz = 336.73499 },

        { dx = 1.8708, dy = -2.8808, dz = 0.319025, drx = 331.93872, dry = 19.21875, drz = 39.81366 },

        { dx = 1.7690, dy = -1.0637, dz = 0.288132, drx = 335, dry = 25, drz = 35.599945 },

    },

}



ConfigJobs.TargetProfiles = {

    prison_food_pickup = {

        label = "Cocina penitenciaria",

        subtitle = "Raciones para mesero",

        headerIcon = "icon_info",

        parentModelId = 2219,

        maxDistance = 4.0,

        options = {

            {

                id = "recoger_comida",

                label = "Recoger comida",

                description = "Tomar un plato para llevar a las mesas",

                icon = "icon_chevron",

            },

            {

                id = "cerrar",

                label = "Cerrar",

                description = "Cerrar menú",

                icon = "icon_close_action",

                danger = true,

            },

        },

    },

    prison_table = {

        label = "Mesa de pabellón",

        subtitle = "Entrega de raciones",

        headerIcon = "icon_info",

        parentModelId = 12842,

        maxDistance = 4.0,

        options = {

            {

                id = "entregar_pedido",

                label = "Entregar pedido",

                description = "Dejar el plato en un espacio libre de la mesa",

                icon = "icon_chevron",

            },

            {

                id = "cerrar",

                label = "Cerrar",

                description = "Cerrar menú",

                icon = "icon_close_action",

                danger = true,

            },

        },

    },

}



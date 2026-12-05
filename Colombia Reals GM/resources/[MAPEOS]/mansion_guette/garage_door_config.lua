--[[
  Puertas de garaje — rotación desde pivot.
  El panel de clave se usa en interact (no en la puerta).

  modelKey  → modelo propio del resource (createGuetteObject)
  model + modelToken → 51011 / puertapd (crp_accesorios / newmodels_red)
]]

GuetteGarageCfg = {
    profileId = "garaje_mansion_guette",
    moveTime = 2200,
    maxUseDistance = 3.5,

    list = {
        {
            id = "garaje_mansion",
            modelKey = "puerta_mansion",
            password = "guette03",
            door = {
                x = 161.52409,
                y = -1983.6616,
                z = 5.9496365,
                rx = 0,
                ry = 0,
                rz = 180,
                interior = 0,
                dimension = 0,
            },
            openRotation = {
                drx = 0,
                dry = 0,
                drz = -90,
            },
            interact = {
                x = 152.52429199219,
                y = -1983.2515869141,
                z = 6.8557257652283,
                label = "Garaje · Acceso",
                interior = 0,
                dimension = 0,
            },
        },
        {
            id = "garaje_norte",
            model = 51011,
            modelToken = "puertapd",
            password = "guette03",
            door = {
                x = 160.765,
                y = -1898.967,
                z = 2.642,
                rx = 0,
                ry = 0,
                rz = 179.9,
                interior = 0,
                dimension = 0,
            },
            openRotation = {
                drx = 0,
                dry = 0,
                drz = -90,
            },
            interact = {
                x = 148.236,
                y = -1898.625,
                z = 3.773,
                label = "Garaje · Acceso norte",
                interior = 0,
                dimension = 0,
            },
        },
    },
}

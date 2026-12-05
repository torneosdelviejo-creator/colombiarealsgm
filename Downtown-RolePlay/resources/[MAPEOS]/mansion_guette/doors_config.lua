--[[
  Puertas 1502 del mapeo mansion_guette.map (uids 251, 252, 259, 261).
  Solo se vinculan por posición + modelo — NO afecta otras puertas 1502 del servidor.

  groupId: varias hojas actúan como una sola puerta (misma clave, mismo seguro).
  Cambia password por puerta/grupo. Si password = "" queda abierta (sin seguro).
]]

GuetteDoorsCfg = {
    profileId = "puerta_mansion_guette",
    doorModel = 1502,
    matchRadius = 2.0,
    maxUseDistance = 5.0,

    groups = {
        entrada_principal = {
            label = "Entrada principal",
            password = "tuju321",
        },
    },

    doors = {
        {
            id = "puerta_entrada_oeste",
            groupId = "entrada_principal",
            label = "Entrada principal · hoja oeste",
            x = 136.65852,
            y = -1983.8079,
            z = 6.725069,
        },
        {
            id = "puerta_entrada_este",
            groupId = "entrada_principal",
            label = "Entrada principal · hoja este",
            x = 139.68166,
            y = -1983.7629,
            z = 6.720774,
        },
        {
            id = "puerta_interior",
            label = "Puerta · Interior",
            x = 134.30894,
            y = -1997.308,
            z = 6.585879,
            password = "tuju321",
        },
        {
            id = "puerta_acceso_sur",
            label = "Puerta · Acceso sur",
            x = 118.15961,
            y = -2013.6019,
            z = 6.7465138,
            password = "tuju321",
        },
    },
}

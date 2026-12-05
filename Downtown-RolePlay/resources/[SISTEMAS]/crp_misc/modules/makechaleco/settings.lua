--[[
    Fabricación de chaleco.
    Cambia estos valores y reinicia crp_misc.

    minutes         = minutos de espera junto al marker
    policeRequired  = policías de policeFaction que deben estar conectados
    stayMeters      = distancia máxima mientras fabrica
]]

CHALECO = {
    minutes = 5,
    policeRequired = 2,
    stayMeters = 7,
    cancelAwaySeconds = 20,
    policeFaction = 1,
    alertFactions = { 1, 13 },

    rewardItem = 46,
    rewardValue = 100,
   ---  -186.12246704102, -41.226173400879, 4.6781249046326
    x = -186.12246704102,
    y = -41.226173400879,
    z = 4.6781249046326,
    interior = 0,
    dimension = 0,

    items = {
        { id = 118, name = "Tela" },
        { id = 119, name = "Tijeras" },
    },
}

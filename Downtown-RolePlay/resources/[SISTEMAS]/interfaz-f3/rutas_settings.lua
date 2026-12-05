--[[
    Rutas en el F3.
    Pon en true el factionID que debe ver la lista de conductores.
    Dentro de la faccion solo la ven lideres (nivel 1) y directivos (nivel 2).
    El numero es el mismo que GMCO guarda en rutas_jugadores (rankingFaction).
    Taxis (19) incluye Cadillac y las rutas Catrina que suman al ranking 19.
    Bolivariano (66) no suma ranking, por eso queda apagado.
]]

F3RutasSettings = {
    factions = {
        --[9]  = true,  -- Coca-Cola
        --[11] = true,  -- Postobon
        [19] = true,  -- Taxis S.A.S
        [22] = true,  -- Prosegur
        --[23] = true,  -- Mercado Libre
        --[26] = true,  -- Avianca
        [65] = true,  -- Basurero
        [48] = true,  -- Ecopetrol
        -- [52] = true, -- Catrina: sus rutas se guardan en la 19
        -- [66] = true, -- Bolivariano
    },
}

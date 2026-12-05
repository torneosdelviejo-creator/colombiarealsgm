-- ============================================================
--  AK SKINS — AJUSTES DE TIENDA / PRODUCCIÓN / ALERTAS
-- ============================================================
Config = {}

Config.marker = {
    x         = -354.1142578125,
    y         = -1040.828125,
    z         = 59.375591278076 - 1,
    rotZ      = 92.327758789062,
    size      = 1.6,
    color     = { 255, 255, 255, 0 },
    interior  = 0,
    dimension = 0,
}

-- Icono 3D encima del marker (solo se dibuja si hace falta).
Config.icon = {
    height     = 1.28,
    pinSize    = 1.32,
    ringSize   = 1.65,
    range      = 38,
    bobSpeed   = 0.0032,
    bobAmount  = 0.10,
}

Config.police = {
    factionIds    = { 1, 13 }, -- PD y Ejército
    gpsDurationMs = 120000,
    gpsIcon       = 50,
    gpsColor      = { 255, 40, 40 },
}

-- Tiempo de producción (ms) según exclusividad. Ajústalo aquí.
Config.production = {
    maxDistance = 20, -- si se alejan más, se cancela y no se cobra
    defaultMs = 60000,
    msByExclusivity = {
        comun      = 45000,   -- 45 s
        rara       = 70000,   -- 1:10
        exclusiva  = 100000,  -- 1:40
        legendaria = 140000,  -- 2:20
    },
}

-- Aviso a facciones 1 y 13 al empezar a producir.
Config.alertByExclusivity = {
    comun      = { chance = 0.00, gps = false },
    rara       = { chance = 0.35, gps = false },
    exclusiva  = { chance = 1.00, gps = true  },
    legendaria = { chance = 1.00, gps = true  },
}

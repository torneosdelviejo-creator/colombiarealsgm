-- ============================================================
-- 🔥 LAVADO DE DINERO SUCIO — CONFIGURACIÓN
-- ============================================================
Config = {}

-- =====================================================================
-- 🔥 MARKER
-- =====================================================================
Config.marker = {
    x         =  -366.19921875,
    y         = -1418.7685546875,
    z         = 29.640625 - 1, -- cylinder: 1 m bajo el suelo
    size      = 1.5,
    color     = { 30, 144, 255, 120 },
    interior  = 0,
    dimension = 0,
}

-- Si el jugador se aleja más de esto (metros, plano XY) se cancela el lavado.
Config.stayRadius = 5.0

-- =====================================================================
-- 🔥 OBJETO DEL LAVADERO
--   Desactivado: el marker no debe spawnear la mesa (a51_labtable 3383).
--   Si más adelante mapeas una mesa a mano, déjala en el map y no
--   actives autoCreate.
-- =====================================================================
Config.objeto = {
    model           = 3383,
    autoCreate      = false,
    offsetFromMarker = { x = 0.0, y = 0.0, z = 1.0 },
    rotation        = { 0, 0, 0 },
    searchRadius    = 6.0,
}

-- =====================================================================
-- 🔥 ITEMS
-- =====================================================================
Config.itemDineroSucio = 36

-- =====================================================================
-- 🔥 ACCESO POR TIPO DE FACCIÓN Y HORARIO (hora Colombia / COP)
--   Tipo 3: cualquier horario.
--   Tipo 4: 16:00 – 19:00 (4:00 PM – 7:00 PM).
--   Tipo 5: 19:00 – 21:00 (7:00 PM – 9:00 PM).
-- =====================================================================
Config.allowedFactionTypes = { 3, 4, 5 }

Config.timezone = {
    offsetHours = -5, -- Colombia (COT) respecto a UTC
}

Config.lavadoHorarios = {
    [3] = { anytime = true },
    [4] = { from = "16:00", to = "19:00", label = "4:00 PM – 7:00 PM" },
    [5] = { from = "19:00", to = "21:00", label = "7:00 PM – 9:00 PM" },
}

-- =====================================================================
-- 🔥 TIERS POR MONTO
--   La COMISIÓN es plana (10%) para las mafias, así que `pct = 0.90` en
--   todos los tiers. El tier solo afecta TIEMPO y RIESGO (qué tan grave
--   es la alerta a la policía).
-- =====================================================================
-- Multiplicador del tiempo base de cada tier (2 = el doble de demora)
Config.timeMultiplier = 2

Config.tiers = {
    { max =    50000, pct = 0.90, timeMs = 20000, riesgo = "Bajo"    }, -- $0–50k
    { max =   200000, pct = 0.90, timeMs = 35000, riesgo = "Medio"   }, -- 50k–200k
    { max =  1000000, pct = 0.90, timeMs = 55000, riesgo = "Medio"   }, -- 200k–1M
    { max =  5000000, pct = 0.90, timeMs = 90000, riesgo = "Alto"    }, -- 1M–5M
    { max = math.huge,pct = 0.90, timeMs =135000, riesgo = "Extremo" }, -- 5M+
}

-- Monto mínimo lavable
Config.minMonto = 1000

-- =====================================================================
-- 🔥 PORCENTAJES PRESET (UI)
-- =====================================================================
Config.percentPresets = { 25, 50, 75, 100 }

-- =====================================================================
-- 🔥 ALERTAS A LA POLICÍA
--   Al iniciar el lavado se avisa siempre a estas facciones (PD / PFA).
--   El GPS dura lo que dure el lavado (o gpsDurationMs, lo que sea mayor).
-- =====================================================================
Config.police = {
    factionIds     = { 1, 13 },
    gpsDurationMs  = 180000,
    gpsColor       = { 255, 0, 0 },
    gpsIcon        = 50,
}

-- =====================================================================
-- 🔥 EVENTOS ALEATORIOS POST-LAVADO
-- =====================================================================
Config.events = {
    enabled = true,
    chance  = 0.25, -- 25% probabilidad
    list = {
        { tipo = "bonus", mult = 1.10, msg = "Contacto VIP: +10% extra"        },
        { tipo = "bonus", mult = 1.05, msg = "Bonificación por volumen: +5%"   },
        { tipo = "loss",  mult = 0.85, msg = "Billetes falsos detectados: -15%" },
        { tipo = "loss",  mult = 0.90, msg = "Comisión extra del lavandero: -10%" },
    }
}


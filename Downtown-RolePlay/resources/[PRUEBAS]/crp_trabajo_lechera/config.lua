--[[
    CONFIG.LUA - Ordeñador de Vacas
]]

CONFIG = {

    -- ─── NPCs ────────────────────────────────────────────────────────────────

    recruiterSkin = 73,
    recruiterPos  = { x = 1484.2941894531, y = -2772.4289550781, z = 14.054977416992, rot = 273 },

    buyerSkin     = 221,
    buyerPos      = { x = 263.30856323242, y = 21.98148727417, z = 3.4331963062286, rot = 180 },


    -- ─── Vehículo ────────────────────────────────────────────────────────────

    vehicleModel  = 609,
    vehicleSpawn  = { x = -1068.0, y = -1201.0, z = 130.0, rot = 273 },


    -- ─── Ítems ───────────────────────────────────────────────────────────────

    -- IDs de items/items_list.lua. El balde y la botella vacía sirven para ordeñar.
    itemBottleEmpty = 208,
    itemBottleAlt   = 209,
    itemBottleMilk  = 210,
    emptyBottlePrice = 20,
    milkPrice       = 50,


    -- ─── Ordeñado ────────────────────────────────────────────────────────────

    milkDuration   = 10000,
    interactRadius = 3.5,

    -- Por vaca: N ordeños seguidos, luego cooldown antes de poder otra vez.
    milkMaxPerRound    = 3,
    milkCowCooldownMs = 60000,


    -- ─── Vacas ───────────────────────────────────────────────────────────────

    animalSkins = { 124 },

    -- Cuántas vacas spawnean al iniciar el recurso.
    cowCount = 15,

    -- Pasto rectangular en Los Santos (las 4 esquinas del corral).
    cowPasture = {
        minX = 1492.165,
        maxX = 1502.924,
        minY = -2793.156,
        maxY = -2739.456,
        z    = 14.293,
    },

    -- Un puesto = una vaca. Ahí se suelta el lazo y se ordeña.
    milkStallRadius = 1.25,
    milkStalls = {
        { x = 1499.0588378906, y = -2745.4167480469, z = 14.6757, rot = 272.62164306641 },
        { x = 1499.1457519531, y = -2747.0549316406, z = 14.6757, rot = 272.62164306641 },
        { x = 1499.2326660156, y = -2748.6931152344, z = 14.6757, rot = 272.62164306641 },
        { x = 1499.3195800781, y = -2750.3312988281, z = 14.6757, rot = 272.62164306641 },
    },

    -- Pasto estrecho en X: el margen no puede ser 6 o las vacas salen del corral.
    cowPatrolInnerMargin = 1.2,
    -- Bucle cerrado: N esquinas alrededor del sitio de spawn + vuelta al inicio (donde empieza, termina y repite).
    cowLoopRadiusM       = 3.4,
    cowLoopCorners       = 4,
    cowLoopPauseCornerMs = 420,
    cowLoopPauseHomeMs   = 1200,
    -- Velocidad de paso (m/s aprox.): el servidor avanza la vaca con setElementPosition cada tick.
    cowPatrolWalkMps     = 0.65,
    cowPatrolTickMs      = 140,
    -- Al llegar a un punto se quedan quietas y luego eligen otro dentro del corral.
    cowWanderPauseMinMs  = 2200,
    cowWanderPauseMaxMs  = 6000,
    -- Animación de caminar mientras patrullan (ped, walk_player). Desactívala si en algún skin se ve raro.
    cowPatrolUseWalkAnim = true,

    -- Mugido 3D: intervalo global entre intentos (solo una vaca por tick, elegida al azar).
    cowMooEnabled      = true,
    cowMooTickMs       = 1200,
    cowMooNextMinMs    = 4000,
    cowMooNextMaxMs    = 18000,
    cowMooHearRadius   = 140,
    cowMooFile         = "cow_mooing.wav",


    -- ─── Notificaciones ──────────────────────────────────────────────────────

    notifyStart       = { msg = "Trabajo iniciado. Dirígete a la vaca marcada.",      tipo = "info"    },
    notifyNeedBottle  = { msg = "Necesitas un balde o una botella vacía para ordeñar.", tipo = "error"   },
    notifyMilking     = { msg = "Ordeñando... no te muevas.",                          tipo = "info"    },
    notifyMilkDone    = { msg = "Botella de leche obtenida. Siguiente vaca marcada.",  tipo = "success" },
    notifyCowDry      = { msg = "Esta vaca ya no da más leche. Ve a la siguiente.",    tipo = "warning" },
    notifyDone        = { msg = "Jornada completada. Ve a vender la leche.",           tipo = "info"    },
    notifyCancel      = { msg = "Trabajo cancelado.",                                  tipo = "error"   },
    notifySell        = { msg = "Leche vendida.",                                      tipo = "success" },
    notifyNoMilk      = { msg = "No tienes leche para vender.",                        tipo = "error"   },
}

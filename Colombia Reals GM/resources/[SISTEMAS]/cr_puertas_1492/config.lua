ConfigPuertas1492 = {
    modelId = 1492,
    modelIds = { 1492, 1491 },
    profileId = "puerta_1492",
    maxDistance = 4.0,
    soundMaxDistance = 28,
    soundVolume = 0.85,

    -- true = puertas empiezan con seguro (congeladas, no se empujan)
    defaultLocked = false,

    -- Al poner seguro: volver a rotación inicial del mapa (false = congela donde quedó)
    resetRotationOnLock = true,

    -- Facciones por defecto (si una zona no define las suyas)
    allowedFactions = { 1, 13 },

    -- true = restricción de facción solo dentro de restrictedZones
    applyFactionOnlyInZones = true,

    -- Zonas extra (además del export de carcel-celdas-la-modelo)
    restrictedZones = {},

    -- Revierte empuje en puertas restringidas sin personal 1/13 cerca
    restrictPushInZones = true,
    pushGuardRadius = 8,
    pushGuardIntervalMs = 350,
    pushRotationToleranceDeg = 1.5,

    -- Opcional: grupos ACL con acceso extra (vacío = solo allowedFactions)
    allowedAclGroups = {},

    sounds = {
        lock = "sounds/lock.wav",
        unlock = "sounds/unlock.wav",
    },
    fallbackFrontEnd = {
        lock = 32,
        unlock = 33,
    },
}

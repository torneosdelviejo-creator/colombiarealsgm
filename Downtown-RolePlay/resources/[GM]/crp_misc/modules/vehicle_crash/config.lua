Config = {
    seatbeltKey = 'c',

    -- Conversión velocidad MTA -> km/h (misma escala que radar / vehicles_auxiliar)
    speedToKmh = 180,

    -- Velocidad mínima para salir volando al chocar
    ejectSpeedKmh = {
        withSeatbelt = 350,
        withoutSeatbelt = 250,
    },

    -- damageImpulseMag (onClientVehicleCollision), no onVehicleDamage
    forceMin = 35,
    heavyForce = 120,
    tireForce = 135,
    decelThreshold = 0.22,
    ejectCooldownMs = 3000,

    -- Compensación de ping: evita eyecciones por desync de velocidad
    pingCompensation = {
        enabled = true,
        highPing = 100,       -- ms; a partir de aquí se endurecen las reglas
        maxPing = 280,        -- ms; factor máximo de compensación
        decelMult = 1.85,     -- umbral de desaceleración × esto con ping alto
        minForceMult = 1.35,  -- fuerza mínima de colisión × esto con ping alto
        peakWindowMs = 450,   -- ventana del pico de velocidad (ms) con ping alto
        sustainedSpeedMs = 280, -- ms mínimos a velocidad de eyección antes de contar desaceleración
        decelFrames = 3,      -- frames consecutivos de desaceleración dura requeridos
        sampleIntervalMs = 55, -- muestreo de velocidad (no cada frame; reduce falsos por desync)
    },

    eject = {
        inheritVelocity = 0.75,
        forwardBoost = 0.28,
        upBoost = 0.10,
        minSpeed = 0.28,
        maxSpeed = 0.72,
        spawnForward = 0.85,
        spawnUp = 0.35,
        -- Anti pared: processLineOfSight + clamp distancia
        maxSpawnDistance = 1.8,
        wallClearance = 0.65,
        groundOffset = 0.15,
        pedClearRadius = 0.42,
        momentumMs = 280,
        momentumKeep = 0.55,
    },

    anim = {
        -- crp_anims_02 reemplaza estas del bloque ped/bikes
        flyBlock = 'ped',
        flyName = 'BIKE_fall_off',
        landBlock = 'ped',
        landNames = { 'FLOOR_hit_f', 'FLOOR_hit', 'KO_skid_front' },
        landDuration = 4000,
    },

    fadeMs = 1800,

    knockoutMs = 15000,
    knockoutDelayMs = 1600,

    knockoutAnim = {
        block = 'crack',
        name = 'crckidle4',
    },

    excludeTypes = {
        Bike = true,
        BMX = true,
        Quad = true,
    },
}

function Config.getVehicleSpeedKmh(vehicle)
    if not isElement(vehicle) then return 0 end
    local vx, vy, vz = getElementVelocity(vehicle)
    return math.sqrt(vx * vx + vy * vy + vz * vz) * (Config.speedToKmh or 180)
end

function Config.getEjectSpeedThreshold(hasSeatbelt)
    local limits = Config.ejectSpeedKmh or {}
    if hasSeatbelt then
        return limits.withSeatbelt or 350
    end
    return limits.withoutSeatbelt or 250
end

function Config.canEjectAtSpeed(vehicle, hasSeatbelt, speedKmhOverride)
    local speedKmh = tonumber(speedKmhOverride) or Config.getVehicleSpeedKmh(vehicle)
    return speedKmh > Config.getEjectSpeedThreshold(hasSeatbelt), speedKmh
end

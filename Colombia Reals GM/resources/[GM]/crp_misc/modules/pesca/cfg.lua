FishingCfg = {
    -- ID único registrado en newmodels_red (object)
    modelId = 52001,
    baseModelId = 1337,

    dff = "modules/pesca/assets/models/spinCJ.dff",
    txd = "modules/pesca/assets/models/fishingmod2.txd",

    interactRadius = 2.5,

    -- Profundidad del pez bajo el punto "cast" (agua del puente)
    fishCastDepth = 6.0,

    -- Ajuste fino global si la caña no alinea con el agua (+/- grados)
    defaultHeadingOffset = 0,

    -- Peces lejanos (respaldo si un spot no tiene "cast")
    fishSpawns = {
        { x = 2058.7958984375, y = -130.7353515625, z = -8.0689420700073 },
        { x = 2036.56640625, y = -124.4423828125, z = -7.6902961730957 },
        { x = 2047.2509765625, y = -94.7861328125, z = -6.43705701828 },
        { x = 2068.228515625, y = -70.373046875, z = -7.1946077346802 },
        { x = 2091.52734375, y = -48.52734375, z = -7.5518412590027 },
    },

    -- Dos puentes lado a lado
    -- e     = coordenadas donde pulsas E (en el puente)
    -- cast  = punto en el agua hacia donde debe apuntar la caña
    -- headingOffset = ajuste opcional en grados si hace falta (ej: 5 o -8)
    spots = {
        {
            name = "Puente 1",
            e = { 2118.0966796875, -88.3544921875, 1.203125 },
            cast = { 2097.4296875, -58.568359375, -0.55000001192093 },
        },
        {
            name = "Puente 2",
            e = { 2109.9873046875, -93.923828125, 1.203125 },
            cast = { 2085.740234375, -64.5830078125, -0.55000001192093 },
        },
    },

    ifpFile = "modules/pesca/Fishingmod2.ifp",
    ifpBlock = "crp_misc.Fishingmod2",

    -- 1) Lanzamiento de la caña (animación GTA, una sola vez)
    introAnim = {
        block = "BASEBALL",
        anim = "Bat_4",
        durationMs = 1200,
    },

    -- 2) Espera pescando en bucle antes de que pique
    loopAnim = {
        block = "crp_misc.Fishingmod2",
        anim = "gg_katushka_idle",
    },
    waitBeforeBiteMs = 120000, -- 2 minutos

    -- 3) Secuencia cuando el pez pica hasta guardarlo
    catchPhases = {
        {
            id = "hook_1",
            block = "crp_misc.Fishingmod2",
            anim = "gg_zacepilas_riba",
            durationMs = 2800,
            loop = false,
            fishAction = "bite",
        },
        {
            id = "hook_2",
            block = "crp_misc.Fishingmod2",
            anim = "gg_zacepilas_riba",
            durationMs = 2800,
            loop = false,
            fishAction = "struggle",
        },
        {
            id = "pull",
            block = "crp_misc.Fishingmod2",
            anim = "gg_pick_fish",
            durationMs = 9000,
            loop = true,
            fishAction = "pull",
            hideRod = false,
        },
        {
            id = "hold",
            block = "crp_misc.Fishingmod2",
            anim = "gg_fih_idle",
            durationMs = 4500,
            loop = true,
            fishAction = "hand",
            hideRod = true,
        },
        {
            id = "mycop",
            block = "crp_misc.Fishingmod2",
            anim = "gg_mycop",
            durationMs = 3500,
            loop = false,
            fishAction = "keep",
            hideRod = true,
        },
        {
            id = "store",
            block = "crp_misc.Fishingmod2",
            anim = "gg_zabral_fish",
            durationMs = 3200,
            loop = false,
            fishAction = "store",
            hideRod = true,
        },
    },

    -- Compatibilidad con código anterior
    animName = "gg_katushka_idle",

    rodAttach = {
        bone = 25,
        x = 0.12,
        y = 0.05,
        z = 0.0,
        rx = 0.0,
        ry = 0.0,
        rz = 180.0,
    },

    fish = {
        modelId = 52002,
        baseModelId = 241,
        dff = "modules/pesca/assets/models/fish1.dff",
        txd = "modules/pesca/assets/models/fishingmod2.txd",
        -- Respaldo si no hay fishSpawns en cfg
        waterOffset = { forward = 4.0, right = 0.0, up = -1.4 },
        pullEndOffset = { forward = 0.55, right = 0.0, up = 0.25 },
        handAttach = {
            bone = 25,
            x = 0.04,
            y = 0.02,
            z = 0.0,
            rx = 0.0,
            ry = 90.0,
            rz = 0.0,
        },
        anim = {
            block = "crp_misc.Fishingmod2",
            anim = "fish_idle",
        },
    },
}

-- Convierte spots del cfg (formato simple o legacy) a { x, y, z, castTarget?, castLine?, heading? }
local function fishingVec3(raw, fallbackZ)
    if type(raw) ~= "table" then
        return nil
    end
    local x = raw[1] or raw.x
    local y = raw[2] or raw.y
    local z = raw[3] or raw.z or fallbackZ
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not x or not y or not z then
        return nil
    end
    return { x = x, y = y, z = z }
end

function FishingCfg_getSpots()
    local cfg = FishingCfg or {}
    local rawSpots = cfg.spots
    if type(rawSpots) ~= "table" or #rawSpots == 0 then
        if cfg.spot then
            rawSpots = { cfg.spot }
        else
            return {}
        end
    end

    local normalized = {}
    for i = 1, #rawSpots do
        local spot = rawSpots[i]
        if type(spot) == "table" then
            local pos = fishingVec3(spot.e or spot.pos) or fishingVec3(spot)
            if pos then
                local cast = fishingVec3(spot.cast, pos.z) or spot.castTarget
                normalized[#normalized + 1] = {
                    name = spot.name,
                    x = pos.x,
                    y = pos.y,
                    z = pos.z,
                    castTarget = cast,
                    castLine = spot.castLine,
                    heading = spot.heading,
                    headingOffset = spot.headingOffset,
                }
            end
        end
    end
    return normalized
end

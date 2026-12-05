FACTION_POLICE = 1
FACTION_ARMY = 13

AFK_PAUSE_SECONDS = 5 * 60
LOG_KEEP_DAYS = 2

POLICE_UNIFORM_SKINS = {
    [281] = true,
    [266] = true,
    [280] = true,
    [284] = true,
    [312] = true,
    [307] = true,
    [142] = true,
    [150] = true,
    [63]  = true,
    [64]  = true,
    [99]  = true,
    [286] = true,
    [287] = true,
    [288] = true,
    [15]  = true,
    [19]  = true,
    [61]  = true,
}

ARMY_UNIFORM_SKINS = {
    [312] = true,
    [289] = true,
    [272] = true,
    [253] = true,
    [96]  = true,
    [132] = true,
    [254] = true,
    [273] = true,
    [79]  = true,
}

REQUIRE_UNIFORMES_BACKUP = false
REQUIRE_UNIFORM_FOR_DUTY = false

PRESTIGE_RANKS = {
    { hours = 0,   name = "Aspirante", color = {160, 160, 160} },
    { hours = 10,  name = "Recluta",   color = {120, 180, 255} },
    { hours = 15,  name = "Cadete",    color = {100, 190, 220} },
    { hours = 20,  name = "Operativo", color = {80, 200, 140} },
    { hours = 35,  name = "Oficial",   color = {255, 200, 80} },
    { hours = 50,  name = "Veterano",  color = {255, 160, 70} },
    { hours = 100, name = "Elite",     color = {255, 120, 60} },
    { hours = 250, name = "Leyenda",   color = {220, 80, 255} },
}

ACHIEVEMENTS = {
    {
        id = "duty_10",
        title = "Primer Turno",
        desc = "Acumula 10 horas en servicio",
        type = "hours",
        target = 10,
        rewardMoney = 75000000,
        rewardLabel = "$75.000.000",
    },
    {
        id = "duty_15",
        title = "Turno Extendido",
        desc = "Acumula 15 horas en servicio",
        type = "hours",
        target = 15,
        rewardMoney = 105000000,
        rewardLabel = "$105.000.000",
    },
    {
        id = "duty_20",
        title = "Servicio Firme",
        desc = "Acumula 20 horas en servicio",
        type = "hours",
        target = 20,
        rewardMoney = 145000000,
        rewardLabel = "$145.000.000",
    },
    {
        id = "duty_35",
        title = "Compromiso",
        desc = "Acumula 35 horas en servicio",
        type = "hours",
        target = 35,
        rewardMoney = 175000000,
        rewardLabel = "$175.000.000",
    },
    {
        id = "duty_50",
        title = "Servicio Constante",
        desc = "Acumula 50 horas en servicio",
        type = "hours",
        target = 50,
        rewardMoney = 300000000,
        rewardLabel = "$300.000.000",
    },
    {
        id = "duty_100",
        title = "Centurion",
        desc = "Acumula 100 horas en servicio",
        type = "hours",
        target = 100,
        rewardMoney = 550000000,
        rewardLabel = "$550.000.000",
    },

    {
        id = "streak_5",
        title = "Racha Inicial",
        desc = "5 dias seguidos entrando en duty",
        type = "streak",
        target = 5,
        rewardMoney = 25000000,
        rewardLabel = "$25.000.000",
    },
    {
        id = "streak_10",
        title = "Racha Firme",
        desc = "10 dias seguidos entrando en duty",
        type = "streak",
        target = 10,
        rewardMoney = 40000000,
        rewardLabel = "$40.000.000",
    },
    {
        id = "streak_20",
        title = "Racha de Hierro",
        desc = "20 dias seguidos entrando en duty",
        type = "streak",
        target = 20,
        rewardMoney = 55000000,
        rewardLabel = "$55.000.000",
    },
    {
        id = "arrests_50",
        title = "Mano Firme",
        desc = "50 arrestos (no cuenta misma faccion)",
        type = "arrests",
        target = 50,
        rewardMoney = 55000000,
        rewardLabel = "$55.000.000",
    },
    {
        id = "arrests_60",
        title = "Brazo de la Ley",
        desc = "60 arrestos (no cuenta misma faccion)",
        type = "arrests",
        target = 60,
        rewardMoney = 60000000,
        rewardLabel = "$60.000.000",
    },
    {
        id = "cuffs_50",
        title = "Esposas Listas",
        desc = "50 esposamientos (no cuenta misma faccion)",
        type = "cuffs",
        target = 50,
        rewardMoney = 60000000,
        rewardLabel = "$60.000.000",
    },

}

function getPrestigeRank(totalHours)
    local actual = PRESTIGE_RANKS[1]
    for _, rango in ipairs(PRESTIGE_RANKS) do
        if totalHours >= rango.hours then
            actual = rango
        end
    end
    return actual
end

function formatHours(segundos)
    segundos = math.max(0, tonumber(segundos) or 0)
    local horas = math.floor(segundos / 3600)
    local minutos = math.floor((segundos % 3600) / 60)
    return string.format("%dh %02dm", horas, minutos)
end

function formatHoursShort(segundos)
    segundos = math.max(0, tonumber(segundos) or 0)
    return string.format("%.1fh", segundos / 3600)
end

function formatMoneyLabel(monto)
    monto = tonumber(monto) or 0
    local texto = tostring(math.floor(monto))
    local salida = texto:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
    return "$" .. salida
end

function getPlayerUniformSkinID(jugador)
    if not isElement(jugador) then return 0 end
    local personalizado = tonumber(getElementData(jugador, "skinID"))
    if personalizado and personalizado > 0 then return personalizado end
    return tonumber(getElementModel(jugador)) or 0
end

function esSkinPermitidaParaFaccion(skin, faccionID)
    skin = tonumber(skin) or 0
    faccionID = tonumber(faccionID) or 0
    if faccionID == FACTION_POLICE then
        return POLICE_UNIFORM_SKINS[skin] == true
    elseif faccionID == FACTION_ARMY then
        return ARMY_UNIFORM_SKINS[skin] == true
    end
    return false
end

function hasFactionUniform(jugador, faccionID)
    -- Uniforme desactivado: el duty cuenta sin validar skin/uniformes.
    if not REQUIRE_UNIFORM_FOR_DUTY then
        return true
    end
    if not isElement(jugador) then return false end
    if getElementType(jugador) ~= "player" then return false end
    faccionID = tonumber(faccionID) or 0

    local skin = getPlayerUniformSkinID(jugador)
    if not esSkinPermitidaParaFaccion(skin, faccionID) then
        return false
    end

    if REQUIRE_UNIFORMES_BACKUP then
        if not getElementData(jugador, "uniformes:active") then
            return false
        end
        local marcado = tonumber(getElementData(jugador, "uniformes:skin"))
        if marcado and marcado ~= skin then
            return false
        end
        local respaldo = getElementData(jugador, "oldModel")
        if not respaldo then
            return false
        end
        if tonumber(respaldo) == skin then
            return false
        end
    end

    return true
end

BOLSA_BASURA = {
    ModelId = 1265,
    AltModelId = 1440,
    PickupDistance = 3.5,
    HideRadius = 1.8,
    -- Offsets para crp_attach 1.2.x. Tras editar: /bolsaattach o restart crp_bolsa_basura
    Attach = {
        bone = "right-hand",
        x = 0.18,
        y = 0.0,
        z = 0.18,
        rx = -90,
        ry = 0,
        rz = 0,
    },
}

-- Economía: $3.000.000 por minuto de ruta (jugador). Facción recibe la mitad por ruta completada.
BASURERO_JOB = { -- 2200.142578125, -1973.12109375, 13.557846069336
    PayPerMinute = 4000000,
    FactionPayRatio = 0.5,
    Npc = {
        model = 16,
        x = 2159.6567382812,
        y = -1995.6322021484,
        z = 13.763380050659,
        rot = 225.59944152832,
        name = "Aureliano Buendia",
        idleBlock = "ped",
        idleAnim = "IDLE_stance",
    },
    TruckSpawn = {
        x = 2200.552734375,
        y = -1979.0166015625,
        z = 13.557745933533,
        rot = 96.722381591797,
    },
    -- Mismo punto para todas las zonas: devolver camion (sin pago extra ni tiempo en menu)
    ReturnDepot = {
        x = 2200.552734375,
        y = -1979.0166015625,
        z = 13.557745933533,
        radius = 8,
        markerSize = 5,
    },
    TruckModel = 408,
    -- Faccion de aseo / basura (characterID vehiculos = -FactionId)
    FactionId = 65,
    -- Skin obligatoria para hablar con el NPC e iniciar turno
    UniformSkin = 16,
    -- Metros alrededor del jugador para listar e invitar acompañante en duo
    DuoInviteRadius = 25,
    -- Comando para cancelar la ruta sin pago (util si se reinicia el resource)
    AbandonCommand = "abandonarruta",
    -- Anti-spam al interactuar con el NPC sin requisitos
    NpcRejectCooldownMs = 10000,
    NpcClickCooldownMs = 1500,
    -- Ajustes cliente (menos timers = menos carga; ayuda con network trouble)
    InteractScanMs = 450,
    GpsRefreshMs = 750,
    ReturnDepotCheckMs = 900,
    DuoGpsSyncMs = 1500,
    -- Radio para ver animacion de tirar basura (conductor / duo cercano)
    ThrowViewRadius = 50,
}

function getBasureroShiftModeBags(zone, mode)
    zone = zone or {}
    mode = tostring(mode or "solo")
    local base = zone.bags or {}
    if mode ~= "trio" then
        return base
    end
    local extra = zone.bagsTrioExtra or {}
    local out = {}
    for i, pt in ipairs(base) do
        out[i] = pt
    end
    local offset = #base
    for i, pt in ipairs(extra) do
        out[offset + i] = pt
    end
    return out
end

function getBasureroBagCount(zone, mode)
    return #getBasureroShiftModeBags(zone, mode)
end

local function buildZones()
    local zones = {}
    local spawns = BASURERO_SPAWNS or {}
    local labels = BASURERO_ZONE_LABELS or {}
    local payPerMin = tonumber(BASURERO_JOB.PayPerMinute) or 3000000
    local factionRatio = tonumber(BASURERO_JOB.FactionPayRatio) or 0.5

    for zoneId, data in pairs(spawns) do
        local bags = data.bags or {}
        local bagsTrioExtra = data.bagsTrioExtra or {}
        local est = tonumber(data.estMinutes) or 2
        local estDuo = tonumber(data.estMinutesDuo) or math.max(2, math.floor(est * 0.6))
        local estTrio = tonumber(data.estMinutesTrio) or estDuo
        local soloPay = tonumber(data.soloPay) or math.floor(est * payPerMin)
        local duoPay = tonumber(data.duoPay) or math.floor(estDuo * payPerMin)
        local trioPay = tonumber(data.trioPay) or duoPay
        local factionPaySolo = math.floor(soloPay * factionRatio)
        local factionPayDuo = math.floor(duoPay * factionRatio)
        local factionPayTrio = math.floor(trioPay * factionRatio)

        zones[zoneId] = {
            id = zoneId,
            label = labels[zoneId] or zoneId,
            model = tonumber(data.model) or 1440,
            estMinutes = est,
            estMinutesDuo = estDuo,
            estMinutesTrio = estTrio,
            soloPay = soloPay,
            duoPay = duoPay,
            trioPay = trioPay,
            factionPaySolo = factionPaySolo,
            factionPayDuo = factionPayDuo,
            factionPayTrio = factionPayTrio,
            totalPay = soloPay,
            bags = bags,
            bagsTrioExtra = bagsTrioExtra,
            bagCount = #bags,
            bagCountTrio = #bags + #bagsTrioExtra,
        }
    end
    return zones
end

BASURERO_JOB.Zones = buildZones()

function formatMoney(amount)
    local s = tostring(math.floor(tonumber(amount) or 0))
    local out = ""
    local len = #s
    for i = 1, len do
        out = out .. s:sub(i, i)
        if (len - i) % 3 == 0 and i < len then
            out = out .. "."
        end
    end
    return out
end

--[[
    Aim (aimbot / silent aim). Requiere bullet_sync = 1.

    Coherencia por disparo (señales fuertes, con contador de infracciones):
    - aim_other_world:  la víctima impactada está en otra dimensión o interior.
    - aim_out_of_range: impacto más allá del alcance del arma (weapon_range * aim_range_factor).
    - aim_hit_mismatch: el punto final del disparo está lejos de la víctima, con margen por
                        velocidad de la víctima y ping de ambos.

    Estadística por ventana de aim_min_shots disparos (señales débiles):
    - aim_headshot_ratio: proporción de daño a la cabeza (bodypart 9) sobre el daño a jugadores.
    - aim_accuracy:       impactos/disparos por encima de un valor absoluto o de la media del
                          servidor + aim_accuracy_sigma desviaciones.
    - aim_off_angle:      impactos con un ángulo grande entre la orientación del tirador y la
                          dirección del disparo (típico del silent aim; puede falsearse).
    Cada ventana se registra con peso 0 (aim_window) para tener histórico en la base de datos.
]]

local BULLET_WEAPONS = {
    [22] = true, [23] = true, [24] = true, [28] = true, [29] = true, [30] = true,
    [31] = true, [32] = true, [33] = true, [34] = true, [38] = true,
}
local SHOTGUNS = { [25] = true, [26] = true, [27] = true }
local HEAD = 9

local rangeCache = {}
local baseline = { n = 0, sum = 0, sum2 = 0 }

local function weaponRange(weapon)
    local r = rangeCache[weapon]
    if r == nil then
        r = tonumber(getWeaponProperty(weapon, "pro", "weapon_range")) or false
        rangeCache[weapon] = r
    end
    return r or nil
end

local function newWindow(now)
    return { start = now, shots = 0, hits = 0, dmg = 0, heads = 0, offAngle = 0, longHits = 0 }
end

local function aimState(s, now)
    local a = s.aim
    if not a then
        a = { win = newWindow(now), total = newWindow(now) }
        s.aim = a
    end
    return a
end

local function headingTo(x1, y1, x2, y2)
    local t = -math.deg(math.atan2(x2 - x1, y2 - y1))
    return t < 0 and t + 360 or t
end

local function angleDiff(a, b)
    local d = math.abs(a - b) % 360
    return d > 180 and 360 - d or d
end

local function speedOf(element)
    local vx, vy, vz = getElementVelocity(element)
    if not vx then return 0 end
    return math.sqrt(vx * vx + vy * vy + vz * vz) * 50
end

local function coherenceStrike(player, s, code, details, now)
    local cfg = Guard.cfg
    local reached, count = Guard.strike(s, code, cfg.aim_coherence_window_ms, cfg.aim_coherence_strikes, now)
    if reached then
        details.strikes = count
        Guard.flag(player, "aim", code, nil, details)
    end
end

local function bump(a, field, n)
    a.win[field] = a.win[field] + (n or 1)
    a.total[field] = a.total[field] + (n or 1)
end

addEventHandler("onPlayerWeaponFire", root, function(weapon, endX, endY, endZ, hitElement, startX, startY, startZ)
    local cfg = Guard.cfg
    if not cfg.aim_enabled then return end
    if not BULLET_WEAPONS[weapon] and not SHOTGUNS[weapon] then return end

    local shooter = source
    local now = getTickCount()
    local s = Guard.getState(shooter)
    local a = aimState(s, now)
    local isShotgun = SHOTGUNS[weapon]

    if not isShotgun then bump(a, "shots") end
    if not Guard.isPlayer(hitElement) or hitElement == shooter then return end

    if getElementDimension(hitElement) ~= getElementDimension(shooter)
        or getElementInterior(hitElement) ~= getElementInterior(shooter) then
        coherenceStrike(shooter, s, "aim_other_world", { weapon = weapon, target = hitElement }, now)
        return
    end

    local tx, ty, tz = getElementPosition(hitElement)
    local distance = getDistanceBetweenPoints3D(startX, startY, startZ, tx, ty, tz)

    local range = weaponRange(weapon)
    if range and distance > range * cfg.aim_range_factor + 5 then
        coherenceStrike(shooter, s, "aim_out_of_range", {
            weapon = weapon, distance = distance, range = range, target = hitElement,
        }, now)
    end

    local lag = (getPlayerPing(shooter) + getPlayerPing(hitElement)) / 1000
    local tolerance = cfg.aim_end_tolerance_m + speedOf(hitElement) * lag * 1.5
    local endGap = getDistanceBetweenPoints3D(endX, endY, endZ, tx, ty, tz)
    if endGap > tolerance then
        coherenceStrike(shooter, s, "aim_hit_mismatch", {
            weapon = weapon, gap = endGap, tolerance = tolerance, target = hitElement,
        }, now)
    end

    if isShotgun then return end
    bump(a, "hits")
    if distance >= cfg.aim_long_range_m then bump(a, "longHits") end

    if not getPedOccupiedVehicle(shooter) then
        local _, _, rz = getElementRotation(shooter)
        if angleDiff(rz, headingTo(startX, startY, endX, endY)) > cfg.aim_angle_limit then
            bump(a, "offAngle")
        end
    end
end)

addEventHandler("onPlayerDamage", root, function(attacker, weapon, bodypart)
    if not Guard.cfg.aim_enabled or not BULLET_WEAPONS[weapon] then return end
    if not Guard.isPlayer(attacker) or attacker == source then return end
    local a = aimState(Guard.getState(attacker), getTickCount())
    bump(a, "dmg")
    if bodypart == HEAD then bump(a, "heads") end
end)

local function baselineStats()
    if baseline.n < 10 then return nil end
    local mean = baseline.sum / baseline.n
    local variance = math.max(0, baseline.sum2 / baseline.n - mean * mean)
    return mean, math.sqrt(variance)
end

local function addToBaseline(acc)
    baseline.n = baseline.n + 1
    baseline.sum = baseline.sum + acc
    baseline.sum2 = baseline.sum2 + acc * acc
    if baseline.n > 500 then
        baseline.n, baseline.sum, baseline.sum2 = baseline.n / 2, baseline.sum / 2, baseline.sum2 / 2
    end
end

local function evaluateWindow(player, a, now)
    local cfg = Guard.cfg
    local w = a.win
    local acc = w.hits / w.shots
    local headRatio = w.dmg > 0 and w.heads / w.dmg or 0
    local offRatio = w.hits > 0 and w.offAngle / w.hits or 0
    local mean, std = baselineStats()

    local details = {
        shots = w.shots, hits = w.hits, accuracy = acc, dmg = w.dmg, heads = w.heads,
        headshot_ratio = headRatio, off_angle = w.offAngle, long_hits = w.longHits,
        server_mean = mean, server_std = std, seconds = (now - w.start) / 1000,
    }
    Guard.flag(player, "aim", "aim_window", 0, details)

    if w.dmg >= cfg.aim_min_player_hits and headRatio >= cfg.aim_headshot_ratio then
        Guard.flag(player, "aim", "aim_headshot_ratio", nil, details)
    end
    local outlier = mean and acc > mean + cfg.aim_accuracy_sigma * std and acc > 0.35
    if acc >= cfg.aim_accuracy_abs or outlier then
        Guard.flag(player, "aim", "aim_accuracy", nil, details)
    end
    if w.hits >= 20 and offRatio >= cfg.aim_offangle_ratio then
        Guard.flag(player, "aim", "aim_off_angle", nil, details)
    end

    addToBaseline(acc)
    a.win = newWindow(now)
end

local function sample(player, s, now)
    local a = s.aim
    if a and a.win.shots >= Guard.cfg.aim_min_shots then evaluateWindow(player, a, now) end
end

function Guard.aimSummary(player)
    local s = Guard.players[player]
    if not s or not s.aim then return nil end
    local function fmt(w)
        local acc = w.shots > 0 and w.hits / w.shots * 100 or 0
        local hs = w.dmg > 0 and w.heads / w.dmg * 100 or 0
        local off = w.hits > 0 and w.offAngle / w.hits * 100 or 0
        return ("disparos=%d impactos=%d (%.0f%%) cabeza=%d/%d (%.0f%%) angulo_anomalo=%.0f%% lejanos=%d"):format(
            w.shots, w.hits, acc, w.heads, w.dmg, hs, off, w.longHits)
    end
    local mean, std = baselineStats()
    local server = mean and ("media servidor=%.0f%% +-%.0f%%"):format(mean * 100, std * 100) or "media servidor=sin datos"
    return fmt(s.aim.total), fmt(s.aim.win), server
end

Guard.registerModule({ name = "aim", enabledKey = "aim_enabled", sample = sample })

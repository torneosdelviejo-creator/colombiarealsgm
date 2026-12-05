--[[ Horario weed — siembra maceta + mesa de porros ]]

Config = Config or {}

-- Forzar config (no usar "or"): si no, un .luac viejo deja timezoneOffsetHours = -5
-- y el menú cree que son 5 horas menos que el HUD.
Config.WeedWorkHours = {
    enabled = true,
    -- 0 = misma hora que el HUD (getRealTime). No restar -5 otra vez.
    timezoneOffsetHours = 0,
    startHour = 11,
    startMinute = 0,
    endHour = 24,
    endMinute = 59,
    denyMessage = "Esta actividad solo está disponible de 11:00 a 23:59 (hora del servidor).",
}

WeedWorkHours = WeedWorkHours or {}

local function getCfg()
    return Config.WeedWorkHours or {}
end

function WeedWorkHours.getColombiaHourMinute()
    local cfg = getCfg()
    local offsetHours = tonumber(cfg.timezoneOffsetHours) or 0
    -- Misma base que crp_hud_pro (getRealTime hour/minute)
    local t = getRealTime()
    local totalMin = (tonumber(t.hour) or 0) * 60 + (tonumber(t.minute) or 0) + offsetHours * 60
    totalMin = totalMin % (24 * 60)
    if totalMin < 0 then
        totalMin = totalMin + 24 * 60
    end
    return math.floor(totalMin / 60), totalMin % 60
end

function WeedWorkHours.isActive()
    local cfg = getCfg()
    if cfg.enabled == false then
        return true
    end

    local startH = tonumber(cfg.startHour) or 13
    local startM = tonumber(cfg.startMinute) or 0
    local endH = tonumber(cfg.endHour) or 23
    local endM = tonumber(cfg.endMinute) or 59
    local h, m = WeedWorkHours.getColombiaHourMinute()
    local now = h * 60 + m
    local startMin = startH * 60 + startM
    local endMin = endH * 60 + endM

    if startMin <= endMin then
        return now >= startMin and now <= endMin
    end
    return now >= startMin or now <= endMin
end

function WeedWorkHours.getDenyMessage()
    local h, m = WeedWorkHours.getColombiaHourMinute()
    local base = tostring(getCfg().denyMessage or "Fuera del horario permitido.")
    return string.format("%s (ahora %02d:%02d).", base, h, m)
end

function WeedWorkHours.getWindowLabel()
    local cfg = getCfg()
    local sh = tonumber(cfg.startHour) or 13
    local sm = tonumber(cfg.startMinute) or 0
    local eh = tonumber(cfg.endHour) or 23
    local em = tonumber(cfg.endMinute) or 59
    return string.format("%d:%02d - %d:%02d", sh, sm, eh, em)
end

function WeedWorkHours.getSubtitle()
    local h, m = WeedWorkHours.getColombiaHourMinute()
    return string.format("Horario permitido: %s | Ahora: %02d:%02d", WeedWorkHours.getWindowLabel(), h, m)
end

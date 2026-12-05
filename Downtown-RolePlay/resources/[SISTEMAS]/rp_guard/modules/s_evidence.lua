--[[
    Evidencias: capturas de pantalla con takePlayerScreenShot.
    - Automáticas cuando una detección con peso lleva la puntuación a evidence_auto_score
      (una por jugador cada evidence_cooldown_ms).
    - Manuales con /acshot <jugador>.
    Se guardan en rp_guard/evidence/. Estados posibles: "ok", "disabled" (el jugador desactivó
    la subida de capturas en sus ajustes) y "minimized". Las capturas reflejan lo que MTA dibuja;
    un overlay externo de un cheat puede no aparecer.
]]

local pending = {}

function Guard.takeEvidence(player, reason, requestedBy)
    if not Guard.isPlayer(player) then return false end
    local cfg = Guard.cfg
    local s = Guard.getState(player)
    local now = getTickCount()
    if not requestedBy and s.evidenceAt and now - s.evidenceAt < cfg.evidence_cooldown_ms then return false end
    s.evidenceAt = now

    local tag = ("rpg_%d_%d"):format(now, math.random(1000, 9999))
    pending[tag] = { reason = reason, by = requestedBy }
    return takePlayerScreenShot(player, cfg.evidence_width, cfg.evidence_height, tag, cfg.evidence_quality, 5000)
end

addEventHandler("onPlayerScreenShot", root, function(fromResource, status, imageData, timestamp, tag)
    if fromResource ~= resource then return end
    local info = pending[tag]
    if not info then return end
    pending[tag] = nil

    local requester = isElement(info.by) and info.by or nil
    if status ~= "ok" then
        Guard.flag(source, "evidence", "screenshot_" .. tostring(status), 0, { reason = info.reason })
        if requester then outputChatBox("[rp_guard] captura no disponible: " .. tostring(status), requester, 255, 140, 0) end
        return
    end

    local id = Guard.playerIdentity(source)
    local t = getRealTime()
    local path = ("evidence/%04d%02d%02d_%02d%02d%02d_%s.jpg"):format(
        t.year + 1900, t.month + 1, t.monthday, t.hour, t.minute, t.second, id.serial:sub(1, 12))
    local file = fileCreate(path)
    if not file then return end
    fileWrite(file, imageData)
    fileClose(file)

    Guard.flag(source, "evidence", "screenshot", 0, {
        file = path, reason = info.reason, by = requester and getPlayerName(requester) or tostring(info.by or "auto"),
    })
    Guard.notifyAdmins(("[rp_guard] captura de %s guardada: %s (%s)"):format(id.name, path, tostring(info.reason)))
end)

Guard.onFlag(function(player, entry)
    local cfg = Guard.cfg
    if cfg.evidence_auto_screenshot and entry.weight > 0 and entry.score >= cfg.evidence_auto_score then
        Guard.takeEvidence(player, entry.code)
    end
end)

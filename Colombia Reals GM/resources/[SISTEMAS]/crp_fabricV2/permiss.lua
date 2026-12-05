local TIMEZONE_OFFSET_HOURS = -5

function getColombiaMinutesOfDay()
    local rt = getRealTime(nil, true)
    local total = rt.hour * 60 + rt.minute + TIMEZONE_OFFSET_HOURS * 60
    total = total % (24 * 60)
    if total < 0 then
        total = total + 24 * 60
    end
    return total
end

function getPlayerFabricaFactionType(player)
    return nil
end

function fabricaEsFaccionIlegal(player)
    if not isElement(player) then return false end
    if exports.factions and exports.factions.isPlayerInFactionType then
        for _, t in ipairs({3, 4, 5}) do
            local ok, inFac = pcall(function()
                return exports.factions:isPlayerInFactionType(player, t)
            end)
            if ok and inFac then
                return true
            end
        end
    end
    return false
end

function fabricaNotify(player, msg)
    if exports["crp_notify"] and exports["crp_notify"].AddDefault then
        exports["crp_notify"]:AddDefault(player, "error", "Fabricacion", msg)
    else
        outputChatBox("[Fabricacion] " .. msg, player, 255, 80, 80)
    end
end

function fabricaValidarGuette(player)
    if not isElement(player) then
        return false
    end
    local mansionRes = getResourceFromName("mansion_guette")
    if not mansionRes or getResourceState(mansionRes) ~= "running" then
        fabricaNotify(player, "La mesa privada de la mansion no esta disponible.")
        return false
    end

    local okUse, canUse = pcall(function()
        return exports.mansion_guette:canUseGuetteFabric(player) == true
    end)
    if okUse and canUse then
        return true
    end

    local okOwner, isOwner = pcall(function()
        return exports.mansion_guette:isGuetteWhitelistAdmin(player) == true
    end)
    if okOwner and isOwner then
        return true
    end

    local okGuest, isGuest = pcall(function()
        return exports.mansion_guette:isGuetteGuest(player) == true
    end)
    if okGuest and isGuest then
        return true
    end

    if getElementData(player, "mansionGuette:canFabric") == true
        or getElementData(player, "mansionGuette:hasKey") == true
        or getElementData(player, "mansionGuette:isOwner") == true then
        return true
    end

    fabricaNotify(player, "Solo el dueno o invitados con llave pueden usar esta mesa.")
    return false
end

function fabricaValidarCcn(player)
    if not isElement(player) then
        return false
    end
    local ccnRes = getResourceFromName("CCN")
    if ccnRes and getResourceState(ccnRes) == "running" and exports.CCN and exports.CCN.isCcnFabricMember then
        local ok, isMember = pcall(function()
            return exports.CCN:isCcnFabricMember(player) == true
        end)
        if ok and isMember then
            return true
        end
    end
    -- Fallback directo por facción 68
    if exports.factions and exports.factions.isPlayerInFaction then
        local ok2, inFac = pcall(function()
            return exports.factions:isPlayerInFaction(player, 68) == true
        end)
        if ok2 and inFac then
            return true
        end
    end
    fabricaNotify(player, "Solo miembros de la faccion CCN pueden usar esta mesa.")
    return false
end

function fabricaValidarFaccion(player)
    local horaDesde = 14 * 60
    local horaHasta = 19 * 60
    local horaActual = getColombiaMinutesOfDay()
    if horaActual >= horaDesde and horaActual < horaHasta then
        return true
    end
    fabricaNotify(player, "La mesa de fabricacion solo esta disponible de 2 PM a 7 PM (hora Colombia).")
    return false
end

function fabricaValidarFaccionIlegal(player)
    if not isElement(player) then return false end
    
    if not fabricaEsFaccionIlegal(player) then
        fabricaNotify(player, "Solo miembros de facciones ilegales pueden usar esta mesa.")
        return false
    end
    
    local horaDesde = 11 * 60
    local horaHasta = 22 * 60 + 30
    local horaActual = getColombiaMinutesOfDay()
    if horaActual >= horaDesde and horaActual < horaHasta then
        return true
    end
    fabricaNotify(player, "La mesa de fabricacion ilegal solo esta disponible de 11 AM a 10:30 PM (hora Colombia).")
    return false
end

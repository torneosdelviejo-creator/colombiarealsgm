local function avisarAsesino(asesino, victima)
    if not isElement(asesino) or getElementType(asesino) ~= "player" then return end
    if not isElement(victima) or asesino == victima then return end

    local nombre = (getPlayerName(victima) or "Alguien"):gsub("#%x%x%x%x%x%x", ""):gsub("_", " ")
    triggerClientEvent(asesino, "crp_notify:push", asesino, "default", "Has asesinado a", nombre, {
        kill = true,
        anchor = "center",
        duration = 5500,
    })
end

function gameOver(attacker)
    local player = client -- siempre el cliente que disparó el evento
    if not isElement(player) or getElementType(player) ~= "player" then return end

    avisarAsesino(attacker, player)

    if getElementData(player, "muerto") == true or isPedDead(player) then
        return
    end

    if getElementData(player, "tiroCabeza:headshot") == true or getElementHealth(player) <= 1 then
        return
    end

    -- Si está en duty de GM, no se ejecuta
    local isOnDuty = getElementData(player, "account:gmduty") == true
    if isOnDuty then
        --outputChatBox("⛔ No puedes usar este evento mientras estás en GM Duty.", player, 255, 0, 0)
        return
    end

    setElementData(player, "tiroCabeza:headshot", true, true)
    setPedHeadless(player, true)
    setElementHealth(player, 1) -- 1 para no dar muerte definitiva
end
addEvent("onGameOver", true)
addEventHandler("onGameOver", root, gameOver)

addEventHandler("onPlayerSpawn", root, function()
    removeElementData(source, "tiroCabeza:headshot")
end)

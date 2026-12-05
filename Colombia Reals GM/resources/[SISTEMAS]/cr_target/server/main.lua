--[[ crp_target — servidor (acciones futuras) ]]

addEvent("crp_target:action", true)
addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    profileId = tostring(profileId or "")
    optionId = tostring(optionId or "")
    if profileId == "" or optionId == "" or optionId == "cerrar" then
        return
    end

    if profileId == "alfombra" and (optionId == "colocar_maceta" or optionId == "retirar_maceta") then
        if exports.cr_alfombra_macetas and exports.cr_alfombra_macetas.handleTargetAction then
            exports.cr_alfombra_macetas:handleTargetAction(player, profileId, optionId, element)
            return
        end
    end

    if profileId == "maceta" and optionId == "plantar" then
        if exports.cr_alfombra_macetas and exports.cr_alfombra_macetas.handleTargetAction then
            exports.cr_alfombra_macetas:handleTargetAction(player, profileId, optionId, element)
            return
        end
    end

    if profileId == "maceta" and optionId == "regar" then
        if exports.cr_alfombra_macetas and exports.cr_alfombra_macetas.handleTargetAction then
            exports.cr_alfombra_macetas:handleTargetAction(player, profileId, optionId, element)
            return
        end
    end

    if profileId == "maceta" and optionId == "cultivar" then
        if exports.cr_alfombra_macetas and exports.cr_alfombra_macetas.handleTargetAction then
            exports.cr_alfombra_macetas:handleTargetAction(player, profileId, optionId, element)
            return
        end
    end

    if profileId == "basura_408" and optionId == "tirar_basura" then
        if getResourceFromName("crp_bolsa_basura") and getResourceState(getResourceFromName("crp_bolsa_basura")) == "running" then
            triggerEvent("crp_bolsa_basura:tirar", player, player, element)
        end
        return
    end

    if profileId == "fabrica_ccn" and optionId == "abrir_fabrica" then
        local ccn = getResourceFromName("CCN")
        if ccn and getResourceState(ccn) == "running" and exports.CCN and exports.CCN.openCcnFabricFromTarget then
            exports.CCN:openCcnFabricFromTarget(player, element)
        else
            outputDebugString("[crp_target] CCN no disponible para fabrica_ccn", 2)
        end
        return
    end

    if profileId == "fabrica_guette" and optionId == "abrir_fabrica" then
        local guette = getResourceFromName("mansion_guette")
        if guette and getResourceState(guette) == "running" then
            -- Dejar que el handler de mansion_guette también responda; aquí solo log
        end
    end

    outputDebugString("[crp_target] " .. getPlayerName(player) .. " -> " .. profileId .. "/" .. optionId, 3)
end)

function setElementTargetProfile(element, profileId)
    if not isElement(element) then
        return false
    end
    profileId = tostring(profileId or ""):lower()
    if profileId == "" then
        removeElementData(element, "crp_target:profile")
    else
        setElementData(element, "crp_target:profile", profileId, true)
    end
    return true
end

addEvent("crp_target:pagar", true)
addEventHandler("crp_target:pagar", root, function(target, amount)
    if client ~= source or not isElement(client) then
        return
    end
    if not isElement(target) or getElementType(target) ~= "player" then
        return
    end
    amount = tonumber(amount)
    if not amount or math.ceil(amount) ~= amount or amount <= 0 then
        outputChatBox("Cantidad inválida.", client, 255, 0, 0)
        return
    end
    local res = getResourceFromName("players_auxiliar")
    if not res or getResourceState(res) ~= "running" then
        outputChatBox("No se pudo completar el pago.", client, 255, 0, 0)
        return
    end
    exports.players_auxiliar:pagarJugador(client, target, amount)
end)

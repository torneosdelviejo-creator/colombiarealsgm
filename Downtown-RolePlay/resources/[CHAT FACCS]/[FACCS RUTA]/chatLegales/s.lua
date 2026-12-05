function mensajePolicial(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")

    if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
        for _, v in ipairs(getElementsByType("player")) do
            outputChatBox(
                "#00D10A[ LEGAL ] #FFFFFF[#FFFFFFCIRCULO #D1A532SALVATORE #FFFFFF]: "..mensajeAnuncio,
                v, 255, 255, 255, true
            )
        end
    else
        outputChatBox("Tienes que ingresar un texto para el anuncio.", source, 255, 0, 0)
    end
end

addCommandHandler("cscs", mensajePolicial)


function mensajePolicial2(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 48) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#00D10A[ LEGAL ] #FFFFFF[#0CA300ECOP#D1C900ETROL#FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("eco", mensajePolicial2)


function mensajePolicial3(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")

    -- Validar facción
    if not exports.factions:isPlayerInFaction(source, 19) then
        return outputChatBox("No perteneces a esta facción.", source, 255, 0, 0)
    end

    -- Obtener characterID
    local charID = exports.players:getCharacterID(source)
    if not charID then
        return outputChatBox("No se pudo verificar tu personaje.", source, 255, 0, 0)
    end

    -- CONSULTA REAL A LA DB (igual que en el bus)
    local result = exports.sql:query_assoc_single(
        "SELECT factionRank FROM character_to_factions WHERE factionID = 19 AND characterID = "..charID
    )

    if not result or not result.factionRank then
        return outputChatBox("No se pudo verificar tu rango.", source, 255, 0, 0)
    end

    local rango = tonumber(result.factionRank)

    -- 🔒 RANGO MÍNIMO PARA ANUNCIOS
    if rango < 10 then
        return outputChatBox("Solo directivos (rango +10) pueden usar este comando.", source, 255, 0, 0)
    end

    -- Validar mensaje
    if mensajeAnuncio == "" then
        return outputChatBox("Debes escribir un mensaje.", source, 255, 0, 0)
    end

    -- Enviar anuncio
    for _, v in ipairs(getElementsByType("player")) do
        outputChatBox(
            "#FFE000[ LEGAL ] #FFFFFF[ TAXIS #FFE000REALS #FFFFFF]: #FFFFFF"..mensajeAnuncio,
            v, 255, 255, 255, true
        )
    end
end
addCommandHandler("taxi", mensajePolicial3)


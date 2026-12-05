function mensajePolicial(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 35) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #01dd26 BARRIO  #000000ANTIOQUIA  #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("ba", mensajePolicial)


function mensajePolicial2(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 56) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #d40000 COMUNA  #ffffff 13 #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("c13", mensajePolicial2)

function mensajePolicial3(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 63) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #000000CARTEL  #cfb000DE #ce0000 MEDELLIN  #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end

addCommandHandler("cdm", mensajePolicial3)


function mensajePolicial4(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 62) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #075800 CARTEL #ffffff DE #b10000 SINALOA #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("cds", mensajePolicial4)

function mensajePolicial5(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 36) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #036600CLAN  #ffffffDEL #036600GOLFO  #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("cdg", mensajePolicial5)


function mensajePolicial6(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 49) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#FF0000[ ILEGAL ] #FFFFFF[#119618CLAN #D4D206VILLA #119618AUREA #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("cva", mensajePolicial6)

function mensajePolicial7(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 14) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox(
                    "#00FF00[ ILEGAL ] " ..
                    "#00FF00H#33FF00E#66FF00R#99FF00M#CCFF00A#FFFF00N#CCFF00D#99FF00A #00FF00B#33FF00R#66FF00A#99FF00S#CCFF00I#FFFF00L#CCFF00E#99FF00Ñ#66FF00A#000000: " 
                    .. mensajeAnuncio, 
                    v, 255, 255, 255, true
                )
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("hb", mensajePolicial7)


function mensajePolicial8(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    -- Solo líder (1) o directivo (2): isPlayerInFaction(..., 52, 1) exige factionLeader >= 1
    if not exports.factions:isPlayerInFaction(source, 52) then
        outputChatBox("No puedes usar esto si no perteneces a la facción.", source, 255, 0, 0, false)
        return
    end
    if not exports.factions:isPlayerInFaction(source, 52, 1) then
        outputChatBox("Solo el líder o un directivo puede usar este comando.", source, 255, 0, 0, false)
        return
    end
    if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
        for k, v in ipairs(getElementsByType("player")) do
            outputChatBox("#FF0000[ ILEGAL ] #ffffff[#000000ELITE #610099CATRINA #ffffff]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
        end
    else
        outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
    end
end
addCommandHandler("catrina", mensajePolicial8)

function mensajePolicial9(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 45) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #d80000 ND#ffffffregetha #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("nd", mensajePolicial9)

function mensajePolicial10(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 57) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #000000 Los #1707f1 Crips #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("lcp", mensajePolicial10)

function mensajePolicial11(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 67) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #000000 Comando #c907c9 Condon #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("ccd", mensajePolicial11)

function mensajePolicial12(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 64) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #f5f5f5 Tren #680704 Aragua #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("tea", mensajePolicial12)

function mensajePolicial12(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 68) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #0300af Cartel Cosa Nostra #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("ccn", mensajePolicial12)

function mensajePolicial12(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")
    if exports.factions:isPlayerInFaction(source, 69) then
        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox("#e60013[ ILEGAL ] #FFFFFF[ #000000Cartel #c20010Raven #ffffffBlack #FFFFFF]#FFFFFF: "..mensajeAnuncio, v, 255, 255, 255, true)
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end
    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end
addCommandHandler("crb", mensajePolicial12)

function mensajePolicial12(source, commandName, ...)
    local mensajeAnuncio = table.concat({...}, " ")

    if exports.factions:isPlayerInFaction(source, 70) then

        if mensajeAnuncio ~= "" and mensajeAnuncio ~= " " then
            for k, v in ipairs(getElementsByType("player")) do
                outputChatBox(
                    "#e60013[ ILEGAL ] #FFFFFF[ #00864BCartel de Jalisco #FFFFFFNueva #E30613Generación #FFFFFF]#FFFFFF: " .. mensajeAnuncio,
                    v, 255, 255, 255, true
                )
            end
        else
            outputChatBox("Tienes que ingresar un texto para el anuncio", source, 255, 0, 0, false)
        end

    else
        outputChatBox("No puedes usar esto si no perteneces a la mafia", source, 255, 0, 0, false)
    end
end

addCommandHandler("cjng", mensajePolicial12)
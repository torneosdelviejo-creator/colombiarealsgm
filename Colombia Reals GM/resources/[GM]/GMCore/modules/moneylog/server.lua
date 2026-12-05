local WEBHOOK = "https://discord.com/api/webhooks/1403506928927248404/YCBP5JZ_yu526VJn6PF0GErRJKMU1LmgIgdX2etCy_5t0YdN06WOAzXGeliIEM_WypC7"


function sendTriggerLog(player, eventName)
    local name = getPlayerName(player) or "Desconocido"
    local ip = getPlayerIP(player) or "N/A"
    local serial = getPlayerSerial(player) or "N/A"

    local jsonData = [[
    {
        "embeds":[
            {
                "title":"**ojo**",
                "description":"**algo desde el servidor",
                "color":16711680,
                "fields":[
                    {
                        "name":"Jugador",
                        "value":"```]] .. name .. [[```",
                        "inline":true
                    },
                    {
                        "name":"IP",
                        "value":"```]] .. ip .. [[```",
                        "inline":true
                    },
                    {
                        "name":"Serial",
                        "value":"```]] .. serial .. [[```",
                        "inline":false
                    },
                    {
                        "name":"Evento",
                        "value":"```]] .. eventName .. [[```",
                        "inline":false
                    }
                ],
                "footer":{"text":"xd"},
                "timestamp":"]] .. os.date("!%Y-%m-%dT%H:%M:%SZ") .. [["
            }
        ]
    }
    ]]

    fetchRemote(WEBHOOK, {
        method = "POST",
        headers = {["Content-Type"] = "application/json"},
        postData = jsonData
    }, function(r, e)
        if e ~= 0 then
            outputDebugString("Error enviando webhook: "..tostring(e), 1)
        end
    end)
end

addDebugHook("preEvent", function(source, eventName)
    if not client then return end  
    
    if source and isElement(source) and getElementType(source) == "player" then
        sendTriggerLog(source, eventName)
    end
end, {"lua"})


addCommandHandler("testlog", function(player)
    sendTriggerLog(player, "evento_de_prueba")
    outputChatBox("Log enviado al webhook (ver Discord)", player, 0,255,0)
end)

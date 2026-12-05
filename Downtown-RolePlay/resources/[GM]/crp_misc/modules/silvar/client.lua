
addEvent("devs_Assobio", true)
addEventHandler("devs_Assobio", root,
    function(cx, cy, cz)
        local Som = playSound3D('modules/silvar/sonido/silvar.mp3', cx, cy, cz)
        setSoundMaxDistance(Som, 95)
        setSoundSpeed(Som, 1.4)
    end
)

-- /usarboti vive SOLO en server.lua.
-- Si se registra aquí, crp_chat lo “come” con executeCommandHandler
-- en cliente y nunca llega al servidor.

addCommandHandler("trululu", function()
    local res = getResourceFromName("[HS]Spotify_Music")
    if res and getResourceState(res) == "running" then
        exports["[HS]Spotify_Music"]:openSpotify(localPlayer)
    end
end)

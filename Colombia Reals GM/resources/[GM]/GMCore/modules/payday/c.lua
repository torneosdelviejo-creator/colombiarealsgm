function reproducirSonidoPayday()
    -- Reproducir el sonido localmente
    local s = playSound("modules/payday/sound.mp3")
    setSoundVolume(s, 0.7)

    -- Notificar al servidor
    --triggerServerEvent("onPaydaySonidoServer", localPlayer)
end

-- Evento que puedes llamar desde el servidor si quieres
addEvent("onPaydaySonidoClient", true)
addEventHandler("onPaydaySonidoClient", root, reproducirSonidoPayday)

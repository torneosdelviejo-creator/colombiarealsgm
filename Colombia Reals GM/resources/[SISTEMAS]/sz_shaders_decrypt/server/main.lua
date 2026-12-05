--[[
    Arranque protegido: solo se ejecuta tras licencia IP valida.
    Notifica a clientes para habilitar shaders/panel.
]]

function SZ_OnLicenseOk()
    local function notify(player)
        if isElement(player) then
            triggerClientEvent(player, "sz:licensed", resourceRoot)
        end
    end

    for _, player in ipairs(getElementsByType("player")) do
        notify(player)
    end

    addEventHandler("onPlayerJoin", root, function()
        local player = source
        setTimer(function()
            notify(player)
        end, 1200, 1)
    end)

    outputDebugString("[sz_shaders] Licencia OK — clientes notificados.")
end

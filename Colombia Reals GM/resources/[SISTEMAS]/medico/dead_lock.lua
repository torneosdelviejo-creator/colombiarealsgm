--[[ Bloqueo de comandos mientras el jugador está inconsciente (elementData "muerto").
     Permitidos: /aceptar, /avisarmd, /duda, tecla B (OOC), chat y comandos de staff. ]]

local ALLOWED_WHEN_DEAD = {
    aceptar = true,
    avisarmd = true,
    duda = true,
    b = true,
    localooc = true,
    say = true,
    teamsay = true,
}

local function isPlayerDeadState(player)
    if not isElement(player) then
        return false
    end
    return getElementData(player, "muerto") == true or isPedDead(player)
end

local function isPlayerStaff(player)
    if not isElement(player) then
        return false
    end
    -- ACL admin/mod (mismo criterio que el resto del servidor)
    if hasObjectPermissionTo(player, "command.modchat", false)
        or hasObjectPermissionTo(player, "command.adminchat", false) then
        return true
    end
    if getElementData(player, "account:gmduty") == true
        or getElementData(player, "account:helpduty") == true then
        return true
    end
    local ok, onDuty = pcall(function()
        return exports.players:getOption(player, "staffduty") == true
            or exports.players:getOption(player, "helpduty") == true
    end)
    return ok and onDuty == true
end

addEventHandler("onPlayerCommand", root, function(command)
    if not isPlayerDeadState(source) then
        return
    end
    -- Staff puede usar sus comandos estando muerto
    if isPlayerStaff(source) then
        return
    end
    local cmd = tostring(command or ""):lower()
    if ALLOWED_WHEN_DEAD[cmd] then
        return
    end
    cancelEvent()
    outputChatBox(
        "Estás inconsciente. Usa M para el ratón, /aceptar, /avisarmd, /duda o la tecla B (OOC).",
        source,
        255,
        80,
        80
    )
end)

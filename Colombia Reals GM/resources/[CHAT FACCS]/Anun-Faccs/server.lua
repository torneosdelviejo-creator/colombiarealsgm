local facciones = {
    [1] = {cmd = "pd", titulo = "POLICIA NACIONAL"},
    [2] = {cmd = "sura", titulo = "SURA EPS"},
    [3] = {cmd = "meca", titulo = "MECANICO"},
    [13] = {cmd = "ejer", titulo = "EJERCITO NACIONAL"},
}

local cooldown = {}

for id, data in pairs(facciones) do
    addCommandHandler(data.cmd, function(source, _, ...)

        local now = getTickCount()
        cooldown[source] = cooldown[source] or {}

        if cooldown[source][id] and now - cooldown[source][id] < 5000 then
            local restante = math.floor((5000 - (now - cooldown[source][id])) / 1000)
            outputChatBox("Espera "..restante.."s para usar /"..data.cmd.." de nuevo.", source, 255, 0, 0)
            return
        end

        cooldown[source][id] = now

        local mensaje = table.concat({...}, " ")
        if mensaje == "" or mensaje == " " then
            outputChatBox("Usa: /" .. data.cmd .. " [mensaje]", source, 255, 0, 0)
            return
        end

        if exports.factions:isPlayerInFaction(source, id) then
            local nombre = getPlayerName(source)
            for _, jugador in ipairs(getElementsByType("player")) do
                triggerClientEvent(jugador, "pd:mostrarAnuncio", resourceRoot, mensaje, nombre, data.titulo, id)
            end
        end
    end)
end
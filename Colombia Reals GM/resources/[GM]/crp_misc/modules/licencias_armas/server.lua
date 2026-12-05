local CHUNK_SIZE = 25
local CHUNK_DELAY = 200
local FACTION_ID = 55

function abrirPanelLicencias55(player)
    if not exports.factions:isPlayerInFaction(player, FACTION_ID) then
        outputChatBox("No perteneces a la facción autorizada.", player, 255, 0, 0)
        return
    end

    if getElementData(player, "GUILicencias55") then return end

    setElementData(player, "GUILicencias55", true)
    setElementData(player, "nogui", true)
    toggleAllControls(player, false)

    triggerClientEvent(player, "lic55:abrir", player)
end
addCommandHandler("verlicenciaarmas", abrirPanelLicencias55)

-- Enviar licencias por chunks
addEvent("lic55:solicitar", true)
addEventHandler("lic55:solicitar", root, function()
    local player = source

    local consulta = exports.sql:query_assoc(
    "SELECT * FROM licencias_armas WHERE status = 0"
)

    if not consulta or #consulta == 0 then
        triggerClientEvent(player, "lic55:fin", player)
        return
    end

    local index = 1
    local timer

    timer = setTimer(function()
        if not isElement(player) then
            killTimer(timer)
            return
        end

        local chunk = {}

        for i = 1, CHUNK_SIZE do
            if consulta[index] then
                local v = consulta[index]

                local dueno = exports.sql:query_assoc_single(
                    "SELECT characterName FROM characters WHERE characterID="..tonumber(v.cID)
                )

                local justicia = exports.sql:query_assoc_single(
                    "SELECT characterName FROM characters WHERE characterID="..tonumber(v.cIDJusticia)
                )

                v.nombreDueno = dueno and dueno.characterName or "Desconocido"
                v.nombreJusticia = justicia and justicia.characterName or "N/A"

                table.insert(chunk, v)
                index = index + 1
            else
                break
            end
        end

        if #chunk > 0 then
            triggerClientEvent(player, "lic55:chunk", player, chunk)
        end

        if index > #consulta then
            triggerClientEvent(player, "lic55:fin", player)
            killTimer(timer)
        end
    end, CHUNK_DELAY, 0)
end)

-- Cerrar panel
addEvent("lic55:cerrar", true)
addEventHandler("lic55:cerrar", root, function()
    local player = source
    toggleAllControls(player, true)
    setElementData(player, "GUILicencias55", false)
    setElementData(player, "nogui", false)
end)


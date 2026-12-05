local armas = {
    m4 = 31,
    deagle = 24,
    mp5 = 29
}

local cargadores = {
    m4 = 31,
    deagle = 24,
    mp5 = 29
}

local utiles = {
    esposas = 4,
    credenciales = 1,
    credenciales2 = 2,
    credenciales3 = 3
}

addEvent("pd:checkFaction", true)
addEventHandler("pd:checkFaction", root, function()
    if not client or not isElement(client) then return end
    if exports.factions:isPlayerInFaction(client, 1) then
        triggerClientEvent(client, "pd:openPanel", client)
    else
        exports["crp_notify"]:AddError(client, "error", "No perteneces a la Policia Nacional.")
    end
end)

addEvent("pd:toggleDuty", true)
addEventHandler("pd:toggleDuty", root, function()
    local thePlayer = client
    if not thePlayer or not isElement(thePlayer) then return end
    if not exports.factions:isPlayerInFaction(thePlayer, 1) then
         exports["crp_notify"]:AddError(client, "error", "No perteneces a la Policia Nacional.")
        return
    end
    if getElementData(thePlayer, "duty") then
        setElementData(thePlayer, "duty", false)
        setPedArmor(thePlayer, 0)
        exports["crp_notify"]:AddInfo(thePlayer, "Info", "Has salido de servicio.")
    else
        setElementData(thePlayer, "duty", true)
        setPedArmor(thePlayer, 100)
        exports["crp_notify"]:AddSuccess(thePlayer, "Exito", "Estas en servicio de policia.")
    end
end)

addEvent("pd:giveWeapon", true)
addEventHandler("pd:giveWeapon", root, function(weapon)
    local thePlayer = client
    if not exports.factions:isPlayerInFaction(thePlayer, 1) then
        exports["crp_notify"]:AddError(thePlayer, "Error", "No perteneces a la Policia Nacional.")
        return
    end

    if not getElementData(thePlayer, "duty") then
        exports["crp_notify"]:AddDefault(thePlayer, "Error", "Debes estar en servicio para recibir armas.")
        return
    end

    local armasIniciales = {
        deagle = { id = 24, balas = 7 },
        mp5 = { id = 29, balas = 30 },
        m4 = { id = 31, balas = 50 }
    }

    local infoArma = armasIniciales[weapon]
    if infoArma then
        giveWeapon(thePlayer, infoArma.id, infoArma.balas, true)
        exports["crp_notify"]:AddSuccess(thePlayer, "Exito", "Has recibido un(a) " .. weapon:upper() .. " con " .. infoArma.balas .. " balas.")
    else
        exports["crp_notify"]:AddError(thePlayer, "Error", "Tipo de arma no reconocido.")
    end
end)

addEvent("pd:giveAmmo", true)
addEventHandler("pd:giveAmmo", root, function(weapon, cantidad)
    local thePlayer = client
    if not exports.factions:isPlayerInFaction(thePlayer, 1) then
        exports["crp_notify"]:AddError(thePlayer, "Error", "No perteneces a la Policia Nacional.")
        return
    end

    if not getElementData(thePlayer, "duty") then
        exports["crp_notify"]:AddError(thePlayer, "Error", "Debes estar en servicio para recibir cargadores.")
        return
    end

    cantidad = tonumber(cantidad) or 1
    cantidad = math.floor(cantidad)
    if cantidad < 1 then cantidad = 1 end
    if cantidad > 8 then cantidad = 8 end

    local cargasPorArma = {
        deagle = { id = 24, balas = 7 },
        mp5 = { id = 29, balas = 30 },
        m4 = { id = 31, balas = 50 }
    }

    local infoCarga = cargasPorArma[weapon]
    if infoCarga then
        for i = 1, cantidad do
            exports.items:give(thePlayer, 43, infoCarga.id, "Cargador de " .. weapon:upper(), infoCarga.balas)
        end
        exports["crp_notify"]:AddSuccess(thePlayer, "Exito", "Has recibido " .. cantidad .. " cargador(es) de " .. weapon:upper() .. " con " .. infoCarga.balas .. " balas cada uno.")
    else
        exports["crp_notify"]:AddError(thePlayer, "Error", "Cargador no encontrado para " .. tostring(weapon) .. ".")
    end
end)

addEvent("pd:giveItem", true)
addEventHandler("pd:giveItem", root, function(item)
    local thePlayer = client
    if not exports.factions:isPlayerInFaction(thePlayer, 1) then
        exports["crp_notify"]:AddError(thePlayer, "Error", "No perteneces a la Policia Nacional.")
        return
    end

    if not getElementData(thePlayer, "duty") then
        exports["crp_notify"]:AddError(thePlayer, "Error", "Debes estar en servicio para recibir Utiles.")
        return
    end

    if item == "credenciales" then
        for _, uid in ipairs({1, 2, 3}) do
            exports.items:give(thePlayer, 35, uid)
        end
        exports["crp_notify"]:AddSuccess(thePlayer, "Exito", "Has recibido tus credenciales de Policia.")
    elseif item == "esposas" then
        exports.items:give(thePlayer, 35, 4)
        exports["crp_notify"]:AddSuccess(thePlayer, "Exito", "Has recibido Unas Esposas de Policia.")
    else
        exports["crp_notify"]:AddError(thePlayer, "Error", "Item no reconocido (" .. tostring(item) .. ").")
    end
end)
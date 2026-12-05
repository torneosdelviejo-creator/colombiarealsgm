local LAB_POS = {-2016.03515625, -2486.15234375, -8.2628040313721}
local labMarker = createMarker(LAB_POS[1], LAB_POS[2], LAB_POS[3], "cylinder", 1.2, 100, 180, 255, 150)
setElementDimension(labMarker, 0)
setElementInterior(labMarker, 0)
setElementAlpha(labMarker, 0)
setMarkerColor(labMarker, 0, 0, 0, 0)
setElementData(labMarker, "meth:marker", true)

local LAB_NPC_SKIN = 49
local LAB_NPC_POS = {1304.6439208984, -1976.7620849609, 51.46875}
local LAB_NPC_ROT = 250
local labPed = createPed(LAB_NPC_SKIN, LAB_NPC_POS[1], LAB_NPC_POS[2], LAB_NPC_POS[3], LAB_NPC_ROT)
setElementInterior(labPed, 0)
setElementDimension(labPed, 0)
setElementFrozen(labPed, true)
setElementData(labPed, "meth:npc", true)
setPedAnimation(labPed, "COP_AMBIENT", "Coplook_loop", -1, true, true, false, true)

local INPUT_ITEMS = {
    148,
    149, 
    150, 
    152, 
    153, 
    154, 
    155 
}

local CONSUME_ITEMS = {
    148,
    149,
    150,
    152,
    153,
    154,
    155,
}

local OUTPUT_ITEM_ID = 151
local OUTPUT_AMOUNT = 2

-- 🔥 Solo facciones ilegales (factionType 3 y 4) pueden fabricar metanfetamina.
local ALLOWED_FACTION_TYPES = { 3, 4 }

local function puedeFabricarMeta(player)
    if not isElement(player) then return false end
    if not exports.factions or not exports.factions.isPlayerInFactionType then return false end
    for _, t in ipairs(ALLOWED_FACTION_TYPES) do
        local ok, inFac = pcall(function()
            return exports.factions:isPlayerInFactionType(player, t)
        end)
        if ok and inFac then return true end
    end
    return false
end

local function hayCoberturaFuerzasParaFabricar()
	if exports[ "tab" ] and exports[ "tab" ].cumpleRequisitoPoliciaEjercitoParaFabricar then
		return exports[ "tab" ]:cumpleRequisitoPoliciaEjercitoParaFabricar( ) == true
	end
	return false
end

local function getCounts(player)
    local counts = {}
    for _, itemId in ipairs(INPUT_ITEMS) do
        counts[tostring(itemId)] = exports.items:count(player, itemId) or 0
    end
    return counts
end

local function hasRequired(player)
    for _, itemId in ipairs(INPUT_ITEMS) do
        if (exports.items:count(player, itemId) or 0) < 1 then
            return false, itemId
        end
    end
    return true
end

local function takeItemsById(player, itemId, amount)
    local removed = 0
    amount = math.max(0, math.floor(tonumber(amount) or 0))

    while removed < amount do
        local items = exports.items:get(player)
        if not items then break end

        local found = false
        for key, v in ipairs(items) do
            if v.item == itemId then
                exports.items:take(player, key)
                removed = removed + 1
                found = true
                break
            end
        end

        if not found then
            break
        end
    end

    return removed
end

local methLabAlertCooldown = {}

addEvent("methCraft:alertaCamaraPolicias", true)
addEventHandler("methCraft:alertaCamaraPolicias", root, function()
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if getElementDimension(player) ~= 0 then
        return
    end
    local px, py, pz = getElementPosition(player)
    if getDistanceBetweenPoints3D(px, py, pz, LAB_POS[1], LAB_POS[2], LAB_POS[3]) > 40 then
        return
    end
    local now = getTickCount()
    local last = methLabAlertCooldown[player] or 0
    if now - last < 45000 then
        return
    end
    methLabAlertCooldown[player] = now
    if exports.policia and exports.policia.alertaFabricacionMetanfetaminaLab then
        exports.policia:alertaFabricacionMetanfetaminaLab(player, LAB_POS[1], LAB_POS[2], LAB_POS[3])
    end
end)

addEventHandler("onMarkerHit", labMarker, function(player)
    if getElementType(player) ~= "player" or isPedInVehicle(player) then return end
    -- 🔥 Solo facciones ilegales (factionType 3 y 4) pueden fabricar.
    if not puedeFabricarMeta(player) then
        exports["crp_notify"]:AddInfo(player, "Laboratorio", "Solo miembros de facciones ilegales pueden fabricar metanfetamina.")
        return
    end
    if not hayCoberturaFuerzasParaFabricar() then
        exports["crp_notify"]:AddInfo(player, "Laboratorio", "No hay cobertura: se requieren 2 policías en servicio, o 2 del ejército en servicio, o 1 de cada.")
        return
    end
    triggerClientEvent(player, "methCraft:openPanel", player, getCounts(player))
end)

local craftingBusy = {}

addEvent("methCraft:finish", true)
addEventHandler("methCraft:finish", root, function()
    local player = client
    if not isElement(player) then return end

    if craftingBusy[player] then
        exports["crp_notify"]:AddInfo(player, "Laboratorio", "Ya hay una fabricacion en curso.")
        return
    end

    -- 🔥 Anticheat: re-validar facción en server al confirmar fabricación.
    if not puedeFabricarMeta(player) then
        exports["crp_notify"]:AddInfo(player, "Laboratorio", "Solo miembros de facciones ilegales pueden fabricar metanfetamina.")
        triggerClientEvent(player, "methCraft:syncCounts", player, getCounts(player))
        return
    end

    if not hayCoberturaFuerzasParaFabricar() then
        exports["crp_notify"]:AddInfo(player, "Laboratorio", "No hay cobertura: se requieren 2 policías en servicio, o 2 del ejército en servicio, o 1 de cada.")
        triggerClientEvent(player, "methCraft:syncCounts", player, getCounts(player))
        return
    end

    craftingBusy[player] = true

    local ok, missing = hasRequired(player)
    if not ok then
        exports["crp_notify"]:AddInfo(player, "Laboratorio", "Te falta un item requerido para fabricar.")
        triggerClientEvent(player, "methCraft:syncCounts", player, getCounts(player))
        craftingBusy[player] = nil
        return
    end

    for _, itemId in ipairs(CONSUME_ITEMS) do
        if takeItemsById(player, itemId, 1) < 1 then
            exports["crp_notify"]:AddInfo(player, "Laboratorio", "Error de inventario, intenta nuevamente.")
            triggerClientEvent(player, "methCraft:syncCounts", player, getCounts(player))
            craftingBusy[player] = nil
            return
        end
    end

    exports.items:give(player, OUTPUT_ITEM_ID, OUTPUT_AMOUNT)
    exports["crp_notify"]:AddInfo(player, "Laboratorio", "Fabricacion completada. Produjiste metanfetamina lista para venta.")

    triggerClientEvent(player, "methCraft:syncCounts", player, getCounts(player))
    craftingBusy[player] = nil
end)

addEventHandler("onPlayerQuit", root, function()
    craftingBusy[source] = nil
    methLabAlertCooldown[source] = nil
end)

local playerFoodPlate = {}
local currentWorkers = {
    comida = 0,
    basura = 0
}

local function hasIcSentence(player)
    if Jobs_HasIcSentence then
        return Jobs_HasIcSentence(player)
    end
    local ajail = tonumber(getElementData(player, "ajail")) or 0
    return ajail > 0
end

local function canDoPrisonWork(player)
    if Jobs_CanDoPrisonWork then
        return Jobs_CanDoPrisonWork(player)
    end
    local ajail = tonumber(getElementData(player, "ajail")) or 0
    local minWork = tonumber(ConfigJobs.minAjailMinutesForWork) or 5
    return ajail > minWork
end

function releaseIcPrisoner(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end

    local job = getElementData(player, "Job:Running")
    if job and currentWorkers[job] then
        currentWorkers[job] = math.max(0, currentWorkers[job] - 1)
        setElementData(root, "Jobs:WorkersCount_" .. tostring(job), currentWorkers[job])
    end
    triggerEvent("Samuelito:QuitarBandeja", player, player)
    local oldSkin = getElementData(player, "OriginalSkin")
    if oldSkin then
        setElementModel(player, oldSkin)
    end
    removeElementData(player, "Job:Running")
    removeElementData(player, "Job:HasPlate")
    removeElementData(player, "OriginalSkin")

    removeElementData(player, "ajail")
    removeElementData(player, "jail_time")

    local mapRes = getResourceFromName("carcel-celdas-la-modelo")
    if mapRes and getResourceState(mapRes) == "running" then
        pcall(function()
            exports["carcel-celdas-la-modelo"]:releasePlayerCell(player)
        end)
    end

    setPedAnimation(player, false)

    local pos = ConfigJobs.IcReleasePos or { 2846.5625, -1892.2548828125, 10.9296875, 0, 0 }
    setElementPosition(player, pos[1], pos[2], pos[3])
    setElementInterior(player, pos[4] or 0)
    setElementDimension(player, pos[5] or 0)
    setElementHealth(player, 100)

    if type(executeCommandHandler) == "function" then
        executeCommandHandler("qrt", player)
    end

    return true
end

addEventHandler("onResourceStart", resourceRoot, function()
    local ped = createPed(200, 3098.6875, -1920.150390625, 11.115891456604)
    if isElement(ped) then
        setElementData(ped, "jobPed", true)
        setElementFrozen(ped, true)
        setElementRotation(ped, 0, 0, 221)
    else
        outputDebugString("Error al crear el PED de trabajos en Prisión", 1)
    end
end)

addEvent("Samuelito:EmpezarLaburo", true)
addEventHandler("Samuelito:EmpezarLaburo", root, function(jobID)
    if not hasIcSentence(client) then
        exports["crp_notify"]:AddDefault(client, "error", "Trabajos Prision", "Solo puedes trabajar si tienes condena IC (arresto). No aplica a jail OOC.")
        return
    end
    if not canDoPrisonWork(client) then
        local left = tonumber(getElementData(client, "ajail")) or 0
        exports["crp_notify"]:AddDefault(client, "error", "Trabajos Prision",
            "Con " .. tostring(left) .. " minutos o menos de condena IC no puedes tomar trabajos.")
        return
    end

    local maxW = ConfigJobs.MaxWorkers or 3
    if currentWorkers[jobID] >= maxW then
        exports["crp_notify"]:AddDefault(client, "error", "Trabajos Prision", "Los cupos para esta labor están completos ("..maxW.."/"..maxW..").")
        return
    end

    currentWorkers[jobID] = currentWorkers[jobID] + 1
    setElementData(root, "Jobs:WorkersCount_"..jobID, currentWorkers[jobID])

    setElementData(client, "Job:Running", jobID)
    setElementData(client, "OriginalSkin", getElementModel(client))

    local jobSkin = 0
    for _, j in ipairs(ConfigJobs.Jobs) do
        if j.id == jobID then jobSkin = j.skin break end
    end
    setElementModel(client, jobSkin)

    if jobID == "comida" then
        exports["crp_notify"]:AddDefault(client, "success", "Trabajos Prision",
            "Turno de mesero. Mantén ALT y usa el ojo en la cocina para recoger comida; entrégala en las mesas.")
    elseif jobID == "basura" then
        exports["crp_notify"]:AddDefault(client, "success", "Trabajos Prision", "Has comenzado tu turno de Recogedor. Busca los desechos en los patios.")
    end
end)

addEvent("Samuelito:MisionBasura", true)
addEventHandler("Samuelito:MisionBasura", root, function(trashIndex)
    local player = client
    if not canDoPrisonWork(player) then
        return
    end
    setElementFrozen(player, true)
    setPedAnimation(player, "BOMBER", "BOM_Plant", 10000, true, false, false, false)

    setTimer(function()
        if isElement(player) then
            local currentTime = tonumber(getElementData(player, "ajail")) or 0
            if currentTime > 0 then
                local newTime = math.max(0, currentTime - 1)
                if newTime <= 0 then
                    removeElementData(player, "ajail")
                else
                    setElementData(player, "ajail", newTime)
                end

                if exports.sql then
                    local charID = exports.players:getCharacterID(player) or 0
                    exports.sql:query_free("UPDATE characters SET ajail = " .. tonumber(newTime) .. " WHERE characterID = " .. charID)
                end
                exports["crp_notify"]:AddDefault(player, "success", "Trabajos Prision", "Basura recolectada. Tu condena IC se redujo 1 minuto.")
                if not canDoPrisonWork(player) and getElementData(player, "Job:Running") then
                    triggerEvent("Samuelito:DejarLaburo", player, player)
                    exports["crp_notify"]:AddDefault(player, "warning", "Trabajos Prision",
                        "Te quedan 5 minutos o menos: no puedes seguir trabajando.")
                end
            end
            setElementFrozen(player, false)
            setPedAnimation(player, false)

            local bolsaRes = getResourceFromName("crp_bolsa_basura")
            if bolsaRes and getResourceState(bolsaRes) == "running" then
                exports.crp_bolsa_basura:setBagActive(player, true)
                exports["crp_notify"]:AddDefault(player, "success", "Trabajos Prision",
                    "Llevas la basura. Ve al camion (408) y usa ALT + ojo: Tirar basura.")
            end

            triggerClientEvent(root, "Samuelito:VerBasura", root, trashIndex, false)
            setTimer(function()
                triggerClientEvent(root, "Samuelito:VerBasura", root, trashIndex, true)
            end, 300000, 1)
        end
    end, 10000, 1)
end)

addEvent("Samuelito:DarBandeja", true)
addEventHandler("Samuelito:DarBandeja", root, function()
    local player = source or client
    if not isElement(player) then
        return
    end

    if isElement(playerFoodPlate[player]) then
        destroyElement(playerFoodPlate[player])
    end

    local model = tonumber(ConfigJobs.Mesero and ConfigJobs.Mesero.foodModel) or 2219
    local x, y, z = getElementPosition(player)
    local plate = createObject(model, x, y, z)
    setElementInterior(plate, getElementInterior(player))
    setElementDimension(plate, getElementDimension(player))
    setObjectScale(plate, 1)

    attachElements(plate, player, 0, 0.45, 0.32, 0, 0, 0)
    playerFoodPlate[player] = plate

    setPedAnimation(player, "CARRY", "crry_prtial", -1, true, true, true, false)
    setElementData(player, "Job:HasPlate", true)
end)

addEvent("Samuelito:QuitarBandeja", true)
addEventHandler("Samuelito:QuitarBandeja", root, function()
    local player = source or client
    if isElement(playerFoodPlate[player]) then
        destroyElement(playerFoodPlate[player])
        playerFoodPlate[player] = nil
    end
    setPedAnimation(player, false)
    setElementData(player, "Job:HasPlate", false)
end)

addEvent("Samuelito:OtraBandeja", true)
addEventHandler("Samuelito:OtraBandeja", root, function()
    if getElementData(client, "Job:Running") == "comida" then
        Jobs_HandlePickupFood(client)
    end
end)

addEvent("Samuelito:DejarLaburo", true)
addEventHandler("Samuelito:DejarLaburo", root, function()
    local player = client or source
    if not isElement(player) then
        return
    end
    local job = getElementData(player, "Job:Running")
    if job then
        currentWorkers[job] = math.max(0, currentWorkers[job] - 1)
        setElementData(root, "Jobs:WorkersCount_"..job, currentWorkers[job])

        triggerEvent("Samuelito:QuitarBandeja", player, player)

        local bolsaRes = getResourceFromName("crp_bolsa_basura")
        if bolsaRes and getResourceState(bolsaRes) == "running" then
            exports.crp_bolsa_basura:setBagActive(player, false)
        end

        local oldSkin = getElementData(player, "OriginalSkin")
        if oldSkin then setElementModel(player, oldSkin) end

        setElementData(player, "Job:Running", false)
        setElementData(player, "Job:HasPlate", false)
        exports["crp_notify"]:AddDefault(player, "warning", "Trabajos Prision", "Has finalizado tu turno de labores.")
    end
end)

addEventHandler("onPlayerQuit", root, function()
    local job = getElementData(source, "Job:Running")
    if job then
        currentWorkers[job] = math.max(0, currentWorkers[job] - 1)
        setElementData(root, "Jobs:WorkersCount_"..job, currentWorkers[job])
    end
    if isElement(playerFoodPlate[source]) then destroyElement(playerFoodPlate[source]) end
end)

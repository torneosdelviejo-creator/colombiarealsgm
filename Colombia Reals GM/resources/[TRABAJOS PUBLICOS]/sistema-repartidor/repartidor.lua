local vehicles = get("vehicles")
local max_earnings = 50000
local ROUTE_FINISH_PAY = 4500000
local vehicles2 = {}

for _, value in ipairs(vehicles) do
    local model = getVehicleModelFromName(value)
    if model then
        vehicles2[model] = true
    end
end
vehicles = vehicles2
vehicles2 = nil

local JOB_VEHICLE_MODEL = 448 -- Pizzaboy

if not next(vehicles) then
    vehicles[JOB_VEHICLE_MODEL] = true
end

function isJobVehicle(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return false
    end
    if getElementData(vehicle, "repartidor:jobVehicle") == true then
        return true
    end
    local model = getElementModel(vehicle)
    if not vehicles[model] then
        return false
    end
    local owner = exports.vehicles:getOwner(vehicle)
    return not owner
end

local function tagJobVehicle(veh)
    if isElement(veh) then
        setElementData(veh, "repartidor:jobVehicle", true, true)
    end
    return veh
end

function formatNumber(amount)
    local formatted = tostring(amount or 0)
    while true do
        local k
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then
            break
        end
    end
    return formatted
end

local p = {}
local activeDelivery = {}
local jobPed = nil

local VALID_PED_SKINS = {
    9, 10, 11, 12, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29,
    30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 43, 44, 45, 46, 47, 48, 49,
    54, 55, 56, 57, 58, 59, 60, 69, 76, 93, 128, 157, 170, 188, 215, 216, 226, 233
}

local function spawnStandingPed(model, x, y, z, rot)
    local ped = createPed(tonumber(model) or 23, x, y, z, rot or 0)
    if not isElement(ped) then
        ped = createPed(23, x, y, z, rot or 0)
    end
    if not isElement(ped) then
        return nil
    end
    setElementFrozen(ped, true)
    setElementHealth(ped, 1000)
    return ped
end

function createJobRecruiter()
    if isElement(jobPed) then
        destroyElement(jobPed)
    end
    jobPed = spawnStandingPed(155, 2095.4794921875, -1811.1669921875, 13.551607131958, 351)
    if not isElement(jobPed) then
        setTimer(createJobRecruiter, 2500, 1)
        return
    end
    setElementData(jobPed, "repartidor:jobNpc", true, true)
    exports.cr_target:setElementTargetProfile(jobPed, "repartidor_job")
    addEventHandler("onPedWasted", jobPed, function()
        setTimer(createJobRecruiter, 2000, 1)
    end)
end

local newbiePed = nil

function createNewbieGuide()
    if isElement(newbiePed) then
        destroyElement(newbiePed)
    end
    newbiePed = spawnStandingPed(171, 1665.0966796875, -2518.6435546875, 44.539318084717, 285.00891113281)
    if not isElement(newbiePed) then
        setTimer(createNewbieGuide, 2500, 1)
        return
    end
    setElementInterior(newbiePed, 3)
    setElementDimension(newbiePed, 663)
    setElementRotation(newbiePed, 0, 0, 285.00891113281)
    setElementData(newbiePed, "repartidor:newbieNpc", true, true)
    exports.cr_target:setElementTargetProfile(newbiePed, "repartidor_newbie")
    addEventHandler("onPedWasted", newbiePed, function()
        setTimer(createNewbieGuide, 2000, 1)
    end)
end

addEventHandler("onResourceStart", resourceRoot, function()
    createJobRecruiter()
    createNewbieGuide()
end)

local function destroyDeliveryPed(player)
    if activeDelivery[player] and isElement(activeDelivery[player].ped) then
        destroyElement(activeDelivery[player].ped)
    end
    activeDelivery[player] = nil
end

function cleanupPlayerRoute(player)
    local originalSkin = getElementData(player, "repartidor:originalSkin")
    if originalSkin then
        setElementModel(player, originalSkin)
        removeElementData(player, "repartidor:originalSkin")
    end
    if p[player] then
        if isElement(p[player].jobVehicle) then
            destroyElement(p[player].jobVehicle)
        end
    end
    if activeDelivery[player] then
        destroyDeliveryPed(player)
    end
    if p[player] then
        p[player] = nil
    end
    triggerClientEvent(player, getResourceName(resource)..":set", player)
end

function createDeliveryPed(player)
    if not isElement(player) then
        return
    end
    if not p[player] or not p[player].route or p[player].checkpoint == nil then
        return
    end

    local checkpoint = p[player].route[p[player].checkpoint]
    if not checkpoint or not checkpoint.ped then
        return
    end

    if activeDelivery[player] and isElement(activeDelivery[player].ped) then
        local ped = activeDelivery[player].ped
        local px, py, pz = getElementPosition(ped)
        local dx = checkpoint.ped.x - px
        local dy = checkpoint.ped.y - py
        local dz = checkpoint.ped.z - pz
        if (dx * dx + dy * dy + dz * dz) > 64 then
            setElementPosition(ped, checkpoint.ped.x, checkpoint.ped.y, checkpoint.ped.z)
            setElementRotation(ped, 0, 0, checkpoint.ped.rot or 0)
        end
        setElementFrozen(ped, true)
        setElementInterior(ped, getElementInterior(player))
        setElementDimension(ped, getElementDimension(player))
        triggerClientEvent(player, "repartidor:registerPed", player, ped)
        return
    end

    destroyDeliveryPed(player)

    local skin = VALID_PED_SKINS[math.random(#VALID_PED_SKINS)]
    local ped = spawnStandingPed(
        skin,
        checkpoint.ped.x,
        checkpoint.ped.y,
        checkpoint.ped.z,
        checkpoint.ped.rot
    )
    if not isElement(ped) then
        outputDebugString("[repartidor] No se pudo crear el ped de entrega", 2)
        return
    end

    setElementInterior(ped, getElementInterior(player))
    setElementDimension(ped, getElementDimension(player))
    exports.cr_target:setElementTargetProfile(ped, "repartidor_ped")
    setElementData(ped, "deliveryPed", true, true)
    setElementData(ped, "repartidor:owner", player, false)

    activeDelivery[player] = {
        ped = ped,
        x = checkpoint.ped.x,
        y = checkpoint.ped.y,
        z = checkpoint.ped.z,
        rot = checkpoint.ped.rot,
    }

    addEventHandler("onPedWasted", ped, function()
        destroyDeliveryPed(player)
        if isElement(player) then
            setTimer(function()
                if isElement(player) then
                    createDeliveryPed(player)
                end
            end, 800, 1)
        end
    end)

    -- El cliente a veces no recibe stream-in; se registra a propósito.
    setTimer(function(plr, el)
        if isElement(plr) and isElement(el) then
            triggerClientEvent(plr, "repartidor:registerPed", plr, el)
        end
    end, 120, 1, player, ped)
end

addEvent("repartidor:ensurePed", true)
addEventHandler("repartidor:ensurePed", root, function()
    if source ~= client then
        return
    end
    createDeliveryPed(source)
end)

function advanceRoute(player, earnings)
    if not p[player] or not p[player].route then
        return false
    end

    local cp = (p[player].checkpoint or 0) + 1
    local c = p[player].route[cp]
    local n = p[player].route[cp + 1]

    if c then
        local previous = p[player].route[p[player].checkpoint]
        if previous then
            if previous.stop and earnings and earnings > 0 then
                p[player].earnings = (p[player].earnings or 0) + earnings
                local exp = math.random(1, 5)
                exports.uniformes:addExp(player, exp)
                outputChatBox("[CLRP]: Acabas de ganar " .. exp .. " de experiencia", player, 255, 255, 255)
            end

            if previous.hint then
                triggerClientEvent(player, "gui:hint", player, "Tu trabajo: Repartidor", previous.hint)
            end
        end

        p[player].checkpoint = cp

        if previous and previous.stop and previous.ped then
            p[player].completedPeds = p[player].completedPeds + 1
        end

        triggerClientEvent(player, getResourceName(resource)..":set", player, c.vehicle.x, c.vehicle.y, c.vehicle.z, c.stop and true, p[player].completedPeds, p[player].totalPeds, p[player].earnings)

        if c.stop and c.ped then
            createDeliveryPed(player)
        end

        return true
    end

    local totalEarned = p[player].earnings or 0
    exports.players:giveMoney(player, totalEarned)
    local exp = math.random(10, 25)
    exports.uniformes:addExp(player, exp)
    
    outputChatBox("Has recibido $" .. formatNumber(totalEarned) .. " por completar la ruta.", player, 100, 255, 100)
    outputChatBox("[CLRP]: Acabas de ganar " .. exp .. " de experiencia", player, 255, 255, 255)

    cleanupPlayerRoute(player)
    return false
end

function newRoute(player)
    local routeIndex = math.random(#routes)
    p[player].route = routes[routeIndex]
    p[player].checkpoint = nil
    
    local total = 0
    for _, cp in ipairs(p[player].route) do
        if cp.stop and cp.ped then
            total = total + 1
        end
    end
    p[player].totalPeds = total
    p[player].completedPeds = 0
    p[player].earnings = 0

    advanceRoute(player)
end

addEventHandler("onVehicleEnter", root, function(player, seat)
    if seat == 0 and isJobVehicle(source) then
        if exports.players:getJob(player) ~= "repartidor" then
            removePedFromVehicle(player)
            outputChatBox("No tienes el trabajo de repartidor.", player, 255, 100, 100)
            return
        end
        if not p[player] then
            p[player] = {}
        end
        if not p[player].route then
            newRoute(player)
        else
            triggerClientEvent(player, getResourceName(resource)..":show", player)
        end
    end
end)

addEvent(":ready", true)
addEventHandler(":ready", root, function()
    if source ~= client then
        return
    end
    local veh = getPedOccupiedVehicle(source)
    if not veh or not isJobVehicle(veh) then
        return
    end
    if getPedOccupiedVehicleSeat(source) ~= 0 then
        return
    end
    if exports.players:getJob(source) ~= "repartidor" then
        return
    end
    if not p[source] then
        p[source] = {}
    end
    if not p[source].route then
        newRoute(source)
    end
end)

addEvent(getResourceName(resource)..":complete", true)
addEventHandler(getResourceName(resource)..":complete", root, function()
    if source ~= client then
        return
    end
    local vehicle = getPedOccupiedVehicle(source)
    if not vehicle then
        return
    end
    if not isJobVehicle(vehicle) then
        return
    end
    if getPedOccupiedVehicleSeat(source) ~= 0 then
        return
    end
    if not p[source] or not p[source].route or not p[source].checkpoint then
        return
    end
    local checkpoint = p[source].route[p[source].checkpoint]
    if not checkpoint or not checkpoint.vehicle then
        return
    end

    local vx, vy, vz = getElementPosition(vehicle)
    local distance = getDistanceBetweenPoints2D(checkpoint.vehicle.x, checkpoint.vehicle.y, vx, vy)
    if distance > 5 then
        return
    end

    local health = math.min(1000, getElementHealth(vehicle))
    if health <= 350 then
        return
    end

    advanceRoute(source, 0)
end)

addEvent("crp_target:action", true)
addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if profileId == "repartidor_job" then
        if optionId == "conseguir_trabajo" then
            if exports.players:getJob(player) == "repartidor" then
                if not p[player] then
                    p[player] = {}
                end
                if isElement(p[player].jobVehicle) then
                    destroyElement(p[player].jobVehicle)
                end
                local veh = tagJobVehicle(createVehicle(JOB_VEHICLE_MODEL, 2096.0126953125, -1817.134765625, 13.3828125))
                p[player].jobVehicle = veh
                warpPedIntoVehicle(player, veh)
                newRoute(player)
                outputChatBox("Has obtenido una nueva moto. A trabajar!", player, 100, 255, 100)
            else
                setElementData(player, "repartidor:originalSkin", getElementModel(player), false)
                setElementModel(player, 155)
                
                exports.players:setJob(player, "repartidor")
                outputChatBox("Has conseguido el trabajo de repartidor.", player, 100, 255, 100)
                
                if not p[player] then
                    p[player] = {}
                end
                local veh = tagJobVehicle(createVehicle(JOB_VEHICLE_MODEL, 2096.0126953125, -1817.134765625, 13.3828125))
                p[player].jobVehicle = veh
                warpPedIntoVehicle(player, veh)
                newRoute(player)
            end
        elseif optionId == "dejar_trabajo" then
            if exports.players:getJob(player) ~= "repartidor" then
                outputChatBox("No tienes este trabajo.", player, 255, 100, 100)
            else
                exports.players:setJob(player, nil)
                outputChatBox("Has dejado el trabajo de repartidor.", player, 255, 100, 100)
                cleanupPlayerRoute(player)
            end
        end
    elseif profileId == "repartidor_newbie" then
        if optionId == "hablar" then
            triggerClientEvent(player, "repartidor:openNewbie", player)
        end
    elseif profileId == "repartidor_ped" then
        if optionId == "entregar_pizza" then
            if exports.players:getJob(player) ~= "repartidor" then
                return
            end
            if not activeDelivery[player] or activeDelivery[player].ped ~= element then
                return
            end
            if isPedInVehicle(player) then
                return
            end
            triggerClientEvent(player, "repartidor:startDelivery", player, element)
        end
    end
end)

addEvent("repartidor:completeDelivery", true)
addEventHandler("repartidor:completeDelivery", root, function(ped)
    if source ~= client then
        return
    end
    if not activeDelivery[source] or activeDelivery[source].ped ~= ped then
        return
    end

    if isElement(ped) then
        destroyElement(ped)
    end
    activeDelivery[source] = nil

    triggerClientEvent(source, getResourceName(resource)..":removePizza", source)

    local totalStops = math.max(1, (p[source] and p[source].totalPeds) or 1)
    local completedNext = ((p[source] and p[source].completedPeds) or 0) + 1
    local already = (p[source] and p[source].earnings) or 0
    local target = math.floor(ROUTE_FINISH_PAY * completedNext / totalStops)
    advanceRoute(source, math.max(0, target - already))
end)

addEventHandler("onCharacterLogout", root, function()
    cleanupPlayerRoute(source)
end)

addEventHandler("onPlayerQuit", root, function()
    cleanupPlayerRoute(source)
end)

-- Si el ped se perdió (stream / skin inválida / caída), recrearlo al acercarse.
setTimer(function()
    for player, data in pairs(p) do
        if isElement(player) and data.route and data.checkpoint then
            local c = data.route[data.checkpoint]
            if c and c.stop and c.ped then
                local px, py = getElementPosition(player)
                if getDistanceBetweenPoints2D(px, py, c.ped.x, c.ped.y) < 170 then
                    if not activeDelivery[player] or not isElement(activeDelivery[player].ped) then
                        createDeliveryPed(player)
                    end
                end
            end
        end
    end
end, 1500, 0)

--[[
    Reciclador: al devolver el 408 sale una van 440.
    Se parquea en la clasificadora, se clasifica y se cargan 5 bolsas.
]]

local J = BasureroJob
local JOB = J.JOB or {}
local VAN = tonumber(JOB.VanModel) or 440
local BAGS = math.max(1, tonumber(JOB.RecycleBags) or 5)
local rounds = {}

BasureroRecycle = {}

local function itemMap()
    local map = {}
    local list = JOB.RecycleItems or {}
    for i = 1, #list do
        local item = list[i]
        if item and item.id then
            map[item.id] = item
        end
    end
    local illegal = JOB.RecycleIllegal or {}
    local slots = {}
    for i = 1, #illegal do
        local item = illegal[i]
        if item and item.id then
            local copies = math.max(1, tonumber(item.qty) or 1)
            for n = 1, copies do
                local id = copies > 1 and (tostring(item.id) .. "_" .. n) or item.id
                local row = {
                    id = id,
                    name = item.name,
                    illegal = 1,
                    qty = 1,
                    value = tonumber(item.value) or 1,
                    itemId = tonumber(item.itemId),
                    image = "files/items/ilegal/" .. tostring(item.id) .. ".png",
                }
                map[id] = row
                slots[#slots + 1] = row
            end
        end
    end
    return map, list, slots
end

local function findVan(player)
    local list = {}
    for _, vehicle in ipairs(getElementsByType("vehicle")) do
        if getElementModel(vehicle) == VAN and J.factionOwner(vehicle) == J.FACTION_OWNER and not J.truckBusy(vehicle, player) then
            list[#list + 1] = vehicle
        end
    end
    table.sort(list, function(a, b)
        return tostring(getVehiclePlateText(a) or "") < tostring(getVehiclePlateText(b) or "")
    end)
    return list[1]
end

function BasureroRecycle.begin(player, truck)
    local van = findVan(player)
    if not van then
        J.notify(player, "No hay una van 440 libre en la facción. Vuelve a subirte y bájate cuando haya una.", "warning")
        return false
    end
    if not J.sendTruckHome(truck) then
        J.notify(player, "No se pudo devolver el camión a su sitio.", "warning")
        return false
    end
    if getElementData(truck, "crp_basurero_new:driver") == player then
        removeElementData(truck, "crp_basurero_new:driver")
    end
    local cid = J.characterId(player)
    if cid and tonumber(getElementData(truck, "crp_basurero_new:ownerChar")) == cid then
        removeElementData(truck, "crp_basurero_new:ownerChar")
    end
    local spawn = JOB.TruckSpawn or {}
    setElementInterior(van, getElementInterior(player))
    setElementDimension(van, getElementDimension(player))
    setElementPosition(van, spawn.x or 0, spawn.y or 0, spawn.z or 0)
    setElementRotation(van, spawn.rx or 0, spawn.ry or 0, spawn.rz or 0)
    setElementVelocity(van, 0, 0, 0)
    setElementAngularVelocity(van, 0, 0, 0)
    setVehicleEngineState(van, false)
    setElementFrozen(van, false)
    J.assigned[player] = van
    setElementData(van, "crp_basurero_new:driver", player, false)
    J.markTruckOwner(van, cid)
    local plate = tostring(getVehiclePlateText(van) or "?")
    setElementData(player, "crp_basurero_new:plate", plate, true)
    setElementData(player, "crp_basurero_new:truck", van, true)
    removeElementData(player, "crp_basurero_new:parked")
    setElementData(player, "crp_basurero_new:vanBags", 0, true)
    setElementData(player, "crp_basurero_new:phase", "van", true)
    J.saveShift(player)
    J.notify(player, "Dejaste el camión. Van " .. plate .. " lista. Llévala al punto donde descargaste las bolsas.", "success")
    return true
end

local function phase(player)
    return tostring(getElementData(player, "crp_basurero_new:phase") or "")
end

local function nearSorter(player)
    local sorter = J.sorter()
    if not isElement(sorter) then
        return false
    end
    local x, y, z = getElementPosition(sorter)
    return J.nearPoint(player, x, y, z, 4.5)
end

local function publicItems(round)
    local map = itemMap()
    local items = {}
    for i = 1, #round.order do
        local item = map[round.order[i]]
        if item then
            items[#items + 1] = {
                id = item.id,
                name = item.name,
                illegal = item.illegal and 1 or nil,
                qty = tonumber(item.qty) or 1,
                image = item.image,
            }
        end
    end
    local left = {}
    for i = 1, #round.order do
        local id = round.order[i]
        if round.left[id] then
            left[#left + 1] = id
        end
    end
    return items, left
end

local function sortBins(round)
    local bins = {}
    local list = JOB.RecycleBins or {}
    for i = 1, #list do
        bins[i] = list[i]
    end
    local map = itemMap()
    for i = 1, #round.order do
        local item = map[round.order[i]]
        if item and item.illegal then
            bins[#bins + 1] = { id = "extract", label = "EXTRAER", hint = "Pasa al inventario" }
            break
        end
    end
    return bins
end

local function pushSort(player, note, ok)
    local round = rounds[player]
    if not round then
        return
    end
    local items, left = publicItems(round)
    triggerClientEvent(player, "crp_basurero_new:sortSync", resourceRoot, {
        items = items,
        left = left,
        bins = sortBins(round),
        total = #round.order,
        note = note,
        ok = ok == true,
    })
end

local function newRound(player)
    local _, list, illegal = itemMap()
    local pool = {}
    for i = 1, #list do
        pool[i] = list[i].id
    end
    for i = #pool, 2, -1 do
        local j = math.random(i)
        pool[i], pool[j] = pool[j], pool[i]
    end
    local order = {}
    local left = {}
    for i = 1, #illegal do
        local id = illegal[i].id
        order[#order + 1] = id
        left[id] = true
    end
    local count = math.min(8, #pool)
    for i = 1, count do
        order[#order + 1] = pool[i]
        left[pool[i]] = true
    end
    rounds[player] = { order = order, left = left }
end

local function ensureIllegal(round)
    if type(round) ~= "table" or type(round.order) ~= "table" or type(round.left) ~= "table" then
        return
    end
    local map, _, illegal = itemMap()
    local order = {}
    local have = {}
    for i = 1, #round.order do
        local id = round.order[i]
        if map[id] then
            order[#order + 1] = id
            have[id] = true
        end
    end
    round.order = order
    for id in pairs(round.left) do
        if not map[id] then
            round.left[id] = nil
        end
    end
    for i = #illegal, 1, -1 do
        local id = illegal[i].id
        if id and not have[id] then
            table.insert(round.order, 1, id)
            round.left[id] = true
        end
    end
end

local function pendingCount(round)
    local pending = 0
    for _ in pairs(round.left) do
        pending = pending + 1
    end
    return pending
end

local function finishSort(player)
    rounds[player] = nil
    setElementData(player, "crp_basurero_new:phase", "load", true)
    setElementData(player, "crp_basurero_new:vanBags", 0, true)
    J.saveShift(player)
    triggerClientEvent(player, "crp_basurero_new:sortClose", resourceRoot)
    J.notify(player, "Clasificación lista. Saca " .. BAGS .. " bolsas de la máquina y cárgalas en la van, una por una.", "success")
end

local function grantIllegal(player, item)
    local qty = math.max(1, tonumber(item.qty) or 1)
    local itemId = tonumber(item.itemId)
    if not itemId or not exports.items then
        return false
    end
    if exports.items.giveMany then
        return exports.items:giveMany(player, {
            { item = itemId, value = tonumber(item.value) or 1, name = item.name, count = qty },
        }) == true
    end
    local stored = tonumber(item.value) or 1
    for _ = 1, qty do
        if exports.items:give(player, itemId, stored, item.name) ~= true then
            return false
        end
    end
    return true
end

local dropObj
local dropOwned = false

local function dropProp()
    local drop = JOB.RecycleDrop and JOB.RecycleDrop.drop
    if type(drop) == "table" and drop.x then
        return drop
    end
    return nil
end

local function spawnDrop()
    local prop = dropProp()
    if not prop then
        return
    end
    local model = tonumber(prop.model) or 2063
    local existing
    for _, obj in ipairs(getElementsByType("object")) do
        if getElementModel(obj) == model then
            local profile = tostring(getElementData(obj, "crp_target:profile") or "")
            if profile == "" or profile == "basurero_entrega" then
                local x, y, z = getElementPosition(obj)
                if getDistanceBetweenPoints3D(x, y, z, prop.x, prop.y, prop.z) < 2.5 then
                    existing = obj
                    break
                end
            end
        end
    end
    dropOwned = false
    dropObj = existing
    if not dropObj then
        dropObj = createObject(model, prop.x, prop.y, prop.z)
        dropOwned = isElement(dropObj)
    end
    if not isElement(dropObj) then
        return
    end
    setElementCollisionsEnabled(dropObj, true)
    setElementData(dropObj, "crp_target:profile", "basurero_entrega", true)
    setElementData(dropObj, "crp_basurero_new:drop", true, false)
end

local function clearDrop()
    if isElement(dropObj) then
        if dropOwned then
            destroyElement(dropObj)
        else
            removeElementData(dropObj, "crp_target:profile")
            removeElementData(dropObj, "crp_basurero_new:drop")
        end
    end
    dropObj = nil
    dropOwned = false
end

function BasureroJob.drop()
    return dropObj
end

local function nearDrop(player)
    if not isElement(dropObj) then
        return false
    end
    local x, y, z = getElementPosition(dropObj)
    return J.nearPoint(player, x, y, z, 4.5)
end

local function finishJob(player, vehicle, message)
    if not J.payRoute(player, true) then
        J.notify(player, "No se pudo pagar la ruta. Bájate de nuevo.", "warning")
        return false
    end
    if isElement(vehicle) and not J.sendTruckHome(vehicle) then
        J.notify(player, "No se pudo devolver la van a su sitio.", "warning")
        return false
    end
    rounds[player] = nil
    J.clearShift(player)
    J.clearPick(player, true)
    J.clearBagAct(player, true)
    removeElementData(player, J.ROLE_KEY)
    J.releaseTruck(player)
    J.notify(player, message or "Terminaste las labores.", "success")
    J.pushStarted(player, false)
    triggerClientEvent(player, "crp_basurero_new:sortClose", resourceRoot)
    return true
end

function BasureroRecycle.finish(player, vehicle)
    return finishJob(player, vehicle, "Dejaste la van. Terminaste las labores.")
end

addEvent("crp_basurero_new:classify", true)
addEventHandler("crp_basurero_new:classify", resourceRoot, function(element)
    local player = client
    if not J.logged(player) or not J.hasUniform(player) then
        return
    end
    if phase(player) ~= "sort" then
        return
    end
    if element ~= J.sorter() or not nearSorter(player) or isPedInVehicle(player) then
        J.notify(player, "Acércate a la clasificadora.", "warning")
        return
    end
    if getElementData(player, "crp_basurero_new:parked") ~= true then
        J.notify(player, "Parquea la van en el recuadro antes de clasificar.", "warning")
        return
    end
    if not rounds[player] then
        newRound(player)
    end
    ensureIllegal(rounds[player])
    pushSort(player)
end)

addEvent("crp_basurero_new:sortPick", true)
addEventHandler("crp_basurero_new:sortPick", resourceRoot, function(itemId, binId)
    local player = client
    if not J.logged(player) or phase(player) ~= "sort" then
        return
    end
    local round = rounds[player]
    local map = itemMap()
    local item = map[tostring(itemId or "")]
    if not round or not item or not round.left[item.id] then
        return
    end
    local binOk = tostring(binId or "") == "extract"
    local bins = JOB.RecycleBins or {}
    if not binOk then
        for i = 1, #bins do
            if bins[i].id == binId then
                binOk = true
                break
            end
        end
    end
    if not binOk then
        return
    end
    if tostring(binId or "") == "extract" then
        if not item.illegal then
            pushSort(player, "Clasificación incorrecta. Revisa el tipo de residuo.", false)
            return
        end
        if not grantIllegal(player, item) then
            pushSort(player, "No se pudo guardar en el inventario.", false)
            return
        end
        round.left[item.id] = nil
        if pendingCount(round) > 0 then
            pushSort(player, "Clasificación correcta.", true)
            return
        end
        finishSort(player)
        return
    end
    if item.illegal then
        round.left[item.id] = nil
        if pendingCount(round) > 0 then
            pushSort(player, "Clasificación correcta.", true)
            return
        end
        finishSort(player)
        return
    end
    if item.category ~= binId then
        pushSort(player, "Clasificación incorrecta. Revisa el tipo de residuo.", false)
        return
    end
    round.left[item.id] = nil
    if pendingCount(round) > 0 then
        pushSort(player, "Clasificación correcta.", true)
        return
    end
    finishSort(player)
end)

local function finishTake(player)
    J.endBag(player)
    if not isElement(player) or phase(player) ~= "load" or isPedInVehicle(player) then
        if isElement(player) then
            J.notify(player, "Dejaste de sacar el material.", "warning")
        end
        return
    end
    if getElementData(player, "crp_basurero_new:parked") ~= true or not nearSorter(player) then
        J.notify(player, "Dejaste de sacar el material.", "warning")
        return
    end
    local loaded = tonumber(getElementData(player, "crp_basurero_new:vanBags")) or 0
    if loaded >= BAGS or getElementData(player, "crp_basurero_new:carry") == true then
        return
    end
    if not J.createCarry(player) then
        return
    end
    J.saveShift(player)
    J.notify(player, "Llevas el material. Cárgalo en la van. (" .. (loaded + 1) .. "/" .. BAGS .. ")", "success")
end

local function finishLoad(player)
    J.endBag(player)
    if not isElement(player) or phase(player) ~= "load" then
        return
    end
    if getElementData(player, "crp_basurero_new:carry") ~= true then
        J.notify(player, "Dejaste de cargar la bolsa.", "warning")
        return
    end
    local van = J.assigned[player]
    if not isElement(van) or isPedInVehicle(player) or getElementData(player, "crp_basurero_new:parked") ~= true then
        J.notify(player, "Dejaste de cargar la bolsa.", "warning")
        return
    end
    local x, y, z = getElementPosition(van)
    if not J.nearPoint(player, x, y, z, 7) then
        J.notify(player, "Dejaste de cargar la bolsa.", "warning")
        return
    end
    J.destroyCarry(player, false)
    local loaded = (tonumber(getElementData(player, "crp_basurero_new:vanBags")) or 0) + 1
    setElementData(player, "crp_basurero_new:vanBags", loaded, true)
    J.saveShift(player)
    if loaded >= BAGS then
        removeElementData(player, "crp_basurero_new:parked")
        setElementData(player, "crp_basurero_new:phase", "haul", true)
        J.saveShift(player)
        J.notify(player, "Cargaste las " .. BAGS .. " bolsas. Lleva la van al punto de entrega.", "success")
        return
    end
    J.notify(player, "Bolsa cargada. Te faltan " .. (BAGS - loaded) .. ".", "success")
end

addEvent("crp_basurero_new:takeMaterial", true)
addEventHandler("crp_basurero_new:takeMaterial", resourceRoot, function(element)
    local player = client
    if not J.logged(player) or not J.hasUniform(player) or phase(player) ~= "load" then
        return
    end
    if element ~= J.sorter() or not nearSorter(player) or isPedInVehicle(player) then
        J.notify(player, "Acércate a la clasificadora.", "warning")
        return
    end
    if getElementData(player, "crp_basurero_new:parked") ~= true then
        J.notify(player, "La van tiene que seguir parqueada.", "warning")
        return
    end
    if getElementData(player, "crp_basurero_new:carry") == true then
        J.notify(player, "Ya llevas una bolsa. Cárgala en la van.", "info")
        return
    end
    local loaded = tonumber(getElementData(player, "crp_basurero_new:vanBags")) or 0
    if loaded >= BAGS then
        removeElementData(player, "crp_basurero_new:parked")
        setElementData(player, "crp_basurero_new:phase", "haul", true)
        J.saveShift(player)
        J.notify(player, "Ya cargaste las bolsas. Lleva la van al punto de entrega.", "info")
        return
    end
    local sorter = J.sorter()
    local x, y = getElementPosition(sorter)
    J.faceToward(player, x, y)
    J.beginBagAct(player, "take", 2000, "Sacando material...", "liftup", function(p)
        return phase(p) == "load" and not isPedInVehicle(p) and getElementData(p, "crp_basurero_new:parked") == true and nearSorter(p)
    end, finishTake)
end)

addEvent("crp_basurero_new:loadVan", true)
addEventHandler("crp_basurero_new:loadVan", resourceRoot, function(element)
    local player = client
    if not J.logged(player) or phase(player) ~= "load" then
        return
    end
    local van = J.assigned[player]
    if element ~= van or not isElement(van) then
        return
    end
    if getElementData(player, "crp_basurero_new:carry") ~= true then
        J.notify(player, "Saca una bolsa de la clasificadora.", "info")
        return
    end
    if getElementData(player, "crp_basurero_new:parked") ~= true or isPedInVehicle(player) then
        J.notify(player, "La van tiene que seguir parqueada.", "warning")
        return
    end
    local x, y, z = getElementPosition(van)
    if not J.nearPoint(player, x, y, z, 7) then
        J.notify(player, "Acércate a la van.", "warning")
        return
    end
    J.faceToward(player, x, y)
    J.beginBagAct(player, "place", 2000, "Cargando bolsa...", "putdwn", function(p)
        local current = J.assigned[p]
        if not isElement(current) or isPedInVehicle(p) or getElementData(p, "crp_basurero_new:carry") ~= true then
            return false
        end
        local vx, vy, vz = getElementPosition(current)
        return J.nearPoint(p, vx, vy, vz, 7)
    end, finishLoad)
end)

local function finishTakeVan(player)
    J.endBag(player)
    if not isElement(player) or phase(player) ~= "dump" or isPedInVehicle(player) then
        if isElement(player) then
            J.notify(player, "Dejaste de sacar la bolsa.", "warning")
        end
        return
    end
    local van = J.assigned[player]
    if not isElement(van) or getElementData(player, "crp_basurero_new:parked") ~= true then
        J.notify(player, "Dejaste de sacar la bolsa.", "warning")
        return
    end
    local x, y, z = getElementPosition(van)
    if not J.nearPoint(player, x, y, z, 7) then
        J.notify(player, "Dejaste de sacar la bolsa.", "warning")
        return
    end
    local left = tonumber(getElementData(player, "crp_basurero_new:vanBags")) or 0
    if left <= 0 or getElementData(player, "crp_basurero_new:carry") == true then
        return
    end
    if not J.createCarry(player) then
        return
    end
    J.saveShift(player)
    J.notify(player, "Llevas la bolsa. Déjala en el punto. (" .. (BAGS - left + 1) .. "/" .. BAGS .. ")", "success")
end

local function finishPlaceDrop(player)
    J.endBag(player)
    if not isElement(player) or phase(player) ~= "dump" then
        return
    end
    if getElementData(player, "crp_basurero_new:carry") ~= true or isPedInVehicle(player) or not nearDrop(player) then
        if getElementData(player, "crp_basurero_new:carry") == true then
            J.notify(player, "Dejaste de bajar la bolsa.", "warning")
        end
        return
    end
    J.destroyCarry(player, false)
    local left = math.max(0, (tonumber(getElementData(player, "crp_basurero_new:vanBags")) or 0) - 1)
    setElementData(player, "crp_basurero_new:vanBags", left, true)
    if left <= 0 then
        removeElementData(player, "crp_basurero_new:parked")
        setElementData(player, "crp_basurero_new:phase", "back", true)
        J.saveShift(player)
        J.notify(player, "Dejaste las bolsas. Devuelve la van a donde te la entregaron.", "success")
        return
    end
    J.saveShift(player)
    J.notify(player, "Bolsa dejada. Te faltan " .. left .. ".", "success")
end

addEvent("crp_basurero_new:takeVanBag", true)
addEventHandler("crp_basurero_new:takeVanBag", resourceRoot, function(element)
    local player = client
    if not J.logged(player) or not J.hasUniform(player) or phase(player) ~= "dump" then
        return
    end
    local van = J.assigned[player]
    if element ~= van or not isElement(van) or isPedInVehicle(player) then
        return
    end
    if getElementData(player, "crp_basurero_new:parked") ~= true then
        J.notify(player, "Parquea la van, apaga el motor y pon el freno de mano.", "warning")
        return
    end
    if getElementData(player, "crp_basurero_new:carry") == true then
        J.notify(player, "Ya llevas una bolsa. Déjala en el punto.", "info")
        return
    end
    local left = tonumber(getElementData(player, "crp_basurero_new:vanBags")) or 0
    if left <= 0 then
        return
    end
    local x, y, z = getElementPosition(van)
    if not J.nearPoint(player, x, y, z, 7) then
        J.notify(player, "Acércate a la van.", "warning")
        return
    end
    J.faceToward(player, x, y)
    J.beginBagAct(player, "take", 2000, "Sacando bolsa...", "liftup", function(p)
        local current = J.assigned[p]
        if not isElement(current) or isPedInVehicle(p) or getElementData(p, "crp_basurero_new:parked") ~= true then
            return false
        end
        local vx, vy, vz = getElementPosition(current)
        return J.nearPoint(p, vx, vy, vz, 7)
    end, finishTakeVan)
end)

addEvent("crp_basurero_new:placeDrop", true)
addEventHandler("crp_basurero_new:placeDrop", resourceRoot, function(element)
    local player = client
    if not J.logged(player) or phase(player) ~= "dump" then
        return
    end
    if element ~= dropObj or not nearDrop(player) or isPedInVehicle(player) then
        J.notify(player, "Acércate al punto de entrega.", "warning")
        return
    end
    if getElementData(player, "crp_basurero_new:carry") ~= true then
        J.notify(player, "Saca una bolsa de la van.", "info")
        return
    end
    local x, y = getElementPosition(dropObj)
    J.faceToward(player, x, y)
    J.beginBagAct(player, "place", 2000, "Dejando bolsa...", "putdwn", function(p)
        return phase(p) == "dump" and not isPedInVehicle(p) and getElementData(p, "crp_basurero_new:carry") == true and nearDrop(p)
    end, finishPlaceDrop)
end)

addEventHandler("onResourceStart", resourceRoot, spawnDrop)
addEventHandler("onResourceStop", resourceRoot, clearDrop)

addEventHandler("onPlayerQuit", root, function()
    rounds[source] = nil
end)

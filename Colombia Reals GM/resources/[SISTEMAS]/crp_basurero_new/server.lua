local JOB = BASURERO_NEW or {}
local NPC = JOB.Npc or {}
local SKIN = tonumber(JOB.UniformSkin) or 16
local REACH = tonumber(JOB.InteractDistance) or 5
local ROLE_KEY = "crp_basurero_new:role"
local FACTION_ID = tonumber(JOB.FactionId) or 65
local PROCESS_FACTION_ID = tonumber(JOB.ProcessFactionId) or 68
local TRUCK_MODEL = tonumber(JOB.TruckModel) or 408
local FACTION_OWNER = -FACTION_ID

local jobNpc
local bins = {}
local binsOwned = {}
local sorterObj
local sorterOwned = false
local carryBags = {}
local rejectAt = {}
local assignedTruck = {}
local parkHintAt = {}
local shiftByChar = {}
local shiftTold = {}
local picking = {}
local bagAct = {}
local clearPick
local clearBagAct
local clientReady = {}

local ROLE_LABEL = {
    recolector = "Recolector",
    reciclador = "Reciclador",
    procesador = "Procesador",
}

local function notify(player, msg, kind)
    kind = tostring(kind or "info")
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" and exports.crp_notify and exports.crp_notify.AddDefault then
        exports.crp_notify:AddDefault(player, kind, "Basurero", msg)
        return
    end
    outputChatBox(msg, player, 244, 244, 245)
end

local function logged(player)
    local res = getResourceFromName("players")
    if res and getResourceState(res) == "running" and exports.players and exports.players.isLoggedIn then
        return exports.players:isLoggedIn(player) == true
    end
    return getElementData(player, "characterID") ~= nil
end

local function hasUniform(player)
    return isElement(player) and getElementModel(player) == SKIN
end

local function nearNpc(player)
    if not isElement(jobNpc) or not isElement(player) then
        return false
    end
    if getElementInterior(player) ~= getElementInterior(jobNpc) then
        return false
    end
    if getElementDimension(player) ~= getElementDimension(jobNpc) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local nx, ny, nz = getElementPosition(jobNpc)
    return getDistanceBetweenPoints3D(px, py, pz, nx, ny, nz) <= REACH + 1.5
end

local function validRole(roleId)
    roleId = tostring(roleId or "")
    if ROLE_LABEL[roleId] then
        return roleId
    end
    return nil
end

local function roleOrder()
    local order = {}
    local roles = JOB.Roles or {}
    for i = 1, #roles do
        local id = validRole(roles[i].id)
        if id then
            order[#order + 1] = id
        end
    end
    return order
end

local function currentRoles(player)
    local data = getElementData(player, ROLE_KEY)
    local seen = {}
    if type(data) == "string" then
        data = { data }
    end
    if type(data) ~= "table" then
        return {}
    end
    for i = 1, #data do
        local id = validRole(data[i])
        if id then
            seen[id] = true
        end
    end
    local list = {}
    local order = roleOrder()
    for i = 1, #order do
        if seen[order[i]] then
            list[#list + 1] = order[i]
        end
    end
    return list
end

local function hasRole(player, roleId)
    local roles = currentRoles(player)
    for i = 1, #roles do
        if roles[i] == roleId then
            return true
        end
    end
    return false
end

local function sameRoles(a, b)
    if #a ~= #b then
        return false
    end
    for i = 1, #a do
        if a[i] ~= b[i] then
            return false
        end
    end
    return true
end

local function joinLabels(ids)
    local names = {}
    for i = 1, #ids do
        names[i] = ROLE_LABEL[ids[i]]
    end
    if #names == 1 then
        return names[1]
    end
    if #names == 2 then
        return names[1] .. " y " .. names[2]
    end
    return table.concat(names, ", ", 1, #names - 1) .. " y " .. names[#names]
end

local function characterId(player)
    local id = tonumber(getElementData(player, "characterID"))
    if id and id > 0 then
        return id
    end
    if exports.players and exports.players.getCharacterID then
        return tonumber(exports.players:getCharacterID(player))
    end
    return nil
end

local function factionRankId(player, factionId)
    local cid = characterId(player)
    factionId = tonumber(factionId)
    if not cid or not factionId or not exports.sql or not exports.sql.query_assoc_single then
        return 0
    end
    local row = exports.sql:query_assoc_single(
        "SELECT factionRank FROM character_to_factions WHERE factionID = " .. factionId .. " AND characterID = " .. cid
    )
    return row and tonumber(row.factionRank) or 0
end

local function rankAllowed(rank, list)
    rank = tonumber(rank) or 0
    if type(list) ~= "table" then
        return false
    end
    for i = 1, #list do
        if tonumber(list[i]) == rank then
            return true
        end
    end
    return false
end

local function laborAccess(player)
    local rank = factionRankId(player, FACTION_ID)
    if rank < 1 then
        return { miembro = false, reciclador = false, procesador = false }
    end
    local rank68 = factionRankId(player, PROCESS_FACTION_ID)
    return {
        miembro = true,
        reciclador = rankAllowed(rank, JOB.RecicladorRanks),
        procesador = rankAllowed(rank, JOB.ProcesadorRanks) and rankAllowed(rank68, JOB.ProcesadorRanks68),
    }
end

local MSG_NO_MIEMBRO = "Este trabajo es solo para miembros de Ciudad Limpia."
local MSG_RECICLADOR = "Reciclador es solo para Chofer Experimentado, Gerente o Dueño."
local MSG_PROCESADOR = "Procesador pide ser Capitán, Gerente o Dueño en Ciudad Limpia y Comando, Capo, Consigliere o Dueño en CCN."

local function normalizeRoles(list, player)
    local access = laborAccess(player)
    local seen = { recolector = true }
    if type(list) == "table" then
        for i = 1, math.min(#list, 8) do
            local id = validRole(list[i])
            if id == "reciclador" and access.reciclador then
                seen[id] = true
            elseif id == "procesador" and access.procesador then
                seen[id] = true
            end
        end
    end
    local out = {}
    local order = roleOrder()
    for i = 1, #order do
        if seen[order[i]] then
            out[#out + 1] = order[i]
        end
    end
    return out
end

local function factionOwner(vehicle)
    local idowner = tonumber(getElementData(vehicle, "idowner"))
    if idowner and idowner < 0 then
        return idowner
    end
    local res = getResourceFromName("vehicles")
    if res and getResourceState(res) == "running" and exports.vehicles and exports.vehicles.getOwner then
        local owner = tonumber(exports.vehicles:getOwner(vehicle))
        if owner and owner < 0 then
            return owner
        end
    end
    return idowner
end

local function factionTruck(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return false
    end
    if getElementModel(vehicle) ~= TRUCK_MODEL then
        return false
    end
    return factionOwner(vehicle) == FACTION_OWNER
end

local function truckBusy(vehicle, exceptPlayer)
    local owner = tonumber(getElementData(vehicle, "crp_basurero_new:ownerChar"))
    local mine = isElement(exceptPlayer) and characterId(exceptPlayer) or nil
    if owner and owner > 0 and owner ~= mine then
        return true
    end
    local driver = getElementData(vehicle, "crp_basurero_new:driver")
    if isElement(driver) and driver ~= exceptPlayer then
        return true
    end
    local seats = getVehicleMaxPassengers(vehicle) or 0
    for seat = 0, seats do
        local occ = getVehicleOccupant(vehicle, seat)
        if occ and occ ~= exceptPlayer then
            return true
        end
    end
    return false
end

local function truckSnapshot(vehicle, player)
    local hp = math.max(0, math.min(100, math.floor((getElementHealth(vehicle) or 0) / 10)))
    local fuel = math.max(0, math.min(100, math.floor(tonumber(getElementData(vehicle, "fuel")) or 0)))
    local estado = "DISPONIBLE"
    if truckBusy(vehicle, player) then
        estado = "EN USO"
    elseif hp < 40 then
        estado = "DAÑADO"
    end
    return {
        id = tonumber(getElementData(vehicle, "idveh")) or 0,
        plate = tostring(getVehiclePlateText(vehicle) or "?"),
        estado = estado,
        fuel = fuel,
        hp = hp,
    }
end

local function listFactionTrucks(player)
    local list = {}
    for _, vehicle in ipairs(getElementsByType("vehicle")) do
        if factionTruck(vehicle) then
            list[#list + 1] = truckSnapshot(vehicle, player)
        end
    end
    table.sort(list, function(a, b)
        return tostring(a.plate) < tostring(b.plate)
    end)
    return list
end

local function findFactionTruck(id)
    id = tonumber(id)
    if not id then
        return nil
    end
    for _, vehicle in ipairs(getElementsByType("vehicle")) do
        if factionTruck(vehicle) and tonumber(getElementData(vehicle, "idveh")) == id then
            return vehicle
        end
    end
    return nil
end

local function findSavedVehicle(id)
    id = tonumber(id)
    if not id then
        return nil
    end
    local vanModel = tonumber(JOB.VanModel) or 440
    for _, vehicle in ipairs(getElementsByType("vehicle")) do
        if tonumber(getElementData(vehicle, "idveh")) == id and factionOwner(vehicle) == FACTION_OWNER then
            local model = getElementModel(vehicle)
            if model == TRUCK_MODEL or model == vanModel then
                return vehicle
            end
        end
    end
    return nil
end

local function jobPhase(player)
    local phase = tostring(isElement(player) and getElementData(player, "crp_basurero_new:phase") or "")
    if phase == "van" or phase == "sort" or phase == "load" or phase == "haul" or phase == "dump" or phase == "back" then
        return phase
    end
    return ""
end

local function rolesToString(roles)
    return table.concat(roles or {}, ",")
end

local function rolesFromString(text)
    local seen = {}
    for piece in string.gmatch(tostring(text or ""), "[^,]+") do
        local id = validRole(piece)
        if id then
            seen[id] = true
        end
    end
    local list = {}
    local order = roleOrder()
    for i = 1, #order do
        if seen[order[i]] then
            list[#list + 1] = order[i]
        end
    end
    return list
end

local function sqlFree(query, ...)
    if not exports.sql or not exports.sql.query_free then
        return false
    end
    return exports.sql:query_free(query, ...)
end

local function ensureShiftTable()
    sqlFree("CREATE TABLE IF NOT EXISTS crp_basurero_shift (characterID INT NOT NULL PRIMARY KEY, roles VARCHAR(64) NOT NULL, vehicleID INT NOT NULL DEFAULT 0, parked TINYINT NOT NULL DEFAULT 0, holding TINYINT NOT NULL DEFAULT 0)")
    if exports.sql and exports.sql.query_assoc then
        local cols = exports.sql:query_assoc("SHOW COLUMNS FROM crp_basurero_shift LIKE 'holding'")
        if type(cols) ~= "table" or not cols[1] then
            sqlFree("ALTER TABLE crp_basurero_shift ADD COLUMN holding TINYINT NOT NULL DEFAULT 0")
        end
        cols = exports.sql:query_assoc("SHOW COLUMNS FROM crp_basurero_shift LIKE 'stop'")
        if type(cols) ~= "table" or not cols[1] then
            sqlFree("ALTER TABLE crp_basurero_shift ADD COLUMN stop TINYINT NOT NULL DEFAULT 1")
        end
        cols = exports.sql:query_assoc("SHOW COLUMNS FROM crp_basurero_shift LIKE 'bags'")
        if type(cols) ~= "table" or not cols[1] then
            sqlFree("ALTER TABLE crp_basurero_shift ADD COLUMN bags TINYINT NOT NULL DEFAULT 0")
        end
        cols = exports.sql:query_assoc("SHOW COLUMNS FROM crp_basurero_shift LIKE 'carry'")
        if type(cols) ~= "table" or not cols[1] then
            sqlFree("ALTER TABLE crp_basurero_shift ADD COLUMN carry TINYINT NOT NULL DEFAULT 0")
        end
        cols = exports.sql:query_assoc("SHOW COLUMNS FROM crp_basurero_shift LIKE 'paid'")
        if type(cols) ~= "table" or not cols[1] then
            sqlFree("ALTER TABLE crp_basurero_shift ADD COLUMN paid TINYINT NOT NULL DEFAULT 0")
        end
        cols = exports.sql:query_assoc("SHOW COLUMNS FROM crp_basurero_shift LIKE 'phase'")
        if type(cols) ~= "table" or not cols[1] then
            sqlFree("ALTER TABLE crp_basurero_shift ADD COLUMN phase VARCHAR(16) NOT NULL DEFAULT ''")
        end
        cols = exports.sql:query_assoc("SHOW COLUMNS FROM crp_basurero_shift LIKE 'vanBags'")
        if type(cols) ~= "table" or not cols[1] then
            sqlFree("ALTER TABLE crp_basurero_shift ADD COLUMN vanBags TINYINT NOT NULL DEFAULT 0")
        end
    end
end

local function jobStops()
    local list = JOB.Stops
    if type(list) == "table" and list[1] then
        return list
    end
    return {
        { park = JOB.Pickup or {}, bin = JOB.PickupProp or {} },
    }
end

local function unloadPark()
    local stops = jobStops()
    for i = 1, #stops do
        if stops[i].kind == "unload" and stops[i].park and stops[i].park.x then
            return stops[i].park
        end
    end
    return {}
end

local function parkSpot(player)
    local phase = jobPhase(player)
    local drop = JOB.RecycleDrop and JOB.RecycleDrop.park
    if (phase == "haul" or phase == "dump") and drop and drop.x then
        return drop
    end
    if phase == "back" then
        return JOB.TruckSpawn or {}
    end
    if phase ~= "" then
        return unloadPark()
    end
    local stops = jobStops()
    local n = tonumber(isElement(player) and getElementData(player, "crp_basurero_new:stop")) or 1
    local stop = stops[n] or {}
    return stop.park or {}
end

local function stopIndex(player)
    local n = tonumber(isElement(player) and getElementData(player, "crp_basurero_new:stop")) or 1
    local stops = jobStops()
    if n < 1 then
        n = 1
    end
    if n > #stops then
        n = #stops
    end
    return n
end

local function unloadBags()
    local stops = jobStops()
    for i = 1, #stops do
        if stops[i].kind == "unload" then
            return math.max(1, tonumber(stops[i].bags) or 12)
        end
    end
    return 12
end

local function syncUnload(player)
    if not isElement(player) then
        return
    end
    setElementData(player, "crp_basurero_new:bagTotal", unloadBags(), true)
    local stop = jobStops()[stopIndex(player)]
    if stop and stop.kind == "unload" then
        setElementData(player, "crp_basurero_new:unload", true, true)
    else
        removeElementData(player, "crp_basurero_new:unload")
    end
end

local function playCarryAnim(player)
    if not isElement(player) then
        return
    end
    setPedAnimation(player, "CARRY", "crry_prtial", -1, true, false, true, false)
end

local function playWorkAnim(player, anim, ms)
    if not isElement(player) then
        return
    end
    setPedAnimation(player, "CARRY", anim, ms or 2000, true, false, false, false)
end

local function stopWorkAnim(player)
    if isElement(player) then
        setPedAnimation(player, false)
    end
end

local function faceToward(player, x, y)
    if not isElement(player) or not x or not y then
        return
    end
    local px, py = getElementPosition(player)
    local rz = -math.deg(math.atan2(x - px, y - py))
    if rz < 0 then
        rz = rz + 360
    end
    setElementRotation(player, 0, 0, rz)
end

local function destroyCarry(player, keepFlag)
    local obj = carryBags[player]
    if isElement(obj) then
        destroyElement(obj)
    end
    carryBags[player] = nil
    if not isElement(player) then
        return
    end
    removeElementData(player, "crp_basurero_new:bagObj")
    if not keepFlag then
        removeElementData(player, "crp_basurero_new:carry")
        stopWorkAnim(player)
    end
end

local function createCarry(player)
    if not isElement(player) then
        return false
    end
    destroyCarry(player, true)
    local obj = createObject(1265, 0, 0, 0)
    if not isElement(obj) then
        return false
    end
    setObjectScale(obj, 0.9)
    setElementCollisionsEnabled(obj, false)
    setElementDoubleSided(obj, true)
    setElementData(obj, "crp_basurero_new:handBag", true, true)
    setElementInterior(obj, getElementInterior(player))
    setElementDimension(obj, getElementDimension(player))
    carryBags[player] = obj
    setElementData(player, "crp_basurero_new:bagObj", obj, true)
    setElementData(player, "crp_basurero_new:carry", true, true)
    playCarryAnim(player)
    return true
end

local function loadShifts()
    shiftByChar = {}
    if not exports.sql or not exports.sql.query_assoc then
        return
    end
    local rows = exports.sql:query_assoc("SELECT characterID, roles, vehicleID, parked, holding, stop, bags, carry, paid, phase, vanBags FROM crp_basurero_shift")
    if type(rows) ~= "table" then
        return
    end
    for i = 1, #rows do
        local row = rows[i]
        local cid = tonumber(row.characterID)
        if cid and cid > 0 then
            local stop = tonumber(row.stop) or 1
            local holding = tonumber(row.holding) == 1
            local parked = tonumber(row.parked) == 1
            if holding and stop < #jobStops() then
                stop = stop + 1
                holding = false
                parked = false
            end
            shiftByChar[cid] = {
                roles = rolesFromString(row.roles),
                vehicleID = tonumber(row.vehicleID) or 0,
                parked = parked,
                holding = holding,
                stop = stop,
                bags = tonumber(row.bags) or 0,
                carry = tonumber(row.carry) == 1,
                paid = tonumber(row.paid) == 1,
                phase = tostring(row.phase or ""),
                vanBags = tonumber(row.vanBags) or 0,
            }
        end
    end
end

local function saveShift(player)
    local cid = characterId(player)
    if not cid then
        return
    end
    local roles = currentRoles(player)
    if #roles == 0 then
        return
    end
    local vehicle = assignedTruck[player]
    local vid = 0
    if isElement(vehicle) then
        vid = tonumber(getElementData(vehicle, "idveh")) or 0
    elseif shiftByChar[cid] then
        vid = tonumber(shiftByChar[cid].vehicleID) or 0
    end
    local parked = getElementData(player, "crp_basurero_new:parked") == true and 1 or 0
    local holding = getElementData(player, "crp_basurero_new:holding") == true and 1 or 0
    local stop = stopIndex(player)
    local bags = math.max(0, tonumber(getElementData(player, "crp_basurero_new:bags")) or 0)
    local carry = getElementData(player, "crp_basurero_new:carry") == true and 1 or 0
    local paid = getElementData(player, "crp_basurero_new:paid") == true and 1 or 0
    local phase = jobPhase(player)
    local vanBags = math.max(0, tonumber(getElementData(player, "crp_basurero_new:vanBags")) or 0)
    local packed = rolesToString(roles)
    sqlFree(
        "INSERT INTO crp_basurero_shift (characterID, roles, vehicleID, parked, holding, stop, bags, carry, paid, phase, vanBags) VALUES (%d, '%s', %d, %d, %d, %d, %d, %d, %d, '%s', %d) ON DUPLICATE KEY UPDATE roles = '%s', vehicleID = %d, parked = %d, holding = %d, stop = %d, bags = %d, carry = %d, paid = %d, phase = '%s', vanBags = %d",
        cid, packed, vid, parked, holding, stop, bags, carry, paid, phase, vanBags,
        packed, vid, parked, holding, stop, bags, carry, paid, phase, vanBags
    )
    shiftByChar[cid] = {
        roles = roles,
        vehicleID = vid,
        parked = parked == 1,
        holding = holding == 1,
        stop = stop,
        bags = bags,
        carry = carry == 1,
        paid = paid == 1,
        phase = phase,
        vanBags = vanBags,
    }
end

local function clearShift(player)
    local cid = characterId(player)
    if not cid then
        return
    end
    sqlFree("DELETE FROM crp_basurero_shift WHERE characterID = %d", cid)
    shiftByChar[cid] = nil
    shiftTold[player] = nil
end

local function moneyText(amount)
    local s = tostring(math.floor(tonumber(amount) or 0))
    local out = ""
    while #s > 3 do
        out = "." .. s:sub(-3) .. out
        s = s:sub(1, #s - 3)
    end
    return "$" .. s .. out
end

local function payRoute(player, withExtra)
    if not isElement(player) then
        return false
    end
    if getElementData(player, "crp_basurero_new:paid") == true then
        return true
    end
    local bags = tonumber(getElementData(player, "crp_basurero_new:bags")) or 0
    if bags < unloadBags() then
        return false
    end
    local amount = math.floor(tonumber(JOB.RoutePay) or 0)
    if withExtra then
        amount = amount + math.floor(tonumber(JOB.RecyclePay) or 0)
    end
    if amount <= 0 or not exports.players or not exports.players.giveMoney then
        return false
    end
    if not exports.players:giveMoney(player, amount) then
        return false
    end
    setElementData(player, "crp_basurero_new:paid", true, false)
    saveShift(player)
    local reason = withExtra and "por la ruta y el reciclaje." or "por la ruta."
    notify(player, "Cobraste " .. moneyText(amount) .. " " .. reason, "success")
    return true
end

local function advanceFromUnload(player)
    if not isElement(player) or getElementData(player, "crp_basurero_new:paid") == true then
        return false
    end
    local stops = jobStops()
    local index = stopIndex(player)
    local stop = stops[index]
    local bags = tonumber(getElementData(player, "crp_basurero_new:bags")) or 0
    if not stop or stop.kind ~= "unload" or bags < unloadBags() then
        return false
    end
    local nxt = stops[index + 1]
    if not nxt or nxt.kind ~= "return" then
        return false
    end
    removeElementData(player, "crp_basurero_new:parked")
    setElementData(player, "crp_basurero_new:stop", index + 1, true)
    syncUnload(player)
    saveShift(player)
    return true
end

local function sendTruckHome(vehicle)
    if not isElement(vehicle) then
        return false
    end
    local id = tonumber(getElementData(vehicle, "idveh"))
    local x, y, z, rx, ry, rz = getVehicleRespawnPosition(vehicle)
    local int, dim = 0, 0
    if id and exports.sql and exports.sql.query_assoc then
        local rows = exports.sql:query_assoc(string.format(
            "SELECT respawnPosX, respawnPosY, respawnPosZ, respawnRotX, respawnRotY, respawnRotZ, respawnInterior, respawnDimension FROM vehicles WHERE vehicleID = %d",
            id
        ))
        local row = type(rows) == "table" and rows[1] or nil
        if type(row) == "table" and tonumber(row.respawnPosX) and tonumber(row.respawnPosY) and tonumber(row.respawnPosZ) then
            x = tonumber(row.respawnPosX)
            y = tonumber(row.respawnPosY)
            z = tonumber(row.respawnPosZ)
            rx = tonumber(row.respawnRotX) or 0
            ry = tonumber(row.respawnRotY) or 0
            rz = tonumber(row.respawnRotZ) or 0
            int = tonumber(row.respawnInterior) or 0
            dim = tonumber(row.respawnDimension) or 0
        end
    end
    if not x or not y or not z then
        return false
    end
    local occupants = getVehicleOccupants(vehicle) or {}
    for _, ped in pairs(occupants) do
        if isElement(ped) then
            removePedFromVehicle(ped)
        end
    end
    setElementVelocity(vehicle, 0, 0, 0)
    setElementAngularVelocity(vehicle, 0, 0, 0)
    setElementInterior(vehicle, int)
    setElementDimension(vehicle, dim)
    setElementPosition(vehicle, x, y, z)
    setElementRotation(vehicle, rx or 0, ry or 0, rz or 0)
    setVehicleEngineState(vehicle, false)
    setElementFrozen(vehicle, true)
    if id and exports.sql and exports.sql.query_free then
        exports.sql:query_free(
            "UPDATE vehicles SET posX = %.4f, posY = %.4f, posZ = %.4f, rotX = %.4f, rotY = %.4f, rotZ = %.4f, interior = %d, dimension = %d, engineState = 0 WHERE vehicleID = %d",
            x, y, z, rx or 0, ry or 0, rz or 0, int, dim, id
        )
    end
    return true
end

local function markTruckOwner(vehicle, cid)
    if isElement(vehicle) and cid and cid > 0 then
        setElementData(vehicle, "crp_basurero_new:ownerChar", cid, false)
    end
end

local function applyReservations()
    for cid, shift in pairs(shiftByChar) do
        local vehicle = findSavedVehicle(shift.vehicleID)
        if vehicle then
            markTruckOwner(vehicle, cid)
        end
    end
end

local function bindShift(player, shift)
    local cid = characterId(player)
    if not cid or type(shift) ~= "table" or type(shift.roles) ~= "table" or #shift.roles == 0 then
        return false
    end
    setElementData(player, ROLE_KEY, shift.roles, true)
    setElementData(player, "crp_basurero_new:stop", tonumber(shift.stop) or 1, true)
    setElementData(player, "crp_basurero_new:bags", tonumber(shift.bags) or 0, true)
    syncUnload(player)
    local phase = tostring(shift.phase or "")
    if phase ~= "van" and phase ~= "sort" and phase ~= "load" and phase ~= "haul" and phase ~= "dump" and phase ~= "back" then
        phase = ""
    end
    if phase ~= "" then
        setElementData(player, "crp_basurero_new:phase", phase, true)
        setElementData(player, "crp_basurero_new:vanBags", tonumber(shift.vanBags) or 0, true)
    else
        removeElementData(player, "crp_basurero_new:phase")
        removeElementData(player, "crp_basurero_new:vanBags")
    end
    if shift.paid then
        setElementData(player, "crp_basurero_new:paid", true, false)
    else
        removeElementData(player, "crp_basurero_new:paid")
        if phase == "" and advanceFromUnload(player) then
            notify(player, "Te falta devolver el camión a donde lo sacaste.", "info")
        elseif phase == "van" then
            notify(player, "Te falta llevar la van a la clasificadora.", "info")
        elseif phase == "sort" then
            notify(player, "Te falta clasificar las basuras en la máquina.", "info")
        elseif phase == "load" then
            notify(player, "Te falta cargar las bolsas en la van.", "info")
        elseif phase == "haul" then
            notify(player, "Te falta llevar la van al punto de entrega.", "info")
        elseif phase == "dump" then
            notify(player, "Te falta bajar las bolsas de la van.", "info")
        elseif phase == "back" then
            notify(player, "Te falta devolver la van a donde te la entregaron.", "info")
        end
    end
    local vid = tonumber(shift.vehicleID) or 0
    if vid <= 0 then
        return true
    end
    local vehicle = findSavedVehicle(vid)
    if not vehicle then
        return false
    end
    assignedTruck[player] = vehicle
    setElementData(vehicle, "crp_basurero_new:driver", player, false)
    markTruckOwner(vehicle, cid)
    setElementData(player, "crp_basurero_new:plate", tostring(getVehiclePlateText(vehicle) or "?"), true)
    setElementData(player, "crp_basurero_new:truck", vehicle, true)
    if shift.parked then
        setElementData(player, "crp_basurero_new:parked", true)
    else
        removeElementData(player, "crp_basurero_new:parked")
    end
    if shift.holding then
        setElementData(player, "crp_basurero_new:holding", true, true)
    else
        removeElementData(player, "crp_basurero_new:holding")
    end
    if shift.carry then
        createCarry(player)
    else
        destroyCarry(player, false)
    end
    return true
end

local function pushStarted(player, roles)
    if not isElement(player) or not clientReady[player] then
        return false
    end
    triggerClientEvent(player, "crp_basurero_new:started", resourceRoot, roles)
    return true
end

local function restorePlayer(player, attempt)
    if not isElement(player) or not logged(player) then
        return
    end
    local cid = characterId(player)
    local shift = cid and shiftByChar[cid]
    if not shift then
        return
    end
    local needsTruck = (tonumber(shift.vehicleID) or 0) > 0 and not isElement(assignedTruck[player])
    if shiftTold[player] and not needsTruck then
        return
    end
    attempt = tonumber(attempt) or 1
    local ready = bindShift(player, shift)
    if not ready and needsTruck then
        setElementData(player, ROLE_KEY, shift.roles, true)
        if attempt < 8 then
            setTimer(function()
                if isElement(player) then
                    restorePlayer(player, attempt + 1)
                end
            end, 3000, 1)
        end
        return
    end
    if not pushStarted(player, shift.roles) then
        return
    end
    if not shiftTold[player] then
        shiftTold[player] = true
        notify(player, "Retomas las labores del basurero.", "info")
    end
end

local function restoreOnline(left)
    applyReservations()
    for _, player in ipairs(getElementsByType("player")) do
        restorePlayer(player)
    end
    left = tonumber(left) or 0
    if left > 1 then
        setTimer(restoreOnline, 3000, 1, left - 1)
    end
end

local function releaseTruck(player)
    local vehicle = assignedTruck[player]
    local cid = isElement(player) and characterId(player) or nil
    if isElement(vehicle) then
        if getElementData(vehicle, "crp_basurero_new:driver") == player then
            removeElementData(vehicle, "crp_basurero_new:driver")
        end
        if cid and tonumber(getElementData(vehicle, "crp_basurero_new:ownerChar")) == cid then
            removeElementData(vehicle, "crp_basurero_new:ownerChar")
        end
    end
    assignedTruck[player] = nil
    if isElement(player) then
        removeElementData(player, "crp_basurero_new:plate")
        removeElementData(player, "crp_basurero_new:truck")
        removeElementData(player, "crp_basurero_new:parked")
        removeElementData(player, "crp_basurero_new:holding")
        removeElementData(player, "crp_basurero_new:stop")
        removeElementData(player, "crp_basurero_new:bags")
        removeElementData(player, "crp_basurero_new:bagTotal")
        removeElementData(player, "crp_basurero_new:paid")
        removeElementData(player, "crp_basurero_new:unload")
        removeElementData(player, "crp_basurero_new:phase")
        removeElementData(player, "crp_basurero_new:vanBags")
        setElementFrozen(player, false)
        stopWorkAnim(player)
        destroyCarry(player, false)
    end
    parkHintAt[player] = nil
end

local function detachPlayer(player)
    local vehicle = assignedTruck[player]
    if isElement(vehicle) and getElementData(vehicle, "crp_basurero_new:driver") == player then
        removeElementData(vehicle, "crp_basurero_new:driver")
    end
    assignedTruck[player] = nil
    parkHintAt[player] = nil
    shiftTold[player] = nil
end

local function spawnBin(prop, index)
    prop = prop or {}
    local model = tonumber(prop.model) or 1344
    local existing
    for _, obj in ipairs(getElementsByType("object")) do
        if getElementModel(obj) == model then
            local profile = tostring(getElementData(obj, "crp_target:profile") or "")
            if profile ~= "contenedor_comunitario" and profile ~= "bolsa_comunitaria" and profile ~= "bolsa_suelo" then
                local x, y, z = getElementPosition(obj)
                if getDistanceBetweenPoints3D(x, y, z, prop.x or 0, prop.y or 0, prop.z or 0) < 0.8 then
                    existing = obj
                    break
                end
            end
        end
    end
    local obj = existing
    local owned = false
    if not obj then
        obj = createObject(model, prop.x, prop.y, prop.z, prop.rx or 0, prop.ry or 0, prop.rz or 0)
        owned = isElement(obj)
    end
    if not isElement(obj) then
        return nil, false
    end
    setElementInterior(obj, 0)
    setElementDimension(obj, 0)
    if owned then
        setObjectScale(obj, tonumber(prop.scale) or 1)
        setElementFrozen(obj, true)
        if setObjectBreakable then
            setObjectBreakable(obj, false)
        end
    end
    setElementCollisionsEnabled(obj, true)
    setElementData(obj, "crp_target:profile", "basurero_contenedor", true)
    setElementData(obj, "crp_basurero_new:bin", true, false)
    setElementData(obj, "crp_basurero_new:stop", index, true)
    return obj, owned
end

local function clearBins()
    for i = 1, #bins do
        local obj = bins[i]
        if isElement(obj) then
            if binsOwned[i] then
                destroyElement(obj)
            else
                removeElementData(obj, "crp_target:profile")
                removeElementData(obj, "crp_basurero_new:bin")
                removeElementData(obj, "crp_basurero_new:stop")
            end
        end
    end
    bins = {}
    binsOwned = {}
    if isElement(sorterObj) then
        if sorterOwned then
            destroyElement(sorterObj)
        else
            removeElementData(sorterObj, "crp_target:profile")
            removeElementData(sorterObj, "crp_basurero_new:sorter")
        end
    end
    sorterObj = nil
    sorterOwned = false
end

local function spawnSorter(prop)
    prop = prop or {}
    if not prop.x then
        return
    end
    local model = tonumber(prop.model) or 958
    local existing
    for _, obj in ipairs(getElementsByType("object")) do
        if getElementModel(obj) == model then
            local profile = tostring(getElementData(obj, "crp_target:profile") or "")
            if profile == "" or profile == "basurero_clasificadora" then
                local x, y, z = getElementPosition(obj)
                if getDistanceBetweenPoints3D(x, y, z, prop.x, prop.y, prop.z) < 2.5 then
                    existing = obj
                    break
                end
            end
        end
    end
    sorterOwned = false
    sorterObj = existing
    if not sorterObj then
        sorterObj = createObject(model, prop.x, prop.y, prop.z)
        sorterOwned = isElement(sorterObj)
    end
    if not isElement(sorterObj) then
        return
    end
    setElementCollisionsEnabled(sorterObj, true)
    setElementData(sorterObj, "crp_target:profile", "basurero_clasificadora", true)
    setElementData(sorterObj, "crp_basurero_new:sorter", true, false)
end

local function createPickupProp()
    clearBins()
    local stops = jobStops()
    for i = 1, #stops do
        local bin = stops[i].bin
        if type(bin) == "table" and bin.x then
            local obj, owned = spawnBin(bin, i)
            bins[i] = obj
            binsOwned[i] = owned == true
        end
        if stops[i].kind == "unload" then
            spawnSorter(stops[i].sorter)
        end
    end
end

local SLOT_WIDE = 1.55
local SLOT_LONG = 3.15

local function rotationMatrix(x, y, z, rx, ry, rz)
    rx, ry, rz = math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0)
    local cx, sx = math.cos(rx), math.sin(rx)
    local cy, sy = math.cos(ry), math.sin(ry)
    local cz, sz = math.cos(rz), math.sin(rz)
    return {
        { cz * cy - sz * sx * sy, cy * sz + cz * sx * sy },
        { -cx * sz, cz * cx },
    }
end

local function angleDiff(a, b)
    local d = (a - b) % 360
    if d > 180 then
        d = d - 360
    end
    return math.abs(d)
end

local function pointInSlot(m, spot, x, y)
    local dx, dy = x - spot.x, y - spot.y
    local lx = dx * m[1][1] + dy * m[1][2]
    local ly = dx * m[2][1] + dy * m[2][2]
    return math.abs(lx) <= SLOT_WIDE + 1.35 and math.abs(ly) <= SLOT_LONG + 1.35
end

local function truckInSlot(vehicle, spot)
    spot = spot or {}
    if not spot.x or not isElement(vehicle) then
        return false
    end
    local slot = rotationMatrix(spot.x, spot.y, spot.z, spot.rx, spot.ry, spot.rz)
    local vm = getElementMatrix(vehicle)
    if not vm then
        return false
    end
    local hit = false
    local fx, fy = vm[2][1], vm[2][2]
    local px, py = vm[4][1], vm[4][2]
    for _, dist in ipairs({ -4.4, -2.2, 0, 2.2, 4.4 }) do
        if pointInSlot(slot, spot, px + fx * dist, py + fy * dist) then
            hit = true
            break
        end
    end
    if not hit then
        return false
    end
    local _, _, rz = getElementRotation(vehicle)
    local turn = angleDiff(rz, spot.rz or 0)
    return turn <= 40 or math.abs(turn - 180) <= 40
end

local function truckNearSlot(vehicle, spot)
    spot = spot or {}
    if not spot.x or not isElement(vehicle) then
        return false
    end
    local vx, vy, vz = getElementPosition(vehicle)
    return getDistanceBetweenPoints3D(vx, vy, vz, spot.x, spot.y, spot.z) <= 12
end

local function createJobNpc()
    if isElement(jobNpc) then
        destroyElement(jobNpc)
    end
    jobNpc = createPed(tonumber(NPC.model) or 16, NPC.x, NPC.y, NPC.z, NPC.rot or 0)
    if not isElement(jobNpc) then
        return
    end
    setElementFrozen(jobNpc, true)
    setElementHealth(jobNpc, 200)
    setElementData(jobNpc, "npcname", NPC.name or "Aureliano Buendia", true)
    setElementData(jobNpc, "crp_basurero_new:npc", true, true)
    setElementRotation(jobNpc, 0, 0, NPC.rot or 0)
    setPedAnimation(jobNpc, tostring(NPC.idleBlock or "ped"), tostring(NPC.idleAnim or "IDLE_stance"), -1, true, false, false, false)
end

local function isJobNpc(ped)
    return isElement(ped) and (ped == jobNpc or getElementData(ped, "crp_basurero_new:npc") == true)
end

addEvent("crp_basurero_new:requestOpen", true)
addEventHandler("crp_basurero_new:requestOpen", resourceRoot, function()
    local player = client
    if not isElement(player) or not logged(player) then
        return
    end
    if not nearNpc(player) then
        return
    end
    if isPedInVehicle(player) then
        notify(player, "Baja del vehículo para hablar con Aureliano.", "warning")
        return
    end
    if not hasUniform(player) then
        local now = getTickCount()
        if now - (rejectAt[player] or 0) < 2500 then
            return
        end
        rejectAt[player] = now
        notify(player, "Necesitas el uniforme de trabajo para abrir el panel.", "warning")
        return
    end
    local access = laborAccess(player)
    if not access.miembro then
        notify(player, MSG_NO_MIEMBRO, "warning")
        return
    end
    triggerClientEvent(player, "crp_basurero_new:open", resourceRoot, {
        roles = currentRoles(player),
        access = access,
    })
end)

addEvent("crp_basurero_new:start", true)
addEventHandler("crp_basurero_new:start", resourceRoot, function(list)
    local player = client
    if not isElement(player) or not logged(player) then
        return
    end
    if not nearNpc(player) or isPedInVehicle(player) then
        return
    end
    if not hasUniform(player) then
        notify(player, "Necesitas el uniforme de trabajo para iniciar labores.", "warning")
        return
    end
    local roles = normalizeRoles(list, player)
    local asked = {}
    if type(list) == "table" then
        for i = 1, math.min(#list, 8) do
            local id = validRole(list[i])
            if id == "reciclador" or id == "procesador" then
                asked[id] = true
            end
        end
    end
    local access = laborAccess(player)
    if not access.miembro then
        notify(player, MSG_NO_MIEMBRO, "warning")
        return
    end
    if asked.reciclador and asked.procesador then
        notify(player, "Solo puedes juntar Recolector con una labor más.", "warning")
        return
    end
    if asked.reciclador and not access.reciclador then
        notify(player, MSG_RECICLADOR, "warning")
        return
    end
    if asked.procesador and not access.procesador then
        notify(player, MSG_PROCESADOR, "warning")
        return
    end
    if not roles or #roles == 0 then
        notify(player, "Elige al menos una labor.", "warning")
        return
    end
    local active = currentRoles(player)
    if sameRoles(active, roles) then
        notify(player, "Ya estás en esas labores.", "info")
        return
    end
    setElementData(player, ROLE_KEY, roles, true)
    saveShift(player)
    local label = joinLabels(roles)
    if #active > 0 then
        notify(player, "Cambiaste a " .. label .. ".", "success")
    else
        notify(player, "Iniciaste labores como " .. label .. ".", "success")
    end
    pushStarted(player, roles)
end)

addEvent("crp_basurero_new:listTrucks", true)
addEventHandler("crp_basurero_new:listTrucks", resourceRoot, function()
    local player = client
    if not isElement(player) or not logged(player) or not nearNpc(player) or not hasUniform(player) then
        return
    end
    triggerClientEvent(player, "crp_basurero_new:trucks", resourceRoot, listFactionTrucks(player))
end)

addEvent("crp_basurero_new:pickTruck", true)
addEventHandler("crp_basurero_new:pickTruck", resourceRoot, function(idveh, list)
    local player = client
    if not isElement(player) or not logged(player) or not nearNpc(player) or isPedInVehicle(player) then
        return
    end
    if not hasUniform(player) then
        notify(player, "Necesitas el uniforme de trabajo para iniciar labores.", "warning")
        return
    end
    local vehicle = findFactionTruck(idveh)
    if not vehicle then
        notify(player, "Ese camión ya no está disponible.", "warning")
        triggerClientEvent(player, "crp_basurero_new:trucks", resourceRoot, listFactionTrucks(player))
        return
    end
    if truckBusy(vehicle, player) then
        notify(player, "Ese camión está en uso.", "warning")
        triggerClientEvent(player, "crp_basurero_new:trucks", resourceRoot, listFactionTrucks(player))
        return
    end
    local roles = normalizeRoles(list, player)
    local asked = {}
    if type(list) == "table" then
        for i = 1, math.min(#list, 8) do
            local id = validRole(list[i])
            if id == "reciclador" or id == "procesador" then
                asked[id] = true
            end
        end
    end
    local flags = laborAccess(player)
    if not flags.miembro then
        notify(player, MSG_NO_MIEMBRO, "warning")
        return
    end
    if asked.reciclador and asked.procesador then
        notify(player, "Solo puedes juntar Recolector con una labor más.", "warning")
        return
    end
    if asked.reciclador and not flags.reciclador then
        notify(player, MSG_RECICLADOR, "warning")
        return
    end
    if asked.procesador and not flags.procesador then
        notify(player, MSG_PROCESADOR, "warning")
        return
    end
    releaseTruck(player)
    local spawn = JOB.TruckSpawn or {}
    setElementInterior(vehicle, getElementInterior(player))
    setElementDimension(vehicle, getElementDimension(player))
    setElementPosition(vehicle, spawn.x, spawn.y, spawn.z)
    setElementRotation(vehicle, spawn.rx or 0, spawn.ry or 0, spawn.rz or 0)
    setElementVelocity(vehicle, 0, 0, 0)
    setElementAngularVelocity(vehicle, 0, 0, 0)
    assignedTruck[player] = vehicle
    setElementData(vehicle, "crp_basurero_new:driver", player, false)
    markTruckOwner(vehicle, characterId(player))
    local plate = tostring(getVehiclePlateText(vehicle) or "?")
    setElementData(player, "crp_basurero_new:plate", plate, true)
    setElementData(player, "crp_basurero_new:truck", vehicle, true)
    setElementData(player, ROLE_KEY, roles, true)
    saveShift(player)
    notify(player, "Camión " .. plate .. " listo. Labores: " .. joinLabels(roles) .. ".", "success")
    pushStarted(player, roles)
end)

addEvent("crp_basurero_new:stop", true)
addEventHandler("crp_basurero_new:stop", resourceRoot, function()
    local player = client
    if not isElement(player) or not logged(player) then
        return
    end
    if not nearNpc(player) then
        return
    end
    if #currentRoles(player) == 0 then
        return
    end
    clearShift(player)
    clearPick(player, true)
    clearBagAct(player, true)
    removeElementData(player, ROLE_KEY)
    releaseTruck(player)
    notify(player, "Dejaste las labores.", "info")
    pushStarted(player, false)
end)

addEventHandler("onPedDamage", root, function()
    if isJobNpc(source) then
        cancelEvent()
        if isElement(source) then
            setElementHealth(source, 200)
        end
    end
end)

addEventHandler("onPedWasted", root, function()
    if isJobNpc(source) then
        setTimer(createJobNpc, 50, 1)
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    ensureShiftTable()
    loadShifts()
    createJobNpc()
    createPickupProp()
    restoreOnline(8)
end)

addEvent("crp_basurero_new:clientReady", true)
addEventHandler("crp_basurero_new:clientReady", resourceRoot, function()
    local player = client
    if not isElement(player) then
        return
    end
    clientReady[player] = true
    restorePlayer(player, 1)
end)

addEventHandler("onCharacterLogin", root, function()
    local player = source
    setTimer(function()
        if isElement(player) then
            restorePlayer(player, 1)
        end
    end, 1500, 1)
end)

addEvent("crp_basurero_new:tryPark", true)
addEventHandler("crp_basurero_new:tryPark", resourceRoot, function()
    local player = client
    if not isElement(player) or not logged(player) then
        return
    end
    local vehicle = assignedTruck[player]
    local phase = jobPhase(player)
    local spot = parkSpot(player)
    if not isElement(vehicle) or getPedOccupiedVehicle(player) ~= vehicle or getPedOccupiedVehicleSeat(player) ~= 0 then
        return
    end
    if not truckInSlot(vehicle, spot) then
        if getElementData(player, "crp_basurero_new:parked") then
            removeElementData(player, "crp_basurero_new:parked")
            saveShift(player)
        end
        if truckNearSlot(vehicle, spot) then
            local sx, sy, sz = getElementVelocity(vehicle)
            local speed = ((sx * sx) + (sy * sy) + (sz * sz)) ^ 0.5 * 180
            if speed <= 12 then
                local now = getTickCount()
                if not parkHintAt[player] or now - parkHintAt[player] >= 6000 then
                    parkHintAt[player] = now
                    notify(player, phase ~= "" and "Alinea la van dentro del recuadro." or "Alinea el camión dentro del recuadro.", "info")
                end
            end
        end
        return
    end
    local sx, sy, sz = getElementVelocity(vehicle)
    local speed = ((sx * sx) + (sy * sy) + (sz * sz)) ^ 0.5 * 180
    if speed > 12 then
        return
    end
    local engineOff = getVehicleEngineState(vehicle) ~= true
    local brakeOn = isElementFrozen(vehicle) == true
    if not engineOff or not brakeOn then
        if getElementData(player, "crp_basurero_new:parked") then
            removeElementData(player, "crp_basurero_new:parked")
            saveShift(player)
        end
        local now = getTickCount()
        if parkHintAt[player] and now - parkHintAt[player] < 6000 then
            return
        end
        parkHintAt[player] = now
        if not engineOff and not brakeOn then
            notify(player, "Estás en el recuadro. Apaga el motor (J) y pon el freno de mano (N).", "info")
        elseif not engineOff then
            notify(player, "Estás en el recuadro. Apaga el motor (J).", "info")
        else
            notify(player, "Estás en el recuadro. Pon el freno de mano (N).", "info")
        end
        return
    end
    if getElementData(player, "crp_basurero_new:parked") then
        return
    end
    setElementData(player, "crp_basurero_new:parked", true)
    if phase == "van" then
        setElementData(player, "crp_basurero_new:phase", "sort", true)
    elseif phase == "haul" then
        setElementData(player, "crp_basurero_new:phase", "dump", true)
    end
    saveShift(player)
    if phase == "van" then
        notify(player, "Van estacionada. Ve a la clasificadora y elige Clasificar basuras.", "success")
    elseif phase == "haul" then
        notify(player, "Van estacionada. Baja las bolsas en el punto de entrega.", "success")
    elseif phase == "back" then
        notify(player, "Van estacionada. Bájate para dejarla.", "success")
    elseif phase == "sort" or phase == "load" or phase == "dump" then
        notify(player, "Van estacionada.", "success")
    else
        local doneStop = jobStops()[stopIndex(player)]
        if doneStop and doneStop.kind == "return" then
            notify(player, "Camión estacionado. Bájate para dejarlo.", "success")
        else
            notify(player, "Camión estacionado.", "success")
        end
    end
end)

local function finishRoute(player, vehicle)
    if not isElement(player) or not isElement(vehicle) then
        return
    end
    if (hasRole(player, "reciclador") or hasRole(player, "procesador")) and jobPhase(player) == "" then
        if BasureroRecycle and BasureroRecycle.begin and BasureroRecycle.begin(player, vehicle) then
            return
        end
        if BasureroRecycle and BasureroRecycle.begin then
            return
        end
    end
    if not payRoute(player) then
        notify(player, "No se pudo pagar la ruta. Baja de nuevo.", "warning")
        return
    end
    if not sendTruckHome(vehicle) then
        notify(player, "No se pudo devolver el camión a su sitio.", "warning")
        return
    end
    clearShift(player)
    clearPick(player, true)
    clearBagAct(player, true)
    removeElementData(player, ROLE_KEY)
    releaseTruck(player)
    notify(player, "Dejaste el camión. Terminaste las labores.", "success")
    pushStarted(player, false)
end

addEventHandler("onVehicleExit", root, function(player, seat)
    if seat ~= 0 or not isElement(player) or assignedTruck[player] ~= source then
        return
    end
    local phase = jobPhase(player)
    if phase ~= "" then
        local spot = parkSpot(player)
        local engineOff = getVehicleEngineState(source) ~= true
        local brakeOn = isElementFrozen(source) == true
        local parked = getElementData(player, "crp_basurero_new:parked") == true
        local ready = parked and engineOff and brakeOn and truckInSlot(source, spot)
        if phase == "back" and ready and BasureroRecycle and BasureroRecycle.finish then
            BasureroRecycle.finish(player, source)
            return
        end
        if (phase == "van" or phase == "haul" or phase == "back") and not ready
            and (truckNearSlot(source, spot) or truckInSlot(source, spot)) then
            notify(player, "Parquea la van, apaga el motor y pon el freno de mano antes de bajarte.", "warning")
        end
        return
    end
    local stop = jobStops()[stopIndex(player)]
    if not stop or stop.kind ~= "return" then
        return
    end
    local engineOff = getVehicleEngineState(source) ~= true
    local brakeOn = isElementFrozen(source) == true
    local parked = getElementData(player, "crp_basurero_new:parked") == true
    if not parked or not engineOff or not brakeOn or not truckInSlot(source, stop.park or {}) then
        if truckNearSlot(source, stop.park or {}) or truckInSlot(source, stop.park or {}) then
            notify(player, "Parquea el camión, apaga el motor y pon el freno de mano antes de bajarte.", "warning")
        end
        return
    end
    finishRoute(player, source)
end)

local PICK_MS = 4550
local binToken = 0
local binStepTimer
local animObj
local animRest

local function poseOf(def)
    def = def or {}
    return {
        def.x or 0,
        def.y or 0,
        def.z or 0,
        def.rx or 0,
        def.ry or 0,
        def.rz or 0,
    }
end

local function angleDelta(from, to)
    local d = ((to or 0) - (from or 0)) % 360
    if d > 180 then
        d = d - 360
    end
    return d
end

local function smoothStep(t)
    if t < 0.5 then
        return 2 * t * t
    end
    local u = -2 * t + 2
    return 1 - (u * u) / 2
end

local function applyBinPose(pose)
    if not isElement(animObj) or type(pose) ~= "table" then
        return
    end
    setElementPosition(animObj, pose[1], pose[2], pose[3])
    setElementRotation(animObj, pose[4], pose[5], pose[6])
end

local function tweenBin(token, from, to, ms, done)
    if isTimer(binStepTimer) then
        killTimer(binStepTimer)
    end
    local started = getTickCount()
    ms = math.max(50, tonumber(ms) or 50)
    binStepTimer = setTimer(function()
        if token ~= binToken or not isElement(animObj) then
            if isTimer(binStepTimer) then
                killTimer(binStepTimer)
            end
            return
        end
        local t = math.min(1, (getTickCount() - started) / ms)
        local e = smoothStep(t)
        applyBinPose({
            from[1] + (to[1] - from[1]) * e,
            from[2] + (to[2] - from[2]) * e,
            from[3] + (to[3] - from[3]) * e,
            from[4] + angleDelta(from[4], to[4]) * e,
            from[5] + angleDelta(from[5], to[5]) * e,
            from[6] + angleDelta(from[6], to[6]) * e,
        })
        if t >= 1 then
            if isTimer(binStepTimer) then
                killTimer(binStepTimer)
            end
            applyBinPose(to)
            if done then
                done()
            end
        end
    end, 50, 0)
end

local function yawAxes(rz)
    local rad = math.rad(rz or 0)
    local cz, sz = math.cos(rad), math.sin(rad)
    return cz, sz, -sz, cz
end

local function binMotion(prop)
    prop = prop or {}
    local base = JOB.PickupProp or prop
    local liftSrc = JOB.BinLift or prop
    local tiltSrc = JOB.BinTilt or prop
    local function shift(src)
        local rx, ry, fx, fy = yawAxes(base.rz or 0)
        local dx, dy = (src.x or 0) - (base.x or 0), (src.y or 0) - (base.y or 0)
        local lx, ly = dx * rx + dy * ry, dx * fx + dy * fy
        local tx, ty, tfx, tfy = yawAxes(prop.rz or 0)
        return {
            (prop.x or 0) + tx * lx + tfx * ly,
            (prop.y or 0) + ty * lx + tfy * ly,
            (prop.z or 0) + ((src.z or 0) - (base.z or 0)),
            (prop.rx or 0) + ((src.rx or 0) - (base.rx or 0)),
            (prop.ry or 0) + ((src.ry or 0) - (base.ry or 0)),
            (prop.rz or 0) + ((src.rz or 0) - (base.rz or 0)),
        }
    end
    return poseOf(prop), shift(liftSrc), shift(tiltSrc)
end

local function playBinDump(obj, prop)
    if not isElement(obj) then
        return
    end
    animObj = obj
    binToken = binToken + 1
    local token = binToken
    local rest, lift, tilt = binMotion(prop)
    animRest = rest
    applyBinPose(rest)
    tweenBin(token, rest, lift, 1200, function()
        if token ~= binToken then
            return
        end
        tweenBin(token, lift, tilt, 1400, function()
            if token ~= binToken then
                return
            end
            setTimer(function()
                if token ~= binToken or not isElement(animObj) then
                    return
                end
                tweenBin(token, tilt, rest, 1600)
            end, 350, 1)
        end)
    end)
end

local function settleBin()
    if not isElement(animObj) or type(animRest) ~= "table" then
        return
    end
    binToken = binToken + 1
    local token = binToken
    local x, y, z = getElementPosition(animObj)
    local rx, ry, rz = getElementRotation(animObj)
    tweenBin(token, { x, y, z, rx, ry, rz }, animRest, 800)
end

local function nearBin(player)
    local stop = jobStops()[stopIndex(player)]
    local prop = stop and stop.bin or {}
    if not prop.x or not isElement(player) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    return getDistanceBetweenPoints3D(px, py, pz, prop.x, prop.y, prop.z) <= 4
end

clearPick = function(player, cancelBar)
    local st = picking[player]
    if not st then
        return
    end
    if isTimer(st.timer) then
        killTimer(st.timer)
    end
    if isTimer(st.watch) then
        killTimer(st.watch)
    end
    picking[player] = nil
    if isElement(player) then
        setElementFrozen(player, false)
        stopWorkAnim(player)
    end
    if cancelBar and isElement(player) then
        local res = getResourceFromName("crp_progress")
        if res and getResourceState(res) == "running" and exports.crp_progress and exports.crp_progress.stopProgressForPlayer then
            exports.crp_progress:stopProgressForPlayer(player, true)
        end
    end
    if not next(picking) then
        settleBin()
    end
end

local function finishPick(player)
    local st = picking[player]
    if not st or not isElement(player) then
        picking[player] = nil
        return
    end
    if isTimer(st.timer) then
        killTimer(st.timer)
    end
    if isTimer(st.watch) then
        killTimer(st.watch)
    end
    picking[player] = nil
    if isPedInVehicle(player) or not nearBin(player) or getElementData(player, "crp_basurero_new:parked") ~= true then
        setElementFrozen(player, false)
        stopWorkAnim(player)
        notify(player, "Dejaste de subir la basura.", "warning")
        return
    end
    local index = stopIndex(player)
    local stops = jobStops()
    if index < #stops then
        removeElementData(player, "crp_basurero_new:holding")
        removeElementData(player, "crp_basurero_new:parked")
        setElementData(player, "crp_basurero_new:stop", index + 1, true)
        syncUnload(player)
        saveShift(player)
        if stops[index + 1] and stops[index + 1].kind == "unload" then
            notify(player, "Parquea el camión en la clasificadora.", "success")
        else
            notify(player, "Basura subida. El siguiente contenedor ya está marcado.", "success")
        end
        setElementFrozen(player, false)
        stopWorkAnim(player)
        return
    end
    setElementData(player, "crp_basurero_new:holding", true, true)
    saveShift(player)
    setElementFrozen(player, false)
    stopWorkAnim(player)
    notify(player, "Subiste la basura.", "success")
end

addEvent("crp_basurero_new:pickupBin", true)
addEventHandler("crp_basurero_new:pickupBin", resourceRoot, function(element)
    local player = client
    if not isElement(player) or not logged(player) then
        return
    end
    local index = stopIndex(player)
    local stop = jobStops()[index]
    if element ~= bins[index] or not isElement(element) or getElementData(element, "crp_basurero_new:bin") ~= true then
        return
    end
    if tonumber(getElementData(element, "crp_basurero_new:stop")) ~= index then
        return
    end
    if not hasUniform(player) then
        notify(player, "Necesitas el uniforme de trabajo.", "warning")
        return
    end
    if getElementData(player, "crp_basurero_new:parked") ~= true or not isElement(assignedTruck[player]) then
        notify(player, "Estaciona el camión en el recuadro antes de recoger.", "warning")
        return
    end
    if getElementData(player, "crp_basurero_new:holding") == true then
        notify(player, "Ya tienes la basura.", "info")
        return
    end
    if isPedInVehicle(player) or not nearBin(player) then
        notify(player, "Acércate al contenedor a pie.", "warning")
        return
    end
    if picking[player] or bagAct[player] then
        return
    end
    local prop = stop and stop.bin or {}
    faceToward(player, prop.x, prop.y)
    setElementFrozen(player, true)
    playWorkAnim(player, "liftup", PICK_MS)
    playBinDump(bins[index], stop and stop.bin)
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" and exports.crp_progress and exports.crp_progress.startProgressForPlayer then
        exports.crp_progress:startProgressForPlayer(player, PICK_MS, "Subiendo basura...", {})
    end
    picking[player] = {
        timer = setTimer(finishPick, PICK_MS, 1, player),
        watch = setTimer(function(p)
            if not isElement(p) or not picking[p] then
                return
            end
            if isPedInVehicle(p) or not nearBin(p) or getElementData(p, "crp_basurero_new:parked") ~= true then
                clearPick(p, true)
                if isElement(p) then
                    notify(p, "Dejaste de subir la basura.", "warning")
                end
            end
        end, 400, 0, player),
    }
end)

local function nearPoint(player, x, y, z, dist)
    if not isElement(player) or not x then
        return false
    end
    local px, py, pz = getElementPosition(player)
    return getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= dist
end

local BAG_MS = 2000

local function progressStart(player, ms, label)
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" and exports.crp_progress and exports.crp_progress.startProgressForPlayer then
        exports.crp_progress:startProgressForPlayer(player, ms, label, {})
    end
end

local function progressStop(player, cancelled)
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" and exports.crp_progress and exports.crp_progress.stopProgressForPlayer then
        exports.crp_progress:stopProgressForPlayer(player, cancelled == true)
    end
end

clearBagAct = function(player, cancelBar)
    local st = bagAct[player]
    if not st then
        return
    end
    if isTimer(st.timer) then
        killTimer(st.timer)
    end
    if isTimer(st.watch) then
        killTimer(st.watch)
    end
    bagAct[player] = nil
    if isElement(player) then
        setElementFrozen(player, false)
        if getElementData(player, "crp_basurero_new:carry") == true then
            playCarryAnim(player)
        else
            stopWorkAnim(player)
        end
    end
    if cancelBar and isElement(player) then
        progressStop(player, true)
    end
end

local function finishTake(player)
    local st = bagAct[player]
    if st then
        if isTimer(st.watch) then
            killTimer(st.watch)
        end
        bagAct[player] = nil
    end
    if not isElement(player) then
        return
    end
    setElementFrozen(player, false)
    if not st or isPedInVehicle(player) or getElementData(player, "crp_basurero_new:parked") ~= true then
        stopWorkAnim(player)
        notify(player, "Dejaste de sacar la basura.", "warning")
        return
    end
    local truck = assignedTruck[player]
    if not isElement(truck) then
        stopWorkAnim(player)
        return
    end
    local vx, vy, vz = getElementPosition(truck)
    if not nearPoint(player, vx, vy, vz, 7) then
        stopWorkAnim(player)
        notify(player, "Dejaste de sacar la basura.", "warning")
        return
    end
    local bags = tonumber(getElementData(player, "crp_basurero_new:bags")) or 0
    local total = unloadBags()
    if bags >= total or getElementData(player, "crp_basurero_new:carry") == true then
        stopWorkAnim(player)
        return
    end
    if not createCarry(player) then
        stopWorkAnim(player)
        return
    end
    saveShift(player)
    notify(player, "Llevas la basura. Ponla en la clasificadora. (" .. (bags + 1) .. "/" .. total .. ")", "success")
end

local function finishPlace(player)
    local st = bagAct[player]
    if st then
        if isTimer(st.watch) then
            killTimer(st.watch)
        end
        bagAct[player] = nil
    end
    if not isElement(player) then
        return
    end
    setElementFrozen(player, false)
    if not st or isPedInVehicle(player) or getElementData(player, "crp_basurero_new:carry") ~= true then
        if getElementData(player, "crp_basurero_new:carry") == true then
            playCarryAnim(player)
        else
            stopWorkAnim(player)
        end
        notify(player, "Dejaste de descargar la basura.", "warning")
        return
    end
    if not isElement(sorterObj) then
        playCarryAnim(player)
        return
    end
    local sx, sy, sz = getElementPosition(sorterObj)
    if not nearPoint(player, sx, sy, sz, 4.5) then
        playCarryAnim(player)
        notify(player, "Dejaste de descargar la basura.", "warning")
        return
    end
    destroyCarry(player, false)
    local bags = (tonumber(getElementData(player, "crp_basurero_new:bags")) or 0) + 1
    local total = unloadBags()
    setElementData(player, "crp_basurero_new:bags", bags, true)
    saveShift(player)
    if bags >= total then
        if advanceFromUnload(player) then
            if hasRole(player, "reciclador") or hasRole(player, "procesador") then
                notify(player, "Bajaste las " .. total .. " basuras. Devuelve el camión. Después sale la van de reciclaje.", "success")
            else
                notify(player, "Bajaste las " .. total .. " basuras. Lleva el camión a donde lo sacaste.", "success")
            end
        else
            notify(player, "Bajaste las " .. total .. " basuras en la clasificadora.", "success")
            payRoute(player)
        end
    else
        notify(player, "Basura puesta. Te faltan " .. (total - bags) .. ".", "success")
    end
end

local function beginBagAct(player, kind, ms, label, anim, watchFn, doneFn)
    if bagAct[player] or picking[player] then
        return false
    end
    setElementFrozen(player, true)
    playWorkAnim(player, anim, ms)
    progressStart(player, ms, label)
    bagAct[player] = {
        kind = kind,
        timer = setTimer(doneFn, ms, 1, player),
        watch = setTimer(function(p)
            if not isElement(p) or not bagAct[p] then
                return
            end
            if watchFn(p) then
                return
            end
            clearBagAct(p, true)
            if isElement(p) then
                notify(p, kind == "take" and "Dejaste de sacar la basura." or "Dejaste de descargar la basura.", "warning")
            end
        end, 400, 0, player),
    }
    return true
end

addEvent("crp_basurero_new:takeBag", true)
addEventHandler("crp_basurero_new:takeBag", resourceRoot, function(element)
    local player = client
    if not isElement(player) or not logged(player) then
        return
    end
    if jobPhase(player) ~= "" then
        return
    end
    local stop = jobStops()[stopIndex(player)]
    if not stop or stop.kind ~= "unload" then
        return
    end
    if element ~= assignedTruck[player] or not isElement(element) then
        return
    end
    if not hasUniform(player) then
        notify(player, "Necesitas el uniforme de trabajo.", "warning")
        return
    end
    if getElementData(player, "crp_basurero_new:parked") ~= true or isPedInVehicle(player) then
        notify(player, "Parquea el camión y bájate para sacar la basura.", "warning")
        return
    end
    if getElementData(player, "crp_basurero_new:carry") == true then
        notify(player, "Ya llevas una basura. Ponla en la clasificadora.", "info")
        return
    end
    if bagAct[player] or picking[player] then
        return
    end
    local bags = tonumber(getElementData(player, "crp_basurero_new:bags")) or 0
    local total = unloadBags()
    if bags >= total then
        notify(player, "Ya bajaste las " .. total .. " basuras.", "info")
        return
    end
    local vx, vy, vz = getElementPosition(element)
    if not nearPoint(player, vx, vy, vz, 7) then
        notify(player, "Acércate al camión.", "warning")
        return
    end
    faceToward(player, vx, vy)
    beginBagAct(player, "take", BAG_MS, "Sacando basura...", "liftup", function(p)
        local truck = assignedTruck[p]
        if not isElement(truck) or isPedInVehicle(p) or getElementData(p, "crp_basurero_new:parked") ~= true then
            return false
        end
        local x, y, z = getElementPosition(truck)
        return nearPoint(p, x, y, z, 7)
    end, finishTake)
end)

addEvent("crp_basurero_new:placeBag", true)
addEventHandler("crp_basurero_new:placeBag", resourceRoot, function(element)
    local player = client
    if not isElement(player) or not logged(player) or jobPhase(player) ~= "" then
        return
    end
    if element ~= sorterObj or not isElement(sorterObj) or getElementData(sorterObj, "crp_basurero_new:sorter") ~= true then
        return
    end
    if getElementData(player, "crp_basurero_new:carry") ~= true then
        notify(player, "Saca una basura del camión.", "warning")
        return
    end
    if bagAct[player] or picking[player] then
        return
    end
    local sx, sy, sz = getElementPosition(sorterObj)
    if not nearPoint(player, sx, sy, sz, 4.5) or isPedInVehicle(player) then
        notify(player, "Acércate a la clasificadora.", "warning")
        return
    end
    faceToward(player, sx, sy)
    beginBagAct(player, "place", BAG_MS, "Descargando basura...", "putdwn", function(p)
        if not isElement(sorterObj) or isPedInVehicle(p) or getElementData(p, "crp_basurero_new:carry") ~= true then
            return false
        end
        local x, y, z = getElementPosition(sorterObj)
        return nearPoint(p, x, y, z, 4.5)
    end, finishPlace)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for player in pairs(picking) do
        clearPick(player, true)
    end
    for player in pairs(bagAct) do
        clearBagAct(player, true)
    end
    for _, player in ipairs(getElementsByType("player")) do
        saveShift(player)
    end
    binToken = binToken + 1
    if isTimer(binStepTimer) then
        killTimer(binStepTimer)
    end
    if isElement(jobNpc) then
        destroyElement(jobNpc)
    end
    clearBins()
    jobNpc = nil
end)

addEventHandler("onPlayerQuit", root, function()
    clientReady[source] = nil
    clearPick(source, false)
    clearBagAct(source, false)
    saveShift(source)
    destroyCarry(source, true)
    rejectAt[source] = nil
    detachPlayer(source)
end)

BasureroJob = {
    notify = notify,
    logged = logged,
    hasUniform = hasUniform,
    hasRole = hasRole,
    characterId = characterId,
    factionOwner = factionOwner,
    truckBusy = truckBusy,
    markTruckOwner = markTruckOwner,
    sendTruckHome = sendTruckHome,
    saveShift = saveShift,
    nearPoint = nearPoint,
    faceToward = faceToward,
    createCarry = createCarry,
    destroyCarry = destroyCarry,
    beginBagAct = beginBagAct,
    endBag = function(player)
        local st = bagAct[player]
        if st then
            if isTimer(st.watch) then
                killTimer(st.watch)
            end
            bagAct[player] = nil
        end
        if isElement(player) then
            setElementFrozen(player, false)
        end
    end,
    payRoute = payRoute,
    clearShift = clearShift,
    clearPick = clearPick,
    clearBagAct = clearBagAct,
    pushStarted = pushStarted,
    releaseTruck = releaseTruck,
    assigned = assignedTruck,
    sorter = function()
        return sorterObj
    end,
    JOB = JOB,
    FACTION_OWNER = FACTION_OWNER,
    ROLE_KEY = ROLE_KEY,
}

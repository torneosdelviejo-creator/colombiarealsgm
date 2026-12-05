local C = ComunitariasConfig
local SAVE = "comunitaria.dat"
local DROP_FILE = "litter_drop.dat"
local serving = {}
local binObject
local stopDump
local litterDrop = -0.75

local function notify(player, msg)
    if isElement(player) then
        outputChatBox("#FF2A2A[COMUNITARIAS] #FFFFFF" .. msg, player, 255, 255, 255, true)
    end
end

local function userId(player)
    if not isElement(player) or not exports.players or not exports.players.getUserID then
        return nil
    end
    return tonumber(exports.players:getUserID(player))
end

local function loadSave()
    local map = {}
    if not fileExists(SAVE) then
        return map
    end
    local fh = fileOpen(SAVE, true)
    if not fh then
        return map
    end
    local raw = fileRead(fh, fileGetSize(fh)) or ""
    fileClose(fh)
    for line in string.gmatch(raw, "[^\n]+") do
        local uid, left, total = line:match("^(%d+)|(%d+)|(%d+)$")
        if uid then
            map[tonumber(uid)] = { left = tonumber(left) or 0, total = tonumber(total) or 0 }
        end
    end
    return map
end

local function writeSave(map)
    if fileExists(SAVE) then
        fileDelete(SAVE)
    end
    local fh = fileCreate(SAVE)
    if not fh then
        return
    end
    for uid, row in pairs(map) do
        if row.left and row.left > 0 then
            fileWrite(fh, tostring(uid) .. "|" .. tostring(row.left) .. "|" .. tostring(row.total) .. "\n")
        end
    end
    fileClose(fh)
end

local function persist(player)
    local uid = userId(player)
    local state = serving[player]
    if not uid or not state then
        return
    end
    local map = loadSave()
    map[uid] = { left = state.left, total = state.total }
    writeSave(map)
end

local function forget(player)
    local uid = userId(player)
    if not uid then
        return
    end
    local map = loadSave()
    map[uid] = nil
    writeSave(map)
end

local function sync(player)
    local state = serving[player]
    if not state then
        triggerClientEvent(player, "comunitaria:sync", resourceRoot, nil)
        return
    end
    triggerClientEvent(player, "comunitaria:sync", resourceRoot, {
        left = state.left,
        total = state.total,
        active = state.active,
        picking = state.picking,
        holding = state.holding and true or false,
        dumping = state.dumping and true or false,
    })
end

local function killAnimTimers(state)
    if not state or not state.animTimers then
        return
    end
    for i = 1, #state.animTimers do
        if isTimer(state.animTimers[i]) then
            killTimer(state.animTimers[i])
        end
    end
    state.animTimers = nil
end

local function stopPick(player, silent)
    local state = serving[player]
    if not state or not state.pickTimer then
        return
    end
    if isTimer(state.pickTimer) then
        killTimer(state.pickTimer)
    end
    state.pickTimer = nil
    state.picking = nil
    state.watch = nil
    if isTimer(state.watchTimer) then
        killTimer(state.watchTimer)
    end
    state.watchTimer = nil
    killAnimTimers(state)
    if isElement(player) then
        setPedAnimation(player, false)
    end
    if not silent then
        sync(player)
    end
end

local function faceBag(player, idx, moveCloser)
    local spot = C.spots[idx]
    if not spot or not isElement(player) then
        return
    end
    local px, py, pz = getElementPosition(player)
    if moveCloser then
        local dx, dy = spot[1] - px, spot[2] - py
        local len = math.sqrt(dx * dx + dy * dy)
        if len > 0.95 then
            local nx, ny = dx / len, dy / len
            px = spot[1] - nx * 0.85
            py = spot[2] - ny * 0.85
            setElementPosition(player, px, py, pz)
        end
    end
    local rot = -math.deg(math.atan2(spot[1] - px, spot[2] - py))
    if rot < 0 then
        rot = rot + 360
    end
    setPedRotation(player, rot)
    setElementRotation(player, 0, 0, rot)
end

local function startPickAnim(player, idx)
    local state = serving[player]
    if not state or not isElement(player) then
        return
    end
    faceBag(player, idx, true)
    setPedAnimation(player, "BOMBER", "BOM_Plant", 800, false, false, false, true)
    state.animTimers = {
        setTimer(function(p, bag)
            local st = serving[p]
            if isElement(p) and st and st.picking == bag then
                setPedAnimation(p, "BOMBER", "BOM_Plant_Loop", -1, true, false, false, false)
            end
        end, 700, 1, player, idx),
    }
end

local function standUpFromBag(player)
    if not isElement(player) then
        return
    end
    setPedAnimation(player, "CAMERA", "camcrch_to_camstnd", 500, false, false, false, false)
    setTimer(function(p)
        if isElement(p) then
            setPedAnimation(p, false)
        end
    end, 520, 1, player)
end

local function destroyListed(list)
    if not list then
        return
    end
    for i = 1, #list do
        if isElement(list[i]) then
            destroyElement(list[i])
        end
        list[i] = nil
    end
end

local function destroyGroundBags(state)
    if not state or not state.objects then
        return
    end
    for idx, obj in pairs(state.objects) do
        if isElement(obj) then
            destroyElement(obj)
        end
        state.objects[idx] = nil
    end
end

local function destroyHandBag(state)
    if state and isElement(state.hand) then
        destroyElement(state.hand)
    end
    if state then
        state.hand = nil
        state.holding = nil
    end
end

local function destroyServiceObjects(state)
    destroyGroundBags(state)
    destroyListed(state and state.carried)
    destroyHandBag(state)
    if state then
        state.carried = nil
    end
end

local function giveHandBag(player, state)
    destroyHandBag(state)
    if not isElement(player) or not state then
        return
    end
    local x, y, z = getElementPosition(player)
    local obj = createObject(tonumber(C.model) or 1265, x, y, z)
    if not obj then
        return
    end
    setObjectScale(obj, 0.9)
    setElementCollisionsEnabled(obj, false)
    setElementDoubleSided(obj, true)
    setElementInterior(obj, getElementInterior(player))
    setElementDimension(obj, getElementDimension(player))
    setElementData(obj, "comunitariaHand", 1, true)
    setElementData(obj, "comunitariaCarryPed", player, true)
    state.hand = obj
    state.holding = true
end

local function spawnGroundBag(state, idx)
    local spot = C.spots[idx]
    if not spot then
        return
    end
    state.objects = state.objects or {}
    if isElement(state.objects[idx]) then
        return
    end
    local litter = C.litter or { 2821, 2856, 2861, 2866, 2867 }
    local model = litter[math.random(1, #litter)] or 2821
    local obj = createObject(model, spot[1], spot[2], spot[3], 0, 0, math.random(0, 359))
    if not obj then
        return
    end
    setElementInterior(obj, 0)
    setElementDimension(obj, 0)
    setElementCollisionsEnabled(obj, false)
    setElementDoubleSided(obj, true)
    setElementData(obj, "comunitariaIdx", idx, true)
    setElementData(obj, "comunitariaSpotZ", spot[3], true)
    if isElement(state.owner) then
        setElementData(obj, "comunitariaOwner", state.owner, true)
    end
    setElementData(obj, "crp_target:profile", "bolsa_comunitaria", true)
    state.objects[idx] = obj
end

local function ensureGroundBags(state)
    if not state then
        return
    end
    state.objects = state.objects or {}
    local alive = {}
    for i = 1, #state.active do
        local idx = state.active[i]
        if idx ~= state.picking then
            alive[idx] = true
            spawnGroundBag(state, idx)
        end
    end
    for idx, obj in pairs(state.objects) do
        if not alive[idx] then
            if isElement(obj) then
                destroyElement(obj)
            end
            state.objects[idx] = nil
        end
    end
end

local function fillSpots(state)
    local want = math.min(tonumber(C.visibleBags) or 3, state.left)
    local used = {}
    for i = 1, #state.active do
        used[state.active[i]] = true
    end
    local guard = 0
    while #state.active < want and guard < 40 do
        guard = guard + 1
        local idx = math.random(1, #C.spots)
        if not used[idx] then
            used[idx] = true
            state.active[#state.active + 1] = idx
        end
        if guard > 30 and #state.active < want then
            for i = 1, #C.spots do
                if not used[i] and #state.active < want then
                    used[i] = true
                    state.active[#state.active + 1] = i
                end
            end
            break
        end
    end
end

local function placeInZone(player)
    if not isElement(player) then
        return
    end
    if getPedOccupiedVehicle(player) then
        removePedFromVehicle(player)
    end
    local s = C.spawn
    setElementInterior(player, 0)
    setElementDimension(player, 0)
    setElementPosition(player, s[1], s[2], s[3])
    setElementRotation(player, 0, 0, s[4] or 0)
    setElementHealth(player, 100)
end

local function finish(player)
    local state = serving[player]
    if not state then
        return
    end
    local hadJail = (tonumber(getElementData(player, "tjail")) or 0) > 0
    stopDump(player, true)
    stopPick(player, true)
    destroyServiceObjects(state)
    serving[player] = nil
    forget(player)
    removeElementData(player, "comunitaria")
    removeElementData(player, "comunitariaBolsas")
    removeElementData(player, "comunitariaTotal")
    sync(player)
    notify(player, "Terminaste las bolsas. Quedas libre.")
    if hadJail then
        triggerEvent("onJailFinalizar", player, player)
        return
    end
    local spot = C.release or C.spawn
    setElementInterior(player, 0)
    setElementDimension(player, 0)
    setElementPosition(player, spot[1], spot[2], spot[3])
    setElementRotation(player, 0, 0, spot[4] or 0)
end

function clearService(player)
    if not isElement(player) then
        return false
    end
    local state = serving[player]
    stopDump(player, true)
    stopPick(player, true)
    destroyServiceObjects(state)
    serving[player] = nil
    forget(player)
    removeElementData(player, "comunitaria")
    removeElementData(player, "comunitariaBolsas")
    removeElementData(player, "comunitariaTotal")
    if triggerClientEvent then
        triggerClientEvent(player, "comunitaria:sync", resourceRoot, nil)
    end
    return true
end

function isServing(player)
    return serving[player] ~= nil
end

local function begin(player, left, total)
    left = math.floor(tonumber(left) or 0)
    total = math.floor(tonumber(total) or left)
    if left < 1 or not isElement(player) then
        return false
    end
    stopPick(player, true)
    serving[player] = {
        owner = player,
        left = left,
        total = total,
        active = {},
    }
    fillSpots(serving[player])
    ensureGroundBags(serving[player])
    setElementData(player, "comunitaria", 1, true)
    setElementData(player, "comunitariaBolsas", left, true)
    setElementData(player, "comunitariaTotal", total, true)
    placeInZone(player)
    persist(player)
    sync(player)
    return true
end

function startFromJail(player, minutes)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if (tonumber(getElementData(player, "ajail")) or 0) > 0 then
        return false
    end
    if serving[player] then
        placeInZone(player)
        sync(player)
        return true
    end
    minutes = math.floor(tonumber(minutes) or 0)
    local uid = userId(player)
    local saved = uid and loadSave()[uid]
    local left, total
    if saved and (tonumber(saved.left) or 0) > 0 then
        left = math.floor(saved.left)
        total = math.floor(tonumber(saved.total) or left)
        if total < left then
            total = left
        end
    else
        left = Comunitarias_bagsForMinutes(minutes)
        total = left
    end
    if left < 1 then
        return false
    end
    pcall(function()
        exports["carcel-celdas-la-modelo"]:releasePlayerCell(player)
    end)
    if not begin(player, left, total) then
        return false
    end
    notify(player, "Condena de " .. tostring(minutes) .. " min: " .. left .. " bolsas. Recoges en 5 segundos y la tiras al contenedor en 3. Si no lo haces, no avanza.")
    return true
end

local function completeBag(player, idx)
    local state = serving[player]
    if not state or state.picking ~= idx then
        return
    end
    stopPick(player, true)
    standUpFromBag(player)
    for i = #state.active, 1, -1 do
        if state.active[i] == idx then
            table.remove(state.active, i)
            break
        end
    end
    fillSpots(state)
    ensureGroundBags(state)
    giveHandBag(player, state)
    persist(player)
    sync(player)
    notify(player, "Bolsa en la mano. Tírala en el contenedor.")
end

local function playerNearBin(player)
    local bin = C.bin
    if not bin or not isElement(player) then
        return false
    end
    local x, y, z = getElementPosition(player)
    return getDistanceBetweenPoints3D(x, y, z, bin.x, bin.y, bin.z) <= (tonumber(bin.radius) or 2.4)
end

local function faceBin(player)
    local bin = C.bin
    if not bin or not isElement(player) then
        return
    end
    local px, py = getElementPosition(player)
    local rot = -math.deg(math.atan2(bin.x - px, bin.y - py))
    if rot < 0 then
        rot = rot + 360
    end
    setPedRotation(player, rot)
    setElementRotation(player, 0, 0, rot)
end

stopDump = function(player, silent)
    local state = serving[player]
    if not state or not state.dumping then
        return
    end
    if isTimer(state.dumpTimer) then
        killTimer(state.dumpTimer)
    end
    state.dumpTimer = nil
    if isTimer(state.dumpWatch) then
        killTimer(state.dumpWatch)
    end
    state.dumpWatch = nil
    state.dumping = nil
    killAnimTimers(state)
    if isElement(player) then
        setPedAnimation(player, false)
    end
    if not silent then
        sync(player)
    end
end

local function completeDump(player)
    local state = serving[player]
    if not state or not state.dumping or not state.holding then
        return
    end
    stopDump(player, true)
    destroyHandBag(state)
    state.left = math.max(0, (tonumber(state.left) or 1) - 1)
    setElementData(player, "comunitariaBolsas", state.left, true)
    if state.left <= 0 then
        finish(player)
        return
    end
    fillSpots(state)
    ensureGroundBags(state)
    persist(player)
    sync(player)
    notify(player, "Bolsa tirada. Quedan " .. state.left .. "/" .. state.total .. ".")
end

local function playerNearSpot(player, idx)
    local spot = C.spots[idx]
    if not spot or not isElement(player) then
        return false
    end
    local x, y, z = getElementPosition(player)
    return getDistanceBetweenPoints3D(x, y, z, spot[1], spot[2], spot[3]) <= ((tonumber(C.pickupDistance) or 2.6) + 0.8)
end

addEvent("comunitaria:seat", true)
addEventHandler("comunitaria:seat", resourceRoot, function(obj, z)
    if not client or not isElement(obj) or getElementType(obj) ~= "object" then
        return
    end
    if getElementData(obj, "crp_target:profile") ~= "bolsa_comunitaria" then
        return
    end
    if getElementData(obj, "comunitariaSeated") == 1 then
        return
    end
    z = tonumber(z)
    if not z then
        return
    end
    local x, y, oz = getElementPosition(obj)
    if math.abs(z - oz) > 4 then
        return
    end
    setElementData(obj, "comunitariaBaseZ", z, false)
    setElementPosition(obj, x, y, z + litterDrop)
    setElementData(obj, "comunitariaSeated", 1, true)
end)

local function loadLitterDrop()
    if not fileExists(DROP_FILE) then
        return
    end
    local fh = fileOpen(DROP_FILE, true)
    if not fh then
        return
    end
    local raw = fileRead(fh, fileGetSize(fh)) or ""
    fileClose(fh)
    litterDrop = tonumber(raw) or 0
end

local function saveLitterDrop()
    if fileExists(DROP_FILE) then
        fileDelete(DROP_FILE)
    end
    local fh = fileCreate(DROP_FILE)
    if not fh then
        return
    end
    fileWrite(fh, string.format("%.3f", litterDrop))
    fileClose(fh)
end

local function placeLitter(obj)
    if not isElement(obj) then
        return
    end
    local base = tonumber(getElementData(obj, "comunitariaBaseZ"))
    if not base then
        local _, _, z = getElementPosition(obj)
        base = z - litterDrop
        setElementData(obj, "comunitariaBaseZ", base, false)
    end
    local x, y = getElementPosition(obj)
    setElementPosition(obj, x, y, base + litterDrop)
end

local function applyLitterDrop()
    for _, state in pairs(serving) do
        for _, obj in pairs(state.objects or {}) do
            placeLitter(obj)
        end
    end
end

local function setLitterDrop(player, nextDrop)
    nextDrop = math.max(-1.5, math.min(0.8, tonumber(nextDrop) or 0))
    litterDrop = nextDrop
    saveLitterDrop()
    applyLitterDrop()
    if isElement(player) then
        triggerClientEvent(player, "comunitaria:altura", resourceRoot, litterDrop)
        notify(player, string.format("Basura a %+.0f cm. Quedó guardado.", litterDrop * 100))
    end
end

addEvent("comunitaria:altura:set", true)
addEventHandler("comunitaria:altura:set", resourceRoot, function(delta)
    if not client or not hasObjectPermissionTo(client, "command.modchat", false) then
        return
    end
    delta = tonumber(delta) or 0
    if math.abs(delta) > 0.25 then
        return
    end
    setLitterDrop(client, litterDrop + delta)
end)

addCommandHandler("basuraaltura", function(player)
    if not hasObjectPermissionTo(player, "command.modchat", false) then
        notify(player, "No puedes ajustar la altura de la basura.")
        return
    end
    triggerClientEvent(player, "comunitaria:altura", resourceRoot, litterDrop)
end)

addEvent("comunitaria:start", true)
addEventHandler("comunitaria:start", resourceRoot, function(idx)
    local player = client
    idx = tonumber(idx)
    local state = player and serving[player]
    if not state or not idx then
        return
    end
    if state.picking then
        notify(player, "Ya estás recogiendo una bolsa.")
        return
    end
    if state.holding or state.dumping then
        notify(player, "Primero tira la bolsa en el contenedor.")
        return
    end
    local owns = false
    for i = 1, #state.active do
        if state.active[i] == idx then
            owns = true
            break
        end
    end
    if not owns then
        notify(player, "Esa basura no es tuya. Sigue la línea roja.")
        return
    end
    if not playerNearSpot(player, idx) then
        notify(player, "Acércate más a la basura.")
        return
    end
    local x, y = getElementPosition(player)
    if not Comunitarias_inZone(x, y) then
        placeInZone(player)
        notify(player, "Saliste de la zona. Vuelve a la basura marcada.")
        return
    end
    state.picking = idx
    ensureGroundBags(state)
    startPickAnim(player, idx)
    sync(player)
    state.watchTimer = setTimer(function(p, bag)
        local st = serving[p]
        if not st or st.picking ~= bag or not isElement(p) then
            return
        end
        if not playerNearSpot(p, bag) then
            stopPick(p)
            ensureGroundBags(st)
            notify(p, "Te alejaste. La bolsa no cuenta.")
            sync(p)
            return
        end
        faceBag(p, bag, false)
    end, 400, 0, player, idx)
    state.pickTimer = setTimer(completeBag, tonumber(C.pickMs) or 17000, 1, player, idx)
end)

addEvent("comunitaria:cancel", true)
addEventHandler("comunitaria:cancel", resourceRoot, function()
    local player = client
    local st = player and serving[player]
    if not st or not st.picking then
        return
    end
    stopPick(player)
    if st then
        ensureGroundBags(st)
    end
    notify(player, "Te alejaste. La bolsa no cuenta.")
    sync(player)
end)

addEvent("comunitaria:tirar", true)
addEventHandler("comunitaria:tirar", resourceRoot, function()
    local player = client
    local state = player and serving[player]
    if not state or not state.holding or state.dumping or state.picking then
        if isElement(player) then
            notify(player, "No tienes una bolsa en la mano.")
        end
        return
    end
    if not playerNearBin(player) then
        notify(player, "Acércate al contenedor.")
        return
    end
    state.dumping = true
    faceBin(player)
    setPedAnimation(player, "CARRY", "putdwn", tonumber(C.dumpMs) or 3000, false, false, false, false)
    sync(player)
    state.dumpWatch = setTimer(function(p)
        local st = serving[p]
        if not st or not st.dumping or not isElement(p) then
            return
        end
        if not playerNearBin(p) then
            stopDump(p)
            notify(p, "Te alejaste del contenedor. La bolsa sigue en tu mano.")
            sync(p)
            return
        end
        faceBin(p)
    end, 400, 0, player)
    state.dumpTimer = setTimer(completeDump, tonumber(C.dumpMs) or 3000, 1, player)
end)

addEvent("comunitaria:cancelDump", true)
addEventHandler("comunitaria:cancelDump", resourceRoot, function()
    local player = client
    local st = player and serving[player]
    if not st or not st.dumping then
        return
    end
    stopDump(player)
    notify(player, "Dejaste de tirarla. La bolsa sigue en tu mano.")
    sync(player)
end)

local function ensureBin()
    local bin = C.bin
    if not bin then
        return
    end
    if isElement(binObject) then
        return
    end
    for _, obj in ipairs(getElementsByType("object")) do
        if getElementModel(obj) == (tonumber(bin.model) or 1344) then
            local x, y, z = getElementPosition(obj)
            if getDistanceBetweenPoints3D(x, y, z, bin.x, bin.y, bin.z) < 1.2 then
                setElementData(obj, "crp_target:profile", "contenedor_comunitario", true)
                binObject = obj
                return
            end
        end
    end
    local obj = createObject(tonumber(bin.model) or 1344, bin.x, bin.y, bin.z)
    if not obj then
        return
    end
    setElementAlpha(obj, 0)
    setElementCollisionsEnabled(obj, true)
    setElementData(obj, "crp_target:profile", "contenedor_comunitario", true)
    binObject = obj
end

local function recordSancion(staff, target, minutes, motivo)
    local uid = userId(target)
    if not uid then
        return
    end
    local res = getResourceFromName("sanciones_Reals")
    if not res or getResourceState(res) ~= "running" or not exports.sanciones_Reals or not exports.sanciones_Reals.createSancion then
        return
    end
    local staffID = -1
    local staffName = "Staff"
    if isElement(staff) then
        staffID = tonumber(exports.players:getUserID(staff)) or -1
        staffName = getPlayerName(staff):gsub("_", " ")
    end
    pcall(function()
        exports.sanciones_Reals:createSancion({
            userID = uid,
            staffID = staffID,
            staffResponsable = staffName,
            regla = motivo,
            tiempo = minutes,
            estado = "evidencias_pendientes",
            origen = "juego",
            notas = "comunitarias",
        })
    end)
end

local function assignService(staff, target, minutes, motivo)
    if not isElement(target) then
        return false
    end
    if serving[target] then
        notify(staff, "Ese jugador ya está recogiendo bolsas.")
        return false
    end
    if (tonumber(getElementData(target, "tjail")) or 0) > 0 or (tonumber(getElementData(target, "ajail")) or 0) > 0 then
        notify(staff, "Ese jugador está en jail. El jail de la web y del juego no se toca.")
        return false
    end
    minutes = math.floor(tonumber(minutes) or 0)
    if minutes < 1 or motivo == "" then
        notify(staff, "Sintaxis: /comunitarias [jugador] [minutos] [razón]")
        return false
    end
    local bags = Comunitarias_bagsForMinutes(minutes)
    if not begin(target, bags, bags) then
        return false
    end
    recordSancion(staff, target, minutes, motivo)
    notify(target, "Condena de " .. minutes .. " min: " .. bags .. " bolsas. Cada una son 5 segundos. Si no recoges, no avanza.")
    notify(staff, getPlayerName(target):gsub("_", " ") .. " va a comunitarias: " .. minutes .. " min, " .. bags .. " bolsas.")
    return true
end

addCommandHandler("comunitarias", function(player, _, who, minutes, ...)
    if not hasObjectPermissionTo(player, "command.modchat", false) then
        notify(player, "No puedes asignar comunitarias.")
        return
    end
    local motivo = table.concat({ ... }, " ")
    if not who or who == "" or not tonumber(minutes) or motivo == "" then
        notify(player, "Sintaxis: /comunitarias [jugador] [minutos] [razón]")
        return
    end
    local other = exports.players and exports.players:getFromName(player, who)
    if not other then
        notify(player, "Jugador no encontrado.")
        return
    end
    assignService(player, other, minutes, motivo)
end)

setTimer(function()
    for player, state in pairs(serving) do
        if not isElement(player) then
            serving[player] = nil
        else
            if (tonumber(getElementData(player, "ajail")) or 0) > 0 then
                if state.picking then
                    stopPick(player, true)
                    sync(player)
                end
            else
            local x, y, z = getElementPosition(player)
            if getElementInterior(player) ~= 0 or getElementDimension(player) ~= 0 or not Comunitarias_inZone(x, y) or math.abs(z - 14.05) > 12 then
                if state.picking then
                    stopPick(player, true)
                    ensureGroundBags(state)
                    notify(player, "Saliste de la zona. La bolsa no cuenta.")
                end
                placeInZone(player)
                sync(player)
            end
            end
        end
    end
end, 2000, 0)

addEventHandler("onPlayerWasted", root, function()
    if serving[source] then
        stopPick(source, true)
        ensureGroundBags(serving[source])
        setTimer(function(p)
            if isElement(p) and serving[p] and (tonumber(getElementData(p, "ajail")) or 0) < 1 then
                placeInZone(p)
                sync(p)
            end
        end, 1500, 1, source)
    end
end)

addEventHandler("onPlayerQuit", root, function()
        if serving[source] then
        persist(source)
        stopPick(source, true)
        destroyServiceObjects(serving[source])
        serving[source] = nil
    end
end)

addEventHandler("onCharacterLogin", root, function()
    local player = source
    setTimer(function(p)
        if not isElement(p) or serving[p] then
            return
        end
        local uid = userId(p)
        if not uid then
            return
        end
        if (tonumber(getElementData(p, "ajail")) or 0) > 0 then
            return
        end
        local tj = tonumber(getElementData(p, "tjail")) or 0
        if tj > 0 then
            startFromJail(p, tj)
            return
        end
        local row = loadSave()[uid]
        if not row or row.left < 1 then
            return
        end
        begin(p, row.left, row.total)
        notify(p, "Sigues en comunitarias. Te quedan " .. row.left .. " bolsas.")
    end, 2500, 1, player)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    loadLitterDrop()
    ensureBin()
    for _, player in ipairs(getElementsByType("player")) do
        if (tonumber(getElementData(player, "ajail")) or 0) < 1 then
            local tj = tonumber(getElementData(player, "tjail")) or 0
            if tj > 0 then
                startFromJail(player, tj)
            else
                local uid = userId(player)
                local row = uid and loadSave()[uid]
                if row and row.left > 0 then
                    begin(player, row.left, row.total)
                end
            end
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for player, state in pairs(serving) do
        if isElement(player) then
            persist(player)
            removeElementData(player, "comunitaria")
            removeElementData(player, "comunitariaBolsas")
            removeElementData(player, "comunitariaTotal")
        end
        stopPick(player, true)
        serving[player] = state
    end
end)

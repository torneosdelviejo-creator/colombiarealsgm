--[[ Conocer: solicitud mutua. Si aceptan, ambos recuerdan el nombre del otro. ]]

local PROMPT_MS = 20000
local MAX_DIST = 5
local HANDSHAKE_MS = 3200
local pending = {}
local knownCache = {}
local handshakeBusy = {}

local function charIdOf(player)
    if not isElement(player) then
        return nil
    end
    return tonumber(getElementData(player, "characterID")) or tonumber(exports.players:getCharacterID(player))
end

local function pairIds(a, b)
    a, b = tonumber(a), tonumber(b)
    if not a or not b or a == b then
        return nil
    end
    if a > b then
        a, b = b, a
    end
    return a, b
end

local function notify(player, kind, title, message, extra)
    if not isElement(player) then
        return
    end
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" and exports.crp_notify then
        if kind == "success" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(player, title, message, extra)
            return
        end
        if kind == "error" and exports.crp_notify.AddError then
            exports.crp_notify:AddError(player, title, message, extra)
            return
        end
        if exports.crp_notify.AddDefault then
            exports.crp_notify:AddDefault(player, kind or "info", title, message, extra)
            return
        end
    end
    outputChatBox(title .. ": " .. tostring(message):gsub("\n", " "), player, 255, 255, 255)
end

local function sqlQuery(sql)
    local ok, result = pcall(function()
        return exports.sql:query_assoc(sql)
    end)
    if ok then
        return result
    end
    return nil
end

local function sqlExec(sql)
    return pcall(function()
        return exports.sql:query_free(sql)
    end)
end

local function ensureTable()
    sqlExec([[CREATE TABLE IF NOT EXISTS character_acquaintances (
        charA INT NOT NULL,
        charB INT NOT NULL,
        PRIMARY KEY (charA, charB),
        KEY idx_acquaintance_b (charB)
    )]])
end

local function rememberLocal(id, other)
    id, other = tonumber(id), tonumber(other)
    if not id or not other then
        return
    end
    knownCache[id] = knownCache[id] or {}
    knownCache[id][other] = true
end

local function loadKnown(player)
    local id = charIdOf(player)
    if not id or not isElement(player) then
        return
    end
    local set = {}
    local rowsA = sqlQuery("SELECT charB AS otherId FROM character_acquaintances WHERE charA = " .. id) or {}
    local rowsB = sqlQuery("SELECT charA AS otherId FROM character_acquaintances WHERE charB = " .. id) or {}
    for _, row in ipairs(rowsA) do
        local other = tonumber(row.otherId or row.charB)
        if other then
            set[other] = true
            rememberLocal(id, other)
        end
    end
    for _, row in ipairs(rowsB) do
        local other = tonumber(row.otherId or row.charA)
        if other then
            set[other] = true
            rememberLocal(id, other)
        end
    end
    knownCache[id] = set
end

local function pushKnown(player)
    local id = charIdOf(player)
    if not isElement(player) or not id then
        return
    end
    if not knownCache[id] then
        loadKnown(player)
    end
    triggerClientEvent(player, "crp_target:knownList", player, knownCache[id] or {})
end

local function genderOf(player)
    local g = tonumber(getElementData(player, "genero"))
    if g == 1 or g == 2 then
        return g
    end
    local id = charIdOf(player)
    if not id then
        return 1
    end
    local ok, row = pcall(function()
        return exports.sql:query_assoc_single("SELECT genero FROM characters WHERE characterID = " .. id)
    end)
    g = (ok and row and tonumber(row.genero)) or 1
    if g ~= 2 then
        g = 1
    end
    setElementData(player, "genero", g, false)
    return g
end

local function codeOf(player)
    local code = tostring(getElementData(player, "idUnico") or ""):upper()
    if code:match("^[A-Z][A-Z][A-Z]$") then
        return "[#" .. code .. "]"
    end
    return nil
end

local function promptText(fromPlayer)
    local fromG = genderOf(fromPlayer)
    local code = codeOf(fromPlayer) or "alguien"
    if fromG == 2 then
        return "La ciudadana " .. code .. " quiere conocerte."
    end
    return "El ciudadano " .. code .. " quiere conocerte."
end

local function clearPending(player)
    local req = pending[player]
    pending[player] = nil
    if isElement(player) then
        triggerClientEvent(player, "crp_target:conocerClose", player)
    end
    return req
end

local function endHandshake(player)
    local partner = handshakeBusy[player]
    if not partner then
        return
    end
    handshakeBusy[player] = nil
    handshakeBusy[partner] = nil
    for _, ped in ipairs({ player, partner }) do
        if isElement(ped) then
            if isElementAttached(ped) then
                detachElements(ped)
            end
            setElementCollisionsEnabled(ped, true)
            setPedAnimation(ped)
        end
    end
end

local function canHandshake(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if getPedOccupiedVehicle(player) then
        return false
    end
    if isPedDead(player) or getElementData(player, "muerto") == true then
        return false
    end
    if isElementAttached(player) or handshakeBusy[player] then
        return false
    end
    return true
end

local function playHandshake(from, to)
    if not canHandshake(from) or not canHandshake(to) then
        return
    end
    if getElementInterior(from) ~= getElementInterior(to) or getElementDimension(from) ~= getElementDimension(to) then
        return
    end
    local ax, ay, az = getElementPosition(from)
    local bx, by, bz = getElementPosition(to)
    if getDistanceBetweenPoints3D(ax, ay, az, bx, by, bz) > MAX_DIST then
        return
    end
    local anims = getResourceFromName("crp_animations")
    if anims and getResourceState(anims) == "running" then
        pcall(function()
            exports.crp_animations:stopPanelAnim(from)
            exports.crp_animations:stopPanelAnim(to)
        end)
    end
    handshakeBusy[from] = to
    handshakeBusy[to] = from
    setPedWeaponSlot(from, 0)
    setPedWeaponSlot(to, 0)
    local dx, dy = bx - ax, by - ay
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.05 then
        local rz = getPedRotation(from)
        dx, dy = -math.sin(math.rad(rz)), math.cos(math.rad(rz))
    else
        dx, dy = dx / len, dy / len
    end
    local gap = 1.1
    local face = -math.deg(math.atan2(dx, dy)) % 360
    if face < 0 then
        face = face + 360
    end
    local meet = (face + 180) % 360
    local mz = (az + bz) / 2
    setElementCollisionsEnabled(from, false)
    setElementCollisionsEnabled(to, false)
    setElementPosition(to, ax + dx * gap, ay + dy * gap, mz)
    setElementRotation(from, 0, 0, face, "default", true)
    setElementRotation(to, 0, 0, meet, "default", true)
    setPedRotation(from, face)
    setPedRotation(to, meet)
    triggerClientEvent(root, "crp_target:handshakeSnap", from, face, to, meet)
    local function playBoth()
        if handshakeBusy[from] ~= to or not isElement(from) or not isElement(to) then
            return
        end
        setPedAnimation(from, "GANGS", "prtial_hndshk_biz_01", -1, true, false, false, true)
        setPedAnimation(to, "GANGS", "prtial_hndshk_biz_01", -1, true, false, false, true)
    end
    playBoth()
    setTimer(playBoth, 200, 1)
    setTimer(function()
        if handshakeBusy[from] == to then
            endHandshake(from)
        end
    end, HANDSHAKE_MS, 1)
end

local function finishMeet(a, b)
    local idA, idB = charIdOf(a), charIdOf(b)
    local low, high = pairIds(idA, idB)
    if not low then
        return false
    end
    if not (knownCache[idA] and knownCache[idA][idB]) then
        sqlExec("INSERT INTO character_acquaintances (charA, charB) VALUES (" .. low .. ", " .. high .. ")")
    end
    rememberLocal(idA, idB)
    rememberLocal(idB, idA)
    if isElement(a) then
        triggerClientEvent(a, "crp_target:knownList", a, knownCache[idA] or {})
    end
    if isElement(b) then
        triggerClientEvent(b, "crp_target:knownList", b, knownCache[idB] or {})
    end
    return true
end

addEvent("crp_target:conocerRequest", true)
addEventHandler("crp_target:conocerRequest", root, function(target)
    local player = client
    if client ~= source or not isElement(player) or not isElement(target) or getElementType(target) ~= "player" then
        return
    end
    if player == target then
        return
    end
    local idA, idB = charIdOf(player), charIdOf(target)
    if not idA or not idB then
        notify(player, "error", "Conocer", "Los dos tienen que estar dentro de un personaje.")
        return
    end
    if knownCache[idA] and knownCache[idA][idB] then
        notify(player, "info", "Conocer", "Ya se conocen.")
        triggerClientEvent(player, "crp_target:knownList", player, knownCache[idA])
        return
    end
    if getElementInterior(player) ~= getElementInterior(target) or getElementDimension(player) ~= getElementDimension(target) then
        notify(player, "error", "Conocer", "Estás demasiado lejos.")
        return
    end
    local ax, ay, az = getElementPosition(player)
    local bx, by, bz = getElementPosition(target)
    if getDistanceBetweenPoints3D(ax, ay, az, bx, by, bz) > MAX_DIST then
        notify(player, "error", "Conocer", "Estás demasiado lejos.")
        return
    end
    if pending[target] then
        notify(player, "error", "Conocer", "Esa persona ya tiene una solicitud pendiente.")
        return
    end
    pending[target] = { from = player, expires = getTickCount() + PROMPT_MS }
    triggerClientEvent(target, "crp_target:conocerPrompt", target, player, PROMPT_MS)
    notify(target, "info", "Conocer", promptText(player), {
        anchor = "center",
        duration = PROMPT_MS,
        tag = "conocer",
        choices = {
            { key = "Y", label = "Aceptar", tone = "ok" },
            { key = "N", label = "Rechazar", tone = "no" },
        },
    })
    notify(player, "info", "Conocer", "Le pediste presentarte. Espera su respuesta.")
    setTimer(function(to, from)
        local req = pending[to]
        if not req or req.from ~= from then
            return
        end
        clearPending(to)
        if isElement(from) then
            notify(from, "info", "Conocer", "No respondió a tiempo.")
        end
    end, PROMPT_MS, 1, target, player)
end)

addEvent("crp_target:conocerReply", true)
addEventHandler("crp_target:conocerReply", root, function(accepted)
    local player = client
    if client ~= source or not isElement(player) then
        return
    end
    local req = pending[player]
    if not req then
        return
    end
    if getTickCount() > (req.expires or 0) then
        clearPending(player)
        return
    end
    local from = req.from
    clearPending(player)
    if accepted ~= true then
        if isElement(from) then
            notify(from, "info", "Conocer", "No quiso conocerte.")
        end
        notify(player, "info", "Conocer", "Rechazaste la presentación.")
        return
    end
    if not isElement(from) then
        notify(player, "error", "Conocer", "Esa persona ya no está conectada.")
        return
    end
    if not finishMeet(from, player) then
        notify(player, "error", "Conocer", "No se pudo guardar.")
        return
    end
    notify(from, "success", "Conocer", "Le has dado la mano a " .. (getPlayerName(player) or "alguien"):gsub("_", " ") .. ".")
    notify(player, "success", "Conocer", "Le has dado la mano a " .. (getPlayerName(from) or "alguien"):gsub("_", " ") .. ".")
    playHandshake(from, player)
end)

addEventHandler("onPlayerQuit", root, function()
    endHandshake(source)
    local id = charIdOf(source)
    if id then
        knownCache[id] = nil
    end
    if pending[source] then
        local from = pending[source].from
        pending[source] = nil
        if isElement(from) then
            notify(from, "info", "Conocer", "Se desconectó antes de responder.")
        end
    end
    for target, req in pairs(pending) do
        if req.from == source then
            pending[target] = nil
            if isElement(target) then
                triggerClientEvent(target, "crp_target:conocerClose", target)
                notify(target, "info", "Conocer", "Se desconectó antes de que respondieras.")
            end
        end
    end
end)

addEvent("crp_target:requestKnown", true)
addEventHandler("crp_target:requestKnown", root, function()
    local player = client
    if client ~= source or not isElement(player) then
        return
    end
    pushKnown(player)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    local seen = {}
    for player in pairs(handshakeBusy) do
        if not seen[player] then
            seen[player] = true
            seen[handshakeBusy[player]] = true
            endHandshake(player)
        end
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    ensureTable()
    for _, player in ipairs(getElementsByType("player")) do
        if charIdOf(player) then
            loadKnown(player)
        end
    end
end)

pcall(addEvent, "onCharacterLogin", false)
addEventHandler("onCharacterLogin", root, function()
    local player = source
    setTimer(function()
        if isElement(player) then
            loadKnown(player)
            pushKnown(player)
        end
    end, 800, 1)
end)

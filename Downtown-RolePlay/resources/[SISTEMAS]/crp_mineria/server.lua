local db
local cache = {}
local lastHit = {}
local peds = {}
local mineCols = {}
local chestObj

addEvent("mineria:hello", true)
addEvent("mineria:open", true)
addEvent("mineria:buy", true)
addEvent("mineria:storePico", true)
addEvent("mineria:takePico", true)
addEvent("mineria:mission", true)
addEvent("mineria:turnin", true)
addEvent("mineria:sellExtra", true)
addEvent("mineria:chestMove", true)
addEvent("mineria:hit", true)
addEvent("mineria:cancel", true)

local function cid(player)
    if not isElement(player) then return nil end
    if not exports.players or not exports.players.getCharacterID then return nil end
    if exports.players.isLoggedIn and not exports.players:isLoggedIn(player) then return nil end
    return tonumber(exports.players:getCharacterID(player))
end

local function notify(player, kind, title, msg)
    if not isElement(player) then return end
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" then
        if kind == "ok" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(player, title, msg)
            return
        elseif kind == "err" and exports.crp_notify.AddError then
            exports.crp_notify:AddError(player, title, msg)
            return
        elseif exports.crp_notify.AddInfo then
            exports.crp_notify:AddInfo(player, title, msg)
            return
        end
    end
    outputChatBox("[" .. title .. "] " .. msg, player, 220, 220, 220)
end

local function money(n)
    n = tonumber(n) or 0
    local s = tostring(math.floor(n))
    return "$" .. s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
end

local MATS = { "carbon", "hierro", "oro", "gema" }

local function blankRow(id)
    return {
        character_id = id,
        pico = 0,
        pico_vida = 0,
        stored_pico = 0,
        stored_pico_vida = 0,
        stored_hits = 0,
        carbon = 0, hierro = 0, oro = 0, gema = 0,
        chest_carbon = 0, chest_hierro = 0, chest_oro = 0, chest_gema = 0,
        mission = false,
        hits = 0,
    }
end

local function decodeMission(raw)
    if type(raw) ~= "string" or raw == "" then return false end
    local ok, data = pcall(fromJSON, raw)
    if ok and type(data) == "table" and data.active then
        return data
    end
    return false
end

local function loadRow(id)
    if cache[id] then return cache[id] end
    local qh = dbQuery(db, "SELECT * FROM miners WHERE character_id=?", id)
    local rows = qh and dbPoll(qh, -1)
    local row
    if rows and rows[1] then
        local r = rows[1]
        row = {
            character_id = id,
            pico = tonumber(r.pico) or 0,
            pico_vida = tonumber(r.pico_vida) or 0,
            stored_pico = tonumber(r.stored_pico) or 0,
            stored_pico_vida = tonumber(r.stored_pico_vida) or 0,
            stored_hits = tonumber(r.stored_hits) or 0,
            carbon = tonumber(r.carbon) or 0,
            hierro = tonumber(r.hierro) or 0,
            oro = tonumber(r.oro) or 0,
            gema = tonumber(r.gema) or 0,
            chest_carbon = tonumber(r.chest_carbon) or 0,
            chest_hierro = tonumber(r.chest_hierro) or 0,
            chest_oro = tonumber(r.chest_oro) or 0,
            chest_gema = tonumber(r.chest_gema) or 0,
            mission = decodeMission(r.mission_json),
            hits = tonumber(r.hits) or 0,
        }
    else
        row = blankRow(id)
        dbExec(db, "INSERT OR IGNORE INTO miners (character_id) VALUES (?)", id)
    end
    cache[id] = row
    return row
end

local function saveRow(row)
    if not row then return end
    local mission = row.mission and toJSON(row.mission) or ""
    dbExec(db,
        [[UPDATE miners SET pico=?, pico_vida=?, stored_pico=?, stored_pico_vida=?, stored_hits=?,
          carbon=?, hierro=?, oro=?, gema=?,
          chest_carbon=?, chest_hierro=?, chest_oro=?, chest_gema=?, mission_json=?, hits=?
          WHERE character_id=?]],
        row.pico, row.pico_vida, row.stored_pico or 0, row.stored_pico_vida or 0, row.stored_hits or 0,
        row.carbon, row.hierro, row.oro, row.gema,
        row.chest_carbon, row.chest_hierro, row.chest_oro, row.chest_gema,
        mission, row.hits, row.character_id
    )
end

local function picoCfg(id)
    for _, p in ipairs(Mineria.picos) do
        if p.id == id then return p end
    end
end

local function snapshot(row)
    local have, need = {}, {}
    if row.mission then
        for _, k in ipairs(MATS) do
            need[k] = tonumber(row.mission[k]) or 0
            have[k] = math.min(tonumber(row.mission["h_" .. k]) or 0, tonumber(row[k]) or 0)
        end
    end
    return {
        pico = row.pico,
        pico_vida = row.pico_vida,
        pico_max = row.pico > 0 and (picoCfg(row.pico) and picoCfg(row.pico).vida or 1) or 1,
        stored_pico = row.stored_pico or 0,
        stored_pico_vida = row.stored_pico_vida or 0,
        stored_pico_max = (row.stored_pico or 0) > 0 and (picoCfg(row.stored_pico) and picoCfg(row.stored_pico).vida or 1) or 1,
        bag = { carbon = row.carbon, hierro = row.hierro, oro = row.oro, gema = row.gema },
        chest = {
            carbon = row.chest_carbon, hierro = row.chest_hierro,
            oro = row.chest_oro, gema = row.chest_gema,
        },
        mission = row.mission and {
            label = row.mission.label,
            need = need,
            have = have,
        } or false,
    }
end

local function sync(player)
    local id = cid(player)
    if not id then return end
    triggerClientEvent(player, "mineria:sync", player, snapshot(loadRow(id)))
end

local function missionDone(row)
    if not row.mission then return false end
    for _, k in ipairs(MATS) do
        local need = tonumber(row.mission[k]) or 0
        local have = tonumber(row.mission["h_" .. k]) or 0
        local bag = tonumber(row[k]) or 0
        if math.min(have, bag) < need then return false end
    end
    return true
end

local function inMine(player)
    if not isElement(player) then return false end
    for _, col in ipairs(mineCols) do
        if isElement(col) and isElementWithinColShape(player, col) then
            return true
        end
    end
    return false
end

local function distTo(player, x, y, z)
    local px, py, pz = getElementPosition(player)
    return getDistanceBetweenPoints3D(px, py, pz, x, y, z)
end

addEventHandler("onResourceStart", resourceRoot, function()
    db = dbConnect("sqlite", "mineria.db")
    dbExec(db, [[CREATE TABLE IF NOT EXISTS miners (
        character_id INTEGER PRIMARY KEY,
        pico INTEGER DEFAULT 0,
        pico_vida INTEGER DEFAULT 0,
        stored_pico INTEGER DEFAULT 0,
        stored_pico_vida INTEGER DEFAULT 0,
        stored_hits INTEGER DEFAULT 0,
        carbon INTEGER DEFAULT 0,
        hierro INTEGER DEFAULT 0,
        oro INTEGER DEFAULT 0,
        gema INTEGER DEFAULT 0,
        chest_carbon INTEGER DEFAULT 0,
        chest_hierro INTEGER DEFAULT 0,
        chest_oro INTEGER DEFAULT 0,
        chest_gema INTEGER DEFAULT 0,
        mission_json TEXT DEFAULT '',
        hits INTEGER DEFAULT 0
    )]])

    local function ensureColumn(name, ddl)
        local qh = dbQuery(db, "PRAGMA table_info(miners)")
        local cols = qh and dbPoll(qh, -1) or {}
        for _, col in ipairs(cols) do
            if col.name == name then return end
        end
        dbExec(db, "ALTER TABLE miners ADD COLUMN " .. name .. " " .. ddl)
    end
    ensureColumn("stored_pico", "INTEGER DEFAULT 0")
    ensureColumn("stored_pico_vida", "INTEGER DEFAULT 0")
    ensureColumn("stored_hits", "INTEGER DEFAULT 0")

    for key, npc in pairs(Mineria.npcs) do
        local ped = createPed(npc.skin, npc.x, npc.y, npc.z, npc.rot)
        if ped then
            setElementInterior(ped, npc.interior or 0)
            setElementDimension(ped, npc.dimension or 0)
            setElementFrozen(ped, true)
            setElementData(ped, "mineria:npc", key)
            peds[key] = ped
        end
    end

    local c = Mineria.cofre
    chestObj = createObject(c.object, c.x, c.y, c.z - 0.45, 0, 0, c.rot or 0)
    if chestObj then
        setElementInterior(chestObj, c.interior or 0)
        setElementDimension(chestObj, c.dimension or 0)
        setElementData(chestObj, "mineria:chest", true)
    end

    mineCols = {}
    for _, z in ipairs(Mineria.zonas) do
        local size = z.size or 5
        local h = z.h or 6
        local col = createColCuboid(z.x - size / 2, z.y - size / 2, z.z - 1.5, size, size, h)
        if col then
            setElementInterior(col, z.interior or 0)
            setElementDimension(col, z.dimension or 0)
            setElementData(col, "mineria:mine", true)
            mineCols[#mineCols + 1] = col
        end
    end
end)

addEventHandler("onPedDamage", resourceRoot, function()
    if getElementData(source, "mineria:npc") then
        cancelEvent()
    end
end)

addEventHandler("onPlayerQuit", root, function()
    lastHit[source] = nil
    cache[cid(source) or 0] = nil
end)

local function giveShovel(player, on)
    if not isElement(player) then return end
    if on then
        takeWeapon(player, 6)
        giveWeapon(player, Mineria.shovel_weapon, 1, true)
        setPedWeaponSlot(player, 1)
        setElementData(player, "mineria:holding", true)
    else
        takeWeapon(player, Mineria.shovel_weapon)
        removeElementData(player, "mineria:holding")
    end
end

addEventHandler("onColShapeHit", resourceRoot, function(hit, dim)
    if not getElementData(source, "mineria:mine") or not dim then return end
    if getElementType(hit) ~= "player" then return end
    local id = cid(hit)
    if not id then return end
    local row = loadRow(id)
    if row.pico > 0 and row.pico_vida > 0 then
        giveShovel(hit, true)
    end
    setElementData(hit, "mineria:inzone", true)
    sync(hit)
    triggerClientEvent(hit, "mineria:zone", hit, true)
end)

addEventHandler("onColShapeLeave", resourceRoot, function(hit, dim)
    if not getElementData(source, "mineria:mine") then return end
    if getElementType(hit) ~= "player" then return end
    if inMine(hit) then return end
    removeElementData(hit, "mineria:inzone")
    triggerClientEvent(hit, "mineria:zone", hit, false)
end)

local function helloPlayer(player)
    if not isElement(player) then return end
    local id = cid(player)
    if not id then return end
    sync(player)
    triggerClientEvent(player, "mineria:zone", player, inMine(player) and true or false)
    local row = loadRow(id)
    if row.pico > 0 and row.pico_vida > 0 then
        giveShovel(player, true)
        triggerClientEvent(player, "mineria:equip", player)
    end
end

addEventHandler("mineria:hello", root, function()
    helloPlayer(client)
end)

addEventHandler("onPlayerResourceStart", root, function(res)
    if res ~= resource then return end
    helloPlayer(source)
end)

addEventHandler("onCharacterLogin", root, function()
    helloPlayer(source)
end)

addEvent("mineria:open", true)
addEventHandler("mineria:open", root, function(kind)
    local player = client
    if not isElement(player) or type(kind) ~= "string" then return end
    local id = cid(player)
    if not id then return end
    if kind == "vendedor" then
        local n = Mineria.npcs.vendedor
        if distTo(player, n.x, n.y, n.z) > Mineria.interact + 0.6 then return end
        triggerClientEvent(player, "mineria:shop", player, snapshot(loadRow(id)))
    elseif kind == "jefe" then
        local n = Mineria.npcs.jefe
        if distTo(player, n.x, n.y, n.z) > Mineria.interact + 0.6 then return end
        triggerClientEvent(player, "mineria:boss", player, snapshot(loadRow(id)))
    elseif kind == "cofre" then
        local n = Mineria.cofre
        if distTo(player, n.x, n.y, n.z) > Mineria.interact + 0.8 then return end
        triggerClientEvent(player, "mineria:chest", player, snapshot(loadRow(id)))
    end
end)

addEvent("mineria:buy", true)
addEventHandler("mineria:buy", root, function(picoId)
    local player = client
    picoId = tonumber(picoId)
    local cfg = picoCfg(picoId)
    local id = cid(player)
    if not player or not cfg or not id then return end
    local n = Mineria.npcs.vendedor
    if distTo(player, n.x, n.y, n.z) > Mineria.interact + 0.8 then return end
    local row = loadRow(id)
    if row.pico == picoId and row.pico_vida > 0 then
        notify(player, "err", "Picos", "Ya tienes este pico en uso.")
        return
    end
    if row.pico > picoId and row.pico_vida > 0 then
        notify(player, "err", "Picos", "Ya tienes un pico de nivel superior.")
        return
    end
    if not exports.players:takeMoney(player, cfg.price) then
        notify(player, "err", "Picos", "Necesitas " .. money(cfg.price) .. ".")
        return
    end
    row.pico = cfg.id
    row.pico_vida = cfg.vida
    row.hits = 0
    saveRow(row)
    notify(player, "ok", "Picos", "Compraste " .. cfg.name .. ".")
    sync(player)
    giveShovel(player, true)
    triggerClientEvent(player, "mineria:equip", player)
    triggerClientEvent(player, "mineria:shop", player, snapshot(row))
end)

addEvent("mineria:storePico", true)
addEventHandler("mineria:storePico", root, function()
    local player = client
    local id = cid(player)
    if not id then return end
    local n = Mineria.npcs.vendedor
    if distTo(player, n.x, n.y, n.z) > Mineria.interact + 0.8 then return end
    local row = loadRow(id)
    if row.pico < 1 or row.pico_vida <= 0 then
        notify(player, "err", "Picos", "No llevas un pico para guardar.")
        return
    end
    if (row.stored_pico or 0) > 0 and (row.stored_pico_vida or 0) > 0 then
        notify(player, "err", "Picos", "Hector ya te guarda un pico. Sacalo primero.")
        triggerClientEvent(player, "mineria:shop", player, snapshot(row))
        return
    end
    local cfg = picoCfg(row.pico)
    row.stored_pico = row.pico
    row.stored_pico_vida = row.pico_vida
    row.stored_hits = row.hits or 0
    row.pico = 0
    row.pico_vida = 0
    row.hits = 0
    saveRow(row)
    giveShovel(player, false)
    notify(player, "ok", "Picos", "Hector guarda tu " .. (cfg and cfg.name or "pico") .. " con " .. row.stored_pico_vida .. " de vida.")
    sync(player)
    triggerClientEvent(player, "mineria:shop", player, snapshot(row))
end)

addEvent("mineria:takePico", true)
addEventHandler("mineria:takePico", root, function()
    local player = client
    local id = cid(player)
    if not id then return end
    local n = Mineria.npcs.vendedor
    if distTo(player, n.x, n.y, n.z) > Mineria.interact + 0.8 then return end
    local row = loadRow(id)
    if (row.stored_pico or 0) < 1 or (row.stored_pico_vida or 0) <= 0 then
        notify(player, "err", "Picos", "Hector no te guarda ningun pico.")
        return
    end
    if row.pico > 0 and row.pico_vida > 0 then
        notify(player, "err", "Picos", "Guarda el pico que llevas antes de sacar el otro.")
        triggerClientEvent(player, "mineria:shop", player, snapshot(row))
        return
    end
    local cfg = picoCfg(row.stored_pico)
    row.pico = row.stored_pico
    row.pico_vida = row.stored_pico_vida
    row.hits = row.stored_hits or 0
    row.stored_pico = 0
    row.stored_pico_vida = 0
    row.stored_hits = 0
    saveRow(row)
    giveShovel(player, true)
    triggerClientEvent(player, "mineria:equip", player)
    notify(player, "ok", "Picos", "Recuperaste tu " .. (cfg and cfg.name or "pico") .. " con " .. row.pico_vida .. " de vida.")
    sync(player)
    triggerClientEvent(player, "mineria:shop", player, snapshot(row))
end)

addEvent("mineria:mission", true)
addEventHandler("mineria:mission", root, function()
    local player = client
    local id = cid(player)
    if not id then return end
    local n = Mineria.npcs.jefe
    if distTo(player, n.x, n.y, n.z) > Mineria.interact + 0.8 then return end
    local row = loadRow(id)
    if row.pico < 1 or row.pico_vida <= 0 then
        if (row.stored_pico or 0) > 0 then
            notify(player, "err", "Mina", "Saca tu pico guardado con Hector.")
        else
            notify(player, "err", "Mina", "Primero compra un pico con Hector.")
        end
        return
    end
    if row.mission then
        notify(player, "err", "Mina", "Ya tienes una jornada activa.")
        triggerClientEvent(player, "mineria:boss", player, snapshot(row))
        return
    end
    local tpl = Mineria.misiones[row.pico] or Mineria.misiones[1]
    row.mission = {
        active = true,
        label = tpl.label,
        carbon = tpl.carbon, hierro = tpl.hierro, oro = tpl.oro, gema = tpl.gema,
        h_carbon = 0, h_hierro = 0, h_oro = 0, h_gema = 0,
    }
    saveRow(row)
    notify(player, "ok", "Mina", "Jornada " .. tpl.label .. " asignada. Ve a picar.")
    sync(player)
    triggerClientEvent(player, "mineria:boss", player, snapshot(row))
end)

addEvent("mineria:turnin", true)
addEventHandler("mineria:turnin", root, function()
    local player = client
    local id = cid(player)
    if not id then return end
    local n = Mineria.npcs.jefe
    if distTo(player, n.x, n.y, n.z) > Mineria.interact + 0.8 then return end
    local row = loadRow(id)
    if not row.mission then
        notify(player, "err", "Mina", "No tienes jornada activa.")
        return
    end
    if not missionDone(row) then
        notify(player, "err", "Mina", "Todavia te faltan minerales de la jornada.")
        triggerClientEvent(player, "mineria:boss", player, snapshot(row))
        return
    end
    local pay = 0
    for _, k in ipairs(MATS) do
        local need = tonumber(row.mission[k]) or 0
        local bag = tonumber(row[k]) or 0
        if bag < need then
            notify(player, "err", "Mina", "Tienes que llevar los minerales encima. El cofre no cuenta.")
            triggerClientEvent(player, "mineria:boss", player, snapshot(row))
            return
        end
        row[k] = bag - need
        pay = pay + need * (Mineria.materiales[k].pay or 0)
    end
    row.mission = false
    saveRow(row)
    exports.players:giveMoney(player, pay)
    notify(player, "ok", "Mina", "Jornada entregada. Cobras " .. money(pay) .. ".")
    sync(player)
    triggerClientEvent(player, "mineria:boss", player, snapshot(row))
end)

addEvent("mineria:cancel", true)
addEventHandler("mineria:cancel", root, function()
    local player = client
    local id = cid(player)
    if not id then return end
    local n = Mineria.npcs.jefe
    if distTo(player, n.x, n.y, n.z) > Mineria.interact + 0.8 then return end
    local row = loadRow(id)
    if not row.mission then
        notify(player, "err", "Mina", "No tienes jornada activa.")
        return
    end
    row.mission = false
    saveRow(row)
    notify(player, "ok", "Mina", "Renunciaste a la jornada. Los minerales se quedan contigo.")
    sync(player)
    triggerClientEvent(player, "mineria:boss", player, snapshot(row))
end)

addEvent("mineria:sellExtra", true)
addEventHandler("mineria:sellExtra", root, function()
    local player = client
    local id = cid(player)
    if not id then return end
    local n = Mineria.npcs.jefe
    if distTo(player, n.x, n.y, n.z) > Mineria.interact + 0.8 then return end
    local row = loadRow(id)
    local pay, any = 0, false
    for _, k in ipairs(MATS) do
        local nBag = tonumber(row[k]) or 0
        local reserved = 0
        if row.mission then
            local need = tonumber(row.mission[k]) or 0
            local have = tonumber(row.mission["h_" .. k]) or 0
            reserved = math.max(0, need - have)
        end
        local extra = math.max(0, nBag - reserved)
        if extra > 0 then
            any = true
            pay = pay + extra * (Mineria.materiales[k].pay or 0)
            row[k] = nBag - extra
        end
    end
    if not any then
        notify(player, "err", "Mina", "No tienes extras para vender.")
        return
    end
    saveRow(row)
    exports.players:giveMoney(player, pay)
    notify(player, "ok", "Mina", "Vendiste extras por " .. money(pay) .. ".")
    sync(player)
    triggerClientEvent(player, "mineria:boss", player, snapshot(row))
end)

addEvent("mineria:chestMove", true)
addEventHandler("mineria:chestMove", root, function(mat, dir, amount)
    local player = client
    local id = cid(player)
    if not id then return end
    local n = Mineria.cofre
    if distTo(player, n.x, n.y, n.z) > Mineria.interact + 1 then return end
    if not Mineria.materiales[mat] then return end
    amount = math.floor(tonumber(amount) or 1)
    if amount < 1 then return end
    if amount > 999 then amount = 999 end
    local row = loadRow(id)
    local chestKey = "chest_" .. mat
    if dir == "in" then
        local have = tonumber(row[mat]) or 0
        amount = math.min(amount, have)
        if amount < 1 then
            notify(player, "err", "Cofre", "No tienes " .. Mineria.materiales[mat].name .. " encima.")
            return
        end
        row[mat] = have - amount
        row[chestKey] = (row[chestKey] or 0) + amount
        if row.mission then
            local key = "h_" .. mat
            row.mission[key] = math.max(0, (tonumber(row.mission[key]) or 0) - amount)
        end
    else
        local have = tonumber(row[chestKey]) or 0
        amount = math.min(amount, have)
        if amount < 1 then
            notify(player, "err", "Cofre", "El cofre no tiene " .. Mineria.materiales[mat].name .. ".")
            return
        end
        row[chestKey] = have - amount
        row[mat] = (row[mat] or 0) + amount
    end
    saveRow(row)
    triggerClientEvent(player, "mineria:chest", player, snapshot(row))
    sync(player)
end)

local function rollMat(cfg)
    local roll = math.random(1, 100)
    local acc = 0
    local order = { "carbon", "hierro", "oro", "gema" }
    for _, k in ipairs(order) do
        acc = acc + (cfg.probs[k] or 0)
        if roll <= acc then
            return k
        end
    end
    return "carbon"
end

addEvent("mineria:hit", true)
addEventHandler("mineria:hit", root, function()
    local player = client
    local id = cid(player)
    if not id then return end
    if not inMine(player) then return end
    if getPedWeapon(player) ~= Mineria.shovel_weapon then
        notify(player, "err", "Mina", "Ten el pico en la mano.")
        return
    end
    local row = loadRow(id)
    local cfg = picoCfg(row.pico)
    if not cfg or row.pico_vida <= 0 then
        notify(player, "err", "Mina", "Tu pico no tiene vida util.")
        giveShovel(player, false)
        sync(player)
        return
    end
    local now = getTickCount()
    local wait = math.max(400, tonumber(cfg.cooldown) or Mineria.pico_sound_ms or 2000)
    if lastHit[player] and now - lastHit[player] < wait - 40 then
        return
    end
    lastHit[player] = now

    row.pico_vida = math.max(0, row.pico_vida - 1)
    row.hits = (row.hits or 0) + 1
    local drop = false
    if row.hits >= cfg.hits then
        row.hits = 0
        local mat = rollMat(cfg)
        local qty = 1
        if math.random(1, 100) <= Mineria.doble_chance then
            qty = 2
        end
        row[mat] = (row[mat] or 0) + qty
        if row.mission then
            local key = "h_" .. mat
            row.mission[key] = (tonumber(row.mission[key]) or 0) + qty
        end
        drop = { mat = mat, qty = qty }
        triggerClientEvent(player, "mineria:drop", player, mat, qty)
    end
    if row.pico_vida <= 0 then
        row.pico = 0
        row.hits = 0
        giveShovel(player, false)
        notify(player, "err", "Mina", "Tu pico se rompio. Compra otro con Hector.")
    end
    saveRow(row)
    sync(player)
end)

addEventHandler("onPlayerWasted", root, function()
    giveShovel(source, false)
end)

addEventHandler("onPlayerSpawn", root, function()
    local player = source
    setTimer(function()
        if not isElement(player) then return end
        local id = cid(player)
        if not id then return end
        local row = loadRow(id)
        if row.pico > 0 and row.pico_vida > 0 then
            giveShovel(player, true)
            triggerClientEvent(player, "mineria:equip", player)
        end
    end, 400, 1)
end)

function isPlayerInsideMiningZone(player)
    return isElement(player) and inMine(player)
end

--[[ Ruleta diaria y racha de días seguidos. El premio lo decide el servidor. ]]

local KEY = "crp.ruleta"
local C = RuletaConfig

local function accountOf(player)
    if not isElement(player) then
        return nil
    end
    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then
        return nil
    end
    return acc
end

local function blank()
    return { streak = 0, streakDay = "", claimed = {}, spinDay = "", pending = false }
end

local function loadData(player)
    local acc = accountOf(player)
    if not acc then
        return nil
    end
    local raw = getAccountData(acc, KEY)
    if type(raw) ~= "string" or raw == "" then
        return blank()
    end
    local parsed = fromJSON(raw)
    if type(parsed) ~= "table" then
        return blank()
    end
    if parsed[1] and parsed.streak == nil then
        parsed = parsed[1]
    end
    parsed.streak = tonumber(parsed.streak) or 0
    parsed.streakDay = tostring(parsed.streakDay or "")
    parsed.spinDay = tostring(parsed.spinDay or "")
    if type(parsed.claimed) ~= "table" then
        parsed.claimed = {}
    end
    if type(parsed.pending) ~= "table" then
        parsed.pending = false
    end
    return parsed
end

local function saveData(player, data)
    local acc = accountOf(player)
    if not acc or type(data) ~= "table" then
        return
    end
    setAccountData(acc, KEY, toJSON(data, true))
end

local function ymd(offset)
    local now = getRealTime()
    local stamp = (tonumber(now.timestamp) or 0) - (tonumber(offset) or 0) * 86400
    local t = getRealTime(stamp)
    return string.format("%04d-%02d-%02d", t.year + 1900, t.month + 1, t.monthday)
end

local function claimedHas(data, day)
    for _, value in ipairs(data.claimed or {}) do
        if tonumber(value) == tonumber(day) then
            return true
        end
    end
    return false
end

local function touchStreak(player)
    local data = loadData(player)
    if not data then
        return nil
    end
    local today = ymd(0)
    if data.streakDay == today then
        return data
    end
    if data.streakDay == ymd(1) then
        data.streak = (tonumber(data.streak) or 0) + 1
    else
        data.streak = 1
        data.claimed = {}
    end
    data.streakDay = today
    saveData(player, data)
    return data
end

local function notify(player, msg, kind)
    if not isElement(player) then
        return
    end
    local fn = kind == "ok" and "AddSuccess" or (kind == "err" and "AddError" or "AddInfo")
    if exports.crp_notify and exports.crp_notify[fn] then
        exports.crp_notify[fn](exports.crp_notify, player, "Ruleta", msg)
        return
    end
    outputChatBox(msg, player, 255, 214, 140)
end

local function publicPending(pending)
    if type(pending) ~= "table" then
        return false
    end
    return {
        kind = pending.kind,
        label = pending.label,
        rarity = pending.rarity,
        icon = pending.icon,
    }
end

local function snapshot(player)
    local data = touchStreak(player)
    if not data then
        return nil
    end
    local today = ymd(0)
    return {
        streak = data.streak,
        claimed = data.claimed,
        canSpin = data.spinDay ~= today and type(data.pending) ~= "table",
        pending = publicPending(data.pending),
    }
end

local function sendState(player, tab)
    local state = snapshot(player)
    if not state then
        return
    end
    triggerClientEvent(player, "crp_ruleta:state", resourceRoot, state, tab)
end

local function logged(player)
    return isElement(player) and exports.players and exports.players.isLoggedIn and exports.players:isLoggedIn(player)
end

addEvent("crp_ruleta:open", true)
addEventHandler("crp_ruleta:open", resourceRoot, function(tab)
    local player = client
    if not logged(player) then
        return
    end
    sendState(player, tab == "racha" and "racha" or "ruleta")
end)

addEvent("crp_ruleta:spin", true)
addEventHandler("crp_ruleta:spin", resourceRoot, function()
    local player = client
    if not logged(player) then
        return
    end
    local data = touchStreak(player)
    if not data then
        return
    end
    if type(data.pending) == "table" then
        notify(player, "Todavía tienes un premio sin reclamar.", "err")
        sendState(player, "ruleta")
        return
    end
    if data.spinDay == ymd(0) then
        notify(player, "Ya giraste hoy. Vuelve mañana.", "err")
        sendState(player, "ruleta")
        return
    end
    local prize = C.roll()
    data.spinDay = ymd(0)
    data.pending = {
        kind = prize.kind,
        label = prize.label,
        rarity = prize.rarity,
        icon = prize.icon,
        amount = prize.amount or 0,
        model = prize.model or 0,
    }
    saveData(player, data)
    triggerClientEvent(player, "crp_ruleta:result", resourceRoot, publicPending(data.pending), C.spinMs)
end)

local function giveMoney(player, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then
        return false
    end
    return exports.players and exports.players.giveMoney and exports.players:giveMoney(player, amount)
end

local function grantVip(player)
    local acc = accountOf(player)
    if not acc then
        return false, "cuenta"
    end
    local user = "user." .. getAccountName(acc)
    local group = nil
    for _, item in ipairs(aclGroupList() or {}) do
        local name = aclGroupGetName(item)
        if name and string.lower(name) == "vip" then
            group = item
            break
        end
    end
    if not group then
        return false, "grupo"
    end
    if isObjectInACLGroup(user, group) then
        return true, "ya"
    end
    if not aclGroupAddObject(group, user) then
        return false, "acl"
    end
    aclSave()
    return true, "ok"
end

local function giveCar(player, model)
    model = tonumber(model)
    if not model or not exports.vehicles or not exports.vehicles.CreateConceVehicle then
        return false
    end
    local x, y, z = getElementPosition(player)
    local ok, veh = pcall(function()
        return exports.vehicles:CreateConceVehicle(player, model, { x + 3, y, z + 0.4 }, 90)
    end)
    return ok and veh and true or false
end

addEvent("crp_ruleta:claim", true)
addEventHandler("crp_ruleta:claim", resourceRoot, function()
    local player = client
    if not logged(player) then
        return
    end
    local data = loadData(player)
    local prize = data and data.pending
    if type(prize) ~= "table" then
        notify(player, "No tienes un premio pendiente.", "err")
        return
    end
    local ok = false
    if prize.kind == "money" then
        ok = giveMoney(player, prize.amount)
        if ok then
            notify(player, "Reclamaste " .. prize.label .. ".", "ok")
        end
    elseif prize.kind == "car" then
        ok = giveCar(player, prize.model)
        if ok then
            notify(player, "Reclamaste el " .. prize.label .. ". Te quedó al lado, con la llave.", "ok")
        else
            notify(player, "No pude crear el vehículo. El premio sigue guardado.", "err")
        end
    elseif prize.kind == "vip" then
        local granted, why = grantVip(player)
        if granted and why == "ok" then
            ok = true
            notify(player, "Reclamaste el VIP.", "ok")
        elseif why == "ya" or why == "grupo" or why == "acl" then
            ok = giveMoney(player, C.vipFallback)
            if ok then
                local extra = why == "ya" and "Ya tenías VIP." or "No pude poner el VIP en el ACL."
                notify(player, extra .. " Te dejé " .. C.moneyLabel(C.vipFallback) .. ".", "ok")
            end
        end
    end
    if not ok then
        sendState(player, "ruleta")
        return
    end
    data.pending = false
    saveData(player, data)
    sendState(player, "ruleta")
end)

addEvent("crp_ruleta:reject", true)
addEventHandler("crp_ruleta:reject", resourceRoot, function()
    local player = client
    local data = loadData(player)
    if not data or type(data.pending) ~= "table" then
        return
    end
    data.pending = false
    saveData(player, data)
    notify(player, "Rechazaste el premio.")
    sendState(player, "ruleta")
end)

addEvent("crp_ruleta:claimDay", true)
addEventHandler("crp_ruleta:claimDay", resourceRoot, function(day)
    local player = client
    if not logged(player) then
        return
    end
    day = tonumber(day)
    local reward = nil
    for _, row in ipairs(C.streaks) do
        if row.day == day then
            reward = row
            break
        end
    end
    if not reward then
        return
    end
    local data = touchStreak(player)
    if not data then
        return
    end
    if (tonumber(data.streak) or 0) < day then
        notify(player, "Esa racha todavía no llega.", "err")
        return
    end
    if claimedHas(data, day) then
        notify(player, "Ese día ya lo reclamaste.", "err")
        return
    end
    if not giveMoney(player, reward.money) then
        notify(player, "No pude entregar la recompensa.", "err")
        return
    end
    data.claimed[#data.claimed + 1] = day
    saveData(player, data)
    notify(player, "Racha de " .. day .. " días: " .. C.moneyLabel(reward.money) .. ".", "ok")
    sendState(player, "racha")
end)

addEventHandler("onCharacterLogin", root, function()
    if isElement(source) then
        touchStreak(source)
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player")) do
        if logged(player) then
            touchStreak(player)
        end
    end
end)

addCommandHandler("ruleta", function(player)
    if logged(player) then
        sendState(player, "ruleta")
    end
end)

addCommandHandler("racha", function(player)
    if logged(player) then
        sendState(player, "racha")
    end
end)

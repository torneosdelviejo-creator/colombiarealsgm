--[[
    Combate.
    - health_over_max / armor_over_max: valores sincronizados por encima del máximo posible.
    - health_regen / armor_regen: subidas sin cura del servidor (requiere hooks activos).
    - fire_rate: disparos por segundo por encima de GuardTables.max_shots_per_second (bullet sync).
    - infinite_ammo: munición total que no baja tras varios disparos.
    - weapon_not_granted: arma en mano que ningún script del servidor entregó (requiere hooks).
    - no_damage: el jugador recibe muchos impactos (según los tiradores) pero nunca reporta daño.
]]

local function combatState(s)
    local cb = s.cb
    if not cb then
        cb = {
            granted = {},
            fire = { weapon = -1, start = 0, count = 0 },
            god = { start = getTickCount(), hits = 0, damage = 0 },
        }
        s.cb = cb
    end
    return cb
end

local function maxHealthOf(player)
    local stat = getPedStat(player, 24) or 569
    return math.max(100, 100 + (stat - 569) * 76 / 431)
end

local function snapshotWeapons(player)
    local cb = combatState(Guard.getState(player))
    for slot = 0, 12 do
        local w = getPedWeapon(player, slot)
        if w and w > 0 then cb.granted[w] = true end
    end
end

Guard.addHook("setElementHealth", function(origin, element)
    if Guard.isPlayer(element) then Guard.grantGrace(element, "health") end
end)
Guard.addHook("setPedArmor", function(origin, ped)
    if Guard.isPlayer(ped) then Guard.grantGrace(ped, "armor") end
end)
Guard.addHook("giveWeapon", function(origin, player, weapon)
    if Guard.isPlayer(player) and tonumber(weapon) then
        combatState(Guard.getState(player)).granted[tonumber(weapon)] = true
        Guard.grantGrace(player, "ammo")
    end
end)
Guard.addHook("takeWeapon", function(origin, player, weapon, ammo)
    if Guard.isPlayer(player) then
        if ammo == nil and tonumber(weapon) then
            combatState(Guard.getState(player)).granted[tonumber(weapon)] = nil
        end
        Guard.grantGrace(player, "ammo")
    end
end)
Guard.addHook("takeAllWeapons", function(origin, player)
    if Guard.isPlayer(player) then combatState(Guard.getState(player)).granted = {} end
end)
Guard.addHook("setWeaponAmmo", function(origin, player)
    if Guard.isPlayer(player) then Guard.grantGrace(player, "ammo") end
end)

function Guard.registerWeapon(player, weapon)
    if not Guard.isPlayer(player) or not tonumber(weapon) then return false end
    combatState(Guard.getState(player)).granted[tonumber(weapon)] = true
    Guard.grantGrace(player, "ammo")
    return true
end

addEventHandler("onPlayerPickupUse", root, function(pickup)
    local ptype = getPickupType(pickup)
    if ptype == 0 then
        Guard.grantGrace(source, "health")
    elseif ptype == 1 then
        Guard.grantGrace(source, "armor")
    elseif ptype == 2 then
        Guard.registerWeapon(source, getPickupWeapon(pickup))
    end
end)

addEventHandler("onPlayerWeaponFire", root, function(weapon, endX, endY, endZ, hitElement)
    local cfg = Guard.cfg
    if not cfg.combat_enabled then return end
    local s = Guard.getState(source)
    local cb = combatState(s)
    local now = getTickCount()

    local f = cb.fire
    if f.weapon ~= weapon or now - f.start >= 1000 then
        f.weapon, f.start, f.count, f.reported = weapon, now, 0, false
    end
    f.count = f.count + 1
    local maxRate = GuardTables.max_shots_per_second[weapon]
    if maxRate and not f.reported and f.count > maxRate * cfg.cb_fire_tolerance then
        f.reported = true
        local reached, count = Guard.strike(s, "cb_fire", cfg.cb_fire_window_ms, cfg.cb_fire_strikes, now)
        if reached then
            Guard.flag(source, "combat", "fire_rate", nil, { weapon = weapon, shots_1s = f.count, limit = maxRate, strikes = count })
        end
    end

    if cb.ammo and cb.ammo.weapon == weapon then cb.ammo.shots = cb.ammo.shots + 1 end

    if Guard.isPlayer(hitElement) and hitElement ~= source then
        local god = combatState(Guard.getState(hitElement)).god
        god.hits = god.hits + 1
    end
end)

addEventHandler("onPlayerDamage", root, function()
    local cb = combatState(Guard.getState(source))
    cb.god.damage = cb.god.damage + 1
end)

local function sample(player, s, now)
    local cfg = Guard.cfg
    local cb = combatState(s)
    local health, armor = getElementHealth(player), getPedArmor(player)

    local maxHealth = maxHealthOf(player)
    if health > maxHealth + cfg.cb_health_tolerance and Guard.strike(s, "cb_health_max", 10000, 2, now) then
        Guard.flag(player, "combat", "health_over_max", nil, { health = health, max = maxHealth })
    end
    if armor > cfg.cb_armor_max + cfg.cb_health_tolerance and Guard.strike(s, "cb_armor_max", 10000, 2, now) then
        Guard.flag(player, "combat", "armor_over_max", nil, { armor = armor, max = cfg.cb_armor_max })
    end

    if Guard.hooksInstalled and not isPedDead(player) then
        if cb.lastHealth and health - cb.lastHealth > cfg.cb_regen_threshold and not Guard.inGrace(s, "health", now)
            and Guard.strike(s, "cb_regen", cfg.cb_regen_window_ms, cfg.cb_regen_strikes, now) then
            Guard.flag(player, "combat", "health_regen", nil, { from = cb.lastHealth, to = health })
        end
        if cb.lastArmor and armor - cb.lastArmor > cfg.cb_regen_threshold and not Guard.inGrace(s, "armor", now)
            and Guard.strike(s, "cb_aregen", cfg.cb_regen_window_ms, cfg.cb_regen_strikes, now) then
            Guard.flag(player, "combat", "armor_regen", nil, { from = cb.lastArmor, to = armor })
        end
    end
    cb.lastHealth, cb.lastArmor = health, armor

    local weapon = getPedWeapon(player)
    if cfg.cb_weapon_check and Guard.hooksInstalled and weapon
        and not GuardTables.ignored_weapons[weapon] and not cb.granted[weapon] then
        cb.granted[weapon] = true
        Guard.flag(player, "combat", "weapon_not_granted", nil, { weapon = weapon, name = getWeaponNameFromID(weapon) })
    end

    local ammo = cb.ammo
    if not ammo or ammo.weapon ~= weapon or Guard.inGrace(s, "ammo", now) then
        cb.ammo = { weapon = weapon, total = getPedTotalAmmo(player), shots = 0 }
    elseif ammo.shots >= cfg.cb_ammo_min_shots then
        local total = getPedTotalAmmo(player)
        if weapon and weapon >= 22 and weapon <= 38 and total >= ammo.total
            and Guard.strike(s, "cb_ammo", cfg.cb_ammo_window_ms, cfg.cb_ammo_strikes, now) then
            Guard.flag(player, "combat", "infinite_ammo", nil, { weapon = weapon, shots = ammo.shots, ammo = total })
        end
        cb.ammo = { weapon = weapon, total = total, shots = 0 }
    end

    local god = cb.god
    if now - god.start >= cfg.cb_godmode_window_ms then
        if cfg.cb_godmode_enabled and god.hits >= cfg.cb_godmode_min_hits and god.damage == 0
            and (god.health or health) <= health and not getPedOccupiedVehicle(player)
            and not Guard.inGrace(s, "nodamage", now) then
            Guard.flag(player, "combat", "no_damage", nil, { hits = god.hits, window_s = cfg.cb_godmode_window_ms / 1000 })
        end
        god.start, god.hits, god.damage, god.health = now, 0, 0, health
    end
end

local function init()
    for _, p in ipairs(getElementsByType("player")) do snapshotWeapons(p) end
end

Guard.registerModule({ name = "combat", enabledKey = "combat_enabled", init = init, sample = sample })

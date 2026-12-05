--[[
    Mundo y proyectiles.
    - world_property: el cliente activa una propiedad especial (hovercars, aircars, extrajump...)
      que el servidor tiene desactivada. Llega por onPlayerChangesWorldSpecialProperty cuando un
      script de cliente (o código inyectado) llama a setWorldSpecialPropertyEnabled.
    - projectile_no_weapon / projectile_flood: proyectiles creados a pie sin el arma correspondiente
      o en ráfaga. onPlayerProjectileCreation es cancelable: el proyectil no se retransmite.
]]

-- weaponType del proyectil -> armas que lo justifican a pie
local PROJECTILE_SOURCES = {
    [16] = { 16 }, [17] = { 17 }, [18] = { 18 }, [39] = { 39 },
    [19] = { 35, 36 }, [20] = { 36 },
}

addEventHandler("onPlayerChangesWorldSpecialProperty", root, function(property, enabled)
    local cfg = Guard.cfg
    if not cfg.world_enabled or not GuardTables.world_guarded_properties[property] then return end
    local serverValue = isWorldSpecialPropertyEnabled(property)
    if enabled == serverValue then return end

    Guard.flag(source, "world", "world_property", nil, { property = property, enabled = enabled, server = serverValue })
    if cfg.world_resync_property then
        setWorldSpecialPropertyEnabled(property, serverValue)
    end
end)

-- Al lanzar la última granada el arma desaparece del slot casi a la vez que llega el proyectil;
-- se acepta un arma vista en el muestreo de los últimos segundos.
local RECENT_WEAPON_MS = 5000

local function hasProjectileWeapon(player, s, weaponType, now)
    local allowed = PROJECTILE_SOURCES[weaponType]
    if not allowed then return true end
    for _, id in ipairs(allowed) do
        if s.projSeen and s.projSeen[id] and now - s.projSeen[id] <= RECENT_WEAPON_MS then return true end
        for slot = 7, 8 do
            if getPedWeapon(player, slot) == id then return true end
        end
    end
    return false
end

local function sample(player, s, now)
    for slot = 7, 8 do
        local w = getPedWeapon(player, slot)
        if w and w > 0 then
            s.projSeen = s.projSeen or {}
            s.projSeen[w] = now
        end
    end
end

addEventHandler("onPlayerProjectileCreation", root, function(weaponType)
    local cfg = Guard.cfg
    if not cfg.world_enabled then return end
    local s = Guard.getState(source)
    local now = getTickCount()

    if not getPedOccupiedVehicle(source) and not hasProjectileWeapon(source, s, weaponType, now) then
        cancelEvent()
        Guard.flag(source, "world", "projectile_no_weapon", nil, { projectile = weaponType })
        return
    end

    local p = s.proj
    if not p or now - p.start >= 1000 then
        p = { start = now, count = 0 }
        s.proj = p
    end
    p.count = p.count + 1
    if p.count > cfg.proj_max_per_second then
        cancelEvent()
        if p.count == cfg.proj_max_per_second + 1 then
            Guard.flag(source, "world", "projectile_flood", nil, { projectile = weaponType, per_second = p.count })
        end
    end
end)

Guard.registerModule({ name = "world", enabledKey = "world_enabled", sample = sample })

local disparosCooldown = {}   -- Controla spam de notificaciones (5 min)
local disparosBlips = {}      -- Guarda blips activos
local disparosTimers = {}     -- Guarda timers de borrado

local BLIP_ID = 18
local TIEMPO_BORRAR = 5 * 60 * 1000 -- 5 minutos
local COOLDOWN = 5 * 60 * 1000 -- 5 minutos

addEventHandler("onPlayerWeaponFire", root, function()
    
    local arma = getPedWeapon(source)

    -- Armas silenciadas (puedes agregar más)
    local silencedWeapons = {
        [23] = true -- silenced pistol
    }

    if silencedWeapons[arma] then return end

    -- Si está en cooldown no hace nada
    if disparosCooldown[source] and isTimer(disparosCooldown[source]) then
        return
    end

    local x, y, z = getElementPosition(source)

    -- Crear blip
    local blip = createBlip(x, y, z, BLIP_ID)
    setElementVisibleTo(blip, root, false)

    disparosBlips[source] = blip

    -- Hacer visible solo a facciones 13 y 1
    for _, player in ipairs(getElementsByType("player")) do
        if exports.factions:isPlayerInFaction(player, 13) 
        or exports.factions:isPlayerInFaction(player, 1) then
            
            setElementVisibleTo(blip, player, true)


        exports["crp_notify"]:AddDefault(player,"info", "Informacion", "Reporte de disparos detectado en la zona.")
        end
    end

    -- Timer para borrar blip en 5 min
    disparosTimers[source] = setTimer(function(p)
        if isElement(disparosBlips[p]) then
            destroyElement(disparosBlips[p])
        end
        disparosBlips[p] = nil
        disparosTimers[p] = nil
    end, TIEMPO_BORRAR, 1, source)

    -- Cooldown de 5 min para evitar flood
    disparosCooldown[source] = setTimer(function(p)
        disparosCooldown[p] = nil
    end, COOLDOWN, 1, source)

end)

addCommandHandler("limpiardisparos", function(player)
    
    if not exports.factions:isPlayerInFaction(player, 13) 
    and not exports.factions:isPlayerInFaction(player, 1) then
        return
    end

    for k, blip in pairs(disparosBlips) do
        if isElement(blip) then
            destroyElement(blip)
        end
    end

    disparosBlips = {}


        exports["crp_notify"]:AddDefault(player,"info", "Informacion", "Todos los reportes de disparos fueron limpiados.")
end)
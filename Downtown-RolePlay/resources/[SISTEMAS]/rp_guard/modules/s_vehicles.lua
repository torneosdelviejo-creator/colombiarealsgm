--[[
    Vehículos.
    - locked_vehicle_enter: intento de entrar en un vehículo cerrado. La entrada se cancela
      siempre que vh_block_locked = true; el registro solo ocurre tras varios intentos.
    - vehicle_repair: la salud del vehículo que conduce el jugador sube sin que el servidor
      lo haya reparado (fixVehicle / setElementHealth / respawn).
]]

local function vehicleGrace(vehicle)
    if isElement(vehicle) and getElementType(vehicle) == "vehicle" then
        Guard.grantGrace(vehicle, "vhealth")
    end
end

Guard.addHook("fixVehicle", function(origin, vehicle) vehicleGrace(vehicle) end)
Guard.addHook("setElementHealth", function(origin, element) vehicleGrace(element) end)
Guard.addHook("respawnVehicle", function(origin, vehicle) vehicleGrace(vehicle) end)
Guard.addHook("spawnVehicle", function(origin, vehicle) vehicleGrace(vehicle) end)
Guard.addHook("setElementModel", function(origin, element) vehicleGrace(element) end)

addEventHandler("onVehicleRespawn", root, function() vehicleGrace(source) end)

function Guard.registerVehicleRepair(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then return false end
    Guard.grantGrace(vehicle, "vhealth")
    return true
end

addEventHandler("onVehicleStartEnter", root, function(player, seat)
    local cfg = Guard.cfg
    if not cfg.vehicles_enabled or not cfg.vh_block_locked then return end
    if not Guard.isPlayer(player) or not isVehicleLocked(source) then return end
    cancelEvent()
    local s = Guard.getState(player)
    local reached, count = Guard.strike(s, "vh_locked", cfg.vh_locked_window_ms, cfg.vh_locked_strikes, getTickCount())
    if reached then
        Guard.flag(player, "vehicles", "locked_vehicle_enter", nil, {
            model = getElementModel(source), seat = seat, attempts = count,
        })
    end
end)

local function sample(player, s, now)
    local vehicle = getPedOccupiedVehicle(player)
    if not vehicle or getVehicleController(vehicle) ~= player then return end

    local vs = Guard.vehicleState(vehicle)
    local health = getElementHealth(vehicle)
    local recent = vs.lastHealthTick and now - vs.lastHealthTick <= Guard.cfg.sample_interval_ms * 3
    if Guard.hooksInstalled and recent and not Guard.inGrace(vs, "vhealth", now)
        and health - vs.lastHealth > Guard.cfg.vh_repair_threshold then
        Guard.flag(player, "vehicles", "vehicle_repair", nil, {
            model = getElementModel(vehicle), from = vs.lastHealth, to = health,
        })
    end
    vs.lastHealth, vs.lastHealthTick = health, now
end

Guard.registerModule({ name = "vehicles", enabledKey = "vehicles_enabled", sample = sample })

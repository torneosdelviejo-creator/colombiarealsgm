RoboFabricaConfig = {
    x = 1392.781,
    y = 372.605,
    z = 18.773,
    -- Tamaño del rectángulo en el piso (metros). El centro es x, y.
    width = 6.0,
    depth = 4.0,
    rot = 335,
    color = { 220, 40, 40, 110 },
    border = { 255, 80, 80, 220 },
    drawDistance = 80,
    vehicleModel = 579,
    -- Por debajo de esto se considera detenido (misma escala que el freno de mano).
    stopSpeed = 3,
    heightTolerance = 4,
    -- Caja del mapa (objeto GTA 3761) y modelo custom que se carga en las manos.
    crate = {
        model = 3761,
        x = 1365.5,
        y = 384.10000610352,
        z = 20.799999237061,
        radius = 2.5,
        takeDistance = 4,
        customModelId = 51241,
        baseModelId = 2912,
        -- Misma postura que «Sosteniendo caja» en crp_animations.
        bone = 3,
        offset = { 0, 0.391, 0.1, 90, 0, 90 },
        scale = 1,
        bones = {
            [22] = { 60, -30, -70 },
            [23] = { -10, -70, -50 },
            [24] = { 160, 0, 0 },
            [25] = { 0, -10, 0 },
            [32] = { -60, -40, 70 },
            [33] = { 10, -70, 50 },
            [34] = { -160, 0, 0 },
            [35] = { 0, -10, 0 },
        },
        -- extra_clrs_1 .. extra_clrs_38 en la Huntley. La carpa es extra_clrs_v1_1.
        maxCrates = 38,
        loadDistance = 8,
    },
    -- Objeto del mapa donde se baja una caja y queda en las manos.
    drop = {
        model = 3761,
        x = 2658.3188476562,
        y = -1552.9385986328,
        z = 21.175148010254,
        radius = 2.5,
        takeDistance = 4,
    },
    unload = {
        x = 2660.178,
        y = -1572.978,
        z = 13.0,
        width = 6.0,
        depth = 4.0,
        rot = 270.0,
        color = { 40, 110, 220, 110 },
        border = { 80, 170, 255, 220 },
    },
}

function RoboFabrica_vehicleModel(vehicle)
    if not isElement(vehicle) then
        return nil
    end
    local res = getResourceFromName("crp_carrosTex")
    if res and getResourceState(res) == "running" and exports.crp_carrosTex and exports.crp_carrosTex.SkinVeh_getVehicleModel then
        local ok, model = pcall(function()
            return exports.crp_carrosTex:SkinVeh_getVehicleModel(vehicle)
        end)
        if ok and tonumber(model) then
            return tonumber(model)
        end
    end
    return tonumber(getElementModel(vehicle))
end

function RoboFabrica_isHuntley(vehicle)
    if not isElement(vehicle) then
        return false
    end
    local wanted = tonumber(RoboFabricaConfig.vehicleModel) or 579
    if tonumber(getElementModel(vehicle)) == wanted then
        return true
    end
    return RoboFabrica_vehicleModel(vehicle) == wanted
end

function RoboFabrica_crateLimit()
    return tonumber(RoboFabricaConfig.crate and RoboFabricaConfig.crate.maxCrates) or 38
end

function RoboFabrica_isInsideZone(zone, x, y, z)
    local C = RoboFabricaConfig
    if type(zone) ~= "table" then
        return false
    end
    if z and math.abs(z - (tonumber(zone.z) or 0)) > (tonumber(C.heightTolerance) or 4) then
        return false
    end
    local dx, dy = x - zone.x, y - zone.y
    local rad = math.rad(tonumber(zone.rot) or 0)
    local c, s = math.cos(rad), math.sin(rad)
    local lx = dx * c + dy * s
    local ly = -dx * s + dy * c
    local hw = (tonumber(zone.width) or tonumber(C.width) or 6) * 0.5
    local hd = (tonumber(zone.depth) or tonumber(C.depth) or 4) * 0.5
    return math.abs(lx) <= hw and math.abs(ly) <= hd
end

function RoboFabrica_isInside(x, y, z)
    return RoboFabrica_isInsideZone(RoboFabricaConfig, x, y, z)
end

function RoboFabrica_isInsideUnload(x, y, z)
    return RoboFabrica_isInsideZone(RoboFabricaConfig.unload, x, y, z)
end

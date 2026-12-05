PASAJERO579_CFG = {
    -- Modelos permitidos (antes solo 579).
    vehicleModels = { 579, 597 },
    -- Compat: si no hay vehicleModels, usa vehicleModel.
    vehicleModel = 579,

    toggleKey = "p",

    -- Componente al que se pega el pasajero (sigue suspension / movimiento).
    component = "chassis_hi",

    -- Distancia maxima al centro del vehiculo para usar la tecla.
    maxDistance = 8,

    -- Solo permite subir si estas mas cerca de la parte trasera que del frente.
    requireRearSide = true,
    rearDistance = 6,

    -- Offsets relativos a chassis_hi (afinar con /pasajero579pos).
    manualOffset = {
        x = 0.9000,
        y = -3.6000,
        z = 0.8000,
        rx = 0.00,
        ry = 0.00,
        rz = 355.00,
    },

    manualOffset2 = {
        x = -0.8500,
        y = -3.5500,
        z = 0.8500,
        rx = 0.00,
        ry = 0.00,
        rz = 355.00,
        rotationOffset = 355.00,
    },

    maxPassengers = 2,

    -- Offset al bajar, relativo a la posicion montada (mundo).
    detachOffsetFromMount = {
        x = 0.50,
        y = 0.40,
        z = -0.40,
    },

    -- El ped sigue el giro del vehiculo.
    lockRotationToVehicle = true,

    -- Hacia donde mira el ped montado: "forward", "inner", "outer".
    faceDirection = "inner",
    forwardRotationOffset = 90,

    -- Pose de huesos al montar. Exportada desde /boneanim.
    -- Puesto 1 (derecha) = passengerBones
    -- Puesto 2 (izquierda) = passengerBones2 (si no existe, se espeja passengerBones)
    passengerBones = {
		[4] = { -0.9, 8.7, 0.1 },
		[5] = { 3.6, -9.7, -0.9 },
		[21] = { -36.7, 147.5, 97.5 },
		[22] = { -31.9, 1.7, -64.6 },
		[23] = { 1.2, -17.1, 3 },
		[24] = { 112.8, -4.8, -6.9 },
		[25] = { 0, 20.4, 0 },
		[26] = { 0, 47, 0 },
		[31] = { -146, 155, -106 },
		[32] = { 124, 9.8, 4.5 },
		[33] = { -1.5, -71, -4.5 },
		[34] = { -115.1, -0.4, 5.6 },
		[35] = { 0, 22, 0 },
		[36] = { 0, 46.6, 0 },
    },

    passengerBones2 = {
		[4] = { 0.9, 8.7, -0.1 },
		[5] = { -3.6, -9.7, 0.9 },
		[21] = { -50, -41.5, 75 },
		[22] = { -116.5, 12, 9 },
		[23] = { -34, -90, 4.5 },
		[24] = { 115.1, -0.4, -5.6 },
		[25] = { 0, 22, 0 },
		[26] = { 0, 46.6, 0 },
		[31] = { -143.3, -32.5, -82.5 },
		[32] = { 31.9, 1.7, 64.6 },
		[33] = { -1.2, -17.1, -3 },
		[34] = { -112.8, -4.8, 6.9 },
		[35] = { 0, 20.4, 0 },
		[36] = { 0, 47, 0 },
    },

    editorCommand = "pasajero579pos",
    editorMaxDistance = 15,
    editorStepFine = 0.02,
    editorStepNormal = 0.05,
    editorStepCoarse = 0.15,
    editorRotStepFine = 1,
    editorRotStepNormal = 5,
    editorRotStepCoarse = 15,

    camera = {
        viewMode = 0,
        defaultFov = nil,
        clipVehicles = false,
        clipObjects = true,
        clipTerrain = true,
    },
}

function pasajero579IsAllowedModel(model)
    model = tonumber(model)
    if not model then
        return false
    end
    local cfg = PASAJERO579_CFG or {}
    local list = cfg.vehicleModels
    if type(list) == "table" then
        if list[model] == true then
            return true
        end
        for _, id in ipairs(list) do
            if tonumber(id) == model then
                return true
            end
        end
        -- Si la tabla solo tiene flags tipo {[579]=true} sin ipairs
        for k, v in pairs(list) do
            if type(k) == "number" and v == true and k == model then
                return true
            end
        end
        if #list > 0 then
            return false
        end
    end
    return model == (tonumber(cfg.vehicleModel) or 579)
end

PASAJERO_CFG = {
    vehicleModel = 408,
    toggleKey = "p",

    -- Distancia maxima al centro del vehiculo para usar el comando.
    maxDistance = 10,

    -- Solo permite subir si estas mas cerca de la parte trasera que del frente.
    requireRearSide = true,
    rearDistance = 7,

    -- Dejar vacio si ya afinaste manualOffset con /pasajeropos.
    component = "",
    useComponentPosition = false,

    manualOffset = {
        x = 1.3000,
        y = -3.3500,
        z = -0.0800,
    },

    -- Puesto 2 (izquierda). Misma orientacion que puesto 1 (rotationOffset sobre vrz).
    manualOffset2 = {
        x = -1.3000,
        y = -3.3500,
        z = -0.0800,
        rx = 0.00,
        ry = 20.00,
        rz = 0.00,
        rotationOffset = 0,
    },

    maxPassengers = 2,

    -- Offset al bajar, relativo a la posicion montada (calibrado en mundo).
    -- Deseado - montado: (1651.325,-1894.491,24.926) - (1650.894,-1894.875,25.499)
    detachOffsetFromMount = {
        x = 0.4308,
        y = 0.3839,
        z = -0.5729,
    },

    -- El ped sigue el giro del camion. rx/ry/rz del editor no aplican en /pasajero.
    lockRotationToVehicle = true,

    -- Hacia donde mira el ped montado: "forward", "inner" (centro del camion), "outer" (calle).
    faceDirection = "inner",

    -- Ajuste fino extra en grados sobre faceDirection (90, -90, 180, etc.).
    forwardRotationOffset = 90,

    mountObjectModel = 1271,

    -- Pose de huesos al montar (/pasajero). Exportada desde /boneanim.
    passengerBones = {
        [4] = { -3.7, 15, -1.6 },
        [5] = { 0, 5, 29.5 },
        [21] = { 27.3, -167.9, 102 },
        [22] = { 0, 360, -71.6 },
        [23] = { 0, -5.8, 0 },
        [24] = { 96.4, 14.1, -9.1 },
        [25] = { 0.4, 69, -2.1 },
        [26] = { 0, 47, 0 },
        [31] = { 118, -126.9, 273.5 },
        [32] = { 133, 0, 61.5 },
        [33] = { 325.5, 313.5, 0 },
        [34] = { -81, 0.8, -1.9 },
        [35] = { 0, 35.3, 0 },
        [36] = { 0, 46.6, 0 },
    },

    -- Opcional: pose manual puesto izquierdo. Si se omite, se espeja passengerBones.
    -- passengerBones2 = { ... },

    -- Comando para abrir el editor visual de posicion (/pasajeropos).
    editorCommand = "pasajeropos",
    editorMaxDistance = 15,
    editorStepFine = 0.02,
    editorStepNormal = 0.05,
    editorStepCoarse = 0.15,
    editorRotStepFine = 1,
    editorRotStepNormal = 5,
    editorRotStepCoarse = 15,

    -- Camara nativa MTA (mouse normal). clipVehicles=false evita quedar dentro del modelo 408.
    camera = {
        viewMode = 0,
        defaultFov = nil,
        clipVehicles = false,
        clipObjects = true,
        clipTerrain = true,
    },
}

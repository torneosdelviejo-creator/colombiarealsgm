--[[
    Offsets LOCALES para attachElements(maceta, alfombra, x, y, z, ...).
    No son coordenadas de mapa: se aplican sobre la alfombra en cualquier posición/rotación.
    Medidos con alfombra en 2793.417, -1445.4816, -58.161137 (rot 0) y 8 macetas de referencia.
]]

Config = Config or {}

Config.AlfombraVariant = "alfombra"
Config.MacetaVariant = "maceta"
Config.MacetaItemId = 87
Config.ReturnMacetaItemOnRemove = true
Config.MacetaCustomModelId = 51005
Config.PlantCustomModelId = 51000
Config.PlantWeedBaseModelId = 1337
Config.ModelRevealPollMs = 50
Config.ModelRevealTimeoutMs = 8000
Config.TargetProfile = "alfombra"
Config.MaxInteractDistance = 5.0
Config.MaxMacetas = 8
Config.ActionDurationMs = 5000
Config.ActionStandDistance = 0.85
Config.ActionAnimBlock = "BOMBER"
Config.ActionAnimName = "BOM_Plant_Loop"
Config.ActionPlaceLabel = "Colocando maceta..."
Config.ActionRemoveLabel = "Retirando maceta..."

-- Plantar semilla en maceta (target → plantar)
Config.MacetaTargetProfile = "maceta"
Config.PlantItemId = 82
Config.PlantVariant = "plant1"
Config.PlantActionDurationMs = 15000
Config.PlantActionLabel = "Plantando semilla..."
--[[ Offset LOCAL attachElements(planta, maceta, x, y, z).
     Medido: maceta 2807.3491,-1424.4597,-58.736771 | plant1 2807.3049,-1424.4634,-59.353851 (rot 0) ]]
Config.PlantAttachOffset = { x = -0.0442, y = -0.0037, z = -0.61708 }
Config.PlantAttachRot = { rx = 0, ry = 0, rz = 0 }

--[[ Etapas de crecimiento: tras PlantGrowthIntervalMs pasa a la siguiente.
     A partir de plant2 (etapa 2) la maceta pide agua antes del siguiente crecimiento.
     plant2 medido (rot 0): maceta 2866.3186,-1633.2697,11.061021 | plant2 2866.2598,-1633.2684,9.7459898
     plant3 medido (rot 0): maceta 2864.1899,-1642.8276,11.061995 | plant3 2864.1604,-1642.8262,9.7909737 ]]
Config.PlantGrowthIntervalMs = 20000
Config.PlantGrowthStages = {
    { variant = "plant1", modelId = 51000, offset = { x = -0.0442, y = -0.0037, z = -0.61708 } },
    { variant = "plant2", modelId = 51001, offset = { x = -0.0588, y = 0.0013, z = -1.31503 } },
    { variant = "plant3", modelId = 51002, offset = { x = -0.0295, y = 0.0014, z = -1.27102 } },
}
Config.WateringCanEmptyItemId = 181
Config.WateringCanFullItemId = 182
Config.WateringCanMaxUses = 8
Config.WaterActionDurationMs = 8000
Config.WaterActionLabel = "Regando planta..."
Config.PlantSoundFile = "sounds/plantar_semilla.mp3"
Config.HarvestSoundFile = "sounds/cultivar_weed.mp3"
Config.WaterSoundFile = "sounds/regar_planta.mp3"
Config.WaterSoundMaxDistance = 20
Config.WaterSoundVolume = 0.9
Config.WaterSoundBroadcastRadius = 30

Config.ScissorsItemId = 119
Config.ScissorsMaxUses = 8
Config.ScissorsTreatMissingAsMax = true
Config.HarvestReadyIntervalMs = 30000
Config.HarvestRewardItemId = 74
Config.HarvestRewardAmount = 2
Config.HarvestActionDurationMs = 12000
Config.HarvestActionLabel = "Cultivando planta..."

Config.DbTablePlants = "cr_maceta_plantas"
Config.ActionWalkSkipDistance = 0.28
Config.ActionWalkArriveDistance = 0.55
Config.ActionWalkTimeoutMs = 12000
Config.ActionWalkMinMs = 800
Config.ActionWalkMsPerMeter = 400
Config.ActionWalkRotLerp = 5.0
Config.ActionWalkSettleMs = 300
Config.ActionWalkRotSnapDeg = 8.0
Config.ActionWalkDestMaxWaitMs = 1200
Config.ActionCancelKey = "space"
Config.ActionCancelHint = "para cancelar"

-- Colocar/retirar macetas: mismos grupos que admin/duda.lua ALLOWED_ADMIN_GROUPS
Config.MacetaAdminGroups = {
    "Desarrollador",
    "Administrador",
    "EncargadoSupremo",
    "EncargadodeStaff",
}
Config.MacetaAdminDeniedMessage = "Solo el alto mando puede colocar o retirar macetas."

--[[ attach offset: x=derecha, y=adelante, z=arriba (espacio local del objeto alfombra) ]]
Config.MacetaOffsets = {
    { x = 13.6833, y = 9.8207, z = -0.441658 },
    { x = 8.9543,  y = 9.8836, z = -0.449657 },
    { x = 10.6416, y = 9.8725, z = -0.457656 },
    { x = 12.1611, y = 9.8490, z = -0.393661 },
    { x = 13.7737, y = 12.4431, z = -0.465656 },
    { x = 12.2082, y = 12.4551, z = -0.457656 },
    { x = 10.6199, y = 12.5456, z = -0.457656 },
    { x = 9.0371,  y = 12.6216, z = -0.457656 },
}

Config.MacetaRotOffsets = nil

--[[
    Corrección de ejes del modelo alfombra (attach local ≠ mundo).
    Si salen atrás y a la derecha: flipY + nudge negativo en X y positivo en Y.
    Ajusta estos valores en juego hasta que calce.
]]
Config.AttachAxisFix = {
    flipX = false,
    flipY = true,
    swapXY = false,
}

Config.AttachOffsetRotDeg = 0

-- Ajuste fino (metros): si salen a la derecha y atrás, prueba x negativo e y positivo
Config.AttachNudge = {
    x = -11.2,
    y = 11.60,
    z = 1.64,
}

Config.DbTable = "cr_alfombra_macetas"
Config.RestoreDelayMs = 2500
Config.RestoreRetryIntervalMs = 2000
Config.RestoreMaxRetries = 40
Config.RestorePosMatchDistance = 1.75

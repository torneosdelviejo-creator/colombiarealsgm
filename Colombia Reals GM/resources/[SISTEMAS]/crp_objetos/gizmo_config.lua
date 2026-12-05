--[[
    Extensiones del gizmo mejorado.
    Se carga DESPUES de config.lua y solo agrega claves que falten.
    gizmo_usage_guide.lua es documentacion; no se ejecuta como script.
]]

Config = Config or {}
Config.Gizmo = Config.Gizmo or {}

local improvedDefaults = {
    defaultSnappingEnabled = false,
    precisionMultiplier = 0.5,
    autoPrecisionForSmallObjects = true,
    showHudByDefault = false,
    hudPosition = "top-right",
    hudBackgroundAlpha = 200,
    zoomDistanceMultiplier = 3.5,
    zoomMinDistance = 5,
    zoomMaxDistance = 200,
    boundingCheckInterval = 200,
    defaultMode = "translate",
    moveBoostMultiplier = 2.8,
    maxRotateDelta = 12,
}

for key, value in pairs(improvedDefaults) do
    if Config.Gizmo[key] == nil then
        Config.Gizmo[key] = value
    end
end

if Config.Gizmo.moveBoostMultiplier == nil and Config.Gizmo.hudDragBoost then
    Config.Gizmo.moveBoostMultiplier = Config.Gizmo.hudDragBoost
end

if Config.Gizmo.maxRotateDelta == nil and Config.Gizmo.rotateMaxStep then
    Config.Gizmo.maxRotateDelta = Config.Gizmo.rotateMaxStep
end

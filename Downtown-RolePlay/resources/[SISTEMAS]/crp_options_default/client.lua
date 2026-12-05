--[[
  Única fuente para ocultar componentes del HUD nativo (reemplaza ocultarhudv, NombreUbis,
  bucle en crp_hud_pro, Usaboti/c.lua, Velocimetro client "all", etc.).
]]
local HIDDEN_COMPONENTS = {
    "ammo", "weapon", "money", "health", "armour", "clock",
    "vehicle_name", "area_name", "radio", "wanted",
    "breath", -- oxígeno bajo el agua (siempre oculto; si lo muestras en HUD custom, quítalo de aquí)
}

local REFORCE_MS = 2500
local SKIN_CHECK_MS = 500

local lastPedModel = getElementModel(localPlayer)

local function applyHiddenComponents()
    for _, comp in ipairs(HIDDEN_COMPONENTS) do
        pcall(setPlayerHudComponentVisible, comp, false)
    end
end

--- Otros recursos (p. ej. IllegalRace) no deben usar setPlayerHudComponentVisible("all", true);
--- llamar aquí para volver a la configuración del servidor sin reactivar el HUD completo.
function applyNativeHudDefaults()
    applyHiddenComponents()
end

addEvent("crp_options_default:applyHiddenHud", true)
addEventHandler("crp_options_default:applyHiddenHud", root, applyNativeHudDefaults)

addEventHandler("onClientResourceStart", resourceRoot, applyHiddenComponents)
addEventHandler("onClientPlayerSpawn", localPlayer, applyHiddenComponents)
addEventHandler("onClientPlayerWasted", localPlayer, applyHiddenComponents)
addEventHandler("onClientRestore", root, applyHiddenComponents)

addEventHandler("onClientVehicleEnter", root, function(player)
    if player == localPlayer then
        applyHiddenComponents()
    end
end)

addEventHandler("onClientVehicleExit", root, function(player)
    if player == localPlayer then
        applyHiddenComponents()
    end
end)

setTimer(function()
    local m = getElementModel(localPlayer)
    if m ~= lastPedModel then
        lastPedModel = m
        applyHiddenComponents()
    end
end, SKIN_CHECK_MS, 0)

setTimer(applyHiddenComponents, REFORCE_MS, 0)

--[[
  Streaming memory del cliente (MTA 1.6+ / PR #3086).
  El slider de Ajustes suele dejar ~256 MB; con skins/TEXTURAS se llena y crashea/parpadea.
  Subimos por script (bytes). Restaurar: engineStreamingRestoreMemorySize().
]]
local STREAMING_MEMORY_MB = 512

local function applyStreamingMemoryBoost()
    if type(engineStreamingSetMemorySize) ~= "function" then
        return
    end
    local bytes = STREAMING_MEMORY_MB * 1024 * 1024
    local ok = engineStreamingSetMemorySize(bytes)
    if ok then
        local cur = type(engineStreamingGetMemorySize) == "function" and engineStreamingGetMemorySize() or bytes
        outputDebugString(("[crp_options_default] Streaming memory → %d MB (api=%s)"):format(
            math.floor((tonumber(cur) or bytes) / 1024 / 1024),
            tostring(ok)
        ), 3)
    else
        outputDebugString("[crp_options_default] engineStreamingSetMemorySize falló", 2)
    end
end

addEventHandler("onClientResourceStart", resourceRoot, applyStreamingMemoryBoost)
-- Por si el resource arranca antes de que el streamer esté listo
setTimer(applyStreamingMemoryBoost, 1500, 1)

addEvent("radar:activar", true)
addEventHandler("radar:activar", root, function()
	setPlayerHudComponentVisible("radar", true)
end)

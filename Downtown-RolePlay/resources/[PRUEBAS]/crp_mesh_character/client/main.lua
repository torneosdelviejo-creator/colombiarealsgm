local ELEMENT_DATA = "crp_mesh_appearance"

local function decodeAppearance(raw)
    if type(raw) == "table" then
        return raw
    end
    if type(raw) ~= "string" or raw == "" then
        return nil
    end
    local ok, data = pcall(fromJSON, raw)
    if ok and type(data) == "table" then
        return data
    end
    return nil
end

local function getStoredAppearance(player)
    return decodeAppearance(getElementData(player, ELEMENT_DATA))
end

local function applyForPlayer(player)
    if not isElement(player) then
        return
    end
    if not isMeshCharacterModel(getElementModel(player)) then
        Appearance.clear(player)
        return
    end
    local data = getStoredAppearance(player)
    if not data then
        local gender = config.getGenderByModel(getElementModel(player))
        data = Appearance.getDefault(gender)
    end
    Appearance.apply(player, data)
end

local function applyForElement(player, appearanceData)
    if not isElement(player) then
        return
    end
    if appearanceData then
        Appearance.apply(player, appearanceData)
    else
        applyForPlayer(player)
    end
end

--[[
    Cola de re-aplicación por cambio de datos.

    Cada cambio en la tienda llega dos veces (element data + evento apply) y
    cada Appearance.apply rehace todos los shaders del personaje. Aquí se
    descarta la segunda llegada si la apariencia no cambió y se limita a un
    apply cada APPLY_MIN_INTERVAL ms por elemento; el último estado siempre
    se aplica al cerrar la ventana.
]]
local APPLY_MIN_INTERVAL = 150
local applyQueue = {}

local function appearanceSignature(el)
    local raw = getElementData(el, ELEMENT_DATA)
    if type(raw) == "table" then
        raw = toJSON(raw)
    end
    return tostring(getElementModel(el)) .. "|"
        .. tostring(getElementData(el, "mascara") == true) .. "|"
        .. tostring(raw)
end

local function flushApply(el)
    local q = applyQueue[el]
    if not q then
        return
    end
    q.timer = nil
    if not isElement(el) then
        applyQueue[el] = nil
        return
    end
    local sig = appearanceSignature(el)
    if sig == q.lastSig then
        return
    end
    q.lastSig = sig
    q.last = getTickCount()
    applyForPlayer(el)
end

local function requestApply(el)
    local q = applyQueue[el]
    if not q then
        q = { last = 0 }
        applyQueue[el] = q
    end
    if isTimer(q.timer) then
        return
    end
    local wait = q.last + APPLY_MIN_INTERVAL - getTickCount()
    if wait <= 0 then
        flushApply(el)
    else
        q.timer = setTimer(flushApply, math.max(50, wait), 1, el)
    end
end

addEventHandler("onClientElementDestroy", root, function()
    local q = applyQueue[source]
    if q then
        if isTimer(q.timer) then
            killTimer(q.timer)
        end
        applyQueue[source] = nil
    end
end)

addEvent("crp_mesh_character:apply", true)
addEventHandler("crp_mesh_character:apply", root, function(appearanceData)
    if getElementType(source) == "ped" then
        applyForElement(source, appearanceData)
    elseif source == localPlayer then
        requestApply(source)
    end
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName ~= ELEMENT_DATA and dataName ~= "mascara" then
        return
    end
    if getElementType(source) ~= "player" and getElementType(source) ~= "ped" then
        return
    end
    requestApply(source)
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) ~= "player" then
        return
    end
    if not isMeshCharacterModel(getElementModel(source)) then
        return
    end
    setTimer(applyForPlayer, 100, 1, source)
end)

addEventHandler("onClientElementModelChange", root, function()
    if source ~= localPlayer and getElementType(source) ~= "player" then
        return
    end
    setTimer(applyForPlayer, 50, 1, source)
end)

--[[
    Refresco progresivo tras (re)cargar los modelos.

    Al reiniciar el recurso, MTA restaura el modelo original: los peds ya
    streameados conservan la skin GTA por defecto hasta que se les reasigna
    el modelo (igual que hace /changechar). Aquí forzamos ese reemplazo y
    re-aplicamos la apariencia, repartido en el tiempo para no generar picos
    de consumo cuando hay muchos jugadores en pantalla.
]]

local MESH_REFRESH_STEP_MS = 120
local NEUTRAL_MODEL = 0
local refreshTimer

local function forceModelRefresh(el)
    if not isElement(el) then
        return
    end
    local model = getElementModel(el)
    if not isMeshCharacterModel(model) then
        return
    end
    pcall(function()
        setElementModel(el, NEUTRAL_MODEL)
        setElementModel(el, model)
    end)
end

local function collectMeshElements()
    local list = {}
    if isElement(localPlayer) and isMeshCharacterModel(getElementModel(localPlayer)) then
        list[#list + 1] = localPlayer
    end
    for _, pl in ipairs(getElementsByType("player")) do
        if pl ~= localPlayer and isElementStreamedIn(pl) and isMeshCharacterModel(getElementModel(pl)) then
            list[#list + 1] = pl
        end
    end
    for _, pd in ipairs(getElementsByType("ped")) do
        if isElementStreamedIn(pd) and isMeshCharacterModel(getElementModel(pd)) then
            list[#list + 1] = pd
        end
    end
    return list
end

local function refreshAllMeshElements(forceModel, stepMs)
    local elements = collectMeshElements()
    if #elements == 0 then
        return
    end
    if isTimer(refreshTimer) then
        killTimer(refreshTimer)
        refreshTimer = nil
    end

    local delay = tonumber(stepMs) or MESH_REFRESH_STEP_MS
    local i = 0
    local function step()
        i = i + 1
        local el = elements[i]
        if isElement(el) then
            if forceModel then
                forceModelRefresh(el)
                setTimer(function()
                    if isElement(el) then
                        applyForPlayer(el)
                    end
                end, 90, 1)
            else
                applyForPlayer(el)
            end
        end
        if i < #elements then
            refreshTimer = setTimer(step, delay, 1)
        else
            refreshTimer = nil
        end
    end

    step()
end

--- Invocado por loader.lua cuando los DFF/TXD quedan listos.
function onMeshModelsLoaded()
    setTimer(function()
        refreshAllMeshElements(true)
    end, 200, 1)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    --- Respaldo: si los modelos ya estaban cargados (o onMeshModelsLoaded no
    --- llegó a dispararse), re-aplicamos apariencia igualmente, sin picos.
    setTimer(function()
        if isMeshModelsLoaded and isMeshModelsLoaded() then
            refreshAllMeshElements(false)
        end
    end, 2500, 1)
end)

-- Tras alt-tab MTA vacía los render targets (contenido negro) pero el handle
-- sigue vivo. Si solo reaplicamos localPlayer, el resto de customs se ven
-- negros (cabeza/brazos). Invalidamos RTs compartidos y reaplicamos a todos.
addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    Appearance.purgeDeadTextures()
    Appearance.resetDownloadRetries()
    if didClearRenderTargets ~= false then
        Appearance.invalidateRenderTargets()
    end
    setTimer(function()
        -- Paso corto: recuperar skin visible cuanto antes tras volver al juego.
        refreshAllMeshElements(false, 40)
    end, 100, 1)
end)

function applyMeshAppearanceToPed(ped, appearanceData)
    if not isElement(ped) then
        return false
    end
    return Appearance.apply(ped, appearanceData)
end

function clearMeshAppearanceOnPed(ped)
    Appearance.clear(ped)
end

-- Comando de prueba local
addCommandHandler("meshreload", function()
    applyForPlayer(localPlayer)
    outputChatBox("[crp_mesh_character] Apariencia recargada.", 120, 200, 120)
end)

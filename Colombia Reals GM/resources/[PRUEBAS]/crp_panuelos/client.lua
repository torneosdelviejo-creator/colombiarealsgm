--[[
  crp_pañuelos — pantPanuelo.dff/txd
  Textura a tintar/reemplazar: Tex_0007_0 (base negra)
  Bone UI 4 (torso inferior) → crp_attach pelvis2 (= 2)
]]

local MODEL_ID = 1241
local TEXTURE_NAME = "Tex_0007_0"

local DEF = {
    label = "PANT PANUELO",
    model = MODEL_ID,
    txd = "pantPanuelo.txd",
    dff = "pantPanuelo.dff",
    default = { bone = 4, x = -0.010, y = 0.070, z = 0.060, rx = 86.0, ry = -6.0, rz = 180.0 },
}

-- IDs del panel/UI → crp_attach/pAttach
local function mapBoneUiToCrpAttach(uiBone)
    local id = tonumber(uiBone) or 4
    local map = {
        [1] = 5,  -- Cabeza
        [2] = 4,  -- Cuello
        [3] = 3,  -- Torso superior
        [4] = 2,  -- Torso inferior / cintura
        [11] = 35,
        [12] = 25,
    }
    return map[id] or 2
end

local COLOR_PRESETS = {
    negro    = { 20, 20, 20 },
    blanco   = { 245, 245, 245 },
    rojo     = { 220, 40, 40 },
    verde    = { 40, 180, 70 },
    amarillo = { 240, 210, 40 },
    azul     = { 50, 110, 230 },
    rosado   = { 240, 110, 180 },
    morado   = { 150, 70, 210 },
    naranja  = { 240, 140, 40 },
    cyan     = { 60, 210, 220 },
}

local skinOptions = { "default", "1", "2", "3", "4", "5", "6", "7" }

local cfg = {
    bone = DEF.default.bone,
    x = DEF.default.x, y = DEF.default.y, z = DEF.default.z,
    rx = DEF.default.rx, ry = DEF.default.ry, rz = DEF.default.rz,
}

local attached = nil
local color = { r = 255, g = 255, b = 255 }
local skin = "default"
local shaderByObject = {}
local textureByObject = {}
local suppressServerSync = false
local syncTimer = nil
local remoteByPlayer = {}

local function clamp255(v)
    local n = tonumber(v) or 255
    if n < 0 then return 0 end
    if n > 255 then return 255 end
    return math.floor(n + 0.5)
end

local function candidatePaths(name)
    local res = getThisResource()
    local resName = res and getResourceName(res) or "crp_panuelos"
    local list = {
        name,
        ":" .. resName .. "/" .. name,
    }
    -- Por si el recurso se arranco con nombre distinto / encoding raro
    if resName ~= "crp_panuelos" then
        list[#list + 1] = ":crp_panuelos/" .. name
    end
    return list
end

local function tryLoadTXD(name)
    for _, p in ipairs(candidatePaths(name)) do
        -- No depender de fileExists: a veces falla antes de que el cliente indexe el file.
        local txd = engineLoadTXD(p, false)
        if not txd then txd = engineLoadTXD(p, true) end
        if txd then
            return txd, p
        end
    end
    return false, nil
end

local function tryLoadDFF(name)
    for _, p in ipairs(candidatePaths(name)) do
        local dff = engineLoadDFF(p)
        if not dff then dff = engineLoadDFF(p, 0) end
        if not dff then dff = engineLoadDFF(p, DEF.model) end
        if dff then
            return dff, p
        end
    end
    return false, nil
end

local function loadModelAssets()
    local txdElem, txdPath = tryLoadTXD(DEF.txd)
    if txdElem then
        engineImportTXD(txdElem, DEF.model)
        outputDebugString("[PAÑUELO] TXD OK: " .. tostring(txdPath))
    else
        local tried = table.concat(candidatePaths(DEF.txd), " | ")
        outputChatBox("[PAÑUELO] No se pudo cargar TXD. Probado: " .. tried, 255, 120, 80)
        outputChatBox("[PAÑUELO] Usa el recurso ASCII: start crp_panuelos (carpeta sin ñ).", 255, 180, 80)
    end

    if type(engineStreamingRequestModel) == "function" then
        pcall(function()
            engineStreamingRequestModel(DEF.model, true, true)
        end)
    end

    local dffElem, dffPath = tryLoadDFF(DEF.dff)
    if not dffElem then
        local tried = table.concat(candidatePaths(DEF.dff), " | ")
        outputChatBox("[PAÑUELO] No se pudo cargar DFF. Probado: " .. tried, 255, 120, 80)
        return
    end
    outputDebugString("[PAÑUELO] DFF OK: " .. tostring(dffPath))
    if not engineReplaceModel(dffElem, DEF.model, false) then
        outputChatBox("[PAÑUELO] No se pudo reemplazar modelo " .. tostring(DEF.model), 255, 120, 80)
    end
end

local function destroyVisual(obj)
    local sh = shaderByObject[obj]
    if sh and isElement(sh) then destroyElement(sh) end
    shaderByObject[obj] = nil
    local tex = textureByObject[obj]
    if tex and isElement(tex) then destroyElement(tex) end
    textureByObject[obj] = nil
end

local function resolveSkinPath(skinName)
    local s = tostring(skinName or "default")
    if s == "" or s == "default" then return nil end
    local base = s:gsub("[^%w_%-%./]", "")
    local relatives = {
        "pegado_skins/" .. base .. ".png",
        "pegado_skins/" .. base .. ".jpg",
    }
    for _, rel in ipairs(relatives) do
        for _, p in ipairs(candidatePaths(rel)) do
            if fileExists(p) then
                return p
            end
        end
    end
    return nil
end

local function tryCreateSkinTexture(skinName)
    local s = tostring(skinName or "default")
    if s == "" or s == "default" then return nil, nil end
    local base = s:gsub("[^%w_%-%./]", "")
    local relatives = {
        "pegado_skins/" .. base .. ".png",
        "pegado_skins/" .. base .. ".jpg",
    }
    for _, rel in ipairs(relatives) do
        for _, p in ipairs(candidatePaths(rel)) do
            local tex = dxCreateTexture(p, "argb", true, "wrap")
            if tex then
                return tex, p
            end
        end
    end
    return nil, nil
end

local function resourceFilePathSafe(name)
    local res = getThisResource()
    local resName = res and getResourceName(res) or "crp_panuelos"
    return ":" .. resName .. "/" .. name
end

local function tryCreateShader(fileName)
    local shader = dxCreateShader(fileName, 0, 0, false, "object")
    if shader then return shader end
    return dxCreateShader(resourceFilePathSafe(fileName), 0, 0, false, "object")
end

local function applyVisual(obj, r, g, b, skinName)
    if not obj or not isElement(obj) then return end
    destroyVisual(obj)

    if skinName and tostring(skinName) ~= "default" and tostring(skinName) ~= "" then
        local tex = tryCreateSkinTexture(skinName)
        if tex then
            local shader = tryCreateShader("pantPanuelo_image.fx")
            if shader then
                dxSetShaderValue(shader, "gImageTexture", tex)
                engineApplyShaderToWorldTexture(shader, TEXTURE_NAME, obj)
                shaderByObject[obj] = shader
                textureByObject[obj] = tex
                return
            end
            destroyElement(tex)
        end
    end

    -- Tint sobre Tex_0007_0 (base negra → color elegido)
    local shader = tryCreateShader("pantPanuelo_tint.fx")
    if not shader then return end
    dxSetShaderValue(shader, "gColor", clamp255(r) / 255, clamp255(g) / 255, clamp255(b) / 255, 1)
    engineApplyShaderToWorldTexture(shader, TEXTURE_NAME, obj)
    shaderByObject[obj] = shader
end

local function pushSync(enabled)
    if suppressServerSync then return end
    triggerServerEvent(
        "crp_panuelo:updateState", resourceRoot,
        enabled and true or false,
        cfg.bone, cfg.x, cfg.y, cfg.z, cfg.rx, cfg.ry, cfg.rz,
        color.r, color.g, color.b, skin
    )
end

local function queueSync()
    if suppressServerSync then return end
    if syncTimer and isTimer(syncTimer) then killTimer(syncTimer) end
    syncTimer = setTimer(function()
        if attached and isElement(attached) then
            pushSync(true)
        end
    end, 120, 1)
end

local function detachObj(skipSync)
    if not attached or not isElement(attached) then
        attached = nil
        if not skipSync then pushSync(false) end
        return
    end
    if exports.crp_attach and exports.crp_attach.detach then
        pcall(function() exports.crp_attach:detach(attached) end)
    end
    destroyVisual(attached)
    destroyElement(attached)
    attached = nil
    if not skipSync then pushSync(false) end
end

local function attachObj()
    if not exports.crp_attach or not exports.crp_attach.attach then
        outputChatBox("[PAÑUELO] Falta recurso crp_attach iniciado.", 255, 120, 120)
        return false
    end
    detachObj(true)
    local x, y, z = getElementPosition(localPlayer)
    local obj = createObject(DEF.model, x, y, z + 0.25)
    if not obj then return false end
    setElementCollisionsEnabled(obj, false)
    setElementInterior(obj, getElementInterior(localPlayer))
    setElementDimension(obj, getElementDimension(localPlayer))

    local boneCrp = mapBoneUiToCrpAttach(cfg.bone)
    local ok = exports.crp_attach:attach(obj, localPlayer, boneCrp, cfg.x, cfg.y, cfg.z, cfg.rx, cfg.ry, cfg.rz)
    if not ok then
        destroyElement(obj)
        attached = nil
        outputChatBox("[PAÑUELO] No se pudo adjuntar el objeto.", 255, 120, 120)
        return false
    end
    applyVisual(obj, color.r, color.g, color.b, skin)
    attached = obj
    pushSync(true)
    return true
end

local function destroyRemote(player)
    local obj = remoteByPlayer[player]
    if obj and isElement(obj) then
        if exports.crp_attach and exports.crp_attach.detach then
            pcall(function() exports.crp_attach:detach(obj) end)
        end
        destroyVisual(obj)
        destroyElement(obj)
    end
    remoteByPlayer[player] = nil
end

local function spawnRemote(player)
    if not isElement(player) or player == localPlayer then return end
    destroyRemote(player)
    if not getElementData(player, "crp_panuelo:enabled") then return end
    if not exports.crp_attach or not exports.crp_attach.attach then return end

    local boneUi = tonumber(getElementData(player, "crp_panuelo:bone")) or DEF.default.bone
    local boneCrp = mapBoneUiToCrpAttach(boneUi)
    local x = tonumber(getElementData(player, "crp_panuelo:x")) or DEF.default.x
    local y = tonumber(getElementData(player, "crp_panuelo:y")) or DEF.default.y
    local z = tonumber(getElementData(player, "crp_panuelo:z")) or DEF.default.z
    local rx = tonumber(getElementData(player, "crp_panuelo:rx")) or DEF.default.rx
    local ry = tonumber(getElementData(player, "crp_panuelo:ry")) or DEF.default.ry
    local rz = tonumber(getElementData(player, "crp_panuelo:rz")) or DEF.default.rz
    local r = tonumber(getElementData(player, "crp_panuelo:colorR")) or 255
    local g = tonumber(getElementData(player, "crp_panuelo:colorG")) or 255
    local b = tonumber(getElementData(player, "crp_panuelo:colorB")) or 255
    local sk = tostring(getElementData(player, "crp_panuelo:skin") or "default")

    local px, py, pz = getElementPosition(player)
    local obj = createObject(DEF.model, px, py, pz + 0.25)
    if not obj then return end
    setElementCollisionsEnabled(obj, false)
    setElementInterior(obj, getElementInterior(player))
    setElementDimension(obj, getElementDimension(player))
    local ok = exports.crp_attach:attach(obj, player, boneCrp, x, y, z, rx, ry, rz)
    if not ok then
        destroyElement(obj)
        return
    end
    applyVisual(obj, r, g, b, sk)
    remoteByPlayer[player] = obj
end

local function updateRemote(player)
    if not isElement(player) or player == localPlayer then return end
    if not getElementData(player, "crp_panuelo:enabled") then
        destroyRemote(player)
        return
    end
    local obj = remoteByPlayer[player]
    if not obj or not isElement(obj) then
        spawnRemote(player)
        return
    end
    local x = tonumber(getElementData(player, "crp_panuelo:x")) or DEF.default.x
    local y = tonumber(getElementData(player, "crp_panuelo:y")) or DEF.default.y
    local z = tonumber(getElementData(player, "crp_panuelo:z")) or DEF.default.z
    local rx = tonumber(getElementData(player, "crp_panuelo:rx")) or DEF.default.rx
    local ry = tonumber(getElementData(player, "crp_panuelo:ry")) or DEF.default.ry
    local rz = tonumber(getElementData(player, "crp_panuelo:rz")) or DEF.default.rz
    local r = tonumber(getElementData(player, "crp_panuelo:colorR")) or 255
    local g = tonumber(getElementData(player, "crp_panuelo:colorG")) or 255
    local b = tonumber(getElementData(player, "crp_panuelo:colorB")) or 255
    local sk = tostring(getElementData(player, "crp_panuelo:skin") or "default")
    if exports.crp_attach and exports.crp_attach.setPositionOffset then
        exports.crp_attach:setPositionOffset(obj, x, y, z)
        exports.crp_attach:setRotationOffset(obj, rx, ry, rz)
    end
    applyVisual(obj, r, g, b, sk)
end

local function syncLocalFromElementData()
    cfg.bone = tonumber(getElementData(localPlayer, "crp_panuelo:bone")) or DEF.default.bone
    cfg.x = tonumber(getElementData(localPlayer, "crp_panuelo:x")) or DEF.default.x
    cfg.y = tonumber(getElementData(localPlayer, "crp_panuelo:y")) or DEF.default.y
    cfg.z = tonumber(getElementData(localPlayer, "crp_panuelo:z")) or DEF.default.z
    cfg.rx = tonumber(getElementData(localPlayer, "crp_panuelo:rx")) or DEF.default.rx
    cfg.ry = tonumber(getElementData(localPlayer, "crp_panuelo:ry")) or DEF.default.ry
    cfg.rz = tonumber(getElementData(localPlayer, "crp_panuelo:rz")) or DEF.default.rz
    color.r = clamp255(getElementData(localPlayer, "crp_panuelo:colorR") or 255)
    color.g = clamp255(getElementData(localPlayer, "crp_panuelo:colorG") or 255)
    color.b = clamp255(getElementData(localPlayer, "crp_panuelo:colorB") or 255)
    skin = tostring(getElementData(localPlayer, "crp_panuelo:skin") or "default")
    local enabled = getElementData(localPlayer, "crp_panuelo:enabled") and true or false
    suppressServerSync = true
    if enabled then
        if attached and isElement(attached) then
            if exports.crp_attach and exports.crp_attach.setPositionOffset then
                exports.crp_attach:setPositionOffset(attached, cfg.x, cfg.y, cfg.z)
                exports.crp_attach:setRotationOffset(attached, cfg.rx, cfg.ry, cfg.rz)
            end
            applyVisual(attached, color.r, color.g, color.b, skin)
        else
            attachObj()
        end
    else
        detachObj(true)
    end
    suppressServerSync = false
end

local function applyColorArgs(a, b, c)
    local name = tostring(a or ""):lower()
    if COLOR_PRESETS[name] then
        local p = COLOR_PRESETS[name]
        color.r, color.g, color.b = p[1], p[2], p[3]
        skin = "default"
        return true
    end
    if a and b and c then
        color.r, color.g, color.b = clamp255(a), clamp255(b), clamp255(c)
        skin = "default"
        return true
    end
    return false
end

local function cmdPanuelo(_, arg)
    if arg then
        arg = tostring(arg):lower()
        if arg == "on" or arg == "poner" then
            attachObj()
            return
        end
        if arg == "off" or arg == "quitar" then
            detachObj()
            return
        end
    end
    if attached and isElement(attached) then
        detachObj()
        outputChatBox("[PAÑUELO] Quitado.", 200, 200, 200)
    else
        if attachObj() then
            outputChatBox("[PAÑUELO] Equipado. Colores: /panuelocolor rojo | /panuelocolor 255 0 0 | skins: /panueloimg 1", 120, 210, 255)
        end
    end
end

local function cmdPanueloColor(_, a, b, c)
    if not applyColorArgs(a, b, c) then
        outputChatBox("[PAÑUELO] Uso: /panuelocolor rojo|blanco|negro|azul|verde|amarillo|rosado|morado|naranja|cyan", 255, 220, 120)
        outputChatBox("[PAÑUELO] O RGB: /panuelocolor 255 0 0", 255, 220, 120)
        return
    end
    if attached and isElement(attached) then
        applyVisual(attached, color.r, color.g, color.b, skin)
        queueSync()
    end
    outputChatBox(string.format("[PAÑUELO] Color: R %d G %d B %d", color.r, color.g, color.b), 120, 210, 255)
end

local function cmdPanueloImg(_, skinName)
    if not skinName then
        outputChatBox("[PAÑUELO] Uso: /panueloimg 1-7 | default  (archivos en pegado_skins/)", 255, 220, 120)
        return
    end
    local s = tostring(skinName):lower()
    if s == "default" then
        skin = "default"
    else
        local tex = tryCreateSkinTexture(s)
        if not tex then
            outputChatBox("[PAÑUELO] No existe skin '" .. s .. "'. Prueba 1-7 o default. (recurso: crp_panuelos)", 255, 120, 120)
            return
        end
        destroyElement(tex)
        skin = s
    end
    if attached and isElement(attached) then
        applyVisual(attached, color.r, color.g, color.b, skin)
        queueSync()
    end
    outputChatBox("[PAÑUELO] Skin: " .. skin, 120, 210, 255)
end

addCommandHandler("panuelo", cmdPanuelo)
addCommandHandler("pañuelo", cmdPanuelo)
addCommandHandler("panuelocolor", cmdPanueloColor)
addCommandHandler("pañuelocolor", cmdPanueloColor)
addCommandHandler("panueloimg", cmdPanueloImg)
addCommandHandler("pañueloimg", cmdPanueloImg)

addEventHandler("onClientElementDimensionChange", localPlayer, function()
    if attached and isElement(attached) then
        setElementDimension(attached, getElementDimension(localPlayer))
    end
end)

addEventHandler("onClientElementInteriorChange", localPlayer, function()
    if attached and isElement(attached) then
        setElementInterior(attached, getElementInterior(localPlayer))
    end
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if getElementType(source) ~= "player" then return end
    if not string.find(dataName, "crp_panuelo:", 1, true) then return end
    if source == localPlayer then
        syncLocalFromElementData()
        return
    end
    if not isElementStreamedIn(source) then
        destroyRemote(source)
        return
    end
    updateRemote(source)
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" and source ~= localPlayer then
        spawnRemote(source)
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) == "player" then
        destroyRemote(source)
    end
end)

addEventHandler("onClientPlayerQuit", root, function()
    destroyRemote(source)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    if not exports.crp_attach or not exports.crp_attach.attach then
        outputChatBox("[PAÑUELO] Inicia crp_attach para usar el panuelo.", 255, 120, 120)
    end
    -- Delay: el cliente a veces indexa <file> un frame despues del start.
    setTimer(function()
        loadModelAssets()
        for _, p in ipairs(getElementsByType("player")) do
            if p ~= localPlayer and isElementStreamedIn(p) then
                spawnRemote(p)
            end
        end
        syncLocalFromElementData()
    end, 200, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    suppressServerSync = true
    detachObj(true)
    suppressServerSync = false
    if syncTimer and isTimer(syncTimer) then
        killTimer(syncTimer)
        syncTimer = nil
    end
    for player in pairs(remoteByPlayer) do
        destroyRemote(player)
    end
end)

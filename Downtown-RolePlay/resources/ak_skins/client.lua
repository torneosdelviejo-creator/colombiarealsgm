--[[
    Skins AK-47 / M4: mano + objeto de espalda.
    Evento AKSkin.weaponSwitch (server) para que otros vean el camo en mano.
]]

local textureCache = {}
local playerState = {} -- [player] = { key, weap, shaders }
local objectSkinState = {} -- [obj] = { key, shaders, weap }
local shaderPool = {} -- [poolKey] = { shader, refs, idle, texPath }
local shaderPoolKey = {} -- [shader] = poolKey
local modelTexNames = {}
local POOL_IDLE_MS = 60000

local SKIP_TEX = {
    muzzle = true, flash = true, spark = true, smoke = true,
    particle = true, gunflash = true, corona = true, icon = true,
    acog = true, eotech = true, anpeq = true,
}

addEvent("AKSkin.forceRefresh", true)
addEvent("AKSkin.weaponSwitch", true)
addEvent("ArmasEspalda.weaponObject")
addEvent("ArmasEspalda.weaponObjectGone")

local function isFxTexture(name)
    local n = tostring(name or ""):lower()
    if n == "" or n == "dxt1" or n == "dxt3" or n == "dxt5" then
        return true
    end
    for skip in pairs(SKIP_TEX) do
        if n:find(skip, 1, true) then
            return true
        end
    end
    return false
end

local function getCachedTexture(path)
    local tex = textureCache[path]
    if tex and isElement(tex) then
        return tex
    end
    if not fileExists(path) then
        return nil
    end
    tex = dxCreateTexture(path, "argb", false, "clamp") or dxCreateTexture(path, "dxt5", false, "clamp") or dxCreateTexture(path)
    if tex then
        textureCache[path] = tex
    end
    return tex
end

local function textureNamesForModel(model)
    local cached = modelTexNames[model]
    if cached then
        return cached
    end
    if engineGetModelTextureNames then
        local names = engineGetModelTextureNames(tostring(model))
        if type(names) == "table" and #names > 0 then
            local out, seen = {}, {}
            for i = 1, #names do
                local n = names[i]
                if n and not isFxTexture(n) then
                    local k = tostring(n):lower()
                    if not seen[k] then
                        seen[k] = true
                        out[#out + 1] = n
                    end
                end
            end
            if #out > 0 then
                modelTexNames[model] = out
                return out
            end
        end
    end
    if model == AKSKIN.MODEL_M4 then
        return AKSKIN.M4_TEXTURES
    end
    return AKSKIN.TEXTURES
end

local function skinKeyForWeapon(player, weaponId)
    if weaponId == AKSKIN.WEAPON_M4 then
        return tostring(getElementData(player, AKSKIN.DATA_M4) or "default")
    end
    if weaponId == AKSKIN.WEAPON_ID then
        return tostring(getElementData(player, AKSKIN.DATA_KEY) or "default")
    end
    return "default"
end

local function modelForWeapon(weaponId)
    if weaponId == AKSKIN.WEAPON_M4 then
        return AKSKIN.MODEL_M4
    end
    return AKSKIN.MODEL_ID
end

local function releaseShader(shader)
    local pk = shaderPoolKey[shader]
    local entry = pk and shaderPool[pk]
    if not entry then
        if isElement(shader) then
            destroyElement(shader)
        end
        return
    end
    entry.refs = math.max(0, entry.refs - 1)
    if entry.refs == 0 then
        entry.idle = getTickCount()
    end
end

local function destroyShaders(map, entity)
    if not map then
        return
    end
    for texName, shader in pairs(map) do
        if isElement(shader) then
            if isElement(entity) then
                pcall(engineRemoveShaderFromWorldTexture, shader, texName, entity)
            end
            releaseShader(shader)
        end
    end
end

local function destroyPlayerState(player)
    local st = playerState[player]
    if not st then
        return
    end
    destroyShaders(st.shaders, player)
    playerState[player] = nil
end

function AKSkin_clearObjectSkin(obj)
    local st = objectSkinState[obj]
    if not st then
        return
    end
    destroyShaders(st.shaders, obj)
    objectSkinState[obj] = nil
end

local function bindShader(shader, texName, entity)
    if not isElement(shader) or not isElement(entity) then
        return false
    end
    local ok, res = pcall(engineApplyShaderToWorldTexture, shader, texName, entity, false)
    if ok and res then
        return true
    end
    ok, res = pcall(engineApplyShaderToWorldTexture, shader, texName, entity)
    return ok and res == true
end

local function tryCreateShader(...)
    local ok, shader = pcall(dxCreateShader, ...)
    if ok and isElement(shader) then
        return shader
    end
    if isElement(shader) then
        destroyElement(shader)
    end
    return nil
end

local function makeShader(tex, types, key)
    -- MTA solo acepta world/ped/vehicle/object/other/all. "weapon" tira warning.
    -- layered=false: reemplaza la textura (layered la deja oscura).
    local shader = tryCreateShader(AKSkin_asset("shader.fx"), 1, 0, false, types)
        or tryCreateShader(AKSkin_asset("shader.fx"), 0, 0, false, types)
        or tryCreateShader(AKSkin_asset("shader.fx"), 1, 0, false)
        or tryCreateShader(AKSkin_asset("shader.fx"))
    if not shader then
        return nil
    end
    dxSetShaderValue(shader, "gTexture", tex)
    pcall(dxSetShaderValue, shader, "gTexture0", tex)
    local bright = 1.08
    if key == "blanco" then
        bright = 0.72
    elseif key == "rosa" then
        bright = 0.78
    elseif key == "vaca" then
        bright = 0.84
    elseif key == "ojos" then
        bright = 0.90
    elseif key == "boss" then
        bright = 0.92
    elseif key == "juguete" or key == "juguete2" then
        bright = 0.92
    end
    pcall(dxSetShaderValue, shader, "gBrightness", bright)
    return shader
end

local function acquireShader(texPath, texName, types, key)
    local pk = key .. "|" .. texName .. "|" .. types
    local entry = shaderPool[pk]
    if entry and isElement(entry.shader) then
        entry.refs = entry.refs + 1
        return entry.shader
    end
    local tex = getCachedTexture(texPath)
    if not tex then
        return nil
    end
    local shader = makeShader(tex, types, key)
    if not shader then
        return nil
    end
    shaderPool[pk] = { shader = shader, refs = 1, idle = 0, texPath = texPath }
    shaderPoolKey[shader] = pk
    return shader
end

local function buildShaders(entity, key, model, forObject)
    local skin = AKSkin_byKey(key)
    if not skin or skin.id == 0 then
        return nil
    end
    local shaders = {}
    local names = textureNamesForModel(model)
    local typeList = forObject and { "object,other", "object" } or { "ped" }
    for i = 1, #names do
        local texName = names[i]
        local texPath = AKSkin_texPath(skin.key, texName)
        for t = 1, #typeList do
            local shader = acquireShader(texPath, texName, typeList[t], skin.key)
            if shader then
                if bindShader(shader, texName, entity) then
                    shaders[texName] = shader
                    break
                end
                releaseShader(shader)
            end
        end
    end
    return shaders
end

-- Nunca quitar y volver a aplicar el mismo shader a la misma entidad en el mismo frame: MTA se queda con el "quitar".
local function rebindShaders(map, entity)
    if not map or not isElement(entity) then
        return
    end
    for texName, shader in pairs(map) do
        if isElement(shader) then
            bindShader(shader, texName, entity)
        end
    end
end

local function swapShaders(oldMap, newMap, entity)
    if not oldMap then
        return
    end
    newMap = newMap or {}
    for texName, shader in pairs(oldMap) do
        if isElement(shader) then
            if newMap[texName] ~= shader and isElement(entity) then
                pcall(engineRemoveShaderFromWorldTexture, shader, texName, entity)
            end
            releaseShader(shader)
        end
    end
end

local function collectIdleShaders()
    local now = getTickCount()
    local texInUse = {}
    for pk, entry in pairs(shaderPool) do
        if not isElement(entry.shader) then
            shaderPool[pk] = nil
        elseif entry.refs <= 0 and now - entry.idle > POOL_IDLE_MS then
            shaderPoolKey[entry.shader] = nil
            destroyElement(entry.shader)
            shaderPool[pk] = nil
        else
            texInUse[entry.texPath] = true
        end
    end
    for path, tex in pairs(textureCache) do
        if not texInUse[path] then
            if isElement(tex) then
                destroyElement(tex)
            end
            textureCache[path] = nil
        end
    end
end
setTimer(collectIdleShaders, 20000, 0)

function AKSkin_setObjectSkin(obj, key, weaponId, force)
    if not isElement(obj) then
        return false
    end
    local model = getElementModel(obj)
    if weaponId == AKSKIN.WEAPON_M4 then
        model = AKSKIN.MODEL_M4
    elseif weaponId == AKSKIN.WEAPON_ID then
        model = AKSKIN.MODEL_ID
    end
    local skin = AKSkin_byKey(key)
    if not skin or skin.id == 0 then
        AKSkin_clearObjectSkin(obj)
        return true
    end
    local st = objectSkinState[obj]
    if st and st.key == skin.key and st.weap == weaponId then
        if force then
            rebindShaders(st.shaders, obj)
        end
        return true
    end
    local shaders = buildShaders(obj, skin.key, model, true) or {}
    swapShaders(st and st.shaders, shaders, obj)
    objectSkinState[obj] = { key = skin.key, shaders = shaders, weap = weaponId }
    return true
end

local function playerHoldingRifle(player)
    if not isElement(player) then
        return 0
    end
    local w = getPedWeapon(player)
    if w == AKSKIN.WEAPON_ID or w == AKSKIN.WEAPON_M4 then
        return w
    end
    -- Tras restart, getPedWeapon() a veces queda en 0 hasta un switch; el slot 5 sigue siendo rifles.
    if getPedWeaponSlot(player) == 5 then
        local w5 = getPedWeapon(player, 5)
        if w5 == AKSKIN.WEAPON_ID or w5 == AKSKIN.WEAPON_M4 then
            return w5
        end
        local dAk = getElementData(player, AKSKIN.DATA_KEY)
        if dAk and dAk ~= false and tostring(dAk) ~= "default" then
            return AKSKIN.WEAPON_ID
        end
        local dM4 = getElementData(player, AKSKIN.DATA_M4)
        if dM4 and dM4 ~= false and tostring(dM4) ~= "default" then
            return AKSKIN.WEAPON_M4
        end
    end
    return 0
end

local function applySkinToPlayer(player, rebind)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if player ~= localPlayer and not isElementStreamedIn(player) then
        destroyPlayerState(player)
        return
    end

    local weap = playerHoldingRifle(player)
    if weap == 0 then
        destroyPlayerState(player)
        return
    end

    local key = skinKeyForWeapon(player, weap)
    local skin = AKSkin_byKey(key)
    if not skin or skin.id == 0 then
        destroyPlayerState(player)
        return
    end

    local st = playerState[player]
    if st and st.key == skin.key and st.weap == weap and st.shaders then
        if rebind then
            rebindShaders(st.shaders, player)
        end
        return
    end

    local shaders = buildShaders(player, skin.key, modelForWeapon(weap), false) or {}
    swapShaders(st and st.shaders, shaders, player)
    playerState[player] = { key = skin.key, weap = weap, shaders = shaders }
end

local function applyBackObject(player, obj, weaponId)
    if not isElement(player) or not isElement(obj) then
        return
    end
    if weaponId ~= AKSKIN.WEAPON_ID and weaponId ~= AKSKIN.WEAPON_M4 then
        return
    end
    AKSkin_setObjectSkin(obj, skinKeyForWeapon(player, weaponId), weaponId)
end

local function refreshBackFromExport(onlyPlayer)
    local res = getResourceFromName("armas-espalda")
    if not res or getResourceState(res) ~= "running" or not exports["armas-espalda"] then
        return
    end
    if not exports["armas-espalda"].getPlayerBackObjects then
        return
    end
    local function applyList(p)
        local ok, list = pcall(function()
            return exports["armas-espalda"]:getPlayerBackObjects(p)
        end)
        if not ok or type(list) ~= "table" then
            return
        end
        for n = 1, #list do
            local row = list[n]
            if type(row) == "table" and isElement(row.obj) then
                applyBackObject(p, row.obj, tonumber(row.weapon) or 0)
            end
        end
    end
    if isElement(onlyPlayer) then
        applyList(onlyPlayer)
        return
    end
    local players = getElementsByType("player", root, true)
    for i = 1, #players do
        applyList(players[i])
    end
end

local function refreshAll()
    applySkinToPlayer(localPlayer)
    local players = getElementsByType("player", root, true)
    for i = 1, #players do
        applySkinToPlayer(players[i])
    end
end

local function forceRebuildAll()
    for p, st in pairs(playerState) do
        rebindShaders(st.shaders, p)
    end
    for o, st in pairs(objectSkinState) do
        rebindShaders(st.shaders, o)
    end
    refreshAll()
    refreshBackFromExport()
end

local function reapplySoon(player, delay)
    if not isElement(player) then
        return
    end
    applySkinToPlayer(player, true)
    setTimer(function(p)
        if isElement(p) then
            applySkinToPlayer(p, true)
        end
    end, delay or 80, 1, player)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    local delays = { 200, 700, 1400, 2800 }
    for i = 1, #delays do
        setTimer(function()
            if isElement(localPlayer) and getPedWeaponSlot(localPlayer) == 5 then
                pcall(setPedWeaponSlot, localPlayer, 5)
            end
            refreshAll()
            refreshBackFromExport()
        end, delays[i], 1)
    end
end)

addEventHandler("onClientResourceStart", root, function(res)
    local name = getResourceName(res)
    if name == "armas-espalda" or name == "crp_misc_v2" then
        setTimer(refreshBackFromExport, 350, 1)
    end
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName ~= AKSKIN.DATA_KEY and dataName ~= AKSKIN.DATA_M4 then
        return
    end
    if getElementType(source) ~= "player" then
        return
    end
    reapplySoon(source, 50)
    refreshBackFromExport(source)
end)

addEventHandler("AKSkin.weaponSwitch", root, function()
    if not isElement(source) or getElementType(source) ~= "player" then
        return
    end
    reapplySoon(source, 60)
end)

addEventHandler("onClientPlayerWeaponSwitch", root, function()
    reapplySoon(source, 80)
end)

setTimer(function()
    local list = getElementsByType("player", root, true)
    for i = 1, #list do
        local p = list[i]
        local w = playerHoldingRifle(p)
        local st = playerState[p]
        if w == 0 then
            if st then
                destroyPlayerState(p)
            end
        else
            local key = skinKeyForWeapon(p, w)
            if not st or st.weap ~= w or st.key ~= key then
                applySkinToPlayer(p)
            end
        end
    end
end, 350, 0)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" then
        applySkinToPlayer(source)
        refreshBackFromExport(source)
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) == "player" then
        destroyPlayerState(source)
    end
end)

addEventHandler("onClientPlayerQuit", root, function()
    destroyPlayerState(source)
end)

addEventHandler("AKSkin.forceRefresh", root, function()
    if getElementType(source) == "player" then
        applySkinToPlayer(source, true)
        refreshBackFromExport(source)
    else
        refreshAll()
        refreshBackFromExport()
    end
end)

addEventHandler("ArmasEspalda.weaponObject", root, function(player, obj, weaponId)
    applyBackObject(player, obj, tonumber(weaponId) or 0)
end)

addEventHandler("ArmasEspalda.weaponObjectGone", root, function(_, obj)
    AKSkin_clearObjectSkin(obj)
end)

addEventHandler("onClientRestore", root, function()
    forceRebuildAll()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for player in pairs(playerState) do
        destroyPlayerState(player)
    end
    for obj in pairs(objectSkinState) do
        AKSkin_clearObjectSkin(obj)
    end
    for pk, entry in pairs(shaderPool) do
        if isElement(entry.shader) then
            destroyElement(entry.shader)
        end
        shaderPool[pk] = nil
    end
    for path, tex in pairs(textureCache) do
        if isElement(tex) then
            destroyElement(tex)
        end
        textureCache[path] = nil
    end
end)

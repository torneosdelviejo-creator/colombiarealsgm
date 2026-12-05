--[[
    Apariencia por material (world texture name = nombre de mesh en el DFF).
    Cara: facetextures se componen sobre body.head (no son meshes separados).
    Sin archivos .fx externos: shader replace inline.
]]

Appearance = {}

local REPLACE_SHADER = [[
    texture tex;
    technique replace {
        pass P0 {
            Texture[0] = tex;
        }
    }
]]

local HEAD_RT_SIZE = 512

local hiddenTexture
local textureCache = {}
local playerState = {}

--- Reintentos por descarga pendiente ------------------------------------
-- En el primer ingreso, los PNG del recurso pueden no haberse descargado
-- todavía cuando se aplica la apariencia: fileExists devuelve false y la
-- prenda no se pinta. En vez de spamear warnings, marcamos "pendiente" y
-- reintentamos aplicar hasta que los archivos existan (o se agoten intentos).
local RETRY_MAX = 18
local RETRY_DELAY = 400
local retryState = {}
local applyPendingDownload = false
local applyLogMissing = false

local function noteMissingAsset(path)
    applyPendingDownload = true
    if applyLogMissing then
        outputDebugString(
            "[crp_mesh_character] Textura no encontrada: " .. tostring(path)
                .. " (¿faltan assets en assets/textures/?)",
            2
        )
    end
end

local function clearRetry(player)
    local st = retryState[player]
    if st then
        if isTimer(st.timer) then
            killTimer(st.timer)
        end
        retryState[player] = nil
    end
end

local function getHiddenTexture()
    if isElement(hiddenTexture) then
        return hiddenTexture
    end
    hiddenTexture = dxCreateTexture(1, 1, "argb")
    if isElement(hiddenTexture) then
        dxSetTexturePixels(hiddenTexture, string.char(0, 0, 0, 0))
    end
    return hiddenTexture
end

-- Caché de existencia POSITIVA: un PNG que ya se descargó no desaparece, así
-- que una vez confirmado no volvemos a llamar fileExists (evita miles de
-- llamadas a disco cuando muchos jugadores hacen apply a la vez).
local existsCache = {}
local missingUntil = {}
local function pathExists(path)
    if not path then
        return false
    end
    if existsCache[path] then
        return true
    end
    local untilTick = missingUntil[path]
    if untilTick and getTickCount() < untilTick then
        return false
    end
    if fileExists(path) then
        existsCache[path] = true
        missingUntil[path] = nil
        return true
    end
    missingUntil[path] = getTickCount() + 1200
    return false
end

local function getTexture(imagePath)
    if not imagePath then
        return nil
    end
    local entry = textureCache[imagePath]
    if entry and isElement(entry) then
        return entry
    end
    -- Entrada muerta tras device lost / fallo previo.
    if entry then
        textureCache[imagePath] = nil
    end
    if not pathExists(imagePath) then
        return nil
    end
    -- Sin mipmaps: se aplican a tamaño real sobre el ped y los mipmaps
    -- duplican el uso de VRAM, provocando "dxCreateTexture ... out of memory"
    -- al probar muchas prendas/pieles en una sesión.
    local tex = dxCreateTexture(imagePath, "argb", false, "clamp")
    if isElement(tex) then
        textureCache[imagePath] = tex
        return tex
    end
    -- fileExists pasó pero GPU no materializó: forzar reintento de apply.
    applyPendingDownload = true
    return nil
end

local function ensurePlayerState(player)
    if not playerState[player] then
        playerState[player] = { materials = {}, headKey = nil }
    end
    return playerState[player]
end

local function removeMaterial(player, material)
    local state = playerState[player]
    if not state then
        return
    end
    local sh = state.materials[material]
    if not sh then
        return
    end
    state.materials[material] = nil
    if isElement(sh) then
        engineRemoveShaderFromWorldTexture(sh, material, player)
        -- Los shaders se COMPARTEN entre materiales que usan la misma textura
        -- (piel agrupada por tono, ocultado masivo con una sola textura
        -- transparente). Solo destruimos el shader cuando ya no lo usa ningún
        -- otro material: así cada apply crea ~10 shaders en vez de ~80.
        for _, other in pairs(state.materials) do
            if other == sh then
                return
            end
        end
        destroyElement(sh)
    end
end

--- Aplica UNA textura a VARIOS materiales con un ÚNICO shader compartido.
--- dxCreateShader es lo caro; compartirlo entre materiales con la misma
--- textura reduce drásticamente el coste de Lua por apply.
local function applyTextureToMaterials(player, materials, tex)
    if not isElement(player) or not isElement(tex) or type(materials) ~= "table" then
        return false
    end

    for _, material in ipairs(materials) do
        removeMaterial(player, material)
    end

    local sh = dxCreateShader(REPLACE_SHADER, 0, 0, false, "ped")
    if not isElement(sh) then
        return false
    end
    dxSetShaderValue(sh, "tex", tex)

    local state = ensurePlayerState(player)
    local applied = false
    for _, material in ipairs(materials) do
        if material and material ~= "" and material ~= "0"
            and engineApplyShaderToWorldTexture(sh, material, player) then
            state.materials[material] = sh
            applied = true
        end
    end

    if not applied then
        destroyElement(sh)
    end
    return applied
end

local function applyTextureToMaterial(player, material, tex)
    if not material or material == "" then
        return false
    end
    return applyTextureToMaterials(player, { material }, tex)
end

local function applyToMaterial(player, material, imagePath, useHidden)
    if not isElement(player) or not material or material == "" or material == "0" then
        return false
    end

    local tex
    if useHidden then
        tex = getHiddenTexture()
    else
        tex = getTexture(imagePath)
    end
    if not isElement(tex) then
        return false
    end
    return applyTextureToMaterial(player, material, tex)
end

--- Oculta MUCHOS materiales de una vez con un solo shader transparente.
local function hideMaterials(player, materials)
    local seen, list = {}, {}
    for _, m in ipairs(materials) do
        if m and m ~= "" and m ~= "0" and not seen[m] then
            seen[m] = true
            list[#list + 1] = m
        end
    end
    if #list == 0 then
        return
    end
    applyTextureToMaterials(player, list, getHiddenTexture())
end

local function applyClothing(player, gender, modelName, texId)
    if not modelName or modelName == "0" or tonumber(texId) == nil or tonumber(texId) <= 0 then
        return false
    end

    local path = config.clothingTexturePath(gender, modelName, texId)
    if not pathExists(path) then
        noteMissingAsset(path)
        return false
    end

    local tex = getTexture(path)
    if not isElement(tex) then
        return false
    end

    local materials = config.getClothingMaterials(gender, modelName)
    local applied = applyTextureToMaterials(player, materials, tex)

    if not applied then
        outputDebugString(
            "[crp_mesh_character] No se pudo aplicar " .. modelName
                .. " (materiales: " .. table.concat(materials, ", ") .. ")",
            2
        )
    end

    return applied
end

--- Aplica el tono de piel SOLO a los materiales visibles, agrupados por
--- textura (un shader por variante en vez de uno por material).
local function applySkintoneVisible(player, gender, skintone, hidden)
    local list = config.skintone[gender]
    if not list then
        return
    end
    hidden = hidden or {}

    local groups, order = {}, {}
    for _, row in ipairs(list) do
        local material, variant = row[2], row[3]
        if material ~= config.faceHeadMaterial and not hidden[material] then
            local path = config.bodyTexturePath(gender, skintone, variant)
            local g = groups[path]
            if not g then
                g = {}
                groups[path] = g
                order[#order + 1] = path
            end
            g[#g + 1] = material
        end
    end

    for _, path in ipairs(order) do
        if pathExists(path) then
            local tex = getTexture(path)
            if isElement(tex) then
                applyTextureToMaterials(player, groups[path], tex)
            else
                -- Piel negra típica: PNG en disco pero textura no creada aún.
                applyPendingDownload = true
            end
        else
            noteMissingAsset(path)
        end
    end
end

--- Render targets de cabeza COMPARTIDOS -----------------------------------
-- La cara compuesta (base de piel + overlays + tatuaje de cabeza) es idéntica
-- para todos los jugadores con la misma piel/cara. En vez de crear un RT
-- 512x512 por jugador (≈1 MB c/u → 100 MB con 100 jugadores) compartimos uno
-- solo por combinación y llevamos un contador de referencias.
local headRTCache = {}

local function headCompositionKey(gender, skintone, face, tattoos)
    local parts = { gender, tostring(skintone) }
    for _, layer in ipairs(config.faceLayers) do
        parts[#parts + 1] = tostring((face and tonumber(face[layer])) or 0)
    end
    local ht = config.collectHeadTattooOverlays(gender, tattoos)
    if type(ht) == "table" then
        for _, p in ipairs(ht) do
            parts[#parts + 1] = p
        end
    end
    return table.concat(parts, "|")
end

local function releaseHeadRTKey(key)
    local entry = key and headRTCache[key]
    if not entry then
        return
    end
    entry.refs = entry.refs - 1
    if entry.refs <= 0 then
        if isElement(entry.rt) then
            destroyElement(entry.rt)
        end
        headRTCache[key] = nil
    end
end

--- Suelta el RT compartido que tuviera el jugador (si lo hubiera).
local function destroyHeadRT(player)
    local state = playerState[player]
    if state and state.headKey then
        releaseHeadRTKey(state.headKey)
        state.headKey = nil
    end
end

--- Obtiene (o compone la primera vez) el RT compartido para esta combinación.
local function acquireHeadRT(gender, skintone, face, tattoos, basePath)
    local key = headCompositionKey(gender, skintone, face, tattoos)
    local entry = headRTCache[key]
    if entry and isElement(entry.rt) then
        entry.refs = entry.refs + 1
        return entry.rt, key
    end

    local baseTex = getTexture(basePath)
    if not isElement(baseTex) then
        return nil
    end

    -- RT SIN canal alfa: el material body.head se renderiza en la pasada
    -- opaca. Con alfa aparecen artefactos de profundidad (se ve "a través"
    -- de la cabeza / barba en ciertos ángulos).
    local rt = dxCreateRenderTarget(HEAD_RT_SIZE, HEAD_RT_SIZE, false)
    if not isElement(rt) then
        return nil
    end

    dxSetRenderTarget(rt, true)
    dxDrawImage(0, 0, HEAD_RT_SIZE, HEAD_RT_SIZE, baseTex, 0, 0, 0, tocolor(255, 255, 255, 255), false)

    for _, layer in ipairs(config.faceLayers) do
        local texId = tonumber(face and face[layer]) or 0
        if texId > 0 then
            local overlay = getTexture(config.faceTexturePath(gender, layer, texId))
            if isElement(overlay) then
                dxDrawImage(0, 0, HEAD_RT_SIZE, HEAD_RT_SIZE, overlay, 0, 0, 0, tocolor(255, 255, 255, 255), false)
            end
        end
    end

    local headTattooPaths = config.collectHeadTattooOverlays(gender, tattoos)
    if type(headTattooPaths) == "table" then
        for _, headTattooPath in ipairs(headTattooPaths) do
            local headTattoo = getTexture(headTattooPath)
            if isElement(headTattoo) then
                dxDrawImage(0, 0, HEAD_RT_SIZE, HEAD_RT_SIZE, headTattoo, 0, 0, 0, tocolor(255, 255, 255, 255), false)
            end
        end
    end

    dxSetRenderTarget()

    headRTCache[key] = { rt = rt, refs = 1 }
    return rt, key
end

local function hasFaceOverlays(face)
    if type(face) ~= "table" then
        return false
    end
    for _, layer in ipairs(config.faceLayers) do
        if (tonumber(face[layer]) or 0) > 0 then
            return true
        end
    end
    return false
end

local function hasHeadTattoo(gender, tattoos)
    return config.collectHeadTattooOverlays(gender, tattoos) ~= nil
end

local function rebuildHeadFace(player, gender, skintone, face, tattoos)
    local headMaterial = config.faceHeadMaterial
    local variant = config.getHeadBodyVariant(gender)
    local basePath = config.bodyTexturePath(gender, skintone, variant)
    if not pathExists(basePath) then
        noteMissingAsset(basePath)
        return false
    end

    -- Suelta el RT compartido anterior antes de recomponer/cambiar.
    destroyHeadRT(player)

    -- Sin overlays faciales ni tatuaje de cabeza: textura directa (sin RT).
    if not hasFaceOverlays(face) and not hasHeadTattoo(gender, tattoos) then
        return applyToMaterial(player, headMaterial, basePath, false)
    end

    local rt, key = acquireHeadRT(gender, skintone, face, tattoos, basePath)
    if not isElement(rt) then
        return applyToMaterial(player, headMaterial, basePath, false)
    end

    ensurePlayerState(player).headKey = key
    return applyTextureToMaterial(player, headMaterial, rt)
end

local function collectHiddenParts(gender, appearance)
    local hidden = {}
    local function mark(list)
        if not list then return end
        for _, material in ipairs(list) do
            if material ~= "" then
                hidden[material] = true
            end
        end
    end

    local desct = config.desctbody[gender] or {}
    for _, slotName in ipairs(config.slots) do
        local slot = appearance[slotName]
        if type(slot) == "table" and slot.model and slot.model ~= "0" then
            mark(desct[slot.model])
        end
    end
    return hidden
end

local function normalizeAppearance(gender, data)
    local out = {}
    local defaults = config.defaults[gender] or {}
    out.gender = gender
    out.skintone = tonumber(data and data.skintone) or defaults.skintone or 1
    out.face = {}

    if type(data) == "table" and type(data.face) == "table" then
        for k, v in pairs(data.face) do
            out.face[k] = tonumber(v) or 0
        end
    elseif defaults.face then
        for k, v in pairs(defaults.face) do
            out.face[k] = tonumber(v) or 0
        end
    end

    for _, slotName in ipairs(config.slots) do
        local slot = type(data) == "table" and data[slotName]
        if type(slot) == "table" then
            out[slotName] = {
                model = tostring(slot.model or slot[1] or "0"),
                tex = tonumber(slot.tex or slot[2]) or 0,
            }
        elseif defaults[slotName] then
            out[slotName] = {
                model = defaults[slotName].model,
                tex = defaults[slotName].tex,
            }
        else
            out[slotName] = { model = "0", tex = 0 }
        end
    end

    if type(data) == "table" and type(data.tattoos) == "table" then
        out.tattoos = data.tattoos
    end

    return config.sanitizeAppearance(gender, out)
end

function Appearance.clear(player)
    if not isElement(player) then
        return
    end
    local state = playerState[player]
    if not state then
        return
    end
    -- No cancelamos aquí el retry: Appearance.apply llama a clear al inicio y
    -- necesitamos conservar el contador de intentos entre reintentos.
    for material in pairs(state.materials) do
        removeMaterial(player, material)
    end
    destroyHeadRT(player)
    if MeshTattoos and MeshTattoos.clear then
        MeshTattoos.clear(player)
    end
    playerState[player] = nil
end

--- Solo piel/cabeza bloquean el apply. Una prenda PNG faltante no deja al
--- personaje desnudo ni reintenta 600 veces (eso era el lag).
local function collectRequiredTexPaths(player, gender, appearance)
    local paths = {}

    local list = config.skintone[gender]
    if list then
        for _, row in ipairs(list) do
            if row[2] ~= config.faceHeadMaterial then
                paths[#paths + 1] = config.bodyTexturePath(gender, appearance.skintone, row[3])
            end
        end
    end
    paths[#paths + 1] = config.bodyTexturePath(gender, appearance.skintone, config.getHeadBodyVariant(gender))
    return paths
end

local function firstMissingPath(paths)
    for _, p in ipairs(paths) do
        if not pathExists(p) then
            return p
        end
    end
    return nil
end

local function scheduleAppearanceRecheck(player, appearanceData)
    local rs = retryState[player]
    if not rs then
        rs = { attempts = 0 }
        retryState[player] = rs
    end
    rs.attempts = rs.attempts + 1
    if isTimer(rs.timer) then
        killTimer(rs.timer)
    end
    local delay = math.min(2200, RETRY_DELAY * (2 ^ math.min((rs.attempts or 1) - 1, 3)))
    rs.timer = setTimer(function()
        if isElement(player) then
            Appearance.apply(player, appearanceData)
        else
            clearRetry(player)
        end
    end, delay, 1)
end

function Appearance.apply(player, appearanceData)
    if not isElement(player) then
        return false
    end

    local gender = config.getGenderByModel(getElementModel(player))
    if not gender then
        return false
    end

    local appearance = normalizeAppearance(gender, appearanceData)

    --- Precomprobación BARATA: si aún falta algún PNG (descarga en curso),
    --- NO hacemos el trabajo pesado (evita crear/destruir decenas de shaders
    --- y un render target cada segundo, que dispara el uso de CPU/GPU).
    local st = retryState[player]
    local lastAttempt = st ~= nil and st.attempts >= RETRY_MAX
    if not lastAttempt then
        local missing = firstMissingPath(collectRequiredTexPaths(player, gender, appearance))
        if missing then
            scheduleAppearanceRecheck(player, appearanceData)
            return true
        end
    end

    Appearance.clear(player)

    --- En el último intento sí registramos las texturas que realmente falten
    --- (asset ausente, no una descarga lenta).
    applyLogMissing = lastAttempt
    applyPendingDownload = false

    local hidden = collectHiddenParts(gender, appearance)
    local mascaraOn = getElementData(player, "mascara") == true and gender == "male" and config.balaclava

    --- Reunimos TODOS los materiales a ocultar (partes del cuerpo cubiertas por
    --- ropa + prendas no seleccionadas + ocultados por balaclava) y los tapamos
    --- con UN SOLO shader transparente compartido, en vez de uno por material.
    local hideList = {}
    local function pushHide(m)
        hideList[#hideList + 1] = m
    end
    local function pushModelMaterials(modelName)
        for _, m in ipairs(config.getClothingMaterials(gender, modelName)) do
            pushHide(m)
        end
    end

    for material in pairs(hidden) do
        pushHide(material)
    end

    for _, slotName in ipairs(config.slots) do
        local slot = appearance[slotName]
        local applyModel = nil
        if type(slot) == "table" and slot.model and slot.model ~= "0" and slot.tex and slot.tex > 0 then
            applyModel = slot.model
        end
        for _, modelName in ipairs(config.getSlotWardrobe(gender, slotName)) do
            if modelName ~= applyModel then
                pushModelMaterials(modelName)
            end
        end
    end

    if mascaraOn then
        for _, modelName in ipairs(config.getBalaclavaHideHeadModels(gender)) do
            pushModelMaterials(modelName)
        end
        for _, modelName in ipairs(config.getSlotWardrobe(gender, "extra2")) do
            pushModelMaterials(modelName)
        end
    end

    -- Piel visible (agrupada por textura) y ocultado masivo.
    applySkintoneVisible(player, gender, appearance.skintone, hidden)
    hideMaterials(player, hideList)

    -- Ropa seleccionada: DESPUÉS de ocultar, para que prevalezca sobre el
    -- shader transparente en materiales compartidos entre slots.
    for _, slotName in ipairs(config.slots) do
        local slot = appearance[slotName]
        if type(slot) == "table" and slot.model and slot.model ~= "0" and slot.tex and slot.tex > 0 then
            applyClothing(player, gender, slot.model, slot.tex)
        end
    end

    rebuildHeadFace(player, gender, appearance.skintone, appearance.face, appearance.tattoos)

    if config.tattoos.enabled and MeshTattoos then
        MeshTattoos.applyToPlayer(
            player,
            gender,
            appearance.skintone,
            appearance.tattoos,
            hidden,
            applyTextureToMaterial
        )
    end

    if mascaraOn then
        applyClothing(player, gender, config.balaclava.model, config.balaclava.defaultTex or 1)
    end

    --- Caso raro: la precomprobación pasó pero una textura falló al aplicarse
    --- (todavía sin materializar). Reintento barato salvo que sea el último.
    if applyPendingDownload and not applyLogMissing then
        scheduleAppearanceRecheck(player, appearanceData)
    else
        clearRetry(player)
    end

    return true
end

function Appearance.getDefault(gender)
    return normalizeAppearance(gender, config.defaults[gender])
end

--- Tras alt-tab MTA vacía el contenido de los render targets pero deja el
--- elemento vivo (isElement = true). Si reusamos ese RT, la cabeza/tatuajes
--- quedan negros. Hay que destruirlos y recomponerlos.
function Appearance.invalidateRenderTargets()
    for key, entry in pairs(headRTCache) do
        if entry and isElement(entry.rt) then
            destroyElement(entry.rt)
        end
        headRTCache[key] = nil
    end
    for _, state in pairs(playerState) do
        if state then
            state.headKey = nil
        end
    end
    if MeshTattoos and MeshTattoos.invalidateRenderTargets then
        MeshTattoos.invalidateRenderTargets()
    end
end

--- Limpia entradas de caché cuyo elemento GPU ya no existe.
function Appearance.purgeDeadTextures()
    for path, tex in pairs(textureCache) do
        if not isElement(tex) then
            textureCache[path] = nil
        end
    end
    if hiddenTexture and not isElement(hiddenTexture) then
        hiddenTexture = nil
    end
    if MeshTattoos and MeshTattoos.purgeDeadTextures then
        MeshTattoos.purgeDeadTextures()
    end
end

--- Permite reintentar descarga/creación tras un restore o fallo temporal.
function Appearance.resetDownloadRetries()
    for _, rs in pairs(retryState) do
        if rs then
            rs.attempts = 0
        end
    end
end

addEventHandler("onClientElementDestroy", root, function()
    if getElementType(source) == "player" or getElementType(source) == "ped" then
        clearRetry(source)
        Appearance.clear(source)
    end
end)

local pngApplyTimer
addEventHandler("onClientFileDownloadComplete", root, function(fileName, success)
    if not success then
        return
    end
    local name = tostring(fileName):lower()
    if not name:find(".png", 1, true) then
        return
    end
    if not (
        name:find("tattos", 1, true)
        or name:find("tattoo", 1, true)
        or name:find("maquillaje", 1, true)
        or name:find("facetextures", 1, true)
        or name:find("assets/textures", 1, true)
        or name:find("files/7", 1, true)
        or name:find("files/9", 1, true)
    ) then
        return
    end
    missingUntil = {}
    if isTimer(pngApplyTimer) then
        return
    end
    pngApplyTimer = setTimer(function()
        pngApplyTimer = nil
        Appearance.resetDownloadRetries()
        local function decode(raw)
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
        for _, player in ipairs(getElementsByType("player", root, true)) do
            if isMeshCharacterModel and isMeshCharacterModel(getElementModel(player)) then
                local data = decode(getElementData(player, "crp_mesh_appearance"))
                if data then
                    Appearance.apply(player, data)
                end
            end
        end
    end, 400, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for player in pairs(retryState) do
        clearRetry(player)
    end
    for player in pairs(playerState) do
        Appearance.clear(player)
    end
    for key, entry in pairs(headRTCache) do
        if isElement(entry.rt) then
            destroyElement(entry.rt)
        end
        headRTCache[key] = nil
    end
    for _, tex in pairs(textureCache) do
        if isElement(tex) then
            destroyElement(tex)
        end
    end
    textureCache = {}
    if isElement(hiddenTexture) then
        destroyElement(hiddenTexture)
    end
end)

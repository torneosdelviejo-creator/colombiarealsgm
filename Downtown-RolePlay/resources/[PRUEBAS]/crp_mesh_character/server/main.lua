local ELEMENT_DATA = "crp_mesh_appearance"
local ENABLED_FLAG = "crp_mesh_enabled"
local BALACLAVA_BACKUP = "crp_mesh_balaclava_backup"
local MESH_HAT_BACKUP = "crp_mesh_hat_backup"

local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql
end

-- === Integración con otros recursos (exclusión de cabeza/gafas) ===
local function playerHasVip1(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if getElementData(player, "vip_tier1") == true or getElementData(player, "vip_colocado") == true then
        return true
    end
    local r = getResourceFromName("colocar-vip")
    if not r or getResourceState(r) ~= "running" then
        return false
    end
    local vip = exports["colocar-vip"]
    local ok, has = pcall(function()
        return vip:playerHasVipTier(player, 1)
    end)
    if ok and has == true then
        return true
    end
    ok, has = pcall(function()
        return vip:isPlayerVipColocado(player)
    end)
    return ok and has == true
end

local function stripVipClothing(player, gender, data)
    if playerHasVip1(player) or type(data) ~= "table" then
        return data
    end
    for slotName, slot in pairs(data) do
        if type(slot) == "table" then
            local model = tostring(slot.model or "0")
            local tex = tonumber(slot.tex) or 0
            if config.clothingRequiresVip1(gender, model, tex) then
                data[slotName] = { model = "0", tex = 0 }
            end
        end
    end
    return data
end

local function runningExport(resName)
    local res = getResourceFromName(resName)
    if res and getResourceState(res) == "running" then
        return exports[resName]
    end
    return nil
end

local function clearAccessoryHead(player)
    local acc = runningExport("crp_accesorios")
    if acc then
        pcall(function() acc:setPlayerSyncedAccessory(player, "quitar", "head") end)
    end
end

local function clearAccessoryGlasses(player)
    local acc = runningExport("crp_accesorios")
    if acc then
        pcall(function() acc:setPlayerSyncedAccessory(player, "quitar", "misc_versace") end)
    end
end

local function clearAccessoryMask(player)
    local acc = runningExport("crp_accesorios")
    if acc then
        pcall(function() acc:setPlayerSyncedAccessory(player, "quitar", "face") end)
    end
end

-- Quita gorra/casco/máscara de accesorios sin disparar efectos secundarios
-- (usado al ponerse la balaclava: no deben combinarse con ella)
local function clearAccessoryHeadArea(player)
    local acc = runningExport("crp_accesorios")
    if not acc then
        return
    end
    pcall(function()
        acc:setPlayerSyncedAccessory(player, "quitar", "head", { skipExclusion = true })
        acc:setPlayerSyncedAccessory(player, "quitar", "casco", { skipExclusion = true })
        acc:setPlayerSyncedAccessory(player, "quitar", "face", { skipExclusion = true })
    end)
end

local function hideBarberHair(player)
    local barber = runningExport("crp_barber")
    if barber then
        pcall(function() barber:hideHair(player) end)
    end
end

local function showBarberHair(player)
    local barber = runningExport("crp_barber")
    if barber then
        pcall(function() barber:showHair(player) end)
    end
end

local function stashGorraPlanaForBandana(player)
    local acc = runningExport("crp_accesorios")
    if acc and acc.stashGorraPlanaForBandana then
        pcall(function() acc:stashGorraPlanaForBandana(player) end)
    end
end

local function restoreGorraPlanaFromBandana(player)
    local acc = runningExport("crp_accesorios")
    if acc and acc.restoreGorraPlanaFromBandana then
        pcall(function() acc:restoreGorraPlanaFromBandana(player) end)
    end
end

local function clearBandanaGorraBackup(player)
    local acc = runningExport("crp_accesorios")
    if acc and acc.clearBandanaGorraBackup then
        pcall(function() acc:clearBandanaGorraBackup(player) end)
    end
end

-- Al equipar una prenda mesh, quita las prendas equivalentes de crp_accesorios
local function syncBarberHairForHead(player, model)
    model = tostring(model or "0")
    if getElementData(player, "mascara") == true or config.isHideHairHeadModel(model) then
        hideBarberHair(player)
    else
        showBarberHair(player)
    end
end

local function applyMeshSlotExclusions(player, slotName, model)
    model = tostring(model or "0")
    if slotName == "head" then
        if config.isCrossHeadHatModel(model) then
            clearAccessoryHead(player)
            clearAccessoryMask(player)
        end
        syncBarberHairForHead(player, model)
    elseif slotName == "extra1" and config.isCrossGlassesModel(model) then
        clearAccessoryGlasses(player)
    end
end

local function getCharacterId(player)
    return tonumber(getElementData(player, "ID")) or 0
end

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

local function encodeAppearance(data)
    if type(data) ~= "table" then
        return nil
    end
    return toJSON(data)
end

local function broadcastAppearance(player)
    if not isElement(player) then
        return
    end
    local raw = getElementData(player, ELEMENT_DATA)
    local data = decodeAppearance(raw)
    triggerClientEvent(root, "crp_mesh_character:apply", player, data)
end

local function resolveGenderFromCharacter(player, characterId)
    characterId = characterId or getCharacterId(player)
    if characterId > 0 and sqlReady() then
        local ch = exports.sql:query_assoc_single(
            "SELECT genero, skin FROM characters WHERE characterID = %s LIMIT 1",
            tostring(characterId)
        )
        if ch then
            local skin = tonumber(ch.skin)
            if skin == config.models.female.id then
                return "female"
            end
            if skin == config.models.male.id then
                return "male"
            end
            local genero = tonumber(ch.genero) or 1
            return genero == 2 and "female" or "male"
        end
    end
    return config.getGenderByModel(getElementModel(player)) or "male"
end

local function isCivilMeshSkin(modelId)
    modelId = tonumber(modelId) or 0
    return modelId == config.models.male.id or modelId == config.models.female.id
end

function shouldUseMeshForPlayer(player)
    if not config.integration or not config.integration.enabled then
        return false
    end
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    local characterId = getCharacterId(player)
    if characterId <= 0 then
        return false
    end
    if not sqlReady() then
        return false
    end
    local ch = exports.sql:query_assoc_single(
        "SELECT skin, genero FROM characters WHERE characterID = %s LIMIT 1",
        tostring(characterId)
    )
    if not ch then
        return false
    end
    local skin = tonumber(ch.skin)
    if skin and skin > 0 then
        return isCivilMeshSkin(skin)
    end
    local genero = tonumber(ch.genero) or 1
    return genero == 1 or genero == 2
end

function getMeshAppearance(player)
    if not isElement(player) then
        return nil
    end
    return decodeAppearance(getElementData(player, ELEMENT_DATA))
end

function setMeshAppearance(player, appearanceData, persist)
    if not isElement(player) or type(appearanceData) ~= "table" then
        return false
    end
    local gender = config.getGenderByModel(getElementModel(player)) or resolveGenderFromCharacter(player)
    appearanceData = config.sanitizeAppearance(gender, appearanceData)
    appearanceData = stripVipClothing(player, gender, appearanceData)
    local json = encodeAppearance(appearanceData)
    if not json then
        return false
    end
    setElementData(player, ELEMENT_DATA, json, true)
    setElementData(player, ENABLED_FLAG, true, true)
    broadcastAppearance(player)

    local headModel = appearanceData.head and appearanceData.head.model
    syncBarberHairForHead(player, headModel)

    if persist ~= false then
        local pid = getCharacterId(player)
        if pid > 0 then
            MeshPersistence.save(pid, appearanceData)
        end
    end
    return true
end

function saveMeshAppearance(player)
    if not isElement(player) then
        return false
    end
    local data = getMeshAppearanceForPersist(player)
    if not data then
        return false
    end
    data.setupComplete = true
    local pid = getCharacterId(player)
    if pid <= 0 then
        return false
    end
    return MeshPersistence.save(pid, data)
end

local function copySlot(slot)
    if type(slot) ~= "table" then
        return { model = "0", tex = 0 }
    end
    return {
        model = tostring(slot.model or slot[1] or "0"),
        tex = tonumber(slot.tex or slot[2]) or 0,
    }
end

function getMeshAppearanceForPersist(player)
    local data = getMeshAppearance(player)
    if not data then
        return nil
    end
    if getElementData(player, "mascara") ~= true then
        return data
    end
    local backup = decodeAppearance(getElementData(player, BALACLAVA_BACKUP))
    if not backup then
        return data
    end
    local out = {}
    for k, v in pairs(data) do
        out[k] = v
    end
    if backup.head then
        out.head = copySlot(backup.head)
    end
    if backup.extra2 then
        out.extra2 = copySlot(backup.extra2)
    end
    return out
end

function setMeshBalaclava(player, enabled)
    if not isElement(player) or not config.balaclava then
        return false
    end
    if not shouldUseMeshForPlayer(player) then
        return false
    end
    local gender = config.getGenderByModel(getElementModel(player)) or resolveGenderFromCharacter(player)
    if gender ~= "male" then
        outputChatBox("[Personaje] La bandana mesh solo está disponible en el personaje masculino.", player, 255, 120, 80)
        return false
    end

    enabled = enabled == true
    local data = getMeshAppearance(player) or {}

    if enabled then
        if getElementData(player, "mascara") == true then
            return true
        end
        setElementData(player, BALACLAVA_BACKUP, encodeAppearance({
            head = copySlot(data.head),
            extra2 = copySlot(data.extra2),
        }), false)

        stashGorraPlanaForBandana(player)

        local head = copySlot(data.head)
        if not config.isBalaclavaKeepHeadModel(head.model) then
            data.head = { model = "0", tex = 0 }
        end
        data.extra2 = { model = "0", tex = 0 }

        setElementData(player, "mascara", true, true)
        local ok = setMeshAppearance(player, data, false)
        if ok then
            clearAccessoryHeadArea(player)
            hideBarberHair(player)
        end
        return ok
    end

    if getElementData(player, "mascara") ~= true then
        return true
    end

    local backup = decodeAppearance(getElementData(player, BALACLAVA_BACKUP))
    removeElementData(player, BALACLAVA_BACKUP)
    removeElementData(player, "mascara")

    if backup then
        if backup.head then
            data.head = copySlot(backup.head)
        end
        if backup.extra2 then
            data.extra2 = copySlot(backup.extra2)
        end
    end

    local ok = setMeshAppearance(player, data, false)
    if ok then
        restoreGorraPlanaFromBandana(player)
    end
    return ok
end

function toggleMeshBalaclava(player)
    if not isElement(player) then
        return false
    end
    return setMeshBalaclava(player, getElementData(player, "mascara") ~= true)
end

-- Guarda lo que haya en la cabeza mesh y lo oculta (usado por crp_accesorios
-- al probar/equipar una gorra/casco/máscara). No sobrescribe un backup ya
-- existente para conservar el original entre previews.
--   includeHair = true  → guarda también el cabello mesh (Cabelo*/hair.*),
--                         para gorras/cascos que tapan la cabeza.
--   includeHair = false → solo guarda sombreros (chapeu/palha), p. ej. máscaras
--                         que no deben ocultar el cabello.
function stashMeshHat(player, includeHair)
    if not isElement(player) then
        return false
    end
    local data = getMeshAppearance(player)
    if type(data) ~= "table" or type(data.head) ~= "table" then
        return false
    end
    local model = tostring(data.head.model or "0")
    if model == "0" then
        return false
    end
    -- Nunca guardamos la balaclava (se gestiona con su propio backup)
    if config.balaclava and model == config.balaclava.model then
        return false
    end
    if includeHair ~= true and not config.isCrossHeadHatModel(model) then
        return false
    end
    if not getElementData(player, MESH_HAT_BACKUP) then
        setElementData(player, MESH_HAT_BACKUP, encodeAppearance(copySlot(data.head)), false)
    end
    data.head = { model = "0", tex = 0 }
    return setMeshAppearance(player, data, false)
end

-- Restaura el sombrero/palha mesh guardado. Solo lo hace si la cabeza está
-- libre y no hay bandana puesta (esa tiene prioridad). Usa aplicación directa
-- para no re-disparar exclusiones cruzadas.
function restoreMeshHat(player)
    if not isElement(player) then
        return false
    end
    local backup = decodeAppearance(getElementData(player, MESH_HAT_BACKUP))
    removeElementData(player, MESH_HAT_BACKUP)
    if type(backup) ~= "table" or tostring(backup.model or "0") == "0" then
        return false
    end
    if getElementData(player, "mascara") == true then
        return false
    end
    local data = getMeshAppearance(player) or {}
    if type(data.head) == "table" and tostring(data.head.model or "0") ~= "0" then
        return false
    end
    data.head = copySlot(backup)
    return setMeshAppearance(player, data, false)
end

function clearMeshHatBackup(player)
    if not isElement(player) then
        return false
    end
    local backup = decodeAppearance(getElementData(player, MESH_HAT_BACKUP))
    -- No descartar degradados mesh (Cabelo*/hair.*): deben convivir con cabello barber.
    if type(backup) == "table" and config.isMeshHairModel(backup.model) then
        return false
    end
    removeElementData(player, MESH_HAT_BACKUP)
    return true
end

function getMeshHeadBackup(player)
    if not isElement(player) then
        return nil
    end
    local backup = decodeAppearance(getElementData(player, MESH_HAT_BACKUP))
    if type(backup) ~= "table" or not config.isMeshHairModel(backup.model) then
        return nil
    end
    return copySlot(backup)
end

function setMeshSlot(player, slotName, model, tex)
    if not isElement(player) then
        return false
    end
    local gender = config.getGenderByModel(getElementModel(player)) or resolveGenderFromCharacter(player)

    -- tex 0 = quitar la prenda del slot (no es un error de disponibilidad)
    if tonumber(tex) == nil or tonumber(tex) <= 0 then
        local data = getMeshAppearance(player) or {}
        data[slotName] = { model = "0", tex = 0 }
        return setMeshAppearance(player, data, false)
    end

    if config.clothingRequiresVip1(gender, model, tex) and not playerHasVip1(player) then
        outputChatBox("[Tienda] Esa prenda es exclusiva VIP 1.", player, 255, 120, 80)
        return false
    end
    local clean = config.sanitizeSlot(gender, model, tex)
    if tostring(model or "0") ~= "0" and clean.model == "0" then
        outputChatBox("[crp_mesh_character] Esa prenda no está disponible.", player, 255, 120, 80)
        return false
    end
    if config.balaclava and clean.model == config.balaclava.model then
        outputChatBox("[crp_mesh_character] La balaclava solo se usa con el ítem de bandana.", player, 255, 120, 80)
        return false
    end
    local data = getMeshAppearance(player) or {}
    data[slotName] = clean
    local ok = setMeshAppearance(player, data, false)
    if ok then
        applyMeshSlotExclusions(player, slotName, clean.model)
    end
    return ok
end

function setMeshTattoo(player, designName, variant)
    if not isElement(player) or not config.tattoos.enabled then
        return false
    end
    designName = tostring(designName or "")
    if not config.getDesign(designName) then
        return false
    end
    local gender = config.getGenderByModel(getElementModel(player)) or resolveGenderFromCharacter(player)
    local data = getMeshAppearance(player) or {}
    data.tattoos = type(data.tattoos) == "table" and data.tattoos or {}
    data.tattoos[designName] = config.sanitizeTattooVariant(gender, designName, variant)
    data.tattoos = config.sanitizeTattoos(gender, data.tattoos)
    return setMeshAppearance(player, data, false)
end

function setMeshGender(player, gender)
    if not isElement(player) then
        return false
    end
    gender = gender == "female" and "female" or "male"
    local modelInfo = config.models[gender]
    if not modelInfo then
        return false
    end
    setElementModel(player, modelInfo.id)
    return setMeshAppearance(player, config.defaults[gender], false)
end

function applyDefaultMeshAppearance(player, gender, persist)
    if not isElement(player) then
        return false
    end
    gender = gender or config.getGenderByModel(getElementModel(player)) or resolveGenderFromCharacter(player)
    return setMeshAppearance(player, config.defaults[gender], persist ~= false)
end

function onMeshLogin(player)
    if not shouldUseMeshForPlayer(player) then
        return false
    end

    local characterId = getCharacterId(player)
    local gender = resolveGenderFromCharacter(player, characterId)
    local modelInfo = config.models[gender]
    if not modelInfo then
        return false
    end

    removeElementData(player, BALACLAVA_BACKUP)
    removeElementData(player, MESH_HAT_BACKUP)
    removeElementData(player, "mascara")
    clearBandanaGorraBackup(player)

    MeshPersistence.ensureTable()
    setElementModel(player, modelInfo.id)
    setElementData(player, ENABLED_FLAG, true, true)

    local appearance = MeshPersistence.load(characterId)
    local fromDb = appearance ~= nil
    if not appearance then
        appearance = config.defaults[gender]
    else
        local beforeJson = toJSON(appearance)
        appearance = config.sanitizeAppearance(gender, appearance)
        if beforeJson ~= toJSON(appearance) then
            MeshPersistence.save(characterId, appearance)
        end
    end

    return setMeshAppearance(player, appearance, false)
end

--- Export para selector de personajes (SQL-only, sin jugador logueado).
function getAppearanceForCharacterID(characterID)
    local result = {
        skin = config.models.male.id,
        appearance = nil,
        hasAppearance = false,
        skintone = 1,
    }

    local cid = tonumber(characterID)
    if not cid or cid <= 0 or not sqlReady() then
        return result
    end

    local ch = exports.sql:query_assoc_single(
        "SELECT skin, genero FROM characters WHERE characterID = %s LIMIT 1",
        tostring(cid)
    )
    if ch then
        local skin = tonumber(ch.skin)
        if not skin or skin <= 0 then
            skin = (tonumber(ch.genero) == 2) and config.models.female.id or config.models.male.id
        end
        result.skin = skin
    end

    local gender = config.getGenderByModel(result.skin) or "male"
    local rawAppearance = MeshPersistence.load(cid)
    local appearance = rawAppearance or config.defaults[gender]
    result.appearance = config.sanitizeAppearance(gender, appearance)
    result.skintone = tonumber(result.appearance.skintone) or 1
    result.hasAppearance = rawAppearance ~= nil and rawAppearance.setupComplete == true
    return result
end

--- Guarda solo el tono de piel elegido en el selector al crear personaje.
--- La ropa/rostro se configuran después en la primera sesión de apariencia.
function saveInitialSkintoneForCharacter(characterID, skintone, genero)
    local cid = tonumber(characterID)
    if not cid or cid <= 0 then
        return false
    end
    local gender = (tonumber(genero) == 2) and "female" or "male"
    local tone = math.max(1, math.min(6, tonumber(skintone) or 1))
    MeshPersistence.ensureTable()
    return MeshPersistence.save(cid, { skintone = tone, setupComplete = false })
end

addEventHandler("onResourceStart", resourceRoot, function()
    MeshPersistence.ensureTable()

    --- Re-aplicación progresiva (un jugador a la vez) para no saturar la BD
    --- ni la red cuando hay mucha gente al reiniciar el recurso.
    local players = getElementsByType("player")
    local i = 0
    local function step()
        i = i + 1
        local player = players[i]
        if isElement(player) and getCharacterId(player) > 0 and shouldUseMeshForPlayer(player) then
            local data = getMeshAppearance(player)
            if data then
                setMeshAppearance(player, data, false)
            else
                onMeshLogin(player)
            end
        end
        if i < #players then
            setTimer(step, 150, 1)
        end
    end

    if #players > 0 then
        setTimer(step, 1200, 1)
    end
end)

addEventHandler("onCharacterLogin", root, function()
    local player = source
    setTimer(function(p)
        if not isElement(p) or getElementType(p) ~= "player" then
            return
        end
        if shouldUseMeshForPlayer(p) then
            onMeshLogin(p)
        end
    end, 400, 1, player)
end)

addEventHandler("onPlayerQuit", root, function()
    if getCharacterId(source) > 0 and getMeshAppearance(source) then
        saveMeshAppearance(source)
    end
end)

-- Comandos de prueba (consola / staff)
addCommandHandler("meshmale", function(player)
    if not shouldUseMeshForPlayer(player) and getCharacterId(player) <= 0 then
        setMeshGender(player, "male")
    else
        setMeshGender(player, "male")
        saveMeshAppearance(player)
    end
    outputChatBox("Modelo masculino (ID " .. config.models.male.id .. ") aplicado.", player, 120, 200, 120)
end)

addCommandHandler("meshfemale", function(player)
    setMeshGender(player, "female")
    saveMeshAppearance(player)
    outputChatBox("Modelo femenino (ID " .. config.models.female.id .. ") aplicado.", player, 120, 200, 120)
end)

addCommandHandler("meshslot", function(player, _, slot, model, tex)
    if not slot or not model then
        outputChatBox("Uso: /meshslot <slot> <modelo> [textura]", player, 255, 180, 80)
        outputChatBox("Slots: torso, torso2, legs, legs2, feet, head, terno, extra1..extra10", player, 200, 200, 120)
        return
    end
    setMeshSlot(player, slot, model, tonumber(tex) or 1)
    outputChatBox("Slot " .. slot .. " -> " .. model .. " / " .. tostring(tex or 1), player, 120, 200, 120)
end)

addCommandHandler("meshtattoo", function(player, _, designName, variant)
    if not designName then
        outputChatBox("Uso: /meshtattoo <diseno> [variante]  (0 = quitar)", player, 255, 180, 80)
        outputChatBox("Ej: head_face_top, torso_arm_bottom, torso_chest_top_left ...", player, 200, 200, 120)
        return
    end
    if setMeshTattoo(player, designName, tonumber(variant) or 1) then
        outputChatBox("Tatuaje " .. designName .. " -> var " .. tostring(variant or 1), player, 120, 200, 120)
    else
        outputChatBox("No se pudo aplicar el tatuaje (diseño o variante inválida).", player, 255, 100, 100)
    end
end)

addCommandHandler("meshwear", function(player, _, model, tex)
    if not model then
        outputChatBox("Uso: /meshwear <modelo> [textura]  — ej: /meshwear jordanm.stars 3", player, 255, 180, 80)
        return
    end
    local gender = config.getGenderByModel(getElementModel(player)) or resolveGenderFromCharacter(player)
    local slot = config.findSlotForModel(gender, model)
    if not slot then
        outputChatBox("Modelo no encontrado en el guardarropa (" .. gender .. "): " .. model, player, 255, 100, 100)
        return
    end
    local texNum = tonumber(tex) or 1
    if not config.isClothingAllowed(gender, model, texNum) then
        outputChatBox("[crp_mesh_character] Esa prenda no está disponible.", player, 255, 120, 80)
        return
    end
    setMeshSlot(player, slot, model, texNum)
    outputChatBox(slot .. " -> " .. model .. " / tex " .. texNum, player, 120, 200, 120)
end)

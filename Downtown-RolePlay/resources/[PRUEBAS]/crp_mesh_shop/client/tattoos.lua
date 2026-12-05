--[[ Composición de tatuajes sobre texturas de piel mesh ]]

MeshTattoos = {}

local TATTOO_RT_SIZE = 512

-- Por jugador: material -> clave del RT compartido que está usando.
local tattooRT = {}

-- Caché persistente de texturas fuente (base de piel + overlays de tatuaje).
-- Antes se pasaba una tabla nueva por cada aplicación, así que las texturas
-- se recreaban en cada apply y nunca se liberaban → fuga de memoria que
-- terminaba en "dxCreateTexture ... out of memory".
local sourceTextures = {}

-- Render targets de tatuaje COMPARTIDOS entre jugadores con la misma
-- combinación (piel + material + overlays). Con muchos jugadores usando el
-- mismo diseño se compone una sola vez en vez de uno por jugador.
local sharedRT = {}

local function rtKey(gender, skintone, material, overlayPaths)
    return table.concat({ gender, tostring(skintone), material, table.concat(overlayPaths, ",") }, "|")
end

local function releaseRTKey(key)
    local entry = key and sharedRT[key]
    if not entry then
        return
    end
    entry.refs = entry.refs - 1
    if entry.refs <= 0 then
        if isElement(entry.rt) then
            destroyElement(entry.rt)
        end
        sharedRT[key] = nil
    end
end

local function getTexture(imagePath)
    if not imagePath then
        return nil
    end
    local cached = sourceTextures[imagePath]
    if cached and isElement(cached) then
        return cached
    end
    if cached then
        sourceTextures[imagePath] = nil
    end
    if not fileExists(imagePath) then
        return nil
    end
    -- Sin mipmaps: solo se dibujan a tamaño completo dentro del RT y los
    -- mipmaps duplican el uso de memoria de vídeo sin aportar nada aquí.
    local tex = dxCreateTexture(imagePath, "argb", false, "clamp")
    if isElement(tex) then
        sourceTextures[imagePath] = tex
    end
    return tex
end

--- Tras onClientRestore los RT siguen "vivos" pero vacíos (negros).
function MeshTattoos.invalidateRenderTargets()
    for key, entry in pairs(sharedRT) do
        if entry and isElement(entry.rt) then
            destroyElement(entry.rt)
        end
        sharedRT[key] = nil
    end
    for player in pairs(tattooRT) do
        tattooRT[player] = nil
    end
end

function MeshTattoos.purgeDeadTextures()
    for path, tex in pairs(sourceTextures) do
        if not isElement(tex) then
            sourceTextures[path] = nil
        end
    end
end

function MeshTattoos.clear(player)
    local bucket = tattooRT[player]
    if not bucket then
        return
    end
    for _, key in pairs(bucket) do
        releaseRTKey(key)
    end
    tattooRT[player] = nil
end

function MeshTattoos.destroyRT(player, material)
    local bucket = tattooRT[player]
    if not bucket or not bucket[material] then
        return
    end
    releaseRTKey(bucket[material])
    bucket[material] = nil
end

--- Devuelve (RT compartido, clave) para esta combinación o nil si no aplica.
--- Compone la textura la primera vez y la reutiliza en llamadas posteriores.
function MeshTattoos.composeTexture(gender, skintone, material, overlayPaths)
    if type(overlayPaths) ~= "table" or #overlayPaths == 0 then
        return nil
    end

    local key = rtKey(gender, skintone, material, overlayPaths)
    local entry = sharedRT[key]
    if entry and isElement(entry.rt) then
        entry.refs = entry.refs + 1
        return entry.rt, key
    end

    local variant = config.getSkintoneVariantForMaterial(gender, material)
    local basePath = config.bodyTexturePath(gender, skintone, variant)
    local baseTex = getTexture(basePath)
    if not isElement(baseTex) then
        return nil
    end

    local rt = dxCreateRenderTarget(TATTOO_RT_SIZE, TATTOO_RT_SIZE, false)
    if not isElement(rt) then
        return nil
    end

    dxSetRenderTarget(rt, true)
    dxDrawImage(0, 0, TATTOO_RT_SIZE, TATTOO_RT_SIZE, baseTex, 0, 0, 0, tocolor(255, 255, 255, 255), false)
    for _, path in ipairs(overlayPaths) do
        local overlay = getTexture(path)
        if isElement(overlay) then
            dxDrawImage(0, 0, TATTOO_RT_SIZE, TATTOO_RT_SIZE, overlay, 0, 0, 0, tocolor(255, 255, 255, 255), false)
        end
    end
    dxSetRenderTarget()

    sharedRT[key] = { rt = rt, refs = 1 }
    return rt, key
end

function MeshTattoos.applyToPlayer(player, gender, skintone, tattoos, hidden, applyTextureFn)
    if not isElement(player) or not config.tattoos.enabled then
        return
    end

    hidden = hidden or {}
    tattoos = type(tattoos) == "table" and tattoos or {}
    MeshTattoos.clear(player)

    if type(applyTextureFn) ~= "function" then
        return
    end

    -- La cabeza (body.head) se compone aparte en rebuildHeadFace junto con la
    -- cara. Aquí solo los materiales del cuerpo, cada uno con TODOS los overlays
    -- de los diseños activos que le corresponden (así se apilan varios tatuajes).
    for _, material in ipairs(config.collectTattooBodyMaterials(gender, tattoos)) do
        if not hidden[material] then
            local overlays = config.collectTattooOverlaysForMaterial(gender, material, tattoos)
            if #overlays > 0 then
                local rt, key = MeshTattoos.composeTexture(gender, skintone, material, overlays)
                if isElement(rt) then
                    if not tattooRT[player] then
                        tattooRT[player] = {}
                    end
                    tattooRT[player][material] = key
                    applyTextureFn(player, material, rt)
                end
            end
        end
    end
end

addEventHandler("onClientElementDestroy", root, function()
    if getElementType(source) == "player" or getElementType(source) == "ped" then
        MeshTattoos.clear(source)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for player in pairs(tattooRT) do
        MeshTattoos.clear(player)
    end
    for key, entry in pairs(sharedRT) do
        if isElement(entry.rt) then
            destroyElement(entry.rt)
        end
        sharedRT[key] = nil
    end
    for path, tex in pairs(sourceTextures) do
        if isElement(tex) then
            destroyElement(tex)
        end
        sourceTextures[path] = nil
    end
end)

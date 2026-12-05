-- ============================================================
-- 🔥 UNIFORMES — SERVER (REFACTOR)
--
-- Antes este recurso tenía una DB SQLite propia (tabla `save`)
-- para recordar la skin "original" del jugador. Eso causaba
-- desincronización con `crp_custom` / `crp_clotheshop`, porque:
--   - Si llegabas con uniforme de otro vestuario, guardaba esa
--     skin como "original" y perdías la civil real.
--   - Si te cambiaban la skin externamente (creator, admin), la
--     entrada vieja seguía ahí y al quitarte uniforme te ponía
--     una skin que ya no era la tuya.
--   - Si te ponías varios uniformes seguidos, la primera entrada
--     se quedaba congelada y los posteriores la sobreescribían
--     mal o nunca volvías a la skin civil real.
--
-- Ahora todo el backup vive en una sola fuente compartida con
-- crp_custom / crp_clotheshop:
--    * elementData `oldClothes` (JSON con ropa civil)
--    * elementData `oldModel`   (skin civil)
--    * MySQL `characters.skin`  (skin civil persistente)
--    * MySQL `crp_mesh_appearance` (apariencia mesh civil, skins 7/9)
-- ============================================================

local MESH_RES = "crp_mesh_character"
local CIVIL_MESH_SKINS = { [7] = true, [9] = true }

local function meshResource()
    local res = getResourceFromName(MESH_RES)
    if not res or getResourceState(res) ~= "running" then
        return nil
    end
    return exports[MESH_RES]
end

local function isCivilMeshSkin(s)
    s = tonumber(s)
    return s and CIVIL_MESH_SKINS[s] == true
end

local function playerUsesMesh(player)
    local exp = meshResource()
    if not exp or not exp.shouldUseMeshForPlayer then
        return false
    end
    local ok, val = pcall(function() return exp:shouldUseMeshForPlayer(player) end)
    return ok and val == true
end

local function decodeAppearanceJson(raw)
    if type(raw) ~= "string" or raw == "" then
        return nil
    end
    local ok, data = pcall(fromJSON, raw)
    if ok and type(data) == "table" and next(data) then
        return data
    end
    return nil
end

local db = Connection('sqlite', 'db.db')
db:query('create table if not exists level(id INTEGER, value TEXT)'):free()

-- =====================================================================
-- 🔥 Helpers SQL / Personaje
-- =====================================================================
local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql and exports.sql.query_assoc_single
end

local function getCharacterID(player)
    if not isElement(player) then return nil end
    if not exports.players or not exports.players.getCharacterID then return nil end
    local cid = tonumber(exports.players:getCharacterID(player))
    return cid and cid > 0 and cid or nil
end

local function getCharacterGenero(player)
    if not sqlReady() then return 1 end
    local cid = getCharacterID(player)
    if not cid then return 1 end
    local row = exports.sql:query_assoc_single("SELECT genero FROM characters WHERE characterID = " .. cid .. " LIMIT 1")
    return (row and tonumber(row.genero) == 2) and 2 or 1
end

local function getCharactersSkin(player)
    if not sqlReady() then return nil end
    local cid = getCharacterID(player)
    if not cid then return nil end
    local row = exports.sql:query_assoc_single("SELECT skin FROM characters WHERE characterID = " .. cid .. " LIMIT 1")
    local s = row and tonumber(row.skin)
    return (s and s > 0) and s or nil
end

local function getGeneroDefaultSkin(player)
    return getCharacterGenero(player) == 2 and 9 or 7
end

-- =====================================================================
-- 🔥 Skins RESERVADAS por crp_custom (su switchModel las trata como
--    uniformes especiales: si las recibe como destino vuelve a ponerlas
--    como uniforme en vez de restaurar al civil). NUNCA deben usarse
--    como "skin civil".
-- =====================================================================
local UNIFORM_RESERVED = { [50] = true, [21] = true, [14] = true, [16] = true, [23] = true }

local function isReservedUniformSkin(s)
    s = tonumber(s)
    return s and UNIFORM_RESERVED[s] == true
end

-- =====================================================================
-- 🔥 Resolver skin civil real (prioridad: backup vivo > characters.skin > género)
--    Filtra skins reservadas crp_custom para no terminar aplicando 50, 21, etc.
-- =====================================================================
local function resolveCivilSkin(player)
    local om = tonumber(getElementData(player, "oldModel", false))
    if om and om > 0 and not isReservedUniformSkin(om) then
        return om
    end
    local cs = getCharactersSkin(player)
    if cs and cs > 0 and not isReservedUniformSkin(cs) then
        return cs
    end
    return getGeneroDefaultSkin(player)
end

local function snapshotPlayerClothesJson(player)
    local exp = meshResource()
    if exp and playerUsesMesh(player) and exp.getMeshAppearance then
        local ok, t = pcall(function() return exp:getMeshAppearance(player) end)
        if ok and type(t) == "table" then
            return toJSON(t)
        end
    end
    return toJSON({})
end

-- =====================================================================
-- 🔥 Helpers de CABELLO
-- 2 sistemas: mesh slot `head` (Cabelo*/hair.*) y cabello 3D de crp_barber.
-- NUNCA usar hideHair/showHair aquí: hideHair guarda el pelo default en
-- MySQL y al volver al custom te deja calvo con la ropa bien.
-- Ocultar = alpha 0 + head mesh 0 (sin persistir). Restaurar = snapshot.
-- =====================================================================
local function decodeBackupJson(raw)
    if type(raw) ~= "string" or raw == "" then
        return nil
    end
    local ok, data = pcall(fromJSON, raw)
    if ok and type(data) == "table" then
        return data
    end
    return nil
end

local function cloneBarberHair(player)
    local hair
    if exports.crp_barber and exports.crp_barber.getPlayerHair then
        local ok, h = pcall(function()
            return exports.crp_barber:getPlayerHair(player)
        end)
        if ok and type(h) == "table" then
            hair = h
        end
    end
    if type(hair) ~= "table" then
        hair = getElementData(player, "barber:hairData")
    end
    if type(hair) ~= "table" then
        return nil
    end
    local c = hair.color or {}
    return {
        index = tonumber(hair.index) or 1,
        color = {
            tonumber(c[1] or c["1"]) or 255,
            tonumber(c[2] or c["2"]) or 255,
            tonumber(c[3] or c["3"]) or 255,
        },
    }
end

local function getBarberAlpha(player)
    if exports.crp_barber and exports.crp_barber.getPlayerHairAlpha then
        local ok, a = pcall(function()
            return exports.crp_barber:getPlayerHairAlpha(player)
        end)
        if ok and tonumber(a) then
            return tonumber(a)
        end
    end
    return tonumber(getElementData(player, "barber:hairAlpha")) or 255
end

local function setBarberAlpha(player, alpha)
    alpha = math.max(0, math.min(255, tonumber(alpha) or 255))
    if exports.crp_barber and exports.crp_barber.setPlayerHairAlpha then
        pcall(function()
            exports.crp_barber:setPlayerHairAlpha(player, alpha)
        end)
        return
    end
    setElementData(player, "barber:hairAlpha", alpha, true)
end

local function snapshotCabelo(player)
    local headMesh = nil
    local useMesh = playerUsesMesh(player)

    if useMesh then
        local exp = meshResource()
        if exp and exp.getMeshAppearance then
            local ok, t = pcall(function() return exp:getMeshAppearance(player) end)
            if ok and type(t) == "table" and type(t.head) == "table" then
                headMesh = {
                    model = tostring(t.head.model or "0"),
                    tex = tonumber(t.head.tex) or 0,
                }
            end
        end
    end

    setElementData(player, "uniformes:cabeloBackup", toJSON({
        mesh = useMesh,
        head = headMesh,
        barberHair = cloneBarberHair(player),
        barberAlpha = getBarberAlpha(player),
    }), false)
end

local function hideCabelo(player)
    if playerUsesMesh(player) then
        local exp = meshResource()
        if exp and exp.setMeshSlot then
            pcall(function() exp:setMeshSlot(player, "head", "0", 0) end)
        end
    end
    setBarberAlpha(player, 0)
end

local function applyCabeloBackup(player)
    local data = decodeBackupJson(getElementData(player, "uniformes:cabeloBackup", false))
    if type(data) ~= "table" then
        return false
    end

    if data.mesh and type(data.head) == "table" then
        local model = tostring(data.head.model or "0")
        local tex = tonumber(data.head.tex) or 0
        if model ~= "0" and tex > 0 then
            local exp = meshResource()
            if exp and exp.setMeshSlot then
                pcall(function() exp:setMeshSlot(player, "head", model, tex) end)
            end
        end
    end

    local hair = data.barberHair
    if type(hair) == "table" and (tonumber(hair.index) or 1) > 1
        and exports.crp_barber and exports.crp_barber.setPlayerHair then
        pcall(function()
            exports.crp_barber:setPlayerHair(player, {
                index = tonumber(hair.index) or 1,
                color = hair.color or { 255, 255, 255 },
            })
        end)
    elseif exports.crp_barber and exports.crp_barber.showHair then
        pcall(function() exports.crp_barber:showHair(player) end)
    end

    local alpha = tonumber(data.barberAlpha)
    if not alpha or alpha < 1 then
        alpha = 255
    end
    setBarberAlpha(player, alpha)
    return true
end

local function restoreCabelo(player)
    if not applyCabeloBackup(player) then
        return
    end
    setTimer(function(p)
        if isElement(p) then
            applyCabeloBackup(p)
        end
    end, 250, 1, player)
    setTimer(function(p)
        if not isElement(p) then
            return
        end
        applyCabeloBackup(p)
        removeElementData(p, "uniformes:cabeloBackup")
    end, 1200, 1, player)
end

-- =====================================================================
-- 🔥 Persistencia
-- =====================================================================
local function persistCharactersSkin(player, skin)
    if not sqlReady() then return end
    skin = tonumber(skin)
    if not skin or skin <= 0 then return end
    local cid = getCharacterID(player)
    if not cid then return end
    exports.sql:query_free("UPDATE characters SET skin = " .. skin .. " WHERE characterID = " .. cid .. " LIMIT 1")
end

local function persistMeshAppearance(player)
    local exp = meshResource()
    if not exp or not exp.saveMeshAppearance or not playerUsesMesh(player) then
        return
    end
    pcall(function() exp:saveMeshAppearance(player) end)
end

-- =====================================================================
-- 🔥 Notify (crp_notify con fallback)
-- =====================================================================
local function notify(player, msg, typ)
    local res = getResourceFromName("crp_notify")
    if not res or getResourceState(res) ~= "running" or not exports.crp_notify then
        outputChatBox(msg, player, 255, 200, 100)
        return
    end
    local ok = pcall(function()
        if typ == "error" and exports.crp_notify.AddError then
            exports.crp_notify:AddError(player, "Uniformes", msg)
        elseif typ == "success" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddDefault(player, "success","Uniformes", msg)
        elseif exports.crp_notify.AddInfo then
            exports.crp_notify:AddInfo(player, "Uniformes", msg)
        else
            outputChatBox(msg, player, 255, 200, 100)
        end
    end)
    if not ok then
        outputChatBox(msg, player, 255, 200, 100)
    end
end

-- =====================================================================
-- 🔥 Markers
-- =====================================================================
addEventHandler("onResourceStart", resourceRoot, function()
    for k, v in pairs(Config) do
        v.marker[3] = v.marker[3] - 1
        local marker = Marker(unpack(v.marker))
        marker.interior = v.marker.int
        marker.dimension = v.marker.dim
        addEventHandler('onMarkerHit', marker, bind(hitFunction, v))
    end
end)

function hitFunction(data, hit, md)
    if hit.type == 'player' and not hit.inVehicle and md then
        if exports.factions:isPlayerInFaction(hit, data.faccionID) then
            local charID = getCharacterID(hit)
            if charID then
                local qh = exports.sql:query_assoc("SELECT genero FROM characters WHERE characterID = " .. charID)[1]
                hit:triggerEvent('Open:PanelUniformes', resourceRoot, data, qh and qh.genero or 1)
            end
        end
    end
end

addCommandHandler("uniformes", function(player, cmd, idx)
    idx = tonumber(idx)
    if not idx then
        notify(player, "Uso: /uniformes [número de facción según tu lista]", "info")
        return
    end

    local facciones = exports.factions:getPlayerFactions(player)
    if not facciones or type(facciones) ~= "table" or #facciones == 0 then
        notify(player, "No perteneces a ninguna facción.", "error")
        return
    end

    local faccionID = facciones[idx]
    if not faccionID then
        notify(player, "No tienes una facción en la posición #" .. idx, "error")
        return
    end

    local data = nil
    for _, v in pairs(Config) do
        if v.faccionID == faccionID then
            data = v
            break
        end
    end

    if not data then
        notify(player, "Esta facción (" .. faccionID .. ") no tiene uniformes configurados.", "error")
        return
    end

    local genero = getCharacterGenero(player)
    notify(player, "Abriste el panel de uniformes.", "success")
    triggerClientEvent(player, "Open:PanelUniformes", resourceRoot, data, genero)
end)

-- =====================================================================
-- 🔥 COLOCAR UNIFORME
-- =====================================================================
addEvent('Uniforme:Colocar', true)
addEventHandler('Uniforme:Colocar', root, function(skin)
    local player = client
    if not isElement(player) then return end
    skin = tonumber(skin)
    if not skin or skin <= 0 then return end

    if getElementModel(player) == skin then
        notify(player, "¡Ya tienes ese uniforme puesto!", "info")
        return
    end

    triggerClientEvent(player, "uniforme:closeCursor", player)

    -- =====================================================================
    -- 🔥 BACKUP DE CIVIL (solo si no había uno activo)
    -- ─ Si el jugador ya viene con uniforme (oldModel/oldClothes vivos),
    --   se respeta ese backup: la skin civil real es la que ya estaba.
    -- ─ Si no había backup, guardamos snapshot actual:
    --     * oldModel  = skin actual (NO la skin del uniforme nuevo, NI
    --                   una skin reservada de crp_custom como 50/21/14/16/23)
    --     * oldClothes = ropa actual (desde crp_custom)
    -- =====================================================================
    if not getElementData(player, "oldModel", false) then
        -- Si el jugador ya viene con una skin reservada por crp_custom
        -- (50, 21, 14, 16, 23) NO la usamos como "civil": cae a characters.skin
        -- o al default por género para no contaminar el backup.
        local currentModel = tonumber(getElementModel(player)) or 0
        local civilSkin
        if isReservedUniformSkin(currentModel) then
            local cs = getCharactersSkin(player)
            civilSkin = (cs and cs > 0 and not isReservedUniformSkin(cs)) and cs or getGeneroDefaultSkin(player)
        else
            civilSkin = (currentModel > 0) and currentModel or getGeneroDefaultSkin(player)
        end
        local civilJson = snapshotPlayerClothesJson(player)
        setElementData(player, "oldModel", civilSkin, false)
        setElementData(player, "oldClothes", civilJson, false)
        -- Espejo para compatibilidad con crp_clotheshop.
        setElementData(player, "clotheshop:civilSkin", civilSkin, false)
        setElementData(player, "clotheshop:civilRoupasJSON", civilJson, false)
    end

    -- 🔥 SNAPSHOT DE CABELLO (siempre, aunque ya hubiera otro backup activo,
    -- solo si todavía no había uno propio de uniformes).
    if not getElementData(player, "uniformes:cabeloBackup", false) then
        snapshotCabelo(player)
    end

    -- 🔥 OCULTAR CABELLO YA (antes de la animación, para que cuando el
    -- cambio de modelo dispare onClientElementModelChange de crp_barber
    -- y se recree el objeto del cabello a los 200 ms, ya lea hairAlpha=0
    -- y aparezca invisible sin parpadeo.
    hideCabelo(player)

    toggleAllControls(player, false, true, false)
    setPedAnimation(player, "BOMBER", "BOM_Plant", -1, true, false, false)

    triggerClientEvent(player, "progressBar", player, 12000, "Colocándose el uniforme...")

    setTimer(function(plr)
        if not isElement(plr) then return end
        setPedAnimation(plr, "CLOTHES", "CLO_Pose_Legs", -1, true, false, false)
    end, 5000, 1, player)

    setTimer(function(plr, newSkin)
        if not isElement(plr) then return end
        setElementModel(plr, newSkin)
        setPedAnimation(plr)
        toggleAllControls(plr, true)
        -- Re-ocultar solo visual (alpha), sin tocar el peinado guardado.
        hideCabelo(plr)
        -- NOTA: no persistimos crp_custom_players.skin con el uniforme,
        -- así al reconectar el jugador vuelve a su skin civil (characters.skin
        -- / crp_custom_players.skin), respetando el comportamiento original.
        notify(plr, "Te has colocado el uniforme.", "success")
    end, 12000, 1, player, skin)
end)

-- =====================================================================
-- 🔥 QUITAR UNIFORME
-- =====================================================================
addEvent('Uniforme:Quitar', true)
addEventHandler('Uniforme:Quitar', root, function()
    local player = client
    if not isElement(player) then return end

    local civilSkin = resolveCivilSkin(player)
    -- ⛑️ Defensa adicional: si por cualquier razón la resolución devolvió
    -- una skin reservada de crp_custom, caer al default por género.
    if isReservedUniformSkin(civilSkin) then
        civilSkin = getGeneroDefaultSkin(player)
    end

    local civilJson = getElementData(player, "oldClothes", false)
    if type(civilJson) ~= "string" or civilJson == "" then
        civilJson = getElementData(player, "clotheshop:civilRoupasJSON", false)
    end

    local uniformeSkin = tonumber(getElementModel(player)) or 0

    if civilSkin == uniformeSkin and (type(civilJson) ~= "string" or civilJson == "") then
        notify(player, "Ya estabas con tu skin civil.", "info")
        return
    end

    -- =====================================================================
    -- 🔥 RESTAURAR USANDO crp_custom:switchModel
    -- switchModel sólo entra al branch de restore si tonumber(model) == backupModel
    -- Y model NO está en {50,21,14,16,23} (esas se tratan como uniforme).
    -- Garantizamos ambas condiciones antes de invocarlo.
    -- =====================================================================
    setElementData(player, "oldModel", civilSkin, false)
    if type(civilJson) == "string" and civilJson ~= "" then
        setElementData(player, "oldClothes", civilJson, false)
    elseif type(getElementData(player, "oldClothes", false)) ~= "string" then
        setElementData(player, "oldClothes", toJSON({}), false)
    end

    -- =====================================================================
    -- 🔥 RESTAURAR SKIN CIVIL + APARIENCIA MESH (skins 7/9)
    -- =====================================================================
    local restored = false
    local meshExp = meshResource()
    if isCivilMeshSkin(civilSkin) and meshExp and meshExp.setMeshAppearance then
        local appearance = decodeAppearanceJson(civilJson)
        local cabelo = decodeBackupJson(getElementData(player, "uniformes:cabeloBackup", false))
        if appearance and cabelo and type(cabelo.head) == "table" then
            local model = tostring(cabelo.head.model or "0")
            local tex = tonumber(cabelo.head.tex) or 0
            if model ~= "0" and tex > 0 then
                appearance.head = { model = model, tex = tex }
            end
        end
        local ok, err = pcall(function()
            setElementModel(player, civilSkin)
            if appearance then
                meshExp:setMeshAppearance(player, appearance, false)
            elseif meshExp.applyDefaultMeshAppearance then
                local gender = civilSkin == 9 and "female" or "male"
                meshExp:applyDefaultMeshAppearance(player, gender, false)
            end
        end)
        if ok then
            restored = true
        else
            outputDebugString("[uniformes] crp_mesh_character restore falló: " .. tostring(err), 2)
        end
    end

    -- 🔥 FALLBACK FINAL: si switchModel no aplicó la skin civil correcta
    -- (porque era reservada o falló internamente), forzamos el cambio
    -- aquí. Esto evita que el jugador se quede con la skin del uniforme.
    if (not restored) or tonumber(getElementModel(player)) ~= tonumber(civilSkin) then
        setElementModel(player, civilSkin)
        setElementData(player, "oldClothes", false)
        setElementData(player, "oldModel", false, false)
    end

    -- 🔥 RESTAURAR CABELLO: tras volver a la skin civil, reaplicar el
    -- cabelo guardado en el snapshot. Lo hacemos con un pequeño delay
    -- para asegurar que `roupas[player]` ya esté re-sincronizado por
    -- crp_custom tras el switchModel/setElementModel anterior.
    setTimer(function(plr)
        if isElement(plr) then restoreCabelo(plr) end
    end, 250, 1, player)

    -- Espejos clotheshop
    if getElementData(player, "clotheshop:civilSkin") then
        removeElementData(player, "clotheshop:civilSkin")
    end
    if getElementData(player, "clotheshop:civilRoupasJSON") then
        removeElementData(player, "clotheshop:civilRoupasJSON")
    end

    -- =====================================================================
    -- 🔥 PERSISTIR LA SKIN CIVIL COMO SOURCE OF TRUTH
    -- (solo si la skin que vamos a persistir NO es reservada, para no
    --  contaminar la BD con un valor que crp_custom volvería a tratar
    --  como uniforme).
    -- =====================================================================
    if not isReservedUniformSkin(civilSkin) then
        persistCharactersSkin(player, civilSkin)
        setTimer(function(plr)
            if isElement(plr) then
                persistMeshAppearance(plr)
            end
        end, 1600, 1, player)
    end

    -- Hook legacy de ropa
    if civilSkin == 0 then
        triggerEvent("onAplicarRopaAlIniciar", player)
    end

    notify(player, "Te has quitado el uniforme.", "success")
end)

-- =====================================================================
-- 🔥 MIGRACIÓN: limpiar tabla SQLite legacy `save` (si existe)
-- Se conserva su esquema por si quedan jugadores conectados, pero ya no
-- se lee/escribe. Si quieres borrarla manualmente: drop table save.
-- =====================================================================
db:query('create table if not exists save(id INTEGER, value INTEGER)'):free()

-- =====================================================================
-- 🔥 SISTEMA DE NIVELES (XP) — sin cambios funcionales
-- =====================================================================
addEventHandler('onCharacterLogin', getRootElement(), function()
    local charID = tonumber(getCharacterID(source))
    if not charID then return end
    local qh = db:query('select * from level where id=?', charID):poll(-1)
    local level = { 0, 0 }
    if qh and #qh >= 1 then
        level = fromJSON(qh[1].value) or { 0, 0 }
    end
    source:setData('levelhour', level)
end)

addEventHandler('onCharacterLogout', getRootElement(), function()
    local charID = tonumber(getCharacterID(source))
    if not charID then return end
    local qh = db:query('select * from level where id=?', charID):poll(-1)
    local level = toJSON(source:getData('levelhour') or { 0, 0 })
    if qh and #qh >= 1 then
        db:query('update level set value=? where id=?', level, charID):free()
    else
        db:query('insert into level values(?,?)', charID, level):free()
    end
end)

addEventHandler('onResourceStart', resourceRoot, function()
    for i, v in ipairs(Element.getAllByType('player')) do
        local charID = tonumber(getCharacterID(v))
        if charID then
            local qh = db:query('select * from level where id=?', charID):poll(-1)
            local level = { 0, 0 }
            if qh and #qh >= 1 then
                level = fromJSON(qh[1].value) or { 0, 0 }
            end
            v:setData('levelhour', level)
        end
    end
end)

function addExp(player, xp)
    if isElement(player) and tonumber(xp) then
        xp = tonumber(xp)
        local lvl = player:getData("levelhour") or { 0, 0 }
        if lvl then
            lvl[1] = lvl[1] + xp
            if lvl[1] % 1000 == 0 then
                lvl[2] = lvl[2] + 1
                player:outputChat("[CLRP]: Acabas de subir de nivel!", 255, 255, 255)
            end
            player:setData("levelhour", lvl)
        end
    end
end

function getFactionUniforms(factionID, genero)
    factionID = tonumber(factionID)
    genero = tonumber(genero) or 1
    if not factionID then return false end
    for _, v in pairs(Config) do
        if v.faccionID == factionID then
            local list = v[genero] or v[1] or {}
            local uniforms = {}
            for _, u in ipairs(list) do
                if type(u) == "table" and u[1] and u[2] then
                    table.insert(uniforms, { skinID = u[1], name = u[2] })
                end
            end
            return { title = v.title or "Uniformes", uniforms = uniforms }
        end
    end
    return false
end

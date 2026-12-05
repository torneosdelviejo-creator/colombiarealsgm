--[[
    MDT backend (ex tablet-ui) integrado en Hoja de Servicio.
    Si tablet-ui esta corriendo, este archivo NO registra handlers
    para evitar respuestas duplicadas.
]]

local TABLET_RES = "tablet-ui"
local function tabletUiRunning()
    local r = getResourceFromName(TABLET_RES)
    return r and getResourceState(r) == "running"
end

if tabletUiRunning() then
    outputDebugString("[servicio_logros] tablet-ui activo: MDT server delegado a tablet-ui", 3)
    return
end

local function canOpenTablet(player)
    if not isElement(player) then return false end

    local enc1 = getElementData(player, "enc1")
    local enc13 = getElementData(player, "enc13")
    if enc1 == true or enc1 == 1 or enc1 == "1" or enc13 == true or enc13 == 1 or enc13 == "1" then
        return true
    end

    if exports and exports.factions then
        if exports.factions:isPlayerInFaction(player, 1) or exports.factions:isPlayerInFaction(player, 13) then
            return true
        end
    end

    local dataFaction = getElementData(player, "faction:id")
        or getElementData(player, "factionID")
        or getElementData(player, "faction")
    dataFaction = tonumber(dataFaction)

    return dataFaction == 1 or dataFaction == 13
end

addEvent("tablet-ui:requestOpen", true)
addEventHandler("tablet-ui:requestOpen", root, function()
    if client and source ~= client then return end
    local player = client or source

    if canOpenTablet(player) then
        triggerClientEvent(player, "tablet-ui:openAuthorized", player)
    else
        triggerClientEvent(player, "tablet-ui:openDenied", player, "[MDT] Necesitas la contraseña para acceder a la camara.")
    end
end)

local function withAuthorizedPlayer(sourceElem, fn)
    if client and sourceElem ~= client then return end
    local player = client or sourceElem
    if not isElement(player) then return end
    if not canOpenTablet(player) then
        triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] No autorizado.", 220, 80, 80)
        return
    end
    fn(player)
end

--- SQL: escapar comillas simples (uso en LIKE / WHERE)
local function sqlEsc(s)
    return tostring(s or ""):gsub("'", "''")
end

local PAGE_DEFAULT = 25
local PAGE_MAX = 50

local function clampPageSize(n)
    n = tonumber(n) or PAGE_DEFAULT
    return math.max(10, math.min(PAGE_MAX, math.floor(n)))
end

local function sendOrdersList(player, page, pageSize, filterNombre, filterEstadoIndex)
    page = math.max(1, tonumber(page) or 1)
    pageSize = clampPageSize(pageSize)
    local offset = (page - 1) * pageSize
    filterNombre = sqlEsc(filterNombre or "")

    local estados = { "Todos", "Urgente", "Activa", "Suspendida", "Eliminada" }
    local estado = estados[tonumber(filterEstadoIndex) or 1] or "Todos"

    local where = { "1=1" }
    if filterNombre ~= "" then
        table.insert(where, string.format(
            "(LOWER(CAST(ordenID AS CHAR)) LIKE LOWER('%%%s%%') OR LOWER(nombre) LIKE LOWER('%%%s%%') OR LOWER(COALESCE(razon,'')) LIKE LOWER('%%%s%%'))",
            filterNombre, filterNombre, filterNombre
        ))
    end
    if estado ~= "Todos" then
        table.insert(where, string.format("LOWER(COALESCE(estado,'')) LIKE LOWER('%%%s%%')", sqlEsc(string.lower(estado))))
    end
    local whereSql = table.concat(where, " AND ")

    local countRow = exports.sql:query_assoc_single("SELECT COUNT(*) AS c FROM ordenes WHERE " .. whereSql)
    local total = tonumber(countRow and countRow.c) or 0

    local rows = exports.sql:query_assoc(string.format(
        "SELECT * FROM ordenes WHERE %s ORDER BY ordenID DESC LIMIT %d OFFSET %d",
        whereSql, pageSize, offset
    )) or {}

    triggerClientEvent(player, "tablet-ui:orders:listResponse", player, rows, total, page, pageSize)
end

addEvent("tablet-ui:orders:listRequest", true)
addEventHandler("tablet-ui:orders:listRequest", root, function(page, pageSize, filterNombre, filterEstadoIndex)
    withAuthorizedPlayer(source, function(player)
        sendOrdersList(player, page, pageSize, filterNombre, filterEstadoIndex)
    end)
end)

addEvent("tablet-ui:orders:create", true)
addEventHandler("tablet-ui:orders:create", root, function(nombre, razon)
    withAuthorizedPlayer(source, function(player)
        nombre = tostring(nombre or ""):gsub("^%s+", ""):gsub("%s+$", "")
        razon = tostring(razon or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if nombre == "" or razon == "" then
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Completa nombre/matricula y razon.", 220, 80, 80)
            return
        end
        local agente = tostring(getPlayerName(player):gsub("_", " "))
        local _, err = exports.sql:query_insertid(
            "INSERT INTO `ordenes` (`ordenID`, `nombre`, `razon`, `agente`, `estado`, `fecha`) VALUES (NULL, '%s', '%s', '%s', 'Activa', CURRENT_TIMESTAMP);",
            nombre,
            razon,
            agente
        )
        if err then
            outputDebugString("[tablet-ui] create order error: " .. tostring(err))
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Error al emitir la orden.", 220, 80, 80)
            return
        end
        triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Orden emitida correctamente.", 80, 200, 120)
    end)
end)

addEvent("tablet-ui:orders:update", true)
addEventHandler("tablet-ui:orders:update", root, function(ordenID, estado, razon)
    withAuthorizedPlayer(source, function(player)
        ordenID = tonumber(ordenID)
        estado = tostring(estado or "")
        razon = tostring(razon or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if not ordenID or estado == "" or razon == "" then
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Datos invalidos para modificar.", 220, 80, 80)
            return
        end
        local agente = tostring(getPlayerName(player):gsub("_", " "))
        local _, err1 = exports.sql:query_free("UPDATE `ordenes` SET `razon` = '%s' WHERE `ordenes`.`ordenID` = " .. ordenID, razon .. "(" .. agente .. ")")
        local _, err2 = exports.sql:query_free("UPDATE `ordenes` SET `estado` = '%s' WHERE `ordenes`.`ordenID` = " .. ordenID, estado)
        if err1 or err2 then
            outputDebugString("[tablet-ui] update order error: " .. tostring(err1 or err2))
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Error al modificar la orden.", 220, 80, 80)
            return
        end
        triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Orden modificada correctamente.", 80, 200, 120)
    end)
end)

addEvent("tablet-ui:orders:delete", true)
addEventHandler("tablet-ui:orders:delete", root, function(ordenID)
    withAuthorizedPlayer(source, function(player)
        ordenID = tonumber(ordenID)
        if not ordenID then
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Orden invalida.", 220, 80, 80)
            return
        end
        local agente = tostring(getPlayerName(player):gsub("_", " "))
        local _, err = exports.sql:query_free(
            "UPDATE `ordenes` SET `estado` = '%s' WHERE `ordenes`.`ordenID` = " .. ordenID,
            "Eliminada(" .. agente .. ")"
        )
        if err then
            outputDebugString("[tablet-ui] delete order error: " .. tostring(err))
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Error al eliminar la orden.", 220, 80, 80)
            return
        end
        triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Orden eliminada correctamente.", 80, 200, 120)
        -- Lista la refresca el cliente al recibir notify
    end)
end)

local function sendFinesList(player, page, pageSize, filterStr)
    page = math.max(1, tonumber(page) or 1)
    pageSize = clampPageSize(pageSize)
    local offset = (page - 1) * pageSize
    filterStr = sqlEsc(tostring(filterStr or ""):gsub("^%s+", ""):gsub("%s+$", ""))

    local where = "1=1"
    if filterStr ~= "" then
        where = where .. string.format(
            " AND (" ..
            "LOWER(CONCAT(m.ind,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(COALESCE(m.agente,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(CONCAT(m.characterID,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(COALESCE(ch.characterName,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(CONCAT(m.cantidad,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(COALESCE(m.razon,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(COALESCE(m.fecha,'')) LIKE LOWER('%%%s%%')" ..
            ")",
            filterStr, filterStr, filterStr, filterStr, filterStr, filterStr, filterStr
        )
    end

    local countRow = exports.sql:query_assoc_single("SELECT COUNT(*) AS c FROM multas m LEFT JOIN characters ch ON ch.characterID = m.characterID WHERE " .. where)
    local total = tonumber(countRow and countRow.c) or 0

    local rows = exports.sql:query_assoc(string.format(
        "SELECT m.*, IFNULL(ch.characterName, '') AS multadoNombre FROM multas m LEFT JOIN characters ch ON ch.characterID = m.characterID WHERE %s ORDER BY m.ind DESC LIMIT %d OFFSET %d",
        where, pageSize, offset
    )) or {}

    triggerClientEvent(player, "tablet-ui:fines:listResponse", player, rows, total, page, pageSize)
end

addEvent("tablet-ui:fines:listRequest", true)
addEventHandler("tablet-ui:fines:listRequest", root, function(page, pageSize, filterStr)
    withAuthorizedPlayer(source, function(player)
        sendFinesList(player, page, pageSize, filterStr)
    end)
end)

addEvent("tablet-ui:fines:notify", true)

addEvent("tablet-ui:fines:create", true)
addEventHandler("tablet-ui:fines:create", root, function(targetIdOrName, cantidad, razon)
    withAuthorizedPlayer(source, function(player)
        targetIdOrName = tostring(targetIdOrName or ""):gsub("^%s+", ""):gsub("%s+$", "")
        cantidad = tonumber(cantidad)
        razon = tostring(razon or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if targetIdOrName == "" or not cantidad or cantidad <= 0 or razon == "" then
            triggerClientEvent(player, "tablet-ui:fines:notify", player, "[MDT] Completa ID, cantidad y razon.", 220, 80, 80)
            return
        end

        -- Igual que /multar [id]: resolver jugador online por playerid/nombre
        local targetPlayer = nil
        local characterID = nil
        if exports and exports.players and type(exports.players.getFromName) == "function" then
            local ok, other = pcall(function()
                return exports.players:getFromName(player, targetIdOrName)
            end)
            if ok and isElement(other) then
                targetPlayer = other
                characterID = exports.players:getCharacterID(other)
            end
        end

        if not characterID then
            -- Fallback: buscar por elementData playerid
            local wantId = tonumber(targetIdOrName)
            if wantId then
                for _, plr in ipairs(getElementsByType("player")) do
                    local pid = tonumber(getElementData(plr, "playerid") or getElementData(plr, "id"))
                    if pid == wantId then
                        targetPlayer = plr
                        if exports.players then
                            characterID = exports.players:getCharacterID(plr)
                        end
                        break
                    end
                end
            end
        end

        if not characterID then
            triggerClientEvent(player, "tablet-ui:fines:notify", player, "[MDT] Jugador no encontrado (usa ID online).", 220, 80, 80)
            return
        end

        local agente = tostring(getPlayerName(player):gsub("_", " "))
        local created = false

        if exports and exports.policia and type(exports.policia.addMulta) == "function" then
            local success, err = pcall(function()
                exports.policia:addMulta(characterID, cantidad, agente, 1, razon)
            end)
            if success then
                created = true
            else
                outputDebugString("[servicio_logros] addMulta export error: " .. tostring(err))
            end
        end

        if not created then
            local _, err = exports.sql:query_insertid(
                "INSERT INTO multas (characterID, cantidad, agente, estado, razon) VALUES (" ..
                characterID .. ", " .. cantidad .. ", '%s', 1, '%s')",
                agente, razon
            )
            if err then
                outputDebugString("[servicio_logros] create fine error: " .. tostring(err))
                triggerClientEvent(player, "tablet-ui:fines:notify", player, "[MDT] Error al emitir la multa.", 220, 80, 80)
                return
            end
            created = true
            if type(servicio_addFine) == "function" then
                servicio_addFine(player, 1)
            end
        end

        if isElement(targetPlayer) then
            outputChatBox("#ffffff---#FF9B00Has sido multado por un oficial#ffffff---", targetPlayer, 255, 155, 0, true)
            outputChatBox("#ffffff- #FF9B00Motivo: #ffffff" .. razon, targetPlayer, 255, 255, 255, true)
            outputChatBox("#ffffff- #FF9B00Cantidad: #ffffff" .. cantidad .. "$", targetPlayer, 255, 255, 255, true)
            outputChatBox("#ffffff- #FF9B00Agente: #ffffff" .. agente, targetPlayer, 255, 255, 255, true)
        end

        triggerClientEvent(player, "tablet-ui:fines:notify", player, "[MDT] Multa emitida (ID " .. tostring(targetIdOrName) .. ").", 80, 200, 120)
    end)
end)

local function getTabletFactionForPlayer(player)
    if not isElement(player) then return nil end
    if exports and exports.factions then
        if exports.factions:isPlayerInFaction(player, 1, 1) then return 1 end
        if exports.factions:isPlayerInFaction(player, 13, 1) then return 13 end
        if exports.factions:isPlayerInFaction(player, 1) then return 1 end
        if exports.factions:isPlayerInFaction(player, 13) then return 13 end
    end
    local dataFaction = tonumber(getElementData(player, "faction:id") or getElementData(player, "factionID") or getElementData(player, "faction"))
    if dataFaction == 1 or dataFaction == 13 then
        return dataFaction
    end
    return nil
end

addEventHandler("onResourceStart", resourceRoot, function()
    exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS faction_member_plates (
            plateID INTEGER PRIMARY KEY AUTO_INCREMENT,
            characterID INTEGER NOT NULL,
            factionID INTEGER NOT NULL,
            plateNumber VARCHAR(32) NOT NULL,
            updatedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            UNIQUE KEY uniq_character_faction_plate (characterID, factionID)
        )
    ]])
end)

local function sendFactionMembers(player, page, pageSize, filterStr)
    page = math.max(1, tonumber(page) or 1)
    pageSize = clampPageSize(pageSize)
    local offset = (page - 1) * pageSize
    filterStr = sqlEsc(tostring(filterStr or ""):gsub("^%s+", ""):gsub("%s+$", ""))

    local fid = getTabletFactionForPlayer(player)
    if not fid then
        triggerClientEvent(player, "tablet-ui:members:listResponse", player, {}, 0, page, pageSize, 0)
        return
    end

    -- Limpieza defensiva: elimina relaciones huérfanas (character borrado y relación existente).
    exports.sql:query_free(
        "DELETE FROM character_to_factions WHERE factionID = " .. fid .. " AND characterID NOT IN (SELECT characterID FROM characters)"
    )

    local where = "cf.factionID = " .. fid
    if filterStr ~= "" then
        where = where .. string.format(
            " AND (" ..
            "LOWER(COALESCE(c.characterName,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(CONCAT(cf.factionRank,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(COALESCE(fr.factionRankName,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(CONCAT(cf.factionLeader,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(CONCAT(cf.factionSueldo,'')) LIKE LOWER('%%%s%%')" ..
            ")",
            filterStr, filterStr, filterStr, filterStr, filterStr
        )
    end

    local baseFrom = " FROM character_to_factions cf INNER JOIN characters c ON c.characterID = cf.characterID LEFT JOIN faction_ranks fr ON fr.factionID = cf.factionID AND fr.factionRankID = cf.factionRank LEFT JOIN faction_member_plates fp ON fp.characterID = cf.characterID AND fp.factionID = cf.factionID WHERE " .. where
    local countRow = exports.sql:query_assoc_single("SELECT COUNT(*) AS c" .. baseFrom)
    local total = tonumber(countRow and countRow.c) or 0

    local rows = exports.sql:query_assoc(string.format(
        "SELECT c.characterID, c.characterName, cf.factionLeader, cf.factionRank, cf.factionSueldo, DATEDIFF(NOW(), c.lastLogin) AS daysOffline, IFNULL(fr.factionRankName, CONCAT('Rango ', cf.factionRank)) AS rangoNombre, IFNULL(fp.plateNumber, '') AS plateNumber%s ORDER BY cf.factionRank DESC, c.characterName ASC LIMIT %d OFFSET %d",
        baseFrom, pageSize, offset
    )) or {}

    for _, r in ipairs(rows) do
        local online = false
        local pID = -1
        local hours = 0.0
        local inService = false
        if r.characterName and r.characterName ~= "" then
            local target = getPlayerFromName(tostring(r.characterName):gsub(" ", "_"))
            if target and isElement(target) and exports.players:isLoggedIn(target) then
                online = true
                pID = getElementData(target, "playerid") or -1
                if tonumber(fid) == 1 then
                    local duty = getElementData(target, "duty")
                    inService = duty and true or false
                elseif tonumber(fid) == 13 then
                    local dutyMari = getElementData(target, "dutyMari")
                    inService = dutyMari and true or false
                end
            end
        end
        r.online = online and 1 or 0
        r.playerID = pID
        r.sessionHours = hours
        r.inService = inService and 1 or 0
    end

    triggerClientEvent(player, "tablet-ui:members:listResponse", player, rows, total, page, pageSize, fid)
end

addEvent("tablet-ui:members:listRequest", true)
addEventHandler("tablet-ui:members:listRequest", root, function(page, pageSize, filterStr)
    withAuthorizedPlayer(source, function(player)
        sendFactionMembers(player, page, pageSize, filterStr)
    end)
end)

local function removeFactionMemberPlate(characterID, factionID)
    characterID = tonumber(characterID)
    factionID = tonumber(factionID)
    if not characterID or not factionID then return end
    exports.sql:query_free("DELETE FROM faction_member_plates WHERE characterID = " .. characterID .. " AND factionID = " .. factionID)
end

addEvent("tablet-ui:members:setPlate", true)
addEventHandler("tablet-ui:members:setPlate", root, function(characterID, plateNumber)
    withAuthorizedPlayer(source, function(player)
        local factionID = getTabletFactionForPlayer(player)
        characterID = tonumber(characterID)
        plateNumber = tostring(plateNumber or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if not factionID or not characterID then
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Datos invalidos para placa.", 220, 80, 80)
            return
        end
        if not canManageFactionLikeF3(player, factionID) then
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Solo lideres y directivos pueden gestionar placas.", 220, 80, 80)
            return
        end
        if not characterHasFaction(characterID, factionID) then
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Ese miembro no pertenece a tu faccion.", 220, 80, 80)
            return
        end
        if plateNumber == "" or #plateNumber > 32 then
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Ingresa una placa valida.", 220, 80, 80)
            return
        end
        local safePlate = sqlEsc(plateNumber)
        exports.sql:query_free(
            "INSERT INTO faction_member_plates (characterID, factionID, plateNumber) VALUES (" .. characterID .. ", " .. factionID .. ", '" .. safePlate .. "') ON DUPLICATE KEY UPDATE plateNumber = '" .. safePlate .. "', updatedAt = CURRENT_TIMESTAMP"
        )
        triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Placa asignada correctamente.", 80, 200, 120)
        sendFactionMembers(player, 1, PAGE_DEFAULT, "")
    end)
end)

addEvent("tablet-ui:members:deletePlate", true)
addEventHandler("tablet-ui:members:deletePlate", root, function(characterID)
    withAuthorizedPlayer(source, function(player)
        local factionID = getTabletFactionForPlayer(player)
        characterID = tonumber(characterID)
        if not factionID or not characterID then
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Datos invalidos para eliminar placa.", 220, 80, 80)
            return
        end
        if not canManageFactionLikeF3(player, factionID) then
            triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Solo lideres y directivos pueden gestionar placas.", 220, 80, 80)
            return
        end
        removeFactionMemberPlate(characterID, factionID)
        triggerClientEvent(player, "tablet-ui:orders:notify", player, "[MDT] Placa eliminada correctamente.", 80, 200, 120)
        sendFactionMembers(player, 1, PAGE_DEFAULT, "")
    end)
end)

local ALLOWED_WEAPONS_SAME_FACTION = { [24] = true, [29] = true, [31] = true }
local ALLOWED_WEAPONS_FACTION5 = { [24] = true, [29] = true }

local function getPlayerTabletFaction(player)
    return getTabletFactionForPlayer(player)
end

local canManageFactionLikeF3

canManageFactionLikeF3 = function(player, factionID)
    if not isElement(player) or not factionID then return false end
    return (exports.factions and exports.factions:isPlayerInFaction(player, factionID, 1))
        or getElementData(player, "account:gmduty")
        or (exports.players and exports.players:getOption(player, "staffduty"))
        or false
end

local function isFactionLeadership(player, factionID)
    if not isElement(player) or not factionID then return false end
    return exports.factions and exports.factions:isPlayerInFaction(player, factionID, 1) or false
end

local function characterHasFaction(characterID, factionID)
    characterID = tonumber(characterID)
    factionID = tonumber(factionID)
    if not characterID or not factionID then return false end
    local row = exports.sql:query_assoc_single(
        "SELECT 1 AS ok FROM character_to_factions WHERE characterID = " .. characterID .. " AND factionID = " .. factionID .. " LIMIT 1"
    )
    return row and row.ok and true or false
end

local function canGrantWeaponLicense(actor, targetPlayer, weaponID)
    local targetCID = exports.players:getCharacterID(targetPlayer)
    if not targetCID then return false, "No autorizado." end

    if characterHasFaction(targetCID, 1) and exports.factions:isPlayerInFaction(actor, 1) then
        if not canManageFactionLikeF3(actor, 1) then
            return false, "Solo lideres y directivos pueden otorgar licencias a su faccion."
        end
        if not ALLOWED_WEAPONS_SAME_FACTION[weaponID] then
            return false, "Solo puedes otorgar licencias 24, 29 y 31 a tu faccion."
        end
        return true
    end

    if characterHasFaction(targetCID, 13) and exports.factions:isPlayerInFaction(actor, 13) then
        if not canManageFactionLikeF3(actor, 13) then
            return false, "Solo lideres y directivos pueden otorgar licencias a su faccion."
        end
        if not ALLOWED_WEAPONS_SAME_FACTION[weaponID] then
            return false, "Solo puedes otorgar licencias 24, 29 y 31 a tu faccion."
        end
        return true
    end

    if characterHasFaction(targetCID, 5) then
        if not (exports.factions:isPlayerInFaction(actor, 1) or exports.factions:isPlayerInFaction(actor, 13)) then
            return false, "Solo miembros de faccion 1 o 13 pueden otorgar licencias a la faccion 5."
        end
        if not ALLOWED_WEAPONS_FACTION5[weaponID] then
            return false, "A la faccion 5 solo puedes otorgarle licencias 24 y 29."
        end
        return true
    end

    return false, "Solo puedes otorgar licencias a tu faccion o a la faccion 5."
end

local function resolvePlayerTarget(player, targetName)
    targetName = tostring(targetName or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if targetName == "" then return nil end

    local other = exports.players:getFromName(player, targetName)
    if other and isElement(other) then
        return other
    end

    local normalized = targetName:gsub(" ", "_")
    if normalized ~= targetName then
        other = exports.players:getFromName(player, normalized)
        if other and isElement(other) then
            return other
        end
    end

    return nil
end

local function canRevokeWeaponLicense(actor, row)
    if not row then return false, "No autorizado." end
    local targetCID = tonumber(row.cID)
    local weaponID = tonumber(row.weapon)
    if not targetCID or not weaponID then return false, "Licencia invalida." end

    if characterHasFaction(targetCID, 1) and exports.factions:isPlayerInFaction(actor, 1) then
        if not canManageFactionLikeF3(actor, 1) then
            return false, "Solo lideres y directivos pueden anular licencias de su faccion."
        end
        return true
    end

    if characterHasFaction(targetCID, 13) and exports.factions:isPlayerInFaction(actor, 13) then
        if not canManageFactionLikeF3(actor, 13) then
            return false, "Solo lideres y directivos pueden anular licencias de su faccion."
        end
        return true
    end

    if characterHasFaction(targetCID, 5) and ALLOWED_WEAPONS_FACTION5[weaponID] then
        if not (exports.factions:isPlayerInFaction(actor, 1) or exports.factions:isPlayerInFaction(actor, 13)) then
            return false, "No puedes anular esta licencia."
        end
        return true
    end

    return false, "No puedes anular esta licencia."
end

local function sendWeaponLicenses(player, page, pageSize, filterStr)
    local actorFaction = getPlayerTabletFaction(player)
    if not actorFaction then
        triggerClientEvent(player, "tablet-ui:weapons:listResponse", player, {}, 0, 1, clampPageSize(pageSize), 0, false)
        return
    end
    page = math.max(1, tonumber(page) or 1)
    pageSize = clampPageSize(pageSize)
    local offset = (page - 1) * pageSize
    filterStr = sqlEsc(tostring(filterStr or ""):gsub("^%s+", ""):gsub("%s+$", ""))

    local where = "la.status = 0"
    if filterStr ~= "" then
        where = where .. string.format(
            " AND (" ..
            "LOWER(CONCAT(la.licenciaID,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(CONCAT(la.weapon,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(CONCAT(la.cost,'')) LIKE LOWER('%%%s%%') " ..
            "OR LOWER(COALESCE(la.time,'')) LIKE LOWER('%%%s%%')" ..
            ")",
            filterStr, filterStr, filterStr, filterStr
        )
    end

    local fromSql = " FROM licencias_armas la WHERE " .. where
    local countRow = exports.sql:query_assoc_single("SELECT COUNT(*) AS c" .. fromSql)
    local total = tonumber(countRow and countRow.c) or 0
    local rowsSql = string.format(
        "SELECT la.*%s ORDER BY la.licenciaID DESC LIMIT %d OFFSET %d",
        fromSql, pageSize, offset
    )
    local rows = exports.sql:query_assoc(rowsSql) or {}
    if total > 0 and #rows == 0 then
        outputDebugString("[tablet-ui] sendWeaponLicenses rows query returned 0 with total=" .. tostring(total))
        outputDebugString("[tablet-ui] SQL: " .. rowsSql)
    end

    for _, row in ipairs(rows) do
        local titular = exports.sql:query_assoc_single("SELECT characterName FROM characters WHERE characterID = " .. tonumber(row.cID or 0))
        local emisor = exports.sql:query_assoc_single("SELECT characterName FROM characters WHERE characterID = " .. tonumber(row.cIDJusticia or 0))
        local anulador = exports.sql:query_assoc_single("SELECT characterName FROM characters WHERE characterID = " .. tonumber(row.cIDJusticiaNull or 0))
        row.titularNombre = titular and titular.characterName or "Desconocido"
        row.emisorNombre = emisor and emisor.characterName or "N/A"
        row.anuladorNombre = anulador and anulador.characterName or "N/A"
    end

    triggerClientEvent(player, "tablet-ui:weapons:listResponse", player, rows, total, page, pageSize, actorFaction, isFactionLeadership(player, actorFaction) and true or false)
end

addEvent("tablet-ui:weapons:listRequest", true)
addEventHandler("tablet-ui:weapons:listRequest", root, function(page, pageSize, filterStr)
    withAuthorizedPlayer(source, function(player)
        sendWeaponLicenses(player, page, pageSize, filterStr)
    end)
end)

addEvent("tablet-ui:weapons:grant", true)
addEventHandler("tablet-ui:weapons:grant", root, function(targetName, weaponID)
    withAuthorizedPlayer(source, function(player)
        local actorFaction = getPlayerTabletFaction(player)
        weaponID = tonumber(weaponID)
        if not actorFaction or not weaponID then
            triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] Datos invalidos para licencia.", 220, 80, 80)
            return
        end
        if not ALLOWED_WEAPONS_SAME_FACTION[weaponID] and not ALLOWED_WEAPONS_FACTION5[weaponID] then
            triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] Arma no permitida.", 220, 80, 80)
            return
        end
        local other = resolvePlayerTarget(player, targetName)
        if not other or not isElement(other) then
            triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] Jugador no encontrado o no conectado.", 220, 80, 80)
            return
        end
        local ok, msg = canGrantWeaponLicense(player, other, weaponID)
        if not ok then
            triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] " .. tostring(msg), 220, 80, 80)
            return
        end

        local otherCID = exports.players:getCharacterID(other)
        local actorCID = exports.players:getCharacterID(player)
        local licenciaID, err = exports.sql:query_insertid(
            "INSERT INTO `licencias_armas` (`licenciaID`, `cID`, `cIDJusticia`, `cost`, `weapon`, `status`, `time`) VALUES (NULL, '%s', '%s', '%s', '%s', '0', CURRENT_TIMESTAMP);",
            tostring(otherCID),
            tostring(actorCID),
            "0",
            tostring(weaponID)
        )
        if not licenciaID then
            outputDebugString("[tablet-ui] grant weapon license error: " .. tostring(err))
            triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] Error al otorgar la licencia.", 220, 80, 80)
            return
        end
        exports.items:give(other, 29, tostring(weaponID), "Arma " .. tostring(weaponID), 1)
        triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] Licencia otorgada correctamente.", 80, 200, 120)
        triggerClientEvent(other, "tablet-ui:weapons:notify", other, "[MDT] Se te ha otorgado una licencia de arma " .. tostring(weaponID) .. ".", 80, 200, 120)
    end)
end)

addEvent("tablet-ui:weapons:revoke", true)
addEventHandler("tablet-ui:weapons:revoke", root, function(licenseID)
    withAuthorizedPlayer(source, function(player)
        licenseID = tonumber(licenseID)
        if not getPlayerTabletFaction(player) or not licenseID then
            triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] Licencia invalida.", 220, 80, 80)
            return
        end
        local row = exports.sql:query_assoc_single("SELECT * FROM licencias_armas WHERE licenciaID = " .. licenseID)
        if not row then
            triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] Licencia no encontrada.", 220, 80, 80)
            return
        end
        if tonumber(row.status) ~= 0 then
            triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] La licencia ya esta anulada.", 220, 80, 80)
            return
        end
        local ok, msg = canRevokeWeaponLicense(player, row)
        if not ok then
            triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] " .. tostring(msg), 220, 80, 80)
            return
        end
        exports.sql:query_free("UPDATE licencias_armas SET status = 55 WHERE licenciaID = " .. licenseID)
        exports.sql:query_free("UPDATE licencias_armas SET cIDJusticiaNull = " .. tostring(exports.players:getCharacterID(player)) .. " WHERE licenciaID = " .. licenseID)
        triggerClientEvent(player, "tablet-ui:weapons:notify", player, "[MDT] Licencia anulada correctamente.", 80, 200, 120)
    end)
end)

local function hexToRgbText(hex)
    hex = tostring(hex or ""):gsub("#", "")
    if #hex ~= 6 then return tostring(hex ~= "" and hex or "N/A") end
    local r = tonumber(hex:sub(1, 2), 16)
    local g = tonumber(hex:sub(3, 4), 16)
    local b = tonumber(hex:sub(5, 6), 16)
    if not r or not g or not b then return hex end
    return string.format("%s (%d,%d,%d)", "#" .. string.upper(hex), r, g, b)
end

local function getVehicleOwnerName(ownerID)
    ownerID = tonumber(ownerID)
    if not ownerID then return "Sin propietario" end
    if ownerID > 0 then
        local row = exports.sql:query_assoc_single("SELECT characterName FROM characters WHERE characterID = " .. ownerID)
        return row and tostring(row.characterName or ""):gsub("_", " ") or ("CID " .. ownerID)
    elseif ownerID < 0 then
        local factionID = math.abs(ownerID)
        local row = exports.sql:query_assoc_single("SELECT factionName FROM factions WHERE factionID = " .. factionID)
        return row and row.factionName or ("Faccion " .. factionID)
    end
    return "Sin propietario"
end

local function formatUnixDate(ts)
    ts = tonumber(ts)
    if not ts then return nil end
    local rt = getRealTime(ts)
    if not rt then return tostring(ts) end
    return string.format("%04d-%02d-%02d %02d:%02d:%02d", rt.year + 1900, rt.month + 1, rt.monthday, rt.hour, rt.minute, rt.second)
end

local function sendVehicleLookup(player, plate)
    plate = tostring(plate or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if plate == "" then
        triggerClientEvent(player, "tablet-ui:vehicle:notify", player, "[MDT] Ingresa una matricula o ID del vehiculo.", 220, 80, 80)
        return
    end

    local vehicle = nil
    local vehicleIDSearch = tonumber(plate)
    if vehicleIDSearch then
        vehicle = exports.sql:query_assoc_single(
            "SELECT * FROM vehicles WHERE vehicleID = " .. vehicleIDSearch .. " LIMIT 1"
        )
    end
    if not vehicle then
        local esc = exports.sql:escape_string(plate) or ""
        vehicle = exports.sql:query_assoc_single(
            "SELECT * FROM vehicles WHERE numberplate LIKE '%" .. esc .. "%' ORDER BY vehicleID DESC LIMIT 1"
        )
    end
    if not vehicle then
        triggerClientEvent(player, "tablet-ui:vehicle:response", player, nil)
        triggerClientEvent(player, "tablet-ui:vehicle:notify", player, "[MDT] No se encontro ningun vehiculo con esa matricula o ID.", 220, 80, 80)
        return
    end

    local vehicleID = tonumber(vehicle.vehicleID)
    local ownerID = tonumber(vehicle.characterID)
    local robberyRows = exports.sql:query_assoc(
        "SELECT r.roboID, r.fecha, r.sospechoso, r.lugar, r.charIDLadron " ..
        "FROM robos r " ..
        "LEFT JOIN vehicles v ON v.vehicleID = r.objetoID " ..
        "WHERE r.tipo = 1 AND (" ..
            "r.objetoID = " .. vehicleID .. " " ..
            "OR v.vehicleID = " .. vehicleID .. " " ..
            "OR v.numberplate = '" .. tostring(exports.sql:escape_string(vehicle.numberplate or "") or "") .. "'" ..
        ") " ..
        "ORDER BY r.roboID DESC"
    ) or {}
    local latestRobbery = robberyRows[1]
    local depositoActive = exports.sql:query_assoc_single("SELECT depositoID, razon, agente, fecha, estado FROM deposito WHERE vehicleID = " .. vehicleID .. " AND estado = 'En deposito' ORDER BY depositoID DESC LIMIT 1")
    local depositoCountRow = exports.sql:query_assoc_single("SELECT COUNT(*) AS c FROM deposito WHERE vehicleID = " .. vehicleID)

    local latestThiefName = nil
    if latestRobbery and tonumber(latestRobbery.charIDLadron) then
        local thiefRow = exports.sql:query_assoc_single("SELECT characterName FROM characters WHERE characterID = " .. tonumber(latestRobbery.charIDLadron))
        latestThiefName = thiefRow and tostring(thiefRow.characterName or ""):gsub("_", " ") or nil
    end

    local payload = {
        vehicleID = vehicleID,
        model = tonumber(vehicle.model) or 0,
        modelName = getVehicleNameFromModel(tonumber(vehicle.model) or 0) or tostring(vehicle.model or "N/A"),
        matricula = tostring(vehicle.numberplate or ""),
        propietario = getVehicleOwnerName(ownerID),
        ownerID = ownerID or 0,
        color1 = hexToRgbText(vehicle.color1),
        color2 = hexToRgbText(vehicle.color2),
        color3 = hexToRgbText(vehicle.color3),
        interior = tonumber(vehicle.interior) or 0,
        dimension = tonumber(vehicle.dimension) or 0,
        inactivo = tonumber(vehicle.inactivo) or 0,
        cepo = tonumber(vehicle.cepo) or 0,
        garaje = tonumber(vehicle.garaje) or 0,
        hurtosActivos = latestRobbery and 1 or 0,
        hurtosHistoricos = #robberyRows,
        reportesDeposito = tonumber(depositoCountRow and depositoCountRow.c) or 0,
        ultimoHurtoFecha = latestRobbery and formatUnixDate(latestRobbery.fecha) or nil,
        ultimoHurtoLugar = latestRobbery and latestRobbery.lugar or nil,
        ultimoHurtoSospechoso = latestRobbery and ((latestRobbery.sospechoso and latestRobbery.sospechoso ~= "" and latestRobbery.sospechoso) or latestThiefName) or nil,
        depositoActivo = depositoActive and 1 or 0,
        depositoFecha = depositoActive and depositoActive.fecha or nil,
        depositoRazon = depositoActive and depositoActive.razon or nil,
        depositoAgente = depositoActive and depositoActive.agente or nil,
        depositoEstado = depositoActive and depositoActive.estado or nil,
    }

    triggerClientEvent(player, "tablet-ui:vehicle:response", player, payload)
end

addEvent("tablet-ui:vehicle:lookup", true)
addEventHandler("tablet-ui:vehicle:lookup", root, function(plate)
    withAuthorizedPlayer(source, function(player)
        sendVehicleLookup(player, plate)
    end)
end)

local function sendStolenVehicles(player, page, pageSize, filterStr)
    page = math.max(1, tonumber(page) or 1)
    pageSize = clampPageSize(pageSize)
    local offset = (page - 1) * pageSize
    local rawFilter = tostring(filterStr or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local esc = exports.sql:escape_string(rawFilter or "") or ""

    local fromSql = [[FROM robos r LEFT JOIN vehicles v ON v.vehicleID = r.objetoID WHERE r.tipo = 1]]
    if esc ~= "" then
        fromSql = fromSql .. " AND (" ..
            "IFNULL(v.numberplate,'') LIKE '%" .. esc .. "%' " ..
            "OR CONCAT(r.objetoID,'') LIKE '%" .. esc .. "%' " ..
            "OR CONCAT(r.roboID,'') LIKE '%" .. esc .. "%' " ..
            "OR IFNULL(r.model,'') LIKE '%" .. esc .. "%' " ..
            "OR IFNULL(r.sospechoso,'') LIKE '%" .. esc .. "%' " ..
            "OR IFNULL(r.lugar,'') LIKE '%" .. esc .. "%' " ..
            "OR IFNULL(r.fecha,'') LIKE '%" .. esc .. "%'" ..
        ")"
    end

    local countRow, countErr = exports.sql:query_assoc_single("SELECT COUNT(*) AS c " .. fromSql)
    if countErr then
        outputDebugString("[tablet-ui] stolen count query error: " .. tostring(countErr))
    end
    local total = tonumber(countRow and countRow.c) or 0

    local rows, rowsErr = exports.sql:query_assoc(
        "SELECT r.*, IFNULL(v.numberplate, '') AS matricula " ..
        fromSql ..
        " ORDER BY r.roboID DESC LIMIT " .. tonumber(pageSize) .. " OFFSET " .. tonumber(offset)
    )
    if rowsErr then
        outputDebugString("[tablet-ui] stolen list query error: " .. tostring(rowsErr))
    end
    rows = rows or {}

    -- Fallback de seguridad: si el query filtrado falla por compatibilidad SQL, no dejar lista vacía.
    if esc ~= "" and (#rows == 0) and rowsErr then
        local baseRows = exports.sql:query_assoc([[
            SELECT
                r.*,
                IFNULL((SELECT v.numberplate FROM vehicles v WHERE v.vehicleID = r.objetoID LIMIT 1), '') AS matricula
            FROM robos r
            WHERE r.tipo = 1
            ORDER BY r.roboID DESC
        ]]) or {}
        local out = {}
        local f = string.lower(rawFilter)
        for _, row in ipairs(baseRows) do
            local joined = table.concat({
                tostring(row.roboID or ""),
                tostring(row.objetoID or ""),
                tostring(row.matricula or ""),
                tostring(row.model or ""),
                tostring(row.sospechoso or ""),
                tostring(row.lugar or ""),
                tostring(row.fecha or "")
            }, " ")
            if string.find(string.lower(joined), f, 1, true) then
                table.insert(out, row)
            end
        end
        total = #out
        local s = offset + 1
        local e = math.min(#out, offset + pageSize)
        rows = {}
        for i = s, e do
            table.insert(rows, out[i])
        end
    end

    triggerClientEvent(player, "tablet-ui:stolen:listResponse", player, rows, total, page, pageSize)
end

addEvent("tablet-ui:stolen:listRequest", true)
addEventHandler("tablet-ui:stolen:listRequest", root, function(page, pageSize, filterStr)
    withAuthorizedPlayer(source, function(player)
        sendStolenVehicles(player, page, pageSize, filterStr)
    end)
end)

addEvent("tablet-ui:stolen:recover", true)
addEventHandler("tablet-ui:stolen:recover", root, function(roboID)
    withAuthorizedPlayer(source, function(player)
        roboID = tonumber(roboID)
        if not roboID then
            triggerClientEvent(player, "tablet-ui:stolen:notify", player, "[MDT] Denuncia invalida.", 220, 80, 80)
            return
        end

        local row = exports.sql:query_assoc_single("SELECT * FROM robos WHERE roboID = " .. roboID)
        if not row then
            triggerClientEvent(player, "tablet-ui:stolen:notify", player, "[MDT] No existe la denuncia seleccionada.", 220, 80, 80)
            return
        end

        local vehicleID = tonumber(row.objetoID)
        if not vehicleID then
            triggerClientEvent(player, "tablet-ui:stolen:notify", player, "[MDT] Esta denuncia no tiene vehiculo valido.", 220, 80, 80)
            return
        end

        local robRow = exports.sql:query_assoc_single("SELECT roboID FROM robos WHERE tipo = 1 AND objetoID = " .. vehicleID)
        if not robRow or not robRow.roboID then
            triggerClientEvent(player, "tablet-ui:stolen:notify", player, "[MDT] El vehiculo ya no tiene denuncia activa.", 255, 180, 50)
            return
        end

        exports.sql:query_free("DELETE FROM robos WHERE roboID = " .. tonumber(robRow.roboID))
        triggerClientEvent(player, "tablet-ui:stolen:notify", player, "[MDT] Vehiculo recuperado correctamente.", 80, 200, 120)
    end)
end)

local function sendArrestHistory(player, page, pageSize, filterStr)
    page = math.max(1, tonumber(page) or 1)
    pageSize = clampPageSize(pageSize)
    local offset = (page - 1) * pageSize
    filterStr = sqlEsc(filterStr or "")

    local where = "1=1"
    if filterStr ~= "" then
        where = string.format(
            [[(LOWER(CAST(historialID AS CHAR)) LIKE LOWER('%%%s%%') OR LOWER(COALESCE(nombre,'')) LIKE LOWER('%%%s%%') OR LOWER(COALESCE(dni,'')) LIKE LOWER('%%%s%%') OR LOWER(COALESCE(residencia,'')) LIKE LOWER('%%%s%%') OR LOWER(COALESCE(profesion,'')) LIKE LOWER('%%%s%%') OR LOWER(COALESCE(delitos,'')) LIKE LOWER('%%%s%%') OR LOWER(COALESCE(agente,'')) LIKE LOWER('%%%s%%'))]],
            filterStr, filterStr, filterStr, filterStr, filterStr, filterStr, filterStr
        )
    end

    local countRow = exports.sql:query_assoc_single("SELECT COUNT(*) AS c FROM historiales WHERE " .. where)
    local total = tonumber(countRow and countRow.c) or 0
    local rows = exports.sql:query_assoc(string.format(
        "SELECT * FROM historiales WHERE %s ORDER BY historialID DESC LIMIT %d OFFSET %d",
        where, pageSize, offset
    )) or {}

    triggerClientEvent(player, "tablet-ui:arrest:listResponse", player, rows, total, page, pageSize)
end

addEvent("tablet-ui:arrest:listRequest", true)
addEventHandler("tablet-ui:arrest:listRequest", root, function(page, pageSize, filterStr)
    withAuthorizedPlayer(source, function(player)
        sendArrestHistory(player, page, pageSize, filterStr)
    end)
end)

addEvent("tablet-ui:arrest:create", true)
addEventHandler("tablet-ui:arrest:create", root, function(nombre, dni, residencia, profesion, delitos)
    withAuthorizedPlayer(source, function(player)
        nombre = tostring(nombre or ""):gsub("^%s+", ""):gsub("%s+$", "")
        dni = tostring(dni or ""):gsub("^%s+", ""):gsub("%s+$", "")
        residencia = tostring(residencia or ""):gsub("^%s+", ""):gsub("%s+$", "")
        profesion = tostring(profesion or ""):gsub("^%s+", ""):gsub("%s+$", "")
        delitos = tostring(delitos or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if nombre == "" or dni == "" or residencia == "" or profesion == "" or delitos == "" then
            triggerClientEvent(player, "tablet-ui:arrest:notify", player, "[MDT] Completa todos los campos.", 220, 80, 80)
            return
        end
        local agente = tostring(getPlayerName(player):gsub("_", " "))
        local _, err = exports.sql:query_insertid(
            "INSERT INTO `historiales` (`historialID`, `nombre`, `dni`, `residencia`, `profesion`, `delitos`, `agente`, `fecha`) VALUES (NULL, '%s', '%s', '%s', '%s', '%s', '%s', CURRENT_TIMESTAMP);",
            nombre, dni, residencia, profesion, delitos, agente
        )
        if err then
            outputDebugString("[tablet-ui] create arrest history error: " .. tostring(err))
            triggerClientEvent(player, "tablet-ui:arrest:notify", player, "[MDT] Error al crear historial.", 220, 80, 80)
            return
        end
        triggerClientEvent(player, "tablet-ui:arrest:notify", player, "[MDT] Historial creado correctamente.", 80, 200, 120)
    end)
end)

addEvent("tablet-ui:arrest:update", true)
addEventHandler("tablet-ui:arrest:update", root, function(historialID, residencia, profesion, delitos)
    withAuthorizedPlayer(source, function(player)
        historialID = tonumber(historialID)
        residencia = tostring(residencia or ""):gsub("^%s+", ""):gsub("%s+$", "")
        profesion = tostring(profesion or ""):gsub("^%s+", ""):gsub("%s+$", "")
        delitos = tostring(delitos or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if not historialID or residencia == "" or profesion == "" or delitos == "" then
            triggerClientEvent(player, "tablet-ui:arrest:notify", player, "[MDT] Datos invalidos para modificar.", 220, 80, 80)
            return
        end
        local agente = tostring(getPlayerName(player):gsub("_", " "))
        local _, err1 = exports.sql:query_free("UPDATE `historiales` SET `residencia` = '%s' WHERE `historialID` = " .. historialID, residencia)
        local _, err2 = exports.sql:query_free("UPDATE `historiales` SET `profesion` = '%s' WHERE `historialID` = " .. historialID, profesion)
        local _, err3 = exports.sql:query_free("UPDATE `historiales` SET `delitos` = '%s' WHERE `historialID` = " .. historialID, delitos .. "(" .. agente .. ")")
        if err1 or err2 or err3 then
            outputDebugString("[tablet-ui] update arrest history error: " .. tostring(err1 or err2 or err3))
            triggerClientEvent(player, "tablet-ui:arrest:notify", player, "[MDT] Error al modificar historial.", 220, 80, 80)
            return
        end
        triggerClientEvent(player, "tablet-ui:arrest:notify", player, "[MDT] Historial modificado correctamente.", 80, 200, 120)
    end)
end)

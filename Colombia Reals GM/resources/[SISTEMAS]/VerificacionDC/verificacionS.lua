local codigosPendientes = {}
local pollingActivo = {}

local function generarCodigoAleatorio()
    local chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    local code = ""
    for i = 1, 8 do
        local idx = math.random(1, #chars)
        code = code .. chars:sub(idx, idx)
    end
    return code
end

local function crearTablasSiNoExisten()
    exports.sql:query_free([[
        ALTER TABLE wcf1_user ADD COLUMN IF NOT EXISTS dc_verificado TINYINT(1) DEFAULT 0
    ]])
    exports.sql:query_free([[
        ALTER TABLE wcf1_user ADD COLUMN IF NOT EXISTS dc_id VARCHAR(64) DEFAULT NULL
    ]])
    exports.sql:query_free([[
        ALTER TABLE wcf1_user ADD COLUMN IF NOT EXISTS dc_avatar VARCHAR(256) DEFAULT NULL
    ]])
    exports.sql:query_free([[
        ALTER TABLE wcf1_user ADD COLUMN IF NOT EXISTS dc_username VARCHAR(64) DEFAULT NULL
    ]])
    exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS dc_verificacion_codigos (
            id INT AUTO_INCREMENT PRIMARY KEY,
            userID INT NOT NULL,
            codigo VARCHAR(16) NOT NULL,
            creado TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            UNIQUE KEY unique_user (userID)
        )
    ]])
end

local function iniciarPollingJugador(player, userID, codigo)
    if pollingActivo[userID] then
        killTimer(pollingActivo[userID])
    end

    local intentos = 0
    local maxIntentos = 360

    pollingActivo[userID] = setTimer(function()
        intentos = intentos + 1

        if intentos > maxIntentos then
            killTimer(pollingActivo[userID])
            pollingActivo[userID] = nil
            return
        end

        if not isElement(player) then
            killTimer(pollingActivo[userID])
            pollingActivo[userID] = nil
            return
        end

        local sql = exports.sql:query_assoc_single("SELECT dc_verificado, dc_id, dc_avatar, dc_username FROM wcf1_user WHERE userID = " .. tonumber(userID))

        if sql and tonumber(sql.dc_verificado) == 1 then
            killTimer(pollingActivo[userID])
            pollingActivo[userID] = nil
            codigosPendientes[userID] = nil

            triggerClientEvent(player, "verificacion:cuentaVerificada", player)

            exports.sql:query_free("DELETE FROM dc_verificacion_codigos WHERE userID = " .. tonumber(userID))
        end
    end, 5000, 0)
end

function generarCodigoPanelHandler()
    local player = client
    local charID = exports.players:getCharacterID(player)
    if not charID then
        return
    end

    local sqlUser = exports.sql:query_assoc_single("SELECT userID FROM characters WHERE characterID = " .. tonumber(charID))
    if not sqlUser or not sqlUser.userID then
        return
    end

    local userID = tonumber(sqlUser.userID)
    local codigo = generarCodigoAleatorio()

    codigosPendientes[userID] = { codigo = codigo, player = player }

    exports.sql:query_free("INSERT INTO dc_verificacion_codigos (userID, codigo) VALUES (" .. userID .. ", '" .. codigo .. "') ON DUPLICATE KEY UPDATE codigo = '" .. codigo .. "', creado = NOW()")

    triggerClientEvent(player, "verificacion:recibirCodigo", player, codigo)

    iniciarPollingJugador(player, userID, codigo)
end
addEvent("verificacion:generarCodigo", true)
addEventHandler("verificacion:generarCodigo", root, generarCodigoPanelHandler)

function verificarSiNecesitaPanel(player)
    local charID = exports.players:getCharacterID(player)
    if not charID then
        return
    end

    local sqlChar = exports.sql:query_assoc_single("SELECT userID FROM characters WHERE characterID = " .. tonumber(charID))
    if not sqlChar or not sqlChar.userID then
        return
    end

    local userID = tonumber(sqlChar.userID)
    local sqlUser = exports.sql:query_assoc_single("SELECT dc_verificado FROM wcf1_user WHERE userID = " .. userID)

    if sqlUser and tonumber(sqlUser.dc_verificado) ~= 1 then
        triggerClientEvent(player, "verificacion:mostrarPanel", player)
    end
end

addEventHandler("onPlayerSpawn", root, function()
    setTimer(verificarSiNecesitaPanel, 2000, 1, source)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    crearTablasSiNoExisten()
    setTimer(function()
        for _, player in ipairs(getElementsByType("player")) do
            verificarSiNecesitaPanel(player)
        end
    end, 1000, 1)
end)

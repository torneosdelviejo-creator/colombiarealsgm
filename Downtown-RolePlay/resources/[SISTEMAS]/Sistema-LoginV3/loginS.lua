addEvent("LoginPro->tryLogIn", true)
addEvent("LoginPro->tryRegister", true)
addEvent("LoginPro->tryRecover", true)
addEvent("LoginPro->requestAccounts", true)
addEvent("LoginPro->receiveAccounts", true)

function obtenerCuentasPorSerial(serial)
    return exports["sql"]:query_assoc(
        "SELECT DISTINCT username FROM wcf1_user WHERE regSerial='%s' OR lastSerial='%s' OR regSerial2='%s' ORDER BY username ASC",
        serial,
        serial,
        serial
    )
end

function cuentaPertenecealSerial(username, serial)
    if not username or type(username) ~= "string" or username == "" then
        return false
    end
    local row = exports["sql"]:query_assoc_single(
        "SELECT username FROM wcf1_user WHERE username='%s' AND (regSerial='%s' OR lastSerial='%s' OR regSerial2='%s') LIMIT 1",
        username,
        serial,
        serial,
        serial
    )
    return row and row.username == username
end

function cuentaPertenecealIP(username, ip)
    if not username or type(username) ~= "string" or username == "" then
        return false
    end
    if not ip or type(ip) ~= "string" or ip == "" then
        return false
    end
    local row = exports["sql"]:query_assoc_single(
        "SELECT username FROM wcf1_user WHERE username='%s' AND (regIP='%s' OR lastIP='%s') LIMIT 1",
        username,
        ip,
        ip
    )
    return row and row.username == username
end

function registroSeguridad(mensaje)
    return outputServerLog(string.format("[SECURITY] %s", mensaje))
end

function notificarRecuperar(jugador, tipo, titulo, mensaje, loginUsername)
    if not isElement(jugador) or getElementType(jugador) ~= "player" then
        return
    end
    triggerClientEvent(jugador, "LoginPro->recoverNotify", resourceRoot, tipo, titulo, mensaje, loginUsername)
end

local pendingAuth = {}

local function clearPendingSoon(player, ms)
    setTimer(function(p)
        if isElement(p) then
            pendingAuth[p] = nil
        end
    end, ms or 2500, 1, player)
end

addEventHandler("LoginPro->tryLogIn", resourceRoot, function(username, password)
    if not isElement(client) or getElementType(client) ~= "player" then return end
    if not username or type(username) ~= "string" then return end
    if not password or type(password) ~= "string" then return end
    if pendingAuth[client] then
        return
    end
    pendingAuth[client] = true
    clearPendingSoon(client, 3000)
    triggerEvent("players:login", client, username, password)
end)

addEventHandler("LoginPro->tryRegister", resourceRoot, function(username, password)
    if not isElement(client) or getElementType(client) ~= "player" then return end
    if not username or type(username) ~= "string" then return end
    if not password or type(password) ~= "string" then return end
    if pendingAuth[client] then
        return
    end
    pendingAuth[client] = true
    clearPendingSoon(client, 3000)
    triggerEvent("players:register", client, username, password)
end)

addEventHandler("LoginPro->requestAccounts", resourceRoot, function()
    if not isElement(client) or getElementType(client) ~= "player" then return end
    local playerSerial = getPlayerSerial(client)
    local accounts = obtenerCuentasPorSerial(playerSerial)
    local usernames = {}
    if type(accounts) == "table" then
        for _, row in ipairs(accounts) do
            if row.username and type(row.username) == "string" and row.username ~= "" then
                usernames[#usernames + 1] = row.username
            end
        end
    end
    triggerClientEvent(client, "LoginPro->receiveAccounts", resourceRoot, usernames)
end)

addEventHandler("LoginPro->tryRecover", resourceRoot, function(username, password)
    if not isElement(client) or getElementType(client) ~= "player" then return end

    if pendingAuth[client] then
        return
    end
    pendingAuth[client] = true
    clearPendingSoon(client, 3000)

    if not username or type(username) ~= "string" or username == "" then
        pendingAuth[client] = nil
        notificarRecuperar(client, "error", "Recuperacion de cuenta", "Por favor ingresa el nombre de usuario de la cuenta a recuperar.")
        return
    end

    if not password or type(password) ~= "string" then
        pendingAuth[client] = nil
        return
    end

    local pwdLen = utf8.len(password)
    if pwdLen < 8 then
        pendingAuth[client] = nil
        notificarRecuperar(client, "error", "Recuperacion de cuenta", "La nueva contrasena debe tener al menos 8 caracteres.")
        return
    end

    local playerSerial = getPlayerSerial(client)
    local playerIp = getPlayerIP(client)

    if not cuentaPertenecealSerial(username, playerSerial) then
        pendingAuth[client] = nil
        notificarRecuperar(client, "error", "Recuperacion de cuenta", "No se encontro la cuenta vinculada a este equipo.")
        registroSeguridad(
            string.format(
                "Recuperacion fallida para %s (Serial: %s, IP: %s) - Cuenta no vinculada: %s",
                getPlayerName(client),
                playerSerial,
                playerIp,
                username
            )
        )
        return
    end

    if not cuentaPertenecealIP(username, playerIp) then
        pendingAuth[client] = nil
        notificarRecuperar(client, "error", "Recuperacion de cuenta", "Debes estar conectado desde la misma IP con la que registraste o entraste por ultima vez.")
        registroSeguridad(
            string.format(
                "Recuperacion fallida para %s (Serial: %s, IP: %s) - IP no coincide (regIP/lastIP) para: %s",
                getPlayerName(client),
                playerSerial,
                playerIp,
                username
            )
        )
        return
    end

    local userQuery = exports["sql"]:query_assoc_single("SELECT userID FROM wcf1_user WHERE username='%s'", username)

    if not userQuery or not userQuery.userID then
        pendingAuth[client] = nil
        notificarRecuperar(client, "error", "Recuperacion de cuenta", "No se pudo encontrar la cuenta en la base de datos.")
        return
    end

    local userId = tonumber(userQuery.userID)

    local staffGroup = exports["sql"]:query_assoc_single(
        "SELECT groupID FROM wcf1_user_to_groups WHERE userID='%d' AND groupID IN (1, 2, 3)",
        userId
    )

    if staffGroup then
        pendingAuth[client] = nil
        notificarRecuperar(client, "error", "Recuperacion de cuenta", "No puedes recuperar una cuenta de staff usando este metodo. Contacta a un administrador.")
        registroSeguridad(
            string.format(
                "Intento de recuperacion de cuenta de staff para %s (Serial: %s, IP: %s) - Denegado",
                getPlayerName(client),
                playerSerial,
                playerIp
            )
        )
        return
    end

    local okPwd = pcall(function()
        exports["admin"]:setPassword(username, password)
    end)

    pendingAuth[client] = nil

    if not okPwd then
        notificarRecuperar(client, "error", "Recuperacion de cuenta", "No se pudo cambiar la contrasena. Contacta a un administrador.")
        registroSeguridad(
            string.format(
                "Recuperacion: setPassword fallo para %s (usuario resuelto: %s)",
                getPlayerName(client),
                tostring(username)
            )
        )
        return
    end

    local mensajeExito = string.format(
        "Contrasena actualizada correctamente. Tu usuario es: %s. Ya puedes entrar con la nueva contrasena.",
        username
    )
    notificarRecuperar(client, "success", "Recuperacion de cuenta", mensajeExito, username)
    registroSeguridad(
        string.format(
            "Recuperacion exitosa para %s (Serial: %s, IP: %s) - Usuario: %s",
            getPlayerName(client),
            playerSerial,
            playerIp,
            username
        )
    )
end)

addEvent("onRequestLoginPanel", true)
addEventHandler("onRequestLoginPanel", root, function()
    if client and isElement(client) then
        -- source debe ser resourceRoot para que el cliente lo reciba
        triggerClientEvent(client, "LoginPro->showLoginPanel", resourceRoot)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    pendingAuth[source] = nil
end)

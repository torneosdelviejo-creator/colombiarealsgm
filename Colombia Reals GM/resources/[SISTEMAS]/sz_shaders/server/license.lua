--[[
    Validacion de licencia por IP.
    server/main.lua solo se ejecuta cuando authorized == true.
]]

local API_VALIDATE = "https://backend.realsstore.shop/api/validate"
local API_PUBLIC_IP = "https://api.ipify.org?format=json"
local PRODUCT_ID = "14"
local LOG_PREFIX = "[sz_shaders]"
local MAIN_FILE = "server/main.lua"

local LICENSE_HTTP_RETRYABLE = { [429] = true, [502] = true, [503] = true }
local LICENSE_RETRY_DELAYS_MS = { 45000, 90000, 120000, 180000, 300000 }

authorized = true
local logicStarted = false

local function stopOwnResource(message)
    outputDebugString(LOG_PREFIX .. " " .. tostring(message), 1)
    stopResource(getThisResource())
end

local function httpShouldRetry(info)
    if info and info.success then
        return false
    end
    local code = info and tonumber(info.statusCode)
    return code and LICENSE_HTTP_RETRYABLE[code] == true
end

local function startProtectedLogic()
    if logicStarted or not authorized then
        return
    end

    if type(SZ_OnLicenseOk) ~= "function" then
        local file = fileOpen(MAIN_FILE, true)
        if not file then
            stopOwnResource("No se pudo abrir " .. MAIN_FILE .. ".")
            return
        end

        local sourceCode = fileRead(file, fileGetSize(file))
        fileClose(file)

        if type(sourceCode) ~= "string" or sourceCode == "" then
            stopOwnResource(MAIN_FILE .. " esta vacio o no se pudo leer.")
            return
        end

        local chunk, compileError = loadstring(sourceCode, "@" .. MAIN_FILE)
        if not chunk then
            stopOwnResource("Error compilando " .. MAIN_FILE .. ": " .. tostring(compileError))
            return
        end

        local ok, runtimeError = pcall(chunk)
        if not ok then
            stopOwnResource("Error iniciando " .. MAIN_FILE .. ": " .. tostring(runtimeError))
            return
        end
    end

    logicStarted = true
    if type(SZ_OnLicenseOk) == "function" then
        SZ_OnLicenseOk()
    end

    outputDebugString(LOG_PREFIX .. " Sistema de shaders activado.")
end

local function getPublicIP(callback, attempt)
    attempt = attempt or 1

    fetchRemote(API_PUBLIC_IP, {
        queueName = "sz_shaders_ipify",
        connectionAttempts = 2,
        connectTimeout = 15000,
    }, function(data, info)
        if info.success and data then
            local decoded = fromJSON(data)
            if decoded and decoded.ip then
                callback(tostring(decoded.ip))
                return
            end
        end

        if httpShouldRetry(info) and attempt <= #LICENSE_RETRY_DELAYS_MS then
            local delay = LICENSE_RETRY_DELAYS_MS[attempt]
            outputDebugString(
                LOG_PREFIX .. " IP publica: HTTP " .. tostring(info and info.statusCode or "?")
                    .. ". Reintento " .. tostring(attempt) .. "/"
                    .. tostring(#LICENSE_RETRY_DELAYS_MS) .. " en "
                    .. tostring(delay / 1000) .. "s.",
                2
            )
            setTimer(function()
                getPublicIP(callback, attempt + 1)
            end, delay, 1)
            return
        end

        outputDebugString(LOG_PREFIX .. " IP publica no disponible; se validara con 127.0.0.1.", 2)
        callback("127.0.0.1")
    end)
end

local function validateLicense()
    if authorized then
        startProtectedLogic()
        return
    end

    local config = LicenseConfig
    if not config or not config.license_key or not config.port or not config.user_id then
        stopOwnResource("Licencia: falta license_key, port o user_id en license_config.lua.")
        return
    end

    local function postValidate(publicIP, attempt)
        attempt = attempt or 1

        local body = toJSON({
            license_key = config.license_key,
            port = config.port,
            ip = publicIP .. ":" .. tostring(config.port),
            product_id = PRODUCT_ID,
            user_id = config.user_id,
        })
        body = string.sub(body, 2, -2)

        fetchRemote(API_VALIDATE, {
            postData = body,
            method = "POST",
            headers = { ["Content-Type"] = "application/json" },
            queueName = "sz_shaders_license",
            connectionAttempts = 2,
            connectTimeout = 20000,
        }, function(data, info)
            if info.success and data then
                local decoded = fromJSON(data)
                if decoded and decoded.authorized == true then
                    authorized = true
                    outputDebugString(LOG_PREFIX .. " Licencia valida. IP autorizada.")
                    startProtectedLogic()
                else
                    stopOwnResource(
                        "Licencia invalida: "
                            .. tostring(decoded and decoded.message or "no autorizado")
                    )
                end
                return
            end

            if httpShouldRetry(info) and attempt <= #LICENSE_RETRY_DELAYS_MS then
                local delay = LICENSE_RETRY_DELAYS_MS[attempt]
                outputDebugString(
                    LOG_PREFIX .. " Validacion: HTTP "
                        .. tostring(info and info.statusCode or "?")
                        .. ". Reintento " .. tostring(attempt) .. "/"
                        .. tostring(#LICENSE_RETRY_DELAYS_MS) .. " en "
                        .. tostring(delay / 1000) .. "s.",
                    2
                )
                setTimer(function()
                    postValidate(publicIP, attempt + 1)
                end, delay, 1)
                return
            end

            stopOwnResource(
                "Error de conexion al validar: "
                    .. tostring(info and info.statusCode or "?")
            )
        end)
    end

    getPublicIP(function(publicIP)
        postValidate(publicIP, 1)
    end)
end

addEventHandler("onResourceStart", resourceRoot, validateLicense)

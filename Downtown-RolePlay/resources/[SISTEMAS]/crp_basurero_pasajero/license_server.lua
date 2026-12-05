--[[ Validacion IP — mismo backend y product_id que cargarPLAYER ]]

local LOG_TAG = "crp_basurero_pasajero"

local API_VALIDATE = "https://backend.realsstore.shop/api/validate"
local API_IPIFY = "https://api.ipify.org?format=json"
local PRODUCT_ID = "8"

LICENSE_VALID = true

local readyHooks = {}

local function licenseLog(msg, level)
    outputDebugString("[" .. LOG_TAG .. "-license] " .. tostring(msg), level or 0)
end

local function getServerPortSafe()
    local ok, port = pcall(getServerConfigSetting, "serverport")
    port = ok and tonumber(port) or nil
    return port or 22003
end

local function getPublicIP(cb)
    fetchRemote(API_IPIFY, {}, function(data, info)
        if info and info.success and data then
            local decoded = fromJSON(data)
            local ip = decoded and decoded.ip
            cb(ip or "127.0.0.1")
            return
        end
        licenseLog("No se pudo obtener IP publica, usando 127.0.0.1", 2)
        cb("127.0.0.1")
    end)
end

local function stopForInvalidLicense(reason)
    licenseLog("Licencia invalida: " .. tostring(reason), 1)
    setTimer(function()
        stopResource(getThisResource())
    end, 50, 1)
end

local function fireReadyHooks()
    local hooks = readyHooks
    readyHooks = {}
    for _, cb in ipairs(hooks) do
        pcall(cb)
    end
end

function whenLicenseValid(cb)
    if LICENSE_VALID and type(cb) == "function" then
        cb()
        return
    end
    if type(cb) == "function" then
        readyHooks[#readyHooks + 1] = cb
    end
end

function licenseGuard(player)
    if LICENSE_VALID then
        return true
    end
    if isElement(player) and getElementType(player) == "player" then
        outputChatBox("Sistema temporalmente no disponible. Validando licencia...", player, 255, 0, 0)
    end
    return false
end

local function runLicenseValidation()
    local cfg = LicenseConfig or {}
    if not cfg.license_key or not cfg.port or not cfg.user_id then
        stopForInvalidLicense("Falta license_key, port o user_id en license_config.lua")
        return
    end

    getPublicIP(function(publicIP)
        local port = tonumber(cfg.port) or getServerPortSafe()
        local ipWithPort = tostring(publicIP) .. ":" .. tostring(port)
        local payload = toJSON({
            license_key = tostring(cfg.license_key),
            port = port,
            ip = ipWithPort,
            product_id = PRODUCT_ID,
            user_id = tostring(cfg.user_id or get("*serverid") or ""),
        })
        payload = payload and payload:sub(2, -2) or "{}"

        fetchRemote(API_VALIDATE, {
            postData = payload,
            method = "POST",
            headers = { ["Content-Type"] = "application/json" },
            queueName = LOG_TAG .. "_license",
            connectionAttempts = 3,
            connectTimeout = 10000,
        }, function(data, info)
            if not (info and info.success and data) then
                stopForInvalidLicense("sin respuesta valida del backend (" .. tostring(info and info.statusCode or "sin statusCode") .. ")")
                if data and #tostring(data) > 0 then
                    licenseLog("Cuerpo backend: " .. tostring(data), 1)
                end
                return
            end

            local decoded = fromJSON(data or "")
            if decoded and decoded.authorized == true then
                LICENSE_VALID = true
                licenseLog("Licencia validada correctamente.")
                fireReadyHooks()
                return
            end

            stopForInvalidLicense(decoded and decoded.message or "no autorizado")
            if data and #tostring(data) > 0 then
                licenseLog("Cuerpo backend: " .. tostring(data), 1)
            end
        end)
    end)
end

addEventHandler("onResourceStart", resourceRoot, function()
    if LICENSE_VALID == true then
        licenseLog("Validación de licencia desactivada por configuración. Recurso iniciado.", 2)
        fireReadyHooks()
        return
    end
    runLicenseValidation()
end)

--[[
    Validación de licencia por IP (producto 15).
    La lógica (modelos, puertas, etc.) solo sigue si authorized == true.
]]

local API_VALIDATE = "https://backend.realsstore.shop/api/validate"
local PRODUCT_ID = "15"

local LICENSE_HTTP_RETRYABLE = { [429] = true, [502] = true, [503] = true }
local LICENSE_RETRY_DELAYS_MS = { 45000, 90000, 120000, 180000, 300000 }

-- Si está en true, la licencia no se valida y el recurso arranca normalmente.
-- Si está en false, se fuerza la validación por IP/servidor.
GuetteLicenseAuthorized = true

local function httpShouldRetry(info)
    if info and info.success then
        return false
    end
    local code = info and tonumber(info.statusCode)
    return code and LICENSE_HTTP_RETRYABLE[code] == true
end

local function getPublicIP(cb, attempt)
    attempt = attempt or 1
    fetchRemote("https://api.ipify.org?format=json", {
        queueName = "mansion_guette_ipify",
        connectionAttempts = 2,
        connectTimeout = 15000,
    }, function(data, info)
        if info.success and data then
            local d = fromJSON(data)
            cb(d and d.ip and d.ip or "127.0.0.1")
            return
        end
        if httpShouldRetry(info) and attempt <= #LICENSE_RETRY_DELAYS_MS then
            local ms = LICENSE_RETRY_DELAYS_MS[attempt]
            outputDebugString(
                "[mansion_guette] IP pública: HTTP " .. tostring(info.statusCode) .. " (límite/servidor). Reintento "
                    .. tostring(attempt) .. "/" .. tostring(#LICENSE_RETRY_DELAYS_MS) .. " en " .. tostring(ms / 1000) .. "s.",
                2
            )
            setTimer(function()
                getPublicIP(cb, attempt + 1)
            end, ms, 1)
            return
        end
        outputDebugString("[mansion_guette] IP pública no disponible, usando 127.0.0.1 para validar.", 2)
        cb("127.0.0.1")
    end)
end

local function tryRegisterModels()
    if not GuetteLicenseAuthorized then
        return
    end
    if registerGuetteModels then
        registerGuetteModels()
    end
end

local function onLicenseOk()
    GuetteLicenseAuthorized = true
    outputDebugString("[mansion_guette] ✓ Licencia válida. Modelos y lógica activados.")
    setTimer(tryRegisterModels, 800, 1)
end

local function validateLicense(onSuccess)
    local cfg = LicenseConfig
    if not cfg or not cfg.license_key or not cfg.port or not cfg.user_id then
        outputDebugString("[mansion_guette] Licencia: Falta license_key, port o user_id en license_config.lua", 1)
        stopResource(getThisResource())
        return
    end

    local function postValidate(publicIP, attempt)
        attempt = attempt or 1
        local ipWithPort = publicIP .. ":" .. tostring(cfg.port)
        local body = toJSON({
            license_key = cfg.license_key,
            port = cfg.port,
            ip = ipWithPort,
            product_id = PRODUCT_ID,
            user_id = cfg.user_id,
        })
        body = string.sub(body, 2, -2)
        fetchRemote(API_VALIDATE, {
            postData = body,
            method = "POST",
            headers = { ["Content-Type"] = "application/json" },
            queueName = "mansion_guette_license",
            connectionAttempts = 2,
            connectTimeout = 20000,
        }, function(data, info)
            if info.success and data then
                local d = fromJSON(data)
                if d and d.authorized == true then
                    onSuccess()
                else
                    outputDebugString("[mansion_guette] ✗ Licencia inválida: " .. tostring(d and d.message or "no autorizado"), 1)
                    stopResource(getThisResource())
                end
                return
            end
            if httpShouldRetry(info) and attempt <= #LICENSE_RETRY_DELAYS_MS then
                local ms = LICENSE_RETRY_DELAYS_MS[attempt]
                outputDebugString(
                    "[mansion_guette] Validación licencia: HTTP " .. tostring(info.statusCode) .. ". Reintento "
                        .. tostring(attempt) .. "/" .. tostring(#LICENSE_RETRY_DELAYS_MS) .. " en " .. tostring(ms / 1000) .. "s.",
                    2
                )
                setTimer(function()
                    postValidate(publicIP, attempt + 1)
                end, ms, 1)
                return
            end
            outputDebugString("[mansion_guette] ✗ Error de conexión: " .. tostring(info and info.statusCode or "?"), 1)
            stopResource(getThisResource())
        end)
    end

    getPublicIP(function(publicIP)
        postValidate(publicIP, 1)
    end)
end

addEventHandler("onResourceStart", resourceRoot, function()
    if GuetteLicenseAuthorized == true then
        outputDebugString("[mansion_guette] Validación de licencia desactivada por configuración. Lógica activada.", 2)
        onLicenseOk()
        return
    end
    validateLicense(onLicenseOk)
end)

-- pcrypt (si usePcrypt): solo resync del jugador; NO re-registrar (evita remove/add en bucle)
addEvent("mansion_guette:pcryptClientReady", true)
addEventHandler("mansion_guette:pcryptClientReady", root, function(ok)
    if client ~= source then
        return
    end
    if not GuetteLicenseAuthorized or ok ~= true then
        return
    end
    local player = client
    setTimer(function()
        if not isElement(player) then
            return
        end
        local nm = exports.newmodels_red
        if nm and nm.resyncCustomModelsForPlayer then
            nm:resyncCustomModelsForPlayer(player)
        end
    end, 400, 1)
end)

addEventHandler("onPlayerResourceStart", root, function(startedResource)
    if not GuetteLicenseAuthorized then
        return
    end
    if getResourceName(startedResource) ~= "mansion_guette" then
        return
    end
    local player = source
    setTimer(function()
        if not isElement(player) then
            return
        end
        local nm = exports.newmodels_red
        if nm and nm.resyncCustomModelsForPlayer then
            nm:resyncCustomModelsForPlayer(player)
        end
    end, 700, 1)
end)

--[[
    Validacion de licencia por IP (mismo esquema que crp_jbl / cargarPLAYER).
    product_id = 8
]]

local API_VALIDATE = "https://backend.americacommunity.shop/api/validate"
local PRODUCT_ID = "8"

local LICENSE_HTTP_RETRYABLE = { [429] = true, [502] = true, [503] = true }
local LICENSE_RETRY_DELAYS_MS = { 45000, 90000, 120000, 180000, 300000 }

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
        queueName = "crp_ia_npc_ipify",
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
                "[crp_ia_npc] IP publica: HTTP " .. tostring(info.statusCode) .. ". Reintento "
                    .. tostring(attempt) .. "/" .. tostring(#LICENSE_RETRY_DELAYS_MS) .. " en " .. tostring(ms / 1000) .. "s.",
                2
            )
            setTimer(function()
                getPublicIP(cb, attempt + 1)
            end, ms, 1)
            return
        end
        outputDebugString("[crp_ia_npc] IP publica no disponible, usando 127.0.0.1 para validar.", 2)
        cb("127.0.0.1")
    end)
end

local function validateLicense(onSuccess)
    local cfg = LicenseConfig
    if not cfg or not cfg.license_key or not cfg.port or not cfg.user_id then
        outputDebugString("[crp_ia_npc] Licencia: Falta license_key, port o user_id en license_config.lua", 1)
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
            queueName = "crp_ia_npc_license",
            connectionAttempts = 2,
            connectTimeout = 20000,
        }, function(data, info)
            if info.success and data then
                local d = fromJSON(data)
                if d and d.authorized == true then
                    outputDebugString("[crp_ia_npc] Licencia valida. Recurso activado.")
                    onSuccess()
                else
                    outputDebugString("[crp_ia_npc] Licencia invalida: " .. tostring(d and d.message or "no autorizado"), 1)
                    stopResource(getThisResource())
                end
                return
            end
            if httpShouldRetry(info) and attempt <= #LICENSE_RETRY_DELAYS_MS then
                local ms = LICENSE_RETRY_DELAYS_MS[attempt]
                outputDebugString(
                    "[crp_ia_npc] Validacion licencia: HTTP " .. tostring(info.statusCode) .. ". Reintento "
                        .. tostring(attempt) .. "/" .. tostring(#LICENSE_RETRY_DELAYS_MS) .. " en " .. tostring(ms / 1000) .. "s.",
                    2
                )
                setTimer(function()
                    postValidate(publicIP, attempt + 1)
                end, ms, 1)
                return
            end
            outputDebugString("[crp_ia_npc] Error de conexion licencia: " .. tostring(info and info.statusCode or "?"), 1)
            stopResource(getThisResource())
        end)
    end

    getPublicIP(function(publicIP)
        postValidate(publicIP, 1)
    end)
end

addEvent("crp_ia_npc:licenseOk", false)

addEventHandler("onResourceStart", resourceRoot, function()
    validateLicense(function()
        triggerEvent("crp_ia_npc:licenseOk", resourceRoot)
    end)
end)

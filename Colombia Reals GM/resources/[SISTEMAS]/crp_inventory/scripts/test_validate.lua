--[[
    Script para probar la validación de licencia (IP + credenciales)
    contra https://backend.realsstore.shop/api/validate

    Uso en MTA servidor:
      1. Crea un recurso mínimo con solo este archivo en server y meta.xml que lo cargue.
      2. O ejecuta con runcode desde la consola del servidor (cargando este archivo).
      3. Edita la tabla Config abajo con tus datos (los mismos que license_config.lua).
]]

local API_VALIDATE = "https://backend.realsstore.shop/api/validate"
local API_IPIFY   = "https://api.ipify.org?format=json"

-- --- Edita aquí tus datos (los mismos que en license_config.lua) ---
local Config = {
    license_key = "MTA-9D46-523F-C1A4",
    port        = 22003,
    user_id     = "fe5646eb-13f6-11f1-bf32-78e8d4b0ed89",
    product_id  = "5",
}
-- -------------------------------------------------------------------

local function log(msg, level)
    level = level or 0
    outputDebugString("[test_validate] " .. tostring(msg), level)
end

local function getPublicIP(cb)
    fetchRemote(API_IPIFY, {}, function(data, err)
        if err.success and data then
            local d = fromJSON(data)
            local ip = (d and d.ip) and d.ip or "127.0.0.1"
            cb(ip)
        else
            log("No se pudo obtener IP pública, usando 127.0.0.1", 2)
            cb("127.0.0.1")
        end
    end)
end

local function runTest()
    log("Obteniendo IP pública...")
    getPublicIP(function(publicIP)
        local ipWithPort = publicIP .. ":" .. tostring(Config.port)
        log("IP:puerto = " .. ipWithPort)

        local body = toJSON({
            license_key = Config.license_key,
            port        = Config.port,
            ip          = ipWithPort,
            product_id  = Config.product_id,
            user_id     = Config.user_id,
        })
        body = string.sub(body, 2, -2)

        log("Enviando petición a " .. API_VALIDATE .. " ...")
        fetchRemote(API_VALIDATE, {
            postData = body,
            method   = "POST",
            headers  = { ["Content-Type"] = "application/json" },
            connectTimeout = 15000,
        }, function(data, err)
            if err.success and data then
                local d = fromJSON(data)
                if d and d.authorized == true then
                    log("OK - Licencia válida. authorized = true")
                else
                    log("FALLO - No autorizado: " .. tostring(d and d.message or "no autorizado"), 1)
                end
                if d then
                    log("Respuesta: " .. tostring(toJSON(d)))
                end
            else
                log("Error de conexión: " .. tostring(err.statusCode or err.message), 1)
                if data and #tostring(data) > 0 then
                    log("Cuerpo: " .. tostring(data))
                end
            end
        end)
    end)
end

-- Ejecutar al cargar el script
runTest()

# Validación de licencia (IP + credenciales)

Este recurso valida la licencia contra el backend **America Community** antes de activar la lógica. La validación usa tu **IP pública**, **puerto del servidor** y **credenciales** guardadas en `license_config.lua`.

---

## 1. Endpoint de validación

- **URL:** `https://backend.americacommunity.shop/api/validate`
- **Método:** `POST`
- **Content-Type:** `application/json`

### Cuerpo de la petición (JSON)

| Campo         | Tipo   | Descripción |
|--------------|--------|-------------|
| `license_key`| string | Clave de licencia (ej. `MTA-XXXX-XXXX-XXXX`) |
| `port`       | number | Puerto del servidor MTA (ej. `22003`) |
| `ip`         | string | IP pública + puerto en formato `"IP:puerto"` (ej. `"15.204.179.39:22003"`) |
| `product_id` | string | ID del producto en el backend (ej. `"5"` para inventario) |
| `user_id`    | string | UUID del usuario en el backend |

### Ejemplo de cuerpo

```json
{
  "license_key": "MTA-9D46-523F-C1A4",
  "port": 22003,
  "ip": "15.204.179.39:22003",
  "product_id": "5",
  "user_id": "fe5646eb-13f6-11f1-bf32-78e8d4b0ed89"
}
```

### Respuesta esperada

- **Autorizado:** `{ "authorized": true }` (puede incluir más campos).
- **No autorizado:** `{ "authorized": false, "message": "..." }`.

---

## 2. Configuración en tu recurso

### Paso 1: Archivo de credenciales

Crea un archivo **solo servidor** (por ejemplo `license_config.lua`) que cargue antes del script que valida:

```lua
--[[
    Configuración de licencia.
    Completa con tus datos de America Community.
]]

LicenseConfig = {
    license_key = "TU-LICENCIA-AQUI",   -- Clave que te dieron
    port = 22003,                         -- Puerto de tu servidor MTA
    user_id = "tu-uuid-del-backend",     -- user_id en backend.americacommunity.shop
}
```

- **license_key:** La que te proporcionan para el producto.
- **port:** El mismo que usas en `mtaserver.conf` (ej. `22003`).
- **user_id:** El identificador de tu cuenta en el backend (UUID).

En **meta.xml** incluye este script antes del que hace la validación:

```xml
<script src="license_config.lua" type="server" />
```

### Paso 2: Obtener la IP pública

La IP se obtiene automáticamente en el código con **ipify** (`https://api.ipify.org?format=json`). No hace falta configurarla a mano; el servidor envía `ip = "IP_PUBLICA:puerto"`.

Si cambias de proveedor o de IP, no tienes que tocar nada: en el próximo arranque del recurso se vuelve a detectar y se revalida.

### Paso 3: Integrar la validación en tu script (servidor)

Solo ejecuta la lógica de tu recurso **después** de una validación exitosa. Ejemplo mínimo:

```lua
local API_VALIDATE = "https://backend.americacommunity.shop/api/validate"
local PRODUCT_ID = "5"  -- Cambia según tu producto

local function getPublicIP(cb)
    fetchRemote("https://api.ipify.org?format=json", {}, function(data, info)
        if info.success and data then
            local d = fromJSON(data)
            cb(d and d.ip or "127.0.0.1")
        else
            cb("127.0.0.1")
        end
    end)
end

local function validateLicense(onSuccess)
    local cfg = LicenseConfig
    if not cfg or not cfg.license_key or not cfg.port or not cfg.user_id then
        outputDebugString("[TuRecurso] Licencia: Falta license_key, port o user_id en license_config.lua", 1)
        stopResource(getThisResource())
        return
    end
    getPublicIP(function(publicIP)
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
            queueName = "tu_recurso_license",
            connectionAttempts = 3,
            connectTimeout = 10000,
        }, function(data, info)
            if info.success and data then
                local d = fromJSON(data)
                if d and d.authorized == true then
                    outputDebugString("[TuRecurso] ✓ Licencia válida.")
                    onSuccess()
                else
                    outputDebugString("[TuRecurso] ✗ Licencia inválida: " .. tostring(d and d.message or "no autorizado"), 1)
                    stopResource(getThisResource())
                end
            else
                outputDebugString("[TuRecurso] ✗ Error de conexión: " .. tostring(info.statusCode), 1)
                stopResource(getThisResource())
            end
        end)
    end)
end

-- Al iniciar el recurso
addEventHandler("onResourceStart", resourceRoot, function()
    validateLicense(function()
        -- Aquí arranca la lógica de tu recurso
        -- startTuLogica()
    end)
end)
```

Sustituye `TuRecurso`, `PRODUCT_ID` y la llamada a `onSuccess()` por tu lógica real.

---

## 3. Script para probar IP y credenciales (sin MTA)

Puedes comprobar que tu IP y credenciales son aceptadas antes de usarlas en el servidor. En la carpeta del recurso está el script **`scripts/test_validate.ps1`** (PowerShell). Uso:

1. Edita dentro del script las variables `$license_key`, `$port`, `$user_id`, `$product_id`.
2. Ejecuta en PowerShell:
   ```powershell
   cd "[SISTEMAS]\crp_inventory\scripts"
   .\test_validate.ps1
   ```
3. Si la respuesta es `authorized: true`, tu IP y credenciales son válidas.

Si no usas PowerShell, puedes usar **curl** con el mismo JSON (ver comentarios dentro de `test_validate.ps1`).

---

## 4. Resumen rápido

1. **Backend:** `https://backend.americacommunity.shop/api/validate` (POST, JSON).
2. **Credenciales:** `license_config.lua` con `license_key`, `port`, `user_id`.
3. **IP:** Se obtiene sola con ipify; se envía como `"IP:puerto"` en el campo `ip`.
4. **En tu recurso:** Validar al iniciar; si `authorized == true`, ejecutar tu lógica; si no, detener el recurso.

Si algo falla, revisa en la consola del servidor el mensaje de debug (`[crp_inventory]` o el nombre de tu recurso) para ver si es error de conexión, licencia inválida o credenciales faltantes.

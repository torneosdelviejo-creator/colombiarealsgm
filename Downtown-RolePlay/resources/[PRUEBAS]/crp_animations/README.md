# Guía completa: añadir y usar animaciones desde un IFP en este recurso

Este README explica paso a paso cómo añadir un archivo IFP a `crp_animations`, declararlo, integrarlo en las tablas de animaciones (`LDg.lua`) y cómo cargar/reproducir la animación en cliente.

Contenido:
- Requisitos y estructura de carpetas
- Declarar archivos en `meta.xml`
- Añadir la entrada en `LDg.lua` → tabla `Animations`
- Ejemplo de `main/client.lua` que carga IFP y reproduce anim
- Reemplazar animaciones del motor con `engineReplaceAnimation`
- Depuración y comprobaciones

**Requisitos**
- Tener el archivo IFP (por ejemplo `miIfp.ifp`).
- Conocer el nombre interno de la animación dentro del IFP (por ejemplo `dance01` o `baile 1`).
- Acceso a `meta.xml`, `LDg.lua` y carpeta `assets/ifp/` del recurso.

Estructura recomendada (relativa a la carpeta del recurso):
- `assets/ifp/` → colocar aquí los `.ifp`.
- `main/` → scripts cliente (p. ej. `client.lua`).
- `object/` → si la animación necesita objetos (`dff`/`txd`).
- `meta.xml` → declarar los archivos.

1) Copiar el IFP
- Copia `miIfp.ifp` a `assets/ifp/miIfp.ifp`.

2) Declarar en `meta.xml`
- Añade una entrada `<file>` para que el IFP se incluya al iniciar el recurso. Ejemplo:

```xml
<!-- meta.xml (ejemplo) -->
<resource>
    <info name="crp_animations" author="..."/>
    <!-- IFP -->
    <file src="assets/ifp/miIfp.ifp" />
    <!-- scripts -->
    <script src="main/LDg.lua" type="server"/>
    <script src="main/LDc.lua" type="client"/>
</resource>
```

3) Añadir la entrada en la tabla `Animations` (archivo `LDg.lua`)
- Formato general usado en este recurso:
  - Para animaciones de tipo IFP:
    {"Nombre visible", "clave_unica", {"ifpName", "animInterno", duracion, loopBool, flag1, flag2}, 'IFP'},

- Campos explicados:
  - `Nombre visible`: texto mostrado en UI.
  - `clave_unica`: identificador interno (debe ser único).
  - tercer campo (tabla):
    - `ifpName`: nombre del archivo IFP (sin `.ifp`), declarado en `meta.xml`.
    - `animInterno`: nombre exacto de la animación dentro del IFP (usa un editor IFP para confirmarlo).
    - `duracion`: duración en ms o `-1` para indefinido.
    - `loopBool`: `true`/`false` para repetir.
    - `flag1`, `flag2`: valores booleanos según ejemplos existentes (conservar patrón).
  - `'IFP'`: indica que la animación sale del IFP.

- Ejemplo concreto (añadir en la categoría `Bailes` o la que corresponda):

```lua
{"Baile Nuevo", "baile_nuevo_key", {"miIfp", "dance01", -1, true, false, false}, 'IFP'},
```

4) Ejemplo de `main/client.lua` — cargar IFP y reproducir anim
- Crea o edita `main/client.lua` con este ejemplo minimalista de carga y prueba:

```lua
-- main/client.lua (ejemplo)
local IFPS_TO_LOAD = {
    "miIfp" -- nombre sin .ifp
}

local loadedIfps = {}

addEventHandler("onClientResourceStart", resourceRoot, function()
    for _, name in ipairs(IFPS_TO_LOAD) do
        local path = "assets/ifp/" .. name .. ".ifp"
        local h = engineLoadIFP(path)
        if h then
            loadedIfps[name] = h
            outputDebugString("[crp_animations] IFP cargado: "..path)
        else
            outputDebugString("[crp_animations] ERROR cargando IFP: "..path)
        end
    end
end)

-- Función de ayuda para reproducir la animación si está expuesta por setPedAnimation
function playIfpAnimation(target, ifpName, animName)
    if not isElement(target) then return end
    -- En algunos casos setPedAnimation requiere grupo y animName vacíos, dependiendo del recurso
    setPedAnimation(target, "", animName, -1, true, false, false, false)
end

-- Bind de prueba local
bindKey("b","down",function()
    if loadedIfps["miIfp"] then
        playIfpAnimation(localPlayer, "miIfp", "dance01")
    else
        outputChatBox("IFP no cargado: miIfp")
    end
end)

-- Si la animación no es accesible vía setPedAnimation, puede que necesites reemplazar animaciones del motor (ver sección siguiente).
```

5) Reemplazar animaciones del motor (opcional)
- Si quieres que una animación del IFP se ejecute cuando llamas una animación estándar, puedes usar `engineReplaceAnimation`:

```lua
-- ejemplo: reemplazar la animación "dance_loop" del grupo "DANCING"
local ifp = engineLoadIFP("assets/ifp/miIfp.ifp")
if ifp then
    engineReplaceAnimation("ped", "DANCING:dance_loop", ifp)
    -- o, según la API disponible: engineReplaceAnimation("ped", "dance_loop", ifp)
end
```

6) Depuración — checklist
- ¿El IFP está en `meta.xml` con `<file src="assets/ifp/miIfp.ifp" />`? → Si no, MTA no lo enviará a clientes.
- ¿El nombre interno (`animInterno`) es correcto? → Usa un editor de IFP para listarlo.
- ¿Aparecen errores en `outputDebugString` o consola del cliente? → Revísalos.
- ¿La animación requiere objetos (`dff`/`txd`)? → Declara esos archivos también en `meta.xml`.
- ¿La animación no es compatible con el ped objetivo? → Verifica la compatibilidad del esqueleto.

7) Ejemplos frecuentes
- Entrada IFP de baile:

```lua
{"Baile 11", "baile11_key", {"fortnite1", "baile 1", -1, true, false, false}, 'IFP'},
```

- Entrada `Padrao` (animación nativa):

```lua
{"Baile", "daaegeagnce1", {"DANCING", "dance_loop", -1, true, false, false}, 'Padrao'},
```

- Entrada `Custom` (usa `CUSTOM_ANIMATIONS`):

```lua
{"Cruzar brazos", "cruzar", {"Acciones", "Brazos cruzados", 500, false, false, true}, 'Custom'},
```

8) Empaquetado y pruebas
- Tras añadir archivos y entradas, reinicia o recarga el recurso en el servidor MTA.
- Conéctate como cliente y observa la consola para mensajes de carga.
- Usa las binds de prueba o la UI del recurso para activar la animación.

9) Preguntas frecuentes
- "¿Por qué no funciona setPedAnimation?"
  - No todas las animaciones dentro de un IFP están exposables por `setPedAnimation`. En esos casos `engineReplaceAnimation` o animpacks personalizados son la solución.

- "¿Cómo obtengo el nombre interno exacto de la animación?"
  - Usa herramientas como OpenIV o editores de IFP para listar las animaciones internas.

Si quieres que implemente automáticamente una entrada de ejemplo dentro de `LDg.lua` y cree `main/client.lua` con el ejemplo de prueba para `miIfp.ifp`, dime el nombre del IFP (sin `.ifp`) y el nombre interno de la animación que quieres usar.

---
Guía creada para `crp_animations`.

---
Creado para el recurso `crp_animations`.

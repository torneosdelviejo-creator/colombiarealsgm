# [Etvx]Assets

Recurso central de assets compartidos (fuentes + prompt de interaccion).

## Exportaciones

- `exports["[Etvx]Assets"]:getFont(name, size, bold, quality)`
- `exports["[Etvx]Assets"]:hasFont(name)`
- `exports["[Etvx]Assets"]:releaseFont(name, size, bold, quality)`
- `exports["[Etvx]Assets"]:clearCache()`
- `exports["[Etvx]Assets"]:getCatalog()`
- `exports["[Etvx]Assets"]:showPrompt(text, key, config)`
- `exports["[Etvx]Assets"]:updatePrompt(text, key, config)`
- `exports["[Etvx]Assets"]:hidePrompt()`
- `exports["[Etvx]Assets"]:isPromptVisible()`
exports["[Etvx]Assets"]:getFont(font, size)
## Uso rapido de fuentes

```lua
local interTitle = exports["[Etvx]Assets"]:getFont("Inter-SemiBold", 18)
local robotoText = exports["[Etvx]Assets"]:getFont("roboto-regular", 12, false, "cleartype")
```

Tambien acepta:

- Nombre sin extension: `"Inter-Regular"`
- Nombre con extension: `"Inter-Regular.ttf"`
- Ruta relativa: `"files/fonts/Inter-Regular.ttf"`

### Recuperarse de un reinicio de [Etvx]Assets

Las fuentes pedidas por export las crea y las posee `[Etvx]Assets`. Si este
recurso se reinicia solo (crash, `/restart`, editarlo en caliente) mientras tu
recurso sigue corriendo, las fuentes que tenias guardadas en una variable
local quedan destruidas y el texto deja de dibujarse con ellas.

Escucha el evento `[Etvx]Assets >> ready` (se dispara cada vez que
`[Etvx]Assets` termina de iniciar/reiniciar) para volver a pedirlas:

```lua
local miFuenteTitulo = "default-bold"
local miFuenteTexto = "default"

local function loadFonts()
    local assets = getResourceFromName("[Etvx]Assets")
    if not assets or getResourceState(assets) ~= "running" then
        return false
    end

    miFuenteTitulo = exports["[Etvx]Assets"]:getFont("Inter-SemiBold", 18)
    miFuenteTexto  = exports["[Etvx]Assets"]:getFont("Inter-Regular", 12)
    return true
end

addEvent("[Etvx]Assets >> ready", true)
addEventHandler("[Etvx]Assets >> ready", root, loadFonts)
addEventHandler("onClientResourceStart", resourceRoot, loadFonts)
setTimer(loadFonts, 500, 1)
```


## Prompt de tecla (marker + abrir UI)

Usa el marker solo para detectar cercania y muestra el prompt desde `[Etvx]Assets`.

```lua
local inGarageMarker = false

addEventHandler("onClientMarkerHit", garageMarker, function(hitPlayer, matchingDimension)
    if hitPlayer ~= localPlayer or not matchingDimension then
        return
    end

    inGarageMarker = true
    exports["[Etvx]Assets"]:showPrompt("ABRIR GARAJE", "E")
end)

addEventHandler("onClientMarkerLeave", garageMarker, function(hitPlayer, matchingDimension)
    if hitPlayer ~= localPlayer or not matchingDimension then
        return
    end

    inGarageMarker = false
    exports["[Etvx]Assets"]:hidePrompt()
end)

bindKey("e", "down", function()
    if not inGarageMarker then
        return
    end

    -- abrir tu interfaz aqui
    -- openGaragePanel()
end)
```

Personalizacion opcional del prompt:

```lua
exports["[Etvx]Assets"]:showPrompt("ABRIR BANCO", "E", {
    x = 13,
    y = 508,
    h = 64,
    textOffsetX = 83,
    textOffsetY = 24,
    textW = 120,
    autoWidth = true,   -- ajusta el fondo automaticamente al texto
    minW = 260,
    maxW = 760,         -- limite maximo del fondo
    textPadding = 22,
    rightPadding = 16,
    fadeMs = 180
})
```

Para desactivar el ajuste automatico:

```lua
exports["[Etvx]Assets"]:showPrompt("TEXTO LARGO", "E", {
    w = 260,
    textW = 120,
    autoWidth = false
})
```

## Estilos del prompt

En `client/config.lua` (`Etvx_Configs.prompt`) eliges el estilo y su color:

```lua
prompt = {
    style = 1,                    -- 1 = clasico (fondo SVG) · 2 = tecla + accion (borde de color)
    color = { 54, 255, 29, 255 }, -- color de acento del estilo 2 (borde)
}
```

- **style = 1**: prompt clasico con fondo SVG (el de arriba).
- **style = 2**: chip de tecla + pastilla de accion con borde del color de acento
  (diseño de Figma). El ancho de la pastilla se ajusta al texto.
- `color`: cambia el color del borde del estilo 2.

Se usa igual (`showPrompt(text, key)`); solo cambia el aspecto segun el config.

## Util de dibujo — getUtil / getUtilModule

```lua
local u = exports["[Etvx]Assets"]:getUtil()
u.createParent("menu", 480, 320, 2, 2)
u.drawRect("menu", 0, 0, 480, 320, 16, {20, 22, 30, 240})
u.dxDrawText("menu", "Hola", 0, 0, 480, 56, tocolor(255,255,255,255), 1, "default-bold", "center", "center")
```

El estado del contenedor vive en `[Etvx]Assets`, asi que desde otro recurso usa
SIEMPRE el handle `u` para `createParent` y para todos los dibujos. La UI se
diseña sobre base 1920x1080 y escala sola a la resolucion del jugador.
`getUtilModule(name)` devuelve una funcion concreta del util o un helper global.

## Barra de progreso

Barra segmentada (SVG). API gestionada por `id` (recomendada).

Cliente:

```lua
local A = exports["[Etvx]Assets"]
A:showProgressBar("comer", 0)      -- crea/muestra
A:updateProgressBar("comer", 75)   -- actualiza el %
A:hideProgressBar("comer")         -- oculta
A:destroyProgressBar("comer")      -- elimina
A:isProgressBarVisible("comer")    -- bool
```

`opts` opcional (3er argumento de show/update): `x`, `y` (mueve la barra),
`label`, `showLabel`, `showPercent`, `colorOn`, `colorOff`.

Servidor (sobre un jugador):

```lua
local A = exports["[Etvx]Assets"]
A:showProgressBar(player, "comer", 0, { label = "Comiendo..." })
A:updateProgressBar(player, "comer", 75)
A:hideProgressBar(player, "comer")
```

Comando de prueba (cliente): `/testprogress` (animada) o `/testprogress 50` (fija).
El segmento es `files/images/load.svg` (declarado en el meta). Dibujo directo
avanzado: `A:drawProgressBar(percent, opts)` cada frame.

## Migracion recomendada

1. Inicia primero el recurso `[Etvx]Assets`.
2. En cada script reemplaza `dxCreateFont("files/fonts/...", size)` por `exports["[Etvx]Assets"]:getFont("NombreFuente", size)`.
3. Cuando un recurso ya use exports, elimina sus copias locales en `files/fonts` y limpia su `meta.xml`.

## Bloquear inicio si Assets no esta activo

Agrega esto en un script **server-side** del recurso que depende de `[Etvx]Assets`:

```lua
function ResouceStart()

    
local assets = getResourceFromName("[Etvx]Assets")
    if not assets or getResourceState(assets) ~= "running" then
            outputDebugString("El sistema requiere el recurso '[Etvx]Assets' activo para funcionar. Por favor, inícialo antes de intentar encender.", 4, 82, 171, 242)
        cancelEvent()
    end

    
end
addEventHandler("onResourceStart", resourceRoot, ResouceStart)
```

Con eso, si `[Etvx]Assets` no esta prendido, ese recurso no termina de arrancar.

## Nota

Este recurso ya incluye las fuentes unicas detectadas en `#Git/[SYSTEMS]` al momento de crear esta base.

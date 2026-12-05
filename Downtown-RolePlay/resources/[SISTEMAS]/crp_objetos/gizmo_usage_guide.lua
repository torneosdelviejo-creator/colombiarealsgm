--[[
    ═══════════════════════════════════════════════════════════════════════════
    GIZMO MEJORADO - GUIA DE USO
    ═══════════════════════════════════════════════════════════════════════════
    
    Este archivo contiene la documentacion y ejemplos de uso del sistema de
    gizmo mejorado con soporte para objetos de cualquier tamano.
    
    ═══════════════════════════════════════════════════════════════════════════
    MEJORAS IMPLEMENTADAS
    ═══════════════════════════════════════════════════════════════════════════
    
    1. ESCALA ADAPTATIVA INTELIGENTE
       - El gizmo detecta automaticamente el tamano del objeto
       - Clasifica objetos en 5 categorias: TINY, SMALL, MEDIUM, LARGE, HUGE
       - Ajusta automaticamente la escala visual del gizmo
       
    2. SENSIBILIDAD ADAPTATIVA
       - La sensibilidad de movimiento se ajusta segun el tamano del objeto
       - Objetos pequenos = movimientos precisos
       - Objetos grandes = movimientos amplios
       
    3. PICK RADIUS DINAMICO
       - El area de seleccion de ejes se adapta a la distancia de camara
       - Facilita seleccionar ejes en objetos muy grandes o muy pequenos
       
    4. SISTEMA DE SNAPPING (Ajuste a Grid)
       - Mantener CTRL para activar snapping
       - Los valores de snap se adaptan al tamano del objeto:
         * TINY: 0.05 unidades, 5 grados
         * SMALL: 0.1 unidades, 5 grados
         * MEDIUM: 0.5 unidades, 15 grados
         * LARGE: 1.0 unidades, 15 grados
         * HUGE: 2.0 unidades, 15 grados
       
    5. INDICADOR DE ESCALA EN HUD
       - Muestra informacion del objeto actual
       - Indica cuando snapping o modo precision estan activos
       - Toggle con tecla H
       
    6. MODO PRECISION AUTOMATICO
       - Se activa automaticamente para objetos pequenos (TINY/SMALL)
       - Reduce la sensibilidad a la mitad para movimientos mas finos
       - Toggle manual con tecla P
       
    7. ZOOM AL OBJETO
       - Presionar F centra la camara en el objeto seleccionado
       - La distancia de zoom se adapta al tamano del objeto
       
    8. LIMITES CONFIGURABLES
       - Permite definir min/max de posicion y rotacion por objeto
       - Util para restricciones de gameplay
    
    ═══════════════════════════════════════════════════════════════════════════
    CONTROLES RECOMENDADOS
    ═══════════════════════════════════════════════════════════════════════════
    
    Tecla   | Funcion
    --------|------------------------------------------
    CTRL    | Activar snapping (mantener presionado)
    SHIFT   | Boost de velocidad (mantener presionado)
    F       | Zoom al objeto seleccionado
    P       | Toggle modo precision
    G       | Toggle snapping permanente
    H       | Toggle HUD informativo
    R       | Toggle modo Rotate/Translate
    L       | Toggle espacio Local/World
    
    ═══════════════════════════════════════════════════════════════════════════
    EJEMPLOS DE USO EN CODIGO
    ═══════════════════════════════════════════════════════════════════════════
]]

-- Ejemplo 1: Activar gizmo basico
local function activarGizmoBasico(elemento)
    local x, y, z = getElementPosition(elemento)
    local rx, ry, rz = getElementRotation(elemento)
    
    ObjectGizmo.enable(elemento, x, y, z, rx, ry, rz, function(nx, ny, nz, nrx, nry, nrz)
        -- Callback cuando cambia la posicion/rotacion
        outputChatBox(string.format("Pos: %.2f, %.2f, %.2f", nx, ny, nz))
    end)
end

-- Ejemplo 2: Activar gizmo con limites
local function activarGizmoConLimites(elemento)
    local x, y, z = getElementPosition(elemento)
    local rx, ry, rz = getElementRotation(elemento)
    
    ObjectGizmo.enable(elemento, x, y, z, rx, ry, rz)
    
    -- Configurar limites (el objeto solo puede moverse dentro de estos rangos)
    ObjectGizmo.setLimits({
        minX = -100, maxX = 100,
        minY = -100, maxY = 100,
        minZ = 0, maxZ = 50,
        -- Limitar rotacion en X entre -45 y 45 grados
        minRx = -45, maxRx = 45,
    })
end

-- Ejemplo 3: Configurar bindings de teclas
local function configurarTeclas()
    -- Zoom al objeto
    bindKey("f", "down", function()
        if ObjectGizmo.isActive() then
            ObjectGizmo.zoomToObject()
        end
    end)
    
    -- Toggle modo precision
    bindKey("p", "down", function()
        if ObjectGizmo.isActive() then
            local precision = ObjectGizmo.togglePrecisionMode()
            outputChatBox("Modo precision: " .. (precision and "ON" or "OFF"))
        end
    end)
    
    -- Toggle snapping permanente
    bindKey("g", "down", function()
        if ObjectGizmo.isActive() then
            local snap = ObjectGizmo.toggleSnapping()
            outputChatBox("Snapping: " .. (snap and "ON" or "OFF"))
        end
    end)
    
    -- Toggle HUD
    bindKey("h", "down", function()
        if ObjectGizmo.isActive() then
            ObjectGizmo.toggleHud()
        end
    end)
    
    -- Toggle modo (translate/rotate)
    bindKey("r", "down", function()
        if ObjectGizmo.isActive() then
            local mode = ObjectGizmo.toggleMode()
            outputChatBox("Modo: " .. mode)
        end
    end)
    
    -- Toggle espacio (local/world)
    bindKey("l", "down", function()
        if ObjectGizmo.isActive() then
            local space = ObjectGizmo.toggleSpace()
            outputChatBox("Espacio: " .. space)
        end
    end)
end

-- Ejemplo 4: Obtener informacion del objeto
local function mostrarInfoObjeto()
    if not ObjectGizmo.isActive() then return end
    
    local sizeClass = ObjectGizmo.getSizeClass()
    local radius = ObjectGizmo.getObjectRadius()
    local x, y, z, rx, ry, rz = ObjectGizmo.getTransform()
    
    outputChatBox("Clase: " .. sizeClass)
    outputChatBox(string.format("Radio: %.2f", radius))
    outputChatBox(string.format("Pos: %.2f, %.2f, %.2f", x, y, z))
    outputChatBox(string.format("Rot: %.2f, %.2f, %.2f", rx, ry, rz))
end

-- Ejemplo 5: Forzar modo precision para objetos especificos
local function activarGizmoPrecision(elemento)
    local x, y, z = getElementPosition(elemento)
    local rx, ry, rz = getElementRotation(elemento)
    
    ObjectGizmo.enable(elemento, x, y, z, rx, ry, rz)
    ObjectGizmo.setPrecisionMode(true)  -- Forzar modo precision
    ObjectGizmo.setSnapping(true)       -- Activar snapping por defecto
end

--[[
    ═══════════════════════════════════════════════════════════════════════════
    API COMPLETA
    ═══════════════════════════════════════════════════════════════════════════
    
    FUNCIONES BASICAS (sin cambios):
    - ObjectGizmo.enable(target, x, y, z, rx, ry, rz, onChange)
    - ObjectGizmo.disable()
    - ObjectGizmo.isActive() -> boolean
    - ObjectGizmo.isDragging() -> boolean
    - ObjectGizmo.getMode() -> "translate" | "rotate"
    - ObjectGizmo.setMode(mode)
    - ObjectGizmo.toggleMode() -> mode
    - ObjectGizmo.getSpace() -> "world" | "local"
    - ObjectGizmo.setSpace(space)
    - ObjectGizmo.toggleSpace() -> space
    - ObjectGizmo.getTransform() -> x, y, z, rx, ry, rz
    - ObjectGizmo.setTransform(x, y, z, rx, ry, rz)
    - ObjectGizmo.draw()
    - ObjectGizmo.updateHover()
    - ObjectGizmo.onClick(button, state) -> boolean
    - ObjectGizmo.onCursorMove()
    - ObjectGizmo.beginDrag(axis, mode, fromHud) -> boolean
    - ObjectGizmo.endDrag()
    
    NUEVAS FUNCIONES:
    - ObjectGizmo.toggleSnapping() -> boolean
    - ObjectGizmo.setSnapping(enabled)
    - ObjectGizmo.isSnapping() -> boolean
    - ObjectGizmo.togglePrecisionMode() -> boolean
    - ObjectGizmo.setPrecisionMode(enabled)
    - ObjectGizmo.isPrecisionMode() -> boolean
    - ObjectGizmo.toggleHud() -> boolean
    - ObjectGizmo.setHudVisible(visible)
    - ObjectGizmo.zoomToObject()
    - ObjectGizmo.setLimits(limits)
    - ObjectGizmo.clearLimits()
    - ObjectGizmo.getLimits() -> limits | nil
    - ObjectGizmo.getSizeClass() -> "tiny" | "small" | "medium" | "large" | "huge"
    - ObjectGizmo.getObjectRadius() -> number
    - ObjectGizmo.SIZE_CLASS() -> tabla con constantes de clase
    
    ═══════════════════════════════════════════════════════════════════════════
    ESTRUCTURA DE LIMITES
    ═══════════════════════════════════════════════════════════════════════════
    
    Los limites se configuran con una tabla que puede contener:
    {
        minX = number,  -- Posicion minima en X
        maxX = number,  -- Posicion maxima en X
        minY = number,  -- Posicion minima en Y
        maxY = number,  -- Posicion maxima en Y
        minZ = number,  -- Posicion minima en Z
        maxZ = number,  -- Posicion maxima en Z
        minRx = number, -- Rotacion minima en X
        maxRx = number, -- Rotacion maxima en X
        minRy = number, -- Rotacion minima en Y
        maxRy = number, -- Rotacion maxima en Y
        minRz = number, -- Rotacion minima en Z
        maxRz = number, -- Rotacion maxima en Z
    }
    
    Nota: Solo se aplican los limites que se definen. Los que no se definen
    no tienen restriccion.
    
    ═══════════════════════════════════════════════════════════════════════════
    CLASES DE TAMANO Y SUS VALORES
    ═══════════════════════════════════════════════════════════════════════════
    
    TINY (Radio < 0.5 unidades):
    - Ejemplos: Monedas, llaves, cartuchos
    - Sensibilidad de movimiento: Muy baja (0.02)
    - Snap: 0.05 unidades, 5 grados
    - Modo precision: Activado automaticamente
    
    SMALL (Radio 0.5 - 3 unidades):
    - Ejemplos: Armas, botellas, libros
    - Sensibilidad de movimiento: Baja (0.06)
    - Snap: 0.1 unidades, 5 grados
    - Modo precision: Activado automaticamente
    
    MEDIUM (Radio 3 - 20 unidades):
    - Ejemplos: Vehiculos, muebles, maquinas
    - Sensibilidad de movimiento: Normal (0.16)
    - Snap: 0.5 unidades, 15 grados
    - Modo precision: Manual
    
    LARGE (Radio 20 - 100 unidades):
    - Ejemplos: Casas pequenas, hangares
    - Sensibilidad de movimiento: Alta (0.35)
    - Snap: 1.0 unidades, 15 grados
    - Modo precision: Manual
    
    HUGE (Radio > 100 unidades):
    - Ejemplos: Edificios grandes, terreno
    - Sensibilidad de movimiento: Muy alta (0.75)
    - Snap: 2.0 unidades, 15 grados
    - Modo precision: Manual
    
    ═══════════════════════════════════════════════════════════════════════════
    MIGRACION DESDE VERSION ANTERIOR
    ═══════════════════════════════════════════════════════════════════════════
    
    Integracion actual en meta.xml:
    1. gizmo_config.lua (shared, extensiones de Config.Gizmo)
    2. gizmo_assets.lua (SVG + fuentes)
    3. gizmo_client_improved.lua (ObjectGizmo)
    4. client.lua (editor)
    2. (Opcional) Agregar los bindings de teclas para las nuevas funciones
    3. (Opcional) Configurar limites si los necesitas
    
    El sistema detectara automaticamente el tamano de los objetos y ajustara
    todos los parametros sin necesidad de cambios en tu codigo.
]]

return {
    version = "2.0.0",
    author = "v0",
    features = {
        "Adaptive scaling",
        "Adaptive sensitivity", 
        "Dynamic pick radius",
        "Snapping system",
        "HUD indicator",
        "Precision mode",
        "Zoom to object",
        "Configurable limits"
    }
}

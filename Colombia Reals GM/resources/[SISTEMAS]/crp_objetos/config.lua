--[[ ============================================================
     SISTEMA DE OBJETOS - CONFIG.LUA
     Autor: YANIOR-97  |  Versión 3.0
     Edita aqui todas las variables del sistema
     ============================================================ ]]

Config = {}

-- ============================================================
-- VELOCIDADES DE MOVIMIENTO
-- ============================================================
Config.zSpeed       = 0.045  -- Subir / bajar con Q y E
Config.zSpeedFast   = 0.12   -- Q / E + SHIFT
Config.zSpeedFine   = 0.008  -- Q / E + ALT (ajuste fino)
Config.moveSpeed    = 0.045  -- WASD horizontal (misma escala que Q/E)
Config.moveSpeedFast= 0.12   -- WASD + SHIFT
Config.moveSpeedFine= 0.008  -- WASD + ALT

-- ============================================================
-- VELOCIDADES DE ROTACION
-- ============================================================
Config.rotSpeedZ    = 1.8    -- Rotacion en Z con flechas izq/der (grados por frame)
Config.rotSpeedX    = 1.8    -- Rotacion en X con flechas arr/abj (grados por frame)
Config.rotSpeedY    = 1.8    -- Rotacion en Y con U / O
Config.rotSpeedFine = 0.35   -- Multiplicador con ALT en teclado
Config.mouseWheelRot= 5.0    -- Grados que gira el objeto por cada tick de rueda del mouse

-- ============================================================
-- CONTROLES
-- ============================================================
Config.keyMoveForward  = "w"
Config.keyMoveBack     = "s"
Config.keyMoveLeft     = "a"
Config.keyMoveRight    = "d"
Config.keyUp           = "q"           -- Subir objeto
Config.keyDown         = "e"           -- Bajar objeto
Config.keyRotLeft      = "arrow_left"  -- Rotar Z izquierda
Config.keyRotRight     = "arrow_right" -- Rotar Z derecha
Config.keyRotUp        = "arrow_up"    -- Rotar X arriba
Config.keyRotDown      = "arrow_down"  -- Rotar X abajo
Config.keyRotY_L       = "u"           -- Rotar Y izquierda
Config.keyRotY_R       = "o"           -- Rotar Y derecha
Config.keyToggleCursor = "f"           -- Liberar / capturar cursor
Config.keyConfirm      = "return"      -- Guardar objeto
Config.keyCancel       = "escape"      -- Cancelar colocacion
Config.keyResetRot     = "r"           -- Resetear rotacion a 0,0,0

-- ============================================================
-- PREVIEW
-- ============================================================
Config.previewAlpha    = 150           -- Transparencia del objeto en preview (0-255)
Config.previewDistance = 5             -- Distancia frente al jugador al iniciar

-- ============================================================
-- INTERFAZ (paneles input + editor) — tema Colombia-RP
-- ============================================================
Config.UI = {
    -- Si el texto se ve raro con font.ttf, pon useCustomFont = false (usa default de MTA).
    useCustomFont = true,
    layout = {
        -- Input: barra inferior (no modal centrado)
        inputBarMaxW   = 720,
        inputBarH      = 92,
        inputBarBottom = 32,
        -- Editor: solo dock inferior (evita logo/chat/HUD arriba)
        editorToolH      = 90,
        editorInfoRowH   = 26,
        editorControlRowH = 38,
        editorToolBottom = 24,
        editorToolMaxW = 900,
        wasdW          = 124,
        wasdH          = 124,
        wasdMargin     = 20,
        pad            = 12,
        gap            = 6,
        pillH          = 34,
        axisW          = 40,   -- Debe coincidir con btn_axis.svg
        footerW        = 108,
    },
    strings = {
        inputTitle   = "Colocar propiedad",
        inputHint    = "ID GTA, 1-3 (plantas), alfombra, gabinete, maceta, prision_ext, prision_int, puertapd, 51009...",
        inputFooter  = "Enter · confirmar    Esc · cerrar",
        editorTitle  = "Herramientas",
        btnPlace     = "Guardar",
        btnCancel    = "Descartar",
        btnCoords    = "Coords",
        btnLua       = "Lua",
    },
    colors = {
        bgPanel      = { 20,  18,  24,  250 },
        bgInput      = { 12,  11,  15,  255 },
        border       = { 61,  56,  72,  255 },
        accent       = { 201, 150, 46,  255 },
        accentBright = { 232, 184, 77,  255 },
        text         = { 240, 235, 228, 255 },
        textDim      = { 154, 146, 136, 255 },
        textMuted    = { 107, 101,  94, 255 },
        section      = { 168, 158, 140, 255 },
        model        = { 232, 184, 77,  255 },
        pos          = { 240, 160, 130, 255 },
        rot          = { 142, 212, 176, 255 },
        success      = { 110, 207, 138, 255 },
        error        = { 232, 120, 104, 255 },
        copy         = { 61,  214, 200, 255 },
        btnIdle      = { 34,  32,  42,  250 },
        btnActive    = { 92,  72,  36,  250 },
        btnHover     = { 48,  44,  58,  250 },
        footerOk     = { 134, 239, 172, 255 },
        footerCancel = { 252, 165, 165, 255 },
        keyQ         = { 110, 200, 150, 255 },
        keyE         = { 220, 140, 120, 255 },
        keyAlt       = { 190, 175, 255, 255 },
        axisX        = { 230,  60,  60, 255 },
        axisY        = {  70, 220,  90, 255 },
        axisZ        = {  70, 140, 255, 255 },
    },
}

-- Compatibilidad (chat / copiar)
Config.colorCopy = Config.UI.colors.copy

-- ============================================================
-- TARGET (clic en objetos → menú de opciones)
-- ============================================================
Config.Target = {
    menuW   = 248,
    rowH    = 38,
    headerH = 52,
    pad     = 10,
    margin  = 12,
    eyeSize = 28,
    scanDist = 32,
    highlightPad = 0.06,
    highlightLine = 2.4,
    highlightColor = { 232, 184, 77, 220 },
    highlightColorHover = { 255, 220, 120, 255 },
    eyeDimColor = { 201, 150, 46, 160 },
}

-- ============================================================
-- PERMISOS (ACL)
-- ============================================================
Config.Acls = {
    "Administrador",
    "Desarrollador",
}

-- Alias de objetos crp_accesorios (crp_objetos /objetos y editarobj)
-- Escribir 1, 2 o 3 en el panel equivale a plant1, plant2, plant3.
Config.AccesoriosObjectAliases = {
    ["1"] = "plant1",
    ["2"] = "plant2",
    ["3"] = "plant3",
    prision = "prision_ext",
    prision_ext = "prision_ext",
    prision_int = "prision_int",
    puertapd = "puertapd",
    puerta_pd = "puertapd",
    -- Joyería (mapeo)
    aretas = "aretas",
    aretes = "aretas",
    aretas_w = "aretas_w",
    aretes_w = "aretas_w",
    anillo = "anillo",
    anillos = "anillo",
    cubana_manilla = "cubana_manilla",
    manilla = "cubana_manilla",
    manillacubana = "cubana_manilla",
}

-- Tokens de crp_accesorios válidos en BD (no requieren export activo al cargar SQL)
Config.KnownAccesorioTokens = {
    plant1 = true, plant2 = true, plant3 = true,
    alfombra = true, gabinete = true, maceta = true,
    prision_ext = true, prision_int = true, puertapd = true,
    ["51009"] = true, ciggy1 = true, entrega_arrow = true,
    prenssa = true, prenssa1 = true, ventilador = true, aspa = true,
    aretas = true, aretas_w = true, anillo = true, cubana_manilla = true,
}

-- Si en BD solo quedó model numérico sin token, inferir al cargar
Config.ModelIdToAccesorioToken = {
    [51000] = "plant1", [51001] = "plant2", [51002] = "plant3",
    [51003] = "alfombra", [51004] = "gabinete", [51005] = "maceta",
    [51006] = "prision_ext", [51010] = "prision_int", [51011] = "puertapd",
    [51009] = "51009", [51007] = "ciggy1", [51008] = "entrega_arrow",
    [51013] = "prenssa", [51014] = "prenssa1", [51015] = "ventilador", [51016] = "aspa",
    [51017] = "aretas", [51018] = "aretas_w", [51019] = "anillo", [51020] = "cubana_manilla",
}

-- ============================================================
-- GIZMO 3D (movimiento / rotación con mouse)
-- ============================================================
Config.Gizmo = {
    axisScale             = 0.22,
    axisMin               = 0.6,
    axisMax               = 120,
    objectAxisPadding     = 1.4,
    ringScale             = 0.92,
    rotateRingScale       = 0.55,  -- Anillos de rotacion mas compactos (antes ~0.92)
    rotateLenMultiplier   = 0.82,  -- Escala general del gizmo solo en modo rotacion
    ringSegments          = 36,   -- Anillos: solo arco hacia cámara
    ringMinFacing         = 0.04, -- Minimo visible; ya no oculta ejes tan agresivo
    ringLabelGapDeg       = 24,   -- Hueco en el arco para la etiqueta
    lineWidth             = 2.6,
    drawOnTop             = true,   -- Gizmo por encima del mesh del objeto (sin depth test)
    lineStage             = "postgui", -- Etapa de dibujo: postgui = despues del mundo
    screenLineOverlay     = true,   -- Lineas 2D proyectadas siempre visibles (modo mover)
    pickRadius            = 28,
    pickDepthBonus        = 42,
    pickFacingBonus       = 24,
    depthDragThreshold    = 14,
    moveSensitivity       = 0.16,
    moveSensitivityDepth  = 0.34,
    rotateSensitivity     = 0.32,  -- Grados por pixel (mouse gizmo)
    rotateFineMultiplier  = 0.10,  -- ALT en rotación (mucho más fino que mover)
    rotateMaxStep         = 2.5,   -- Tope grados/frame (evita saltos bruscos)
    rotateDeadzone        = 0.35,  -- Ignorar micro-movimientos del mouse
    hudDragBoost          = 2.8,   -- Solo movimiento desde panel
    hudRotateBoost        = 1.0,   -- Sin boost extra en rotación panel
    fineMultiplier        = 0.25,  -- ALT en movimiento
    hoverIntervalMs       = 45,
    showInfoHud           = false, -- Panel "GIZMO INFO" (desactivado)
    showAxisLabels        = true,  -- SVG clicables en 3D (~3 dxDrawImage)
    labelPickPadding      = 6,     -- Área extra de clic en etiquetas
    defaultSpace          = "local",
    useSvgGizmo           = true,
    performanceMode       = true,  -- Prioriza SVG, sin sombras ni líneas extra
    fastRingPick          = true,  -- Pick de anillos sin recorrer segmentos
    centerSize            = 22,
    ringPickThickness     = 14,
}

-- Teclas del gizmo (editor activo)
Config.keyGizmoMode   = "g"    -- Alternar mover / rotar
Config.keyGizmoSpace  = "l"    -- Alternar mundo / local
Config.keyGizmoCursor = "f"    -- Mostrar/ocultar cursor
Config.useGizmo       = true   -- false = solo WASD clásico
Config.useWASD        = true   -- Mantener WASD como respaldo

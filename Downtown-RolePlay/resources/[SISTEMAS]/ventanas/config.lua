Config = {
    commands = { "vehiculo", "puertas", "ventanas" },

    driverOnlyDoors = true,
    anyOccupantWindows = true,

    iconSize = 40,
    colGap = 8,
    rowGap = 2,
    sectionGap = 4,
    panelPadX = 12,
    panelPadY = 8,
    panelRadius = 12,
    panelBottomOffset = 22,
    panelKey = "F7",
    closeBtnSize = 20,

    UIAssets = {
        panel = "assets/ui/panel_bg.png",
        btnCell = "assets/ui/btn_cell.png",
        btnCellHover = "assets/ui/btn_cell_hover.png",
        btnCellDisabled = "assets/ui/btn_cell_disabled.png",
        badge = "assets/ui/badge_bg.png",
        sectionLine = "assets/ui/section_line.png",
    },

    colorHeader = { 235, 240, 248, 255 },
    colorSection = { 165, 175, 190, 255 },
    colorHint = { 140, 150, 165, 200 },
    colorTooltipOpen = { 72, 196, 108, 255 },
    colorTooltipClose = { 235, 82, 82, 255 },
    colorIconDisabled = { 255, 255, 255, 85 },
    colorClose = { 235, 240, 248, 255 },
    colorCloseHover = { 235, 82, 82, 255 },

    IconFiles = {
        hood = { abrir = "capo_abrir", cerrar = "capo_cerrar" },
        trunk = { abrir = "maletero_abrir", cerrar = "maletero_cerrar" },
        door_left = { abrir = "puerta_abrir_izq", cerrar = "puerta_cerrar_izq" },
        door_right = { abrir = "puerta_abrir_der", cerrar = "puerta_cerrar_der" },
        window_left = { abrir = "vnt_abrir_izq", cerrar = "vnt_cerrar_izq" },
        window_right = { abrir = "vnt_abrir_der", cerrar = "vnt_cerrar_der" },
    },

    -- cols: izquierda | centro | derecha
    SectionsTwoDoor = {
        { rows = { { nil, "hood", nil } } },
        { label = "PUERTAS", rows = { { "door_fl", nil, "door_fr" } } },
        { label = "VENTANAS", rows = { { "window_fl", nil, "window_fr" } } },
        { rows = { { nil, "trunk", nil } } },
    },

    SectionsFourDoor = {
        { rows = { { nil, "hood", nil } } },
        { label = "PUERTAS", rows = {
            { "door_fl", nil, "door_fr" },
            { "door_rl", nil, "door_rr" },
        }},
        { label = "VENTANAS", rows = {
            { "window_fl", nil, "window_fr" },
            { "window_rl", nil, "window_rr" },
        }},
        { rows = { { nil, "trunk", nil } } },
    },
}

PartDefinitions = {
    { id = "hood",      kind = "door",   door = 0, iconKey = "hood",         label = "Capó" },
    { id = "trunk",     kind = "door",   door = 1, iconKey = "trunk",        label = "Maletero" },
    { id = "door_fl",   kind = "door",   door = 2, iconKey = "door_left",  label = "Puerta delantera izquierda" },
    { id = "door_fr",   kind = "door",   door = 3, iconKey = "door_right", label = "Puerta delantera derecha" },
    { id = "door_rl",   kind = "door",   door = 4, iconKey = "door_left",  label = "Puerta trasera izquierda" },
    { id = "door_rr",   kind = "door",   door = 5, iconKey = "door_right", label = "Puerta trasera derecha" },
    { id = "window_fl", kind = "window", window = 4, iconKey = "window_left",  label = "Ventana conductor" },
    { id = "window_fr", kind = "window", window = 2, iconKey = "window_right", label = "Ventana copiloto" },
    { id = "window_rl", kind = "window", window = 5, iconKey = "window_left",  label = "Ventana trasera izquierda" },
    { id = "window_rr", kind = "window", window = 3, iconKey = "window_right", label = "Ventana trasera derecha" },
}

settings = {
    -- Slots vacíos reservados al recoger objetos del suelo (evita llenar inventario al máximo)
    reserved_free_slots = 3,

    -- Acento Colombia Reals
    ui_color = { 239, 28, 49 },

    ui_palette = {
        { 239, 28, 49 },
        { 239, 28, 49 },
        { 239, 28, 49 },
    },

    -- Sin ciclos de color para que el inventario se vea estable
    ui_tricolor_cycle = false,
    ui_tricolor_speed = 1200,

    important_item_ids = { 1, 5, 6, 12, 15, 29, 43 }, -- IDs con confirmación al soltar

    -- Dinero sucio: el servidor usa id 36; 133 es legacy (misma lógica de unir/pasar)
    item_dinero_sucio_ids = { 36, 133 },

    --[[
      Layout UI:
      - "center"         → centrado; con target = 2 paneles lado a lado (clásico)
      - "vertical_right" → anclado a la derecha, debajo de crp_hud_pro (o crp_hud_pro)
                           (personal arriba + mochila/maletero/mueble/cacheo abajo)
    ]]
    ui_layout = "center",

    -- Márgenes del layout vertical (px a 1080p; se escalan con screen_scale en cliente)
    -- La altura de cada panel es la mitad del espacio bajo el HUD (igual con o sin mochila/maletero)
    ui_layout_margin_right = 12,   -- margen derecho (similar al HUD)
    ui_layout_margin_bottom = 10,  -- espacio mínimo abajo (reserva para 2 paneles)
    ui_layout_gap_hud = 8,         -- separación bajo el HUD
    ui_layout_gap_panels = 8,      -- separación entre panel personal y target
    ui_layout_width = 400,         -- ancho base del panel (escalado)

    -- Hotbar inferior (teclas 1-5)
    hotbar_slots = 5,
}

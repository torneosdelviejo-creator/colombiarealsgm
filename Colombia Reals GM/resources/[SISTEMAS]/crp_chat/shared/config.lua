--[[
  crp_chat — configuración
  channels:
    - command = "fb"  → al enviar antepone "/fb "
    - mode = 0 / 2    → IC / facción (sin command)
    - raw = true      → envía el texto tal cual (para /entorno, /dado, etc.)
    - prefix          → texto inicial del input al elegir el canal (ej. "/")
  Tip: en CUALQUIER canal (incluido IC), si escribes empezando con "/" se ejecuta como comando.
  Al tipear "/" el selector pasa a "Comando" automáticamente.
]]

ChatConfig = {
    maxMessages = 50,
    maxVisible = 10,
    lineHeight = 22,
    fadeIdleMs = 4000,
    fadeAnimMs = 220,
    openKey = "t",
    teamKey = "y",
    historyKey = "page_up",
    historyKeyDown = "page_down",

    -- Atajos para abrir un canal al escribir (tecla → id de canal).
    -- NO uses teclas de controles GTA/MTA (p. ej. "g" = pasajero en vehículo).
    -- El canal Grito sigue disponible con /g o desde el selector.
    channelHotkeys = {
        b = "b",   -- OOC local
        o = "o",   -- OOC global
        u = "w",   -- Walkie
    },

    avatars = {
        enabled = true,
        size = 20,
        gap = 6,
        lru = 16,
    },

    fonts = {
        message = "fonts/ui-regular.ttf",
        messageSize = 12,
        channel = "fonts/ui-bold.ttf",
        channelSize = 12,
        bold = "fonts/ui-bold.ttf",
        boldSize = 13,
    },

    design = {
        refW = 1920,
        refH = 1080,
        x = 28,
        y = 24,
        w = 520,
        h = 320,
        pad = 14,
        inputH = 38,
        btnSend = 38,
        channelW = 108,
        gap = 6,
        msgAreaBottomPad = 52,
        dropdownMax = 8,
        dropdownRowH = 28,
    },

    colors = {
        text = {244, 244, 245},
        placeholder = {155, 152, 148},
        accent = {239, 28, 49},
        channelBg = {16, 12, 16},
        channelHover = {26, 16, 20},
        dropdownBg = {9, 9, 11},
    },

    defaultChannel = "ic",

    -- Añade o quita canales aquí.
    -- Por defecto en el selector del jugador (F1 → Chat) quedan activos:
    --   ic, duda, fb, ig, ml, ct, an, entorno y cmd (cmd siempre obligatorio).
    channels = {
        { id = "ic",  label = "IC",          mode = 0, placeholder = "Hablar en IC..." },
        { id = "fac", label = "Facción",     mode = 2, placeholder = "Radio de facción..." },
        { id = "b",   label = "OOC Local",   command = "b",  placeholder = "OOC local..." },
        { id = "o",   label = "OOC Global",  command = "o",  placeholder = "OOC global..." },
        { id = "duda", label = "Duda",       command = "duda", placeholder = "Pregunta al staff..." },
        { id = "fb",  label = "Facebook",    command = "fb", placeholder = "Publicar en Facebook..." },
        { id = "ig",  label = "Instagram",   command = "ig", placeholder = "Publicar en Instagram..." },
        { id = "olx", label = "OLX",         command = "olx", placeholder = "Anuncio OLX..." },
        { id = "ml",  label = "MercadoLibre", command = "ml", placeholder = "Anuncio MercadoLibre..." },
        { id = "ct",  label = "Computrabajo", command = "ct", placeholder = "Oferta / búsqueda..." },
        { id = "an",  label = "Anónimo",     command = "an", placeholder = "Mensaje anónimo..." },
        { id = "me",  label = "/me",         command = "me", placeholder = "Acción..." },
        { id = "do",  label = "/do",         command = "do", placeholder = "Ambiente..." },
        { id = "entorno", label = "Entorno", command = "entorno", placeholder = "Descripción de entorno..." },
        { id = "s",   label = "Susurro",     command = "s",  placeholder = "Susurrar..." },
        { id = "g",   label = "Grito",       command = "g",  placeholder = "Gritar..." },
        { id = "w",   label = "Walkie",      command = "w",  placeholder = "Walkie-talkie..." },
        { id = "intentar", label = "Intentar", command = "intentar", placeholder = "Intentar acción..." },
        { id = "dado", label = "Dado",       command = "dado", placeholder = "Tirar dado..." },
        -- Canal libre: escribe cualquier /comando (o elige y completa)
        { id = "cmd", label = "Comando",     raw = true, prefix = "/", placeholder = "/comando argumentos..." },
    },
}

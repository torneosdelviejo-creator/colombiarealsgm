--[[ Perfiles de interaccion: cada objeto puede tener opciones propias ]]

Config = Config or {}

Config.InteractDistance = 5.0
Config.EyeSize = 30

--[[
    Manten ALT: ojo fijo en el centro de la pantalla.
    El objetivo se detecta con raycast contra la colision del objeto (centro de mira).
]]
Config.Performance = {
    bindKey = "lalt",
    altShowsHint = true,
    altDisableCombat = true,
    raycastDepth = 50,
    -- Tras soltar ALT aun puedes hacer clic un momento (evita fallos intermitentes)
    altReleaseGraceMs = 400,
    openDebounceMs = 120,
    -- Si el ojo estuvo activo hace poco, permite abrir con ese target reciente
    targetStickMs = 550,
    -- Menos lag con muchos objetos target (p. ej. puertas de celdas)
    pickIntervalMs = 120,
    proximityMinDot = 0.42,
  -- Radio maximo al buscar objetos con perfil (evita recorrer todo el mapa)
    proximityScanRadius = 10,
}

--[[
    Medidas de diseño en 1920x1080. El cliente escala automaticamente
    segun la resolucion actual (ver scaleMin / scaleMax).
]]
Config.Theme = {
    bg = { 0, 0, 0 },
    panel = { 9, 11, 15 },
    card = { 18, 18, 20 },
    cardHover = { 26, 12, 16 },
    accent = { 239, 28, 49 },
    accentHover = { 239, 28, 49 },
    accentSoft = { 239, 28, 49, 45 },
    text = { 244, 244, 245 },
    textDim = { 155, 152, 148 },
    muted = { 155, 152, 148 },
    border = { 74, 23, 34 },
    shadow = { 0, 0, 0 },
    success = { 34, 219, 119 },
    danger = { 239, 28, 49 },
    dangerDim = { 180, 90, 98 },
}

Config.Progress = {
    track = { 28, 28, 32 },
    trackBorder = { 42, 42, 48 },
    trackFill = { 235, 32, 28 },
    trackFillAlt = { 255, 255, 255 },
}

Config.UI = {
    baseWidth = 1920,
    baseHeight = 1080,
    scaleMin = 0.72,
    scaleMax = 1.35,
    menuW = 340,
    rowInset = 14,
    rowH = 40,
    rowGap = 6,
    headerH = 70,
    headerHSub = 70,
    footerH = 0,
    pad = 10,
    margin = 12,
    iconBox = 40,
    iconSize = 24,
    headerIconSize = 28,
    headerCircle = 44,
    pickRadius = 80,
    menuOffset = 14,
    colors = {
        text = Config.Theme.text,
        textDim = Config.Theme.textDim,
        accentBright = Config.Theme.accent,
        danger = Config.Theme.danger,
        dangerDim = Config.Theme.dangerDim,
    },
}

--[[
    profileId: clave interna
    label: titulo del menu (se muestra en mayusculas)
    subtitle: descripcion bajo el titulo
    headerIcon: nombre PNG en assets/ui/icons/ (sin .png) o SVG en assets/ui
    modelToken / customModelId / maxDistance
    options: { id, label, description?, icon?, danger? }
      icon: nombre del PNG en assets/ui/icons/ (ej. agregar-maceta)
]]
Config.Targets = {
    alfombra = {
        label = "Alfombra",
        subtitle = "Gestiona la maceta en esta ubicacion",
        headerIcon = "alfombra",
        modelToken = "alfombra",
        customModelId = 51003,
        parentModelId = 1337,
        maxDistance = 4.0,
        options = {
            {
                id = "colocar_maceta",
                label = "Colocar maceta",
                description = "Coloca una maceta en la alfombra",
                icon = "agregar-maceta",
            },
            {
                id = "retirar_maceta",
                label = "Retirar maceta",
                description = "Retira la ultima maceta colocada",
                icon = "retirar-maceta",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    maceta = {
        label = "Maceta",
        subtitle = "Plantar o regar tu cultivo",
        headerIcon = "agregar-maceta",
        modelToken = "maceta",
        customModelId = 51005,
        parentModelId = 1337,
        maxDistance = 4.0,
        options = {
            {
                id = "plantar",
                label = "Plantar",
                description = "Usa una semilla de marihuana (item 82)",
                icon = "agregar-maceta",
            },
            {
                id = "regar",
                label = "Regar",
                description = "Usa la regadera llena (item 182, 8 usos) cuando la planta lo pida",
                icon = "agregar-maceta",
            },
            {
                id = "cultivar",
                label = "Cultivar",
                description = "Usa la tijera (item 119, 8 usos) en plantas maduras",
                icon = "agregar-maceta",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    puerta_1492 = {
        label = "Puerta",
        subtitle = "Control de seguro",
        headerIcon = "icon_info",
        parentModelId = 1492, -- 1491 tambien via crp_target:profile en el objeto
        maxDistance = 4.0,
        options = {
            { id = "bloquear", label = "Poner seguro", description = "Bloquea la puerta en su sitio", icon = "icon_close_action" },
            { id = "desbloquear", label = "Quitar seguro", description = "Permite empujar la puerta", icon = "icon_chevron" },
            { id = "cerrar", label = "Cerrar", description = "Cerrar este menu", icon = "icon_close_action", danger = true },
        },
    },

    -- Solo puertas con crp_target:profile = "puerta_mansion_guette" (mansion_guette resource).
    puerta_mansion_guette = {
        label = "Puerta mansion",
        subtitle = "Acceso con clave",
        headerIcon = "icon_info",
        maxDistance = 5.0,
        options = {
            { id = "abrir_llave", label = "Abrir con llave", description = "Acceso de invitado autorizado", icon = "icon_chevron" },
            { id = "ingresar_clave", label = "Ingresar clave", description = "Introduce la contraseña de acceso", icon = "icon_chevron" },
            { id = "bloquear", label = "Poner seguro", description = "Bloquea la puerta otra vez", icon = "icon_close_action" },
            { id = "cerrar", label = "Cerrar", description = "Cerrar este menu", icon = "icon_close_action", danger = true },
        },
    },

    -- Panel de garaje Mansion Guette (interact invisible en mansion_guette).
    garaje_mansion_guette = {
        label = "Garaje mansion",
        subtitle = "Acceso con clave",
        headerIcon = "icon_info",
        maxDistance = 4.0,
        options = {
            { id = "abrir_llave", label = "Abrir con llave", description = "Acceso de invitado autorizado", icon = "icon_chevron" },
            { id = "ingresar_clave", label = "Ingresar clave", description = "Introduce la contraseña del garaje", icon = "icon_chevron" },
            { id = "bloquear", label = "Poner seguro", description = "Cierra y bloquea el garaje", icon = "icon_close_action" },
            { id = "cerrar", label = "Cerrar", description = "Cerrar este menu", icon = "icon_close_action", danger = true },
        },
    },

    -- Job mesero (sistema-jobs): perfiles base para que sigan tras restart de cr_target
    prison_food_pickup = {
        label = "Cocina penitenciaria",
        subtitle = "Raciones para mesero",
        headerIcon = "icon_info",
        parentModelId = 2219,
        maxDistance = 4.0,
        options = {
            { id = "recoger_comida", label = "Recoger comida", description = "Tomar un plato para llevar a las mesas", icon = "icon_chevron" },
            { id = "cerrar", label = "Cerrar", description = "Cerrar menu", icon = "icon_close_action", danger = true },
        },
    },

    prison_table = {
        label = "Mesa de pabellon",
        subtitle = "Entrega de raciones",
        headerIcon = "icon_info",
        parentModelId = 12842,
        maxDistance = 4.0,
        options = {
            { id = "entregar_pedido", label = "Entregar pedido", description = "Dejar el plato en un espacio libre de la mesa", icon = "icon_chevron" },
            { id = "cerrar", label = "Cerrar", description = "Cerrar menu", icon = "icon_close_action", danger = true },
        },
    },

    -- Bolsa de basura en el suelo (modelos 1265 y 1440)
    bolsa_suelo = {
        label = "Bolsa de basura",
        subtitle = "Recoge la bolsa para llevarla al camion basurero",
        headerIcon = "icon_info",
        maxDistance = 3.5,
        options = {
            {
                id = "recoger",
                label = "Recoger basura",
                description = "Llevar la bolsa en la mano",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    -- Jugadores (panel-interactivo via cr_target)
    jugador = {
        label = "Jugador",
        subtitle = "Interacciones disponibles",
        headerIcon = "jugador",
        maxDistance = 8.0,
        options = {
            { id = "conocer", label = "Conocer", description = "Presentarte y recordar su nombre", icon = "jugador" },
            { id = "facturar", label = "Facturar", description = "Factura mecanica", icon = "facturar" },
            { id = "montarme", label = "Montarme", description = "Montarte en su espalda", icon = "jugador" },
            { id = "bajarme", label = "Bajarme", description = "Bajarte de la espalda", icon = "soltar" },
            { id = "cargar", label = "Cargar", description = "Cargar al herido", icon = "cargar" },
            { id = "soltar", label = "Soltar", description = "Soltar al herido", icon = "soltar" },
            { id = "reanimar", label = "Reanimar", description = "RCP y factura", icon = "reanimar" },
            { id = "suero", label = "Suero", description = "Suero por desmayo", icon = "suero" },
            { id = "curar", label = "Curar", description = "Atencion medica", icon = "curar" },
            { id = "cachear", label = "Cachear", description = "Revisar pertenencias", icon = "cachear" },
            { id = "esposar", label = "Esposar", description = "Esposar o desposar", icon = "esposar" },
            { id = "dni", label = "DNI", description = "Ver identificacion", icon = "dni" },
            { id = "licencias", label = "Licencias", description = "Ver licencias", icon = "licencias" },
            { id = "invitacion", label = "Invitacion", description = "Invitar a faccion", icon = "invitacion" },
            { id = "tomar_rehen", label = "Tomar rehen", description = "Secuestrar con arma en mano", icon = "esposar" },
            { id = "cerrar", label = "Cerrar", description = "Cerrar este menu", icon = "icon_close_action", danger = true },
        },
    },

    jugador_ped = {
        label = "Jugador",
        subtitle = "Interacciones disponibles",
        headerIcon = "jugador",
        maxDistance = 8.0,
        options = {
            { id = "montarme", label = "Montarme", description = "Montarte en su espalda", icon = "jugador" },
            { id = "bajarme", label = "Bajarme", description = "Bajarte de la espalda", icon = "soltar" },
            { id = "cargar", label = "Cargar", description = "Cargar al herido", icon = "cargar" },
            { id = "soltar", label = "Soltar", description = "Soltar al herido", icon = "soltar" },
            { id = "reanimar", label = "Reanimar", description = "RCP y factura", icon = "reanimar" },
            { id = "suero", label = "Suero", description = "Suero por desmayo", icon = "suero" },
            { id = "curar", label = "Curar", description = "Atencion medica", icon = "curar" },
            { id = "cachear", label = "Cachear", description = "Revisar pertenencias", icon = "cachear" },
            { id = "esposar", label = "Esposar", description = "Esposar o desposar", icon = "esposar" },
            { id = "dni", label = "DNI", description = "Ver identificacion", icon = "dni" },
            { id = "licencias", label = "Licencias", description = "Ver licencias", icon = "licencias" },
            { id = "cerrar", label = "Cerrar", description = "Cerrar este menu", icon = "icon_close_action", danger = true },
        },
    },

    -- Contenedor del turno crp_basurero_new. Solo el objeto marcado, no el modelo 1344.
    basurero_contenedor = {
        label = "Contenedor",
        subtitle = "Recoge la basura",
        headerIcon = "icon_info",
        maxDistance = 3.4,
        options = {
            {
                id = "recoger_basura",
                label = "Subir basura",
                description = "El contenedor sube, se vuelca y vuelve a su sitio.",
                icon = "icon_chevron",
                clientEvent = "crp_basurero_new:pickupBin",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    -- Camion del turno nuevo, solo el asignado y solo al descargar.
    basurero_camion = {
        label = "Camion basurero",
        subtitle = "Baja la basura",
        headerIcon = "icon_info",
        maxDistance = 7.0,
        options = {
            {
                id = "sacar_basura",
                label = "Sacar basura",
                description = "Llevala a la clasificadora.",
                icon = "icon_chevron",
                clientEvent = "crp_basurero_new:takeBag",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    basurero_clasificar = {
        label = "Clasificadora",
        subtitle = "Separa el material",
        headerIcon = "icon_info",
        maxDistance = 4.5,
        options = {
            {
                id = "clasificar_basuras",
                label = "Clasificar basuras",
                description = "Separa cada residuo en su zona.",
                icon = "icon_chevron",
                clientEvent = "crp_basurero_new:classify",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    basurero_material = {
        label = "Clasificadora",
        subtitle = "Material listo",
        headerIcon = "icon_info",
        maxDistance = 4.5,
        options = {
            {
                id = "sacar_material",
                label = "Sacar bolsa",
                description = "Llevala a la van.",
                icon = "icon_chevron",
                clientEvent = "crp_basurero_new:takeMaterial",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    basurero_bajar = {
        label = "Van de reciclaje",
        subtitle = "Baja el material",
        headerIcon = "icon_info",
        maxDistance = 7.0,
        options = {
            {
                id = "sacar_van",
                label = "Sacar bolsa",
                description = "Llevala al punto de entrega.",
                icon = "icon_chevron",
                clientEvent = "crp_basurero_new:takeVanBag",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    basurero_entrega = {
        label = "Punto de entrega",
        subtitle = "Deja el material",
        headerIcon = "icon_info",
        maxDistance = 4.5,
        options = {
            {
                id = "dejar_bolsa",
                label = "Dejar bolsa",
                description = "Suelta la bolsa en el punto.",
                icon = "icon_chevron",
                clientEvent = "crp_basurero_new:placeDrop",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    basurero_rumpo = {
        label = "Van de reciclaje",
        subtitle = "Carga el material",
        headerIcon = "icon_info",
        maxDistance = 7.0,
        options = {
            {
                id = "cargar_van",
                label = "Cargar bolsa",
                description = "Mete la bolsa en la van.",
                icon = "icon_chevron",
                clientEvent = "crp_basurero_new:loadVan",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    basurero_clasificadora = {
        label = "Clasificadora",
        subtitle = "Deja la basura",
        headerIcon = "icon_info",
        maxDistance = 4.5,
        options = {
            {
                id = "poner_basura",
                label = "Descargar en clasificadora",
                description = "Suelta la bolsa que llevas.",
                icon = "icon_chevron",
                clientEvent = "crp_basurero_new:placeBag",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    -- Beta: camion basurero (408) + bolsa en mano (/bolsa)
    basura_408 = {
        label = "Camion basurero",
        subtitle = "Deposita la bolsa de basura",
        headerIcon = "icon_info",
        parentModelId = 408,
        maxDistance = 8.0,
        options = {
            {
                id = "tirar_basura",
                label = "Tirar basura",
                description = "Depositar la bolsa en el camion",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    mesa_porro = {
        label = "Mesa de enrollado",
        subtitle = "Arma porros con moño, martillo y papel",
        headerIcon = "agregar-maceta",
        customModelId = 51004,
        parentModelId = 1337,
        maxDistance = 3.5,
        options = {
            {
                id = "armar_porro",
                label = "Armar porro",
                description = "Bandeja y martillo con usos (itemValue). Moño (74) + papel (86) por porro.",
                icon = "agregar-maceta",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },

    prensa = {
        label = "Prensa de weed",
        subtitle = "Carga, prensa o retira la paca",
        headerIcon = "agregar-maceta",
        modelToken = "prenssa1",
        customModelId = 51014,
        parentModelId = 1337,
        maxDistance = 3.5,
        options = {
            {
                id = "cargar_weed",
                label = "Cargar weed",
                description = "Arrastra hoja meta (74) · maximo 16 unidades",
                icon = "agregar-maceta",
            },
            {
                id = "prensar_weed",
                label = "Prensar weed",
                description = "Requiere 16 hojas meta (74) cargadas",
                icon = "agregar-maceta",
            },
            {
                id = "retirar_paca",
                label = "Retirar paca",
                description = "Recoge la paca de marihuana procesada (185)",
                icon = "retirar-maceta",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menu",
                icon = "icon_close_action",
                danger = true,
            },
        },
    },
}

function registerTargetProfile(profileId, def)
    if type(def) ~= "table" then
        return false
    end
    Config.Targets = Config.Targets or {}
    Config.Targets[tostring(profileId or ""):lower()] = def
    triggerEvent("crp_target:profileRegistered", root, tostring(profileId or ""):lower())
    return true
end

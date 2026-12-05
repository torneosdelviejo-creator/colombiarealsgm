--[[
    rp_guard - configuración por defecto.

    Cualquier valor escalar de GuardDefaults puede sobrescribirse con un <setting> del mismo
    nombre en meta.xml o desde el panel de administración; los cambios se aplican en caliente.
    Los pesos se sobrescriben con settings "weight_<codigo>" (ej. weight_speed = 20).
    Usa siempre valores en texto plano: "true"/"false", "15", "log".
]]

GuardDefaults = {
    -- Política de sanciones
    enforcement = "log",            -- "log": registra y avisa | "kick": expulsa solo en detecciones deterministas
    notify_score = 15,              -- puntuación a partir de la cual se avisa a los admins
    kick_score = 100,               -- solo se usa con enforcement = "kick"
    score_decay_per_minute = 4,
    notify_cooldown_ms = 20000,     -- por jugador y código
    flag_dedupe_ms = 2000,          -- agrupa detecciones idénticas consecutivas en el log
    sample_interval_ms = 1000,      -- único timer de muestreo para todos los módulos
    default_grace_ms = 3000,
    debug_hooks = true,             -- detecta automáticamente teleports/curas/armas/dinero legítimos del servidor

    -- Registro
    log_memory_size = 300,
    log_to_file = true,
    log_file = "logs/rp_guard.log",
    log_flush_ms = 10000,
    db_enabled = false,
    db_host = "127.0.0.1",
    db_port = 3306,
    db_name = "mta",
    db_user = "mta",
    db_password = "",
    db_table = "rp_guard_log",

    -- Módulos
    events_enabled = true,
    elementdata_enabled = true,
    economy_enabled = true,
    movement_enabled = true,
    combat_enabled = true,
    vehicles_enabled = true,
    acinfo_enabled = true,

    -- ElementData
    ed_log_unlisted = false,        -- registra (peso 0) la primera escritura de cada clave no protegida desde el cliente

    -- Economía
    eco_window_ms = 60000,
    eco_money_gain_limit = 50000,   -- dinero GTA ganado por ventana antes de avisar
    eco_currency_gain_limit = 50000,
    eco_item_gain_limit = 50,
    eco_single_alert = 100000,      -- una única transacción mayor que esto se registra

    -- Movimiento (metros / segundo)
    mv_grace_ms = 3000,
    mv_tolerance_m = 4,
    mv_foot_speed = 16,
    mv_foot_up_speed = 12,
    mv_jetpack_speed = 22,
    mv_vehicle_factor = 1.6,        -- multiplicador sobre maxVelocity del handling
    mv_vehicle_min_speed = 40,
    mv_plane_speed = 100,
    mv_heli_speed = 70,
    mv_max_packetloss = 10,         -- % de pérdida en el último segundo a partir del cual no se evalúa
    mv_strikes = 3,
    mv_window_ms = 10000,
    mv_setback = false,             -- devuelve al jugador a la última posición válida

    -- Combate
    cb_health_tolerance = 2,
    cb_armor_max = 100,
    cb_regen_threshold = 15,
    cb_regen_strikes = 2,
    cb_regen_window_ms = 30000,
    cb_fire_tolerance = 1.3,
    cb_fire_strikes = 3,
    cb_fire_window_ms = 10000,
    cb_ammo_min_shots = 10,
    cb_ammo_strikes = 2,
    cb_ammo_window_ms = 30000,
    cb_weapon_check = true,
    cb_godmode_enabled = true,
    cb_godmode_window_ms = 20000,
    cb_godmode_min_hits = 10,

    -- Vehículos
    vh_block_locked = true,         -- cancela la entrada a vehículos cerrados (no es una sanción)
    vh_locked_strikes = 3,
    vh_locked_window_ms = 30000,
    vh_repair_threshold = 150,

    -- Anticheat nativo
    ac_check_delay_ms = 90000,
    ac_reply_timeout_ms = 30000,

    -- Aim (requiere bullet_sync = 1)
    aim_enabled = true,
    aim_range_factor = 1.25,        -- multiplicador sobre weapon_range del arma
    aim_end_tolerance_m = 3,        -- distancia base entre el punto final del disparo y la víctima
    aim_angle_limit = 75,           -- grados entre la orientación del tirador y la dirección del disparo
    aim_coherence_strikes = 3,
    aim_coherence_window_ms = 30000,
    aim_min_shots = 100,            -- disparos mínimos por ventana estadística
    aim_min_player_hits = 25,       -- impactos a jugadores mínimos para evaluar headshots
    aim_headshot_ratio = 0.55,
    aim_accuracy_abs = 0.75,        -- precisión absoluta que siempre se registra
    aim_accuracy_sigma = 3,         -- desviaciones sobre la media del servidor
    aim_offangle_ratio = 0.25,      -- proporción de impactos con ángulo anómalo
    aim_long_range_m = 50,

    -- Mundo y proyectiles
    world_enabled = true,
    world_resync_property = true,   -- vuelve a aplicar el valor del servidor cuando un cliente lo cambia
    proj_max_per_second = 4,

    -- Cliente (binds, heartbeat e integridad de Lua). Peso bajo: el cliente puede ser manipulado.
    client_enabled = true,
    client_heartbeat_ms = 15000,
    client_heartbeat_misses = 3,    -- heartbeats perdidos seguidos antes de registrar
    client_start_timeout_ms = 120000,
    client_key_notify_cooldown_ms = 300000,
    client_key_context_ms = 60000,  -- una detección dentro de este margen tras una tecla de menú la incluye en el log
    client_check_unknown_origin = true,

    -- Conexiones (forense y bloqueo)
    conn_enabled = true,
    conn_log_file = "logs/conexiones.log",
    conn_log_max_kb = 5120,         -- al superarlo se renombra a .old al arrancar
    conn_crash_report_lines = 40,   -- líneas incluidas en el informe de cierre inesperado
    conn_block_custom_clients = true, -- rechaza clientes compilados por su cuenta (tipo de build 1)
    conn_block_bad_version = true,  -- rechaza cadenas de versión con formato no oficial
    conn_flood_max = 5,             -- conexiones por IP dentro de la ventana antes de bloquear
    conn_flood_window_ms = 60000,
    conn_flood_block_minutes = 15,
    geo_mode = "block",             -- "off" | "block" (geo_block_countries) | "allow" (solo geo_allow_countries)
    geo_db_file = "data/geoip.csv", -- CSV de DB-IP Country Lite o IP2Location LITE DB1 (IPv4)
    geo_message = "Este servidor no admite conexiones desde tu región.",

    -- Evidencias
    evidence_auto_screenshot = true,
    evidence_auto_score = 40,       -- puntuación a partir de la cual se toma captura automática
    evidence_cooldown_ms = 300000,
    evidence_width = 960,
    evidence_height = 540,
    evidence_quality = 60,
}

-- Peso (puntos) de cada código de detección.
GuardWeights = {
    event_rate_limit = 2,
    event_source_not_client = 20,
    event_source_invalid = 10,
    event_source_other_world = 10,
    event_source_too_far = 8,
    event_type = 12,
    event_nil = 8,
    event_not_integer = 10,
    event_below_min = 10,
    event_above_max = 10,
    event_too_long = 8,
    event_pattern = 8,
    event_too_many_items = 8,
    event_too_many_args = 5,
    event_unknown_type = 0,
    event_bad_source_mode = 0,
    invalid_event_missing = 3,
    invalid_event_not_remote = 25,
    event_flood = 15,

    elementdata_protected = 25,
    elementdata_other_player = 15,
    elementdata_unlisted = 0,

    gain_rate = 15,
    gain_spike = 3,

    speed = 12,
    fly = 12,

    health_over_max = 20,
    armor_over_max = 20,
    health_regen = 8,
    armor_regen = 8,
    fire_rate = 15,
    infinite_ammo = 12,
    weapon_not_granted = 20,
    no_damage = 10,

    locked_vehicle_enter = 5,
    vehicle_repair = 12,

    ac_no_reply = 4,
    ac_detected = 3,
    ac_d3d9 = 1,
    ac_modinfo = 0,
    ac_mod_blacklisted = 8,

    teleport_native = 10,

    aim_out_of_range = 15,
    aim_hit_mismatch = 10,
    aim_other_world = 20,
    aim_off_angle = 8,
    aim_headshot_ratio = 8,
    aim_accuracy = 8,
    aim_window = 0,

    world_property = 20,
    projectile_no_weapon = 15,
    projectile_flood = 15,

    client_menu_key = 1,
    client_debughook = 20,
    client_string_code = 8,
    client_unknown_origin = 12,
    client_loadstring = 2,
    client_handler_blocked = 20,
    client_hook_dead = 15,
    client_heartbeat_missing = 8,
    client_heartbeat_replay = 10,
    client_heartbeat_invalid = 10,
    client_resource_missing = 10,
}

-- Códigos que, por diseño, no pueden producirse con un cliente legítimo bien configurado.
-- Solo estos pueden provocar kick cuando enforcement = "kick".
GuardDeterministic = {
    invalid_event_not_remote = true,
    elementdata_protected = true,
}

GuardTables = {
    -- Reglas para eventos remotos de otros resources (observación + cancelEvent).
    -- El resource propietario debe comprobar wasEventCancelled() o, mejor, usar GuardEvent().
    event_rules = {
        -- ["banco:retirar"] = {
        --     resource = "gm_banco",
        --     rate = 1, burst = 3,
        --     source = "client",
        --     args = { { type = "number", min = 1, max = 1000000, int = true } },
        -- },
    },

    -- Claves de ElementData que solo el servidor puede escribir.
    protected_keys = {
        -- "money", "bank", "adminlevel", "faction", "job", "level", "account:id",
    },
    protected_prefixes = {
        "rpgtest:",     -- usado por rp_guard_tests; puede quitarse en producción
        -- "acc:", "char:",
    },
    -- Claves que tu GameMode escribe legítimamente desde el cliente (excluidas de ed_log_unlisted).
    client_allowed_keys = {
        -- "typing", "afk",
    },

    -- Límites de ganancia por ventana para buckets concretos (sobrescriben los genéricos).
    gain_limits = {
        -- ["cur:banco"] = 200000,
        -- ["item:materiales"] = 500,
    },

    -- Disparos por segundo máximos antes de tolerancia. Calibrar en el servidor de pruebas.
    max_shots_per_second = {
        [22] = 8, [23] = 5, [24] = 4, [25] = 2, [26] = 6, [27] = 5,
        [28] = 25, [29] = 14, [30] = 11, [31] = 11, [32] = 25,
        [33] = 2, [34] = 2, [38] = 40,
    },

    -- Armas que no se comprueban en weapon_not_granted.
    ignored_weapons = { [0] = true, [40] = true, [46] = true },

    -- Nombres de archivos modificados (onPlayerModInfo) que suman peso.
    mod_blacklist = {
        -- ["weapon.dat"] = true,
    },

    -- Propiedades especiales del mundo que un cliente no debe activar por su cuenta.
    -- (lista verificada en Shared/mods/deathmatch/logic/Enums.cpp de MTA 1.6)
    world_guarded_properties = {
        hovercars = true, aircars = true, extrabunny = true, extrajump = true,
        underworldwarp = true, extraairresistance = true,
    },

    -- Teclas típicas de menús de cheats (nombres de onClientKey). Pulsarlas no prueba nada:
    -- solo genera un aviso de bajo peso y se añade como contexto a otras detecciones.
    menu_keys = {
        "insert", "home", "delete", "end", "F3", "F4", "F5", "F6", "F7", "F9", "F10", "F11", "F12",
        "pgup", "pgdn", "num_0", "scroll", "pause",
    },

    -- Resources de cliente que usan loadstring/addDebugHook legítimamente (dgs, importadores, etc.).
    client_loadstring_whitelist = {
        -- "dgs",
    },
    client_debughook_whitelist = {
        -- "runcode",
    },

    -- Códigos ISO 3166-1 alfa-2. Con geo_mode = "block" se rechazan estos países.
    geo_block_countries = {
        "PL",                                                       -- Polonia
        "TR",                                                       -- Turquía
        "SA", "AE", "QA", "KW", "BH", "OM", "YE", "IQ", "IR", "JO", -- Península arábiga y Oriente Medio
        "IN", "PK", "BD", "LK", "NP",                               -- Asia del Sur
        "CN", "HK", "MO", "TW", "JP", "KR", "MN",                   -- Asia Oriental
        "VN", "TH", "ID", "MY", "PH", "SG", "KH", "LA", "MM",       -- Sudeste asiático
    },
    -- Con geo_mode = "allow" solo se admiten estos (por defecto: hispanohablantes, Brasil y EE. UU.).
    geo_allow_countries = {
        "ES", "MX", "AR", "CO", "CL", "PE", "VE", "EC", "BO", "PY", "UY",
        "GT", "HN", "SV", "NI", "CR", "PA", "CU", "DO", "PR", "BR", "US",
    },

    -- Funciones de cliente vigiladas por el hook de integridad.
    client_watched_functions = {
        "triggerServerEvent", "triggerLatentServerEvent", "setElementData",
        "loadstring", "load", "addDebugHook", "removeDebugHook",
        "setWorldSpecialPropertyEnabled", "createProjectile",
    },
}

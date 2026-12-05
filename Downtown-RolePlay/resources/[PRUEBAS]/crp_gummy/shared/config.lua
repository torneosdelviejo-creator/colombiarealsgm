GummyConfig = {
    COOLING_BATCH_SIZE = 12,
    COOLING_MAX_UNITS = 36,
    MOLDS_PER_PACA = 3,
    MAX_MOLDS = 4,
    BAG_MAX_UNITS = 6,
    GRIND_MS = 4200,
    MIX_MS = 4500,
    SEAL_MS = 2600,
    FILL_MS = 900,
    FRIDGE_MOLD_MS = 10000,
    MAX_WORKERS = 3,

    ITEM_PACA = 185,
    ITEM_SABORIZANTE = 186,
    ITEM_GELATINA = 187,
    ITEM_PACK_DON_GUMMY = 183,
    ITEM_GOMITA_DON_GUMMY = 184,
    ITEM_BOLSA_VACIA = 188,

    TABLE_MODEL = 3383,
    -- Mesas válidas: element data crp_gummy:table, ID gummy_* o zona en TABLE_ZONES.
    TABLE_ZONES = {
        { x = -2525.013671875, y = -689.19775390625, z = 138.32885742188, interior = 0, dimension = 0, radius = 2.0 },
        { x = -2531.1379394531, y = -689.24102783203, z = 138.3203125, interior = 0, dimension = 0, radius = 2.0 },
        { x = -2518.9016113281, y = -689.28546142578, z = 138.34336853027, interior = 0, dimension = 0, radius = 2.0 },
    },
    -- Mesas reservadas por otros recursos (ej. crp_fabricV2).
    TABLE_EXCLUSIONS = {
        { interior = 17, dimension = 1837 },
    },
    FACTION_ID = 36,
    FACTION_MIN_LEADER = 1,
    TABLE_MAX_DISTANCE = 4.0,
    TARGET_PROFILE = "mesa_gummy",
    TARGET_OPTION = "procesar_gomitas",

    ANIM_IDLE_BLOCK = "INT_SHOP",
    ANIM_IDLE_NAME = "shop_loop",
    ANIM_ACTIVE_BLOCK = "INT_HOUSE",
    ANIM_ACTIVE_NAME = "wash_up",

    CAMERA_FORWARD_OFFSET = 0.18,
    CAMERA_SIDE_OFFSET = 0.22,
    CAMERA_HEIGHT_OFFSET = 1.08,
    CAMERA_LOOK_EDGE_OFFSET = 0.72,
    CAMERA_LOOK_Z_OFFSET = 0.48,
}

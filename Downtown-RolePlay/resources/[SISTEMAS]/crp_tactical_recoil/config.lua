--[[
    crp_tactical_recoil — Configuración compartida
]]

TAC_RECOIL = {}

-- ─── Modo de operación ────────────────────────────────────────────────────────
-- "gameplay" = apuntado GTA normal (Mouse2) + recoil
-- "bones"    = experimental por huesos (puede romper pose / conflictos)
TAC_RECOIL.MODE = "gameplay"

TAC_RECOIL.USE_NATIVE_AIM          = true   -- Mouse2 = aim_weapon nativo (no tocar)
TAC_RECOIL.ENABLE_BONE_AIM         = false
TAC_RECOIL.ENABLE_CAMERA_SWAY      = true   -- temblor de pantalla al disparar (no toca WASD)
TAC_RECOIL.ENABLE_CAMERA_KICK      = false  -- DESACTIVADO: setPedAnalogControlState bloquea moverse al disparar
TAC_RECOIL.CAM_KICK_ONLY_WHILE_FIRING = true
-- Desactivado: UZI (28) y Tec-9 (32) comparten stat 75; al alternar armas quedaba "encasquillada".
TAC_RECOIL.ENABLE_WEAPON_SPREAD    = false
TAC_RECOIL.SYNC_AIM_WITH_RECOIL    = false  -- legacy; usar ENABLE_CAMERA_KICK
TAC_RECOIL.ENABLE_CUSTOM_CROSSHAIR = false  -- desactivado: la mira la maneja crp_miras
TAC_RECOIL.CROSSHAIR_PIXEL_SCALE   = 165
TAC_RECOIL.CROSSHAIR_MAX_OFFSET_PX = 70
TAC_RECOIL.CROSSHAIR_SIZE_PX       = 2
TAC_RECOIL.CROSSHAIR_SMOOTH_SPEED  = 18
TAC_RECOIL.CROSSHAIR_MAX_PX_PER_SEC = 520
TAC_RECOIL.CROSSHAIR_HORIZONTAL_ONLY = true
TAC_RECOIL.CUSTOM_CROSSHAIR_FOLLOWS_RECOIL = false
TAC_RECOIL.CAM_KICK_HORIZONTAL_ONLY = false        -- permitir brinco vertical de cámara
TAC_RECOIL.CROSSHAIR_STYLE          = "plus"       -- "plus" (cruz) | "dot"
TAC_RECOIL.CROSSHAIR_PLUS_SIZE_PX   = 10           -- largo de cada brazo de la cruz
TAC_RECOIL.CROSSHAIR_PLUS_GAP_PX    = 3            -- separación al centro
TAC_RECOIL.CROSSHAIR_THICKNESS_PX   = 2            -- grosor

-- AK-47 (30): patrón lateral alternado (sin círculo)
TAC_RECOIL.AK30_ALTERNATE_STRAFE_PATTERN = true
TAC_RECOIL.AK30_PATTERN_SIDE = 1.0   -- magnitud (1.0 = base)
TAC_RECOIL.AK30_DISABLE_UP_KICK = false
TAC_RECOIL.RECOIL_REQUIRES_AIM     = false  -- recoil también sin ADS
TAC_RECOIL.RECOIL_ALWAYS_ON        = false  -- recoil solo al apuntar/disparar o con kick activo
TAC_RECOIL.DRUNK_ONLY_WHILE_FIRING = true   -- cámara estable al apuntar (mira visible)

-- Intensidad global (1.0 = valores de tabla por arma)
TAC_RECOIL.RECOIL_MULTIPLIER       = 1.15
TAC_RECOIL.CAM_SWAY_DRUNK_SCALE    = 28
TAC_RECOIL.CAM_CONTROL_PUSH_SCALE  = 0.048
TAC_RECOIL.CAM_KICK_MULT           = 1.35
TAC_RECOIL.SPREAD_ACCURACY_SCALE   = 0.004
TAC_RECOIL.SPREAD_MAX_PENALTY      = 0.14
TAC_RECOIL.SPREAD_MIN_ACCURACY     = 0.82
TAC_RECOIL.SPREAD_BUILD_RATE       = 0.062
TAC_RECOIL.SPREAD_MAX_LEVEL        = 14
TAC_RECOIL.SPREAD_HIP_FIRE_MULT    = 0.55
TAC_RECOIL.SPREAD_STAT_SCALE       = 16
TAC_RECOIL.SPREAD_STAT_MAX_LOSS    = 200
TAC_RECOIL.SPREAD_STAT_MIN         = 80
TAC_RECOIL.SPREAD_STAT_BASE_LOSS   = 12   -- dispersión mínima desde el primer disparo
TAC_RECOIL.BREATH_SWAY_AMP         = 0.45

TAC_RECOIL.WEAPON_STAT = {
    [22] = 69, [23] = 70, [24] = 71,
    [25] = 72, [26] = 73, [27] = 74,
    [28] = 75, [29] = 76, [32] = 75,
    [30] = 77, [31] = 77,
    [33] = 79, [34] = 79,
    [35] = 80, [36] = 80, [38] = 76,
}

TAC_RECOIL.AIM_SMOOTH_LOCAL       = 9
TAC_RECOIL.AIM_SMOOTH_REMOTE      = 7
TAC_RECOIL.MAX_AIM_DEG_PER_SEC    = 420
TAC_RECOIL.SNAP_AIM_THRESHOLD     = 70
TAC_RECOIL.AIM_RAY_DISTANCE       = 55
TAC_RECOIL.SYNC_MS                = 120
TAC_RECOIL.RECOIL_SYNC_MS         = 350

TAC_RECOIL.SIDE_AIM_LEFT          = -95
TAC_RECOIL.SIDE_AIM_RIGHT         = 95
TAC_RECOIL.VERTICAL_AIM_DOWN      = -75
TAC_RECOIL.VERTICAL_AIM_UP        = 82

TAC_RECOIL.MAX_BONE_ROLL          = 35
TAC_RECOIL.MAX_BONE_PITCH         = 30

TAC_RECOIL.BREATH_FREQ            = 0.85
TAC_RECOIL.BREATH_AMP             = 0.12
TAC_RECOIL.IDLE_FREQ              = 0.28
TAC_RECOIL.IDLE_AMP               = 0.05
TAC_RECOIL.JITTER_AMP             = 0.04
TAC_RECOIL.CAM_SHAKE_SCALE        = 0.008
TAC_RECOIL.SPREAD_VISUAL_SCALE    = 1.0

TAC_RECOIL.DATA_AIMING            = "tacrecoil:aiming"
TAC_RECOIL.DATA_YAW               = "tacrecoil:yaw"
TAC_RECOIL.DATA_PITCH             = "tacrecoil:pitch"
TAC_RECOIL.DATA_RECOIL_X          = "tacrecoil:rx"
TAC_RECOIL.DATA_RECOIL_Y          = "tacrecoil:ry"
TAC_RECOIL.DATA_SHOOTING          = "tacrecoil:shooting"
TAC_RECOIL.DATA_ENABLED           = "tacrecoil:enabled"

TAC_RECOIL.MELEE_WEAPONS = {
    [0]=true,[1]=true,[2]=true,[3]=true,[4]=true,[5]=true,[6]=true,[7]=true,
    [8]=true,[9]=true,[10]=true,[11]=true,[12]=true,[13]=true,[14]=true,[15]=true,
    [40]=true,[41]=true,[42]=true,[43]=true,[44]=true,[45]=true,[46]=true,
}

TAC_RECOIL.BASE_POSE = {
    [22] = { 5, -25, -8 },
    [23] = { 0, -18, 5 },
    [24] = { 25, 0, -5 },
}

TAC_RECOIL.DEFAULT_WEAPON = {
    name       = "Generic",
    recoilSide = 1.8,
    recoilUp   = 2.4,
    bodyShake  = 1.0,
    recovery   = 0.86,
    auto       = false,
    sprayTight = 0.55,
    aimMult    = 1.0,
}

TAC_RECOIL.WEAPON_CONFIG = {
    [22] = { name = "Colt45",        recoilSide = 1.0, recoilUp = 1.6, bodyShake = 0.5, recovery = 0.90, auto = false, sprayTight = 0.70, aimMult = 1.05 },
    [23] = { name = "Silenced",      recoilSide = 0.8, recoilUp = 1.3, bodyShake = 0.4, recovery = 0.92, auto = false, sprayTight = 0.75, aimMult = 1.05 },
    [24] = { name = "Desert Eagle",  recoilSide = 2.0, recoilUp = 3.8, bodyShake = 1.5, recovery = 0.82, auto = false, sprayTight = 0.50, aimMult = 1.15 },

    [25] = { name = "Shotgun",         recoilSide = 2.4, recoilUp = 5.5, bodyShake = 2.6, recovery = 0.78, auto = false, sprayTight = 0.35, aimMult = 1.2 },
    [26] = { name = "Sawnoff",         recoilSide = 3.0, recoilUp = 6.8, bodyShake = 3.2, recovery = 0.72, auto = false, sprayTight = 0.30, aimMult = 1.25 },
    [27] = { name = "Combat Shotgun",  recoilSide = 2.0, recoilUp = 4.6, bodyShake = 2.1, recovery = 0.80, auto = true,  sprayTight = 0.40, aimMult = 1.15 },

    [28] = { name = "UZI",   recoilSide = 2.3, recoilUp = 2.0, bodyShake = 1.0, recovery = 0.84, auto = true, sprayTight = 0.62, aimMult = 1.15 },
    [29] = { name = "MP5",   recoilSide = 2.1, recoilUp = 2.4, bodyShake = 1.0, recovery = 0.86, auto = true, sprayTight = 0.68, aimMult = 1.2 },
    [32] = { name = "TEC9",  recoilSide = 2.6, recoilUp = 2.2, bodyShake = 1.1, recovery = 0.82, auto = true, sprayTight = 0.58, aimMult = 1.2 },

    [30] = { name = "AK47", recoilSide = 2.1, recoilUp = 3.1, bodyShake = 1.4, recovery = 0.84, auto = true, sprayTight = 0.55, aimMult = 1.1 },
    [31] = { name = "M4",   recoilSide = 2.2, recoilUp = 3.0, bodyShake = 1.4, recovery = 0.84, auto = true, sprayTight = 0.55, aimMult = 1.15 },

    [33] = { name = "Country Rifle", recoilSide = 1.5, recoilUp = 6.0, bodyShake = 2.3, recovery = 0.76, auto = false, sprayTight = 0.25, aimMult = 1.1 },
    [34] = { name = "Sniper Rifle",  recoilSide = 2.2, recoilUp = 8.5, bodyShake = 3.6, recovery = 0.70, auto = false, sprayTight = 0.20, aimMult = 1.15 },

    [35] = { name = "Rocket Launcher", recoilSide = 3.2, recoilUp = 10.0, bodyShake = 4.6, recovery = 0.65, auto = false, sprayTight = 0.15, aimMult = 1.3 },
    [36] = { name = "Heat Seeker",     recoilSide = 3.0, recoilUp = 9.2,  bodyShake = 4.3, recovery = 0.66, auto = false, sprayTight = 0.15, aimMult = 1.3 },
    [38] = { name = "Minigun",         recoilSide = 3.5, recoilUp = 1.8,  bodyShake = 4.8, recovery = 0.92, auto = true,  sprayTight = 0.72, aimMult = 0.9 },
}

TAC_RECOIL.SPRAY_PATTERNS = {
    [22] = {{0,1},{0.1,1.05},{-0.08,1.1},{0.12,1.15}},
    [23] = {{0,0.9},{0.08,0.95},{-0.06,1},{0.1,1.05}},
    [24] = {{0,1.2},{0.05,1.3},{-0.05,1.4},{0.08,1.5}},
    [25] = {{0,1.3},{0.1,1.4},{-0.1,1.5}},
    [26] = {{0,1.5},{0.15,1.6},{-0.15,1.7}},
    [27] = {{0,1.1},{0.2,1.15},{-0.18,1.2},{0.22,1.25}},
    [28] = {{0,0.85},{0.22,0.9},{-0.28,0.95},{0.32,1},{-0.34,1.05},{0.36,1.1}},
    [29] = {{0,0.9},{0.12,0.95},{-0.1,1},{0.14,1.05},{-0.16,1.1},{0.18,1.15},{-0.2,1.2}},
    [30] = {{0,1},{0.15,1.05},{-0.12,1.1},{0.22,1.15},{-0.28,1.2},{0.35,1.25},{-0.4,1.3},{0.45,1.35}},
    [31] = {{0,0.95},{0.1,1},{-0.08,1.05},{0.12,1.1},{-0.14,1.15},{0.16,1.2},{-0.18,1.25},{0.2,1.3}},
    [32] = {{0,0.9},{0.28,0.95},{-0.32,1},{0.36,1.05},{-0.38,1.1}},
    [33] = {{0,1.1},{0.04,1.2},{-0.04,1.3}},
    [34] = {{0,1.4},{0.03,1.5},{-0.03,1.6}},
    [38] = {{0,0.6},{0.35,0.65},{-0.38,0.7},{0.4,0.75},{-0.42,0.8}},
}

function TAC_RECOIL.getWeaponConfig(weaponId)
    weaponId = tonumber(weaponId) or 0
    return TAC_RECOIL.WEAPON_CONFIG[weaponId] or TAC_RECOIL.DEFAULT_WEAPON
end

function TAC_RECOIL.resolveWeaponId(player, firedWeapon)
    firedWeapon = tonumber(firedWeapon)
    if firedWeapon and TAC_RECOIL.WEAPON_CONFIG[firedWeapon] then
        return firedWeapon
    end
    if not isElement(player) or getElementType(player) ~= "player" then
        return firedWeapon or 0
    end
    local current = getPedWeapon(player)
    if TAC_RECOIL.WEAPON_CONFIG[current] then
        return current
    end
    if TAC_RECOIL.isFirearm(current) then
        return current
    end
    return firedWeapon or current or 0
end

function TAC_RECOIL.isFirearm(weaponId)
    weaponId = tonumber(weaponId) or 0
    if weaponId < 22 or weaponId > 38 then
        return false
    end
    return not TAC_RECOIL.MELEE_WEAPONS[weaponId]
end

function TAC_RECOIL.isGameplayMode()
    return TAC_RECOIL.MODE ~= "bones" and not TAC_RECOIL.ENABLE_BONE_AIM
end

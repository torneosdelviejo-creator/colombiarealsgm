--[[
    crp_misc_v2  —  Colombia Reals
    Un solo resource, organizado como crp_misc (settings + modules/).

    Carpeta a copiar:
      c:\Users\josed\Downloads\90e28c4e-09df-4608-b6e9-2ba10089d042\crp_rendimiento

    Subirla a resources/ como "crp_misc_v2".
    Independientes (copiar aparte): crp_inventory, ak_skins y policia.
    Parar los resources viejos: crp_conquistas y pd_drone.
]]

MiscV2 = {
    author = "Colombia Reals",
    version = "2.0.3",
}

----------------------------------------------------------------
-- Rutas de módulos (siempre bajo modules/, como crp_misc)
----------------------------------------------------------------
ConqRoot    = "modules/conquistas/"
TabRoot     = "modules/tab/"
PbRoot      = "modules/paintball/"
NeonRoot    = "modules/neon/"
ExoticRoot  = "modules/exotic/"
RoboRoot    = "modules/robo_tiendas/"
ArenaRoot   = "modules/arena/"
EspaldaRoot = "modules/armas-espalda/"
HeliRoot    = "modules/helip-vision/"
PdDroneRoot = "modules/pd_drone/"

function PdDroneFile(path)
    local root = PdDroneRoot or "modules/pd_drone/"
    if type(path) ~= "string" or path == "" then
        return path
    end
    if path:sub(1, #root) == root then
        return path
    end
    return root .. path
end

----------------------------------------------------------------
-- TAB / scoreboard
----------------------------------------------------------------
MiscV2.tab = {
    -- El render SOLO corre con el tab abierto (cero IPB en idle).
    slide_open_ms = 170,
    slide_close_ms = 150,
}

----------------------------------------------------------------
-- CONQUISTAS  (comando + timer, SIN graffiti)
----------------------------------------------------------------
MiscV2.conquistas = {
    command = "conquistarzona",
    time_to_capture = 185,
    members_to_capture = 3,
    announce_start = true,
    announce_capture = true,
    budget_on_capture = 16000000,
}

----------------------------------------------------------------
-- PAINTBALL
----------------------------------------------------------------
MiscV2.paintball = {
    weapon_slots = { 2, 5 }, -- 2 = silenced, 5 = AK
}

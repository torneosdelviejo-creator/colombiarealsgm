--[[ Config montarse / piggyback (panel-interactivo)
     Mismo sistema que gorras/mochilas de crp_accesorios:
     objeto mount + exports.crp_attach al bone → el ped sigue la animación. ]]

MontarmeConfig = {
    maxDistance = 3.5,
    -- bone 3 = spine / backpack (igual que mochilas en crp_accesorios)
    -- Pega aquí el bloque que copia /montarpos (botón Copiar config).
    attach = {
        bone = 3,
        x = 0.06,
        y = -0.16,
        z = 0.01,
        rx = 12.0,
        ry = -2.5,
        rz = 19.0,
    },
    -- Pose fija del que va montado (export /boneanim)
    boneAnim = {
        left = {
            [31] = { 297, 145.5, 276 },
            [32] = { 102.5, 0, 65 },
            [33] = { 0, 259, -4.5 },
            [34] = { -115.8, -0.9, 6 },
            [35] = { 0, 22, 0 },
            [36] = { 0, 46.6, 0 },
        },
        right = {
            [21] = { 63, 145.5, 88.5 },
            [22] = { 271.5, 0, -63.6 },
            [23] = { 1.2, 260.5, 3 },
            [24] = { 115.9, -8.7, -5.6 },
            [25] = { 0, 20.4, 0 },
            [26] = { 0, 47, 0 },
        },
        torso = {
            [4] = { 0, 22, 0 },
            [5] = { 11, 0, 33 },
        },
        left_leg = {
            [51] = { -208, -271.5, 29.5 },
            [52] = { -1.5, -93, 76.5 },
            [53] = { -19, -9, 1.5 },
            [54] = { 0, 90, 0 },
        },
        right_leg = {
            [41] = { 181.5, 93, -22 },
            [42] = { -4.5, -51.5, -69.5 },
            [43] = { -0.6, 9.4, 0.8 },
            [44] = { 0, 90, 0 },
        },
    },
}

--- Lee attach normalizado (misma fuente para server + client + editor).
function MontarmeConfig.getAttach()
    local a = MontarmeConfig.attach or {}
    return {
        bone = tonumber(a.bone) or 3,
        x = tonumber(a.x) or 0,
        y = tonumber(a.y) or 0,
        z = tonumber(a.z) or 0,
        rx = tonumber(a.rx) or 0,
        ry = tonumber(a.ry) or 0,
        rz = tonumber(a.rz) or 0,
    }
end

function MontarmeConfig.getFlatBones()
    local flat = {}
    for _, group in pairs(MontarmeConfig.boneAnim or {}) do
        if type(group) == "table" then
            for boneId, rot in pairs(group) do
                if type(rot) == "table" then
                    flat[boneId] = {
                        tonumber(rot[1]) or 0,
                        tonumber(rot[2]) or 0,
                        tonumber(rot[3]) or 0,
                    }
                end
            end
        end
    end
    return flat
end

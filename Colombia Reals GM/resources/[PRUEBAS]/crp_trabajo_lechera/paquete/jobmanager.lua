-- Entrada para crp_jobmanager/cfg.lua (tabla cfg.jobs).
-- El NPC real lo crea crp_trabajo_lechera (externalNpc = true). Skin 73 de GTA.

MilkJobManagerEntry = {
    emprego = 'Lechero',
    maxMembers = 1,
    position = {-1061.3524169922, -1205.5452880859, 129.75645446777, 273},
    model = 73,
    element = 'Lechero',
    img = 'src/assets/jobs.png',
    vpn = false,
    externalNpc = true,
    solo = true,
}

-- Texto de crp_jobmanager/src/client/main.lua, tabla jobDescriptions:
-- ['Lechero'] = 'Trabaja en la actividad lechera. Realiza este trabajo de forma individual.',

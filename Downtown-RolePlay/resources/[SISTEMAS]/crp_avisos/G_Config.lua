--[[ crp_avisos — config unificada (médico + mecánico) ]]

AvisosServices = {
    medico = {
        id = "medico",
        FactionID = 2,
        Brand = "Medical",
        StaffLabel = "médico",
        CmdAviso = "avisarmd",
        CmdPanel = "llamadosmd",
        CmdRefresh = "rsolicitudesmd",
        DefaultMessage = "Solicitud de asistencia medica",
        RequireDowned = true,
        CooldownLLamado = 7,      -- min expiración sin aceptar
        CooldownComandoSeg = 60,  -- seg entre pedidos
        MaxHistorial = 30,
        HistoryFile = "data/historial_medico.json",
        Visibility = "assignee_only", -- tomados solo los ve quien los tomó
        AllowDelete = true,
        ResolveInteriors = true,
        UseNotify = true,
        AlertSound = true,
        BlipIconPaciente = 68,
        DistanciaFinalizacion = 12,
        NotifyTitle = "Central SURA",
        NotifyTitlePatient = "Emergencias SURA",
        NotifyAnchor = "left-center",
        NotifyDurationMs = 4000,
        AlertSoundPath = "Assets/sound/avisos_sura.mp3",
        AlertSoundDurationMs = 4500,
        AlertSoundVolume = 0.85,
        AccentColor = {0, 150, 255, 255},
        RutaMarkerColor = {0, 255, 120, 150},
        AssigneeKey = "medico",
        AssigneeNameKey = "medicoName",
        DutyData = "dutyS",
    },
    mecanico = {
        id = "mecanico",
        FactionID = 3,
        Brand = "Mechanic",
        StaffLabel = "mecánico",
        CmdAviso = "avisarmeca",
        CmdPanel = "llamadosmeca",
        CmdRefresh = "rsolicitudes",
        DefaultMessage = "Solicitud de servicio",
        RequireDowned = false,
        CooldownLLamado = 3,
        CooldownComandoSeg = 60,
        MaxHistorial = 30,
        HistoryFile = "data/historial_mecan.json",
        Visibility = "all",
        AllowDelete = false,
        ResolveInteriors = false,
        UseNotify = true,
        AlertSound = false,
        BlipIconPaciente = 32,
        DistanciaFinalizacion = 12,
        NotifyTitle = "Central Mechanic",
        NotifyTitlePatient = "Asistencia vial",
        NotifyAnchor = "left-center",
        NotifyDurationMs = 4000,
        AlertSoundPath = nil,
        AccentColor = {0, 150, 255, 255},
        RutaMarkerColor = {0, 255, 120, 150},
        AssigneeKey = "meca",
        AssigneeNameKey = "mecaName",
        DutyData = "dutym",
    },
}

-- Compat legado (cliente / UI)
ConfigMeca = AvisosServices.medico
ConfigMeca.FontPath = "Assets/Fonts/FontSamu.ttf"
ConfigMeca.UIPadding = 20
ConfigMeca.Style = {
    WindowBG = {25, 25, 25, 240},
    SidebarBG = {20, 20, 20, 255},
    Border = {50, 50, 50, 255},
    Header = {200, 200, 200, 255},
    Text = {255, 255, 255, 255},
    RowBG = {35, 35, 35, 180},
}

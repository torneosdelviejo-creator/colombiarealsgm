---[[

    -- Script original: Pedrooooo#1554 (traducción al español)

--]]

-- UI del panel: paleta Reals / crp_hud_pro (#FF1E1E + carbón)
animationUiTheme = {
    accent = { 255, 30, 30 },
    accentBright = { 255, 90, 90 },
    accentCyan = { 255, 70, 70 },
    accentCyanSoft = { 255, 170, 170 },
    accentCyanDim = { 200, 40, 40 },
    lavender = { 210, 210, 220 },
    textMain = { 255, 255, 255 },
    textMuted = { 190, 190, 200 },
    panelTint = { 255, 255, 255 },
    panelBar = { 20, 20, 24 },
    popupBg = { 14, 14, 16 },
    closeBtn = { 255, 70, 70 },
    rowHover = { 48, 24, 28 },
    scrollbarTrack = { 36, 36, 42 },
}

function animationUiToColor(name, alpha)
    if type(tocolor) ~= "function" then
        return 0xFFFFFFFF
    end
    local c = animationUiTheme[name]
    if not c then
        return tocolor(255, 255, 255, alpha or 255)
    end
    return tocolor(c[1], c[2], c[3], alpha or 255)
end

config = {

    --key = ''; -- Tecla opcional (misma lógica que key2)
    key2 = "."; -- Pulsación corta = favoritos (círculo). Mantener = panel completo.
    keyHoldMs = 700; -- ms manteniendo la tecla para abrir el panel completo

    notify = function(player, text, notifyType)
        local msg = tostring(text or "")
        notifyType = tostring(notifyType or "info"):lower()
        if notifyType == "" then
            notifyType = "info"
        end

        local res = getResourceFromName("crp_notify")
        if res and getResourceState(res) == "running" then
            local exp = exports.crp_notify
            local title = "Animaciones"
            local ok, err = pcall(function()
                if notifyType == "success" and exp.AddSuccess then
                    exp:AddSuccess(player, title, msg)
                elseif notifyType == "error" and exp.AddError then
                    exp:AddError(player, title, msg)
                elseif notifyType == "warning" and exp.AddWarning then
                    exp:AddWarning(player, title, msg)
                elseif exp.AddInfo then
                    exp:AddInfo(player, title, msg)
                elseif exp.AddDefault then
                    exp:AddDefault(player, notifyType, title, msg)
                else
                    error("sin export compatible")
                end
            end)
            if ok then
                return
            end
        end

        local legacy = getResourceFromName("goiaba_infobox")

        if legacy and getResourceState(legacy) == "running" then
            local ok = pcall(function()
                exports["goiaba_infobox"]:addBox(player, msg, notifyType)
            end)
            if ok then
                return
            end
        end

        if isElement(player) then
            outputChatBox(msg, player, 255, 255, 255)
        end
    end;

    -- Colisión con paredes durante animaciones (LDcAnimPhysics.lua).
    -- cameraFollow=false: no fuerza setCameraMatrix (deja mover la cámara con el mouse).
    animPhysics = {
        collisionGuard = true,
        freezePosition = true,
        maxDrift = 0.08, -- un poco más holgado: menos correcciones/CPU
        disableMoveControls = true,
        cameraFollow = false,
        cameraDistance = 5.0,
        cameraHeight = 1.35,
        cameraLookOffsetZ = 0.55,
    };

    -- Bailes en pareja: al invitar con el icono, cada jugador recibe su rol (M/F).
    -- Invitar con "Salsa Masculino" -> tú M, pareja F. Con "Salsa Femenino" -> tú F, pareja M.
    CoupleDances = {
        salsa02 = {
            name = "Salsa en pareja",
            distance = 1.05,
            loopDuration = 2.0,
            maleCmd = "salsa",
            femaleCmd = "salsaf",
            maleAnim = {"bailesSALSAcouple", "baileSALSA_02M", -1, true, false, false},
            femaleAnim = {"bailesSALSAcouple", "baileSALSA_02F", -1, true, false, false},
        },
    },
    CoupleDancesByCmd = {},

    -- Formato recomendado para agregar una animación IFP:
    -- {"Nombre visible", "clave_unica", {"nombreIfp", "animInterna", -1, true, false, false}, 'IFP'}
    -- Ejemplo:
    -- {"View Pistol", "view_pistol", {"guitarra", "Pistol_Idle", -1, true, false, false}, 'IFP'}
    --
    -- Importante:
    -- 1) El archivo .ifp debe existir en assets/ifp/
    -- 2) Debe declararse en meta.xml con <file src="assets/ifp/nombreIfp.ifp" />
    -- 3) "animInterna" debe ser EXACTAMENTE el nombre interno dentro del .ifp
    Animations = {

        ["Estilo de marcha"] = {
            {"Predeterminado", "ws1aegag", 0},
            {"Predeterminado 2", "wseagaegaegf2", 56},
            {"Borracho", "weafgaegas3", 126},
			{"Gordo", "ws4abaeebvaeg", 55},
			{"Gordo 2", "wfwFwws5", 124},
			{"Caminar barrio", "wgeageagaes6", 121},
			{"Anciano", "wsbfbsvfea7", 120},
			{"Anciano 2", "wefeaegeags8", 123},
			{"Caminar táctico", "wsrgaegaegeag9", 128},
			{"Femenino", "wgaegaefgeas10", 129},
			{"Femenino 2", "wsggadv11", 131},
			{"Femenino 3", "wsdfsdvs12", 132},
			{"Femenino 4", "wsgvsdvss13", 136}
        },

        ["Interacciones"] = {
            {"Cruzar brazos", "cruzar", {"Acciones", "Brazos cruzados", 500, false, false, true}, 'Custom'},
            {"Rendido 1", "cieagaegn2", {"Acciones", "Rendido 2", 500, false, false, true}, 'Custom'},
            {"Rendido 2", "ciagadgdn3", {"Acciones", "Rendido 3", 500, false, false, true}, 'Custom'},
            {"Rendido 3", "igvevavn", {"Acciones", "Rendido", 500, false, false, true}, 'Custom'},
            {"Rendido 4", "igvevavn1", {"guitarra", "rendido", -1, true, false, false}, 'IFP'},
            {"Saludar", "inageag2", {"GANGS", "hndshkaa", -1, true, false, false}, 'Padrao'},
            {"Saludar 2", "iaegagn3", {"GANGS", "hndshkba", -1, true, false, false}, 'Padrao'},
            {"Conversando", "indsadva4", {"GANGS", "prtial_gngtlkA", -1, true, false, false}, 'Padrao'},
            {"Conversando 2", "inaeabeb5", {"GANGS", "prtial_gngtlkB", -1, true, false, false}, 'Padrao'},
            {"Empujar", "ineagaeg6", {"GANGS", "shake_cara", -1, true, false, false}, 'Padrao'},
            {"Flexiones", "ieagaegn7", {"flexao", "flexao", -1, true, false, false}, 'IFP'},
            {"Abdominales", "inaegaega8", {"abdominal", "abdominal", -1, true, false, false}, 'IFP'},
            {"Saltos abiertos", "inaegaega9", {"NewAnims22", "Polichinelo", -1, true, false, false}, 'IFP'},
            {"Saludo militar", "ingavva9", {"continencia", "continencia", -1, true, false, false}, 'IFP'},
            {"Revisar pistola", "ingavva10", {"guitarra", "Pistol_Idle", -1, true, false, false}, 'IFP'},
            {"Pulgar arriba", "ingavva11", {"NewAnims22", "joinha", -1, true, false, false}, 'IFP'},
            {"Aplausos", "ingavva12", {"NewAnims22", "palmas", -1, true, false, false}, 'IFP'},
            {"Aplausos rápidos", "ingavva13", {"NewAnims22", "palmas2", -1, true, false, false}, 'IFP'},
            {"Acomodarse", "ingavva14", {"guitarra", "baile 35", -1, true, false, false}, 'IFP'},
            {"Reparar vehículo", "mc", {"custom", "Reparar", -1, true, false, false}, 'IFP'},
            {"Limpiar", "clean", {"custom", "Limpiar", -1, true, false, false}, 'IFP'},
            {"Revisar", "revistando", {"revisando", "revistando", -1, true, false, false}, 'IFP'},




            
 


        
                        {"Flexiones potentes", "ncrp_flex", {"ncrp_animations", "ncrp_flexao", -1, true, false, false}, 'IFP'},
                        {"Abdominales potentes", "ncrp_abd", {"ncrp_animations", "ncrp_abdominal", -1, true, false, false}, 'IFP'},
                        {"Saludo militar firme", "ncrp_cont", {"ncrp_animations", "ncrp_continencia", -1, true, false, false}, 'IFP'},
                        {"Manos en la nuca", "ncrp_rend", {"ncrp_animations", "ncrp_render", -1, true, false, false, upper = true}, 'IFP'},
                        {"De rodillas", "ncrp_ajoe", {"ncrp_animations", "ncrp_ajoelhar", -1, true, false, false}, 'IFP'},
                        {"Brazos cruzados firme", "ncrp_cruz", {"ncrp_animations", "ncrp_cruzar", -1, true, false, false}, 'IFP'},
                        {"Tomar nota", "ncrp_anot", {"ncrp_animations", "ncrp_anotar", -1, true, false, false}, 'IFP'},
                        {"Pose firme", "ncrp_post", {"ncrp_animations", "ncrp_postura", -1, true, false, false}, 'IFP'},
                        {"Pose firme 2", "ncrp_post2", {"ncrp_animations", "ncrp_postura2", -1, true, false, false}, 'IFP'},
                        {"Revisar zona", "ncrp_insp", {"ncrp_animations", "ncrp_inspec", -1, true, false, false}, 'IFP'},
                        {"Cargar bulto", "ncrp_carr", {"ncrp_animations", "ncrp_carrying", -1, true, false, false}, 'IFP'},
                        {"Saltos en el sitio", "d2026_poli", {"2026", "polichinelo", -1, true, false, false}, 'IFP'},
        },

        ["Social"] = {
            {"Triste", "sccdageafg", {"Interacciones", "Triste", 500, false, false, true}, 'Custom'},
            {"Pensando", "sceagaegc2", {"Interacciones", "Pensativo 2", 500, false, false, true}, 'Custom'},
            {"Fumando", "saegaec2", {"SMOKING", "M_smkstnd_loop", -1, true, false, false}, 'Padrao'},
            {"Fumando 2", "sgaegc3", {"LOWRIDER", "M_smkstnd_loop", -1, true, false, false}, 'Padrao'},
            {"Fumando 3", "saegadc4", {"GANGS", "smkcig_prtl", -1, true, false, false}, 'Padrao'},
            {"Fumando 4", "saegadc5", {"NewAnims22", "DANCE_09", -1, true, false, false}, 'IFP'},
            {"Esperando", "sgeagc5", {"COP_AMBIENT", "Coplook_loop", -1, true, false, false}, 'Padrao'},
            {"Esperando 2", "scgdaaga6", {"COP_AMBIENT", "Coplook_shake", -1, true, false, false}, 'Padrao'},
            {"Celebrando", "scaegae7", {"CASINO", "manwinb", -1, true, false, false}, 'Padrao'},
            {"Celebrando 2", "svadbc8", {"CASINO", "manwind", -1, true, false, false}, 'Padrao'},
            {"Cansado", "svgagbc9", {"FAT", "idle_tired", -1, true, false, false}, 'Padrao'},
            {"Riendo", "sc1eagaeg0", {"RAPPING", "Laugh_01", -1, true, false, false}, 'Padrao'},
            {"SUPERMAN", "saegadc9", {"NewAnims22", "DANCE_05", -1, true, false, false}, 'IFP'},
            {"animar", "saegadc10", {"custom", "baile 20", -1, true, false, false}, 'IFP'}, 
            {"Pedida matrimonio", "saegadc101", {"Matrimonio", "camcrch_cmon", -1, true, false, false}, 'IFP'},  
            

     
        
                        {"¡Eso!", "ncrp_yeah", {"ncrp_animations", "ncrp_yeah", -1, true, false, false}, 'IFP'},
                        {"Aplausos lentos", "ncrp_apl1", {"ncrp_animations", "ncrp_aplausos", -1, true, false, false}, 'IFP'},
                        {"Aplausos fuertes", "ncrp_apl2", {"ncrp_animations", "ncrp_aplausos2", -1, true, false, false}, 'IFP'},
                        {"Vergüenza", "ncrp_sham", {"ncrp_animations", "ncrp_shame", -1, true, false, false}, 'IFP'},
                        {"Apoyado", "ncrp_lean1", {"ncrp_animations", "ncrp_lean", -1, true, false, false}, 'IFP'},
                        {"Apoyado 2", "ncrp_lean2", {"ncrp_animations", "ncrp_lean2", -1, true, false, false}, 'IFP'},
                        {"Apoyado 3", "ncrp_lean3", {"ncrp_animations", "ncrp_lean3", -1, true, false, false}, 'IFP'},
                        {"Apoyado 4", "ncrp_lean4", {"ncrp_animations", "ncrp_lean4", -1, true, false, false}, 'IFP'},
                        {"Pose foto", "ncrp_pose1", {"ncrp_animations", "ncrp_pose", -1, true, false, false}, 'IFP'},
                        {"Pose foto 2", "ncrp_pose2", {"ncrp_animations", "ncrp_pose2", -1, true, false, false}, 'IFP'},
                        {"Pose foto 3", "ncrp_pose3", {"ncrp_animations", "ncrp_pose3", -1, true, false, false}, 'IFP'},
                        {"Pose foto 4", "ncrp_pose4", {"ncrp_animations", "ncrp_pose4", -1, true, false, false}, 'IFP'},
                        {"Pose foto 5", "ncrp_pose5", {"ncrp_animations", "ncrp_pose5", -1, true, false, false}, 'IFP'},
                        {"Pose foto 6", "ncrp_pose6", {"ncrp_animations", "ncrp_pose6", -1, true, false, false}, 'IFP'},
                        {"Pose foto 7", "ncrp_pose7", {"ncrp_animations", "ncrp_pose7", -1, true, false, false}, 'IFP'},
                        {"Pose foto 8", "ncrp_pose8", {"ncrp_animations", "ncrp_pose8", -1, true, false, false}, 'IFP'},
                        {"Pose foto 9", "ncrp_pose9", {"ncrp_animations", "ncrp_pose9", -1, true, false, false}, 'IFP'},
                        {"Palmas rápidas", "d2026_palm", {"2026", "palmas", -1, true, false, false}, 'IFP'},
                        {"Matrimonio (él)", "ncrp_mar_m", {"ncrp_animations", "ncrp_marry_m", -1, true, false, false}, 'IFP'},
                        {"Matrimonio (ella)", "ncrp_mar_f", {"ncrp_animations", "ncrp_marry_f", -1, true, false, false}, 'IFP'},
                        {"Pose pareja 1 (él)", "ncrp_p1m", {"ncrp_animations", "ncrp_Pose_1_M", -1, true, false, false}, 'IFP'},
                        {"Pose pareja 1 (ella)", "ncrp_p1f", {"ncrp_animations", "ncrp_Pose_1_F", -1, true, false, false}, 'IFP'},
                        {"Pose pareja 2 (él)", "ncrp_p2m", {"ncrp_animations", "ncrp_Pose_2_M", -1, true, false, false}, 'IFP'},
                        {"Pose pareja 2 (ella)", "ncrp_p2f", {"ncrp_animations", "ncrp_Pose_2_F", -1, true, false, false}, 'IFP'},
                        {"Pose pareja 3 (él)", "ncrp_p3m", {"ncrp_animations", "ncrp_Pose_3_M", -1, true, false, false}, 'IFP'},
                        {"Pose pareja 3 (ella)", "ncrp_p3f", {"ncrp_animations", "ncrp_Pose_3_F", -1, true, false, false}, 'IFP'},
                        {"Beso suave (él)", "ncrp_k1m", {"ncrp_animations", "ncrp_Kiss_1_M", -1, true, false, false}, 'IFP'},
                        {"Beso suave (ella)", "ncrp_k1f", {"ncrp_animations", "ncrp_Kiss_1_F", -1, true, false, false}, 'IFP'},
                        {"Beso largo (él)", "ncrp_k2m", {"ncrp_animations", "ncrp_Kiss_2_M", -1, true, false, false}, 'IFP'},
                        {"Beso largo (ella)", "ncrp_k2f", {"ncrp_animations", "ncrp_Kiss_2_F", -1, true, false, false}, 'IFP'},
        },
        
        ["Bailes"] = {
            {"Drill", "baile65", {"custom", "baile 71", -1, true, false, false}, 'IFP'},
            {"Drill 2", "baile66", {"custom", "baile 72", -1, true, false, false}, 'IFP'},
            {"Drill 3", "baile67", {"custom", "baile 73", -1, true, false, false}, 'IFP'},
            {"Drill 4", "baile69", {"custom", "baile 76", -1, true, false, false}, 'IFP'},
            {"Drill 5", "baile32", {"custom", "baile 77", -1, true, false, false}, 'IFP'},
            {"Drill 6", "bailedd", {"custom", "baile 81", -1, true, false, false}, 'IFP'},
            {"Drill 7", "baileas", {"custom", "baile 53", -1, true, false, false}, 'IFP'},
            {"Drill 8", "bailedrll", {"custom", "baile 55", -1, true, false, false}, 'IFP'},
            {"Dembow", "drdance", {"dembow01", "baileDEMBOW_01", -1, true, false, false}, 'IFP'},
            {"Dembow 2", "drdance2", {"dembow02", "baileDEMBOW_02", -1, true, false, false}, 'IFP'},
            -- Pareja: usar icono invitar o /salsa /salsaf (ver config.CoupleDances)
            {"Salsa (él)", "salsa", {"bailesSALSAcouple", "baileSALSA_02M", -1, true, false, false}, 'IFP'},
            {"Salsa (ella)", "salsaf", {"bailesSALSAcouple", "baileSALSA_02F", -1, true, false, false}, 'IFP'},
            {"Twerk", "baile7", {"custom", "twerk", -1, true, false, false}, 'IFP'},
            {"Twerk 2", "baile8", {"custom", "baile 56", -1, true, false, false}, 'IFP'},
            {"Salto de fiesta", "baile63", {"custom", "Baile 63", -1, true, false, false}, 'IFP'},
            {"Salsa", "baile1", {"newAnims22", "DANCE_cm", -1, true, false, false}, 'IFP'},
            {"Bachata", "baile2", {"custom", "baile 54", -1, true, false, false}, 'IFP'},
            {"Fiesta", "baile2e", {"custom", "baile 60", -1, true, false, false}, 'IFP'},
	    {"Ritmo urbano 1", "daaegeagnce1", {"DANCING", "dance_loop", -1, true, false, false}, 'Padrao'},
            {"Ritmo urbano 2", "dasfbsnce2", {"DANCING", "DAN_Down_A", -1, true, false, false}, 'Padrao'},
            {"Ritmo urbano 3", "danadvce3", {"DANCING", "DAN_Left_A", -1, true, false, false}, 'Padrao'},
            {"Ritmo urbano 4", "danadvdsvce4", {"DANCING", "DAN_Right_A", -1, true, false, false}, 'Padrao'},
            {"Ritmo urbano 5", "dancafaefve5", {"DANCING", "DAN_Up_A", -1, true, false, false}, 'Padrao'},
            {"Ritmo urbano 6", "dandvadvadvce6", {"DANCING", "dnce_M_a", -1, true, false, false}, 'Padrao'},
            {"Ritmo urbano 7", "dancadvadve7", {"DANCING", "dnce_M_b", -1, true, false, false}, 'Padrao'},
            {"Ritmo urbano 8", "dancaefeave8", {"DANCING", "dnce_M_c", -1, true, false, false}, 'Padrao'},
            {"Ritmo urbano 9", "dancvdavade9", {"DANCING", "dnce_M_d", -1, true, false, false}, 'Padrao'},
            {"Ritmo urbano 10", "daneqvaefce10", {"DANCING", "dnce_M_e", -1, true, false, false}, 'Padrao'},
            {"Ritmo urbano 11", "danaeaveace11", {"fortnite1", "baile 1", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 12", "danvdavace12", {"fortnite1", "baile 2", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 13", "danagadvce13", {"fortnite1", "baile 3", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 14", "efaegea", {"fortnite1", "baile 4", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 15", "dancdvaefe15", {"fortnite1", "baile 5", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 16", "dancefavavaee16", {"fortnite1", "baile 6", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 17", "danceafawfe17", {"fortnite2", "baile 7", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 18", "dancevsdbfs18", {"fortnite2", "baile 8", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 19", "dancegragea19", {"fortnite3", "baile 9", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 20", "dancegaege20", {"fortnite3", "baile 10", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 21", "danfagvavce21", {"fortnite3", "baile 11", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 22", "dancggeavaeve22", {"fortnite3", "baile 12", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 23", "dancgfsgage23", {"fortnite3", "baile 13", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 24", "danceeafeF24", {"breakdance1", "break_D", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 25", "hwgeag", {"breakdance2", "FightA_1", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 26", "dancsdvsdve26", {"breakdance2", "FightA_2", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 27", "danefeageace27", {"breakdance2", "FightA_3", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 28", "danceageagaee28", {"newAnims", "dance1", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 29", "dangaevgaedecfce29", {"newAnims", "dance2", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 30", "dandvgadfce30", {"newAnims", "dance3", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 31", "dancdvave31", {"newAnims", "dance4", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 32", "daneavaeve32", {"newAnims", "dance5", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 33", "dancaevgaee33", {"newAnims", "dance6", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 34", "danavevaece34", {"newAnims", "dance7", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 35", "dancfeafaefe35", {"newAnims", "dance8", -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 36', 'ajhiashdi2971imse1', {'anims', 'd1', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 37', 'ajhiashdi2971iesme2', {'anims', 'd2', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 38', 'ajhiashdi2971imse3', {'anims', 'd3', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 39', 'ajhiashdi2971ismse4', {'anims', 'd4', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 40', 'ajhiashdi2971imce5', {'anims', 'd6', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 41', 'ajhiashdi2971isme6', {'anims', 'creu2', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 42', 'ajhiashdi2971imase7', {'anims', 'dance18', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 43', 'ajhiashdi2971imse8', {'anims', 'dance14', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 44', 'ajhiashdi2971imsse9', {'anims', 'strip', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 45', 'ajhiashdi2971imse10', {'anims', 'dance10', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 46', 'ajhiashdi2971imse11', {'newAnims22', 'dance1', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 47', 'ajhiashdi2971imse12', {'newAnims22', 'dance2', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 48', 'ajhiashdi2971imse13', {'newAnims22', 'dance9', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 49', 'ajhiashdi2971imse14', {'newAnims22', 'dance11', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 50', 'ajhiashdi2971imse15', {'newAnims22', 'dance12', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 51', 'ajhiashdi2971imse16', {'newAnims22', 'dance17', -1, true, false, false}, 'IFP'},
            {'Ritmo urbano 52', 'ajhiashdi2971imse167', {'newAnims22', 'dance18', -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 53", "ajhiashdi2971imse168", {"newAnims22", "DANCE_cm1", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 54", "ajhiashdi2971imse169", {"newAnims22", "DANCE_cm2", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 55", "baile55", {"custom", "Baile 61", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 56", "baile56", {"custom", "Baile 62", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 57", "baile57", {"custom", "Baile 64", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 58", "baile58", {"custom", "Baile 65", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 59", "baile59", {"custom", "Baile 66", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 60", "baile60", {"custom", "Baile 67", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 61", "baile61", {"custom", "Baile 68", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 62", "baile62", {"custom", "Baile 69", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 64", "baile64", {"custom", "baile 70", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 65", "baile67", {"custom", "baile 73", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 66", "baile71", {"custom", "baile 78", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 67", "baile72", {"custom", "baile 79", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 68", "baile73", {"custom", "baile 80", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 69", "baile75", {"custom", "baile 82", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 70", "baile76", {"custom", "baile 83", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 71", "baile77", {"custom", "baile 16", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 72", "baile78", {"custom", "baile 18", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 73", "baile79", {"custom", "baile 21", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 74", "baile80", {"custom", "baile 22", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 75", "baile81", {"custom", "baile 26", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 76", "baile82", {"custom", "baile 27", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 77", "baile83", {"custom", "baile 36", -1, true, false, false}, 'IFP'},
            {"Ritmo urbano 78", "baile84", {"custom", "baile 49", -1, true, false, false}, 'IFP'},






            

        
                        {"Ritmo urbano 36", "dancfeafaefe36", {"newAnims", "dance9", -1, true, false, false}, 'IFP'},
                        {"Ritmo urbano 37", "dancfeafaefe37", {"newAnims", "dance10", -1, true, false, false}, 'IFP'},
                        {"Ritmo urbano 38", "dancfeafaefe38", {"newAnims", "dance11", -1, true, false, false}, 'IFP'},
                        {"Perreo", "d2026_reb", {"2026", "rebolando", -1, true, false, false}, 'IFP'},
                        {"Pegado", "d2026_sar", {"2026", "sarrando", -1, true, false, false}, 'IFP'},
                        {"Ritmo nuevo 1", "d2026_1", {"2026", "danca1", -1, true, false, false}, 'IFP'},
                        {"Ritmo nuevo 2", "d2026_2", {"2026", "danca2", -1, true, false, false}, 'IFP'},
                        {"Ritmo nuevo 3", "d2026_3", {"2026", "danca3", -1, true, false, false}, 'IFP'},
                        {"Ritmo nuevo 4", "d2026_4", {"2026", "danca4", -1, true, false, false}, 'IFP'},
                        {"Ritmo nuevo 5", "d2026_5", {"2026", "danca5", -1, true, false, false}, 'IFP'},
                        {"Ritmo nuevo 6", "d2026_6", {"2026", "danca6", -1, true, false, false}, 'IFP'},
                        {"Pasito 1", "d2026_c1", {"2026", "creu1", -1, true, false, false}, 'IFP'},
                        {"Pasito 2", "d2026_c2", {"2026", "creu2", -1, true, false, false}, 'IFP'},
                        {"Pasito 3", "d2026_c3", {"2026", "creu3", -1, true, false, false}, 'IFP'},
                        {"Rap calle", "d2026_rap", {"2026", "rap", -1, true, false, false}, 'IFP'},
                        {"Perreo suave", "ncrp_rebol", {"ncrp_animations", "ncrp_rebolar", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 1", "ncrp_d1", {"ncrp_animations", "ncrp_danca1", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 2", "ncrp_d2", {"ncrp_animations", "ncrp_danca2", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 3", "ncrp_d3", {"ncrp_animations", "ncrp_danca3", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 4", "ncrp_d4", {"ncrp_animations", "ncrp_danca4", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 5", "ncrp_d5", {"ncrp_animations", "ncrp_danca5", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 6", "ncrp_d6", {"ncrp_animations", "ncrp_danca6", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 7", "ncrp_d7", {"ncrp_animations", "ncrp_danca7", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 8", "ncrp_d8", {"ncrp_animations", "ncrp_danca8", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 9", "ncrp_d9", {"ncrp_animations", "ncrp_danca9", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 10", "ncrp_d10", {"ncrp_animations", "ncrp_danca10", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 11", "ncrp_d11", {"ncrp_animations", "ncrp_danca11", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 12", "ncrp_d12", {"ncrp_animations", "ncrp_danca12", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 13", "ncrp_d13", {"ncrp_animations", "ncrp_danca13", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 14", "ncrp_d14", {"ncrp_animations", "ncrp_danca14", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 15", "ncrp_d15", {"ncrp_animations", "ncrp_danca15", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 16", "ncrp_d16", {"ncrp_animations", "ncrp_danca16", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 17", "ncrp_d17", {"ncrp_animations", "ncrp_danca17", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 18", "ncrp_d18", {"ncrp_animations", "ncrp_danca18", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 19", "ncrp_d19", {"ncrp_animations", "ncrp_danca19", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 20", "ncrp_d20", {"ncrp_animations", "ncrp_danca20", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 21", "ncrp_d21", {"ncrp_animations", "ncrp_danca21", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 22", "ncrp_d22", {"ncrp_animations", "ncrp_danca22", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 23", "ncrp_d23", {"ncrp_animations", "ncrp_danca23", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 24", "ncrp_d24", {"ncrp_animations", "ncrp_danca24", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 25", "ncrp_d25", {"ncrp_animations", "ncrp_danca25", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 26", "ncrp_d26", {"ncrp_animations", "ncrp_danca26", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 27", "ncrp_d27", {"ncrp_animations", "ncrp_danca27", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 28", "ncrp_d28", {"ncrp_animations", "ncrp_danca28", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 29", "ncrp_d29", {"ncrp_animations", "ncrp_danca29", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 30", "ncrp_d30", {"ncrp_animations", "ncrp_danca30", -1, true, false, false}, 'IFP'},
                        {"Celebración gol", "ncrp_cr7", {"ncrp_animations", "ncrp_cr7", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 31", "ncrp_d31", {"ncrp_animations", "ncrp_danca31", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 32", "ncrp_d32", {"ncrp_animations", "ncrp_danca32", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 33", "ncrp_d33", {"ncrp_animations", "ncrp_danca33", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 34", "ncrp_d34", {"ncrp_animations", "ncrp_danca34", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 35", "ncrp_d35", {"ncrp_animations", "ncrp_danca35", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 36", "ncrp_d36", {"ncrp_animations", "ncrp_danca36", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 37", "ncrp_d37", {"ncrp_animations", "ncrp_danca37", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 38", "ncrp_d38", {"ncrp_animations", "ncrp_danca38", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 39", "ncrp_d39", {"ncrp_animations", "ncrp_danca39", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 40", "ncrp_d40", {"ncrp_animations", "ncrp_danca40", -1, true, false, false}, 'IFP'},
                        {"Ritmo suave", "ncrp_idle", {"ncrp_animations", "ncrp_idle", -1, true, false, false}, 'IFP'},
                        {"Ritmo suelto", "ncrp_jamal", {"ncrp_animations", "ncrp_jamal", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 41", "ncrp_d41", {"ncrp_animations", "ncrp_danca41", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 42", "ncrp_d42", {"ncrp_animations", "ncrp_danca42", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 43", "ncrp_d43", {"ncrp_animations", "ncrp_danca43", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 44", "ncrp_d44", {"ncrp_animations", "ncrp_danca44", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 45", "ncrp_d45", {"ncrp_animations", "ncrp_danca45", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 46", "ncrp_d46", {"ncrp_animations", "ncrp_danca46", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 47", "ncrp_d47", {"ncrp_animations", "ncrp_danca47", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 48", "ncrp_d48", {"ncrp_animations", "ncrp_danca48", -1, true, false, false}, 'IFP'},
                        {"Ritmo libre 49", "ncrp_d49", {"ncrp_animations", "ncrp_danca49", -1, true, false, false}, 'IFP'},
        },

        ["Objetos"] = {
            {"Caja", "eageagoc2", {"Acciones", "Sosteniendo caja", 500, false, false, true}, 'Custom'},
            {"Paca", "eageagoc_paca", {"Acciones", "Sosteniendo paca", 500, false, false, true}, 'Custom'},
            {"Ramo de flores", "eageagoc3", {"Acciones", "Sosteniendo ramo", 500, false, false, true}, 'Custom'},
            {"Microfono", "eageagoc9", {"Acciones", "Sosteniendo Microfono", 500, false, false, true}, 'Custom'},
            {"Tabla de surf", "eageagoc4", {"Acciones", "Sosteniendo tabla surf", 500, false, false, true}, 'Custom'},
            {"Paraguas", "eageagoc5", {"Acciones", "Sosteniendo paraguas", 500, false, false, true}, 'Custom'},
            {"Cámara", "eageagoc6", {"Acciones", "Sosteniendo cámara", 500, false, false, true}, 'Custom'},
            {"Portapapeles", "eageagoc7", {"Acciones", "Sosteniendo portapapeles", 500, false, false, true}, 'Custom'},
            {"Maletín", "eageagoc8", {"Acciones", "Sosteniendo maletín", 500, false, false, true}, 'Custom'},
        },
        
        ["Otros"] = {
            {"recostado", "aa1", {"newAnims22", "encostado", -1, true, false, false}, 'IFP'},
            {"recostado1", "aa3", {"newAnims22", "DANCE_10", -1, true, false, false}, 'IFP'},
            {"recostado2", "aa4", {"newAnims22", "gsign4LH", -1, true, false, false}, 'IFP'},
            {"recostado3", "aa5", {"newAnims22", "gsign1LH", -1, true, false, false}, 'IFP'},
            {"recostado4", "aa6", {"custom", "Pose 25", -1, true, false, false}, 'IFP'},
            {"Cop", "Cop", {"guitarra", "police1", -1, true, false, false}, 'IFP'},
            {"Cop 1", "Cop1", {"guitarra", "policial2", -1, true, false, false}, 'IFP'},
            {"Cop 2", "Cop2", {"guitarra", "policial3", -1, true, false, false}, 'IFP'},
            {"Cop 3", "Cop3", {"guitarra", "policial4", -1, true, false, false}, 'IFP'},  
            {"Cop 4", "Cop4", {"guitarra", "policial", -1, true, false, false}, 'IFP'},
            {"Cop 5", "Cop5", {"guitarra", "regularstance37", -1, true, false, false}, 'IFP'},
            {"Cop 6", "Cop6", {"guitarra", "policial6", -1, true, false, false}, 'IFP'},
            {"Cop 7", "Cop7", {"guitarra", "policial7", -1, true, false, false}, 'IFP'},
            {"Cop 8", "Cop8", {"guitarra", "policial8", -1, true, false, false}, 'IFP'},
            {"Cop 9", "Cop9", {"guitarra", "policial9", -1, true, false, false}, 'IFP'},
            {"Cop 10", "Cop10", {"newAnims22", "POSE_10", -1, true, false, false}, 'IFP'},
            {"Santo", "con9egaegeaf", {"Interacciones", "Santo", 500, false, false, true}, 'Custom'},
            {"Silbar", "ceadegaegon10", {"Acciones", "Silbar", 600, false, false, false}, 'Custom'},
            {"Hablando por walkie", "egeagcon", {"Acciones", "Hablando por walkie", 500, false, false, true}, 'Custom'},
            {"Sosteniendo arma", "conageag2", {"Acciones", "Sosteniendo arma", 500, false, false, true}, 'Custom'},
            {"Sosteniendo arma 2", "csdgadgon3", {"Acciones", "Sosteniendo arma 2", 500, false, false, true}, 'Custom'},
            {"Sosteniendo pistola", "cageagon4", {"Acciones", "Sosteniendo pistola", 500, false, false, true}, 'Custom'},
            {"Sosteniendo arma 3", "cageagon5", {"newAnims22", "pose", -1, true, false, false}, 'IFP'},
            {"Meditando", "crsghraegon8", {"Interacciones", "Meditando", 800, false, false, true}, 'Custom'},
	    {"Levantar", "orsghraegh", {"INT_HOUSE", "wash_up", -1, true, false, false}, 'Padrao'},
            {"Sentar", "sentar", {"INT_HOUSE", "LOU_Loop", -1, true, false, false}, 'Padrao'},
            {"Sentar 2", "sentar2", {"INT_HOUSE", "LOU_In", -1, false, false, false}, 'Padrao'},
            {"Sentar 3", "sentar3", {"ped", "SEAT_idle", -1, true, false, false}, 'Padrao'},
            {"Sentar 4", "sentar4", {"guitarra", "baile 31", -1, true, false, false}, 'IFP'},
            {"Sentar 5", "sentar5", {"guitarra", "baile 32", -1, true, false, false}, 'IFP'},
            {"Sentar 6", "sentar6", {"guitarra", "Pose 4", -1, true, false, false}, 'IFP'},
            {"Sentar 7", "sentar7", {"newAnims22", "deitadopraia3", -1, true, false, false}, 'IFP'},
            {"sentar 10 ", "sentar10", {"custom", "baile 34", -1, true, false, false}, 'IFP'},
            {"Tumbarse", "orsghraesghrshrshgh6", {"CRACK", "crckidle2", -1, true, false, false}, 'Padrao'},
            {"Tumbarse 2", "orsghraegh7", {"CRACK", "crckidle4", -1, true, false, false}, 'Padrao'},
            {"Tumbarse 3", "orsghraegh8", {"guitarra", "Pose 3", -1, true, false, false}, 'IFP'},  
            {"Tumbarse 4", "orsghraegh10", {"guitarra", "baile 33", -1, true, false, false}, 'IFP'},
            {"Tumbarse 5", "orsghraegh11", {"newAnims22", "deitadopraiafem", -1, true, false, false}, 'IFP'},
            {"Tumbarse 6", "orsghraegh12", {"newAnims22", "deitadopraia4", -1, true, false, false}, 'IFP'},
            {"Tumbarse 7", "orsghraegh13", {"newAnims22", "deitado", -1, true, false, false}, 'IFP'},
            {"Tumbarse 8", "orsghraegh14", {"newAnims22", "drogado", -1, true, false, false}, 'IFP'},
            {"Tumbarse 9", "orsghraegh15", {"custom", "baile 34", -1, true, false, false}, 'IFP'},
            {"Tarjeta", "orsghraegh8", {"HEIST9", "Use_SwipeCard", -1, true, false, false}, 'Padrao'},
            {"tumbado1", "aa2", {"newAnims22", "deitadopraia", -1, true, false, false}, 'IFP'},
            {"tumbado", "aa3", {"newAnims22", "deitadopraia2", -1, true, false, false}, 'IFP'},
	    {"Asustado", "orsghraegh9", {"ped", "cower", -1, true, false, false}, 'Padrao'},
	    {"Orinando", "orsghraegh11", {"PAULNMAC", "Piss_out", -1, true, false, false}, 'Padrao'},
            {"Mano en funda", "crsgsadasdhcasdaraegon834", {"Acciones", "Mano en funda", 800, false, false, true}, 'Custom'},
            {"Mano en cintura", "crsgsadasdhasdasdraegon8", {"Acciones", "Mano en cintura", 800, false, false, true}, 'Custom'},
            {"Mano en chaleco", "crsgsadasasdasddhraegon8", {"Acciones", "Mano en chaleco", 800, false, false, true}, 'Custom'},
            {"Pose Vehiculo", "pose", {"guitarra", "Pose Car", -1, true, false, false}, 'IFP'},
            {"Pose Vehiculo2", "poseveh", {"guitarra", "bather", -1, true, false, false}, 'IFP'},
            {"Pose Vehiculo3", "poseveh1", {"guitarra", "regularstance38", -1, true, false, false}, 'IFP'},
            {"Pose Vehiculo4", "poseveh2", {"guitarra", "regularstance39", -1, true, false, false}, 'IFP'},
            {"Pose Vehiculo5", "poseveh3", {"guitarra", "regularstance40", -1, true, false, false}, 'IFP'},
            {"Pose Vehiculo6", "poseveh4", {"guitarra", "regularstance41", -1, true, false, false}, 'IFP'},
            {"Pose Mujer", "pose1m", {"guitarra", "Baile 43", -1, true, false, false}, 'IFP'},
            {"Pose Mujer1", "pose2m", {"guitarra", "Baile 44", -1, true, false, false}, 'IFP'},
            {"Pose Mujer2", "pose3m", {"guitarra", "Baile 45", -1, true, false, false}, 'IFP'},
            {"Pose Mujer3", "pose4m", {"guitarra", "Baile 46", -1, true, false, false}, 'IFP'},
            {"Pose Mujer4", "pose5m", {"guitarra", "regularstance27", -1, true, false, false}, 'IFP'},
            {"Pose Mujer5", "pose6m", {"guitarra", "regularstance28", -1, true, false, false}, 'IFP'},
            {"Pose Mujer6", "pose7m", {"guitarra", "regularstance29", -1, true, false, false}, 'IFP'},
            {"Pose Mujer7", "pose7m", {"guitarra", "regularstance31", -1, true, false, false}, 'IFP'},
            {"Pose Mujer8", "pose8m", {"newAnims22", "POSE_02", -1, true, false, false}, 'IFP'},
            {"Pose Mujer9", "pose9m", {"newAnims22", "POSE_03", -1, true, false, false}, 'IFP'},
            {"Pose Mujer10", "pose10m", {"newAnims22", "POSE_04", -1, true, false, false}, 'IFP'},
            {"Pose Mujer11", "pose11m", {"newAnims22", "POSE_05", -1, true, false, false}, 'IFP'},
            {"Pose Mujer12", "pose12m", {"newAnims22", "POSE_06", -1, true, false, false}, 'IFP'},
            {"Pose Mujer13", "pose13m", {"newAnims22", "POSE_07", -1, true, false, false}, 'IFP'},
            {"Pose Mujer14", "pose14m", {"newAnims22", "POSE_08", -1, true, false, false}, 'IFP'},
            {"Pose Mujer15", "pose15m", {"newAnims22", "POSE_09", -1, true, false, false}, 'IFP'},
            {"Pose Mujer16", "pose16m", {"newAnims22", "POSE_12", -1, true, false, false}, 'IFP'},
            {"Pose Mujer17", "pose17m", {"newAnims22", "POSE_14", -1, true, false, false}, 'IFP'},
            {"Pose Mujer18", "pose18m", {"newAnims22", "POSE_15", -1, true, false, false}, 'IFP'},
            {"Pose Mujer19", "pose19m", {"newAnims22", "POSE_01", -1, true, false, false}, 'IFP'},
            {"Pose Mujer20", "pose20m", {"newAnims22", "DANCE_08", -1, true, false, false}, 'IFP'},
            {"Pose Mujer21", "pose21m", {"custom", "Pose 34", -1, true, false, false}, 'IFP'},
            {"Pose ", "pose1", {"guitarra", "pose 1", -1, true, false, false}, 'IFP'},
            {"Pose 1", "pose2", {"guitarra", "pose 2", -1, true, false, false}, 'IFP'},
            {"Pose 2", "pose3", {"guitarra", "pose 5", -1, true, false, false}, 'IFP'},
            {"Pose 3", "pose4", {"guitarra", "regularstance1", -1, true, false, false}, 'IFP'},
            {"Pose 4", "pose5", {"guitarra", "regularstance2", -1, true, false, false}, 'IFP'},
            {"Pose 5", "pose6", {"guitarra", "regularstance3", -1, true, false, false}, 'IFP'},
            {"Pose 6", "pose7", {"guitarra", "regularstance4", -1, true, false, false}, 'IFP'},
            {"Pose 7", "pose8", {"guitarra", "regularstance5", -1, true, false, false}, 'IFP'},
            {"Pose 8", "pose9", {"guitarra", "regularstance6", -1, true, false, false}, 'IFP'},
            {"Pose 9", "pose10", {"guitarra", "regularstance7", -1, true, false, false}, 'IFP'},
            {"Pose 10", "pose11", {"guitarra", "regularstance8", -1, true, false, false}, 'IFP'},
            {"Pose 11", "pose12", {"guitarra", "regularstance9", -1, true, false, false}, 'IFP'},
            {"Pose 12", "pose13", {"guitarra", "regularstance10", -1, true, false, false}, 'IFP'},
            {"Pose 13", "pose14", {"guitarra", "regularstance11", -1, true, false, false}, 'IFP'},
            {"Pose 14", "pose15", {"guitarra", "regularstance12", -1, true, false, false}, 'IFP'},
            {"Pose 15", "pose16", {"guitarra", "regularstance13", -1, true, false, false}, 'IFP'},
            {"Pose 16", "pose17", {"guitarra", "regularstance14", -1, true, false, false}, 'IFP'},
            {"Pose 17", "pose18", {"guitarra", "regularstance15", -1, true, false, false}, 'IFP'},
            {"Pose 18", "pose19", {"guitarra", "regularstance16", -1, true, false, false}, 'IFP'},
            {"Pose 19", "pose20", {"guitarra", "regularstance17", -1, true, false, false}, 'IFP'},
            {"Pose 20", "pose21", {"guitarra", "regularstance18", -1, true, false, false}, 'IFP'},
            {"Pose 21", "pose22", {"guitarra", "regularstance19", -1, true, false, false}, 'IFP'},
            {"Pose 22", "pose23", {"guitarra", "regularstance20", -1, true, false, false}, 'IFP'},
            {"Pose 23", "pose24", {"guitarra", "regularstance21", -1, true, false, false}, 'IFP'},
            {"Pose 24", "pose25", {"guitarra", "regularstance22", -1, true, false, false}, 'IFP'},
            {"Pose 25", "pose26", {"guitarra", "regularstance23", -1, true, false, false}, 'IFP'},
            {"Pose 26", "pose27", {"guitarra", "regularstance24", -1, true, false, false}, 'IFP'},
            {"Pose 27", "pose28", {"guitarra", "regularstance25", -1, true, false, false}, 'IFP'},
            {"Pose 28", "pose29", {"guitarra", "regularstance26", -1, true, false, false}, 'IFP'},
            {"Pose 29", "pose30", {"guitarra", "regularstance32", -1, true, false, false}, 'IFP'},
            {"Pose 30", "pose31", {"guitarra", "regularstance33", -1, true, false, false}, 'IFP'},
            {"Pose 31", "pose32", {"guitarra", "regularstance34", -1, true, false, false}, 'IFP'},
            {"Pose 32", "pose33", {"guitarra", "regularstance35", -1, true, false, false}, 'IFP'},
            {"Pose 33", "pose34", {"guitarra", "regularstance36", -1, true, false, false}, 'IFP'},
            {"Pose 34", "pose35", {"newAnims22", "DANCE_07", -1, true, false, false}, 'IFP'},
            {"Pose 35", "pose36", {"custom", "pose 6", -1, true, false, false}, 'IFP'},
            {"Pose 36", "pose37", {"custom", "pose 7", -1, true, false, false}, 'IFP'},
            {"Pose 37", "pose38", {"custom", "pose 8", -1, true, false, false}, 'IFP'},
            {"Pose 38", "pose39", {"custom", "pose 9", -1, true, false, false}, 'IFP'},
            {"Pose 39", "pose40", {"custom", "pose 11", -1, true, false, false}, 'IFP'},
            {"Pose 40", "pose41", {"custom", "pose 12", -1, true, false, false}, 'IFP'},
            {"Pose 41", "pose42", {"custom", "pose 13", -1, true, false, false}, 'IFP'},
            {"Pose 42", "pose43", {"custom", "pose 14", -1, true, false, false}, 'IFP'},
            {"Pose 43", "pose44", {"custom", "pose 15", -1, true, false, false}, 'IFP'},
            {"Pose 44", "pose45", {"custom", "pose 16", -1, true, false, false}, 'IFP'},
            {"Pose 45", "pose46", {"custom", "pose 17", -1, true, false, false}, 'IFP'},
            {"Pose 46", "pose47", {"custom", "pose 18", -1, true, false, false}, 'IFP'},
            {"Pose 47", "pose48", {"custom", "pose 19", -1, true, false, false}, 'IFP'},
            {"Pose 48", "pose49", {"custom", "pose 20", -1, true, false, false}, 'IFP'},
            {"Pose 49", "pose50", {"custom", "pose 21", -1, true, false, false}, 'IFP'},
            {"Pose 50", "pose51", {"custom", "pose 22", -1, true, false, false}, 'IFP'},
            {"Pose 51", "pose52", {"custom", "pose 23", -1, true, false, false}, 'IFP'},
            {"Pose 52", "pose53", {"custom", "pose 24", -1, true, false, false}, 'IFP'},
            {"Pose 53", "pose54", {"custom", "pose 26", -1, true, false, false}, 'IFP'},
            {"Pose 54", "pose55", {"custom", "pose 27", -1, true, false, false}, 'IFP'},
            {"Pose 55", "pose56", {"custom", "pose 28", -1, true, false, false}, 'IFP'},
            {"Pose 56", "pose57", {"custom", "pose 26", -1, true, false, false}, 'IFP'},
            {"Pose 57", "pose58", {"custom", "pose 27", -1, true, false, false}, 'IFP'},
            {"Pose 58", "pose59", {"custom", "pose 31", -1, true, false, false}, 'IFP'},




            








            





 

        
                        {"Sentado suelo", "ncrp_sit1", {"ncrp_animations", "ncrp_sit", -1, true, false, false}, 'IFP'},
                        {"Sentado suelo 2", "ncrp_sit2", {"ncrp_animations", "ncrp_sit2", -1, true, false, false}, 'IFP'},
                        {"Sentado suelo 3", "ncrp_sit3", {"ncrp_animations", "ncrp_sit3", -1, true, false, false}, 'IFP'},
                        {"Sentado suelo 4", "ncrp_sit4", {"ncrp_animations", "ncrp_sit4", -1, true, false, false}, 'IFP'},
                        {"Sentado suelo 5", "ncrp_sit5", {"ncrp_animations", "ncrp_sit5", -1, true, false, false}, 'IFP'},
                        {"Sentado suelo 6", "ncrp_sit6", {"ncrp_animations", "ncrp_sit6", -1, true, false, false}, 'IFP'},
                        {"Sentado suelo 7", "ncrp_sit7", {"ncrp_animations", "ncrp_sit7", -1, true, false, false}, 'IFP'},
                        {"Sentado relajado", "d2026_sit", {"2026", "sentado", -1, true, false, false}, 'IFP'},
                        {"Acostado", "ncrp_bed1", {"ncrp_animations", "ncrp_bed", -1, true, false, false}, 'IFP'},
                        {"Acostado 2", "ncrp_bed2", {"ncrp_animations", "ncrp_bed2", -1, true, false, false}, 'IFP'},
                        {"Acostado 3", "ncrp_bed3", {"ncrp_animations", "ncrp_bed3", -1, true, false, false}, 'IFP'},
                        {"Acostado 4", "ncrp_bed4", {"ncrp_animations", "ncrp_bed4", -1, true, false, false}, 'IFP'},
                        {"Acostado 5", "ncrp_bed5", {"ncrp_animations", "ncrp_bed5", -1, true, false, false}, 'IFP'},
                        {"Acostado 6", "ncrp_bed6", {"ncrp_animations", "ncrp_bed6", -1, true, false, false}, 'IFP'},
                        {"Acostado 7", "ncrp_bed7", {"ncrp_animations", "ncrp_bed7", -1, true, false, false}, 'IFP'},
                        {"Tumbado", "ncrp_deit", {"ncrp_animations", "ncrp_deitar", -1, true, false, false}, 'IFP'},
                        {"Acostada fem", "d2026_dei", {"2026", "deitadofem", -1, true, false, false}, 'IFP'},
                        {"Moverse nervioso", "ncrp_mex", {"ncrp_animations", "ncrp_mexer", -1, true, false, false}, 'IFP'},
                        {"Cajero a escondidas", "ncrp_atm", {"ncrp_animations", "ncrp_atm_furt", -1, true, false, false}, 'IFP'},
                        {"Tocar entorno", "ncrp_felt1", {"ncrp_animations", "ncrp_felt", -1, true, false, false}, 'IFP'},
                        {"Tocar entorno 2", "ncrp_felt2", {"ncrp_animations", "ncrp_felt2", -1, true, false, false}, 'IFP'},
                        {"Tocar entorno 3", "ncrp_felt3", {"ncrp_animations", "ncrp_felt3", -1, true, false, false}, 'IFP'},
                        {"Tocar entorno 4", "ncrp_felt4", {"ncrp_animations", "ncrp_felt4", -1, true, false, false}, 'IFP'},
                        {"Inhalar", "ncrp_sn1", {"ncrp_animations", "ncrp_sniff_all", -1, true, false, false}, 'IFP'},
                        {"Inhalar 2", "ncrp_sn2", {"ncrp_animations", "ncrp_sniff_drag", -1, true, false, false}, 'IFP'},
                        {"Inhalar 3", "ncrp_sn3", {"ncrp_animations", "ncrp_sniff_loop", -1, true, false, false}, 'IFP'},
                        {"Rodar izquierda", "roll_l", {"roll", "VRolling_Left", -1, true, false, false}, 'IFP'},
                        {"Rodar derecha", "roll_r", {"roll", "VRolling_Right", -1, true, false, false}, 'IFP'},
                        {"Rodar adelante", "roll_f", {"roll", "VRolling_Front", -1, true, false, false}, 'IFP'},
                        {"Rodar atrás", "roll_b", {"roll", "VRolling_Back", -1, true, false, false}, 'IFP'},
                        {"Caminar especial", "mta_walk", {"mtabrasil", "WALK_player", -1, true, false, false}, 'IFP'},
                        {"Correr armado", "mta_run", {"mtabrasil", "run_armed", -1, true, false, false}, 'IFP'},
        },
        ["Estilo de combate"] = {
            {"Combate 1", "wsasdasd1aegag", 4},
            {"Combate 2", "wsasdasd21aegag", 5},
            {"Combate 3", "ws1aeacasgag", 6},
            {"Combate 4", "ws1ae35135gag", 7},
            {"Combate 5", "ws1aecvbcbgag", 15},
            {"Combate 6", "ws1aeg13213ag", 16},
        },
    

        ["Mecanico"] = {
                        {"Reparar motor", "mecwash1", {"BD_FIRE", "wash_up", -1, true, false, false}, 'Padrao'},
                        {"Reparar chasis", "meccam1", {"CAMERA", "camcrch_idleloop", -1, true, false, false}, 'Padrao'},
                        {"Reparar por debajo", "mecfix1", {"CAR", "fixn_car_loop", -1, true, false, false}, 'Padrao'},
        },

        ["Clasicas"] = {
                        {"Caminar normal", "cla1", {"PED", "WALK_player", -1, true, false, false}, 'Padrao'},
                        {"Correr normal", "cla2", {"PED", "run_player", -1, true, false, false}, 'Padrao'},
                        {"Caminar borracho", "cla3", {"PED", "WALK_drunk", -1, true, false, false}, 'Padrao'},
                        {"Beso", "cla4", {"KISSING", "grlfrd_kiss_01", 4000, false, false, false}, 'Padrao'},
                        {"Sentarse playa", "cla5", {"BEACH", "ParkSit_M_loop", -1, true, false, false}, 'Padrao'},
                        {"Rap A", "cla6", {"RAPPING", "rap_a_loop", -1, true, false, false}, 'Padrao'},
                        {"Rap B", "cla7", {"RAPPING", "rap_b_loop", -1, true, false, false}, 'Padrao'},
                        {"Rap C", "cla8", {"RAPPING", "rap_c_loop", -1, true, false, false}, 'Padrao'},
                        {"Baile intimidad A", "cla9", {"STRIP", "strip_A", -1, true, false, false}, 'Padrao'},
                        {"Baile intimidad B", "cla10", {"STRIP", "strip_B", -1, true, false, false}, 'Padrao'},
                        {"Baile intimidad C", "cla11", {"STRIP", "strip_C", -1, true, false, false}, 'Padrao'},
                        {"Tumbarse 1", "cla12", {"SUNBATHE", "batherdown", -1, true, false, false}, 'Padrao'},
                        {"Tumbarse 2", "cla13", {"SUNBATHE", "batherup", -1, true, false, false}, 'Padrao'},
                        {"Enfadado", "cla14", {"RIOT", "riot_angry", -1, true, false, false}, 'Padrao'},
                        {"Gritar protesta", "cla15", {"RIOT", "riot_chant", -1, true, false, false}, 'Padrao'},
                        {"Sexo 1 (H)", "cla16", {"SEX", "SEX_1_P", -1, true, false, false}, 'Padrao'},
                        {"Sexo 1 (M)", "cla17", {"SEX", "SEX_1_W", -1, true, false, false}, 'Padrao'},
                        {"Sexo 2 (H)", "cla18", {"SEX", "SEX_2_P", -1, true, false, false}, 'Padrao'},
                        {"Sexo 2 (M)", "cla19", {"SEX", "SEX_2_W", -1, true, false, false}, 'Padrao'},
                        {"Sexo climax (H)", "cla20", {"SEX", "SEX_1_CUM_P", 5000, false, false, false}, 'Padrao'},
                        {"Sexo climax (M)", "cla21", {"SEX", "SEX_1_CUM_W", 5000, false, false, false}, 'Padrao'},
                        {"Sexo 1 (H)", "ncrp_s1m", {"ncrp_animations", "ncrp_Sex_1_M", -1, true, false, false}, 'IFP'},
                        {"Sexo 1 (M)", "ncrp_s1f", {"ncrp_animations", "ncrp_Sex_1_F", -1, true, false, false}, 'IFP'},
                        {"Sexo 2 (H)", "ncrp_s2m", {"ncrp_animations", "ncrp_Sex_2_M", -1, true, false, false}, 'IFP'},
                        {"Sexo 2 (M)", "ncrp_s2f", {"ncrp_animations", "ncrp_Sex_2_F", -1, true, false, false}, 'IFP'},
                        {"Sexo 3 (H)", "ncrp_s3m", {"ncrp_animations", "ncrp_Sex_3_M", -1, true, false, false}, 'IFP'},
                        {"Sexo 3 (M)", "ncrp_s3f", {"ncrp_animations", "ncrp_Sex_3_F", -1, true, false, false}, 'IFP'},
                        {"Sexo 4 (H)", "ncrp_s4m", {"ncrp_animations", "ncrp_Sex_4_M", -1, true, false, false}, 'IFP'},
                        {"Sexo 4 (M)", "ncrp_s4f", {"ncrp_animations", "ncrp_Sex_4_F", -1, true, false, false}, 'IFP'},
                        {"Sexo 5 (H)", "ncrp_s5m", {"ncrp_animations", "ncrp_Sex_5_M", -1, true, false, false}, 'IFP'},
                        {"Sexo 5 (M)", "ncrp_s5f", {"ncrp_animations", "ncrp_Sex_5_F", -1, true, false, false}, 'IFP'},
                        {"Sexo 6 (H)", "ncrp_s6m", {"ncrp_animations", "ncrp_Sex_6_M", -1, true, false, false}, 'IFP'},
                        {"Sexo 6 (M)", "ncrp_s6f", {"ncrp_animations", "ncrp_Sex_6_F", -1, true, false, false}, 'IFP'},
                        {"Sexo 7 (H)", "ncrp_s7m", {"ncrp_animations", "ncrp_Sex_7_M", -1, true, false, false}, 'IFP'},
                        {"Sexo 7 (M)", "ncrp_s7f", {"ncrp_animations", "ncrp_Sex_7_F", -1, true, false, false}, 'IFP'},
                        {"Sexo 8 (H)", "ncrp_s8m", {"ncrp_animations", "ncrp_Sex_8_M", -1, true, false, false}, 'IFP'},
                        {"Sexo 8 (M)", "ncrp_s8f", {"ncrp_animations", "ncrp_Sex_8_F", -1, true, false, false}, 'IFP'},
                        {"Sexo 9 (M)", "ncrp_s9f", {"ncrp_animations", "ncrp_Sex_9_F", -1, true, false, false}, 'IFP'},
                        {"Sexo 10 (H)", "ncrp_s10m", {"ncrp_animations", "ncrp_Sex_10_M", -1, true, false, false}, 'IFP'},
                        {"Sexo 10 (M)", "ncrp_s10f", {"ncrp_animations", "ncrp_Sex_10_F", -1, true, false, false}, 'IFP'},
                        {"Sexo en auto", "ncrp_scar", {"ncrp_animations", "ncrp_Sex_car", -1, true, false, false}, 'IFP'},
        },

        ["VIP"] = {
                        {"Celebración salto", "vip_ney", {"celebration", "ncrp_06_neymar", -1, true, false, false}, 'IFP'},
                        {"Celebración giro", "vip_paq", {"celebration", "ncrp_06_paqueta", -1, true, false, false}, 'IFP'},
                        {"Celebración viral", "vip_67", {"celebration", "ncrp_06_sixseven", -1, true, false, false}, 'IFP'},
                        {"Guitarra acústica 1", "vip_g1", {"violao", "guitar1", -1, true, false, false}, 'IFP'},
                        {"Guitarra acústica 2", "vip_g2", {"violao", "guitar2", -1, true, false, false}, 'IFP'},
                        {"Guitarra acústica 3", "vip_g3", {"violao", "guitar3", -1, true, false, false}, 'IFP'},
                        {"Guitarra acústica 4", "vip_g4", {"violao", "guitar4", -1, true, false, false}, 'IFP'},
                        {"Guitarra acústica 5", "vip_g5", {"violao", "guitar5", -1, true, false, false}, 'IFP'},
                        {"Guitarra acústica 6", "vip_g6", {"violao", "guitar6", -1, true, false, false}, 'IFP'},
        },
    },
}

CUSTOM_ANIMATIONS = {
    ['Acciones'] = {
        ['Mano en chaleco'] = {
            BonesRotation = {
                [23] = {-5, -155, 40},
                [32] = {65, 40, 45},
                [33] = {-30, -145, -10},
                [22] = {-80, 0, -45},
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },

        ['Mano en cintura'] = {
            BonesRotation = {
                [23] = {-15, -85, -80},
                [32] = {-10, 0, 45},
                [33] = {-10, -105, 70},
                [22] = {20, 0, -45}	
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },

        ['Mano en funda'] = {
            BonesRotation = {
                [23] = {-15, -85, -80},
                [32] = {-10, 0, 45},
                [33] = {-10, -105, 70},
                [22] = {20, 0, -45}	
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },

        ['New 7'] = {
            BonesRotation = {
                [23] = {-15, -85, -80},
                [32] = {-10, 20, 75},
                [33] = {-20, -85, 60},
                [34] = {-40, 45, -20},
                [22] = {30, 20, -75},
                [24] = {50, 45, -15},		
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },
        ['Brazos cruzados'] = {
            BonesRotation = {
                [32] = {0, -110, 25},
                [33] = {0, -100, 0},
                [34] = {-75, 0, -40},
                [22] = {0, -90, -25},
                [23] = {0, -100, 0},
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },
        ['Hablando por walkie'] = {
            BonesRotation = {
                [5] = {0, 0, -30},
                [32] = {-30, -30, 50},
                [33] = {0, -160, 0},
                [34] = {-120, 0, 0}
            },
            skipAnimation = true,
        },
        ['Rendido'] = {
            BonesRotation = {
                [22] = {0, -15, 60},
                [32] = {0, -10, -60},
                [23] = {80, -10, 120},
                [33] = {-80, -10, -120},
                [5] = {0, 8, 0}
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },
        ['Rendido 2'] = {
            BonesRotation = {
                [22] = {-30, -55, 30},
                [23] = {10, -20, 60},
                [24] = {120, 0, 0},
                [25] = {0, 0, 0},
                [26] = {0, 0, 0},
                [32] = {-30, -55, -30},
                [33] = {-10, -80, -30},
                [34] = {-70, 0, 0},
                [35] = {0, 0, 0},
                [36] = {0, 0, 0},
                [5] = {0, 8, 0}
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },
        ['Rendido 3'] = {
            BonesRotation = {
                [22] = {0, -15, 70},
                [32] = {0, -10, -60},
                [23] = {80, -10, 130},
                [33] = {-80, -10, -130},
                [5] = {0, -20, 0}
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },
        ['Sosteniendo arma'] = {
            BonesRotation = {
                [23] = {-10, -100, 10},
                [24] = {120, 10, -50},
                [32] = {0, 0, 60},
                [33] = {0, -45, 35},
            },
            blockAttack = true,
            blockVehicle = true,
        },
        ['Sosteniendo arma 2'] = {
            BonesRotation = {
                [5] = {0, 0, 0},
                [22] = {80, 0, 0},
                [23] = {0, -160, 0},
                [32] = {0, 0, 70},
                [33] = {0, -10, 20},
                [34] = {-80, 0, 0},
            },
            blockAttack = true,
            blockVehicle = true,
        },
        ['Sosteniendo pistola'] = {
            BonesRotation = {
                [22] = {0, -30, -35},
                [23] = {20, -125, -10},
                [24] = {90, 40, -10},
                [32] = {-5, -70, 60},
                [33] = {-70, -90, -5},
            },
            blockAttack = true,
            blockVehicle = true,
        },
        ['Equipar máscara'] = {
            BonesRotation = {
                [22] = {0, -80, -5},
                [23] = {0, -125, 30},
                [24] = {160, 0, 0},
            },
            blockAttack = true,
        },
        ['Equipar gafas'] = {
            BonesRotation = {
                [5] = {10, 5, 0},
                [22] = {0, -80, -5},
                [23] = {0, -155, 50},
                [24] = {60, 0, 0},
                [32] = {0, -80, 5},
                [33] = {0, -155, -55},
                [34] = {-60, 0, 0},
            },
            blockAttack = true,
        },
        ['Equipar bolsa'] = {
            BonesRotation = {
                [22] = {0, -35, -30},
                [23] = {0, -140, -10},
                [32] = {0, -35, 30},
                [33] = {0, -140, 10},
            },
            blockAttack = true,
            blockJump = true,
        },
        ['Sostener escudo'] = {
            BonesRotation = {
                [201] = {0, 0, 0},
                [32] = {-80, -100, 13},
                [33] = {-10, -10, 80},
            },
            onDuck = {
                [201] = {0, 0, 0},
                [32] = {-100, -15, -25},
                [33] = {35, 50, 110},
                [34] = {-30, 0, 0},
            },
            blockVehicle = true,
        },
        ['Colocar casco'] = {
            BonesRotation = {
                [5] = {0, 20, 0},
                [22] = {0, -90, 0},
                [23] = {50, -170, 60},
                [24] = {0, 0, 0},
                [25] = {-40, 0, 0},
                [32] = {0, -110, 0},
                [33] = {0, -170, -55},
                [34] = {0, 0, 0},
                [35] = {40, 0, 0},
            },
            blockAttack = true,
            Sound = {
                File = 'capacete',
                MaxDistance = 10,
                Volume = 0.2,
            },
        },
        ['Sosteniendo portapapeles'] = {
            BonesRotation = {
                [5] = {0, 5, 0},
                [32] = {-10, -60, 20},
                [33] = {-30, -80, 0},
                [34] = {-120, 0, 0},
                [35] = {-40, 30, -10},
            },
            onDuck = {
                [5] = {0, -30, 0},
                [32] = {-10, -20, -5},
                [33] = {-40, -90, 0},
                [34] = {-140, 0, 0},
                [35] = {-40, 30, -10},
            },
            Object = {
                Model = 1933,
                Offset = {3, 0.23800001, 0.42500001, -0.017000001, -187.2, 100.8, -72},
            },
            blockJump = true,
        },
        ['Sosteniendo maletín'] = {
            BonesRotation = {},
            Object = {
                Model = 1934,
                Offset = {35, 0.17, -0.050999999, 0, -108, -43.200001, 21.6},
                Scale = 0.7,
            }
        },
        ['Sosteniendo ramo'] = {
            BonesRotation = {
                [32] = {30, -20, 60},
                [33] = {0, -90, 0},
                [34] = {-90, 0, 0},
                [35] = {-10, 0, 0},
            },
            onDuck = {
                [32] = {-90, -30, -10},
                [33] = {0, -90, 0},
                [34] = {-95, 30, 0},
                [35] = {-10, 0, 0},
            },
            Object = {
                Model = 325,
                Offset = {3, 0.034000002, 0.221, 0.034000002, 0, -230.39999, 0},
                Scale = 0.9,
            },
        },
 ['Sosteniendo Microfono'] = {
            BonesRotation = {
                [32] = {10, -40, 50},
                [33] = {0, -90, 0},
                [34] = {-90, 0, 0},
                [35] = {-10, 0, 0},
            },
            onDuck = {
                [32] = {-90, -30, -10},
                [33] = {0, -80, 10},
                [34] = {-95, 30, 0},
                [35] = {-10, 0, 0},
            },
            Object = {
                Model = 2966,
                Offset = {3, 0.064000002, 0.321, 0.07, 0, -249.39999, 0},
                Scale = 1.2,
            },
        },

        ['Sosteniendo paraguas'] = {
            -- Misma lógica de brazo/manos que «Sosteniendo ramo» (huesos + objeto en mano).
            BonesRotation = {
                [32] = {30, -20, 60},
                [33] = {0, -90, 0},
                [34] = {-90, 0, 0},
                [35] = {-10, 0, 0},
            },
            onDuck = {
                [32] = {-90, -30, -10},
                [33] = {0, -90, 0},
                [34] = {-95, 30, 0},
                [35] = {-10, 0, 0},
            },
            Object = {
                Model = 14864,
                Offset = {3, -0.068000004, 0.23800001, 0.017000001, 0, -244.8, 0},
                Scale = 0.9,
            },
            blockJump = true,
            blockVehicle = true,
        },
        ['Sosteniendo tabla surf'] = {
            BonesRotation = {
                [32] = {30, -20, 40},
                [33] = {0, -60, 30},
                [34] = {-130, 0, 0}
            },
            Object = {
                Model = 2404,
                Offset = {3, 0.017000001, 0.102, 0.23800001, 64.800003, -180, -14.4},
                Scale = 0.7,
            },
            blockDuck = true,
            blockJump = true,
            blockVehicle = true,
        },
        ['Sosteniendo caja'] = {
            BonesRotation = {
                [22] = {60, -30, -70},
                [23] = {-10, -70, -50},
                [24] = {160, 0, 0},
                [25] = {0, -10, 0},
                [32] = {-60, -40, 70},
                [33] = {10, -70, 50},
                [34] = {-160, 0, 0},
                [35] = {0, -10, 0},
            },
            onDuck = {
                [22] = {60, -30, 0},
                [23] = {-10, -70, -50},
                [24] = {160, 0, 0},
                [25] = {0, -10, 0},
                [32] = {-60, -40, 0},
                [33] = {10, -70, 50},
                [34] = {-160, 0, 0},
                [35] = {0, -10, 0},
            },
            Object = {
                Model = 2912,
                Offset = {3, 0, 0.391, 0, 0, 115.2, 7.1999998},
                Scale = 0.5,

            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },
        ['Sosteniendo paca'] = {
            -- Misma postura que «Sosteniendo caja»; modelo 1578 (paca GTA). Ajusta Offset/Scale si hace falta.
            BonesRotation = {
                [22] = {60, -30, -70},
                [23] = {-10, -70, -50},
                [24] = {160, 0, 0},
                [25] = {0, -10, 0},
                [32] = {-60, -40, 70},
                [33] = {10, -70, 50},
                [34] = {-160, 0, 0},
                [35] = {0, -10, 0},
            },
            onDuck = {
                [22] = {60, -30, 0},
                [23] = {-10, -70, -50},
                [24] = {160, 0, 0},
                [25] = {0, -10, 0},
                [32] = {-60, -40, 0},
                [33] = {10, -70, 50},
                [34] = {-160, 0, 0},
                [35] = {0, -10, 0},
            },
            Object = {
                Model = 1578,
                -- bone 3 + pos (ox,oy,oz) + rot; +ox acerca al centro/derecha (corrige “muy a la izquierda”). Basado en Sosteniendo caja.
                Offset = {3, 0.08, 0.38, -0.06, -2, 112, 8},
                Scale = 1.0,
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },

        ['Silbar'] = {
            BonesRotation = {
                [32] = {-90, -70, 0},
                [33] = {10, 30, 125},
            },
            Sound = {
                File = 'assobio',
                MaxDistance = 50,
            },
        },
        ['Sosteniendo cámara'] = {
            BonesRotation = {
                [22] = {0, -60, 0},
                [23] = {80, -90, 80},
                [24] = {80, 30, 0},
                [32] = {0, -85, 10},
                [33] = {-70, -100, -20},
            },
            onDuck = {
                [22] = {0, -80, 0},
                [23] = {80, -70, 80},
                [24] = {90, 30, 0},
                [32] = {0, 0, 10},
                [33] = {-70, -100, -20},
                [34] = {-20, 0, 0},
            },
            Object = {
                Model = 367,
                Offset = {3, 0.30599999, 0.289, -0.119, 100.8, 151.2, -64.800003},
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        }
    },

    ['Interacciones'] = {
        ['Triste'] = {
            BonesRotation = {
                [5] = {0, 20, 0}
            }
        },
        ['Pensativo 2'] = {
            BonesRotation = {
                [5] = {0, 8, 0},
                [32] = {0, -110, 25},
                [33] = {0, -100, 0},
                [22] = {60, -95, -30},
                [23] = {8, -135, 8}
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
        },

        ['Santo'] = {
            BonesRotation = {
                [32] = {0, -60, 60},
                [33] = {0, -60, 20},
                [34] = {-100, 0, 0},
                [22] = {0, -40, -60},
                [23] = {0, -70, -30},

            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
            blockDuck = true,
        },

        ['Meditando'] = {
            BonesRotation = {
                [22] = {30, -60, -45},
                [23] = {20, -60, 40},
                [24] = {-220, 0, 0},
                [32] = {-30, -60, 45},
                [33] = {20, -60, -40},
                [34] = {-220, 0, 0},
            },
            blockAttack = true,
            blockJump = true,
            blockVehicle = true,
            blockDuck = true,
        },
    }
}

-- Legacy: se mantiene por compatibilidad, pero ahora los IFP se cargan
-- automáticamente desde los <file src="assets/ifp/*.ifp" /> en meta.xml.
IFPS = {
	"abdominal",
	"breakdance1",
	"breakdance2",
	"continencia",
	"flexao",
	"fortnite1",
	"fortnite2",
	"fortnite3",
	"newAnims",
	"render",
    "sex",
    "anims",
    "guitarra",
    "NewAnims22", 
    "custom",
     "Matrimonio",
     "revisando",
     "dembow01",
     "dembow02",
     "bailesSALSAcouple",
    "ncrp_animations",
    "2026",
    "celebration",
    "roll",
    "violao",
    "mtabrasil",
}

local function buildCoupleDanceIndex()
    config.CoupleDancesByCmd = {}
    if type(config.CoupleDances) ~= "table" then
        return
    end
    for coupleId, entry in pairs(config.CoupleDances) do
        if entry.maleCmd then
            config.CoupleDancesByCmd[entry.maleCmd] = { id = coupleId, role = "male", data = entry }
        end
        if entry.femaleCmd then
            config.CoupleDancesByCmd[entry.femaleCmd] = { id = coupleId, role = "female", data = entry }
        end
    end
end
buildCoupleDanceIndex()

function getCoupleDanceInfoByCmd(cmd)
    if not cmd or type(config.CoupleDancesByCmd) ~= "table" then
        return nil
    end
    return config.CoupleDancesByCmd[cmd]
end

--- Aplica setPedAnimation sin desplazamiento por root motion (evita atravesar paredes).
function applyPedAnimation(ped, anim)
    if not isElement(ped) then
        return false
    end
    setElementCollisionsEnabled(ped, true)
    if anim == nil or (type(anim) == "table" and anim[1] == nil and anim[2] == nil) then
        return setPedAnimation(ped, nil)
    end
    if type(anim) ~= "table" then
        return setPedAnimation(ped, anim)
    end
    local time = tonumber(anim[3]) or -1
    local loop = anim[4] ~= false
    local interruptable = anim[6] ~= false
    local freezeLastFrame = anim[7] == true
    return setPedAnimation(ped, anim[1], anim[2], time, loop, false, interruptable, freezeLastFrame)
end

Ossos = {
    0, 1, 2, 3, 4, 5, 6, 7, 8, 21,--NO TOCAR
    22, 23, 24, 25, 26, 31, 32, 33,--NO TOCAR
    34, 35, 36, 41, 42, 43, 44, 51, --NO TOCAR
    52, 53, 54, 201, 301, 302 --NO TOCAR
}
--[[ crp_ia_npc — cliente: target + animaciones de caja fuerte ]]

local ST = Config.SafeTarget or {}
local DOOR_PROFILE = ST.doorProfile or "crp_ia_npc_safe_door"
local MONEY_PROFILE = ST.moneyProfile or "crp_ia_npc_safe_money"

local function registerProfiles()
    local res = getResourceFromName("cr_target")
    if not res or getResourceState(res) ~= "running" then
        return false
    end
    if not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return false
    end

    -- Opciones en la PUERTA: abrir y tomar (los fajos 1212 son muy difíciles de apuntar)
    exports.cr_target:registerTargetProfile(DOOR_PROFILE, {
        label = "Caja fuerte",
        subtitle = "Llave del negocio / dinero",
        headerIcon = "icon_info",
        maxDistance = ST.maxDistance or 3.2,
        options = {
            {
                id = "abrir_caja",
                label = "Abrir caja",
                description = "Usar la llave universal de este negocio",
                icon = "icon_chevron",
            },
            {
                id = "tomar_fajo",
                label = "Tomar fajo",
                description = "Recoger $10.000.000 en dinero sucio",
                icon = "icon_chevron",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    })

    exports.cr_target:registerTargetProfile(MONEY_PROFILE, {
        label = "Dinero de la caja",
        subtitle = "Fajo de dinero sucio",
        headerIcon = "icon_info",
        maxDistance = ST.maxDistance or 3.2,
        options = {
            {
                id = "tomar_fajo",
                label = "Tomar fajo",
                description = "Recoger $10.000.000 en dinero sucio",
                icon = "icon_chevron",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    })

    local MD = Config.MedicalAssist or {}
    local DOWNED_PROFILE = MD.downedProfile or "crp_ia_npc_downed"
    exports.cr_target:registerTargetProfile(DOWNED_PROFILE, {
        label = "Herido",
        subtitle = "Requiere asistencia SURA",
        headerIcon = "icon_info",
        maxDistance = 3.5,
        options = {
            {
                id = "reanimar",
                label = "Reanimar",
                description = "Aplicar RCP y estabilizar (SURA)",
                icon = "icon_chevron",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    })
    return true
end

local function tryRegister()
    if registerProfiles() then
        return
    end
    setTimer(tryRegister, 500, 1)
end

addEventHandler("onClientResourceStart", resourceRoot, tryRegister)
addEventHandler("onClientResourceStart", root, function(res)
    if getResourceName(res) == "cr_target" then
        setTimer(tryRegister, 300, 1)
    end
end)

------------------------------------------------------------
-- Animaciones (caja en el piso) — APIs solo cliente (sin player)
------------------------------------------------------------

local animToken = 0

local function clearSafeAnim()
    if not isElement(localPlayer) then
        return
    end
    setPedAnimation(localPlayer)
    toggleAllControls(true)
    toggleControl("chatbox", true)
end

addEvent("crp_ia_npc:safeAnim", true)
addEventHandler("crp_ia_npc:safeAnim", resourceRoot, function(kind, durationMs)
    animToken = animToken + 1
    local token = animToken
    durationMs = tonumber(durationMs) or 2000

    toggleAllControls(false)
    toggleControl("chatbox", true)

    -- Agacharse / manipular objeto bajo (caja en el piso)
    setPedAnimation(localPlayer, "BOMBER", "BOM_Plant", -1, true, false, false, false)

    setTimer(function()
        if token ~= animToken then
            return
        end
        clearSafeAnim()
    end, durationMs, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, clearSafeAnim)

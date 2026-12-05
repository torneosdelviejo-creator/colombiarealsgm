--[[ Permisos colocar/retirar macetas — sync con admin/duda.lua ALLOWED_ADMIN_GROUPS ]]

AlfombraPermissions = AlfombraPermissions or {}

local function getAdminGroups()
    if Config and type(Config.MacetaAdminGroups) == "table" and #Config.MacetaAdminGroups > 0 then
        return Config.MacetaAdminGroups
    end
    return {
        "Desarrollador",
        "Administrador",
        "EncargadoSupremo",
        "EncargadodeStaff",
    }
end

function AlfombraPermissions.canManageMacetas(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end

    local account = getPlayerAccount(player)
    if not account or isGuestAccount(account) then
        return false
    end

    local accObject = "user." .. getAccountName(account)
    for _, groupName in ipairs(getAdminGroups()) do
        local group = aclGetGroup(groupName)
        if group and isObjectInACLGroup(accObject, group) then
            return true
        end
    end

    return false
end

function AlfombraPermissions.isMacetaManageAction(optionId)
    optionId = tostring(optionId or ""):lower()
    return optionId == "colocar_maceta" or optionId == "retirar_maceta"
end

function AlfombraPermissions.denyManageMacetas(player)
    local msg = (Config and Config.MacetaAdminDeniedMessage)
        or "Solo el alto mando puede colocar o retirar macetas."
    if AlfombraMacetas and AlfombraMacetas.notifyPlayer then
        AlfombraMacetas.notifyPlayer(player, "Alfombra", msg, "error")
    elseif isElement(player) then
        outputChatBox(msg, player, 255, 80, 80)
    end
    return false, "no_permission"
end

function canPlayerManageMacetas(player)
    return AlfombraPermissions.canManageMacetas(player)
end

local function syncManageFlag(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    setElementData(player, "cr_alfombra:canManageMacetas", AlfombraPermissions.canManageMacetas(player), true)
end

addEventHandler("onPlayerLogin", root, function()
    syncManageFlag(source)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player")) do
        syncManageFlag(player)
    end
end)

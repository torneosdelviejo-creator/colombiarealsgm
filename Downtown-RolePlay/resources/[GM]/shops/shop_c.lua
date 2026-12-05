--[[
Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay
]]

local currentShop = false
local shopCache = {}
local SHOP_MAX_DIST = 5
local lastShopClickTick = 0

local function isResourceRunning(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

local function hasMedicoIlegalId(ped)
    -- MTA: getElementData inexistente devuelve false (NO nil). Nunca usar ~= nil.
    local id = getElementData(ped, "medico_ilegal:id")
    return id and id ~= true and id ~= false
end

local function isMedicoIlegalPed(ped)
    if not isElement(ped) or getElementType(ped) ~= "ped" then
        return false
    end
    if not hasMedicoIlegalId(ped) then
        return false
    end
    -- Si también es tienda, gana la tienda.
    if getElementData(ped, "crp_shop:npc") == true then
        return false
    end
    if tonumber(getElementData(ped, "shopID")) then
        return false
    end
    return true
end

local function isShopPed(ped)
    if not isElement(ped) or getElementType(ped) ~= "ped" then
        return false
    end
    if getElementData(ped, "crp_shop:npc") == true then
        return true
    end
    if tonumber(getElementData(ped, "shopID")) then
        return true
    end
    return false
end

local function getShopPedFromRay(worldX, worldY, worldZ)
    if not worldX then
        return nil
    end

    local cx, cy, cz = getCameraMatrix()
    local hit, _, _, _, hitElement = processLineOfSight(
        cx, cy, cz, worldX, worldY, worldZ,
        true, false, true, true, false, false, false, false, localPlayer
    )

    if hit and isShopPed(hitElement) then
        return hitElement
    end

    return nil
end

local function resolveShopClickTarget(clickedElement, worldX, worldY, worldZ)
    -- Primero tienda; el médico ilegal no debe bloquear shops.
    if isShopPed(clickedElement) then
        return clickedElement
    end

    if isMedicoIlegalPed(clickedElement) then
        return nil
    end

    return getShopPedFromRay(worldX, worldY, worldZ)
end

local UI_BLOCK_FLAGS = {
    "crp_inventory:visible",
    "login:visible",
    "selector:visible",
    "accesorios:configOpen",
    "paintball:uiOpen",
    "crp_ruleta_sobres:visible",
    "medico_ilegal:uiOpen",
}

local function isOtherUiBlocking()
    if type(isShopPanelOpen) == "function" and isShopPanelOpen() then
        return true
    end
    if type(getShopPanelCloseTick) == "function" and (getTickCount() - getShopPanelCloseTick()) < 450 then
        return true
    end

    for _, flag in ipairs(UI_BLOCK_FLAGS) do
        if getElementData(localPlayer, flag) then
            return true
        end
    end

    -- Cursor visible = casi siempre hay otro panel DX/GUI encima del mundo.
    if isCursorShowing() then
        return true
    end

    if isResourceRunning("gui") then
        local ok, showing = pcall(function() return exports.gui:getShowing() end)
        if ok and showing then
            return true
        end
    end

    if isResourceRunning("crp_recompensas") then
        local ok, open = pcall(function() return exports.crp_recompensas:isPanelOpen() end)
        if ok and open then
            return true
        end
    end

    if isResourceRunning("Phone") then
        local ok, open = pcall(function() return exports.Phone:isPhoneOpen() end)
        if ok and open then
            return true
        end
    end

    return false
end

local function canInteractWithShopPed(ped)
    if not isShopPed(ped) then
        return false
    end

    local px, py, pz = getElementPosition(localPlayer)
    local nx, ny, nz = getElementPosition(ped)
    if getDistanceBetweenPoints3D(px, py, pz, nx, ny, nz) > SHOP_MAX_DIST then
        return false
    end
    if getElementDimension(localPlayer) ~= getElementDimension(ped) then
        return false
    end
    if getElementInterior(localPlayer) ~= getElementInterior(ped) then
        return false
    end

    return true
end

local function openShopInterface(items, shopName, configuration)
    if type(openShopPanel) == "function" then
        openShopPanel(items, shopName or "", configuration or "")
        return true
    end

    if isResourceRunning("gui") then
        local ok = pcall(function()
            exports.gui:updateShopContent(items, (shopName ~= "" and shopName) or "Tienda")
            exports.gui:show("shop", true, false, true)
        end)
        if ok then
            return true
        end
    end

    outputChatBox("No se pudo abrir la tienda. Reinicia shops-interfaz.", 255, 80, 80)
    return false
end

local function hideLegacyGuiShop()
    if not isResourceRunning("gui") then
        return
    end
    pcall(function()
        if exports.gui:getShowing() == "shop" then
            exports.gui:hide()
        end
    end)
end

addEvent("shops:sync", true)
addEventHandler("shops:sync", resourceRoot, function(id, content)
    shopCache[id] = content
end)

addEvent("shops:clear", true)
addEventHandler("shops:clear", resourceRoot, function(id)
    if id then
        shopCache[id] = nil
    end
    if not id or currentShop == id then
        hideLegacyGuiShop()
    end
end)

addEvent("shops:open", true)
addEventHandler("shops:open", resourceRoot, function(configuration)
    local c = shopCache[configuration] or shop_configurations[configuration] or {}
    local items = {}

    for key, value in ipairs(c) do
        value.originalIndex = key
        table.insert(items, value)
    end

    if openShopInterface(items, c.name or "", configuration) then
        triggerServerEvent("shops:opened", localPlayer)
        currentShop = configuration
    else
        triggerServerEvent("shops:close", localPlayer)
    end
end)

addCommandHandler("cleartienda", function()
    triggerServerEvent("shops:close", localPlayer)
end)

local function requestShopOpen(ped)
    if isOtherUiBlocking() then
        return
    end

    local shopID = tonumber(getElementData(ped, "shopID"))
    if not shopID then
        return
    end

    local now = getTickCount()
    if now - lastShopClickTick < 350 then
        return
    end
    lastShopClickTick = now

    triggerServerEvent("shops:requestOpen", localPlayer, shopID)
end

addEventHandler("onClientClick", root, function(button, state, _, _, worldX, worldY, worldZ, clickedElement)
    if button ~= "left" or state ~= "down" or getPedOccupiedVehicle(localPlayer) then
        return
    end

    if isOtherUiBlocking() then
        return
    end

    local ped = resolveShopClickTarget(clickedElement, worldX, worldY, worldZ)
    if not canInteractWithShopPed(ped) then
        return
    end

    requestShopOpen(ped)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    hideLegacyGuiShop()
end)

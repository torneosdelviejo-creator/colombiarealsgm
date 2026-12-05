--[[
  Zona segura — aviso inferior en el sistema visual de Colombia Reals.
]]

local safeCols = {}
local weaponEnforceActive = false
local panelClosed = false
local panelVisible = false
local panelAlpha = 0
local renderActive = false

local function isInSafeZone()
    return next(safeCols) ~= nil
end

local function isLocalPlayerInvolved(element)
    if element == localPlayer then
        return true
    end
    if isElement(element) and getElementType(element) == "vehicle" then
        local maxPass = getVehicleMaxPassengers(element) or 0
        for seat = 0, maxPass do
            if getVehicleOccupant(element, seat) == localPlayer then
                return true
            end
        end
    end
    return false
end

local zonas_seguras = {
    { 1411.65, -1773.84, 0, 150, 195, 200 },
    { 2065.99, -1837.81, 0, 150, 170, 200 },
    { 1166.19, -1437.92, 0, 170, 180, 100 },
    { 997.88, -1050.21, 0, 120, 80, 100 },
    { 1606.80, -1213.66, 0, 300, 200, 250 },
    { 1693.05, -1394.34, 12.61, 140, 120, 120 },
}
local function cancelarDano(attacker)
    if isElement(attacker) and getElementType(attacker) == "player" then
        cancelEvent()
    end
end

local function setToggleControlsPlayer(state)
    toggleControl("fire", state)
    toggleControl("next_weapon", state)
    toggleControl("previous_weapon", state)
    toggleControl("aim_weapon", state)
    toggleControl("action", state)
    toggleControl("vehicle_fire", state)
    toggleControl("vehicle_secondary_fire", state)
end

local function enforceSafeZoneWeapons()
    if not isInSafeZone() then
        return
    end
    setPedWeaponSlot(localPlayer, 0)
    if isPedDoingGangDriveby(localPlayer) then
        setPedDoingGangDriveby(localPlayer, false)
    end
    setToggleControlsPlayer(false)
end

local function onSafeZonePreRender()
    enforceSafeZoneWeapons()
end

local function closeChipRect()
    local L = SafeZoneUI.layout()
    return L.closeX, L.closeY, L.closeS, L.closeS
end

local function renderSafeZonePanel()
    if not panelVisible or panelAlpha < 4 then
        return
    end

    local L = SafeZoneUI.layout()
    local COL = SafeZoneUI.colors()
    local alpha = math.floor(panelAlpha)
    local s = L.w / 420

    SafeZoneUI.plate("panel", L.x, L.y, L.w, L.h, alpha)

    local barW = math.max(2, 3 * s)
    dxDrawRectangle(L.x + 16 * s, L.y + 18 * s, barW, 22 * s, SafeZoneUI.rgba(COL.accent, alpha), true)


    local textX = L.x + 56 * s
    local textW = L.closeX - textX - 10 * s
    SafeZoneUI.text("ZONA SEGURA", textX, L.y + 14 * s, textW, 24 * s, SafeZoneUI.rgba(COL.text, alpha), SafeZoneUI.font("title"), "left")
    SafeZoneUI.text("Daño y armas desactivados", textX, L.y + 38 * s, textW, 16 * s, SafeZoneUI.rgba(COL.muted, alpha), SafeZoneUI.font("small"), "left")
    SafeZoneUI.text("PROTECCION ACTIVA", textX, L.y + 58 * s, textW, 16 * s, SafeZoneUI.rgba(COL.green, alpha), SafeZoneUI.font("small"), "left")

    local hovered = SafeZoneUI.isMouseIn(L.closeX, L.closeY, L.closeS, L.closeS)
    SafeZoneUI.plate(hovered and "close_hot" or "close", L.closeX, L.closeY, L.closeS, L.closeS, alpha)
    local pad = 6 * s
    SafeZoneUI.icon("close", L.closeX + pad, L.closeY + pad, L.closeS - pad * 2, L.closeS - pad * 2, SafeZoneUI.rgba(hovered and COL.text or COL.muted, alpha))
end

local function onPanelRender()
    if panelVisible then
        panelAlpha = math.min(255, panelAlpha + 18)
    else
        panelAlpha = math.max(0, panelAlpha - 22)
        if panelAlpha <= 0 and renderActive then
            removeEventHandler("onClientRender", root, onPanelRender)
            renderActive = false
        end
    end
    renderSafeZonePanel()
end

local function ensureRenderHandler()
    if renderActive then
        return
    end
    renderActive = true
    addEventHandler("onClientRender", root, onPanelRender, false, "low")
end

local function showPanel()
    if panelClosed then
        return
    end
    panelVisible = true
    SafeZoneUI.loadFonts()
    ensureRenderHandler()
end

local function hidePanel()
    panelVisible = false
    ensureRenderHandler()
end

local function enterSafeZone()
    enforceSafeZoneWeapons()
    panelClosed = false
    removeEventHandler("onClientPlayerDamage", localPlayer, cancelarDano)
    addEventHandler("onClientPlayerDamage", localPlayer, cancelarDano)
    if not weaponEnforceActive then
        weaponEnforceActive = true
        addEventHandler("onClientPreRender", root, onSafeZonePreRender)
    end
    showPanel()
end

local function leaveSafeZone()
    setToggleControlsPlayer(true)
    panelClosed = false
    removeEventHandler("onClientPlayerDamage", localPlayer, cancelarDano)
    if weaponEnforceActive then
        weaponEnforceActive = false
        removeEventHandler("onClientPreRender", root, onSafeZonePreRender)
    end
    hidePanel()
end

local function onColShapeHitSafe(hitElement)
    if not isLocalPlayerInvolved(hitElement) then
        return
    end
    if safeCols[source] then
        return
    end
    local wasInZone = isInSafeZone()
    safeCols[source] = true
    if not wasInZone then
        enterSafeZone()
    end
end

local function onColShapeLeaveSafe(hitElement)
    if not isLocalPlayerInvolved(hitElement) then
        return
    end
    if not safeCols[source] then
        return
    end
    safeCols[source] = nil
    if not isInSafeZone() then
        leaveSafeZone()
    end
end

local function crearZonasSeguras()
    for _, zona in ipairs(zonas_seguras) do
        local col = createColCuboid(zona[1], zona[2], zona[3], zona[4], zona[5], zona[6])
        createRadarArea(zona[1], zona[2], zona[4], zona[5], 0, 255, 0, 0)
        addEventHandler("onClientColShapeHit", col, onColShapeHitSafe)
        addEventHandler("onClientColShapeLeave", col, onColShapeLeaveSafe)
    end
end

addEventHandler("onClientClick", root, function(button, state)
    if button ~= "left" or state ~= "down" or not panelVisible or panelClosed then
        return
    end
    local cx, cy, cw, ch = closeChipRect()
    if SafeZoneUI.isMouseIn(cx, cy, cw, ch) then
        panelClosed = true
        hidePanel()
    end
end)

addEventHandler("onClientPlayerWeaponSwitch", localPlayer, function()
    enforceSafeZoneWeapons()
end)

addEventHandler("onClientPlayerVehicleEnter", localPlayer, function()
    if isInSafeZone() then
        enterSafeZone()
    end
end)

addEventHandler("onClientPlayerWeaponFire", localPlayer, function()
    if isInSafeZone() then
        cancelEvent()
        enforceSafeZoneWeapons()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    SafeZoneUI.screenW, SafeZoneUI.screenH = guiGetScreenSize()
    SafeZoneUI.loadFonts()
    crearZonasSeguras()
end)

addEventHandler("onClientResourceStart", resourceRoot,
    function()
        setDevelopmentMode(true)
    end
)

addEventHandler("onClientRestore", root, function()
    SafeZoneUI.screenW, SafeZoneUI.screenH = guiGetScreenSize()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if isInSafeZone() then
        setToggleControlsPlayer(true)
        removeEventHandler("onClientPlayerDamage", localPlayer, cancelarDano)
    end
    if weaponEnforceActive then
        removeEventHandler("onClientPreRender", root, onSafeZonePreRender)
        weaponEnforceActive = false
    end
end)

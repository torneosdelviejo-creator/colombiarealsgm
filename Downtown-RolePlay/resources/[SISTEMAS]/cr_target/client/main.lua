--[[ crp_target — interacción con ojo para todos los jugadores ]]

local CFG = Config or {}
local UI = CFG.UI or {}
local UI_COL = UI.colors or {}

local defaultDist = CFG.InteractDistance or 5.0
local PERF = CFG.Performance or {}

local profilesByToken = {}
local profilesByModelId = {}
local profilesByParentModel = {}

local closeMenu
local openMenuFor
local isTargetInputActive
local tryOpenTargetMenu
local syncTargetClickHandler

local function rebuildProfileCaches()
    profilesByToken = {}
    profilesByModelId = {}
    profilesByParentModel = {}
    for profileId, def in pairs(CFG.Targets or {}) do
        if def.modelToken then
            profilesByToken[tostring(def.modelToken):lower()] = { profileId, def }
        end
        if def.customModelId then
            profilesByModelId[tonumber(def.customModelId)] = { profileId, def }
        end
        if def.parentModelId then
            profilesByParentModel[tonumber(def.parentModelId)] = { profileId, def }
        end
    end
end
rebuildProfileCaches()

local function getProfileDefinition(profileId)
    local targets = CFG.Targets or {}
    return targets[tostring(profileId or ""):lower()]
end

local MACETA_WEED_OPTIONS = {
    plantar = true,
    regar = true,
    cultivar = true,
}

local function getMacetaMaxStage()
    -- Misma cantidad de etapas que cr_alfombra_macetas Config.PlantGrowthStages
    return 3
end

-- Filtra opciones según el estado real de la maceta (element data sincronizado).
local function filterMacetaStateOptions(element, options)
    if not isElement(element) then
        return options, nil
    end

    local hasPlant = getElementData(element, "cr_maceta:hasPlant") == true
    local needsWater = getElementData(element, "cr_maceta:needsWater") == true
    local readyHarvest = getElementData(element, "cr_maceta:readyToHarvest") == true
    local stage = tonumber(getElementData(element, "cr_maceta:plantStage")) or 0
    local maxStage = getMacetaMaxStage()

    local allowPlant = not hasPlant
    local allowWater = hasPlant and needsWater
    local allowHarvest = hasPlant and readyHarvest and stage >= maxStage

    local filtered = {}
    for _, opt in ipairs(options or {}) do
        local id = opt.id
        if id == "cerrar" then
            filtered[#filtered + 1] = opt
        elseif id == "plantar" and allowPlant then
            filtered[#filtered + 1] = opt
        elseif id == "regar" and allowWater then
            filtered[#filtered + 1] = opt
        elseif id == "cultivar" and allowHarvest then
            filtered[#filtered + 1] = opt
        elseif id ~= "plantar" and id ~= "regar" and id ~= "cultivar" then
            filtered[#filtered + 1] = opt
        end
    end

    local subtitle
    if not hasPlant then
        subtitle = "Vacía · planta una semilla"
    elseif needsWater then
        subtitle = "Necesita agua · etapa " .. tostring(stage)
    elseif readyHarvest then
        subtitle = "Lista para cultivar"
    elseif stage >= maxStage then
        subtitle = "Madurando · espera un momento"
    else
        subtitle = "Creciendo · etapa " .. tostring(stage) .. "/" .. tostring(maxStage)
    end

    return filtered, subtitle
end

local function isWeedWorkHoursActive()
    return not WeedWorkHours or WeedWorkHours.isActive()
end

local function filterWeedWorkHourOptions(profileId, options)
    if isWeedWorkHoursActive() then
        return options, nil
    end

    local filtered = {}
    for _, opt in ipairs(options or {}) do
        local id = opt.id
        local blocked = (profileId == "maceta" and MACETA_WEED_OPTIONS[id])
            or (profileId == "mesa_porro" and id == "armar_porro")
        if not blocked or id == "cerrar" then
            filtered[#filtered + 1] = opt
        end
    end
    local subtitle = WeedWorkHours and WeedWorkHours.getSubtitle and WeedWorkHours.getSubtitle()
        or "Fuera del horario permitido (Colombia)."
    return filtered, subtitle
end

local targetMode = false
local targetGraceUntil = 0
local exitGraceTimer = nil
local lastOpenAttemptTick = 0
local lastTargetElement = nil
local lastTargetProfileId = nil
local lastTargetTick = 0

local hoverElement = nil
local hoverProfileId = nil
local menuOpen = false
local menuHoverId = nil
local menuIgnoreClickUntil = 0
local renderAttached = false
local hudRenderAttached = false
local menuClickAttached = false
local targetClickAttached = false
local combatSuppressed = false
local combatGuardAttached = false
local BIND_KEY = tostring(PERF.bindKey or "lalt"):lower()
local function getProximityScanR()
    return tonumber(PERF.proximityScanRadius) or 10
end
local menu = {
    x = 0,
    y = 0,
    anchorX = 0,
    anchorY = 0,
    element = nil,
    profileId = nil,
    title = "",
    subtitle = "",
    headerIcon = "alfombra",
    closeRect = nil,
    rows = {},
}

local function isAltHeld()
    return getKeyState("lalt") or getKeyState("ralt")
end

local function isBindKey(key)
    local bind = tostring(PERF.bindKey or "lalt"):lower()
    key = tostring(key or ""):lower()
    if key == bind then
        return true
    end
    if bind == "lalt" and key == "ralt" then
        return true
    end
    return false
end

-- Solo bloquear golpe/disparo durante ALT o menú target (no aim_weapon permanente).
local COMBAT_CONTROLS = {
    "fire", "action",
}

local function shouldBlockCombat()
    if PERF.altDisableCombat == false and PERF.altDisableFire ~= true then
        return false
    end
    if getPedOccupiedVehicle(localPlayer) then
        return false
    end
    return menuOpen or isTargetInputActive()
end

local function setCombatEnabled(enabled)
    if PERF.altDisableCombat == false and PERF.altDisableFire ~= true then
        return
    end
    local on = enabled == true
    for _, ctrl in ipairs(COMBAT_CONTROLS) do
        toggleControl(ctrl, on)
    end
end

local function forceCombatBlocked()
    if not isElement(localPlayer) then
        return
    end
    for _, ctrl in ipairs(COMBAT_CONTROLS) do
        toggleControl(ctrl, false)
        setPedControlState(localPlayer, ctrl, false)
    end
end

local syncCombatGuard
local onCombatGuard

local function syncCombatState()
    if shouldBlockCombat() then
        forceCombatBlocked()
        combatSuppressed = true
    elseif combatSuppressed then
        setCombatEnabled(true)
        combatSuppressed = false
    end
    if syncCombatGuard then
        syncCombatGuard()
    end
end

onCombatGuard = function()
    if shouldBlockCombat() then
        forceCombatBlocked()
        combatSuppressed = true
    elseif combatSuppressed then
        setCombatEnabled(true)
        combatSuppressed = false
        syncCombatGuard()
    end
end

syncCombatGuard = function()
    local need = combatSuppressed or menuOpen or targetMode or (getTickCount() <= (targetGraceUntil or 0))
    if need and not combatGuardAttached then
        addEventHandler("onClientPreRender", root, onCombatGuard, true, "high+999")
        combatGuardAttached = true
    elseif not need and combatGuardAttached then
        removeEventHandler("onClientPreRender", root, onCombatGuard)
        combatGuardAttached = false
    end
end

local function onCombatKey(key, press)
    if not press then
        return
    end
    if key ~= "mouse1" or not shouldBlockCombat() then
        return
    end
    cancelEvent()
    if not menuOpen then
        tryOpenTargetMenu()
    end
end

local function onCombatWeaponFire()
    if shouldBlockCombat() then
        cancelEvent()
    end
end

local function clearHover()
    hoverElement = nil
    hoverProfileId = nil
end

-- Layout escalado en tiempo real (base 1920x1080)
local L = {
    scale = 1,
    menuW = 320,
    rowW = 292,
    rowInset = 14,
    rowH = 64,
    rowGap = 6,
    headerH = 36,
    headerHSub = 52,
    footerH = 0,
    pad = 14,
    margin = 12,
    iconBox = 40,
    iconSize = 24,
    headerIconSize = 28,
    headerCircle = 44,
    eyeSize = 30,
    pickRadius = 80,
    menuOffset = 14,
    rowIconPad = 12,
    textGap = 8,
    chevronSize = 16,
    chevronInset = 28,
    closeBtn = 28,
    closeBtnDraw = 20,
    infoIcon = 14,
    accentBarW = 3,
    accentPointerW = 10,
    accentPointerH = 12,
    labelTop = 14,
    descTop = 34,
    headerTop = 16,
    titleTop = 18,
    subtitleTop = 42,
    footerIconPad = 8,
    footerTextPad = 18,
    _sw = 0,
    _sh = 0,
}

local function sc(v)
    return math.max(1, math.floor(v * L.scale + 0.5))
end

local function col(name, r, g, b, a)
    local c = UI_COL[name]
    if type(c) == "table" then
        return tocolor(c[1], c[2], c[3], c[4] or (a or 255))
    end
    return tocolor(r or 255, g or 255, b or 255, a or 255)
end

local function getScreen()
    return guiGetScreenSize()
end

local function calcUiScale(sw, sh)
    local bw = UI.baseWidth or 1920
    local bh = UI.baseHeight or 1080
    local s = math.min(sw / bw, sh / bh)
    return math.max(UI.scaleMin or 0.72, math.min(UI.scaleMax or 1.35, s))
end

local function applyLayoutScale(s)
    L.scale = s
    L.menuW = sc(UI.menuW or 340)
    L.headerH = sc(46)
    L.botH = sc(14)
    L.cut = sc(18)
    L.closeSize = sc(26)
    L.rowW = sc(312)
    L.rowH = sc(UI.rowH or 40)
    L.rowGap = sc(UI.rowGap or 6)
    L.rowInset = math.max(0, math.floor((L.menuW - L.rowW) / 2))
    L.headerHSub = L.headerH
    L.footerH = 0
    L.pad = sc(UI.pad or 14)
    L.margin = sc(UI.margin or 12)
    L.iconBox = sc(UI.iconBox or 40)
    L.iconSize = sc(UI.iconSize or 24)
    L.headerIconSize = sc(UI.headerIconSize or 28)
    L.headerCircle = sc(UI.headerCircle or 44)
    L.eyeSize = sc(CFG.EyeSize or 30)
    L.pickRadius = sc(UI.pickRadius or 80)
    L.menuOffset = sc(UI.menuOffset or 14)
    L.rowIconPad = sc(12)
    L.textGap = sc(8)
    L.chevronSize = sc(16)
    L.chevronInset = sc(28)
    L.closeBtn = sc(28)
    L.closeBtnDraw = sc(20)
    L.infoIcon = sc(14)
    L.accentBarW = sc(3)
    L.accentPointerW = sc(10)
    L.accentPointerH = sc(12)
    L.labelTop = sc(14)
    L.descTop = sc(34)
    L.headerTop = sc(16)
    L.titleTop = sc(18)
    L.subtitleTop = sc(42)
    L.footerIconPad = sc(8)
    L.footerTextPad = sc(18)
end

local function subtitleIsUseful()
    local text = tostring(menu.subtitle or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then
        return false
    end
    return text:lower() ~= "interacciones disponibles"
end

local function syncHeaderHeight()
    L.headerH = subtitleIsUseful() and sc(60) or sc(46)
end

local function calcMenuHeight(numRows)
    syncHeaderHeight()
    local rowsBlock = numRows * L.rowH + math.max(0, numRows - 1) * L.rowGap
    return L.headerH + L.pad + rowsBlock + L.pad + (L.botH or 0)
end

local function buildMenuRows(menuX, menuY, options)
    menu.rows = {}
    local rowX = menuX + L.rowInset
    local y = menuY + L.headerH + L.pad
    for _, opt in ipairs(options) do
        menu.rows[#menu.rows + 1] = {
            id = opt.id,
            label = opt.label,
            description = opt.description or "",
            icon = opt.icon or "agregar-maceta",
            danger = opt.danger == true,
            x = rowX,
            y = y,
            w = L.rowW,
            h = L.rowH,
        }
        y = y + L.rowH + L.rowGap
    end
end

local function updateCloseRect(menuX, menuY)
    local size = L.closeSize or sc(26)
    menu.closeRect = {
        x = menuX + L.menuW - sc(14) - sc(12) - size,
        y = menuY + math.max(sc(8), math.floor((L.headerH - size) / 2)),
        w = size,
        h = size,
    }
end

local function clampMenuPos(px, py, totalH)
    local sw, sh = getScreen()
    local x = px + L.menuOffset
    local y = py + L.menuOffset
    if x + L.menuW > sw - L.margin then
        x = px - L.menuW - L.menuOffset
    end
    if x < L.margin then
        x = L.margin
    end
    if y + totalH > sh - L.margin then
        y = sh - totalH - L.margin
    end
    if y < L.margin then
        y = L.margin
    end
    return x, y
end

local function rebuildMenuGeometry()
    if not menuOpen or not menu.profileId then
        return
    end
    local def = getProfileDefinition(menu.profileId)
    if not def then
        return
    end
    local options = menu.options or def.options or {}
    local totalH = calcMenuHeight(#options)
    local menuX, menuY = clampMenuPos(menu.anchorX, menu.anchorY, totalH)
    menu.x, menu.y = menuX, menuY
    buildMenuRows(menuX, menuY, options)
    updateCloseRect(menuX, menuY)
end

local function refreshLayout(force)
    local sw, sh = getScreen()
    if not force and sw == L._sw and sh == L._sh then
        return
    end
    L._sw, L._sh = sw, sh
    applyLayoutScale(calcUiScale(sw, sh))
    TargetAssets.refreshFonts(L.scale)
    if menuOpen then
        rebuildMenuGeometry()
    end
end

local function uiText(txt, x1, y1, x2, y2, color, fontKind, ax, ay, scale)
    if not txt or txt == "" then
        return
    end
    local font = TargetAssets.getFont(fontKind or "body")
    dxDrawText(
        txt, x1, y1, x2, y2,
        color or col("text"),
        scale or 1,
        font,
        ax or "left",
        ay or "top",
        true, false, true, false
    )
end

local function getElementCustomModelId(element)
    if exports and exports.newmodels_red then
        local ok, customMid = pcall(function()
            return exports.newmodels_red:getElementCustomModel(element)
        end)
        if ok and tonumber(customMid) then
            return tonumber(customMid)
        end
        ok, customMid = pcall(function()
            return exports.newmodels_red:getElementModel(element)
        end)
        if ok and tonumber(customMid) then
            return tonumber(customMid)
        end
    end
    return tonumber(getElementModel(element))
end

local function hasTrashBag()
    local v = getElementData(localPlayer, "crp_bolsa_basura:active")
    return v == true or v == 1 or v == "true"
end

local function isCommunityTrashBag(obj)
    return isElement(obj)
        and getElementType(obj) == "object"
        and tostring(getElementData(obj, "crp_target:profile") or "") == "bolsa_comunitaria"
        and getElementData(obj, "comunitariaOwner") == localPlayer
end

local function isPickupableTrashBag(obj)
    if not isElement(obj) or getElementType(obj) ~= "object" then
        return false
    end
    if isCommunityTrashBag(obj) or getElementData(obj, "comunitariaHand") then
        return false
    end
    if getElementData(obj, "crp_basurero_new:handBag") == true then
        return false
    end
    if getElementData(localPlayer, "crp_basurero_new:bagObj") == obj then
        return false
    end
    local model = tonumber(getElementModel(obj))
    if model ~= 1265 and model ~= 1440 then
        return false
    end
    if hasTrashBag() then
        return false
    end
    if getElementAlpha(obj) <= 1 then
        return false
    end
    if getElementData(obj, "crp_bolsa_basura:hidden") == true then
        return false
    end
    if getElementData(obj, "crp_bolsa_basura:spawned") == true then
        if getElementData(localPlayer, "crp_basurero:onShift") ~= true then
            return false
        end
        local shiftZone = tostring(getElementData(localPlayer, "crp_basurero:zone") or "")
        local bagZone = tostring(getElementData(obj, "crp_bolsa_basura:zoneId") or "")
        if shiftZone == "" or bagZone ~= shiftZone then
            return false
        end
    end
    return true
end

local function isTrashTruck(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return false
    end
    local baseMid = tonumber(getElementModel(vehicle))
    if baseMid == 408 then
        return true
    end
    local customMid = getElementCustomModelId(vehicle)
    return customMid == 408
end

local function allowGummyTarget(element, profileId)
    if profileId ~= "mesa_gummy" then
        return true
    end
    local res = getResourceFromName("crp_gummy")
    if not res or getResourceState(res) ~= "running" then
        return false
    end
    local ok, can = pcall(function()
        return exports.crp_gummy:canShowGummyTarget(element) == true
    end)
    return ok and can
end

local function allowGuetteFabricTarget(element, profileId)
    if profileId ~= "fabrica_guette" then
        return true
    end
    local res = getResourceFromName("mansion_guette")
    if not res or getResourceState(res) ~= "running" then
        return false
    end
    local ok, can = pcall(function()
        return exports.mansion_guette:canShowGuetteFabricTarget(element) == true
    end)
    return ok and can
end

local function allowCcnFabricTarget(element, profileId)
    if profileId ~= "fabrica_ccn" then
        return true
    end
    local res = getResourceFromName("CCN")
    if not res or getResourceState(res) ~= "running" then
        return false
    end
    local ok, can = pcall(function()
        return exports.CCN:canShowCcnFabricTarget(element) == true
    end)
    return ok and can
end

local function allowTargetProfile(element, profileId)
    if not allowGummyTarget(element, profileId) then
        return false
    end
    if not allowGuetteFabricTarget(element, profileId) then
        return false
    end
    if not allowCcnFabricTarget(element, profileId) then
        return false
    end
    return true
end

local function resolveProfileForElement(element)
    if not isElement(element) then
        return nil
    end

    if TargetPlayers and TargetPlayers.resolveProfile then
        local playerProfile = TargetPlayers.resolveProfile(element)
        if playerProfile then
            return playerProfile, getProfileDefinition(playerProfile)
        end
    end

    local elType = getElementType(element)
    if elType ~= "object" and elType ~= "vehicle" and elType ~= "ped" then
        return nil
    end

  -- Vehículos: solo perfiles explícitos (beta camión 408 + bolsa)
    if elType == "vehicle" then
        if isTrashTruck(element) and hasTrashBag() then
            local def = getProfileDefinition("basura_408")
            if def then
                return "basura_408", def
            end
        end
        if getElementData(localPlayer, "crp_basurero_new:truck") == element
            and getElementData(localPlayer, "crp_basurero_new:phase") == "dump"
            and getElementData(localPlayer, "crp_basurero_new:parked") == true
            and getElementData(localPlayer, "crp_basurero_new:carry") ~= true
            and (tonumber(getElementData(localPlayer, "crp_basurero_new:vanBags")) or 0) > 0 then
            local def = getProfileDefinition("basurero_bajar")
            if def then
                return "basurero_bajar", def
            end
        end
        if getElementData(localPlayer, "crp_basurero_new:truck") == element
            and getElementData(localPlayer, "crp_basurero_new:phase") == "load"
            and getElementData(localPlayer, "crp_basurero_new:parked") == true
            and getElementData(localPlayer, "crp_basurero_new:carry") == true then
            local def = getProfileDefinition("basurero_rumpo")
            if def then
                return "basurero_rumpo", def
            end
        end
        if getElementData(localPlayer, "crp_basurero_new:truck") == element
            and getElementData(localPlayer, "crp_basurero_new:unload") == true
            and getElementData(localPlayer, "crp_basurero_new:parked") == true
            and getElementData(localPlayer, "crp_basurero_new:carry") ~= true
            and (tonumber(getElementData(localPlayer, "crp_basurero_new:bags")) or 0) < (tonumber(getElementData(localPlayer, "crp_basurero_new:bagTotal")) or 12) then
            local def = getProfileDefinition("basurero_camion")
            if def then
                return "basurero_camion", def
            end
        end
        return nil
    end

    if elType == "object" and tostring(getElementData(element, "crp_target:profile") or "") == "bolsa_comunitaria" then
        if getElementData(element, "comunitariaOwner") ~= localPlayer then
            return nil
        end
        local def = getProfileDefinition("bolsa_comunitaria")
        if def then
            return "bolsa_comunitaria", def
        end
    end

    if elType == "object" and tostring(getElementData(element, "crp_target:profile") or "") == "basurero_contenedor" then
        local stop = tonumber(getElementData(element, "crp_basurero_new:stop")) or 0
        local mine = tonumber(getElementData(localPlayer, "crp_basurero_new:stop")) or 1
        if getElementData(localPlayer, "crp_basurero_new:parked") == true
            and stop == mine
            and getElementData(localPlayer, "crp_basurero_new:holding") ~= true then
            local def = getProfileDefinition("basurero_contenedor")
            if def then
                return "basurero_contenedor", def
            end
        end
        return nil
    end

    if elType == "object" and tostring(getElementData(element, "crp_target:profile") or "") == "basurero_clasificadora" then
        local phase = tostring(getElementData(localPlayer, "crp_basurero_new:phase") or "")
        local carrying = getElementData(localPlayer, "crp_basurero_new:carry") == true
        local parked = getElementData(localPlayer, "crp_basurero_new:parked") == true
        local recycle = phase == "van" or phase == "sort" or phase == "load" or phase == "haul" or phase == "dump" or phase == "back"
        if phase == "sort" and parked and not carrying then
            local def = getProfileDefinition("basurero_clasificar")
            if def then
                return "basurero_clasificar", def
            end
        end
        if phase == "load" and parked and not carrying then
            local need = tonumber((BASURERO_NEW and BASURERO_NEW.RecycleBags) or 5) or 5
            if (tonumber(getElementData(localPlayer, "crp_basurero_new:vanBags")) or 0) < need then
                local def = getProfileDefinition("basurero_material")
                if def then
                    return "basurero_material", def
                end
            end
        end
        if carrying and not recycle then
            local def = getProfileDefinition("basurero_clasificadora")
            if def then
                return "basurero_clasificadora", def
            end
        end
        return nil
    end

    if elType == "object" and tostring(getElementData(element, "crp_target:profile") or "") == "basurero_entrega" then
        if getElementData(localPlayer, "crp_basurero_new:phase") == "dump"
            and getElementData(localPlayer, "crp_basurero_new:carry") == true then
            local def = getProfileDefinition("basurero_entrega")
            if def then
                return "basurero_entrega", def
            end
        end
        return nil
    end

    if elType == "object" and isPickupableTrashBag(element) then
        local def = getProfileDefinition("bolsa_suelo")
        if def then
            return "bolsa_suelo", def
        end
    end

    local forced = getElementData(element, "crp_target:profile")
    if forced and forced ~= "" then
        local def = getProfileDefinition(forced)
        if def then
            local profileId = tostring(forced):lower()
            if profileId ~= "mesa_gummy" or allowGummyTarget(element, profileId) then
                if profileId ~= "fabrica_guette" or allowGuetteFabricTarget(element, profileId) then
                    if profileId ~= "fabrica_ccn" or allowCcnFabricTarget(element, profileId) then
                        return profileId, def
                    end
                end
            end
        end
    end

    local token = getElementData(element, "crp_objetos:modelToken")
    if token and token ~= "" then
        local hit = profilesByToken[tostring(token):lower()]
        if hit then
            return hit[1], hit[2]
        end
    end

    local mid = getElementCustomModelId(element)
    if mid then
        local hit = profilesByModelId[mid]
        if hit then
            return hit[1], hit[2]
        end
    end

    local baseMid = tonumber(getElementModel(element))
    if baseMid then
        local hit = profilesByParentModel[baseMid]
        if hit then
            if allowTargetProfile(element, hit[1]) then
                return hit[1], hit[2]
            end
        end
    end

    return nil
end

function setElementTargetProfile(element, profileId)
    if not isElement(element) then
        return false
    end
    profileId = tostring(profileId or ""):lower()
    if profileId == "" then
        removeElementData(element, "crp_target:profile")
    else
        setElementData(element, "crp_target:profile", profileId)
    end
    return true
end

local function getMaxDistance(def)
    return tonumber(def and def.maxDistance) or defaultDist
end

local function isSameWorldContext(element)
    if not isElement(element) then
        return false
    end
    return getElementInterior(element) == getElementInterior(localPlayer)
        and getElementDimension(element) == getElementDimension(localPlayer)
end

local function isWithinInteractDistance(element, def)
    if not isElement(element) or not isSameWorldContext(element) then
        return false
    end
    local px, py, pz = getElementPosition(localPlayer)
    local ox, oy, oz = getElementPosition(element)
    return getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) <= getMaxDistance(def)
end

local function getScreenCenter()
    local sw, sh = getScreen()
    return sw * 0.5, sh * 0.5
end

local function getDoorPickCandidates()
    local res = getResourceFromName("cr_puertas_1492")
    if res and getResourceState(res) == "running" and exports.cr_puertas_1492 and exports.cr_puertas_1492.getPickCandidates then
        local ok, list = pcall(function()
            return exports.cr_puertas_1492:getPickCandidates()
        end)
        if ok and type(list) == "table" then
            return list
        end
    end
    return nil
end

-- Puertas 1492 + objetos con perfil forzado (mesas job, etc.)
local function scoreProximityCandidate(obj, profileId, def, px, py, pz, cx, cy, cz, lx, ly, lz, minDot)
    if not isElement(obj) or not profileId or not def or not isSameWorldContext(obj) then
        return nil
    end
    if not isWithinInteractDistance(obj, def) then
        return nil
    end

    local ox, oy, oz = getElementPosition(obj)
    local dist = getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz)
    local maxD = getMaxDistance(def)
    if dist > maxD then
        return nil
    end

    local vx, vy, vz = ox - cx, oy - cy, oz - cz
    local vLen = math.sqrt(vx * vx + vy * vy + vz * vz)
    local lLen = math.sqrt(lx * lx + ly * ly + lz * lz)
    if vLen <= 0.05 or lLen <= 0.05 then
        return nil
    end

    local dot = (vx / vLen) * (lx / lLen) + (vy / vLen) * (ly / lLen) + (vz / vLen) * (lz / lLen)
    if dot <= minDot then
        return nil
    end

    return dot * (maxD - dist + 1)
end

local function pickProximityTarget()
    local px, py, pz = getElementPosition(localPlayer)
    local cx, cy, cz, lookX, lookY, lookZ = getCameraMatrix()
    local lx, ly, lz = lookX - cx, lookY - cy, lookZ - cz
    local minDot = tonumber(PERF.proximityMinDot) or 0.42
    local bestEl, bestProfile, bestScore = nil, nil, -1

    local function consider(obj, profileId, def)
        local score = scoreProximityCandidate(obj, profileId, def, px, py, pz, cx, cy, cz, lx, ly, lz, minDot)
        if score and score > bestScore then
            bestScore = score
            bestEl = obj
            bestProfile = profileId
        end
    end

    local doorList = getDoorPickCandidates()
    if doorList then
        local def = getProfileDefinition("puerta_1492")
        if def then
            for _, obj in ipairs(doorList) do
                consider(obj, "puerta_1492", def)
            end
        end
    end

    for _, obj in ipairs(getElementsWithinRange(px, py, pz, getProximityScanR(), "object")) do
        if isElement(obj) then
            local forced = getElementData(obj, "crp_target:profile")
            if forced and forced ~= "" then
                local profileId, def = resolveProfileForElement(obj)
                if profileId and def then
                    consider(obj, profileId, def)
                end
            end
        end
    end

    for _, obj in ipairs(getElementsWithinRange(px, py, pz, getProximityScanR(), "ped")) do
        if isElement(obj) then
            local forced = getElementData(obj, "crp_target:profile")
            if forced and forced ~= "" then
                local profileId, def = resolveProfileForElement(obj)
                if profileId and def then
                    consider(obj, profileId, def)
                end
            end
        end
    end

    return bestEl, bestProfile
end

-- Camión 408: el raycast a veces pega en el suelo/objetos; buscar vehículo cerca de la mira
local function pickTrashTruckProximity()
    if not hasTrashBag() then
        return nil, nil
    end

    local def = getProfileDefinition("basura_408")
    if not def then
        return nil, nil
    end

    local px, py, pz = getElementPosition(localPlayer)
    local cx, cy, cz, lookX, lookY, lookZ = getCameraMatrix()
    local lx, ly, lz = lookX - cx, lookY - cy, lookZ - cz
    local minDot = tonumber(PERF.proximityMinDot) or 0.35
    local maxD = getMaxDistance(def)
    local bestEl, bestScore = nil, -1

    for _, veh in ipairs(getElementsWithinRange(px, py, pz, maxD, "vehicle")) do
        if isElement(veh) and isTrashTruck(veh) and isSameWorldContext(veh) then
            local ox, oy, oz = getElementPosition(veh)
            local dist = getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz)
            if dist <= maxD then
                local vx, vy, vz = ox - cx, oy - cy, oz - cz
                local vLen = math.sqrt(vx * vx + vy * vy + vz * vz)
                local lLen = math.sqrt(lx * lx + ly * ly + lz * lz)
                if vLen > 0.05 and lLen > 0.05 then
                    local dot = (vx / vLen) * (lx / lLen) + (vy / vLen) * (ly / lLen) + (vz / vLen) * (lz / lLen)
                    if dot > minDot then
                        local score = dot * (maxD - dist + 1)
                        if score > bestScore then
                            bestScore = score
                            bestEl = veh
                        end
                    end
                end
            end
        end
    end

    if bestEl then
        return bestEl, "basura_408"
    end
    return nil, nil
end

local function pickSorterProximity()
    local phase = tostring(getElementData(localPlayer, "crp_basurero_new:phase") or "")
    if phase ~= "" then
        return nil, nil
    end
    if getElementData(localPlayer, "crp_basurero_new:carry") ~= true then
        return nil, nil
    end
    local def = getProfileDefinition("basurero_clasificadora")
    if not def then
        return nil, nil
    end
    local px, py, pz = getElementPosition(localPlayer)
    local maxD = getMaxDistance(def)
    local bestEl, bestDist = nil, math.huge
    for _, obj in ipairs(getElementsWithinRange(px, py, pz, maxD, "object")) do
        if isElement(obj)
            and tostring(getElementData(obj, "crp_target:profile") or "") == "basurero_clasificadora"
            and isSameWorldContext(obj) then
            local ox, oy, oz = getElementPosition(obj)
            local dist = getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz)
            if dist <= maxD and dist < bestDist then
                bestDist = dist
                bestEl = obj
            end
        end
    end
    if bestEl then
        return bestEl, "basurero_clasificadora"
    end
    return nil, nil
end

local function pickTrashBagProximity()
    if hasTrashBag() or getElementData(localPlayer, "crp_basurero_new:carry") == true then
        return nil, nil
    end

    local def = getProfileDefinition("bolsa_suelo")
    if not def then
        return nil, nil
    end

    local px, py, pz = getElementPosition(localPlayer)
    local maxD = getMaxDistance(def)
    local communityDef = getProfileDefinition("bolsa_comunitaria")
    local communityMax = communityDef and getMaxDistance(communityDef) or 3.2
    local bestEl, bestDist = nil, math.huge
    local bestCommunity, bestCommunityDist = nil, math.huge

    for _, obj in ipairs(getElementsWithinRange(px, py, pz, math.max(maxD, communityMax), "object")) do
        if isSameWorldContext(obj) and isCommunityTrashBag(obj) then
            local ox, oy, oz = getElementPosition(obj)
            local dist = getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz)
            if dist <= communityMax and dist < bestCommunityDist then
                bestCommunityDist = dist
                bestCommunity = obj
            end
        elseif isPickupableTrashBag(obj) and isSameWorldContext(obj) then
            local ox, oy, oz = getElementPosition(obj)
            local dist = getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz)
            if dist <= maxD and dist < bestDist then
                bestDist = dist
                bestEl = obj
            end
        end
    end

    if bestCommunity and communityDef then
        return bestCommunity, "bolsa_comunitaria"
    end

    if bestEl then
        return bestEl, "bolsa_suelo"
    end
    return nil, nil
end

local function pickPlayerRaycast()
    if not (TargetPlayers and TargetPlayers.canTargetPlayers and TargetPlayers.canTargetPlayers()) then
        return nil, nil
    end

    local sx, sy = getScreenCenter()
    local cx, cy, cz = getCameraMatrix()
    local depth = tonumber(PERF.raycastDepth) or 50
    local wx, wy, wz = getWorldFromScreenPosition(sx, sy, depth)
    if not wx then
        return nil, nil
    end

    local hit, _, _, _, hitElement = processLineOfSight(
        cx, cy, cz, wx, wy, wz,
        true, true, true, true, false,
        false, false, false,
        localPlayer
    )

    if not hit or not isElement(hitElement) then
        return nil, nil
    end

    local profileId, def = resolveProfileForElement(hitElement)
    if profileId and def and TargetPlayers.isPlayerProfile(profileId) and isWithinInteractDistance(hitElement, def)
        and TargetPlayers.hasInteractableOptions(profileId, hitElement) then
        return hitElement, profileId
    end

    return nil, nil
end

-- Raycast desde la cámara al centro de pantalla; impacta colisión del mundo/objetos/vehículos/jugadores
local function pickTargetElement()
    local playerEl, playerProfile = pickPlayerRaycast()
    if playerEl and playerProfile then
        return playerEl, playerProfile
    end

    local sorterEl, sorterProfile = pickSorterProximity()
    if sorterEl and sorterProfile then
        return sorterEl, sorterProfile
    end

    local bagEl, bagProfile = pickTrashBagProximity()
    if bagEl and bagProfile then
        local def = getProfileDefinition(bagProfile)
        if def and isWithinInteractDistance(bagEl, def) then
            return bagEl, bagProfile
        end
    end

    local sx, sy = getScreenCenter()
    local cx, cy, cz = getCameraMatrix()
    local depth = tonumber(PERF.raycastDepth) or 50
    local wx, wy, wz = getWorldFromScreenPosition(sx, sy, depth)
    if wx then
        local hit, _, _, _, hitElement = processLineOfSight(
            cx, cy, cz, wx, wy, wz,
            true, true, true, true, true,
            false, false, false,
            localPlayer
        )

        if hit and isElement(hitElement) then
            local profileId, def = resolveProfileForElement(hitElement)
            if profileId and def and isWithinInteractDistance(hitElement, def) then
                return hitElement, profileId
            end
        end
    end

    local trashEl, trashProfile = pickTrashTruckProximity()
    if trashEl and trashProfile then
        local def = getProfileDefinition(trashProfile)
        if def and isWithinInteractDistance(trashEl, def) then
            return trashEl, trashProfile
        end
    end

    local unloadTruck = getElementData(localPlayer, "crp_basurero_new:truck")
    if isElement(unloadTruck) then
        local profileId, def = resolveProfileForElement(unloadTruck)
        if (profileId == "basurero_camion" or profileId == "basurero_rumpo" or profileId == "basurero_bajar") and def and isWithinInteractDistance(unloadTruck, def) then
            local px, py, pz = getElementPosition(localPlayer)
            local ox, oy, oz = getElementPosition(unloadTruck)
            if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) <= getMaxDistance(def) then
                return unloadTruck, profileId
            end
        end
    end

    return pickProximityTarget()
end

isTargetInputActive = function()
    if targetMode or isAltHeld() then
        return true
    end
    return getTickCount() <= targetGraceUntil
end

local function resolveOpenTarget()
    local el, profileId = pickTargetElement()
    if el and profileId then
        return el, profileId
    end

    if isElement(hoverElement) and hoverProfileId then
        local def = getProfileDefinition(hoverProfileId)
        if def and isWithinInteractDistance(hoverElement, def) then
            return hoverElement, hoverProfileId
        end
    end

    local stickMs = math.max(0, tonumber(PERF.targetStickMs) or 550)
    if stickMs > 0 and isElement(lastTargetElement) and lastTargetProfileId then
        if (getTickCount() - (lastTargetTick or 0)) <= stickMs then
            local def = getProfileDefinition(lastTargetProfileId)
            if def and isSameWorldContext(lastTargetElement) then
                return lastTargetElement, lastTargetProfileId
            end
        end
    end

    return nil, nil
end

local function drawTargetModeHud()
    if menuOpen or not isTargetInputActive() then
        return
    end
    local sx, sy = getScreenCenter()
    local size = L.eyeSize
    local hasTarget = isElement(hoverElement) and hoverProfileId ~= nil
    local icon = hasTarget and "target_eye_active" or "target_eye"
    local alpha = hasTarget and 255 or 180
    TargetAssets.draw(
        icon,
        sx - size * 0.5,
        sy - size * 0.5,
        size,
        size,
        tocolor(255, 255, 255, alpha),
        true
    )
end

local function hitMenuRow(px, py)
    for i = #menu.rows, 1, -1 do
        local r = menu.rows[i]
        if px >= r.x and px <= r.x + r.w and py >= r.y and py <= r.y + r.h then
            return r
        end
    end
    return nil
end

local function hitCloseButton(px, py)
    local c = menu.closeRect
    if not c then
        return false
    end
    return px >= c.x and px <= c.x + c.w and py >= c.y and py <= c.y + c.h
end

local function notifyInfo(msg)
    if exports and exports.crp_notify and exports.crp_notify.AddInfo then
        exports.crp_notify:AddInfo("Interacción", msg)
    end
end

local function runAction(optionId)
    local profileId = menu.profileId
    local element = menu.element
    if optionId == "cerrar" then
        closeMenu()
        return
    end

    if profileId == "album_clrs_give" then
        closeMenu({ skipAlbumDismiss = true })
        if optionId == "romper_figurita" then
            triggerEvent("album_clrs:uiRomperSticker", root, element)
            return
        end
        if optionId == "cancelar_menu" or optionId == "sin_jugadores" then
            triggerEvent("album_clrs:uiCancelStickerMenu", root, element)
            return
        end
        triggerEvent("album_clrs:stickerMenuPick", root, element, optionId)
        return
    end

    local def = getProfileDefinition(profileId)
    if def and def.options then
        for _, opt in ipairs(def.options) do
            if opt.id == optionId and type(opt.clientEvent) == "string" and opt.clientEvent ~= "" then
                closeMenu()
                triggerEvent(opt.clientEvent, root, element, optionId)
                return
            end
        end
    end

    closeMenu()
    if TargetPlayers and TargetPlayers.isPlayerProfile(profileId) then
        TargetPlayers.runAction(optionId, element)
        return
    end
    if profileId == "alfombra" and (optionId == "colocar_maceta" or optionId == "retirar_maceta") then
        triggerServerEvent("cr_alfombra_macetas:requestAction", localPlayer, optionId, element)
        return
    end
    if profileId == "maceta" and MACETA_WEED_OPTIONS[optionId] then
        if not isWeedWorkHoursActive() then
            notifyInfo((WeedWorkHours and WeedWorkHours.getDenyMessage()) or "Fuera del horario permitido.")
            return
        end
        triggerServerEvent("crp_target:action", localPlayer, profileId, optionId, element)
        return
    end
    if profileId == "puerta_1492" and (optionId == "bloquear" or optionId == "desbloquear") then
        triggerServerEvent("cr_puertas_1492:action", localPlayer, optionId, element)
        return
    end
    if profileId == "puerta_mansion_guette" and (optionId == "ingresar_clave" or optionId == "bloquear" or optionId == "abrir_llave") then
        if optionId == "ingresar_clave" then
            triggerEvent("mansion_guette:openDoorPanel", localPlayer, element)
        elseif optionId == "abrir_llave" then
            triggerServerEvent("mansion_guette:doorKeyAccess", localPlayer, element)
        else
            triggerServerEvent("mansion_guette:doorAction", localPlayer, optionId, element)
        end
        return
    end
    if profileId == "garaje_mansion_guette" and (optionId == "ingresar_clave" or optionId == "bloquear" or optionId == "abrir_llave") then
        if optionId == "ingresar_clave" then
            triggerEvent("mansion_guette:openDoorPanel", localPlayer, element)
        elseif optionId == "abrir_llave" then
            triggerServerEvent("mansion_guette:garageKeyAccess", localPlayer, element)
        else
            triggerServerEvent("mansion_guette:garageAction", localPlayer, optionId, element)
        end
        return
    end
    if profileId == "prison_food_pickup" and optionId == "recoger_comida" then
        triggerServerEvent("crp_target:action", localPlayer, profileId, optionId, element)
        return
    end
    if profileId == "prison_table" and optionId == "entregar_pedido" then
        triggerServerEvent("crp_target:action", localPlayer, profileId, optionId, element)
        return
    end
    if profileId == "bolsa_suelo" and optionId == "recoger" then
        if isElement(element) and not isElementLocal(element) then
            triggerServerEvent("crp_bolsa_basura:recoger", localPlayer, element)
        end
        return
    end
    if profileId == "basura_408" and optionId == "tirar_basura" then
        triggerServerEvent("crp_bolsa_basura:tirar", localPlayer, localPlayer, element)
        return
    end
    if profileId == "mesa_porro" and optionId == "armar_porro" then
        if not isWeedWorkHoursActive() then
            notifyInfo((WeedWorkHours and WeedWorkHours.getDenyMessage()) or "Fuera del horario permitido.")
            return
        end
        triggerServerEvent("cr_target:porro:requestStart", localPlayer, element, profileId)
        return
    end
    if profileId == "prensa" and optionId == "cargar_weed" then
        triggerServerEvent("cr_target:prensa:requestLoad", localPlayer, element)
        return
    end
    if profileId == "prensa" and optionId == "retirar_paca" then
        triggerServerEvent("cr_target:prensa:takePaca", localPlayer, element)
        return
    end
    if profileId == "prensa" and optionId == "prensar_weed" then
        triggerServerEvent("cr_target:prensa:requestPress", localPlayer, element)
        return
    end
    -- Caja fuerte / reanimación NPC (crp_ia_npc) — el server atiende crp_target:action
    if type(profileId) == "string" and profileId:find("^crp_ia_npc_", 1, false) then
        triggerServerEvent("crp_target:action", localPlayer, profileId, optionId, element)
        return
    end
    notifyInfo("Acción '" .. tostring(optionId) .. "' en desarrollo.")
    triggerServerEvent("crp_target:action", localPlayer, profileId, optionId, element)
end

local lastPickAt = 0

local function updateHoverPick()
    if menuOpen then
        clearHover()
        return
    end
    if not isTargetInputActive() then
        clearHover()
        return
    end

    local now = getTickCount()
    local pickInterval = tonumber(PERF.pickIntervalMs) or 120
    if now - lastPickAt < pickInterval then
        return
    end
    lastPickAt = now

    local el, profileId = pickTargetElement()
    hoverElement = el
    hoverProfileId = profileId
    if el and profileId then
        lastTargetElement = el
        lastTargetProfileId = profileId
        lastTargetTick = now
    end
end

local function syncRenderLoop()
    local need = menuOpen or isTargetInputActive()
    if need and not renderAttached then
        addEventHandler("onClientRender", root, onTargetFrame)
        renderAttached = true
    elseif not need and renderAttached then
        removeEventHandler("onClientRender", root, onTargetFrame)
        renderAttached = false
    end
end

local function syncHudCursorLoop()
    if menuOpen and not hudRenderAttached then
        addEventHandler("onClientHUDRender", root, onMenuHudCursor, true, "high+5")
        hudRenderAttached = true
    elseif not menuOpen and hudRenderAttached then
        removeEventHandler("onClientHUDRender", root, onMenuHudCursor)
        hudRenderAttached = false
    end
end

local function syncMenuClickHandler()
    if menuOpen and not menuClickAttached then
        addEventHandler("onClientClick", root, onMenuClick)
        menuClickAttached = true
    elseif not menuOpen and menuClickAttached then
        removeEventHandler("onClientClick", root, onMenuClick)
        menuClickAttached = false
    end
end

local function exitTargetMode()
    targetMode = false
    local grace = math.max(0, tonumber(PERF.altReleaseGraceMs) or 400)
    targetGraceUntil = getTickCount() + grace
    syncRenderLoop()
    if isTimer(exitGraceTimer) then
        killTimer(exitGraceTimer)
    end
    exitGraceTimer = setTimer(function()
        exitGraceTimer = nil
        if not targetMode and not menuOpen and not isAltHeld() then
            clearHover()
        end
        syncCombatState()
        syncTargetClickHandler()
        syncRenderLoop()
        if not shouldBlockCombat() and combatSuppressed then
            setCombatEnabled(true)
            combatSuppressed = false
        end
    end, grace, 1)
    syncCombatState()
    syncTargetClickHandler()
end

local function enterTargetMode()
    if menuOpen or getPedOccupiedVehicle(localPlayer) then
        return
    end
    if TargetPlayers and TargetPlayers.canTargetPlayers and not TargetPlayers.canTargetPlayers() then
        return
    end
    targetGraceUntil = 0
    if isTimer(exitGraceTimer) then
        killTimer(exitGraceTimer)
        exitGraceTimer = nil
    end
    targetMode = true
    updateHoverPick()
    syncCombatState()
    syncTargetClickHandler()
    syncRenderLoop()
end

tryOpenTargetMenu = function()
    if menuOpen or getPedOccupiedVehicle(localPlayer) or (PayUI and PayUI.isOpen()) or (InviteUI and InviteUI.isOpen()) then
        return false
    end
    if not isTargetInputActive() then
        return false
    end

    local now = getTickCount()
    local debounce = tonumber(PERF.openDebounceMs) or 120
    if now - lastOpenAttemptTick < debounce then
        return false
    end

    -- Prioridad absoluta al objetivo ya visto (ojo dorado), para evitar perderlo al click.
    local el, profileId = nil, nil
    if isElement(hoverElement) and hoverProfileId then
        el, profileId = hoverElement, hoverProfileId
    else
        el, profileId = resolveOpenTarget()
    end
    if not el or not profileId then
        return false
    end
    if type(openMenuFor) ~= "function" then
        return false
    end

    local sw, sh = getScreen()
    if openMenuFor(el, profileId, sw * 0.5, sh * 0.5) then
        lastOpenAttemptTick = now
        targetGraceUntil = 0
        lastTargetElement = nil
        lastTargetProfileId = nil
        lastTargetTick = 0
        if isTimer(exitGraceTimer) then
            killTimer(exitGraceTimer)
            exitGraceTimer = nil
        end
        return true
    end
    return false
end

local function onTargetClick(button, state)
    if button ~= "left" or state ~= "down" or menuOpen then
        return
    end
    if not isTargetInputActive() or getPedOccupiedVehicle(localPlayer) then
        return
    end
    cancelEvent()
    tryOpenTargetMenu()
end

syncTargetClickHandler = function()
    local need = isTargetInputActive() and not menuOpen and not getPedOccupiedVehicle(localPlayer)
    if need and not targetClickAttached then
        addEventHandler("onClientClick", root, onTargetClick, true, "high+1")
        targetClickAttached = true
    elseif not need and targetClickAttached then
        removeEventHandler("onClientClick", root, onTargetClick)
        targetClickAttached = false
    end
end

closeMenu = function(opts)
    opts = opts or {}
    local dismissedProfile = menu.profileId
    menuOpen = false
    menu.element = nil
    menu.profileId = nil
    menu.rows = {}
    menu.options = nil
    menu.closeRect = nil
    menuHoverId = nil
    showCursor(false)
    guiSetInputMode("allow_binds")
    syncCombatState()
    syncTargetClickHandler()
    syncHudCursorLoop()
    syncMenuClickHandler()
    syncRenderLoop()
    if dismissedProfile == "album_clrs_give" and not opts.skipAlbumDismiss then
        triggerEvent("album_clrs:targetMenuDismissed", root)
    end
end

openMenuFor = function(element, profileId, cursorX, cursorY)
    refreshLayout(true)

    local def = getProfileDefinition(profileId)
    if not def or not isElement(element) then
        return false
    end
    if not allowTargetProfile(element, profileId) then
        return false
    end

    menu.element = element
    menu.profileId = profileId
    menu.title = def.label or profileId
    menu.subtitle = def.subtitle or ""
    menu.headerIcon = def.headerIcon or "alfombra"
    menu.anchorX = cursorX
    menu.anchorY = cursorY

    local options = def.options or {}
    if TargetPlayers and TargetPlayers.isPlayerProfile(profileId) then
        menu.title = TargetPlayers.prepareMenu(profileId, element) or (def.label or profileId)
        menu.subtitle = def.subtitle or "Interacciones disponibles"
        options = TargetPlayers.filterOptions(profileId, element, options)
        if #options <= 1 then
            return false
        end
    end
    if profileId == "puerta_1492" then
        if getElementData(element, "puerta1492:restricted") == true then
            local canUse = true
            if exports.cr_puertas_1492 and exports.cr_puertas_1492.canPlayerUseDoor then
                canUse = exports.cr_puertas_1492:canPlayerUseDoor(element) == true
            end
            if not canUse then
                return false
            end
        end
        local locked = getElementData(element, "puerta1492:locked") == true
        menu.subtitle = locked and "Seguro puesto · empujar bloqueado" or "Sin seguro · empuja para abrir"
        local filtered = {}
        for _, opt in ipairs(options) do
            local id = opt.id
            if id == "bloquear" and not locked then
                filtered[#filtered + 1] = opt
            elseif id == "desbloquear" and locked then
                filtered[#filtered + 1] = opt
            elseif id == "cerrar" then
                filtered[#filtered + 1] = opt
            end
        end
        options = filtered
    end
    if profileId == "puerta_mansion_guette" then
        if getElementData(element, "crp_target:profile") ~= "puerta_mansion_guette" then
            return false
        end
        local locked = getElementData(element, "mansionGuette:locked") == true
        local hasKey = getElementData(localPlayer, "mansionGuette:hasKey") == true
        local doorLabel = getElementData(element, "mansionGuette:doorLabel")
        if type(doorLabel) == "string" and doorLabel ~= "" then
            menu.title = doorLabel
        end
        if locked and hasKey then
            menu.subtitle = "Tienes llave · acceso directo"
        else
            menu.subtitle = locked and "Seguro activo · requiere clave" or "Abierta · empuja o pon seguro"
        end
        local filtered = {}
        for _, opt in ipairs(options) do
            local id = opt.id
            if id == "abrir_llave" and locked and hasKey then
                filtered[#filtered + 1] = opt
            elseif id == "ingresar_clave" and locked and not hasKey then
                filtered[#filtered + 1] = opt
            elseif id == "bloquear" and not locked then
                filtered[#filtered + 1] = opt
            elseif id == "cerrar" then
                filtered[#filtered + 1] = opt
            end
        end
        options = filtered
    end
    if profileId == "garaje_mansion_guette" then
        if getElementData(element, "crp_target:profile") ~= "garaje_mansion_guette" then
            return false
        end
        local locked = getElementData(element, "mansionGuette:locked") == true
        local hasKey = getElementData(localPlayer, "mansionGuette:hasKey") == true
        local doorLabel = getElementData(element, "mansionGuette:doorLabel")
        local garageSubtitle = getElementData(element, "mansionGuette:garageSubtitle")
        if type(doorLabel) == "string" and doorLabel ~= "" then
            menu.title = doorLabel
        end
        if locked and hasKey then
            menu.subtitle = "Tienes llave · acceso directo"
        elseif type(garageSubtitle) == "string" and garageSubtitle ~= "" then
            menu.subtitle = garageSubtitle
        else
            menu.subtitle = locked and "Seguro activo · requiere clave" or "Garaje desbloqueado"
        end
        local filtered = {}
        for _, opt in ipairs(options) do
            local id = opt.id
            if id == "abrir_llave" and locked and hasKey then
                filtered[#filtered + 1] = opt
            elseif id == "ingresar_clave" and locked and not hasKey then
                filtered[#filtered + 1] = opt
            elseif id == "bloquear" and not locked then
                filtered[#filtered + 1] = opt
            elseif id == "cerrar" then
                filtered[#filtered + 1] = opt
            end
        end
        options = filtered
    end
    if profileId == "maceta" then
        local stateSubtitle
        options, stateSubtitle = filterMacetaStateOptions(element, options)
        if stateSubtitle then
            menu.subtitle = stateSubtitle
        end
    end
    if profileId == "maceta" or profileId == "mesa_porro" then
        local hoursSubtitle
        options, hoursSubtitle = filterWeedWorkHourOptions(profileId, options)
        if hoursSubtitle then
            menu.subtitle = hoursSubtitle
        end
    end
    if profileId == "crp_ia_npc_safe_door" then
        local isOpen = getElementData(element, "crp_ia_npc:safeOpen") == true
        menu.subtitle = isOpen and "Abierta · puedes tomar fajos" or "Cerrada · requiere llave del negocio"
        local filtered = {}
        for _, opt in ipairs(options) do
            local id = opt.id
            if id == "cerrar" then
                filtered[#filtered + 1] = opt
            elseif id == "abrir_caja" and not isOpen then
                filtered[#filtered + 1] = opt
            elseif id == "tomar_fajo" and isOpen then
                filtered[#filtered + 1] = opt
            end
        end
        options = filtered
    end
    if profileId == "prensa" then
        local state = tostring(getElementData(element, "cr_target:prensa:state") or "empty")
        local count = tonumber(getElementData(element, "cr_target:prensa:count")) or 0
        local maxWeed = Config.PrensaWeed and Config.PrensaWeed.maxWeedUnits or 16
        local filtered = {}

        for _, opt in ipairs(options) do
            local id = opt.id
            if id == "cargar_weed" and count < maxWeed and state ~= "ready_paca" and state ~= "pressing" then
                filtered[#filtered + 1] = opt
            elseif id == "prensar_weed" and state == "filled" and count >= maxWeed then
                filtered[#filtered + 1] = opt
            elseif id == "retirar_paca" and state == "ready_paca" then
                filtered[#filtered + 1] = opt
            elseif id == "cerrar" then
                filtered[#filtered + 1] = opt
            end
        end

        if state == "pressing" then
            menu.subtitle = "Prensa en uso…"
        elseif state == "ready_paca" then
            menu.subtitle = "Paca lista · retírala"
        elseif count >= maxWeed then
            menu.subtitle = "Llena (" .. count .. "/" .. maxWeed .. ") · prensar"
        elseif count > 0 then
            menu.subtitle = "Weed: " .. count .. "/" .. maxWeed .. " · sigue cargando"
        else
            menu.subtitle = "Vacía · arrastra hoja meta (74)"
        end
        options = filtered
    end
    menu.options = options
    local totalH = calcMenuHeight(#options)
    local sw, sh = getScreen()
    local menuX, menuY = clampMenuPos(cursorX or sw * 0.5, cursorY or sh * 0.5, totalH)

    buildMenuRows(menuX, menuY, options)
    menu.x, menu.y = menuX, menuY

    updateCloseRect(menuX, menuY)
    menuOpen = true
    menuHoverId = nil
    menuIgnoreClickUntil = getTickCount() + 200
    targetMode = false
    clearHover()
    showCursor(true)
    setCursorPosition(menuX, menuY)
    guiSetInputMode("allow_binds")
    syncCombatState()
    syncTargetClickHandler()
    syncHudCursorLoop()
    syncMenuClickHandler()
    syncRenderLoop()
    return true
end

local function refreshOpenPlayerMenu()
    if not menuOpen or not isElement(menu.element) then
        return
    end
    if not (TargetPlayers and TargetPlayers.isPlayerProfile and TargetPlayers.isPlayerProfile(menu.profileId)) then
        return
    end
    local def = getProfileDefinition(menu.profileId)
    if not def then
        return
    end
    local options = TargetPlayers.filterOptions(menu.profileId, menu.element, def.options or {})
    menu.options = options
    buildMenuRows(menu.x, menu.y, options)
end

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName ~= "panelInteractivo:isMounted"
        and dataName ~= "panelInteractivo:hasRider"
        and dataName ~= "panelInteractivo:isCarrying"
        and dataName ~= "crp_known"
        and dataName ~= "apontar"
        and dataName ~= "account:gmduty"
        and dataName ~= "muerto" then
        return
    end
    refreshOpenPlayerMenu()
end)

local function drawMenuRow(row)
    local hover = menuHoverId == row.id
    local plate = "row"
    if row.danger then
        plate = hover and "row_danger_on" or "row_danger"
    elseif hover then
        plate = "row_on"
    end
    if not TargetAssets.drawPlate(plate, row.x, row.y, row.w, row.h, true) then
        local fill = hover and "#1A0C10" or "#121214"
        local stroke = (hover or row.danger) and "#EF1C31" or "#4A1722"
        TargetUI.drawChamfer(row.x, row.y, row.w, row.h, fill, stroke, true)
    end

    local labelCol = row.danger and col("danger") or (hover and col("accentBright") or col("text"))
    local padX = sc(16)
    uiText(
        string.upper(tostring(row.label or "")),
        row.x + padX, row.y, row.x + row.w - padX, row.y + row.h,
        labelCol, "body", "left", "center"
    )
end

local function drawMenu()
    if not menuOpen or not isElement(menu.element) then
        if menuOpen then
            closeMenu()
        end
        return
    end

    local x, y = menu.x, menu.y
    local w = L.menuW
    local totalH = calcMenuHeight(#menu.rows)

    TargetUI.drawChamfer(x, y, w, totalH, "#0A0C10", "#4A1722", true)
    TargetUI.drawAccentCorners(x, y, w, totalH, true)
    dxDrawRectangle(x + sc(14), y + L.headerH, w - sc(28), 1, tocolor(74, 23, 34, 255), true)

    local showSub = subtitleIsUseful()
    local titleX = x + sc(28)
    local titleRight = (menu.closeRect and menu.closeRect.x or (x + w - L.pad)) - sc(8)
    if showSub then
        uiText(string.upper(tostring(menu.title or "")), titleX, y + sc(6), titleRight, y + sc(32), col("text"), "title", "left", "center")
        uiText(menu.subtitle, titleX, y + sc(30), titleRight, y + L.headerH - sc(2), col("textDim"), "small", "left", "center")
    else
        uiText(string.upper(tostring(menu.title or "")), titleX, y, titleRight, y + L.headerH, col("text"), "title", "left", "center")
    end

    local c = menu.closeRect
    if c and not TargetAssets.drawPlate("close", c.x, c.y, c.w, c.h, true) then
        uiText("×", c.x, c.y, c.x + c.w, c.y + c.h, col("accentBright"), "title", "center", "center")
    end

    for _, row in ipairs(menu.rows) do
        drawMenuRow(row)
    end
end

addEventHandler("crp_target:profileRegistered", root, function()
    rebuildProfileCaches()
end)


function onTargetFrame()
    syncCombatState()
    syncTargetClickHandler()
    if menuOpen then
        drawMenu()
        return
    end
    if not isTargetInputActive() then
        syncRenderLoop()
        return
    end
    updateHoverPick()
    drawTargetModeHud()
end

function onMenuHudCursor()
    if menuOpen then
        showCursor(true)
    end
end

function onMenuClick(button, state)
    if button ~= "left" or state ~= "down" or not menuOpen then
        return
    end
    if getTickCount() <= (menuIgnoreClickUntil or 0) then
        cancelEvent()
        return
    end
    local sw, sh = getScreen()
    local cx, cy = sw * 0.5, sh * 0.5
    if isCursorShowing() then
        local mx, my = getCursorPosition()
        if mx then
            cx, cy = mx * sw, my * sh
        end
    end
    if hitCloseButton(cx, cy) then
        closeMenu()
        return
    end
    local hit = hitMenuRow(cx, cy)
    if hit then
        runAction(hit.id)
        return
    end
    local totalH = calcMenuHeight(#menu.rows)
    if not (cx >= menu.x and cx <= menu.x + L.menuW and cy >= menu.y and cy <= menu.y + totalH) then
        closeMenu()
    end
end

local function onBindAltDown()
    if menuOpen then
        return
    end
    if isAltHeld() and not getPedOccupiedVehicle(localPlayer) then
        forceCombatBlocked()
        combatSuppressed = true
    end
    if PERF.altShowsHint ~= false then
        enterTargetMode()
    end
    if isAltHeld() and not getPedOccupiedVehicle(localPlayer) then
        syncCombatState()
        syncTargetClickHandler()
        syncRenderLoop()
    end
end

local function onBindAltUp()
    if menuOpen then
        return
    end
    exitTargetMode()
    syncCombatState()
    syncTargetClickHandler()
end

local function onBindMouse1()
    if not isTargetInputActive() or getPedOccupiedVehicle(localPlayer) then
        return
    end
    cancelEvent()
    if not menuOpen then
        tryOpenTargetMenu()
    end
end

local function onBindMenuClose(key)
    if menuOpen and (key == "escape" or key == "backspace") then
        closeMenu()
        cancelEvent()
    end
end

local function setGtaTargetMarker(enabled)
    if type(setPedTargetingMarkerEnabled) == "function" then
        setPedTargetingMarkerEnabled(enabled == true)
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    setGtaTargetMarker(false)
    combatSuppressed = false
    setCombatEnabled(true)
    TargetAssets.init()
    refreshLayout(true)
    rebuildProfileCaches()
    syncCombatGuard()
    addEventHandler("onClientKey", root, onCombatKey, true, "high+999")
    addEventHandler("onClientPlayerWeaponFire", localPlayer, onCombatWeaponFire)
    bindKey(BIND_KEY, "down", onBindAltDown)
    bindKey(BIND_KEY, "up", onBindAltUp)
    bindKey("mouse1", "down", onBindMouse1)
    bindKey("escape", "down", onBindMenuClose)
    bindKey("backspace", "down", onBindMenuClose)
    local legacy = getResourceFromName("crp_target")
    if legacy and getResourceState(legacy) == "running" then
        outputDebugString("[cr_target] crp_target legacy también está activo: detén uno en mtaserver.conf.", 2)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    setGtaTargetMarker(true)
    if combatGuardAttached then
        removeEventHandler("onClientPreRender", root, onCombatGuard)
        combatGuardAttached = false
    end
    removeEventHandler("onClientKey", root, onCombatKey)
    removeEventHandler("onClientPlayerWeaponFire", localPlayer, onCombatWeaponFire)
    unbindKey(BIND_KEY, "down", onBindAltDown)
    unbindKey(BIND_KEY, "up", onBindAltUp)
    unbindKey("mouse1", "down", onBindMouse1)
    unbindKey("escape", "down", onBindMenuClose)
    unbindKey("backspace", "down", onBindMenuClose)
    if isTimer(exitGraceTimer) then
        killTimer(exitGraceTimer)
        exitGraceTimer = nil
    end
    if renderAttached then
        removeEventHandler("onClientRender", root, onTargetFrame)
        renderAttached = false
    end
    if hudRenderAttached then
        removeEventHandler("onClientHUDRender", root, onMenuHudCursor)
        hudRenderAttached = false
    end
    if menuClickAttached then
        removeEventHandler("onClientClick", root, onMenuClick)
        menuClickAttached = false
    end
    if targetClickAttached then
        removeEventHandler("onClientClick", root, onTargetClick)
        targetClickAttached = false
    end
    if combatSuppressed then
        setCombatEnabled(true)
        combatSuppressed = false
    end
    targetMode = false
    menuOpen = false
    TargetAssets.destroy()
    closeMenu()
end)

addEventHandler("onClientRestore", root, function()
    menuHoverId = nil
    refreshLayout(true)
    if not menuOpen and not isTargetInputActive() then
        targetMode = false
        syncRenderLoop()
    end
end)

addEventHandler("onClientCursorMove", root, function(_, _, x, y)
    if not menuOpen then
        return
    end
    local hit = hitMenuRow(x, y)
    menuHoverId = hit and hit.id or nil
end)

setTimer(function()
    if renderAttached and not menuOpen and not isTargetInputActive() then
        syncRenderLoop()
    end
end, 2000, 0)

function openTargetMenu(profileId, element, cursorX, cursorY)
    if type(openMenuFor) ~= "function" then
        return false
    end
    return openMenuFor(element, profileId, cursorX, cursorY) == true
end

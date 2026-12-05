--[[ ============================================================
     SISTEMA DE OBJETOS - CLIENT.LUA  v4.0
     ============================================================ ]]

local screenW, screenH = guiGetScreenSize()

-- ============================================================
-- ESTADO
-- ============================================================
local editorActivo   = false
local panelActivo    = false
local modeloID       = 0
local modeloToken    = nil
local previewObject  = nil
local inputText      = ""
local previewTimer   = 0       -- para no recrear el objeto cada frame
local lastPreviewID  = -1      -- ultimo modelo que se previsualizo
local lastPreviewToken = nil
local previewUsesAccesorios = false
local editUID        = nil
local hiddenEditObjects = {}
local pickMode       = false
local syncEditorUiLoops
local syncInputUiLoop

local objX, objY, objZ       = 0, 0, 0
local objRX, objRY, objRZ    = 0, 0, 0
local objScale               = 1

local moveSpeed = (Config and Config.moveSpeed) or 0.045
local moveSpeedFast = (Config and Config.moveSpeedFast) or 0.12
local moveSpeedFine = (Config and Config.moveSpeedFine) or 0.008
local zSpeed = (Config and Config.zSpeed) or 0.045
local zSpeedFast = (Config and Config.zSpeedFast) or 0.12
local zSpeedFine = (Config and Config.zSpeedFine) or 0.008
local rotSpeed  = (Config and Config.rotSpeedZ) or 1.8
local rotSpeedFine = (Config and Config.rotSpeedFine) or 0.35
local useGizmo = Config and Config.useGizmo ~= false
local useWASD  = Config and Config.useWASD ~= false

local function onGizmoTransform(x, y, z, rx, ry, rz)
    objX, objY, objZ = x, y, z
    objRX, objRY, objRZ = rx, ry, rz
end

local function syncTransformFromPreview()
    if previewObject and isElement(previewObject) then
        objX, objY, objZ = getElementPosition(previewObject)
        objRX, objRY, objRZ = getElementRotation(previewObject)
    end
end

local function restoreHiddenEditObjects()
    for _, info in ipairs(hiddenEditObjects) do
        if isElement(info.element) then
            setElementAlpha(info.element, info.alpha or 255)
            setElementCollisionsEnabled(info.element, info.collisions ~= false)
        end
    end
    hiddenEditObjects = {}
end

local function hideObjectsByUid(uid)
    restoreHiddenEditObjects()
    uid = tostring(uid or "")
    if uid == "" then return end
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        if isElement(obj) and obj ~= previewObject then
            local objUid = getElementData(obj, "crp_objetos:uid", true)
            if objUid and tostring(objUid) == uid then
                hiddenEditObjects[#hiddenEditObjects + 1] = {
                    element = obj,
                    alpha = getElementAlpha(obj),
                    collisions = getElementCollisionsEnabled(obj),
                }
                setElementAlpha(obj, 0)
                setElementCollisionsEnabled(obj, false)
            end
        end
    end
end

local function resolveModelTokenForEdit(modelTokenFromServer, modelId)
    if modelTokenFromServer and tostring(modelTokenFromServer) ~= "" then
        local token = tostring(modelTokenFromServer):lower()
        if resolveAccesoriosWorldModel(token) or isAccesoriosAliasToken(token) then
            return token
        end
    end
    return nil
end

local function restorePickModeAfterEditor()
    guiSetInputMode("allow_binds")
    if pickMode and ObjectTarget then
        if not ObjectTarget.isActive() then
            ObjectTarget.setActive(true, true)
        end
        showCursor(false)
    else
        showCursor(false)
    end
end

local function startGizmo()
    if not useGizmo or not ObjectGizmo then
        return
    end
    syncTransformFromPreview()
    local target = (previewObject and isElement(previewObject)) and previewObject or nil
    ObjectGizmo.enable(target, objX, objY, objZ, objRX, objRY, objRZ, onGizmoTransform)
    showCursor(true)
end

local function stopGizmo()
    if ObjectGizmo and ObjectGizmo.isActive() then
        ObjectGizmo.disable()
    end
end

-- forward declarations (confirmObjectPlacement usa destroyPreview)
local destroyPreview
local confirmObjectPlacement

-- ============================================================
-- TEMA UI (Config.UI)
-- ============================================================
local function C(r, g, b, a) return tocolor(r, g, b, a or 255) end

local UI_THEME = (Config and Config.UI) or {}
local UI_COL   = UI_THEME.colors or {}
local UI_STR   = UI_THEME.strings or {}
local UIL      = UI_THEME.layout or {}

local function uiCol(name, r, g, b, a)
    local c = UI_COL[name]
    if type(c) == "table" then
        return C(c[1], c[2], c[3], c[4] or (a or 255))
    end
    return C(r or 255, g or 255, b or 255, a or 255)
end

local function uiStr(name, fallback)
    local s = UI_STR[name]
    if s and s ~= "" then return s end
    return fallback
end

local COPY_MSG_COL = (Config and Config.colorCopy) or { 61, 214, 200 }

local function getEditorTransform()
    if useGizmo and ObjectGizmo and ObjectGizmo.isActive() then
        return ObjectGizmo.getTransform()
    end
    return objX, objY, objZ, objRX, objRY, objRZ
end

local function formatCoordsClipboard(x, y, z, rx, ry, rz)
    return string.format("%.3f, %.3f, %.3f, %.1f, %.1f, %.1f", x, y, z, rx, ry, rz)
end

local function clampScale(scale)
    local v = tonumber(scale) or 1
    if v < 0.01 then v = 0.01 end
    if v > 50 then v = 50 end
    return v
end

local function applyPreviewScale()
    if previewObject and isElement(previewObject) then
        setObjectScale(previewObject, clampScale(objScale))
    end
end

local function bumpPreviewScale(delta)
    objScale = clampScale(objScale + (tonumber(delta) or 0))
    applyPreviewScale()
    Notify.info("Escala: " .. string.format("%.2f", objScale) .. "  ([ - ] en editor)")
end

local function formatObjectLuaLine(model, x, y, z, rx, ry, rz, modelToken, scale)
    local m = tonumber(model) or 0
    local sc = clampScale(scale)
    local scalePart = (sc ~= 1) and (", scale = " .. string.format("%.3f", sc)) or ""
    if modelToken and modelToken ~= "" then
        return string.format(
            '{modelToken = "%s", model = %d, x = %.3f, y = %.3f, z = %.3f, rx = %.1f, ry = %.1f, rz = %.1f%s}',
            tostring(modelToken), m, x, y, z, rx, ry, rz, scalePart
        )
    end
    return string.format(
        "{model = %d, x = %.3f, y = %.3f, z = %.3f, rx = %.1f, ry = %.1f, rz = %.1f%s}",
        m, x, y, z, rx, ry, rz, scalePart
    )
end

local function copyToClipboard(text, okMsg)
    if not text or text == "" then return end
    setClipboard(text)
    Notify.success(okMsg or "Copiado al portapapeles.")
end

addEvent("crp_objetos:copyToClipboard", true)
addEventHandler("crp_objetos:copyToClipboard", root, function(data, okMsg)
    if type(data) == "table" then
        copyToClipboard(
            formatObjectLuaLine(data.model, data.x, data.y, data.z, data.rx, data.ry, data.rz, data.modelToken, data.scale),
            okMsg or "Objeto copiado al portapapeles."
        )
        return
    end
    copyToClipboard(data, okMsg)
end)

local function trimText(s)
    return tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function mapAccesoriosInputAlias(alias)
    local name = tostring(alias or ""):lower()
    if name == "" then return name end
    local map = Config and Config.AccesoriosObjectAliases
    if type(map) == "table" and map[name] then
        return tostring(map[name]):lower()
    end
    return name
end

local function resolveAccesoriosWorldModel(alias)
    local name = mapAccesoriosInputAlias(alias)
    if name == "" then return nil end
    local ok, modelId = pcall(function()
        if exports and exports.crp_accesorios and exports.crp_accesorios.getPlantWeedModelId then
            return exports.crp_accesorios:getPlantWeedModelId(name)
        end
        return false
    end)
    if ok and tonumber(modelId) then
        return tonumber(modelId)
    end
    return nil
end

local function isNativeGtaObjectModel(model)
    model = math.floor(tonumber(model) or 0)
    if model < 1 or model > 19999 then
        return false
    end
    if engineGetModelType then
        local t = engineGetModelType(model)
        if not t or t == "" then
            return false
        end
        return t == "object" or t == "vehicle" or t == "ped"
    end
    return false
end

local function tryCreateNativeObject(model, x, y, z, rx, ry, rz)
    if not isNativeGtaObjectModel(model) then
        return nil
    end
    local ok, created = pcall(function()
        return createObject(model, x, y, z, rx or 0, ry or 0, rz or 0)
    end)
    if ok and isElement(created) then
        return created
    end
    return nil
end

local function tryNewmodelsCreate(model, x, y, z, rx, ry, rz)
    if not (exports.newmodels_red and exports.newmodels_red.createObject) then
        return nil
    end
    local ok, created = pcall(function()
        return exports.newmodels_red:createObject(
            model, x, y, z, tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0
        )
    end)
    if ok and isElement(created) then
        return created
    end
    return nil
end

local function resolveModelFromInput(text)
    local raw = trimText(text)
    if raw == "" then return nil, nil, "empty" end

    local aliasName = mapAccesoriosInputAlias(raw)
    local aliasModelId = resolveAccesoriosWorldModel(aliasName)
    if aliasModelId then
        return aliasModelId, aliasName, "alias"
    end

    local numeric = tonumber(raw)
    if numeric and numeric > 19999 then
        return math.floor(numeric), tostring(math.floor(numeric)), "custom"
    end
    if numeric and numeric >= 1 and numeric <= 19999 then
        local id = math.floor(numeric)
        if isNativeGtaObjectModel(id) then
            return id, tostring(id), "numeric"
        end
        return id, tostring(id), "custom"
    end

    local name = raw:lower()
    if exports and exports.crp_accesorios and exports.crp_accesorios.getPlantWeedModelId then
        return nil, name, "alias_unavailable"
    end

    return nil, raw, "invalid"
end

local function closeInputPanel()
    destroyPreview()
    panelActivo = false
    inputText = ""
    editUID = nil
    guiSetInputMode("allow_binds")
    syncInputUiLoop()
end

-- ============================================================
-- PREVIEW DEL OBJETO
-- ============================================================
local function destroyWorldObjectElement(obj)
    if not isElement(obj) then return end
    if exports.crp_accesorios and exports.crp_accesorios.destroyPlantWeedObject then
        pcall(function()
            exports.crp_accesorios:destroyPlantWeedObject(obj)
        end)
    end
    if isElement(obj) then
        destroyElement(obj)
    end
end

destroyPreview = function()
    if isElement(previewObject) then
        destroyWorldObjectElement(previewObject)
    end
    previewObject = nil
    lastPreviewID = -1
    lastPreviewToken = nil
    previewUsesAccesorios = false
end

addEvent("crp_objetos:syncDestroyByUid", true)
addEventHandler("crp_objetos:syncDestroyByUid", root, function(uid)
    uid = tostring(uid or "")
    if uid == "" then return end
    if editUID and tostring(editUID) == uid then
        restoreHiddenEditObjects()
    end
    if ObjectTarget and ObjectTarget.isOpen() then
        ObjectTarget.close()
    end
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        local objUid = getElementData(obj, "crp_objetos:uid", true)
        if objUid and tostring(objUid) == uid and obj ~= previewObject then
            destroyWorldObjectElement(obj)
        end
    end
end)

confirmObjectPlacement = function()
    if not editorActivo then
        return false
    end
    if not previewObject or not isElement(previewObject) then
        Notify.warning("No hay objeto en preview para colocar.")
        return false
    end
    if ObjectGizmo and ObjectGizmo.isActive() then
        objX, objY, objZ, objRX, objRY, objRZ = ObjectGizmo.getTransform()
    end
    local wasEdit = editUID ~= nil and tostring(editUID) ~= ""
    if previewObject and isElement(previewObject) then
        objScale = clampScale(getObjectScale(previewObject))
    end
    triggerServerEvent("saveObjectPosition", localPlayer,
        modeloID, objX, objY, objZ, objRX, objRY, objRZ, editUID, modeloToken, objScale)
    if wasEdit then
        hiddenEditObjects = {}
    else
        restoreHiddenEditObjects()
    end
    stopGizmo()
    destroyPreview()
    editorActivo = false
    modeloID     = 0
    modeloToken  = nil
    editUID      = nil
    objScale     = 1
    syncEditorUiLoops()
    restorePickModeAfterEditor()
    return true
end

local function isAccesoriosAliasToken(token)
    local t = mapAccesoriosInputAlias(token)
    if t == "" then return false end
    if resolveAccesoriosWorldModel(t) ~= nil then
        return true
    end
    local raw = tostring(token or ""):lower()
    if raw ~= t and resolveAccesoriosWorldModel(raw) ~= nil then
        return true
    end
    return false
end

local function getSpawnPosInFront(distance)
    local px, py, pz = getElementPosition(localPlayer)
    local cx, cy, cz, lx, ly, lz = getCameraMatrix()
    local fdx = lx - cx
    local fdy = ly - cy
    local fdl = math.sqrt(fdx*fdx + fdy*fdy)
    if fdl < 0.001 then fdl = 1 end
    fdx = fdx / fdl
    fdy = fdy / fdl
    return px + fdx * distance, py + fdy * distance, pz
end

local function createPreview(model, x, y, z, token, sourceKind)
    destroyPreview()
    model = tonumber(model)
    if not model or model < 1 then
        return false
    end

    local obj = nil
    local aliasToken = isAccesoriosAliasToken(token) and tostring(token):lower() or nil
    local isCustomModel = aliasToken or sourceKind == "alias" or sourceKind == "custom" or model > 19999
    local interior = getElementInterior(localPlayer)
    local dimension = getElementDimension(localPlayer)

    -- 1) Alias crp_accesorios (lavadora, maquina, etc.)
    if aliasToken and exports.crp_accesorios and exports.crp_accesorios.createPlantWeedObject then
        local ok, created = pcall(function()
            return exports.crp_accesorios:createPlantWeedObject(
                aliasToken, x, y, z, 0, 0, 0, interior, dimension
            )
        end)
        if ok and isElement(created) then
            obj = created
            previewUsesAccesorios = true
            lastPreviewToken = aliasToken
        end
    end

    -- 2) newmodels_red (IDs custom registrados)
    if not obj and (isCustomModel or model > 19999 or not isNativeGtaObjectModel(model)) then
        obj = tryNewmodelsCreate(model, x, y, z, 0, 0, 0)
    end

    -- 3) Solo modelos GTA vanilla válidos (pcall — evita spam invalid model id)
    if not obj then
        obj = tryCreateNativeObject(model, x, y, z, 0, 0, 0)
    end

    if not isElement(obj) then
        lastPreviewID = model
        lastPreviewToken = aliasToken
        return false
    end

    previewObject = obj
    setElementAlpha(previewObject, (Config and Config.previewAlpha) or 150)
    setElementInterior(previewObject, interior)
    setElementDimension(previewObject, dimension)
    lastPreviewID = model
    lastPreviewToken = aliasToken
    return true
end

-- ============================================================
-- PREVIEW EN TIEMPO REAL MIENTRAS SE ESCRIBE EL ID
-- Actualiza la posicion del objeto para que siga al jugador
-- ============================================================
addEventHandler("onClientPreRender", root, function()
    -- Idle: no gastar PreRender si no hay panel ni preview
    if not panelActivo and not (previewObject and isElement(previewObject)) then
        return
    end

    -- Mantener alpha siempre en 150
    if previewObject and isElement(previewObject) then
        if getElementAlpha(previewObject) ~= 150 then
            setElementAlpha(previewObject, 150)
        end
    end

    -- Preview flotante mientras el panel de input esta abierto
    if panelActivo then
        local id, normalized, sourceKind = resolveModelFromInput(inputText)
        -- Evitar preview con IDs parciales (ej. 5100 al escribir 51009)
        if id and sourceKind == "custom" and id >= 5000 and id < 51000 then
            id = nil
        end
        if id then
            local nx, ny, nz = getSpawnPosInFront(5)
            local token = (sourceKind == "alias") and normalized or nil

            if id ~= lastPreviewID or (not previewObject and token ~= lastPreviewToken) then
                createPreview(id, nx, ny, nz, token, sourceKind)
            elseif previewObject and isElement(previewObject) then
                setElementPosition(previewObject, nx, ny, nz)
            end
        else
            if previewObject and lastPreviewID ~= -1 then
                destroyPreview()
            end
        end
        return
    end
end)

-- ============================================================
-- HELPERS DE DIBUJO — SVG 1:1 (sin estirar texturas)
-- ============================================================
local UI = {
    pad = UIL.pad or 12,
    gap = UIL.gap or 6,
    pillH = UIL.pillH or 34,
    axisW = UIL.axisW or 40,
    footerW = UIL.footerW or 108,
    inputBarMaxW = UIL.inputBarMaxW or 720,
    inputBarH = UIL.inputBarH or 92,
    inputBarBottom = UIL.inputBarBottom or 32,
    editorToolH = UIL.editorToolH or 90,
    editorInfoRowH = UIL.editorInfoRowH or 26,
    editorControlRowH = UIL.editorControlRowH or 38,
    editorToolBottom = UIL.editorToolBottom or 24,
    editorToolMaxW = UIL.editorToolMaxW or 900,
    wasdW = UIL.wasdW or 148,
    wasdH = UIL.wasdH or 132,
    wasdMargin = UIL.wasdMargin or 20,
}

local function drawRect(x, y, w, h, col)
    dxDrawRectangle(x, y, w, h, col)
end

local function uiStretch(name, x, y, w, h, col)
    if GizmoAssets and GizmoAssets.drawUi then
        return GizmoAssets.drawUi(name, x, y, w, h, col or tocolor(255, 255, 255, 255), false)
    end
    return false
end

local function uiPanel(name, x, y, w, h)
    if uiStretch(name, x, y, w, h) then
        return
    end
    local bg = uiCol("bgPanel", 20, 18, 24, 248)
    drawRect(x, y, w, h, bg)
    drawRect(x, y, w, 3, uiCol("accent", 201, 150, 46, 255))
end

local function inputBarRect()
    local w = math.min(screenW - 40, UI.inputBarMaxW)
    local h = UI.inputBarH
    local x = (screenW - w) * 0.5
    local y = screenH - h - UI.inputBarBottom
    return x, y, w, h
end

local function editorToolRect()
    local w = math.min(screenW - 40, UI.editorToolMaxW)
    local h = UI.editorToolH
    local x = (screenW - w) * 0.5
    local y = screenH - h - UI.editorToolBottom
    return x, y, w, h
end

local function uiExact(name, x, y, fallback)
    if GizmoAssets and GizmoAssets.drawUiExact and GizmoAssets.drawUiExact(name, x, y) then
        return true
    end
    if fallback and GizmoAssets and GizmoAssets.getUiSize then
        local fw, fh = GizmoAssets.getUiSize(name)
        if fw then drawRect(x, y, fw, fh, fallback) end
    end
    return false
end

local function uiFont(bold)
    if GizmoAssets and GizmoAssets.getUiFont then
        return GizmoAssets.getUiFont(bold == true)
    end
    return bold and "default-bold" or "default"
end

-- Texto siempre encima de SVG (postGUI) y escala 1 (custom fonts fallan con scale<1)
local function uiText(txt, x, y, w, h, col, bold, ax, ay)
    if not txt or txt == "" then return end
    dxDrawText(
        txt, x, y, w, h,
        col or C(255, 255, 255),
        1,
        uiFont(bold),
        ax or "left",
        ay or "center",
        true, false, false, false
    )
end

-- ============================================================
-- HUD DE MOVIMIENTO (editor activo) — SVG + botones clicables
-- ============================================================
local hudBtns = {}
local hudHoverId = nil
local hudActiveId = nil
local hudBtnScale = {}

local HUD_AXIS_COL = {
    x = uiCol("axisX", 230, 60, 60),
    y = uiCol("axisY", 70, 220, 90),
    z = uiCol("axisZ", 70, 140, 255),
}

local function hudCursorPos()
    if not isCursorShowing() then return nil, nil end
    local mx, my = getCursorPosition()
    if not mx then return nil, nil end
    return mx * screenW, my * screenH
end

local function hudPointIn(btn, px, py)
    return px >= btn.x and px <= btn.x + btn.w and py >= btn.y and py <= btn.y + btn.h
end

local function hudAdd(id, x, y, w, h, label, accent, kind)
    hudBtns[#hudBtns + 1] = {
        id = id, x = x, y = y, w = w, h = h,
        label = label, accent = accent, kind = kind or "btn",
    }
end

local function hudLerpScale(id, hover, active)
    local target = (hover or active) and 1.07 or 1.0
    local cur = hudBtnScale[id] or 1.0
    cur = cur + (target - cur) * 0.22
    if math.abs(cur - target) < 0.002 then
        cur = target
    end
    hudBtnScale[id] = cur
    return cur
end

local function hudDrawScaled(name, btn, hover, active, fallback)
    local s = hudLerpScale(btn.id, hover, active)
    local w, h = btn.w * s, btn.h * s
    local x = btn.x + (btn.w - w) * 0.5
    local y = btn.y + (btn.h - h) * 0.5
    if GizmoAssets and GizmoAssets.drawUi then
        GizmoAssets.drawUi(name, x, y, w, h, tocolor(255, 255, 255, 255), false)
    elseif fallback then
        drawRect(x, y, w, h, fallback)
    end
end

local function hudDrawBtnBg(btn, hover, active)
    if btn.kind == "footer_ok" then
        hudDrawScaled("btn_footer_ok", btn, hover, active, uiCol("bgPanel", 20, 18, 24, 240))
        return
    end
    if btn.kind == "footer_cancel" then
        hudDrawScaled("btn_footer_cancel", btn, hover, active, uiCol("bgPanel", 20, 18, 24, 240))
        return
    end
    if btn.kind == "copy" then
        local key = (hover or active) and "btn_copy_on" or "btn_copy"
        hudDrawScaled(key, btn, hover, active, uiCol("btnIdle", 34, 32, 42, 240))
        return
    end
    if btn.kind == "axis" then
        hudDrawScaled("btn_axis", btn, hover, active, uiCol("btnIdle", 34, 32, 42, 250))
        drawRect(btn.x, btn.y, 4, btn.h, btn.accent or uiCol("text"))
        return
    end
    local key = (active or hover) and "btn_sm_on" or "btn_sm"
    if hover or active then
        hudDrawScaled(key, btn, hover, active, uiCol("btnActive", 92, 72, 36, 250))
    else
        uiExact(key, btn.x, btn.y, uiCol("btnIdle", 34, 32, 42, 250))
        hudBtnScale[btn.id] = 1.0
    end
end

local function hudDrawBtnText(btn, active)
    if btn.kind == "axis" then
        uiText(string.upper(btn.label), btn.x + 4, btn.y, btn.x + btn.w, btn.y + btn.h, btn.accent, true, "center", "center")
        return
    end
    if btn.kind == "footer_ok" then
        uiText(btn.label, btn.x, btn.y, btn.x + btn.w, btn.y + btn.h, uiCol("footerOk", 134, 239, 172), true, "center", "center")
        return
    end
    if btn.kind == "footer_cancel" then
        uiText(btn.label, btn.x, btn.y, btn.x + btn.w, btn.y + btn.h, uiCol("footerCancel", 252, 165, 165), true, "center", "center")
        return
    end
    if btn.kind == "copy" then
        uiText(btn.label, btn.x + 20, btn.y, btn.x + btn.w, btn.y + btn.h, uiCol("copy", 61, 214, 200), true, "center", "center")
        return
    end
    local col = (active) and uiCol("accentBright", 232, 184, 77) or uiCol("text", 240, 235, 228)
    uiText(btn.label, btn.x, btn.y, btn.x + btn.w, btn.y + btn.h, col, true, "center", "center")
end

local function hudFindAt(px, py)
    for i = #hudBtns, 1, -1 do
        local b = hudBtns[i]
        if hudPointIn(b, px, py) then
            return b
        end
    end
    return nil
end

local function hudCancelEditor()
    stopGizmo()
    destroyPreview()
    restoreHiddenEditObjects()
    editorActivo = false
    modeloID = 0
    modeloToken = nil
    editUID = nil
    objScale = 1
    syncEditorUiLoops()
    restorePickModeAfterEditor()
    Notify.warning("Colocación cancelada.")
end

local function hudApplyAction(id, down)
    if id == "btn_confirm" then
        if down then
            confirmObjectPlacement()
        end
        return
    end
    if id == "btn_cancel" then
        if down then
            hudCancelEditor()
        end
        return
    end
    if id == "btn_copy_coords" then
        if down then
            local x, y, z, rx, ry, rz = getEditorTransform()
            copyToClipboard(formatCoordsClipboard(x, y, z, rx, ry, rz), "Coordenadas copiadas (x,y,z,rx,ry,rz).")
        end
        return
    end
    if id == "btn_copy_lua" then
        if down then
            local x, y, z, rx, ry, rz = getEditorTransform()
            copyToClipboard(
                formatObjectLuaLine(modeloID, x, y, z, rx, ry, rz, modeloToken, objScale),
                "Linea Lua del objeto copiada."
            )
        end
        return
    end

    if not useGizmo or not ObjectGizmo or not ObjectGizmo.isActive() then return end

    if id == "mode_move" then
        ObjectGizmo.setMode(ObjectGizmo.MODE_TRANSLATE())
    elseif id == "mode_rot" then
        ObjectGizmo.setMode(ObjectGizmo.MODE_ROTATE())
    elseif id == "space_local" then
        ObjectGizmo.setSpace("local")
    elseif id == "space_world" then
        ObjectGizmo.setSpace("world")
    elseif down then
        local axis = id:match("^move_(%w)$") or id:match("^rot_(%w)$")
        if axis then
            local mode = id:find("^move_") and ObjectGizmo.MODE_TRANSLATE() or ObjectGizmo.MODE_ROTATE()
            ObjectGizmo.setMode(mode)
            ObjectGizmo.beginDrag(axis, mode, true)
        end
    elseif not down then
        if ObjectGizmo.isDragging() then
            ObjectGizmo.endDrag()
        end
    end
end

local function handleEditorHudClick(button, stateDown)
    if not editorActivo or button ~= "left" then return false end
    local px, py = hudCursorPos()
    if not px then return false end

    if stateDown == "down" then
        local hit = hudFindAt(px, py)
        if not hit then return false end
        hudActiveId = hit.id
        hudApplyAction(hit.id, true)
        return true
    end

    if hudActiveId then
        hudApplyAction(hudActiveId, false)
        hudActiveId = nil
        return true
    end
    return false
end

local function updateEditorHudHover()
    if not editorActivo then
        hudHoverId = nil
        return
    end
    local px, py = hudCursorPos()
    if not px then
        hudHoverId = nil
        return
    end
    local hit = hudFindAt(px, py)
    hudHoverId = hit and hit.id or nil
end

local function drawHUD()
    if not editorActivo then return end

    hudBtns = {}

    local pad, gap = UI.pad, UI.gap
    local pillH, axisW = UI.pillH, UI.axisW
    local footerW = UI.footerW

    local gizmoActive = useGizmo and ObjectGizmo and ObjectGizmo.isActive()
    local isRot, isLocal = false, false
    if gizmoActive then
        isRot = ObjectGizmo.getMode() == ObjectGizmo.MODE_ROTATE()
        isLocal = ObjectGizmo.getSpace() == "local"
    end

    -- ── Dock inferior: fila info + fila controles (sin barra arriba) ──
    local toolX, toolY, toolW, toolH = editorToolRect()
    uiPanel("dock_editor", toolX, toolY, toolW, toolH)

    local infoY = toolY + pad
    local infoH = UI.editorInfoRowH
    local ctrlBlockY = infoY + infoH + pad
    local rowH = UI.editorControlRowH
    pillH = math.min(pillH, rowH)
    local rowY = ctrlBlockY + math.floor((rowH - pillH) * 0.5)

    local modelStr = (modeloID > 0) and tostring(modeloID) or "—"
    uiText("#" .. modelStr, toolX + pad, infoY, toolX + 56, infoY + infoH, uiCol("model"), true, "left", "center")

    if previewObject and isElement(previewObject) then
        uiText(
            string.format("P %.1f %.1f %.1f", objX, objY, objZ),
            toolX + 58, infoY, toolX + toolW * 0.52, infoY + infoH,
            uiCol("pos"), false, "left", "center"
        )
        uiText(
            string.format("R %.0f %.0f %.0f", objRX, objRY, objRZ),
            toolX + toolW * 0.42, infoY, toolX + toolW - 188, infoY + infoH,
            uiCol("rot"), false, "left", "center"
        )
        local copyW = 80
        local copyH = infoH - 2
        hudAdd("btn_copy_coords", toolX + toolW - pad - copyW * 2 - gap, infoY + 1, copyW, copyH, uiStr("btnCoords", "Coords"), nil, "copy")
        hudAdd("btn_copy_lua", toolX + toolW - pad - copyW, infoY + 1, copyW, copyH, uiStr("btnLua", "Lua"), nil, "copy")
    else
        uiText("Sin preview", toolX + 58, infoY, toolX + toolW - pad, infoY + infoH, uiCol("textDim"), false, "left", "center")
    end

    uiStretch("divider_h", toolX + pad, infoY + infoH + 1, toolW - pad * 2, 2)

    local x = toolX + pad
    local pillW = 64
    if gizmoActive then
        hudAdd("mode_move", x, rowY, pillW, pillH, "Mover", nil, "btn")
        x = x + pillW + gap
        hudAdd("mode_rot", x, rowY, pillW, pillH, "Rotar", nil, "btn")
        x = x + pillW + gap
        hudAdd("space_local", x, rowY, pillW, pillH, "Local", nil, "btn")
        x = x + pillW + gap
        hudAdd("space_world", x, rowY, pillW, pillH, "Mundo", nil, "btn")
        x = x + pillW + gap + 4

        uiStretch("sep_v", x, rowY + 3, 2, pillH - 6)
        x = x + gap + 4

        local prefix = isRot and "rot_" or "move_"
        for _, ax in ipairs({ "x", "y", "z" }) do
            hudAdd(prefix .. ax, x, rowY, axisW, pillH, ax, HUD_AXIS_COL[ax], "axis")
            x = x + axisW + gap
        end
    end

    local cancelX = toolX + toolW - pad - footerW
    local okX = cancelX - gap - footerW
    hudAdd("btn_confirm", okX, rowY, footerW, pillH, uiStr("btnPlace", "Guardar"), nil, "footer_ok")
    hudAdd("btn_cancel", cancelX, rowY, footerW, pillH, uiStr("btnCancel", "Descartar"), nil, "footer_cancel")

    -- ── WASD + Q/E: grilla 3x3, centrada vertical, sin solapar ──
    if useWASD then
        local keyS, keyGap = 36, 8
        local cols, rows = 3, 3
        local gridW = cols * keyS + (cols - 1) * keyGap
        local gridH = rows * keyS + (rows - 1) * keyGap
        local wx = UI.wasdMargin
        local wy = math.floor((screenH - gridH) * 0.5)
        local panelPad = 10
        uiPanel("dock_keyboard", wx - panelPad, wy - panelPad, gridW + panelPad * 2, gridH + panelPad * 2)

        local function keyPos(col, row)
            return wx + col * (keyS + keyGap), wy + row * (keyS + keyGap)
        end

        local function drawKey(col, row, letter, texName, colTint)
            local kx, ky = keyPos(col, row)
            local tex = texName or "key_cap"
            uiExact(tex, kx, ky, uiCol("btnIdle", 34, 32, 42, 250))
            uiText(letter, kx, ky, kx + keyS, ky + keyS, colTint or uiCol("text"), true, "center", "center")
        end

        drawKey(1, 0, "W")
        drawKey(0, 1, "A")
        drawKey(1, 1, "S")
        drawKey(2, 1, "D")
        drawKey(0, 2, "Q", "key_cap_q", uiCol("keyQ"))
        drawKey(2, 2, "E", "key_cap_e", uiCol("keyE"))
    end

    for _, btn in ipairs(hudBtns) do
        local active = (hudActiveId == btn.id)
        if btn.id == "mode_move" then active = not isRot
        elseif btn.id == "mode_rot" then active = isRot
        elseif btn.id == "space_local" then active = isLocal
        elseif btn.id == "space_world" then active = not isLocal
        end
        local hover = (hudHoverId == btn.id)
        hudDrawBtnBg(btn, hover, active)
        hudDrawBtnText(btn, active)
    end
end

local editorRenderAttached = false
local inputRenderAttached = false
local gizmoHudAttached = false

local function drawGizmoHud()
    if editorActivo and useGizmo and ObjectGizmo and ObjectGizmo.isActive() then
        ObjectGizmo.draw()
    end
end

syncEditorUiLoops = function()
    if editorActivo and not editorRenderAttached then
        addEventHandler("onClientRender", root, drawHUD)
        editorRenderAttached = true
    elseif not editorActivo and editorRenderAttached then
        removeEventHandler("onClientRender", root, drawHUD)
        editorRenderAttached = false
    end
    local needGizmo = editorActivo and useGizmo
    if needGizmo and not gizmoHudAttached then
        addEventHandler("onClientHUDRender", root, drawGizmoHud)
        gizmoHudAttached = true
    elseif not needGizmo and gizmoHudAttached then
        removeEventHandler("onClientHUDRender", root, drawGizmoHud)
        gizmoHudAttached = false
    end
end

-- ============================================================
-- PANEL DE INPUT  (con preview en tiempo real)
-- ============================================================
local function drawInputPanel()
    if not panelActivo then return end

    local bx, by, bw, bh = inputBarRect()
    local pad = UI.pad
    local gap = UI.gap
    uiPanel("dock_input", bx, by, bw, bh)

    local id, normalized, sourceKind = resolveModelFromInput(inputText)
    local statusMsg, statusCol, statusOk

    if #inputText == 0 then
        statusMsg = "—"
        statusCol = uiCol("textMuted")
    elseif id then
        statusOk = true
        local src = (sourceKind == "alias") and normalized or id
        statusMsg = "#" .. tostring(id) .. " · " .. tostring(src)
        statusCol = uiCol("success")
    else
        statusMsg = (sourceKind == "alias_unavailable")
            and ("Alias '" .. tostring(normalized) .. "' no existe")
            or "ID no valido"
        statusCol = uiCol("error")
    end

    local labelW = 118
    local statusW = 160
    local fieldX = bx + pad + labelW
    local fieldW = bw - pad * 2 - labelW - statusW - gap
    local rowY = by + 14
    local rowH = 36

    uiText(uiStr("inputTitle", "Colocar"), bx + pad, rowY, bx + pad + labelW, rowY + rowH, uiCol("accentBright"), true, "left", "center")

    uiStretch("input_field", fieldX, rowY, fieldW, rowH)

    local cursor = (math.floor(getTickCount() / 480) % 2 == 0) and "|" or ""
    local hint = uiStr("inputHint", "ID o alias...")
    local shown = (#inputText > 0) and (inputText .. cursor) or (hint .. cursor)
    local inputCol = (#inputText > 0) and uiCol("text") or uiCol("textMuted")
    uiText(shown, fieldX + 10, rowY, fieldX + fieldW - 8, rowY + rowH, inputCol, true, "left", "center")

    local statusX = fieldX + fieldW + gap
    if statusOk then
        uiStretch("chip_ok", statusX, rowY, statusW, rowH)
    elseif id == nil and #inputText > 0 then
        uiStretch("chip_err", statusX, rowY, statusW, rowH)
    end
    uiText(statusMsg, statusX + 22, rowY, statusX + statusW - 6, rowY + rowH, statusCol, false, "right", "center")

    uiText(
        uiStr("inputFooter", "Enter confirmar  ·  Esc cancelar"),
        bx + pad, by + bh - 26, bx + bw - pad, by + bh - 8,
        uiCol("textDim"), false, "left", "center"
    )
end

syncInputUiLoop = function()
    if panelActivo and not inputRenderAttached then
        addEventHandler("onClientRender", root, drawInputPanel)
        inputRenderAttached = true
    elseif not panelActivo and inputRenderAttached then
        removeEventHandler("onClientRender", root, drawInputPanel)
        inputRenderAttached = false
    end
end

-- ============================================================
-- TECLADO
-- ============================================================
addEventHandler("onClientKey", root, function(key, pressed)
    if not pressed then return end

    -- ===== PANEL INPUT =====
    if panelActivo then
        if key == "escape" then
            closeInputPanel()
            cancelEvent()

        elseif key == "backspace" then
            if #inputText > 0 then
                inputText = inputText:sub(1, #inputText - 1)
            end
            -- Si borramos todo, destruir preview
            if #inputText == 0 then
                destroyPreview()
            end
            cancelEvent()

        elseif key == "return" or key == "enter" then
            local id, normalized, sourceKind = resolveModelFromInput(inputText)
            if id then
                modeloID    = id
                modeloToken = tostring(normalized or id)
                panelActivo = false
                inputText   = ""
                guiSetInputMode("allow_binds")
                syncInputUiLoop()

                -- Usar la posicion actual del preview si ya existe,
                -- sino calcular posicion frente al jugador
                if previewObject and isElement(previewObject) then
                    objX, objY, objZ = getElementPosition(previewObject)
                else
                    objX, objY, objZ = getSpawnPosInFront(5)
                end
                objRX, objRY, objRZ = 0, 0, 0

                -- Si no habia preview, crear uno ahora
                if not (previewObject and isElement(previewObject)) then
                    if not createPreview(modeloID, objX, objY, objZ, modeloToken, sourceKind) then
                        Notify.error("No se pudo crear preview. ¿crp_accesorios y newmodels_red iniciados?")
                        cancelEvent()
                        return
                    end
                else
                    -- Ya existe, solo asegurarse del alpha
                    setElementAlpha(previewObject, 150)
                    lastPreviewID = modeloID
                end

                editorActivo = true
                syncEditorUiLoops()
                startGizmo()
                if sourceKind == "alias" then
                    Notify.success("Modelo " .. tostring(normalized) .. " (#" .. modeloID .. ") activo. WASD mover, ENTER colocar, ESC cancelar.")
                else
                    Notify.success("Modelo " .. modeloID .. " activo. WASD mover, ENTER colocar, ESC cancelar.")
                end
            else
                if sourceKind == "alias_unavailable" then
                    Notify.error("Alias '" .. tostring(normalized) .. "' no disponible. Verifica crp_accesorios.")
                else
                    Notify.error("Entrada inválida. Usa 1-19999 o alias (aretas, anillo, manilla, plant1...).")
                end
                inputText = ""
                destroyPreview()
            end
            cancelEvent()

        elseif #key == 1 then
            local lower = key:lower()
            if lower:match("[a-z0-9_]") and #inputText < 24 then
                inputText = inputText .. lower
            end
            cancelEvent()
        end
        return
    end

    -- ===== EDITOR (mover objeto) =====
    if editorActivo then
        if key == "escape" then
            hudCancelEditor()

        elseif key == "return" or key == "enter" then
            confirmObjectPlacement()
            cancelEvent()

        elseif key == "[" or key == "]" then
            bumpPreviewScale(key == "[" and -0.05 or 0.05)
            cancelEvent()

        elseif useGizmo and ObjectGizmo and ObjectGizmo.isActive() then
            local km = (Config and Config.keyGizmoMode) or "g"
            local ks = (Config and Config.keyGizmoSpace) or "l"
            local kc = (Config and Config.keyGizmoCursor) or "f"
            if key == km then
                local m = ObjectGizmo.toggleMode()
                Notify.info(m == ObjectGizmo.MODE_ROTATE() and "Gizmo: rotación" or "Gizmo: movimiento")
                cancelEvent()
            elseif key == ks then
                local s = ObjectGizmo.toggleSpace()
                Notify.info(s == "local" and "Gizmo: ejes locales" or "Gizmo: ejes mundo")
                cancelEvent()
            elseif key == kc then
                showCursor(not isCursorShowing())
                cancelEvent()
            end

        elseif key == "mouse_wheel_up" then
            local rStep = rotSpeed
            local lateralAxis = getKeyState("lshift") or getKeyState("rshift")
            if getKeyState("lalt") or getKeyState("ralt") then
                rStep = rotSpeed * rotSpeedFine
            end
            if lateralAxis then
                objRY = (objRY - rStep + 360) % 360
            else
                objRZ = (objRZ - rStep + 360) % 360
            end
            setElementRotation(previewObject, objRX, objRY, objRZ)
            if ObjectGizmo and ObjectGizmo.isActive() then ObjectGizmo.setTransform(objX, objY, objZ, objRX, objRY, objRZ) end
        elseif key == "mouse_wheel_down" then
            local rStep = rotSpeed
            local lateralAxis = getKeyState("lshift") or getKeyState("rshift")
            if getKeyState("lalt") or getKeyState("ralt") then
                rStep = rotSpeed * rotSpeedFine
            end
            if lateralAxis then
                objRY = (objRY + rStep) % 360
            else
                objRZ = (objRZ + rStep) % 360
            end
            setElementRotation(previewObject, objRX, objRY, objRZ)
            if ObjectGizmo and ObjectGizmo.isActive() then ObjectGizmo.setTransform(objX, objY, objZ, objRX, objRY, objRZ) end
        end
    end
end)

-- Rotación rápida con rueda del mouse (eje RZ)
addEventHandler("onClientKey", root, function(key, pressed)
    if not pressed then return end
    if not editorActivo then return end
    if not previewObject or not isElement(previewObject) then return end

    local step = rotSpeed
    local lateralAxis = getKeyState("lshift") or getKeyState("rshift")
    if getKeyState("lalt") or getKeyState("ralt") then
        step = rotSpeed * rotSpeedFine
    end

    if key == "mouse_wheel_up" then
        if lateralAxis then
            objRY = (objRY - step + 360) % 360
        else
            objRZ = (objRZ - step + 360) % 360
        end
        setElementRotation(previewObject, objRX, objRY, objRZ)
        if ObjectGizmo and ObjectGizmo.isActive() then ObjectGizmo.setTransform(objX, objY, objZ, objRX, objRY, objRZ) end
        cancelEvent()
    elseif key == "mouse_wheel_down" then
        if lateralAxis then
            objRY = (objRY + step) % 360
        else
            objRZ = (objRZ + step) % 360
        end
        setElementRotation(previewObject, objRX, objRY, objRZ)
        if ObjectGizmo and ObjectGizmo.isActive() then ObjectGizmo.setTransform(objX, objY, objZ, objRX, objRY, objRZ) end
        cancelEvent()
    end
end)

-- ============================================================
-- MOVIMIENTO CONTINUO (editor activo con WASD)
-- ============================================================
addEventHandler("onClientPreRender", root, function()
    if editorActivo and useGizmo and ObjectGizmo and ObjectGizmo.isActive() then
        syncTransformFromPreview()
    end

    if not editorActivo or not previewObject or not isElement(previewObject) then return end

    if not useWASD or (ObjectGizmo and ObjectGizmo.isDragging()) then return end

    local keyRotStep = rotSpeed
    if getKeyState("lalt") or getKeyState("ralt") then
        keyRotStep = rotSpeed * rotSpeedFine
    end

    local cx,cy,cz,lx,ly,lz = getCameraMatrix()
    local fdx = lx - cx
    local fdy = ly - cy
    local fdl = math.sqrt(fdx*fdx + fdy*fdy)
    if fdl < 0.001 then fdl = 1 end
    fdx = fdx/fdl
    fdy = fdy/fdl
    local rtX =  fdy
    local rtY = -fdx

    local fine = getKeyState("lalt") or getKeyState("ralt")
    local fast = getKeyState("lshift") or getKeyState("rshift")

    local xyStep = moveSpeed
    if fast then xyStep = moveSpeedFast end
    if fine then xyStep = moveSpeedFine end

    local zStep = zSpeed
    if fast and not fine then zStep = zSpeedFast end
    if fine then zStep = zSpeedFine end

    local moved = false
    if getKeyState("w") then objX = objX + fdx * xyStep; objY = objY + fdy * xyStep; moved = true end
    if getKeyState("s") then objX = objX - fdx * xyStep; objY = objY - fdy * xyStep; moved = true end
    if getKeyState("a") then objX = objX - rtX * xyStep; objY = objY - rtY * xyStep; moved = true end
    if getKeyState("d") then objX = objX + rtX * xyStep; objY = objY + rtY * xyStep; moved = true end
    if getKeyState("q") then objZ = objZ + zStep; moved = true end
    if getKeyState("e") then objZ = objZ - zStep; moved = true end
    if getKeyState("arrow_left")  then objRZ = (objRZ + keyRotStep) % 360; moved=true end
    if getKeyState("arrow_right") then objRZ = (objRZ - keyRotStep + 360) % 360; moved=true end
    if getKeyState("arrow_up")    then objRY = (objRY + keyRotStep) % 360; moved=true end
    if getKeyState("arrow_down")  then objRY = (objRY - keyRotStep + 360) % 360; moved=true end

    if moved then
        setElementPosition(previewObject, objX, objY, objZ)
        setElementRotation(previewObject, objRX, objRY, objRZ)
        if useGizmo and ObjectGizmo and ObjectGizmo.isActive() then
            ObjectGizmo.setTransform(objX, objY, objZ, objRX, objRY, objRZ)
        end
    end
end)

-- ============================================================
-- EVENTOS DESDE SERVIDOR
-- ============================================================
addEvent("openObjectEditor", true)
addEventHandler("openObjectEditor", root, function()
    if panelActivo or editorActivo then
        Notify.warning("Ya tienes el editor abierto.")
        return
    end
    editUID    = nil
    panelActivo = true
    inputText   = ""
    modeloToken = nil
    guiSetInputMode("no_binds_when_editing")
    syncInputUiLoop()
end)

addEvent("toggleObjectPickMode", true)
addEventHandler("toggleObjectPickMode", root, function()
    pickMode = not pickMode
    if ObjectTarget then
        ObjectTarget.setActive(pickMode)
    else
        if pickMode then
            guiSetInputMode("allow_binds")
            showCursor(false)
            Notify.interact("Clic en un objeto del sistema para ver opciones.", "ALT")
        else
            showCursor(false)
            Notify.info("Modo target desactivado.")
        end
    end
end)

if ObjectTarget then
    ObjectTarget.isEditorBusy = function()
        return editorActivo or panelActivo
    end
end

addEvent("crp_objetos:startObjectDuplicate", true)
addEventHandler("crp_objetos:startObjectDuplicate", root, function(data)
    if type(data) ~= "table" then return end
    if panelActivo or editorActivo then
        Notify.warning("Cierra el editor actual antes de duplicar.")
        return
    end

    editUID = nil
    modeloID = tonumber(data.model) or 0
    local token = data.modelToken
    if token and tostring(token) ~= "" then
        modeloToken = tostring(token)
    else
        modeloToken = nil
    end

    local ox = tonumber(data.offsetX) or 0.6
    local oy = tonumber(data.offsetY) or 0.0
    local oz = tonumber(data.offsetZ) or 0.0
    objX = (tonumber(data.x) or 0) + ox
    objY = (tonumber(data.y) or 0) + oy
    objZ = (tonumber(data.z) or 0) + oz
    objRX = tonumber(data.rx) or 0
    objRY = tonumber(data.ry) or 0
    objRZ = tonumber(data.rz) or 0
    objScale = clampScale(data.scale)

    destroyPreview()

    local editKind = isAccesoriosAliasToken(modeloToken) and "alias" or (modeloID > 19999 and "custom" or "numeric")
    if not createPreview(modeloID, objX, objY, objZ, modeloToken, editKind) then
        Notify.error("No se pudo crear la copia. Verifica crp_accesorios + newmodels_red.")
        return
    end
    if previewObject and isElement(previewObject) then
        setElementRotation(previewObject, objRX, objRY, objRZ)
        applyPreviewScale()
    end

    editorActivo = true
    showCursor(true)
    guiSetInputMode("no_binds_when_editing")
    syncEditorUiLoops()
    startGizmo()
    Notify.success("Copia lista: mueve el objeto y COLOCAR / ENTER para guardar otro igual.")
end)

addEvent("startObjectEdit", true)
addEventHandler("startObjectEdit", root, function(uid, model, x, y, z, rx, ry, rz, modelTokenFromServer, scaleFromServer)
    if panelActivo then
        panelActivo = false
        syncInputUiLoop()
    end
    destroyPreview()
    restoreHiddenEditObjects()

    editUID = tostring(uid)
    modeloID = tonumber(model) or 0
    modeloToken = resolveModelTokenForEdit(modelTokenFromServer, modeloID)
    objX, objY, objZ = tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0
    objRX, objRY, objRZ = tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0
    objScale = clampScale(scaleFromServer)

    hideObjectsByUid(editUID)

    local editKind = (modeloToken and isAccesoriosAliasToken(modeloToken)) and "alias" or (modeloID > 19999 and "custom" or "numeric")
    if not createPreview(modeloID, objX, objY, objZ, modeloToken, editKind) then
        Notify.error("No se pudo cargar preview del objeto. Reinicia crp_accesorios + newmodels_red.")
        return
    end
    if previewObject and isElement(previewObject) then
        setElementRotation(previewObject, objRX, objRY, objRZ)
        applyPreviewScale()
    end

    editorActivo = true
    syncEditorUiLoops()
    if ObjectTarget and ObjectTarget.isOpen and ObjectTarget.isOpen() then
        ObjectTarget.close()
    end
    showCursor(true)
    guiSetInputMode("no_binds_when_editing")
    startGizmo()
    Notify.success("Editando UID " .. editUID .. ". Gizmo: clic en ejes | G mover/rotar | L mundo/local | ALT fino | [ ] escala | ENTER guardar.")
end)

addEvent("forceSetObj", true)
addEventHandler("forceSetObj", root, function()
    if not confirmObjectPlacement() then
        Notify.warning("No hay objeto en colocación activa.")
    end
end)

addEventHandler("onClientCursorMove", root, function()
    if ObjectTarget and ObjectTarget.isActive and ObjectTarget.isActive() then
        ObjectTarget.updatePickHover()
    end
    if ObjectTarget and ObjectTarget.isOpen and ObjectTarget.isOpen() then
        local mx, my = getCursorPosition()
        if mx then
            local sw, sh = guiGetScreenSize()
            ObjectTarget.updateHover(mx * sw, my * sh)
        end
    end
    if editorActivo then
        updateEditorHudHover()
    end
    if editorActivo and useGizmo and ObjectGizmo and ObjectGizmo.isActive() then
        if not ObjectGizmo.isDragging() then
            ObjectGizmo.updateHover()
        end
        ObjectGizmo.onCursorMove()
    end
end)

addEventHandler("onClientClick", root, function(button, state, _, _, _, _, _, clickedElement)
    if editorActivo and handleEditorHudClick(button, state) then
        return
    end
    if editorActivo and useGizmo and ObjectGizmo and ObjectGizmo.isActive() then
        if ObjectGizmo.onClick(button, state) then
            return
        end
    end

    if ObjectTarget and (ObjectTarget.isActive() or ObjectTarget.isOpen()) then
        local sw, sh = guiGetScreenSize()
        local mx, my = getCursorPosition()
        local cx, cy = sw * 0.5, sh * 0.5
        if mx then
            cx, cy = mx * sw, my * sh
        end
        if ObjectTarget.handleClick(button, state, clickedElement, cx, cy) then
            return
        end
    end
end)
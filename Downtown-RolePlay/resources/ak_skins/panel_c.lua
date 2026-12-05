--[[ Puente F1 (PanelAyuda) ↔ casillero ak_skins ]]

local panelCache = {
    owned = { "default" },
    weapons = {
        ak = { id = 30, name = "AK-47", has = false, equipped = "default" },
        m4 = { id = 31, name = "M4", has = false, equipped = "default" },
    },
}

local helpThumbCache = {}

local function playerHasWeapon(id)
    if getPedWeapon(localPlayer) == id then
        return true
    end
    for slot = 0, 12 do
        if getPedWeapon(localPlayer, slot) == id then
            return true
        end
    end
    return false
end

function getAkSkinsCatalogForPanel()
    local function row(key, extra)
        extra = extra or {}
        extra.key = key
        extra.img = AKSkin_previewAbs and AKSkin_previewAbs(key, "ak") or AKSkin_asset("previews/" .. key .. ".png")
        extra.imgM4 = AKSkin_previewAbs and AKSkin_previewAbs(key, "m4") or AKSkin_asset("previews/m4_" .. key .. ".png")
        return extra
    end
    local rows = {
        row("default", {
            label = "Original",
            listName = "ORIGINAL",
            exclusivity = "comun",
            category = "clasico",
            desc = "El acabado original de fábrica.",
        }),
    }
    local skins = (AKSKIN and AKSKIN.SKINS) or {}
    for i = 1, #skins do
        local s = skins[i]
        rows[#rows + 1] = row(s.key, {
            label = s.label,
            listName = s.listName,
            exclusivity = s.exclusivity,
            category = s.category,
            desc = s.desc,
            season = s.season,
            price = s.price,
        })
    end
    return rows
end

function AKSkin_helpGetThumb(key, weap)
    key = tostring(key or "default")
    local cacheKey = (weap == "m4" and "m4_" or "ak_") .. key
    local cached = helpThumbCache[cacheKey]
    if cached and isElement(cached) then
        return cached
    end
    local paths = {
        AKSkin_previewAbs and AKSkin_previewAbs(key, weap),
        AKSkin_previewPath and AKSkin_previewPath(key, weap),
        AKSkin_previewAbs and AKSkin_previewAbs(key, "ak"),
        AKSkin_previewAbs and AKSkin_previewAbs("default", weap),
        AKSkin_asset("previews/default.png"),
    }
    local tex = nil
    for i = 1, #paths do
        local path = paths[i]
        if type(path) == "string" and path ~= "" then
            tex = dxCreateTexture(path, "argb", false, "clamp") or dxCreateTexture(path)
            if isElement(tex) then
                break
            end
        end
    end
    helpThumbCache[cacheKey] = isElement(tex) and tex or nil
    return tex
end

local function snapshotNow()
    return {
        owned = panelCache.owned or { "default" },
        money = panelCache.money,
        catalog = getAkSkinsCatalogForPanel(),
        weapons = {
            ak = {
                id = 30,
                name = "AK-47",
                has = playerHasWeapon(30),
                equipped = tostring(getElementData(localPlayer, AKSKIN.DATA_KEY) or "default"),
            },
            m4 = {
                id = 31,
                name = "M4",
                has = playerHasWeapon(31),
                equipped = tostring(getElementData(localPlayer, AKSKIN.DATA_M4) or "default"),
            },
        },
    }
end

local function pushToHelp(data)
    if type(data) == "table" then
        panelCache = data
        if type(data.owned) ~= "table" then
            panelCache.owned = { "default" }
        end
        if type(data.catalog) ~= "table" then
            panelCache.catalog = getAkSkinsCatalogForPanel()
        end
    end
    if CamuflajeSection and CamuflajeSection.onData then
        CamuflajeSection.onData(panelCache)
    end
end

addEvent("AKSkin.panelData", true)
addEventHandler("AKSkin.panelData", root, function(data)
    pushToHelp(data)
end)

addEvent("AKSkin.helpClientRequest", false)
addEventHandler("AKSkin.helpClientRequest", root, function()
    pushToHelp(snapshotNow())
    triggerServerEvent("AKSkin.panelRequest", localPlayer)
end)

addEvent("AKSkin.helpClientEquip", false)
addEventHandler("AKSkin.helpClientEquip", root, function(weap, key)
    triggerServerEvent("AKSkin.panelEquip", localPlayer, weap, key)
end)

function getAkSkinsPanelData()
    return panelCache
end

function requestAkSkinsPanelData()
    triggerEvent("AKSkin.helpClientRequest", localPlayer)
    return panelCache
end

function equipAkSkinFromPanel(weap, key)
    triggerEvent("AKSkin.helpClientEquip", localPlayer, weap, key)
    return true
end

local helpPrev = {
    obj = nil,
    weap = nil,
    key = nil,
    yaw = 112,
    pitch = -6,
    sx = 0,
    sy = 0,
    depth = 3.95,
    active = false,
    backTex = nil,
    dragging = false,
    lastMx = nil,
    lastMy = nil,
    spinHold = 0,
    hx = 0,
    hy = 0,
    hw = 0,
    hh = 0,
}

local HELP_DEPTH_DEFAULT = 3.95
local HELP_DEPTH_MIN = 2.45
local HELP_DEPTH_MAX = 5.8
-- Arma y fondo se dibujan cerca de la cámara (a escala) para que el personaje no quede delante.
local HELP_NEAR = 0.18

local function helpPrevDestroy()
    if isElement(helpPrev.obj) then
        if AKSkin_clearObjectSkin then
            AKSkin_clearObjectSkin(helpPrev.obj)
        end
        destroyElement(helpPrev.obj)
    end
    helpPrev.obj = nil
    helpPrev.active = false
    if helpPrevSetHandlers then
        helpPrevSetHandlers(false)
    end
    helpPrev.key = nil
    helpPrev.weap = nil
    helpPrev.dragging = false
    helpPrev.lastMx = nil
    helpPrev.lastMy = nil
    helpPrev.depth = HELP_DEPTH_DEFAULT
end

local function helpPrevEnsure(weap)
    local model = (weap == "m4") and AKSKIN.MODEL_M4 or AKSKIN.MODEL_ID
    if isElement(helpPrev.obj) and getElementModel(helpPrev.obj) ~= model then
        local keepDepth = helpPrev.depth
        helpPrevDestroy()
        helpPrev.depth = keepDepth or HELP_DEPTH_DEFAULT
    end
    if isElement(helpPrev.obj) then
        return false
    end
    local x, y, z = getElementPosition(localPlayer)
    helpPrev.obj = createObject(model, x, y, z)
    if not isElement(helpPrev.obj) then
        return false
    end
    setElementCollisionsEnabled(helpPrev.obj, false)
    setElementFrozen(helpPrev.obj, true)
    setElementDoubleSided(helpPrev.obj, true)
    setObjectScale(helpPrev.obj, 0.86 * HELP_NEAR)
    helpPrev.yaw = 112
    helpPrev.pitch = -6
    helpPrev.key = nil
    if not helpPrev.depth then
        helpPrev.depth = HELP_DEPTH_DEFAULT
    end
    return true
end

local function helpPrevApply(weap, key)
    if not isElement(helpPrev.obj) then
        return
    end
    local weaponId = (weap == "m4") and AKSKIN.WEAPON_M4 or AKSKIN.WEAPON_ID
    if not key or key == "default" then
        if AKSkin_clearObjectSkin then
            AKSkin_clearObjectSkin(helpPrev.obj)
        end
        helpPrev.key = "default"
        helpPrev.weap = weap
        return
    end
    if AKSkin_setObjectSkin then
        AKSkin_setObjectSkin(helpPrev.obj, key, weaponId, true)
    end
    helpPrev.key = key
    helpPrev.weap = weap
end

local function cursorInPreviewHole(ax, ay)
    if not helpPrev.active or not helpPrev.hw or helpPrev.hw < 8 then
        return false
    end
    if not ax then
        if not isCursorShowing() then
            return false
        end
        local cx, cy = getCursorPosition()
        if not cx then
            return false
        end
        local sw, sh = guiGetScreenSize()
        ax, ay = cx * sw, cy * sh
    end
    return ax >= helpPrev.hx and ay >= helpPrev.hy
        and ax <= helpPrev.hx + helpPrev.hw and ay <= helpPrev.hy + helpPrev.hh
end

addEvent("AKSkin.helpPreviewPose", false)
addEventHandler("AKSkin.helpPreviewPose", root, function(weap, key, sx, sy, hx, hy, hw, hh)
    weap = (weap == "m4") and "m4" or "ak"
    key = tostring(key or "default")
    local created = helpPrevEnsure(weap)
    if not isElement(helpPrev.obj) then
        return
    end
    helpPrev.sx = tonumber(sx) or helpPrev.sx
    helpPrev.sy = tonumber(sy) or helpPrev.sy
    if tonumber(hx) and tonumber(hw) then
        helpPrev.hx = tonumber(hx)
        helpPrev.hy = tonumber(hy) or helpPrev.hy
        helpPrev.hw = tonumber(hw)
        helpPrev.hh = tonumber(hh) or helpPrev.hh
    end
    helpPrev.active = true
    setElementInterior(helpPrev.obj, getElementInterior(localPlayer))
    setElementDimension(helpPrev.obj, getElementDimension(localPlayer))
    helpPrevSetHandlers(true)
    if created or helpPrev.key ~= key or helpPrev.weap ~= weap then
        helpPrevApply(weap, key)
        setTimer(function()
            if helpPrev.active and helpPrev.key == key and helpPrev.weap == weap then
                helpPrevApply(weap, key)
            end
        end, 150, 1)
    end
end)

addEvent("AKSkin.helpPreviewClear", false)
addEventHandler("AKSkin.helpPreviewClear", root, function()
    helpPrevDestroy()
end)

addEvent("AKSkin.helpPreviewZoom", false)
addEventHandler("AKSkin.helpPreviewZoom", root, function(amount)
    local step = tonumber(amount) or 0
    helpPrev.depth = math.max(HELP_DEPTH_MIN, math.min(HELP_DEPTH_MAX, (helpPrev.depth or HELP_DEPTH_DEFAULT) + step))
end)

addEventHandler("onClientClick", root, function(btn, state, ax, ay)
    if btn ~= "left" then
        if state ~= "down" then
            helpPrev.dragging = false
        end
        return
    end
    if not helpPrev.active then
        helpPrev.dragging = false
        return
    end
    if state == "down" then
        if cursorInPreviewHole(ax, ay) then
            helpPrev.dragging = true
            helpPrev.spinHold = getTickCount()
            helpPrev.lastMx, helpPrev.lastMy = ax, ay
        end
    else
        if helpPrev.dragging then
            helpPrev.spinHold = getTickCount()
        end
        helpPrev.dragging = false
    end
end)

addEventHandler("onClientCursorMove", root, function(_, _, ax, ay)
    if not helpPrev.active or not helpPrev.dragging then
        return
    end
    if helpPrev.lastMx then
        helpPrev.yaw = (helpPrev.yaw or 0) - (ax - helpPrev.lastMx) * 0.45
        helpPrev.pitch = math.max(-35, math.min(35, (helpPrev.pitch or -6) + (ay - helpPrev.lastMy) * 0.28))
        helpPrev.spinHold = getTickCount()
    end
    helpPrev.lastMx, helpPrev.lastMy = ax, ay
end)

local function helpPrevPreRender()
    if not helpPrev.active or not isElement(helpPrev.obj) then
        return
    end
    local wx, wy, wz = getWorldFromScreenPosition(helpPrev.sx, helpPrev.sy, (helpPrev.depth or HELP_DEPTH_DEFAULT) * HELP_NEAR)
    if not wx then
        return
    end
    setElementPosition(helpPrev.obj, wx, wy, wz)
    local spinning = (not helpPrev.dragging) and (getTickCount() - (helpPrev.spinHold or 0) > 900)
    if spinning then
        helpPrev.yaw = (helpPrev.yaw or 0) + 0.22
    end
    setElementRotation(helpPrev.obj, helpPrev.pitch or -6, 0, helpPrev.yaw)
    setElementInterior(helpPrev.obj, getElementInterior(localPlayer))
    setElementDimension(helpPrev.obj, getElementDimension(localPlayer))
end

local function helpPrevRender()
    if not helpPrev.active or not isElement(helpPrev.obj) then
        return
    end
    if not isElement(helpPrev.backTex) then
        helpPrev.backTex = dxCreateTexture(AKSkin_asset("assets/help_back.png"), "dxt1", false, "clamp")
            or dxCreateTexture(AKSkin_asset("assets/shop_bg.png"))
    end
    local tex = helpPrev.backTex
    if not isElement(tex) then
        return
    end
    local cx, cy, cz = getCameraMatrix()
    local d = ((helpPrev.depth or HELP_DEPTH_DEFAULT) + 0.95) * HELP_NEAR
    local hx, hy, hw, hh = helpPrev.hx, helpPrev.hy, helpPrev.hw, helpPrev.hh
    if not hw or hw < 8 or not hh or hh < 8 then
        return
    end
    local midX, midY = hx + hw * 0.5, hy + hh * 0.5
    local padX, padY = hw * 0.015, hh * 0.015
    local tx, ty, tz = getWorldFromScreenPosition(midX, hy - padY, d)
    local bx, by, bz = getWorldFromScreenPosition(midX, hy + hh + padY, d)
    local lx, ly, lz = getWorldFromScreenPosition(hx - padX, midY, d)
    local rx, ry, rz = getWorldFromScreenPosition(hx + hw + padX, midY, d)
    if not tx or not bx or not lx or not rx then
        return
    end
    local backW = math.sqrt((rx - lx) ^ 2 + (ry - ly) ^ 2 + (rz - lz) ^ 2)
    dxDrawMaterialLine3D(tx, ty, tz, bx, by, bz, tex, backW, tocolor(255, 255, 255, 255), cx, cy, cz)
end

local helpPrevHandlersOn = false
function helpPrevSetHandlers(on)
    if on == helpPrevHandlersOn then
        return
    end
    helpPrevHandlersOn = on
    if on then
        addEventHandler("onClientPreRender", root, helpPrevPreRender)
        addEventHandler("onClientRender", root, helpPrevRender)
    else
        removeEventHandler("onClientPreRender", root, helpPrevPreRender)
        removeEventHandler("onClientRender", root, helpPrevRender)
    end
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    helpPrevDestroy()
    if isElement(helpPrev.backTex) then
        destroyElement(helpPrev.backTex)
    end
    helpPrev.backTex = nil
end)

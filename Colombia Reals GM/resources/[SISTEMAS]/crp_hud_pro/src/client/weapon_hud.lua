--[[
    Barra de arma / puño bajo los rows de info.
    Fondo: bg_arma (mismo estilo que fecha).
]]

WeaponHud = WeaponHud or {}

local CFG = {
    updateInterval = 150,
    inventoryInterval = 2000,
    iconHeightRatio = 0.68,
    maxImageWidthRatio = 0.28,
    textureCropHeightRatio = 0.50,
    textMinScale = 0.58,
    padRatio = 0.12,
}

local armasConCargador = {
    [22] = true, [23] = true, [24] = true, [25] = true, [26] = true, [27] = true,
    [28] = true, [29] = true, [30] = true, [31] = true, [32] = true, [33] = true,
    [34] = true, [38] = true,
}

local NAMES_ES = {
    [0] = "Puño",
    [1] = "Puño americano",
    [2] = "Palo de golf",
    [3] = "Porra",
    [4] = "Cuchillo",
    [5] = "Bate",
    [6] = "Pala",
    [7] = "Taco",
    [8] = "Katana",
    [9] = "Motosierra",
    [22] = "Colt 45",
    [23] = "Silenciada",
    [24] = "Desert Eagle",
    [25] = "Escopeta",
    [26] = "Escopeta recortada",
    [27] = "Combat Shotgun",
    [28] = "Uzi",
    [29] = "MP5",
    [30] = "AK-47",
    [31] = "M4",
    [32] = "Tec-9",
    [33] = "Rifle",
    [34] = "Sniper",
    [35] = "RPG",
    [36] = "HS Rocket",
    [37] = "Lanzallamas",
    [38] = "Minigun",
    [39] = "Satchel",
    [40] = "Detonador",
    [41] = "Spray",
    [42] = "Extintor",
    [43] = "Cámara",
    [44] = "Gafas nocturnas",
    [45] = "Infrarrojos",
    [46] = "Paracaídas",
}

local weaponTextures = {}
local weaponImageCache = {}
local textureSizeCache = {}
local bgTexture = nil
local onDirty = nil

local inventoryCache = { weaponID = 0, count = 0, lastUpdate = 0 }
local data = {
    weaponID = -1,
    clipAmmo = 0,
    totalAmmo = 0,
    magazineCount = 0,
    name = "Puño",
    label = "Puño",
    lastUpdate = 0,
}

local iconCache = { weaponID = -1, barW = -1, barH = -1 }
local textCache = { label = "", maxW = -1, scale = 1 }

local function snap(v)
    return math.floor((tonumber(v) or 0) + 0.5)
end

local function getWeaponImagePath(weaponID)
    if weaponImageCache[weaponID] ~= nil then
        return weaponImageCache[weaponID]
    end
    local path = "assets/Weapons/" .. tostring(weaponID) .. ".png"
    if fileExists(path) then
        weaponImageCache[weaponID] = path
    else
        weaponImageCache[weaponID] = "assets/images/pistol.png"
    end
    return weaponImageCache[weaponID]
end

local function getWeaponTexture(weaponID)
    local path = getWeaponImagePath(weaponID)
    if weaponTextures[path] and isElement(weaponTextures[path]) then
        return weaponTextures[path]
    end
    local tex = dxCreateTexture(path, "argb", true, "clamp")
    if tex then
        weaponTextures[path] = tex
        local tw, th = dxGetMaterialSize(tex)
        textureSizeCache[path] = { w = tw or 1, h = th or 1 }
    end
    return tex
end

local function getTextureSize(path)
    local c = textureSizeCache[path]
    if c then
        return c.w, c.h
    end
    return 1, 1
end

local function getWeaponDisplayName(weaponID)
    if weaponID == 31 and getElementData(localPlayer, "arma:tavor") then
        return "Tavor TAR-21"
    end
    if NAMES_ES[weaponID] then
        return NAMES_ES[weaponID]
    end
    local n = getWeaponNameFromID(weaponID)
    if n and n ~= "" then
        return n
    end
    return "Arma"
end

local function getMagazinesInInventory(weaponID)
    if not weaponID or not armasConCargador[weaponID] then
        return 0
    end
    local now = getTickCount()
    if inventoryCache.weaponID == weaponID and (now - inventoryCache.lastUpdate) < CFG.inventoryInterval then
        return inventoryCache.count
    end

    local itemsRes = getResourceFromName("items")
    if not itemsRes or getResourceState(itemsRes) ~= "running" then
        return 0
    end
    local items = exports.items:get(localPlayer)
    if type(items) ~= "table" then
        return 0
    end

    local count = 0
    for i = 1, #items do
        local entry = items[i]
        if entry and entry.item then
            local itemId = tonumber(entry.item)
            if itemId == 43 then
                if tonumber(entry.value) == weaponID then
                    count = count + 1
                end
            elseif (itemId == 111 and weaponID == 30)
                or (itemId == 116 and weaponID == 29)
                or (itemId == 121 and weaponID == 32) then
                count = count + 1
            end
        end
    end

    inventoryCache.weaponID = weaponID
    inventoryCache.count = count
    inventoryCache.lastUpdate = now
    return count
end

local function buildLabel()
    local wid = data.weaponID
    if wid <= 0 then
        return data.name or "Puño"
    end
    local ammoStr = tostring(data.clipAmmo)
    if data.totalAmmo > data.clipAmmo then
        ammoStr = ammoStr .. " / " .. tostring(data.totalAmmo)
    end
    if armasConCargador[wid] and data.magazineCount > 0 then
        ammoStr = ammoStr .. "  |  " .. tostring(data.magazineCount)
    end
    return (data.name or "Arma") .. "   " .. ammoStr
end

local function getIconLayout(weaponTex, weaponID, barX, barY, barW, barH, pad)
    if iconCache.weaponID == weaponID and iconCache.barW == barW and iconCache.barH == barH then
        return iconCache.x, iconCache.y, iconCache.w, iconCache.h,
            iconCache.sx, iconCache.sy, iconCache.sw, iconCache.sh
    end

    local maxH = barH * CFG.iconHeightRatio
    local maxW = barW * CFG.maxImageWidthRatio
    local drawW, drawH = maxW, maxH
    local sx, sy, sw, sh = 0, 0, 1, 1

    if weaponTex and isElement(weaponTex) then
        local path = getWeaponImagePath(weaponID)
        local texW, texH = getTextureSize(path)
        sw = texW
        sh = math.max(1, texH * CFG.textureCropHeightRatio)
        local aspect = sw / sh
        drawH = maxH
        drawW = drawH * aspect
        if drawW > maxW then
            drawW = maxW
            drawH = drawW / aspect
        end
    end

    iconCache.weaponID = weaponID
    iconCache.barW = barW
    iconCache.barH = barH
    iconCache.x = snap(barX + pad)
    iconCache.y = snap(barY + (barH - drawH) * 0.5)
    iconCache.w = snap(drawW)
    iconCache.h = snap(drawH)
    iconCache.sx, iconCache.sy, iconCache.sw, iconCache.sh = sx, sy, sw, sh
    return iconCache.x, iconCache.y, iconCache.w, iconCache.h, sx, sy, sw, sh
end

local function getTextScale(label, maxW, font)
    if textCache.label == label and textCache.maxW == maxW then
        return textCache.scale
    end
    local scale = 1
    if maxW > 0 and font then
        local tw = dxGetTextWidth(label, 1, font, true)
        if tw > maxW then
            scale = math.max(CFG.textMinScale, maxW / tw)
        end
    end
    textCache.label = label
    textCache.maxW = maxW
    textCache.scale = scale
    return scale
end

function WeaponHud.setDirtyCallback(fn)
    onDirty = fn
end

function WeaponHud.load()
    if not (bgTexture and isElement(bgTexture)) then
        if fileExists("assets/images/bg_arma.png") then
            bgTexture = dxCreateTexture("assets/images/bg_arma.png", "argb", true, "clamp")
        else
            bgTexture = dxCreateTexture("assets/images/bg_fecha.png", "argb", true, "clamp")
        end
    end
end

function WeaponHud.unload()
    if isElement(bgTexture) then
        destroyElement(bgTexture)
    end
    bgTexture = nil
    for _, tex in pairs(weaponTextures) do
        if isElement(tex) then
            destroyElement(tex)
        end
    end
    weaponTextures = {}
    weaponImageCache = {}
    textureSizeCache = {}
    iconCache.weaponID = -1
    textCache.label = ""
end

function WeaponHud.forceUpdate()
    data.lastUpdate = 0
    return WeaponHud.update()
end

function WeaponHud.update()
    local now = getTickCount()
    if (now - data.lastUpdate) < CFG.updateInterval then
        return false
    end
    data.lastUpdate = now

    local wid = getPedWeapon(localPlayer) or 0
    local clip = getPedAmmoInClip(localPlayer) or 0
    local total = getPedTotalAmmo(localPlayer) or clip
    local mags = getMagazinesInInventory(wid)
    local changed = (wid ~= data.weaponID)
        or (clip ~= data.clipAmmo)
        or (total ~= data.totalAmmo)
        or (mags ~= data.magazineCount)

    data.weaponID = wid
    data.clipAmmo = clip
    data.totalAmmo = total
    data.magazineCount = mags
    if changed then
        data.name = getWeaponDisplayName(wid)
        data.label = buildLabel()
        iconCache.weaponID = -1
        textCache.label = ""
        if onDirty then
            onDirty()
        end
    else
        -- Recrear label por si solo cambió texto auxiliar
        local label = buildLabel()
        if label ~= data.label then
            data.label = label
            textCache.label = ""
            if onDirty then
                onDirty()
            end
            changed = true
        end
    end
    return changed
end

function WeaponHud.draw(x, y, w, h, font, textColor)
    if not w or not h or w <= 0 or h <= 0 then
        return
    end
    x, y, w, h = snap(x), snap(y), snap(w), snap(h)

    if bgTexture and isElement(bgTexture) then
        dxDrawImage(x, y, w, h, bgTexture, 0, 0, 0, tocolor(255, 255, 255, 255), false)
    end

    local pad = snap(math.max(6, h * CFG.padRatio))
    local wid = data.weaponID >= 0 and data.weaponID or 0
    local tex = getWeaponTexture(wid)
    local ix, iy, iw, ih, sx, sy, sw, sh = getIconLayout(tex, wid, x, y, w, h, pad)

    if tex and isElement(tex) then
        dxDrawImageSection(ix, iy, iw, ih, sx, sy, sw, sh, tex, 0, 0, 0, tocolor(255, 255, 255, 255), false)
    end

    local label = data.label or buildLabel()
    local textX = ix + iw + snap(h * 0.10)
    local textRight = x + w - pad
    local maxTextW = textRight - textX
    local f = font or "default-bold"
    local scale = getTextScale(label, maxTextW, f)
    local col = textColor or tocolor(255, 255, 255, 230)

    dxDrawText(label, textX, y, textRight, y + h, col, scale, f, "left", "center", true, false, false, false)
end

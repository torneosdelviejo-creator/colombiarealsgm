--[[ Panel armería PD/Ejército: skins Tavor/M4 + gafas. ]]

local dxCreateTexture = function(path, ...)
    return _G.dxCreateTexture(PoliFile(path), ...)
end
local dxCreateShader = function(path, ...)
    return _G.dxCreateShader(PoliFile(path), ...)
end

local sw, sh = guiGetScreenSize()
local open = false
local title = "ARMERÍA PD"
local tab = "tavor"
local hover = nil
local selected = 1
local scroll = 0
local textureCache = {}
local playerState = {}

-- Cuerpo del Tavor (ak47.txd) y del M4 bloques (356.txd).
local BODY_TEX = {
    "wood", "upper", "PBS",
    "body_cr", "add_cr",
    "stock", "grip", "mag", "plate", "ris", "barrel", "Foregrip",
}

local TEX_TO_PNG = {
    wood = "wood", upper = "upper", pbs = "PBS",
    body_cr = "wood", add_cr = "upper",
    stock = "wood", grip = "wood",
    mag = "PBS", plate = "upper", ris = "upper",
    barrel = "PBS", foregrip = "PBS",
}

local SKIP_TEX = {
    muzzle = true, flash = true, spark = true, smoke = true,
    particle = true, gunflash = true, corona = true, icon = true,
    acog = true, eotech = true, anpeq = true,
}

local function rr(x, y, w, h, r, g, b, a, radius)
    if type(UI_roundRect) == "function" then
        UI_roundRect(x, y, w, h, r, g, b, a, radius)
        return
    end
    dxDrawRectangle(x, y, w, h, tocolor(r, g, b, a), false)
end

local function framed(x, y, w, h, fill, border, radius)
    rr(x, y, w, h, border[1], border[2], border[3], border[4] or 255, radius)
    rr(x + 2, y + 2, w - 4, h - 4, fill[1], fill[2], fill[3], fill[4] or 255, math.max(4, (radius or 12) - 2))
end

local function inBox(px, py, x, y, w, h)
    return px >= x and py >= y and px <= x + w and py <= y + h
end

local function cursorXY()
    if not isCursorShowing() then return -1, -1 end
    local cx, cy = getCursorPosition()
    if not cx then return -1, -1 end
    return cx * sw, cy * sh
end

local function closePanel()
    if not open then return end
    open = false
    showCursor(false)
end

addEvent("PDRifle.open", true)
addEventHandler("PDRifle.open", root, function(t)
    open = true
    title = t or "ARMERÍA"
    tab = "tavor"
    selected = 1
    scroll = 0
    showCursor(true)
end)

addEvent("PDRifle.close", true)
addEventHandler("PDRifle.close", root, closePanel)

local function getCachedTexture(path)
    local tex = textureCache[path]
    if tex and isElement(tex) then return tex end
    if not fileExists(path) then
        local alt = PoliFile and PoliFile(path) or path
        if alt ~= path and fileExists(alt) then
            path = alt
        else
            return nil
        end
    end
    tex = dxCreateTexture(path, "argb", true, "clamp") or dxCreateTexture(path)
    if tex then textureCache[path] = tex end
    return tex
end

local function isFxTexture(name)
    local n = tostring(name or ""):lower()
    if n == "" or n == "dxt1" or n == "dxt3" or n == "dxt5" then
        return true
    end
    for skip in pairs(SKIP_TEX) do
        if n:find(skip, 1, true) then
            return true
        end
    end
    return false
end

local function pngForTexture(texName)
    local mapped = TEX_TO_PNG[tostring(texName or ""):lower()]
    if mapped then
        return mapped
    end
    return PD_RIFLE.TEX_FALLBACK[1]
end

local TAVOR_TEX = { "wood", "upper", "PBS", "body_cr", "add_cr" }
local M4_TEX = { "stock", "upper", "grip", "mag", "plate", "ris", "barrel", "Foregrip", "wood" }

local function getBodyTextureNames(player)
    local seen, out = {}, {}
    local function add(name)
        if not name or name == "" or isFxTexture(name) then
            return
        end
        local key = tostring(name):lower()
        if seen[key] then
            return
        end
        seen[key] = true
        out[#out + 1] = name
    end
    local tavor = isElement(player) and getElementData(player, "arma:tavor")
    local names = (tavor == true or tavor == "true" or tavor == 1) and TAVOR_TEX or M4_TEX
    for i = 1, #names do
        add(names[i])
    end
    for i = 1, #BODY_TEX do
        add(BODY_TEX[i])
    end
    table.sort(out, function(a, b)
        return tostring(a):lower() < tostring(b):lower()
    end)
    if #out == 0 then
        return PD_RIFLE.TEX_FALLBACK
    end
    return out
end

local function destroyPlayerState(player)
    local st = playerState[player]
    if not st then return end
    if st.shaders then
        for texName, shader in pairs(st.shaders) do
            if isElement(shader) then
                engineRemoveShaderFromWorldTexture(shader, texName, player)
                if st.objects then
                    for obj in pairs(st.objects) do
                        if isElement(obj) then
                            engineRemoveShaderFromWorldTexture(shader, texName, obj)
                        end
                    end
                end
                destroyElement(shader)
            end
        end
    end
    playerState[player] = nil
end

local function activeSkinKey(player)
    local tavor = getElementData(player, "arma:tavor")
    if tavor == true or tavor == "true" or tavor == 1 then
        return tostring(getElementData(player, PD_RIFLE.DATA_TAVOR) or "default")
    end
    if getPedWeapon(player) == PD_RIFLE.WEAPON_ID or getPedWeapon(player, 5) == PD_RIFLE.WEAPON_ID then
        return tostring(getElementData(player, PD_RIFLE.DATA_M4) or "default")
    end
    return "default"
end

local function isNearbyRifleObject(obj, player)
    if not isElement(obj) or getElementType(obj) ~= "object" then
        return false
    end
    if getElementModel(obj) ~= PD_RIFLE.MODEL_ID then
        return false
    end
    local attached = getElementAttachedTo(obj)
    if attached == player then
        return true
    end
    local ox, oy, oz = getElementPosition(obj)
    local px, py, pz = getElementPosition(player)
    return getDistanceBetweenPoints3D(ox, oy, oz, px, py, pz) < 1.85
end

local function collectRifleObjects(player)
    local list = {}
    local objects = getElementsByType("object", root, true)
    for i = 1, #objects do
        local obj = objects[i]
        if isNearbyRifleObject(obj, player) then
            list[#list + 1] = obj
        end
    end
    return list
end

local function applySkinToPlayer(player)
    if not isElement(player) or getElementType(player) ~= "player" then return end
    if player ~= localPlayer and not isElementStreamedIn(player) then
        destroyPlayerState(player)
        return
    end
    local key = activeSkinKey(player)
    local skin = PDRifle_byKey(key)
    if not skin or skin.key == "default" then
        destroyPlayerState(player)
        return
    end
    local names = getBodyTextureNames(player)
    local sig = table.concat(names, "|")
    local st = playerState[player]
    if not st or st.key ~= skin.key or st.sig ~= sig then
        destroyPlayerState(player)
        st = { key = skin.key, sig = sig, shaders = {}, objects = {} }
        for i = 1, #names do
            local texName = names[i]
            local tex = getCachedTexture(PDRifle_texPath(skin.key, pngForTexture(texName)))
            if not tex then
                tex = getCachedTexture(PDRifle_texPath(skin.key, texName))
            end
            if not tex then
                local fileTex = PD_RIFLE.TEX_FALLBACK[((i - 1) % #PD_RIFLE.TEX_FALLBACK) + 1]
                tex = getCachedTexture(PDRifle_texPath(skin.key, fileTex))
            end
            if tex then
                local shader = dxCreateShader("shader_rifle.fx", 2, 0, false, "ped,object,other")
                if not shader then
                    shader = dxCreateShader("shader_rifle.fx", 2, 0, false, "object,other")
                end
                if not shader then
                    shader = dxCreateShader("shader_rifle.fx")
                end
                if shader then
                    dxSetShaderValue(shader, "gTexture", tex)
                    engineApplyShaderToWorldTexture(shader, texName, player)
                    st.shaders[texName] = shader
                end
            end
        end
        playerState[player] = st
    end

    local objects = collectRifleObjects(player)
    local seen = {}
    for i = 1, #objects do
        local obj = objects[i]
        seen[obj] = true
        if not st.objects[obj] then
            for texName, shader in pairs(st.shaders) do
                if isElement(shader) then
                    engineApplyShaderToWorldTexture(shader, texName, obj)
                end
            end
            st.objects[obj] = true
        end
    end
    for obj in pairs(st.objects) do
        if not seen[obj] then
            for texName, shader in pairs(st.shaders) do
                if isElement(shader) and isElement(obj) then
                    engineRemoveShaderFromWorldTexture(shader, texName, obj)
                end
            end
            st.objects[obj] = nil
        end
    end
end

local function refreshAll()
    applySkinToPlayer(localPlayer)
    for _, p in ipairs(getElementsByType("player", root, true)) do
        applySkinToPlayer(p)
    end
end

addEvent("PDRifle.forceRefresh", true)
addEventHandler("PDRifle.forceRefresh", root, function()
    if getElementType(source) == "player" then
        destroyPlayerState(source)
        applySkinToPlayer(source)
    else
        refreshAll()
    end
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName == PD_RIFLE.DATA_M4 or dataName == PD_RIFLE.DATA_TAVOR or dataName == "arma:tavor" then
        if getElementType(source) == "player" then
            destroyPlayerState(source)
            applySkinToPlayer(source)
        end
    end
end)

local ammoHudHidden = false
local function syncGlassesHud()
    local w = getPedWeapon(localPlayer)
    local hide = (w == 44 or w == 45)
    if hide and not ammoHudHidden then
        setPlayerHudComponentVisible("ammo", false)
        ammoHudHidden = true
    elseif not hide and ammoHudHidden then
        setPlayerHudComponentVisible("ammo", true)
        ammoHudHidden = false
    end
end

addEventHandler("onClientPlayerWeaponSwitch", root, function()
    applySkinToPlayer(source)
    if source == localPlayer then
        syncGlassesHud()
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" then
        applySkinToPlayer(source)
    elseif getElementType(source) == "object" and getElementModel(source) == PD_RIFLE.MODEL_ID then
        refreshAll()
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) == "player" then
        destroyPlayerState(source)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(refreshAll, 500, 1)
    setTimer(refreshAll, 1200, 0)
end)

addEventHandler("onClientPlayerQuit", root, function()
    destroyPlayerState(source)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if ammoHudHidden then
        setPlayerHudComponentVisible("ammo", true)
        ammoHudHidden = false
    end
    for p in pairs(playerState) do
        destroyPlayerState(p)
    end
end)

local function layout()
    local w, h = 560, 620
    local x = (sw - w) / 2
    local y = (sh - h) / 2
    return x, y, w, h
end

local function drawPanel()
    if not open then return end
    local x, y, w, h = layout()
    local cx, cy = cursorXY()
    hover = nil

    framed(x, y, w, h, { 14, 18, 28, 245 }, { 212, 175, 55, 230 }, 16)
    rr(x + 10, y + 10, w - 20, 56, 18, 48, 92, 255, 12)
    dxDrawText(title, x + 28, y + 10, x + w - 70, y + 66, tocolor(255, 255, 255, 255), 1.25, "default-bold", "left", "center")
    dxDrawText("Skins  ·  Tavor  ·  Gafas", x + 220, y + 10, x + w - 70, y + 66, tocolor(200, 215, 235, 220), 0.9, "default", "left", "center")

    local closeH = inBox(cx, cy, x + w - 54, y + 22, 32, 32)
    rr(x + w - 54, y + 22, 32, 32, 170, 45, 50, closeH and 255 or 210, 8)
    dxDrawText("X", x + w - 54, y + 22, x + w - 22, y + 54, tocolor(255, 255, 255, 255), 1.1, "default-bold", "center", "center")
    if closeH then hover = { "close" } end

    local tabs = { { "tavor", "TAVOR" }, { "m4", "M4" }, { "gafas", "GAFAS" } }
    local tw = (w - 40) / 3
    for i, t in ipairs(tabs) do
        local tx = x + 18 + (i - 1) * tw
        local on = tab == t[1]
        local hv = inBox(cx, cy, tx, y + 76, tw - 10, 38)
        local br = on and { 212, 175, 55, 255 } or { 50, 62, 82, hv and 255 or 220 }
        local fl = on and { 28, 78, 140, 255 } or { 22, 30, 44, 240 }
        framed(tx, y + 76, tw - 10, 38, fl, br, 10)
        dxDrawText(t[2], tx, y + 76, tx + tw - 10, y + 114, tocolor(255, 255, 255, 255), 1.05, "default-bold", "center", "center")
        if hv then hover = { "tab", t[1] } end
    end

    if tab == "gafas" then
        local gy = y + 132
        local items = {
            { 44, "Gafas nocturnas", "Visión nocturna de GTA" },
            { 45, "Gafas infrarrojas", "Visión térmica de GTA" },
            { 0, "Quitar gafas", "Quitártelas (no se van al inventario)" },
        }
        for i, it in ipairs(items) do
            local by = gy + (i - 1) * 72
            local hv = inBox(cx, cy, x + 22, by, w - 44, 62)
            framed(x + 22, by, w - 44, 62, hv and { 32, 48, 70, 255 } or { 20, 26, 38, 240 }, hv and { 212, 175, 55, 220 } or { 55, 68, 90, 200 }, 12)
            dxDrawText(it[2], x + 42, by + 8, x + w - 42, by + 34, tocolor(245, 245, 245, 255), 1.1, "default-bold", "left", "center")
            dxDrawText(it[3], x + 42, by + 30, x + w - 42, by + 54, tocolor(160, 175, 195, 230), 0.9, "default", "left", "center")
            if hv then hover = { "gafas", it[1] } end
        end
        dxDrawText("No se gastan. Al sacar un arma siguen en el slot. Quitar gafas para quitártelas.", x + 28, y + h - 42, x + w - 28, y + h - 18, tocolor(170, 180, 195, 230), 0.9, "default", "left", "center")
        return
    end

    local claimTavor = (tab == "tavor")
    local listY = y + 128
    local listH = claimTavor and (h - 268) or (h - 210)
    local rowH = 40
    local skins = PD_RIFLE.SKINS
    local maxVis = math.floor(listH / rowH)
    if selected < 1 then selected = 1 end
    if selected > #skins then selected = #skins end
    if scroll > math.max(0, #skins - maxVis) then scroll = math.max(0, #skins - maxVis) end
    framed(x + 18, listY - 8, w - 36, listH + 12, { 16, 22, 34, 235 }, { 48, 60, 82, 200 }, 12)
    for i = 1, maxVis do
        local idx = i + scroll
        local skin = skins[idx]
        if skin then
            local ry = listY + (i - 1) * rowH
            local on = idx == selected
            local hv = inBox(cx, cy, x + 28, ry, w - 56, rowH - 6)
            local fl = on and { 28, 72, 128, 255 } or (hv and { 28, 36, 52, 255 } or { 20, 26, 38, 220 })
            local br = on and { 212, 175, 55, 255 } or { 40, 50, 68, 180 }
            framed(x + 28, ry, w - 56, rowH - 6, fl, br, 8)
            dxDrawText(skin.label, x + 46, ry, x + w - 46, ry + rowH - 6, tocolor(240, 242, 248, 255), 1, on and "default-bold" or "default", "left", "center")
            if hv then hover = { "skin", idx } end
        end
    end

    if claimTavor then
        local rowY = y + h - 118
        local bw = (w - 52) / 2
        local hvT = inBox(cx, cy, x + 22, rowY, bw, 42)
        framed(x + 22, rowY, bw, 42, hvT and { 40, 90, 170, 255 } or { 28, 68, 130, 245 }, { 180, 200, 230, 230 }, 12)
        dxDrawText("RECLAMAR TAVOR", x + 22, rowY, x + 22 + bw, rowY + 42, tocolor(255, 255, 255, 255), 1.05, "default-bold", "center", "center")
        if hvT then hover = { "claim", "tavor" } end
        local hvA = inBox(cx, cy, x + 30 + bw, rowY, bw, 42)
        framed(x + 30 + bw, rowY, bw, 42, hvA and { 150, 110, 40, 255 } or { 122, 88, 28, 245 }, { 230, 200, 140, 230 }, 12)
        dxDrawText("CARGADORES", x + 30 + bw, rowY, x + 30 + bw * 2, rowY + 42, tocolor(255, 255, 255, 255), 1.05, "default-bold", "center", "center")
        if hvA then hover = { "claim", "ammo" } end
    end

    local btnY = y + h - 64
    local hv = inBox(cx, cy, x + 22, btnY, w - 44, 42)
    framed(x + 22, btnY, w - 44, 42, hv and { 46, 150, 88, 255 } or { 32, 122, 70, 245 }, { 180, 220, 140, 230 }, 12)
    dxDrawText("APLICAR SKIN", x + 22, btnY, x + w - 22, btnY + 42, tocolor(255, 255, 255, 255), 1.15, "default-bold", "center", "center")
    if hv then hover = { "apply" } end
end

addEventHandler("onClientRender", root, drawPanel)

addEventHandler("onClientClick", root, function(btn, state)
    if not open or btn ~= "left" or state ~= "down" then return end
    if not hover then return end
    if hover[1] == "close" then
        closePanel()
    elseif hover[1] == "tab" then
        tab = hover[2]
    elseif hover[1] == "skin" then
        selected = hover[2]
    elseif hover[1] == "apply" then
        local skin = PD_RIFLE.SKINS[selected]
        if skin then
            triggerServerEvent("PDRifle.applySkin", localPlayer, tab, skin.key)
        end
    elseif hover[1] == "gafas" then
        triggerServerEvent("PDRifle.glasses", localPlayer, hover[2])
    elseif hover[1] == "claim" then
        triggerServerEvent("PDRifle.claim", localPlayer, hover[2])
    end
end)

addEventHandler("onClientKey", root, function(key, press)
    if not open or not press then return end
    if key == "escape" or key == "backspace" then
        closePanel()
        cancelEvent()
    elseif key == "mouse_wheel_down" then
        scroll = scroll + 1
    elseif key == "mouse_wheel_up" then
        scroll = math.max(0, scroll - 1)
    end
end)

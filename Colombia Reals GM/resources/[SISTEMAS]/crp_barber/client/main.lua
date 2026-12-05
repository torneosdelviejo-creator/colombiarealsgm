-- Registro temprano: el servidor puede disparar antes de que cargue el resto del cliente.
addEvent("crp_barber_open:clientHairHardReset", true)
addEvent("crp_barber_open:clientApplyHair", true)

local hairObjects = {}
local hairShaders = {}
local hairState = {}
local requestedModels = {}
local iconCache = {}

--- Rutas con nombre de recurso explícito (dxDrawImage / engineLoad* / fuentes).
local function barberClientFile(rel)
	if type(rel) ~= "string" then
		return rel
	end
	if rel:sub(1, 1) == ":" then
		return rel
	end
	local rn = getResourceName(getThisResource())
	if rn and #rn > 0 then
		return ":" .. rn .. "/" .. rel
	end
	return rel
end

local barberFonts = {
    bold = nil,
    title = nil,
    small = nil
}
local destroyBarberFonts

local function pickBarberFontPath()
    local paths = {
        "files/fonts/Inter_24pt-Regular.ttf",
        "files/fonts/Inter-Regular.ttf",
        "files/fonts/Inter_24pt-Medium.ttf",
        "files/fonts/Inter_24pt-MediumItalic.ttf"
    }
    for _, p in ipairs(paths) do
        if fileExists(p) then
            return barberClientFile(p)
        end
    end
    return nil
end

local function loadBarberFonts()
    destroyBarberFonts()
    local path = pickBarberFontPath()
    if not path then
        return
    end
    barberFonts.regular = dxCreateFont(path, 11, false, "antialiased")
    barberFonts.bold = dxCreateFont(path, 11, true, "antialiased")
    barberFonts.title = dxCreateFont(path, 15, true, "antialiased")
    barberFonts.small = dxCreateFont(path, 10, false, "antialiased")
    if not isElement(barberFonts.regular) then
        barberFonts.regular = nil
    end
    if not isElement(barberFonts.bold) then
        barberFonts.bold = nil
    end
    if not isElement(barberFonts.title) then
        barberFonts.title = nil
    end
    if not isElement(barberFonts.small) then
        barberFonts.small = nil
    end
end

destroyBarberFonts = function()
    for k, f in pairs(barberFonts) do
        if isElement(f) then
            destroyElement(f)
        end
        barberFonts[k] = nil
    end
end

local loadedTXD = engineLoadTXD(barberClientFile("files/models/asset.txd"))
local markers = {}
local markerLookup = {}
local nearMarker = false

local function dxWorldMarkersResource()
    local r = getResourceFromName("dx_world_markers")
    if r and getResourceState(r) == "running" then
        return r
    end
    return nil
end

local function getBarberWorldMarkerLabel()
    local wm = Config.WorldMarkers
    if type(wm) == "table" and wm.Label and tostring(wm.Label) ~= "" then
        return tostring(wm.Label)
    end
    local t = Text_Barber and Text_Barber.text and Text_Barber.text.world_marker_label
    if t and tostring(t) ~= "" then
        return tostring(t)
    end
    return "Peluquería"
end

local function attachBarberWorldMarker(marker)
    if not isElement(marker) or getElementType(marker) ~= "marker" then
        return
    end
    local wm = Config.WorldMarkers
    if type(wm) == "table" and wm.Enabled == false then
        return
    end
    if not dxWorldMarkersResource() then
        return
    end
    local label = getBarberWorldMarkerLabel()
    local lc = (type(wm) == "table" and wm.labelColor) or {255, 255, 255, 245}
    local aura = (type(wm) == "table" and wm.auraRGB) or {255, 26, 26}
    local opts = {
        label = label,
        labelScale = (type(wm) == "table" and tonumber(wm.labelScale)) or 1.05,
        labelColor = lc,
        auraRGB = aura,
        maxDrawDist = (type(wm) == "table" and tonumber(wm.maxDrawDist)) or 38,
        floorAuraDist = (type(wm) == "table" and tonumber(wm.floorAuraDist)) or 26,
        zOffset = (type(wm) == "table" and tonumber(wm.zOffset)) or 1.35,
        bounce = (type(wm) == "table" and tonumber(wm.bounce)) or 0.18,
        showFloorAura = type(wm) ~= "table" or wm.showFloorAura ~= false,
    }
    local function doAttach()
        if not isElement(marker) or getElementType(marker) ~= "marker" then
            return
        end
        local r = dxWorldMarkersResource()
        if not r then
            return
        end
        if type(call) == "function" then
            call(r, "attachWorldIcon", marker, opts)
        elseif exports.dx_world_markers and exports.dx_world_markers.attachWorldIcon then
            exports.dx_world_markers.attachWorldIcon(marker, opts)
        end
    end
    setTimer(function()
        pcall(doAttach)
    end, 50, 1)
end

local function detachBarberWorldMarker(marker)
    if marker == nil then
        return
    end
    local function doDetach()
        local r = dxWorldMarkersResource()
        if not r then
            return
        end
        if type(call) == "function" then
            call(r, "detachWorldIcon", marker)
        elseif exports.dx_world_markers and exports.dx_world_markers.detachWorldIcon then
            exports.dx_world_markers.detachWorldIcon(marker)
        end
    end
    pcall(doDetach)
end

local slotHoverScale = {}
local actionButtonScale = { buy = 1, cancel = 1 }

local ui = {
    open = false,
    index = 1,
    color = {255, 255, 255},
    savedData = nil,
    scroll = 0,
    customScroll = 0,
    dragChannel = nil,
    picker = {
        hue = 0,
        sat = 0,
        val = 1
    },
    customBarber = {},
    customBarberOriginal = {}
}

local HAIR_COLOR_SHADER = [[
texture gTexture0 < string textureState="0,Texture"; >;
float4 gColor = float4(1.0, 1.0, 1.0, 1.0);

sampler Sampler0 = sampler_state
{
    Texture = <gTexture0>;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
    AddressU = Wrap;
    AddressV = Wrap;
};

float4 PixelShaderFunction(float2 texCoord : TEXCOORD0) : COLOR0
{
    float4 texel = tex2D(Sampler0, texCoord);
    float lum = dot(texel.rgb, float3(0.299, 0.587, 0.114));

    if (lum < 0.02 && texel.a < 0.02)
        clip(-1);

    float3 tinted = lum * gColor.rgb;
    float3 mult = texel.rgb * gColor.rgb;
    texel.rgb = lerp(mult, tinted, 0.65);

    // Muchos peinados usan PNG con alpha suave en el volumen; la máscara real suele estar en el gris (lum).
    float coverage = max(texel.a, lum);
    if (lum > 0.06)
        coverage = max(coverage, smoothstep(0.06, 0.30, lum) * 0.94);

    texel.a = coverage * gColor.a;
    return texel;
}

technique HairColor
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
]]

local buyPending = false
local cameraZoomControlsDisabled = false
local lastColorPreviewTick = 0
local customBarberEnabled = false
local camState = {
    active = false,
    tick = 0,
    duration = 500,
    fromX = 0, fromY = 0, fromZ = 0,
    toX = 0, toY = 0, toZ = 0,
    lookX = 0, lookY = 0, lookZ = 0
}

local function deepCopy(tbl)
    return MeshBarber.deepCopy(tbl)
end

local function getCustomSchemaByPlayer(player)
    local gender = Barber.getGenderByPlayer(player or localPlayer)
    return MeshBarber.getSchema(gender), gender
end

local function ensureCustomBarberData()
    if type(ui.customBarber) ~= "table" or ui.customBarber.mesh ~= true then
        local _, gender = getCustomSchemaByPlayer(localPlayer)
        ui.customBarber = MeshBarber.defaultData(gender)
    end
    ui.customBarber.head = ui.customBarber.head or { model = "0", tex = 0 }
    ui.customBarber.face = ui.customBarber.face or {}
    return ui.customBarber
end

local function meshClientExports()
    local res = getResourceFromName("crp_mesh_character")
    if not res or getResourceState(res) ~= "running" then
        return nil
    end
    return exports.crp_mesh_character
end

local function decodeMeshAppearance(raw)
    if type(raw) == "table" then
        return raw
    end
    if type(raw) ~= "string" or raw == "" then
        return nil
    end
    local ok, data = pcall(fromJSON, raw)
    if ok and type(data) == "table" then
        return data
    end
    return nil
end

local function applyCustomBarberPreview()
    if not customBarberEnabled then
        return
    end

    local meshExp = meshClientExports()
    if not meshExp or not meshExp.applyMeshAppearanceToPed then
        return
    end

    local appearance = decodeMeshAppearance(getElementData(localPlayer, "crp_mesh_appearance"))
    if type(appearance) ~= "table" then
        return
    end

    MeshBarber.applyToAppearance(appearance, ensureCustomBarberData())
    meshExp:applyMeshAppearanceToPed(localPlayer, appearance)
end

local function setCameraZoomControlsEnabled(enabled)
    if enabled then
        if cameraZoomControlsDisabled then
            toggleControl("zoom_in", true)
            toggleControl("zoom_out", true)
            cameraZoomControlsDisabled = false
        end
        return
    end

    toggleControl("zoom_in", false)
    toggleControl("zoom_out", false)
    cameraZoomControlsDisabled = true
end

local function isInRect(px, py, rx, ry, rw, rh)
    return px >= rx and px <= rx + rw and py >= ry and py <= ry + rh
end

local function infobox(text, kind)
    if type(InfoboxMessage) == "function" then
        InfoboxMessage(localPlayer, text, kind or "info")
    else
        outputChatBox("[Barber] " .. tostring(text))
    end
end

local function isCCoreRunning()
    local res = getResourceFromName("c_core")
    return res and getResourceState(res) == "running"
end

--- Barra "[E] …" animada, misma idea que `class.bindE` en crp_clotheshop.
local barberBindE = {
    renderHandler = false,
    tickElement = 0,
    animFrom = -1920,
    animTo = 0,
    pendingRemove = nil
}

local function drawBarberBindEBar()
    if not barberBindE.renderHandler then
        return
    end
    local sx, sy = guiGetScreenSize()
    local sc = math.min(sx / 1920, sy / 1080)
    local slide = interpolateBetween(
        barberBindE.animFrom,
        0,
        0,
        barberBindE.animTo,
        0,
        0,
        math.min(1, (getTickCount() - barberBindE.tickElement) / 800),
        "OutQuad"
    )
    local barW = math.floor(268 * sc)
    local barH = math.floor(52 * sc)
    local barY = sy - math.floor(152 * sc)
    local barX = slide + math.floor(72 * sc)
    local C = BarberBUI.colors
    local rbar = math.max(10, math.floor(12 * sc))
    local ox = math.floor(5 * sc)
    BarberBUI.drawRoundedRect(barX + ox, barY + ox, barW, barH, rbar + 3, BarberBUI.rgba(C.background, 80))
    BarberBUI.drawRoundedFrame(barX, barY, barW, barH, rbar, 1, BarberBUI.rgba(C.border, 175), BarberBUI.rgba(C.background, 236))
    BarberBUI.drawRoundedRect(barX + ox, barY + math.floor(9 * sc), math.max(3, math.floor(5 * sc)), barH - math.floor(18 * sc), 2, BarberBUI.rgba(C.primary, 255))
    local iconBox = math.floor(34 * sc)
    local ix = barX + math.floor(14 * sc)
    local iy = barY + math.floor(10 * sc)
    BarberBUI.drawRoundedRect(ix, iy, iconBox, iconBox, BarberBUI.UR.btnSm, BarberBUI.rgba(C.primary, 255))
    local iconInner = iconBox - math.floor(6 * sc)
    if not BarberBUI.drawIcon("scissors", ix + math.floor(3 * sc), iy + math.floor(3 * sc), iconInner, BarberBUI.rgba(C.textPrimary, 255)) then
        dxDrawText("✂", ix, iy, ix + iconBox, iy + iconBox, BarberBUI.rgba(C.textPrimary, 255), sc, "default-bold", "center", "center")
    end
    local key = tostring(Config.InteractionKey or "E")
    local fmt = (Text_Barber.text and Text_Barber.text.hint_bind_bar) or "[%s] Peluquería"
    local hintStr = string.format(fmt, key)
    local fontHint = barberFonts.bold or barberFonts.regular or "default-bold"
    dxDrawText(
        hintStr,
        barX + math.floor(54 * sc),
        barY,
        barX + barW - math.floor(10 * sc),
        barY + barH,
        BarberBUI.rgba(C.textPrimary, 255),
        sc,
        fontHint,
        "left",
        "center",
        false,
        false,
        false,
        false,
        false
    )
end

local function showBarberMarkerHint()
    if isCCoreRunning() then
        triggerEvent("c_core:hideText", localPlayer)
    end
    local sx = guiGetScreenSize()
    barberBindE.animFrom = -sx
    barberBindE.animTo = 0
    barberBindE.tickElement = getTickCount()
    if barberBindE.pendingRemove and isTimer(barberBindE.pendingRemove) then
        killTimer(barberBindE.pendingRemove)
        barberBindE.pendingRemove = nil
    end
    if not barberBindE.renderHandler then
        barberBindE.renderHandler = true
        addEventHandler("onClientRender", root, drawBarberBindEBar, false, "high")
    end
end

local function hideBarberMarkerHint()
    if isCCoreRunning() then
        triggerEvent("c_core:hideText", localPlayer)
    end
    if not barberBindE.renderHandler then
        return
    end
    local sx = guiGetScreenSize()
    barberBindE.animFrom = 0
    barberBindE.animTo = -sx
    barberBindE.tickElement = getTickCount()
    if barberBindE.pendingRemove and isTimer(barberBindE.pendingRemove) then
        killTimer(barberBindE.pendingRemove)
    end
    barberBindE.pendingRemove = setTimer(function()
        if barberBindE.renderHandler then
            removeEventHandler("onClientRender", root, drawBarberBindEBar)
            barberBindE.renderHandler = false
        end
        barberBindE.pendingRemove = nil
    end, 800, 1)
end

local function atan2(y, x)
    if math.atan2 then
        return math.atan2(y, x)
    end
    return math.atan(y, x)
end
local function easeInOutCubic(t)
    if t < 0.5 then
        return 4 * t * t * t
    end
    local k = -2 * t + 2
    return 1 - (k * k * k) / 2
end

local function getDefaultCameraData(distance)
    local px, py, pz = getElementPosition(localPlayer)
    local _, _, rz = getElementRotation(localPlayer)
    local rad = math.rad(rz + 180)
    local dist = distance or 1.35
    local cx = px + math.sin(rad) * dist
    local cy = py - math.cos(rad) * dist
    local cz = pz + 0.62
    return cx, cy, cz, px, py, pz + 0.56
end

local function startCameraTransition(targetX, targetY, targetZ, lookX, lookY, lookZ, duration)
    local fx, fy, fz = getCameraMatrix()
    camState.fromX, camState.fromY, camState.fromZ = fx, fy, fz
    camState.toX, camState.toY, camState.toZ = targetX, targetY, targetZ
    camState.lookX, camState.lookY, camState.lookZ = lookX, lookY, lookZ
    camState.tick = getTickCount()
    camState.duration = duration or 500
    camState.active = true
end

local function updateShopCamera()
    if not ui.open then
        return
    end

    if camState.active then
        local progress = math.min((getTickCount() - camState.tick) / camState.duration, 1)
        local eased = easeInOutCubic(progress)
        local cx = camState.fromX + (camState.toX - camState.fromX) * eased
        local cy = camState.fromY + (camState.toY - camState.fromY) * eased
        local cz = camState.fromZ + (camState.toZ - camState.fromZ) * eased
        setCameraMatrix(cx, cy, cz, camState.lookX, camState.lookY, camState.lookZ)
        if progress >= 1 then
            camState.active = false
        end
    else
        setCameraMatrix(camState.toX, camState.toY, camState.toZ, camState.lookX, camState.lookY, camState.lookZ)
    end
end

local function hsvToRgb(h, s, v)
    local i = math.floor(h * 6)
    local f = h * 6 - i
    local p = v * (1 - s)
    local q = v * (1 - f * s)
    local t = v * (1 - (1 - f) * s)
    i = i % 6
    local r, g, b
    if i == 0 then r, g, b = v, t, p
    elseif i == 1 then r, g, b = q, v, p
    elseif i == 2 then r, g, b = p, v, t
    elseif i == 3 then r, g, b = p, q, v
    elseif i == 4 then r, g, b = t, p, v
    else r, g, b = v, p, q end
    return math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)
end

local function rgbToHsv(r, g, b)
    r, g, b = (r or 255) / 255, (g or 255) / 255, (b or 255) / 255
    local maxv = math.max(r, g, b)
    local minv = math.min(r, g, b)
    local d = maxv - minv
    local h = 0
    local s = maxv == 0 and 0 or d / maxv
    local v = maxv
    if d ~= 0 then
        if maxv == r then
            h = ((g - b) / d) % 6
        elseif maxv == g then
            h = ((b - r) / d) + 2
        else
            h = ((r - g) / d) + 4
        end
        h = h / 6
    end
    return h, s, v
end

local function syncPickerFromRgb()
    ui.picker.hue, ui.picker.sat, ui.picker.val = rgbToHsv(ui.color[1], ui.color[2], ui.color[3])
end

local function syncRgbFromPicker()
    ui.color[1], ui.color[2], ui.color[3] = hsvToRgb(ui.picker.hue, ui.picker.sat, ui.picker.val)
end

local function discPointToHueSat(dx, dy, radius)
    local dist = math.sqrt(dx * dx + dy * dy)
    local sat = math.min(1, dist / radius)
    local angle = atan2(-dy, dx)
    local hue = (angle / (math.pi * 2)) % 1
    return hue, sat
end

local function hueSatToDiscPoint(hue, sat)
    local ang = hue * math.pi * 2
    local rr = (sat or 0) * 1
    return math.cos(ang) * rr, -math.sin(ang) * rr
end

--- Disco H/S generado (misma lógica que discPointToHueSat), sin depender del PNG legacy.
local barberHsDiscRT = nil
local barberHsDiscBucket = 0

local function destroyBarberHsDiscRT()
    if barberHsDiscRT and isElement(barberHsDiscRT) then
        destroyElement(barberHsDiscRT)
    end
    barberHsDiscRT = nil
    barberHsDiscBucket = 0
end

--- Texturas opcionales del color picker (flecha / cruz); se liberan al parar el recurso.
local barberPickerTex = {}

local function destroyBarberPickerTex()
    for _, el in pairs(barberPickerTex) do
        if el and el ~= false and isElement(el) then
            destroyElement(el)
        end
    end
    barberPickerTex = {}
end

local function getBarberPickerTex(key, relPath)
    local cur = barberPickerTex[key]
    if cur == false then
        return nil
    end
    if cur and isElement(cur) then
        return cur
    end
    local t = dxCreateTexture(barberClientFile(relPath), "argb", true, "clamp")
    if t and isElement(t) then
        barberPickerTex[key] = t
        return t
    end
    barberPickerTex[key] = false
    return nil
end

local function ensureBarberHsDiscTexture(screenDiscPx)
    -- Misma resolución que en pantalla (o un poco mayor), nunca menor: evita escalar el RT y se ve pixelado.
    local discPx = math.ceil(tonumber(screenDiscPx) or 120)
    local bucket = math.max(96, math.min(420, discPx))
    if barberHsDiscRT and isElement(barberHsDiscRT) and barberHsDiscBucket == bucket then
        return barberHsDiscRT
    end
    destroyBarberHsDiscRT()
    local rt = dxCreateRenderTarget(bucket, bucket, true)
    if not rt then
        return nil
    end
    local half = bucket * 0.5
    local rad = math.max(2, half - 1.25)
    local step = bucket > 260 and 2 or 1
    local pi2 = math.pi * 2
    dxSetRenderTarget(rt, true)
    for py = 0, bucket - 1, step do
        for px = 0, bucket - 1, step do
            local scx = px + step * 0.5 - half
            local scy = py + step * 0.5 - half
            local dist = math.sqrt(scx * scx + scy * scy)
            if dist <= rad + 0.01 then
                local alpha = 255
                if dist > rad - 2.1 then
                    alpha = math.floor(255 * math.max(0, math.min(1, (rad + 0.35 - dist) / 2.1)))
                end
                if alpha > 2 then
                    local sat = math.min(1, dist / rad)
                    local hue = (atan2(-scy, scx) / pi2) % 1
                    local r, g, b = hsvToRgb(hue, sat, 1)
                    dxDrawRectangle(px, py, step, step, tocolor(r, g, b, alpha))
                end
            end
        end
    end
    dxSetRenderTarget()
    barberHsDiscRT = rt
    barberHsDiscBucket = bucket
    return barberHsDiscRT
end

--- Barra de valor (V en HSV).
local function drawBarberValueBar(barX, barY, barW, barH, hue, sat)
    local steps = math.max(24, math.floor(barH * 1.25))
    for i = 0, steps - 1 do
        local y0 = barY + (i / steps) * barH
        local y1 = barY + ((i + 1) / steps) * barH
        local hgt = math.max(1, math.ceil(y1 - y0))
        local v = 1 - (i + 0.5) / steps
        local r, g, b = hsvToRgb(hue, sat, v)
        dxDrawRectangle(barX, y0, barW, hgt, tocolor(r, g, b, 255))
    end
end

local function drawPickerCrosshair(cx, cy, C)
    local tex = getBarberPickerTex("cross", "files/images/colorpicker/crosshair.png")
    local sz = 20
    if tex then
        dxDrawImage(cx - sz * 0.5, cy - sz * 0.5, sz, sz, tex, 0, 0, 0, BarberBUI.rgba(C.textPrimary, 250))
        return
    end
    local sz2 = 9
    local sh = tocolor(0, 0, 0, 140)
    dxDrawLine(cx - sz2 - 1, cy, cx + sz2 + 1, cy, sh, 3)
    dxDrawLine(cx, cy - sz2 - 1, cx, cy + sz2 + 1, sh, 3)
    dxDrawLine(cx - sz2, cy, cx + sz2, cy, BarberBUI.rgba(C.textPrimary, 255), 2)
    dxDrawLine(cx, cy - sz2, cx, cy + sz2, BarberBUI.rgba(C.textPrimary, 255), 2)
    dxDrawRectangle(cx - 2, cy - 2, 4, 4, BarberBUI.rgba(C.primary, 255))
end

local function drawValueArrow(barX, barW, by, C)
    local tex = getBarberPickerTex("arrow", "files/images/colorpicker/arrow.png")
    local aw, ah = 16, 12
    local ax = barX + barW + 3
    local ay = by - ah * 0.5
    if tex then
        dxDrawImage(ax, ay, aw, ah, tex, 0, 0, 0, BarberBUI.rgba(C.textSecondary, 245))
        return
    end
    local col = BarberBUI.rgba(C.textSecondary, 235)
    local sh = tocolor(0, 0, 0, 120)
    dxDrawLine(ax + 1, by, ax + 11, by - 6, sh, 3)
    dxDrawLine(ax + 1, by, ax + 11, by + 6, sh, 3)
    dxDrawLine(ax, by, ax + 10, by - 5, col, 2)
    dxDrawLine(ax, by, ax + 10, by + 5, col, 2)
end

local function parseModelFromShader(shaderName)
    if type(shaderName) ~= "string" then
        return nil, nil
    end
    local male = shaderName:match("^sailor_male_(%d+)$")
    if male then
        return "male", tonumber(male)
    end
    local female = shaderName:match("^sailor_female_(%d+)$")
    if female then
        return "female", tonumber(female)
    end
    -- Permite shaders personalizados, p.ej. "cossi_male_46" o "pack_female_12".
    local anyMale = shaderName:match("^[%w_]+_male_(%d+)$")
    if anyMale then
        return "male", tonumber(anyMale)
    end
    local anyFemale = shaderName:match("^[%w_]+_female_(%d+)$")
    if anyFemale then
        return "female", tonumber(anyFemale)
    end
    return nil, nil
end

local function getCurrentOptions()
    return Barber.getModelTypeDetails(localPlayer)
end

local function getIconPathByIndex(index)
    local options = getCurrentOptions()
    local selected = options[index]
    if not selected or not selected.shader then
        return nil
    end
    if iconCache[index] ~= nil then
        return iconCache[index]
    end
    local gender, id = parseModelFromShader(selected.shader)
    if not gender or not id then
        iconCache[index] = false
        return nil
    end
    local iconPath = ("files/models/%s/%d/icon.png"):format(gender, id)
    if not fileExists(iconPath) then
        iconCache[index] = false
        return nil
    end
    iconCache[index] = barberClientFile(iconPath)
    return iconCache[index]
end

local function ensureModel(shaderName)
    if requestedModels[shaderName] then
        return requestedModels[shaderName]
    end
    local gender, id = parseModelFromShader(shaderName)
    if not gender or not id then
        return nil
    end
    local dffPath = ("files/models/%s/%d/asset.dff"):format(gender, id)
    if not fileExists(dffPath) then
        return nil
    end
    local model = engineRequestModel("object")
    if not model then
        return nil
    end
    if loadedTXD then
        engineImportTXD(loadedTXD, model)
    end
    local dff = engineLoadDFF(barberClientFile(dffPath))
    if dff then
        engineReplaceModel(dff, model, true)
    end
    requestedModels[shaderName] = model
    return model
end

local function destroyPlayerHair(player)
    if isElement(hairShaders[player]) then
        destroyElement(hairShaders[player])
    end
    hairShaders[player] = nil
    if isElement(hairObjects[player]) then
        destroyElement(hairObjects[player])
    end
    hairObjects[player] = nil
    hairState[player] = nil
end

local function applyAttachLikeAccessories(object, player, attachData)
    local bone = tostring(attachData[1] or "head")
    local ox, oy, oz = tonumber(attachData[2]) or 0, tonumber(attachData[3]) or 0, tonumber(attachData[4]) or 0
    local rx, ry, rz = tonumber(attachData[5]) or 0, tonumber(attachData[6]) or 0, tonumber(attachData[7]) or 0

    -- Igual que accessories: primero attach al hueso y luego offsets.
    local pAttachResource = getResourceFromName("pAttach")
    if pAttachResource and getResourceState(pAttachResource) == "running" and exports.pAttach then
        local okAttach, attachResult = pcall(function()
            return exports.pAttach:attach(object, player, bone)
        end)

        if okAttach and attachResult ~= false then
            if exports.pAttach.setPositionOffset then
                pcall(function()
                    exports.pAttach:setPositionOffset(object, ox, oy, oz)
                end)
            end
            if exports.pAttach.setRotationOffset then
                pcall(function()
                    exports.pAttach:setRotationOffset(object, rx, ry, rz)
                end)
            end
            return
        end

        outputDebugString("[crp_barber_open] pAttach fallo al adjuntar al hueso; fallback attachElements.", 2)
    end

    attachElements(object, player, ox, oy, oz, rx, ry, rz)
end

local function shouldHidePlayerCosmetics(player)
    if not isElement(player) then return false end
    return getElementData(player, "freecam.enabled") == true
        or getElementData(player, "staff.invisible") == true
end

local function applyHair(player, hairData)
    if shouldHidePlayerCosmetics(player) then
        destroyPlayerHair(player)
        return
    end
    if type(hairData) ~= "table" then
        destroyPlayerHair(player)
        return
    end

    local options = Barber.getModelTypeDetails(player)
    local selected = options[tonumber(hairData.index or 1)]
    if not selected or not selected.shader then
        destroyPlayerHair(player)
        return
    end

    local model = ensureModel(selected.shader)
    if not model then
        destroyPlayerHair(player)
        return
    end

    local state = hairState[player]
    local object = hairObjects[player]
    local shader = hairShaders[player]
    local rebuild = (not isElement(object)) or (not state) or (state.shaderName ~= selected.shader)

    if rebuild then
        destroyPlayerHair(player)
        object = createObject(model, 0, 0, 0)
        if not object then
            return
        end
        setElementCollisionsEnabled(object, false)
        setElementDoubleSided(object, true)
        setElementInterior(object, getElementInterior(player))
        setElementDimension(object, getElementDimension(player))

        applyAttachLikeAccessories(object, player, selected.attachment or {"head", 0, 0, 0, 0, 0, 0})
        hairObjects[player] = object

        shader = dxCreateShader(HAIR_COLOR_SHADER, 0, 0, false, "object")
        if not shader then
            outputDebugString("[crp_barber_open] No se pudo crear el shader de color de cabello (revisa consola Shader).", 2)
            hairShaders[player] = nil
            hairState[player] = { shaderName = selected.shader, shaderFailed = true }
        else
            -- Wiki: appendLayers omitido = true; crp_accessories fuerza false. Con true el tinte a menudo no se ve bien.
            -- "*" asegura acertar la textura aunque el nombre en RAM no coincida 1:1 con el campo shader del index.
            local applied = engineApplyShaderToWorldTexture(shader, "*", object, false)
            if not applied then
                outputDebugString("[crp_barber_open] engineApplyShaderToWorldTexture devolvio false para el cabello.", 2)
            end
            hairShaders[player] = shader
            hairState[player] = { shaderName = selected.shader }
        end
    end

    local color = hairData.color or {255, 255, 255}
    if isElement(shader) then
        dxSetShaderValue(shader, "gColor", (color[1] or 255) / 255, (color[2] or 255) / 255, (color[3] or 255) / 255, 1)
    end

    local alpha = getElementData(player, "barber:hairAlpha") or 255
    setElementAlpha(object, alpha)
end

local function refreshPlayerHair(player)
    applyHair(player, getElementData(player, "barber:hairData"))
end

local function setHairHiddenForFreecam(player, hidden)
    if not isElement(player) or getElementType(player) ~= "player" then return end
    if hidden then
        destroyPlayerHair(player)
    else
        refreshPlayerHair(player)
    end
end

local function clampUI()
    local options = getCurrentOptions()
    if #options == 0 then
        ui.index = 1
        ui.scroll = 0
        return options
    end
    ui.index = math.max(1, math.min(#options, ui.index))
    for i = 1, 3 do
        ui.color[i] = math.max(0, math.min(255, tonumber(ui.color[i]) or 255))
    end
    return options
end

local function syncScrollWithSelection()
    local columns = 3
    local visibleRows = 3
    local visibleCount = columns * visibleRows
    if ui.index < ui.scroll + 1 then
        ui.scroll = ui.index - 1
    elseif ui.index > ui.scroll + visibleCount then
        ui.scroll = ui.index - visibleCount
    end
    ui.scroll = math.max(0, ui.scroll)
end

local function setPreview(skipCustom)
    clampUI()
    syncScrollWithSelection()
    syncRgbFromPicker()
    applyHair(localPlayer, { index = ui.index, color = ui.color })
    if not skipCustom then
        applyCustomBarberPreview()
    end
end

local function setColorPreview(force)
    local now = getTickCount()
    if not force and (now - lastColorPreviewTick) < 33 then
        return
    end
    lastColorPreviewTick = now
    clampUI()
    syncRgbFromPicker()
    applyHair(localPlayer, { index = ui.index, color = ui.color })
end

local drawBarberShopUI, onBarberShopClick, onBarberShopCursorMove, onBarberShopKey
local shopUiHooked = false

local function setBarberShopHooks(enabled)
    if enabled then
        if shopUiHooked then
            return
        end
        addEventHandler("onClientRender", root, drawBarberShopUI, false, "low")
        addEventHandler("onClientClick", root, onBarberShopClick)
        addEventHandler("onClientCursorMove", root, onBarberShopCursorMove)
        addEventHandler("onClientKey", root, onBarberShopKey)
        shopUiHooked = true
        return
    end
    if not shopUiHooked then
        return
    end
    removeEventHandler("onClientRender", root, drawBarberShopUI)
    removeEventHandler("onClientClick", root, onBarberShopClick)
    removeEventHandler("onClientCursorMove", root, onBarberShopCursorMove)
    removeEventHandler("onClientKey", root, onBarberShopKey)
    shopUiHooked = false
end

local function closeUI(restore)
    if not ui.open then
        return
    end
    ui.open = false
    ui.dragChannel = nil
    setBarberShopHooks(false)
    setCameraZoomControlsEnabled(true)
    setCameraTarget(localPlayer)
    showCursor(false)
    -- Confirmar (compra: restore=false) o restaurar (cancelar: restore=true)
    -- la gorra/casco/balaclava ocultada al abrir la barbería.
    triggerServerEvent("crp_barber_open:sessionEnd", localPlayer, restore ~= true)
    if restore then
        applyHair(localPlayer, ui.savedData or getElementData(localPlayer, "barber:hairData"))
        if customBarberEnabled then
            ui.customBarber = deepCopy(ui.customBarberOriginal or {})
            applyCustomBarberPreview()
        end
    end
    if nearMarker then
        showBarberMarkerHint()
    end
end

local function openUI()
    if ui.open then
        return
    end
    local options = getCurrentOptions()
    if #options == 0 then
        infobox("No hay peinados configurados.", "error")
        return
    end
    ui.savedData = getElementData(localPlayer, "barber:hairData")
    ui.index = tonumber(ui.savedData and ui.savedData.index) or 1
    ui.color = {
        tonumber(ui.savedData and ui.savedData.color and ui.savedData.color[1]) or 255,
        tonumber(ui.savedData and ui.savedData.color and ui.savedData.color[2]) or 255,
        tonumber(ui.savedData and ui.savedData.color and ui.savedData.color[3]) or 255
    }
    syncPickerFromRgb()
    hideBarberMarkerHint()
    ui.scroll = 0
    ui.customScroll = 0
    ui.open = true
    setBarberShopHooks(true)
    buyPending = false
    iconCache = {}
    actionButtonScale.buy = 1
    actionButtonScale.cancel = 1
    setCameraZoomControlsEnabled(false)
    setCameraTarget(localPlayer, nil)
    local cx, cy, cz, lx, ly, lz = getDefaultCameraData(1.35)
    startCameraTransition(cx, cy, cz, lx, ly, lz, 650)
    showCursor(true)
    -- Ocultar gorra/casco/balaclava para poder ver el cabello en el preview
    triggerServerEvent("crp_barber_open:sessionStart", localPlayer)
    triggerServerEvent("crp_barber_open:requestCustomBarber", localPlayer)
    setPreview()
    if isCCoreRunning() then
        triggerEvent("c_core:setTextKeyPressed", localPlayer)
    end
end

local function getPanelRect()
    local sx, sy = guiGetScreenSize()
    local scale = math.max(0.8, math.min(1.25, math.min(sx / 1920, sy / 1080)))
    local w = math.floor(520 * scale)
    local h = math.floor(math.min(sy * 0.88, 885 * scale))
    return math.floor(28 * scale), math.floor((sy - h) / 2), w, h, scale
end

local function getUILayout()
    local px, py, pw, ph, scale = getPanelRect()
    local pad = math.floor(16 * scale)
    local headerH = math.floor(44 * scale)
    local columns, rows = 3, 3
    local gapX, gapY = math.floor(8 * scale), math.floor(10 * scale)
    local gridX, gridY = px + pad, py + headerH + pad
    local gridW = pw - (pad * 2)
    local itemW = math.floor((gridW - (columns - 1) * gapX) / columns)
    local itemH = math.floor(102 * scale)
    local gridH = rows * itemH + (rows - 1) * gapY

    local styleY = gridY + gridH + math.floor(8 * scale)
    local styleH = math.floor(24 * scale)
    local pickerY = styleY + styleH + math.floor(12 * scale)
    local discSize = math.floor(136 * scale)
    local discX = gridX
    local discY = pickerY
    local barX = discX + discSize + math.floor(8 * scale)
    local barY = discY
    local barW = math.floor(18 * scale)
    local barH = discSize

    local framePad = math.floor(6 * scale)
    local discBottom = discY + discSize + framePad
    local rgbHintsBottom = discY + math.floor(88 * scale)
    local afterPicker = math.max(discBottom, rgbHintsBottom)
    local customTitleH = math.floor(22 * scale)
    local gapAfterPicker = math.floor(10 * scale)
    local dividerH = math.floor(4 * scale)
    local gapAfterDivider = math.floor(8 * scale)
    local customDividerY = afterPicker + gapAfterPicker
    local customY = customDividerY + dividerH + gapAfterDivider + customTitleH
    local customRowH = math.floor(28 * scale)
    local customGap = math.floor(10 * scale)

    local buttonH = math.floor(32 * scale)
    local buttonGap = math.floor(10 * scale)
    local buyY = py + ph - (buttonH * 2) - buttonGap - pad
    local buttonX = px + pad
    local buttonW = pw - (pad * 2)

    local marginRowsToButtons = math.floor(22 * scale)
    local customViewportBottom = buyY - marginRowsToButtons
    local stride = customRowH + customGap
    local availCustomH = customViewportBottom - customY
    if availCustomH < customRowH then
        availCustomH = customRowH
    end
    local customVisibleRows = math.max(1, math.floor((availCustomH + customGap) / stride))
    local customRowAreaH = math.min(availCustomH, customVisibleRows * customRowH + (customVisibleRows - 1) * customGap)
    local customSectionTop = customY - customTitleH - math.floor(4 * scale)

    return {
        panel = { x = px, y = py, w = pw, h = ph, scale = scale, pad = pad, headerH = headerH },
        style = { y = styleY, h = styleH },
        grid = { x = gridX, y = gridY, w = gridW, h = gridH, columns = columns, rows = rows, itemW = itemW, itemH = itemH, gapX = gapX, gapY = gapY, visible = columns * rows },
        picker = { discX = discX, discY = discY, discSize = discSize, barX = barX, barY = barY, barW = barW, barH = barH },
        custom = {
            y = customY,
            titleH = customTitleH,
            dividerY = customDividerY,
            dividerH = dividerH,
            rowH = customRowH,
            gap = customGap,
            visibleRows = customVisibleRows,
            rowAreaH = customRowAreaH,
            sectionTop = customSectionTop,
            sectionBottom = customViewportBottom
        },
        actions = { buyY = buyY, buttonX = buttonX, buttonW = buttonW, buttonH = buttonH, buttonGap = buttonGap }
    }
end

local function drawVerticalScrollBar(rightEdgeX, topY, height, scroll, maxScroll, viewportFrac, scale)
    if maxScroll <= 0 or height < 14 then
        return
    end
    local C = BarberBUI.colors
    local trackW = math.max(4, math.floor(5 * scale))
    local pad = math.max(2, math.floor(3 * scale))
    local innerTop = topY + pad
    local innerH = height - pad * 2
    if innerH < 10 then
        return
    end
    local trackLeft = rightEdgeX - trackW
    BarberBUI.drawRoundedRect(trackLeft, innerTop, trackW, innerH, math.max(2, trackW / 2), BarberBUI.rgba(C.surface, 230))
    local frac = math.max(0.12, math.min(1, tonumber(viewportFrac) or 0.25))
    local thumbH = math.max(math.floor(12 * scale), math.floor(innerH * frac))
    thumbH = math.min(thumbH, innerH)
    local travel = innerH - thumbH
    local t = math.max(0, math.min(1, maxScroll > 0 and (scroll / maxScroll) or 0))
    local thumbY = innerTop + t * travel
    BarberBUI.drawRoundedRect(trackLeft + 1, thumbY, math.max(1, trackW - 2), thumbH, 3, BarberBUI.rgba(C.primary, 210))
end

addEventHandler("crp_barber_open:clientHairHardReset", root, function()
    destroyPlayerHair(localPlayer)
end)

addEventHandler("crp_barber_open:clientApplyHair", root, function(hairData)
    destroyPlayerHair(localPlayer)
    if type(hairData) == "table" then
        applyHair(localPlayer, hairData)
    end
end)

-- 🔥 Cabello para un player específico (no localPlayer). El server dispara
-- esto en respuesta a `requestAllHairs` para sincronizar lo que el cliente
-- pueda haberse perdido al reconectar.
addEventHandler("crp_barber_open:clientApplyHairFor", root, function(targetPlayer, hairData)
    if not isElement(targetPlayer) or getElementType(targetPlayer) ~= "player" then return end
    if type(hairData) ~= "table" then return end
    destroyPlayerHair(targetPlayer)
    applyHair(targetPlayer, hairData)
end)

addEventHandler("onClientElementModelChange", localPlayer, function()
    destroyPlayerHair(localPlayer)
    setTimer(function()
        if isElement(localPlayer) then
            local d = getElementData(localPlayer, "barber:hairData")
            if type(d) == "table" then
                applyHair(localPlayer, d)
            end
        end
    end, 200, 1)
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if key ~= "barber:hairData" and key ~= "barber:hairAlpha" and key ~= "freecam.enabled" and key ~= "staff.invisible" then
        return
    end
    if getElementType(source) ~= "player" then
        return
    end
    if key == "freecam.enabled" or key == "staff.invisible" then
        setHairHiddenForFreecam(source, shouldHidePlayerCosmetics(source))
        return
    end
    if key == "barber:hairData" then
        refreshPlayerHair(source)
    elseif key == "barber:hairAlpha" and isElement(hairObjects[source]) then
        setElementAlpha(hairObjects[source], getElementData(source, key) or 255)
    end
end)

addEventHandler("onClientPlayerStreamIn", root, function()
    if shouldHidePlayerCosmetics(source) then
        destroyPlayerHair(source)
        return
    end
    refreshPlayerHair(source)
    -- 🔥 Reintento: si el elementData aún no llegó cuando ocurre el streamIn,
    -- volvemos a aplicar 300ms y 1200ms después. Esto cubre la condición
    -- de carrera donde el sync de elementData puede llegar después del stream.
    local target = source
    setTimer(function()
        if isElement(target) and getElementType(target) == "player" then
            if not isElement(hairObjects[target]) and type(getElementData(target, "barber:hairData")) == "table" then
                refreshPlayerHair(target)
            end
        end
    end, 300, 1)
    setTimer(function()
        if isElement(target) and getElementType(target) == "player" then
            if not isElement(hairObjects[target]) and type(getElementData(target, "barber:hairData")) == "table" then
                refreshPlayerHair(target)
            end
        end
    end, 1200, 1)
end)

addEventHandler("onClientPlayerQuit", root, function()
    destroyPlayerHair(source)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    setCameraZoomControlsEnabled(true)
    for _, m in ipairs(markers) do
        if isElement(m) then
            detachBarberWorldMarker(m)
            destroyElement(m)
        end
    end
    markers = {}
    markerLookup = {}
    nearMarker = false
    if barberBindE.pendingRemove and isTimer(barberBindE.pendingRemove) then
        killTimer(barberBindE.pendingRemove)
        barberBindE.pendingRemove = nil
    end
    setBarberShopHooks(false)
    if barberBindE.renderHandler then
        removeEventHandler("onClientRender", root, drawBarberBindEBar)
        barberBindE.renderHandler = false
    end
    destroyBarberHsDiscRT()
    destroyBarberPickerTex()
    if BarberBUI and BarberBUI.destroy then
        BarberBUI.destroy()
    end
    destroyBarberFonts()
end)

addEventHandler("onClientRestore", root, function()
    destroyBarberHsDiscRT()
    destroyBarberPickerTex()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadBarberFonts()
    if BarberBUI and BarberBUI.applyMenuColorFromConfig then
        BarberBUI.applyMenuColorFromConfig()
    end
    getBarberPickerTex("arrow", "files/images/colorpicker/arrow.png")
    getBarberPickerTex("cross", "files/images/colorpicker/crosshair.png")

    for _, p in ipairs(getElementsByType("player", root, true)) do
        refreshPlayerHair(p)
    end

    -- 🔥 Pedir explícitamente al server el dump de cabellos de TODOS los
    -- jugadores. Esto cubre el caso "reconecto y no veo el cabello de los
    -- demás" porque el elementData puede no estar sincronizado aún cuando
    -- el cliente arranca el resource.
    setTimer(function()
        triggerServerEvent("crp_barber_open:requestAllHairs", localPlayer)
    end, 500, 1)
    -- Re-intentos por si el primer envío llega antes del stream-in de los demás.
    setTimer(function()
        triggerServerEvent("crp_barber_open:requestAllHairs", localPlayer)
    end, 3000, 1)
    setTimer(function()
        triggerServerEvent("crp_barber_open:requestAllHairs", localPlayer)
    end, 8000, 1)

    for _, loc in ipairs(Config.Locations or {}) do
        if type(loc) == "table" and loc.x and loc.y and loc.z then
            local r, g, b, a = 0, 0, 0, 0
            if type(loc.color) == "table" then
                r = tonumber(loc.color[1]) or 0
                g = tonumber(loc.color[2]) or 0
                b = tonumber(loc.color[3]) or 0
                a = tonumber(loc.color[4]) or 0
            end
            local marker = createMarker(loc.x, loc.y, loc.z, "cylinder", loc.radius or 1, r, g, b, a)
            if marker then
                setElementDimension(marker, loc.dimension or 0)
                setElementInterior(marker, loc.interior or 0)
                markerLookup[marker] = true
                table.insert(markers, marker)
                setTimer(function()
                    attachBarberWorldMarker(marker)
                end, 50, 1)
                if Config.Locations.ShowBlip then
                    createBlipAttachedTo(marker, Config.Locations.BlipID or 7)
                end
            end
        end
    end
end)

bindKey(Config.InteractionKey or "E", "down", function()
    if not nearMarker then
        return
    end
    if ui.open then
        closeUI(true)
    else
        openUI()
    end
end)

addEventHandler("onClientMarkerHit", root, function(element, matchingDimension)
    if element ~= localPlayer or not matchingDimension or not markerLookup[source] then
        return
    end
    nearMarker = true
    showBarberMarkerHint()
end)

addEventHandler("onClientMarkerLeave", root, function(element, matchingDimension)
    if element ~= localPlayer or not matchingDimension or not markerLookup[source] then
        return
    end
    hideBarberMarkerHint()
    nearMarker = false
    closeUI(true)
end)

drawBarberShopUI = function()
    if not ui.open then
        return
    end

    local layout = getUILayout()
    local px, py, pw, ph = layout.panel.x, layout.panel.y, layout.panel.w, layout.panel.h
    local scale = layout.panel.scale
    local pad = layout.panel.pad
    local headerH = layout.panel.headerH
    local grid = layout.grid
    local picker = layout.picker
    local actions = layout.actions
    local options = clampUI()
    local selected = options[ui.index] or {}
    local symbol = Text_Barber.cash.value_symbol or "$"
    local titleScale = math.max(0.95, scale)
    local textScale = math.max(0.78, 0.9 * scale)
    local textSmall = math.max(0.72, 0.82 * scale)
    local hasTTf = isElement(barberFonts.bold) or isElement(barberFonts.regular)
    local scTitle = hasTTf and 1 or titleScale
    local scBody = hasTTf and 1 or textScale
    local scSmall = hasTTf and 1 or textSmall
    local fontTitle = barberFonts.title or barberFonts.bold or "default-bold"
    local fontBold = barberFonts.bold or barberFonts.regular or "default-bold"
    local fontReg = barberFonts.regular or "default"
    local fontSmall = barberFonts.small or barberFonts.regular or "default"
    local sx, sy = guiGetScreenSize()
    local cursorX, cursorY = nil, nil
    if isCursorShowing() then
        local cx, cy = getCursorPosition()
        if cx and cy then
            cursorX, cursorY = cx * sx, cy * sy
        end
    end

    updateShopCamera()
    local C = BarberBUI.colors
    dxDrawRectangle(0, 0, sx, sy, BarberBUI.rgba(C.background, 78))
    BarberBUI.drawRoundedRect(px + 6, py + 7, pw, ph, BarberBUI.UR.panel, BarberBUI.rgba({0, 0, 0}, 52))
    BarberBUI.drawRoundedFrame(px, py, pw, ph, BarberBUI.UR.panel, 1, BarberBUI.rgba(C.border, 175), BarberBUI.rgba(C.background, 246))
    BarberBUI.drawRoundedRect(px + pad, py + 4, pw - pad * 2, BarberBUI.UR.accentH + 2, 3, BarberBUI.rgba(C.primary, 215))

    local iconSz = math.floor(math.min(32, headerH - 8))
    local iconTop = py + math.floor((headerH - iconSz) / 2)
    if not BarberBUI.drawIcon("scissors", px + pad, iconTop, iconSz, BarberBUI.rgba(C.textPrimary, 255)) then
        dxDrawText("*", px + pad, iconTop, px + pad + iconSz, iconTop + iconSz, BarberBUI.rgba(C.primary, 255), scTitle, fontTitle, "center", "center")
    end
    dxDrawText("BARBERÍA", px + pad + iconSz + 8, py, px + pw - pad, py + headerH, BarberBUI.rgba(C.textPrimary, 255), scTitle, fontTitle, "left", "center")
    dxDrawText("Cierra con [E]", px + pad, py, px + pw - pad, py + headerH, BarberBUI.rgba(C.textSecondary, 230), scBody, fontBold, "right", "center")

    for i = 1, grid.visible do
        local index = ui.scroll + i
        local data = options[index]
        if data then
            local row = math.floor((i - 1) / grid.columns)
            local col = (i - 1) % grid.columns
            local bx = grid.x + col * (grid.itemW + grid.gapX)
            local by = grid.y + row * (grid.itemH + grid.gapY)

            local active = index == ui.index
            local hovered = cursorX and isInRect(cursorX, cursorY, bx, by, grid.itemW, grid.itemH)
            local hKey = index
            local curSc = slotHoverScale[hKey] or 1
            local targetSc = (hovered and not active) and 1.056 or 1
            curSc = curSc + (targetSc - curSc) * 0.22
            if math.abs(curSc - targetSc) < 0.0015 then
                curSc = targetSc
            end
            slotHoverScale[hKey] = curSc
            local tw = grid.itemW * curSc
            local th = grid.itemH * curSc
            local ox = (grid.itemW - tw) / 2
            local oy = (grid.itemH - th) / 2
            if hovered and not active then
                BarberBUI.drawGlow(bx + ox, by + oy, tw, th, C.primary, 0.24)
            end
            if active then
                BarberBUI.drawRoundedFrame(bx + ox, by + oy, tw, th, BarberBUI.UR.slot, 1, BarberBUI.rgba(C.primary, 235), BarberBUI.rgba(C.primaryDark, 228))
            else
                BarberBUI.drawRoundedFrame(
                    bx + ox,
                    by + oy,
                    tw,
                    th,
                    BarberBUI.UR.slot,
                    1,
                    BarberBUI.rgba(C.border, hovered and 150 or 110),
                    BarberBUI.rgba(C.card, hovered and 252 or 228)
                )
            end

            local icon = getIconPathByIndex(index)
            local iconPad = math.floor(8 * scale)
            local iconSize = math.floor(math.min(grid.itemW - (iconPad * 2), grid.itemH - math.floor(34 * scale)))
            local iconX = bx + math.floor((grid.itemW - iconSize) / 2)
            local iconY = by + iconPad
            if icon then
                dxDrawImage(iconX, iconY, iconSize, iconSize, icon, 0, 0, 0, BarberBUI.rgba(C.textPrimary, 255))
            else
                local label = (not data.shader) and "Quitar pelo" or tostring(data.name or "—")
                local textBottom = by + grid.itemH - math.floor(30 * scale)
                dxDrawText(label, bx + iconPad, iconY, bx + grid.itemW - iconPad, textBottom, BarberBUI.rgba(C.textSecondary, 255), scSmall, fontBold, "center", "center", false, true)
            end

            local badgeW, badgeH = math.floor(34 * scale), math.floor(18 * scale)
            local badgeX, badgeY = bx + grid.itemW - badgeW - iconPad, by + iconPad
            BarberBUI.drawRoundedFrame(badgeX, badgeY, badgeW, badgeH, 6, 1, BarberBUI.rgba(C.border, 90), BarberBUI.rgba(C.surface, 240))
            dxDrawText(tostring(index), badgeX, badgeY, badgeX + badgeW, badgeY + badgeH, BarberBUI.rgba(C.textPrimary, 255), scSmall, fontBold, "center", "center")
            dxDrawText(symbol .. tostring(tonumber(data.price) or 0), bx + iconPad, by + grid.itemH - math.floor(25 * scale), bx + grid.itemW - iconPad, by + grid.itemH - math.floor(6 * scale), BarberBUI.rgba(C.warning, 255), scBody, fontBold, "center", "center")
        end
    end

    local maxGridScroll = math.max(0, #options - grid.visible)
    local scrollBarRight = grid.x + grid.w + math.floor(12 * scale)
    if maxGridScroll > 0 then
        drawVerticalScrollBar(
            scrollBarRight,
            grid.y,
            grid.h,
            ui.scroll,
            maxGridScroll,
            grid.visible / math.max(1, #options),
            scale
        )
    end

    local styleBand = layout.style
    local infoY = styleBand.y
    local infoH = styleBand.h
    dxDrawText(("Estilo %d / %d"):format(ui.index, #options), grid.x, infoY, grid.x + grid.w, infoY + infoH, BarberBUI.rgba(C.textPrimary, 255), scBody, fontBold, "left", "center")
    dxDrawText(tostring(selected.name or "N/A"), grid.x, infoY, grid.x + grid.w, infoY + infoH, BarberBUI.rgba(C.textSecondary, 255), scBody, fontReg, "right", "center")

    local discSize, discX, discY = picker.discSize, picker.discX, picker.discY
    local barX, barY, barW, barH = picker.barX, picker.barY, picker.barW, picker.barH
    local discPad = math.floor(5 * scale)
    local discOuter = discSize + discPad * 2
    BarberBUI.drawRoundedFrame(discX - discPad, discY - discPad, discOuter, discOuter, BarberBUI.UR.inner, 1, BarberBUI.rgba(C.border, 95), BarberBUI.rgba(C.surface, 250))
    local discTex = ensureBarberHsDiscTexture(discSize)
    if discTex and isElement(discTex) then
        dxDrawImage(discX, discY, discSize, discSize, discTex, 0, 0, 0, tocolor(255, 255, 255, 252))
    else
        dxDrawImage(discX, discY, discSize, discSize, barberClientFile("files/images/colorpicker/disc.png"), 0, 0, 0, tocolor(255, 255, 255, 248))
    end
    dxDrawRectangle(discX, discY, discSize, discSize, BarberBUI.rgba(C.background, 6))
    local barPad = math.floor(3 * scale)
    local barOuterW = barW + barPad * 2
    local barOuterH = barH + barPad * 2
    BarberBUI.drawRoundedFrame(barX - barPad, barY - barPad, barOuterW, barOuterH, BarberBUI.UR.inner, 1, BarberBUI.rgba(C.border, 95), BarberBUI.rgba(C.surface, 250))
    drawBarberValueBar(barX, barY, barW, barH, ui.picker.hue, ui.picker.sat)

    local cx = discX + discSize * 0.5
    local cy = discY + discSize * 0.5
    local rr = (discSize * 0.5)
    local nx, ny = hueSatToDiscPoint(ui.picker.hue, ui.picker.sat)
    local pickX = cx + nx * rr
    local pickY = cy + ny * rr
    drawPickerCrosshair(pickX, pickY, C)

    local by = barY + (1 - ui.picker.val) * barH
    drawValueArrow(barX, barW, by, C)

    local rgbX = barX + barW + math.floor(10 * scale)
    local rgbW = math.min(grid.x + grid.w - rgbX, math.floor(198 * scale))
    local rgbH = math.floor(36 * scale)
    local rgbY = discY
    BarberBUI.drawRoundedFrame(rgbX, rgbY, rgbW, rgbH, BarberBUI.UR.btnSm, 1, BarberBUI.rgba(C.border, 160), tocolor(ui.color[1], ui.color[2], ui.color[3], 255))
    dxDrawText(("RGB: %d, %d, %d"):format(ui.color[1], ui.color[2], ui.color[3]), rgbX, discY + math.floor(43 * scale), rgbX + rgbW, discY + math.floor(59 * scale), BarberBUI.rgba(C.textSecondary, 255), scSmall, fontBold, "left", "center")

    do
        local divY = layout.custom.dividerY
        local divH = math.max(1, layout.custom.dividerH)
        dxDrawRectangle(grid.x, divY + math.floor(divH / 2), grid.w, 1, BarberBUI.rgba(C.border, 130))
    end

    if customBarberEnabled then
        local function drawChevBtn(isLeft, x0, y0, w0, h0)
            local hov = cursorX and isInRect(cursorX, cursorY, x0, y0, w0, h0)
            local ic = math.min(w0 - 4, h0 - 4, 18)
            local ix = x0 + (w0 - ic) / 2
            local iy = y0 + (h0 - ic) / 2
            local name = isLeft and "chevron_left" or "chevron_right"
            if not BarberBUI.drawIcon(name, ix, iy, ic, BarberBUI.rgba(C.textPrimary, hov and 255 or 185)) then
                dxDrawText(isLeft and "<" or ">", x0, y0, x0 + w0, y0 + h0, BarberBUI.rgba(C.textPrimary, 255), scSmall, fontBold, "center", "center")
            end
        end

        local schema, gender = getCustomSchemaByPlayer(localPlayer)
        local customY = layout.custom.y
        local rowH = layout.custom.rowH
        local rowGap = layout.custom.gap
        local rowW = grid.w
        local visRows = layout.custom.visibleRows
        local maxCustomScroll = math.max(0, #schema - visRows)
        ui.customScroll = math.max(0, math.min(ui.customScroll, maxCustomScroll))
        local colLabelW = math.floor(rowW * 0.36)
        local btnW = math.floor(22 * scale)
        local valueW = math.floor(42 * scale)
        local colModelX = grid.x + colLabelW + math.floor(8 * scale)
        local colTexX = colModelX + btnW + valueW + btnW + math.floor(20 * scale)
        local titleH = layout.custom.titleH

        dxDrawText("Detalles adicionales", grid.x, customY - titleH, grid.x + rowW, customY, BarberBUI.rgba(C.textSecondary, 255), scSmall, fontBold, "left", "center")
        for vi = 1, visRows do
            local si = ui.customScroll + vi
            local def = schema[si]
            if not def then
                break
            end
            local y = customY + (vi - 1) * (rowH + rowGap)
            BarberBUI.drawRoundedFrame(grid.x, y, rowW, rowH, BarberBUI.UR.row, 1, BarberBUI.rgba(C.border, 100), BarberBUI.rgba(C.surface, 248))
            dxDrawText(def.label, grid.x + math.floor(8 * scale), y, grid.x + colLabelW, y + rowH, BarberBUI.rgba(C.textPrimary, 255), scSmall, fontBold, "left", "center")

            local data = ensureCustomBarberData()
            local modelLeftX, modelLeftY = colModelX, y + 4
            local modelRightX, modelRightY = colModelX + btnW + valueW, y + 4
            local texLeftX, texLeftY = colTexX, y + 4
            local texRightX, texRightY = colTexX + btnW + valueW + math.floor(12 * scale), y + 4
            local btnH = rowH - 8

            if def.kind == "head" then
                local hairIndex = MeshBarber.getHairIndex(gender, data.head.model)
                local entry = MeshBarber.getHairEntry(gender, hairIndex)
                local texVal = tonumber(data.head.tex) or 0
                local maxTex = tonumber(entry.texMax) or 0
                drawChevBtn(true, modelLeftX, modelLeftY, btnW, btnH)
                dxDrawText(entry.label or tostring(hairIndex), colModelX + btnW, y, colModelX + btnW + valueW, y + rowH, BarberBUI.rgba(C.textPrimary, 255), scSmall, fontBold, "center", "center")
                drawChevBtn(false, modelRightX, modelRightY, btnW, btnH)
                if maxTex > 0 then
                    drawChevBtn(true, texLeftX, texLeftY, btnW, btnH)
                    dxDrawText(("%d/%d"):format(texVal, maxTex), colTexX + btnW, y, colTexX + btnW + valueW + math.floor(12 * scale), y + rowH, BarberBUI.rgba(C.textPrimary, 255), scSmall, fontBold, "center", "center")
                    drawChevBtn(false, texRightX, texRightY, btnW, btnH)
                else
                    dxDrawText("—", colTexX + btnW, y, colTexX + btnW + valueW + math.floor(12 * scale), y + rowH, BarberBUI.rgba(C.textSecondary, 180), scSmall, fontBold, "center", "center")
                end
            elseif def.kind == "face" and def.key then
                local texVal = tonumber(data.face[def.key]) or 0
                local minTex = tonumber(def.min) or 0
                local maxTex = tonumber(def.max) or 0
                dxDrawText("—", colModelX + btnW, y, colModelX + btnW + valueW, y + rowH, BarberBUI.rgba(C.textSecondary, 180), scSmall, fontBold, "center", "center")
                drawChevBtn(true, texLeftX, texLeftY, btnW, btnH)
                dxDrawText(("%d/%d"):format(texVal, maxTex), colTexX + btnW, y, colTexX + btnW + valueW + math.floor(12 * scale), y + rowH, BarberBUI.rgba(C.textPrimary, 255), scSmall, fontBold, "center", "center")
                drawChevBtn(false, texRightX, texRightY, btnW, btnH)
            end
        end

        if maxCustomScroll > 0 then
            drawVerticalScrollBar(
                scrollBarRight,
                customY,
                layout.custom.rowAreaH,
                ui.customScroll,
                maxCustomScroll,
                visRows / math.max(1, #schema),
                scale
            )
        end
    end

    local cancelY = actions.buyY + actions.buttonH + actions.buttonGap
    local hoverBuy = cursorX and isInRect(cursorX, cursorY, actions.buttonX, actions.buyY, actions.buttonW, actions.buttonH)
    local hoverCancel = cursorX and isInRect(cursorX, cursorY, actions.buttonX, cancelY, actions.buttonW, actions.buttonH)

    local targetBuySc = hoverBuy and 1.048 or 1
    local targetCancelSc = hoverCancel and 1.048 or 1
    local curBuySc = actionButtonScale.buy + (targetBuySc - actionButtonScale.buy) * 0.22
    local curCancelSc = actionButtonScale.cancel + (targetCancelSc - actionButtonScale.cancel) * 0.22
    if math.abs(curBuySc - targetBuySc) < 0.0015 then
        curBuySc = targetBuySc
    end
    if math.abs(curCancelSc - targetCancelSc) < 0.0015 then
        curCancelSc = targetCancelSc
    end
    actionButtonScale.buy = curBuySc
    actionButtonScale.cancel = curCancelSc

    local buyBw = actions.buttonW * curBuySc
    local buyBh = actions.buttonH * curBuySc
    local buyOx = (actions.buttonW - buyBw) / 2
    local buyOy = (actions.buttonH - buyBh) / 2
    if hoverBuy then
        BarberBUI.drawGlow(actions.buttonX + buyOx, actions.buyY + buyOy, buyBw, buyBh, C.primary, 0.35)
    end
    BarberBUI.drawRoundedFrame(
        actions.buttonX + buyOx,
        actions.buyY + buyOy,
        buyBw,
        buyBh,
        BarberBUI.UR.btn,
        1,
        BarberBUI.rgba(hoverBuy and C.accentGlow or C.primary, 240),
        BarberBUI.rgba(hoverBuy and C.primary or C.primaryDark, 250)
    )
    dxDrawText(
        buyPending and "PROCESANDO..." or "COMPRAR",
        actions.buttonX,
        actions.buyY,
        actions.buttonX + actions.buttonW,
        actions.buyY + actions.buttonH,
        BarberBUI.rgba(C.textPrimary, 255),
        scBody,
        fontBold,
        "center",
        "center"
    )

    local canBw = actions.buttonW * curCancelSc
    local canBh = actions.buttonH * curCancelSc
    local canOx = (actions.buttonW - canBw) / 2
    local canOy = (actions.buttonH - canBh) / 2
    BarberBUI.drawRoundedFrame(
        actions.buttonX + canOx,
        cancelY + canOy,
        canBw,
        canBh,
        BarberBUI.UR.btn,
        1,
        BarberBUI.rgba(C.border, hoverCancel and 200 or 140),
        BarberBUI.rgba(hoverCancel and C.card or C.surface, 250)
    )
    dxDrawText(
        "CANCELAR",
        actions.buttonX,
        cancelY,
        actions.buttonX + actions.buttonW,
        cancelY + actions.buttonH,
        BarberBUI.rgba(C.textPrimary, 255),
        scBody,
        fontBold,
        "center",
        "center"
    )
end

onBarberShopClick = function(button, state, cx, cy)
    if not ui.open then
        return
    end

    local layout = getUILayout()
    local grid = layout.grid
    local picker = layout.picker
    local actions = layout.actions

    if button == "left" and state == "down" then
        local options = clampUI()

        for i = 1, grid.visible do
            local index = ui.scroll + i
            local row = math.floor((i - 1) / grid.columns)
            local col = (i - 1) % grid.columns
            local bx = grid.x + col * (grid.itemW + grid.gapX)
            local by = grid.y + row * (grid.itemH + grid.gapY)
            if options[index] and isInRect(cx, cy, bx, by, grid.itemW, grid.itemH) then
                ui.index = index
                setPreview()
                return
            end
        end

        local discSize = picker.discSize
        local discX = picker.discX
        local discY = picker.discY
        local barX = picker.barX
        local barY = picker.barY
        local barW = picker.barW
        local barH = picker.barH

        if isInRect(cx, cy, discX, discY, discSize, discSize) then
            local centerX = discX + discSize * 0.5
            local centerY = discY + discSize * 0.5
            local dx = cx - centerX
            local dy = cy - centerY
            local radius = discSize * 0.5
            local dist = math.sqrt(dx * dx + dy * dy)
            if dist <= radius then
                ui.dragChannel = "disc"
                ui.picker.hue, ui.picker.sat = discPointToHueSat(dx, dy, radius)
                setColorPreview(true)
                return
            end
        elseif isInRect(cx, cy, barX, barY, barW, barH) then
            ui.dragChannel = "value"
            ui.picker.val = 1 - math.max(0, math.min(1, (cy - barY) / barH))
            setColorPreview(true)
            return
        end

        if customBarberEnabled then
            local schema, gender = getCustomSchemaByPlayer(localPlayer)
            local customY = layout.custom.y
            local rowH = layout.custom.rowH
            local rowGap = layout.custom.gap
            local visRows = layout.custom.visibleRows
            local maxCS = math.max(0, #schema - visRows)
            ui.customScroll = math.max(0, math.min(ui.customScroll, maxCS))
            local rowW = grid.w
            local colLabelW = math.floor(rowW * 0.36)
            local btnW = math.floor(22 * layout.panel.scale)
            local valueW = math.floor(42 * layout.panel.scale)
            local colModelX = grid.x + colLabelW + math.floor(8 * layout.panel.scale)
            local colTexX = colModelX + btnW + valueW + btnW + math.floor(20 * layout.panel.scale)
            local texExtra = math.floor(12 * layout.panel.scale)

            for vi = 1, visRows do
                local si = ui.customScroll + vi
                local def = schema[si]
                if not def then
                    break
                end
                local y = customY + (vi - 1) * (rowH + rowGap)
                if isInRect(cx, cy, grid.x, y, rowW, rowH) then
                    local data = ensureCustomBarberData()
                    local changed = false
                    local hairList = MeshBarber.getHairList(gender)

                    if def.kind == "head" then
                        local hairIndex = MeshBarber.getHairIndex(gender, data.head.model)
                        local entry = MeshBarber.getHairEntry(gender, hairIndex)
                        local texVal = tonumber(data.head.tex) or 0
                        local maxTex = tonumber(entry.texMax) or 0
                        local modelChanged = false

                        if isInRect(cx, cy, colModelX, y + 4, btnW, rowH - 8) then
                            hairIndex = hairIndex - 1
                            if hairIndex < 1 then hairIndex = #hairList end
                            modelChanged = true
                            changed = true
                        elseif isInRect(cx, cy, colModelX + btnW + valueW, y + 4, btnW, rowH - 8) then
                            hairIndex = hairIndex + 1
                            if hairIndex > #hairList then hairIndex = 1 end
                            modelChanged = true
                            changed = true
                        elseif maxTex > 0 and isInRect(cx, cy, colTexX, y + 4, btnW, rowH - 8) then
                            texVal = texVal - 1
                            if texVal < 1 then texVal = maxTex end
                            changed = true
                        elseif maxTex > 0 and isInRect(cx, cy, colTexX + btnW + valueW + texExtra, y + 4, btnW, rowH - 8) then
                            texVal = texVal + 1
                            if texVal > maxTex then texVal = 1 end
                            changed = true
                        end

                        if changed then
                            entry = MeshBarber.getHairEntry(gender, hairIndex)
                            data.head.model = entry.model
                            maxTex = tonumber(entry.texMax) or 0
                            if modelChanged then
                                data.head.tex = maxTex > 0 and 1 or 0
                            else
                                data.head.tex = maxTex > 0 and math.max(1, math.min(maxTex, texVal)) or 0
                            end
                        end
                    elseif def.kind == "face" and def.key then
                        local minTex = tonumber(def.min) or 0
                        local maxTex = tonumber(def.max) or 0
                        local texVal = tonumber(data.face[def.key]) or minTex

                        if isInRect(cx, cy, colTexX, y + 4, btnW, rowH - 8) then
                            texVal = texVal - 1
                            if texVal < minTex then texVal = maxTex end
                            changed = true
                        elseif isInRect(cx, cy, colTexX + btnW + valueW + texExtra, y + 4, btnW, rowH - 8) then
                            texVal = texVal + 1
                            if texVal > maxTex then texVal = minTex end
                            changed = true
                        end

                        if changed then
                            data.face[def.key] = texVal
                        end
                    end

                    if changed then
                        applyCustomBarberPreview()
                        return
                    end
                end
            end
        end

        if isInRect(cx, cy, actions.buttonX, actions.buyY, actions.buttonW, actions.buttonH) then
            if not buyPending then
                buyPending = true
                triggerServerEvent("crp_barber_open:buyHair", localPlayer, { index = ui.index, color = ui.color, customBarber = customBarberEnabled and ui.customBarber or nil })
            end
        elseif isInRect(cx, cy, actions.buttonX, actions.buyY + actions.buttonH + actions.buttonGap, actions.buttonW, actions.buttonH) then
            closeUI(true)
        end
    elseif button == "left" and state == "up" then
        ui.dragChannel = nil
    end
end

addEvent("crp_barber_open:buyResult", true)
addEventHandler("crp_barber_open:buyResult", root, function(success)
    buyPending = false
    if not ui.open then
        return
    end

    if success then
        ui.customBarberOriginal = deepCopy(ui.customBarber or {})
        closeUI(false)
    else
        -- Si falla la compra (ej: sin dinero), volvemos al pelo guardado real y la UI queda abierta.
        applyHair(localPlayer, ui.savedData or getElementData(localPlayer, "barber:hairData"))
        if customBarberEnabled then
            ui.customBarber = deepCopy(ui.customBarberOriginal or {})
            applyCustomBarberPreview()
        end
        setPreview()
    end
end)

addEvent("crp_barber_open:customBarberData", true)
addEventHandler("crp_barber_open:customBarberData", root, function(data)
    if not ui.open then
        return
    end
    customBarberEnabled = type(data) == "table" and data.mesh == true
    ui.customBarber = MeshBarber.deepCopy(data or {})
    ui.customBarberOriginal = MeshBarber.deepCopy(data or {})
    ui.customScroll = 0
    if customBarberEnabled then
        applyCustomBarberPreview()
    end
end)

onBarberShopCursorMove = function()
    if not ui.open or not ui.dragChannel then
        return
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return
    end
    local sx, sy = guiGetScreenSize()
    local mx, my = cx * sx, cy * sy

    local picker = getUILayout().picker
    local discX = picker.discX
    local discY = picker.discY
    local discSize = picker.discSize
    local barY = picker.barY
    local barH = picker.barH

    if ui.dragChannel == "disc" then
        local centerX = discX + discSize * 0.5
        local centerY = discY + discSize * 0.5
        local dx = mx - centerX
        local dy = my - centerY
        local radius = discSize * 0.5
        ui.picker.hue, ui.picker.sat = discPointToHueSat(dx, dy, radius)
        setColorPreview(false)
    elseif ui.dragChannel == "value" then
        ui.picker.val = 1 - math.max(0, math.min(1, (my - barY) / barH))
        setColorPreview(false)
    end
end

-- No usar bindKey(mouse_wheel): en MTA roba la rueda a otros recursos
-- (p. ej. crp_chat, que scrollea vía onClientKey). Solo capturar con
-- onClientKey cuando el cursor está sobre zonas scrolleables del panel.
local function handleBarberMouseWheel(goDown)
    if not ui.open then
        return false
    end
    local sx, sy = guiGetScreenSize()
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    local mx, my = cx * sx, cy * sy
    local layout = getUILayout()
    local grid = layout.grid

    if isInRect(mx, my, grid.x, grid.y, grid.w, grid.h) then
        local options = clampUI()
        local pageSize = grid.columns
        local maxScroll = math.max(0, #options - grid.visible)
        if goDown then
            ui.scroll = math.min(maxScroll, ui.scroll + pageSize)
        else
            ui.scroll = math.max(0, ui.scroll - pageSize)
        end
        return true
    end

    if customBarberEnabled then
        local schema = getCustomSchemaByPlayer(localPlayer)
        local n = #schema
        local vr = layout.custom.visibleRows
        local maxCS = math.max(0, n - vr)
        local sectionTop = layout.custom.sectionTop
        local sectionH = layout.custom.sectionBottom - layout.custom.sectionTop
        if sectionH > 0 and isInRect(mx, my, grid.x, sectionTop, grid.w, sectionH) then
            if goDown then
                ui.customScroll = math.min(maxCS, ui.customScroll + 1)
            else
                ui.customScroll = math.max(0, ui.customScroll - 1)
            end
            return true
        end
    end
    return false
end

onBarberShopKey = function(key)
    if key ~= "mouse_wheel_up" and key ~= "mouse_wheel_down" then
        return
    end
    if handleBarberMouseWheel(key == "mouse_wheel_down") then
        cancelEvent()
    end
end

bindKey("escape", "down", function()
    if ui.open then
        closeUI(true)
    end
end)

-- =====================================================================
-- 🔥 EXPORTS PARA USO EN PEDS (selector de personajes, previews, etc.)
-- ─ `applyHair` está pensado para `player` elements pero internamente
--   solo usa funciones que aceptan cualquier elemento (peds incluidos).
--   Estos wrappers permiten que otros recursos (p. ej. el selector
--   `[SELECTOR TOTO]/selector`) muestren el cabello del personaje en
--   sus peds de preview sin depender de elementData.
-- =====================================================================
function applyHairToElement(element, hairData)
    if not isElement(element) then return false end
    --- `applyHair` admite tabla {index, color={r,g,b}} o nil para limpiar.
    applyHair(element, hairData)
    return true
end

function destroyHairOnElement(element)
    if not isElement(element) then return false end
    destroyPlayerHair(element)
    return true
end

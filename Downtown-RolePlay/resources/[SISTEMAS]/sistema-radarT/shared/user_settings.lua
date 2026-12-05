--[[
    Esquema de ajustes guardados por personaje (panel /panelradar).
]]

CRPUserSettings = {}

local VALID_THEMES = { default = true, gtav = true, dark = true }
local VALID_FORMATS = { circle = true, square = true, octagon = true }
-- Sube al forzar un formato nuevo. Quien ya lo cambió en F1 conserva el suyo.
local LAYOUT_REV = 2

function CRPUserSettings.getDefaults()
    return {
        requireVehicle = true,
        perspective3d = false,
        theme = "default",
        position = 7,
        format = "square",
        layoutRev = LAYOUT_REV,
        size = 0.7,
        mapQuality = 1,
        minimapQuality = 1,
        detailLevel = 2,
        blipMinimapSize = 22,
        blipBigmapSize = 32,
    }
end

local function clampInt(v, lo, hi, fallback)
    v = tonumber(v)
    if not v then
        return fallback
    end
    return math.floor(CRPMath.clamp(v, lo, hi) + 0.5)
end

function CRPUserSettings.sanitize(raw)
    local d = CRPUserSettings.getDefaults()
    if type(raw) ~= "table" then
        return d
    end

    d.requireVehicle = (raw.requireVehicle == nil) and d.requireVehicle or (raw.requireVehicle == true)
    d.perspective3d = (raw.perspective3d == nil) and d.perspective3d or (raw.perspective3d == true)
    d.theme = VALID_THEMES[raw.theme] and raw.theme or d.theme
    d.layoutRev = LAYOUT_REV
    if tonumber(raw.layoutRev) == LAYOUT_REV and VALID_FORMATS[raw.format] then
        d.format = raw.format
    else
        d.format = "square"
    end
    d.position = clampInt(raw.position, 1, 9, d.position)
    d.size = CRPMath.clamp(tonumber(raw.size) or d.size, 0.45, 1.0)
    d.mapQuality = clampInt(raw.mapQuality, 1, 3, d.mapQuality)
    d.minimapQuality = clampInt(raw.minimapQuality, 1, 3, d.minimapQuality)
    d.detailLevel = clampInt(raw.detailLevel, 1, 2, d.detailLevel)
    d.blipMinimapSize = clampInt(raw.blipMinimapSize, 10, 48, d.blipMinimapSize)
    d.blipBigmapSize = clampInt(raw.blipBigmapSize, 16, 56, d.blipBigmapSize)
    return d
end

function CRPUserSettings.fromConfig()
    local r = Config.radar
    local p = r.perspective or {}
    return CRPUserSettings.sanitize({
        requireVehicle = r.requireVehicle,
        perspective3d = p.enabled,
        theme = Config.map.theme,
        position = r.position,
        format = r.format,
        layoutRev = LAYOUT_REV,
        size = r.size,
        mapQuality = r.mapQuality,
        minimapQuality = r.minimapQuality,
        detailLevel = r.detailLevel,
        blipMinimapSize = Config.blips.minimapSize,
        blipBigmapSize = Config.blips.bigmapSize,
    })
end

function CRPUserSettings.applyToConfig(data)
    data = CRPUserSettings.sanitize(data)
    local r = Config.radar
    local p = r.perspective
    if not p then
        r.perspective = { enabled = data.perspective3d }
        p = r.perspective
    end

    r.requireVehicle = data.requireVehicle
    p.enabled = data.perspective3d
    Config.map.theme = data.theme
    r.position = data.position
    r.format = data.format
    r.size = data.size
    r.mapQuality = data.mapQuality
    r.minimapQuality = data.minimapQuality
    r.detailLevel = data.detailLevel
    Config.blips.minimapSize = data.blipMinimapSize
    Config.blips.bigmapSize = data.blipBigmapSize
    return data
end

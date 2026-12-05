DrugFX = DrugFX or {}

local LOOKS = {
    marihuana = {
        tint = { 0.78, 1.28, 0.72 },
        bloom = { 0.70, 1.22, 0.85 },
        skyA = { 24, 210, 70 },
        skyB = { 20, 90, 255 },
        skyStops = {
            { 18, 220, 55 },
            { 25, 120, 255 },
            { 0, 255, 170 },
            { 40, 70, 210 },
        },
        intensity = 0.88,
        chroma = 0.14,
        duration = 60000,
        drunk = 0,
        wave = 0,
    },
    seta = {
        tint = { 0.70, 1.10, 1.42 },
        bloom = { 0.62, 1.18, 1.35 },
        skyA = { 20, 80, 255 },
        skyB = { 30, 220, 90 },
        skyStops = {
            { 15, 70, 255 },
            { 20, 230, 80 },
            { 70, 170, 255 },
            { 0, 200, 140 },
        },
        intensity = 0.96,
        chroma = 0.18,
        duration = 60000,
        drunk = 0,
        wave = 0,
    },
    extasis = {
        tint = { 0.70, 1.30, 1.38 },
        bloom = { 0.55, 1.22, 1.42 },
        skyA = { 0, 255, 235 },
        skyB = { 255, 40, 170 },
        intensity = 0.95,
        chroma = 0.20,
        duration = 180000,
    },
    metanfetamina = {
        tint = { 1.32, 0.92, 0.48 },
        bloom = { 1.35, 0.88, 0.36 },
        skyA = { 255, 125, 18 },
        skyB = { 45, 28, 22 },
        intensity = 0.92,
        chroma = 0.18,
        duration = 120000,
    },
    raya = {
        tint = { 0.78, 1.10, 1.48 },
        bloom = { 0.70, 1.18, 1.55 },
        skyA = { 150, 210, 255 },
        skyB = { 18, 42, 110 },
        intensity = 1.08,
        chroma = 0.24,
        duration = 90000,
    },
}

local sx, sy = guiGetScreenSize()
local screenSrc, shader
local renderOn = false
local activeName
local look
local startTick, endTick = 0, 0
local savedSky = false
local skyBackup

local function destroyFx()
    if shader and isElement(shader) then destroyElement(shader) end
    if screenSrc and isElement(screenSrc) then destroyElement(screenSrc) end
    shader, screenSrc = nil, nil
end

local function ensureFx()
    if shader and isElement(shader) and screenSrc and isElement(screenSrc) then
        return true
    end
    destroyFx()
    sx, sy = guiGetScreenSize()
    screenSrc = dxCreateScreenSource(sx, sy)
    shader = dxCreateShader("files/drug_trip.fx")
    if not shader or not screenSrc then
        destroyFx()
        return false
    end
    dxSetShaderValue(shader, "gScreenSource", screenSrc)
    dxSetShaderValue(shader, "gTexelSize", 1 / sx, 1 / sy)
    return true
end

local function restoreSky()
    if not savedSky then return end
    savedSky = false
    if skyBackup and #skyBackup >= 6 then
        setSkyGradient(skyBackup[1], skyBackup[2], skyBackup[3], skyBackup[4], skyBackup[5], skyBackup[6])
    else
        resetSkyGradient()
    end
    skyBackup = nil
end

local function saveSky()
    if savedSky then return end
    skyBackup = { getSkyGradient() }
    savedSky = true
end

local function mixByte(a, b, t)
    return math.floor(a + (b - a) * t + 0.5)
end

local function applySky(pulse)
    if not look then return end
    local stops = look.skyStops
    if type(stops) == "table" and #stops >= 2 then
        local n = #stops
        local cycle = (pulse * 0.22) % n
        local i = math.floor(cycle) + 1
        local j = (i % n) + 1
        local k = (j % n) + 1
        local t = cycle - math.floor(cycle)
        t = t * t * (3 - 2 * t)
        local a, b, c = stops[i], stops[j], stops[k]
        setSkyGradient(
            mixByte(a[1], b[1], t), mixByte(a[2], b[2], t), mixByte(a[3], b[3], t),
            mixByte(b[1], c[1], t), mixByte(b[2], c[2], t), mixByte(b[3], c[3], t)
        )
        return
    end
    local a, b = look.skyA, look.skyB
    local t = 0.5 + 0.5 * math.sin(pulse)
    setSkyGradient(
        mixByte(a[1], b[1], t), mixByte(a[2], b[2], t), mixByte(a[3], b[3], t),
        mixByte(b[1], a[1], t), mixByte(b[2], a[2], t), mixByte(b[3], a[3], t)
    )
end

local function intensityNow()
    if not look then return 0 end
    local now = getTickCount()
    local fadeIn = math.min(1, (now - startTick) / 1400)
    local fadeOut = 1
    local remain = endTick - now
    if remain < 4500 then
        fadeOut = math.max(0, remain / 4500)
    end
    return (look.intensity or 0.85) * fadeIn * fadeOut
end

local function onRender()
    if not activeName or not look then
        return
    end
    local now = getTickCount()
    if now >= endTick then
        DrugFX.stop()
        return
    end
    if not ensureFx() then return end

    local t = now / 1000
    local level = intensityNow()
    dxUpdateScreenSource(screenSrc, true)
    dxSetShaderValue(shader, "gIntensity", level)
    dxSetShaderValue(shader, "gBreath", 0.45 + 0.55 * math.sin(t * 1.65))
    local waveMul = look.wave
    if waveMul == nil then waveMul = 1 end
    dxSetShaderValue(shader, "gWave", math.sin(t * 1.25) * 0.75 * waveMul, math.cos(t * 0.95) * 0.75 * waveMul)
    dxSetShaderValue(shader, "gChromaStrength", look.chroma or 0.16)
    dxSetShaderValue(shader, "gTint", look.tint[1], look.tint[2], look.tint[3])
    dxSetShaderValue(shader, "gBloomTint", look.bloom[1], look.bloom[2], look.bloom[3])
    dxDrawImage(0, 0, sx, sy, shader)

    applySky(t * 1.4)
end

local function setRender(on)
    if on and not renderOn then
        addEventHandler("onClientHUDRender", root, onRender, true, "high+10")
        renderOn = true
    elseif (not on) and renderOn then
        removeEventHandler("onClientHUDRender", root, onRender)
        renderOn = false
    end
end

function DrugFX.start(name, duration)
    name = tostring(name or "")
    look = LOOKS[name]
    if not look then return false end
    if not ensureFx() then return false end
    saveSky()
    activeName = name
    startTick = getTickCount()
    endTick = startTick + (tonumber(duration) or look.duration or 120000)
    local drunk = look.drunk
    if drunk == nil then
        drunk = math.min(140, 55 + math.floor((look.intensity or 0.8) * 70))
    end
    setCameraDrunkLevel(drunk)
    setRender(true)
    return true
end

function DrugFX.stop(name)
    if not activeName then return end
    if name and activeName ~= name then return end
    activeName = nil
    look = nil
    setRender(false)
    restoreSky()
    setCameraDrunkLevel(0)
    setBlurLevel(0)
end

function DrugFX.isActive()
    return activeName ~= nil
end

addEventHandler("onClientRestore", root, function()
    if activeName then
        destroyFx()
        ensureFx()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    DrugFX.stop()
    destroyFx()
end)

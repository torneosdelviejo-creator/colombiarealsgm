--[[ Tavor TAR-21: modelo 356 estable + disparo propio en interior/dimensión. ]]

local M4_MODEL = 356
local mode = "m4" -- "m4" | "tavor"
local tavorTxd, tavorDff
local m4Txd, m4Dff
local applying = false
local gtaM4Muted = false

local function anyTavorOut()
    for _, p in ipairs(getElementsByType("player")) do
        if isElement(p) then
            local v = getElementData(p, "arma:tavor")
            if v == true or v == "true" or v == 1 then
                return true
            end
        end
    end
    return false
end

local function notifyMeshChanged()
    setTimer(function()
        triggerEvent("PDRifle.forceRefresh", localPlayer)
    end, 80, 1)
    setTimer(function()
        triggerEvent("PDRifle.forceRefresh", localPlayer)
    end, 400, 1)
end

local function applyPair(txd, dff)
    if not txd or not dff then
        return false
    end
    engineRestoreModel(M4_MODEL)
    engineImportTXD(txd, M4_MODEL)
    local ok = engineReplaceModel(dff, M4_MODEL, false)
    engineImportTXD(txd, M4_MODEL)
    if engineSetModelLODDistance then
        pcall(engineSetModelLODDistance, M4_MODEL, 300)
    end
    return ok and true or false
end

local function ensureTavorFiles()
    if not tavorTxd or not isElement(tavorTxd) then
        tavorTxd = engineLoadTXD("models/tavor/ak47.txd", true)
    end
    if not tavorDff or not isElement(tavorDff) then
        tavorDff = engineLoadDFF("models/tavor/ak47.dff", M4_MODEL)
        if not tavorDff then
            tavorDff = engineLoadDFF("models/tavor/ak47.dff")
        end
    end
    return tavorTxd and tavorDff
end

local function ensureM4Files()
    if not m4Txd or not isElement(m4Txd) then
        m4Txd = engineLoadTXD("models/m4/356.txd", true)
    end
    if not m4Dff or not isElement(m4Dff) then
        m4Dff = engineLoadDFF("models/m4/356.dff", M4_MODEL)
        if not m4Dff then
            m4Dff = engineLoadDFF("models/m4/356.dff")
        end
    end
    return m4Txd and m4Dff
end

local function loadBloquesM4()
    if not ensureM4Files() then
        return false
    end
    return applyPair(m4Txd, m4Dff)
end

local function loadTavorMesh()
    if not ensureTavorFiles() then
        return false
    end
    return applyPair(tavorTxd, tavorDff)
end

local function refreshTavorModel(force)
    if applying then
        return
    end
    local need = anyTavorOut()
    local want = need and "tavor" or "m4"
    if not force and mode == want then
        return
    end
    applying = true
    local ok = false
    if want == "tavor" then
        ok = loadTavorMesh()
    else
        ok = loadBloquesM4()
    end
    applying = false
    if ok then
        mode = want
        notifyMeshChanged()
    end
end

local function muteGtaM4(mute)
    if mute == gtaM4Muted then
        return
    end
    gtaM4Muted = mute
    if setWorldSoundEnabled then
        pcall(setWorldSoundEnabled, 5, 27, not mute)
        pcall(setWorldSoundEnabled, 5, 26, not mute)
    end
end

local function playTavorShot(player)
    local x, y, z = getPedWeaponMuzzlePosition(player)
    if not x then
        x, y, z = getElementPosition(player)
    end
    local int = getElementInterior(player) or 0
    local dim = getElementDimension(player) or 0
    local snd = playSound3D("sounds/tar.wav", x, y, z, false)
    if not snd then
        snd = playSound3D("sounds/tavor.mp3", x, y, z, false)
    end
    if not snd then
        return
    end
    setElementInterior(snd, int)
    setElementDimension(snd, dim)
    setSoundMaxDistance(snd, 95)
    setSoundMinDistance(snd, 4)
    setSoundVolume(snd, 1.0)
    attachElements(snd, player)
    setElementInterior(snd, int)
    setElementDimension(snd, dim)
end

addEventHandler("onClientElementDataChange", root, function(key)
    if key == "arma:tavor" then
        refreshTavorModel(true)
        muteGtaM4(anyTavorOut())
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadBloquesM4()
    mode = "m4"
    refreshTavorModel(true)
    muteGtaM4(anyTavorOut())
    setTimer(function()
        refreshTavorModel(true)
    end, 1500, 1)
    setTimer(function()
        refreshTavorModel(true)
    end, 4000, 1)
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" and getElementData(source, "arma:tavor") then
        refreshTavorModel(true)
    elseif getElementType(source) == "object" and getElementModel(source) == M4_MODEL then
        if mode == "tavor" then
            ensureTavorFiles()
            if tavorTxd then
                engineImportTXD(tavorTxd, M4_MODEL)
            end
        elseif mode == "m4" then
            ensureM4Files()
            if m4Txd then
                engineImportTXD(m4Txd, M4_MODEL)
            end
        end
        notifyMeshChanged()
    end
end)

if addEventHandler then
    addEventHandler("onClientWorldSound", root, function(group)
        if group ~= 5 then
            return
        end
        if isElement(source) and getElementType(source) == "player" and getElementData(source, "arma:tavor") then
            cancelEvent()
        end
    end)
end

addEventHandler("onClientPlayerWeaponFire", root, function(weapon)
    if weapon ~= 31 then
        return
    end
    if not getElementData(source, "arma:tavor") then
        return
    end
    local shooterInt = getElementInterior(source) or 0
    local shooterDim = getElementDimension(source) or 0
    local myInt = getElementInterior(localPlayer) or 0
    local myDim = getElementDimension(localPlayer) or 0
    if shooterInt ~= myInt or shooterDim ~= myDim then
        return
    end
    playTavorShot(source)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    muteGtaM4(false)
    if mode == "tavor" then
        loadBloquesM4()
    end
end)

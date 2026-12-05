--[[ crp_casino — SFX (Lua + playSoundFrontEnd / archivos opcionales) ]]
CasinoSFX = {}

local lastPlay = {}
local COOLDOWN_MS = 45
local ruletaSound = nil
local winSound = nil

local function canPlay(key)
    local now = getTickCount()
    if (lastPlay[key] or 0) + COOLDOWN_MS > now then
        return false
    end
    lastPlay[key] = now
    return true
end

local FRONTEND = {
    click      = 4,
    back       = 2,
    spin       = 5,
    tick       = 12,
    win_small  = 13,
    win_big    = 46,
    lose       = 4,
    error      = 15,
    chip       = 6,
    card       = 14,
    mine_safe  = 11,
    mine_bomb  = 16,
    roulette   = 7,
    scratch    = 8,
    open       = 37,
    close      = 38,
}

function CasinoSFX.play(name)
    if not canPlay(name or "click") then
        return
    end
    local id = FRONTEND[name] or FRONTEND.click
    pcall(playSoundFrontEnd, id)
end

function CasinoSFX.stopRuletaSpin()
    if ruletaSound and isElement(ruletaSound) then
        stopSound(ruletaSound)
        ruletaSound = nil
    end
end

function CasinoSFX.playRuletaSpin()
    CasinoSFX.stopRuletaSpin()
    ruletaSound = playSound("assets/ruleta.mp3", false)
    if ruletaSound and isElement(ruletaSound) then
        setSoundVolume(ruletaSound, 0.9)
    end
end

function CasinoSFX.stopWin()
    if winSound and isElement(winSound) then
        stopSound(winSound)
        winSound = nil
    end
end

function CasinoSFX.playWin(amount)
    if not canPlay("win") then
        return
    end
    CasinoSFX.stopWin()
    winSound = playSound("assets/win.wav", false)
    if winSound and isElement(winSound) then
        setSoundVolume(winSound, 0.9)
    end
end

function CasinoSFX.playSequence(names, gapMs)
    gapMs = gapMs or 120
    for i, name in ipairs(names or {}) do
        setTimer(function()
            CasinoSFX.play(name)
        end, (i - 1) * gapMs, 1)
    end
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    CasinoSFX.stopRuletaSpin()
    CasinoSFX.stopWin()
end)

--[[ Sonidos de armas personalizados ]]

local BASE = "modules/sonidos_armas/"

local WEAPON_SOUNDS = {
    [24] = "deagle.wav",
    [23] = "silenced.wav",
    [22] = "colt.mp3",
    [29] = "mp5.wav",
    [25] = "shotgun.wav",
    [26] = "shotgun.wav",
    [27] = "combat.wav",
    [28] = "uzi.wav",
    [32] = "tec9.mp3",
    [34] = "sniper.wav",
    [38] = "sshell3.wav",
    [30] = "ak-47.wav",
    [31] = "m4.wav",
}

addEventHandler("onClientPlayerWeaponFire", localPlayer, function(weapon)
    local file = WEAPON_SOUNDS[weapon]
    if not file then return end
    local x, y, z = getElementPosition(source)
    playSound3D(BASE .. file, x, y, z, false)
end)

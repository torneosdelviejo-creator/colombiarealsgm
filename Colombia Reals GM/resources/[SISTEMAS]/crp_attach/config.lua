--[[ crp_attach — base pAttach 1.2.4 (Patrick2562 / gptrk0) ]]

UPDATE = false

OPTIONS = {
    toggleCollisions = true,
    dimensionChanges = true,
    interiorChanges = true,
    -- Despues de animaciones (high), apuntar (high), carry pose, etc.
    pedsProcessedPriority = "low-9999",
}

boneIDs = {
    [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true,
    [21] = true, [22] = true, [23] = true, [24] = true, [25] = true, [26] = true,
    [31] = true, [32] = true, [33] = true, [34] = true, [35] = true, [36] = true,
    [41] = true, [42] = true, [43] = true, [44] = true,
    [51] = true, [52] = true, [53] = true, [54] = true,
}

boneNames = {
    ["pelvis"] = 1,
    ["pelvis2"] = 2,
    ["spine"] = 3,
    ["neck"] = 4,
    ["head"] = 5,
    ["head2"] = 6,
    ["head3"] = 7,
    ["jaw"] = 8,
    ["right-upper-torso"] = 21,
    ["right-shoulder"] = 22,
    ["right-elbow"] = 23,
    ["right-wrist"] = 24,
    ["right-hand"] = 25,
    ["right-thumb"] = 26,
    ["left-upper-torso"] = 31,
    ["left-shoulder"] = 32,
    ["left-elbow"] = 33,
    ["left-wrist"] = 34,
    ["left-hand"] = 35,
    ["left-thumb"] = 36,
    ["left-hip"] = 41,
    ["left-knee"] = 42,
    ["left-tankle"] = 43,
    ["left-foot"] = 44,
    ["right-hip"] = 51,
    ["right-knee"] = 52,
    ["right-tankle"] = 53,
    ["right-foot"] = 54,
    ["backpack"] = 3,
    ["weapon"] = 24,
}

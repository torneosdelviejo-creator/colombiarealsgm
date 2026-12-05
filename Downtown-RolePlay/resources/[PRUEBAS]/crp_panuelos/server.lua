--[[ crp_pañuelos — sync de estado del pañuelo entre jugadores ]]

local PREFIX = "crp_panuelo:"

local function clamp255(v)
    local n = tonumber(v) or 255
    if n < 0 then return 0 end
    if n > 255 then return 255 end
    return math.floor(n + 0.5)
end

local function setState(player, enabled, bone, x, y, z, rx, ry, rz, r, g, b, skin)
    if not isElement(player) then return end
    setElementData(player, PREFIX .. "enabled", enabled and true or false)
    setElementData(player, PREFIX .. "bone", tonumber(bone) or 4)
    setElementData(player, PREFIX .. "x", tonumber(x) or -0.010)
    setElementData(player, PREFIX .. "y", tonumber(y) or 0.070)
    setElementData(player, PREFIX .. "z", tonumber(z) or 0.060)
    setElementData(player, PREFIX .. "rx", tonumber(rx) or 86.0)
    setElementData(player, PREFIX .. "ry", tonumber(ry) or -6.0)
    setElementData(player, PREFIX .. "rz", tonumber(rz) or 180.0)
    setElementData(player, PREFIX .. "colorR", clamp255(r))
    setElementData(player, PREFIX .. "colorG", clamp255(g))
    setElementData(player, PREFIX .. "colorB", clamp255(b))
    setElementData(player, PREFIX .. "skin", tostring(skin or "default"))
end

addEvent("crp_panuelo:updateState", true)
addEventHandler("crp_panuelo:updateState", resourceRoot, function(enabled, bone, x, y, z, rx, ry, rz, r, g, b, skin)
    local player = client
    if not isElement(player) then return end
    setState(player, enabled, bone, x, y, z, rx, ry, rz, r, g, b, skin)
end)

addEventHandler("onPlayerQuit", root, function()
    local keys = {
        "enabled", "bone", "x", "y", "z", "rx", "ry", "rz",
        "colorR", "colorG", "colorB", "skin",
    }
    for _, k in ipairs(keys) do
        if getElementData(source, PREFIX .. k) ~= nil then
            removeElementData(source, PREFIX .. k)
        end
    end
end)

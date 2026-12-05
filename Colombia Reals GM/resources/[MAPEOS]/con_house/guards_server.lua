local cfg = ConHouseGuardsCfg or {}
local guards = {}

local function destroyGuards()
    for i = 1, #guards do
        local ped = guards[i]
        if isElement(ped) then
            destroyElement(ped)
        end
    end
    guards = {}
end

local function spawnGuards()
    destroyGuards()

    local skin = tonumber(cfg.skin) or 71
    local name = tostring(cfg.name or "Guardia de Seguridad Guette")
    local interior = tonumber(cfg.interior) or 0
    local dimension = tonumber(cfg.dimension) or 0

    for _, row in ipairs(cfg.list or {}) do
        local ped = createPed(skin, row.x, row.y, row.z, tonumber(row.rz) or 0)
        if isElement(ped) then
            setElementInterior(ped, interior)
            setElementDimension(ped, dimension)
            setElementFrozen(ped, true)
            setElementData(ped, "npcname", name, true)
            setElementData(ped, "conHouse:guard", true, true)
            setElementData(ped, "conHouse:guardId", tostring(row.id or ""), true)
            setPedAnimation(ped, "COP_AMBIENT", "Coplook_loop", -1, true, false, false)
            guards[#guards + 1] = ped
        else
            outputDebugString("[con_house] No se pudo crear guardia: " .. tostring(row.id), 1)
        end
    end

    if #guards > 0 then
        outputDebugString("[con_house] Guardias spawneados: " .. #guards, 3)
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    spawnGuards()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    destroyGuards()
end)

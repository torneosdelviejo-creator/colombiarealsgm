--[[
    Un único addDebugHook("preFunction") limitado a las funciones registradas por los módulos.
    Permite reconocer acciones legítimas del servidor (teleports, curas, armas, dinero) hechas
    por cualquier resource sin modificar el GameMode.
]]

Guard = Guard or {}
Guard.hooksInstalled = false

local hookHandlers = {}

function Guard.addHook(functionName, fn)
    hookHandlers[functionName] = hookHandlers[functionName] or {}
    table.insert(hookHandlers[functionName], fn)
end

local function dispatcher(sourceResource, functionName, isAllowedByACL, luaFilename, luaLineNumber, ...)
    local list = hookHandlers[functionName]
    if not list then return end
    local origin = (sourceResource and getResourceName(sourceResource) or "?") .. ":"
        .. tostring(luaFilename) .. ":" .. tostring(luaLineNumber)
    for i = 1, #list do
        local ok, err = pcall(list[i], origin, ...)
        if not ok then outputDebugString("[rp_guard] hook " .. functionName .. ": " .. tostring(err), 1) end
    end
end

function Guard.installHooks()
    if Guard.hooksInstalled or not Guard.cfg.debug_hooks then return end
    local names = {}
    for name in pairs(hookHandlers) do names[#names + 1] = name end
    if #names == 0 then return end
    if addDebugHook("preFunction", dispatcher, names) then
        Guard.hooksInstalled = true
    else
        outputDebugString("[rp_guard] addDebugHook no disponible: revisa el ACL. Sin hooks habrá más falsos positivos; usa los exports.", 2)
    end
end

function Guard.removeHooks()
    if not Guard.hooksInstalled then return end
    removeDebugHook("preFunction", dispatcher)
    Guard.hooksInstalled = false
end

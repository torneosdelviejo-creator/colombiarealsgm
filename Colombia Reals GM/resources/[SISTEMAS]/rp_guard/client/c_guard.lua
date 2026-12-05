--[[
    rp_guard - telemetría de cliente.
    No toma decisiones: informa al servidor, que pondera y registra.

    - Binds: teclas típicas de menús de cheats (fuera del chat, consola y campos de texto).
    - Integridad: un debug hook vigila funciones sensibles llamadas desde código que no es un
      archivo de ningún resource (loadstring / ejecutores) y el registro de debug hooks ajenos
      (MTA siempre traza addDebugHook si se pide explícitamente y no permite saltarlo).
    - Heartbeat: confirma que el hook y el handler de teclas siguen activos.
]]

local OWN_FILE = "c_guard.lua"
local CANARY = "getVersion"
local thisResourceName = getResourceName(getThisResource())

local cfg
local manifest
local seq = 0
local hookInstalled = false
local hookAlive = false
local keyHandlerOk = false
local keyThrottle = {}
local reported = {}
local queue = {}

local function enqueue(kind, data)
    local key = kind .. "|" .. tostring(data.res) .. "|" .. tostring(data.file) .. "|" .. tostring(data.fn) .. "|" .. tostring(data.key)
    if reported[key] then return end
    reported[key] = true
    if #queue < 10 then queue[#queue + 1] = { kind, data } end
end

local function flushQueue()
    local item = table.remove(queue, 1)
    if item and cfg then
        triggerServerEvent("rpg:ev", resourceRoot, cfg.token, item[1], item[2])
    end
end

local function onKey(key, pressed)
    if not pressed or not cfg or not cfg.menuKeys[key] then return end
    if isChatBoxInputActive() or isConsoleActive() or guiGetInputEnabled() then return end
    local now = getTickCount()
    if keyThrottle[key] and now - keyThrottle[key] < 10000 then return end
    keyThrottle[key] = now
    if #queue < 10 then queue[#queue + 1] = { "menu_key", { key = key } } end
end

local function isScriptFile(file)
    return file:match("%.luac?$") ~= nil
end

local function integrityHook(sourceResource, functionName, isAllowedByACL, luaFilename, luaLineNumber)
    if functionName == CANARY then
        hookAlive = true
        return
    end
    if not cfg then return end

    local resName = sourceResource and getResourceName(sourceResource) or "?"
    local file = tostring(luaFilename or "")
    if resName == thisResourceName and file == OWN_FILE then return end
    local info = { fn = functionName, res = resName, file = file:sub(1, 64), line = luaLineNumber }

    if functionName == "addDebugHook" or functionName == "removeDebugHook" then
        if not cfg.debughookWhitelist[resName] then enqueue("debughook", info) end
        return
    end
    if functionName == "loadstring" or functionName == "load" then
        if not cfg.loadstringWhitelist[resName] then enqueue("loadstring", info) end
        return
    end
    if file == "" then return end

    if not isScriptFile(file) then
        if not cfg.loadstringWhitelist[resName] then enqueue("string_code", info) end
        return
    end
    if cfg.checkOrigin and manifest then
        local files = manifest[resName]
        if files and not files[file] then enqueue("unknown_origin", info) end
    end
end

local function keyHandlerAttached()
    local handlers = getEventHandlers("onClientKey", root)
    if type(handlers) ~= "table" then return false end
    for _, fn in ipairs(handlers) do
        if fn == onKey then return true end
    end
    return false
end

local function heartbeat()
    hookAlive = false
    getVersion()
    seq = seq + 1
    triggerServerEvent("rpg:hb", resourceRoot, cfg.token, seq, {
        hook = hookInstalled and hookAlive,
        handler = keyHandlerOk and keyHandlerAttached(),
    })
end

local function start()
    local names = { CANARY }
    for _, name in ipairs(cfg.watched) do names[#names + 1] = name end
    hookInstalled = addDebugHook("preFunction", integrityHook, names) == true
    keyHandlerOk = addEventHandler("onClientKey", root, onKey) == true
    setTimer(flushQueue, 1000, 0)
    setTimer(heartbeat, cfg.heartbeat, 0)
    heartbeat()
end

addEvent("rpg:cfg", true)
addEventHandler("rpg:cfg", resourceRoot, function(config)
    if cfg or type(config) ~= "table" then return end
    cfg = config
    start()
end, false)

addEvent("rpg:mf", true)
addEventHandler("rpg:mf", resourceRoot, function(data)
    if type(data) == "table" then manifest = data end
end, false)

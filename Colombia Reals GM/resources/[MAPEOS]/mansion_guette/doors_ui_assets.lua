GuetteDoorUi = {}

local cfg = GuetteDoorUiCfg or {}
local API_URL = tostring(cfg.apiBase or "http://127.0.0.1:3000") .. tostring(cfg.renderPath or "/api/render")
local CACHE_DIR = tostring(cfg.cacheDir or "assets/ui/cache/")
local ACCENT = tostring(cfg.accent or "#c41e24")
local ACCENT_DARK = tostring(cfg.accentDark or "#8b1218")

local TEX = {}
local ready = false
local loading = false
local pendingCallbacks = {}
local ASSET_VERSION = 2

local function payloadPanelFrame()
    return {
        width = cfg.panelW or 480,
        height = cfg.panelH or 400,
        background = {
            gradient = {
                type = "linear",
                angle = 180,
                stops = {
                    { offset = 0, color = "#161922" },
                    { offset = 0.45, color = "#11141c" },
                    { offset = 1, color = "#0b0d12" },
                },
            },
        },
        border = { enabled = true, size = 1, color = "#3f4654", opacity = 0.95 },
        radius = {
            enabled = true,
            topLeft = 18,
            topRight = 18,
            bottomLeft = 18,
            bottomRight = 18,
        },
        overlay = {
            gradient = {
                type = "linear",
                angle = 180,
                stops = {
                    { offset = 0, color = "#ffffff", opacity = 0.04 },
                    { offset = 0.25, color = "#ffffff", opacity = 0 },
                },
            },
        },
    }
end

local function payloadHeader()
    return {
        width = cfg.panelW or 480,
        height = cfg.headerH or 76,
        background = {
            gradient = {
                type = "linear",
                angle = 95,
                stops = {
                    { offset = 0, color = ACCENT },
                    { offset = 0.55, color = "#a3161c" },
                    { offset = 1, color = ACCENT_DARK },
                },
            },
        },
        radius = {
            enabled = true,
            topLeft = 17,
            topRight = 17,
            bottomLeft = 0,
            bottomRight = 0,
        },
        overlay = {
            gradient = {
                type = "linear",
                angle = 180,
                stops = {
                    { offset = 0, color = "#ffffff", opacity = 0.18 },
                    { offset = 0.45, color = "#ffffff", opacity = 0 },
                },
            },
        },
        button = {
            text = "MANSION GUETTE",
            fontSize = 21,
            fontWeight = 700,
            color = "#ffffff",
            letterSpacing = 3,
            icon = { name = "lucide:lock-keyhole", color = "#ffffff", size = 24, position = "left" },
            padding = { x = 28, y = 0 },
            textShadow = { color = "#000000", blur = 8, offsetY = 2, opacity = 0.35 },
        },
    }
end

local function payloadInput(focused)
    local innerW = GuetteDoorUiCfg.getInnerW and GuetteDoorUiCfg.getInnerW() or 424
    return {
        width = innerW,
        height = cfg.inputH or 56,
        background = {
            gradient = {
                type = "linear",
                angle = 180,
                stops = {
                    { offset = 0, color = "#0d1017" },
                    { offset = 1, color = "#07090e" },
                },
            },
        },
        border = {
            enabled = true,
            size = focused and 2 or 1,
            color = focused and ACCENT or "#4b5563",
            opacity = focused and 0.95 or 0.75,
        },
        radius = {
            enabled = true,
            topLeft = 12,
            topRight = 12,
            bottomLeft = 12,
            bottomRight = 12,
        },
        overlay = {
            gradient = {
                type = "linear",
                angle = 180,
                stops = {
                    { offset = 0, color = "#ffffff", opacity = 0.05 },
                    { offset = 0.12, color = "#ffffff", opacity = 0 },
                },
            },
        },
    }
end

local function payloadBtnUnlock(hot)
    local btnW = GuetteDoorUiCfg.getBtnW and GuetteDoorUiCfg.getBtnW() or 206
    return {
        width = btnW,
        height = cfg.btnH or 44,
        background = {
            gradient = {
                type = "linear",
                angle = 90,
                stops = {
                    { offset = 0, color = hot and "#ef5350" or "#d62828" },
                    { offset = 1, color = hot and "#c62828" or "#9b1c1c" },
                },
            },
        },
        border = { enabled = true, size = 1, color = "#ffffff", opacity = hot and 0.28 or 0.18 },
        radius = {
            enabled = true,
            topLeft = 11,
            topRight = 11,
            bottomLeft = 11,
            bottomRight = 11,
        },
        button = {
            text = "Desbloquear",
            fontSize = 15,
            fontWeight = 700,
            color = "#ffffff",
            icon = { name = "lucide:unlock", color = "#ffffff", size = 17, position = "left" },
            padding = { x = 14, y = 0 },
        },
    }
end

local function payloadBtnCancel(hot)
    local btnW = GuetteDoorUiCfg.getBtnW and GuetteDoorUiCfg.getBtnW() or 206
    return {
        width = btnW,
        height = cfg.btnH or 44,
        background = {
            color = hot and "#252b38" or "#1a1f2a",
            opacity = 0.96,
        },
        border = { enabled = true, size = 1, color = hot and "#94a3b8" or "#64748b", opacity = hot and 0.85 or 0.55 },
        radius = {
            enabled = true,
            topLeft = 11,
            topRight = 11,
            bottomLeft = 11,
            bottomRight = 11,
        },
        button = {
            text = "Cancelar",
            fontSize = 15,
            fontWeight = 600,
            color = hot and "#f1f5f9" or "#cbd5e1",
            icon = { name = "lucide:x", color = hot and "#f1f5f9" or "#94a3b8", size = 17, position = "left" },
            padding = { x = 14, y = 0 },
        },
    }
end

local ASSETS = {
    panel = { file = "panel_frame.png", build = payloadPanelFrame },
    header = { file = "header_bar.png", build = payloadHeader },
    input = { file = "input_bg.png", build = function() return payloadInput(false) end },
    inputFocus = { file = "input_focus.png", build = function() return payloadInput(true) end },
    btnUnlock = { file = "btn_unlock.png", build = function() return payloadBtnUnlock(false) end },
    btnUnlockHot = { file = "btn_unlock_hot.png", build = function() return payloadBtnUnlock(true) end },
    btnCancel = { file = "btn_cancel.png", build = function() return payloadBtnCancel(false) end },
    btnCancelHot = { file = "btn_cancel_hot.png", build = function() return payloadBtnCancel(true) end },
}

local function cachePath(filename)
    return CACHE_DIR .. filename
end

local function writeCache(path, data)
    if fileExists(path) then
        fileDelete(path)
    end
    local f = fileCreate(path)
    if not f then
        return false
    end
    fileWrite(f, data)
    fileClose(f)
    return true
end

local function loadTextureFromFile(key, filename)
    local path = cachePath(filename)
    if not fileExists(path) then
        return false
    end
    if isElement(TEX[key]) then
        destroyElement(TEX[key])
    end
    TEX[key] = dxCreateTexture(path, "argb", true, "clamp")
    return isElement(TEX[key])
end

local function fetchAsset(key, spec, onDone)
    local payload = spec.build()
    payload.format = "png"
    payload.response = "stream"

    fetchRemote(API_URL, {
        method = "POST",
        postData = toJSON(payload),
        headers = { ["Content-Type"] = "application/json" },
        connectionAttempts = 2,
        connectTimeout = 8000,
    }, function(data, errno)
        if errno ~= 0 or type(data) ~= "string" or #data < 64 then
            outputDebugString("[mansion_guette/ui] Render falló (" .. key .. ") errno=" .. tostring(errno), 2)
            onDone(false)
            return
        end

        local path = cachePath(spec.file)
        if not writeCache(path, data) then
            outputDebugString("[mansion_guette/ui] No se pudo escribir cache: " .. path, 2)
            onDone(false)
            return
        end

        onDone(loadTextureFromFile(key, spec.file))
    end)
end

local function finishLoad(anyOk)
    ready = anyOk == true
    loading = false
    for _, cb in ipairs(pendingCallbacks) do
        if cb then
            cb(ready)
        end
    end
    pendingCallbacks = {}
end

function GuetteDoorUi.isReady()
    return ready
end

function GuetteDoorUi.getTexture(key)
    return TEX[key]
end

function GuetteDoorUi.ensureLoaded(cb)
    if ready then
        if cb then
            cb(true)
        end
        return
    end

    if cb then
        pendingCallbacks[#pendingCallbacks + 1] = cb
    end
    if loading then
        return
    end
    loading = true

    local keys = {}
    for key in pairs(ASSETS) do
        keys[#keys + 1] = key
    end

    local pending = #keys
    local anyOk = false

    local function step(ok)
        if ok then
            anyOk = true
        end
        pending = pending - 1
        if pending <= 0 then
            finishLoad(anyOk)
        end
    end

    for _, key in ipairs(keys) do
        local spec = ASSETS[key]
        if loadTextureFromFile(key, spec.file) then
            anyOk = true
            step(true)
        else
            fetchAsset(key, spec, step)
        end
    end
end

function GuetteDoorUi.destroy()
    for key, tex in pairs(TEX) do
        if isElement(tex) then
            destroyElement(tex)
        end
        TEX[key] = nil
    end
    ready = false
    loading = false
    pendingCallbacks = {}
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    local versionFile = CACHE_DIR .. "asset_version.txt"
    local cachedVersion = nil
    if fileExists(versionFile) then
        local f = fileOpen(versionFile)
        if f then
            cachedVersion = tonumber(fileRead(f, fileGetSize(f)))
            fileClose(f)
        end
    end
    if cachedVersion ~= ASSET_VERSION then
        ready = false
        for key, tex in pairs(TEX) do
            if isElement(tex) then
                destroyElement(tex)
            end
            TEX[key] = nil
        end
    end

    GuetteDoorUi.ensureLoaded(function(ok)
        if ok then
            if fileExists(versionFile) then
                fileDelete(versionFile)
            end
            local f = fileCreate(versionFile)
            if f then
                fileWrite(f, tostring(ASSET_VERSION))
                fileClose(f)
            end
            outputDebugString("[mansion_guette/ui] Texturas PNG listas", 3)
        else
            outputDebugString("[mansion_guette/ui] API no disponible — panel usará fallback DX", 2)
        end
    end)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    GuetteDoorUi.destroy()
end)

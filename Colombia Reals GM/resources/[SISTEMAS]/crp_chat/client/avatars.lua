--[[ crp_chat — avatares bajo demanda + circular bake (IPB-friendly) ]]

ChatAvatars = ChatAvatars or {}

local CFG = ChatConfig
local A = (CFG and CFG.avatars) or {}

local LRU_MAX = tonumber(A.lru) or 16
local FAIL_RETRY_MS = 45000
local BAKE_SIZE = 64

-- userID -> { tex, path, last }
local cache = {}
local lruList = {}
local pending = {}
local failedAt = {}
local enabled = A.enabled ~= false

local circleShader = nil
local nameIndex = {}
local nameList = {} -- ordenado por longitud desc (match más largo primero)
local nameIndexTick = 0
local nameIndexDirty = true
local NAME_INDEX_MS = 20000

local function avatarPath(userID, urlHash)
    return "@panelayuda_avatar_" .. tostring(userID) .. "_" .. tostring(urlHash) .. ".png"
end

local function ensureCircleShader()
    if isElement(circleShader) then
        return circleShader
    end
    if fileExists("shaders/avatar_circle.fx") then
        circleShader = dxCreateShader("shaders/avatar_circle.fx")
    end
    return isElement(circleShader) and circleShader or nil
end

--- Convierte textura cuadrada → circular (1 sola vez, luego dxDrawImage barato)
local function bakeCircular(srcTex)
    if not isElement(srcTex) then
        return nil
    end
    local sh = ensureCircleShader()
    local rt = dxCreateRenderTarget(BAKE_SIZE, BAKE_SIZE, true)
    if not isElement(rt) then
        return srcTex
    end
    dxSetRenderTarget(rt, true)
    if sh then
        dxSetShaderValue(sh, "sPicTexture", srcTex)
        dxDrawImage(0, 0, BAKE_SIZE, BAKE_SIZE, sh, 0, 0, 0, tocolor(255, 255, 255, 255), false)
    else
        dxDrawImage(0, 0, BAKE_SIZE, BAKE_SIZE, srcTex, 0, 0, 0, tocolor(255, 255, 255, 255), false)
    end
    dxSetRenderTarget()
    if isElement(srcTex) then
        destroyElement(srcTex)
    end
    return rt
end

local function touchLRU(userID)
    for i = #lruList, 1, -1 do
        if lruList[i] == userID then
            table.remove(lruList, i)
            break
        end
    end
    lruList[#lruList + 1] = userID
end

local function evictLRU()
    while #lruList > LRU_MAX do
        local old = table.remove(lruList, 1)
        local e = cache[old]
        if e then
            if isElement(e.tex) then
                destroyElement(e.tex)
            end
            cache[old] = nil
        end
    end
end

local function destroyAll()
    for uid, e in pairs(cache) do
        if e and isElement(e.tex) then
            destroyElement(e.tex)
        end
        cache[uid] = nil
    end
    lruList = {}
    pending = {}
    if isElement(circleShader) then
        destroyElement(circleShader)
        circleShader = nil
    end
end

local function storeTexture(userID, path, tex)
    userID = tonumber(userID)
    if not userID or not isElement(tex) then
        return false
    end
    local circular = bakeCircular(tex)
    if not isElement(circular) then
        return false
    end
    local prev = cache[userID]
    if prev and isElement(prev.tex) and prev.tex ~= circular then
        destroyElement(prev.tex)
    end
    cache[userID] = { tex = circular, path = path, last = getTickCount() }
    touchLRU(userID)
    evictLRU()
    pending[userID] = nil
    failedAt[userID] = nil
    if ChatUI and ChatUI.markDirty then
        ChatUI.markDirty()
    end
    return true
end

local function tryLoadDisk(userID, urlHash)
    userID = tonumber(userID)
    if not userID or not urlHash or urlHash == "" then
        return false
    end
    local path = avatarPath(userID, urlHash)
    if not fileExists(path) then
        return false
    end
    local tex = dxCreateTexture(path, "argb", false, "clamp")
    if not isElement(tex) then
        return false
    end
    return storeTexture(userID, path, tex)
end

local function saveRaw(userID, urlHash, raw)
    userID = tonumber(userID)
    if not userID or not urlHash or not raw or #raw == 0 then
        return nil
    end
    local path = avatarPath(userID, urlHash)
    if fileExists(path) then
        fileDelete(path)
    end
    local f = fileCreate(path)
    if not f then
        return nil
    end
    fileWrite(f, raw)
    fileClose(f)
    return path
end

function ChatAvatars.getTexture(userID)
    if not enabled then
        return nil
    end
    userID = tonumber(userID)
    if not userID then
        return nil
    end
    local e = cache[userID]
    if e and isElement(e.tex) then
        -- Sin touchLRU aquí (era caro por frame)
        return e.tex
    end
    return nil
end

function ChatAvatars.request(userID)
    if not enabled then
        return
    end
    userID = tonumber(userID)
    if not userID then
        return
    end
    if cache[userID] and isElement(cache[userID].tex) then
        return
    end
    if pending[userID] then
        return
    end
    local fail = failedAt[userID]
    if fail and (getTickCount() - fail) < FAIL_RETRY_MS then
        return
    end
    pending[userID] = true
    triggerServerEvent("help:pedirAvatarChat", localPlayer, userID)
    setTimer(function()
        if pending[userID] and not (cache[userID] and isElement(cache[userID].tex)) then
            pending[userID] = nil
            failedAt[userID] = getTickCount()
        end
    end, 12000, 1)
end

local function rebuildNameIndex()
    nameIndex = {}
    nameList = {}
    for _, p in ipairs(getElementsByType("player", root, true)) do
        local uid = tonumber(getElementData(p, "data.userid"))
        if uid then
            local rawName = getPlayerName(p) or ""
            local spaced = rawName:gsub("_", " ")
            if #spaced >= 3 then
                nameIndex[spaced] = uid
            end
            if rawName ~= spaced and #rawName >= 3 then
                nameIndex[rawName] = uid
            end
        end
    end
    for name, uid in pairs(nameIndex) do
        nameList[#nameList + 1] = { name = name, uid = uid, len = #name }
    end
    table.sort(nameList, function(a, b)
        return a.len > b.len
    end)
    nameIndexTick = getTickCount()
    nameIndexDirty = false
end

local function markNameIndexDirty()
    nameIndexDirty = true
end

function ChatAvatars.resolveUserID(text)
    if not enabled then
        return nil
    end
    text = tostring(text or ""):gsub("#%x%x%x%x%x%x", "")
    if text == "" then
        return nil
    end
    if nameIndexDirty or (getTickCount() - nameIndexTick > NAME_INDEX_MS) then
        rebuildNameIndex()
    end

    -- Primera coincidencia = nombre más largo (mismo resultado visual que antes).
    for i = 1, #nameList do
        local e = nameList[i]
        if text:find(e.name, 1, true) then
            return e.uid
        end
    end
    return nil
end

addEventHandler("onClientPlayerJoin", root, markNameIndexDirty)
addEventHandler("onClientPlayerQuit", root, markNameIndexDirty)
addEventHandler("onClientPlayerChangeNick", root, markNameIndexDirty)
addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName == "data.userid" and isElement(source) and getElementType(source) == "player" then
        markNameIndexDirty()
    end
end)

function ChatAvatars.destroy()
    destroyAll()
end

function ChatAvatars.setEnabled(state)
    enabled = state == true
    if not enabled then
        destroyAll()
    end
end

addEvent("help:avatarChat", true)
addEventHandler("help:avatarChat", root, function(payload)
    if type(payload) ~= "table" then
        return
    end
    local userID = tonumber(payload.userID)
    local urlHash = tostring(payload.urlHash or "")
    local raw = payload.avatarRaw
    if not userID then
        return
    end

    pending[userID] = nil

    if (not raw or #raw == 0) and urlHash ~= "" then
        if tryLoadDisk(userID, urlHash) then
            return
        end
        failedAt[userID] = getTickCount()
        return
    end

    if raw and #raw > 0 then
        local path = saveRaw(userID, urlHash ~= "" and urlHash or "x", raw)
        if path then
            local tex = dxCreateTexture(path, "argb", false, "clamp")
            if isElement(tex) then
                storeTexture(userID, path, tex)
                return
            end
        end
        local tmp = "@crpchat_av_tmp_" .. tostring(userID) .. ".png"
        if fileExists(tmp) then
            fileDelete(tmp)
        end
        local f = fileCreate(tmp)
        if f then
            fileWrite(f, raw)
            fileClose(f)
            local tex = dxCreateTexture(tmp, "argb", false, "clamp")
            fileDelete(tmp)
            if isElement(tex) then
                storeTexture(userID, nil, tex)
                return
            end
        end
    end

    failedAt[userID] = getTickCount()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    destroyAll()
end)

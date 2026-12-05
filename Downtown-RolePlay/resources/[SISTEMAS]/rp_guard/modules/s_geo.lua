--[[
    País de origen por IP (solo IPv4) a partir de una base de datos CSV local.

    Formatos aceptados (se detectan solos):
      - DB-IP "IP to Country Lite" (CC BY 4.0):  1.0.0.0,1.0.0.255,AU
      - IP2Location LITE DB1:                    "16777216","16777471","US","United States of America"
    Sube el CSV descomprimido a rp_guard/data/geoip.csv (geo_db_file) y ejecuta /acgeorecargar.

    geo_mode:
      off   solo registra el país en el log de conexiones
      block rechaza los países de GuardTables.geo_block_countries
      allow solo admite los países de GuardTables.geo_allow_countries
    Las IPs sin país conocido (red local, rangos sin asignar) siempre se admiten. Los seriales
    de geo_excepciones.json se admiten aunque su país esté filtrado.
]]

local EXCEPTIONS_FILE = "data/geo_excepciones.json"
local CHUNK_BYTES = 262144

local db = { starts = {}, ends = {}, codes = {}, count = 0 }
local loading
local exceptions = {}
local blockSet, allowSet = {}, {}

function Guard.ipToNumber(ip)
    local a, b, c, d = tostring(ip):match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
    a, b, c, d = tonumber(a), tonumber(b), tonumber(c), tonumber(d)
    if not a or a > 255 or b > 255 or c > 255 or d > 255 then return nil end
    return ((a * 256 + b) * 256 + c) * 256 + d
end

local function parseAddress(field)
    if field:find(":", 1, true) then return nil end
    return tonumber(field) or Guard.ipToNumber(field)
end

---------------------------------------------------------------------------------------------
-- Carga incremental (no bloquea el servidor con archivos grandes)
---------------------------------------------------------------------------------------------

function Guard.loadGeoDatabase()
    local path = Guard.cfg.geo_db_file
    if loading and isTimer(loading.timer) then killTimer(loading.timer) end
    loading = nil
    if not fileExists(path) then
        outputServerLog(("[rp_guard] geo: no existe %s; el país no se comprobará"):format(path))
        return false
    end
    local f = fileOpen(path, true)
    if not f then return false end

    local state = { starts = {}, ends = {}, codes = {}, count = 0, rest = "", started = getTickCount(), unsorted = 0 }
    loading = state

    local function addRange(s, e, cc)
        local n = state.count
        if n > 0 then
            if s < state.starts[n] then
                state.unsorted = state.unsorted + 1
                return
            end
            if state.codes[n] == cc and s <= state.ends[n] + 1 then
                if e > state.ends[n] then state.ends[n] = e end
                return
            end
        end
        n = n + 1
        state.starts[n], state.ends[n], state.codes[n], state.count = s, e, cc, n
    end

    local function parse(text)
        for line in text:gmatch("[^\r\n]+") do
            local a, b, cc = line:match('^"?([^,"]+)"?,"?([^,"]+)"?,"?(%a%a)"?')
            if a then
                local s, e = parseAddress(a), parseAddress(b)
                if s and e and e >= s then addRange(s, e, cc:upper()) end
            end
        end
    end

    state.timer = setTimer(function()
        local chunk = fileRead(f, CHUNK_BYTES) or ""
        local eof = chunk == "" or fileIsEOF(f)
        local data = state.rest .. chunk
        if eof then
            parse(data)
            fileClose(f)
            killTimer(state.timer)
            db = { starts = state.starts, ends = state.ends, codes = state.codes, count = state.count }
            loading = nil
            outputServerLog(("[rp_guard] geo: %d rangos IPv4 cargados en %.1f s%s"):format(state.count,
                (getTickCount() - state.started) / 1000,
                state.unsorted > 0 and (" (" .. state.unsorted .. " líneas desordenadas ignoradas)") or ""))
            return
        end
        local cut = data:find("\n[^\n]*$")
        if cut then
            parse(data:sub(1, cut))
            state.rest = data:sub(cut + 1)
        else
            state.rest = data
        end
    end, 50, 0)
    return true
end

function Guard.geoLookup(ip)
    local num = Guard.ipToNumber(ip)
    if not num or db.count == 0 then return nil end
    local starts = db.starts
    local lo, hi = 1, db.count
    while lo <= hi do
        local mid = math.floor((lo + hi) / 2)
        if starts[mid] <= num then lo = mid + 1 else hi = mid - 1 end
    end
    if hi >= 1 and num <= db.ends[hi] then return db.codes[hi] end
    return nil
end

function Guard.geoStatus()
    return {
        mode = Guard.cfg.geo_mode, ranges = db.count, loading = loading ~= nil,
        exceptions = (function() local n = 0 for _ in pairs(exceptions) do n = n + 1 end return n end)(),
    }
end

---------------------------------------------------------------------------------------------
-- Decisión y excepciones
---------------------------------------------------------------------------------------------

-- Devuelve: rechazar (bool), código de país o nil.
function Guard.geoCheck(ip, serial)
    local cc = Guard.geoLookup(ip)
    local mode = Guard.cfg.geo_mode
    if not cc or mode == "off" or exceptions[tostring(serial):upper()] then return false, cc end
    if mode == "block" then return blockSet[cc] == true, cc end
    if mode == "allow" then return not allowSet[cc], cc end
    return false, cc
end

local function saveExceptions()
    local f = fileCreate(EXCEPTIONS_FILE)
    if not f then return end
    fileWrite(f, toJSON(exceptions, false))
    fileClose(f)
end

local function loadExceptions()
    if not fileExists(EXCEPTIONS_FILE) then return end
    local f = fileOpen(EXCEPTIONS_FILE, true)
    if not f then return end
    local parsed = fromJSON(fileRead(f, fileGetSize(f)) or "")
    fileClose(f)
    if type(parsed) == "table" then exceptions = parsed end
end

-- Alterna la excepción de un serial. Devuelve el nuevo estado o nil si el serial no es válido.
function Guard.toggleGeoException(serial)
    serial = tostring(serial or ""):upper()
    if not serial:match("^[A-F0-9]+$") or #serial ~= 32 then return nil end
    exceptions[serial] = (not exceptions[serial]) or nil
    saveExceptions()
    return exceptions[serial] == true
end

local function buildSets()
    blockSet, allowSet = {}, {}
    for _, cc in ipairs(GuardTables.geo_block_countries) do blockSet[cc:upper()] = true end
    for _, cc in ipairs(GuardTables.geo_allow_countries) do allowSet[cc:upper()] = true end
end

Guard.registerModule({
    name = "geo", enabledKey = "conn_enabled",
    init = function()
        buildSets()
        loadExceptions()
        Guard.loadGeoDatabase()
    end,
})

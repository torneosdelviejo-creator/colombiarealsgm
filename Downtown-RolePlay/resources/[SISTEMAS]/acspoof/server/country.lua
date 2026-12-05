local COUNTRY_BLOCK = returnClaireSetting("countryBlock")
local VPN_BLOCK = returnClaireSetting("vpnBlock") and type(claireProxycheckKey) == "string" and claireProxycheckKey ~= ""

if COUNTRY_BLOCK or VPN_BLOCK then
    local cacheTTL = 6 * 3600
    local RETRY_DELAY = 5000
    local MAX_RETRIES = 3
    local VPN_REASON = "Desactiva tu VPN o proxy para entrar"
    local checkedIPs = {}
    local blockedPrefixes = {}
    local exemptIPs = {}
    local pending = {}
    local MIN_TRUSTED_HOURS = 10
    local PERMITTED_FILE = "permitted_ips.txt"
    local permittedIPs = {}

    -- IPs que ya pasaron el filtro: no se vuelven a consultar a la API.
    local function loadPermitted()
        if not fileExists(PERMITTED_FILE) then return end
        local f = fileOpen(PERMITTED_FILE, true)
        if not f then return end
        local data = fileRead(f, fileGetSize(f)) or ""
        fileClose(f)
        for ip in data:gmatch("[^\r\n]+") do
            permittedIPs[ip] = true
        end
    end

    local function markPermitted(ip)
        if permittedIPs[ip] then return end
        permittedIPs[ip] = true
        local f = fileExists(PERMITTED_FILE) and fileOpen(PERMITTED_FILE) or fileCreate(PERMITTED_FILE)
        if not f then return end
        fileSetPos(f, fileGetSize(f))
        fileWrite(f, ip .. "\n")
        fileClose(f)
    end

    local function hasTrustedAccount(ip)
        local row
        pcall(function()
            row = exports.sql:query_assoc_single(
                "SELECT c.characterID FROM wcf1_user u INNER JOIN characters c ON c.userID = u.userID WHERE (u.lastIP = '%s' OR u.regIP = '%s') AND c.horas > " .. MIN_TRUSTED_HOURS .. " LIMIT 1",
                ip, ip
            )
        end)
        return row and true or false
    end

    loadPermitted()

    -- Países habituales del servidor. El resto (Asia y países raros) se banea.
    local ALLOWED = {
        CO = true, VE = true, EC = true, PE = true, BO = true, CL = true, AR = true,
        UY = true, PY = true, BR = true, MX = true, GT = true, HN = true, SV = true,
        NI = true, CR = true, PA = true, CU = true, DO = true, PR = true, HT = true,
        JM = true, TT = true, GY = true, SR = true, BZ = true,
        ES = true, PT = true, US = true, CA = true,
    }

    local function isLocalIP(ip)
        return ip == "127.0.0.1"
            or ip:find("^10%.")
            or ip:find("^192%.168%.")
            or ip:find("^172%.1[6-9]%.")
            or ip:find("^172%.2[0-9]%.")
            or ip:find("^172%.3[0-1]%.")
    end

    local function prefixOf(ip)
        return ip:match("^(%d+%.%d+%.%d+)%.")
    end

    -- Base de países local opcional (DB-IP Country Lite o IP2Location LITE DB1, IPv4) en
    -- data/geoip.csv. Permite decidir el país en onPlayerConnect, sin esperar a la API.
    local GEO_FILE = "data/geoip.csv"
    local GEO_CHUNK_BYTES = 262144
    local geo = { starts = {}, ends = {}, codes = {}, count = 0 }

    local function ipToNumber(ip)
        local a, b, c, d = tostring(ip):match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
        a, b, c, d = tonumber(a), tonumber(b), tonumber(c), tonumber(d)
        if not a or a > 255 or b > 255 or c > 255 or d > 255 then return nil end
        return ((a * 256 + b) * 256 + c) * 256 + d
    end

    local function loadGeoDatabase()
        if not fileExists(GEO_FILE) then return end
        local f = fileOpen(GEO_FILE, true)
        if not f then return end

        local state = { starts = {}, ends = {}, codes = {}, count = 0, rest = "", started = getTickCount() }

        local function addRange(s, e, cc)
            local n = state.count
            if n > 0 then
                if s < state.starts[n] then return end
                if state.codes[n] == cc and s <= state.ends[n] + 1 then
                    if e > state.ends[n] then state.ends[n] = e end
                    return
                end
            end
            n = n + 1
            state.starts[n], state.ends[n], state.codes[n], state.count = s, e, cc, n
        end

        local function parseAddress(field)
            if field:find(":", 1, true) then return nil end
            return tonumber(field) or ipToNumber(field)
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

        local timer
        timer = setTimer(function()
            local chunk = fileRead(f, GEO_CHUNK_BYTES) or ""
            local eof = chunk == "" or fileIsEOF(f)
            local data = state.rest .. chunk
            if eof then
                parse(data)
                fileClose(f)
                killTimer(timer)
                geo = { starts = state.starts, ends = state.ends, codes = state.codes, count = state.count }
                outputServerLog(string.format("[Claire] geo: %d rangos IPv4 cargados en %.1f s", state.count, (getTickCount() - state.started) / 1000))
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
    end

    local function geoLookup(ip)
        local num = ipToNumber(ip)
        if not num or geo.count == 0 then return nil end
        local starts = geo.starts
        local lo, hi = 1, geo.count
        while lo <= hi do
            local mid = math.floor((lo + hi) / 2)
            if starts[mid] <= num then lo = mid + 1 else hi = mid - 1 end
        end
        if hi >= 1 and num <= geo.ends[hi] then return geo.codes[hi] end
        return nil
    end

    loadGeoDatabase()

    -- "country" / "vpn" = bloquear, false = permitido, nil = aún no se sabe
    local function cachedVerdict(ip)
        local now = getTickCount()
        local c = checkedIPs[ip]
        if c and c.expires > now then
            return c.verdict
        end
        local p = prefixOf(ip)
        local until_ = COUNTRY_BLOCK and p and blockedPrefixes[p]
        if until_ and until_ > now then
            return "country"
        end
        return nil
    end

    local function findPlayerByIP(ip)
        for _, player in ipairs(getElementsByType("player")) do
            if getPlayerIP(player) == ip then
                return player
            end
        end
    end

    local function banIP(ip, serial)
        if exemptIPs[ip] then return end
        local player = findPlayerByIP(ip)
        if player then
            if not claireBan(player, "#AC 5", 0) then
                exemptIPs[ip] = true
            end
            return
        end
        if serial and isSerialWhitelisted(serial) then return end
        addBan(ip, nil, nil, root, "#AC 5", 0)
        if serial then
            addBan(nil, nil, serial, root, "#AC 5", 0)
        end
    end

    local function kickVPN(ip)
        if isIPWhitelisted(ip) then return end
        local player = findPlayerByIP(ip)
        if player then
            clairePunish(player, VPN_REASON)
        end
    end

    local function applyVerdict(ip, serial, verdict)
        if verdict == "country" then
            banIP(ip, serial)
        elseif verdict == "vpn" then
            kickVPN(ip)
        end
    end

    local function decide(ip, code, isVPN, serial, vpnChecked)
        local verdict = false
        if COUNTRY_BLOCK and code and ALLOWED[code] ~= true then
            verdict = "country"
        elseif VPN_BLOCK and isVPN then
            if isIPWhitelisted(ip) then
                outputDebugString("[Claire] VPN omitida (IP en whitelist) | " .. ip, 3)
            elseif hasTrustedAccount(ip) then
                outputDebugString("[Claire] VPN permitida (cuenta con +" .. MIN_TRUSTED_HOURS .. "h) | IP " .. ip, 3)
            else
                verdict = "vpn"
            end
        end

        if verdict == false and (vpnChecked or not VPN_BLOCK) then
            markPermitted(ip)
            return
        end

        local expires = getTickCount() + cacheTTL * 1000
        checkedIPs[ip] = { verdict = verdict, expires = expires }

        if verdict == "country" then
            local p = prefixOf(ip)
            if p then blockedPrefixes[p] = expires end
        end
        if verdict then
            outputDebugString("[Claire] " .. (verdict == "country" and "#AC 5 país " or "VPN ") .. tostring(code) .. " | IP " .. ip, 3)
            applyVerdict(ip, serial, verdict)
        end
    end

    local lookup

    local function lookupIpApi(ip, serial, attempt)
        local opt = { queueName = "claireCountryB_" .. ip, connectionAttempts = 1, connectTimeout = 5000 }
        fetchRemote("http://ip-api.com/json/" .. ip .. "?fields=status,countryCode", opt, function(body, info)
            local entry = pending[ip]
            pending[ip] = nil
            local knownSerial = entry and entry.serial or serial

            if info.success and info.statusCode == 200 then
                local res = fromJSON(body)
                if res and res.status == "success" and res.countryCode then
                    decide(ip, string.upper(tostring(res.countryCode)), false, knownSerial)
                    return
                end
            end
            if attempt < MAX_RETRIES then
                setTimer(lookup, RETRY_DELAY * (attempt + 1), 1, ip, knownSerial, attempt + 1)
            end
        end)
    end

    lookup = function(ip, serial, attempt)
        if pending[ip] then
            pending[ip].serial = pending[ip].serial or serial
            return
        end
        pending[ip] = { serial = serial }
        attempt = attempt or 0

        if not VPN_BLOCK then
            lookupIpApi(ip, serial, attempt)
            return
        end

        local url = "https://proxycheck.io/v2/" .. ip .. "?key=" .. claireProxycheckKey .. "&vpn=1&asn=1"
        local opt = { queueName = "claireCountry_" .. ip, connectionAttempts = 1, connectTimeout = 5000 }
        fetchRemote(url, opt, function(body, info)
            local entry = pending[ip]
            local knownSerial = entry and entry.serial or serial

            if info.success and info.statusCode == 200 then
                local res = fromJSON(body)
                local data = type(res) == "table" and res[ip]
                if type(data) == "table" and (data.isocode or data.proxy) then
                    pending[ip] = nil
                    local code = data.isocode and string.upper(tostring(data.isocode)) or nil
                    decide(ip, code, data.proxy == "yes", knownSerial, true)
                    return
                end
                if type(res) == "table" and res.status ~= "ok" and res.status ~= "warning" then
                    outputDebugString("[Claire] proxycheck: " .. tostring(res.status) .. " " .. tostring(res.message), 2)
                end
            end

            if COUNTRY_BLOCK then
                lookupIpApi(ip, knownSerial, attempt)
            else
                pending[ip] = nil
            end
        end)
    end

    -- Decide con la base local si ya alcanza. Devuelve "country", false (permitido) o nil.
    local function localVerdict(ip)
        local code = COUNTRY_BLOCK and geoLookup(ip)
        if not code then return nil end
        if ALLOWED[code] ~= true then
            local expires = getTickCount() + cacheTTL * 1000
            checkedIPs[ip] = { verdict = "country", expires = expires }
            local p = prefixOf(ip)
            if p then blockedPrefixes[p] = expires end
            outputDebugString("[Claire] #AC 5 país " .. code .. " (local) | IP " .. ip, 3)
            return "country"
        end
        if not VPN_BLOCK then
            markPermitted(ip)
            return false
        end
        return nil
    end

    addEventHandler("onPlayerConnect", root, function(nick, ip, username, serial)
        if wasEventCancelled() then return end
        if not ip or isLocalIP(ip) then return end
        if isIPWhitelisted(ip) then return end
        if permittedIPs[ip] then return end
        if serial and isSerialWhitelisted(serial) then return end
        if exemptIPs[ip] then return end

        local verdict = cachedVerdict(ip)
        if verdict == nil then
            verdict = localVerdict(ip)
            if verdict == "country" then
                banIP(ip, serial)
            end
        end
        if verdict == "country" then
            cancelEvent(true, "#AC 5")
        elseif verdict == "vpn" then
            cancelEvent(true, VPN_REASON)
        elseif verdict == nil then
            lookup(ip, serial)
        end
    end)

    local function checkPlayer(player)
        if not isElement(player) then return end
        local ip = getPlayerIP(player)
        if not ip or isLocalIP(ip) then return end
        if isIPWhitelisted(ip) or permittedIPs[ip] then return end

        local verdict = cachedVerdict(ip)
        if verdict == nil then
            verdict = localVerdict(ip)
        end
        if verdict then
            applyVerdict(ip, getPlayerSerial(player), verdict)
        elseif verdict == nil then
            lookup(ip, getPlayerSerial(player))
        end
    end

    addEventHandler("onPlayerJoin", root, function()
        checkPlayer(source)
    end)

    for _, player in ipairs(getElementsByType("player")) do
        checkPlayer(player)
    end

    setTimer(function()
        local now = getTickCount()
        for ip, c in pairs(checkedIPs) do
            if c.expires <= now then checkedIPs[ip] = nil end
        end
        for p, t in pairs(blockedPrefixes) do
            if t <= now then blockedPrefixes[p] = nil end
        end
    end, 600000, 0)
end

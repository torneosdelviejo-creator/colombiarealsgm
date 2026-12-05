Guard = Guard or {}
Guard.recent = {}

local dbConn
local dbQueue = {}
local logFile
local flushTimer
local MAX_BATCH = 200

function Guard.timestamp()
    local t = getRealTime()
    return ("%04d-%02d-%02d %02d:%02d:%02d"):format(t.year + 1900, t.month + 1, t.monthday, t.hour, t.minute, t.second)
end

local function openLogFile(path)
    local f = fileExists(path) and fileOpen(path) or fileCreate(path)
    if f then fileSetPos(f, fileGetSize(f)) end
    return f
end

local function connectDatabase(cfg)
    local conn = dbConnect("mysql",
        ("dbname=%s;host=%s;port=%d;charset=utf8mb4"):format(cfg.db_name, cfg.db_host, cfg.db_port),
        cfg.db_user, cfg.db_password, "autoreconnect=1")
    if not conn then
        outputDebugString("[rp_guard] no se pudo conectar a MySQL; solo se registrará en archivo", 2)
        return nil
    end
    dbExec(conn, ([[
        CREATE TABLE IF NOT EXISTS `%s` (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            created_at DATETIME NOT NULL,
            serial VARCHAR(32) NOT NULL,
            account VARCHAR(64) NOT NULL,
            name VARCHAR(64) NOT NULL,
            ip VARCHAR(45) NOT NULL,
            module VARCHAR(32) NOT NULL,
            code VARCHAR(64) NOT NULL,
            weight INT NOT NULL,
            score INT NOT NULL,
            details TEXT,
            INDEX idx_serial (serial),
            INDEX idx_account (account),
            INDEX idx_created (created_at),
            INDEX idx_code (code)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]]):format(cfg.db_table))
    return conn
end

function Guard.flushLogs()
    if logFile then fileFlush(logFile) end
    if not dbConn or #dbQueue == 0 then return end

    local tableName = Guard.cfg.db_table
    while #dbQueue > 0 do
        local parts = {}
        local count = math.min(MAX_BATCH, #dbQueue)
        for i = 1, count do
            local e = dbQueue[i]
            parts[i] = dbPrepareString(dbConn, "(?,?,?,?,?,?,?,?,?,?)",
                e.time, e.serial, e.account, e.name, e.ip, e.module, e.code, e.weight, e.score, e.text)
        end
        dbExec(dbConn, "INSERT INTO `" .. tableName .. "` (created_at, serial, account, name, ip, module, code, weight, score, details) VALUES "
            .. table.concat(parts, ","))
        local rest = {}
        for i = count + 1, #dbQueue do rest[#rest + 1] = dbQueue[i] end
        dbQueue = rest
    end
end

function Guard.initLogger()
    local cfg = Guard.cfg
    if cfg.log_to_file then logFile = openLogFile(cfg.log_file) end
    if cfg.db_enabled then dbConn = connectDatabase(cfg) end
    if isTimer(flushTimer) then killTimer(flushTimer) end
    flushTimer = setTimer(Guard.flushLogs, math.max(1000, cfg.log_flush_ms), 0)
end

function Guard.log(entry)
    local cfg = Guard.cfg

    table.insert(Guard.recent, entry)
    if #Guard.recent > cfg.log_memory_size then table.remove(Guard.recent, 1) end

    local line = ("%s [%s/%s] %s acc=%s serial=%s ip=%s +%d score=%d %s"):format(
        entry.time, entry.module, entry.code, entry.name, entry.account, entry.serial, entry.ip,
        entry.weight, entry.score, entry.text)

    if logFile then fileWrite(logFile, line .. "\n") end
    if entry.weight > 0 then outputServerLog("[rp_guard] " .. line) end
    if dbConn then dbQueue[#dbQueue + 1] = entry end
end

addEventHandler("onResourceStop", resourceRoot, function()
    Guard.flushLogs()
    if logFile then
        fileClose(logFile)
        logFile = nil
    end
end)

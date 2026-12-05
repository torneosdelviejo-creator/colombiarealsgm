--[[
    Pruebas unitarias internas de rp_guard (no necesitan jugadores).
    Uso: /acselftest  (requiere resource.rp_guard.admin; también desde la consola)
]]

local function runSelfTest()
    local passed, failed, failures = 0, 0, {}

    local function check(name, condition, info)
        if condition then
            passed = passed + 1
        else
            failed = failed + 1
            failures[#failures + 1] = name .. (info and (" -> " .. tostring(info)) or "")
        end
    end

    local function reason(ok, why) return ok and "ok" or why end

    -------------------------------------------------------------------------
    -- Validador de eventos
    -------------------------------------------------------------------------
    local V = GuardValidator
    local rule = V.compile({
        args = {
            { type = "number", min = 1, max = 10, int = true },
            "?string",
            { type = "string", maxLen = 3, pattern = "^%a+$" },
            { type = "table", maxItems = 2 },
        },
    })
    local a = rule.args

    check("V01 número válido", reason(V.checkArg(5, a[1])) == "ok")
    check("V02 no entero", reason(V.checkArg(5.5, a[1])) == "not_integer")
    check("V03 bajo mínimo", reason(V.checkArg(0, a[1])) == "below_min")
    check("V04 sobre máximo", reason(V.checkArg(11, a[1])) == "above_max")
    check("V05 NaN rechazado", reason(V.checkArg(0 / 0, a[1])) == "type")
    check("V06 infinito rechazado", reason(V.checkArg(math.huge, a[1])) == "type")
    check("V07 tipo incorrecto", reason(V.checkArg("5", a[1])) == "type")
    check("V08 nil obligatorio", reason(V.checkArg(nil, a[1])) == "nil")
    check("V09 nil opcional", reason(V.checkArg(nil, a[2])) == "ok")
    check("V10 string largo", reason(V.checkArg("abcd", a[3])) == "too_long")
    check("V11 patrón", reason(V.checkArg("a1", a[3])) == "pattern")
    check("V12 tabla grande", reason(V.checkArg({ 1, 2, 3 }, a[4])) == "too_many_items")
    check("V13 tipo desconocido", reason(V.checkArg(1, { type = "foo" })) == "unknown_type")

    local ok, why, idx = V.checkArgs(rule, 5, nil, "ab", {})
    check("V14 argumentos válidos", ok == true, why)
    ok, why, idx = V.checkArgs(rule, 5, nil, "ab1", {})
    check("V15 índice del argumento inválido", ok == false and idx == 3, tostring(why) .. "/" .. tostring(idx))
    local strict = V.compile({ strictCount = true, args = { "number" } })
    check("V16 strictCount", reason(V.checkArgs(strict, 1, 2)) == "too_many_args")
    check("V17 sin strictCount acepta extra", reason(V.checkArgs(V.compile({ args = { "number" } }), 1, 2)) == "ok")

    check("V18 source=client correcto", reason(V.checkSource({ source = "client" }, "p", "p")) == "ok")
    check("V19 source=client incorrecto", reason(V.checkSource({ source = "client" }, "p", "x")) == "source_not_client")
    check("V20 source=any", reason(V.checkSource({ source = "any" }, "p", "x")) == "ok")
    check("V21 modo inválido", reason(V.checkSource({ source = "foo" }, "p", "x")) == "bad_source_mode")

    local bucket = {}
    local t0 = 100000
    check("V22 ráfaga 1", V.consume(bucket, "e", 1, 2, t0) == true)
    check("V23 ráfaga 2", V.consume(bucket, "e", 1, 2, t0) == true)
    check("V24 ráfaga agotada", V.consume(bucket, "e", 1, 2, t0) == false)
    check("V25 recarga tras 1 s", V.consume(bucket, "e", 1, 2, t0 + 1000) == true)

    -------------------------------------------------------------------------
    -- Núcleo
    -------------------------------------------------------------------------
    local store = {}
    check("C01 strike 1/3", (Guard.strike(store, "k", 1000, 3, 0)) == false)
    check("C02 strike 2/3", (Guard.strike(store, "k", 1000, 3, 10)) == false)
    check("C03 strike 3/3", (Guard.strike(store, "k", 1000, 3, 20)) == true)
    check("C04 strike reinicia", (Guard.strike(store, "k", 1000, 3, 30)) == false)
    local _, count = Guard.strike(store, "k", 1000, 3, 5000)
    check("C05 strike caduca por ventana", count == 1, count)

    local now = getTickCount()
    local g = { grace = { move = now + 1000, health = now - 1 } }
    check("C06 gracia activa", Guard.inGrace(g, "move", now) == true)
    check("C07 gracia caducada", Guard.inGrace(g, "health", now) == false)
    check("C08 gracia inexistente", Guard.inGrace(g, "ammo", now) == false)
    check("C09 sin tabla de gracia", Guard.inGrace({}, "move", now) == false)

    check("C10 describe ordena y formatea", Guard.describe({ b = 1, a = 2.5, c = "x" }) == "a=2.50 b=1 c=x",
        Guard.describe({ b = 1, a = 2.5, c = "x" }))
    check("C11 describe nil", Guard.describe(nil) == "")

    local fake = {}
    Guard.players[fake] = { score = 10, scoreTick = getTickCount() - 60000 }
    local expected = math.max(0, 10 - Guard.cfg.score_decay_per_minute)
    local score = Guard.getScore(fake)
    check("C12 decaimiento de puntuación", math.abs(score - expected) < 0.2, score)
    Guard.players[fake] = nil

    check("G01 IP a número", Guard.ipToNumber("1.0.0.0") == 16777216)
    check("G02 IP máxima", Guard.ipToNumber("255.255.255.255") == 4294967295)
    check("G03 IP inválida", Guard.ipToNumber("256.1.1.1") == nil and Guard.ipToNumber("::1") == nil)
    check("G04 IP local sin país", Guard.geoLookup("127.0.0.1") == nil)
    local localBlocked = Guard.geoCheck("127.0.0.1", "")
    check("G05 IP sin país nunca se rechaza", localBlocked == false)

    -------------------------------------------------------------------------
    -- Configuración
    -------------------------------------------------------------------------
    for key, default in pairs(GuardDefaults) do
        if type(Guard.cfg[key]) ~= type(default) then
            check("K01 tipo de " .. key, false, type(Guard.cfg[key]))
        end
    end
    check("K02 enforcement válido", Guard.cfg.enforcement == "log" or Guard.cfg.enforcement == "kick")
    for code in pairs(GuardDeterministic) do
        check("K03 peso de " .. code, type(Guard.weights[code]) == "number")
    end
    for code, w in pairs(Guard.weights) do
        if type(w) ~= "number" or w < 0 then check("K04 peso " .. code, false, w) end
    end
    for weapon, rate in pairs(GuardTables.max_shots_per_second) do
        if type(weapon) ~= "number" or type(rate) ~= "number" or rate <= 0 then
            check("K05 cadencia " .. tostring(weapon), false, rate)
        end
    end
    for _, key in ipairs(GuardTables.menu_keys) do
        if type(key) ~= "string" then check("K06 tecla", false, key) end
    end
    check("K07 hooks instalados", Guard.hooksInstalled == true or Guard.cfg.debug_hooks == false,
        "addDebugHook no disponible: revisa el ACL")

    return passed, failed, failures
end

addCommandHandler("acselftest", function(player)
    if not Guard.isAdmin(player) then return end
    local passed, failed, failures = runSelfTest()
    local summary = ("[rp_guard] autotest: %d OK, %d fallos"):format(passed, failed)
    local isConsole = getElementType(player) == "console"
    local function out(msg, r, g, b)
        outputServerLog(msg)
        if not isConsole then outputChatBox(msg, player, r, g, b) end
    end
    out(summary, failed == 0 and 0 or 255, failed == 0 and 255 or 80, 80)
    for _, line in ipairs(failures) do out("  FALLO " .. line, 255, 120, 120) end
end)

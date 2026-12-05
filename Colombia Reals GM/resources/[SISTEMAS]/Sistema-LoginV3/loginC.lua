--[[
    Colombia Reals — acceso
    Cromo de cr_login. La sesion, el registro y la recuperacion siguen en este recurso.
]]

addEvent("onDestroyLoginPanel", true)
addEvent("LoginPro->showLoginPanel", true)

local floor = math.floor
local min = math.min
local max = math.max

local screenWidth, screenHeight = guiGetScreenSize()
local screenScale = screenHeight / 1080

local layout
local focus = nil
local state = { screen = "login", showPass = false, remember = false, music = true }

local panelVisible = false
local panelProgress = 0
local panelTick = 0

local fuenteRegular = nil
local fuenteBold = nil
local fondoLogin

local notificacion = {
    activa = false,
    tipo = "info",
    titulo = "",
    mensaje = "",
    tickInicio = 0,
    tickFin = 0,
}

local guardardatos = false

local inputLoginUsuario = { texto = "", caretPos = 0, maxLen = 32 }
local inputLoginPassword = { texto = "", caretPos = 0, maxLen = 64 }
local inputRegistroUsuario = { texto = "", caretPos = 0, maxLen = 32 }
local inputRegistroPassword = { texto = "", caretPos = 0, maxLen = 64 }
local inputRegistroConfirm = { texto = "", caretPos = 0, maxLen = 64 }
local inputRecuperarUsuario = { texto = "", caretPos = 0, maxLen = 32 }
local inputRecuperarPassword = { texto = "", caretPos = 0, maxLen = 64 }

local G_LoginRegisteredAccounts = {}
local G_LoginPreferredUsername = nil
local dropdownCuentas = { abierto = false, hoverIndex = 0 }

local uiReady = false
local actionBusy = false
local lastActionTick = 0
local actionBusyTimer = nil
local openFallbackTimer = nil
local READY_WAIT_MS = 900
local ACTION_COOLDOWN_MS = 2500
local ACTION_TIMEOUT_MS = 10000

local MUSICA_ARCHIVO = "assets/sound/musica.mp3"
local musicaFondo = nil
local musicaPausada = false

local DROP_X, DROP_Y, DROP_W, DROP_H = 1338, 400, 414, 32

local function loadLayout()
    local file = fileOpen("layout.json")
    if not file then return nil end
    local raw = fileRead(file, fileGetSize(file))
    fileClose(file)
    local data = fromJSON(raw)
    if type(data) ~= "table" or type(data.images) ~= "table" then return nil end
    local keys = { "action", "group", "active", "hoverFile", "activeFile", "flag", "flagFile", "focus", "focusFile", "when", "file" }
    for _, img in ipairs(data.images) do
        for _, key in ipairs(keys) do
            if img[key] == nil then img[key] = "" end
        end
    end
    -- Recuperar pide usuario y contraseña nueva. El cromo original solo traia el usuario.
    data.images[#data.images + 1] = {
        name = "label_pass_recover", file = "files/label_pass.png",
        x = 1338, y = 412, w = 220, h = 20, when = "recover",
        action = "", group = "", active = "", hoverFile = "", activeFile = "",
        flag = "", flagFile = "", focus = "", focusFile = "",
    }
    data.images[#data.images + 1] = {
        name = "field_pass_recover", file = "files/field_pass.png",
        x = 1338, y = 436, w = 414, h = 50, when = "recover",
        action = "focus:pass", group = "", active = "", hoverFile = "", activeFile = "",
        flag = "", flagFile = "", focus = "pass", focusFile = "files/field_pass_focus.png",
    }
    data.images[#data.images + 1] = {
        name = "btn_eye_recover", file = "files/btn_eye.png",
        x = 1712, y = 447, w = 28, h = 28, when = "recover",
        action = "toggle:showPass", group = "", active = "", hoverFile = "", activeFile = "",
        flag = "showPass", flagFile = "files/btn_eye_alt.png", focus = "", focusFile = "",
    }
    data.texts[#data.texts + 1] = {
        id = "pass", when = "recover", x = 1386, y = 436, w = 294, h = 50,
        placeholder = "Nueva contraseña", secret = true, max = 64,
        color = "#ffffff", placeholderColor = "#58616d",
    }
    return data
end

layout = loadLayout()

local function sx(v)
    local sw = guiGetScreenSize()
    return v / layout.baseW * sw
end

local function sy(v)
    local _, sh = guiGetScreenSize()
    return v / layout.baseH * sh
end

local function rgb(hex, alpha)
    hex = (hex or "#ffffff"):gsub("#", "")
    return tocolor(tonumber(hex:sub(1, 2), 16) or 255, tonumber(hex:sub(3, 4), 16) or 255, tonumber(hex:sub(5, 6), 16) or 255, alpha or 255)
end

local function hit(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    if not cx then return false end
    local sw, sh = guiGetScreenSize()
    cx, cy = cx * sw, cy * sh
    local ax, ay, aw, ah = sx(x), sy(y), sx(w), sy(h)
    return cx >= ax and cx <= ax + aw and cy >= ay and cy <= ay + ah
end

local function shown(node)
    local when = node.when or "*"
    if when == "*" then return true end
    return when == state.screen
end

local function resolveFile(img)
    if img.focus ~= "" and focus == img.focus and img.focusFile ~= "" then return img.focusFile end
    if img.group ~= "" and state[img.group] == img.active and img.activeFile ~= "" then return img.activeFile end
    if img.flag ~= "" and state[img.flag] and img.flagFile ~= "" then return img.flagFile end
    if img.hoverFile ~= "" and hit(img.x, img.y, img.w, img.h) then return img.hoverFile end
    return img.file
end

local function drawImage(file, x, y, w, h, alpha)
    dxDrawImage(sx(x), sy(y), sx(w), sy(h), file, 0, 0, 0, tocolor(255, 255, 255, alpha or 255), true)
end

local function activeInputs()
    if state.screen == "register" then
        return inputRegistroUsuario, inputRegistroPassword, inputRegistroConfirm
    elseif state.screen == "recover" then
        return inputRecuperarUsuario, inputRecuperarPassword, nil
    end
    return inputLoginUsuario, inputLoginPassword, nil
end

local function fieldBox(id)
    local userBox, passBox, confirmBox = activeInputs()
    if id == "user" then return userBox end
    if id == "pass" then return passBox end
    if id == "confirm" then return confirmBox end
    return nil
end

local function charLen(value)
    return utf8.len(value or "") or #(value or "")
end

local function limpiarFoco()
    focus = nil
    dropdownCuentas.abierto = false
    dropdownCuentas.hoverIndex = 0
end

local function setScreen(name)
    if state.screen == name then return end
    state.screen = name
    state.showPass = false
    limpiarFoco()
end

function cargarCredenciales()
    if not fileExists("@login_cache_v3.json") then return nil, nil end
    local fh = fileOpen("@login_cache_v3.json", true)
    if not fh then return nil, nil end
    local sz = fileGetSize(fh)
    local body = sz and sz > 0 and fileRead(fh, sz) or ""
    fileClose(fh)
    if body == "" then return nil, nil end
    local data = fromJSON(body)
    if type(data) == "table" then
        local u = data.username or data.user
        local p = data.password or data.pass
        if type(u) == "string" and type(p) == "string" then
            return u, p
        end
    end
    return nil, nil
end

function guardarCredenciales(usuario, password)
    if type(usuario) ~= "string" or type(password) ~= "string" then return false end
    local payload = toJSON({ username = usuario, password = password }, true)
    local fh = fileCreate("@login_cache_v3.json")
    if not fh then return false end
    fileWrite(fh, payload)
    fileClose(fh)
    return true
end

function inicializarRecursos()
    if not fuenteBold then
        fuenteBold = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", floor(15 * screenScale)) or "default-bold"
    end
    if not fuenteRegular then
        fuenteRegular = dxCreateFont("assets/fonts/sfprodisplayregular.otf", floor(14 * screenScale)) or "default"
    end
    if not fondoLogin then fondoLogin = dxCreateTexture("assets/imgs/background.png") end
    cargarLogoAnimado()
end

local texAptos, texPalmIzq, texPalmDer, texTexto, texSpark
local logoAnimTick = 0
local REF_W, REF_H = 512, 407
local LAYER_APTOS = { x = 9 / REF_W, y = 0, w = 494 / REF_W, h = 231 / REF_H }
local LAYER_TEXTO = { x = 0, y = (REF_H - 176) / REF_H, w = 1, h = 176 / REF_H }
local LAYER_PIZQ = { x = 122 / REF_W, y = 15 / REF_H, w = 187 / REF_W, h = 231 / REF_H }
local LAYER_PDER = { x = 244 / REF_W, y = 11 / REF_H, w = 176 / REF_W, h = 222 / REF_H }
local TEXTO_SHINE = {
    cycle = 4500, phase = 0, sparkSize = 0.11,
    points = {
        { t = 0.00, x = 0.137, y = 0.784 }, { t = 0.11, x = 0.180, y = 0.932 },
        { t = 0.22, x = 0.281, y = 0.932 }, { t = 0.33, x = 0.375, y = 0.909 },
        { t = 0.44, x = 0.461, y = 0.898 }, { t = 0.56, x = 0.520, y = 0.898 },
        { t = 0.67, x = 0.582, y = 0.898 }, { t = 0.78, x = 0.711, y = 0.932 },
        { t = 0.89, x = 0.801, y = 0.955 }, { t = 1.00, x = 0.859, y = 0.852 },
    },
}
local APTOS_SHINE = {
    cycle = 4800, phase = 0.45, sparkSize = 0.11,
    points = {
        { t = 0.00, x = 0.235, y = 0.416 }, { t = 0.11, x = 0.296, y = 0.338 },
        { t = 0.22, x = 0.368, y = 0.286 }, { t = 0.33, x = 0.457, y = 0.130 },
        { t = 0.44, x = 0.462, y = 0.121 }, { t = 0.56, x = 0.530, y = 0.035 },
        { t = 0.67, x = 0.583, y = 0.087 }, { t = 0.78, x = 0.656, y = 0.251 },
        { t = 0.89, x = 0.725, y = 0.303 }, { t = 1.00, x = 0.794, y = 0.416 },
    },
}

function cargarLogoAnimado()
    if not texAptos then texAptos = dxCreateTexture("assets/logo/apartamentos_sup.png", "argb", false, "clamp") end
    if not texPalmIzq then texPalmIzq = dxCreateTexture("assets/logo/palmera_izq.png", "argb", false, "clamp") end
    if not texPalmDer then texPalmDer = dxCreateTexture("assets/logo/palmera_der.png", "argb", false, "clamp") end
    if not texTexto then texTexto = dxCreateTexture("assets/logo/texto_inf.png", "argb", false, "clamp") end
    if not texSpark then texSpark = dxCreateTexture("assets/logo/spark.png", "argb", false, "clamp") end
    if logoAnimTick == 0 then logoAnimTick = getTickCount() end
end

local function destruirLogoAnimado()
    for _, tex in ipairs({ texAptos, texPalmIzq, texPalmDer, texTexto, texSpark }) do
        if tex and isElement(tex) then destroyElement(tex) end
    end
    texAptos, texPalmIzq, texPalmDer, texTexto, texSpark = nil, nil, nil, nil, nil
end

local function puntoBrillo(t, points)
    if t <= 0 then return points[1].x, points[1].y end
    if t >= 1 then return points[#points].x, points[#points].y end
    for i = 1, #points - 1 do
        local a, b = points[i], points[i + 1]
        if t <= b.t then
            local span = b.t - a.t
            local lt = span > 0 and (t - a.t) / span or 0
            return a.x + (b.x - a.x) * lt, a.y + (b.y - a.y) * lt
        end
    end
    return points[#points].x, points[#points].y
end

local function dibujarChispa(rect, path, elapsed, tint, alpha)
    if not texSpark then return end
    local progress = ((elapsed + path.phase * path.cycle) % path.cycle) / path.cycle
    local head = 0.5 - 0.5 * math.cos(progress * math.pi)
    local rx, ry = puntoBrillo(head, path.points)
    local size = rect.w * path.sparkSize
    dxDrawImage(rect.x + rect.w * rx - size * 0.5, rect.y + rect.h * ry - size * 0.5, size, size, texSpark, progress * 120, size * 0.5, size * 0.5, tint, true)
end

local function viento(elapsed, fase)
    local t = elapsed * 0.001 * 1.9 + fase
    return math.sin(t) * 5 + math.sin(t * 2.35 + 0.8) * 5 * 0.38
end

local function dibujarLogoAnimado(sw, sh, alpha)
    if not texAptos or not texTexto then return end
    local s = sh / 1080
    local bw = 210 * s
    local bh = bw * (REF_H / REF_W)
    local ox = 120 / 1920 * sw
    local oy = 188 / 1080 * sh
    local color = tocolor(255, 255, 255, alpha)
    local elapsed = getTickCount() - logoAnimTick

    local aptos = {
        x = ox + bw * LAYER_APTOS.x, y = oy + bh * LAYER_APTOS.y,
        w = bw * LAYER_APTOS.w, h = bh * LAYER_APTOS.h,
    }
    local texto = {
        x = ox + bw * LAYER_TEXTO.x, y = oy + bh * LAYER_TEXTO.y,
        w = bw * LAYER_TEXTO.w, h = bh * LAYER_TEXTO.h,
    }
    local spread = bw * 0.14
    local izqW, izqH = bw * LAYER_PIZQ.w, bh * LAYER_PIZQ.h
    local derW, derH = bw * LAYER_PDER.w, bh * LAYER_PDER.h
    local izq = {
        x = ox + bw * LAYER_PIZQ.x - spread, y = oy + bh * LAYER_PIZQ.y,
        w = izqW, h = izqH, px = izqW * 0.13, py = izqH * 0.99,
    }
    local der = {
        x = ox + bw * LAYER_PDER.x + spread, y = oy + bh * LAYER_PDER.y,
        w = derW, h = derH, px = derW * 0.61, py = derH * 0.99,
    }

    dxDrawImage(aptos.x, aptos.y, aptos.w, aptos.h, texAptos, 0, 0, 0, color, true)
    dxDrawImage(izq.x, izq.y, izq.w, izq.h, texPalmIzq, viento(elapsed, 0), izq.px, izq.py, color, true)
    dxDrawImage(der.x, der.y, der.w, der.h, texPalmDer, viento(elapsed, 3.45575), der.px, der.py, color, true)
    dxDrawImage(texto.x, texto.y, texto.w, texto.h, texTexto, 0, 0, 0, color, true)
    dxSetBlendMode("modulate_add")
    dibujarChispa(aptos, APTOS_SHINE, elapsed, tocolor(255, 225, 225, alpha), alpha)
    dibujarChispa(texto, TEXTO_SHINE, elapsed, tocolor(255, 200, 200, alpha), alpha)
    dxSetBlendMode("blend")
end


local function areCoreAssetsReady()
    return layout ~= nil
end

local function isPlayersResourceReady()
    local res = getResourceFromName("players")
    return res and getResourceState(res) == "running"
end

local function clearActionBusyTimer()
    if actionBusyTimer and isTimer(actionBusyTimer) then
        killTimer(actionBusyTimer)
    end
    actionBusyTimer = nil
end

local function setActionBusy(busy)
    actionBusy = busy and true or false
    clearActionBusyTimer()
    if actionBusy then
        actionBusyTimer = setTimer(function()
            actionBusy = false
            actionBusyTimer = nil
        end, ACTION_TIMEOUT_MS, 1)
    end
end

function mostrarNotificacion(tipo, titulo, mensaje)
    notificacion.activa = true
    notificacion.tipo = tipo or "info"
    notificacion.titulo = tostring(titulo or "")
    notificacion.mensaje = tostring(mensaje or "")
    notificacion.tickInicio = getTickCount()
    local duracion = (tipo == "success") and 3200 or 4600
    notificacion.tickFin = getTickCount() + duracion
end

local function markUiReadySoon()
    uiReady = false
    setTimer(function()
        if not panelVisible then return end
        inicializarRecursos()
        if areCoreAssetsReady() and isPlayersResourceReady() then
            uiReady = true
        else
            setTimer(function()
                if not panelVisible then return end
                inicializarRecursos()
                uiReady = areCoreAssetsReady() and isPlayersResourceReady()
                if not uiReady then
                    mostrarNotificacion("info", "Login", "Cargando recursos, espera un momento...")
                end
            end, 700, 1)
        end
    end, READY_WAIT_MS, 1)
end

local function canSubmitAction(showHint)
    if not panelVisible then return false end
    if actionBusy then
        if showHint then mostrarNotificacion("info", "Login", "Ya se está procesando, espera un momento...") end
        return false
    end
    if not uiReady or not areCoreAssetsReady() or not isPlayersResourceReady() then
        if showHint then mostrarNotificacion("info", "Login", "Aún cargando, espera a que el panel esté listo.") end
        return false
    end
    local now = getTickCount()
    if now - lastActionTick < ACTION_COOLDOWN_MS then
        if showHint then mostrarNotificacion("info", "Login", "Espera un segundo antes de intentarlo de nuevo.") end
        return false
    end
    return true
end

function iniciarMusica()
    if isElement(musicaFondo) then return end
    musicaFondo = playSound(MUSICA_ARCHIVO, true)
    if musicaFondo then
        setSoundVolume(musicaFondo, 0.5)
    end
    musicaPausada = false
    state.music = true
end

function detenerMusica()
    if isElement(musicaFondo) then
        destroyElement(musicaFondo)
    end
    musicaFondo = nil
    musicaPausada = false
end

function alternarMusica()
    if not isElement(musicaFondo) then return end
    musicaPausada = not musicaPausada
    setSoundPaused(musicaFondo, musicaPausada)
    state.music = not musicaPausada
end

local function submitScreen()
    if state.screen == "register" then
        accionRegistro()
    elseif state.screen == "recover" then
        accionRecuperar()
    else
        accionLogin()
    end
end

local function runAction(img)
    local action = img.action or ""
    if action == "" then return end
    local kind, arg = action:match("^([^:]+):(.*)$")
    if not kind then
        kind = action
        arg = ""
    end
    if kind == "screen" then
        setScreen(arg)
    elseif kind == "focus" then
        focus = arg
        local box = fieldBox(arg)
        if box then box.caretPos = charLen(box.texto) end
        dropdownCuentas.abierto = state.screen == "login" and arg == "user" and #G_LoginRegisteredAccounts > 0
    elseif kind == "toggle" then
        if arg == "music" then
            alternarMusica()
        elseif arg == "remember" then
            guardardatos = not guardardatos
            state.remember = guardardatos
        else
            state[arg] = not state[arg]
        end
    elseif kind == "submit" then
        submitScreen()
    end
end

local function drawFieldText(entry, alpha)
    local box = fieldBox(entry.id)
    local value = box and box.texto or ""
    local mask = entry.secret and true or false
    if entry.id == "pass" and state.showPass then mask = false end
    local content = value
    local color = rgb(entry.color, alpha)
    if value == "" then
        content = entry.placeholder or ""
        color = rgb(entry.placeholderColor, alpha)
    elseif mask then
        content = string.rep("*", charLen(value))
    end
    local font = fuenteRegular or "default"
    dxDrawText(content, sx(entry.x), sy(entry.y), sx(entry.x + entry.w), sy(entry.y + entry.h), color, 1, font, "left", "center", true, false, true)
    if focus == entry.id and box and (getTickCount() % 1000) < 550 then
        local shown = value
        if mask and value ~= "" then shown = string.rep("*", charLen(value)) end
        local before = utf8.sub(shown, 1, box.caretPos or charLen(shown))
        local caretX = sx(entry.x) + dxGetTextWidth(before, 1, font) + 2
        dxDrawRectangle(caretX, sy(entry.y + 14), sx(2), sy(entry.h - 28), tocolor(255, 255, 255, alpha), true)
    end
end

local function drawAccounts(alpha)
    local cuentas = G_LoginRegisteredAccounts
    if not dropdownCuentas.abierto or state.screen ~= "login" or not cuentas or #cuentas == 0 then return end
    local count = #cuentas
    local totalH = count * DROP_H
    dxDrawRectangle(sx(DROP_X), sy(DROP_Y), sx(DROP_W), sy(totalH), tocolor(12, 14, 18, floor(alpha * 0.96)), true)
    dxDrawRectangle(sx(DROP_X), sy(DROP_Y), sx(2), sy(totalH), tocolor(239, 28, 49, alpha), true)
    for i, cuenta in ipairs(cuentas) do
        local iy = DROP_Y + (i - 1) * DROP_H
        if dropdownCuentas.hoverIndex == i or hit(DROP_X, iy, DROP_W, DROP_H) then
            dxDrawRectangle(sx(DROP_X), sy(iy), sx(DROP_W), sy(DROP_H), tocolor(255, 255, 255, 18), true)
        end
        dxDrawText(cuenta, sx(DROP_X + 14), sy(iy), sx(DROP_X + DROP_W - 14), sy(iy + DROP_H), tocolor(242, 244, 245, alpha), 1, fuenteRegular or "default", "left", "center", true, false, true)
    end
end

local NOTICE = { x = 753, y = 980, w = 414, h = 52 }

local function avisoMarca(tipo)
    if tipo == "success" then return "LISTO", 25, 200, 107 end
    if tipo == "warning" then return "AVISO", 201, 162, 74 end
    if tipo == "info" then return "AVISO", 174, 179, 189 end
    return "ERROR", 239, 28, 49
end

local function drawNotice(alpha)
    if not notificacion.activa then return end
    local ahora = getTickCount()
    if ahora > notificacion.tickFin then
        notificacion.activa = false
        return
    end
    local dur = notificacion.tickFin - notificacion.tickInicio
    local t = ahora - notificacion.tickInicio
    local fade = min(1, t / 180) * (t > dur - 280 and (1 - min(1, (t - (dur - 280)) / 280)) or 1)
    local a = floor(255 * fade * (alpha / 255))
    if a < 1 then return end
    local y = NOTICE.y + floor((1 - min(1, t / 180)) * 6)
    dxDrawImage(sx(NOTICE.x), sy(y), sx(NOTICE.w), sy(NOTICE.h), "files/toast.png", 0, 0, 0, tocolor(255, 255, 255, a), true)
    local marca, mr, mg, mb = avisoMarca(notificacion.tipo)
    local texto = notificacion.mensaje ~= "" and notificacion.mensaje or notificacion.titulo
    dxDrawText(marca, sx(NOTICE.x + 16), sy(y), sx(NOTICE.x + 86), sy(y + NOTICE.h), tocolor(mr, mg, mb, a), 1, fuenteBold or "default-bold", "left", "center", true, false, true)
    dxDrawText(texto, sx(NOTICE.x + 92), sy(y + 6), sx(NOTICE.x + NOTICE.w - 16), sy(y + NOTICE.h - 6), tocolor(236, 238, 241, a), 1, fuenteRegular or "default", "left", "center", true, true, true)
end

local DISCORD_URL = "https://discord.gg/colombiarealsrp"
local DISCORD_LABEL = "discord.gg/colombiarealsrp"
local DISCORD_BOX = { x = 120, y = 740, w = 300, h = 28 }

local function dibujarDiscord(alpha)
    local hover = hit(DISCORD_BOX.x, DISCORD_BOX.y, DISCORD_BOX.w, DISCORD_BOX.h)
    local icon = 22
    local iconY = DISCORD_BOX.y + (DISCORD_BOX.h - icon) / 2
    local tint = hover and tocolor(255, 255, 255, alpha) or tocolor(210, 214, 220, alpha)
    dxDrawImage(sx(DISCORD_BOX.x), sy(iconY), sx(icon), sy(icon), "assets/imgs/logo_discord.png", 0, 0, 0, tint, true)
    local color = hover and tocolor(255, 255, 255, alpha) or tocolor(174, 179, 189, alpha)
    local textX = DISCORD_BOX.x + icon + 8
    dxDrawText(DISCORD_LABEL, sx(textX), sy(DISCORD_BOX.y), sx(DISCORD_BOX.x + DISCORD_BOX.w), sy(DISCORD_BOX.y + DISCORD_BOX.h), color, 1, fuenteRegular or "default", "left", "center", true, false, true)
    if hover then
        local font = fuenteRegular or "default"
        local tw = dxGetTextWidth(DISCORD_LABEL, 1, font)
        dxDrawLine(sx(textX), sy(DISCORD_BOX.y + 18), sx(textX) + tw, sy(DISCORD_BOX.y + 18), color, 1, true)
    end
end

local function copiarDiscord()
    if not hit(DISCORD_BOX.x, DISCORD_BOX.y, DISCORD_BOX.w, DISCORD_BOX.h) then return false end
    setClipboard(DISCORD_URL)
    mostrarNotificacion("success", "Discord", "Enlace copiado al portapapeles.")
    return true
end

local TABS = {
    { id = "login", label = "LOGIN", x = 1338, y = 770, w = 134, h = 36 },
    { id = "register", label = "REGISTRO", x = 1478, y = 770, w = 134, h = 36 },
    { id = "recover", label = "RECUPERAR", x = 1618, y = 770, w = 134, h = 36 },
}

local function dibujarPestanas(alpha)
    local font = fuenteBold or "default-bold"
    for _, tab in ipairs(TABS) do
        local activo = state.screen == tab.id
        local color = activo and tocolor(255, 255, 255, alpha) or tocolor(109, 118, 130, alpha)
        dxDrawText(tab.label, sx(tab.x), sy(tab.y - 8), sx(tab.x + tab.w), sy(tab.y + 28), color, 1, font, "center", "center", false, false, true)
        if activo then
            dxDrawRectangle(sx(tab.x + 10), sy(tab.y + 30), sx(tab.w - 20), max(2, sy(2)), tocolor(239, 28, 49, alpha), true)
        end
    end
end

local function dibujarEstadoOnline(alpha)
    local total = #getElementsByType("player")
    local etiqueta = total == 1 and "JUGADOR" or "JUGADORES"
    local texto = "SERVIDOR ONLINE    ·    " .. total .. " " .. etiqueta
    dxDrawCircle(sx(57), sy(42), math.max(3, sy(4)), 0, 360, tocolor(25, 200, 107, alpha), tocolor(25, 200, 107, alpha), 12, 1, true)
    dxDrawText(texto, sx(74), sy(28), sx(520), sy(56), tocolor(183, 190, 200, alpha), 1, fuenteBold or "default-bold", "left", "center", true, false, true)
end

local function renderizar()
    if not panelVisible and panelProgress == 0 then
        removeEventHandler("onClientRender", root, renderizar)
        return
    end
    local ahora = getTickCount()
    panelProgress = interpolateBetween(panelProgress, 0, 0, panelVisible and 1 or 0, 0, 0, min(1, (ahora - panelTick) / 500), "Linear")
    if panelProgress == 0 and not panelVisible then
        removeEventHandler("onClientRender", root, renderizar)
        return
    end
    if not layout then return end
    showChat(false)
    local alpha = floor(255 * panelProgress)
    local sw, sh = guiGetScreenSize()
    if fondoLogin and isElement(fondoLogin) then
        dxDrawImage(0, 0, sw, sh, fondoLogin, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    end
    dxDrawImage(0, 0, sw, sh, "files/bg_shadow.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    dibujarLogoAnimado(sw, sh, alpha)
    for _, img in ipairs(layout.images) do
        if shown(img) and img.name ~= "auth_bg" and img.name ~= "stat_factions" and img.name ~= "brand_colombia" and img.name ~= "brand_reals" and img.name ~= "status_online" and img.name:sub(1, 4) ~= "tab_" then
            drawImage(resolveFile(img), img.x, img.y, img.w, img.h, alpha)
        end
    end
    for _, entry in ipairs(layout.texts) do
        if shown(entry) then
            drawFieldText(entry, alpha)
        end
    end
    dibujarDiscord(alpha)
    dibujarPestanas(alpha)
    dibujarEstadoOnline(alpha)
    drawAccounts(alpha)
    drawNotice(alpha)
end

local function clickAccount(cx, cy)
    if not dropdownCuentas.abierto or state.screen ~= "login" then return false end
    local cuentas = G_LoginRegisteredAccounts
    if not cuentas then return false end
    for i, cuenta in ipairs(cuentas) do
        local iy = DROP_Y + (i - 1) * DROP_H
        if hit(DROP_X, iy, DROP_W, DROP_H) then
            inputLoginUsuario.texto = cuenta
            inputLoginUsuario.caretPos = charLen(cuenta)
            dropdownCuentas.abierto = false
            focus = nil
            return true
        end
    end
    return false
end

function accionLogin()
    if not canSubmitAction(true) then return end
    limpiarFoco()
    local usuario = inputLoginUsuario.texto
    local password = inputLoginPassword.texto
    if not usuario or charLen(usuario) == 0 then
        mostrarNotificacion("error", "Login", "Por favor ingresa tu nombre de usuario.")
        return
    end
    if not password or charLen(password) == 0 then
        mostrarNotificacion("error", "Login", "Por favor ingresa tu contraseña.")
        return
    end
    if guardardatos then
        guardarCredenciales(usuario, password)
    elseif fileExists("@login_cache_v3.json") then
        fileDelete("@login_cache_v3.json")
    end
    lastActionTick = getTickCount()
    setActionBusy(true)
    triggerServerEvent("LoginPro->tryLogIn", resourceRoot, usuario, password)
end

function accionRegistro()
    if not canSubmitAction(true) then return end
    limpiarFoco()
    local usuario = inputRegistroUsuario.texto
    local password = inputRegistroPassword.texto
    local confirm = inputRegistroConfirm.texto
    if not usuario or charLen(usuario) < 3 then
        mostrarNotificacion("error", "Registro", "El usuario debe tener al menos 3 caracteres.")
        return
    end
    if not password or charLen(password) < 8 then
        mostrarNotificacion("error", "Registro", "La contraseña debe tener al menos 8 caracteres.")
        return
    end
    if password ~= confirm then
        mostrarNotificacion("error", "Registro", "Las contraseñas no coinciden.")
        return
    end
    lastActionTick = getTickCount()
    setActionBusy(true)
    triggerServerEvent("LoginPro->tryRegister", resourceRoot, usuario, password)
end

function accionRecuperar()
    if not canSubmitAction(true) then return end
    limpiarFoco()
    local usuario = inputRecuperarUsuario.texto
    local password = inputRecuperarPassword.texto
    if not usuario or charLen(usuario) == 0 then
        mostrarNotificacion("error", "Recuperar", "Por favor ingresa tu nombre de usuario.")
        return
    end
    if not password or charLen(password) < 8 then
        mostrarNotificacion("error", "Recuperar", "La nueva contraseña debe tener al menos 8 caracteres.")
        return
    end
    lastActionTick = getTickCount()
    setActionBusy(true)
    triggerServerEvent("LoginPro->tryRecover", resourceRoot, usuario, password)
end

local hudComponents = { "ammo", "area_name", "armour", "breath", "clock", "health", "money", "vehicle_name", "weapon", "radio", "wanted", "radar" }

function establecerHudVisible(visible)
    for _, comp in ipairs(hudComponents) do
        setPlayerHudComponentVisible(comp, visible)
    end
end

local function applyAuthChat(hidden)
    showChat(false)
    local crp = getResourceFromName("crp_chat")
    if crp and getResourceState(crp) == "running" and exports.crp_chat then
        if exports.crp_chat.syncAuthChatVisibility then
            exports.crp_chat:syncAuthChatVisibility()
        elseif exports.crp_chat.setCustomChatVisible then
            exports.crp_chat:setCustomChatVisible(not hidden)
        end
        showChat(false)
        return
    end
    showChat(not hidden)
end

function abrirPanel()
    if panelVisible then return end
    if not layout then
        outputChatBox("Colombia Reals: no se pudo leer layout.json del acceso.", 255, 80, 80, true)
        return
    end
    panelVisible = true
    panelTick = getTickCount()
    panelProgress = 0
    state.screen = "login"
    state.showPass = false
    limpiarFoco()
    setActionBusy(false)
    uiReady = false
    showCursor(true)
    guiSetInputEnabled(true)
    guiSetInputMode("no_binds")
    toggleAllControls(false)
    setElementData(localPlayer, "login:visible", true, false)
    applyAuthChat(true)
    establecerHudVisible(false)
    setElementAlpha(localPlayer, 0)
    inicializarRecursos()
    triggerServerEvent("LoginPro->requestAccounts", resourceRoot)
    iniciarMusica()
    local u, p = cargarCredenciales()
    if u then
        inputLoginUsuario.texto = u
        inputLoginUsuario.caretPos = charLen(u)
        G_LoginPreferredUsername = u
        guardardatos = true
    end
    if p then
        inputLoginPassword.texto = p
        inputLoginPassword.caretPos = charLen(p)
    end
    state.remember = guardardatos
    removeEventHandler("onClientRender", root, renderizar)
    addEventHandler("onClientRender", root, renderizar, true, "low")
    markUiReadySoon()
end

function cerrarPanel()
    if not panelVisible then return end
    panelVisible = false
    panelTick = getTickCount()
    notificacion.activa = false
    uiReady = false
    setActionBusy(false)
    showCursor(false)
    guiSetInputEnabled(false)
    guiSetInputMode("allow_binds")
    toggleAllControls(true)
    setElementData(localPlayer, "login:visible", false, false)
    applyAuthChat(true)
    establecerHudVisible(true)
    setElementAlpha(localPlayer, 255)
    setCameraTarget(localPlayer)
    limpiarFoco()
    detenerMusica()
    state.music = true
    setTimer(function()
        removeEventHandler("onClientRender", root, renderizar)
    end, 600, 1)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    inicializarRecursos()
    if not layout then
        outputChatBox("Colombia Reals: no se pudo leer layout.json del acceso.", 255, 80, 80, true)
    end
    if openFallbackTimer and isTimer(openFallbackTimer) then
        killTimer(openFallbackTimer)
    end
    openFallbackTimer = setTimer(function()
        openFallbackTimer = nil
        if panelVisible then return end
        if getElementData(localPlayer, "loggedin") then return end
        abrirPanel()
        fadeCamera(true, 0.6)
    end, 2200, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    showCursor(false)
    guiSetInputEnabled(false)
    guiSetInputMode("allow_binds")
    toggleAllControls(true)
    setElementData(localPlayer, "login:visible", false, false)
    applyAuthChat(true)
    establecerHudVisible(true)
    detenerMusica()
    destruirLogoAnimado()
    setActionBusy(false)
    if openFallbackTimer and isTimer(openFallbackTimer) then
        killTimer(openFallbackTimer)
    end
    openFallbackTimer = nil
end)

addEventHandler("LoginPro->showLoginPanel", root, function()
    if openFallbackTimer and isTimer(openFallbackTimer) then
        killTimer(openFallbackTimer)
        openFallbackTimer = nil
    end
    inicializarRecursos()
    if not panelVisible then
        abrirPanel()
    else
        markUiReadySoon()
    end
    applyAuthChat(true)
end)

addEventHandler("onDestroyLoginPanel", root, function()
    cerrarPanel()
    applyAuthChat(true)
end)

addEventHandler("onClientClick", root, function(button, press, cx, cy)
    if not panelVisible or not layout or button ~= "left" or press ~= "down" then return end
    if copiarDiscord() then return end
    if clickAccount(cx, cy) then return end
    for index = #layout.images, 1, -1 do
        local img = layout.images[index]
        if shown(img) and img.action ~= "" and hit(img.x, img.y, img.w, img.h) then
            runAction(img)
            return
        end
    end
    limpiarFoco()
end)

addEventHandler("onClientCharacter", root, function(char)
    if not panelVisible or not focus then return end
    local box = fieldBox(focus)
    if not box then return end
    local maxLen = box.maxLen or 32
    if charLen(box.texto) >= maxLen then return end
    local antes = utf8.sub(box.texto, 1, box.caretPos or 0)
    local despues = utf8.sub(box.texto, (box.caretPos or 0) + 1)
    box.texto = antes .. char .. despues
    box.caretPos = (box.caretPos or 0) + 1
end)

addEventHandler("onClientKey", root, function(key, press)
    if not panelVisible or not press then return end
    if not focus then return end
    local box = fieldBox(focus)
    if not box then return end
    if key == "backspace" then
        if (box.caretPos or 0) > 0 then
            local antes = utf8.sub(box.texto, 1, box.caretPos - 1)
            local despues = utf8.sub(box.texto, box.caretPos + 1)
            box.texto = antes .. despues
            box.caretPos = box.caretPos - 1
        end
        cancelEvent()
    elseif key == "arrow_l" then
        box.caretPos = max(0, (box.caretPos or 0) - 1)
        cancelEvent()
    elseif key == "arrow_r" then
        box.caretPos = min(charLen(box.texto), (box.caretPos or 0) + 1)
        cancelEvent()
    elseif key == "enter" then
        submitScreen()
        cancelEvent()
    elseif key == "escape" then
        limpiarFoco()
        cancelEvent()
    end
end)

addEvent("players:loginResult", true)
addEventHandler("players:loginResult", localPlayer, function(code)
    setActionBusy(false)
    if code == 1 then
        mostrarNotificacion("error", "Login", "Usuario o contraseña incorrectos.")
    elseif code == 2 then
        mostrarNotificacion("error", "Login", "Esta cuenta se encuentra baneada.")
    elseif code == 3 then
        mostrarNotificacion("error", "Login", "La cuenta necesita ser activada, contacta a un administrador.")
    elseif code == 4 then
        mostrarNotificacion("error", "Login", "Error desconocido, contacta a un administrador o intentalo de nuevo.")
    elseif code == 5 then
        mostrarNotificacion("error", "Login", "Esta cuenta ya se encuentra conectada.")
    elseif code == 6 then
        mostrarNotificacion("error", "Login", "Esta cuenta esta desactivada.")
    end
end)

addEvent("players:registrationResult", true)
addEventHandler("players:registrationResult", localPlayer, function(code)
    setActionBusy(false)
    if code == 0 then
        mostrarNotificacion("success", "Registro", "Cuenta creada con exito, ahora puedes iniciar sesion.")
        inputLoginUsuario.texto = inputRegistroUsuario.texto
        inputLoginUsuario.caretPos = charLen(inputRegistroUsuario.texto)
        setScreen("login")
    elseif code == 1 then
        mostrarNotificacion("error", "Registro", "Error desconocido, contacta a un administrador o intentalo de nuevo.")
    elseif code == 2 then
        mostrarNotificacion("error", "Registro", "El registro esta desactivado, contacta a un administrador.")
    elseif code == 3 then
        mostrarNotificacion("error", "Registro", "El nombre de usuario ya esta en uso.")
    elseif code == 4 then
        mostrarNotificacion("error", "Registro", "Error al crear la cuenta, contacta a un administrador.")
    elseif code == 5 then
        mostrarNotificacion("error", "Registro", "Solo se permite una cuenta por serial.")
    elseif code == 6 then
        mostrarNotificacion("error", "Registro", "Solo se permiten dos cuentas por IP.")
    end
end)

addEvent("LoginPro->recoverNotify", true)
addEvent("LoginPro->receiveAccounts", true)

addEventHandler("LoginPro->receiveAccounts", resourceRoot, function(accounts)
    if type(accounts) ~= "table" then accounts = {} end
    G_LoginRegisteredAccounts = accounts
    if G_LoginPreferredUsername then
        local encontrado = false
        for _, acc in ipairs(accounts) do
            if acc == G_LoginPreferredUsername then
                encontrado = true
                break
            end
        end
        if encontrado then
            inputLoginUsuario.texto = G_LoginPreferredUsername
            inputLoginUsuario.caretPos = charLen(G_LoginPreferredUsername)
            inputRecuperarUsuario.texto = G_LoginPreferredUsername
            inputRecuperarUsuario.caretPos = charLen(G_LoginPreferredUsername)
        end
    end
end)

addEventHandler("LoginPro->recoverNotify", resourceRoot, function(tipo, titulo, mensaje, loginUsername)
    setActionBusy(false)
    if type(tipo) ~= "string" or type(titulo) ~= "string" or type(mensaje) ~= "string" then return end
    mostrarNotificacion(tipo, titulo, mensaje)
    if tipo == "success" and type(loginUsername) == "string" and loginUsername ~= "" then
        inputLoginUsuario.texto = loginUsername
        inputLoginUsuario.caretPos = charLen(loginUsername)
        setScreen("login")
    end
end)

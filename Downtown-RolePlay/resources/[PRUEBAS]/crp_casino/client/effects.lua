--[[ crp_casino — Partículas, flash y shake ]]
CasinoFX = {}

local particles = {}
local flashes = {}
local winBursts = {}
local shake = { untilTick = 0, power = 0 }

local CONFETTI = {
    tocolor(212, 175, 55, 255),
    tocolor(46, 170, 110, 255),
    tocolor(206, 58, 58, 255),
    tocolor(245, 245, 240, 255),
    tocolor(80, 160, 255, 255),
}

local function withAlpha(color, alpha)
    return tocolor(
        bitExtract(color, 16, 8),
        bitExtract(color, 8, 8),
        bitExtract(color, 0, 8),
        alpha
    )
end

function CasinoFX.shake(ms, power)
    shake.untilTick = getTickCount() + (ms or 350)
    shake.power = power or 6
end

function CasinoFX.getShakeOffset()
    if getTickCount() >= shake.untilTick then
        return 0, 0
    end
    local p = shake.power
    return (math.random() - 0.5) * p * 2, (math.random() - 0.5) * p * 2
end

function CasinoFX.flash(color, ms)
    flashes[#flashes + 1] = {
        color = color or tocolor(212, 175, 55, 120),
        born = getTickCount(),
        life = ms or 420,
    }
end

function CasinoFX.spawnConfetti(cx, cy, count, sx, sy)
    sx = sx or 1
    sy = sy or 1
    for _ = 1, (count or 40) do
        particles[#particles + 1] = {
            x = cx, y = cy,
            vx = (math.random() - 0.5) * 14 * sx,
            vy = (math.random() * -1 - 0.4) * 14 * sy,
            g = 0.55 * sy,
            life = 0,
            max = 900 + math.random(700),
            size = (6 + math.random() * 8) * sx,
            color = CONFETTI[math.random(#CONFETTI)],
            rot = math.random() * 360,
            vr = (math.random() - 0.5) * 20,
        }
    end
end

function CasinoFX.spawnSparks(cx, cy, count, tex, sx, sy)
    sx = sx or 1
    sy = sy or 1
    if not tex or not isElement(tex) then
        return
    end
    for _ = 1, (count or 12) do
        particles[#particles + 1] = {
            x = cx, y = cy,
            vx = (math.random() - 0.5) * 18 * sx,
            vy = (math.random() - 0.5) * 18 * sy,
            g = 0.2 * sy,
            life = 0,
            max = 500 + math.random(400),
            size = (10 + math.random() * 14) * sx,
            tex = tex,
            rot = math.random() * 360,
            vr = (math.random() - 0.5) * 30,
            isSpark = true,
        }
    end
end

function CasinoFX.spawnWinBurst(cx, cy, tex, sx, sy, lifeMs)
    if not tex or not isElement(tex) then
        return
    end

    sx = sx or 1
    winBursts[#winBursts + 1] = {
        cx = cx,
        cy = cy,
        tex = tex,
        born = getTickCount(),
        life = lifeMs or 680,
        maxSize = 150 * sx,
    }
end

function CasinoFX.update(dt, sx, sy)
    sx = sx or 1
    sy = sy or 1
    local now = getTickCount()

    for i = #flashes, 1, -1 do
        local f = flashes[i]
        if now - f.born > f.life then
            table.remove(flashes, i)
        end
    end

    for i = #particles, 1, -1 do
        local p = particles[i]
        p.life = p.life + dt
        if p.life > p.max then
            table.remove(particles, i)
        else
            p.vy = p.vy + p.g
            p.x = p.x + p.vx
            p.y = p.y + p.vy
            p.rot = p.rot + p.vr
            local a = math.floor(math.max(0, math.min(255, 255 * (1 - p.life / p.max))))
            if p.isSpark and p.tex and isElement(p.tex) then
                dxDrawImage(p.x, p.y, p.size, p.size, p.tex, p.rot, 0, 0, tocolor(255, 255, 255, a))
            else
                dxDrawRectangle(p.x, p.y, p.size, p.size * 0.5, withAlpha(p.color, a))
            end
        end
    end

    for i = #winBursts, 1, -1 do
        local b = winBursts[i]
        local elapsed = now - b.born
        local t = elapsed / b.life
        if t >= 1 then
            table.remove(winBursts, i)
        else
            local scale = 0.25 + getEasingValue(t, "OutQuad") * 1.05
            local alpha = math.floor(255 * (1 - getEasingValue(t, "InQuad")))
            if alpha > 0 then
                local size = b.maxSize * scale
                dxDrawImage(
                    b.cx - size * 0.5, b.cy - size * 0.5,
                    size, size,
                    b.tex,
                    t * 42,
                    0, 0,
                    tocolor(255, 255, 255, alpha)
                )
            end
        end
    end
end

function CasinoFX.drawFlashes()
    local now = getTickCount()
    for _, f in ipairs(flashes) do
        local t = (now - f.born) / f.life
        local a = math.floor(160 * (1 - t))
        if a > 0 then
            local sw, sh = guiGetScreenSize()
            dxDrawRectangle(0, 0, sw, sh, withAlpha(f.color, a))
        end
    end
end

function CasinoFX.clear()
    particles = {}
    flashes = {}
    winBursts = {}
    shake.untilTick = 0
end

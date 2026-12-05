# Genera barras HUD con 'tapa' roja superior (estilo referencia).
# Uso: python tools/gen_hud_bgs_topglow.py

from PIL import Image, ImageDraw, ImageFilter, ImageChops
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "images"
OUT.mkdir(parents=True, exist_ok=True)


def rounded_mask(w, h, r):
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle((0, 0, w - 1, h - 1), radius=r, fill=255)
    return m


def make_bar(w, h=42, r=10):
    scale = 3
    W, H, R = w * scale, h * scale, r * scale

    mask = rounded_mask(W, H, R)

    # Cuerpo carbón (más cálido arriba)
    grad = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grad)
    for y in range(H):
        t = y / max(1, H - 1)
        rr = int(22 + (8 - 22) * t)
        gg = int(14 + (8 - 14) * t)
        bb = int(16 + (10 - 16) * t)
        aa = int(236 + (210 - 236) * t)
        gd.line([(0, y), (W, y)], fill=(rr, gg, bb, aa))
    body = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    body.paste(grad, (0, 0))
    body.putalpha(mask)

    # Glow / tapa roja superior
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    glow_h = int(H * 0.48)
    for y in range(glow_h):
        t = y / max(1, glow_h - 1)
        a = int(175 * ((1 - t) ** 1.55))
        if y < max(2, scale):
            a = min(255, int(a * 1.4 + 50))
        gdraw.line([(0, y), (W, y)], fill=(255, 28, 28, a))
    ga = ImageChops.multiply(glow.split()[-1], mask)
    glow.putalpha(ga)
    glow = glow.filter(ImageFilter.GaussianBlur(radius=max(1.2, scale * 1.0)))
    ga = ImageChops.multiply(glow.split()[-1], mask)
    glow.putalpha(ga)

    # Borde rojo con más fuerza arriba (como la referencia)
    rim = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rim)
    rim_th = max(2, scale)
    rd.rounded_rectangle(
        (rim_th // 2, rim_th // 2, W - 1 - rim_th // 2, H - 1 - rim_th // 2),
        radius=max(1, R - rim_th // 2),
        outline=(255, 30, 30, 255),
        width=rim_th,
    )
    fade = Image.new("L", (W, H), 0)
    fd = ImageDraw.Draw(fade)
    for y in range(H):
        t = y / max(1, H - 1)
        if t < 0.16:
            a = 255
        elif t < 0.5:
            a = int(255 - (t - 0.16) / 0.34 * 100)
        else:
            a = int(155 - (t - 0.5) / 0.5 * 50)
        fd.line([(0, y), (W, y)], fill=max(70, a))
    ra = ImageChops.multiply(rim.split()[-1], fade)
    rim.putalpha(ra)

    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out = Image.alpha_composite(out, body)
    out = Image.alpha_composite(out, glow)
    out = Image.alpha_composite(out, rim)
    return out.resize((w, h), Image.Resampling.LANCZOS)


def make_voice_bar(w, h=42, r=10, active=False):
    """VOZ idle=blanco | activo=rojo (contraste claro)."""
    scale = 3
    W, H, R = w * scale, h * scale, r * scale
    mask = rounded_mask(W, H, R)

    if active:
        fill = (220, 20, 20, 245)
        border = (255, 90, 90, 240)
        glow_rgb = (255, 255, 255)
        glow_a = 70
    else:
        fill = (245, 245, 248, 245)
        border = (220, 220, 225, 230)
        glow_rgb = (255, 255, 255)
        glow_a = 35

    body = Image.new("RGBA", (W, H), fill)
    body.putalpha(mask)

    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    for y in range(int(H * 0.28)):
        t = y / max(1, int(H * 0.28) - 1)
        a = int(glow_a * ((1 - t) ** 1.4))
        gdraw.line([(0, y), (W, y)], fill=(glow_rgb[0], glow_rgb[1], glow_rgb[2], a))
    ga = ImageChops.multiply(glow.split()[-1], mask)
    glow.putalpha(ga)

    rim = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rim)
    th = max(2, scale)
    rd.rounded_rectangle(
        (th // 2, th // 2, W - 1 - th // 2, H - 1 - th // 2),
        radius=max(1, R - th // 2),
        outline=border,
        width=th,
    )

    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out = Image.alpha_composite(out, body)
    out = Image.alpha_composite(out, glow)
    out = Image.alpha_composite(out, rim)
    return out.resize((w, h), Image.Resampling.LANCZOS)


def main():
    assets = [
        ("bg_fecha.png", 250, 42, "red"),
        ("bg_banco.png", 165, 42, "red"),
        ("bg_dinero.png", 175, 42, "red"),
        ("bg_id.png", 100, 42, "red"),
        ("bg_voz.png", 165, 42, "voice"),
        ("bg_voz_on.png", 165, 42, "voice_on"),
        ("base_info.png", 35, 35, "red"),
    ]
    for name, w, h, style in assets:
        r = 10 if h >= 40 else 9
        if style == "voice":
            im = make_voice_bar(w, h, r, active=False)
        elif style == "voice_on":
            im = make_voice_bar(w, h, r, active=True)
        else:
            im = make_bar(w, h, r)
        im.save(OUT / name)
        print("OK %-18s %sx%s  [%s]" % (name, im.size[0], im.size[1], style))
    print("OUT:", OUT)


if __name__ == "__main__":
    main()

# Genera fondos del HUD (crp_hud_avanzado) con paleta Reals / velocimetro-V2.
# Uso: python tools/gen_hud_bgs.py
#
# Paleta:
#   Fondo velocímetro  rgb(15,15,15) ≈ #0F0F0F
#   Rojo Reals         #DC1414
#   Paneles oscuros    #16161A / #0E0E10

import json
import time
import urllib.request
from pathlib import Path

API = "http://localhost:3000/api/render"
OUT = Path(__file__).resolve().parents[1] / "assets" / "images"
OUT.mkdir(parents=True, exist_ok=True)


def radius_all(r):
    return {
        "enabled": True,
        "topLeft": r,
        "topRight": r,
        "bottomLeft": r,
        "bottomRight": r,
    }


def render(name, payload):
    payload = dict(payload)
    payload.setdefault("format", "png")
    payload.setdefault("response", "stream")
    payload.setdefault("noCache", True)
    req = urllib.request.Request(
        API,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=90) as resp:
        data = resp.read()
        w = resp.headers.get("X-Image-Width")
        h = resp.headers.get("X-Image-Height")
    if not data.startswith(b"\x89PNG"):
        raise RuntimeError("%s: no PNG -> %r" % (name, data[:180]))
    (OUT / name).write_bytes(data)
    print("OK %-22s %6d B  %sx%s" % (name, len(data), w or "?", h or "?"))


def bar_payload(width, height=42, accent="#FF1E1E"):
    """
    Barra info estilo referencia:
    cuerpo carbón + tapa roja arriba (API local: solo gradient/border/radius).
    """
    return {
        "width": width,
        "height": height,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 180,
                "stops": [
                    {"offset": 0, "color": accent, "opacity": 0.88},
                    {"offset": 0.1, "color": "#2A1418", "opacity": 0.96},
                    {"offset": 0.28, "color": "#141416", "opacity": 0.94},
                    {"offset": 1, "color": "#0A0A0C", "opacity": 0.92},
                ],
            }
        },
        "border": {
            "enabled": True,
            "size": 2,
            "color": accent,
            "opacity": 0.95,
        },
        "radius": radius_all(10),
    }


def chip_payload(size=35, accent="#FF1E1E"):
    """Chip base_info con el mismo glow rojo superior."""
    return {
        "width": size,
        "height": size,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 180,
                "stops": [
                    {"offset": 0, "color": accent, "opacity": 0.82},
                    {"offset": 0.18, "color": "#2A1418", "opacity": 0.96},
                    {"offset": 0.4, "color": "#141416", "opacity": 0.96},
                    {"offset": 1, "color": "#0C0C0E", "opacity": 0.96},
                ],
            }
        },
        "border": {
            "enabled": True,
            "size": 2,
            "color": accent,
            "opacity": 0.9,
        },
        "radius": radius_all(10),
    }


def voice_idle_payload(width=165, height=42):
    """VOZ apagado: mismo estilo oscuro que el resto del HUD."""
    return bar_payload(width, height, accent="#FF1E1E")


def voice_active_payload(width=165, height=42):
    """VOZ activo (Z): fondo rojo sólido que destaca, texto blanco encima."""
    return {
        "width": width,
        "height": height,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 145,
                "stops": [
                    {"offset": 0, "color": "#FF3A3A", "opacity": 0.98},
                    {"offset": 0.4, "color": "#DC1414", "opacity": 0.98},
                    {"offset": 1, "color": "#8F0A0A", "opacity": 0.98},
                ],
            }
        },
        "border": {
            "enabled": True,
            "size": 2,
            "color": "#FF6B6B",
            "opacity": 0.85,
        },
        "radius": radius_all(10),
    }


ASSETS = [
    ("bg_fecha.png", bar_payload(250)),
    ("bg_banco.png", bar_payload(165)),
    ("bg_dinero.png", bar_payload(175)),
    ("bg_id.png", bar_payload(100)),
    ("bg_voz.png", voice_idle_payload(165)),
    ("bg_voz_on.png", voice_active_payload(165)),
    ("base_info.png", chip_payload(35)),
]


def main():
    print("API:", API)
    print("OUT:", OUT)
    for name, payload in ASSETS:
        render(name, payload)
        time.sleep(0.08)
    print("Listo.")


if __name__ == "__main__":
    main()

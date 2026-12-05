# Genera UI crp_isla_cossi_aptos — paleta mansion_guette
# Uso: py tools/gen_ui.py
import json
import math
import urllib.error
import urllib.request
from pathlib import Path

API = "http://127.0.0.1:3000/api/render"
OUT = Path(__file__).resolve().parents[1] / "assets" / "ui"
OUT.mkdir(parents=True, exist_ok=True)

PANEL_W = 580
PANEL_H = 760
MODAL_W = 520
MODAL_H = 460
BUY_W = 500
BUY_H = 340
PAD = 28
HEADER_H = 76
INPUT_H = 56
BTN_H = 44
BTN_GAP = 12
ROW_H = 48

ACCENT = "#c41e24"
ACCENT_MID = "#a3161c"
ACCENT_DARK = "#8b1218"

INNER_W = PANEL_W - PAD * 2
BTN_W = math.floor((INNER_W - BTN_GAP) / 2)


def radius_all(r):
    return {
        "enabled": True,
        "topLeft": r,
        "topRight": r,
        "bottomLeft": r,
        "bottomRight": r,
    }


def gloss_overlay(opacity_top=0.04):
    return {
        "gradient": {
            "type": "linear",
            "angle": 180,
            "stops": [
                {"offset": 0, "color": "#ffffff", "opacity": opacity_top},
                {"offset": 0.25, "color": "#ffffff", "opacity": 0},
            ],
        }
    }


def post_render(payload):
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
    if not data.startswith(b"\x89PNG"):
        raise RuntimeError("Respuesta no PNG: %s" % data[:120])
    return data


def save(name, payload):
    path = OUT / name
    path.write_bytes(post_render(payload))
    print("OK", name, path.stat().st_size, "bytes")


def payload_panel(w, h):
    return {
        "width": w,
        "height": h,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 180,
                "stops": [
                    {"offset": 0, "color": "#161922"},
                    {"offset": 0.45, "color": "#11141c"},
                    {"offset": 1, "color": "#0b0d12"},
                ],
            }
        },
        "border": {"enabled": True, "size": 1, "color": "#3f4654", "opacity": 0.95},
        "radius": radius_all(18),
        "overlay": gloss_overlay(0.04),
    }


def payload_header():
    # Sin texto: el título lo dibuja el cliente (evita solapamientos).
    return {
        "width": PANEL_W,
        "height": HEADER_H,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 95,
                "stops": [
                    {"offset": 0, "color": ACCENT},
                    {"offset": 0.55, "color": ACCENT_MID},
                    {"offset": 1, "color": ACCENT_DARK},
                ],
            }
        },
        "radius": {
            "enabled": True,
            "topLeft": 17,
            "topRight": 17,
            "bottomLeft": 0,
            "bottomRight": 0,
        },
        "overlay": {
            "gradient": {
                "type": "linear",
                "angle": 180,
                "stops": [
                    {"offset": 0, "color": "#ffffff", "opacity": 0.18},
                    {"offset": 0.45, "color": "#ffffff", "opacity": 0},
                ],
            }
        },
    }


def payload_input(focused):
    return {
        "width": INNER_W,
        "height": INPUT_H,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 180,
                "stops": [
                    {"offset": 0, "color": "#0d1017"},
                    {"offset": 1, "color": "#07090e"},
                ],
            }
        },
        "border": {
            "enabled": True,
            "size": 2 if focused else 1,
            "color": ACCENT if focused else "#4b5563",
            "opacity": 0.95 if focused else 0.75,
        },
        "radius": radius_all(12),
        "overlay": {
            "gradient": {
                "type": "linear",
                "angle": 180,
                "stops": [
                    {"offset": 0, "color": "#ffffff", "opacity": 0.05},
                    {"offset": 0.12, "color": "#ffffff", "opacity": 0},
                ],
            }
        },
    }


def payload_btn_primary(hot):
    return {
        "width": BTN_W,
        "height": BTN_H,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 90,
                "stops": [
                    {"offset": 0, "color": "#ef5350" if hot else "#d62828"},
                    {"offset": 1, "color": "#c62828" if hot else "#9b1c1c"},
                ],
            }
        },
        "border": {"enabled": True, "size": 1, "color": "#ffffff", "opacity": 0.28 if hot else 0.18},
        "radius": radius_all(11),
    }


def payload_btn_secondary(hot):
    return {
        "width": BTN_W,
        "height": BTN_H,
        "background": {"color": "#252b38" if hot else "#1a1f2a", "opacity": 0.96},
        "border": {
            "enabled": True,
            "size": 1,
            "color": "#94a3b8" if hot else "#64748b",
            "opacity": 0.85 if hot else 0.55,
        },
        "radius": radius_all(11),
    }


def payload_btn_floor(hot):
    return {
        "width": 108,
        "height": 38,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 90 if hot else 180,
                "stops": (
                    [
                        {"offset": 0, "color": "#ef5350" if hot else "#d62828"},
                        {"offset": 1, "color": "#9b1c1c"},
                    ]
                    if hot
                    else [
                        {"offset": 0, "color": "#1a1f2a"},
                        {"offset": 1, "color": "#12161f"},
                    ]
                ),
            }
        },
        "border": {
            "enabled": True,
            "size": 1,
            "color": ACCENT if hot else "#3f4654",
            "opacity": 0.9 if hot else 0.7,
        },
        "radius": radius_all(9),
    }


def payload_row():
    return {
        "width": INNER_W,
        "height": ROW_H,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 90,
                "stops": [
                    {"offset": 0, "color": "#151922"},
                    {"offset": 1, "color": "#0f1218"},
                ],
            }
        },
        "border": {"enabled": True, "size": 1, "color": "#2d3748", "opacity": 0.75},
        "radius": radius_all(10),
    }


def payload_hint_bar():
    return {
        "width": 520,
        "height": 48,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 180,
                "stops": [
                    {"offset": 0, "color": "#161922"},
                    {"offset": 1, "color": "#0b0d12"},
                ],
            }
        },
        "border": {"enabled": True, "size": 1, "color": "#3f4654", "opacity": 0.92},
        "radius": radius_all(14),
        "overlay": gloss_overlay(0.05),
    }


def payload_hint_key():
    return {
        "width": 40,
        "height": 36,
        "background": {
            "gradient": {
                "type": "linear",
                "angle": 90,
                "stops": [
                    {"offset": 0, "color": "#ef5350"},
                    {"offset": 1, "color": "#9b1c1c"},
                ],
            }
        },
        "border": {"enabled": True, "size": 1, "color": "#ffffff", "opacity": 0.2},
        "radius": radius_all(10),
        "overlay": gloss_overlay(0.16),
    }


def main():
    save("panel_frame.png", payload_panel(PANEL_W, PANEL_H))
    save("modal_frame.png", payload_panel(MODAL_W, MODAL_H))
    save("buy_modal.png", payload_panel(BUY_W, BUY_H))
    save("header_bar.png", payload_header())
    save("input_bg.png", payload_input(False))
    save("input_focus.png", payload_input(True))
    save("btn_primary.png", payload_btn_primary(False))
    save("btn_primary_hot.png", payload_btn_primary(True))
    save("btn_secondary.png", payload_btn_secondary(False))
    save("btn_secondary_hot.png", payload_btn_secondary(True))
    save("btn_floor.png", payload_btn_floor(False))
    save("btn_floor_hot.png", payload_btn_floor(True))
    save("row_card.png", payload_row())
    save("hint_bar.png", payload_hint_bar())
    save("hint_key.png", payload_hint_key())
    print("Listo:", OUT)


if __name__ == "__main__":
    try:
        main()
    except urllib.error.URLError as e:
        raise SystemExit("API no disponible en %s — enciende el servidor render primero.\n%s" % (API, e))

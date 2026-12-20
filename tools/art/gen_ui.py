"""UI Theme 资产：九宫格面板 / 按钮四态 / HUD 小图标（随光照预设换色）。"""

import presets

from style import (INK, CREAM, CREAM_SHADE, GOLD, GOLD_LIGHT, GOLD_DEEP,
                   AMBER, EMBER, SPARK, IRON, IRON_DEEP, GREEN, GREEN_DEEP,
                   PURPLE, PURPLE_DEEP, PINK, RED, WOOD, WOOD_DARK,
                   Doc, path, circle, ellipse, poly, line, glow_def, linear_def,
                   radial_def, glow_ellipse, sparkle, ground_shadow)


def _shade(color: str, factor: float) -> str:
    value = color.lstrip("#")
    r, g, b = (int(value[i:i + 2], 16) for i in (0, 2, 4))
    return "#%02X%02X%02X" % (min(255, int(r * factor)), min(255, int(g * factor)),
                              min(255, int(b * factor)))


def panel_dark(preset: str = "daylight") -> str:
    ui = presets.get(preset)["ui"]
    doc = Doc(96, 96)
    doc.defs_add(linear_def("panel_fill", [(0, _shade(ui["panelBg"], 1.12), 0.96),
                                           (1, _shade(ui["panelBg"], 0.82), 0.96)]))
    doc.add(f'<rect x="3" y="3" width="90" height="90" rx="21" fill="url(#panel_fill)" '
            f'stroke="{ui["panelBorder"]}" stroke-width="3"/>')
    doc.add(path("M12,26 C14,14 26,9 44,9 L64,9", "none", ui["text"], 2, 0.32))
    doc.add(path("M12,70 C12,82 22,87 34,87", "none", "#000000", 3, 0.3))
    return doc.render()


def button(state: str, preset: str = "daylight") -> str:
    ui = presets.get(preset)["ui"]
    fill, border, gloss = {
        "normal": (ui["button"], ui["buttonBorder"], 0.18),
        "hover": (ui["buttonHover"], ui["buttonBorderHover"], 0.3),
        "pressed": (ui["buttonPressed"], ui["buttonBorderHover"], 0.1),
        "disabled": (ui["buttonDisabled"], ui["buttonBorderDisabled"], 0.06),
    }[state]
    doc = Doc(96, 48)
    doc.defs_add(linear_def("btn", [(0, _shade(fill, 1.14), 1),
                                    (1, _shade(fill, 0.8), 0.98)]))
    doc.add(f'<rect x="2" y="2" width="92" height="44" rx="15" fill="url(#btn)" '
            f'stroke="{border}" stroke-width="3"/>')
    doc.add(path("M13,13 C17,8 27,7 40,7 L56,7", "none", "#FFFFFF", 2.5, gloss))
    if state == "pressed":
        doc.add(f'<rect x="5" y="5" width="86" height="38" rx="12" fill="#000000" '
                'opacity="0.18"/>')
    if state == "disabled":
        doc.add(f'<rect x="2" y="2" width="92" height="44" rx="15" fill="#0D0A12" '
                'opacity="0.25"/>')
    return doc.render()


def _feather(doc: Doc, cx: float, cy: float, scale: float, tint: str = GOLD) -> None:
    doc.add(f'<g transform="translate({cx} {cy}) scale({scale}) translate(-32 -32)">')
    doc.add(path("M32,56 C22,44 24,24 38,12 C50,2 58,4 58,4 "
                 "C58,16 54,34 42,46 C38,50 34,54 32,56 Z", tint, INK, 4))
    doc.add(path("M32,56 C34,40 42,24 54,10", "none", INK, 3, 0.55))
    doc.add(path("M30,58 L24,66", "none", INK, 4))
    doc.add(path("M38,20 C44,16 50,12 54,8", "none", "#FFF6D2", 3, 0.6))
    doc.add("</g>")


def icon(name: str) -> str:
    if name in ("sound_on", "sound_off"):
        doc = Doc(48, 48)
        doc.add(path("M8,18 L16,18 L26,10 L26,38 L16,30 L8,30 Z", CREAM, INK, 3.5))
        if name == "sound_on":
            doc.add(path("M31,17 C36,21 36,28 31,32", "none", GOLD, 3.5))
            doc.add(path("M36,12 C45,20 45,30 36,38", "none", GOLD_LIGHT, 3, 0.85))
        else:
            doc.add(line(32, 18, 43, 31, RED, 4))
            doc.add(line(43, 18, 32, 31, RED, 4))
        return doc.render()

    doc = Doc(64, 64)
    doc.defs_add(glow_def("glow", GOLD, 0.3))
    doc.add(glow_ellipse(32, 34, 30, 28, "glow", 0.6))

    if name == "feather":
        _feather(doc, 32, 33, 0.95, GOLD)
        doc.add(sparkle(50, 16, 7, "#FFF6C8"))
        doc.add(circle(44, 44, 2.5, GOLD_LIGHT))

    elif name == "clock":
        doc.add(circle(32, 34, 22, "#3A2C44", INK, 4))
        doc.add(circle(32, 34, 17, CREAM, INK, 3))
        doc.add(circle(32, 34, 14, "none", GOLD_DEEP, 2, 0.5))
        doc.add(line(32, 34, 32, 22, INK, 4))
        doc.add(line(32, 34, 41, 38, INK, 4))
        doc.add(circle(32, 34, 3, GOLD, INK, 2))
        doc.add(path("M22,10 L42,10", "none", GOLD, 4))

    elif name == "nest":
        for i in range(3):
            doc.add(path(f"M10,{40 + i * 7} C20,{52 + i * 7} 46,{52 + i * 7} 54,{40 + i * 7}",
                         "none", WOOD, 6 - i * 0.8, 0.95 - i * 0.12))
        doc.add(path("M32,18 C30,12 21,12 21,20 C21,27 32,34 32,34 "
                     "C32,34 43,27 43,20 C43,12 34,12 32,18 Z", RED, INK, 3.5))
        doc.add(path("M26,22 C26,18 29,17 31,19", "none", "#FFB0A0", 3, 0.85))
        doc.add(path("M18,44 C26,50 40,50 48,44", "none", WOOD_DARK, 3, 0.6))

    elif name == "hammer":
        doc.add(f'<g transform="rotate(-36 32 36)">')
        doc.add(line(32, 54, 32, 26, INK, 12))
        doc.add(line(32, 54, 32, 26, WOOD, 6))
        doc.add(f'<rect x="18" y="10" width="30" height="22" rx="5" fill="{IRON}" '
                f'stroke="{INK}" stroke-width="4"/>')
        doc.add(f'<rect x="23" y="14" width="20" height="6" rx="3" fill="#E8F0FB" '
                'opacity="0.65"/>')
        doc.add("</g>")
        doc.add(sparkle(50, 18, 6, "#FFE6A8"))

    elif name == "egg":
        doc.add(ellipse(32, 56, 22, 5, "#000000", opacity=0.2))
        doc.add(path("M32,10 C44,10 52,28 52,40 C52,52 43,58 32,58 "
                     "C21,58 12,52 12,40 C12,28 20,10 32,10 Z", CREAM, INK, 4))
        doc.add(path("M22,26 C25,20 29,16 33,16 C29,24 25,30 24,38 "
                     "C20,34 20,30 22,26 Z", "#FFFFFF", None, opacity=0.55))
        doc.add(sparkle(48, 20, 6, "#FFE6A8"))

    elif name == "lock":
        doc.add(path("M24,28 L24,22 C24,15 40,15 40,22 L40,28", "none", IRON, 5))
        doc.add(path("M18,28 L46,28 L46,52 L18,52 Z", "#4B4453", INK, 4))
        doc.add(circle(32, 38, 4, GOLD, INK, 2))
        doc.add(line(32, 41, 32, 47, GOLD_DEEP, 3))
    return doc.render()

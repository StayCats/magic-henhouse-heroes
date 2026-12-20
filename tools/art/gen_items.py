"""蛋 / 裂纹 / 掉落物 / 饲料 的矢量造型。"""

from style import (INK, CREAM, CREAM_SHADE, GOLD, GOLD_LIGHT, GOLD_DEEP,
                   AMBER, AMBER_DEEP, EMBER, EMBER_DEEP, SPARK, SPARK_DEEP,
                   IRON, IRON_DEEP, GREEN, GREEN_DEEP, PURPLE, PURPLE_DEEP,
                   PINK, RED, WOOD, WOOD_DARK, Doc, path, circle, ellipse, poly,
                   line, glow_def, linear_def, radial_def, glow_ellipse,
                   ground_shadow, sparkle)

EGG_OUTLINE = ("M64,14 C88,14 105,42 105,72 C105,100 87,116 64,116 "
               "C41,116 23,100 23,72 C23,42 40,14 64,14 Z")

EGG_KINDS = {
    "white": {"top": "#FFFDF4", "bottom": "#E4D6B8", "glow": "#FFE7B0"},
    "gold": {"top": "#FFECA8", "bottom": "#DFA63C", "glow": "#FFD45C"},
    "rainbow": {"top": "#F7B7D8", "bottom": "#A97BE0", "glow": "#E6B4FF"},
    "giant": {"top": "#D3BEF6", "bottom": "#7E5BC0", "glow": "#C79BF2"},
}


def egg(kind: str = "white") -> str:
    doc = Doc(128, 128)
    skin = EGG_KINDS[kind]
    doc.defs_add(glow_def("glow", skin["glow"], 0.4))
    doc.defs_add(linear_def("body", [(0, skin["top"], 1), (1, skin["bottom"], 1)],
                            x1=0.25, y1=0, x2=0.7, y2=1))
    doc.add(ellipse(64, 118, 44, 10, "#000000", opacity=0.26))
    doc.add(glow_ellipse(64, 96, 56, 34, "glow", 0.4))

    if kind == "giant":
        doc.add(ellipse(64, 68, 47, 55, "#000000", opacity=0.16))
    doc.add(path(EGG_OUTLINE, "url(#body)", INK, 4))
    # 底部暗面
    doc.add(path("M30,84 C38,104 50,112 64,112 C78,112 90,104 98,84 "
                 "C94,102 82,114 64,114 C46,114 34,102 30,84 Z",
                 skin["bottom"], None, opacity=0.55))
    # 高光
    doc.add(path("M46,30 C54,24 62,24 68,28 C56,34 48,46 46,58 C40,50 40,36 46,30 Z",
                 "#FFFFFF", None, opacity=0.55))

    if kind == "white":
        for cx, cy, r in ((78, 54, 3.2), (86, 76, 2.6), (54, 80, 2.4), (70, 92, 2)):
            doc.add(circle(cx, cy, r, "#D9C8A4", opacity=0.55))
        doc.add(path("M52,96 C60,100 68,100 76,96", "none", CREAM_SHADE, 3, 0.6))

    elif kind == "gold":
        doc.add(path("M34,72 C40,92 50,102 64,102 C78,102 88,92 94,72",
                     "none", GOLD_LIGHT, 4, 0.85))
        doc.add(sparkle(88, 38, 9, "#FFF6C8"))
        doc.add(sparkle(42, 50, 5.5, "#FFF6C8", 0.8))
        doc.add(circle(52, 40, 3, "#FFFFFF", opacity=0.85))

    elif kind == "rainbow":
        for i, color in enumerate(("#F6A6C8", "#FFE6A0", "#9BD8F5")):
            doc.add(path(f"M{38 + i * 4},84 C{44 + i * 4},98 {54 + i * 4},104 64,104 "
                         f"C{74 - i * 2},104 {82 - i * 2},96 {86 - i * 4},84",
                         "none", color, 3.5, 0.75))
        doc.add(sparkle(92, 44, 8, "#FFFFFF", 0.9))
        doc.add(sparkle(36, 62, 5, "#FFE6A0", 0.8))
        doc.add(circle(52, 42, 3.2, "#FFFFFF", opacity=0.85))

    else:  # giant
        doc.add(path("M28,66 C32,44 46,26 64,26 C82,26 96,44 100,66",
                     "none", GOLD_LIGHT, 5, 0.7))
        doc.add(path("M40,56 L48,40 L56,56 L64,38 L72,56 L80,40 L88,56",
                     "none", GOLD, 4, 0.85))
        doc.add(sparkle(96, 40, 9, "#FFF6C8"))
        doc.add(sparkle(30, 44, 6, "#FFF6C8", 0.75))
        for cx, cy, r in ((48, 88, 3), (70, 94, 2.6), (82, 76, 2.4)):
            doc.add(circle(cx, cy, r, GOLD_LIGHT, opacity=0.5))
    return doc.render()


def crack(level: int) -> str:
    """3 级裂纹叠加（128x128，透明底，与蛋轮廓同轴心）。"""
    doc = Doc(128, 128)
    doc.defs_add(glow_def("crackglow", "#FFC85C", 0.55))
    if level >= 3:
        doc.add(glow_ellipse(64, 66, 44, 40, "crackglow", 0.45))

    glow_w = 9 if level >= 3 else 6
    paths = {
        1: ["M78,26 L71,38 L79,45 L73,55"],
        2: ["M78,26 L71,38 L79,45 L73,55",
            "M90,38 L82,52 L91,62 L83,74 L88,86"],
        3: ["M78,26 L71,38 L79,45 L73,55",
            "M90,38 L82,52 L91,62 L83,74 L88,86",
            "M52,22 L59,36 L49,48 L57,60 L46,72 L52,88",
            "M59,36 L74,41", "M49,48 L34,44", "M57,60 L74,58"],
    }[min(level, 3)]

    if level >= 3:
        for d in paths:
            doc.add(path(d, "none", "#FFC85C", glow_w, 0.75))
    for d in paths:
        doc.add(path(d, "none", INK, 3.5 if level < 3 else 4))
    # 壳片缺口 / 火星
    if level >= 2:
        doc.add(poly([(84, 52), (94, 50), (92, 60), (85, 58)], INK, INK, 2))
        doc.add(poly([(86, 48), (95, 45), (94, 52)], "#FFF6D8", INK, 2.5))
    if level >= 3:
        doc.add(poly([(48, 74), (56, 70), (60, 78), (52, 84), (46, 80)], "#FFF6D8", INK, 2.5))

    outer = 5 if level >= 2 else 3
    for i, (cx, cy, r) in enumerate(((104, 44, 5), (22, 74, 4), (98, 92, 3.5))):
        if i < outer:
            doc.add(sparkle(cx, cy, r, GOLD_LIGHT, 0.85))
    return doc.render()


# ---------------------------------------------------------------------------
# 掉落物 96x96
# ---------------------------------------------------------------------------

def drop(material_id: str) -> str:
    doc = Doc(96, 96)
    palette = {
        "grain": ("#FFD45C", GOLD_LIGHT, GOLD_DEEP),
        "ember": ("#FF7B4A", EMBER, EMBER_DEEP),
        "spark": ("#7FC4F5", SPARK, SPARK_DEEP),
        "iron": ("#C7D3E4", IRON, IRON_DEEP),
    }[material_id]
    tint, light, dark = palette
    doc.defs_add(glow_def("glow", tint, 0.42))
    doc.defs_add(linear_def("mat", [(0, light, 1), (0.55, tint, 1), (1, dark, 1)],
                            x1=0.2, y1=0, x2=0.8, y2=1))
    doc.add(glow_ellipse(48, 50, 44, 40, "glow", 0.7))

    if material_id == "grain":
        doc.add(line(48, 84, 48, 34, GOLD_DEEP, 5))
        for cx, cy, rot in ((38, 40, -28), (58, 40, 28), (38, 56, -28), (58, 56, 28),
                            (40, 72, -24), (56, 72, 24)):
            doc.add(ellipse(cx, cy, 8, 12, "url(#mat)", INK, 3.5, rotate=rot))
        doc.add(ellipse(48, 26, 9, 14, "url(#mat)", INK, 3.5))
        doc.add(path("M30,78 C20,70 16,58 20,50 C30,56 34,66 33,76 Z", GREEN, INK, 3.5))
        doc.add(path("M64,80 C74,72 78,60 74,52 C64,58 61,68 62,78 Z", GREEN_DEEP, INK, 3.5))

    elif material_id == "ember":
        doc.add(poly([(48, 12), (72, 38), (64, 72), (48, 84), (32, 72), (24, 38)],
                     "url(#mat)", INK, 4))
        doc.add(poly([(48, 12), (48, 84), (32, 72), (24, 38)], "#000000", None, opacity=0.14))
        doc.add(path("M48,34 C58,44 60,56 54,64 C50,70 44,68 42,62 C36,54 42,46 48,34 Z",
                     "#FFE2A8", None, opacity=0.9))
        doc.add(path("M48,46 C52,52 52,58 48,62 C45,58 45,52 48,46 Z", "#FFFFFF", None,
                     opacity=0.85))

    elif material_id == "spark":
        doc.add(poly([(48, 12), (70, 36), (66, 72), (48, 84), (30, 72), (26, 36)],
                     "url(#mat)", INK, 4))
        doc.add(poly([(48, 12), (48, 84), (30, 72), (26, 36)], "#000000", None, opacity=0.12))
        doc.add(poly([(54, 26), (40, 52), (48, 52), (42, 72), (60, 46), (50, 46)],
                     "#FFF8CC", INK, 3))
        doc.add(line(32, 28, 38, 36, "#FFFFFF", 3, opacity=0.8))

    else:  # iron
        doc.add(poly([(24, 38), (66, 32), (78, 48), (70, 58), (28, 62), (16, 50)],
                     "url(#mat)", INK, 4))
        doc.add(poly([(28, 44), (64, 39), (72, 48), (66, 53), (30, 57), (22, 50)],
                     "#E8EFF9", None, opacity=0.55))
        doc.add(path("M22,58 L70,54 L74,70 L30,78 L18,68 Z", "#8B9BB2", INK, 4))
        doc.add(path("M26,64 L66,60 L68,68 L32,74 Z", "#B7C4D6", None, opacity=0.6))
        for cx, cy in ((34, 50), (50, 47), (62, 45)):
            doc.add(circle(cx, cy, 2.4, "#6E7E95", opacity=0.8))
        doc.add(sparkle(76, 24, 7, "#FFFFFF", 0.85))

    doc.add(sparkle(22, 24, 5.5, "#FFF6C8", 0.85))
    return doc.render()


# ---------------------------------------------------------------------------
# 饲料 96x96
# ---------------------------------------------------------------------------

def feed(recipe_id: str) -> str:
    doc = Doc(96, 96)
    palette = {
        "gold_corn": "#FFD45C",
        "armor_feed": "#9FB4CE",
        "fire_feed": "#FF7043",
        "double_yolk": "#F2D24B",
        "giant_egg": "#B79BE8",
        "rage_pill": "#F04A38",
    }[recipe_id]
    doc.defs_add(glow_def("glow", palette, 0.4))
    doc.add(glow_ellipse(48, 50, 44, 40, "glow", 0.65))

    if recipe_id == "gold_corn":
        doc.add(line(48, 84, 48, 26, GREEN_DEEP, 5))
        doc.add(ellipse(48, 46, 20, 30, GOLD, INK, 4))
        doc.add(path("M36,26 C42,22 54,22 60,26 C54,32 42,32 36,26 Z", GOLD_LIGHT, INK, 3))
        for row in range(4):
            for col in range(3):
                cx = 39 + col * 9 + (4 if row % 2 else 0)
                cy = 32 + row * 12
                doc.add(circle(cx, cy, 3.4, GOLD_LIGHT, GOLD_DEEP, 1.6))
        doc.add(path("M34,60 C18,54 12,38 18,28 C30,36 34,48 34,60 Z", GREEN, INK, 4))
        doc.add(path("M64,62 C80,56 86,40 80,30 C68,38 64,50 64,62 Z", GREEN_DEEP, INK, 4))
        doc.add(sparkle(76, 24, 7, "#FFF6C8"))

    elif recipe_id == "armor_feed":
        # 铁碗 + 铁盾：护甲饲料
        doc.add(line(28, 82, 24, 88, INK, 7))
        doc.add(line(68, 82, 72, 88, INK, 7))
        doc.add(path("M20,54 C20,76 32,86 48,86 C64,86 76,76 76,54 Z",
                     "#5C6B80", INK, 4))
        doc.add(path("M24,58 L72,58 L72,64 L24,64 Z", "#96A7BD", INK, 3))
        doc.add(path("M30,68 C34,76 42,80 48,80 C54,80 62,76 66,68 Z",
                     "#7D8EA5", None, opacity=0.7))
        doc.add(path("M48,24 C58,27 65,28 68,29 C68,46 62,58 48,66 "
                     "C34,58 28,46 28,29 C31,28 38,27 48,24 Z", "#C7D3E4", INK, 4))
        doc.add(path("M48,29 C55,31 60,32 63,33 C63,45 58,54 48,60 "
                     "C38,54 33,45 33,33 C36,32 41,31 48,29 Z", "#EAF1FB", None))
        doc.add(poly([(48, 35), (58, 46), (48, 57), (38, 46)], "#7FA0D2", INK, 2.5))
        doc.add(line(48, 44, 48, 52, GOLD, 2.5))
        doc.add(sparkle(78, 34, 6, "#FFFFFF", 0.8))

    elif recipe_id == "fire_feed":
        doc.add(path("M60,20 C68,14 80,18 82,28 C74,26 68,28 64,32 Z", GREEN_DEEP, INK, 3.5))
        doc.add(path("M62,28 C84,44 82,68 66,80 C54,90 38,86 32,74 "
                     "C26,62 34,48 44,40 C48,54 54,58 60,56 C64,46 62,36 62,28 Z",
                     EMBER, INK, 4))
        doc.add(path("M62,40 C74,52 72,66 62,72 C54,66 52,54 58,46 Z", "#FFD9A0", None,
                     opacity=0.85))
        doc.add(path("M26,66 C18,58 16,46 22,38 C30,46 32,58 30,66 Z", EMBER, INK, 3.5))
        doc.add(sparkle(24, 30, 7, "#FFE2A8"))
        doc.add(sparkle(80, 50, 5, "#FFE2A8", 0.8))

    elif recipe_id == "double_yolk":
        # 裂开的豆荚，两枚蛋黄
        doc.add(path("M18,54 C20,34 40,22 62,24 C82,26 90,42 84,56 "
                     "C76,72 52,80 34,72 C24,68 20,62 18,54 Z",
                     GREEN_DEEP, INK, 4))
        doc.add(path("M24,54 C26,38 42,29 60,30 C76,31 83,43 78,54 "
                     "C72,66 52,72 38,66 C30,62 25,58 24,54 Z",
                     "#CBE79A", INK, 3))
        doc.add(circle(43, 49, 14, "#FFF7D6", INK, 3))
        doc.add(circle(43, 49, 8, "#F7D34A"))
        doc.add(circle(40, 46, 3, "#FFFFFF", opacity=0.9))
        doc.add(circle(64, 54, 11.5, "#FFF7D6", INK, 3))
        doc.add(circle(64, 54, 6.5, "#F2C33B"))
        doc.add(circle(62, 52, 2.4, "#FFFFFF", opacity=0.9))
        doc.add(path("M22,60 C34,72 56,76 76,64 C68,80 40,82 26,72 Z",
                     GREEN, INK, 3.5))
        doc.add(path("M28,32 C26,24 30,16 38,12 C42,20 40,28 34,32 Z",
                     GREEN, INK, 3.5))
        doc.add(sparkle(78, 26, 6, "#FFF6C8"))

    elif recipe_id == "giant_egg":
        doc.add(ellipse(48, 52, 27, 32, PURPLE, INK, 4))
        doc.add(path("M26,64 C31,78 40,84 48,84 C58,84 68,76 71,62 "
                     "C67,76 59,82 48,82 C38,82 30,74 26,64 Z", "#8B63C4", None))
        doc.add(path("M36,34 C40,28 46,26 52,28 C44,34 38,44 37,54 C32,48 32,40 36,34 Z",
                     "#FFFFFF", None, opacity=0.4))
        for cx, cy, r in ((40, 62, 4), (58, 70, 3.2), (54, 48, 3)):
            doc.add(circle(cx, cy, r, GOLD_LIGHT, opacity=0.5))
        doc.add(path("M48,50 L48,22", "none", GOLD, 5))
        doc.add(poly([(48, 12), (60, 26), (36, 26)], GOLD, INK, 3.5))
        doc.add(sparkle(24, 34, 6, "#E6CCFF"))

    else:  # rage_pill
        doc.add('<g transform="rotate(-36 48 50)">')
        doc.add(f'<rect x="22" y="36" width="52" height="28" rx="14" fill="#7A2730" '
                f'stroke="{INK}" stroke-width="4"/>')
        doc.add(path("M36,36 L60,36 C67,36 72,41 72,46 L36,46 C30,46 26,42 26,37 Z",
                     EMBER, INK, 4))
        doc.add(line(26, 50, 70, 50, INK, 2.5, opacity=0.55))
        doc.add(path("M46,56 C42,50 46,44 52,42 C52,48 56,50 58,54 "
                     "C54,60 49,60 46,56 Z", "#FFD9A0", None, opacity=0.9))
        doc.add(path("M42,36 C48,30 56,30 60,34", "none", "#FFB08A", 3, 0.8))
        doc.add("</g>")
        doc.add(sparkle(24, 30, 7, "#FFB38A"))
        doc.add(sparkle(78, 70, 5, "#FFB38A", 0.8))

    return doc.render()

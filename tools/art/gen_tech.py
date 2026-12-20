"""科技树节点图标 96x96 + 三态边框 128x128。"""

from style import (INK, CREAM, CREAM_SHADE, GOLD, GOLD_LIGHT, GOLD_DEEP,
                   AMBER, EMBER, EMBER_DEEP, SPARK, SPARK_DEEP, IRON, IRON_DEEP,
                   GREEN, GREEN_DEEP, PURPLE, PURPLE_DEEP, PINK, RED,
                   WOOD, WOOD_DARK, BRANCH_TINT, Doc, path, circle, ellipse, poly,
                   line, rect, glow_def, radial_def, linear_def, glow_ellipse,
                   ground_shadow, sparkle)


def _base(tint: str, size: int = 96) -> Doc:
    doc = Doc(size, size)
    doc.defs_add(glow_def("glow", tint, 0.36))
    doc.add(glow_ellipse(size * 0.5, size * 0.52, size * 0.46, size * 0.42, "glow", 0.8))
    doc.add(circle(size * 0.5, size * 0.52, size * 0.36, tint, opacity=0.14))
    return doc


def _hammer(doc: Doc, angle: float = -38, ox: float = 0, oy: float = 0) -> None:
    doc.add(f'<g transform="translate({ox} {oy}) rotate({angle} 48 56)">')
    doc.add(line(48, 74, 48, 40, INK, 13))
    doc.add(line(48, 74, 48, 40, WOOD, 7))
    doc.add(path("M30,18 L64,18 C68,18 70,21 70,25 L70,35 C70,39 68,42 64,42 "
                 "L30,42 C26,42 24,39 24,35 L24,25 C24,21 26,18 30,18 Z", IRON, INK, 4))
    doc.add(path("M30,23 L64,23 L64,30 L30,30 Z", "#E8F0FB", None, opacity=0.65))
    doc.add("</g>")


def tech_icon(node_id: str) -> str:
    tint = BRANCH_TINT.get({
        "root_hen": "root",
        "hammer_dmg_1": "a_hammer", "hammer_dmg_2": "a_hammer",
        "hammer_splash": "a_hammer", "lucky_last_hit": "a_hammer",
        "auto_hammer": "a_hammer",
        "nest_speed": "b_henhouse", "extra_nest": "b_henhouse",
        "fire_hen": "b_henhouse", "gold_hen": "b_henhouse", "rage_lay": "b_henhouse",
        "harvest_drop": "c_alchemy", "element_drops": "c_alchemy",
        "alchemy_pot": "c_alchemy", "auto_magnet": "c_alchemy", "auto_craft": "c_alchemy",
        "hero_training": "d_legion", "merge_3": "d_legion",
        "hourglass": "d_legion", "gold_plunder": "d_legion",
    }.get(node_id, "root"), "#F2D79A")
    doc = _base(tint)

    if node_id == "root_hen":
        doc.add(ellipse(48, 76, 26, 6, "#000000", opacity=0.18))
        doc.add(path("M48,22 C65,22 78,44 78,60 C78,76 65,86 48,86 "
                     "C31,86 18,76 18,60 C18,44 31,22 48,22 Z", CREAM, INK, 4))
        doc.add(path("M36,44 C40,38 48,36 54,40 C46,46 40,54 38,62 "
                     "C33,57 32,50 36,44 Z", "#FFFFFF", None, opacity=0.55))
        doc.add(path("M38,70 L44,76 L52,68 L58,76", "none", INK, 3, 0.7))
        doc.add(path("M48,22 L48,10", "none", GREEN_DEEP, 4))
        doc.add(path("M48,16 C38,16 32,10 32,4 C42,4 47,9 48,16 Z", GREEN, INK, 3.5))
        doc.add(path("M50,14 C60,12 66,6 66,1 C56,2 51,7 50,14 Z", GREEN_DEEP, INK, 3.5))
        doc.add(sparkle(76, 26, 7, "#FFF3C9", 0.9))

    elif node_id == "hammer_dmg_1":
        _hammer(doc, -34)
        doc.add(circle(72, 68, 5, GOLD, INK, 3))
        doc.add(sparkle(74, 30, 8, "#FFE6A8"))

    elif node_id == "hammer_dmg_2":
        doc.add(sparkle(70, 34, 20, GOLD_LIGHT, 0.9))
        doc.add(sparkle(70, 34, 11, "#FFFDF0", 0.95))
        _hammer(doc, -34, -4, 4)
        doc.add(sparkle(24, 62, 7, "#FFE6A8", 0.85))
        doc.add(circle(78, 62, 3.5, GOLD_LIGHT))

    elif node_id == "hammer_splash":
        _hammer(doc, -34, -2, 2)
        for r in (18, 28, 38):
            doc.add(path(f"M{48 + r},58 A{r},{r} 0 0 1 {48},{58 + r}", "none", EMBER, 4,
                         0.85 - r * 0.008))
        doc.add(circle(48, 58, 6, EMBER, INK, 3))
        doc.add(sparkle(78, 26, 7, "#FFC9A8"))

    elif node_id == "lucky_last_hit":
        doc.add(path("M48,50 C32,44 28,30 36,22 C44,14 52,22 48,34 "
                     "C52,22 64,14 72,22 C80,30 64,44 48,50 Z", GREEN, INK, 3.5))
        doc.add(path("M48,50 C42,66 30,68 24,60 C18,52 26,44 38,46 "
                     "C26,44 18,32 24,24 C30,16 44,28 48,50 Z", GREEN, INK, 3.5))
        doc.add(circle(48, 48, 6, GOLD_LIGHT, INK, 3))
        doc.add(sparkle(76, 26, 8, "#FFF6C8"))
        doc.add(line(48, 58, 42, 80, GREEN_DEEP, 4))
        doc.add(sparkle(50, 22, 5, "#FFF6C8", 0.9))

    elif node_id == "auto_hammer":
        _hammer(doc, -34, -4, 0)
        doc.add(circle(70, 68, 15, CREAM, INK, 4))
        doc.add(path("M70,58 L70,68 L78,74", "none", INK, 3.5))
        doc.add(circle(70, 68, 2, INK))

    elif node_id == "nest_speed":
        doc.add(ellipse(48, 66, 30, 12, WOOD_DARK, INK, 3.5))
        doc.add(ellipse(48, 64, 24, 9, "#5E3D24", None))
        doc.add(path("M16,62 C20,82 36,90 48,90 C60,90 76,82 80,62 "
                     "C70,74 26,74 16,62 Z", WOOD, INK, 4))
        for i in range(3):
            doc.add(path(f"M20,{70 + i * 6} C30,{78 + i * 6} 66,{78 + i * 6} 76,{70 + i * 6}",
                         "none", "#A87A45", 2.5, 0.6 - i * 0.12))
        doc.add(ellipse(46, 54, 14, 17, CREAM, INK, 4))
        doc.add(path("M38,46 C41,40 48,38 53,42 C46,48 42,54 41,60 "
                     "C37,56 36,50 38,46 Z", "#FFFFFF", None, opacity=0.55))
        for x in (62, 74):
            doc.add(path(f"M{x},24 L{x + 12},32 L{x},40", "none", INK, 9))
            doc.add(path(f"M{x},24 L{x + 12},32 L{x},40", "none", GOLD, 4.5))

    elif node_id == "extra_nest":
        doc.add(ellipse(46, 88, 32, 8, "#000000", opacity=0.18))
        doc.add(ellipse(46, 62, 33, 12, WOOD_DARK, INK, 3.5))
        doc.add(path("M12,60 C16,82 34,92 46,92 C58,92 76,82 80,60 "
                     "C70,74 22,74 12,60 Z", WOOD, INK, 4))
        for i in range(3):
            doc.add(path(f"M16,{68 + i * 6} C26,{76 + i * 6} 66,{76 + i * 6} 76,{68 + i * 6}",
                         "none", "#A87A45", 2.5, 0.55 - i * 0.12))
        doc.add(ellipse(37, 56, 11, 14, CREAM, INK, 3.5))
        doc.add(ellipse(56, 54, 10, 13, CREAM, INK, 3.5))
        doc.add(path("M31,50 C33,46 37,45 40,48 C35,52 33,56 32,60 Z",
                     "#FFFFFF", None, opacity=0.5))
        doc.add(circle(78, 22, 14, GOLD, INK, 4))
        doc.add(path("M78,14 L78,30 M70,22 L86,22", "none", INK, 4))
        doc.add(sparkle(22, 26, 6, "#FFF6C8", 0.8))

    elif node_id == "fire_hen":
        doc.add(path("M44,86 C26,72 24,50 38,34 C46,24 54,20 62,20 "
                     "C56,32 58,42 66,50 C76,60 78,74 70,84 "
                     "C62,94 52,94 44,86 Z", EMBER, INK, 4))
        doc.add(path("M46,76 C38,66 38,54 44,44 C48,52 54,58 60,64 "
                     "C64,72 60,82 52,84 Z", "#FFD9A0", None, opacity=0.85))
        doc.add(circle(64, 40, 17, CREAM, INK, 4))
        doc.add(path("M54,26 C52,12 62,4 72,10 C66,16 66,24 70,30 Z", EMBER, INK, 3.5))
        doc.add(circle(69, 38, 3.6, INK))
        doc.add(circle(70.2, 36.6, 1.4, "#FFFFFF"))
        doc.add(poly([(79, 42), (91, 46), (79, 50)], GOLD, INK, 3))
        doc.add(path("M62,52 C66,48 70,48 74,50", "none", "#FFF6D2", 2.5, 0.5))
        doc.add(sparkle(78, 22, 7, "#FFC9A8"))

    elif node_id == "gold_hen":
        doc.add(ellipse(48, 78, 26, 6, "#000000", opacity=0.18))
        doc.add(circle(48, 54, 24, GOLD, INK, 4))
        doc.add(path("M30,38 C28,24 38,16 48,22 C54,12 70,16 70,28 "
                     "C80,30 80,42 72,44 Z", GOLD_LIGHT, INK, 3.5))
        doc.add(path("M32,20 L32,8 L41,15 L48,4 L55,15 L64,8 L64,20 Z", GOLD, INK, 3.5))
        doc.add(circle(48, 14, 2.6, RED, INK, 1.6))
        doc.add(circle(40, 56, 3.6, INK))
        doc.add(circle(57, 56, 3.6, INK))
        doc.add(poly([(48, 62), (59, 66), (48, 70)], "#F08A3C", INK, 2.5))
        doc.add(circle(48, 54, 24, "none", INK, 4))
        doc.add(sparkle(78, 62, 7, "#FFF6C8"))

    elif node_id == "rage_lay":
        doc.add(circle(48, 50, 36, "none", EMBER, 3, 0.55))
        for i, (dx, dy, s) in enumerate(((0, 0, 1.0), (16, 8, 0.82), (32, 14, 0.66))):
            doc.add(ellipse(32 + dx, 46 + dy, 13 * s, 17 * s, CREAM, INK, 3.5, rotate=14))
        doc.add(path("M70,14 C74,24 68,30 74,40", "none", EMBER, 4, 0.8))
        doc.add(path("M16,56 C10,66 12,74 18,80", "none", EMBER, 4, 0.7))
        doc.add(sparkle(76, 34, 7, "#FFB38A"))

    elif node_id == "harvest_drop":
        doc.add(line(44, 84, 44, 34, GOLD_DEEP, 5))
        for cx, cy, rot in ((34, 40, -28), (54, 40, 28), (34, 56, -28),
                            (54, 56, 28), (36, 70, -24), (52, 70, 24)):
            doc.add(ellipse(cx, cy, 7, 10, GOLD, INK, 3, rotate=rot))
        doc.add(ellipse(44, 26, 8, 12, GOLD_LIGHT, INK, 3))
        doc.add(poly([(68, 72), (84, 56), (84, 72)], GREEN, INK, 3.5))
        doc.add(line(72, 70, 80, 62, "#FFFFFF", 2.5, opacity=0.55))
        doc.add(sparkle(24, 30, 6, "#FFF6C8"))

    elif node_id == "element_drops":
        specs = ((30, 44, EMBER, "#FFD9B0"), (48, 30, SPARK, "#EAF7FF"),
                 (66, 44, IRON, "#F2F7FF"))
        for cx, cy, color, light in specs:
            doc.add(poly([(cx, cy - 16), (cx + 13, cy - 2), (cx + 8, cy + 16),
                          (cx - 8, cy + 16), (cx - 13, cy - 2)], color, INK, 3.5))
            doc.add(path(f"M{cx},{cy - 10} L{cx + 7},{cy - 1} L{cx},{cy + 10} "
                         f"L{cx - 7},{cy - 1} Z", light, None, opacity=0.75))
        doc.add(sparkle(78, 26, 6, "#FFFFFF", 0.85))

    elif node_id == "alchemy_pot":
        doc.add(path("M24,50 C24,72 34,86 48,86 C62,86 72,72 72,50 Z",
                     "#5C6B80", INK, 4))
        doc.add(path("M16,42 L80,42 L80,52 L16,52 Z", "#8798AE", INK, 4))
        doc.add(ellipse(48, 48, 26, 7, "#B4E38A", INK, 3))
        doc.add(path("M18,48 C8,50 8,62 18,64", "none", IRON_DEEP, 5))
        doc.add(path("M78,48 C88,50 88,62 78,64", "none", IRON_DEEP, 5))
        doc.add(line(28, 84, 26, 90, INK, 6))
        doc.add(line(68, 84, 70, 90, INK, 6))
        for cx, cy, r in ((36, 30, 7), (50, 24, 8), (63, 32, 6)):
            doc.add(circle(cx, cy, r, "#B4E38A", INK, 3))
            doc.add(circle(cx - 2, cy - 2, r * 0.35, "#FFFFFF", opacity=0.75))
        doc.add(sparkle(76, 22, 6, "#D6F5B8", 0.85))

    elif node_id == "auto_magnet":
        doc.add(path("M24,64 L24,44 C24,28 36,18 48,18 C60,18 72,28 72,44 L72,64 "
                     "L58,64 L58,44 C58,38 54,34 48,34 C42,34 38,38 38,44 L38,64 Z",
                     "#E05A46", INK, 4))
        doc.add(path("M24,64 L38,64 L38,76 L24,76 Z", IRON, INK, 4))
        doc.add(path("M58,64 L72,64 L72,76 L58,76 Z", IRON, INK, 4))
        doc.add(path("M31,26 C36,22 43,21 48,23", "none", "#FFB0A0", 3, 0.7))
        for r in (10, 16, 22):
            doc.add(path(f"M{48 + r},76 A{r},{r} 0 0 1 {48},{76 + r}", "none", SPARK, 3,
                         0.75 - r * 0.015))
        doc.add(sparkle(76, 30, 6, "#D6EEFF"))

    elif node_id == "auto_craft":
        import math
        doc.add(circle(48, 48, 19, "#8798AE", INK, 4))
        for i in range(8):
            a = math.radians(i * 45)
            x1 = 48 + math.cos(a) * 20
            y1 = 48 + math.sin(a) * 20
            x2 = 48 + math.cos(a) * 29
            y2 = 48 + math.sin(a) * 29
            doc.add(line(x1, y1, x2, y2, INK, 11))
            doc.add(line(x1, y1, x2, y2, "#B7C4D6", 6))
        doc.add(circle(48, 48, 11, "#4B5668", INK, 3.5))
        doc.add(circle(48, 48, 5, GOLD, INK, 2))
        doc.add(path("M64,26 C74,34 77,48 72,58", "none", GOLD, 4.5))
        doc.add(poly([(72, 64), (65, 54), (78, 55)], GOLD, INK, 2.5))
        doc.add(path("M32,70 C22,62 19,48 24,38", "none", GOLD, 4.5))
        doc.add(poly([(24, 32), (31, 42), (18, 41)], GOLD, INK, 2.5))

    elif node_id == "hero_training":
        doc.add(path("M48,14 C62,18 72,20 78,22 C78,52 68,72 48,84 "
                     "C28,72 18,52 18,22 C24,20 34,18 48,14 Z", "#5D82BC", INK, 4))
        doc.add(path("M48,20 C58,23 66,24 71,26 C70,50 62,66 48,77 "
                     "C34,66 26,50 25,26 C30,24 38,23 48,20 Z", "#7FA0D2", None))
        doc.add(poly([(48, 30), (60, 48), (52, 48), (52, 64), (44, 64), (44, 48), (36, 48)],
                     GOLD, INK, 3.5))
        doc.add(sparkle(74, 66, 6, "#FFF6C8"))

    elif node_id == "merge_3":
        for cx, cy, r in ((24, 62, 8), (48, 70, 8), (72, 62, 8)):
            doc.add(circle(cx, cy, r, GOLD, INK, 3.5))
        doc.add(sparkle(48, 34, 22, GOLD_LIGHT, 0.95))
        doc.add(sparkle(48, 34, 12, "#FFFDF0"))
        doc.add(path("M30,52 C36,44 42,40 48,40", "none", "#FFFFFF", 3, 0.5))
        doc.add(path("M66,52 C60,44 54,40 48,40", "none", "#FFFFFF", 3, 0.5))

    elif node_id == "hourglass":
        doc.add(path("M28,16 L68,16 L68,22 L28,22 Z", WOOD, INK, 4))
        doc.add(path("M28,80 L68,80 L68,74 L28,74 Z", WOOD, INK, 4))
        doc.add(path("M32,22 L64,22 L58,44 C56,50 52,52 48,52 C44,52 40,50 38,44 Z",
                     "#F5EEDA", INK, 3.5))
        doc.add(path("M32,74 L64,74 L58,56 C56,52 52,50 48,50 C44,50 40,52 38,56 Z",
                     "#F5EEDA", INK, 3.5))
        doc.add(path("M38,64 C42,58 54,58 58,64 C54,70 42,70 38,64 Z", GOLD, INK, 2.5))
        doc.add(path("M44,30 C46,38 50,42 48,46", "none", GOLD, 3))
        doc.add(sparkle(72, 42, 5, "#FFE6A8", 0.8))

    elif node_id == "gold_plunder":
        doc.add(circle(56, 60, 22, GOLD, INK, 4))
        doc.add(circle(56, 60, 14, GOLD_LIGHT, None, opacity=0.6))
        doc.add(path("M56,48 L56,72 M50,60 L62,60", "none", GOLD_DEEP, 3))
        doc.add(path("M24,74 C20,56 26,36 40,24 C44,20 50,18 54,18 "
                     "C48,30 44,40 42,52 C40,62 36,70 30,76 Z", GOLD_LIGHT, INK, 3.5))
        doc.add(path("M28,66 C32,54 36,46 42,36", "none", "#FFF8DC", 3, 0.8))
        doc.add(sparkle(78, 28, 7, "#FFF6C8"))

    else:
        doc.add(circle(48, 48, 24, "none", tint, 4))

    return doc.render()


def tech_frame(state: str) -> str:
    """三态边框 128x128：留 16px 内边距给 96 图标，可 9-slice 拉伸到节点卡片。"""
    doc = Doc(128, 128)
    if state == "available":
        doc.defs_add(glow_def("frame_glow", GOLD, 0.3))
        doc.add(glow_ellipse(64, 64, 62, 62, "frame_glow", 0.55))
        doc.add(path("M50,10 L78,10", "none", GOLD_LIGHT, 3, 0.9))
        doc.add(rect(8, 8, 112, 112, 26, "none", GOLD, 4))
        doc.add(rect(14, 14, 100, 100, 21, "none", GOLD_LIGHT, 2, 0.55))
        for cx, cy in ((8, 8), (120, 8), (8, 120), (120, 120)):
            doc.add(circle(cx, cy, 4, GOLD_LIGHT, INK, 2))
        doc.add(sparkle(112, 16, 7, "#FFF6C8"))
    elif state == "maxed":
        doc.defs_add(glow_def("frame_glow", "#FFD45C", 0.34))
        doc.add(glow_ellipse(64, 64, 64, 64, "frame_glow", 0.6))
        doc.add(rect(6, 6, 116, 116, 28, "#FFD45C", opacity=0.1))
        doc.add(rect(6, 6, 116, 116, 28, "none", GOLD_DEEP, 5))
        doc.add(rect(13, 13, 102, 102, 22, "none", GOLD_LIGHT, 3))
        for cx, cy in ((6, 6), (122, 6), (6, 122), (122, 122)):
            doc.add(poly([(cx, cy - 7), (cx + 7, cy), (cx, cy + 7), (cx - 7, cy)],
                         GOLD_LIGHT, INK, 2))
        doc.add(sparkle(64, 8, 6, "#FFFDF0"))
    else:  # locked
        doc.add(rect(8, 8, 112, 112, 26, "#15121B", opacity=0.35))
        doc.add(rect(8, 8, 112, 112, 26, "none", "#4E4857", 4))
        doc.add(rect(14, 14, 100, 100, 21, "none", "#3A3444", 2))
        for cx, cy in ((8, 8), (120, 8), (8, 120), (120, 120)):
            doc.add(circle(cx, cy, 3.2, "#5A5466", INK, 1.8))
    return doc.render()

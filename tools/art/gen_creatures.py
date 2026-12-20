"""母鸡 / 英雄 / 敌人 / Boss 的矢量造型。"""

from style import (INK, INK_SOFT, CREAM, CREAM_SHADE, GOLD, GOLD_LIGHT, GOLD_DEEP,
                   AMBER, AMBER_DEEP, EMBER, EMBER_DEEP, SPARK, SPARK_DEEP,
                   IRON, IRON_DEEP, GREEN, GREEN_DEEP, PURPLE, PURPLE_DEEP,
                   PINK, RED, WOOD, WOOD_DARK, Doc, path, circle, ellipse, poly,
                   line, glow_def, radial_def, glow_ellipse, ground_shadow,
                   sparkle, sw, _fmt)


def _translate(markup, dx=0, dy=0):
    if not markup:
        return ""
    return f'<g transform="translate({_fmt(dx)} {_fmt(dy)})">{markup}</g>'


# ---------------------------------------------------------------------------
# 母鸡 256x256：2 帧循环（A 站立 / B 呼吸上浮 + 眨眼）
# ---------------------------------------------------------------------------

HEN_SKINS = {
    "normal": {
        "body": CREAM, "shade": CREAM_SHADE, "wing": "#E9DCBE",
        "comb": RED, "beak": GOLD, "leg": AMBER, "glow": "#FFD98A",
    },
    "fire": {
        "body": "#F2914C", "shade": "#CE6A2E", "wing": "#E4813C",
        "comb": "#C9301F", "beak": "#FFD37A", "leg": AMBER, "glow": "#FF9A4D",
    },
    "gold": {
        "body": "#F7CF63", "shade": "#D9A63B", "wing": "#EDBF4C",
        "comb": "#C97A1E", "beak": "#FFE49C", "leg": AMBER, "glow": "#FFD45C",
    },
}


def hen(variant: str = "normal", frame: str = "a") -> str:
    skin = HEN_SKINS[variant]
    doc = Doc(256, 256)
    doc.defs_add(glow_def("glow", skin["glow"], 0.4))
    dy = -6 if frame == "b" else 0
    blink = frame == "b"
    body, shade, wing = skin["body"], skin["shade"], skin["wing"]
    comb, beak, leg = skin["comb"], skin["beak"], skin["leg"]

    doc.add(ground_shadow(120, 222, 82, 15, 0.24))
    doc.add(glow_ellipse(118, 176, 112, 66, "glow", 0.6))

    # 腿脚（两帧完全对齐，避免循环时抖动）
    legs = []
    for x1, x2, toes in ((108, 102, (86, 102, 118)), (140, 148, (132, 148, 164))):
        legs.append(line(x1, 188, x2, 214, INK, 14))
        legs.append(line(x1, 188, x2, 214, leg, 7))
        for tx in toes:
            legs.append(line(x2, 214, tx, 222, INK, 10))
            legs.append(line(x2, 214, tx, 222, leg, 4.5))
    doc.add(*legs)

    upper = []
    # 尾羽：三片带尖的羽片，从左后方张开
    upper.append(path("M70,126 C44,120 26,100 28,78 C44,86 60,98 70,114 Z",
                      shade, INK, 4))
    upper.append(path("M72,146 C44,150 22,136 18,112 C40,114 60,124 74,138 Z",
                      body, INK, 4))
    upper.append(path("M76,162 C52,172 28,164 22,142 C44,140 62,148 74,156 Z",
                      shade, INK, 4))
    if variant == "fire":
        upper.append(path("M44,84 C34,62 42,44 58,36 C52,54 60,64 72,68 "
                          "C60,74 52,84 50,94 Z", EMBER, INK, 4))
        upper.append(path("M60,54 C62,40 72,30 84,28 C76,42 78,48 86,52 "
                          "C74,56 68,62 66,70 Z", GOLD_LIGHT, INK, 3.5))

    # 身体
    upper.append(ellipse(114, 146, 66, 56, body, INK, 4, rotate=-6))
    upper.append(path("M58,158 C66,186 90,202 116,200 C144,202 170,186 176,158 "
                      "C166,184 142,194 116,192 C90,194 68,182 58,158 Z", shade, None))
    upper.append(path("M64,118 C74,100 94,90 114,90", "none", "#FFFFFF", 6, 0.22))

    # 翅膀：三片羽缘的叶片形，压在身体上
    upper.append(path("M92,126 C106,114 136,116 148,130 C157,139 159,151 152,160 "
                      "C148,151 142,147 136,149 C138,158 132,166 123,168 "
                      "C121,160 115,156 109,158 C107,166 99,168 93,164 "
                      "C86,156 85,136 92,126 Z", wing, INK, 4))
    upper.append(path("M102,142 C112,136 128,136 138,142", "none", INK, 2.5, 0.35))
    upper.append(path("M105,154 C114,149 126,149 134,153", "none", INK, 2.5, 0.25))

    # 脖子
    upper.append(path("M150,122 C142,78 162,58 186,58 C210,58 224,76 222,102 "
                      "C208,98 196,108 188,126 Z", body, INK, 4))
    # 头
    upper.append(circle(190, 84, 37, body, INK, 4))
    upper.append(path("M164,66 C172,54 186,48 200,50", "none", "#FFFFFF", 5, 0.24))

    # 鸡冠
    if variant == "gold":
        upper.append(path("M170,62 C166,48 178,40 186,50 C188,38 202,38 206,50 "
                          "C216,46 224,56 216,66 Z", comb, INK, 4))
        upper.append(path("M168,38 L168,20 L180,30 L190,14 L200,30 L212,20 L212,38 Z",
                          GOLD_LIGHT, INK, 4))
        upper.append(line(166, 38, 214, 38, GOLD_DEEP, 4))
        upper.append(circle(190, 26, 3.4, RED, INK, 2))
        upper.append(sparkle(222, 22, 6, "#FFF6C8", 0.9))
    else:
        upper.append(path("M160,66 C152,54 160,40 174,42 C174,28 190,24 196,36 "
                          "C204,24 220,28 220,42 C232,40 238,54 230,64 "
                          "C236,70 232,78 224,78 Z", comb, INK, 4))
        upper.append(path("M168,54 C170,44 178,40 184,46", "none", "#FFFFFF", 3, 0.35))

    # 喙（上下两片）
    upper.append(path("M218,88 C232,92 248,98 251,102 C248,105 232,108 218,106 Z",
                      beak, INK, 4))
    upper.append(path("M219,105 C231,107 242,107 248,105 C240,112 228,113 220,111 Z",
                      GOLD_DEEP, INK, 3))
    upper.append(circle(228, 95, 1.6, INK, opacity=0.5))
    # 肉垂
    upper.append(path("M212,108 C220,108 222,118 215,127 C209,133 202,127 205,118 Z",
                      comb, INK, 3.5))
    upper.append(circle(201, 120, 5, comb, INK, 3))
    # 眼睛
    if blink:
        upper.append(path("M184,82 C188,89 197,89 201,82", "none", INK, 5))
        upper.append(line(184, 82, 180, 79, INK, 3.5))
    else:
        upper.append(circle(193, 82, 9.5, INK))
        upper.append(circle(196, 78.5, 3.4, "#FFFFFF", opacity=0.95))
    upper.append(ellipse(183, 103, 10, 6, "#E8685A", opacity=0.3))

    doc.add(_translate("".join(upper), 0, dy))
    return doc.render()


# ---------------------------------------------------------------------------
# 英雄 128x128（面朝右）
# ---------------------------------------------------------------------------

def _hero_legs(doc: Doc, tint: str = AMBER) -> None:
    for x1, x2, tx in ((54, 51, 40), (70, 73, 84)):
        doc.add(line(x1, 98, x2, 109, INK, 11))
        doc.add(line(x1, 98, x2, 109, tint, 5.5))
        for toe in (tx, x2 - 2, x2 + 10):
            doc.add(line(x2, 109, toe, 114, INK, 9))
            doc.add(line(x2, 109, toe, 114, tint, 4))


def hero(kind: str) -> str:
    doc = Doc(128, 128)
    doc.defs_add(glow_def("glow", "#FFD98A", 0.34))
    doc.add(ground_shadow(64, 116, 34, 8, 0.26))
    doc.add(glow_ellipse(60, 96, 54, 30, "glow", 0.55))
    _hero_legs(doc)

    if kind == "knight":
        doc.add(ellipse(58, 84, 27, 23, IRON, INK, 4))
        doc.add(path("M32,90 C36,105 46,108 58,108 C70,108 82,102 84,90 Z", IRON_DEEP))
        doc.add(path("M52,64 L68,64 L70,100 L58,106 L48,100 Z", "#3F63AE", INK, 3.5))
        doc.add(circle(58, 84, 6, GOLD, INK, 2.5))
        doc.add(line(58, 78, 58, 90, GOLD_LIGHT, 2.5))
        doc.add(circle(74, 48, 22, CREAM, INK, 4))
        doc.add(path("M51,50 C51,24 97,24 97,50 L97,54 L51,54 Z", IRON, INK, 4))
        doc.add(path("M58,34 C62,27 86,27 90,34 C86,40 62,40 58,34 Z", "#DDE6F2", INK, 3))
        doc.add(line(51, 53, 97, 53, INK, 3.5))
        doc.add(line(74, 53, 74, 64, INK, 3))
        doc.add(path("M72,24 C66,10 82,2 94,10 C84,16 82,24 84,32 Z", "#4C7ED6", INK, 4))
        doc.add(poly([(93, 60), (106, 63), (93, 68)], GOLD, INK, 3))
        doc.add(circle(83, 62, 4.8, INK))
        doc.add(circle(84.6, 60.2, 1.8, "#FFFFFF"))
        doc.add(ellipse(76, 70, 7, 3.5, "#E8685A", opacity=0.3))
        doc.add(ellipse(46, 92, 13, 15, IRON_DEEP, INK, 3.5, rotate=10))
        # 盾
        doc.add(path("M28,60 C43,62 51,72 49,84 C47,97 37,105 28,108 "
                     "C19,105 9,97 7,84 C5,72 13,62 28,60 Z", "#5D82BC", INK, 4))
        doc.add(path("M28,68 C38,70 44,77 42,86 C41,94 34,100 28,102 "
                     "C22,100 15,94 14,86 C12,77 18,70 28,68 Z", "#7FA0D2", None))
        doc.add(circle(28, 86, 7, GOLD, INK, 3))
        doc.add(line(28, 77, 28, 95, GOLD_LIGHT, 2.5, opacity=0.85))
        doc.add(line(20, 86, 36, 86, GOLD_LIGHT, 2.5, opacity=0.85))
        # 剑
        doc.add(path("M91,78 L110,34 L121,38 L102,84 Z", "#DCE6F4", INK, 4))
        doc.add(line(106, 42, 96, 76, "#FFFFFF", 3, opacity=0.75))
        doc.add(line(84, 80, 100, 90, GOLD, 9))
        doc.add(line(84, 80, 100, 90, GOLD_DEEP, 3))
        doc.add(line(86, 88, 80, 96, WOOD, 6))

    elif kind == "archer":
        # 箭袋
        doc.add(path("M28,52 L44,44 L52,74 L36,82 Z", WOOD_DARK, INK, 3.5))
        for ox in (0, 7, 14):
            doc.add(line(31 + ox, 48, 28 + ox, 34, CREAM, 3))
            doc.add(path(f"M{22 + ox},28 L{28 + ox},35 L{35 + ox},28 Z", EMBER, INK, 2.5))
        doc.add(ellipse(58, 84, 26, 22, GREEN, INK, 4))
        doc.add(path("M34,90 C38,103 48,106 58,106 C68,106 80,100 82,90 Z", GREEN_DEEP))
        doc.add(ellipse(45, 92, 13, 14, "#6FAE59", INK, 3.5, rotate=-8))
        doc.add(circle(73, 50, 21, CREAM, INK, 4))
        doc.add(path("M50,56 C42,32 62,10 84,16 C100,21 104,42 96,56 "
                     "C92,44 82,36 68,42 C58,46 53,54 54,62 Z", GREEN, INK, 4))
        doc.add(path("M44,44 C36,34 38,22 48,16 C46,26 48,32 54,36 Z", GREEN_DEEP, INK, 3.5))
        doc.add(path("M56,48 C60,40 70,36 80,38", "none", "#FFFFFF", 3, 0.4))
        doc.add(poly([(93, 60), (106, 63), (93, 68)], GOLD, INK, 3))
        doc.add(circle(83, 59, 4.6, INK))
        doc.add(circle(84.4, 57.4, 1.7, "#FFFFFF"))
        doc.add(ellipse(76, 68, 7, 3.5, "#E8685A", opacity=0.3))
        doc.add(line(82, 84, 96, 74, GREEN_DEEP, 7))
        # 弓 + 箭（避开面部）
        doc.add(path("M96,44 C116,58 116,90 92,104", "none", INK, 13))
        doc.add(path("M96,44 C116,58 116,90 92,104", "none", WOOD, 7))
        doc.add(line(97, 45, 93, 103, CREAM, 2.5))
        doc.add(line(80, 86, 116, 82, CREAM_SHADE, 3))
        doc.add(poly([(120, 81), (108, 79), (110, 88)], IRON, INK, 3))
        doc.add(path("M80,86 L70,88", "none", EMBER, 3))

    else:  # mage
        doc.add(ellipse(58, 86, 27, 23, "#F3C089", INK, 4))
        doc.add(path("M32,90 C36,105 48,108 58,108 C70,108 82,100 84,90 Z", "#D89A5F"))
        doc.add(path("M44,92 L72,92 L76,106 L40,106 Z", "#B9743F", INK, 3))
        doc.add(line(46, 92, 72, 92, GOLD, 3))
        doc.add(ellipse(44, 94, 13, 14, "#E4A96E", INK, 3.5, rotate=-6))
        doc.add(circle(72, 50, 21, CREAM, INK, 4))
        doc.add(ellipse(72, 34, 31, 8.5, PURPLE, INK, 4))
        doc.add(path("M56,34 C62,4 87,0 97,28 L93,34 Z", PURPLE, INK, 4))
        doc.add(path("M66,30 C72,13 84,11 90,23 L88,29 Z", PURPLE_DEEP, None))
        doc.add(path("M57,33 C64,25 82,21 94,29", "none", GOLD, 3.5))
        doc.add(sparkle(80, 19, 6, GOLD_LIGHT))
        doc.add(poly([(93, 60), (106, 63), (93, 68)], GOLD, INK, 3))
        doc.add(circle(81, 58, 4.6, INK))
        doc.add(circle(82.4, 56.4, 1.7, "#FFFFFF"))
        doc.add(ellipse(74, 68, 7, 3.5, "#E8685A", opacity=0.3))
        doc.add(line(80, 88, 98, 78, INK, 12))
        doc.add(line(80, 88, 98, 78, "#D89A5F", 7))
        # 法杖
        doc.add(line(100, 112, 111, 34, INK, 10))
        doc.add(line(100, 112, 111, 34, WOOD, 5.5))
        doc.add(circle(111, 27, 12, EMBER, INK, 4))
        doc.add(circle(111, 26, 6, GOLD_LIGHT))
        doc.add(circle(114, 22, 2.4, "#FFFFFF", opacity=0.9))
        doc.add(circle(103, 20, 3, EMBER, opacity=0.6))

    return doc.render()


# ---------------------------------------------------------------------------
# 敌人 128x128（面朝左）
# ---------------------------------------------------------------------------

def enemy(kind: str) -> str:
    doc = Doc(128, 128)
    doc.defs_add(glow_def("glow", "#F26B4E", 0.3))
    doc.add(ground_shadow(66, 116, 32, 8, 0.26))
    doc.add(glow_ellipse(66, 98, 50, 26, "glow", 0.45))

    if kind == "skeleton":
        bone, bone_shade = "#EFE8D6", "#C9BFa6"
        for x1, x2, toes in ((58, 54, (44, 54, 66)), (76, 80, (72, 82, 92))):
            doc.add(line(x1, 100, x2, 111, INK, 10))
            doc.add(line(x1, 100, x2, 111, bone, 5))
            for toe in toes:
                doc.add(line(x2, 111, toe, 115, INK, 8))
                doc.add(line(x2, 111, toe, 115, bone, 3.5))
        # 骨棒
        doc.add(line(36, 96, 20, 58, INK, 11))
        doc.add(line(36, 96, 20, 58, WOOD, 6))
        doc.add(circle(18, 52, 12, WOOD_DARK, INK, 4))
        doc.add(poly([(7, 44), (2, 32), (13, 40)], bone, INK, 2.5))
        doc.add(poly([(24, 42), (34, 34), (30, 48)], bone, INK, 2.5))
        doc.add(line(30, 84, 38, 92, bone, 5))
        # 躯干
        doc.add(ellipse(62, 84, 21, 20, bone, INK, 4))
        doc.add(path("M48,78 C56,84 68,84 76,78", "none", bone_shade, 2.5))
        doc.add(path("M48,86 C56,92 68,92 76,86", "none", bone_shade, 2.5))
        doc.add(path("M50,94 C57,98 67,98 74,94", "none", bone_shade, 2.5))
        doc.add(line(44, 74, 36, 82, bone, 5))
        doc.add(line(80, 74, 88, 80, bone, 5))
        # 头骨
        doc.add(circle(56, 44, 25, bone, INK, 4))
        doc.add(path("M40,58 L72,58 L70,70 C62,75 48,75 42,70 Z", bone, INK, 4))
        for x in (48, 56, 64):
            doc.add(line(x, 60, x, 71, INK, 2.5))
        doc.add(circle(45, 42, 8, INK))
        doc.add(circle(66, 42, 7, INK))
        doc.add(circle(46, 40, 2.2, PURPLE, opacity=0.9))
        doc.add(circle(67, 40, 2, PURPLE, opacity=0.9))
        doc.add(poly([(56, 50), (51, 57), (61, 57)], INK, opacity=0.8))
        doc.add(path("M42,26 L50,20 L57,28 L67,22", "none", INK, 3, 0.7))
        doc.add(circle(56, 44, 25, "none", INK, 4))

    elif kind == "goblin":
        green, green_dark = "#8FD060", "#5A9436"
        for x1, x2, toes in ((56, 52, (42, 54, 66)), (74, 78, (70, 82, 92))):
            doc.add(line(x1, 102, x2, 112, INK, 10))
            doc.add(line(x1, 102, x2, 112, green_dark, 5))
            for toe in toes:
                doc.add(line(x2, 112, toe, 115, INK, 8))
                doc.add(line(x2, 112, toe, 115, green_dark, 3.5))
        doc.add(ellipse(60, 84, 24, 22, green, INK, 4))
        doc.add(path("M38,90 C42,103 52,106 60,106 C70,106 80,100 82,90 Z", green_dark))
        doc.add(path("M42,66 L56,62 L58,84 L44,86 Z", WOOD, INK, 3.5))
        doc.add(circle(50, 74, 4.5, GOLD, INK, 2.5))
        # 手臂 + 投石索
        doc.add(line(40, 80, 24, 68, INK, 12))
        doc.add(line(40, 80, 24, 68, green, 6.5))
        doc.add(line(22, 66, 18, 60, INK, 8))
        doc.add(circle(16, 56, 9, IRON, INK, 3.5))
        doc.add(path("M18,62 C28,76 36,82 44,86", "none", WOOD_DARK, 3))
        doc.add(line(80, 82, 92, 90, INK, 11))
        doc.add(line(80, 82, 92, 90, green, 6))
        # 头
        doc.add(circle(56, 44, 24, green, INK, 4))
        doc.add(poly([(36, 38), (12, 26), (33, 56)], green, INK, 4))
        doc.add(poly([(76, 38), (102, 26), (80, 58)], green, INK, 4))
        doc.add(poly([(20, 32), (14, 27), (24, 42)], green_dark, INK, 2))
        doc.add(poly([(94, 32), (100, 27), (90, 42)], green_dark, INK, 2))
        doc.add(circle(45, 42, 8.5, "#FFF6DC", INK, 3))
        doc.add(circle(47, 44, 4.2, "#F0A93C"))
        doc.add(circle(66, 42, 7.5, "#FFF6DC", INK, 3))
        doc.add(circle(68, 44, 3.8, "#F0A93C"))
        doc.add(path("M38,29 L49,25", "none", INK, 3.5))
        doc.add(path("M70,26 L79,31", "none", INK, 3.5))
        doc.add(poly([(55, 52), (50, 59), (60, 59)], green_dark, INK, 2.5))
        doc.add(path("M48,66 C55,72 65,72 71,66", "none", INK, 3))
        doc.add(poly([(55, 67), (59, 73), (62, 67)], CREAM, INK, 2))

    else:  # runner
        green, green_dark = "#CFD66C", "#96A044"
        doc.add(ellipse(62, 80, 21, 23, green, INK, 4, rotate=-14))
        doc.add(path("M44,86 C50,100 60,104 68,100 C78,96 82,86 82,78 "
                     "C80,92 70,106 56,106 C48,106 45,96 44,86 Z", green_dark))
        doc.add(circle(50, 44, 21, green, INK, 4))
        doc.add(poly([(34, 34), (16, 20), (33, 46)], green_dark, INK, 4))
        doc.add(path("M32,50 C26,44 26,34 32,28 C33,38 36,42 42,46 Z", green_dark, INK, 3.5))
        doc.add(circle(43, 40, 7.5, "#FFF6DC", INK, 3))
        doc.add(circle(44, 41, 4, INK))
        doc.add(circle(59, 42, 6.5, "#FFF6DC", INK, 3))
        doc.add(circle(60, 43, 3.4, INK))
        doc.add(poly([(30, 52), (17, 56), (31, 61)], GOLD, INK, 3))
        doc.add(path("M38,64 C44,68 52,68 57,64", "none", INK, 2.5))
        # 围巾
        doc.add(path("M64,52 C86,44 100,54 118,46 L118,58 C100,64 84,58 66,62 Z",
                     EMBER, INK, 3.5))
        doc.add(path("M68,62 C90,60 100,68 118,64 L118,73 C98,77 84,70 68,71 Z",
                     RED, INK, 3))
        # 前倾奔跑腿
        doc.add(line(56, 98, 42, 110, INK, 10))
        doc.add(line(56, 98, 42, 110, green, 5))
        for toe in (32, 42, 52):
            doc.add(line(42, 110, toe, 114, INK, 8))
            doc.add(line(42, 110, toe, 114, green, 3.5))
        doc.add(line(74, 94, 88, 106, INK, 10))
        doc.add(line(74, 94, 88, 106, green, 5))
        for toe in (80, 90, 100):
            doc.add(line(88, 106, toe, 116, INK, 8))
            doc.add(line(88, 106, toe, 116, green, 3.5))
        doc.add(line(42, 90, 24, 86, green, 6))
        # 速度线
        for y in (36, 54, 72):
            doc.add(line(94, y, 120, y - 3, CREAM, 3.5, opacity=0.35))
        for cx, cy in ((92, 100), (104, 92)):
            doc.add(circle(cx, cy, 5, "#CFD66C", opacity=0.22))

    return doc.render()


# ---------------------------------------------------------------------------
# Boss 256x256：骨冠鸡王
# ---------------------------------------------------------------------------

def boss() -> str:
    doc = Doc(256, 256)
    doc.defs_add(glow_def("glow", "#B98BEA", 0.46))
    doc.add(ground_shadow(128, 228, 96, 18, 0.32))
    doc.add(glow_ellipse(128, 186, 126, 82, "glow", 0.65))
    doc.add(circle(128, 140, 110, "none", PURPLE, 3, 0.3))
    doc.add(circle(128, 140, 94, "none", PURPLE_DEEP, 2, 0.28))

    # 披风
    doc.add(path("M74,110 C46,148 42,196 60,222 L196,222 C214,194 210,144 184,110 "
                 "C168,140 150,150 128,150 C106,150 90,140 74,110 Z",
                 "#5B3A8E", INK, 4.5))
    doc.add(path("M88,132 C74,168 74,200 82,214 L174,214 C182,198 182,168 170,132 "
                 "C158,150 144,156 128,156 C112,156 100,150 88,132 Z",
                 "#3E2768", None))
    doc.add(path("M80,206 C92,214 164,214 176,206", "none", GOLD, 3, 0.45))

    # 肩甲
    for cx in (80, 176):
        doc.add(path(f"M{cx - 27},122 C{cx - 27},102 {cx + 27},102 {cx + 27},122 "
                     f"C{cx + 13},135 {cx - 13},135 {cx - 27},122 Z", "#E4DCC8", INK, 4))
        doc.add(poly([(cx - 26, 118), (cx - 40, 96), (cx - 12, 110)], "#E4DCC8", INK, 4))

    # 骨身躯
    doc.add(ellipse(128, 166, 52, 44, "#EFE8D6", INK, 4.5))
    for ry in (156, 172):
        doc.add(path(f"M94,{ry} C112,{ry + 8} 146,{ry + 8} 162,{ry}", "none",
                     "#C9BFa6", 3.5))
    doc.add(path("M114,198 L142,198 L138,210 L118,210 Z", "#C9BFa6", INK, 3.5))
    doc.add(line(96, 150, 74, 176, "#EFE8D6", 7))
    doc.add(line(162, 150, 184, 172, "#EFE8D6", 7))

    # 头骨
    doc.add(circle(128, 104, 51, "#EFE8D6", INK, 4.5))
    doc.add(path("M94,126 L162,126 L158,148 C145,157 113,157 100,148 Z",
                 "#EFE8D6", INK, 4.5))
    for x in (108, 120, 132, 144, 152):
        doc.add(line(x, 130, x, 148, INK, 3))
    doc.add(ellipse(106, 99, 15, 17, INK, INK, 3))
    doc.add(ellipse(151, 99, 13, 15, INK, INK, 3))
    doc.add(circle(106, 99, 6, "#C79BF2", opacity=0.95))
    doc.add(circle(151, 99, 5, "#C79BF2", opacity=0.95))
    doc.add(circle(108, 95, 2.2, "#FFFFFF"))
    doc.add(circle(152, 96, 2, "#FFFFFF"))
    doc.add(poly([(128, 112), (121, 122), (135, 122)], INK, opacity=0.8))
    doc.add(path("M112,74 L124,86 L116,94", "none", INK, 3, 0.5))
    doc.add(path("M150,80 L142,90", "none", INK, 3, 0.4))

    # 王冠
    doc.add(path("M86,58 L86,32 L103,45 L116,20 L128,42 L140,20 L153,45 L170,32 L170,58 Z",
                 GOLD, INK, 4.5))
    doc.add(path("M95,54 L95,42 L106,50 L116,36 L128,50 L140,36 L150,50 L161,42 L161,54 Z",
                 GOLD_LIGHT, None, opacity=0.5))
    for cx, color in ((103, EMBER), (128, SPARK), (153, GREEN)):
        doc.add(circle(cx, 58, 5, color, INK, 2.5))
    doc.add(line(82, 59, 174, 59, GOLD_DEEP, 5))
    doc.add(sparkle(176, 30, 7, "#FFF6C8", 0.85))

    # 巨骨锤
    doc.add(line(76, 210, 34, 104, INK, 17))
    doc.add(line(76, 210, 34, 104, WOOD, 9.5))
    doc.add(path("M8,92 L52,78 L66,114 L22,128 Z", IRON, INK, 4.5))
    doc.add(path("M17,94 L45,85 L48,96 L20,105 Z", "#E6EDF7", None, opacity=0.6))
    doc.add(poly([(8, 92), (-2, 72), (22, 84)], "#E4DCC8", INK, 3.5))
    doc.add(poly([(66, 114), (80, 132), (58, 127)], "#E4DCC8", INK, 3.5))
    doc.add(circle(34, 104, 4, GOLD, INK, 2))

    for cx, cy, r in ((50, 148, 7), (204, 168, 6), (188, 84, 5)):
        doc.add(sparkle(cx, cy, r, "#D6B4FA", 0.8))
    return doc.render()

"""庭院底图 1920x1080：夜空 / 远山 / 草地 / 鸡舍木台 / 孵化区 / 战场 / 边角压暗。

底图不烘焙任何中文标签、鸡窝、栅栏与虚线框——这些仍由 CourtyardBackdrop.gd 动态绘制，
保证未扩建提示、脉冲刷怪光等状态依旧生效。
"""

import math

from style import (INK, CREAM, GOLD, GOLD_LIGHT, GOLD_DEEP, AMBER, EMBER,
                   IRON, PURPLE, PURPLE_DEEP, GREEN_DEEP, WOOD, WOOD_DARK,
                   Doc, path, circle, ellipse, poly, line, rect, glow_def, radial_def,
                   linear_def, glow_ellipse, sparkle)

NEST_POSITIONS = [(238, 322), (238, 542), (238, 762)]


def backdrop() -> str:
    doc = Doc(1920, 1080)
    doc.defs_add(linear_def("sky", [(0, "#0B0913", 1), (0.13, "#151021", 1),
                                    (0.34, "#291E35", 1), (0.62, "#33243C", 1)]))
    doc.defs_add(radial_def("moon", [(0, "#FFF6D8", 0.95), (0.55, "#FFEFC0", 0.16),
                                     (1, "#FFEFC0", 0)]))
    doc.defs_add(radial_def("warm", [(0, "#FFC96A", 0.16), (0.6, "#FFB44E", 0.05),
                                     (1, "#FFB44E", 0)]))
    doc.defs_add(linear_def("grass", [(0, "#22302A", 1), (0.35, "#1B2621", 1),
                                      (1, "#121A17", 1)]))
    doc.defs_add(linear_def("dirt", [(0, "#3A3124", 1), (1, "#292218", 1)]))
    doc.defs_add(linear_def("field", [(0, "#212D27", 1), (1, "#18211D", 1)]))
    doc.defs_add(linear_def("floor", [(0, "#2E2618", 1), (0.6, "#241C12", 1),
                                      (1, "#1A140C", 1)]))
    doc.defs_add(radial_def("horizon", [(0, "#4A3560", 0.4), (1, "#4A3560", 0)]))
    doc.defs_add(linear_def("tops", [(0, "#06040C", 0.6), (1, "#06040C", 0)]))
    doc.defs_add(linear_def("bottom", [(0, "#0A0810", 0), (1, "#0A0810", 1)]))
    doc.defs_add(linear_def("fence_shade", [(0, "#000000", 0.4), (1, "#000000", 0)],
                            x1=0, y1=0, x2=1, y2=0))
    doc.defs_add(radial_def("vignette", [(0, "#000000", 0), (0.62, "#000000", 0.05),
                                        (0.86, "#050308", 0.42), (1, "#050308", 0.72)]))
    doc.defs_add(radial_def("spawn", [(0, "#FF6A4A", 0.34), (1, "#FF6A4A", 0)]))
    doc.defs_add(radial_def("hatch", [(0, "#FFD98A", 0.14), (1, "#FFD98A", 0)]))

    # --- 夜空 ---
    doc.add(rect(0, 0, 1920, 340, 0, "url(#sky)"))
    # 地平线薄雾（不做整条色带，避免出现矩形边缘）
    doc.add(ellipse(960, 316, 980, 150, "url(#horizon)", opacity=0.55))
    doc.add(path("M-40,208 C320,178 640,224 980,196 C1300,170 1580,214 1960,190",
                 "none", "#8E6AB0", 6, 0.05))
    doc.add(path("M-40,240 C340,214 660,252 1000,228 C1320,206 1600,244 1960,220",
                 "none", "#5D8E96", 4, 0.045))

    # 星点（固定伪随机，避免闪烁跳位）
    for i in range(96):
        x = math.fmod(i * 197.3, 1920.0)
        y = 34.0 + math.fmod(i * 71.7, 236.0)
        r = 1.2 + (i % 4) * 0.35
        alpha = 0.3 + ((i * 37) % 60) / 100.0
        color = "#FFF6D8" if i % 5 == 0 else "#D9E4FF"
        doc.add(circle(x, y, r, color, opacity=alpha))
    for i in range(8):
        doc.add(sparkle(120 + i * 218, 60 + (i % 3) * 56, 5 + (i % 3), "#FFF6D8", 0.6))

    # 月亮 + 光晕
    doc.add(ellipse(1608, 168, 132, 132, "url(#moon)", opacity=0.55))
    doc.add(circle(1608, 168, 82, "#FFF3C6", opacity=0.07))
    doc.add(circle(1608, 168, 52, "#FFF7DF", opacity=0.95))
    doc.add(circle(1592, 156, 12, "#EDE2BC", opacity=0.7))
    doc.add(circle(1626, 182, 8, "#EDE2BC", opacity=0.6))
    doc.add(circle(1614, 148, 5, "#EDE2BC", opacity=0.5))

    # 远山
    doc.add(poly([(0, 340), (0, 262), (170, 216), (352, 272), (534, 202),
                  (758, 264), (978, 220), (1218, 278), (1458, 226),
                  (1698, 270), (1920, 234), (1920, 340)], "#1B1529"))
    doc.add(poly([(0, 342), (240, 288), (520, 306), (820, 278), (1120, 308),
                  (1460, 280), (1780, 306), (1920, 294), (1920, 348), (0, 348)],
                 "#161122"))
    doc.add(poly([(0, 344), (300, 320), (640, 334), (980, 318), (1320, 336),
                  (1660, 320), (1920, 330), (1920, 352), (0, 352)], "#120E1B"))
    doc.add(path("M0,214 L170,216 L352,272", "none", "#8F6FB8", 2, 0.18))

    # 远处村舍剪影
    for x, y, w, h in ((286, 268, 54, 34), (352, 276, 40, 26), (1500, 286, 58, 30)):
        doc.add(poly([(x - 8, y), (x + w * 0.5, y - 22), (x + w + 8, y)], "#0F0B18"))
        doc.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#0F0B18"/>')
        doc.add(f'<rect x="{x + w * 0.42}" y="{y + 12}" width="9" height="9" '
                'fill="#FFC96A" opacity="0.55"/>')

    # --- 地面 ---
    doc.add(rect(0, 320, 1920, 580, 0, "url(#grass)"))
    doc.add(rect(0, 320, 1920, 26, 0, "#2B3A31", opacity=0.85))
    # 地平线草缘，打散天空与地面的直切线
    for i in range(96):
        x = i * 20.5
        h = 6 + (i % 4) * 5
        doc.add(path(f"M{x},323 C{x + 3},{323 - h} {x + 7},{323 - h} {x + 10},{323}",
                     "none", "#33503F", 3, 0.45))

    # 鸡舍木台
    doc.add(rect(52, 316, 412, 584, 0, "url(#floor)"))
    doc.add(rect(52, 316, 412, 10, 0, "#4C3A26"))
    for i in range(6):
        x = 52 + i * 70
        doc.add(line(x, 326, x, 900, "#171009", 3, opacity=0.55))
        doc.add(circle(x + 35, 334, 2.4, "#6B5232", opacity=0.6))
    doc.add(rect(52, 316, 412, 584, 0, "#000000", opacity=0.12))
    doc.add(rect(446, 316, 18, 584, 0, "#0D0A08", opacity=0.6))

    # 孵化区泥地
    doc.add(rect(496, 320, 372, 580, 0, "url(#dirt)"))
    doc.add(ellipse(664, 560, 210, 250, "url(#hatch)", opacity=0.85))
    for i in range(26):
        x = 508 + math.fmod(i * 61.7, 348.0)
        y = 340 + math.fmod(i * 97.3, 540.0)
        doc.add(circle(x, y, 1.6 + (i % 3) * 0.8, "#4A3C2B", opacity=0.5))
    doc.add(rect(486, 320, 12, 580, 0, "#000000", opacity=0.22))
    doc.add(rect(868, 320, 12, 580, 0, "#000000", opacity=0.26))

    # 战场草地
    doc.add(rect(880, 320, 1040, 580, 0, "url(#field)"))
    for i in range(54):
        x = 890 + math.fmod(i * 97.7, 1020.0)
        y = 344 + math.fmod(i * 151.3, 528.0)
        doc.add(ellipse(x, y, 26 + (i % 5) * 12, 9 + (i % 3) * 4, "#2E4238", opacity=0.1))
    for i in range(22):
        x = 910 + math.fmod(i * 137.1, 980.0)
        y = 356 + math.fmod(i * 83.7, 500.0)
        doc.add(ellipse(x, y, 30, 10, "#3A5245", opacity=0.05))
    # 栅栏投影（栅栏本体由 CourtyardBackdrop.gd 绘制）
    doc.add(rect(786, 320, 34, 580, 0, "url(#fence_shade)", opacity=0.55))
    doc.add(rect(830, 320, 14, 580, 0, "#000000", opacity=0.18))
    for i in range(60):
        x = 900 + math.fmod(i * 131.7, 1000.0)
        y = 344 + math.fmod(i * 53.9, 540.0)
        if math.fmod(i, 3) < 1:
            continue
        doc.add(line(x, y, x + 4, y - 10, "#2F4438", 2.5, 0.55))
    doc.add(rect(1880, 320, 40, 580, 0, "url(#spawn)", opacity=0.8))

    # 地面颗粒与层次
    for i in range(90):
        x = math.fmod(i * 173.9, 1920.0)
        y = 334 + math.fmod(i * 61.3, 548.0)
        if 496 < x < 868:
            continue
        doc.add(ellipse(x, y, 10 + (i % 5) * 4, 3 + (i % 3), "#000000",
                        opacity=0.03 + (i % 4) * 0.012))
    doc.add(rect(0, 316, 1920, 10, 0, "#000000", opacity=0.18))

    # 底部收暗（HUD 区域）
    doc.add(rect(0, 844, 1920, 48, 0, "url(#bottom)"))
    doc.add(rect(0, 892, 1920, 188, 0, "#0A0810"))

    # 三个鸡窝位置的干草垫（鸡窝本体仍由脚本绘制）
    for cx, cy in NEST_POSITIONS:
        sx, sy = cx + 6, cy + 52
        doc.add(ellipse(sx, sy, 98, 36, "#241B12", opacity=0.35))
        doc.add(ellipse(sx, sy, 76, 24, "#332517", opacity=0.3))

    # 暖光池
    doc.add(ellipse(250, 520, 300, 420, "url(#warm)", opacity=0.45))
    doc.add(ellipse(660, 560, 260, 330, "url(#warm)", opacity=0.38))
    doc.add(ellipse(1080, 760, 380, 220, "url(#warm)", opacity=0.18))

    # 场景道具：干草捆 / 木桶（贴边放置，避免压住鸡窝与蛋槽）
    doc.add(rect(78, 812, 102, 50, 10, "#6E5030", INK, 4))
    doc.add(line(82, 826, 176, 826, "#8E6A3E", 3, 0.6))
    doc.add(line(82, 842, 176, 842, "#8E6A3E", 3, 0.5))
    doc.add(line(128, 814, 128, 860, "#4A3520", 3, 0.8))
    doc.add(rect(390, 792, 56, 66, 8, "#5A3E24", INK, 4))
    doc.add(ellipse(418, 792, 28, 9, "#7A5130", INK, 4))
    doc.add(ellipse(418, 794, 21, 6, "#3E2A18"))
    doc.add(line(392, 814, 444, 814, "#8A6234", 4, 0.55))
    doc.add(line(392, 838, 444, 838, "#8A6234", 4, 0.4))

    # 飘尘
    for i in range(18):
        x = 520 + math.fmod(i * 79.1, 300.0)
        y = 360 + math.fmod(i * 113.3, 460.0)
        doc.add(circle(x, y, 1.8 + (i % 3) * 0.7, "#FFD98A", opacity=0.24))

    # 顶部与四角压暗
    doc.add(rect(0, 0, 1920, 190, 0, "url(#tops)"))
    doc.add(ellipse(960, 540, 1240, 800, "url(#vignette)", opacity=0.95))
    doc.add(rect(0, 0, 34, 1080, 0, "#08060E", opacity=0.35))
    doc.add(rect(1886, 0, 34, 1080, 0, "#08060E", opacity=0.2))

    return doc.render()

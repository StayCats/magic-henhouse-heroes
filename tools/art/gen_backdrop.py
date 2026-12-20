"""庭院底图 1920×1080，支持 daylight / dusk / night 三套参数预设。

底图不烘焙任何中文标签、鸡窝、栅栏与虚线框——这些仍由 CourtyardBackdrop.gd 动态绘制，
保证未扩建提示、脉冲刷怪光等状态依旧生效。

高调白天（默认）：整体明亮，只做「压边暗角 + 局部投影」，不再整体压暗。
"""

import math

import presets
from style import (INK, CREAM, GOLD, GOLD_LIGHT, GOLD_DEEP, AMBER, EMBER,
                   IRON, PURPLE, PURPLE_DEEP, GREEN_DEEP, WOOD, WOOD_DARK,
                   Doc, path, circle, ellipse, poly, line, rect, glow_def, radial_def,
                   linear_def, glow_ellipse, sparkle)

NEST_POSITIONS = [(238, 322), (238, 542), (238, 762)]


def _scatter(i: int, left: int, top: int, width: int, height: int):
    """确定性散点：用互质乘法打散，避免出现斜向点阵。"""
    return left + ((i * 7919) % width), top + ((i * 104729) % height)


def backdrop(preset: str = "daylight") -> str:
    pal = presets.get(preset)
    doc = Doc(1920, 1080)
    doc.defs_add(linear_def("sky", pal["sky"]))
    doc.defs_add(radial_def("sunglow", [(0, pal["sun_glow"], 0.55),
                                        (0.45, pal["sun_glow"], 0.2),
                                        (1, pal["sun_glow"], 0)]))
    doc.defs_add(radial_def("warm", [(0, pal["warm"], 0.2),
                                     (0.6, pal["warm"], pal["warm_alpha"] * 0.35),
                                     (1, pal["warm"], 0)]))
    doc.defs_add(linear_def("grass", [(0, pal["grass_top"], 1),
                                      (0.45, pal["grass_top"], 1),
                                      (1, pal["grass_bottom"], 1)]))
    doc.defs_add(linear_def("dirt", [(0, pal["dirt_top"], 1), (1, pal["dirt_bottom"], 1)]))
    doc.defs_add(linear_def("field", [(0, pal["field_top"], 1), (1, pal["field_bottom"], 1)]))
    doc.defs_add(linear_def("floor", [(0, pal["floor_top"], 1),
                                      (0.6, pal["floor_top"], 1),
                                      (1, pal["floor_bottom"], 1)]))
    doc.defs_add(radial_def("vignette", [(0, pal["vignette"], 0),
                                        (0.68, pal["vignette"], 0),
                                        (0.88, pal["vignette"], pal["vignette_alpha"] * 0.55),
                                        (1, pal["vignette"], pal["vignette_alpha"])]))
    doc.defs_add(radial_def("spawn", [(0, pal["spawn"], 0.32), (1, pal["spawn"], 0)]))
    doc.defs_add(radial_def("hatch", [(0, "#FFF3C0", 0.22), (1, "#FFF3C0", 0)]))
    doc.defs_add(linear_def("bottom", [(0, pal["vignette"], 0), (1, pal["vignette"], 0.55)]))
    doc.defs_add(linear_def("fence_shade", [(0, "#000000", 0.22), (1, "#000000", 0)],
                            x1=0, y1=0, x2=1, y2=0))
    doc.defs_add(linear_def("haze", [(0, "#FFFFFF", 0), (1, "#FFFFFF", 0.4)]))
    doc.defs_add(linear_def("edge_ao", [(0, "#3A2A14", 0.35), (1, "#3A2A14", 0)],
                            x1=0, y1=0, x2=1, y2=0))

    # --- 天空 ---
    doc.add(rect(0, 0, 1920, 340, 0, "url(#sky)"))
    if pal["stars"]:
        for i in range(96):
            x = math.fmod(i * 197.3, 1920.0)
            y = 34.0 + math.fmod(i * 71.7, 236.0)
            r = 1.2 + (i % 4) * 0.35
            alpha = 0.3 + ((i * 37) % 60) / 100.0
            color = "#FFF6D8" if i % 5 == 0 else "#D9E4FF"
            doc.add(circle(x, y, r, color, opacity=alpha))
        for i in range(8):
            doc.add(sparkle(120 + i * 218, 60 + (i % 3) * 56, 5 + (i % 3), "#FFF6D8", 0.6))

    # 太阳 / 月亮
    sun_x, sun_y = 1608, pal["sun_y"]
    doc.add(ellipse(sun_x, sun_y, pal["sun_r"] * 3.4, pal["sun_r"] * 3.4, "url(#sunglow)"))
    if pal["rays"]:
        for i in range(12):
            angle = math.tau * i / 12.0
            x1 = sun_x + math.cos(angle) * (pal["sun_r"] + 26)
            y1 = sun_y + math.sin(angle) * (pal["sun_r"] + 26)
            x2 = sun_x + math.cos(angle) * (pal["sun_r"] + 88)
            y2 = sun_y + math.sin(angle) * (pal["sun_r"] + 88)
            doc.add(line(x1, y1, x2, y2, pal["sun_glow"], 6, "round", 0.18))
    doc.add(circle(sun_x, sun_y, pal["sun_r"], pal["sun"], opacity=pal["sun_alpha"]))
    doc.add(circle(sun_x - 14, sun_y - 12, pal["sun_r"] * 0.26, "#FFFFFF", opacity=0.35))

    # 云（仅白天 / 黄昏，用多层椭圆模拟柔边）
    if pal["cloud_alpha"] > 0.2:
        clouds = [
            (300, 96, 1.0), (760, 148, 0.82), (1210, 74, 0.9), (1700, 210, 0.66),
        ]
        for cx, cy, scale in clouds:
            a = pal["cloud_alpha"] * scale
            for dx, dy, rx, ry in ((-56, 8, 58, 22), (0, -8, 76, 30), (62, 10, 54, 20),
                                   (-16, 18, 90, 18)):
                doc.add(ellipse(cx + dx, cy + dy, rx * scale, ry * scale, pal["cloud"],
                                opacity=a * 0.55))
            doc.add(ellipse(cx, cy, 66 * scale, 24 * scale, pal["cloud"], opacity=a))

    # 远山
    doc.add(poly([(0, 340), (0, 262), (170, 216), (352, 272), (534, 202),
                  (758, 264), (978, 220), (1218, 278), (1458, 226),
                  (1698, 270), (1920, 234), (1920, 340)], pal["hill_far"]))
    doc.add(poly([(0, 342), (240, 288), (520, 306), (820, 278), (1120, 308),
                  (1460, 280), (1780, 306), (1920, 294), (1920, 348), (0, 348)],
                 pal["hill_mid"]))
    doc.add(poly([(0, 344), (300, 320), (640, 334), (980, 318), (1320, 336),
                  (1660, 320), (1920, 330), (1920, 352), (0, 352)], pal["hill_near"]))
    # 山脊树冠
    for i in range(18):
        x = 30 + i * 108
        y = 322 + (i % 3) * 4
        r = 10 + (i % 4) * 3
        doc.add(circle(x, y, r, pal["hill_near"], opacity=0.9))
        doc.add(circle(x + 8, y + 3, r * 0.8, pal["hill_near"], opacity=0.8))

    # 远处村舍
    for x, y, w, h in ((286, 296, 54, 34), (352, 304, 40, 26), (1500, 310, 58, 30)):
        roof = "#8A5E3C" if preset == "daylight" else "#2A2233"
        wall = "#C9A574" if preset == "daylight" else "#1E1828"
        doc.add(poly([(x - 8, y), (x + w * 0.5, y - 22), (x + w + 8, y)], roof))
        doc.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{wall}"/>')
        doc.add(f'<rect x="{x + w * 0.42}" y="{y + 12}" width="9" height="9" '
                'fill="#FFE08A" opacity="0.75"/>')

    # --- 地面 ---
    doc.add(rect(0, 320, 1920, 580, 0, "url(#grass)"))
    # 地平线薄雾 + 扇形草缘，打散直切线
    doc.add(rect(0, 282, 1920, 40, 0, "url(#haze)", opacity=0.7))
    for i in range(56):
        x = i * 35 - 8
        doc.add(ellipse(x, 323, 42, 13 + (i % 3) * 3, pal["grass_top"], opacity=0.9))
    doc.add(rect(0, 320, 1920, 18, 0, pal["tuft_light"], opacity=0.28))
    for i in range(120):
        x = i * 16.2
        h = 7 + (i % 4) * 6
        doc.add(path(f"M{x},324 C{x + 3},{324 - h} {x + 7},{324 - h} {x + 10},{324}",
                     "none", pal["tuft_dark"], 3, 0.3))

    # 草地明暗块
    for i in range(72):
        x = math.fmod(i * 137.9, 1920.0)
        y = 344 + math.fmod(i * 61.3, 540.0)
        if 496 < x < 868:
            continue
        doc.add(ellipse(x, y, 24 + (i % 5) * 14, 9 + (i % 3) * 5,
                        pal["tuft_light"], opacity=0.14))
    for i in range(46):
        x = math.fmod(i * 263.3, 1920.0)
        y = 356 + math.fmod(i * 127.1, 520.0)
        if 496 < x < 868:
            continue
        doc.add(ellipse(x, y, 30 + (i % 4) * 16, 12 + (i % 3) * 6,
                        pal["tuft_dark"], opacity=0.1))
    for i in range(90):
        x, y = _scatter(i, 0, 334, 1920, 548)
        if 496 < x < 868:
            continue
        doc.add(line(x, y, x + 4, y - 10, pal["tuft_dark"], 2.5, 0.3))

    # 鸡舍木台
    doc.add(rect(52, 316, 412, 584, 0, "url(#floor)"))
    doc.add(rect(52, 316, 412, 10, 0, "#E0B478", opacity=0.85))
    for i in range(6):
        x = 52 + i * 70
        doc.add(line(x, 326, x, 900, "#7A5228", 3, opacity=0.55))
        doc.add(circle(x + 35, 334, 2.4, "#6B4A2A", opacity=0.6))
    for i in range(6):
        x = 52 + i * 70
        if i % 2 == 0:
            doc.add(rect(x, 326, 70, 574, 0, "#FFFFFF", opacity=0.03))
        else:
            doc.add(rect(x, 326, 70, 574, 0, "#000000", opacity=0.035))
        doc.add(line(x + 6, 340, x + 6, 890, "#8A6136", 1.5, 0.35))
    doc.add(rect(52, 316, 412, 584, 0, "#000000", opacity=0.04))
    # 木台右侧收边（压条 + 落影），让分区边界成为有意设计
    doc.add(rect(440, 316, 30, 584, 0, "#8A6136"))
    doc.add(rect(440, 316, 30, 8, 0, "#C79A5B"))
    doc.add(rect(440, 320, 30, 576, 0, "#000000", opacity=0.18))
    for y in (360, 560, 760, 866):
        doc.add(circle(455, y, 2.6, "#5C3E22", opacity=0.8))
    doc.add(rect(470, 320, 26, 580, 0, "url(#edge_ao)"))

    # 孵化区泥地
    doc.add(rect(496, 320, 372, 580, 0, "url(#dirt)"))
    doc.add(ellipse(664, 560, 210, 250, "url(#hatch)", opacity=0.9))
    for i in range(46):
        x, y = _scatter(i + 3, 500, 338, 360, 548)
        doc.add(circle(x, y, 1.2 + (i % 3) * 0.9, "#8A6A45", opacity=0.4))
    for i in range(16):
        x, y = _scatter(i + 11, 512, 352, 340, 520)
        doc.add(ellipse(x, y, 9 + (i % 3) * 4, 5, "#B08F60", opacity=0.35))
    doc.add(rect(486, 320, 16, 580, 0, "url(#edge_ao)"))
    doc.add(rect(320, 316, 0, 0, 0, "#000000", opacity=0.0))
    doc.add(rect(868, 320, 22, 580, 0, "url(#edge_ao)"))
    # 泥地与战场之间的矮木缘石
    doc.add(rect(858, 320, 16, 580, 0, "#9A7233"))
    doc.add(rect(858, 320, 16, 6, 0, "#C79A5B"))
    doc.add(rect(874, 320, 12, 580, 0, "#3A2A14", opacity=0.22))

    # 战场草地
    doc.add(rect(880, 320, 1040, 580, 0, "url(#field)"))
    for i in range(54):
        x = 890 + math.fmod(i * 97.7, 1020.0)
        y = 344 + math.fmod(i * 151.3, 528.0)
        doc.add(ellipse(x, y, 26 + (i % 5) * 12, 9 + (i % 3) * 4,
                        pal["tuft_light"], opacity=0.14))
    for i in range(54):
        x, y = _scatter(i, 890, 340, 1000, 540)
        doc.add(line(x, y, x + 4, y - 11, pal["tuft_dark"], 2.5, 0.28))
    # 栅栏投影（栅栏本体由 CourtyardBackdrop.gd 绘制）
    doc.add(rect(786, 320, 34, 580, 0, "url(#fence_shade)", opacity=0.55))
    doc.add(rect(1880, 320, 40, 580, 0, "url(#spawn)", opacity=0.7))

    # 花朵 / 石子（只放在角色活动区之外的空隙）
    if pal["flowers"]:
        for i in range(52):
            x, y = _scatter(i, 60, 352, 1860, 520)
            if 496 < x < 868 or (200 < x < 300 and 340 < y < 800):
                continue
            color = "#FFF7E0" if i % 3 else "#FFE06A"
            doc.add(circle(x, y, 2.6, color, opacity=0.85))
            doc.add(circle(x + 4, y + 2, 1.8, color, opacity=0.7))
    for i in range(22):
        x, y = _scatter(i, 80, 470, 1800, 400)
        doc.add(ellipse(x, y, 7 + (i % 3) * 3, 4 + (i % 2) * 2, "#B9AE96", opacity=0.45))

    # 底部收边（HUD 遮挡区）
    doc.add(rect(0, 826, 1920, 66, 0, "url(#bottom)"))
    doc.add(rect(0, 892, 1920, 188, 0, "#5C4527"))
    for y in (906, 946, 986, 1026):
        doc.add(line(0, y, 1920, y, "#7A5C32", 2, 0.35))
    for x in range(0, 1920, 240):
        doc.add(line(x, 892, x, 1080, "#7A5C32", 2, 0.25))

    # 三个鸡窝位置的干草垫
    for cx, cy in NEST_POSITIONS:
        sx, sy = cx + 6, cy + 52
        doc.add(ellipse(sx, sy, 98, 36, "#B98A43", opacity=0.45))
        doc.add(ellipse(sx, sy, 76, 24, "#D9B26A", opacity=0.5))
        for k in range(14):
            angle = math.tau * k / 14.0
            x1 = sx + math.cos(angle) * 48
            y1 = sy + math.sin(angle) * 18
            x2 = sx + math.cos(angle) * 92
            y2 = sy + math.sin(angle) * 32
            doc.add(line(x1, y1, x2, y2, "#9A7233", 3, 0.32))

    # 暖光池
    doc.add(ellipse(250, 520, 300, 420, "url(#warm)", opacity=pal["warm_alpha"] * 2.4))
    doc.add(ellipse(660, 560, 260, 330, "url(#warm)", opacity=pal["warm_alpha"] * 1.9))
    doc.add(ellipse(1080, 760, 380, 220, "url(#warm)", opacity=pal["warm_alpha"]))

    # 场景道具：干草捆 / 木桶（贴边，避免压住鸡窝与蛋槽）
    doc.add(rect(78, 812, 102, 50, 10, "#C79A4E", INK, 4))
    doc.add(line(82, 826, 176, 826, "#E6C275", 3, 0.7))
    doc.add(line(82, 842, 176, 842, "#E6C275", 3, 0.55))
    doc.add(line(128, 814, 128, 860, "#8A6136", 3, 0.8))
    doc.add(rect(390, 792, 56, 66, 8, "#A9743C", INK, 4))
    doc.add(ellipse(418, 792, 28, 9, "#C08A50", INK, 4))
    doc.add(ellipse(418, 794, 21, 6, "#6B4A2A"))
    doc.add(line(392, 814, 444, 814, "#E0B478", 4, 0.6))
    doc.add(line(392, 838, 444, 838, "#E0B478", 4, 0.45))

    # 压边暗角（只压四边，不整体压暗）
    doc.add(ellipse(960, 540, 1240, 800, "url(#vignette)", opacity=0.95))
    doc.add(rect(0, 0, 1920, 150, 0, "#FFFFFF", opacity=0.05 if preset == "daylight" else 0.0))

    return doc.render()


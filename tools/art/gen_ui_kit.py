#!/usr/bin/env python3
"""生成 K5 的木纹 / 羊皮纸 9-slice UI 底板、按钮三态、倒计时木牌与结算木卡。

所有贴图都是程序化原创绘制（无外部素材），输出到 assets/art/ui/：
    ui_panel_wood.png        192×192  9-slice 边距 28，带四角铆钉
    ui_panel_parchment.png   192×192  9-slice 边距 28
    ui_button_normal.png     96×48    9-slice 边距 20/16
    ui_button_hover.png      96×48    悬停：提亮 + 金边
    ui_button_pressed.png    96×48    按下：压暗 + 内凹阴影
    ui_button_disabled.png   96×48    禁用：降饱和
    ui_plaque_timer.png      240×96   倒计时木牌
    ui_card_settlement.png   240×240  结算木卡（木框 + 羊皮纸内衬）
    ui_rivet.png             32×32    单颗铆钉（科技树节点 / 边框装饰）

用法：python3 tools/art/gen_ui_kit.py
依赖：pillow、numpy
"""

from __future__ import annotations

import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / "assets" / "art" / "ui"
SS = 3  # 超采样倍率

WOOD_LIGHT = (138, 94, 54)
WOOD_MID = (104, 68, 38)
WOOD_DARK = (66, 41, 22)
WOOD_DEEP = (44, 27, 15)
GOLD = (214, 164, 92)
GOLD_LIGHT = (247, 214, 150)
INK = (38, 24, 13)
PARCH_LIGHT = (240, 224, 190)
PARCH_MID = (225, 203, 162)
PARCH_DARK = (196, 168, 124)


def _noise(size: tuple[int, int], seed: int, scale: float = 1.0) -> np.ndarray:
    rng = np.random.default_rng(seed)
    small = rng.random((max(2, int(size[1] / scale)), max(2, int(size[0] / scale))))
    image = Image.fromarray((small * 255).astype(np.uint8), "L")
    image = image.resize(size, Image.BICUBIC)
    return np.asarray(image, dtype=np.float32) / 255.0


def wood_texture(width: int, height: int, seed: int = 7, tone: float = 1.0) -> Image.Image:
    """横向木纹：底色渐变 + 波浪纹 + 少量木节 + 细噪声。"""
    base = np.zeros((height, width, 3), dtype=np.float32)
    top = np.array(WOOD_LIGHT, dtype=np.float32)
    bottom = np.array(WOOD_DARK, dtype=np.float32)
    for y in range(height):
        t = y / max(1, height - 1)
        base[y, :, :] = top * (1.0 - t) + bottom * t
    grain = np.zeros((height, width), dtype=np.float32)
    rng = random.Random(seed)
    for _ in range(26):
        phase = rng.uniform(0, math.tau)
        amp = rng.uniform(0.8, 3.4)
        freq = rng.uniform(0.04, 0.13)
        y0 = rng.uniform(0, height)
        thickness = rng.uniform(0.8, 2.6)
        alpha = rng.uniform(0.12, 0.30)
        for x in range(width):
            y = y0 + math.sin(phase + x * freq) * amp
            y_int = int(y) % height
            grain[y_int, x] += alpha
            if thickness > 1.0:
                grain[(y_int + 1) % height, x] += alpha * 0.6
    grain = np.clip(grain, 0.0, 0.5)
    base *= (1.0 - grain[..., None] * 0.72)
    noise = _noise((width, height), seed + 1, 2.0)
    base *= (0.90 + noise[..., None] * 0.18)
    base = base * tone
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB")


def rounded_mask(size: tuple[int, int], radius: int) -> Image.Image:
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1],
                                           radius=radius, fill=255)
    return mask


def bevel(img: Image.Image, radius: int, light: int = 90, dark: int = 120) -> Image.Image:
    """内描边高光 + 外描边阴影，做出 3px 深棕描边与顶部受光。"""
    size = img.size
    out = img.convert("RGBA")
    overlay = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    draw.rounded_rectangle([1, 1, size[0] - 2, size[1] - 2], radius=radius,
                           outline=(*GOLD_LIGHT, light), width=2)
    draw.line([(radius, 3), (size[0] - radius, 3)], fill=(*GOLD_LIGHT, light), width=2)
    draw.line([(3, radius), (3, size[1] - radius)], fill=(*GOLD_LIGHT, int(light * 0.7)), width=2)
    draw.line([(radius, size[1] - 3), (size[0] - radius, size[1] - 3)],
              fill=(0, 0, 0, dark), width=3)
    out.alpha_composite(overlay)
    border = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(border).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1],
                                             radius=radius, outline=(*INK, 235), width=2)
    out.alpha_composite(border)
    return out


def rivet(size: int = 16) -> Image.Image:
    big = size * 4
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    pad = big * 0.12
    draw.ellipse([pad, pad, big - pad, big - pad], fill=(*GOLD, 255), outline=(*INK, 240),
                 width=max(2, big // 16))
    draw.ellipse([big * 0.28, big * 0.26, big * 0.52, big * 0.5], fill=(*GOLD_LIGHT, 235))
    draw.arc([pad + 2, pad + 2, big - pad - 2, big - pad - 2], 20, 150,
             fill=(255, 255, 255, 90), width=max(1, big // 22))
    return img.resize((size, size), Image.LANCZOS)


def panel(width: int = 192, height: int = 192, radius: int = 20, seed: int = 7,
          parchment: bool = False) -> Image.Image:
    w, h = width * SS, height * SS
    r = radius * SS
    if parchment:
        base = Image.new("RGB", (w, h), PARCH_MID)
        arr = np.asarray(base, dtype=np.float32)
        mottle = _noise((w, h), seed + 5, 3.0)
        arr *= (0.92 + mottle[..., None] * 0.14)
        base = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")
        draw = ImageDraw.Draw(base)
        # 纸纤维
        rng = random.Random(seed + 2)
        for _ in range(90):
            x0 = rng.uniform(0, w)
            y0 = rng.uniform(0, h)
            length = rng.uniform(w * 0.05, w * 0.22)
            draw.line([(x0, y0), (x0 + length, y0 + rng.uniform(-3, 3))],
                      fill=(*PARCH_DARK, 40), width=SS)
        # 边缘压深（羊皮纸卷边）
        edge = Image.new("L", (w, h), 0)
        ImageDraw.Draw(edge).rounded_rectangle([0, 0, w - 1, h - 1], radius=r, fill=255)
        edge = edge.filter(ImageFilter.GaussianBlur(SS * 8))
        dark = Image.new("RGB", (w, h), PARCH_DARK)
        base = Image.composite(base, dark, edge)
    else:
        base = wood_texture(w, h, seed=seed)
    base = base.convert("RGBA")
    base.putalpha(rounded_mask((w, h), r))
    out = bevel(base, r, 80 if parchment else 110, 130)
    # 四角铆钉
    inset = int(16 * SS)
    riv = rivet(int(18 * SS))
    for x, y in ((inset, inset), (w - inset - riv.width, inset),
                 (inset, h - inset - riv.height), (w - inset - riv.width, h - inset - riv.height)):
        out.alpha_composite(riv, (x, y))
    return out.resize((width, height), Image.LANCZOS)


def button(state: str) -> Image.Image:
    width, height = 96, 48
    w, h = width * SS, height * SS
    r = 11 * SS
    tone = {"normal": 1.0, "hover": 1.16, "pressed": 0.82, "disabled": 0.72}[state]
    base = wood_texture(w, h, seed=13, tone=tone).convert("RGBA")
    if state == "disabled":
        gray = Image.new("RGB", (w, h), (86, 74, 62))
        base = Image.blend(base.convert("RGB"), gray, 0.55).convert("RGBA")
    base.putalpha(rounded_mask((w, h), r))
    draw = ImageDraw.Draw(base)
    if state == "pressed":
        draw.rounded_rectangle([SS * 3, SS * 4, w - SS * 3, h - SS * 3], radius=r,
                               fill=(24, 14, 8, 90))
        draw.line([(r, SS * 3), (w - r, SS * 3)], fill=(0, 0, 0, 150), width=SS * 3)
        draw.line([(r, h - SS * 5), (w - r, h - SS * 5)], fill=(*GOLD_LIGHT, 70), width=SS * 2)
    else:
        draw.line([(r, SS * 4), (w - r, SS * 4)], fill=(255, 239, 201, 110), width=SS * 2)
        draw.line([(r, h - SS * 4), (w - r, h - SS * 4)], fill=(0, 0, 0, 110), width=SS * 3)
    out = bevel(base, r, 70 if state == "disabled" else 120, 120)
    if state == "hover":
        glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ImageDraw.Draw(glow).rounded_rectangle([SS, SS, w - SS, h - SS], radius=r,
                                               outline=(*GOLD_LIGHT, 190), width=SS * 2)
        out.alpha_composite(glow.filter(ImageFilter.GaussianBlur(SS * 0.6)))
    for x in (int(11 * SS), w - int(11 * SS) - int(7 * SS)):
        out.alpha_composite(rivet(int(7 * SS)), (x, int((h - 7 * SS) / 2)))
    return out.resize((width, height), Image.LANCZOS)


def plaque() -> Image.Image:
    width, height = 240, 96
    w, h = width * SS, height * SS
    r = 14 * SS
    base = wood_texture(w, h, seed=23, tone=0.92).convert("RGBA")
    base.putalpha(rounded_mask((w, h), r))
    draw = ImageDraw.Draw(base)
    # 内嵌凹槽
    draw.rounded_rectangle([10 * SS, 10 * SS, w - 10 * SS, h - 10 * SS], radius=int(r * 0.7),
                           fill=(38, 23, 12, 120), outline=(0, 0, 0, 120), width=SS * 2)
    draw.rounded_rectangle([11 * SS, 11 * SS, w - 11 * SS, h - 11 * SS], radius=int(r * 0.7),
                           outline=(*GOLD_LIGHT, 60), width=SS)
    out = bevel(base, r, 120, 140)
    # 顶部两枚吊环铆钉
    for x in (int(w * 0.22), int(w * 0.78)):
        out.alpha_composite(rivet(int(12 * SS)), (x - int(6 * SS), int(4 * SS)))
    return out.resize((width, height), Image.LANCZOS)


def settlement_card() -> Image.Image:
    width = height = 240
    w = h = width * SS
    r = 18 * SS
    base = wood_texture(w, h, seed=31, tone=0.86).convert("RGBA")
    base.putalpha(rounded_mask((w, h), r))
    inner = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    idraw = ImageDraw.Draw(inner)
    pad = int(20 * SS)
    idraw.rounded_rectangle([pad, pad, w - pad, h - pad], radius=int(r * 0.6),
                            fill=(*PARCH_MID, 255), outline=(*INK, 200), width=SS * 2)
    inner = inner.filter(ImageFilter.GaussianBlur(SS * 0.4))
    base.alpha_composite(inner)
    mottle = _noise((w, h), 41, 3.0)
    arr = np.asarray(base, dtype=np.float32)
    arr[..., :3] *= (0.97 + mottle[..., None] * 0.05)
    base = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    out = bevel(base, r, 130, 150)
    for x, y in ((int(9 * SS), int(9 * SS)), (w - int(9 * SS) - int(16 * SS), int(9 * SS)),
                 (int(9 * SS), h - int(9 * SS) - int(16 * SS)),
                 (w - int(9 * SS) - int(16 * SS), h - int(9 * SS) - int(16 * SS))):
        out.alpha_composite(rivet(int(16 * SS)), (x, y))
    return out.resize((width, height), Image.LANCZOS)


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    outputs = {
        "ui_panel_wood.png": panel(192, 192, 20, 7, parchment=False),
        "ui_panel_parchment.png": panel(192, 192, 20, 11, parchment=True),
        "ui_button_normal.png": button("normal"),
        "ui_button_hover.png": button("hover"),
        "ui_button_pressed.png": button("pressed"),
        "ui_button_disabled.png": button("disabled"),
        "ui_plaque_timer.png": plaque(),
        "ui_card_settlement.png": settlement_card(),
    }
    rivet(32).save(OUT / "ui_rivet.png", optimize=True)
    for name, image in outputs.items():
        image.save(OUT / name, optimize=True)
        print(f"[ui-kit] {name} {image.size}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

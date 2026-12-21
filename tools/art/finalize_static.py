#!/usr/bin/env python3
"""把生成的大图裁掉水印并输出游戏用 1920×1080 成品。

用法：python3 tools/art/finalize_static.py
输入：art_src/generated/background、keyart、ui
输出：assets/art/courtyard、keyart、ui
"""

from pathlib import Path
from PIL import Image, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
TARGET = (1920, 1080)

# 生成工具会在角落留「AI 生成 / 小红书」水印；矩形内用中值滤波抹平纹理
# (源, 目标, 修补矩形, 底部裁切比例, 亮度, 对比, 饱和度, 暖色混合)
JOBS = [
    ("art_src/generated/background/courtyard_v3.jpg",
     "assets/art/courtyard/courtyard_bg_1920x1080.png", [], 0.08, 1.0, 1.06, 1.12, 0.06),
    ("art_src/generated/keyart/keyart_main.jpg",
     "assets/art/keyart/keyart_1920x1080.png", [(2230, 90, 2390, 190)], 0.08, 0.96, 1.05, 1.08, 0.05),
    ("art_src/generated/ui/tech_parchment.jpg",
     "assets/art/ui/tech_parchment_1920x1080.png", [(2250, 1300, 2520, 1430)], 0.0, 1.0, 1.02, 1.0, 0.0),
]


def finalize(src: Path, dst: Path, clean_rects: list,
             crop_bottom: float, brightness: float, contrast: float,
             saturation: float, warm: float) -> None:
    im = Image.open(src).convert("RGB")
    for rect in clean_rects:
        patch = im.crop(rect).filter(ImageFilter.MedianFilter(size=7))
        im.paste(patch, rect)
    w, h = im.size
    im = im.crop((0, 0, w, int(h * (1.0 - crop_bottom))))
    w, h = im.size
    target_ratio = TARGET[0] / TARGET[1]
    if w / h > target_ratio:
        new_w = int(round(h * target_ratio))
        left = (w - new_w) // 2
        im = im.crop((left, 0, left + new_w, h))
    else:
        new_h = int(round(w / target_ratio))
        top = (h - new_h) // 2
        im = im.crop((0, top, w, top + new_h))
    im = im.resize(TARGET, Image.LANCZOS)
    im = ImageEnhance.Brightness(im).enhance(brightness)
    im = ImageEnhance.Contrast(im).enhance(contrast)
    im = ImageEnhance.Color(im).enhance(saturation)
    if warm > 0.0:
        im = Image.blend(im, Image.new("RGB", im.size, (255, 226, 188)), warm)
    dst.parent.mkdir(parents=True, exist_ok=True)
    im.save(dst, optimize=True)
    print(f"[static] {src} -> {dst} {im.size}")


if __name__ == "__main__":
    for s, d, rects, crop, bright, contrast, sat, warm in JOBS:
        finalize(ROOT / s, ROOT / d, rects, crop, bright, contrast, sat, warm)

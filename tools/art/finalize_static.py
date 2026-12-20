#!/usr/bin/env python3
"""把生成的大图裁掉右下角水印并输出游戏用 16:9 成品。

用法：python3 tools/art/finalize_static.py
输入：art_src/generated/background、art_src/generated/keyart
输出：assets/art/courtyard、assets/art/keyart
"""

from pathlib import Path
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
TARGET = (1920, 1080)
CROP_BOTTOM = 0.08

# 生成工具会在角落留「AI 生成 / 小红书」水印；矩形内用中值滤波抹平石墙纹理
JOBS = [
    ("art_src/generated/background/courtyard_new.jpg",
     "assets/art/courtyard/courtyard_bg_1920x1080.png", []),
    ("art_src/generated/keyart/keyart_main.jpg",
     "assets/art/keyart/keyart_1920x1080.png", [(2230, 90, 2390, 190)]),
]


def finalize(src: Path, dst: Path, clean_rects: list) -> None:
    im = Image.open(src).convert("RGB")
    for rect in clean_rects:
        patch = im.crop(rect).filter(ImageFilter.MedianFilter(size=7))
        im.paste(patch, rect)
    w, h = im.size
    # 生成工具会在右下角打「AI 生成」水印，统一裁掉底部 8%
    im = im.crop((0, 0, w, int(h * (1.0 - CROP_BOTTOM))))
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
    dst.parent.mkdir(parents=True, exist_ok=True)
    im.save(dst, optimize=True)
    print(f"[static] {src} -> {dst} {im.size}")


if __name__ == "__main__":
    for s, d, rects in JOBS:
        finalize(ROOT / s, ROOT / d, rects)

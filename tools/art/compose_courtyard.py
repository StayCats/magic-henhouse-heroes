#!/usr/bin/env python3
"""把生成的草窝木箱合成到庭院底图的三个鸡窝槽位。

需要先运行 finalize_static.py 得到 1920×1080 底图，再运行本脚本。
槽位坐标与 BattleScene.NEST_SLOTS / CourtyardBackdrop.NEST_POSITIONS 一致，
以后改布局只需同步这里的 NEST_SLOTS。
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

from slice_sheet import chroma_key, keep_main_components

ROOT = Path(__file__).resolve().parents[2]
BG = ROOT / "assets/art/courtyard/courtyard_bg_1920x1080.png"
NEST_SRC = ROOT / "art_src/generated/props/nest_box.jpg"
NEST_OUT = ROOT / "assets/art/courtyard/nest_box.png"
NEST_SLOTS = [(254, 322), (254, 542), (254, 762)]
NEST_CENTER_OFFSET = 55
NEST_WIDTH = 210


def build_nest() -> Image.Image:
    rgb = Image.open(NEST_SRC).convert("RGB")
    keyed = chroma_key(np.asarray(rgb), (255, 0, 255), 70, 150)
    keyed[:, :, 3] = keep_main_components(keyed[:, :, 3], 0.03, 36)
    img = Image.fromarray(keyed, "RGBA")
    bbox = img.getbbox()
    if bbox is None:
        raise ValueError("nest keying produced empty image")
    img = img.crop(bbox)
    height = int(round(img.height * NEST_WIDTH / img.width))
    img = img.resize((NEST_WIDTH, height), Image.LANCZOS)
    # 草窝箱线条比底图硬，轻微柔化并降饱和，避免像贴纸
    img = ImageEnhance.Contrast(img).enhance(0.96)
    img = ImageEnhance.Color(img).enhance(0.95)
    NEST_OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(NEST_OUT)
    return img


def soft_shadow(img: Image.Image) -> Image.Image:
    """按 alpha 生成柔和落地阴影，放在箱子下层。"""
    pad = 24
    shadow = Image.new("RGBA", (img.width + pad * 2, img.height + pad * 2), (0, 0, 0, 0))
    alpha = img.split()[3]
    shadow.paste((30, 18, 8, 120), (pad, pad + 6), alpha)
    return shadow.filter(ImageFilter.GaussianBlur(9))


def main() -> None:
    nest = build_nest()
    shadow = soft_shadow(nest)
    bg = Image.open(BG).convert("RGBA")
    for x, y in sorted(NEST_SLOTS, key=lambda p: -p[1]):
        px = x - nest.width // 2
        py = y + NEST_CENTER_OFFSET - nest.height // 2
        bg.alpha_composite(shadow, (px - 24, py - 24))
        bg.alpha_composite(nest, (px, py))
    bg.convert("RGB").save(BG, optimize=True)
    print(f"[compose] nest {nest.size} -> {len(NEST_SLOTS)} slots on {BG.name}")


if __name__ == "__main__":
    main()

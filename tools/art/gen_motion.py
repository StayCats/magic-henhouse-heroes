#!/usr/bin/env python3
"""生成 K4 动效补帧：walk / happy / alert / death。

以现有切图管线的 idle / happy_0 / alert_0 帧为源，围绕「脚底基线」做位移、倾斜、
挤压与矢量特效叠加，输出同画布、同基线的新帧。这样新增帧与既有手绘帧风格一致，
不需要重新生成整张精灵表，也不会改动任何玩法数值。

用法：
    python3 tools/art/gen_motion.py            # 生成全部帧
    python3 tools/art/gen_motion.py --report   # 只打印清单，不写文件

依赖：pillow、numpy。
清单：tools/art/motion_manifest.json
输出：assets/art/anim/{heroes,hens,enemies}/
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MANIFEST = HERE / "motion_manifest.json"
ART = ROOT / "assets" / "art"

CREAM = (246, 238, 220)
GOLD_LIGHT = (255, 228, 156)
GOLD = (246, 196, 91)
INK = (51, 32, 15)
PINK = (240, 140, 180)
DUST = (238, 222, 194)


def load_rgba(path: Path) -> Image.Image:
    return Image.open(path).convert("RGBA")


def content_box(img: Image.Image) -> tuple[int, int, int, int]:
    alpha = np.asarray(img)[..., 3]
    ys, xs = np.nonzero(alpha > 8)
    if len(xs) == 0:
        raise ValueError("empty sprite")
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())


def transform(img: Image.Image, pivot: tuple[float, float], *,
              sx: float = 1.0, sy: float = 1.0, angle: float = 0.0,
              shear: float = 0.0, dx: float = 0.0, dy: float = 0.0) -> Image.Image:
    """围绕脚底 pivot 缩放 / 错切 / 旋转 / 平移，画布尺寸不变。"""
    px, py = pivot
    size = img.size
    # 错切：x' = x + shear * (y - py)，等价于上半身向前倾
    shear_matrix = (1.0, shear, -shear * py, 0.0, 1.0, 0.0)
    out = img.transform(size, Image.AFFINE, shear_matrix, resample=Image.BICUBIC)
    # PIL 的 AFFINE 是「输出 -> 输入」的逆映射，所以缩放系数要取倒数
    inv_sx = 1.0 / sx
    inv_sy = 1.0 / sy
    scale_matrix = (inv_sx, 0.0, px * (1.0 - inv_sx), 0.0, inv_sy, py * (1.0 - inv_sy))
    out = out.transform(size, Image.AFFINE, scale_matrix, resample=Image.BICUBIC)
    if abs(angle) > 0.01:
        out = out.rotate(angle, resample=Image.BICUBIC, center=(px, py), expand=False)
    if abs(dx) > 0.01 or abs(dy) > 0.01:
        shift = (1.0, 0.0, -dx, 0.0, 1.0, -dy)
        out = out.transform(size, Image.AFFINE, shift, resample=Image.BICUBIC)
    return out


def dust(draw: ImageDraw.ImageDraw, cx: float, cy: float, radius: float,
         alpha: int = 80, spread: float = 1.0) -> None:
    """脚边扬尘：三团错开的椭圆，压在最下层。"""
    for ox, oy, rx, ry, a in (
        (-radius * 0.9, -radius * 0.12, radius * 0.62, radius * 0.26, alpha),
        (radius * 0.15, -radius * 0.05, radius * 0.75, radius * 0.3, int(alpha * 0.8)),
        (radius * 0.95, -radius * 0.14, radius * 0.5, radius * 0.22, int(alpha * 0.65)),
    ):
        draw.ellipse([cx + ox * spread - rx, cy + oy - ry,
                      cx + ox * spread + rx, cy + oy + ry],
                     fill=(*DUST, a))


def speed_lines(draw: ImageDraw.ImageDraw, cx: float, cy: float, facing: int,
                length: float, count: int = 3, alpha: int = 60) -> None:
    """朝向后方的速度线。facing=1 向右冲锋，线条在左侧。"""
    for i in range(count):
        y = cy - length * 0.38 + i * length * 0.3
        x0 = cx - facing * (length * (0.55 + 0.1 * i))
        x1 = x0 - facing * length * 0.55
        draw.line([(x0, y), (x1, y - length * 0.04)], fill=(*CREAM, alpha),
                  width=max(1, int(length * 0.055)))


def sparkle(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float,
            color: tuple[int, int, int] = GOLD_LIGHT, alpha: int = 220) -> None:
    points = []
    for i in range(8):
        angle = math.pi / 4.0 * i
        radius = r if i % 2 == 0 else r * 0.24
        points.append((cx + math.cos(angle) * radius, cy + math.sin(angle) * radius))
    draw.polygon(points, fill=(*color, alpha))


def heart(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float,
          alpha: int = 230) -> None:
    draw.ellipse([cx - r, cy - r * 0.9, cx, cy + r * 0.1], fill=(*PINK, alpha))
    draw.ellipse([cx, cy - r * 0.9, cx + r, cy + r * 0.1], fill=(*PINK, alpha))
    draw.polygon([(cx - r * 0.96, cy - r * 0.05), (cx + r * 0.96, cy - r * 0.05),
                  (cx, cy + r)], fill=(*PINK, alpha))


def alert_mark(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float) -> None:
    """头顶惊叹号：奶油底 + 深棕描边，和 UI 描边语言一致。"""
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(*CREAM, 236),
                 outline=(*INK, 235), width=max(2, int(r * 0.13)))
    draw.rounded_rectangle([cx - r * 0.17, cy - r * 0.62, cx + r * 0.17, cy + r * 0.16],
                           radius=r * 0.16, fill=(*INK, 240))
    draw.ellipse([cx - r * 0.19, cy + r * 0.34, cx + r * 0.19, cy + r * 0.72],
                 fill=(*INK, 240))


def compose(base: Image.Image, effects, pivot: tuple[float, float], *,
            sx: float = 1.0, sy: float = 1.0, angle: float = 0.0,
            shear: float = 0.0, dx: float = 0.0, dy: float = 0.0,
            fade: float = 1.0) -> Image.Image:
    layer = transform(base, pivot, sx=sx, sy=sy, angle=angle, shear=shear, dx=dx, dy=dy)
    if fade < 1.0:
        alpha = layer.getchannel("A").point(lambda value: int(value * fade))
        layer.putalpha(alpha)
    if effects is None:
        return layer
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    effects(ImageDraw.Draw(overlay))
    overlay.alpha_composite(layer)
    return overlay


def walk_frames(base: Image.Image, box: tuple[int, int, int, int],
                pivot: tuple[float, float], canvas: int,
                facing: int) -> list[Image.Image]:
    k = canvas / 128.0
    bounce = 3.0 * k
    frames = []
    # 三帧循环：左踏 / 过渡 / 右踏，靠倾斜 + 前后位移 + 扬尘表达步频
    for index, (angle, shear, dx, sy) in enumerate((
        (4.2, 0.055, -2.2, 0.99),
        (0.0, 0.075, 1.0, 0.975),
        (-4.2, 0.055, 2.2, 0.99),
    )):
        def effects(draw, index=index):
            dust(draw, pivot[0] + facing * 10 * k, pivot[1] - 1 * k, 24 * k, 100)
            speed_lines(draw, pivot[0] - facing * 24 * k, pivot[1] - 50 * k, facing,
                        44 * k, 3, 90)
            if index == 1:
                sparkle(draw, box[0] - 6 * k, box[1] + 34 * k, 3.0 * k, GOLD_LIGHT, 170)
        frames.append(compose(base, effects, pivot, sx=1.0 + 0.008 * (index - 1),
                              sy=sy, angle=angle * facing, shear=shear * facing,
                              dx=dx * facing * k, dy=-bounce if index == 1 else 0.0))
    return frames


def death_frames(base: Image.Image, box: tuple[int, int, int, int],
                 pivot: tuple[float, float], canvas: int,
                 facing: int, count: int) -> list[Image.Image]:
    """死亡 = 塌陷 + 侧倒：整体压低到画布内，不留悬空脚底。"""
    k = canvas / 128.0
    steps = [
        (4.0, 1.02, 0.86, 1.0),
        (7.0, 1.06, 0.62, 0.94),
        (9.0, 1.08, 0.44, 0.86),
        (10.0, 1.06, 0.32, 0.76),
    ]
    frames = []
    for i in range(count):
        angle, sx, sy, fade = steps[min(i, len(steps) - 1)]
        def effects(draw, i=i):
            dust(draw, pivot[0] + facing * 12 * k, pivot[1] - 1 * k,
                 (24 + 10 * i) * k, 130)
            for n in range(2 + i):
                sparkle(draw, pivot[0] + facing * (18 + n * 12) * k,
                        pivot[1] - (14 + n * 7) * k, 2.6 * k, CREAM, 140 - i * 22)
        frames.append(compose(base, effects, pivot, sx=sx, sy=sy,
                              angle=angle * facing, dx=-facing * 2.0 * k * i,
                              dy=3.0 * k * i, fade=fade))
    return frames


def happy_frames(base: Image.Image, box: tuple[int, int, int, int],
                 pivot: tuple[float, float], canvas: int,
                 count: int) -> list[Image.Image]:
    k = canvas / 128.0
    left_band = max(8.0, box[0] - 14 * k)
    frames = []
    for i in range(count):
        hop = 7.0 if i % 2 == 0 else 2.0
        def effects(draw, i=i):
            for n in range(3):
                sparkle(draw, left_band + (n % 2) * 10 * k,
                        box[1] + (70 + n * 26 + i * 5) * k,
                        (3.4 + n * 0.5) * k, GOLD_LIGHT, 210)
            heart(draw, left_band + 16 * k, box[1] + (34 + i * 8) * k, 5.0 * k, 225)
        frames.append(compose(base, effects, pivot, sx=1.0 + 0.012 * i,
                              sy=1.0 - 0.014 * i, angle=-2.0 if i % 2 == 0 else 1.2,
                              dx=2.0 * k * (1 if i % 2 else -1), dy=-hop * k))
    return frames


def alert_frames(base: Image.Image, box: tuple[int, int, int, int],
                 pivot: tuple[float, float], canvas: int,
                 count: int) -> list[Image.Image]:
    k = canvas / 128.0
    mark_x = max(20.0, min(box[0] - 16 * k, canvas - 24 * k))
    mark_y = box[1] + 26 * k
    frames = []
    for i in range(count):
        def effects(draw, i=i):
            alert_mark(draw, mark_x, mark_y, 10.0 * k)
            for n in range(3):
                draw.line([(box[2] - (10 + n * 9) * k, box[1] + (30 + n * 9) * k),
                           (box[2] - (4 + n * 9) * k, box[1] + (34 + n * 9) * k)],
                          fill=(*CREAM, 170), width=int(2 * k))
        frames.append(compose(base, effects, pivot, sx=1.012 + 0.01 * i,
                              sy=1.028 + 0.012 * i, angle=1.6 * (1 if i % 2 else -1),
                              dy=-2.0 * k * i))
    return frames


def action_frames(action: str, base: Image.Image, box: tuple[int, int, int, int],
                  pivot: tuple[float, float], canvas: int, facing: int,
                  count: int) -> list[Image.Image]:
    if action == "walk":
        return walk_frames(base, box, pivot, canvas, facing)
    if action == "death":
        return death_frames(base, box, pivot, canvas, facing, count)
    if action == "happy":
        return happy_frames(base, box, pivot, canvas, count)
    if action == "alert":
        return alert_frames(base, box, pivot, canvas, count)
    raise ValueError(f"unknown action {action}")


FACE = {"hero": 1, "enemy": -1, "boss": -1, "hen": 1}


def output_path(group: str, ident: str, action: str, index: int) -> Path:
    if group == "hero":
        return ART / "anim/heroes" / f"hero_{ident}_{action}_{index}.png"
    if group == "hen":
        return ART / "anim/hens" / f"hen_{ident}_{action}_{index}.png"
    if group == "boss":
        return ART / "anim/enemies" / f"boss_{ident}_{action}_{index}.png"
    return ART / "anim/enemies" / f"enemy_{ident}_{action}_{index}.png"


def main() -> int:
    parser = argparse.ArgumentParser(description="生成 walk / happy / alert / death 补帧")
    parser.add_argument("--report", action="store_true", help="只打印清单")
    args = parser.parse_args()

    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    canvas_by_group = manifest["canvas"]
    baseline_by_group = manifest["baseline"]
    total = 0
    for entry in manifest["motion"]:
        group = entry["group"]
        ident = entry["id"]
        action = entry["action"]
        count = int(entry["frames"])
        start = int(entry.get("start", 0))
        canvas = int(canvas_by_group[group])
        baseline = float(baseline_by_group[group])
        source = ART / entry["source"]
        base = load_rgba(source)
        x0, _y0, x1, y1 = content_box(base)
        box = (x0, _y0, x1, y1)
        pivot = ((x0 + x1) * 0.5, min(baseline, y1))
        frames = action_frames(action, base, box, pivot, canvas, FACE[group], count)
        for offset, frame in enumerate(frames):
            index = start + offset
            dest = output_path(group, ident, action, index)
            if args.report:
                print(f"{dest.relative_to(ROOT)}  <- {source.name} ({action} {index})")
            else:
                dest.parent.mkdir(parents=True, exist_ok=True)
                frame.save(dest, optimize=True)
            total += 1
    verb = "清单" if args.report else "已生成"
    print(f"[motion] {verb} {total} 帧")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

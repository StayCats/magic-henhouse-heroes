#!/usr/bin/env python3
# 视觉 A/B 量测：过曝像素比例 + 亮度分位数（p95 / p99）
# 用法：
#   python3 docs/art/visual-audit/tools/measure_visual.py before.png after.png
#   python3 docs/art/visual-audit/tools/measure_visual.py after.png --crop 60,100,1220,540
#   python3 ... --json --assert-p95 0.80 0.86 --assert-over 0.4
# 依赖：pillow、numpy（pip install pillow numpy）

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

try:
    import numpy as np
    from PIL import Image
except ImportError as exc:  # pragma: no cover
    print(f"缺少依赖：{exc}。请先安装 pillow / numpy", file=sys.stderr)
    raise SystemExit(2)


def load_luma(path: Path, crop: tuple[int, int, int, int] | None) -> np.ndarray:
    image = Image.open(path).convert("RGB")
    if crop is not None:
        x0, y0, x1, y1 = crop
        if not (0 <= x0 < x1 <= image.width and 0 <= y0 < y1 <= image.height):
            raise ValueError(f"crop 超出图像范围：{crop}，图像 {image.width}x{image.height}")
        image = image.crop((x0, y0, x1, y1))
    rgb = np.asarray(image, dtype=np.float32) / 255.0
    return 0.2126 * rgb[:, :, 0] + 0.7152 * rgb[:, :, 1] + 0.0722 * rgb[:, :, 2]


def measure(path: Path, crop, threshold: float) -> dict:
    luma = load_luma(path, crop)
    flat = luma.reshape(-1)
    return {
        "file": str(path),
        "width": int(luma.shape[1]),
        "height": int(luma.shape[0]),
        "mean": round(float(flat.mean()), 4),
        "p50": round(float(np.percentile(flat, 50)), 4),
        "p95": round(float(np.percentile(flat, 95)), 4),
        "p99": round(float(np.percentile(flat, 99)), 4),
        "max": round(float(flat.max()), 4),
        "overexposed_pct": round(float((flat >= threshold).mean() * 100.0), 4),
        "threshold": threshold,
    }


def parse_crop(value: str):
    parts = [int(v.strip()) for v in value.split(",")]
    if len(parts) != 4:
        raise argparse.ArgumentTypeError("crop 需要 x0,y0,x1,y1 四个整数")
    return tuple(parts)


def main() -> int:
    parser = argparse.ArgumentParser(description="量测截图的过曝比例与亮度分位数（K1 验收）")
    parser.add_argument("images", nargs="+", type=Path, help="一张或多张 PNG 截图")
    parser.add_argument("--crop", type=parse_crop, default=None,
                        help="量测区域 x0,y0,x1,y1（像素，默认整图）")
    parser.add_argument("--threshold", type=float, default=0.99,
                        help="过曝判定亮度阈值，默认 0.99")
    parser.add_argument("--json", action="store_true", help="输出 JSON")
    parser.add_argument("--assert-p95", nargs=2, type=float, metavar=("MIN", "MAX"),
                        help="p95 亮度必须落在 [MIN, MAX] 内，否则返回 1")
    parser.add_argument("--assert-over", type=float, default=None,
                        help="过曝像素百分比上限，否则返回 1")
    args = parser.parse_args()

    results = []
    failed = False
    for path in args.images:
        if not path.exists():
            print(f"文件不存在：{path}", file=sys.stderr)
            return 2
        item = measure(path, args.crop, args.threshold)
        results.append(item)
        if args.assert_p95 is not None:
            low, high = args.assert_p95
            if not (low <= item["p95"] <= high):
                failed = True
        if args.assert_over is not None and item["overexposed_pct"] > args.assert_over:
            failed = True

    if args.json:
        print(json.dumps(results, ensure_ascii=False, indent=2))
    else:
        print(f"{'file':<42} {'mean':>7} {'p50':>7} {'p95':>7} {'p99':>7} {'over%':>8}")
        for item in results:
            print(f"{item['file']:<42} {item['mean']:>7.3f} {item['p50']:>7.3f} "
                  f"{item['p95']:>7.3f} {item['p99']:>7.3f} {item['overexposed_pct']:>7.3f}%")
        if args.assert_p95 is not None or args.assert_over is not None:
            print("PASS" if not failed else "FAIL")
    return 0 if not failed else 1


if __name__ == "__main__":
    raise SystemExit(main())

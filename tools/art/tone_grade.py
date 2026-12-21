#!/usr/bin/env python3
"""对已生成的大图做高光滚降（highlight rolloff），把过曝像素压回可读范围。

口径（对应 K4 验收：过曝像素 ≤0.4%、p95 亮度 0.80~0.86）：
- 中间调轻微提亮（lift），高光按 shoulder 压缩到 ceiling，暗部保持不动；
- 只改大图资产，不改任何游戏代码 / 数值。

用法：
    python3 tools/art/tone_grade.py            # 对清单内文件做一次滚降
    python3 tools/art/tone_grade.py --force    # 忽略已处理标记，强制重跑
    python3 tools/art/tone_grade.py --report   # 只报告当前过曝 / p95

依赖：pillow、numpy。
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
MARKER = ROOT / "assets" / "art" / ".tone_grade.json"

TARGETS = [
    "assets/art/courtyard/courtyard_bg_1920x1080.png",
    "assets/art/ui/tech_parchment_1920x1080.png",
    "assets/art/keyart/keyart_1920x1080.png",
]

# 滚降参数：knee 以下保持原样并轻微提亮，knee 以上压缩到 ceiling
PARAMS = {"lift": 1.02, "knee": 0.78, "ceiling": 0.95, "saturation": 1.02}


def apply_curve(rgb: np.ndarray, params: dict) -> np.ndarray:
    lift = params["lift"]
    knee = params["knee"]
    ceiling = params["ceiling"]
    value = np.clip(rgb * lift, 0.0, 1.2)
    luma = 0.2126 * value[..., 0] + 0.7152 * value[..., 1] + 0.0722 * value[..., 2]
    t = np.clip((luma - knee) / max(1e-6, 1.0 - knee), 0.0, 1.0)
    graded_luma = np.where(luma > knee, knee + (ceiling - knee) * t, luma)
    scale = np.where(luma > 1e-5, graded_luma / np.maximum(luma, 1e-5), 1.0)
    out = value * scale[..., None]
    gray = 0.2126 * out[..., 0] + 0.7152 * out[..., 1] + 0.0722 * out[..., 2]
    out = gray[..., None] + (out - gray[..., None]) * params["saturation"]
    return np.clip(out, 0.0, 1.0)


def report(path: Path) -> None:
    rgb = np.asarray(Image.open(path).convert("RGB"), dtype=np.float32) / 255.0
    luma = 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]
    print(f"  {path.relative_to(ROOT)}  过曝 {np.mean(luma >= 0.98) * 100:.3f}%  "
          f"p95 {np.percentile(luma, 95):.4f}  mean {luma.mean():.4f}")


def main() -> int:
    parser = argparse.ArgumentParser(description="大图高光滚降")
    parser.add_argument("--force", action="store_true")
    parser.add_argument("--report", action="store_true")
    args = parser.parse_args()

    records = json.loads(MARKER.read_text(encoding="utf-8")) if MARKER.exists() else {}
    for target in TARGETS:
        path = ROOT / target
        if not path.exists():
            continue
        if args.report:
            print("[grade] 现有资产：")
            report(path)
            continue
        if target in records and not args.force:
            print(f"[grade] 跳过（已处理）：{target}")
            continue
        image = Image.open(path).convert("RGB")
        rgb = np.asarray(image, dtype=np.float32) / 255.0
        before = float(np.mean(0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]))
        graded = apply_curve(rgb, PARAMS)
        result = Image.fromarray((graded * 255.0 + 0.5).astype(np.uint8), "RGB")
        result.save(path, optimize=True)
        records[target] = {"params": PARAMS, "mean_before": before}
        print(f"[grade] {target} 已滚降")
    if not args.report:
        MARKER.write_text(json.dumps(records, ensure_ascii=False, indent=2), encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

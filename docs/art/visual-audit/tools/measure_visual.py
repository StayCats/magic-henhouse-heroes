#!/usr/bin/env python3
"""视觉审计测量：过曝像素占比、p95 亮度、静止帧占比。

用法：
    python3 measure_visual.py --dir docs/art/visual-audit/screens/after
    python3 measure_visual.py --before docs/art/visual-audit/screens/before \
        --after docs/art/visual-audit/screens/after
    python3 measure_visual.py --before ... --after ... --json docs/art/visual-audit/metrics.json

指标口径（与 docs/art/visual-audit/VISUAL_AUDIT.md 一致）：
- 过曝像素：sRGB 相对亮度 >= OVEREXPOSED_LUMA(0.98) 的不透明像素占比，目标 <= 0.4%。
- p95 亮度：全部不透明像素相对亮度的 95 分位，目标 0.80 ~ 0.86。
- 静止帧占比：同一场景连续采样帧（文件名 <scene>_anim_<n>.png）中，
  相邻两帧变化像素占比 < STATIC_DIFF_RATIO(1%) 视为静止帧；静止帧 / 总帧对数，目标 <= 40%。

依赖：pillow、numpy（仓库外安装，见 VISUAL_AUDIT.md）。
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

try:
    import numpy as np
    from PIL import Image
except ImportError:  # pragma: no cover - 工具链缺失时给出可执行提示
    sys.exit("需要 pillow 与 numpy：pip install pillow numpy")

OVEREXPOSED_LUMA = 0.98
TARGET_OVEREXPOSED = 0.004
TARGET_P95 = (0.80, 0.86)
STATIC_DIFF_RATIO = 0.01
PIXEL_DELTA = 2 / 255.0
ANIM_PATTERN = re.compile(r"^(?P<scene>.+)_anim_(?P<index>\d+)\.png$")
# UI 专属画面（结算遮罩 / 科技树羊皮纸）亮度基线不同，单独列示，不参与主画面判定
UI_SCENES = {"settlement", "tech"}


def scene_group(name: str) -> str:
    if ANIM_PATTERN.match(name):
        return "anim"
    return "ui" if name[:-4] in UI_SCENES else "gameplay"


def srgb_luminance(rgb: np.ndarray) -> np.ndarray:
    """Rec.709 相对亮度（输入 0..1 sRGB）。"""
    return 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]


def load_image(path: Path) -> np.ndarray:
    image = Image.open(path).convert("RGB")
    return np.asarray(image, dtype=np.float32) / 255.0


def frame_metrics(path: Path) -> dict:
    rgb = load_image(path)
    luma = srgb_luminance(rgb)
    return {
        "file": path.name,
        "width": int(rgb.shape[1]),
        "height": int(rgb.shape[0]),
        "overexposed_ratio": float(np.mean(luma >= OVEREXPOSED_LUMA)),
        "p95_luminance": float(np.percentile(luma, 95)),
        "mean_luminance": float(np.mean(luma)),
    }


def static_frame_ratio(files: list[Path]) -> tuple[float | None, int]:
    """返回（静止帧占比, 采样帧对数）。没有连续帧时返回 (None, 0)。"""
    groups: dict[str, list[tuple[int, Path]]] = {}
    for path in files:
        match = ANIM_PATTERN.match(path.name)
        if match:
            groups.setdefault(match.group("scene"), []).append((int(match.group("index")), path))
    pairs = 0
    static = 0
    for entries in groups.values():
        entries.sort(key=lambda item: item[0])
        if len(entries) < 2:
            continue
        previous = load_image(entries[0][1])
        for _index, path in entries[1:]:
            current = load_image(path)
            if current.shape != previous.shape:
                previous = current
                continue
            delta = np.max(np.abs(current - previous), axis=2)
            changed = float(np.mean(delta > PIXEL_DELTA))
            pairs += 1
            if changed < STATIC_DIFF_RATIO:
                static += 1
            previous = current
    if pairs == 0:
        return None, 0
    return static / pairs, pairs


def scene_aggregate(metrics: list[dict]) -> dict:
    if not metrics:
        return {"frames": 0, "overexposed_ratio": None, "p95_luminance": None, "mean_luminance": None}
    return {
        "frames": len(metrics),
        "overexposed_ratio": float(np.mean([m["overexposed_ratio"] for m in metrics])),
        "p95_luminance": float(np.mean([m["p95_luminance"] for m in metrics])),
        "mean_luminance": float(np.mean([m["mean_luminance"] for m in metrics])),
    }


def measure_dir(directory: Path) -> dict:
    files = sorted(p for p in directory.glob("*.png") if not p.name.startswith("."))
    metrics = [frame_metrics(p) for p in files]
    static, pairs = static_frame_ratio(files)
    gameplay = [m for m in metrics if scene_group(m["file"]) == "gameplay"]
    ui = [m for m in metrics if scene_group(m["file"]) == "ui"]
    return {
        "dir": str(directory),
        "frames": metrics,
        "primary": scene_aggregate(gameplay),
        "ui_aggregate": scene_aggregate(ui),
        "static_frame_ratio": static,
        "frame_pairs": pairs,
    }


def verdict(result: dict) -> dict:
    primary = result["primary"]
    over = primary["overexposed_ratio"]
    p95 = primary["p95_luminance"]
    static = result["static_frame_ratio"]
    return {
        "overexposed_ok": over is not None and over <= TARGET_OVEREXPOSED,
        "p95_ok": p95 is not None and TARGET_P95[0] <= p95 <= TARGET_P95[1],
        "static_ok": static is not None and static <= 0.4,
        "pass": (
            over is not None and over <= TARGET_OVEREXPOSED
            and p95 is not None and TARGET_P95[0] <= p95 <= TARGET_P95[1]
            and static is not None and static <= 0.4
        ),
    }


def fmt_pct(value: float | None) -> str:
    return "—" if value is None else f"{value * 100:.3f}%"


def fmt_num(value: float | None) -> str:
    return "—" if value is None else f"{value:.4f}"


def print_table(results: dict[str, dict]) -> None:
    header = (f"| {'场景':<14} | {'过曝像素':>9} | {'p95 亮度':>8} | "
              f"{'静止帧':>7} | 主画面结论 |")
    print(header)
    print("| " + " | ".join(["---"] * 5) + " |")
    for name, result in results.items():
        primary = result["primary"]
        ui = result["ui_aggregate"]
        check = verdict(result)
        print(f"| {name:<14} | {fmt_pct(primary['overexposed_ratio']):>9} | "
              f"{fmt_num(primary['p95_luminance']):>8} | "
              f"{fmt_pct(result['static_frame_ratio']):>7} | {'PASS' if check['pass'] else 'CHECK'} |")
        if ui["frames"] > 0:
            print(f"|   └ UI 画面      | {fmt_pct(ui['overexposed_ratio']):>9} | "
                  f"{fmt_num(ui['p95_luminance']):>8} | {'—':>7} | 参考 |")


def main() -> int:
    parser = argparse.ArgumentParser(description="视觉审计：过曝 / p95 亮度 / 静止帧占比")
    parser.add_argument("--dir", type=Path, help="单目录测量")
    parser.add_argument("--label", default=None, help="单目录测量的场景名")
    parser.add_argument("--before", type=Path, help="A/B 的 before 目录")
    parser.add_argument("--after", type=Path, help="A/B 的 after 目录")
    parser.add_argument("--json", type=Path, default=None, help="写出 JSON 报告")
    args = parser.parse_args()

    if args.dir is None and args.before is None and args.after is None:
        parser.error("至少提供 --dir 或 --before/--after")

    results: dict[str, dict] = {}
    if args.dir is not None:
        results[args.label or args.dir.name] = measure_dir(args.dir)
    if args.before is not None:
        results["before"] = measure_dir(args.before)
    if args.after is not None:
        results["after"] = measure_dir(args.after)

    print_table(results)
    print()
    for name, result in results.items():
        check = verdict(result)
        print(f"[{name}] 目标 | 过曝 <= {TARGET_OVEREXPOSED * 100:.1f}% "
              f"({'OK' if check['overexposed_ok'] else 'NG'}) | "
              f"p95 {TARGET_P95[0]:.2f}–{TARGET_P95[1]:.2f} ({'OK' if check['p95_ok'] else 'NG'}) | "
              f"静止帧 <= 40% ({'OK' if check['static_ok'] else 'NG'}) | "
              f"帧对 {result['frame_pairs']}")

    if args.json is not None:
        payload = {
            "thresholds": {
                "overexposed_luma": OVEREXPOSED_LUMA,
                "overexposed_target": TARGET_OVEREXPOSED,
                "p95_target": list(TARGET_P95),
                "static_target": 0.4,
                "static_diff_ratio": STATIC_DIFF_RATIO,
            },
            "results": {name: {**result, "verdict": verdict(result)} for name, result in results.items()},
        }
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"\nJSON 已写出：{args.json}")

    # A/B 时以 after 为验收对象，before 仅作对照，避免历史基线不达标导致 CI 误报
    if args.after is not None:
        return 0 if verdict(results["after"])["pass"] else 1
    return 0 if all(verdict(r)["pass"] for r in results.values()) else 1


if __name__ == "__main__":
    raise SystemExit(main())

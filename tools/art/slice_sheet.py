#!/usr/bin/env python3
"""网格切图：把品红底的多帧大图切成独立 RGBA 精灵帧。

依赖：pillow、numpy（安装：python3 -m pip install pillow numpy）

用法：
    python3 tools/art/slice_sheet.py                    # 读取默认 manifest
    python3 tools/art/slice_sheet.py --only hens_core   # 只处理一张
    python3 tools/art/slice_sheet.py --sheet a.jpg --cols 5 --rows 3 \
        --size 256 --out assets/art/anim/hens --prefix hen_normal

约定：
    1. 大图必须等分网格，单元格内角色四周至少留 24px（512 单元）。
    2. 背景为纯品红 #FF00FF；按颜色距离生成 alpha，并做品红去溢色。
    3. 每帧统一按「脚底基线 = 画布高度 * baseline」落位，水平居中。
    4. 只保留与主剪影相连或紧邻的连通块，自动丢弃水印/杂点。
    5. 输出命名：<prefix>_<action>_<index>.png，帧号从 0 开始。
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_MANIFEST = ROOT / "art_src/generated/sheets/manifest.json"

DEFAULTS = {
    "key": [255, 0, 255],
    "key_low": 70.0,
    "key_high": 150.0,
    "baseline": 0.85,
    "content_height": 0.76,
    "content_width": 0.86,
    "padding": 24,
    "min_component_ratio": 0.04,
    "component_margin": 40,
}


def chroma_key(rgb: np.ndarray, key: tuple[int, int, int],
               low: float, high: float) -> np.ndarray:
    """按到品红背景色的距离生成 alpha，并压制边缘品红溢色。"""
    diff = rgb.astype(np.float32) - np.array(key, dtype=np.float32)
    dist = np.sqrt(np.sum(diff * diff, axis=2))
    alpha = np.clip((dist - low) / max(1e-6, high - low), 0.0, 1.0)
    alpha[alpha < 0.06] = 0.0

    # 品红溢色：红/蓝同时高于绿时，把红蓝压回绿色附近
    r, g, b = rgb[:, :, 0].astype(np.float32), rgb[:, :, 1].astype(np.float32), rgb[:, :, 2].astype(np.float32)
    spill = np.minimum(r, b) - g
    edge = (alpha > 0.0) & (alpha < 0.98) & (spill > 8.0)
    r[edge] -= spill[edge] * 0.85
    b[edge] -= spill[edge] * 0.85
    # 生成模型常带一层品红投影：红/蓝远高于绿的区域直接判为背景
    shadow = spill > 45.0
    alpha[shadow] = 0.0
    rgb = np.stack([np.clip(r, 0, 255), np.clip(g, 0, 255), np.clip(b, 0, 255)], axis=2)
    return np.dstack([rgb, alpha * 255.0]).astype(np.uint8)


def keep_main_components(alpha: np.ndarray, min_ratio: float,
                         margin: int) -> np.ndarray:
    """保留主剪影及紧邻连通块，去掉水印、孤立杂点。"""
    mask = alpha > 32
    if not mask.any():
        return alpha
    h, w = mask.shape
    labels = np.zeros((h, w), dtype=np.int32)
    components: list[dict] = []
    current = 0
    for sy in range(h):
        row = mask[sy]
        for sx in range(w):
            if not row[sx] or labels[sy, sx]:
                continue
            current += 1
            stack = [(sy, sx)]
            labels[sy, sx] = current
            area = 0
            x0 = x1 = sx
            y0 = y1 = sy
            while stack:
                y, x = stack.pop()
                area += 1
                x0 = min(x0, x); x1 = max(x1, x)
                y0 = min(y0, y); y1 = max(y1, y)
                for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not labels[ny, nx]:
                        labels[ny, nx] = current
                        stack.append((ny, nx))
            components.append({"id": current, "area": area,
                               "bbox": (x0, y0, x1, y1)})
    if not components:
        return alpha
    main = max(components, key=lambda c: c["area"])
    mx0, my0, mx1, my1 = main["bbox"]
    threshold = max(24, main["area"] * min_ratio)
    keep = np.zeros_like(mask)
    for comp in components:
        x0, y0, x1, y1 = comp["bbox"]
        near = (x1 >= mx0 - margin and x0 <= mx1 + margin
                and y1 >= my0 - margin and y0 <= my1 + margin)
        if comp["area"] >= threshold or near:
            keep |= labels == comp["id"]
    out = alpha.copy()
    out[~keep] = 0
    return out


def fit_frame(rgba: np.ndarray, size: int, cfg: dict) -> Image.Image:
    """缩放到目标画布：高度占 content_height，脚底对齐 baseline。"""
    img = Image.fromarray(rgba, "RGBA")
    bbox = img.getbbox()
    if bbox is None:
        return Image.new("RGBA", (size, size), (0, 0, 0, 0))
    img = img.crop(bbox)
    bw, bh = img.size
    pad = int(cfg.get("padding", 24) * size / 512.0)
    inner = max(1, size - pad * 2)
    scale = min(inner * cfg["content_height"] / bh, inner * cfg["content_width"] / bw)
    tw = max(1, int(round(bw * scale)))
    th = max(1, int(round(bh * scale)))
    img = img.resize((tw, th), Image.LANCZOS)

    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    x = (size - tw) // 2
    y = int(round(size * cfg["baseline"])) - th
    canvas.alpha_composite(img, (max(0, x), max(0, y)))
    return canvas


def process_sheet(spec: dict, base: Path, cfg: dict, preview_dir: Path | None) -> list[dict]:
    src = (base / spec["source"]).resolve()
    cols, rows = int(spec["cols"]), int(spec["rows"])
    size = int(spec.get("size", 128))
    out_dir = (ROOT / spec["out"]).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    names = spec.get("names", [])

    rgb = np.asarray(Image.open(src).convert("RGB"))
    keyed = chroma_key(rgb, tuple(cfg["key"]), cfg["key_low"], cfg["key_high"])
    ch, cw = keyed.shape[0] // rows, keyed.shape[1] // cols
    meta = []
    previews = []

    for r in range(rows):
        for c in range(cols):
            name = None
            if r < len(names) and c < len(names[r]):
                name = names[r][c]
            if not name:
                continue
            cell = keyed[r * ch:(r + 1) * ch, c * cw:(c + 1) * cw]
            cell[:, :, 3] = keep_main_components(
                cell[:, :, 3], cfg["min_component_ratio"], cfg["component_margin"])
            frame = fit_frame(cell, size, cfg)
            path = out_dir / f"{name}.png"
            frame.save(path)
            previews.append(frame)
            meta.append({
                "name": name,
                "file": str(path.relative_to(ROOT)),
                "cell": [c, r],
                "source_rect": [c * cw, r * ch, cw, ch],
            })

    if preview_dir is not None and previews:
        cols_p = min(6, len(previews))
        rows_p = int(math.ceil(len(previews) / cols_p))
        gap = 8
        sheet = Image.new("RGBA", (cols_p * (size + gap) + gap,
                                   rows_p * (size + gap) + gap), (34, 30, 44, 255))
        for i, frame in enumerate(previews):
            px = gap + (i % cols_p) * (size + gap)
            py = gap + (i // cols_p) * (size + gap)
            sheet.alpha_composite(frame, (px, py))
        preview_dir.mkdir(parents=True, exist_ok=True)
        sheet.save(preview_dir / f"preview_{spec['id']}.png")

    return meta


def main() -> None:
    parser = argparse.ArgumentParser(description="切分品红底精灵大图")
    parser.add_argument("--manifest", default=str(DEFAULT_MANIFEST))
    parser.add_argument("--only", default=None, help="只处理指定 sheet id")
    parser.add_argument("--preview", default=str(ROOT / "art_src/generated/previews"))
    parser.add_argument("--no-preview", action="store_true")
    parser.add_argument("--sheet", default=None)
    parser.add_argument("--cols", type=int, default=4)
    parser.add_argument("--rows", type=int, default=3)
    parser.add_argument("--size", type=int, default=128)
    parser.add_argument("--out", default="assets/art/anim/tmp")
    parser.add_argument("--prefix", default="frame")
    args = parser.parse_args()

    cfg = dict(DEFAULTS)
    preview_dir = None if args.no_preview else Path(args.preview)

    if args.sheet:
        names = [[f"{args.prefix}_{c}" for c in range(args.cols)] for _ in range(args.rows)]
        spec = {"id": "adhoc", "source": args.sheet, "cols": args.cols,
                "rows": args.rows, "size": args.size, "out": args.out,
                "names": names}
        meta = process_sheet(spec, Path.cwd(), cfg, preview_dir)
        print(json.dumps(meta, ensure_ascii=False, indent=2))
        return

    manifest_path = Path(args.manifest)
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    cfg.update(manifest.get("defaults", {}))
    base = manifest_path.parent
    all_meta = {}
    for spec in manifest["sheets"]:
        if args.only and spec["id"] != args.only:
            continue
        meta = process_sheet(spec, base, cfg, preview_dir)
        all_meta[spec["id"]] = meta
        print(f"[slice] {spec['id']}: {len(meta)} frames -> {spec['out']}")
    (base / "sliced_meta.json").write_text(
        json.dumps(all_meta, ensure_ascii=False, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()

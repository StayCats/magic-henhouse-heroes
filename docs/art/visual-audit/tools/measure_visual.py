#!/usr/bin/env python3
"""
《魔法鸡舍骑士团》画面质感量化测量（验收用）
只用 Pillow + NumPy，不依赖项目代码，可直接对截图跑。

用法：
  python measure_visual.py shot.png [shot2.png ...]           # 打印单张指标
  python measure_visual.py --ab before.png after.png          # 前后对比（Δ 表）
  python measure_visual.py --ref design/                     # 与 design/ 参考图均值对比
  python measure_visual.py --json shot.png                    # 输出 JSON

区域参数：--region x0,y0,x1,y1（相对比例），默认裁掉顶栏/底栏：0,0.05,1,0.845
尺寸参数：--size 960x540（统一缩放后再算，避免分辨率影响边缘密度）
"""
import argparse, glob, json, os, sys
import numpy as np
from PIL import Image

DEFAULT_REGION = (0.0, 0.05, 1.0, 0.845)

def load(path, size=(960, 540), region=DEFAULT_REGION):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    x0, y0, x1, y1 = region
    im = im.crop((int(w * x0), int(h * y0), int(w * x1), int(h * y1)))
    im = im.resize(size, Image.LANCZOS)
    return np.asarray(im).astype(np.float32) / 255.0

def lum(a):
    return 0.2126 * a[..., 0] + 0.7152 * a[..., 1] + 0.0722 * a[..., 2]

def measure(a):
    L = lum(a)
    mx, mn = a.max(2), a.min(2)
    S = np.where(mx > 1e-4, (mx - mn) / np.maximum(mx, 1e-4), 0.0)
    gx = np.abs(np.diff(L, axis=1))[:-1, :]
    gy = np.abs(np.diff(L, axis=0))[:, :-1]
    grad = np.sqrt(gx ** 2 + gy ** 2)
    bs = 8
    h, w = L.shape
    hh, ww = h // bs * bs, w // bs * bs
    blocks = L[:hh, :ww].reshape(hh // bs, bs, ww // bs, bs).transpose(0, 2, 1, 3).reshape(-1, bs * bs)
    return {
        # 亮度层次
        "mean_L": float(L.mean()),
        "p05": float(np.percentile(L, 5)),
        "p50": float(np.percentile(L, 50)),
        "p95": float(np.percentile(L, 95)),
        "std_L": float(L.std()),
        "shadow_pct": float((L < 0.10).mean() * 100),
        "highlight_pct": float((L >= 0.55).mean() * 100),
        # 色彩冲击
        "sat_mean": float(S.mean()),
        "strong_sat_pct": float((S > 0.65).mean() * 100),
        # 材质/细节
        "local_std": float(blocks.std(1).mean()),
        "edge_pct": float((grad > 0.12).mean() * 100),
        # 纵深（上/中/下三段亮度）与前景暗部框
        "band_far": float(L[:h // 3].mean()),
        "band_mid": float(L[h // 3:2 * h // 3].mean()),
        "band_near": float(L[2 * h // 3:].mean()),
        # 暖冷分离（暗部与亮部的 R-B）
        "warm_dark": float((a[..., 0] - a[..., 2])[L < 0.15].mean() * 255) if (L < 0.15).any() else 0.0,
        "warm_bright": float((a[..., 0] - a[..., 2])[L > 0.75].mean() * 255) if (L > 0.75).any() else 0.0,
    }

TARGETS = {
    # 键: (目标下限, 目标上限)
    "mean_L": (0.46, 0.53),
    "p95": (0.76, 0.92),
    "std_L": (0.17, 0.24),
    "shadow_pct": (0.8, 4.0),
    "strong_sat_pct": (7.0, 14.0),
    "local_std": (0.090, 0.130),
    "band_far": (0.44, 0.56),
}

def fmt(v):
    return f"{v:.3f}" if isinstance(v, float) else str(v)

def print_table(rows):
    keys = list(rows[0][1].keys())
    name_w = max(len(n) for n, _ in rows) + 2
    print("".ljust(name_w) + "".join(k[:13].rjust(14) for k in keys))
    for name, m in rows:
        print(name.ljust(name_w) + "".join(fmt(m[k]).rjust(14) for k in keys))

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("images", nargs="*")
    ap.add_argument("--region", default="0,0.05,1,0.845")
    ap.add_argument("--size", default="960x540")
    ap.add_argument("--ab", nargs=2)
    ap.add_argument("--ref", metavar="DIR")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args()
    region = tuple(float(x) for x in args.region.split(","))
    size = tuple(int(x) for x in args.size.lower().split("x"))

    def run(p):
        return measure(load(p, size, region))

    if args.ab:
        a, b = run(args.ab[0]), run(args.ab[1])
        rows = [("before", a), ("after", b)]
        print_table(rows)
        print("\n变化：")
        for k in a:
            d = b[k] - a[k]
            flag = ""
            if k in TARGETS and TARGETS[k][0] <= b[k] <= TARGETS[k][1]:
                flag = "  ✓ 达标"
            print(f"  {k:<15}{d:+8.3f}{flag}")
        return

    if args.ref:
        files = sorted(glob.glob(os.path.join(args.ref, "*.jpeg")) + glob.glob(os.path.join(args.ref, "*.jpg")))
        ms = [measure(load(f, size, (0.0, 0.0, 1.0, 0.815))) for f in files]
        avg = {k: float(np.mean([m[k] for m in ms])) for k in ms[0]}
        rows = [("参考图均值(%d)" % len(ms), avg)]
        rows += [(os.path.basename(p)[:16], run(p)) for p in args.images]
        print_table(rows)
        print("\n目标区间检查：")
        for name, m in rows[1:]:
            print(" ", name)
            for k, (lo, hi) in TARGETS.items():
                ok = lo <= m[k] <= hi
                print(f"    {k:<15}{m[k]:7.3f}  目标[{lo}, {hi}]  {'OK' if ok else '未达标'}")
        return

    out = {}
    for p in args.images:
        out[os.path.basename(p)] = run(p)
    if args.json:
        print(json.dumps(out, ensure_ascii=False, indent=1))
    else:
        print_table([(k[:20], v) for k, v in out.items()])

if __name__ == "__main__":
    main()

#!/usr/bin/env bash
# Day 11 性能压测一键复现
#
# 用法：
#   tools/run_stress_bench.sh                  # 主对比：200 敌人 / 40 英雄 / 600 帧 × 3 轮
#   tools/run_stress_bench.sh quick            # 300 帧 × 3 轮快速版
#   BENCH_ATTR=1 tools/run_stress_bench.sh     # 追加归因跑（空载 / 只敌人 / 敌人+英雄）
#   BENCH_REPEAT=1 tools/run_stress_bench.sh   # 只跑一轮
#   GODOT_BIN=/path/to/godot tools/run_stress_bench.sh
#
# 结果写到 perf/day11/：bench_<label>_r<N>.json + _frames.csv，最后打印各轮中位数。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
LABEL="${BENCH_LABEL:-after}"
FRAMES="${BENCH_FRAMES:-600}"
WARMUP="${BENCH_WARMUP:-120}"
REPEAT="${BENCH_REPEAT:-3}"
CMD=("$GODOT_BIN" --headless --path "$ROOT" res://tools/StressBench.tscn --)

if [[ "${1:-}" == "quick" ]]; then
	FRAMES=300
	WARMUP=60
	# 快速版的产物单独命名，避免覆盖正式对照的 600 帧结果
	LABEL="${LABEL}_quick"
fi

run_bench() {
	local label="$1"
	shift
	echo ">>> $label" 1>&2
	"${CMD[@]}" --label="$label" --frames="$FRAMES" --warmup="$WARMUP" "$@" 2>&1 \
		| grep -E "^\[bench\]" 1>&2 || true
}

for i in $(seq 1 "$REPEAT"); do
	run_bench "${LABEL}_r${i}" --units=200 --heroes=40 --churn=30 --lay=3 --hammer=12
done

if [[ "${BENCH_ATTR:-0}" == "1" ]]; then
	run_bench "attr_empty_${LABEL}" --units=0 --heroes=0 --churn=0 --lay=0 --hammer=0
	run_bench "attr_enemies_${LABEL}" --units=200 --heroes=0 --churn=0 --lay=0 --hammer=0
	run_bench "attr_units_${LABEL}" --units=200 --heroes=40 --churn=0 --lay=0 --hammer=0
fi

echo ">>> 结果目录：$ROOT/perf/day11"

if command -v python3 >/dev/null 2>&1; then
	python3 - "$ROOT/perf/day11" "$LABEL" "$REPEAT" <<'PY'
import glob, json, os, statistics, sys

out_dir, label, repeat = sys.argv[1], sys.argv[2], int(sys.argv[3])
rows = []
for i in range(1, repeat + 1):
    path = os.path.join(out_dir, f"bench_{label}_r{i}.json")
    if not os.path.exists(path):
        continue
    d = json.load(open(path))
    f, j = d["frame_ms"], d["jank"]
    rows.append((f["avg"], f["p50"], f["p95"], f["p99"], f["max"],
                 d["cpu_fps"], d["frame_budget_pct"], j["over_16_7ms"]))

if not rows:
    sys.exit(0)


def med(idx):
    return statistics.median(r[idx] for r in rows)


print(">>> {0} 轮汇总（中位数）：avg {1:.2f}ms | p50 {2:.2f} | p95 {3:.2f} | p99 {4:.2f} | max {5:.2f} "
      "| {6:.1f} FPS | 预算 {7:.1f}% | 超 16.7ms {8:.0f} 帧".format(
          len(rows), med(0), med(1), med(2), med(3), med(4), med(5), med(6), med(7)))
PY
fi

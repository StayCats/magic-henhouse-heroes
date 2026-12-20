#!/usr/bin/env python3
"""构建《魔法鸡舍骑士团》矢量占位资产：输出 SVG 源文件 + PNG 运行时贴图。

用法：
    python3 tools/art/build.py            # 生成 SVG 并导出 PNG
    python3 tools/art/build.py --svg-only # 只生成 SVG

依赖：Node（@resvg/resvg-js），见 tools/art/README.md 与 ART_PACK.md。
"""

import argparse
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)

import gen_backdrop  # noqa: E402
import gen_creatures  # noqa: E402
import gen_items  # noqa: E402
import gen_tech  # noqa: E402
import gen_ui  # noqa: E402
import presets  # noqa: E402

SVG_ROOT = os.path.join(ROOT, "art_src")
PNG_ROOT = os.path.join(ROOT, "assets", "art")

TECH_NODES = [
    "root_hen", "harvest_drop", "element_drops", "alchemy_pot", "auto_magnet",
    "auto_craft", "nest_speed", "extra_nest", "fire_hen", "gold_hen", "rage_lay",
    "hammer_dmg_1", "hammer_splash", "hammer_dmg_2", "lucky_last_hit", "auto_hammer",
    "hero_training", "merge_3", "hourglass", "gold_plunder",
]

FEEDS = ["gold_corn", "armor_feed", "fire_feed", "double_yolk", "giant_egg", "rage_pill"]
DROPS = ["grain", "ember", "spark", "iron"]
HENS = ["normal", "fire", "gold"]
HEROES = ["knight", "archer", "mage"]
ENEMIES = ["skeleton", "goblin", "runner"]


def collect(preset: str = "daylight"):
    """返回 [(svg 相对路径, svg 内容, png 宽度)]。"""
    items = [
        ("courtyard/courtyard_bg_1920x1080", gen_backdrop.backdrop(preset), 1920),
    ]
    for skin in HENS:
        for frame in ("a", "b"):
            items.append((f"hens/hen_{skin}_{frame}", gen_creatures.hen(skin, frame), 256))
    for kind in ("white", "gold", "rainbow", "giant"):
        items.append((f"eggs/egg_{kind}", gen_items.egg(kind), 128))
    for level in (1, 2, 3):
        items.append((f"eggs/egg_crack_{level}", gen_items.crack(level), 128))
    for kind in HEROES:
        items.append((f"heroes/hero_{kind}", gen_creatures.hero(kind), 128))
    for kind in ENEMIES:
        items.append((f"enemies/enemy_{kind}", gen_creatures.enemy(kind), 128))
    items.append(("enemies/boss_bone_lord", gen_creatures.boss(), 256))
    for material_id in DROPS:
        items.append((f"drops/drop_{material_id}", gen_items.drop(material_id), 96))
    for recipe_id in FEEDS:
        items.append((f"feeds/feed_{recipe_id}", gen_items.feed(recipe_id), 96))
    for node_id in TECH_NODES:
        items.append((f"tech/tech_{node_id}", gen_tech.tech_icon(node_id), 96))
    for state in ("locked", "available", "maxed"):
        items.append((f"ui/frame_{state}", gen_tech.tech_frame(state), 128))
    items.append(("ui/ui_panel_dark", gen_ui.panel_dark(preset), 96))
    for state in ("normal", "hover", "pressed", "disabled"):
        items.append((f"ui/ui_button_{state}", gen_ui.button(state, preset), 96))
    for icon_name in ("feather", "clock", "nest", "hammer", "egg", "lock"):
        items.append((f"ui/ui_icon_{icon_name}", gen_ui.icon(icon_name), 64))
    for icon_name in ("sound_on", "sound_off"):
        items.append((f"ui/ui_icon_{icon_name}", gen_ui.icon(icon_name), 48))
    return items


def write_svgs(items):
    for rel, svg, _width in items:
        path = os.path.join(SVG_ROOT, rel + ".svg")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(svg)
    ignore = os.path.join(SVG_ROOT, ".gdignore")
    if not os.path.exists(ignore):
        with open(ignore, "w", encoding="utf-8") as handle:
            handle.write("")


def write_json(rel_path, payload):
    path = os.path.join(ROOT, rel_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(payload, handle, ensure_ascii=False, indent=2)
        handle.write("\n")


def theme_tokens(preset: str = "daylight"):
    pal = presets.get(preset)
    ui = pal["ui"]
    return {
        "version": 2,
        "activePreset": preset,
        "palette": {
            "ink": "#33200F",
            "inkSoft": "#4A2E1A",
            "cream": "#F6EEDC",
            "creamShade": "#DCCCAE",
            "gold": "#F6C45B",
            "goldLight": "#FFE49C",
            "goldDeep": "#C88A2C",
            "ember": "#EF5E3C",
            "spark": "#8AC6F6",
            "iron": "#BDC9DC",
            "skyDaylight": "#5FBEE8",
            "grassDaylight": "#7FBF63",
            "dirtDaylight": "#C9A470",
            "woodDaylight": "#B07A45",
            "panel": ui["panelBg"],
            "panelBorder": ui["panelBorder"],
            "button": ui["button"],
            "buttonHover": ui["buttonHover"],
            "text": ui["text"],
            "muted": "#A08C74",
        },
        "stroke": {"outlineColor": "#33200F", "width128": 4, "width96": 3.5, "width64": 3},
        "radii": {"panel": 24, "button": 15, "node": 26, "chip": 12},
        "spacing": {"panelSlice": 26, "buttonSlice": 20, "nodeSlice": 32},
        "typography": {
            "family": "Noto Sans SC",
            "sizes": {"display": 42, "title": 26, "body": 20, "caption": 15},
            "outline": 4,
        },
        "lighting": {
            "budget": "1 平行光 + 3 点光，共 4 盏；仅角色写法线",
            "keyDirection": [-0.45, -0.75],
            "keyColor": "#FFF2CF",
            "fillColor": "#CFE6FF",
            "rimColor": "#FFD98A",
            "ambient": "#B9D6C4",
            "applyNormalsTo": ["hens", "heroes", "enemies", "boss"],
        },
        "presets": {
            name: {
                "sky": data["sky"][0][1],
                "grass": data["grass_top"],
                "vignetteAlpha": data["vignette_alpha"],
                "ui": data["ui"],
            }
            for name, data in presets.PRESETS.items()
        },
        "import": {
            "filter": "linear",
            "mipmaps": False,
            "compressMode": "lossless",
            "fixAlphaBorder": True,
            "premultAlpha": False,
        },
    }


def sfx_manifest():
    common = {"bus": "Master", "loop": False, "format": "wav_16bit_44k"}
    entries = [
        ("crack_1", "砸蛋第 1 段（裂纹）", "短促木质「咔」+ 低频撞击", 180, ["wood_tick", "stone_hit"]),
        ("crack_2", "砸蛋第 2 段（裂纹加深）", "同源升调，混入碎壳", 200, ["wood_tick", "shell_crack"]),
        ("crack_3", "砸蛋第 3 段（破壳）", "明亮的碎壳爆点 + 金色余韵", 320, ["shell_break", "sparkle"]),
        ("hatch", "破壳出生 / 英雄登场", "上行琶音 + 羽毛扑扇", 420, ["chick_chirp", "harp_up"]),
        ("coin", "掉落物入袋", "短促金币叮声，随机微调音高", 160, ["coin_ting"]),
        ("craft", "合成魔法饲料", "锅具气泡 + 上行三音", 380, ["bubble", "marimba"]),
        ("tech", "科技节点点亮", "水晶共鸣长音 + 高频闪光", 520, ["crystal", "shimmer"]),
        ("error", "操作失败 / 耐久告警", "下行钝音，不刺耳", 220, ["low_thud"]),
        ("feed", "投喂母鸡", "满足的咯咯声 + 咀嚼", 260, ["cluck_soft", "chew"]),
        ("lay", "母鸡下蛋", "短促「咕」+ 蛋壳轻碰", 220, ["cluck_low", "egg_tap"]),
        ("click", "按钮点击", "干脆的 UI 点击", 90, ["ui_tick"]),
        ("hit", "近战命中", "钝击 + 轻微碎裂", 110, ["punch", "debris"]),
        ("merge", "3 合 1 升星 / 狂暴触发", "上行和声 + 火焰呼啸", 480, ["chord_up", "fire_whoosh"]),
    ]
    return {
        "version": 1,
        "note": "当前全部由 AudioManager.gd 实时合成。替换为音频文件时保持同名 key，"
                "建议放到 assets/audio/sfx/<id>.wav 并在 AudioManager._build_cache 改为 preload。",
        "common": common,
        "sfx": [
            {
                "id": sid,
                "trigger": trigger,
                "style": style,
                "duration_ms": duration,
                "layers": layers,
                "target_path": f"res://assets/audio/sfx/{sid}.wav",
                "volume_db": -6,
                "pitch_jitter": 0.06 if sid in ("hatch", "coin", "hit") else 0.0,
            }
            for sid, trigger, style, duration, layers in entries
        ],
        "music": {
            "battle_loop": {"length_s": 60, "bpm": 104, "style": "轻快民谣 + 拨弦 + 木琴，暗色但不压抑"},
            "tech_loop": {"length_s": 45, "bpm": 84, "style": "温暖合成器铺底 + 竖琴，成长感"},
        },
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--svg-only", action="store_true")
    parser.add_argument("--preset", default="daylight", choices=["daylight", "dusk", "night"],
                        help="光照参数预设；输出文件名保持不变")
    args = parser.parse_args()

    items = collect(args.preset)
    write_svgs(items)
    print(f"SVG: {len(items)} 个 -> art_src/ (preset={args.preset})")

    write_json("assets/ui/theme_tokens.json", theme_tokens(args.preset))
    write_json("assets/audio/sfx_manifest.json", sfx_manifest())

    if args.svg_only:
        return

    manifest = [
        {
            "src": os.path.join(SVG_ROOT, rel + ".svg"),
            "dest": os.path.join(PNG_ROOT, rel + ".png"),
            "width": width,
        }
        for rel, _svg, width in items
    ]
    manifest_path = os.path.join(HERE, ".png_manifest.json")
    with open(manifest_path, "w", encoding="utf-8") as handle:
        json.dump(manifest, handle, ensure_ascii=False, indent=1)

    script = os.path.join(HERE, "rasterize.js")
    env = os.environ.copy()
    extra_modules = os.environ.get("ART_NODE_PATH", "")
    if extra_modules:
        env["NODE_PATH"] = extra_modules
    subprocess.run(["node", script, manifest_path], check=True, env=env)
    os.remove(manifest_path)


if __name__ == "__main__":
    main()

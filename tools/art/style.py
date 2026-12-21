"""《魔法鸡舍骑士团》矢量占位资产：共享风格与 SVG 基础图元。

设计规范（与 docs/art/v2_ART_PACK.md 第五节对应）：
- Q 版圆润造型：所有轮廓使用圆角连接 / 圆头线帽，避免尖角。
- 深棕描边：INK = #33200F；128/256 画布 4px，96 画布 3.5px，64 画布 3px。
- 发光底衬：暖金色径向渐变椭圆，不依赖 SVG filter，保证 Godot / resvg / 浏览器一致。
- 暗色庭院 + 暖色蛋与金羽：底色走冷紫灰，高光走金 / 奶油。
"""

INK = "#33200F"
INK_SOFT = "#4A2E1A"
INK_MUTED = "#3A3440"

CREAM = "#F6EEDC"
CREAM_SHADE = "#DCCCAE"
GOLD = "#F6C45B"
GOLD_LIGHT = "#FFE49C"
GOLD_DEEP = "#C88A2C"
AMBER = "#E8A445"
AMBER_DEEP = "#A9671D"

EMBER = "#EF5E3C"
EMBER_DEEP = "#B93A25"
SPARK = "#8AC6F6"
SPARK_DEEP = "#4B86B8"
IRON = "#BDC9DC"
IRON_DEEP = "#7C8BA3"

GREEN = "#83C46C"
GREEN_DEEP = "#4E8C3F"
PURPLE = "#A97BE0"
PURPLE_DEEP = "#6B47A6"
PINK = "#F08CB4"
RED = "#D9483B"

WOOD = "#7A5130"
WOOD_DARK = "#4E311D"

# 科技树四分支色（与 TechNodeButton.BRANCH_COLORS 对齐）
BRANCH_TINT = {
    "root": "#F2D79A",
    "a_hammer": "#F58C59",
    "b_henhouse": "#FACC5B",
    "c_alchemy": "#74CBF2",
    "d_legion": "#99D98C",
}


def sw(canvas: int) -> float:
    """按画布尺寸返回描边宽度：保持“深棕 4px”的视觉重量。"""
    if canvas >= 128:
        return 4.0
    if canvas >= 96:
        return 3.5
    return 3.0


def _fmt(value: float) -> str:
    text = f"{value:.2f}".rstrip("0").rstrip(".")
    return text if text else "0"


def el(tag: str, **attrs) -> str:
    parts = []
    for key, value in attrs.items():
        if value is None:
            continue
        name = key.replace("_", "-")
        parts.append(f'{name}="{value}"')
    return f"<{tag} {' '.join(parts)}/>"


def path(d: str, fill: str = "none", stroke: str = None, width: float = 4.0,
         opacity: float = 1.0, extra: str = "") -> str:
    attrs = {"d": d, "fill": fill}
    if stroke:
        attrs["stroke"] = stroke
        attrs["stroke-width"] = _fmt(width)
        attrs["stroke-linejoin"] = "round"
        attrs["stroke-linecap"] = "round"
    if opacity != 1.0:
        attrs["opacity"] = _fmt(opacity)
    return f"<path {_attrs(attrs)} {extra}/>"


def _attrs(attrs: dict) -> str:
    return " ".join(f'{k.replace("_", "-")}="{v}"' for k, v in attrs.items())


def circle(cx: float, cy: float, r: float, fill: str, stroke: str = None,
           width: float = 4.0, opacity: float = 1.0) -> str:
    attrs = {"cx": _fmt(cx), "cy": _fmt(cy), "r": _fmt(r), "fill": fill}
    if stroke:
        attrs.update({"stroke": stroke, "stroke-width": _fmt(width)})
    if opacity != 1.0:
        attrs["opacity"] = _fmt(opacity)
    return f"<circle {_attrs(attrs)}/>"


def ellipse(cx: float, cy: float, rx: float, ry: float, fill: str,
            stroke: str = None, width: float = 4.0, rotate: float = 0.0,
            opacity: float = 1.0) -> str:
    attrs = {"cx": _fmt(cx), "cy": _fmt(cy), "rx": _fmt(rx), "ry": _fmt(ry), "fill": fill}
    if stroke:
        attrs.update({"stroke": stroke, "stroke-width": _fmt(width)})
    if rotate:
        attrs["transform"] = f"rotate({_fmt(rotate)} {_fmt(cx)} {_fmt(cy)})"
    if opacity != 1.0:
        attrs["opacity"] = _fmt(opacity)
    return f"<ellipse {_attrs(attrs)}/>"


def rect(x: float, y: float, w: float, h: float, rx: float, fill: str,
         stroke: str = None, width: float = 4.0, opacity: float = 1.0) -> str:
    attrs = {"x": _fmt(x), "y": _fmt(y), "width": _fmt(w), "height": _fmt(h),
             "rx": _fmt(rx), "fill": fill}
    if stroke:
        attrs.update({"stroke": stroke, "stroke-width": _fmt(width)})
    if opacity != 1.0:
        attrs["opacity"] = _fmt(opacity)
    return f"<rect {_attrs(attrs)}/>"


def poly(points, fill: str, stroke: str = None, width: float = 4.0,
         opacity: float = 1.0) -> str:
    pts = " ".join(f"{_fmt(x)},{_fmt(y)}" for x, y in points)
    attrs = {"points": pts, "fill": fill}
    if stroke:
        attrs.update({"stroke": stroke, "stroke-width": _fmt(width),
                      "stroke-linejoin": "round"})
    if opacity != 1.0:
        attrs["opacity"] = _fmt(opacity)
    return f"<polygon {_attrs(attrs)}/>"


def line(x1: float, y1: float, x2: float, y2: float, stroke: str, width: float,
         cap: str = "round", opacity: float = 1.0) -> str:
    attrs = {"x1": _fmt(x1), "y1": _fmt(y1), "x2": _fmt(x2), "y2": _fmt(y2),
             "stroke": stroke, "stroke-width": _fmt(width), "stroke-linecap": cap}
    if opacity != 1.0:
        attrs["opacity"] = _fmt(opacity)
    return f"<line {_attrs(attrs)}/>"


def glow_def(gid: str, color: str, inner: float = 0.55) -> str:
    return (
        f'<radialGradient id="{gid}" cx="50%" cy="50%" r="50%">'
        f'<stop offset="0%" stop-color="{color}" stop-opacity="{_fmt(inner)}"/>'
        f'<stop offset="55%" stop-color="{color}" stop-opacity="{_fmt(inner * 0.45)}"/>'
        f'<stop offset="100%" stop-color="{color}" stop-opacity="0"/>'
        "</radialGradient>"
    )


def radial_def(gid: str, stops) -> str:
    body = "".join(
        f'<stop offset="{offset}" stop-color="{color}" stop-opacity="{_fmt(op)}"/>'
        for offset, color, op in stops
    )
    return f'<radialGradient id="{gid}" cx="50%" cy="50%" r="50%">{body}</radialGradient>'


def linear_def(gid: str, stops, x1=0, y1=0, x2=0, y2=1) -> str:
    body = "".join(
        f'<stop offset="{offset}" stop-color="{color}" stop-opacity="{_fmt(op)}"/>'
        for offset, color, op in stops
    )
    return (f'<linearGradient id="{gid}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{body}'
            "</linearGradient>")


def glow_ellipse(cx: float, cy: float, rx: float, ry: float, gid: str,
                 opacity: float = 1.0) -> str:
    return ellipse(cx, cy, rx, ry, f"url(#{gid})", opacity=opacity)


def ground_shadow(cx: float, cy: float, rx: float, ry: float, alpha: float = 0.22) -> str:
    return ellipse(cx, cy, rx, ry, "#000000", opacity=alpha)


def sparkle(cx: float, cy: float, r: float, fill: str = GOLD_LIGHT,
            opacity: float = 0.95) -> str:
    d = (f"M{_fmt(cx)},{_fmt(cy - r)} "
         f"C{_fmt(cx + r * 0.18)},{_fmt(cy - r * 0.18)} {_fmt(cx + r * 0.18)},{_fmt(cy - r * 0.18)} {_fmt(cx + r)},{_fmt(cy)} "
         f"C{_fmt(cx + r * 0.18)},{_fmt(cy + r * 0.18)} {_fmt(cx + r * 0.18)},{_fmt(cy + r * 0.18)} {_fmt(cx)},{_fmt(cy + r)} "
         f"C{_fmt(cx - r * 0.18)},{_fmt(cy + r * 0.18)} {_fmt(cx - r * 0.18)},{_fmt(cy + r * 0.18)} {_fmt(cx - r)},{_fmt(cy)} "
         f"C{_fmt(cx - r * 0.18)},{_fmt(cy - r * 0.18)} {_fmt(cx - r * 0.18)},{_fmt(cy - r * 0.18)} {_fmt(cx)},{_fmt(cy - r)} Z")
    return path(d, fill, opacity=opacity)


def rim_light(d: str, opacity: float = 0.5) -> str:
    return path(d, "none", "#FFFFFF", 3.0, opacity=opacity)


class Doc:
    """轻量 SVG 文档：defs + 图层顺序即绘制顺序。"""

    def __init__(self, width: int, height: int):
        self.width = width
        self.height = height
        self.defs = []
        self.layers = []

    def defs_add(self, markup: str) -> None:
        self.defs.append(markup)

    def add(self, *markup: str) -> None:
        self.layers.extend(m for m in markup if m)

    def render(self) -> str:
        head = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.width}" '
                f'height="{self.height}" viewBox="0 0 {self.width} {self.height}" '
                'shape-rendering="geometricPrecision">')
        defs = f"<defs>{''.join(self.defs)}</defs>" if self.defs else ""
        body = "".join(self.layers)
        return f"{head}{defs}<g stroke-linejoin=\"round\" stroke-linecap=\"round\">{body}</g></svg>"

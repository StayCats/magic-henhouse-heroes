#!/usr/bin/env node
// 用 resvg 把 SVG 批量栅格化为 PNG（透明背景，尺寸严格等于画布）。
// 依赖：npm i @resvg/resvg-js（工具链在仓库外安装，见 docs/art/v2_ART_PACK.md）。

const fs = require('fs');
const path = require('path');
const { Resvg } = require('@resvg/resvg-js');

const manifestPath = process.argv[2];
if (!manifestPath) {
  console.error('usage: node rasterize.js <manifest.json>');
  process.exit(1);
}

const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
let done = 0;
for (const item of manifest) {
  const svg = fs.readFileSync(item.src, 'utf8');
  const resvg = new Resvg(svg, {
    fitTo: { mode: 'width', value: item.width },
    background: 'rgba(0,0,0,0)',
    imageRendering: 0,
  });
  const png = resvg.render().asPng();
  fs.mkdirSync(path.dirname(item.dest), { recursive: true });
  fs.writeFileSync(item.dest, png);
  done += 1;
}
console.log(`PNG: ${done} 个 -> assets/art/`);

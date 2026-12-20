# 《魔法鸡舍骑士团》美术提示词工单

版本 v1.0 · 面向外部文生图 / 图生图 AI · **自包含**：不需要访问工程、不需要参考图即可生成。

> 风格锚：`Gemini_Generated_Image_c33b1e7f0f45a4d0.jpeg`（细腻故事书插画、高调白天、暖金奶油色）。工单已把风格拆成文字参数；参考图只用于人工比对。为适配 128~256px 游戏尺寸，描边比参考图更粗、纹理更少。

## 0. 使用方式

1. 每个资产的正向提示词 = **全局正向前缀**（第 1 节）+ 该资产的 `正向提示词`（已内置角色与姿态描述，单独使用也可）。
2. 每个资产的负面词 = **统一负面词**（第 2 节）+ 该资产追加的负面词（已合并进每个资产的 `负面提示词`，可直接复制）。
3. 同一角色的一条动作线一次生成，避免比例/配色漂移；不同角色分开生成。
4. 先出 P0，验收通过再出 P1/P2；P1 主视觉不要复用 P0 的角色 sheet 拼接。
5. 法线贴图不交给生图 AI：成品 PNG 之后用 Laigter 生成 `<name>_normal.png`。

## 1. 全局风格前缀（直接复制）

```text
Chibi 2D storybook game art with a large head and a compact rounded body; hand-drawn vector-like edges; every outer silhouette and inner shape carries a thick dark-brown outline #33200F, about 1.5-1.7% of the character height (8px at a 512px cell), rounded joins and caps; flat cel shading with 2-3 tones per material plus a soft warm rim light from the upper right; high-key daylight, bright and friendly, short soft contact shadow only; warm golden palette: cream #F6EEDC, shade #DCCCAE, gold #F6C45B, light gold #FFE49C, deep gold #C88A2C, ember #EF5E3C, sky #8AC6F6, iron #BDC9DC, leaf green #83C46C, violet #A97BE0; simple readable shapes, no texture noise, no painterly blur; one isolated character per cell on a fully transparent background; no text, no letters, no logo, no watermark, no UI.
```

### 1.1 色板（沿用 ART_PACK / theme_tokens v2）

| 名称 | 色值 | 用途 |
| --- | --- | --- |
| ink | `#33200F` | 描边、瞳孔、最深暗部 |
| cream | `#F6EEDC` | 母鸡/小鸡主体、盾面高光 |
| creamShade | `#DCCCAE` | 主体暗面、羽毛分组 |
| gold | `#F6C45B` | 金属件、蛋体、金币 |
| goldLight | `#FFE49C` | 高光、皇冠亮面 |
| goldDeep | `#C88A2C` | 金属暗面、描边内衬 |
| ember | `#EF5E3C` | 火焰、魔法、受击强调 |
| emberDeep | `#B93A25` | 火焰暗部 |
| spark | `#8AC6F6` | 冰霜/雷光魔法（法师备用） |
| iron | `#BDC9DC` | 骑士板甲、铁器 |
| ironDeep | `#7C8BA3` | 板甲暗面 |
| green | `#83C46C` | 草地、弓手披风、哥布林 |
| greenDeep | `#4E8C3F` | 草暗部、披风暗面 |
| violet | `#A97BE0` | 法师帽、披风、骷髅眼光 |
| violetDeep | `#6B47A6` | 紫披风暗面 |
| apricot | `#F3C089` | 法师法袍 |
| bone | `#EFE8D6` | 骷髅、骨棒 |
| boneShade | `#C9BFA6` | 骨骼暗面 |
| goblin | `#8FD060` | 哥布林皮肤 |
| goblinDeep | `#5A9436` | 哥布林暗面 |
| runner | `#CFD66C` | 疾行鬼皮肤 |
| runnerDeep | `#96A044` | 疾行鬼暗面 |
| red | `#D9483B` | 鸡冠、围巾、危险提示 |

### 1.2 硬性画法规格

| 项目 | 规格 |
| --- | --- |
| 描边 | 深棕 `#33200F`，512 单元 8px（1.5~1.7% 身高），圆角连接 |
| 上色 | 2~3 色阶平面赛璐璐 + 右上暖色轮廓光，无纹理噪点 |
| 光照 | 高调白天，短而软的接地投影（黑 22~28%） |
| 背景 | 透明 RGBA；无 alpha 时用 `#FF00FF` 平涂并标注 `_chroma` |
| 构图 | 3/4 侧视；母鸡/英雄朝右，敌人朝左；脚底基线 y=436/512 |
| 禁止 | 文字、水印、UI、边框、多角色、出血裁切、血腥 |

## 2. 统一负面词

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta
```

## 3. 角色文字设定（保证自包含）

| 角色 | 设定 | 关键色 |
| --- | --- | --- |
| 土鸡 | A chubby cream-white cartoon hen chick with a round body, three pointed tail feathers, a small leaf-shaped wing, a bright red scalloped comb and wattle, a golden triangular beak, a round black bead eye with a white catchlight, and warm amber legs with three toes | body #F6EEDC、shade #DCCCAE、comb #D9483B、beak #F6C45B、legs #E8A445 |
| 火鸡 | A chubby flame-orange cartoon hen chick with ember-tipped feathers, a flame-shaped crest and tail, a deep red comb, a golden beak, a round black bead eye, and amber legs | body #F2914C、shade #CE6A2E、comb #C9301F、flame tips #EF5E3C、legs #E8A445 |
| 金冠鸡 | A chubby golden cartoon hen chick with metallic warm-gold feathers, a small three-point gold crown, an amber comb, a cream beak, a round black bead eye, and amber legs | body #F7CF63、shade #D9A63B、comb #C97A1E、crown #FFE49C、legs #E8A445 |
| 骑士 | A chibi cream chick knight with a brushed-steel helmet and a blue plume, a navy-blue tabard with gold trim, a round blue shield with a gold boss, a short sword with a gold crossguard, a cream face, a black bead eye, and amber feet | steel #BDC9DC、steel shade #7C8BA3、tabard #3F63AE、shield #5D82BC、gold #F6C45B、face #F6EEDC |
| 弓手 | A chibi cream chick archer with a leaf-green hood and cloak, a leather quiver holding three red-fletched arrows, a wooden recurve bow with a cream string, a cream face, a black bead eye, and amber feet | green #83C46C、green shade #4E8C3F、wood #7A5130、fletching #EF5E3C、face #F6EEDC |
| 法师 | A chibi cream chick mage with a violet pointed hat with a gold band and a small star, an apricot robe with a brown belt, a wooden staff topped with an ember-orange flame orb, a cream face, a black bead eye, and amber feet | violet #A97BE0、violet shade #6B47A6、robe #F3C089、flame #EF5E3C、gold #F6C45B |
| 骷髅兵 | A small cartoon skeleton chick with a bone-white skull, hollow black eye sockets with purple pinpoints, an exposed ribcage, a bone club with a wooden grip, and bony legs | bone #EFE8D6、bone shade #C9BFA6、wood #7A5130、eye glow #A97BE0 |
| 哥布林 | A chubby bright-green goblin chick with long pointed ears, cream sclera with orange pupils, a small fang, a leather pouch, and a sling holding a grey stone | skin #8FD060、skin shade #5A9436、leather #7A5130、stone #BDC9DC、pupil #F0A93C |
| 疾行鬼 | A slim yellow-green goblin chick runner leaning forward, with a red scarf streaming behind, wide eyes, long thin legs, and small dust puffs | body #CFD66C、shade #96A044、scarf #EF5E3C、beak #F6C45B |
| 哥布林王 | A giant goblin king chick, about 2.2x the size of a normal goblin, deep leaf-green skin, a heavy round body, long pointed ears with gold hoop earrings, a three-point gold crown with a red gem, a leather chest strap, bone shoulder pauldrons, a bone necklace, a tattered violet cape, orange-red eyes, small tusks, and a giant bone club with a wooden handle and iron studs | skin #6FAE4E、skin shade #4E8C3F、crown #F6C45B、cape #6B47A6、leather #8A5A32、bone #EFE8D6、club wood #7A5130、iron #BDC9DC |
| 骨冠鸡王 | A giant skeleton rooster king with a bone-white skull head, hollow eye sockets with violet pinpoints, a five-point gold crown, bone shoulder pauldrons, a violet cape, and a huge bone hammer | bone #EFE8D6、bone shade #C9BFA6、crown #F6C45B、cape #6B47A6、iron #BDC9DC、wood #7A5130 |

## 4. P0 · 现有玩法缺口（先做）

补齐母鸡状态、英雄/敌人战斗帧、Boss 动作线。全部为透明背景 sprite，可直接替换现有占位绘制。

共 31 个资产。

### `hen_normal_lay_2f` · P0 · 土鸡·母鸡下蛋动作（2 帧循环）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 下蹲蓄力 → 放松回弹（不画蛋、不画鸡窝）
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby cream-white cartoon hen chick with a round body, three pointed tail feathers, a small leaf-shaped wing, a bright red scalloped comb and wattle, a golden triangular beak, a round black bead eye with a white catchlight, and warm amber legs with three toes, facing right, three-quarter side view.
frame 1: crouched low with tail lifted, wings half open, head forward and focused
frame 2: body relaxing with a small upward bounce, eyes squeezed shut, wings settling, tail lowering
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, egg, nest, straw, ground plane
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F6EEDC、shade #DCCCAE、comb #D9483B、beak #F6C45B、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 一致性：与同角色 idle 帧同一比例、同一配色，不得改变冠/尾/翅膀结构
  - 姿态：动作可读性：不看上一帧也能判断动作语义
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hen_normal_peck_2f` · P0 · 土鸡·母鸡啄食动作（2 帧循环）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 前倾低头 → 啄地
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby cream-white cartoon hen chick with a round body, three pointed tail feathers, a small leaf-shaped wing, a bright red scalloped comb and wattle, a golden triangular beak, a round black bead eye with a white catchlight, and warm amber legs with three toes, facing right, three-quarter side view.
frame 1: leans forward with head lowered, beak close to the ground, tail raised, wings tucked
frame 2: beak tapping the ground, body compressed, eye focused downward, one foot slightly lifted
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, ground, grass, feed, seeds, shadow under the beak
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F6EEDC、shade #DCCCAE、comb #D9483B、beak #F6C45B、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 一致性：与同角色 idle 帧同一比例、同一配色，不得改变冠/尾/翅膀结构
  - 姿态：动作可读性：不看上一帧也能判断动作语义
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hen_normal_hurt_1f` · P0 · 土鸡·母鸡受击反馈（1 帧，配合闪白/击退）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰受击、闭眼炸毛
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby cream-white cartoon hen chick with a round body, three pointed tail feathers, a small leaf-shaped wing, a bright red scalloped comb and wattle, a golden triangular beak, a round black bead eye with a white catchlight, and warm amber legs with three toes, facing right, three-quarter side view.
recoils backward, head tilted up, eyes squeezed shut, wings flared, feathers ruffled, one foot lifted
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, wound, red flash, impact lines, dust
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F6EEDC、shade #DCCCAE、comb #D9483B、beak #F6C45B、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 一致性：与同角色 idle 帧同一比例、同一配色，不得改变冠/尾/翅膀结构
  - 姿态：动作可读性：不看上一帧也能判断动作语义
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hen_fire_lay_2f` · P0 · 火鸡·母鸡下蛋动作（2 帧循环）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 下蹲蓄力 → 放松回弹（不画蛋、不画鸡窝）
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby flame-orange cartoon hen chick with ember-tipped feathers, a flame-shaped crest and tail, a deep red comb, a golden beak, a round black bead eye, and amber legs, facing right, three-quarter side view.
frame 1: crouched low with tail lifted, wings half open, head forward and focused
frame 2: body relaxing with a small upward bounce, eyes squeezed shut, wings settling, tail lowering
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, egg, nest, straw, ground plane
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F2914C、shade #CE6A2E、comb #C9301F、flame tips #EF5E3C、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 一致性：与同角色 idle 帧同一比例、同一配色，不得改变冠/尾/翅膀结构
  - 姿态：动作可读性：不看上一帧也能判断动作语义
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hen_fire_peck_2f` · P0 · 火鸡·母鸡啄食动作（2 帧循环）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 前倾低头 → 啄地
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby flame-orange cartoon hen chick with ember-tipped feathers, a flame-shaped crest and tail, a deep red comb, a golden beak, a round black bead eye, and amber legs, facing right, three-quarter side view.
frame 1: leans forward with head lowered, beak close to the ground, tail raised, wings tucked
frame 2: beak tapping the ground, body compressed, eye focused downward, one foot slightly lifted
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, ground, grass, feed, seeds, shadow under the beak
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F2914C、shade #CE6A2E、comb #C9301F、flame tips #EF5E3C、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 一致性：与同角色 idle 帧同一比例、同一配色，不得改变冠/尾/翅膀结构
  - 姿态：动作可读性：不看上一帧也能判断动作语义
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hen_fire_hurt_1f` · P0 · 火鸡·母鸡受击反馈（1 帧，配合闪白/击退）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰受击、闭眼炸毛
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby flame-orange cartoon hen chick with ember-tipped feathers, a flame-shaped crest and tail, a deep red comb, a golden beak, a round black bead eye, and amber legs, facing right, three-quarter side view.
recoils backward, head tilted up, eyes squeezed shut, wings flared, feathers ruffled, one foot lifted
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, wound, red flash, impact lines, dust
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F2914C、shade #CE6A2E、comb #C9301F、flame tips #EF5E3C、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 一致性：与同角色 idle 帧同一比例、同一配色，不得改变冠/尾/翅膀结构
  - 姿态：动作可读性：不看上一帧也能判断动作语义
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hen_gold_lay_2f` · P0 · 金冠鸡·母鸡下蛋动作（2 帧循环）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 下蹲蓄力 → 放松回弹（不画蛋、不画鸡窝）
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby golden cartoon hen chick with metallic warm-gold feathers, a small three-point gold crown, an amber comb, a cream beak, a round black bead eye, and amber legs, facing right, three-quarter side view.
frame 1: crouched low with tail lifted, wings half open, head forward and focused
frame 2: body relaxing with a small upward bounce, eyes squeezed shut, wings settling, tail lowering
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, egg, nest, straw, ground plane
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F7CF63、shade #D9A63B、comb #C97A1E、crown #FFE49C、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 一致性：与同角色 idle 帧同一比例、同一配色，不得改变冠/尾/翅膀结构
  - 姿态：动作可读性：不看上一帧也能判断动作语义
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hen_gold_peck_2f` · P0 · 金冠鸡·母鸡啄食动作（2 帧循环）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 前倾低头 → 啄地
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby golden cartoon hen chick with metallic warm-gold feathers, a small three-point gold crown, an amber comb, a cream beak, a round black bead eye, and amber legs, facing right, three-quarter side view.
frame 1: leans forward with head lowered, beak close to the ground, tail raised, wings tucked
frame 2: beak tapping the ground, body compressed, eye focused downward, one foot slightly lifted
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, ground, grass, feed, seeds, shadow under the beak
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F7CF63、shade #D9A63B、comb #C97A1E、crown #FFE49C、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 一致性：与同角色 idle 帧同一比例、同一配色，不得改变冠/尾/翅膀结构
  - 姿态：动作可读性：不看上一帧也能判断动作语义
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hen_gold_hurt_1f` · P0 · 金冠鸡·母鸡受击反馈（1 帧，配合闪白/击退）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰受击、闭眼炸毛
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby golden cartoon hen chick with metallic warm-gold feathers, a small three-point gold crown, an amber comb, a cream beak, a round black bead eye, and amber legs, facing right, three-quarter side view.
recoils backward, head tilted up, eyes squeezed shut, wings flared, feathers ruffled, one foot lifted
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, wound, red flash, impact lines, dust
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F7CF63、shade #D9A63B、comb #C97A1E、crown #FFE49C、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 一致性：与同角色 idle 帧同一比例、同一配色，不得改变冠/尾/翅膀结构
  - 姿态：动作可读性：不看上一帧也能判断动作语义
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_knight_attack_2f` · P0 · 骑士·英雄普通攻击（2 帧，前后摇各 1 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 起手蓄力 → 前冲挥击
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick knight with a brushed-steel helmet and a blue plume, a navy-blue tabard with gold trim, a round blue shield with a gold boss, a short sword with a gold crossguard, a cream face, a black bead eye, and amber feet, facing right, three-quarter side view.
frame 1: winds up with the short sword raised overhead, shield braced forward, weight on the back foot
frame 2: lunges forward with a downward sword slash, shield leading, blue plume trailing
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, projectile, impact effects, dust, second character
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：steel #BDC9DC、steel shade #7C8BA3、tabard #3F63AE、shield #5D82BC、gold #F6C45B、face #F6EEDC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：武器/法杖结构完整、不穿模、不出格；握持手与道具接触自然
  - 一致性：三帧同一身高与配色；披风/围巾飘动方向一致
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_knight_hit_1f` · P0 · 骑士·英雄受击（1 帧）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰硬直、武器下垂
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick knight with a brushed-steel helmet and a blue plume, a navy-blue tabard with gold trim, a round blue shield with a gold boss, a short sword with a gold crossguard, a cream face, a black bead eye, and amber feet, facing right, three-quarter side view.
staggers backward, arms raised defensively, eyes shut, weapon lowered
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, wound, impact lines, screen shake lines
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：steel #BDC9DC、steel shade #7C8BA3、tabard #3F63AE、shield #5D82BC、gold #F6C45B、face #F6EEDC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：武器/法杖结构完整、不穿模、不出格；握持手与道具接触自然
  - 一致性：三帧同一身高与配色；披风/围巾飘动方向一致
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_knight_death_2f` · P0 · 骑士·英雄阵亡（2 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 踉跄跪地 → 侧倒躺平
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick knight with a brushed-steel helmet and a blue plume, a navy-blue tabard with gold trim, a round blue shield with a gold boss, a short sword with a gold crossguard, a cream face, a black bead eye, and amber feet, facing right, three-quarter side view.
frame 1: drops to one knee, weapon point resting on the ground, head bowed, eyes closed
frame 2: collapses sideways onto the ground, limbs relaxed, eyes closed, no gore
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, gore, dismemberment, soul, grayscale
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：steel #BDC9DC、steel shade #7C8BA3、tabard #3F63AE、shield #5D82BC、gold #F6C45B、face #F6EEDC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：武器/法杖结构完整、不穿模、不出格；握持手与道具接触自然
  - 一致性：三帧同一身高与配色；披风/围巾飘动方向一致
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_archer_attack_2f` · P0 · 弓手·英雄普通攻击（2 帧，前后摇各 1 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 起手蓄力 → 前冲挥击
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick archer with a leaf-green hood and cloak, a leather quiver holding three red-fletched arrows, a wooden recurve bow with a cream string, a cream face, a black bead eye, and amber feet, facing right, three-quarter side view.
frame 1: draws the bowstring back with a nocked arrow, leaning back, aiming forward
frame 2: releases the arrow: string snaps forward, bow arm extended, empty string, body follows through
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, projectile, impact effects, dust, second character
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：green #83C46C、green shade #4E8C3F、wood #7A5130、fletching #EF5E3C、face #F6EEDC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：武器/法杖结构完整、不穿模、不出格；握持手与道具接触自然
  - 一致性：三帧同一身高与配色；披风/围巾飘动方向一致
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_archer_hit_1f` · P0 · 弓手·英雄受击（1 帧）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰硬直、武器下垂
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick archer with a leaf-green hood and cloak, a leather quiver holding three red-fletched arrows, a wooden recurve bow with a cream string, a cream face, a black bead eye, and amber feet, facing right, three-quarter side view.
staggers backward, arms raised defensively, eyes shut, weapon lowered
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, wound, impact lines, screen shake lines
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：green #83C46C、green shade #4E8C3F、wood #7A5130、fletching #EF5E3C、face #F6EEDC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：武器/法杖结构完整、不穿模、不出格；握持手与道具接触自然
  - 一致性：三帧同一身高与配色；披风/围巾飘动方向一致
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_archer_death_2f` · P0 · 弓手·英雄阵亡（2 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 踉跄跪地 → 侧倒躺平
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick archer with a leaf-green hood and cloak, a leather quiver holding three red-fletched arrows, a wooden recurve bow with a cream string, a cream face, a black bead eye, and amber feet, facing right, three-quarter side view.
frame 1: drops to one knee, weapon point resting on the ground, head bowed, eyes closed
frame 2: collapses sideways onto the ground, limbs relaxed, eyes closed, no gore
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, gore, dismemberment, soul, grayscale
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：green #83C46C、green shade #4E8C3F、wood #7A5130、fletching #EF5E3C、face #F6EEDC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：武器/法杖结构完整、不穿模、不出格；握持手与道具接触自然
  - 一致性：三帧同一身高与配色；披风/围巾飘动方向一致
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_mage_attack_2f` · P0 · 法师·英雄普通攻击（2 帧，前后摇各 1 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 起手蓄力 → 前冲挥击
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick mage with a violet pointed hat with a gold band and a small star, an apricot robe with a brown belt, a wooden staff topped with an ember-orange flame orb, a cream face, a black bead eye, and amber feet, facing right, three-quarter side view.
frame 1: raises the staff high, flame orb flaring, robe hem lifting, eyes focused
frame 2: thrusts the staff forward, flame orb bursting, free hand extended, robe swirling
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, projectile, impact effects, dust, second character
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：violet #A97BE0、violet shade #6B47A6、robe #F3C089、flame #EF5E3C、gold #F6C45B
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：武器/法杖结构完整、不穿模、不出格；握持手与道具接触自然
  - 一致性：三帧同一身高与配色；披风/围巾飘动方向一致
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_mage_hit_1f` · P0 · 法师·英雄受击（1 帧）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰硬直、武器下垂
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick mage with a violet pointed hat with a gold band and a small star, an apricot robe with a brown belt, a wooden staff topped with an ember-orange flame orb, a cream face, a black bead eye, and amber feet, facing right, three-quarter side view.
staggers backward, arms raised defensively, eyes shut, weapon lowered
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, wound, impact lines, screen shake lines
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：violet #A97BE0、violet shade #6B47A6、robe #F3C089、flame #EF5E3C、gold #F6C45B
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：武器/法杖结构完整、不穿模、不出格；握持手与道具接触自然
  - 一致性：三帧同一身高与配色；披风/围巾飘动方向一致
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_mage_death_2f` · P0 · 法师·英雄阵亡（2 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 踉跄跪地 → 侧倒躺平
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick mage with a violet pointed hat with a gold band and a small star, an apricot robe with a brown belt, a wooden staff topped with an ember-orange flame orb, a cream face, a black bead eye, and amber feet, facing right, three-quarter side view.
frame 1: drops to one knee, weapon point resting on the ground, head bowed, eyes closed
frame 2: collapses sideways onto the ground, limbs relaxed, eyes closed, no gore
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, gore, dismemberment, soul, grayscale
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：violet #A97BE0、violet shade #6B47A6、robe #F3C089、flame #EF5E3C、gold #F6C45B
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：武器/法杖结构完整、不穿模、不出格；握持手与道具接触自然
  - 一致性：三帧同一身高与配色；披风/围巾飘动方向一致
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `enemy_skeleton_attack_2f` · P0 · 骷髅兵·敌人普通攻击（2 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 起手蓄力 → 前冲挥击
- **朝向 / 构图**：朝左，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A small cartoon skeleton chick with a bone-white skull, hollow black eye sockets with purple pinpoints, an exposed ribcage, a bone club with a wooden grip, and bony legs, facing left, three-quarter side view.
frame 1: raises the bone club overhead with both wings, jaw open, ribs rattling
frame 2: slams the club down, body bent forward, feet planted
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, projectile trail, impact effects, dust cloud
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：bone #EFE8D6、bone shade #C9BFA6、wood #7A5130、eye glow #A97BE0
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨棒/投石索/围巾结构完整，不穿模；投石索释放帧不再出现石块
  - 一致性：与同角色 idle 同一比例与配色
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `enemy_skeleton_hit_1f` · P0 · 骷髅兵·敌人受击（1 帧）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰硬直、武器下垂
- **朝向 / 构图**：朝左，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A small cartoon skeleton chick with a bone-white skull, hollow black eye sockets with purple pinpoints, an exposed ribcage, a bone club with a wooden grip, and bony legs, facing left, three-quarter side view.
flinches backward, arms up, eyes wide, weapon loose
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, wound, impact lines
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：bone #EFE8D6、bone shade #C9BFA6、wood #7A5130、eye glow #A97BE0
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨棒/投石索/围巾结构完整，不穿模；投石索释放帧不再出现石块
  - 一致性：与同角色 idle 同一比例与配色
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `enemy_skeleton_death_2f` · P0 · 骷髅兵·敌人阵亡（2 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 踉跄跪地 → 侧倒躺平
- **朝向 / 构图**：朝左，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A small cartoon skeleton chick with a bone-white skull, hollow black eye sockets with purple pinpoints, an exposed ribcage, a bone club with a wooden grip, and bony legs, facing left, three-quarter side view.
frame 1: buckles forward, skull tilting, club dropping from its grip
frame 2: collapses into a seated heap of bones, skull resting on the ground, no gore
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, gore, bones scattered outside the silhouette
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：bone #EFE8D6、bone shade #C9BFA6、wood #7A5130、eye glow #A97BE0
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨棒/投石索/围巾结构完整，不穿模；投石索释放帧不再出现石块
  - 一致性：与同角色 idle 同一比例与配色
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `enemy_goblin_attack_2f` · P0 · 哥布林·敌人普通攻击（2 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 起手蓄力 → 前冲挥击
- **朝向 / 构图**：朝左，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby bright-green goblin chick with long pointed ears, cream sclera with orange pupils, a small fang, a leather pouch, and a sling holding a grey stone, facing left, three-quarter side view.
frame 1: winds up the sling with a stone, body twisted back, tongue out
frame 2: releases the sling forward, stone gone, arm extended, body rotated
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, projectile trail, impact effects, dust cloud
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：skin #8FD060、skin shade #5A9436、leather #7A5130、stone #BDC9DC、pupil #F0A93C
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨棒/投石索/围巾结构完整，不穿模；投石索释放帧不再出现石块
  - 一致性：与同角色 idle 同一比例与配色
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `enemy_goblin_hit_1f` · P0 · 哥布林·敌人受击（1 帧）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰硬直、武器下垂
- **朝向 / 构图**：朝左，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby bright-green goblin chick with long pointed ears, cream sclera with orange pupils, a small fang, a leather pouch, and a sling holding a grey stone, facing left, three-quarter side view.
flinches backward, arms up, eyes wide, weapon loose
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, wound, impact lines
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：skin #8FD060、skin shade #5A9436、leather #7A5130、stone #BDC9DC、pupil #F0A93C
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨棒/投石索/围巾结构完整，不穿模；投石索释放帧不再出现石块
  - 一致性：与同角色 idle 同一比例与配色
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `enemy_goblin_death_2f` · P0 · 哥布林·敌人阵亡（2 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 踉跄跪地 → 侧倒躺平
- **朝向 / 构图**：朝左，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby bright-green goblin chick with long pointed ears, cream sclera with orange pupils, a small fang, a leather pouch, and a sling holding a grey stone, facing left, three-quarter side view.
frame 1: falls backward, legs up, eyes crossed, stone dropping from the sling
frame 2: lies flat on its back, limbs spread, tongue out, dizzy
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, gore, bones scattered outside the silhouette
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：skin #8FD060、skin shade #5A9436、leather #7A5130、stone #BDC9DC、pupil #F0A93C
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨棒/投石索/围巾结构完整，不穿模；投石索释放帧不再出现石块
  - 一致性：与同角色 idle 同一比例与配色
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `enemy_runner_attack_2f` · P0 · 疾行鬼·敌人普通攻击（2 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 起手蓄力 → 前冲挥击
- **朝向 / 构图**：朝左，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A slim yellow-green goblin chick runner leaning forward, with a red scarf streaming behind, wide eyes, long thin legs, and small dust puffs, facing left, three-quarter side view.
frame 1: crouches low, scarf trailing, ready to dash, eyes narrowed
frame 2: lunges forward shoulder-first, legs stretched, scarf streaming
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, projectile trail, impact effects, dust cloud
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #CFD66C、shade #96A044、scarf #EF5E3C、beak #F6C45B
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨棒/投石索/围巾结构完整，不穿模；投石索释放帧不再出现石块
  - 一致性：与同角色 idle 同一比例与配色
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `enemy_runner_hit_1f` · P0 · 疾行鬼·敌人受击（1 帧）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰硬直、武器下垂
- **朝向 / 构图**：朝左，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A slim yellow-green goblin chick runner leaning forward, with a red scarf streaming behind, wide eyes, long thin legs, and small dust puffs, facing left, three-quarter side view.
flinches backward, arms up, eyes wide, weapon loose
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, wound, impact lines
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #CFD66C、shade #96A044、scarf #EF5E3C、beak #F6C45B
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨棒/投石索/围巾结构完整，不穿模；投石索释放帧不再出现石块
  - 一致性：与同角色 idle 同一比例与配色
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `enemy_runner_death_2f` · P0 · 疾行鬼·敌人阵亡（2 帧）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 踉跄跪地 → 侧倒躺平
- **朝向 / 构图**：朝左，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A slim yellow-green goblin chick runner leaning forward, with a red scarf streaming behind, wide eyes, long thin legs, and small dust puffs, facing left, three-quarter side view.
frame 1: trips forward, scarf tangled, arms flailing
frame 2: sprawls face-down on the ground, legs tangled, scarf draped over its head
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, gore, bones scattered outside the silhouette
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #CFD66C、shade #96A044、scarf #EF5E3C、beak #F6C45B
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨棒/投石索/围巾结构完整，不穿模；投石索释放帧不再出现石块
  - 一致性：与同角色 idle 同一比例与配色
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `boss_goblin_king_idle_2f` · P0 · 哥布林王·Boss 待机呼吸（2 帧循环）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 站立呼吸 → 重心/羽毛微动
- **朝向 / 构图**：朝左，3/4 前视，低机位强调巨大
- **背景**：透明 PNG
- **正向提示词**：

```text
A giant goblin king chick, about 2.2x the size of a normal goblin, deep leaf-green skin, a heavy round body, long pointed ears with gold hoop earrings, a three-point gold crown with a red gem, a leather chest strap, bone shoulder pauldrons, a bone necklace, a tattered violet cape, orange-red eyes, small tusks, and a giant bone club with a wooden handle and iron studs, facing left, three-quarter front view, low camera angle to feel huge.
frame 1: stands heavy with the giant bone club resting on one shoulder, chest rising, cape swaying
frame 2: settles lower with a slow exhale, club tapping the ground, crown glinting
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, minions, background, ground
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：skin #6FAE4E、skin shade #4E8C3F、crown #F6C45B、cape #6B47A6、leather #8A5A32、bone #EFE8D6、club wood #7A5130、iron #BDC9DC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：巨骨棒始终由手握住，起手/砸地/收招三帧运动轨迹连贯
  - 体型：同一 sheet 内体型恒定；比普通哥布林高约 2.2 倍（靠体块与镜头表现，不靠拉长腿）
  - 王冠：王冠在受击与死亡帧可倾斜但不脱落，除非死亡最后一帧明确滚落
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `boss_goblin_king_attack_3f` · P0 · 哥布林王·Boss 重击（3 帧：起手 / 砸地 / 收招）

- **尺寸 / 帧**：1536×512（3 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：3 帧 — 高举蓄力 → 砸地 → 收招
- **朝向 / 构图**：朝左，3/4 前视，低机位强调巨大
- **背景**：透明 PNG
- **正向提示词**：

```text
A giant goblin king chick, about 2.2x the size of a normal goblin, deep leaf-green skin, a heavy round body, long pointed ears with gold hoop earrings, a three-point gold crown with a red gem, a leather chest strap, bone shoulder pauldrons, a bone necklace, a tattered violet cape, orange-red eyes, small tusks, and a giant bone club with a wooden handle and iron studs, facing left, three-quarter front view, low camera angle to feel huge.
frame 1: raises the giant bone club overhead with both hands, leaning back, mouth open in a roar
frame 2: smashes the club into the ground, body bent forward, dust burst at the impact point
frame 3: recovers with the club dragging, shoulders heaving, cape settling
exactly 3 equal 512x512 cells laid out left to right in one horizontal strip of 1536x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, screen-wide shockwave, debris outside the sprite, minions
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：skin #6FAE4E、skin shade #4E8C3F、crown #F6C45B、cape #6B47A6、leather #8A5A32、bone #EFE8D6、club wood #7A5130、iron #BDC9DC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：巨骨棒始终由手握住，起手/砸地/收招三帧运动轨迹连贯
  - 体型：同一 sheet 内体型恒定；比普通哥布林高约 2.2 倍（靠体块与镜头表现，不靠拉长腿）
  - 王冠：王冠在受击与死亡帧可倾斜但不脱落，除非死亡最后一帧明确滚落
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `boss_goblin_king_hit_1f` · P0 · 哥布林王·Boss 受击（1 帧）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰踉跄、王冠歪斜
- **朝向 / 构图**：朝左，3/4 前视，低机位强调巨大
- **背景**：透明 PNG
- **正向提示词**：

```text
A giant goblin king chick, about 2.2x the size of a normal goblin, deep leaf-green skin, a heavy round body, long pointed ears with gold hoop earrings, a three-point gold crown with a red gem, a leather chest strap, bone shoulder pauldrons, a bone necklace, a tattered violet cape, orange-red eyes, small tusks, and a giant bone club with a wooden handle and iron studs, facing left, three-quarter front view, low camera angle to feel huge.
staggers back, crown slipping, one knee bent, club swinging wide, eyes shut
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, cracked crown, impact lines
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：skin #6FAE4E、skin shade #4E8C3F、crown #F6C45B、cape #6B47A6、leather #8A5A32、bone #EFE8D6、club wood #7A5130、iron #BDC9DC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：巨骨棒始终由手握住，起手/砸地/收招三帧运动轨迹连贯
  - 体型：同一 sheet 内体型恒定；比普通哥布林高约 2.2 倍（靠体块与镜头表现，不靠拉长腿）
  - 王冠：王冠在受击与死亡帧可倾斜但不脱落，除非死亡最后一帧明确滚落
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `boss_goblin_king_death_3f` · P0 · 哥布林王·Boss 阵亡（3 帧）

- **尺寸 / 帧**：1536×512（3 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：3 帧 — 跪地 → 后倒 → 躺平静止
- **朝向 / 构图**：朝左，3/4 前视，低机位强调巨大
- **背景**：透明 PNG
- **正向提示词**：

```text
A giant goblin king chick, about 2.2x the size of a normal goblin, deep leaf-green skin, a heavy round body, long pointed ears with gold hoop earrings, a three-point gold crown with a red gem, a leather chest strap, bone shoulder pauldrons, a bone necklace, a tattered violet cape, orange-red eyes, small tusks, and a giant bone club with a wooden handle and iron studs, facing left, three-quarter front view, low camera angle to feel huge.
frame 1: drops to one knee, club falling from its grip, crown tilting forward
frame 2: falls backward, arms spread, club rolling away, crown off-center
frame 3: lies still on its back, eyes closed, cape spread, no gore
exactly 3 equal 512x512 cells laid out left to right in one horizontal strip of 1536x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, no blood, no gore, no dismemberment, no grayscale
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：skin #6FAE4E、skin shade #4E8C3F、crown #F6C45B、cape #6B47A6、leather #8A5A32、bone #EFE8D6、club wood #7A5130、iron #BDC9DC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：巨骨棒始终由手握住，起手/砸地/收招三帧运动轨迹连贯
  - 体型：同一 sheet 内体型恒定；比普通哥布林高约 2.2 倍（靠体块与镜头表现，不靠拉长腿）
  - 王冠：王冠在受击与死亡帧可倾斜但不脱落，除非死亡最后一帧明确滚落
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

## 5. P1 · 商店与宣传主视觉

不透明大图；角色造型必须与第 3 节一致，不允许出现文字与 UI。

共 3 个资产。

### `keyart_shop_1920x1080` · P1 · 商店界面主视觉底图（1920×1080，左侧留 UI 文案区）

- **尺寸 / 帧**：1920×1080
- **帧数与姿态**：1 幅 — 单幅插画
- **朝向 / 构图**：角色朝右/正面，聚集在画面偏右
- **背景**：不透明
- **正向提示词**：

```text
Wide 1920x1080 key art for a cozy incremental game shop. A sunny storybook courtyard with a wooden henhouse shop at right of center: a counter with wicker baskets of cream, gold and rainbow eggs, bundles of golden feathers, feed sacks, potion bottles and a small brass scale. Three chibi chick heroes pose proudly in front of the counter: a cream knight in a steel helmet with a blue plume and a round blue shield, a cream archer in a green hood with a wooden bow, and a cream mage in a violet pointed hat with a flame staff. Three hens (cream-white, flame-orange, golden with a small crown) wander around straw nests at the left of the counter. High-key daylight, warm gold palette (#F6C45B, #FFE49C, #C88A2C, #F6EEDC), soft cel shading, thick dark-brown outlines on characters, storybook charm, gentle green hills and a stone wall in the distance. Keep the left 38% calm and low-detail (grass, stone wall, soft sky) as negative space for UI copy; keep the bottom 12% free of important detail. No text, no logo, no watermark, no UI elements.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, texture noise, painterly blur, soft focus, depth of field, cropped characters, cut-off heads, extra limbs, deformed beaks, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, UI, HUD, buttons, price tags, speech bubbles, gore, blood, motion blur, lens flare, neon glow, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, duplicate characters, wrong character designs, crowded composition, dark lighting, night scene, rain, realistic humans, anime human faces, detailed boss face, boss fully in frame
```

- **验收标准**：
  - 描边：角色描边 4~6px（1920 宽），场景描边更细；角色与背景必须能分层区分
  - 色板：#F6C45B、#FFE49C、#C88A2C、#F6EEDC、#87C468、#BDC9DC
  - 分辨率：1920×1080，sRGB；如需 2x 可出 3840×2160
  - 构图：左 38% 为干净留白（可放中文标题/价格），主体在右侧 62%；底部 12% 无关键信息
  - 角色一致性：三名英雄与三只母鸡的配色、装备、体型与工单角色设定一致，不得增删角色
  - 光照：高调白天，右上主光；暗部只用压边暗角与局部投影，不整体压暗
  - 无文字：无文字、无 logo、无水印、无按钮/价格牌/对话气泡

### `promo_16x9_1920x1080` · P1 · 16:9 宣传图（商店页头图 / 视频封面）

- **尺寸 / 帧**：1920×1080
- **帧数与姿态**：1 幅 — 单幅插画
- **朝向 / 构图**：英雄向右推进，Boss 剪影压右边缘
- **背景**：不透明
- **正向提示词**：

```text
16:9 promotional illustration, 1920x1080. Three chibi chick heroes (cream knight with steel helmet and blue plume, cream archer in a green hood with a wooden bow, cream mage in a violet hat with a flame staff) charge alongside three hens (cream-white, flame-orange, golden with a small crown) toward a huge goblin king silhouette on the right, cracked eggs and golden feathers flying, high-key daylight, warm gold palette, thick dark-brown outlines, soft cel shading, storybook charm. Composition: diagonal action line from lower-left to upper-right, the goblin king kept as a dark-green silhouette with gold crown and glowing orange eyes at the right edge (never fully detailed), the heroes at left-center. Keep the top-left 30% as title-safe negative space with sky and soft clouds. No text, no logo, no watermark.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, texture noise, painterly blur, soft focus, depth of field, cropped characters, cut-off heads, extra limbs, deformed beaks, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, UI, HUD, buttons, price tags, speech bubbles, gore, blood, motion blur, lens flare, neon glow, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, duplicate characters, wrong character designs, crowded composition, dark lighting, night scene, rain, realistic humans, anime human faces, detailed boss face, boss fully in frame
```

- **验收标准**：
  - 描边：角色描边 4~6px；Boss 剪影可无边线但需保持深绿压暗
  - 色板：#F6C45B、#FFE49C、#F6EEDC、#EF5E3C、#6FAE4E、#6B47A6
  - 分辨率：1920×1080，sRGB
  - 构图：左上 30% 标题安全区无角色；右下保留动作张力；Boss 只做剪影/半剪影
  - 角色一致性：三名英雄 + 三只母鸡的装备与配色与角色设定一致
  - 光照：高调白天，右上主光，尘埃/羽毛高光克制
  - 无文字：无文字、无 logo、无水印

### `promo_1x1_1080x1080` · P1 · 1:1 宣传图（社媒头像 / 方形投放）

- **尺寸 / 帧**：1080×1080
- **帧数与姿态**：1 幅 — 单幅插画
- **朝向 / 构图**：三人面向观众、略微朝右
- **背景**：不透明
- **正向提示词**：

```text
Square 1:1 promotional illustration, 1080x1080. Three chibi chick heroes (steel knight with blue plume, green archer, violet mage) stand in a tight heroic trio at the center, the archer and mage slightly behind the knight, with a cream-white hen perched on the knight's helmet and a golden crowned hen at their feet; cracked golden eggs and floating feathers around them; high-key daylight sky with soft clouds, warm gold palette, thick dark-brown outlines, soft cel shading, storybook charm. Keep a 10% safe margin on all sides, no text, no logo, no watermark.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, texture noise, painterly blur, soft focus, depth of field, cropped characters, cut-off heads, extra limbs, deformed beaks, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, UI, HUD, buttons, price tags, speech bubbles, gore, blood, motion blur, lens flare, neon glow, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, duplicate characters, wrong character designs, crowded composition, dark lighting, night scene, rain, realistic humans, anime human faces, detailed boss face, boss fully in frame
```

- **验收标准**：
  - 描边：角色描边 4~5px（1080 边长）
  - 色板：#F6C45B、#FFE49C、#F6EEDC、#3F63AE、#83C46C、#A97BE0
  - 分辨率：1080×1080，sRGB
  - 构图：三人紧凑居中，裁剪成圆形头像时头部不被切；四周 10% 安全边
  - 角色一致性：与角色设定一致；母鸡站在头盔上时比例不超过头盔宽度 1.5 倍
  - 光照：高调白天，柔光，无强投影
  - 无文字：无文字、无 logo、无水印

## 6. P2 · 高精度替代与备选 Boss

仅在 P0/P1 验收通过后制作；允许增加一层细节，但剪影与配色必须与 P0 可混用。

共 10 个资产。

### `hen_normal_idle_hd_2f` · P2 · 土鸡·高精度待机（替换 256 矢量版）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 站立呼吸 → 眨眼换重心
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby cream-white cartoon hen chick with a round body, three pointed tail feathers, a small leaf-shaped wing, a bright red scalloped comb and wattle, a golden triangular beak, a round black bead eye with a white catchlight, and warm amber legs with three toes, facing right, three-quarter side view.
frame 1: stands relaxed with a slow breath, chest rising, tail feathers settling
frame 2: blinks and tilts the head slightly, weight shifting to the other foot
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, egg, nest
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F6EEDC、shade #DCCCAE、comb #D9483B、beak #F6C45B、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 分辨率：512×512 单元；缩小到 256 后描边仍为 4px（1.5%）
  - 一致性：与 P0 动作帧同一结构，可直接混用
  - 细节层级：允许比 P0 多一层羽毛分组与次表面暖色，但不得改变剪影
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hen_fire_idle_hd_2f` · P2 · 火鸡·高精度待机（替换 256 矢量版）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 站立呼吸 → 眨眼换重心
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby flame-orange cartoon hen chick with ember-tipped feathers, a flame-shaped crest and tail, a deep red comb, a golden beak, a round black bead eye, and amber legs, facing right, three-quarter side view.
frame 1: stands relaxed with a slow breath, chest rising, tail feathers settling
frame 2: blinks and tilts the head slightly, weight shifting to the other foot
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, egg, nest
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F2914C、shade #CE6A2E、comb #C9301F、flame tips #EF5E3C、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 分辨率：512×512 单元；缩小到 256 后描边仍为 4px（1.5%）
  - 一致性：与 P0 动作帧同一结构，可直接混用
  - 细节层级：允许比 P0 多一层羽毛分组与次表面暖色，但不得改变剪影
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hen_gold_idle_hd_2f` · P2 · 金冠鸡·高精度待机（替换 256 矢量版）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 站立呼吸 → 眨眼换重心
- **朝向 / 构图**：朝右，3/4 侧视
- **背景**：透明 PNG
- **正向提示词**：

```text
A chubby golden cartoon hen chick with metallic warm-gold feathers, a small three-point gold crown, an amber comb, a cream beak, a round black bead eye, and amber legs, facing right, three-quarter side view.
frame 1: stands relaxed with a slow breath, chest rising, tail feathers settling
frame 2: blinks and tilts the head slightly, weight shifting to the other foot
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, egg, nest
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：body #F7CF63、shade #D9A63B、comb #C97A1E、crown #FFE49C、legs #E8A445
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 分辨率：512×512 单元；缩小到 256 后描边仍为 4px（1.5%）
  - 一致性：与 P0 动作帧同一结构，可直接混用
  - 细节层级：允许比 P0 多一层羽毛分组与次表面暖色，但不得改变剪影
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_knight_portrait_512` · P2 · 骑士·商店半身像

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 半身像，自信微笑
- **朝向 / 构图**：朝右，胸部以上半身构图
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick knight with a brushed-steel helmet and a blue plume, a navy-blue tabard with gold trim, a round blue shield with a gold boss, a short sword with a gold crossguard, a cream face, a black bead eye, and amber feet, facing right, chest-up composition.
three-quarter bust portrait, confident smile, weapon visible at the edge of frame
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, full body, legs, background
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：steel #BDC9DC、steel shade #7C8BA3、tabard #3F63AE、shield #5D82BC、gold #F6C45B、face #F6EEDC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 分辨率：512×512；半身像肩部不出格
  - 取景：头顶留 24~40px，胸口在画面底部 15% 处裁切
  - 表情：友好自信，不凶恶；眼睛高光统一
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_archer_portrait_512` · P2 · 弓手·商店半身像

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 半身像，自信微笑
- **朝向 / 构图**：朝右，胸部以上半身构图
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick archer with a leaf-green hood and cloak, a leather quiver holding three red-fletched arrows, a wooden recurve bow with a cream string, a cream face, a black bead eye, and amber feet, facing right, chest-up composition.
three-quarter bust portrait, confident smile, weapon visible at the edge of frame
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, full body, legs, background
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：green #83C46C、green shade #4E8C3F、wood #7A5130、fletching #EF5E3C、face #F6EEDC
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 分辨率：512×512；半身像肩部不出格
  - 取景：头顶留 24~40px，胸口在画面底部 15% 处裁切
  - 表情：友好自信，不凶恶；眼睛高光统一
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `hero_mage_portrait_512` · P2 · 法师·商店半身像

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 半身像，自信微笑
- **朝向 / 构图**：朝右，胸部以上半身构图
- **背景**：透明 PNG
- **正向提示词**：

```text
A chibi cream chick mage with a violet pointed hat with a gold band and a small star, an apricot robe with a brown belt, a wooden staff topped with an ember-orange flame orb, a cream face, a black bead eye, and amber feet, facing right, chest-up composition.
three-quarter bust portrait, confident smile, weapon visible at the edge of frame
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, full body, legs, background
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：violet #A97BE0、violet shade #6B47A6、robe #F3C089、flame #EF5E3C、gold #F6C45B
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 分辨率：512×512；半身像肩部不出格
  - 取景：头顶留 24~40px，胸口在画面底部 15% 处裁切
  - 表情：友好自信，不凶恶；眼睛高光统一
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `boss_bone_lord_idle_2f` · P2 · 骨冠鸡王待机（备选 Boss）

- **尺寸 / 帧**：1024×512（2 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：2 帧 — 站立呼吸 → 重心/羽毛微动
- **朝向 / 构图**：朝左，3/4 前视
- **背景**：透明 PNG
- **正向提示词**：

```text
A giant skeleton rooster king with a bone-white skull head, hollow eye sockets with violet pinpoints, a five-point gold crown, bone shoulder pauldrons, a violet cape, and a huge bone hammer, facing left, three-quarter front view.
frame 1: stands tall with the bone hammer resting on the ground, violet cape swaying
frame 2: shifts weight, skull tilting, eye pinpoints flaring
exactly 2 equal 512x512 cells laid out left to right in one horizontal strip of 1024x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, minions
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：bone #EFE8D6、bone shade #C9BFA6、crown #F6C45B、cape #6B47A6、iron #BDC9DC、wood #7A5130
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨锤始终被握住，运动连贯
  - 一致性：与现有 256 矢量版骨冠鸡王结构一致：五尖冠、紫披风、巨骨锤
  - 定位：作为哥布林王的备选 Boss，体型与镜头一致（512 单元，占高 78%）
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `boss_bone_lord_attack_3f` · P2 · 骨冠鸡王重击（备选 Boss）

- **尺寸 / 帧**：1536×512（3 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：3 帧 — 高举蓄力 → 砸地 → 收招
- **朝向 / 构图**：朝左，3/4 前视
- **背景**：透明 PNG
- **正向提示词**：

```text
A giant skeleton rooster king with a bone-white skull head, hollow eye sockets with violet pinpoints, a five-point gold crown, bone shoulder pauldrons, a violet cape, and a huge bone hammer, facing left, three-quarter front view.
frame 1: raises the bone hammer overhead, crown glinting, cape spread
frame 2: slams the hammer down, bone dust bursting at the impact point
frame 3: recovers, hammer dragging, shoulders heaving
exactly 3 equal 512x512 cells laid out left to right in one horizontal strip of 1536x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, screen shockwave, bones outside the sprite
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：bone #EFE8D6、bone shade #C9BFA6、crown #F6C45B、cape #6B47A6、iron #BDC9DC、wood #7A5130
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨锤始终被握住，运动连贯
  - 一致性：与现有 256 矢量版骨冠鸡王结构一致：五尖冠、紫披风、巨骨锤
  - 定位：作为哥布林王的备选 Boss，体型与镜头一致（512 单元，占高 78%）
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `boss_bone_lord_hit_1f` · P2 · 骨冠鸡王受击（备选 Boss）

- **尺寸 / 帧**：512×512（1 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：1 幅 — 后仰硬直、武器下垂
- **朝向 / 构图**：朝左，3/4 前视
- **背景**：透明 PNG
- **正向提示词**：

```text
A giant skeleton rooster king with a bone-white skull head, hollow eye sockets with violet pinpoints, a five-point gold crown, bone shoulder pauldrons, a violet cape, and a huge bone hammer, facing left, three-quarter front view.
staggers back, crown tilting, one knee bent, hammer swinging wide
single pose, one 512x512 cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, blood, cracked skull
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：bone #EFE8D6、bone shade #C9BFA6、crown #F6C45B、cape #6B47A6、iron #BDC9DC、wood #7A5130
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨锤始终被握住，运动连贯
  - 一致性：与现有 256 矢量版骨冠鸡王结构一致：五尖冠、紫披风、巨骨锤
  - 定位：作为哥布林王的备选 Boss，体型与镜头一致（512 单元，占高 78%）
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素

### `boss_bone_lord_death_3f` · P2 · 骨冠鸡王阵亡（备选 Boss）

- **尺寸 / 帧**：1536×512（3 帧 × 512×512 单元，横向排列）
- **帧数与姿态**：3 帧 — 跪地 → 后倒 → 躺平静止
- **朝向 / 构图**：朝左，3/4 前视
- **背景**：透明 PNG
- **正向提示词**：

```text
A giant skeleton rooster king with a bone-white skull head, hollow eye sockets with violet pinpoints, a five-point gold crown, bone shoulder pauldrons, a violet cape, and a huge bone hammer, facing left, three-quarter front view.
frame 1: drops to one knee, hammer slipping from its grip
frame 2: falls backward, cape spreading, crown off-center
frame 3: lies still, eye lights out, no gore
exactly 3 equal 512x512 cells laid out left to right in one horizontal strip of 1536x512px, identical character scale and anchor in every cell. Thick dark-brown outline #33200F (8px at 512px height), flat cel shading with a soft warm rim light from the upper right, high-key daylight, warm gold palette (#F6EEDC, #F6C45B, #FFE49C, #C88A2C, #EF5E3C), short soft contact shadow under the feet, fully transparent background, no text, no watermark, no UI.
```

- **负面提示词**：

```text
photorealistic, 3d render, glossy plastic, anime moe face, human anatomy, realistic feathers or fur, fabric texture noise, painterly blur, soft focus, depth of field, background scenery, ground plane, multiple characters, cropped feet, cut-off body, extra limbs, extra wings, extra toes, deformed beak, asymmetrical eyes, white halo, jpeg artifacts, text, letters, numbers, watermark, signature, logo, frame, border, UI, HUD, icons in corners, gore, blood, wounds, motion blur, lens flare, neon glow, rim light on the whole body, underexposed, night lighting, teal-orange color grade, oversaturated cyan or magenta, no blood, no gore, no dismemberment
```

- **验收标准**：
  - 描边：深棕 #33200F，8px @512 单元（占角色高度 1.5~1.7%），圆角连接；缩小到 128px 后仍为连续实线，无断线/毛边
  - 色板：bone #EFE8D6、bone shade #C9BFA6、crown #F6C45B、cape #6B47A6、iron #BDC9DC、wood #7A5130
  - 上色：每材质 2~3 个色阶，右上暖色轮廓光；不允许噪点纹理、照片级羽纹或大面积渐变
  - 剪影：缩到 25%（128px）仍能凭剪影识别；单一主剪影 + 一个识别色
  - 脚底对齐：脚底/最低点位于每格 y=436±1（约 85% 高度）；同 sheet 各帧基线误差 ≤1px
  - 边距：四周留白 ≥24px；武器、尾羽、披风不得出格
  - 帧对齐：各帧水平中心误差 ≤4px，角色高度占 cell 72~82%，禁止镜头漂移或缩放变化
  - 投影：接地柔和椭圆阴影，黑色 22~28% 不透明度，不描边，所有帧位置一致
  - 透明边缘：RGBA 透明背景；边缘无白边、无半透明灰边；若模型只能出背景，请用纯洋红 #FF00FF 平涂并标注，便于抠图
  - 道具/武器：骨锤始终被握住，运动连贯
  - 一致性：与现有 256 矢量版骨冠鸡王结构一致：五尖冠、紫披风、巨骨锤
  - 定位：作为哥布林王的备选 Boss，体型与镜头一致（512 单元，占高 78%）
  - 无文字：画面内无文字、数字、水印、签名、边框、UI 元素


## 7. 通用验收清单

1. **描边**：512 单元 8px 深棕 `#33200F`；缩小到游戏尺寸后仍连续，无断线、无白边。
2. **色板**：只允许第 1.1 节色值及其 2~3 个明暗阶；不得引入青/品红偏移或夜景色调。
3. **剪影**：缩到 25% 仍能识别角色与动作；武器/尾羽不破坏主剪影。
4. **锚点**：脚底基线 y=436±1（512 单元），水平中心误差 ≤4px，帧间不缩放不漂移。
5. **边距**：四周 ≥24px，武器与披风不出格。
6. **透明**：alpha 边缘干净，无灰边/白边；半透明阴影不被裁断。
7. **文字**：画面内无任何文字、数字、水印、签名、边框、UI。
8. **一致性**：同角色跨动作线的头身比、配色、装备结构一致；动作帧能与待机帧直接混用。
9. **安全内容**：死亡帧不出现血腥、断肢、伤口；Boss 受击不破坏王冠结构（除死亡最后一帧）。

## 8. 交付与命名

```text
优先：<asset_id>_sheet.png        # 横向 sheet，cell 512
备选：<asset_id>_f1.png / _f2.png  # 单帧
无 alpha 时：<asset_id>_sheet_chroma.png  # 纯 #FF00FF 背景
法线（后续）：<name>_normal.png       # Laigter 生成，不进生图
```

下采样规则：母鸡 512→256；英雄/敌人 512→128；Boss 512→256；`premultiply alpha` 关闭，`Fix Alpha Border` 开启。

## 9. 不交给生图 AI 的部分

- **法线贴图**：用 Laigter 从成品图生成，避免 AI 生成错误法线。
- **UI 九宫格 / 科技小图标**：96~128px 下矢量更干净，继续用现有资产。
- **蛋与裂纹叠加**：已有 4 种蛋 + 3 级裂纹，AI 生成会破坏对齐，不重做。
- **文字与字体**：中文 UI 由 Godot 绘制，禁止烘焙进图。
- **关键帧数值/节奏**：由动画与玩法确定，工单只描述姿态与锚点。

## 10. 批量投喂（JSON）

```python
import json
wo = json.load(open('art_prompt_workorders.json', encoding='utf-8'))
for a in wo['assets']:
    if a['priority'] != 'P0':
        continue
    full_prompt = wo['global_prompt'] + '\n' + a['prompt']
    negative = a['negative']   # 已包含统一负面词与追加项
    # 调你的生图接口：full_prompt / negative / a['size']
```

`assets[].size` 为 `[宽, 高]`；`assets[].cell` 为单帧尺寸；`assets[].frames` 为帧数。

## 11. 资产统计

- P0：31 个资产
- P1：3 个资产
- P2：10 个资产
- 合计：44 个资产；P0 覆盖 3 母鸡 ×3 状态、3 英雄 ×3 状态、3 敌人 ×3 状态、Boss 4 状态。

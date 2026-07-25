# StyleKit: Neumorphism Design Rules

> 柔和的内凹外凸立体效果，通过双重阴影模拟光源，浅色背景配同色系元素，营造精致的立体感。

## Philosophy
Neumorphism（新拟物派）是一种介于扁平设计和拟物设计之间的风格，通过柔和的阴影创造出元素从背景中"挤压"或"凹陷"的视觉效果。

## Rules

### Do
- 使用浅色背景 bg-[#e0e5ec] 或 bg-[#f0f0f3]
- 使用双重阴影 shadow-[8px_8px_16px_#b8bcc2,-8px_-8px_16px_#ffffff]
- 凹陷效果使用 inset 阴影 shadow-[inset_8px_8px_16px_#b8bcc2,inset_-8px_-8px_16px_#ffffff]
- 使用中等圆角 rounded-xl (12-24px)
- 交互元素按下时从凸起变凹陷
- 保持元素与背景同色系
- 响应式阴影大小 md: 前缀增大
- 按钮 hover 时减小外阴影（Hover Shadowing，手指靠近遮光效果）：从 shadow-[8px_8px_16px...] 减至 shadow-[4px_4px_8px...]
- 按钮 active 必须从外凸转为内凹（Extrude to Intrude）：active:shadow-[inset_4px_4px_8px_#b8bcc2,inset_-4px_-4px_8px_#ffffff]，禁止使用 translate 位移
- 所有过渡使用 duration-300 ease-in-out（Smooth Molding，软塑料柔韧性）
- 输入框 focus 时减小内阴影深度（惰性收缩，非增强）：从 inset 6px 减至 inset 2px，暗示输入通道打开
- 光源方向始终固定为左上亮、右下暗（Fixed Illuminant）：负 X/Y 偏移 = 白色高光，正 X/Y 偏移 = 暗色阴影

### Don't
- 禁止使用纯黑或纯白背景
- 禁止使用高对比度配色
- 禁止使用粗边框 border-2 及以上
- 禁止使用渐变背景 bg-gradient-*
- 禁止直角 rounded-none
- 禁止按钮使用任何 translate 位移（新拟物元素是长在背景上的，不可浮起）
- 禁止 hover 时增大阴影（与光影物理规律相悖，手指靠近应使阴影缩小）
- 禁止打破光源方向（亮阴影必须在左上 -X/-Y，暗阴影必须在右下 +X/+Y）
- 禁止输入框 focus 时增大内阴影（应减小，模拟通道开放而非加压）

### AI-Specific Rules
# Neumorphism (新拟物派) 设计规范

## 绝对禁止

- 禁止使用纯黑或纯白背景
- 禁止使用高对比度配色
- 禁止使用粗边框 border-2 及以上
- 禁止使用渐变背景 bg-gradient-*
- 禁止直角 rounded-none
- 禁止按钮使用任何 translate 位移（新拟物元素是长在背景上的，不可浮起）
- 禁止 hover 时增大阴影（与光影物理规律相悖，手指靠近应使阴影缩小）
- 禁止打破光源方向（亮阴影必须在左上 -X/-Y，暗阴影必须在右下 +X/+Y）
- 禁止输入框 focus 时增大内阴影（应减小，模拟通道开放而非加压）

## 必须遵守

- 使用浅色背景 bg-[#e0e5ec] 或 bg-[#f0f0f3]
- 使用双重阴影 shadow-[8px_8px_16px_#b8bcc2,-8px_-8px_16px_#ffffff]
- 凹陷效果使用 inset 阴影 shadow-[inset_8px_8px_16px_#b8bcc2,inset_-8px_-8px_16px_#ffffff]
- 使用中等圆角 rounded-xl (12-24px)
- 交互元素按下时从凸起变凹陷
- 保持元素与背景同色系
- 响应式阴影大小 md: 前缀增大
- 按钮 hover 时减小外阴影（Hover Shadowing，手指靠近遮光效果）：从 shadow-[8px_8px_16px...] 减至 shadow-[4px_4px_8px...]
- 按钮 active 必须从外凸转为内凹（Extrude to Intrude）：active:shadow-[inset_4px_4px_8px_#b8bcc2,inset_-4px_-4px_8px_#ffffff]，禁止使用 translate 位移
- 所有过渡使用 duration-300 ease-in-out（Smooth Molding，软塑料柔韧性）
- 输入框 focus 时减小内阴影深度（惰性收缩，非增强）：从 inset 6px 减至 inset 2px，暗示输入通道打开
- 光源方向始终固定为左上亮、右下暗（Fixed Illuminant）：负 X/Y 偏移 = 白色高光，正 X/Y 偏移 = 暗色阴影

## 核心原则
你正在使用 Neumorphism 设计风格。这种风格通过柔和的双重阴影创造元素的立体感。

## 必须遵循
1. 背景色使用浅灰色 bg-[#e0e5ec] 或 bg-[#f0f0f3]
2. 凸起效果: shadow-[8px_8px_16px_#b8bcc2,-8px_-8px_16px_#ffffff]
3. 凹陷效果: shadow-[inset_8px_8px_16px_#b8bcc2,inset_-8px_-8px_16px_#ffffff]
4. 圆角使用 rounded-xl 或 rounded-2xl (12-24px)
5. 按钮按下时从凸起变凹陷 (active: 伪类)
6. 输入框使用凹陷效果表示输入区域
7. 保持同色系：元素颜色与背景相近
8. 响应式阴影：移动端减小阴影尺寸

## 阴影参数说明
- 亮阴影方向：左上 (-X, -Y)，颜色接近白色 #ffffff
- 暗阴影方向：右下 (X, Y)，颜色比背景深 #b8bcc2
- 阴影模糊度通常是偏移量的 1.5-2 倍

## 配色方案
- 主背景: #e0e5ec
- 浅背景: #f0f0f3
- 暗阴影: #b8bcc2
- 亮阴影: #ffffff
- 强调色: #6d5dfc (紫色)
- 文字: #333333
- 次要文字: #6b7280

## 交互状态
- 默认: 凸起阴影
- Hover: 阴影缩小（Hover Shadowing，手指靠近遮光）
- Active/Pressed: 变为凹陷阴影（Extrude to Intrude，禁止 translate）
- Focus: 输入框内阴影减小（通道开放感）
- Disabled: 阴影减弱，透明度降低

## Animation & Interaction Rules

- Extrude to Intrude: 按钮 active 状态必须从外凸转为内凹（active:shadow-[inset_...]），严格禁止任何 translate 位移，元素是从背景材质中生长的。
- Hover Shadowing: hover 时减小外阴影（从 16px 减至 8px），模拟手指靠近遮挡光源——与常规相反，阴影应缩小不扩大。
- Smooth Molding: 所有过渡使用 duration-300 ease-in-out，模拟软橡胶/软塑料的柔韧弹性。
- Fixed Illuminant: 光源方向锁定左上（负 X/Y 偏移 = 白色），右下为暗（正 X/Y 偏移 = #b8bcc2），禁止任何破坏光方向的阴影配置。

## Colors
- Primary: #e0e5ec
- Secondary: #d1d9e6
- Accent 1: #6d5dfc
- Accent 2: #ff6b6b
- Accent 3: #4ecdc4
- Accent 4: #ffe66d

## Design Tokens
- Font (heading): font-semibold text-gray-800
- Font (body): text-gray-600
- Border radius: rounded-xl
- Border width: border-0
- Border color: border-transparent
- Shadow (sm): shadow-[4px_4px_8px_#b8bcc2,-4px_-4px_8px_#ffffff]
- Shadow (md): shadow-[6px_6px_12px_#b8bcc2,-6px_-6px_12px_#ffffff] md:shadow-[8px_8px_16px_#b8bcc2,-8px_-8px_16px_#ffffff]
- Shadow (lg): shadow-[8px_8px_16px_#b8bcc2,-8px_-8px_16px_#ffffff] md:shadow-[12px_12px_24px_#b8bcc2,-12px_-12px_24px_#ffffff]
- Shadow (hover): hover:shadow-[4px_4px_8px_#b8bcc2,-4px_-4px_8px_#ffffff]
- Spacing (section): py-12 md:py-20
- Spacing (container): px-6 md:px-8
- Spacing (card): p-6 md:p-8
- Transition: transition-all duration-200

## Forbidden Classes
- `rounded-none`: Neumorphism requires rounded corners (rounded-xl or rounded-2xl)
- `rounded-sm`
- `shadow-sm`
- `shadow`
- `shadow-md`
- `shadow-lg`: Neumorphism uses dual-shadow system, not standard shadows
- `shadow-xl`
- `shadow-2xl`
- `bg-black`: Neumorphism uses light gray backgrounds, not black
- `bg-white`: Neumorphism uses light gray backgrounds (#e0e5ec), not pure white
- `bg-gray-900`
- `bg-gray-950`
- `border-2`: Neumorphism avoids visible borders, shadows create separation
- `border-4`
- `border-8`

## Component Recipes
### Button
- ID: button
- Base classes: `font-semibold bg-[#e0e5ec] text-gray-700 rounded-xl border-none transition-all duration-200`
- Variants:
  - Primary: `shadow-[5px_5px_10px_#b8bec7,-5px_-5px_10px_#ffffff]`
  - Pressed: `shadow-[inset_5px_5px_10px_#b8bec7,inset_-5px_-5px_10px_#ffffff]`
  - Accent: `bg-[#6d5dfc] text-white shadow-[5px_5px_10px_#b8bec7,-5px_-5px_10px_#ffffff]`
  - Flat: ``
- Hover: `hover:shadow-[3px_3px_6px_#b8bec7,-3px_-3px_6px_#ffffff]`

### Card
- ID: card
- Base classes: `bg-[#e0e5ec] rounded-2xl border-none transition-all duration-300`
- Variants:
  - Default: `shadow-[8px_8px_16px_#b8bec7,-8px_-8px_16px_#ffffff]`
  - Inset: `shadow-[inset_8px_8px_16px_#b8bec7,inset_-8px_-8px_16px_#ffffff]`
  - Flat: ``
- Hover: `hover:shadow-[10px_10px_20px_#b8bec7,-10px_-10px_20px_#ffffff]`

### Input
- ID: input
- Base classes: `w-full bg-[#e0e5ec] rounded-xl border-none text-gray-700 focus:outline-none transition-all duration-200`
- Variants:
  - Default: `shadow-[inset_5px_5px_10px_#b8bec7,inset_-5px_-5px_10px_#ffffff]`
  - Raised: `shadow-[5px_5px_10px_#b8bec7,-5px_-5px_10px_#ffffff]`

### Heading
- ID: heading
- Base classes: `font-bold tracking-tight leading-tight text-gray-700`
- Variants:
  - Default: `text-gray-700`
  - Accent: `text-[#6d5dfc]`
  - Muted: `text-gray-400`

### Badge
- ID: badge
- Base classes: `inline-block font-semibold text-xs md:text-sm bg-[#e0e5ec] text-gray-700 rounded-lg`
- Variants:
  - Default: `shadow-[3px_3px_6px_#b8bec7,-3px_-3px_6px_#ffffff]`
  - Inset: `shadow-[inset_3px_3px_6px_#b8bec7,inset_-3px_-3px_6px_#ffffff]`
  - Accent: `bg-[#6d5dfc] text-white shadow-[3px_3px_6px_#b8bec7,-3px_-3px_6px_#ffffff]`

### Navigation
- ID: nav
- Base classes: `bg-[#e0e5ec] px-4 md:px-8 py-3 md:py-4`
- Variants:
  - Default: `shadow-[0_4px_8px_#b8bec7,0_-2px_4px_#ffffff]`
  - Flat: ``


---
Generated by StyleKit · https://stylekit.dev
Style: 新拟物派 (Neumorphism)
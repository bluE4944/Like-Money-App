---
name: neumorphism
description: Neumorphism（新拟物派）UI 设计规范——柔和双重阴影、浅色同色系背景、内凹外凸立体感的 Tailwind 实现规则与组件配方
type: prompt
whenToUse: 为 likemoney 项目编写、修改或审查前端 UI 代码（页面、组件、样式）时，确保遵循新拟物派设计风格
---

# Neumorphism（新拟物派）设计规范

柔和的内凹外凸立体效果：通过双重阴影模拟光源，浅色背景配同色系元素，营造元素从背景中"挤压"或"凹陷"的精致立体感。介于扁平设计与拟物设计之间。

## 核心光影原则（不可违反）

- **Fixed Illuminant（固定光源）**：光源始终锁定左上。负 X/Y 偏移 = 白色高光（左上），正 X/Y 偏移 = 暗色阴影（右下）。禁止任何破坏该方向的阴影配置。
- **Extrude to Intrude（凸变凹）**：按钮 active 状态必须从外凸转为内凹（`active:shadow-[inset_...]`），严格禁止任何 translate 位移——元素是从背景材质中生长的，不可浮起。
- **Hover Shadowing（遮光）**：hover 时减小外阴影（如从 16px 减至 8px），模拟手指靠近遮挡光源。禁止 hover 时增大阴影。
- **Smooth Molding（柔韧过渡）**：所有过渡使用 `duration-300 ease-in-out`，模拟软塑料的柔韧弹性。
- 输入框 focus 时减小内阴影深度（从 inset 6px 减至 inset 2px），暗示输入通道打开；禁止 focus 时增大内阴影。

## 绝对禁止

- 纯黑或纯白背景（`bg-black` / `bg-white`）
- 高对比度配色
- 粗边框 `border-2` 及以上（阴影负责分隔，不用边框）
- 渐变背景 `bg-gradient-*`
- 直角 `rounded-none`、`rounded-sm`
- 按钮任何 translate 位移
- 标准阴影类：`shadow-sm` / `shadow` / `shadow-md` / `shadow-lg` / `shadow-xl` / `shadow-2xl`（必须使用双阴影任意值写法）

## 配色方案

- 主背景: `#e0e5ec`（备选浅背景: `#f0f0f3`，次级: `#d1d9e6`）
- 暗阴影: `#b8bcc2` ｜ 亮阴影: `#ffffff`
- 强调色: `#6d5dfc`（紫）；辅助强调: `#ff6b6b` / `#4ecdc4` / `#ffe66d`
- 文字: `#333333` / `text-gray-800`；次要文字: `#6b7280` / `text-gray-600`

## Design Tokens

- 圆角: `rounded-xl`（12–24px），卡片可用 `rounded-2xl`
- 边框: `border-0` / `border-transparent`
- 阴影（模糊度 ≈ 偏移量的 1.5–2 倍）：
  - sm: `shadow-[4px_4px_8px_#b8bcc2,-4px_-4px_8px_#ffffff]`
  - md: `shadow-[6px_6px_12px_#b8bcc2,-6px_-6px_12px_#ffffff] md:shadow-[8px_8px_16px_#b8bcc2,-8px_-8px_16px_#ffffff]`
  - lg: `shadow-[8px_8px_16px_#b8bcc2,-8px_-8px_16px_#ffffff] md:shadow-[12px_12px_24px_#b8bcc2,-12px_-12px_24px_#ffffff]`
  - 凹陷: 同上参数加 `inset_` 前缀
- 排版: 标题 `font-semibold text-gray-800`；正文 `text-gray-600`；Hero `text-4xl md:text-6xl`；H1 `text-3xl md:text-4xl`；正文 `text-sm md:text-base`
- 间距: 区块 `py-12 md:py-20`；容器 `px-6 md:px-8`；卡片 `p-6 md:p-8`
- 过渡: `transition-all duration-200`（交互元素）/ `duration-300`（卡片）

## 交互状态

- 默认: 凸起阴影
- Hover: 外阴影缩小（如 `hover:shadow-[4px_4px_8px_...]`）
- Active/Pressed: 转为凹陷阴影 `active:shadow-[inset_4px_4px_8px_#b8bcc2,inset_-4px_-4px_8px_#ffffff]`
- Focus（输入框）: 内阴影减小
- Disabled: 阴影减弱 + 透明度降低
- 响应式: 移动端减小阴影尺寸，`md:` 前缀增大

## 组件配方

### Button
- Base: `font-semibold bg-[#e0e5ec] text-gray-700 rounded-xl border-none transition-all duration-200`
- Primary: `shadow-[5px_5px_10px_#b8bec7,-5px_-5px_10px_#ffffff]`
- Pressed: `shadow-[inset_5px_5px_10px_#b8bec7,inset_-5px_-5px_10px_#ffffff]`
- Accent: `bg-[#6d5dfc] text-white shadow-[5px_5px_10px_#b8bec7,-5px_-5px_10px_#ffffff]`
- Hover: `hover:shadow-[3px_3px_6px_#b8bec7,-3px_-3px_6px_#ffffff]`

### Card
- Base: `bg-[#e0e5ec] rounded-2xl border-none transition-all duration-300`
- Default: `shadow-[8px_8px_16px_#b8bec7,-8px_-8px_16px_#ffffff]`
- Inset: `shadow-[inset_8px_8px_16px_#b8bec7,inset_-8px_-8px_16px_#ffffff]`
- Hover: `hover:shadow-[10px_10px_20px_#b8bec7,-10px_-10px_20px_#ffffff]`

### Input
- Base: `w-full bg-[#e0e5ec] rounded-xl border-none text-gray-700 focus:outline-none transition-all duration-200`
- Default（凹陷）: `shadow-[inset_5px_5px_10px_#b8bec7,inset_-5px_-5px_10px_#ffffff]`
- Raised: `shadow-[5px_5px_10px_#b8bec7,-5px_-5px_10px_#ffffff]`

### Heading
- Base: `font-bold tracking-tight leading-tight text-gray-700`
- Accent: `text-[#6d5dfc]` ｜ Muted: `text-gray-400`

### Badge
- Base: `inline-block font-semibold text-xs md:text-sm bg-[#e0e5ec] text-gray-700 rounded-lg`
- Default: `shadow-[3px_3px_6px_#b8bec7,-3px_-3px_6px_#ffffff]`
- Inset: `shadow-[inset_3px_3px_6px_#b8bec7,inset_-3px_-3px_6px_#ffffff]`
- Accent: `bg-[#6d5dfc] text-white shadow-[3px_3px_6px_#b8bec7,-3px_-3px_6px_#ffffff]`

### Navigation
- Base: `bg-[#e0e5ec] px-4 md:px-8 py-3 md:py-4`
- Default: `shadow-[0_4px_8px_#b8bec7,0_-2px_4px_#ffffff]`

## 适用场景示例

- 智能家居控制面板
- 计算器应用
- 音频控制器

---
来源：StyleKit · https://stylekit.dev（原始文档见 `docs/ui风格/neumorphism.md`）

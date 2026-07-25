
<img width="50" height="50" alt="foreground" src="https://github.com/user-attachments/assets/743a7f16-209e-4a92-a706-3551c1a4d467" style="display: block; margin: 0 auto;" />

# LikeMoney 我爱记账 
一款 HarmonyOS（ArkTS/ArkUI）记账应用。新拟物（Neumorphism）设计风格 + 卡片堆叠布局，支持手动记账、月历明细、年度账单、回收站、CSV 导入导出，以及「桌面闪控球 → 截屏 → OCR / 大模型 → 自动记账」的自动记账链路。

## 功能

- **手动记账**：自定义数字键盘（支持 `+`/`-` 连加连减表达式）、日期选择、收支分类网格
- **明细页**：月历（有账日期淡色标记 + 每日收支金额）、本月收支汇总、当日账单列表、长按删除进回收站
- **账单页**：年度结余/支出/收入汇总、月度列表、点击月份跳回明细页
- **回收站**：恢复账单 / 彻底删除
- **CSV 导入导出**：支持本应用格式 `日期,类型,分类,金额(元),备注,商户`，兼容**喵喵记账**导出格式 `分类,时间,金额,账户,账本,货币,备注`
- **桌面闪控球自动记账**：悬浮球点击 → 截屏 → 本地 OCR / 大模型识别 → 预填记账页，识别成功后球上展示摘要 5 秒自动恢复
- **AI 大模型识别**：支持智谱 GLM、通义千问、Kimi、OpenAI 及自定义（OpenAI 兼容接口），设置页自选服务商并填写 API Key

## 技术栈

- ArkTS / ArkUI（Navigation + NavPathStack 路由）
- relationalStore（SQLite）存储账单，preferences 存储设置
- floatingBall 闪控球、screenshot 截屏、textRecognition 本地 OCR
- http 网络请求（OpenAI 兼容 chat/completions 多模态识别）
- UI 规范：`.kimi-code/skills/neumorphism`、`docs/布局/card-stack-SKILL.md`

## 项目结构

```
├── products/likemoney      # entry 模块：页面、视图组件、闪控球/OCR/AI 服务
│   └── src/main/ets
│       ├── pages           # Index(Navigation 根)、DetailPage、BillPage、RecordPage、SettingsPage...
│       ├── view            # NeoStyle(Neo 色板/NeoCard/NeoStackedCard/NeoButton)、MonthCalendar、CategoryGrid...
│       └── utils           # FloatBallService、ScreenOcr、AiService、NavStack
├── common                  # HAR 模块 @ohos/common：数据层与通用工具
│   └── src/main/ets
│       ├── database        # BillRepository（SQLite）
│       ├── model           # Bill / MonthSummary / DaySummary 等模型
│       ├── utils           # BillParser(OCR 文本解析)、BillImporter(CSV 双格式)、Settings、AmountUtil
│       └── constants       # 收支分类定义
└── docs                    # 设计规范与测试资料
```

## 构建与运行

推荐使用 `devecocli`（见 `.kimi-code/deveco-cli/SKILL.md`）：

```bash
devecocli build                       # 构建 HAP
devecocli emulator start "Pura 90"    # 启动模拟器
devecocli run                         # 构建 + 安装 + 启动（单设备时）
devecocli run --uninstall             # 先卸载再安装（解决签名/缓存问题）
devecocli log --bundle-name com.dedreaming.likemoney --tail 100   # 拉取应用日志
```

也可用 DevEco Studio 直接打开工程 Run。闪控球（`USE_FLOAT_BALL`）与截屏（`CUSTOM_SCREEN_CAPTURE`）为受限权限，需在 DevEco 自动签名（登录华为账号）下构建安装。

## 权限

| 权限 | 用途 |
| --- | --- |
| `ohos.permission.INTERNET` | 大模型识别请求 |
| `ohos.permission.USE_FLOAT_BALL` | 桌面闪控球（受限，需 AGC 申请） |
| `ohos.permission.CUSTOM_SCREEN_CAPTURE` | 截取支付成功页用于识别（受限，需 AGC 申请） |

## 后续更新方向

1. **接入智能体分析账单、记录账单**：在现有大模型识别基础上，引入智能体对账单做周期分析（消费结构、异常支出、省钱建议），并支持自然语言对话式记账
2. **优化 UI、图标等**：继续打磨新拟物细节，替换 emoji 图标为统一风格的应用内图标资源
3. **修复 bug 以及优化截图使用体验**：持续跟踪真机问题；优化截屏识别的触发时机与成功率（识别失败兜底、历史截图再识别等）
4. **找华为优化闪控球的使用体验**：闪控球希望支持**可收起**（收入侧边条），目前 API 无此能力（贴边为系统强制、收起形态由系统 UI 决定），需向华为反馈推动

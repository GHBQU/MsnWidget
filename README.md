# MsnWidget · macOS 原生悬浮小组件


[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](https://github.com/the-shop/mitnc/blob/main/LICENSE)

一个使用 **SwiftUI + AppKit 混合开发**的原生 macOS 桌面应用，模拟 Windows 11 的 Mica（云母）材质悬浮面板。
最低支持 **macOS 13 Ventura**。**不使用任何网页实现，不嵌入任何浏览器内核**，所有渲染均由 macOS 原生控件完成。

---

## 功能总览

- **无边框悬浮置顶 NSPanel**：停靠屏幕右侧、占满高度、跨 Space 悬浮、可拖拽。
- **Mica 磨砂材质**：`NSVisualEffectView` vibrancy 模拟云母；浅色 / 深色模式自动适配，切换时实时刷新。
- **两大视图 + 侧边栏**
  - **小组件**视图：股票卡片（大盘 + 个股）、热点资讯卡片、游戏卡片、天气预报卡片。
  - **探索**视图：MSN 新闻信息流，**无限滚动**，向下滑动自动拉取追加 MSN 源真实新闻。
  - 侧边栏提供【小组件 / 探索】切换；底部齿轮图标唤起**设置面板**。
- **设置面板**：保留「探索」「悬停时打开」开关（UI 展示 + 切换动画，无系统底层对接）；
  「了解详细信息 / 提供反馈 / 使用条款 / 消费者健康隐私 / 隐私声明」点击一律用 `NSWorkspace`
  唤起默认浏览器打开 `https://www.bilibili.com/video/BV1GJ411x7h7/`。
- **移除「新外观」按钮**：界面上完全不渲染该控件。
- **真实数据**：新闻、图片、天气、股票、游戏均通过 `URLSession` 拉取 **MSN / Microsoft Start
  公开网络接口**，无硬编码占位文本；只使用原生 `URLSession`，不使用 `WebView`。

---

## 目录结构

```
MsnWidget/
├── MsnWidget.xcodeproj/            # Xcode 工程
├── MsnWidget/
│   ├── App/
│   │   ├── main.swift              # 纯 AppKit 启动入口（无 Storyboard）
│   │   ├── AppDelegate.swift       # 应用生命周期，创建悬浮 NSPanel
│   │   └── PanelController.swift   # 无边框悬浮 NSPanel 的创建/定位/拖拽
│   ├── Theme/
│   │   └── ThemeManager.swift      # 监听系统外观，驱动明/暗主题实时刷新
│   ├── Views/
│   │   ├── MainView.swift          # 根视图、侧边栏、视图切换
│   │   ├── WidgetsView.swift       # 小组件视图（卡片装配）
│   │   ├── ExploreView.swift       # 探索视图（无限滚动信息流）
│   │   ├── SettingsView.swift      # 设置面板
│   │   ├── Components/
│   │   │   ├── MicaEffectView.swift    # NSVisualEffectView 磨砂（云母）
│   │   │   ├── RemoteImageView.swift   # 原生异步图片加载 + 缓存
│   │   │   ├── WindowDragArea.swift    # 无边框窗口拖拽
│   │   │   └── URLOpener.swift         # NSWorkspace 打开链接
│   │   └── Widgets/
│   │       ├── StockCard.swift
│   │       ├── NewsCard.swift
│   │       ├── GameCard.swift
│   │       └── WeatherCard.swift
│   ├── ViewModels/
│   │   ├── WidgetsViewModel.swift  # 小组件数据仓库
│   │   └── ExploreViewModel.swift  # 信息流分页/无限滚动
│   ├── Models/                     # 新闻/股票/天气/游戏 数据模型
│   ├── Networking/
│   │   ├── APIClient.swift         # URLSession 统一封装
│   │   ├── MSNService.swift        # 新闻 RSS/JSON 拉取与解析
│   │   ├── StockService.swift      # 股票行情
│   │   ├── WeatherService.swift    # 天气
│   │   └── GameService.swift       # 游戏
│   ├── Resources/Assets.xcassets/
│   └── Info.plist
├── build-cli.sh                    # 备用命令行构建脚本
└── generate_pbxproj.py             # 工程文件生成脚本（可忽略）
```

---

## 构建与运行

### 方式一：Xcode（推荐）

1. 打开 `MsnWidget/MsnWidget.xcodeproj`。
2. 选择 `MsnWidget` scheme，运行目标选择 **My Mac**。
3. 点击 `Run`。

> 工程部署目标为 macOS 13.0；Swift 版本 5.0；未启用 App Sandbox / Hardened Runtime，
> 因此本地可直接运行与联网，无需开发者账号（使用 `-` 临时签名）。

### 方式二：命令行（备选）

```bash
cd MsnWidget
bash build-cli.sh
open build-cli/MsnWidget.app
```

> `build-cli.sh` 会自动替换 Info.plist 中的构建变量占位符、赋予可执行权限，并对 `.app` 做
> **ad-hoc 签名**，因此可被 macOS 正常打开（不会提示「已损坏或不完整」）。若在 Apple Silicon
> 上使用 CLI 版本，请改用 Xcode 构建以自动产出 arm64 原生二进制；Xcode 也自动处理签名。

---

## 数据源说明（重要）

所有数据均通过原生 `URLSession`（async/await）请求，在独立的 `Networking` 层做解码与容错，
未使用任何 WebView，也未硬编码新闻 / 行情 / 天气的占位文案。**数据优先取 MSN 公开接口，取不到时
回退到其它*真实、实时*的公开数据源**，确保界面始终有真实内容可展示：

| 数据        | 优先接口（MSN）                                      | 回退接口（真实公开数据） |
|-------------|------------------------------------------------------|--------------------------|
| 新闻（探索信息流/热点） | `https://www.msn.com/zh-cn/feeds/msn_channel_*.rss` 等 MSN 公开频道 RSS（系统 `XMLParser` 解析） | 网易新闻公开 touch 接口 `https://3g.163.com/touch/reconstruct/article/list/BBM54PGAwangning/...`（真实标题/摘要/来源/**缩略图**，分页无限滚动） |
| 图片        | MSN 图床 URL（`RemoteImageView` 原生异步加载并缓存） | 网易 `imgsrc` 缩略图（http→https，原生加载） |
| 股票        | `https://assets.msn.com/service/Finance/Quotes?...`  | 新浪财经公开行情 `https://hq.sinajs.cn/list=...`（真实 A 股指数/个股/**纽约黄金**/**美元人民币**：上证/深证/创业板/贵州茅台/黄金/USDCNY） |
| 天气        | `https://api.msn.com/weather/v1.0/forecast?...`      | 免费公开天气 `https://api.open-meteo.com/v1/forecast?...`（真实实时温度+分时预报） |
| 游戏        | `https://www.msn.com/zh-cn/games/feed`               | Steam 实时热门榜 `ISteamChartsService/GetGamesByConcurrentPlayers` + 官方头图 `cdn.cloudflare.steamstatic.com/steam/apps/{appid}/header.jpg`（真实游戏封面） |

> ⚠️ **为什么要有回退**：MSN 的行情 / 天气 / 部分内容接口在**特定地区或未带令牌**时会返回 401 / 404
> （鉴权校验），且 `www.msn.com` 的 RSS 路径现多已改造成前端 SPA（返回 HTML 壳）。为坚守
> 「真实在线数据、不伪造占位文本」的初衷，代码在 MSN 首次尝试失败后自动回退到上述真实公开源。
> 若你的网络下 MSN 接口可用，则会优先展示 MSN 内容。可在真实前端抓包获取对应 `apikey` 或按市场
> 调整 `region` 参数以强制走 MSN。

---

## 关键技术点

- **Mica / 云母材质**：`MicaEffectView` 封装 `NSVisualEffectView`（`material = .underWindowBackground`，
  `blendingMode = .withinWindow`），叠加极薄系统背景色实现明暗两套外观的磨砂卡片；再叠加圆角与阴影。
- **主题实时刷新**：`ThemeManager` 通过 **KVO 监听 `NSApp.effectiveAppearance`**（官方推荐方式）广播
  `@Published isDarkMode`，驱动全部卡片配色与窗口外观，浅色/深色一键切换即时生效。
- **无边框悬浮面板**：`NSPanel` 样式 `.borderless + .fullSizeContentView + .nonactivatingPanel`，
  `level = .floating`，`collectionBehavior` 覆盖所有 Space，透明背景 + 自绘圆角/阴影；
  顶边 `WindowDragArea` 触发 `performDrag` 实现拖拽。
- **无限滚动**：`ExploreView` 用 `LazyVStack` + 最后一个 item 的 `.onAppear` 触发 `loadMore`，
  由 `ExploreViewModel` 对多频道每页聚合去重，实现持续追加。

## 平台约束

本应用**仅面向 macOS**，不使用任何 Win32 API / Linux / Windows 兼容层；不含浏览器内核。

## 许可证

本项目采用 [MIT + NO CLAUDE License (MITNC-1.0)](./LICENSE) 许可协议（SPDX: `LicenseRef-MITNC-1.0`）。


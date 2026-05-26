# MenuMate · 产品需求文档（PRD v1.0）

| 字段 | 值 |
|---|---|
| 产品名 | MenuMate（菜单伙伴） |
| Bundle ID | `io.github.2258093686.MenuMate` |
| 仓库 | https://github.com/2258093686/AI-vibe-coding |
| 文档版本 | v1.0（MVP） |
| 日期 | 2026-05-23 |
| 目标平台 | macOS 26 Tahoe 及以上，仅 Apple Silicon (arm64) |
| 技术栈 | Swift + SwiftUI（`MenuBarExtra`）、SwiftData/Core Data + SQLite |
| 分发 | GitHub Releases（DMG，**不做 Apple 签名/公证**），README 提供 Gatekeeper 绕过教程 |
| 商业模式 | 免费开源 + GitHub Sponsors / 爱发电 赞助入口 |
| 语言 | 仅简体中文（v1.0） |

---

## 1. 产品定位

一款 macOS **菜单栏常驻**小工具，整合两项高频实用功能：

1. **剪贴板历史**：记录用户的复制内容（文本/图片/文件/富文本），支持搜索、收藏、快速粘贴。
2. **实时网速显示**：菜单栏图标位置直接显示当前上下行速率；下拉面板提供详细统计。

**核心价值**：一个 App 覆盖"信息中转"和"网络状态感知"两类高频菜单栏需求，免去用户同时安装多个工具。

---

## 2. 目标用户

- macOS 26 Tahoe 用户（Apple Silicon）
- 中文开发者 / 设计师 / 数字工作者，对效率工具有需求
- 接受开源工具、能完成 README 里的 Gatekeeper 绕过步骤

---

## 3. 整体架构概览

```
┌─────────────────────────────────────────────────────────────┐
│                    MenuMate.app (LSUIElement = false)        │
│                                                              │
│  ┌──────────────────┐    ┌──────────────────────────────┐  │
│  │  Menu Bar Layer   │    │   Main Window (Dock 入口)     │  │
│  │  (MenuBarExtra)  │    │   - Settings                  │  │
│  │  - 网速文字渲染   │    │   - About                     │  │
│  │  - 下拉面板:      │    └──────────────────────────────┘  │
│  │    · 剪贴板列表   │                                       │
│  │    · 网速详情     │    ┌──────────────────────────────┐  │
│  │    · 折线图       │    │   Hotkey Service (全局快捷键) │  │
│  │    · 公网IP/SSID  │    │   ⌘⌥V → 召唤剪贴板搜索面板    │  │
│  └────────┬─────────┘    └──────────────┬───────────────┘  │
│           │                              │                  │
│  ┌────────▼──────────────────────────────▼───────────────┐ │
│  │              Domain / Service Layer                    │ │
│  │  ┌────────────────────┐  ┌──────────────────────────┐ │ │
│  │  │ ClipboardService   │  │ NetworkMonitorService    │ │ │
│  │  │ - NSPasteboard 轮询│  │ - sysctl/SCNetwork       │ │ │
│  │  │ - 去重/黑名单/敏感 │  │ - 接口选择/速率计算       │ │ │
│  │  │ - 多类型持久化      │  │ - EMA 平滑                │ │ │
│  │  └────────┬───────────┘  └───────────┬──────────────┘ │ │
│  │           │                          │                │ │
│  │  ┌────────▼──────────────────────────▼──────────────┐ │ │
│  │  │           Persistence (SQLite)                    │ │ │
│  │  │  - clipboard_items, traffic_minutes, settings...  │ │ │
│  │  └───────────────────────────────────────────────────┘ │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

App 生命周期：常驻进程，前台运行；菜单栏图标始终显示，Dock 图标可见（点击 = 打开设置窗口）。

---

## 4. 功能模块详述

### 4.1 剪贴板历史模块

#### 4.1.1 采集

- 采集方式：轮询 `NSPasteboard.general.changeCount`（间隔 0.5s）
- 支持的内容类型（按优先级匹配）：
  1. **图片**：`NSPasteboard.PasteboardType.png/tiff` → 落盘为 PNG
  2. **文件路径**：`NSPasteboard.PasteboardType.fileURL` → 记录文件名 + 完整路径
  3. **富文本**：`rtf`/`html` → 保留原始数据 + 提取纯文本预览
  4. **纯文本**：`string`
- **来源 App 识别**：通过 `NSWorkspace.shared.frontmostApplication` 在采集瞬间记录 bundle identifier + 图标。

#### 4.1.2 过滤规则（按顺序判断）

| 顺序 | 规则 | 行为 |
|---|---|---|
| 1 | 内容大小 > 单条上限（默认 10 MB，可配） | 丢弃，不记录 |
| 2 | 含 `org.nspasteboard.ConcealedType` 等敏感标记，且"忽略敏感"开关开（默认开） | 丢弃 |
| 3 | 来源 App 在黑名单中 | 丢弃 |
| 4 | 内容与最新一条完全相同 | 不新增，仅更新原条目 `last_copied_at` 和 `copy_count += 1`，并置顶 |
| 5 | 否则 | 新增一条 |

**默认黑名单**：`com.apple.Terminal`、`com.googlecode.iterm2`、`com.agilebits.onepassword7`、`com.bitwarden.desktop`、`com.apple.keychainaccess`。用户可在设置里增删。

#### 4.1.3 容量与淘汰

- 上限按**条数**（默认 500，可配 50–5000）
- 超出时按 `last_copied_at` 升序删除最旧条目
- **收藏（置顶）条目不计入淘汰**，永久保留直到用户手动取消
- 图片条目删除时，需级联删除文件系统中的原图和缩略图

#### 4.1.4 持久化

- **是否落盘**：可配，默认**开**（关闭 = 关 App 后清空）
- **明文 SQLite**，位于 `~/Library/Application Support/MenuMate/menumate.db`
- 图片原图存 `~/Library/Application Support/MenuMate/images/<uuid>.png`
- 缩略图（≤200KB JPEG，最长边 256px）以 BLOB 存入 SQLite

#### 4.1.5 召唤入口

| 入口 | 行为 |
|---|---|
| 点击菜单栏图标 | 展开下拉面板（含剪贴板列表 + 网速详情，见 4.3） |
| 全局快捷键（默认 `⌘⌥V`，可改） | 弹出独立的剪贴板搜索面板（屏幕中央，仅显示历史列表 + 搜索框） |

#### 4.1.6 面板内 UI 与交互

下拉面板 / 独立面板内的剪贴板区均包含：

- **顶部搜索框**：模糊匹配纯文本预览，输入即时过滤
- **类型 Tab**：全部 / 文本 / 图片 / 文件 / 富文本（5 个 tab）
- **列表项**显示：
  - 类型图标 + 来源 App 图标
  - 纯文本预览（最多 2 行）或图片缩略图
  - 时间相对值（"3 分钟前"）
  - 收藏星标按钮、删除按钮（hover 显示）
- **右侧预览区**（hover 或选中触发）：纯文本/富文本完整内容、图片大图、文件信息
- **键盘交互**：
  - ↑↓ 选中、Enter 写回剪贴板并关闭面板
  - **⌘1–⌘9** 直接选中并粘贴当前列表的第 1–9 条
  - Esc 关闭面板
  - ⌘F 聚焦搜索框
- **粘贴语义**：选中条目仅**写回系统剪贴板**，由用户自行 ⌘V（不模拟键盘事件，不需要辅助功能权限）
- **失效文件条目**：`fileURL` 类型条目，每次面板打开时检查文件是否存在；不存在时灰显并显示 "文件不存在"，仍可写回剪贴板（路径可能在他处被需要）
- **底部操作**：搜索结果数、"清空全部历史"按钮（弹二次确认）、"导出"按钮（导出 JSON 到用户选择目录）

#### 4.1.7 收藏与导出

- **收藏（置顶）**：单条目右上角星标，置顶条目固定在列表最上方，按收藏时间倒序，独立于普通条目的 500 条上限
- **导出**：导出全部历史（含收藏）为单个 JSON 文件；图片条目以 base64 内嵌或单独导出到子目录（架构师选择，建议后者）

---

### 4.2 网速监控模块

#### 4.2.1 数据采集

- 使用 `sysctl(CTL_NET, ...)` 或 `getifaddrs` 读取每个网络接口的累计字节数（`if_data.ifi_ibytes / ifi_obytes`）
- 采样间隔：用户可配 **1 / 2 / 5 秒**，默认 1 秒
- **平滑算法**：EMA（指数移动平均），α = 0.3，应用于显示值；底层原始累计值仍精确记录
- **电池模式**："低电量模式"开关默认关；开启后当电池电量 ≤ 20% 且未接电源时，自动降到 5 秒采样

#### 4.2.2 接口选择策略

设置项 "监控接口" 三选一：

1. **默认路由跟随**（默认）：通过 `SCNetworkReachability` 或路由表识别当前用于外网的接口；环境变化（切 Wi-Fi、连接 VPN）时自动切换
2. **所有物理接口求和**：枚举 `en*` 等物理接口，速率相加
3. **手动选择**：在设置里勾选具体接口（多选）

**VPN 流量开关**（默认开）：决定是否将 `utun*` 接口纳入统计。

- 若 (1) 默认路由跟随：开关开 = 默认路由是 utun 时正常显示；开关关 = 默认路由是 utun 时回退到底层物理接口
- 若 (2) 求和：开关决定 `utun*` 是否参与求和
- `lo0`、`bridge*` 永远不计入

#### 4.2.3 菜单栏显示

- **两行小字**布局：
  - 第一行：`↑ <上行速率>`
  - 第二行：`↓ <下行速率>`
- **字体**：等宽数字（SF Mono 或 Menlo），字号 10pt，颜色跟随系统（暗色/亮色）
- **单位**：自动跳档十进制（B/s → KB/s → MB/s → GB/s，1000 进制），保留 1 位小数；当值 < 1 KB/s 时显示 `0 KB/s`
- **Mbps 切换**：设置项 "单位制" 可切到 "Mbps"（按位计算：bytes × 8 / 1,000,000）

#### 4.2.4 累计流量统计

- **当日**：自然日，本机时区，每天 00:00 重置
- **本月**：滚动 30 天窗口
- **存储**：每分钟将累计字节增量落盘到 `traffic_minutes` 表；当日/本月数值按需聚合查询
- **限制**：App 未运行时段的流量**不计入**；UI 在累计流量区域底部显示小字 "仅统计 App 运行时段"

#### 4.2.5 下拉面板"网速详情"区

按从上到下顺序：

| 块 | 内容 |
|---|---|
| 实时速率 | 大字号 ↑ 当前上行 / ↓ 当前下行 |
| 折线图 | 最近 60 秒 上下行速率，双折线，宽约 240pt × 高 60pt |
| 累计流量 | 今日 ↑/↓、本月 ↑/↓（共 4 个数字） |
| 网络信息 | 公网 IP、本地 IP、网关 IP、Wi-Fi SSID + 信号强度（dBm） |

- **公网 IP 刷新**：仅在每次打开菜单栏面板时触发一次；按 `api.ipify.org → ifconfig.me → ip.sb` 顺序回退，5 秒总超时；失败显示 "获取失败"
- **SSID 读取**：需要**位置权限**（macOS 14+ Apple 限制）；未授权时该字段显示 "需要位置权限" 并提供跳转系统设置的链接
- **本地 IP / 网关**：用 `getifaddrs` 和路由表查询，无需联网

---

### 4.3 菜单栏组织 & 下拉面板布局

**设置项 "菜单栏模式"**（用户可配）：

| 模式 | 行为 |
|---|---|
| **整合**（默认） | 单个菜单栏 item，图标位置显示两行网速文字；点击下拉面板包含 [网速详情区] + [剪贴板列表区]，可折叠切换 |
| **分离** | 两个独立菜单栏 item：A 仅显示网速文字（点击下拉只有网速详情）；B 显示剪贴板图标（点击下拉只有剪贴板列表） |

切换模式需提示 "建议重启 App 后生效"（或在运行时动态重建 `MenuBarExtra`，由架构师决定）。

---

### 4.4 设置与关于（主窗口）

通过 Dock 图标点击 或 菜单栏面板底部 "设置" 按钮 打开。SwiftUI `Settings` 场景，分以下 Tab：

1. **通用**
   - 开机自启（默认关，使用 `SMAppService`）
   - 菜单栏模式：整合 / 分离
   - 语言：简体中文（v1.0 仅此一项，留可扩展位）

2. **剪贴板**
   - 是否落盘（默认开）
   - 历史上限条数（默认 500）
   - 单条大小上限（默认 10 MB）
   - 忽略密码管理器内容（默认开）
   - App 黑名单（展示默认列表 + 用户增删 UI）
   - 全局快捷键（默认 `⌘⌥V`，可改，需检查冲突）

3. **网速**
   - 采样间隔（1/2/5 秒，默认 1）
   - EMA 平滑（开关，默认开）
   - 单位制（自动跳档 / Mbps）
   - 监控接口（默认路由 / 求和 / 手动）
   - VPN 流量计入（默认开）
   - 低电量模式（默认关）

4. **关于**
   - 版本号、Build 号
   - GitHub 仓库链接
   - 赞助入口（GitHub Sponsors、爱发电）
   - "检查更新" 按钮
   - 许可证

---

### 4.5 自更新

- **启动检查**：App 启动 30 秒后异步请求 `https://api.github.com/repos/2258093686/AI-vibe-coding/releases/latest`，比较版本号
- 若有新版，在菜单栏面板顶部显示一条小提示横幅 "有新版本可用 → 跳转下载"，点击打开浏览器到 Releases 页
- 设置 → 关于 → "检查更新" 按钮可手动触发同上流程
- **不自动下载、不自动安装**

---

## 5. 数据模型（SQLite）

```sql
-- 剪贴板条目
CREATE TABLE clipboard_items (
  id              TEXT PRIMARY KEY,           -- UUID
  type            TEXT NOT NULL,              -- 'text' | 'image' | 'file' | 'rich_text'
  preview_text    TEXT,                       -- 纯文本预览（≤500 字符）
  full_text       TEXT,                       -- 纯文本全文（仅 text/rich_text）
  rich_data_path  TEXT,                       -- 富文本原始数据路径（RTF/HTML），可空
  image_path      TEXT,                       -- 原图路径，仅 image
  thumbnail_blob  BLOB,                       -- 缩略图 JPEG ≤200KB，仅 image
  file_name       TEXT,                       -- 文件名，仅 file
  file_path       TEXT,                       -- 完整路径，仅 file
  source_bundle_id TEXT,                      -- 来源 App bundle id
  source_app_name TEXT,                       -- 来源 App 显示名
  byte_size       INTEGER NOT NULL,           -- 原始内容字节数
  copy_count      INTEGER NOT NULL DEFAULT 1, -- 复制次数
  is_pinned       INTEGER NOT NULL DEFAULT 0, -- 是否收藏置顶
  created_at      INTEGER NOT NULL,           -- Unix 时间戳（秒）
  last_copied_at  INTEGER NOT NULL
);
CREATE INDEX idx_clip_last_copied ON clipboard_items(last_copied_at DESC);
CREATE INDEX idx_clip_pinned      ON clipboard_items(is_pinned, last_copied_at DESC);
CREATE INDEX idx_clip_type        ON clipboard_items(type, last_copied_at DESC);

-- 流量分钟级累计（用于聚合"今日"和"本月滚动 30 天"）
CREATE TABLE traffic_minutes (
  ts_minute   INTEGER PRIMARY KEY,    -- Unix 时间戳，取整到分钟
  rx_bytes    INTEGER NOT NULL,       -- 本分钟内的下行增量字节
  tx_bytes    INTEGER NOT NULL        -- 本分钟内的上行增量字节
);
-- 自动清理：保留最近 35 天即可（覆盖滚动 30 天 + 余量）

-- App 黑名单（来源 App）
CREATE TABLE app_blacklist (
  bundle_id   TEXT PRIMARY KEY,
  added_at    INTEGER NOT NULL,
  is_default  INTEGER NOT NULL DEFAULT 0
);

-- 用户设置（KV 表，简单方便）
CREATE TABLE settings (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
```

---

## 6. 系统集成与权限

| 项 | 说明 |
|---|---|
| **App Sandbox** | **关闭**（GitHub 分发，不上架） |
| **辅助功能权限** | 不需要（粘贴仅写回剪贴板，不模拟键盘） |
| **位置权限** | 仅在用户启用 Wi-Fi SSID 显示时申请；未授权时优雅降级 |
| **网络权限** | 公网 IP 查询；macOS 不需要显式授权 |
| **`LSUIElement`** | `false`（有 Dock 图标） |
| **`SMAppService`** | 用于开机自启注册 |
| **TCC 弹窗时机** | 仅在功能首次被触发时弹（懒加载） |

**首次启动引导**：单步欢迎页 + 简要说明 + "前往 GitHub" 链接 + "开始使用" 按钮。不弹任何权限框（按需触发）。

---

## 7. 非功能需求

### 7.1 性能预算

| 指标 | 目标 |
|---|---|
| 内存占用（无图片历史） | < 80 MB |
| 内存占用（500 条含 100 张图） | < 250 MB |
| 闲置 CPU 占用（菜单栏更新） | 平均 < 1% |
| 菜单栏面板打开延迟 | < 100ms |
| 剪贴板写入到列表刷新 | < 1s |
| 网速文字刷新抖动 | 视觉上不晃（EMA 平滑后） |

### 7.2 安全与隐私

- 历史数据明文存储于用户主目录 `~/Library/Application Support/MenuMate/`，依赖 macOS 用户隔离
- **不上传任何用户数据**（公网 IP 查询除外，且仅请求 IP 不携带其他信息）
- **MVP 不接入任何遥测/崩溃上报**；v1.1 计划接入 Sentry（可选 opt-in，首次启动询问）

### 7.3 可观测性

- 写入本地日志：`~/Library/Logs/MenuMate/menumate.log`（每日轮转，保留 7 天）
- 日志级别：Info / Warn / Error，DEBUG 仅在 debug build
- 关于页提供"打开日志目录"快捷入口（便于用户提 issue 时附日志）

### 7.4 国际化

- v1.0 仅简体中文，所有文案放 `Localizable.strings`，便于后续加英文
- 时间显示用 `RelativeDateTimeFormatter`，跟随系统

---

## 8. UI / 视觉规范（要点）

- 全 SwiftUI 原生组件，跟随 macOS 26 系统外观（明暗自适应、强调色跟随系统）
- 不引入第三方 UI 库
- 图标资源：菜单栏单色模板图标（`isTemplate = true`），适配明暗
- App 主图标：v1.0 用占位图（设计师后补），SVG 源文件入仓
- 字体：系统默认 + 等宽数字（菜单栏文字处使用）

---

## 9. 分发与发布

- 分发包：通用 DMG（仅 arm64），命名 `MenuMate-<version>-arm64.dmg`
- **不签名、不公证**；DMG 内附 README.txt 提示 Gatekeeper 绕过步骤
- GitHub Actions CI：tag 触发自动 build → 产出 DMG → 上传 Release
- 版本号语义：SemVer `MAJOR.MINOR.PATCH`
- 仓库结构（建议）：
  ```
  /MenuMate/                 # Xcode 工程
  /MenuMate/Sources/
  /MenuMateTests/
  /docs/                     # PRD、设计稿、需求澄清记录
  /.github/workflows/
  README.md                  # 含安装、Gatekeeper 绕过、截图
  LICENSE                    # 建议 MIT
  ```

---

## 10. MVP 范围（v1.0）

**全部包含**：以上 1-9 章所述全部功能。

**明确不在 v1.0**：

- 自动模拟 ⌘V 粘贴到前台 App（v1.1 候选）
- 按 App 分流量统计
- Sparkle 自动安装更新
- 多设备同步 / iCloud
- 英文及其他语言
- 崩溃 / 使用数据上报
- 加密落盘
- Apple Sign + 公证

---

## 11. 风险与待定项

| 编号 | 风险 / 待定 | 说明 |
|---|---|---|
| R1 | 未签名分发的用户上手成本 | README 教程要做得非常清晰；可能流失新手用户 |
| R2 | 富文本格式还原边界 | 不同 App 写入剪贴板的富文本结构差异大，粘贴到第三方 App 还原效果可能参差 |
| R3 | 菜单栏文字宽度抖动 | 即使等宽字体，数字位数变化仍会让宽度跳；可考虑预留固定宽度容器 |
| R4 | SCNetworkReachability 在 macOS 26 是否标记 deprecated | 待架构师调研，可能改用 `NWPathMonitor` |
| R5 | 选 (c) "用户可配菜单栏模式" 需要支持运行时重建 `MenuBarExtra` | SwiftUI 的 `MenuBarExtra` 动态增减实现细节由架构师确认 |
| R6 | 图片体积控制 | 即便单条 10MB 上限，500 条历史最坏 5GB；建议在容量接近上限时给用户提示 |
| TBD1 | App 主图标设计 | 暂用占位图，后续设计师补 |
| TBD2 | 黑名单是否预置浏览器无痕窗口识别 | 浏览器无痕模式 bundle id 与正常模式相同，技术上无法仅靠 bundle id 区分；v1.0 不支持 |

---

## 12. 验收标准（节选）

- [ ] App 安装后在菜单栏出现，能持续显示网速且 5 分钟内无明显抖动
- [ ] 复制纯文本/图片/文件/富文本各一次，均能在历史中找到并正确还原
- [ ] 全局快捷键 `⌘⌥V` 唤起搜索面板；`⌘1-9` 能粘贴对应条目
- [ ] 在 1Password 等密码管理器中复制密码，历史中**不应**出现该条目（默认配置下）
- [ ] 切换 Wi-Fi / 连接 VPN，网速接口自动跟随，无重复计数
- [ ] 当日累计流量在 23:59 → 00:00 时段正确归零
- [ ] 历史超过 500 条时，最旧的非收藏条目被淘汰；收藏条目保留
- [ ] 重启 Mac 后，剪贴板历史完整保留（在落盘开关为开的前提下）
- [ ] 关闭 App 后再打开，累计流量统计不丢失
- [ ] 设置变更（如采样间隔、监控接口）立即生效，无需重启 App（菜单栏模式变更除外）

---

文档完。架构师可据此进行模块拆分、依赖选型（建议保持零第三方运行时依赖，开发期工具如 SwiftLint 不受限）和排期评估。

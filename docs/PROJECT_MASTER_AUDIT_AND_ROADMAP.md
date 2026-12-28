# Wi-Fi Security Guardian — 全项目深度审计、架构蓝图与产品演进总控文档

> **文档定位（Single Source of Truth）**：本文件是 `Wi-Fi Security Guardian`（`Moblie-fyp`）的**全仓工程审计报告 + 架构重构蓝图 + 普通人 UX 指南 + 竞品调研与纯移动端演进路线图**（*注：已按用户决策放弃 Web/网站端，100% 聚焦独立离线移动 App*）。  
> **适用场景**：后续任何新对话、代码重构、Bug 修复、功能扩展、答辩准备或准备上架 Google Play / App Store / Web 伴生站点时，直接引用本文件即可掌握全项目上下文。  
> **审计时间**：2026-12-25（由 4 路专业审计 Agent 逐文件/逐函数交叉验证 + 全网竞品调研生成）  
> **主仓库路径**：`c:\Users\Ivan\Downloads\FYP - Phone Edition\Moblie-fyp`（注：同工作区 `d:\Downloads\FYP2` 为早期 FYP 1 Python FastAPI + Scapy 桌面原型，共 357 行，与本 Flutter 移动仓库无共享代码）。

---

## 目录
1. [项目全景地图与代码健康度](#1-项目全景地图与代码健康度)
2. [逐模块、逐函数交叉验证问题总表（Bug / 漏洞 / 体验缺陷）](#2-逐模块逐函数交叉验证问题总表)
3. [Ponytail 精简审计：什么不需要、什么该删减或合并](#3-ponytail-精简审计什么不需要什么该删减或合并)
4. [普通人可用性审查与 UX 重构方案（对标业界顶尖家庭 App）](#4-普通人可用性审查与-ux-重构方案)
5. [面向未来的模块化架构重构蓝图（方便加功能与长期维护）](#5-面向未来的模块化架构重构蓝图)
6. [全网同类 App & 网站竞品调研：值得加什么 vs 绝对不要加什么](#6-全网同类-app--网站竞品调研值得加什么-vs-绝对不要加什么)
7. [网站 / Web 伴生平台规划与系统强化方案](#7-网站--web-伴生平台规划与系统强化方案)
8. [分阶段执行路线图与商店上架核查清单](#8-分阶段执行路线图与商店上架核查清单)

---

## 1. 项目全景地图与代码健康度

### 1.1 精确代码资产盘点
| 层级 | 文件数 | 总行数 | 核心内容 | 当前健康度 |
| :--- | :---: | :---: | :--- | :---: |
| **Flutter / Dart 生产代码 (`lib/`)** | 30 | **15,143** | Models (2), Services (15), Screens (10), Widgets (3), `main.dart` | 🟡 功能全，但存在 4 个 God-File 与 `dart:io` 强耦合 |
| **Android 原生层 (`android/`)** | 3 | **818** | `MainActivity.kt` (496L), `WifiWatchdogJobService.kt` (269L), `AndroidManifest.xml` (53L) | 🔴 缺少 Gradle 文件（CI 靠 `flutter create --overwrite` 临时生成） |
| **iOS (`ios/`) & Web (`web/`)** | 1 / 0 | 55 / 0 | 仅剩孤立 `ios/Runner/Info.plist`；无 `web/` 目录 | 🔴 不可直接构建 iOS 或 Flutter Web |
| **自动化测试 (`test/`)** | 1 | **863** | `test/smoke_test.dart`（4 个大型测试块） | 🟡 覆盖核心算法，但缺窄屏/隔离/原生/异常覆盖 |
| **AI 训练与资产 (`ml/`, `assets/`)** | 2 | 378 + 25.2 KB | `train_local_ai_colab.ipynb` (v2.0), `iot_ai_forest.json` (32 树) | 🟡 推理极快离线，但训练分布存在 2 处真实捷径漏洞 |
| **CI/CD & 文档** | 9+ | — | `build_apk.yml`, `README.md`, `PRIVACY_POLICY.md`, `docs/fyp2_report/01..06` | 🟡 自动化完整，但 Release 仍为 Debug 签名且用 `com.example.*` |

### 1.2 系统端到端数据流架构

```mermaid
flowchart TD
    UI["Presentation Layer (10 Screens + 3 Widgets)<br/>Dashboard / ScanSummary / DeviceDetail / Expert / Camera / Port / Ping / Anomaly"]
    State["Singleton State (AppSettingsService + HistoryService)<br/>⚠️ 同步磁盘 I/O，无统一 ScanController"]
    Engine["Core Scan & Audit Services<br/>ScannerService -> LanIdentityService -> VendorLookup / Scoring / Anomaly / Gateway / Camera"]
    AI["LocalAiForest (32-Tree Pure-Dart RF v2.0 + Tree-Path XAI)<br/>assets/models/iot_ai_forest.json (25.2 KB)"]
    Bridge["AndroidLanBridge (MethodChannel: wifi_guardian/lan)"]
    Native["Android Native Kotlin<br/>MainActivity.kt (MulticastLock, NSD, ICMP/UDP, L2 ARP Oracle)<br/>WifiWatchdogJobService.kt (6h JobScheduler)"]
    Export["ReportExportService (Markdown / HTML / JSON / CSV)"]

    UI <--> State
    UI --> Engine
    Engine --> AI
    Engine --> Bridge
    Bridge <--> Native
    Engine --> Export
```

### 1.3 全仓核心文件速查索引（按代码行数降序）
| 文件路径 | 行数 | 当前职责 | 架构诊断 |
| :--- | ---: | :--- | :--- |
| `lib/ui/screens/dashboard_screen.dart` | **2,321** | 主页、AppBar、同意弹窗、扫描状态机、ETA 定时器、Demo、Watchdog、Gateway 弹窗、改名、14 项筛选、设备列表 | **第一大 God-File**（占全部 UI 29%），亟需拆出 `ScanController` 与子组件 |
| `lib/services/lan_identity_service.dart` | **1,311** | DNS-PTR, mDNS, SSDP/UPnP XML, NetBIOS, Eureka, HTTP Title, TLS 证书, Ping, ARP, 6 种 IoT 广播 | **第二大 God-File**，12 种协议混在静态类里，难以单测与插拔 |
| `lib/services/scanner_service.dart` | **1,307** | 5 阶段扫描器、端口字典、Banner 抓取、ETA 估算、253 行 Demo 假数据 | **第三大 God-File**，需拆出 `PortCatalog` + `DemoFixture` |
| `lib/ui/screens/device_detail_screen.dart` | **1,142** | 设备详情、信任/改名/复检、专家诊断、端口表、227 行离线 Q&A 文案 | 过大；含未翻译专家区块与重复改名弹窗 |
| `lib/services/vulnerability_db.dart` | **902** | 23 个端口的中英双语漏洞库、CVSS/CWE/OWASP 与修复步骤 | 纯静态知识库，应外置为 `assets/knowledge/ports_and_vulns.json` |
| `lib/ui/screens/expert_dashboard_view.dart` | 873 | 专家 HUD、引擎参数滑块、内联 CSV 生成、4 个诊断入口、资产表 | 中文模式下 >80% 仍为英文；内联 CSV 应回迁至 `ReportExportService` |
| `test/smoke_test.dart` | 863 | 单元 + 回归 + 单一 540dp Widget 冒烟测试 | 需按领域拆分为独立测试文件，补 360dp、Demo 隔离与异常恢复测试 |
| `lib/ui/screens/custom_port_scan_screen.dart` | 647 | 自定义端口扫描 + Banner 抓取 | 直接在 Widget `State` 里写 `dart:io` `Socket.connect` |
| `lib/ui/screens/scan_summary_screen.dart` | 606 | 扫描总结页、分类统计、Top 3 修复、防蹭网 Diff | 重复了 `DashboardScreen` 的重算分/信任全部/排序逻辑 |
| `lib/ui/widgets/vulnerability_card.dart` | 518 | 漏洞卡片、家庭比喻、可勾选修复步骤 | 缺 `isDemoMode` 护栏（Demo 勾选会写入真实磁盘）；用 `RichText` 忽略系统字号 |
| `android/.../MainActivity.kt` | 496 | MethodChannel 路由、NSD 队列、MulticastLock、72 线程池 ICMP/UDP/ARP 探测、JobScheduler | `activeNsdListeners` 线程竞态；与 Watchdog 重复探针代码 |
| `lib/ui/screens/hidden_camera_screen.dart` | 471 | 摄像头与隐私排查页 | 深度探测无取消令牌；云摄像头 `Port 0` 展示异常 |
| `lib/ui/screens/anomaly_detection_screen.dart` | 450 | AI 行为异常检测页 | 卡片不可点击跳转修复；在 `build()` 里同步跑推理 |
| `lib/services/vendor_lookup_service.dart` | 393 | 70 条 OUI 表 + 关键词/端口厂商与设备分类推理 | 重复 PC 规则、WSD 打印机误判、`FA:8F:E6` 随机 MAC 误标 |
| `lib/services/report_export_service.dart` | 385 | Markdown / HTML / JSON 报告导出与转义 | 全英文、硬编码 `/24`、HTML 把安全 HTTPS 443 标成 LOW 风险 |
| `lib/services/network_info_service.dart` | 374 | CIDR 掩码、网卡评分、2.4/5/6 GHz、RFC 1918 目标护栏 | 断网/蜂窝下伪造假 IP；464XLAT 网卡漏过滤 |
| `lib/ui/screens/ping_diagnostic_screen.dart` | 365 | Ping & 抖动诊断页 | 弹出键盘垂直溢出；与端口页重复 40 行目标校验 |
| `lib/services/anomaly_detection_service.dart` | 355 | 规则基线 + AI 融合 + 8 大类小白建议 | 融合不对称导致 UI 自相矛盾（标 51% 异常却写“行为正常”） |
| `lib/services/history_service.dart` | 354 | 审计历史、备注、信任白名单、防蹭网基线持久化 | **仅按 IP 做键**导致酒店/家庭跨网污染与 DHCP 漂移 |
| `lib/services/gateway_security_service.dart` | 288 | 路由器 HTTP/HTTPS 跳转 + RFC 2606 `.invalid` DNS 自检 | HTTPS 跳转允许跳转到任意私网 IP（MITM 漏洞）；误报本地 ISP DNS |
| `lib/services/local_ai_service.dart` | 272 | 纯 Dart 32 树随机森林推理 + Tree-Path XAI | `seenInTree` 顺序 Bug 丢弃范围切分特征归因；加载未 await |
| `lib/services/hidden_camera_service.dart` | 270 | 摄像头端口分析与深度 TCP 探测 | 无 RTSP/HTTP 协议握手验证；扫描结果不回写主清单 |
| `android/.../WifiWatchdogJobService.kt` | 269 | 原生 6 小时后台防蹭网巡检与本地通知 | `/22` Mesh 失效；酒店 `192.168.1.x` 误触发；通知小图标白块 |
| `lib/ui/widgets/report_modal.dart` | 233 | 导出预览弹窗 | 缺 CSV 选项；无中文报告；SnackBar 被 Sheet 遮挡 |
| `lib/models/security_model.dart` | 199 | `RiskLevel`, `SecurityTier`, `SecurityVulnerability`, `NetworkAuditResult` | `devices` 为弱类型 `List<dynamic>`；缺 `prefixLength` |
| `lib/ui/screens/security_tips_screen.dart` | 197 | 家庭安全科普页 | **全仓唯一 100% 干净双语页面** |
| `lib/services/android_lan_bridge.dart` | 162 | Flutter -> Kotlin 桥接 | 非 Android 下 `setWatchdogEnabled` 虚假返回 `true`；超时不取消原生任务 |
| `lib/models/device_model.dart` | 160 | `DeviceCategory`, `PortInfo`, `DiscoveredDevice` | 领域模型直接依赖 `flutter/material.dart`（仅为了 `IconData`） |
| `lib/services/ping_service.dart` | 153 | TCP Ping + 抖动统计 | 把 MACD 错标为 RFC 3550 EWMA 抖动；仅测 TCP 导致防火墙电脑 100% 丢包 |
| `lib/services/app_settings_service.dart` | 131 | 设置持久化与 `ChangeNotifier` | 手写 `resolveAppStorageFile` 导致 Android 孤儿数据 / iOS `tmp` 丢失 / 桌面 `/tmp` 泄露 |
| `lib/ui/widgets/score_gauge.dart` | 124 | 0–100 仪表盘 | 重复 5 档颜色判断 |
| `lib/services/security_scoring_service.dart` | 93 | 0–100 网络评分引擎 | 大网下 1 台高危设备被均值稀释成 `92/100 极佳` |
| `lib/main.dart` | 87 | 入口、主题与 AI 预加载 | `LocalAiForest.load()` 未 await；`CardTheme` 在 Flutter 3.29+ 废弃 |

---

## 2. 逐模块、逐函数交叉验证问题总表

### ✅ 2.0 本次审计已当场拦截并修复的 2 处编译级错误（Blocker）
1. **`lib/ui/screens/device_detail_screen.dart:1015, 1025`**：离线 Q&A 调用了不存在的 `topV.localizedDescription(true)` 和 `topV.description`（已改为 `topV.localizedWhyDangerous(true/false)`）。
2. **`lib/ui/screens/scan_summary_screen.dart:66, 514`**：将可空 `String?` `gatewayIp` 传入要求非空 `String` 的 `evaluateNetworkHealth`（已补兜底 `?? '${_auditResult.subnet}.1'`）。

---

### 🔴 2.1 P0 级必改问题（安全漏洞 / 严重逻辑失效 / 上架阻断）

| 编号 | 模块与位置 | 精确根因 | 对用户的影响 | 推荐根因修复 |
| :---: | :--- | :--- | :--- | :--- |
| **P0-1** | `build_apk.yml:40`, `MainActivity.kt:1`, `WifiWatchdogJobService.kt:1` | 应用包名仍为 **`com.example.wifi_guardian_app`**，且 `android/` Gradle 未入库导致 CI 用 Debug 密钥签名 `--release` APK/AAB | **Google Play 直接拒审**，且后续无法覆盖升级安装 | 改为自有域名包名（如 `com.iv4n6hub.wifiguardian`）；提交完整 `android/` Gradle 文件 + `pubspec.lock` + `analysis_options.yaml`；用 GitHub Secrets 注入正式 Release Keystore |
| **P0-2** | `ml/train_local_ai_colab.ipynb:85-162` & `assets/models/iot_ai_forest.json` | **本地 AI v2.0 存在 2 个训练捷径绕过**（已在导出的 Tree 0 等多棵树中实证）：<br>1. `has_printer_or_media > 0.5`（如开放 631/7000/8008/9100）直接落入 **`100% low`** 叶子，跳过 Telnet/Redis 检查；<br>2. `insecure_ratio <= 0.167`（如 5 个安全端口 + 1 个 Telnet/Redis）让 13+ 棵树直接投 **`100% normal`**；<br>3. CVSS 悬崖 `6.4` 把真实 `HTTP 80 (6.5)` 路由器推成 `suspicious`，`(0, 4.0)` 空白带把 `mDNS (3.1)` 判成比 `HTTP 8080 (5.8)` 更危险 | MacBook 开 AirPlay+Redis 或打印机开 Telnet 被 AI 降级；普通路由器被误报异常 | 训练集中为每类补齐对抗组合（被攻陷的打印机/电视/多端口主机、干净摄像头）；移除循环泄露的 `max_cvss_score` 与无关 `rtt_ms_capped`；用真实安全端口计数替代易漂移的 `insecure_ratio`；重训发布 **v2.1 / v3.0** |
| **P0-3** | `scanner_service.dart:56-65, 945-990` | **5 个 UDP 协议漏洞（TFTP 69, SNMP 161, UPnP 1900, mDNS 5353, CoAP 5683）仅用 TCP `Socket.connect` 探测**，且丢弃了 Phase 0 已经收到的真实 UDP 1900/5353/5683 回包 | 15.6% 的阶段 2 探测全在做无用功；真实路由器开启 UPnP (1900) 在实测中几乎永远漏报 | 从 `probePorts` 剔除 UDP 端口；Phase 0 收到 UDP 1900/5353/5683 回包直接记入 `discoveredUdpPorts` 传进 Phase 2；对 161/69 补轻量 UDP 探针 |
| **P0-4** | `history_service.dart:96-206`, `WifiWatchdogJobService.kt:83-106`, `dashboard_screen.dart:381-387` | **防蹭网基线与白名单仅用裸 IP 做键，无网络(SSID/网关)隔离**：<br>1. 连酒店 `192.168.1.x` 会继承自家备注/信任并污染家庭基线；<br>2. Watchdog 仅比对前 3 段 IP，酒店撞 `192.168.1` 会误扫误报，自家 `/22` Mesh 跨段又会静默失效；<br>3. `dashboard_screen.dart:381` 把未信任 `NEW` 陌生人也传给了 `syncWatchdogBaseline` | 跨 Wi-Fi 污染白名单、酒店误报陌生人、自家真陌生人被 Watchdog 自动放行 | 持久化按 `networkKey`（网关 MAC 或 SSID+CIDR 网络基址）分桶，设备主键优先 `MAC`（次选稳定指纹/IP）；`syncWatchdogBaseline` 只传已信任 + 基线 IP；Watchdog 支持 `/22` 并校验网关 MAC/SSID 哈希 |
| **P0-5** | `dashboard_screen.dart:1016-1020`, `vulnerability_card.dart:425`, `scanner_service.dart:1305` | **Demo 演示模式污染真实数据**：关闭 Demo 开关不清空屏幕上 8 台假设备（此时点改名/信任会直接写入真实 `HistoryService` 与 Watchdog）；`VulnerabilityCard` 勾选无 `isDemoMode` 守卫；`getDemoDevices` 反向读取了真实备注 | 演示一次后，8 台虚假 IP 被永久写入自家白名单和历史记录 | 切换 `_isDemoMode` 时彻底清空扫描态；给 `VulnerabilityCard` 传 `isDemoMode`；`getDemoDevices` 绝不调用 `_hydrateSavedMetadata`；Demo 不显示真实 `previousScore` |
| **P0-6** | `security_scoring_service.dart:67-79` | **高危漏洞分数稀释**：20 台设备里 19 台 100 分 + 1 台被 Mirai 攻陷的摄像头（35 分）= 均值 97 - 5 = **`92/100 (EXCELLENT 极佳)`** | 家里有致命后门摄像头，首页大表盘却显示绿色“92分 极佳” | 存在任何 `CRITICAL` 设备时，全网总分硬封顶（如最高 `59 / POOR`）；存在 `HIGH` 设备时封顶 `74 / FAIR` |
| **P0-7** | `app_settings_service.dart:7-25, 117-129`, `history_service.dart:274, 349` | **手写 `resolveAppStorageFile` 存在跨平台数据丢失与隐私泄露**：Android 在 `files/` 与 `app_flutter/` 间切换会孤立旧数据；iOS 写进 `tmp/` 会被系统清除；桌面写进全局 `/tmp`（可被同机其他用户读及 `.tmp` 符号链接攻击）；`AppSettingsService` 非原子覆盖写；全部在 UI 线程同步 I/O | 数据意外清零、桌面端局域网隐私文件暴露在 `/tmp`、UI 掉帧 | 替换为 `path_provider`（持久化应用私有目录）+ `shared_preferences`（设置）+ 异步原子写；Web 端用 `localStorage`/`IndexedDB` 适配器 |
| **P0-8** | `MainActivity.kt:47, 290, 295, 344-347` | **`activeNsdListeners` 跨线程数据竞态**：UI 线程读写 `ArrayList`，`NsdManager` HandlerThread 在 `onStartDiscoveryFailed` 里并发 `remove`，触发 `ConcurrentModificationException` 闪退；且旧 `resolveService` 回调串入新扫描 | 高并发或快速重启扫描时原生层直接崩溃 | 改为 `CopyOnWriteArrayList` + 带 `sessionId` 校验的独立 `NsdDiscoveryManager.kt`，API 34+ 迁移至 `registerServiceInfoCallback` |
| **P0-9** | `gateway_security_service.dart:256-259` | **HTTPS 跳转校验允许跳转到任意私网 IP**：`next.host == gatewayIp \|\| isPrivateLanIpv4(next.host)` 会把路由器被劫持跳转至局域网攻击者主机 `https://192.168.1.99/` 判定为 **`httpsEncrypted`（安全）** | 路由器遭局域网中间人劫持时误报“安全” | 严格要求 `next.host == gatewayIp`（或经 DNS 解析等于 `gatewayIp` 的主机名），并实际校验目标 HTTPS 端口可达 |

---

### 🟠 2.2 P1 级高优问题（功能失真 / 误报漏报 / 体验卡顿）

| 编号 | 模块与位置 | 精确根因 | 修复方案 |
| :---: | :--- | :--- | :--- |
| **P1-1** | `scanner_service.dart:669-709` | **中断扫描丢弃全部已发现设备**：用户在 Phase 1 点“停止”，提示“正在显示已发现设备”，实际直接 `break` 返回 `[]`（0 台），且仍执行末尾 120ms/ARP/NSD 耗时操作并推 `100%` | 取消时立刻跳过剩余探测阶段，对当前 `liveMap` 已发现设备执行快速封装返回（或仅对已发现主机做轻量展示） |
| **P1-2** | `network_info_service.dart:184-216`, `scanner_service.dart:370-382` | **飞行模式 / 纯蜂窝下伪造 2 台幽灵设备**：拿不到 Wi-Fi IP 时硬编 `192.168.1.105` 与 `192.168.1.1` 并无条件标记在线（`rtt=3ms`） | 返回 `isConnectedToWifi: false` 并在 UI 明确引导“请先连接家庭 Wi-Fi”（或切换演示模式），绝不伪造 IP |
| **P1-3** | `local_ai_service.dart:224-232` | **Tree-Path XAI 归因丢失**：`seenInTree.add(featIdx)` 在 `if (triggersRisk)` 之前执行，导致范围切分树（先测上界再测下界）系统性丢弃 `max_cvss_score` 等核心特征 | 改为仅在贡献风险后标记，或更好：在 Colab 导出每个节点的 `nodeRisk`，Dart 侧直接计算 **Saabas / 路径风险增量** `childRisk - parentRisk` |
| **P1-4** | `anomaly_detection_service.dart:325-332`, `anomaly_detection_screen.dart:389-400` | **AI 融合与文案自相矛盾**：当 `ruleScore == 0` 且高置信 ML 抬升至 `>= 0.40` 时，`findings` 为空，界面却同时显示橙色 `51% 异常` 和绿色 `✅ 行为符合预期基线`；且告警卡片不可点击跳转修复 | 当 `findings.isEmpty && isAnomalous` 时用 ML `topDrivers` 生成异常说明；让每张异常卡片点击直达 `DeviceDetailScreen` |
| **P1-5** | `vulnerability_db.dart` vs `scanner_service.dart` vs `hidden_camera_service.dart` | **端口安全库严重漂移**：<br>1. `37777` (大华), `8000` (海康), `6668` (涂鸦), `8081` (MJPEG), `8554` (RTSP-Alt), `1935` (RTMP) 在漏洞库缺失 → 大华摄像头得 **`100/100 极佳`** 却在隐私页标 `CRITICAL`；<br>2. `22` (SSH) 与 `443` (HTTPS) 在 `VulnerabilityDatabase` 有 `penaltyPoints: 0` 记录，被 HTML 报告和自定义扫描直接渲染成 **`LOW` 风险 + `CWE-295`**；<br>3. Windows 端口 `135` / `7680` 被当成未命名不安全端口抬高 AI 异常分 | 统一建立单源 `assets/knowledge/ports_and_vulns.json`；补齐监控/IoT 端口条目；将 `22`/`443` 移出漏洞表改为纯信息端口说明；把 `7680` 标为良性 Windows 服务 |
| **P1-6** | `lan_identity_service.dart:1122-1144`, `vendor_lookup_service.dart:118-160` | **多处设备识别误判**：<br>1. WSD 打印机全被 `parseWsDiscoveryResponse` 标成 `Microsoft Windows PC` 且抢在 `631/9100` 打印机规则之前命中；<br>2. 静态 WS-Discovery `MessageID` 被合规主机在 Wave 2/重复扫描时丢弃；<br>3. `FA:8F:E6` 是本地管理随机 MAC（第 2 位为 1）却被硬编码成 `Skyworth Digital`；<br>4. `tapo` 和 `2323` 强行归类为摄像头（误伤 Tapo 智能插座/灯泡）；<br>5. `recheckHost` 漏传 `isLocalPhone`，复检自己手机后降级成未知设备 | 检查 `(firstOctet & 0x02) != 0` 识别随机 MAC；按次生成随机 WSD UUID 并区分 `PrintDeviceType`；修正分类优先级（先打印机/NAS，再 PC/IoT）；`recheckHost` 保留 `isLocalPhone` 并调用 Wi-Fi 绑定 |
| **P1-7** | `dashboard_screen.dart:1866-1955` | **动态筛选标签消失导致列表困死**：某个筛选桶数量变 0 后 Chip 消失，但 `_currentFilter` 仍停留在隐藏值上，界面卡在“无匹配设备”且看不到任何选中项 | 每次状态更新或渲染时若当前过滤桶为空，自动回退 `_currentFilter = DeviceFilter.all` |
| **P1-8** | `dashboard_screen.dart:2, 315` 等 11 个文件 | **Flutter Web 启动即崩溃**：11 个文件直接 `import 'dart:io'` 并调用 `Platform.is*` / `Directory` / `Socket` 无 `kIsWeb` 守卫 | 抽出 `LanPlatformAdapter` 与 `LocalStorageStore` 接口 + 条件导入（`dart.library.io` / `dart.library.js_interop`） |
| **P1-9** | `scanner_service.dart:301-646`, `lan_identity_service.dart:239, 931, 958` | **`/22` Mesh 扫描耗时 2.5 分钟 + 多余子进程**：Phase 1B 强限 10 并发导致 1,022 IP 跑 72 秒 + ARP 67 秒；Phase 2 在 Android 上竟对每台存活主机 fork `ping` 子进程（静默设备各卡 1.1s），且串行 fork 3 次 `getprop` | 在原生 Kotlin 直接通过 `IP_RECVTTL` 取 TTL、用 `Build.MANUFACTURER/MODEL` 取机型（0 子进程）；Phase 1B 跳过 Phase 0/1A 已确认存活 IP；大 `/22` 网段优先扫描活跃邻段或启用智能并发 |
| **P1-10** | `expert_dashboard_view.dart`, `report_export_service.dart`, `custom_port_scan_screen.dart`, `device_detail_screen.dart` | **中英文双语大面积断裂**：专家面板 >80% 英文、自定义端口结果全英文、Ping 日志状态全英文、**所有导出报告（MD/HTML/JSON）100% 英文**，且全仓硬编码 `/24`（在 `/22` Mesh 下报错） | 迁移至 Flutter 官方 `gen-l10n` ARB（`app_en.arb` + `app_zh.arb`），向 `ReportExportService` 传入 `isZh` 与 `prefixLength` |

---

### 🟡 2.3 P2 级体验与工程细节问题（影响质感与稳定性）

- **内存泄漏与异步竞态**：
  - `dashboard_screen.dart:768` & `device_detail_screen.dart:65`：改名弹窗的 `TextEditingController` 从未 `dispose()`。
  - `hidden_camera_screen.dart:35`：深度探测无 `_runId` 取消令牌，退出页面仍在后台扫全网。
  - `custom_port_scan_screen.dart:105` & `ping_diagnostic_screen.dart:43`：异步 DNS 解析期间无防重入锁；Ping 滚动早于布局总是少滚 1 行；`report_modal.dart:55` 复制计时器未取消且 `build()` 重复生成整份报告；`main.dart:8` `LocalAiForest.load()` 未 await。
  - `MainActivity.kt:41, 131, 355`：72 线程固定池永不回收空闲线程；`Future.cancel(true)` 无法打断阻塞中的 `Socket.connect(3650ms)`，快速取消重扫会饿死新扫描；Watchdog 通知小图标 `applicationInfo.icon` 渲染成纯白方块。
- **小屏 (360dp) / 键盘弹出 / 无障碍**：
  - `ping_diagnostic_screen.dart:144` 外层 `Column` 不可滚动，弹键盘必垂直溢出；Host 输入框与下拉框挤在一行仅剩 ~100px。
  - `dashboard_screen.dart:786` 改名弹窗、`124` 同意弹窗、`expert_dashboard_view.dart:105` 参数面板均缺 `SingleChildScrollView`。
  - `dashboard_screen.dart:876-1056` AppBar 塞 6 个控件，图标被压到 `32×32dp`（违反 48dp 无障碍触控标准）。
  - `vulnerability_card.dart:439` & `anomaly_detection_screen.dart:370` 使用 `RichText` 忽略系统字号放大（应改 `Text.rich`）。
- **协议与统计细节**：
  - `ping_service.dart:78-85`：标注“RFC 3550 抖动”实际算的是 MACD 平均差，且仅测 TCP 导致防火墙电脑 100% 丢包。
  - `lan_identity_service.dart`：mDNS 没验 `QR` 标志位且忽略 `A` 记录（Apple Sleep Proxy 会把休眠设备名字全盖在代理 IP 上）；NetBIOS 硬编码偏移 56 不兼容带 Question 回显的 NAS；`_fetchEurekaName` 读取响应体无字节上限；Tuya 监听窗仅 850ms（心跳 5 秒，抓包率仅 17%）。
  - `gateway_security_service.dart`：本地 ISP DNS（如 TM Unifi / Singtel）被误报为 `unknownExternal` 高风险；断网/空 DNS 列表静默误报“防劫持通过”。
  - **UI 瑕疵**：`device_detail_screen.dart:1110` 裸显 `**主 Wi-Fi**` 星号；`hidden_camera_screen.dart:368` 显示 `Port 0` 和红色 `"Smart"` 徽章；`vulnerability_card.dart:369` 对非 HTTP 端口（SMB/Redis/RTSP）也显示“复制管理后台 `http://ip`”；`expert_dashboard_view.dart:133` 引擎调优滑块被 `scanner_service.dart:301` 静默覆盖。
  - **安全/隐私小项**：`report_modal.dart:51` 一键复制直接把真实 SSID/MAC/家人设备名放进全局剪贴板，缺少“脱敏分享模式（隐藏 MAC/别名）”。

---

## 3. Ponytail 精简审计：什么不需要、什么该删减或合并

坚持 **“最好的代码是不必写的代码”**，以下是全仓可安全删减与合并的冗余清单（按收益降序，预计可净减 **~730+ 行** 且 APK 减重 ~1.6 MB）：

| 标签 | 可删除 / 精简的内容 | 替代方案 | 涉及路径 |
| :---: | :--- | :--- | :--- |
| `delete` | **`AndroidManifest.xml` 中 `NEARBY_WIFI_DEVICES` 与 `android:usesCleartextTraffic="true"`** | 前者从未在运行时申请且 NSD/Socket 不需要；后者 Dart `HttpClient` 不走 Android `NetworkSecurityPolicy`，两者纯属上架审核扣分噪音 | `AndroidManifest.xml:10-12, 25`, `PRIVACY_POLICY.md` |
| `delete` | **孤立的 `ios/Runner/Info.plist`**（无 Xcode 工程、无 AppDelegate、`ios: false`） | 删掉，等真正启动 iOS 移植时再完整提交 `ios/` | `ios/Runner/Info.plist` (-55L) |
| `delete` | **CI 中 `flutter create --overwrite` 备份/重建/还原体操** + 冗长 `grep` 包装 | 直接把 `android/` Gradle 配置、`analysis_options.yaml`、`pubspec.lock` 提交入库；移除 `--no-tree-shake-icons`（立省 ~1.6 MB APK） | `.github/workflows/build_apk.yml:27-93` (-45L) |
| `shrink` | **12 个 UI 文件中重复的内联按钮/卡片/阴影样式与 48+ 处颜色常量声明** + **4 份重复 5 档评分颜色梯子** | 统一收口进 `lib/ui/theme/app_theme.dart` (`ThemeData` + `AppColors` `ThemeExtension`) | `lib/main.dart`, 11 个 UI 文件 (~310L) |
| `shrink` | **`DashboardScreen` 与 `ScanSummaryScreen` 重复的更新设备/重算分/Trust All/排序逻辑**（甚至已因漂移导致编译报错） | 抽 1 个 `ScanController` (`ChangeNotifier`) 共享；考虑将 `ScanSummaryScreen` 精简为扫描后轻量底部卡片而非整页重复展示 | `dashboard_screen.dart`, `scan_summary_screen.dart` (~85L) |
| `shrink` | **`MainActivity.kt` 与 `WifiWatchdogJobService.kt` 重复的 ICMP/UDP 探针与网卡查找** | 抽 1 个 `NativeLanProber.kt` 共用 | `android/app/src/main/kotlin/.../` (~55L) |
| `shrink` | **2 套重复改名弹窗 + 2 套重复 40 行局域网目标校验弹窗** | 抽 `showDeviceRenameDialog`（带 dispose）和 `validateAndResolveLocalTarget` | `dashboard_screen.dart`, `device_detail_screen.dart`, `custom_port_scan_screen.dart`, `ping_diagnostic_screen.dart` (~80L) |
| `shrink` | **4 套平行端口表 + 重复 `safePorts` + `8883` 死代码 + 2 份漂移的 PC 关键词列表** | 合并为 1 份 `assets/knowledge/ports_and_vulns.json` + 1 个 `PortSpec` 与 `looksLikePc` 规则 | `scanner_service.dart`, `vulnerability_db.dart`, `vendor_lookup_service.dart` (~60L) |
| `shrink` | **`ExpertDashboardView` 内联 CSV 拼接** | 移入 `ReportExportService.generateCsvReport`，让 `ReportModal` 支持全部 4 种格式 | `expert_dashboard_view.dart`, `report_export_service.dart` (~20L) |
| `native` | **手写 `resolveAppStorageFile` 路径猜测 + 3 次 `getprop` 子进程** | 存储用 `path_provider` + `shared_preferences`；机型直接由 Kotlin 返回 `Build.MANUFACTURER`/`MODEL` | `app_settings_service.dart`, `lan_identity_service.dart` (~45L) |
| `yagni` | **冗余包装与未用字段**：`SecurityScoringService.calculateDeviceScore`（与 `device.securityScore` 重复）、`ScannerProgress.completedHosts/totalHosts`（UI 未读）、`CameraRiskLevel.safe`、`inferCategory(macAddress)` 未用参数、`AnomalyFinding.severity`、`SecurityVulnerability.summary`、`22/443` 零扣分假漏洞条目、假推算 TTL 字符串 | 直接删除或改为纯端口信息字段 | 多处 (~50L) |
| `delete` | **根目录写死 `v1.0.0` 的 `download_qr_code.png`**（发版即过时） | 改由 GitHub Release / Web 下载页动态生成 | `download_qr_code.png` |

---

## 4. 普通人可用性审查与 UX 重构方案

### 4.1 为什么现在的首页对“爸妈 / 非技术普通用户”还不够轻松？
对标业界口碑最好的家庭网络 App（**Amazon eero、ASUS Tether、Ubiquiti WiFiman**），普通用户打开 App 只关心 **3 件事**：**① 我家网现在安不安全？ ② 有没有陌生人蹭网？ ③ 有问题点一下教我怎么关？**

而当前 `DashboardScreen` 扫描完一次后，在一个竖向列表里一口气堆了 **10 多个区块**（Demo 条 → IP/CIDR/MHz 状态条 → 大表盘 → 扫描按钮 → 优先修复卡 → 2 统计块 → 4 个工具按钮 → 总结大横幅 → 大网警告条 → 搜索框 → **14 个横向筛选 Chip** → 设备列表），普通人要划 **2.5 屏**才能看到家里的设备；顶部 AppBar 同时挤着 **6 个按钮**（包括只有答辩才用的“学士帽”Demo 图标）。

### 4.2 推荐的“真正符合普通人直觉”的 3-Tab 极简架构
保留你温暖治愈的 **暖摩卡 + 米白（Warm Mocha & Cream）** 高级视觉气质，将信息分层做**渐进式披露（Progressive Disclosure）**：

1. **顶部 AppBar 瘦身（解决 360dp 挤压与 48dp 触控合规）**：
   - 仅保留：`[Logo + Wi-Fi 卫士]` + `[EN/中文]` + `[设置/模式 ⚙]`。
   - 把 `专家模式切换`、`演示模式`、`定时防蹭网开关` 放进设置抽屉（普通人日常零干扰，答辩时点两下立刻切演示/专家模式）。
2. **底部 3 个清晰 Tab（平板/网页端自动变为左侧 `NavigationRail` + 左右分栏）**：
   - **Tab 1：首页体检（Home）**
     - 柔和 Wi-Fi 状态条（**家庭模式隐藏 `/24`、MHz、Mbps 等术语**，只显示 `已连接：Home-5G • 信号极佳`；点击提醒权限前先用大白话说明“为什么安卓读 Wi-Fi 名字需要定位权限”）。
     - 0–100 动态健康表盘 + 一键扫描 / 5 阶段预计时间进度条。
     - **唯一核心行动卡**：有高危时突出显示 **1 张“最先处理的隐患”**，或发现陌生人时突出显示 **1 张“发现 X 台新设备：确认自家 / 去排查”**（不再整页弹重复的 `ScanSummaryScreen`）。
   - **Tab 2：家里设备（Devices）**
     - 顶部简洁搜索框（家庭模式提示“搜名字或品牌”，专家模式支持“IP / MAC / 端口号”）。
     - **精简为 5 个高频筛选 Chip**：`全部`、`待修复`、`新发现`、`已信任`、`很安全` + 一个可选“按设备类型”下拉（彻底告别 14 个 Chip 横滑迷宫）。
     - **所有未识别设备（包括高危设备！）** 都有快捷 `备注` 按钮，方便爸妈随手标成“爸爸的手机 / 客厅摄像头”。
   - **Tab 3：防护与报告（Protect）**
     - 清晰的卡片入口：`摄像头隐私排查`、`AI 异常体检`、`路由器与 DNS 防劫持`、`后台定时防蹭网守护（仅 Android）`、`一键生成家庭安全报告（中文/英文易读摘要 + 脱敏分享）`、`安全科普`。
3. **清除家庭模式内的“技术黑话”与体验断点**：
   - 将 `Unsupervised Baseline Profiling` 改为 `智能行为安全体检`；将略显生硬的 `小白建议操作` 改为 `推荐处理步骤`。
   - `ReportModal` 在家庭模式默认展示**可读中/英文家庭安全摘要 + 一键系统分享（Share Sheet）+ 可选“隐私脱敏（隐藏 MAC/真名）”**，原始 HTML/JSON 折叠到“专业格式”。
   - 取消 `DashboardScreen` 下拉手势 `RefreshIndicator`（避免误触引发 26 秒全网扫描）；只保留显式“重新体检”按钮。
   - 统一全 App 视觉色板（消除 Expert/Camera/Port/Ping 里刺眼的默认纯红/纯蓝 Material 色）。

---

## 5. 面向未来的模块化架构重构蓝图

为了让以后加新协议（如 Matter / HomeKit / 路由器 API）、加新漏洞、加新语言（如马来语 `ms`）、或扩展 iOS / Web 都做到**“改配置不改核心、加插件不动老代码”**，推荐演进至以下清晰目录结构：

```text
lib/
├── main.dart                                 # 启动初始化 (await KnowledgeRegistry + LocalAiForest + Settings)
├── l10n/                                     # Flutter gen-l10n (app_en.arb, app_zh.arb, 未来 app_ms.arb)
├── models/                                   # 纯 Dart 模型（零 flutter/material.dart 依赖！）
│   ├── device_model.dart                     # DiscoveredDevice, PortInfo, DeviceCategory (含显式 id 映射防 enum 漂移)
│   ├── security_model.dart                   # RiskLevel, SecurityTier, SecurityVulnerability, AnomalySeverity
│   └── audit_model.dart                      # 强类型 NetworkAuditResult (List<DiscoveredDevice> + prefixLength + gatewayReport + aiSummary)
├── state/                                    # 统一状态管理 (ChangeNotifier / Riverpod)
│   ├── scan_controller.dart                  # 统一管扫描状态机、ETA、Demo 彻底隔离、信任/改名/重算分单源逻辑
│   └── settings_store.dart                   # 基于 shared_preferences / Web localStorage
├── data/                                     # 数据与持久化抽象
│   ├── knowledge_registry.dart               # 启动加载 assets/knowledge/*.json（单源端口/漏洞/OUI/DNS/异常规则）
│   └── history_store.dart                    # 基于 path_provider 异步原子存储，按 (networkKey, mac/fingerprint) 分桶
├── platform/                                 # 跨平台网络抽象（条件导入 dart.library.io vs js_interop）
│   ├── lan_platform_adapter.dart             # 统一接口：beginScan/endScan/linkInfo/mdns/liveness/stealth/deviceModel/watchdog
│   ├── android_lan_adapter.dart              # 对接 MainActivity.kt (wifi_guardian/lan)
│   ├── ios_lan_adapter.dart                  # 未来对接 Swift NWBrowser + NEHotspotNetwork
│   ├── desktop_lan_adapter.dart              # Windows/macOS/Linux 原生回退
│   └── web_noop_adapter.dart                 # Flutter Web 安全降级（Demo + 离线报告分析 + 可选本地 Agent 桥接）
├── services/
│   ├── scanner/
│   │   ├── scanner_orchestrator.dart         # 精简编排器（含取消令牌 + Phase 0 UDP 开放端口传递至 Phase 2）
│   │   ├── banner_grabber.dart               # 协议感知 Banner 抓取 + 清洗截断
│   │   └── demo_fixture.dart                 # 独立演示靶场数据（不污染真实存储）
│   ├── identity/                             # 插件化协议发现，加新协议只需加 1 个文件！
│   │   ├── discovery_provider.dart           # MulticastDiscoveryProvider & UnicastEnricher 接口
│   │   ├── dns_mdns_codec.dart               # 修复 QR 校验与 Sleep Proxy A 记录
│   │   ├── ssdp_upnp_provider.dart
│   │   ├── netbios_provider.dart             # 使用 decodeDnsName 替代硬编码 56 偏移
│   │   ├── iot_broadcast_provider.dart       # miIO / Kasa / Tapo / WiZ / Tuya / CoAP / 动态 UUID WSD
│   │   ├── http_tls_enricher.dart            # 有界 body 读取 + 302 跟随 + 严格 O= 正则
│   │   └── router_api_provider.dart          # [预留] 可选只读路由器 API（OpenWrt / UniFi / ASUS / TP-Link）
│   ├── security/
│   │   ├── scoring_engine.dart               # 含 CRITICAL/HIGH 总分封顶机制
│   │   ├── anomaly_engine.dart               # 角色-端口偏离 + 时序变化 + LocalAiForest 协同
│   │   ├── local_ai_forest.dart              # 预解析 + 版本校验 + 真实 Saabas 节点增量 XAI
│   │   ├── gateway_security_service.dart     # 同源 HTTPS 校验 + 443/8443 + IPv6 ULA 修正 + 离线区分
│   │   ├── hidden_camera_service.dart        # 拆分纯分析 (Web 可用) 与带 RTSP OPTIONS 验证的探测
│   │   └── ping_service.dart                 # 真实 RFC 3550 EWMA 抖动 + Android 原生 ICMP 支持
│   └── report/
│       └── report_export_service.dart        # 统一支持 EN/中文 + 脱敏选项的 Summary / MD / HTML / CSV / JSON
└── ui/
    ├── theme/app_theme.dart                  # 唯一 ThemeData + AppColors ThemeExtension
    ├── shell/responsive_shell.dart           # <600dp 底部 Tab / 600–960dp 侧栏 / >=960dp 主从双栏
    ├── screens/                              # 瘦身后的纯展示页面
    └── widgets/                              # 复用 RenameDialog, ScoreGauge, ScanProgressCard, DeviceTile, VulnerabilityCard
```

**外部化知识库 (`assets/knowledge/`)**：
- `ports_and_vulns.json`：统一定义 TCP/UDP、名称、安全标志、监控属性、AI 特征组、漏洞评分与中英修复步骤（**一处修改，全 App 生效**）。
- `oui_and_fingerprints.json`：可扩展至 3,000–5,000 条消费级 IEEE OUI（~100 KB）+ 声明式厂商/分类正则规则。
- `dns_resolvers.json` & `anomaly_rules.json`：支持地区 ISP DNS 白名单与可配置规则权重。

---

## 6. 全网同类 App & 网站竞品调研：值得加什么 vs 绝对不要加什么

### 6.1 主流竞品全景横向对比（2025–2026 生态）

| 产品 | 形态 | 核心强项（用户最爱） | 用户核心痛点（我们的机会点） |
| :--- | :--- | :--- | :--- |
| **Fing** | Mobile + Desktop | 业界最全设备指纹库、上线/下线时间线、陌生设备告警 | **越锁越贵**（大量核心安全与持续监测功能被圈进高价年费会员）；强制账号+云端上传家网拓扑；后台耗电 |
| **Ubiquiti WiFiman** | Mobile + UniFi Web | **100% 免费无广告**、顶级颜值、信号强度/信道拥挤图、本地测速与漫游分析 | 偏性能排障而非 IoT 漏洞体检；深度功能绑定自家 UniFi 硬件 |
| **Bitdefender Home Scanner / NETGEAR Armor** | 杀毒/路由器绑定 | 深度 IoT 固件漏洞、弱口令与恶意站点拦截、自动防护 | 绑定昂贵杀毒套装或特定路由器；常误报旧 IoT 协议且缺乏新手修复步骤 |
| **Amazon eero / ASUS Tether** | 路由器伴生 App | **普通人 UX 标杆**：顶部一句话“全家安全”、按家庭成员分组（如 Kids）、一键暂停断网、图文引导 | 仅限自家品牌路由器，无法跨品牌通用 |
| **NetAlertX / Pi.Alert** | 自托管 Web (Docker) | 7×24 局域网资产与在线状态、80+ 通知渠道（Telegram/Ntfy）、整合路由器与 Pi-hole | 需要树莓派/NAS + Docker + root 权限，普通家庭完全玩不转 |
| **AdGuard Home** | 自托管 Web | 极简高颜值指标面板、全网去广告/家长控制/恶意域名拦截 | 不做端口扫描和设备漏洞审计 |
| **GlassWire** | Desktop/Mobile | 惊艳的实时流量时间轴（Time Machine）与新行为弹窗告警 | 偏单机防火墙而非整网 IoT 审计；高级功能收费 |
| **Wi-Fi Security Guardian（我们）** | **零 Root 离线 Android + 未来伴生 Web** | **100% 离线零云端隐私 + 零费用无广告 + 家庭/专家双模式 + 中英双语傻瓜修复 + 本地可解释 AI** | 设备 OUI 库偏小、缺无线信号/WPA3 体检、缺 Web 报告查看器与 iOS 支持 |

### 6.2 高性价比推荐新增功能清单（强烈建议按优先级加入）

| 优先级 | 推荐功能 | 灵感来源 | 对普通人 / 专业用户的真实价值 | 实现难度 |
| :---: | :--- | :--- | :--- | :---: |
| **🔥 S 级** | **1. Wi-Fi 加密协议（WPA3 / WPA2 / WEP / 开放网）+ 信号与信道拥挤检测** | WiFiman / Router Guard | Android `WifiInfo.currentSecurityType` (API 31+) 和 `WifiManager.scanResults` 可**零成本零 Root**直接查出家里是不是还在用不安全的 WEP/开放 Wi-Fi，以及邻居 Wi-Fi 是否挤在同一信道导致网速慢！普通人极其有感知 | 低（1 天） |
| **🔥 S 级** | **2. 访客 Wi-Fi 一键安全引导 + 二维码分享卡片** | eero / ASUS | 帮用户生成标准 `WIFI:T:WPA;S:...;P:...;;` 二维码卡片（纯本地生成），并结合我们已有的摄像头/IoT 检测，一键教用户把高危设备/访客隔离到访客网 | 极低（0.5 天） |
| **🔥 S 级** | **3. 3,000+ 消费级 IEEE OUI 离线库 + 随机 MAC（隐私地址）显式徽章** | Fing | 立刻把手机/路由器/电视/家电的品牌识别率拉升一个量级；遇到 iPhone/Android 随机 MAC 时直接显示温和提示“隐私随机地址（现代手机正常现象）”，消除用户恐慌 | 低（0.5 天） |
| **⭐ A 级** | **4. 隐私脱敏报告导出 + 原生系统分享（Share Sheet）** | 行业安全最佳实践 | 除剪贴板外支持直接导出分享给家人/IT 朋友，勾选“脱敏模式”自动掩码 SSID、MAC 与个人设备名 | 低（1 天） |
| **⭐ A 级** | **5. 离线 AI v3.0：时序行为特征 + 真实数据集混合训练 + 真正 TreeSHAP/Saabas 归因** | NetAlertX + 学术最佳实践 | 把“新接入 / MAC 变更 / 新开放高危端口 / 网关劫持”等跨扫描时序特征喂进 RF，并混合真实家庭扫描 JSON 与 IoT-23/CICIoT2023 数据训练，彻底消除合成数据偏差 | 中（2–3 天） |
| **⭐ A 级** | **6. 一键本地延迟稳定性 & 路由器网关吞吐小测试（含弱信号房间走测）** | WiFiman | 用现有 ICMP/HTTP 能力做成普通人看得懂的“客厅信号好不好 / 打游戏卡不卡（延迟+抖动评级）”，让 App 从“一年只开一次的安检”变成“平时网慢也会打开的常用工具” | 低-中（1–2 天） |
| **💡 B 级** | **7. 可选只读「路由器后台 API 插件」（OpenWrt / UniFi / ASUS / TP-Link）** | NetAlertX / Router Apps | 高级用户可选填入本地路由器只读凭据，解锁 **100% 精确每台设备的 2.4G/5G/6G 频段、Mesh 节点归属与离线历史**（不填完全不影响零密码核心功能） | 中-高（3–5 天） |
| **💡 B 级** | **8. 家庭设备分组（成员/房间标签）与在线历史时间线** | Fing / eero | 允许把设备归入“客厅 / 卧室 / 爸妈 / 孩子”并查看近 7 次扫描的上下线变动与分数趋势折线图 | 中（2 天） |

### 6.3 明确不建议做的功能（反需求 / 避坑指南）
- ❌ **非 Root 强行“踢人 / 断网”（ARP 欺骗攻击）**：不仅在现代路由器/Android 上极不稳定，且属于主动网络攻击行为，**Google Play / Apple App Store 100% 判定恶意软件封号**。
- ❌ **强制注册登录与云端同步**：会直接摧毁本产品相比 Fing 最大的差异化护城河（**100% 离线隐私安全**），并引入服务器运维成本与数据合规风险。
- ❌ **默认全 65,535 端口暴力扫描或弱口令爆破**：会直接打死廉价智能插座/摄像头并触碰授权边界法律风险（保持“精选端口 + 只读自检”才是消费级正道）。
- ❌ **重型杀毒引擎 / 流量 VPN 抓包**：偏离“家庭 Wi-Fi 与 IoT 体检”定位，徒增耗电与维护复杂度。

---

## 7. 网站 / Web 伴生平台规划（已按用户决策取消，仅归档备查）

> **范围决策（2026-12-25）**：用户明确确认 **不做网站 / Web 伴生端**，本项目 100% 聚焦**纯本地离线独立移动 App**（零后端、零云端、零维护负担）。下方第 7 节内容仅保留作技术背景归档，不再列入执行路线图。

### 7.1 先看清一个核心物理约束：为什么纯网页（Browser）不能直接取代原生扫描 App？
现代浏览器（Chrome / Safari / Edge）出于安全沙箱、同源策略（SOP）、Private Network Access 和 Mixed-Content 限制，**绝对禁止网页打开原始 TCP Socket、UDP 组播/广播、ICMP Ping 或读取本机 ARP 表**。因此任何“纯前端网页”都**无法**直接像 Android App 一样扫出你家所有隐身手机和 IoT 设备。

### 7.2 最优解：**双模伴生网站架构（零后端官网门户 + 可选本地 Agent 桥接）**

```mermaid
flowchart LR
    User["普通用户 / 电脑端访客 / 考官"] --> Web["静态零后端 Web 门户<br/>(GitHub Pages / Vercel / Cloudflare Pages)"]
    Web --> M1["1. 在线交互式 Demo 体验沙盒<br/>(免装 APK 直接体验 8 台家庭设备体检与提分)"]
    Web --> M2["2. 离线报告深度分析器<br/>(拖入手机导出的 audit.json，本地出趋势图/AI归因/打印PDF)"]
    Web --> M3["3. 路由器加固图文百科 & 安全自检工具<br/>(按品牌查 TP-Link/Unifi/ASUS/华为 关 UPnP & 改 WPA3 步骤 + 密码强度评估)"]
    Web --> M4["4. 托管隐私政策 + 动态最新 APK/AAB 下载与 SHA-256 校验页"]
    Web -. "可选进阶：本机 http://127.0.0.1 带 Token" .-> Agent["可选本地 Companion Agent<br/>(演化自 d:\\Downloads\\FYP2 或 NAS/树莓派 Docker)<br/>执行 7x24 ARP 扫描 + 路由器 API 代理 + 本地 WebSocket 推送"]
```

### 7.3 网站端最值得强化的 5 大系统模块
1. **离线 JSON 审计分析与对比工作台（100% 浏览器本地计算，零上传）**：
   - 用户把手机 App 导出的 1 份或多份 `wifi_guardian_audit.json` 拖进网页，直接在电脑大屏上看到：**安全分趋势折线图、全网拓扑关系图（路由器为中心连出各设备）、AI 风险归因柱状图、两次扫描 Diff 对比、一键排版打印 A4 PDF 报告**（家长/IT 排障/论文演示神器！）。
2. **免安装在线 Demo 体验馆（Flutter Web 或轻量前端）**：
   - 复用纯 Dart 的评分/AI/Demo 引擎（拆离 `dart:io` 后即可直接编出 Flutter Web），让任何人扫个码打开网页就能在 10 秒内体验完整“扫描 → 勾选修复 → 实时提分 → 看 AI 解释”，大幅提升下载转化率与答辩展示流畅度。
3. **分品牌「路由器傻瓜加固图文库」+ 本地 Wi-Fi 密码强度检测器**：
   - 针对马来西亚及全球主流家用路由器（**TM Unifi / FiberHome、TP-Link Archer/Deco、ASUS、Huawei、Tenda、D-Link**）提供图文步骤：如何关闭 UPnP、关闭远程管理、开启 WPA3/WPA2-AES、切换 Cloudflare/Quad9 DNS、开启访客 Wi-Fi。App 里的修复步骤也可以直接带深度链接跳对应指南！
4. **合规官网基础设施（Google Play / App Store 上架刚需）**：
   - 托管正式 HTTPS 版 `PRIVACY_POLICY`（双语）、开源 SHA-256 校验说明、版本更新日志（自动读取 GitHub Releases API，告别写死的 `v1.0.0` 二维码）。
5. **可选本地桌面/树莓派伴生代理（进阶版，演化自 `d:\Downloads\FYP2`）**：
   - 仅绑定 `127.0.0.1` + 每会话随机 Bearer Token + 严格 CORS + RFC 1918 目标锁，让 Windows/macOS/Linux 电脑用户或有 NAS/树莓派的极客在浏览器里实现 **7×24 无人值守全网巡检与实时推送**（类似更轻、更易用的 NetAlertX）。

---

## 8. 分阶段执行路线图与商店上架核查清单

### Phase A：止血与稳定性加固（✅ 2026-12-25 已全部完成）
- [x] 修复 `device_detail_screen.dart:1015,1025` 与 `scan_summary_screen.dart:66,514` 编译报错
- [x] **彻底隔离 Demo Mode**：切换 `_isDemoMode` 清空状态并调用 `clearDemoState()`；`VulnerabilityCard` 与 `HistoryService` 传入 `isDemoMode` 使用内存临时步骤集；`getDemoDevices` 停止读取真实别名；隐藏 Demo 真实历史分差
- [x] **修复 P0 核心引擎 Bug**：Phase 0 UDP `1900/5353/5683` 端口传递至 Phase 2（移出 TCP 列表）；中断扫描保留已发现主机；断网/蜂窝模式设 `isConnectedToWifi: false` 拒绝伪造 IP；`CRITICAL` 总分封顶 `69`（`FAIR`）、`HIGH` 封顶 `84`；`GatewaySecurityService` 严格同源 HTTPS 跳转校验 + `:8443` + IPv6 ULA 修正；补齐 `37777/8000/8554/8081/1935/6668` 漏洞库与 `7680` 白名单；修复 IEEE 随机 MAC 误判与 WSD 打印机误分类
- [x] **修复 Android 原生稳定性与 Watchdog**：`activeNsdListeners` 改 `CopyOnWriteArrayList`；NSD 队列按会话去重限流；`MainActivity` 72 线程池允许核心线程超时回收 + 优先 `activeNetwork` 非 VPN Wi-Fi + 原生返回 `deviceModel`；`syncWatchdogBaseline` 仅同步 `knownSafeIps` 绝不漏放 `NEW` 陌生人；Watchdog 支持 `/22` CIDR 匹配 + 4ms 限速 + 单色通知小图标；`AndroidManifest.xml` 与 `PRIVACY_POLICY.md` 同步清理无用权限与明文配置
- [x] **修复 AI v2.0 两大训练捷径 + XAI `seenInTree` Bug**：`LocalAiForest` 修复 `seenInTree` 顺序并在 `main.dart` 启动预加载；升级 Colab 训练管线至 **v2.1**（N=14,000，消除 `has_printer_or_media` 与 `insecure_ratio <= 0.167` 捷径、对齐 CVSS `2.5–6.6` 边界、消除 `rtt_ms_capped` 漂移、11 场景回归校验）
- [x] **修复高频 UI 坑**：`DashboardScreen` 动态筛选归零自动回退 `all` 且高危未命名设备也显示 `备注` 入口；安全释放两个 `TextEditingController`；`PingDiagnosticScreen` 键盘可滚动 + 防重入；`AnomalyDetectionScreen` 卡片可点进设备详情并修复无规则高危自相矛盾文案；`VulnerabilityCard` 仅对 HTTP/HTTPS 端口显示后台网址按钮；`ReportModal` 新增 CSV 导出与缓存 + `Timer` 清理；去除 `**主 Wi-Fi**` 星号与 `Port 0 / Smart` 异常显示；HTML 报告不再将 `443/22` 标成 `LOW`；补齐 Phase A 全套自动化回归测试

### Phase B：商店发布合规与工程基建（✅ 2026-12-26 已全部完成）
- [x] 将 `applicationId` 与 Kotlin 包名从 `com.example.wifi_guardian_app` 更换为自有生产包名 **`com.ivan.wifi_guardian_app`**（并保留 CI 仅打包 `com/ivan` 防重名）
- [x] 提交 `analysis_options.yaml` 与 `android/app/proguard-rules.pro`；CI 支持通过 GitHub Secrets（`ANDROID_KEYSTORE_BASE64` / `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_ALIAS` / `ANDROID_KEY_PASSWORD`）自动启用正式 Play Store Release Keystore 签名与 R8 混淆压缩；移除 `--no-tree-shake-icons` 显著缩减 APK/AAB 体积；同步 Release 说明至 AI v2.1
- [x] 在 CI 图标生成前自动对 `app_icon_foreground.png` 执行四角洪泛透明化（保留盾牌内部白色 Wi-Fi 图标 100% 不透明），彻底解决自适应图标白底裁切问题；在 `DashboardScreen` 新增符合 Google Play 规范的定位权限前置大白话说明弹窗（同时为授权声明弹窗补 `scrollable: true`）
- [x] 升级持久化存储为 `AppStoragePaths`（Android 原生 `Context.getFilesDir()` + 自动迁移旧 `app_flutter/` 文件、桌面端私有目录告别 `/tmp`、队列化异步原子 `.tmp -> rename` 写盘 + 损坏 JSON 自恢复），并在 `HistoryService` 实现按 `NetworkContext.networkKey`（SSID + CIDR）分桶隔离防酒店/家庭跨网污染 + 补齐 Phase B 全套回归测试

### Phase C：普通人 UX 极简重构与 100% 双语（✅ 2026-12-26 已全部完成）
- [x] 重构 `DashboardScreen` 为普通人极简 **3-Tab 导航架构**（`首页体检` / `家里设备` / `防护与报告`）、精简 48dp 无障碍 AppBar + 统一「模式与设置」弹窗、5 个高频筛选 Chip + 紧凑「按类型筛选」菜单、家庭模式隐藏 `/24`/`MHz` 术语、移除误触下拉重扫
- [x] 建立统一视觉主题 [app_theme.dart](file:///c:/Users/Ivan/Downloads/FYP%20-%20Phone%20Edition/Moblie-fyp/lib/ui/theme/app_theme.dart) 与共享弹窗/校验工具 [app_dialogs.dart](file:///c:/Users/Ivan/Downloads/FYP%20-%20Phone%20Edition/Moblie-fyp/lib/ui/widgets/app_dialogs.dart)（去重 2 套改名弹窗与 2 套局域网校验逻辑，兼容 Flutter 3.22）
- [x] 补齐专家面板、自定义端口、Ping 诊断与全部 4 格式导出报告（Markdown/HTML/JSON/CSV）**100% 中英双语** + 真实 CIDR 子网展示 + **脱敏分享模式（隐藏 Wi-Fi 名、MAC 尾号与家人备注）**
- [x] 升级 `test/smoke_test.dart` 覆盖 3-Tab 全流程、脱敏/中文报告单测与 **360dp 窄屏 + 1.5x 字号零溢出无障碍测试**

### Phase D：纯独立移动端 4 大旗舰特性与 OUI 强化（✅ 2026-12-28 已完成核心 4 项）
- [x] 新增 **Wi-Fi 加密协议（WPA3 / WPA2 / WEP / OPEN）+ 2.4G/5G 信号与信道拥挤分析仪**（Android `WifiInfo.currentSecurityType` API 31+ / 兼容 Android 10–11 `ScanResult.capabilities` 回退 + `WifiRadioService` + `WifiHealthScreen` + 首页 Wi-Fi 卡一键直达）
- [x] 新增 **访客 Wi-Fi 一键扫码二维码卡片**（`qr_flutter` 本地 ZXing 标准生成 `WIFI:T:WPA;S:...;P:...;;`，内置强密码生成器、隐藏网络开关与 IoT 隔离说明，100% 离线零上传）
- [x] 扩展消费级 IEEE OUI 离线品牌库至 **240+ 常用路由/手机/电脑/电视/监控/智能家电 OUI**（单元测试强制校验 100% 合法单播通用前缀），并在 `DeviceDetailScreen` 为现代手机随机 MAC 显示温和的 **「隐私随机 MAC」徽章与科普提示**
- [x] 升级 `ReportModal` 支持 **Android 原生系统分享面板（`Intent.ACTION_SEND`，零新增第三方插件）**，并与脱敏分享模式和中英双语报告联动；同步新增全套 Phase D 单元/UI/360dp×1.5x 无障碍回归测试
- [ ] 后续长期演进（按需）：AI v3.0 时序行为模型 + 外部化 `assets/knowledge/*.json` + 可选只读路由器 API 插件 + iOS (`NWBrowser`) 支持

---

### 附录：给未来 AI / 开发者的快速调用提示词
后续任何新对话想推进某一个阶段，只需这样说：
- *“按 `docs/PROJECT_MASTER_AUDIT_AND_ROADMAP.md` 执行 **Phase B** 商店合规与工程基建”*
- *“按 `docs/PROJECT_MASTER_AUDIT_AND_ROADMAP.md` 第 4 节重构 **3-Tab 家庭模式 UX** 与 `AppTheme`”*
- *“按 `docs/PROJECT_MASTER_AUDIT_AND_ROADMAP.md` **Phase D** 新增 WPA3 信道检测与访客 Wi-Fi 二维码”*

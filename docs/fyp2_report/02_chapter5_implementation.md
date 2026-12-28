# Chapter 5: Implementation

## 5.1 Implementation Overview and Deployment Scope

This chapter details the software engineering implementation of *Wi-Fi Security Guardian* (`com.ivan.wifi_guardian_app`, version `1.0.0+3`), translating the four-tier hybrid mobile architecture designed in Chapter 4 into a verified, standalone, zero-root Android application. Rather than depending on cloud backends or rooted packet-capture utilities, the production implementation compiles 35 Dart source files (18,985 lines) under `lib/`, four native Android files (957 lines) under `android/`, an embedded 20.8 KB JSON Random Forest classifier under `assets/models/`, and an automated CI/CD release pipeline under `.github/workflows/build_apk.yml`. Table 5.1 maps each implemented subsystem directly to the project objectives established in Chapter 1.

*Table 5.1: Implementation Scope Mapping to Project Objectives*

| Objective | Implemented Subsystems | Primary Source Files |
| :---: | :--- | :--- |
| **Obj. 1 & 2** | Decoupled 4-tier Flutter + Kotlin native architecture with MethodChannel boundary, unified Material 3 theme, and per-network atomic storage | `lib/main.dart`, `lib/ui/theme/app_theme.dart`, `lib/services/android_lan_bridge.dart`, `lib/services/app_settings_service.dart`, `MainActivity.kt` |
| **Obj. 3 (Discovery)** | 5-stage non-root LAN scanner, 6 identity protocols, 2-wave IoT broadcasts, `/22` mesh CIDR support, Kernel L2 ARP oracle, and 274-entry OUI registry with Private MAC badge | `lib/services/scanner_service.dart`, `lib/services/lan_identity_service.dart`, `lib/services/network_info_service.dart`, `lib/services/vendor_lookup_service.dart` |
| **Obj. 3 (Security & AI)** | 33-port active auditor, 29-entry bilingual vulnerability DB, anti-dilution 0–100 scoring, 32-tree on-device RF v2.1 XAI, gateway HTTPS/DNS check, Wi-Fi encryption/channels, Guest QR, Watchdog | `lib/services/vulnerability_db.dart`, `lib/services/security_scoring_service.dart`, `lib/services/local_ai_service.dart`, `lib/services/anomaly_detection_service.dart`, `lib/services/gateway_security_service.dart`, `lib/services/wifi_radio_service.dart`, `WifiWatchdogJobService.kt` |
| **Obj. 3 (UX & Export)** | 3-Tab Family UX, Expert Technical HUD, 100% EN/中文 localisation, 4-format privacy-redacted reports, and native Android `ACTION_SEND` Share Sheet | `lib/ui/screens/dashboard_screen.dart`, `lib/ui/screens/expert_dashboard_view.dart`, `lib/ui/screens/device_detail_screen.dart`, `lib/ui/widgets/report_modal.dart`, `lib/services/report_export_service.dart` |
| **Obj. 4 (QA & Release)** | Automated 7-suite unit/widget/accessibility tests, R8/ProGuard hardening, icon tree-shaking, and GitHub Actions APK/AAB + SHA-256 release packaging | `test/smoke_test.dart`, `android/app/proguard-rules.pro`, `analysis_options.yaml`, `.github/workflows/build_apk.yml` |

## 5.2 Development Environment

### 5.2.1 Programming Languages Used
- **Dart (SDK `>=3.0.0 <4.0.0`):** Implements all cross-platform models, async network discovery parsers, deterministic scoring, pure-Dart Random Forest v2.1 inference, report exporters, and Material 3 user interfaces.
- **Kotlin (JVM target Java 17):** Implements Android-specific native networking (`MainActivity.kt`, 609 lines) and periodic background monitoring (`WifiWatchdogJobService.kt`, 290 lines) targeting Android API 21–35 (`compileSdk 34`).
- **Python 3:** Runs the offline machine learning training, debiased corpus synthesis, 11-scenario stress-test harness, and 300 DPI report figure generation in Google Colab (`ml/train_local_ai_colab.ipynb`), as well as CI adaptive icon foreground transparency processing (`python3-pil`).

### 5.2.2 Frameworks and Libraries
The mobile runtime uses **Flutter 3.22.x (Material 3)** with only **three third-party runtime packages** declared in `pubspec.yaml` to minimise attack surface and binary size: `network_info_plus: ^5.0.1` (fallback Wi-Fi telemetry), `permission_handler: ^11.3.1` (optional Location and Notification prompts), and `qr_flutter: ^4.1.0` (offline ZXing Guest Wi-Fi QR rendering). Development and QA rely on `flutter_test`, `flutter_lints: ^3.0.0`, and `flutter_launcher_icons: ^0.14.1`. Model training uses `scikit-learn`, `numpy`, and `matplotlib`.

### 5.2.3 IDEs and Tools
Development was carried out in Visual Studio Code with Flutter/Dart and Kotlin tooling, paired with Android SDK Platform Tools (`adb`) for physical smartphone verification, Google Colab for reproducible Random Forest training, and GitHub Actions for cloud release builds.

### 5.2.4 Version Control System
Source code, ML training notebooks, documentation, and CI workflows are versioned in Git and hosted on GitHub (`https://github.com/IV4N666/Moblie-fyp`, branch `main`), using structured phase commits and automated workflow verification on every push.

### 5.2.5 Operating System Used
Local engineering and physical Android testing were performed on Windows 11, while clean reproducible CI analysis, unit/widget testing, icon generation, and Android APK/AAB signing executed on `ubuntu-latest` GitHub Actions runners.

## 5.3 System Configuration and Setup

### 5.3.1 Native Android and Permission Setup
Because *Wi-Fi Security Guardian* operates strictly offline without a remote server, the "backend" consists of the native Android platform services registered in `android/app/src/main/AndroidManifest.xml`. Only eight permissions are declared: four standard network permissions (`INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE`), two optional Watchdog permissions (`POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`), and two optional Wi-Fi SSID/channel permissions (`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`). Unused legacy declarations (`NEARBY_WIFI_DEVICES` and `usesCleartextTraffic`) were removed, `android:allowBackup="false"` disables cloud backup extraction of local network history, and `WifiWatchdogJobService` is locked with `android:exported="false"` and `BIND_JOB_SERVICE`.

### 5.3.2 Frontend and Startup Initialisation Setup
In `lib/main.dart`, application startup executes deterministic asynchronous initialisation before mounting `WifiGuardianApp`:
1. `WidgetsFlutterBinding.ensureInitialized()` prepares the platform channel engine.
2. `await AppStoragePaths.init()` queries Android's private `Context.getFilesDir()` via `AndroidLanBridge.getAppFilesDir()` and automatically migrates any legacy `app_flutter/` files.
3. `AppSettingsService().reloadFromDisk()` and `HistoryService().reloadFromDisk()` restore user preferences and per-network whitelists.
4. `await LocalAiForest.load()` preloads the bundled 20.8 KB `assets/models/iot_ai_forest.json` forest into memory so AI inference is immediately ready without first-tap latency.

### 5.3.3 Build Tools and Package Managers
Dart packages are resolved deterministically via `flutter pub get`, while Android release packaging is handled by Gradle (Java 17) with `flutter_lints` enforced through `analysis_options.yaml` (`prefer_const_constructors`, `prefer_const_declarations`, `use_build_context_synchronously`). In CI, a lightweight Python Pillow flood-fill script clears white corners on `assets/icons/app_icon_foreground.png` while preserving the central white Wi-Fi emblem inside the Warm Mocha shield, followed by `flutter_launcher_icons`, `flutter build apk --release`, and `flutter build appbundle --release` with Flutter icon tree-shaking enabled.

## 5.4 Local Storage and Database Implementation

### 5.4.1 Local Storage Schema Design
To keep the footprint minimal and eliminate native SQLite plugin overhead, persistent state is implemented using structured local JSON files managed by `AppStoragePaths`, `AppSettingsService`, and `HistoryService`, supplemented by Android `SharedPreferences` for the background watchdog. As defined in Table 4.3, `guardian_history.json` uses a schema-version-2 per-network bucket map keyed by `NetworkContext.networkKey` (`"<lowercase_ssid>|<cidr>"`, e.g., `home-5g|192.168.1.0/24`), isolating home whitelists from hotel or cafe networks sharing identical `192.168.1.0/24` subnets.

### 5.4.2 Persisted Collections and Bundled Reference Registries
Three static in-app knowledge registries complement the dynamic JSON buckets:
- **Vulnerability Registry (`VulnerabilityDatabase`):** 29 curated bilingual port records (27 penalty-bearing rules plus two zero-penalty encrypted reference entries for SSH 22 and HTTPS 443).
- **Universal IEEE OUI Registry (`VendorLookupService`):** 274 verified universal unicast MA-L prefixes (`(firstByte & 0x03) == 0`) covering routers, mesh nodes, smartphones, laptops, televisions, surveillance cameras, printers, NAS units, and IoT chipsets.
- **Bundled AI Model (`assets/models/iot_ai_forest.json`):** Minified JSON array of 32 trained decision trees (20.8 KB) storing split feature indices, thresholds, left/right child indices, and class-probability leaves.

### 5.4.3 Atomic Write Queue and Corruption Recovery
Instead of synchronous writes that risk jank or half-written files on app termination, `AppStoragePaths.writeJsonAtomic()` serialises concurrent writes per file path through a chained `Future` queue, writes the payload to `<file>.tmp`, and atomically renames `<file>.tmp` onto `<file>`. On startup, any truncated or malformed JSON file is caught cleanly and replaced with safe defaults rather than crashing the application. Legacy flat v1 history files are automatically migrated into the first real Wi-Fi bucket on first scan.

### 5.4.4 Storage Isolation and Demo Mode Sandbox
Demo Mode uses a separate in-memory map (`_demoCompletedSteps`) inside `HistoryService` and never mutates real disk buckets, aliases, or `knownSafeIps`. Toggling Demo Mode invokes `clearDemoState()` so presenter interactions leave household records completely untouched.

## 5.5 Key Modules and Features Developed

Per the FCI implementation guidelines, each major module below documents its functionality and technologies, architectural code/UI artefacts, structured algorithm pseudocode, and inter-module integration.

### 5.5.1 Five-Stage Non-Root Network Discovery and Identity Module
**Functionality and Technologies:** Implemented across `ScannerService` (1,397 lines), `LanIdentityService` (1,341 lines), `NetworkInfoService` (455 lines), `VendorLookupService` (631 lines), and `MainActivity.kt` (609 lines). It solves Android 11–15's `/proc/net/arp` ban by orchestrating five time-weighted stages: (1) two-wave multicast/IoT broadcasts (25 core mDNS services, SSDP/UPnP, miIO, Kasa XOR-0xAB, Tapo TDP v2, WiZ, WS-Discovery with per-wave random UUID, NetBIOS, CoAP RFC 7252, passive Tuya) plus native `NsdManager` (8 service types) and Phase-0 UDP port harvesting (`1900, 5353, 5683`); (2) 72-thread Kotlin unprivileged `IPPROTO_ICMP` + UDP `:33434` sweep with 4 ms pacing; (3) batched TCP wake and RST sweep; (4) Kernel L2 ARP timing oracle (`probeL2ArpOracle` on TCP `:445`, 3,650 ms timeout vs. ~3,050 ms `EHOSTUNREACH` with 13 ms DTIM-safe pacing and a Proxy-ARP false-positive guard); and (5) 30-port TCP security audit, 6-protocol identity naming, 274-entry OUI lookup, and Private MAC detection.

**Code and Architecture Artefact:** The native Kotlin `probeL2ArpOracle` implementation is listed verbatim in Appendix D (Excerpt D.1), and the resulting five-stage data flow is illustrated in Figure 3.2.

**Algorithm Pseudocode (Non-Root 5-Stage Discovery & L2 ARP Oracle):**
```text
BEGIN ScanHomeSubnet(networkContext)
    sessionId <- AndroidLanBridge.beginLanScan()   // MulticastLock + Wi-Fi Bind + NSD
    aliveMap <- {}
    hints <- {}

    // Stage 1: Multicast, IoT Broadcasts & Phase-0 UDP Harvesting
    hints <- RunTwoWaveMdnsSsdpAndIotBroadcasts(networkContext.broadcastIp)
    MERGE AndroidLanBridge.getNsdHosts() AND ReadOsArpCache() INTO hints, aliveMap

    // Stage 2: Native Paced ICMP + UDP Wake (4 ms spacing)
    FOR EACH chunk OF 128 IPs IN remainingIps DO
        IF scanCancelled THEN BREAK
        MERGE AndroidLanBridge.fastIcmpAndUdpSweep(chunk, 520ms) INTO aliveMap
    END FOR

    // Stage 3: Active Batched TCP Wake & RST Confirmation (5–10 hosts/batch)
    ProbeWakePortsAndTreatTcpRstAsAlive(remainingIps, aliveMap)

    // Stage 4: Non-Root Kernel L2 ARP Stealth Oracle (13 ms spacing)
    stealthHits <- {}
    detectedProxyArp <- FALSE
    FOR EACH wave OF 64 IPs IN quietIps DO
        (direct, stealth) <- AndroidLanBridge.arpStealthSweep(wave, 3650ms)
        MERGE direct INTO aliveMap
        IF wave.length >= 6 AND stealth.length >= wave.length - 1 THEN
            detectedProxyArp <- TRUE
            BREAK
        END IF
        MERGE stealth INTO stealthHits
    END FOR
    IF NOT detectedProxyArp AND stealthHits.length <= 35 AND
       (quietIps.length < 6 OR stealthHits.length < quietIps.length - 1) THEN
        MERGE stealthHits INTO aliveMap   // Rejects Proxy-ARP false positives
    END IF

    // Stage 5: 30 TCP Ports + Phase-0 UDP + 6-Protocol Naming + 274 OUI
    devices <- AuditConfirmedHostsInParallel(aliveMap, hints, concurrency = 6)
    AndroidLanBridge.endLanScan(sessionId)
    RETURN devices
END
```

**Integration:** Feeds `List<DiscoveredDevice>` and real-time `ScannerProgress` (stage index, percentage, smoothed ETA, found count) into `DashboardScreen`, `SecurityScoringService`, `HistoryService`, and `ScanSummaryScreen`.

### 5.5.2 Vulnerability Auditing and Anti-Dilution Scoring Module
**Functionality and Technologies:** Implemented in `VulnerabilityDatabase` (1,093 lines) and `SecurityScoringService` (107 lines). Audits 33 actively checked service ports (30 TCP probes plus 3 harvested Phase-0 UDP ports) against 29 bilingual vulnerability definitions containing CVSS v3.1 scores, CWE IDs, OWASP IoT tags, household analogies, and interactive `FixStep` checklists.

**Code and UI Artefact:** The anti-dilution scoring logic is reproduced verbatim in Appendix D (Excerpt D.2). Figure 5.1 illustrates the Home Score Gauge, Top Priority Fix card, Devices inventory, and Protect tools in Family Mode, while Figure 5.2 shows the Device Detail view with the Private MAC educational banner, interactive remediation checklist, and offline assistant.

*(Insert Android screenshot composite showing: (a) Home Tab with Wi-Fi status bar, 0–100 Score Gauge, and Top Priority Fix; (b) Devices Tab with search and 5-chip + Category filter; (c) Protect Tab cards.)*  
*Figure 5.1: Three-Tab Family Mode Interface (Home Checkup, Devices Inventory, and Protect Tools)*

*(Insert Android screenshot showing Device Detail header with "Private MAC / 隐私随机 MAC" educational banner, interactive fix checklist checkboxes, and Offline AI Security Assistant Q&A.)*  
*Figure 5.2: Device Detail Screen Showing Private MAC Educational Badge, Fix Checklist, and Offline Assistant*

**Algorithm Pseudocode (Anti-Dilution Household Scoring):**
```text
BEGIN EvaluateNetworkHealth(devices)
    IF devices IS EMPTY THEN RETURN NetworkAuditResult(score = 100, tier = EXCELLENT)

    totalScore <- 0
    criticalCount <- 0
    highCount <- 0
    unknownUntrustedCount <- 0

    FOR EACH d IN devices DO
        dScore <- CLAMP(100 - SUM(v.penaltyPoints FOR v IN d.vulnerabilities), 0, 100)
        totalScore <- totalScore + dScore
        IF d HAS CRITICAL vulnerability THEN criticalCount <- criticalCount + 1
        ELSE IF d HAS HIGH vulnerability THEN highCount <- highCount + 1
        IF d.category == unknown AND NOT d.isTrusted THEN unknownUntrustedCount++
    END FOR

    netScore <- ROUND(totalScore / devices.length)
    IF criticalCount > 0 THEN netScore <- netScore - MIN(criticalCount * 5, 15)
    IF unknownUntrustedCount > 3 THEN netScore <- netScore - 8

    // Anti-Dilution Severity Ceilings
    IF criticalCount > 0 AND netScore > 69 THEN netScore <- 69
    ELSE IF highCount > 0 AND netScore > 84 THEN netScore <- 84

    RETURN NetworkAuditResult(score = CLAMP(netScore, 0, 100), tier = MapTier(netScore))
END
```

**Integration:** Drives `ScoreGauge`, the Home Tab `#1 Top Priority Fix` card, `DeviceDetailScreen` live Re-Check recalculation, `ScanSummaryScreen` historical score deltas, and all four `ReportExportService` outputs.

### 5.5.3 On-Device Explainable Random Forest AI v2.1 and Anomaly Module
**Functionality and Technologies:** Trained offline in Google Colab (`ml/train_local_ai_colab.ipynb`) using scikit-learn `RandomForestClassifier(n_estimators=32, max_depth=8, min_samples_leaf=3, max_features='sqrt', class_weight='balanced')` on a debiased `N = 14,000` corpus and exported into a 20.8 KB pure-JSON file (`assets/models/iot_ai_forest.json`). At runtime, `LocalAiForest` (271 lines) extracts 18 numerical features per device (detailed in Table 5.4) and computes both the four-class probability distribution and **Leaf-Risk-Weighted Tree-Path Risk Attribution** (excluding non-actionable identifiers `category_id`, `has_printer_or_media`, and `rtt_ms_capped`, and inverting protective features `has_https_or_ssh` and `is_trusted`). `AnomalyDetectionService` (355 lines) blends the ML output with seven role-specific behavioural rule baselines (Baselines 1, 2, 3, 4, 4B, 5, and 6) using a Rule-Floor plus ML-Elevation equation:

$$\text{FinalScore} = \mathrm{clamp}_{[0,1]}\!\left(\max\!\left(S_{\text{rule}},\; 0.65\,S_{\text{rule}} + 0.35\,S_{\text{ML}},\; \mathbb{I}(C_{\text{ML}} \ge 0.55)\cdot 0.85\,S_{\text{ML}}\right)\right)$$

**Code and Evaluation Artefact:** The Dart 3 record-destructuring XAI loop is shown verbatim in Appendix D (Excerpt D.3), the compact JSON array layout is documented in Section 5.6.3, and the v2.1 confusion matrix and feature importances are presented in Figure 6.1.

**Algorithm Pseudocode (Pure-Dart RF v2.1 Compact Node-Array Inference & Tree-Path XAI):**
```text
BEGIN PredictDeviceAnomaly(device)
    x <- Extract18Features(device)
    probSum <- [0.0, 0.0, 0.0, 0.0]
    driverWeights <- {}

    FOR EACH tree IN forest.trees (32 compact node-array trees) DO
        nodeIdx <- 0
        pathSplits <- []
        WHILE tree[nodeIdx][0] != -1 DO
            featIdx <- tree[nodeIdx][0]
            thresh  <- tree[nodeIdx][1]
            wentRight <- (x[featIdx] > thresh)
            APPEND (featIdx, wentRight) TO pathSplits
            nodeIdx <- IF wentRight THEN tree[nodeIdx][3] ELSE tree[nodeIdx][2]
        END WHILE

        // Leaf node format: [-1, p0, p1, p2, p3] scaled in permille (~1000)
        leaf <- NormalisePermille(tree[nodeIdx][1..4])
        probSum <- probSum + leaf
        leafRisk <- 0.25 * leaf[1] + 0.60 * leaf[2] + leaf[3]

        IF leafRisk >= 0.25 THEN
            seenInTree <- {}
            FOR EACH (featIdx, wentRight) IN pathSplits DO
                IF featIdx IN {0, 13, 16} THEN CONTINUE
                triggersRisk <- IF featIdx IN {7, 17} THEN NOT wentRight ELSE wentRight
                IF triggersRisk AND seenInTree.add(featIdx) THEN
                    driverWeights[featIdx] <- driverWeights[featIdx] + leafRisk
                END IF
            END FOR
        END IF
    END FOR

    probs <- probSum / SUM(probSum)
    score <- CLAMP(0.25 * probs[1] + 0.60 * probs[2] + probs[3], 0.0, 1.0)
    topDrivers <- NormaliseTop3Drivers(driverWeights) IF score >= 0.20 ELSE []
    RETURN LocalAiPrediction(score, probs, MAX(probs), topDrivers)
END
```

**Integration:** Consumed by `AnomalyDetectionScreen` (displaying tappable cards with top-three bilingual XAI driver pills and plain-language advice) and `DeviceDetailScreen`'s offline interactive Q&A assistant.

### 5.5.4 Gateway HTTPS/DNS Self-Check, Wi-Fi Encryption/Channel Analyser, and Guest QR Module
**Functionality and Technologies:** Three dedicated defence modules protect the wireless boundary itself:
- **Gateway & DNS Check (`GatewaySecurityService`, 326 lines):** Probes router ports `80/443/8443`, validates HTTPS redirects strictly against the same gateway IP (`isValidGatewayHttpsRedirect`) to block LAN MITM spoofing, executes an RFC 2606 `wg-<nonce>.invalid` lookup to detect DNS hijacking, and classifies IPv4 and IPv6 DNS servers against 21 trusted resolvers and strict RFC 4193 `fc00::/7` ULA rules.
- **Wi-Fi Radio & Channel Analyser (`WifiRadioService`, 370 lines; `WifiHealthScreen`, 766 lines):** Reads `WifiInfo.currentSecurityType` on Android 12+ (`API 31+`) with automatic Android 10–11 fallback parsing `ScanResult.capabilities`, grades `WPA3/OWE/Enterprise` (`strong`), `WPA2` (`good`), and `WEP/WPA/OPEN` (`weak`), scans up to 40 nearby APs across 2.4, 5, and 6 GHz, models `±2` adjacent-channel overlap on 2.4 GHz (exact channel on 5/6 GHz), and renders an interactive bar chart marking the current channel against the cleanest recommended channel (`1/6/11` on 2.4 GHz; `36–48/149–161` on 5 GHz; PSC channels on 6 GHz).
- **Offline Guest Wi-Fi QR Card (`GuestWifiQrPayload`, `GuestWifiQrScreen`, 440 lines):** Builds standard ZXing `WIFI:T:<sec>;S:<ssid>;P:<pass>;[H:true;];` payloads escaping `\ ; , : "`, generates 12-character passwords locally via `Random.secure()`, and guides homeowners to isolate visitors and smart cameras onto Guest Wi-Fi.

**UI and Code Artefact:** Figure 5.3 displays the Wi-Fi Encryption and RF Channel Congestion Analyser alongside the offline Guest Wi-Fi QR card, while the exact ZXing escaping routine is listed in Appendix D (Excerpt D.4).

*(Insert Android screenshot composite showing: (a) Wi-Fi Encryption & RF Channel Congestion Analyser bar chart recommending Channel 11; (b) Offline Guest Wi-Fi QR Card.)*  
*Figure 5.3: Wi-Fi Encryption and RF Channel Congestion Analyser and Offline Guest Wi-Fi QR Card*

**Algorithm Pseudocode (2.4 / 5 / 6 GHz RF Channel Congestion Recommender):**
```text
BEGIN AnalyseWifiChannels(context, nearbyAps)
    protocol <- context.securityType
    IF protocol IS EMPTY THEN protocol <- ParseCapabilitiesForMatchingSsid(nearbyAps, context.ssid)
    grade <- ClassifyEncryption(protocol)

    pool <- IF band == "6 GHz" THEN [5,21,37,53,69,85,101,117]
            ELSE IF band == "5 GHz" THEN [36,40,44,48,149,153,157,161]
            ELSE [1, 6, 11]

    FOR EACH ch IN candidateChannels DO
        score <- 0
        FOR EACH ap IN bandAps DO
            diff <- ABS(ap.channel - ch)
            IF band == "2.4 GHz" THEN
                score <- score + (3 IF diff == 0 ELSE 2 IF diff == 1 ELSE 1 IF diff == 2 ELSE 0)
            ELSE IF diff == 0 THEN score <- score + 3
        END FOR
        RecordChannelLoad(ch, score)
    END FOR

    recommendedCh <- ARGMIN(score FOR ch IN pool)
    congestion <- CROWDED IF overlapping >= 4 ELSE MODERATE IF overlapping >= 2 ELSE CLEAR
    RETURN WifiRadioHealthReport(grade, loads, recommendedCh, congestion)
END
```

**Integration:** Accessible directly from both the tappable Home Tab Wi-Fi status bar and dedicated cards inside the Protect Tab.

### 5.5.5 Background Anti-Piggybacking Watchdog, Dual-Mode UI, and Privacy-Redacted Sharing Module
**Functionality and Technologies:**
- **Native Background Watchdog (`WifiWatchdogJobService.kt`, 290 lines):** Runs via Android `JobScheduler` (`JOB_ID = 9488`, `NETWORK_TYPE_UNMETERED`, default 6-hour period, persisted across reboots). Before sending a single packet, it verifies direct non-VPN `TRANSPORT_WIFI`, RFC 1918 private addressing, and exact match against the saved `home_subnet` (`/22` CIDR key or legacy prefix). A 24-thread paced sweep (`4 ms` spacing) compares discovered IPs against `knownSafeIps` and posts a bilingual Android notification (`NOTIF_ID = 9489`) if unfamiliar hosts appear.
- **Dual-Mode Bilingual UI & Report Sharing (`DashboardScreen`, `DeviceDetailScreen`, `ReportExportService`, `ReportModal`):** Implements the three-tab Family `NavigationBar`, `Modes & Guardian Settings` sheet, Private MAC educational card in `DeviceDetailScreen`, four-format bilingual reports (`Markdown`, `HTML`, `JSON`, `CSV`) with `Privacy Mode` redaction, and native Android `Intent.ACTION_SEND` sharing via `MainActivity.launchShareSheet()`.

**Algorithm Pseudocode (Home-Subnet Guarded Background Watchdog Check):**
```text
BEGIN RunBackgroundWatchdogJob()
    wifiNet <- FindDirectNonVpnWifiNetwork()
    IF wifiNet IS NULL THEN RETURN JOB_COMPLETE

    (localIp, prefixLen) <- ReadIpv4LinkAddress(wifiNet)
    IF NOT IsPrivateRfc1918(localIp) THEN RETURN JOB_COMPLETE

    savedSubnet <- Prefs.getString("home_subnet")
    IF savedSubnet IS NOT EMPTY AND CurrentCidrKey(localIp, prefixLen) != savedSubnet THEN
        RETURN JOB_COMPLETE   // Never sweep hotel or public Wi-Fi
    END IF

    knownSafeIps <- Prefs.getStringSet("known_ips")
    discoveredIps <- Paced24ThreadIcmpUdpSweep(wifiNet, localIp, prefixLen, spacing = 4ms)
    strangers <- discoveredIps MINUS knownSafeIps MINUS {localIp}

    IF strangers IS NOT EMPTY AND HasNotificationPermission() THEN
        PostBilingualStrangerAlert(strangers.size, Prefs.getBoolean("is_zh"))
    END IF
    RETURN JOB_COMPLETE
END
```

**UI Implementation Figure:** As shown in Figure 5.4, switching to Expert Mode reveals the technical HUD, Gateway/DNS self-check sheet, and privacy-redacted report sharing modal with native Copy and Share controls, complementing the Family Mode interface already presented in Figure 5.1 and Figure 5.2.

*(Insert Android screenshot composite showing: (a) Expert Technical HUD & Subnet Data Grid; (b) Gateway HTTPS & DNS Self-Check sheet; (c) Report Export Modal with Privacy Mode toggle and Copy/Share buttons.)*  
*Figure 5.4: Expert Technical HUD, Gateway/DNS Self-Check, and Privacy-Redacted Report Export Modal*

**Integration:** Connects all discovery, scoring, AI, radio, and persistence outputs into one consistent workflow while synchronising `knownSafeIps` automatically to `WifiWatchdogJobService` whenever the homeowner trusts a device.

## 5.6 APIs and Native Platform Integration

### 5.6.1 Internal Platform API Architecture
Because the app is 100% offline with zero third-party cloud APIs, all cross-layer integration flows through a single typed Flutter `MethodChannel` named `wifi_guardian/lan` wrapped by `AndroidLanBridge`. On non-Android platforms (such as Linux CI test runners), `AndroidLanBridge` degrades gracefully with safe default return values so pure-Dart services remain fully testable.

### 5.6.2 Native MethodChannel Endpoints Implemented
Table 5.2 lists all 12 production MethodChannel methods implemented between `AndroidLanBridge` and `MainActivity.kt`.

*Table 5.2: Android Native MethodChannel API Specification (`wifi_guardian/lan`)*

| # | Method Name | Request Arguments | Return Payload | Purpose |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `getAppFilesDir` | None | `String` (absolute path) | Returns Android private `Context.getFilesDir()` for `AppStoragePaths` |
| 2 | `beginLanScan` | None | `Map` (`sessionId`, `localIp`, `gatewayIp`, `prefixLength`, `frequencyMhz`, `linkSpeedMbps`, `rssiDbm`, `securityType`, `dnsServers`, `deviceModel`) | Acquires `MulticastLock`, binds process to non-VPN Wi-Fi, starts 8-type `NsdManager` |
| 3 | `endLanScan` | `sessionId: int` | `bool` | Session-guarded cleanup releasing `MulticastLock`, NSD listeners, and Wi-Fi bind |
| 4 | `cancelLanScan` | None | `bool` | Sets volatile cancellation flag and increments `scanSession` immediately |
| 5 | `getWifiLinkInfo` | None | `Map?` (link telemetry + `securityType` + `deviceModel`) | Reads `ConnectivityManager.LinkProperties` & `WifiInfo` without Location permission |
| 6 | `getNsdHosts` | None | `Map<String, String>` (`ip -> serviceName`) | Returns deduplicated hosts resolved asynchronously by `NsdManager` |
| 7 | `fastIcmpAndUdpSweep` | `ips: List<String>`, `timeoutMs: int` | `Map<String, int>` (`ip -> rttMs`) | 72-thread 4 ms-paced unprivileged `IPPROTO_ICMP` + UDP `:33434` sweep |
| 8 | `arpStealthSweep` | `ips: List<String>`, `timeoutMs: int` | `Map` (`direct: Map`, `stealth: Map`) | 13 ms-paced Kernel L2 ARP timing oracle detecting silent/firewalled hosts |
| 9 | `getWifiSpectrumScan` | None | `List<Map>` (up to 40 APs: `ssid`, `bssid`, `freqMhz`, `levelDbm`, `capabilities`) | Reads deduplicated `WifiManager.scanResults` for RF channel congestion analysis |
| 10 | `shareText` | `subject: String`, `text: String` | `bool` | Launches native Android `Intent.ACTION_SEND` chooser on UI thread |
| 11 | `setWatchdogEnabled` | `enabled`, `intervalHours`, `knownIps`, `homeSubnet`, `isZh` | `bool` | Schedules or cancels `WifiWatchdogJobService` (`JobScheduler`, `JOB_ID = 9488`) |
| 12 | `syncWatchdogBaseline` | `knownIps`, `homeSubnet`, `isZh` | `bool` | Updates Watchdog `SharedPreferences` strictly with approved `knownSafeIps` |

### 5.6.3 JSON Payload Structures
Both the bundled AI v2.1 model (`assets/models/iot_ai_forest.json`) and JSON v2.1 audit reports (`ReportExportService.generateJsonReport`) use compact schemas. To minimise APK footprint to 20.8 KB, each decision tree inside `iot_ai_forest.json` is serialised as a nested list of flat numeric node arrays, where an internal split node has length 4 (`[featureIdx, threshold, leftChildIdx, rightChildIdx]`) and a leaf node has length 5 (`[-1, p0, p1, p2, p3]` scaled in permille summing to ~1,000):

```json
{
  "v": "2.1",
  "source": "Wi-Fi Security Guardian Colab RandomForest v2.1 (32 trees, N=14000, 18 features, debiased)",
  "classes": ["normal", "low", "suspicious", "critical"],
  "trees": [
    [
      [3, 0.071, 1, 2],
      [-1, 1000, 0, 0, 0],
      [5, 0.5, 3, 58]
    ]
  ]
}
```

### 5.6.4 Permission and Trust Boundary Mechanisms
Because there are no user accounts or cloud JWTs, authorisation relies on explicit local trust gates: (1) a one-time Authorised Home Network Consent dialog before the first live scan; (2) a Google Play-compliant pre-prompt Location Rationale dialog clarifying that Location is 100% optional and used strictly for reading the Wi-Fi SSID and nearby channels (never GPS); and (3) a strict RFC 1918 local-only validator (`NetworkInfoService.resolveAllowedLocalTarget`) preventing diagnostic tools from targeting public Internet servers.

## 5.7 Network Configuration and Release Packaging

### 5.7.1 Subnet Addressing and Mesh Configuration
`NetworkContext` reads native Android `LinkProperties` prefix lengths (or validates contiguous subnet masks via `submaskToPrefixLength`), computing exact broadcast addresses (`broadcastIp`) and canonical `cidrSubnetKey` strings. Home mesh deployments up to `/22` (1,022 usable hosts, such as TP-Link Deco `192.168.68.0/22`) are scanned end-to-end, while enterprise `/16` networks are automatically scoped to the local `/24` segment plus the default gateway to guarantee fast, respectful operation.

### 5.7.2 Port Configuration and Vulnerability Registry
Table 5.3 summarises the 33 actively audited service ports (30 TCP probes plus 3 Phase-0 UDP services) and 29 vulnerability entries, while Table 5.4 documents the 18 numerical features extracted for the Random Forest v2.1 classifier.

*Table 5.3: Curated High-Risk Service Port and Vulnerability Catalogue Summary*

| Severity Tier | Rule Count | Audited Ports (Penalty Points / CVSS v3.1) |
| :--- | :---: | :--- |
| **CRITICAL** | 5 | `23` Telnet (-35 / 9.8), `2323` Mirai Telnet (-35 / 9.8), `6379` Redis (-30 / 9.8), `27017` MongoDB (-30 / 9.1), `37777` Dahua DVR (-30 / 9.1) |
| **HIGH** | 8 | `21` FTP (-25 / 7.5), `69` TFTP\* (-20 / 7.5), `161` SNMP\* (-20 / 7.5), `1900` UPnP UDP (-20 / 7.5), `3306` MySQL (-20 / 7.3), `5432` PostgreSQL (-20 / 7.3), `5900` VNC (-20 / 7.8), `8000` Hikvision (-20 / 7.5) |
| **MEDIUM** | 11 | `80` HTTP (-20 / 6.5), `445` SMB (-15 / 6.5), `1883` MQTT (-15 / 6.5), `1935` RTMP (-15 / 5.9), `3389` RDP (-15 / 6.5), `5683` CoAP UDP (-15 / 5.8), `8080` HTTP-Alt (-15 / 5.8), `8081` MJPEG (-15 / 6.1), `8554` RTSP-Alt (-15 / 6.5), `8888` HTTP-Alt (-15 / 5.4), `554` RTSP (-10 / 6.5) |
| **LOW (Penalty)** | 3 | `9100` JetDirect RAW (-10 / 4.3), `5353` mDNS UDP (-5 / 3.1), `6668` Tuya LAN (-5 / 3.7) |
| **LOW (0-Penalty Ref)** | 2 | `22` SSH (0 / 3.1), `443` HTTPS (0 / 0.0) — encrypted reference entries, never penalised |

*\*Ports `69` (TFTP) and `161` (SNMP) reside in `VulnerabilityDatabase` for on-demand evaluation via `CustomPortScanScreen`, while the 33 automated residential scan ports comprise 30 TCP probes (`22` risky + `2` encrypted `22/443` + `6` identification ports `631, 1400, 7000, 8008, 8443, 62078`) plus 3 Phase-0 UDP services (`1900, 5353, 5683`).*

*Table 5.4: On-Device Random Forest v2.1 Feature Vector Definition (18 Features)*

| Index | Feature Name | Type / Range | Role in Anomaly Profiling & XAI |
| :---: | :--- | :--- | :--- |
| 0 | `category_id` | Integer `0–7` | Encodes inferred device role (excluded from actionable XAI drivers) |
| 1–3 | `open_port_count`, `insecure_port_count`, `insecure_ratio` | Count / `[0,1]` | Measures total exposure density and ratio of unencrypted services |
| 4–6 | `has_telnet_backdoor`, `has_legacy_cleartext`, `has_http_plain` | Binary `{0,1}` | Flags Telnet (`23/2323`), legacy cleartext (`21/69/161/5900`), and HTTP (`80/8080/8888`) |
| 7 | `has_https_or_ssh` | Binary `{0,1}` | Protective signal (`443/8443/22`); inverted in XAI attribution |
| 8–12 | `has_camera_stream`, `has_iot_protocol`, `has_upnp_ssdp`, `has_workstation_svc`, `has_db_port` | Binary `{0,1}` | Flags surveillance (`554/8000/8554/37777`), IoT (`1883/5683/6668`), UPnP (`1900`), PC (`135/445/3389`), and DB (`3306/5432/6379/27017`) |
| 13 | `has_printer_or_media` | Binary `{0,1}` | Context indicator (`631/1400/7000/8008/9100/62078`); debiased in v2.1, excluded from XAI |
| 14–16 | `has_banner_leak`, `max_cvss_score`, `rtt_ms_capped` | Binary / `0–10` / `ms` | Service banner disclosure, peak CVSS v3.1 score, and equalised RTT (excluded from XAI) |
| 17 | `is_trusted` | Binary `{0,1}` | Homeowner whitelist state; protective signal inverted in XAI attribution |

### 5.7.3 Automated CI/CD Deployment and Release Packaging
`.github/workflows/build_apk.yml` executes a reproducible release pipeline on every push to `main`: scaffolding the Android project under production package `com.ivan.wifi_guardian_app`, injecting R8/ProGuard rules and optional Play Store keystore credentials from GitHub Secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`), generating transparent adaptive icons via Pillow, running `flutter analyze` and `flutter test`, building both the release `.apk` and Play Store `.aab` with icon tree-shaking enabled, generating `.apk.sha256`, and publishing verified binaries to GitHub Releases.

## 5.8 Security Measures

### 5.8.1 Input Validation, Sanitisation, and Target Guarding
All user-entered hostnames or IP targets in `CustomPortScanScreen` and `PingDiagnosticScreen` pass through `NetworkInfoService.normalizeTargetHost()` and post-DNS `resolveAllowedLocalTarget()`, strictly rejecting public IPv4/IPv6 addresses, decimal/hexadecimal integer IP encodings (`134744072`, `0x08080808`), octal leading zeros (`010.010.010.010`), and URL userinfo spoofs (`http://192.168.0.1@evil.com`). Exported CSV reports neutralise spreadsheet formula/DDE injection (`=`, `+`, `-`, `@`, `|`), while HTML and Markdown reports escape HTML tags, backticks, and pipe delimiters. Gateway HTTPS redirect checks enforce strict same-host IP equality (`isValidGatewayHttpsRedirect`), and DNS decompression enforces a 16-jump pointer loop guard.

### 5.8.2 Access Control and Operational Mode Separation
Rather than multi-tenant RBAC (unnecessary in a local single-user mobile app), access control is enforced at two boundaries: (1) separation between simplified Family Mode and advanced Expert Mode (hiding custom port sweeping and engine tuning from casual household members); and (2) strict anti-piggybacking whitelist governance, where newly discovered hosts remain flagged as `NEW` across repeated scans until explicitly approved by the homeowner, and any MAC address change on a previously trusted IP immediately re-triggers a spoofing alert.

### 5.8.3 Error Handling and Defensive Resilience
Every native Kotlin call wraps `SecurityException`, `SocketTimeoutException`, `NoRouteToHostException`, and `TransactionTooLargeException` cleanly, returning structured empty/false fallbacks rather than crashing the Activity. `MainActivity` uses a bounded 72-thread `ThreadPoolExecutor` with 30-second core thread timeout, `CopyOnWriteArrayList` for concurrent `NsdManager` listeners, and an `AtomicLong` `scanSession` guard preventing stale scans from releasing an active scan's locks.

## 5.9 Challenges Encountered and Solutions

### 5.9.1 Technical Challenges Encountered
Five major engineering challenges surfaced during mobile development and testing:
1. **Android 11–15 Non-Root Discovery Blindness:** SELinux blocked `/proc/net/arp`, leaving firewalled Windows laptops and silent Android/iOS handsets invisible to standard TCP connect sweeps.
2. **Wi-Fi DTIM Buffer Drops and Proxy-ARP False Positives:** Aggressive parallel scanning overflowed router multicast/broadcast CAB queues, while enterprise/hotel Proxy-ARP networks could trigger false stealth hits.
3. **Machine Learning Shortcut Learning in AI v2.0:** Stress testing the initial v2.0 model (`N = 12,000`) revealed two subtle blind spots: a MacBook exposing both AirPlay (`7000`) and critical Redis (`6379`) was downgraded by a `has_printer_or_media` shortcut, and a NAS with five safe ports plus Telnet (`23`) fell below an `insecure_ratio <= 0.167` threshold.
4. **Cross-Network Whitelist Contamination and Demo Pollution:** Devices on identical `192.168.1.0/24` hotel and home subnets previously collided in flat JSON storage, and ticking fix steps in Demo Mode polluted real disk state.
5. **Narrow-Screen High-Font-Scale Overflows:** Under 360 × 640 dp screens at 1.5× accessibility scaling, device-tile badges, scan ETA rows, and the RF channel bar chart overflowed vertically or horizontally.

### 5.9.2 Engineering Solutions Implemented
Table 5.5 pairs each challenge with its verified engineering resolution.

*Table 5.5: Key Implementation Challenges and Engineering Solutions*

| Challenge | Verified Engineering Solution | Affected Module(s) |
| :--- | :--- | :--- |
| Android 11–15 `/proc/net/arp` ban | Built native Kotlin `probeL2ArpOracle` (3,650 ms TCP timeout vs. ~3,050 ms `EHOSTUNREACH`) + unprivileged `IPPROTO_ICMP` + 6-protocol naming + `NsdManager` | `MainActivity.kt`, `ScannerService`, `LanIdentityService` |
| DTIM packet drops & Proxy-ARP | Enforced 4 ms ICMP pacing, 13 ms ARP pacing (~7.5 req/100 ms), 5–10 host TCP batches, and a wave/total Proxy-ARP rejection threshold (`> 35` or `>= wave - 1`) | `MainActivity.kt`, `ScannerService` |
| AI v2.0 shortcut learning & XAI bug | Debiased corpus to v2.1 (`N = 14,000`), injected mixed-benign + critical corner cases, equalised RTT distributions across classes, fixed `seenInTree` order in XAI, and enforced 11/11 stress assertions | `train_local_ai_colab.ipynb`, `LocalAiForest` |
| Cross-network & Demo pollution | Migrated `HistoryService` to schema v2 buckets keyed by `<ssid>\|<cidr>`, added atomic `.tmp -> rename` I/O, and isolated Demo checklists in memory | `HistoryService`, `AppStoragePaths` |
| 360 dp × 1.5× UI overflows | Wrapped rows in `Expanded`/`Flexible`/`Wrap`, moved tile meta-chips into subtitles, expanded channel chart height to `152 dp` with `height: 1.05`, and locked CI with an automated 360 dp × 1.5× widget test | `DashboardScreen`, `WifiHealthScreen`, `DeviceDetailScreen`, `test/smoke_test.dart` |

## 5.10 Summary

This chapter documented the full implementation of *Wi-Fi Security Guardian* across Dart, Kotlin, and Google Colab, following the four-tier design in Chapter 4 while resolving practical non-root Android, machine learning debiasing, atomic persistence, and small-screen UX challenges. Chapter 6 presents the unit, integration, system, security, machine learning, usability, and acceptance evaluation verifying the finished system.

# Chapter 5: Implementation

## 5.1 Deployment

During Phase 1, the core network auditing workflow was validated through a Python and Tkinter desktop prototype. While that prototype confirmed the feasibility of automated local scanning and deterministic risk scoring, everyday homeowners rarely keep a laptop running with administrator privileges and packet-capture drivers just to check their home Wi-Fi. Therefore, in Phase 2, the system was re-engineered and deployed as a standalone, zero-root Android mobile application named *Wi-Fi Security Guardian*.

The final implementation preserves the four-tier architecture defined in Chapter 3 while adapting every layer to run directly on consumer Android smartphones (Android 5.0 API 21 through Android 15 API 35). All discovery, vulnerability assessment, behavioural anomaly scoring, and report generation execute locally on the handset without requiring any external cloud server, user account, or paid API key. Table 5.1 maps the main implemented modules to the original project objectives.

**Table 5.1: Mapping of Implemented Modules to Project Objectives**

| Module / Subsystem | Core Files | Project Objective Addressed |
| :--- | :--- | :--- |
| Native Android LAN Bridge & Discovery Engine | `MainActivity.kt`, `android_lan_bridge.dart`, `network_info_service.dart`, `scanner_service.dart`, `lan_identity_service.dart` | Objective 2 & Objective 3 (Non-intrusive, multi-protocol local device discovery without root) |
| Vulnerability & Security Scoring Engine | `security_scoring_service.dart`, `vendor_lookup_service.dart`, `hidden_camera_service.dart` | Objective 3 (Curated IoT port probing, 0–100 penalty scoring, 5-tier risk classification) |
| On-Device Explainable AI Anomaly Engine | `local_ai_service.dart`, `anomaly_detection_service.dart`, `assets/models/iot_ai_forest.json`, `ml/train_local_ai_colab.ipynb` | Objective 3 & FYP 1 Section 5.2.2 (Offline behavioural anomaly detection with human-readable explanations) |
| Gateway & DNS Self-Check Module | `gateway_security_service.dart` | Objective 3 (Read-only router HTTPS check and RFC 2606 DNS hijack detection) |
| Anti-Piggybacking Baseline & Background Watchdog | `history_service.dart`, `WifiWatchdogJobService.kt` | Objective 3 (Persistent household whitelist diff and periodic Wi-Fi intruder alerts) |
| Dual-Mode Presentation & Reporting Layer | `dashboard_screen.dart`, `scan_summary_screen.dart`, `device_detail_screen.dart`, `expert_dashboard_view.dart`, `report_export_service.dart` | Objective 2 & Objective 4 (Accessible Family Mode, technical Expert Mode, multi-format reports) |

---

## 5.2 Development Environment

The final mobile system and its offline machine learning pipeline were built using a lightweight toolchain chosen for cross-device stability and reproducible builds.

### 5.2.1 Programming Languages Used
- **Dart (SDK >= 3.0.0):** Used for all cross-platform Flutter application logic, asynchronous socket probes, deterministic security scoring, pure-Dart Random Forest inference, and user interface rendering.
- **Kotlin (JVM 17):** Used on the Android native platform layer (`MainActivity.kt` and `WifiWatchdogJobService.kt`) to access low-level Android networking APIs (`ConnectivityManager`, `WifiManager`, `NsdManager`, `Os.socket` ICMP, and `JobScheduler`) that are not exposed directly to Dart.
- **Python 3 (Google Colab):** Used offline to construct the 18-feature behavioural training dataset, run the 4-model ablation benchmark with `scikit-learn`, plot evaluation figures, and export the compact JSON Random Forest weights.

### 5.2.2 Frameworks and Libraries
- **Flutter (3.22.x Stable):** Primary UI framework providing responsive Material Design widgets, custom canvas drawing (`ScoreGauge`), and smooth asynchronous state updates.
- **Minimal Dart Dependencies:** To keep the APK compact and avoid fragile third-party native binaries, only two runtime packages are declared in `pubspec.yaml`: `network_info_plus` (^5.0.1) for basic Wi-Fi metadata fallback and `permission_handler` (^11.3.1) for runtime permission prompts. All protocol parsers (mDNS, SSDP, NetBIOS, Xiaomi miIO, TP-Link Kasa XOR, WS-Discovery), report generators, and Random Forest inference are written in pure Dart.
- **Native Android SDK (Zero Extra Gradle Dependencies):** Uses built-in Android platform APIs (`android.net.ConnectivityManager`, `android.net.wifi.WifiManager`, `android.net.nsd.NsdManager`, `android.system.Os`, `android.app.job.JobScheduler`, and `android.app.NotificationManager`).
- **scikit-learn, NumPy, and Matplotlib (Offline Training Only):** Used exclusively inside `ml/train_local_ai_colab.ipynb` to train and evaluate the Random Forest classifier before exporting the static JSON weights.

### 5.2.3 IDEs and Tools
- **Visual Studio Code & Android Studio:** Used for Dart/Flutter code editing, Kotlin inspection, and Android APK verification.
- **Google Colab (Python 3 Compute Engine):** Used to train, cross-validate, and benchmark the on-device machine learning models.
- **GitHub Actions:** Automated Continuous Integration and Delivery (CI/CD) pipeline for running `flutter analyze`, executing `flutter test`, generating custom launcher icons, compiling release APKs, and publishing SHA-256 checksums.

### 5.2.4 Version Control System
- **Git and GitHub:** Source code, regression tests, Colab notebooks, and release artefacts are version-controlled on GitHub (`https://github.com/IV4N666/Moblie-fyp`) with automated build workflows triggered on every push to the `main` branch.

### 5.2.5 Operating Systems Used
- **Development Host:** Windows 11 (64-bit) for local coding and documentation.
- **CI Build Environment:** Ubuntu Latest (`ubuntu-latest`) on GitHub Actions with Zulu OpenJDK 17 and Flutter 3.22.x.
- **Target Deployment Platform:** Physical Android smartphones (tested on Android 13–15 home Wi-Fi environments) and 64-bit Android emulators.

---

## 5.3 System Configuration and Setup

### 5.3.1 Local Engine and Native Bridge Setup
Unlike client-server web applications, the tool does not host an external backend server. Instead, the Flutter application communicates directly with the Android operating system through a named `MethodChannel` (`wifi_guardian/lan`) registered inside `MainActivity.kt`. This design keeps all scanning logic local to the phone, avoids network serialisation overhead to external servers, and eliminates privacy risks associated with uploading home network topology.

### 5.3.2 Frontend Setup
The presentation layer is structured around a single `MaterialApp` (`lib/main.dart`) styled with a warm, low-anxiety household colour palette (`#6D4C41` warm mocha, `#F5EFEB` soft cream, and clear green/amber/red status badges). Rather than forcing non-technical users into complex menus, the interface supports two instant switches in the top bar:
1. **Family Mode vs. Expert Mode:** Managed globally through `AppSettingsService` (`ChangeNotifier`), switching between plain-language home guidance and a technical diagnostic HUD.
2. **Bilingual Interface (English / Chinese):** Allows family members to toggle language immediately without restarting the application.

### 5.3.3 Build Tools and Package Managers
Dart packages are managed by `pub` (`pubspec.yaml`), while Android compilation uses Gradle orchestrated automatically by the Flutter toolchain. In `.github/workflows/build_apk.yml`, the CI runner scaffolds clean Android platform files, restores the custom Kotlin classes, manifest, assets, and Dart source code, verifies static analysis (`flutter analyze --no-pub --no-fatal-infos`), executes the full unit and widget test suite (`flutter test --no-pub`), generates adaptive launcher icons via `flutter_launcher_icons`, compiles the signed release binary (`flutter build apk --release --no-tree-shake-icons`), and computes its SHA-256 hash.

---

## 5.4 Local Data Storage Implementation

Because the application is designed to run completely offline with zero external database servers, local persistence uses lightweight, human-readable JSON files stored in the application's private sandbox directory (`resolveAppStorageFile()`).

### 5.4.1 Data Schema Design
Four local storage structures support the application:
1. **User Settings (`guardian_settings.json`):** Stores operation mode (`normal` or `expert`), UI language (`isChinese`), first-launch authorised network consent (`hasAcceptedTerms`), background watchdog toggle (`watchdogEnabled`), and custom port scan timeouts.
2. **Audit History & Anti-Piggybacking Baseline (`guardian_history.json`):** Stores past audit records (timestamp, overall score, device counts, SSID), custom device aliases, trusted whitelist flags, completed remediation checklist steps, and the known-device snapshot map (`ip -> {hostname, vendor, openPorts, trusted, lastSeen}`).
3. **On-Device AI Model Asset (`assets/models/iot_ai_forest.json`):** A read-only 25.2 KB bundled asset storing 32 serialised decision trees (`max_depth = 8`) in compact integer/float arrays: internal split nodes as `[featureIndex, threshold, leftChild, rightChild]` and leaf nodes as `[-1, p0, p1, p2, p3]` (class probabilities scaled in permille `0..1000`).
4. **Native Watchdog Baseline (`SharedPreferences: wifi_guardian_watchdog`):** Stores the `known_ips` string set, `home_subnet` prefix, and `is_zh` flag on Android so `WifiWatchdogJobService` can compare newly discovered hosts on the user's home Wi-Fi in the background without starting the Flutter Dart VM or sweeping foreign public networks.

### 5.4.2 Local Collections and Flat-File Mapping
Table 5.2 summarises the local files and their roles.

**Table 5.2: Local Storage Files and Persistence Roles**

| Storage File / Asset | Format | Scope | Primary Purpose |
| :--- | :--- | :--- | :--- |
| `guardian_settings.json` | JSON | App sandbox | Persists Family/Expert mode, language, consent gate, watchdog state |
| `guardian_history.json` | JSON | App sandbox | Persists audit trends, device aliases, trust whitelist, baseline diff |
| `assets/models/iot_ai_forest.json` | JSON (25.2 KB) | Bundled asset | 32-tree Random Forest v2.0 weights for 100% offline anomaly inference |
| `wifi_guardian_watchdog` | Android SharedPrefs | Native Android | Stores known household IPs for background `JobScheduler` alerts |

### 5.4.3 Data Synchronisation Triggers
Whenever a user completes a live scan or taps **Trust All** on the Scan Summary screen, `HistoryService.evaluateAndUpdateBaseline()` updates the persisted JSON snapshot and `AndroidLanBridge.syncWatchdogBaseline()` mirrors the latest IP set into Android `SharedPreferences` so background checks stay aligned with the user's trusted inventory.

### 5.4.4 Tools Used for Data Management
No external database server (such as MySQL or PostgreSQL) is required on the phone. Data serialisation uses Dart's built-in `dart:convert` library and Android's standard `SharedPreferences` API, keeping RAM usage minimal and ensuring zero configuration for end users.

---

## 5.5 Key Modules and Features Developed

### 5.5.1 Zero-Root Multi-Protocol Device Discovery (`MainActivity.kt`, `ScannerService`, `LanIdentityService`)
On modern Android (Android 10–15), direct access to `/proc/net/arp` and raw Layer 2 sockets is restricted by SELinux for non-root apps. To achieve reliable discovery across both standard `/24` home routers and `/22` mesh Wi-Fi systems (such as TP-Link Deco or Eero), a staged non-root pipeline was implemented:
1. **Wi-Fi Link Binding & Radio Telemetry:** `MainActivity.kt` acquires a `WifiManager.MulticastLock`, binds process sockets to `TRANSPORT_WIFI` while excluding `TRANSPORT_VPN` (preventing cellular/VPN routing leakage), extracts the exact CIDR prefix length, gateway IP, DNS servers, Wi-Fi frequency (`2.4 / 5 / 6 GHz`), link speed (`Mbps`), and signal strength (`dBm`), and starts `NsdManager` browsing across 8 high-yield smart-home service types (kept safely under AOSP `NsdService`'s 10-listener hard cap with serialized service resolution).
2. **In-Process ICMP + UDP High-Port Sweep:** A 72-thread Kotlin pool sends unprivileged `SOCK_DGRAM IPPROTO_ICMP` echo packets paced at 4 ms intervals (preventing router DTIM broadcast drops) alongside connected UDP probes to port `33434` (catching smartphones that drop ICMP but reply with `PortUnreachableException`).
3. **Two-Wave Passive & Broadcast IoT Discovery:** `LanIdentityService` sends non-intrusive LAN multicast/broadcast probes for mDNS (`224.0.0.251:5353`), SSDP/UPnP (`239.255.255.250:1900`), NetBIOS (`:137`), Xiaomi miIO (`:54321`), WS-Discovery (`:3702` for Windows PCs and ONVIF cameras), TP-Link Kasa XOR (`:9999`), Tapo (`:20002`), Tuya (`:6666/:6667`), WiZ (`:38899`), and CoAP (`:5683`).
4. **Kernel Layer 2 ARP Oracle (Stealth Host Detection):** For unresponsive IPs (such as Windows laptops with Public Firewall profiles or sleeping mobile devices), `probeL2ArpOracle()` attempts a bounded TCP connect to port `445`. When a host is truly offline, the Linux kernel fails ARP resolution and throws `NoRouteToHostException` (`EHOSTUNREACH`); when a host answers Layer 2 ARP but silently drops TCP SYN packets, the socket hits `SocketTimeoutException`. A Proxy-ARP sanity guard disables stealth flags if an entire unallocated range times out.

**Pseudocode — Multi-Stage Non-Root Android Discovery:**
```text
BEGIN scanSubnet(networkContext)
    CALL MainActivity.beginLanScan()   // MulticastLock + bindToWifi + NsdManager
    hostIps <- enumerateCidrHosts(networkContext.localIp, networkContext.prefixLength)

    // Stage 1: Fast ICMP + UDP-33434 + 2-wave IoT broadcasts (parallel)
    aliveMap <- fastIcmpAndUdpSweep(hostIps, timeout=520ms)
    hintsMap <- runPassiveAndBroadcastDiscovery(networkContext.broadcastIp)

    // Stage 2: Kernel L2 ARP Oracle on remaining silent IPs
    silentIps <- hostIps MINUS keys(aliveMap) MINUS keys(hintsMap)
    (directAlive, stealthAlive) <- arpStealthSweep(silentIps, timeout=3650ms)
    IF stealthAlive.count < 160 THEN   // Proxy-ARP guard
        MERGE stealthAlive INTO aliveMap
    END IF

    // Stage 3: Per-host curated port probe, naming, vendor lookup & scoring
    FOR EACH ip IN discoveredIps DO
        openPorts <- probeCuratedPorts(ip)
        name, vendor <- resolveIdentity(ip, hintsMap[ip], nsdHosts[ip], openPorts)
        vulns, score <- SecurityScoringService.assessDevice(openPorts)
        ADD DiscoveredDevice(ip, name, vendor, openPorts, vulns, score) TO results
    END FOR

    CALL MainActivity.endLanScan()
    RETURN results
END
```

*Integration:* Discovered `DiscoveredDevice` objects stream in real time to `DashboardScreen` and `ExpertDashboardView`, update `HistoryService`, and trigger `ScanSummaryScreen` upon completion. *(Insert Figure 5.1: Family Dashboard & Discovered Device List Screenshot here.)*

### 5.5.2 Deterministic Vulnerability Assessment & Guided Remediation (`SecurityScoringService`)
Retaining the transparent scoring philosophy from FYP 1, each device starts at 100 points and incurs deterministic severity deductions mapped to CVSS scores and OWASP IoT Top 10 categories (for example, Telnet `:23` `-35`, exposed Redis/MongoDB `-30`, FTP `:21` `-25`, unencrypted HTTP `:80` `-20`, UPnP `:1900` `-15`). Overall home network health is mapped into the five qualitative tiers (`EXCELLENT` 90–100, `GOOD` 75–89, `FAIR` 60–74, `POOR` 40–59, `CRITICAL` 0–39). Every detected risk attaches bilingual, step-by-step fix checklists; users can check off completed steps and tap **Re-Check Device Security Now** to verify score improvement immediately.

### 5.5.3 On-Device Explainable Random Forest AI (`LocalAiForest` & `AnomalyDetectionService`)
To implement the machine learning anomaly detection planned in FYP 1 Section 5.2.2 without cloud dependencies, `LocalAiForest` extracts an 18-feature behavioural vector for each device (device category index, open port count, insecure port count, insecure ratio, binary flags for Telnet, legacy cleartext, HTTP, HTTPS/SSH, RTSP camera streams, MQTT/CoAP, UPnP, SMB/RDP, databases, printer/media ports, banner leakage, maximum CVSS score, capped RTT, and trust status).

At runtime, `LocalAiForest.predict()` evaluates the 32 bundled decision trees in pure Dart and blends the ML score with deterministic behavioural rules using a **rule-floor + high-confidence ML elevation safeguard**:

$$\text{finalAnomalyScore} = \max\bigl(\text{ruleScore},\; 0.65 \times \text{ruleScore} + 0.35 \times \text{mlScore},\; \mathbb{I}(\text{conf} \ge 0.55)\cdot 0.85\,\text{mlScore}\bigr)$$

This safeguard ensures that a known critical rule (such as a camera exposing Telnet) can never be diluted downward by a statistical model, while high-confidence Random Forest predictions (such as a single-port zero-CVSS behavioural anomaly) can still independently cross the alert threshold. During tree traversal, the engine also records which risk-triggering feature splits led to anomalous leaf nodes, computing normalized **Tree-Path Feature Attribution** (`topDrivers`) to show users plain-language reasons (e.g., *"Telnet backdoor port (23/2323)"*, *"High vulnerability score (CVSS 9.8)"*).

**Pseudocode — Offline Random Forest Inference & Tree-Path XAI:**
```text
BEGIN predict(device)
    x <- extract18Features(device)
    accProbs <- [0, 0, 0, 0]
    driverWeights <- emptyMap()

    FOR EACH tree IN loadedForestTrees DO
        nodeIdx <- 0
        pathSplits <- emptyList()
        WHILE tree[nodeIdx][0] >= 0 DO
            featIdx, thresh, leftIdx, rightIdx <- tree[nodeIdx]
            wentRight <- (x[featIdx] > thresh)
            APPEND (featIdx, wentRight) TO pathSplits
            nodeIdx <- IF wentRight THEN rightIdx ELSE leftIdx
        END WHILE

        leafProbs <- tree[nodeIdx][1..4]
        accProbs <- accProbs + leafProbs
        leafRisk <- (0.25*leafProbs[1] + 0.60*leafProbs[2] + leafProbs[3]) / sum(leafProbs)
        IF leafRisk >= 0.25 THEN
            FOR EACH (featIdx, wentRight) IN pathSplits DO
                IF triggersRiskDirection(featIdx, wentRight) THEN
                    driverWeights[featIdx] += leafRisk
                END IF
            END FOR
        END IF
    END FOR

    finalProbs <- normalize(accProbs)
    anomalyScore <- 0.25*finalProbs[1] + 0.60*finalProbs[2] + finalProbs[3]
    topDrivers <- normalizeTop3(driverWeights)
    RETURN LocalAiPrediction(severity, anomalyScore, confidence, topDrivers)
END
```

*Integration:* `LocalAiForest.load()` runs once at application startup in `main.dart`, and `AnomalyDetectionScreen` renders both the anomaly gauge and the bilingual Key AI Risk Drivers pills. *(Insert Figure 5.2: AI Behavioral Anomaly Detector with Key AI Risk Drivers Screenshot here.)*

### 5.5.4 Visual Checkup Summary & Anti-Piggybacking Baseline Diff (`ScanSummaryScreen` & `HistoryService`)
After every live scan, the app automatically opens `ScanSummaryScreen`, which presents the household score gauge, score delta compared with the previous scan, current Wi-Fi band and link speed (e.g., `5 GHz • 866 Mbps`), device category headcount, Top 3 priority fixes, and an **Anti-Piggybacking Diff Card**. By comparing the current scan against the stored `guardian_history.json` baseline, any newly joined untrusted device is flagged with a red `NEW` badge on the dashboard and summary screen, alongside a one-tap **Trust All** action for legitimate family devices.

### 5.5.5 Gateway HTTPS & DNS Hijack Self-Check (`GatewaySecurityService`)
Accessible directly from the dashboard, this read-only module checks two router-level hygiene indicators:
1. **Gateway Admin Encryption:** Probes TCP ports `80` and `443` on the router IP and checks whether HTTP `:80` redirects to `https://`. Routers exposing only plaintext HTTP are flagged because Wi-Fi admin passwords travel unencrypted.
2. **RFC 2606 NXDOMAIN Hijack Check:** Queries a reserved non-existent domain (`wifi-guardian-nxcheck-9488.invalid`) via `InternetAddress.lookup()`. Under RFC 2606, `.invalid` must never resolve; receiving an IP address immediately indicates DNS hijacking or captive sinkholing. The module also classifies configured Wi-Fi DNS servers (`LinkProperties.dnsServers`) as trusted public resolvers (e.g., `1.1.1.1`, `8.8.8.8`, `9.9.9.9`), local router DNS, or unrecognised external DNS.

### 5.5.6 Native Scheduled Background Watchdog (`WifiWatchdogJobService.kt`)
When enabled by the homeowner, `MainActivity.kt` schedules `WifiWatchdogJobService` via Android's `JobScheduler` with `NETWORK_TYPE_UNMETERED` (Wi-Fi only) and `setPersisted(true)` (survives phone reboots). Every 6 hours, the service performs a lightweight 24-thread ICMP/UDP sweep of the local `/24` subnet (~1.5 seconds), compares discovered IPs against the saved `known_ips` baseline in `SharedPreferences`, and raises a bilingual Android notification if an unrecognised device has joined the home Wi-Fi.

### 5.5.7 Expert Diagnostics & Multi-Format Audit Reports (`ExpertDashboardView`, `ReportExportService`)
Switching to Expert Mode unlocks a sortable Subnet Data Grid, Hidden Camera Privacy Sniffer (RTSP/ONVIF detection), Custom Port & Banner Grabber, Ping & RFC 3550 Jitter Diagnostics, and full ML feature-vector telemetry. `ReportExportService` exports audit results into four self-contained formats: styled **HTML**, **Markdown**, RFC 4180 **CSV**, and technical **JSON**. *(Insert Figure 5.3: Visual Checkup Summary, Gateway & DNS Self-Check, and Expert HUD Screenshots here.)*

---

## 5.6 APIs and Integration

### 5.6.1 Internal Platform APIs Used
The application intentionally uses zero third-party cloud APIs so that home network metadata never leaves the device. All system-level integration occurs through the internal Flutter-to-Android `MethodChannel` (`wifi_guardian/lan`) and standard Android OS networking APIs (`ConnectivityManager`, `WifiManager`, `NsdManager`, `JobScheduler`).

### 5.6.2 Platform Channel Endpoints Implemented
Table 5.3 lists the MethodChannel endpoints implemented between `AndroidLanBridge` (Dart) and `MainActivity.kt` (Kotlin).

**Table 5.3: Internal Flutter–Android MethodChannel Endpoints (`wifi_guardian/lan`)**

| Method Name | Arguments | Return Payload | Purpose |
| :--- | :--- | :--- | :--- |
| `beginLanScan` | None | `Map<String, Any>` (Wi-Fi link info) | Acquires MulticastLock, binds to Wi-Fi, starts NSD |
| `endLanScan` | None | `Boolean` | Releases locks, stops NSD, unbinds process network |
| `cancelLanScan` | None | `Boolean` | Signals Kotlin worker threads to abort scan immediately |
| `getWifiLinkInfo` | None | `Map` (`localIp`, `prefixLength`, `gatewayIp`, `frequencyMhz`, `linkSpeedMbps`, `rssiDbm`, `dnsServers`) | Reads exact Wi-Fi CIDR, radio band, and DNS servers |
| `getNsdHosts` | None | `Map<String, String>` (`ip -> serviceName`) | Returns mDNS/NSD hostnames resolved during scan |
| `fastIcmpAndUdpSweep` | `ips`, `timeoutMs` | `Map<String, Int>` (`ip -> rttMs`) | In-process ICMP echo + UDP-33434 host sweep |
| `arpStealthSweep` | `ips`, `timeoutMs` | `{direct: Map, stealth: Map}` | Non-root Kernel L2 ARP Oracle for silent devices |
| `setWatchdogEnabled` | `enabled`, `intervalHours`, `knownIps`, `isZh` | `Boolean` | Schedules or cancels `WifiWatchdogJobService` |
| `syncWatchdogBaseline` | `knownIps`, `isZh` | `Boolean` | Updates known-IP whitelist for background alerts |

### 5.6.3 JSON Payload Structure
Both the exported technical audit report and the bundled Random Forest model use structured JSON payloads. An excerpt of the compact pure-JSON Random Forest schema in `assets/models/iot_ai_forest.json` is shown below:

```json
{
  "v": "1.0",
  "source": "Wi-Fi Security Guardian Colab RandomForest (18 features)",
  "classes": ["normal", "low", "suspicious", "critical"],
  "trees": [
    [
      [3, 0.25, 1, 2],
      [-1, 1000, 0, 0, 0],
      [7, 0.5, 3, 12]
    ]
  ]
}
```

### 5.6.4 Authentication and Permission Mechanisms
Because the application operates strictly offline on the local device without remote user accounts, JWT or OAuth2 tokens are unnecessary. Instead, access control is governed by Android's runtime permission model:
- `NEARBY_WIFI_DEVICES` (`android:usesPermissionFlags="neverForLocation"`) on Android 13+ for local Wi-Fi discovery without requiring GPS location tracking.
- Optional `ACCESS_FINE_LOCATION` solely when the user explicitly requests reading the real Wi-Fi SSID name.
- Optional `POST_NOTIFICATIONS` requested only when the homeowner enables the background anti-piggybacking watchdog.

---

## 5.7 Network Configuration

### 5.7.1 Execution Topology
The application operates strictly as a local client within the homeowner's private RFC 1918 IPv4 broadcast domain (`192.168.0.0/16`, `10.0.0.0/8`, or `172.16.0.0/12`). By binding sockets to `TRANSPORT_WIFI`, all packets stay inside the local Wi-Fi router or mesh domain and never traverse cellular mobile data or public internet gateways.

### 5.7.2 Port Configuration
Active transport probing is deliberately bounded to the curated IoT vulnerability catalogue (ports `21`, `22`, `23`, `69`, `80`, `161`, `443`, `445`, `554`, `1883`, `1900`, `2323`, `3306`, `3389`, `5432`, `5683`, `5900`, `6379`, `8080`, `8888`, `9100`, `27017`, `37777`, `62078`) with conservative timeouts (`320 ms` default) and bounded concurrency (maximum 20 parallel sockets) so fragile consumer IoT hardware is never flooded.

### 5.7.3 Deployment to Live Environment
Releases are compiled automatically via GitHub Actions into a standalone Android release binary (`Wi-Fi-Security-Guardian-v1.0.0.apk`) accompanied by a `Wi-Fi-Security-Guardian-v1.0.0.apk.sha256` integrity checksum file published on GitHub Releases, allowing direct sideloading onto Android phones without requiring a PC or external runtime.

---

## 5.8 Security Measures

### 5.8.1 Input Validation and Private-LAN Target Enforcement
To ensure that diagnostic features (such as Custom Port & Banner Grabber and Ping & Jitter Diagnostics) cannot be misused to scan external public servers or third-party websites, `NetworkInfoService.isAllowedLocalTarget()` validates and normalises every user-entered host string. Only RFC 1918 private LAN IPv4 addresses, loopback addresses, and local `.local`/`.lan`/`.home` hostnames are permitted; any public IP (such as `8.8.8.8`) or external domain (such as `google.com`) is blocked immediately with a bilingual warning. Furthermore, all CSV and Markdown report exports pass through RFC 4180 escaping (`ReportExportService.escapeCsvField()` and `escapeMdCell()`) to prevent formatting corruption or spreadsheet formula injection.

### 5.8.2 Authorised Home Network Consent and Operational Boundaries
Before the first live scan is permitted, `DashboardScreen` displays a mandatory **Authorised Home Network Notice** requiring the user to confirm that they own or have permission to inspect the connected Wi-Fi network. The application performs strictly read-only, non-intrusive checks—it never performs password brute-forcing, credential stuffing, or active exploitation. A bilingual `PRIVACY_POLICY.md` documents the zero-collection, 100% local processing architecture for app-store compliance.

### 5.8.3 Error Handling and Resilience
All socket probes, native platform channel calls, file I/O operations, and asset loads are wrapped in explicit timeout and exception handlers (`SocketException`, `TimeoutException`, `PortUnreachableException`, `NoRouteToHostException`). If a device drops packets, disconnects mid-scan, or uses a non-standard firmware response, the scanner logs the state safely and continues evaluating remaining devices without freezing or crashing the UI. Users can also cancel any active scan immediately via `cancelLanScan`.

---

## 5.9 Challenges Encountered and Solutions

### 5.9.1 Challenges Encountered
1. **Android 10–15 SELinux & Stealth Device Restrictions:** Moving from desktop Scapy to non-root Android initially caused silent devices (such as Windows laptops with Public Firewall enabled and sleeping smartphones) to be missed because `/proc/net/arp` and raw ARP sockets are blocked by Android SELinux.
2. **Noisy Device Hostnames & Router Redirects:** Consumer routers frequently returned generic titles (e.g., `404 Not Found` or JS login redirects), while media devices advertised opaque 16-character hex Spotify Connect IDs (e.g., `f896da3be1b2525b`) instead of readable names.
3. **Mesh Wi-Fi `/22` Subnets:** Hardcoding `/24` (254 hosts) caused phones on `.70.x` in a `/22` Deco/Eero mesh network to miss devices and gateways sitting on `.68.x`.
4. **Offline AI Without Bloating APK Size:** Integrating TensorFlow Lite or PyTorch Mobile would have added 15–30 MB of native `.so` binaries and complicated CI builds, while calling a cloud LLM API would risk exposing API keys and uploading private LAN data.

### 5.9.2 Solutions
1. **Multi-Protocol Discovery + Kernel L2 ARP Oracle:** Combined native `WifiManager.MulticastLock`, `NsdManager`, in-process `IPPROTO_ICMP` + UDP-33434 probes, 2-wave IoT broadcast queries, and the Kernel L2 ARP Oracle (`EHOSTUNREACH` vs `SocketTimeoutException` with Proxy-ARP protection) inside `MainActivity.kt`, restoring full visibility without root privileges.
2. **Six-Protocol Naming & Filtering Pipeline:** Added regex filtering in `LanIdentityService` to reject raw hex IDs, UUIDs, and HTTP error titles while following router JS login redirects and prioritising UPnP `<friendlyName>`, mDNS, NetBIOS, and TTL OS fingerprinting (`TTL=128` -> Windows PC).
3. **Dynamic CIDR Subnet Calculation:** Replaced fixed `/24` loops with bitwise CIDR math (`NetworkContext.hostIpsToScan()`) driven by native `LinkProperties.prefixLength`, supporting `/22`–`/30` networks seamlessly.
4. **Compact Pure-JSON Random Forest Engine:** Trained a 24-tree Random Forest in Google Colab and exported it to a 7.3 KB pure-JSON file evaluated in ~250 lines of pure Dart (`LocalAiForest`), achieving millisecond-latency offline inference and Tree-Path XAI explanations with zero native library overhead.

---

## 5.10 Summary

This chapter presented the full Phase 2 implementation of the IoT Security Audit Tool (*Wi-Fi Security Guardian*). By evolving the Phase 1 desktop prototype into a standalone, zero-root Flutter and Kotlin Android application, the system aligns closely with the initial four-tier architectural design while significantly improving practicality for everyday homeowners. Key additions—including multi-protocol non-root LAN discovery, the 7.3 KB offline Explainable Random Forest model, visual checkup summaries, anti-piggybacking baseline tracking, gateway HTTPS/DNS self-checks, and native `JobScheduler` background alerts—fulfil all planned FYP 2 milestones. Chapter 6 evaluates the reliability, security, machine learning performance, and usability of the completed system.

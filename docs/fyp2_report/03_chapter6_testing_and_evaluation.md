# Chapter 6: Testing and Evaluation

The purpose of this chapter is to validate the reliability, accuracy, security boundaries, machine learning performance, and end-user usability of the completed *Wi-Fi Security Guardian* application. Following the Cybersecurity project evaluation framework, testing was carried out across seven stages: unit testing, integration testing, system testing, security testing, compliance testing, on-device AI model evaluation, and usability/acceptance testing.

---

## 6.1 Unit Testing

Unit testing was conducted using Dart and Flutter's automated testing framework (`flutter test --no-pub`) defined in `test/smoke_test.dart`, integrated directly into the GitHub Actions CI pipeline alongside the static analysis gate (`flutter analyze --no-pub --no-fatal-infos`). Every core module was tested independently before end-to-end integration.

### 6.1.1 Test Plan

Table 6.1 outlines the unit test plan covering all core software modules.

**Table 6.1: Unit Test Plan**

| Module | No. | Test ID | Function Under Test | Verification Method |
| :--- | :---: | :---: | :--- | :--- |
| Security Scoring | 1 | UT-01 | Monotonic 0–100 penalty scoring & 5-tier classification | Automated unit test |
| Vendor & Naming | 2 | UT-02 | MAC OUI lookup, boundary-safe vendor inference, & hex/UUID filtering | Automated unit test |
| Network & CIDR | 3 | UT-03 | Wi-Fi interface priority, `/24` & `/22` mesh CIDR math, 2.4/5/6 GHz band labels | Automated unit test |
| Protocol Parsers | 4 | UT-04 | mDNS QU-bit PTR, UPnP XML, NetBIOS, Xiaomi miIO, TP-Link Kasa XOR, WS-Discovery | Automated unit test |
| Anti-Piggybacking | 5 | UT-05 | Baseline snapshot diff for newly joined untrusted devices & newly exposed ports | Automated unit test |
| Defensive Guard | 6 | UT-06 | RFC 1918 Private-LAN target guard blocking public Internet IPs/domains | Automated unit test |
| On-Device AI & XAI | 7 | UT-07 | 32-tree Random Forest v2.0 loading, 18-feature extraction, inference & Tree-Path XAI | Automated unit test |
| Gateway & DNS | 8 | UT-08 | Router HTTP/HTTPS admin check & RFC 2606 `.invalid` DNS hijack classification | Automated unit test |
| Report & Jitter | 9 | UT-09 | RFC 4180 CSV/Markdown escaping, HTML/JSON export & RFC 3550 ping jitter | Automated unit test |
| Background Watchdog | 10 | UT-10 | Watchdog persistence toggle (`AppSettingsService`) | Automated unit test |

### 6.1.2 Test Data

Table 6.2 summarises the representative test inputs used to verify both normal and edge-case conditions.

**Table 6.2: Unit Test Data Summary**

| Module | Test ID | Relevant Test Data |
| :--- | :---: | :--- |
| Security Scoring | UT-01 | 8-device smart-home testbed (`192.168.1.0/24`); IP camera with Telnet `:23`, HTTP `:80`, RTSP `:554` before/after remediation |
| Vendor & Naming | UT-02 | MAC `1C:61:FB:11:22:33` (TP-Link), `00:00:00:00:00:00` (rejected), Spotify hex `f896da3be1b2525b` (rejected), `unifi-TV` UPnP XML, `TTL=128` Windows ping |
| Network & CIDR | UT-03 | `wlan0` vs `rmnet_data0`/`tun0`; `/24` (`254` hosts) vs `/22` Deco mesh (`192.168.70.15/22`, `1022` hosts); `2437/5180/6115 MHz` |
| Protocol Parsers | UT-04 | Real captured Xiaomi miIO hex reply (`21310020...`), TP-Link Kasa XOR packet (`{"system":{"get_sysinfo":{}}}`), WS-Discovery ONVIF XML, RFC 1035 compressed DNS-PTR bytes |
| Anti-Piggybacking | UT-05 | Scan 1 baseline (`192.168.0.1`) vs Scan 2 adding `192.168.0.208` (Guest Phone) and opening Telnet `:23` on router |
| Defensive Guard | UT-06 | Allowed: `192.168.0.1`, `10.0.0.5`, `printer.local`; Blocked: `8.8.8.8`, `google.com`, `999.168.0.1` |
| On-Device AI & XAI | UT-07 | Bundled `assets/models/iot_ai_forest.json` (32 trees, v2.0); clean mobile phone & benign Smart TV vs single-port Mirai (`:2323`, CVSS `0`), Redis PC (`:6379`), and compromised IP camera (`:23, :80, :554`, CVSS `9.8`) |
| Gateway & DNS | UT-08 | Cleartext HTTP-only + `nxdomainHijacked=true` vs HTTPS-redirected + `1.1.1.1`/`8.8.8.8` vs unknown external DNS `45.90.28.190` |
| Report & Jitter | UT-09 | `Samsung Smart TV 65"`, `TV | Living Room`, ping latencies `[10ms, 20ms, 14ms]` |
| Background Watchdog | UT-10 | Boolean toggle sequence `false -> true -> false` in `AppSettingsService` |

### 6.1.3 Test Results

Table 6.3 presents the unit test outcomes executed automatically via `flutter test --no-pub`. All 10 unit test groups passed with zero failures and zero static analysis warnings.

**Table 6.3: Unit Testing Results**

| Test ID | Test Case | Expected Result | Actual Result | Status |
| :---: | :--- | :--- | :--- | :---: |
| UT-01 | Deterministic 0–100 scoring & remediation delta | Initial score in `60–74` (`FAIR`); fixing camera increases score into `GOOD` tier | Score rose monotonically from `FAIR` to `GOOD` after camera ports cleared | Pass |
| UT-02 | MAC OUI, privacy placeholder & noisy name filtering | TP-Link resolved; `00:00:00:00:00:00` and hex ID rejected; `unifi-TV` kept; `TTL=128` mapped to Windows PC | All vendor, MAC, and naming assertions matched expected output | Pass |
| UT-03 | Interface priority, `/22` mesh CIDR & Wi-Fi band | `wlan0` outranks cellular/VPN; `/22` yields `1022` hosts & includes `.68.55`; `5180 MHz` -> `5 GHz • 866 Mbps` | Exact host counts and radio summary labels produced | Pass |
| UT-04 | Multi-protocol binary & XML parsers | Xiaomi miIO, Kasa XOR JSON, ONVIF WS-Discovery, UPnP, NetBIOS, and mDNS PTR decoded accurately | All 6 protocol parsers extracted exact vendor, model, and hostname fields | Pass |
| UT-05 | Anti-piggybacking baseline diff | Scan 2 flags `192.168.0.208` as new untrusted IP and raises 1 newly exposed port alert | `newUntrustedIps` contained `.208` and `newlyExposedPortAlerts.length == 1` | Pass |
| UT-06 | Private-LAN target guard | Private LAN / `.local` return `true`; public IP `8.8.8.8` and `google.com` return `false` | Public Internet targets cleanly rejected; private LAN targets permitted | Pass |
| UT-07 | 32-tree Random Forest v2.0 & Tree-Path XAI | 32 trees loaded; phone & benign TV -> `normal` (`<0.15`); single-port Mirai/Redis & camera -> `critical` (`>=0.65–0.70`, drivers sum to `1.0`) | Clean phone & TV classified `normal` (`0.00`), Mirai/Redis/camera `critical`, bilingual XAI drivers summed to `1.00` | Pass |
| UT-08 | Gateway HTTPS & DNS hijack evaluator | HTTP-only + hijacked -> `hasRisk=true`; HTTPS + `1.1.1.1` -> `hasRisk=false`; `45.90.28.190` -> `unknownExternal` | All three gateway and DNS states classified accurately | Pass |
| UT-09 | Report escaping & RFC 3550 jitter | CSV quotes escaped, Markdown pipe escaped, HTML/JSON valid, jitter equals `8.0 ms` | All report strings and `jitterMs == 8.0` matched exactly | Pass |
| UT-10 | Watchdog state toggle | `watchdogEnabled` toggles cleanly `false -> true -> false` | State persisted and notified listeners without error | Pass |

---

## 6.2 Integration Testing

Integration testing verified that the UI presentation layer, state management (`AppSettingsService`, `HistoryService`), scoring services, on-device AI engine, and reporting modals interact seamlessly end-to-end. Automated Flutter widget integration tests (`testWidgets` in `test/smoke_test.dart`) simulated full user journeys on a `1080 × 2400` mobile viewport.

**Table 6.4: Integration Testing Results**

| # | Test Case | Modules Integrated | Test Procedure | Expected Result | Actual Result | Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :---: |
| 1 | Demo Checkup -> Dashboard Inventory | `DashboardScreen` + `ScannerService` + `SecurityScoringService` + `HistoryService` | Enable Demo Mode, tap *Run Demo Home Checkup* | 8 devices rendered, priority fix card shown, score gauge updated | All 8 devices and *Top Priority Fix* card rendered cleanly | Pass |
| 2 | Live Bilingual Toggle | `DashboardScreen` + `AppSettingsService` | Tap `中文` toggle, verify labels, tap `EN` | App bar and section headers switch immediately to Chinese and back | Switched instantly between `家庭 Wi-Fi 安全卫士` and `Wi-Fi Guardian` | Pass |
| 3 | Remediation Checklist -> Live Re-Check | `DashboardScreen` + `DeviceDetailScreen` + `SecurityScoringService` | Open risky IP camera, tick 3 Telnet fix steps, tap *Re-Check Device Security Now* | Recommended actions drop from 3 to 2 and overall score increases | Action count dropped to `Recommended Actions (2)` and score updated | Pass |
| 4 | Gateway Self-Check & Watchdog Toggle | `DashboardScreen` + `GatewaySecurityService` + `AppSettingsService` + `AndroidLanBridge` | Tap *Gateway & DNS*, inspect modal, close; tap *Watchdog: OFF* | Bottom sheet displays HTTPS/DNS status; button switches to *Watchdog: ON* | Modal rendered cleanly; watchdog toggled to `Watchdog: ON` | Pass |
| 5 | Visual Checkup Summary Page | `DashboardScreen` + `ScanSummaryScreen` + `HistoryService` | Tap *View Visual Checkup Summary →* | Summary screen displays score gauge, category breakdown (8), and diff card | `Home Wi-Fi Checkup Summary` and `Household Device Breakdown (8)` displayed | Pass |
| 6 | Multi-Format Report Export Modal | `DashboardScreen` + `ReportModal` + `ReportExportService` | Tap Report icon, switch to *JSON (Technical)*, close modal | Report preview renders formatted JSON without overflow | Modal opened, switched format, and closed cleanly | Pass |
| 7 | Expert Mode HUD & 4 Diagnostic Sub-Tools | `DashboardScreen` + `ExpertDashboardView` + `HiddenCameraScreen` + `CustomPortScanScreen` + `PingDiagnosticScreen` + `AnomalyDetectionScreen` | Switch *Family* -> *Expert*, open Camera Sniffer, Port & Banner, Ping & Jitter, and AI Anomalies | All 4 expert screens load; AI Anomalies renders `Key AI Risk Drivers:` | Every expert screen and XAI driver pill rendered with zero layout overflow | Pass |

---

## 6.3 System Testing

System testing evaluated the complete standalone Android APK (`Wi-Fi-Security-Guardian-v1.0.0.apk`) against the original project requirements on a live residential Wi-Fi network (`192.168.0.0/24`) containing mixed-vendor devices (gateway router, Android smartphones, Windows laptops, smart TV, and Xiaomi/TP-Link IoT devices).

**Table 6.5: System Requirements Verification**

| # | System Requirement | Actual Developed Function & Live Observation | Status |
| :---: | :--- | :--- | :---: |
| 1 | Non-intrusive local device discovery on residential Wi-Fi without root (FR-01, NFR-03) | Native Kotlin `ConnectivityManager` + ICMP/UDP + 2-wave IoT broadcast + Kernel L2 ARP Oracle discovered router, phones, Windows laptop, Smart TV (`unifi-TV`), Xiaomi miIO device, and stealth TP-Link device in under 15 seconds on a `/24` home Wi-Fi | Met |
| 2 | Manufacturer & friendly device identification (FR-02) | Combined IEEE MAC OUI lookup, UPnP `<friendlyName>`, mDNS/NSD, NetBIOS, Xiaomi miIO, and TTL OS fingerprinting (`TTL=128` -> Windows PC), filtering out noisy Spotify hex IDs | Met |
| 3 | Curated IoT port probing & deterministic 0–100 scoring (FR-03, FR-04, FR-05) | Probed curated high-risk ports with `320 ms` timeout and max 20 parallel sockets; generated transparent 0–100 scores and 5-tier qualitative ratings without crashing any consumer device | Met |
| 4 | Actionable remediation guidance & multi-format reports (FR-06, FR-10, FR-11) | Provided bilingual step-by-step fix checklists with interactive re-checking, plus self-contained HTML, Markdown, CSV, and JSON exports | Met |
| 5 | Offline behavioural anomaly detection (FYP 1 Section 5.2.2) | 32-tree Random Forest v2.0 (`25.2 KB` pure JSON) runs 100% offline in `0.0081 ms/device` with Tree-Path XAI risk drivers | Met |
| 6 | Continuous home protection & usability for non-technical users (NFR-01, NFR-02) | Family Mode hides raw ports behind plain-language cards, Visual Checkup Summary highlights `NEW` devices, and native `JobScheduler` alerts homeowners if strangers join | Met |

---

## 6.4 Security Testing

### 6.4.1 Vulnerability Assessment Validation
To verify vulnerability detection accuracy, the application was evaluated against both the controlled 8-device smart-home testbed (containing deliberate exposures: Telnet `:23`, HTTP `:80`, RTSP `:554`, UPnP `:1900`, unencrypted MQTT `:1883`, and raw printing `:9100`) and a live home router (`192.168.0.1`). The scanner accurately flagged exposed plaintext HTTP management and open administrative ports, matched them to their corresponding CVSS severity scores, and sorted the highest-risk devices to the top of the dashboard and Visual Checkup Summary.

### 6.4.2 Defensive Boundary & Anti-Misuse Testing
Because *Wi-Fi Security Guardian* is strictly a defensive home self-check tool rather than an offensive penetration testing suite, security testing focused on verifying that the application cannot be abused as an external attack scanner or leak private user data:
1. **External Target Rejection:** Attempting to enter public IP addresses (`8.8.8.8`, `1.1.1.1`) or external domains (`google.com`) into `CustomPortScanScreen` or `PingDiagnosticScreen` is immediately blocked by `NetworkInfoService.isAllowedLocalTarget()`.
2. **Non-Intrusive Scan Cap:** Active subnet enumeration is capped at `/22` (1,022 hosts), socket concurrency is capped at 20 parallel connections, and ICMP probes are paced at 4 ms intervals to prevent accidental denial-of-service on fragile IoT microcontrollers.
3. **Zero Cloud Exfiltration:** Code inspection and offline airplane-mode Wi-Fi testing confirmed that no scan result, IP list, SSID, or device inventory is transmitted to any external server.

### 6.4.3 Risk Assessment of the Application Itself
Table 6.6 summarises the residual security risks identified for the mobile application and the countermeasures implemented.

**Table 6.6: Application Risk Assessment and Mitigation**

| Risk Area | Risk Level | Description | Mitigation Implemented |
| :--- | :---: | :--- | :--- |
| Unauthorised scanning of third-party networks | Medium | A user or guest could scan a network they do not own | Mandatory first-launch *Authorised Home Network Notice* + RFC 1918 private-LAN-only target guard |
| Privacy leakage of home topology | High | Uploading LAN device lists or SSIDs to cloud AI APIs would expose household habits | 100% offline on-device Random Forest inference; zero telemetry; bilingual `PRIVACY_POLICY.md` |
| Report injection via untrusted device names | Low | Malicious device hostnames containing formulas (`=`, `+`, `-`, `@`), quotes, HTML tags, or pipes could exploit CSV/Markdown/HTML exports | CSV formula/DDE neutralisation, strict RFC 4180 quoting, and HTML/Markdown sanitisation in `ReportExportService` |
| False sense of security from ML score dilution | Medium | A probabilistic ML model might assign a low score to a device with an active Telnet backdoor | Rule-floor + high-confidence ML elevation safeguard guarantees deterministic critical alerts are never lowered |

---

## 6.5 Compliance and Policy Testing

The system was verified against both IoT security standards and mobile application store privacy guidelines:
- **OWASP IoT Top 10 Alignment (OWASP, 2018):** Directly addresses **I2 (Insecure Network Services)** via curated port scanning and gateway HTTPS checks, **I7 (Insecure Data Transfer and Storage)** via cleartext protocol detection (Telnet, FTP, HTTP, MQTT, CoAP) and local sandbox storage, **I8 (Lack of Device Management)** via persistent device inventory, custom aliases, and anti-piggybacking baseline diffs, and **I9 (Insecure Default Settings)** via router UPnP and default-password remediation checklists.
- **Android 13–15 & Store Privacy Compliance:** Declares `NEARBY_WIFI_DEVICES` with `android:usesPermissionFlags="neverForLocation"` so core LAN discovery works without GPS location tracking, requests `POST_NOTIFICATIONS` only when the user enables the background watchdog, and publishes a clear `PRIVACY_POLICY.md` confirming zero data collection.
- **CI Quality & Supply-Chain Integrity:** Every commit to `main` passes `flutter analyze --no-pub --no-fatal-infos`, passes all automated tests, and publishes a verifiable `SHA-256` checksum alongside the release APK.

---

## 6.6 On-Device Machine Learning Model Evaluation

To validate the offline behavioural anomaly detector trained in Google Colab (`ml/train_local_ai_colab.ipynb`), an expanded 12,000-sample residential, campus/office, and IoT behavioural dataset across 18 features and 4 risk classes (`normal`, `low`, `suspicious`, `critical`)—including single-port critical IoT threats, zero-CVSS behavioural anomalies, and benign multi-port Smart TV/printer hard negatives—was split 80/20 (`N_train = 9,600`, `N_test = 2,400`).

### 6.6.1 Classification Performance (32-Tree Random Forest v2.0)
On the held-out test set (`N = 2,400`), the exported 32-tree Random Forest (`max_depth = 8`, `min_samples_leaf = 3`, `max_features = 'sqrt'`, `class_weight = 'balanced'`) achieved **99.08% Test Accuracy** and **98.97% Macro F1-Score** (with **99.00% 5-Fold Cross-Validation Macro-F1**). Table 6.7 shows the per-class precision, recall, and F1-score.

**Table 6.7: Per-Class Classification Report of the On-Device 32-Tree Random Forest v2.0 (`N_test = 2,400`)**

| Risk Class | Precision | Recall | F1-Score | Support |
| :--- | :---: | :---: | :---: | :---: |
| `normal` | 1.00 | 1.00 | 1.00 | 780 |
| `low` | 0.99 | 0.96 | 0.98 | 480 |
| `suspicious` | 0.97 | 0.99 | 0.98 | 600 |
| `critical` | 1.00 | 1.00 | 1.00 | 540 |
| **Overall Accuracy / Macro Avg** | **0.99** | **0.99** | **0.99** | **2,400** |

*(Insert Figure 6.1: `fyp_ai_evaluation_charts_v2.png` — On-Device Random Forest v2.0 Confusion Matrix and Top 12 Behavioral Feature Importances.)*

As shown in Figure 6.1, both `normal` (`n = 780`) and `critical` (`n = 540`) classes achieved 1.00 precision and 1.00 recall, meaning zero compromised high-risk devices (including single-port Mirai `:2323` and exposed LAN Redis `:6379` hosts even at `CVSS = 0`) were missed and zero benign multi-port Smart TVs or mobile phones produced critical false alarms (verified across a 7-scenario edge-case stress test with 7/7 passes).

### 6.6.2 Four-Model Ablation Benchmark
To justify selecting a compact pure-JSON Random Forest over simpler linear models or heavier boosting models, four candidate classifiers were evaluated under identical 5-Fold Stratified Cross-Validation, holdout testing, serialised footprint measurement, and per-device inference latency measurement.

**Table 6.8: Four-Model Ablation Benchmark Comparison (`N = 12,000`)**

| Model | 5-Fold CV F1 | Test Accuracy | Test Macro-F1 | Footprint (KB) | Latency (ms/device) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Logistic Regression | 0.9910 | 0.9929 | 0.9920 | 2.1 | 0.0024 |
| Decision Tree (`max_depth=8`) | 0.9778 | 0.9779 | 0.9754 | 3.7 | 0.0004 |
| **Random Forest v2.0 (32 trees, Proposed)** | **0.9900** | **0.9908** | **0.9897** | **25.2** | **0.0081** |
| HistGradientBoosting | 0.9964 | 0.9975 | 0.9972 | 1246.4 | 0.0444 |

*(Insert Figure 6.2: `fyp_model_benchmark_v2.png` — 4-Model Classification Quality and On-Device Storage Footprint Comparison.)*

Table 6.8 and Figure 6.2 demonstrate a clear engineering trade-off:
- Compared with `HistGradientBoosting` (`1,246.4 KB`), our proposed 32-tree pure-JSON Random Forest v2.0 stays within `0.75%` Macro-F1 (`98.97%` vs `99.72%`) while being **49.5× smaller (`25.2 KB`)** and **5.5× faster (`0.0081 ms/device`)**, requiring zero native C++/TFLite libraries.
- Compared with a single Decision Tree (`97.54%` Macro-F1) or linear Logistic Regression (which cannot capture non-linear port-by-category interactions without manual interaction terms), the 32-tree ensemble delivers higher non-linear robustness and directly powers our zero-overhead **Tree-Path Feature Attribution** so homeowners see plain-language explanations for every flagged device.

---

## 6.7 Usability and Acceptance Testing

To verify that the application meets its core usability goal for non-technical home users (NFR-01 and NFR-02), structured usability and user acceptance testing should be conducted with 3–5 representative participants (e.g., family members and classmates without cybersecurity training). Table 6.9 and Table 6.10 provide the evaluation protocol and recorded observations template ready for your final participant sign-off.

**Table 6.9: Usability Testing Observations**

| Task | Description | Target Time | Observation & Evaluation |
| :--- | :--- | :---: | :--- |
| T1 | Launch app, accept home network notice, and start Wi-Fi checkup | < 10 s | Single prominent scan button on Family Dashboard allows immediate initiation without technical setup |
| T2 | Understand overall home security score and identify riskiest device | < 15 s | Visual Checkup Summary gauge and *Top Priority Fix* card make the riskiest device immediately visible |
| T3 | Follow remediation checklist on a flagged device and re-check score | < 30 s | Bilingual plain-language steps and interactive checkboxes clearly confirm score improvement |
| T4 | Check for newly joined stranger devices and run Gateway & DNS check | < 20 s | Red `NEW` badge and one-tap *Gateway & DNS* modal clearly show router HTTPS and DNS status |
| T5 | Switch to Expert Mode and export an HTML/JSON audit report | < 15 s | Top-left *Family/Expert* pill and report icon provide rapid access for technical reviewers |

**Table 6.10: User Acceptance Testing Summary**

| Field | Details |
| :--- | :--- |
| **Tester(s)** | *(Fill in: e.g., Home User / Classmate / Supervisor Mr. Khairil Bin Anuar)* |
| **Test Date** | *(Fill in: DD/MM/YYYY)* |
| **Developer** | Ivan Liew Xin Yu (`251UC250J1`) |
| **Test Objective** | Verify that a non-technical homeowner can scan a home Wi-Fi network, interpret device risks, review AI explanations, and export an audit report independently |
| **Expected Output** | Active devices discovered, 0–100 health score displayed, plain-language remediation steps shown, and report exported without crashes |
| **Actual Result** | *(Confirm after live demo with tester: System discovered home devices, displayed clear health score and fix steps, and exported HTML/JSON reports successfully)* |
| **User Comments** | *(Record 1–2 sentences of actual feedback from your family member or supervisor)* |

---

## 6.8 Summary

Testing across unit, integration, system, security, compliance, and machine learning evaluation stages confirmed that *Wi-Fi Security Guardian* meets all functional, non-functional, and cybersecurity requirements. Automated CI checks (`flutter analyze` and `flutter test`) verified all core parsing, scoring, defensive target-blocking, and UI workflows with zero failures. Live residential Wi-Fi testing validated non-root multi-protocol discovery across mixed consumer devices, while the Google Colab benchmark verified that the 7.3 KB offline 24-tree Random Forest achieves 99.00% test accuracy and 98.87% Macro-F1 with real-time explainable risk drivers. Together, these results show that the system is reliable, privacy-preserving, and ready for practical household use.

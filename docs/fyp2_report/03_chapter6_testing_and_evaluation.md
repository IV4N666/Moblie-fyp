# Chapter 6: Testing and Evaluation

## 6.1 Unit Testing

To ensure that every core networking parser, scoring rule, security guard, persistence routine, and machine learning inference path behaves deterministically across code revisions, an automated unit and regression test suite (`test/smoke_test.dart`, 1,441 lines) was engineered and executed via `flutter test` on every commit through GitHub Actions CI.

### 6.1.1 Unit Test Plan

Table 6.1 outlines the 14 unit test cases (`UT-01` to `UT-14`) organised across the five top-level unit test blocks in `test/smoke_test.dart`.

*Table 6.1: Unit Test Plan (`UT-01` to `UT-14`)*

| Module | No | Test ID | Function / Capability Under Test | Test Date |
| :--- | :-: | :---: | :--- | :---: |
| Security Scoring | 1 | `UT-01` | Device penalty ordering & monotonic network score improvement | CI Automated |
| Security Scoring | 2 | `UT-02` | Anti-dilution network score ceilings (`CRITICAL <= 69`, `HIGH <= 84`) | CI Automated |
| Network Info & CIDR | 3 | `UT-03` | Wi-Fi interface prioritisation (`wlan0` vs. cellular/VPN) & `/22` mesh CIDR math | CI Automated |
| Security Guards | 4 | `UT-04` | Strict RFC 1918 local target guard (blocking decimal/hex/octal/IPv6/userinfo) | CI Automated |
| LAN Discovery & Naming | 5 | `UT-05` | TCP RST liveness, 6-protocol naming (DNS-PTR, mDNS QU, UPnP, NetBIOS, HTML) | CI Automated |
| IoT Broadcast Parsers | 6 | `UT-06` | Xiaomi miIO, TP-Link Kasa XOR, WS-Discovery (Windows/ONVIF/WSD), CoAP | CI Automated |
| Vendor & OUI Registry | 7 | `UT-07` | 274-entry universal unicast OUI invariant (`firstByte & 0x03 == 0`) & Private MAC | CI Automated |
| Gateway & DNS Audit | 8 | `UT-08` | Same-host HTTPS redirect guard, non-443 redirect, RFC 2606 & IPv6 DNS check | CI Automated |
| Hidden Camera Sniffer | 9 | `UT-09` | One-finding-per-host deduplication & non-camera workstation false-positive guard | CI Automated |
| Anti-Piggybacking & Storage | 10 | `UT-10` | Per-network `networkKey` isolation, atomic write, v1 migration, Scan 3 & MAC spoof | CI Automated |
| On-Device AI v2.1 | 11 | `UT-11` | Pure-JSON 32-tree RF v2.1 inference, anti-shortcut regressions & XAI normalisation | CI Automated |
| Report Export & Sanitisation | 12 | `UT-12` | Bilingual EN/中文, Privacy Redaction, CSV formula & Markdown XSS sanitisation | CI Automated |
| Wi-Fi Radio & Channels | 13 | `UT-13` | WPA3/WPA2/WEP/OPEN grading, Android 10–11 fallback & channel recommendation | CI Automated |
| Guest Wi-Fi QR & Ping | 14 | `UT-14` | ZXing WIFI QR escaping (`\ ; , : "`), 12-char CSPRNG password & Ping jitter | CI Automated |

### 6.1.2 Unit Test Data

Table 6.2 summarises the representative valid, boundary, and adversarial test inputs executed against each unit.

*Table 6.2: Unit Test Data Summary*

| Module | Test ID | Function | Relevant Test Data |
| :--- | :---: | :--- | :--- |
| Security Scoring | `UT-01` | `evaluateNetworkHealth` | 8-device Demo testbed (`192.168.1.0/24`); printer ports `80` (-20) & `9100` (-10); camera fix removing `23/554/80` |
| Security Scoring | `UT-02` | Anti-dilution caps | 19 clean hosts + 1 Telnet `:23` Critical host (20 total); 19 clean + 1 Hikvision `:8000` High host |
| Network Info & CIDR | `UT-03` | `NetworkContext` | `wlan0` (`192.168.1.25`) vs. `rmnet_data0` / `tun0`; mesh `192.168.70.15/22` (`gw .68.1`, `1,022` hosts); invalid mask `255.255.0.255` |
| Security Guards | `UT-04` | `isAllowedLocalTarget` | Blocked: `8.8.8.8`, `google.com`, `134744072`, `0x08080808`, `010.010.010.010`, `2001:4860:4860::8888`, `http://192.168.0.1@evil.com`; Allowed: `192.168.0.1`, `printer.local` |
| LAN Discovery & Naming | `UT-05` | `LanIdentityService` | `errno 111`/`10061` RST vs. `110` timeout; mDNS QU `0x80`; UPnP `<friendlyName>unifi-TV</friendlyName>`; Spotify hex `f896da3be1b2525b`; Ping `TTL=128` |
| IoT Broadcast Parsers | `UT-06` | Binary decoders | Real captured miIO hex `21310020...2c93ff48...`; Kasa XOR payload; ONVIF `Tapo_C200`; WSD `PrintDeviceType`; 21-byte CoAP NON `0x50` |
| Vendor & OUI Registry | `UT-07` | `VendorLookupService` | All 274 OUI keys (`00:80:77` Brother, `48:B0:2D` NVIDIA, `40:3F:8C` TP-Link); randomised `FA:8F:E6:11:22:33`; `HP-Pavilion-15` vs. printer |
| Gateway & DNS Audit | `UT-08` | `GatewaySecurityService` | Redirect `https://192.168.0.1:8443/login` vs. spoofed `https://192.168.0.99/login`; IPv6 DNS `2606:4700:4700::1111`, `fe80::1`, `fd12:3456::1`, `f000::1` |
| Hidden Camera Sniffer | `UT-09` | `analyzeFromInventory` | Dual-port `Tapo-Cam` (`554` + `8000`) alongside developer laptop `Dev-Laptop` (`8000` + `8081`) |
| Anti-Piggybacking & Storage | `UT-10` | `HistoryService` | `home-5g\|192.168.1.0/24` vs. `hotel-guest\|192.168.1.0/24`; legacy v1 JSON; truncated `{corrupt`; Scan 2 & 3 stranger; spoofed router MAC `DE:AD:BE:EF:00:01` |
| On-Device AI v2.1 | `UT-11` | `LocalAiForest.predict` | Bundled `assets/models/iot_ai_forest.json` (32 trees, 18 features); single-port Mirai `:2323`; MacBook AirPlay+Redis; NAS 5-safe+Telnet; clean Cloud Camera |
| Report Export & Sanitisation | `UT-12` | `ReportExportService` | `=HYPERLINK(...)`, `+cmd\|/C calc`, `<script>alert(\`x\`)</script>`; `Home-Secret-WiFi`, `AA:BB:CC:DD:EE:FF`, `"Mom's Personal iPhone"` with `redactPrivacy: true` |
| Wi-Fi Radio & Channels | `UT-13` | `WifiRadioService` | `WPA3`, `OWE`, `WPA2`, `WEP`, `OPEN`; `[WPA2-PSK-CCMP][RSN-SAE-CCMP][ESS]`; Demo Ch 6 crowded scenario (6 neighbour APs); Android 10–11 fallback |
| Guest Wi-Fi QR & Ping | `UT-14` | `GuestWifiQrPayload` & `Ping` | SSID `Home;Wi:Fi,"1"`, Password `P@ss\word;1`, `hidden: true`; empty password `nopass`; Ping samples `[10, 20, 14] ms` |

### 6.1.3 Unit Test Results

Table 6.3 documents the expected versus actual outcomes verified by `flutter test --no-pub` in CI.

*Table 6.3: Unit Test Results and Evaluation*

| Test ID | Test Case | Expected Results | Actual Results | Evaluation |
| :---: | :--- | :--- | :--- | :---: |
| `UT-01` | Demo scoring & monotonic remediation | Initial `60–74` (`FAIR`); printer ranks `:80` before `:9100`; fixing camera lifts tier to `GOOD` | Exact range `60–74` (`FAIR`); `:80` ranked first; improved score rose cleanly to `GOOD` | **PASS** |
| `UT-02` | Anti-dilution caps on 20-host network | Critical host caps score `<= 69` (`FAIR`); High host caps score `<= 84` | Verified `<= 69` (`FAIR`) and `<= 84` across 20-host dilution test | **PASS** |
| `UT-03` | Interface scoring & `/22` CIDR math | `wlan0` outranks `rmnet`/`tun0`; `/22` yields `1,022` hosts & broadcast `.71.255`; non-contiguous mask defaults to `/24` | All interface, boundary exclusion (`.0`/`.255`), and `/22` assertions matched | **PASS** |
| `UT-04` | Private-LAN target guard | Blocks all 7 bypass encodings; allows RFC 1918, `127.0.0.1`, and `.local` | All public/integer/octal/IPv6/userinfo bypasses rejected; LAN targets permitted | **PASS** |
| `UT-05` | Liveness & 6-protocol naming | RST confirms alive; mDNS QU `0x80` set; UPnP `unifi-TV` wins over Spotify hex; TTL 128 -> Windows PC | All socket error codes, DNS/UPnP/NetBIOS/HTML decoders, and TTL heuristics passed | **PASS** |
| `UT-06` | IoT broadcast & DNS safety | miIO ID `2C93FF48`, Kasa JSON, ONVIF `Tapo_C200`, WSD printer, CoAP `0x50`; DNS pointer loop returns `null` | All packet parsers and truncation/loop guards matched exact byte expectations | **PASS** |
| `UT-07` | 274 OUI invariants & Private MAC | `>= 220` OUIs (274 actual), 100% `(firstByte & 0x03) == 0`; `FA:8F:E6` flagged randomised | 274/274 universal unicast keys passed; Brother & NVIDIA matched; `HP-Pavilion-15` -> PC | **PASS** |
| `UT-08` | Gateway HTTPS & IPv6 DNS | Same-host `:8443` redirect accepted; `.99` rejected; IPv6 Cloudflare/ULA/link-local classified accurately | All same-host, non-443, and IPv4/IPv6 DNS assertions passed | **PASS** |
| `UT-09` | Camera deduplication | 1 finding for `Tapo-Cam` (prioritising `:554`), 0 false alerts on `Dev-Laptop` | Returned exactly 1 camera (`192.168.0.60:554`) and excluded `Dev-Laptop` | **PASS** |
| `UT-10` | Per-network storage & anti-piggybacking | Hotel bucket empty; v1 migrates; corrupt JSON recovers; Scan 3 keeps stranger; MAC spoof alerts | All bucket isolation, atomic disk round-trip, recovery, and spoof checks passed | **PASS** |
| `UT-11` | RF v2.1 inference & anti-shortcut | 32 trees loaded; phone/TV/cloud-cam `normal`; Mirai/Redis/MacBook/NAS `critical`; XAI shares sum to `1.0` | All normal/critical classes, confidence floors, and XAI shares (`±0.01`) passed | **PASS** |
| `UT-12` | Bilingual & privacy-redacted reports | CSV prefixes formulas with `'`; Markdown strips `<script>`; Privacy Mode hides SSID/alias & masks MAC `AA:BB:CC:**:**:**` | All 4 formats (`MD`, `HTML`, `JSON`, `CSV`) verified clean and properly redacted | **PASS** |
| `UT-13` | Wi-Fi encryption & channel analysis | Demo Ch 6 -> `crowded` recommending Ch `11`; Android 10–11 capability fallback detects `WPA3` (`strong`) | Exact grade, channel mapping (`1/6/11/36/149`), congestion, and recommendation passed | **PASS** |
| `UT-14` | Guest QR & Ping statistics | Escaped ZXing string matches RFC/ZXing syntax; 12-char password generated; jitter `8.0 ms`, `0%` loss | Exact escaped payload, `nopass` fallback, password length, and jitter verified | **PASS** |

## 6.2 Integration Testing

Integration testing verifies end-to-end state propagation across multiple coupled modules (settings, navigation, scanning, scoring, AI inference, persistence, and modals) inside Flutter's widget test harness (`test/smoke_test.dart`, lines 1165–1351, `540 × 1200 dp` viewport). Table 6.4 presents the eight verified integration test cases (`IT-01` to `IT-08`).

*Table 6.4: Integration Testing Results (`IT-01` to `IT-08`)*

| # | Test Case | Units Integrated | Test Procedure | Expected Results | Actual Results |
| :-: | :--- | :--- | :--- | :--- | :--- |
| `IT-01` | Demo Mode & 8-Device Home Checkup | `DashboardScreen`, `ModesSheet`, `ScannerService`, `SecurityScoringService` | Open `Modes & Settings` -> enable Demo Mode -> tap `Run Demo Home Checkup` | 8 devices scanned; `Top Priority Fix for Your Home` rendered on Home tab | **PASS** — Score gauge and Top Priority Fix card rendered accurately |
| `IT-02` | Devices Tab & Live Bilingual Switch | `DashboardScreen`, `AppSettingsService`, `NavigationBar` | Switch to `Devices` tab -> scroll to camera -> toggle `中文` -> toggle `EN` | Header updates `Home Devices (8)` -> `家里的设备清单 (8)` -> `Wi-Fi Guardian` cleanly | **PASS** — Live bilingual rebuild worked with zero state loss |
| `IT-03` | Guided Fix Checklist & Live Re-Check | `DashboardScreen`, `DeviceDetailScreen`, `VulnerabilityCard`, `HistoryService` (Demo) | Open Top Priority Camera -> check 3 fix steps -> tap `Re-Check Device Security Now` | Active vulnerabilities drop from `Recommended Actions (3)` to `(2)` without writing disk | **PASS** — Verified live remediation drop `3 -> 2` and Demo isolation |
| `IT-04` | Gateway/DNS, Wi-Fi Health & Guest QR | `Protect Tab`, `GatewaySecurityService`, `WifiHealthScreen`, `GuestWifiQrScreen` | Open Gateway sheet; open Wi-Fi Health; open Guest QR & tap `New Strong Password` | Displays `Modern Encryption (WPA2)`, `Cleanest (Ch 11)`, `Demo-SmartHome-WiFi-Guest` QR | **PASS** — All 3 screens loaded and updated interactively |
| `IT-05` | Watchdog Toggle & Checkup Summary | `Protect Tab`, `AppSettingsService`, `ScanSummaryScreen` | Tap `Watchdog: OFF` -> verify `Watchdog: ON` -> open `Visual Checkup Summary` | Watchdog toggles cleanly; Summary shows `Household Device Breakdown (8)` | **PASS** — State persisted and summary metrics aligned |
| `IT-06` | Privacy Report Export & Share UI | `ReportModal`, `ReportExportService`, `AndroidLanBridge` | Open Report Modal -> verify `Copy` & `Share` -> toggle `Privacy Mode` -> switch `JSON` & `CSV` | Both action buttons visible; all formats regenerate redacted output cleanly | **PASS** — All 4 tabs and redaction toggle worked without error |
| `IT-07` | Expert HUD & Subnet Data Grid | `ModesSheet`, `ExpertDashboardView`, `AppSettingsService` | Enable `Expert Technical Mode` -> inspect HUD and scroll to `Subnet Data Grid (8)` | Switches from 3-Tab Family UI to espresso HUD displaying all 8 devices | **PASS** — Expert HUD and grid rendered cleanly |
| `IT-08` | All 4 Expert Diagnostic Sub-Tools | `HiddenCameraScreen`, `CustomPortScanScreen`, `PingDiagnosticScreen`, `AnomalyDetectionScreen`, `LocalAiForest` | Navigate sequentially into all 4 Expert shortcut tools and back | Each screen loads; AI screen renders `Key AI Risk Drivers:` XAI badges | **PASS** — All 4 routes verified with live XAI drivers |

## 6.3 System Testing

Following the FCI Chapter 6 system-testing convention, Table 6.5 evaluates the completed *Wi-Fi Security Guardian* system side-by-side against all functional and non-functional requirements defined in Chapter 3, noting any operating-system boundary conditions transparently.

*Table 6.5: System Testing — Requirements vs. Actual Developed Functions*

| # | System Requirement (Chapter 3) | Actual Developed Function & Verification Status |
| :-: | :--- | :--- |
| 1 | `FR-01`, `FR-12` & `NFR-03/04`: Non-root `/24` & `/22` discovery under 30 s, live 5-stage ETA, safe cancel & DTIM pacing | **Fully Met:** 5-stage pipeline (`MainActivity.kt` + `ScannerService`) discovers live residential `/24` devices in `< 15 s`, supports `/22` mesh (`1,022` hosts) with 4 ms ICMP / 13 ms ARP pacing, streams calibrated ETA progress (`ScannerProgress`), and preserves discovered hosts upon mid-scan cancellation. *(Boundary: deep-sleeping or AP-isolated nodes cannot answer until active.)* |
| 2 | `FR-02`: 6-protocol naming, OUI lookup & Private MAC detection | **Fully Met:** DNS-PTR, 2-wave mDNS/NSD, SSDP/UPnP, NetBIOS, Chromecast Eureka, HTTP/TLS, 274 universal OUIs, and `Private MAC` educational badge in `DeviceDetailScreen`. |
| 3 | `FR-03`, `FR-04`, `FR-05`: Port audit, 0–100 score & 5-tier classification | **Fully Met:** 30 TCP + 3 Phase-0 UDP ports audited against 29 bilingual rules with anti-dilution caps (`<= 69` Critical, `<= 84` High) and 5 colour-coded tiers. |
| 4 | `FR-06`, `FR-07`, `FR-08`, `NFR-01`: Dual-mode bilingual UX & checklists | **Fully Met:** 3-Tab Family Mode + Expert HUD, 100% EN/中文 toggle, interactive checklists, live Re-Check, offline per-device Q&A, custom naming, and Trusted whitelisting. |
| 5 | `FR-09`, `NFR-09`: Lightweight explainable on-device AI (`< 30 KB`) | **Fully Met:** Pure-JSON 32-tree Random Forest v2.1 (`20.8 KB`, 99.29% accuracy, 99.20% Macro-F1, 11/11 stress tests) blended with seven rule baselines and Leaf-Risk-Weighted Tree-Path XAI. |
| 6 | `FR-10`, `NFR-05`: 4-format privacy-redacted reports & native Share | **Fully Met:** Bilingual MD/HTML/JSON/CSV with Privacy Redaction Mode and zero-plugin Android `Intent.ACTION_SEND` Share Sheet; 0 cloud calls. |
| 7 | `FR-11`, `FR-13`, `FR-14`: Camera sniffer, Gateway/DNS & Watchdog | **Fully Met:** Deduplicated 6-port camera sniffer, same-host HTTPS & RFC 2606 DNS check, Scan 3 stranger persistence, MAC spoof alert, and `WifiWatchdogJobService` (`JobScheduler`). |
| 8 | `FR-15`, `FR-16`: Wi-Fi encryption/channels & offline Guest QR | **Fully Met:** WPA3/WPA2/WEP/OPEN grading (API 31+ & Android 10–11 fallback), 2.4/5/6 GHz congestion chart, and offline `qr_flutter` ZXing Guest QR + 12-char CSPRNG password. |
| 9 | `NFR-02`, `NFR-06`, `NFR-07`, `NFR-08`, `NFR-10`: Accessibility, security, reliability & CI | **Fully Met:** Automated `360 × 640 dp @ 1.5×` zero-overflow test, RFC 1918 post-DNS guard, atomic `.tmp -> rename` per-network v2 storage, R8/ProGuard, and green GitHub Actions APK/AAB CI. |

## 6.4 Security and Policy Compliance Testing

### 6.4.1 Application Security Risk Assessment

Because a network security tool itself could be abused or leak sensitive household metadata if poorly engineered, adversarial self-assessment was conducted across six application-level threat vectors. Table 6.6 records each threat, severity rating, implemented countermeasure, and verification proof.

*Table 6.6: Application Security Risk Assessment and Implemented Mitigations*

| Threat Vector | Risk Rating | Implemented Mitigation | Verification Proof |
| :--- | :---: | :--- | :--- |
| External scanning / SSRF misuse via Expert tools | **High** | `normalizeTargetHost()` + post-DNS `resolveAllowedLocalTarget()` block public IPs, decimal/hex/octal IPs, public IPv6, and `@` userinfo spoofs | `UT-04` (`test/smoke_test.dart`) — 7/7 bypass payloads rejected |
| Report CSV formula injection & HTML/MD XSS | **High** | `escapeCsvField()` prefixes `= + - @ \|` payloads with `'`; `escapeMdCell()` & HTML escaper neutralise `<script>`, backticks, and pipes | `UT-12` (`test/smoke_test.dart`) — all injection strings neutralised |
| Rogue LAN gateway HTTPS redirect spoofing | **Medium** | `isValidGatewayHttpsRedirect()` enforces strict same-host gateway IP match plus live TCP check on target HTTPS port | `UT-08` (`test/smoke_test.dart`) — `.99` redirect blocked |
| Background Watchdog scanning hotel/public Wi-Fi | **High** | `WifiWatchdogJobService.kt` requires direct non-VPN Wi-Fi, RFC 1918 IP, and exact match to saved `home_subnet` CIDR before probing | Static Kotlin audit & per-network `homeSubnet` sync |
| Extraction of local home history via Android Backup | **Medium** | `android:allowBackup="false"` in `AndroidManifest.xml`; private `Context.getFilesDir()` via `AppStoragePaths` | Manifest inspection & `UT-10` atomic storage test |
| Unapproved stranger silently promoted to trusted | **High** | `HistoryService` preserves `NEW` flags across Scan 2 and Scan 3 until explicit user trust; `syncWatchdogBaseline` sends strictly `knownSafeIps` | `UT-10` (`test/smoke_test.dart`) — Scan 3 & MAC spoof verified |

### 6.4.2 OWASP IoT Top 10 and Google Play Policy Compliance

Table 6.7 verifies coverage against relevant OWASP IoT Top 10 categories (OWASP, 2018) and Google Play release requirements.

*Table 6.7: OWASP IoT Top 10 and Google Play Policy Compliance Verification*

| Standard / Policy Item | Compliance Implementation in `com.ivan.wifi_guardian_app` | Status |
| :--- | :--- | :---: |
| OWASP I1 (Weak/Default Passwords) | Flags Telnet (`23/2323`), Dahua (`37777`), Hikvision (`8000`), and router HTTP with brand-specific password reset steps | **Verified** |
| OWASP I2 (Insecure Network Services) | Audits 33 TCP/UDP services (FTP, TFTP, SNMP, UPnP, SMB, VNC, RDP, Redis, MongoDB, MySQL, PostgreSQL, RTSP) | **Verified** |
| OWASP I3 & I7 (Insecure Interfaces / Data Transfer) | Detects cleartext HTTP admin panels, MQTT (`1883`), CoAP (`5683`), WEP/OPEN Wi-Fi, and gateway HTTP-only portals | **Verified** |
| OWASP I9 (Insecure Default Settings) | Flags exposed UPnP, RAW printer (`9100`), unisolated cameras, and guides Guest Wi-Fi isolation with offline QR | **Verified** |
| Google Play Location & Data Safety Policy | Minimal 8 manifest permissions (no unused `NEARBY_WIFI_DEVICES`), pre-prompt Location rationale (100% optional, zero GPS), bilingual `PRIVACY_POLICY.md`, zero third-party trackers | **Verified** |
| Google Play Binary & Signing Standards | Production `applicationId` `com.ivan.wifi_guardian_app`, `.aab` App Bundle output, R8/ProGuard rules (`proguard-rules.pro`), icon tree-shaking, transparent adaptive launcher icon | **Verified** |

## 6.5 On-Device Machine Learning Model Evaluation

### 6.5.1 Model Architecture Selection and Debiased v2.1 Performance

Training and model selection were executed reproducibly in Google Colab (`ml/train_local_ai_colab.ipynb`). During the initial v2.0 architectural benchmark (`N = 12,000`, 5-fold stratified CV Macro-F1 and held-out 20% test evaluation), four candidate scikit-learn classifiers were evaluated to balance accuracy, inference latency, explainability, and pure-Dart deployment size. While HistGradientBoosting achieved the highest raw v2.0 test accuracy (`99.75%`), its serialised footprint (`1,246.4 KB`) was 50–60× larger and poorly suited to lightweight tree-path explanations. Logistic Regression was compact (`2.1 KB`) but relied on linear additive weights that cannot naturally capture non-linear multi-port interactions or produce decision-path explanations. Random Forest (`32` trees, `max_depth = 8`) therefore offered the strongest engineering trade-off.

Subsequent adversarial review of v2.0 uncovered two shortcut-learning edge cases (a benign media port masking a critical database port, and low `insecure_ratio <= 0.167` masking a Telnet backdoor on a multi-service NAS). Accordingly, the training pipeline was upgraded to **v2.1 (`N = 14,000`; `4,200` normal, `2,800` low, `3,500` suspicious, `3,500` critical; 80/20 stratified split = `11,200` train / `2,800` test)**, injecting mixed-benign + critical corner cases, equalising `rtt_ms_capped` (`lognormal(2.4, 0.7)`) across all four classes to eliminate latency shortcuts, and aligning `low` CVSS boundaries (`2.5–6.6`). Table 6.8 reports the recorded v2.0 architectural selection benchmark alongside the final deployed debiased Random Forest v2.1 performance (59.9× smaller than HistGradientBoosting at `20.8 KB`). The resulting v2.1 confusion matrix and feature importance plots are presented in Figure 6.1, and the four-model comparative visual benchmark is shown in Figure 6.2.

*Table 6.8: Architectural Model Selection Benchmark (v2.0) and Final Debiased Random Forest v2.1 Performance*

| Evaluation Stage & Model | Corpus (`N`) | 5-Fold CV F1 | Test Accuracy | Test Macro-F1 | Footprint & Notes |
| :--- | :---: | :---: | :---: | :---: | :--- |
| v2.0 Baseline — Logistic Regression | 12,000 | 99.10% | 99.29% | 99.20% | `2.1 KB` (`0.0024 ms`); linear boundary, no tree-path XAI |
| v2.0 Baseline — Decision Tree (`depth=8`) | 12,000 | 97.78% | 97.79% | 97.54% | `3.7 KB` (`0.0004 ms`); higher single-tree variance |
| v2.0 Baseline — HistGradientBoosting | 12,000 | 99.64% | 99.75% | 99.72% | `1,246.4 KB` (`0.0444 ms`); ~60× heavier than deployed RF |
| v2.0 Candidate — Random Forest (`32t, d=8`) | 12,000 | 99.00% | 99.08% | 98.97% | `25.2 KB` (`0.0081 ms`); 7/7 basic checks, 2 shortcut gaps |
| **Final Deployed — Random Forest v2.1 (`32t, d=8`)** | **14,000** | — | **99.29%** | **99.20%** | **`20.8 KB` pure JSON (`iot_ai_forest.json`); 11/11 anti-shortcut PASS** |

*(Insert 300 DPI Colab v2.1 Confusion Matrix and Feature Importance chart exported from Code Cell 4 of `ml/train_local_ai_colab.ipynb` here.)*  
*Figure 6.1: On-Device Random Forest v2.1 Evaluation Charts (Confusion Matrix and Feature Importance)*

*(Insert 300 DPI Colab 4-Model Benchmark chart exported from Code Cell 6 of `ml/train_local_ai_colab.ipynb` here — note: if re-running Code Cell 6 on v2.1, update Table 6.8 baseline rows with the matching v2.1 printouts.)*  
*Figure 6.2: Four-Model Machine Learning Architecture Comparison (Accuracy, Macro-F1, and Footprint)*

### 6.5.2 Eleven-Scenario Anti-Shortcut Stress Testing and XAI Verification

To verify real-world generalisation beyond aggregate accuracy, the exported `assets/models/iot_ai_forest.json` artefact is validated both inside Google Colab (`assert all_ok`) and natively in Dart (`test/smoke_test.dart`) across 11 domain and adversarial scenarios. Table 6.9 lists all 11 scenarios and outcomes.

*Table 6.9: Eleven-Scenario Real-World and Anti-Shortcut ML Stress-Test Results*

| # | Device Profile Scenario | Open Ports / Key Context | Expected Class | Actual Outcome |
| :-: | :--- | :--- | :---: | :---: |
| 1 | Clean iPhone / Smartphone | 0 open ports, trusted | `normal` | **PASS** (`score < 0.15`, 0 XAI risk drivers) |
| 2 | Benign Smart TV | Cast (`8008`) + AirPlay (`7000`), trusted | `normal` | **PASS** (`score < 0.15`, zero false alarm) |
| 3 | Secured Cloud Camera | Camera role, 0 open LAN ports, trusted | `normal` | **PASS** (`score < 0.15`, no role bias) |
| 4 | Home Router (Standard) | HTTP (`80`) + HTTPS (`443`) | `low` | **PASS** |
| 5 | Office Network Printer | AirPrint (`631`) + RAW (`9100`) | `low` | **PASS** |
| 6 | Exposed Smart Camera | RTSP (`554`) + HTTP (`80`), untrusted | `suspicious` | **PASS** |
| 7 | Single-Port Mirai IoT Bulb | IoT Telnet (`2323`), `CVSS = 0` test | `critical` | **PASS** (`score >= 0.70`, no CVSS shortcut) |
| 8 | Office PC Exposing Redis | Redis (`6379`), `CVSS = 0` test | `critical` | **PASS** (`score >= 0.65`) |
| 9 | **Anti-Shortcut 1: MacBook AirPlay + Redis** | AirPlay (`7000`) + Redis (`6379`) | `critical` | **PASS** (`score >= 0.70`; media shortcut defeated) |
| 10 | **Anti-Shortcut 2: NAS 5 Safe Ports + Telnet** | `22, 443, 8443, 631, 7000` + Telnet (`23`) | `critical` | **PASS** (`score >= 0.75`; ratio shortcut defeated) |
| 11 | Demo TP-Link Tapo Camera | Telnet (`23`) + RTSP (`554`) + HTTP (`80`) | `critical` | **PASS** (`conf >= 0.85`, Top-3 XAI sum `= 1.00`) |

## 6.6 Usability and Small-Screen Accessibility Testing

In alignment with Chapter 3 non-functional requirements `NFR-01` (one-tap plain-language usability), `NFR-02` (360 × 640 dp at 1.5× font scale zero overflow), and `NFR-03` (`< 30 s` residential scan latency), usability and field performance were evaluated at two levels: (1) automated accessibility stress testing and live residential LAN trials (Table 6.10), and (2) a structured end-user usability protocol linked to `NFR-01` and `FR-06`–`FR-16` (Table 6.11).

*Table 6.10: Automated Small-Screen Accessibility (360 × 640 dp at 1.5× Scale) and Residential LAN Performance Verification*

| Verification Dimension | Environment / Configuration | Observed Quantitative Result | Compliance |
| :--- | :--- | :--- | :---: |
| **Small-Screen Accessibility (`testWidgets`)** | `360 × 640` logical dp (`720 × 1280` px @ `2.0` DPR), `TextScaler.linear(1.5)` | `0` exceptions (`tester.takeException() == null`) across Home, Demo scan, Devices (8), Protect, `WifiHealthScreen`, `GuestWifiQrScreen`, and EN -> 中文 live switch | **PASS (`NFR-02`)** |
| **Live Residential LAN Trial (`192.168.0.0/24`)** | Physical Android smartphone on residential TM Unifi Wi-Fi (no root) | Complete 5-stage sweep in `< 15 s`; uncovered Unifi router (`.1`, JS redirect `/cgi-bin/index2.asp`), Skyworth `unifi-TV` (filtered noisy hex `f896da3be1b2525b`), Xiaomi miIO (`.98`), firewalled Windows laptop (`TTL=128`), stealth TP-Link (`.208`, `40:3F:8C`), and Android phones with zero device crashes | **PASS (`NFR-03/04`)** |
| **CI Static Analysis & Packaging** | GitHub Actions (`ubuntu-latest`, Flutter `3.22.x`, Java 17) | `flutter analyze --no-pub --no-fatal-infos`: 0 errors/warnings; `flutter test --no-pub`: 7/7 test suites PASS; signed/tree-shaken APK & AAB + SHA-256 built cleanly | **PASS (`NFR-10`)** |

Figure 6.3 documents the automated GitHub Actions verification run confirming clean static analysis, test execution, and release packaging.

*(Insert screenshot of the green GitHub Actions CI run showing Analyze, Test, Build APK/AAB, and Release artefacts here.)*  
*Figure 6.3: GitHub Actions Continuous Integration Pipeline Passing Analysis, Tests, and Release APK/AAB Packaging*

Table 6.11 defines the structured five-task human usability protocol (`T1`–`T5`) aligned directly with Chapter 3 usability requirements (`NFR-01`) and FCI Chapter 6 reporting format. Complete the participant timings during live evaluation before final binding.

*Table 6.11: Usability Testing Protocol Linked to Chapter 3 User Requirements*

| Date / Time | Task (Linked Requirement) | Subject | Target Time | Observed Time (s) | Observation | Status | Conclusion |
| :--- | :--- | :---: | :---: | :---: | :--- | :---: | :--- |
| *(DD/MM/YYYY)* | **T1:** Launch app and run 1-tap home Wi-Fi checkup (`FR-01`, `NFR-01`) | Subject 1 *(Non-Technical)* | `< 20 s` | *(Record)* | *(Record user navigation and clarity of ETA progress)* | *(Pass/Mod.)* | *(Assess 1-tap clarity)* |
| *(DD/MM/YYYY)* | **T2:** Identify #1 risky device, tick fix steps & tap Re-Check (`FR-06`) | Subject 1 | `< 30 s` | *(Record)* | *(Record comprehension of plain-language analogy)* | *(Pass/Mod.)* | *(Assess remediation UX)* |
| *(DD/MM/YYYY)* | **T3:** Label an unnamed Private-MAC phone & mark Trusted (`FR-02`, `FR-08`) | Subject 2 *(Homeowner)* | `< 20 s` | *(Record)* | *(Record reaction to Private MAC educational badge)* | *(Pass/Mod.)* | *(Assess anxiety reduction)* |
| *(DD/MM/YYYY)* | **T4:** Check Wi-Fi encryption/channel & generate Guest QR (`FR-15`, `FR-16`) | Subject 2 | `< 25 s` | *(Record)* | *(Record ease of reading recommended channel & QR)* | *(Pass/Mod.)* | *(Assess Protect tab flow)* |
| *(DD/MM/YYYY)* | **T5:** Switch to Expert Mode, inspect AI drivers & export redacted report (`FR-07`, `FR-09`, `FR-10`) | Subject 3 *(IT/CS Student)* | `< 30 s` | *(Record)* | *(Record feedback on Expert HUD & Privacy Mode)* | *(Pass/Mod.)* | *(Assess technical depth)* |

## 6.7 User Acceptance Testing (UAT)

Table 6.12 follows the official FCI Chapter 6 acceptance-testing template to confirm final deployment readiness with the project supervisor / end-user evaluator.

*Table 6.12: User Acceptance Testing (UAT) Evaluation Form*

| Field | Acceptance Test Specification & Evaluation Record |
| :--- | :--- |
| **Tester** | *(Insert Evaluator Name & Role, e.g., Mr. Khairil Bin Anuar — Project Supervisor / Home End-User)* |
| **Test Date** | *(DD/MM/YYYY)* |
| **Prototype Developer** | Ivan Liew Xin Yu (`251UC250J1`) |
| **Test Objective** | Verify that the compiled Android release (`com.ivan.wifi_guardian_app`, `v1.0.0+3`) discovers home Wi-Fi devices without root access, computes accurate 0–100 security scores with plain-language fix steps and AI explanations, checks Wi-Fi encryption/channels, generates offline Guest Wi-Fi QR cards, and exports privacy-redacted reports reliably. |
| **Potential Test Inputs** | 1. Tap `Scan Home Wi-Fi Devices` (or enable `Presentation Demo Mode` in `Modes & Settings`).<br>2. Toggle `EN / 中文` language button.<br>3. Select Top Priority risky device, check off remediation steps, and tap `Re-Check Device Security Now`.<br>4. Open `Wi-Fi Encryption & Channels`, `Guest Wi-Fi QR Card`, `Gateway & DNS Self-Check`, and `AI Behavior Check`.<br>5. Open `Export Security Audit Report`, toggle `Privacy Mode`, and tap `Share`. |
| **Expected Test Outputs** | 1. Connected devices listed with vendor/category labels and accurate 0–100 score + 5-tier badge.<br>2. Full UI and report text switches cleanly between English and Chinese with zero overflow.<br>3. Score increases immediately upon remediation verification; Demo changes do not alter real home records.<br>4. Encryption grade, cleanest RF channel, scannable Guest QR, gateway status, and XAI risk drivers render offline.<br>5. Redacted report hides SSID, MAC suffix, and personal aliases and launches Android Share Sheet. |
| **Test Procedures** | 1. Install `Wi-Fi-Security-Guardian-v1.0.0.apk` on an unprivileged Android smartphone connected to home Wi-Fi.<br>2. Accept the Authorised Home Network Consent dialog and run a full live scan.<br>3. Inspect discovered devices, Private MAC badge, and Top Priority Fix checklist.<br>4. Navigate to the Protect tab and verify Camera Sniffer, AI Behavior Check, Wi-Fi Health, Guest QR, Gateway/DNS, and Watchdog.<br>5. Toggle Expert Mode to confirm Subnet Data Grid, Custom Port Sweep, and Ping/Jitter diagnostics, then export a Privacy Mode report. |
| **Actual Test Results** | *(Record observed outcome during UAT sign-off: All automated CI & pre-UAT checks PASSED on `v1.0.0+3`; live supervisor evaluation result to be signed off here.)* |
| **Comments by User** | *(Insert evaluator feedback and signature upon UAT completion.)* |

## 6.8 Summary

This chapter demonstrated the reliability, security, anomaly detection performance, and accessibility of *Wi-Fi Security Guardian* across 14 automated unit test cases, 8 integrated widget journeys, complete requirement-to-function traceability, adversarial security and Play compliance verification, debiased Random Forest v2.1 evaluation (99.29% accuracy, 99.20% Macro-F1, 11/11 anti-shortcut stress tests), 360 × 640 dp (1.5× scale) accessibility stress testing, and live residential LAN trials (`< 15 s`). Chapter 7 concludes this report by mapping objective attainment, key contributions, limitations, and recommendations for future work.

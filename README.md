# <img src="assets/icons/app_icon.png" width="38" align="top" style="border-radius:9px" alt="App Icon"> Wi-Fi Security Guardian (FYP 2 Final Release)

> **MMU FCI Final Year Project (`FYP01-CS-T2610-885`)** — *IoT Security Audit Tool for Home Wi-Fi Network*  
> **Author:** Ivan Liew Xin Yu (`251UC250J1`) • **Supervisor:** Mr. Khairil Bin Anuar • **Programme:** B.C.S. (Hons) Cybersecurity

A standalone, **100% offline**, zero-root Android mobile application built with **Flutter, Dart, and native Android Kotlin** that discovers all connected devices on your home Wi-Fi (including `/24` routers and `/22` mesh networks) with a **5-stage time-weighted `%` progress bar & live ETA**, calculates a transparent **0–100 Security Hygiene Score**, runs an **on-device 32-tree Explainable Random Forest AI v2.0** (`25.2 KB` pure JSON, `99.08%` Accuracy), checks your router for **HTTP plaintext admin & IPv4/IPv6 DNS hijacking**, monitors for **new stranger piggybacking & MAC spoofing**, and guides non-technical families through **bilingual (EN / 中文) step-by-step fixes**.

---

## 📥 Quick Download & Integrity Verification (Android)

| Official Release | Direct APK + SHA-256 | Scan to Download (QR Code) |
| :---: | :---: | :---: |
| [![GitHub Release](https://img.shields.io/badge/Release-v1.0.0-2e7d32?style=for-the-badge&logo=github)](https://github.com/IV4N666/Moblie-fyp/releases/tag/v1.0.0) | [![Direct APK](https://img.shields.io/badge/Download-APK-6D4C41?style=for-the-badge&logo=android)](https://github.com/IV4N666/Moblie-fyp/releases/download/v1.0.0/Wi-Fi-Security-Guardian-v1.0.0.apk) | <img src="download_qr_code.png" width="130" alt="Scan to Download APK"> |

- **Direct APK:** [Wi-Fi-Security-Guardian-v1.0.0.apk](https://github.com/IV4N666/Moblie-fyp/releases/download/v1.0.0/Wi-Fi-Security-Guardian-v1.0.0.apk)
- **SHA-256 Checksum:** [Wi-Fi-Security-Guardian-v1.0.0.apk.sha256](https://github.com/IV4N666/Moblie-fyp/releases/download/v1.0.0/Wi-Fi-Security-Guardian-v1.0.0.apk.sha256)
- **Privacy Policy:** [PRIVACY_POLICY.md](PRIVACY_POLICY.md) (100% local on-device analysis, zero cloud upload)
- **Compatibility:** Android 5.0–15 (API 21–35, ARM64 phones, tablets & 64-bit emulators — **no root required**)

---

## 🔄 FYP 1 vs. FYP 2 Evolution Comparison

| Dimension | FYP 1 Interim Prototype (`CPT6314`) | FYP 2 Final System (`CPT6324`) |
| :--- | :--- | :--- |
| **Platform & Deployment** | Python 3 + Tkinter desktop `.exe` (requires Windows/PC, Npcap & Admin rights) | Standalone **zero-root Android mobile app** (Flutter 3.22 + native Kotlin APK) |
| **Host Discovery Engine** | Scapy raw ARP broadcast on fixed `/24` subnet | Native `ConnectivityManager` (`/24` & `/22` mesh CIDR), `MulticastLock`, `NsdManager`, paced in-process `IPPROTO_ICMP` + UDP `:33434`, 2-wave IoT broadcasts (mDNS, SSDP, NetBIOS, Xiaomi miIO, WS-Discovery, TP-Link/Tuya/WiZ/CoAP) & **Kernel L2 ARP Oracle** for firewalled/silent hosts |
| **Radio & Gateway Checks** | Basic IP/MAC list only | Live **2.4 / 5 / 6 GHz band + link speed + RSSI** telemetry + **Gateway HTTPS Admin & RFC 2606 `.invalid` IPv4/IPv6 DNS Hijack Self-Check** |
| **AI Anomaly Detection** | Planned for FYP 2 (Section 5.2.2) | **32-tree On-Device Random Forest v2.0** (`25.2 KB` pure JSON, `N = 12,000`, **99.08% Accuracy**, **98.97% Macro-F1**) with **rule-floor + high-confidence ML elevation** & **Tree-Path Explainable AI risk drivers** + beginner next-step advice |
| **Continuous Protection** | One-shot manual scan only | **Anti-Piggybacking & MAC-Spoof Baseline Diff** (`NEW` stranger persistence + 1-tap Trust All) + **Visual Checkup Summary Page** + native Android **`JobScheduler` Home-Subnet Watchdog** notifications |
| **User Experience** | Single technical English Tkinter UI | **Dual-Mode (Family vs. Expert)** + **Bilingual (EN / 中文)** + **5-stage weighted `%` progress bar & live ETA** + **14 smart large-network filters & port/MAC search** + interactive checkable fix steps + live Re-Check |
| **Reports & Compliance** | Plain Text & HTML | **HTML, Markdown, CSV (RFC 4180 + formula-injection hardened) & JSON** + bilingual `PRIVACY_POLICY.md`, first-launch consent, **post-DNS RFC 1918 Private-LAN target guard**, `allowBackup="false"`, and Android 13+ `NEARBY_WIFI_DEVICES` |
| **CI/CD & Verification** | 8 manual Python checks | Automated **GitHub Actions CI**: `flutter analyze` gate + automated unit, cross-audit & widget regression suite + Release APK + **Play Store `.aab` App Bundle** + **SHA-256 checksum** |

---

## 🤖 On-Device Explainable AI v2.0 Benchmark (Google Colab)

Trained in [ml/train_local_ai_colab.ipynb](ml/train_local_ai_colab.ipynb) across 18 behavioural features (`N = 12,000`, 80/20 split, including single-port Mirai/Redis zero-CVSS anomalies and benign multi-port Smart TV/printer hard negatives) and exported as [assets/models/iot_ai_forest.json](assets/models/iot_ai_forest.json):

| Model | 5-Fold CV F1 | Test Accuracy | Test Macro-F1 | Footprint (KB) | Latency (ms/device) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Logistic Regression | 0.9910 | 0.9929 | 0.9920 | 2.1 | 0.0024 |
| Decision Tree (`max_depth=8`) | 0.9778 | 0.9779 | 0.9754 | 3.7 | 0.0004 |
| **Random Forest v2.0 (32 trees, Ours)** | **0.9900** | **0.9908** | **0.9897** | **25.2** | **0.0081** |
| HistGradientBoosting | 0.9964 | 0.9975 | 0.9972 | 1246.4 | 0.0444 |

- **49.5× smaller** (`25.2 KB` vs `1,246.4 KB`) and **5.5× faster** than HistGradientBoosting, with **zero native `.so`/TFLite dependencies**, **zero cloud API keys**, and **7/7 PASS** on the real-world edge-case stress test.
- Blends deterministically with a rule-floor + high-confidence ML elevation safeguard so critical rules (e.g., Telnet on a camera) are never diluted downward while zero-CVSS single-port behavioral anomalies are still elevated.

---

## ✨ Key Capabilities

1. **Family Mode (Beginner-Friendly):** 3-step quick-start card, 0–100 animated score gauge, Visual Checkup Summary Page, red `NEW` stranger badges, plain-language AI advice ("What to do now"), and interactive checkable fix checklists.
2. **Expert Mode (Technical HUD):** Sortable Subnet Data Grid, Hidden Camera Privacy Sniffer (RTSP/ONVIF), Custom Port & Banner Grabber (RFC 1918 LAN-guarded), Ping & RFC 3550 Jitter Diagnostics, and full 18-feature ML telemetry.
3. **Gateway & DNS Self-Check:** Verifies whether router admin port `:80` enforces HTTPS (`:443`) and runs an RFC 2606 `.invalid` NXDOMAIN test to flag DNS hijacking.
4. **Native Background Anti-Piggybacking Watchdog:** Android `JobScheduler` (`WifiWatchdogJobService.kt`) quietly checks your home Wi-Fi every 6 hours (Wi-Fi only, persists across reboot) and sends a local notification if an unrecognised IP joins.
5. **Viva / Demo Mode:** One-tap graduation-cap toggle loads a realistic 8-device smart-home testbed for live presentations even on AP-isolated campus Wi-Fi.

---

## 📱 How to Build & Test Locally

```bash
flutter pub get
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
flutter build apk --release --no-tree-shake-icons
```

---

## 📂 Project Architecture

```text
Moblie-fyp/
├── android/app/src/main/
│   ├── AndroidManifest.xml                       # NEARBY_WIFI_DEVICES, POST_NOTIFICATIONS & Watchdog service
│   └── kotlin/com/example/wifi_guardian_app/
│       ├── MainActivity.kt                       # MulticastLock, TRANSPORT_WIFI, NsdManager, ICMP/UDP & L2 ARP Oracle
│       └── WifiWatchdogJobService.kt             # Native Android JobScheduler background anti-piggybacking alerts
├── assets/models/
│   └── iot_ai_forest.json                        # 25.2 KB 32-tree pure-JSON Random Forest v2.0 trained in Colab
├── ml/
│   └── train_local_ai_colab.ipynb                # Google Colab trainer, 4-model benchmark & 300 DPI thesis charts
├── lib/
│   ├── main.dart                                 # Startup entrypoint & LocalAiForest asset loader
│   ├── models/                                   # DiscoveredDevice, PortInfo, SecurityVulnerability, RiskLevel
│   ├── services/
│   │   ├── android_lan_bridge.dart               # MethodChannel bridge (wifi_guardian/lan)
│   │   ├── anomaly_detection_service.dart        # Rule-floor + ML blend & 8-category beginner action advice
│   │   ├── app_settings_service.dart             # Mode, bilingual, consent & watchdog persistence
│   │   ├── gateway_security_service.dart         # Router HTTP/HTTPS & RFC 2606 .invalid DNS hijack self-check
│   │   ├── hidden_camera_service.dart            # RTSP/ONVIF camera privacy sniffer
│   │   ├── history_service.dart                  # Audit history, aliases, trust whitelist & anti-piggybacking diff
│   │   ├── lan_identity_service.dart             # 6-protocol naming & 2-wave IoT UDP broadcast parsers
│   │   ├── local_ai_service.dart                 # Zero-dependency pure-Dart Random Forest + Tree-Path XAI
│   │   ├── network_info_service.dart             # CIDR subnet math, 2.4/5/6 GHz band & RFC 1918 target guard
│   │   ├── ping_service.dart                     # Latency & RFC 3550 jitter diagnostics
│   │   ├── report_export_service.dart            # HTML, Markdown, RFC 4180 CSV & JSON audit exporters
│   │   ├── scanner_service.dart                  # Multi-stage non-root scanner & 8-device demo generator
│   │   ├── security_scoring_service.dart         # Deterministic 0–100 scoring & 5-tier classification
│   │   ├── vendor_lookup_service.dart            # MAC OUI, TTL OS fingerprinting & category inference
│   │   └── vulnerability_db.dart                 # Curated OWASP IoT vulnerability & bilingual fix catalogue
│   └── ui/
│       ├── screens/                              # Dashboard, ScanSummary, DeviceDetail, Anomaly, Expert, Camera, Port, Ping, Tips
│       └── widgets/                              # ScoreGauge, VulnerabilityCard, ReportModal
├── test/smoke_test.dart                          # Automated unit & end-to-end widget regression suite
├── docs/fyp2_report/                             # Complete MMU FCI FYP 2 report chapters, Commercialisation Proposal & IEEE paper
├── .github/workflows/build_apk.yml               # CI/CD: flutter analyze, flutter test, Release APK & SHA-256
└── PRIVACY_POLICY.md                             # Bilingual EN/中文 zero-collection privacy policy
```

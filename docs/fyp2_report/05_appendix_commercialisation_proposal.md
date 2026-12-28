# Appendix E: Commercialisation Proposal

*(Prepared in full compliance with `Commercialisation_Proposal_Guidelines_FCI_FYP2_T2630.pdf` — FCI FYP 2, Trimester 2630)*

**Product Name:** Wi-Fi Security Guardian (`com.ivan.wifi_guardian_app`, v1.0.0+3)  
**Project ID:** `FYP01-CS-T2610-885`  
**Proponent:** Ivan Liew Xin Yu (`251UC250J1`), Bachelor of Computer Science (Hons) Cybersecurity  
**Supervisor:** Mr. Khairil Bin Anuar, Faculty of Computing and Informatics, Multimedia University, Malaysia  

---

## 1. Executive Summary

*Wi-Fi Security Guardian* is a standalone, zero-root, 100% offline mobile cybersecurity application that simplifies residential network auditing into a one-tap household health check. As Malaysian and global families connect more smart cameras, smart TVs, mesh routers, and IoT appliances to home Wi-Fi (TM Unifi, TIME, Maxis Fibre), everyday homeowners remain blind to exposed camera streams, weak router configurations, and unauthorised Wi-Fi piggybacking. Existing enterprise tools (Nmap, Wireshark) are too complex for consumers, while leading commercial mobile scanners (Fing) charge recurring monthly fees and upload private home inventories to cloud servers.

Engineered with Flutter and a native Kotlin Android networking layer, *Wi-Fi Security Guardian* operates entirely on-device with zero cloud servers or account logins. It combines a five-stage non-root discovery engine, 33-port vulnerability auditing with anti-dilution 0–100 scoring, a 20.8 KB explainable on-device Random Forest AI classifier (v2.1, 99.29% accuracy, 99.20% Macro-F1, 11/11 anti-shortcut validation), Wi-Fi WPA3/WPA2/WEP encryption and RF channel congestion analysis, an offline Guest Wi-Fi QR card, a 274-entry universal IEEE OUI registry with Private MAC education, a background anti-piggybacking watchdog, and privacy-redacted multi-format reporting in English and Chinese. Operating under a lean zero-server **Freemium + One-Time Pro Unlock (RM 19.90)** and B2B ISP/SME licensing model, Year 1 startup costs total **RM 2,505**, achieving break-even at approximately **149 Pro users** within Months 6–8.

---

## 2. Market Analysis

### 2.1 Target Customer Segments
1. **Primary B2C Segment — Tech-Aware Malaysian & SEA Households:** Urban fibre-broadband families (TM Unifi, TIME, Maxis Fibre) aged 22–55 operating 8 to 30 connected devices (IP cameras, smart TVs, routers, children's phones) who value privacy and reject recurring subscription fatigue.
2. **Secondary B2C Segment — Travellers and Renters:** Airbnb guests, hotel travellers, and student tenants seeking a quick, offline Camera Privacy Sniffer and unfamiliar-device check on shared Wi-Fi.
3. **Tertiary B2B / Academic Segment — Independent IT Technicians, Cybersecurity Educators & Regional ISPs:** Freelance residential network installers needing bilingual privacy-redacted audit reports (`HTML/CSV/JSON`), universities teaching practical IoT security, and boutique broadband/router distributors seeking white-label customer self-check tools.

### 2.2 Competitive Analysis
Table E.1 benchmarks *Wi-Fi Security Guardian* against established global and regional competitors.

*Table E.1: Competitive Positioning Matrix (Malaysian and Global Market)*

| Dimension | Fing (Mobile) | Bitdefender / Avast Home Scanner | Ubiquiti WiFiman | Nmap / Wireshark | Wi-Fi Security Guardian |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Pricing Model** | Freemium + ~RM 15–30/mo paywall | Bundled ~RM 120–250/yr suite | Free (tied to UniFi hardware) | Free (Open Source) | **Free Core + RM 19.90 One-Time Pro** |
| **Privacy & Cloud** | Mandatory account & cloud sync | Cloud telemetry & vendor lock-in | Partially local / UniFi cloud | 100% local | **100% Offline, Zero Account, Zero Cloud** |
| **Non-Root Android Discovery** | Yes (cloud-assisted) | Desktop/Router agent required | Basic ping & RF scan | Root / Desktop admin needed | **Zero-Root 5-Stage + Kernel L2 ARP Oracle** |
| **IoT Audit + Explainable AI** | Basic alerts (paid tier) | Black-box signatures | None (RF speed only) | Manual scripting only | **33 Ports + 20.8 KB RF v2.1 XAI + Checklists** |
| **Home Wi-Fi & Guest Tools** | Limited | None | Strong RF chart | None | **WPA3/Channel Analyser + Offline Guest QR** |
| **Local Market Fit (MY/SEA)** | English-centric | Heavyweight antivirus UI | Network enthusiast UI | Engineer CLI | **EN/中文 Bilingual + Unifi/Tapo/Xiaomi Guides** |

---

## 3. Problem Statement

Identified consumer segments face four practical problems:
1. **Invisible Smart-Home Exposure:** Homeowners install budget IP cameras, smart plugs, and TV boxes without knowing whether Telnet, RTSP streams, or cleartext router admin portals remain exposed on their LAN.
2. **Subscription Fatigue and Cloud Privacy Anxiety:** Consumers are reluctant to pay RM 180–360 per year or grant an external cloud service continuous visibility into when family members arrive home or which devices live on their network.
3. **Intimidating Technical Outputs and False Panic:** Raw port dumps overwhelm non-technical families, while modern iOS/Android privacy-randomised MAC addresses trigger false intruder anxiety when tools fail to explain them clearly.
4. **Slow Wi-Fi and Unsafe Guest Sharing:** Families struggle with neighbour 2.4 GHz channel interference and routinely hand out their main Wi-Fi password to visitors instead of isolating guests and IoT gadgets cleanly.

---

## 4. Unique Value Proposition

*Wi-Fi Security Guardian* stands out through four practical advantages:
- **Zero-Cloud, Zero-Subscription Privacy Guarantee:** Every discovery probe, AI inference, password generation, and report export executes 100% locally inside `com.ivan.wifi_guardian_app` with `android:allowBackup="false"`, eliminating cloud breach risk and ongoing server hosting costs.
- **Enterprise-Grade Non-Root Visibility Made Family-Simple:** Uncovers firewalled Windows laptops and silent mobile devices on unprivileged Android 11–15 phones while presenting a single 0–100 health gauge, `#1 Top Priority Fix` card, interactive fix checklists, and reassuring Private MAC guidance.
- **Lightweight Explainable On-Device AI (20.8 KB):** Delivers 99.29% test accuracy and 99.20% Macro-F1 across 18 features with plain-language Leaf-Risk-Weighted Tree-Path explanations—requiring zero cloud GPU APIs or native ML runtime bloat.
- **All-in-One Everyday Utility Beyond Annual Audits:** Combining Wi-Fi encryption/RF channel congestion optimisation, one-tap offline Guest Wi-Fi QR cards, and background Watchdog alerts turns the app into a practical utility families keep installed year-round.

---

## 5. Objectives

The commercialisation plan is governed by five measurable objectives:
- **Objective 1:** Publish the signed production release (`com.ivan.wifi_guardian_app`, `.aab`) to Google Play Store within **3 months** of FYP 2 completion with zero policy rejections and a **>= 4.3/5.0** initial user rating.
- **Objective 2:** Acquire **2,500 organic installs** within the first **12 months** across Malaysia and Southeast Asia via cybersecurity communities, tech YouTube/TikTok demos, and Google Play App Store Optimization (ASO).
- **Objective 3:** Achieve a **>= 6% free-to-Pro conversion rate** (minimum **150 paying users** at RM 19.90 one-time unlock) to surpass the **RM 2,505** Year 1 cost break-even point by **Month 8**.
- **Objective 4:** Establish at least **1 pilot B2B licensing or academic training partnership** (regional IT service provider, router reseller, or university cybersecurity lab) generating **RM 5,000–15,000** in Year 2.
- **Objective 5:** Maintain **>= 99.5% crash-free session rate** (`< 0.5%` crash/error rate) across Android 10–15 devices via automated GitHub Actions CI, R8 shrinking, and Play Pre-Launch Report testing.

---

## 6. Methods and Scope of Work

### 6.1 Solutions, Technologies, and Innovativeness
The product is built with Flutter 3.22 (Material 3) paired with a 12-method native Kotlin Android bridge (`wifi_guardian/lan`) and only three external runtime Dart packages (`network_info_plus`, `permission_handler`, `qr_flutter`). Its technical uniqueness rests on three innovations:
1. **DTIM-Paced Non-Root Kernel L2 ARP Oracle & 6-Protocol Naming:** Detects firewalled and silent hosts on unprivileged Android 11–15 handsets across `/24` routers and `/22` mesh networks without root access.
2. **Debiased 20.8 KB Pure-JSON Random Forest v2.1 + Rule-Floor XAI:** Defeats shortcut learning (`11/11` anti-shortcut stress tests) and explains anomalies in English and Chinese completely offline.
3. **Integrated Radio + Guest QR + Anti-Piggybacking Protection:** Unifies WPA3/WPA2/WEP encryption grading, 2.4/5/6 GHz channel recommendation, offline ZXing Guest Wi-Fi QR generation, 274 universal IEEE OUIs, and Android `JobScheduler` Watchdog monitoring inside a single privacy-preserving binary.

### 6.2 Post-FYP Commercialisation Scope of Work
1. **Months 1–3 (Store Hardening & Launch):** Complete Google Play closed testing (12-tester requirement), finalise Play Store screenshots/privacy listing, add Google Play Billing for Pro unlock, and publish `v1.1.0`.
2. **Months 4–8 (Regional Growth & Localisation):** Add Bahasa Melayu (`ms`) localisation, expand offline OUI registry to 3,000+ entries via externalised JSON packs, and run Malaysian smart-home demo campaigns.
3. **Months 9–12 (Pro Expansion & B2B Pilot):** Release optional read-only router API connectors (OpenWrt, UniFi, ASUS, TP-Link), AI v3.0 temporal anomaly profiling, and initiate iOS (`NWBrowser`) development.

---

## 7. Business Model

Because the application runs 100% locally with **zero recurring cloud server, database, or LLM API bills**, gross software margin is approximately **85%** after app-store platform fees (15% Google Play reduced fee for developers under USD 1M revenue).

### 7.1 Revenue Streams
- **Free Core Tier (User Acquisition Engine):** 1-tap LAN discovery, 0–100 security score, basic remediation guidance, Private MAC badge, Wi-Fi encryption check, and offline Guest Wi-Fi QR card—always free and ad-free to build viral trust.
- **Pro Family Lifetime Unlock (RM 19.90 one-time or RM 9.90/year optional support pass):** Unlocks Expert Technical HUD (Custom Port Sweep, Ping/Jitter, Engine Tuning), multi-format HTML/JSON/CSV report export with Privacy Redaction, automated 6-hour Background Watchdog alerts, and future optional Router API plugins. Net revenue per RM 19.90 purchase after 15% Play fee = **RM 16.92** (`RM 16.915`).
- **B2B / Institutional Licensing (Year 2+):** White-label technician kits or university cybersecurity lab licences priced at **RM 5,000–15,000/year**.

### 7.2 Cost Structure and Break-Even Analysis
Table E.2 details lean Year 1 startup expenditures and break-even economics.

*Table E.2: Year 1 Cost Structure and Break-Even Breakdown (MYR)*

| Cost Category | Item Description | Year 1 Cost (MYR) |
| :--- | :--- | :---: |
| **Platform Registration** | Google Play Console one-time developer registration (USD 25) | RM 115 |
| **iOS Expansion Reserve** | Apple Developer Program Year 1 fee (USD 99, deferred until M9 iOS launch) | RM 460 |
| **Web Identity & Compliance** | Custom domain for Privacy Policy & landing page (hosted free on GitHub Pages) | RM 80 |
| **Marketing & Community** | Targeted Malaysian tech/smart-home social demos & ASO creative assets | RM 1,200 |
| **Hardware IoT Testbed** | Additional consumer cameras/mesh routers/smart plugs for multi-vendor QA | RM 650 |
| **Cloud Backend / AI APIs** | **None (100% offline on-device architecture)** | **RM 0** |
| **Total Year 1 Expenditure** | | **RM 2,505** |
| **Break-Even Calculation** | `RM 2,505 / RM 16.915 net per Pro unlock` = **149 Pro users** (~2,484 installs at 6% conversion) | **Months 6–8** |

---

## 8. Milestones and Key Metrics

Table E.3 defines the 12-month post-FYP execution schedule, quantitative KPIs, and evaluation methods.

*Table E.3: Twelve-Month Commercialisation Milestones and KPI Targets*

| Timeline | Milestone & Core Activities | Target KPI / Metric | Evaluation Method |
| :---: | :--- | :--- | :--- |
| **M1–M2** | Google Play closed beta, Play Pre-Launch Report, Play Billing integration | 0 fatal crashes across Play Console physical-device and emulator test matrix; 12+ beta testers | Play Console Pre-Launch Report & CI |
| **M3** | Public Google Play launch (`com.ivan.wifi_guardian_app` v1.1.0) | 300+ installs; rating `>= 4.3/5.0`; crash-free `>= 99.5%` | Google Play Console Analytics |
| **M4–M6** | Bahasa Melayu localisation, 3,000+ OUI pack, Malaysian tech content push | 1,200 cumulative installs; 70+ Pro unlocks (~47% cost recovery) | Play Store acquisition & revenue funnel |
| **M7–M8** | Break-even milestone & optional read-only router API beta | 2,500+ installs; **>= 149 Pro unlocks (Break-Even Achieved)** | Financial ledger vs. RM 2,505 cost |
| **M9–M12** | AI v3.0 temporal upgrade, iOS `NWBrowser` prototype, 1 B2B/academic pilot | 4,000+ installs; 1 signed B2B/lab pilot (`RM 5,000+` pipeline) | Pilot contract & retention telemetry |

---

## 9. Project Outcome

The completed FYP 2 deliverable is a working, store-ready Android application (`com.ivan.wifi_guardian_app`, `v1.0.0+3`) featuring 35 Dart files (`18,985` lines), 4 native Android files (`957` lines; `899` lines of Kotlin), a 20.8 KB debiased Random Forest v2.1 classifier (99.29% accuracy, 99.20% Macro-F1, 11/11 anti-shortcut pass), seven passing automated CI test suites (including 360 × 640 dp accessibility verification), and reproducible GitHub Actions APK/AAB release packaging. This high technical readiness level directly enables rapid, low-capital commercial deployment immediately after graduation.

---

## 10. Strength, Weakness, Opportunity, and Threat (SWOT) Analysis

### 10.1 Strengths
- **Differentiated Zero-Cloud Privacy Value Proposition:** Directly answers rising consumer fatigue against cloud-tethered subscription scanners while reducing ongoing cloud operating expenditure (OPEX) to **RM 0**.
- **Distinct Technical Capability:** Combines non-root Android 11–15 L2 ARP oracle visibility, 20.8 KB debiased explainable AI v2.1, Wi-Fi encryption/channel analysis, offline Guest QR, and bilingual EN/中文 remediation in one compact APK/AAB.
- **High Engineering Maturity:** Already hardened with R8/ProGuard, atomic per-network storage, 274 validated OUIs, Play permission rationales, and automated CI testing.

### 10.2 Weaknesses (Including Barriers to Entry, IP, and Inherent Risks)
- **Platform and Brand Entry Barriers:** Entering Google Play as an independent student developer requires overcoming low initial brand recognition and strict Play Store Location/network-tool review scrutiny (mitigated via transparent pre-prompt rationales and non-offensive read-only compliance).
- **Intellectual Property Protection Limits:** Software algorithms and open-source Flutter/scikit-learn stacks are difficult to patent under standard copyright; competitive defensibility depends on execution speed, brand trust, and curated regional knowledge bases rather than software patents.
- **Inherent Technical Risks:** Android OS updates (Android 16+) could tighten Wi-Fi scan throttling or socket permissions, and iOS support is not yet built.

### 10.3 Opportunities
- **Underserved Regional Market (Malaysia & SEA):** Millions of TM Unifi, TIME, and Maxis Fibre households own budget Chinese/Asian IoT gadgets (Tapo, Xiaomi, Tuya, Hikvision/Ezviz) poorly served by Western English-only enterprise apps; adding Bahasa Melayu will support wider local adoption.
- **Reusing Technical Assets:** The reusable non-root Kotlin discovery engine, debiased Colab ML training pipeline, and bilingual vulnerability knowledge base can be packaged into B2B technician toolkits or university cybersecurity courseware with minimal marginal cost.
- **Rising Smart-Home & Privacy Camera Awareness:** Growing public concern over hidden cameras in short-term rentals (Airbnb/hotels) creates steady consumer demand for an offline privacy sniffer.

### 10.4 Threats (Primary, Secondary, Future Competitors & Mitigations)
- **Primary Competitors (Fing, Ubiquiti WiFiman):** Established consumer scanners with large marketing budgets and massive cloud device databases. *Mitigation:* Compete explicitly on **100% offline privacy, zero mandatory account, RM 19.90 one-time pricing (vs. recurring fees), and plain-language bilingual family checklists**.
- **Secondary Competitors (ISP Built-in Router Apps — eero, TP-Link Deco, ASUS Router):** Router apps offer deep vendor-specific device control. *Mitigation:* Position *Wi-Fi Security Guardian* as **vendor-neutral** across mixed ISP ONT + third-party router setups and focus on multi-port IoT security auditing and explainable AI that router apps omit.
- **Potential Future Competitors & OS Disruption:** Google or Apple could embed basic Wi-Fi security warnings natively into Android/iOS settings. *Mitigation:* Maintain depth in cross-vendor IoT port vulnerability remediation, camera privacy sniffing, explainable AI profiling, and privacy-redacted audit reporting that OS-level settings menus do not provide.

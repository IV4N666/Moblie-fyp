# Appendix: Commercialisation Proposal (Application-Based Project)

**Project ID:** FYP01-CS-T2610-885  
**Project Title:** IoT Security Audit Tool for Home Wi-Fi Network (*Wi-Fi Security Guardian*)  
**Prepared by:** Ivan Liew Xin Yu (`251UC250J1`)  
**Faculty:** Faculty of Computing and Informatics, Multimedia University, Malaysia  

---

## 1. Executive Summary

*Wi-Fi Security Guardian* is a standalone, privacy-first Android mobile application that helps everyday homeowners audit their home Wi-Fi networks and connected Internet of Things (IoT) devices without needing a computer, technical training, or cloud subscriptions. Modern households commonly connect 10 to 30 smart devices—such as IP cameras, smart TVs, routers, plugs, and smartphones—yet most consumers have no simple way to tell whether a device is exposing risky ports, running unencrypted management panels, or allowing unknown strangers onto the Wi-Fi.

Unlike enterprise tools such as Nmap and Wireshark, *Wi-Fi Security Guardian* runs completely offline on a standard Android phone with zero root access. It combines multi-protocol local discovery, deterministic 0–100 security scoring, guided bilingual (English and Chinese) remediation checklists, a gateway HTTPS and DNS hijack self-check, a scheduled background anti-piggybacking watchdog, and a compact 25.2 KB on-device 32-tree Random Forest v2.0 anomaly detector (99.08% test accuracy, 98.97% Macro-F1). The product adopts a freemium consumer model (free core checkup with a low-cost Pro upgrade for continuous monitoring and multi-home reporting) and an optional B2B licensing channel for Malaysian Internet Service Providers (ISPs) and smart-home retailers.

---

## 2. Market Analysis

### 2.1 Target Customer Segments
1. **Primary Segment — Everyday Smart-Home Households (B2C):** Urban families, apartment residents, and young working adults in Malaysia and Southeast Asia who own Wi-Fi routers, smart TVs, baby monitors/IP cameras, and smart appliances, but lack cybersecurity expertise.
2. **Secondary Segment — Prosumers and Small Office / Home Office (SOHO) Users:** Remote workers, freelancers, and small café or retail owners who want quick local visibility into connected devices, exposed services, and unauthorised Wi-Fi piggybacking without deploying enterprise appliances.
3. **Tertiary Segment — Smart-Home Retailers & Local ISPs (B2B Partnerships):** Broadband providers (e.g., Unifi, TIME, Maxis Fibre) and consumer electronics chains that can bundle a lightweight home security self-check app as a value-added customer support tool to reduce router-related support calls.

### 2.2 Competitor Analysis
Table A.1 compares *Wi-Fi Security Guardian* with current market alternatives.

**Table A.1: Competitive Landscape Analysis**

| Competitor | Category | Pricing Model | Key Strengths | Key Gaps / Limitations |
| :--- | :--- | :--- | :--- | :--- |
| **Fing** | Mobile LAN scanner | Freemium (Subscription ~RM 15–30/mo) | Large vendor database, polished UI | Requires user account & cloud telemetry; key security alerts locked behind recurring paywall |
| **Bitdefender Home Scanner / Avast Wi-Fi Inspector** | Antivirus add-on | Bundled / Subscription | Brand recognition, basic router checks | Desktop-centric or tied to heavy antivirus suites; limited explainable AI or bilingual guidance |
| **Nmap / Wireshark** | Enterprise CLI / DPI | Free (Open Source) | Deep technical depth | Steep learning curve; not built for mobile or non-technical families; aggressive probes can crash IoT devices |
| **Wi-Fi Security Guardian (Ours)** | Standalone mobile audit app | Free core + affordable one-time/low-cost Pro | 100% offline privacy, zero root, 25.2 KB explainable on-device AI v2.0, bilingual Family & Expert modes, background watchdog | New market entrant requiring brand trust and Play Store visibility |

---

## 3. Problem Statement

Consumer smart-home adoption has outpaced home cybersecurity awareness. Homeowners face four recurring problems:
1. **Invisible Network Devices:** Users rarely know all devices currently connected to their Wi-Fi, making unauthorised piggybacking or forgotten legacy gadgets hard to notice.
2. **Insecure Default Configurations:** Budget IP cameras, routers, and smart plugs often ship with plaintext HTTP panels, open Telnet (`:23`), unencrypted MQTT (`:1883`), or enabled UPnP (`:1900`).
3. **Unusable Technical Tools:** Existing scanners either expose raw port dumps that confuse ordinary families or require uploading sensitive home network inventories to cloud servers.
4. **Lack of Actionable Next Steps:** Even when a scanner flags an open port, non-technical users do not know what the risk means in plain language or how to fix it safely.

---

## 4. Unique Value Proposition

*Wi-Fi Security Guardian* is the only standalone home Wi-Fi security mobile app that combines **zero-cloud privacy**, **plain-language bilingual family guidance**, and **on-device Explainable AI** in a single lightweight package:
- **100% Local & Private:** No account sign-up, no cloud upload of home IPs/SSIDs, and zero recurring cloud API cost.
- **Dual-Mode Design:** One tap switches between **Family Mode** (0–100 score gauge, visual checkup summary, step-by-step fix checklists) and **Expert Mode** (subnet data grid, port/banner grabber, ping jitter, ML feature telemetry).
- **Explainable On-Device AI:** A 25.2 KB pure-JSON 32-tree Random Forest v2.0 flags abnormal device behaviour in milliseconds and explains *why* in plain language via Tree-Path Feature Attribution.
- **Continuous Home Guard:** Anti-piggybacking baseline diffs (`NEW` stranger badges), Gateway HTTPS & DNS hijack checks, and native Android background watchdog notifications.

---

## 5. Objectives

The commercialisation plan aims to achieve the following measurable objectives over 12 months post-graduation:
1. **Public Release & Quality Verification:** Publish *Wi-Fi Security Guardian* on the Google Play Store within **Month 2** with a clean Google Play Pre-Launch Report (0 crashes across test devices) and hosted `PRIVACY_POLICY.md`.
2. **Initial User Adoption:** Acquire **5,000+ active installs** and maintain an average store rating of **>= 4.3 / 5.0** within **Month 6** through university communities, tech forums, and organic Play Store search.
3. **Monetisation Validation:** Achieve a **4%–6% free-to-Pro conversion rate** (200–300 paying users) by **Month 9** via an affordable one-time Pro unlock or low-cost annual pass.
4. **Cross-Platform & B2B Expansion:** Complete iOS (`NWBrowser`) parity and initiate at least **1 pilot partnership** with a local smart-home retailer or ISP support team by **Month 12**.

---

## 6. Methods and Scope of Work

The commercialisation rollout builds directly on the validated Phase 2 Flutter/Dart + native Kotlin Android codebase:
- **Technical Architecture:** Retains the zero-backend, offline-first architecture (`LocalAiForest` pure-JSON inference, native Android `ConnectivityManager`/`NsdManager`/`JobScheduler`, and automated GitHub Actions CI with `flutter analyze`, `flutter test`, and SHA-256 release signing). Because there is no central server to run 24/7, marginal infrastructure cost per additional user is near zero.
- **Scope of Commercial Work:**
  1. Finalise Play Console listing, Data Safety declaration, and GitHub Pages privacy policy.
  2. Integrate Google Play Billing for optional Pro features (scheduled multi-interval watchdog profiles, unlimited historical trend exports, branded PDF/HTML audit reports, and optional read-only router API connectors).
  3. Expand the local MAC OUI and IoT vulnerability signature catalogue quarterly via lightweight app updates.
  4. Port the native discovery bridge to Swift for Apple App Store distribution.

---

## 7. Business Model

### 7.1 Revenue Streams
1. **Freemium Consumer Model (Primary):**
   - **Free Tier:** Unlimited manual Wi-Fi scans, 0–100 health score, Visual Checkup Summary, basic fix checklists, and Gateway/DNS check.
   - **Pro Upgrade (RM 19.90 one-time or RM 9.90/year):** Automated background anti-piggybacking watchdog custom schedules, full Expert Mode diagnostics (banner grabber, jitter logs), multi-format HTML/JSON/CSV report archiving, and future router API integration.
2. **B2B / Institutional Licensing (Secondary):** White-label or co-branded annual licensing (RM 5,000–15,000/year per partner) for smart-home installers, property managers, or regional ISP customer-care bundles.

### 7.2 Estimated First-Year Startup & Operating Costs (Malaysia)

**Table A.2: Estimated Year 1 Cost Structure (MYR)**

| Cost Item | Estimated Cost (RM) | Notes |
| :--- | :---: | :--- |
| Google Play Developer Registration | 115 | One-time USD 25 fee |
| Apple Developer Program (Month 9+) | 460 | Annual USD 99 fee for iOS expansion |
| Domain & Landing Page Hosting | 80 | Static landing page + GitHub Pages privacy policy |
| Digital Marketing & Store Creatives | 1,200 | Targeted social/tech community promotion (RM 100/mo) |
| Test Devices (2–3 budget IoT gadgets + router) | 650 | Physical regression testbed |
| **Total Estimated Year 1 Cost** | **RM 2,505** | Very low fixed overhead due to zero cloud server cost |

### 7.3 Break-Even Projection
At a net revenue of ~RM 16.90 per Pro unlock (after Google Play's 15% small-developer service fee on RM 19.90), the product reaches break-even at approximately **149 Pro users** (roughly **3,000–3,700 free installs** at a 4%–5% conversion rate), which is achievable within **Month 6 to Month 8** of public launch.

---

## 8. Milestones and Key Metrics

**Table A.3: 12-Month Commercialisation Roadmap and KPIs**

| Phase | Timeline | Key Milestones | Success Metrics / KPIs |
| :--- | :---: | :--- | :--- |
| Phase 1: Store Readiness | Months 1–2 | Google Play Console setup, Pre-Launch Report, Play Store launch | 0 crash rate, Pre-Launch Report passed, 500+ installs |
| Phase 2: Community Growth | Months 3–6 | Bilingual marketing, user feedback iterations, quarterly OUI/CVE updates | 5,000+ installs, >= 4.3 star rating, < 1% crash-free drop |
| Phase 3: Monetisation | Months 6–9 | Launch Pro billing tier & enhanced Expert/Watchdog features | >= 150 Pro upgrades (break-even), 4%–6% conversion |
| Phase 4: Expansion | Months 9–12 | iOS port (`NWBrowser`), optional router API connector, B2B pilot pitch | iOS App Store release, 10,000+ total installs, 1 B2B pilot |

Evaluation will rely on Google Play Console Vitals (crash-free sessions, ANR rate), conversion analytics (aggregate Play Billing metrics without tracking personal LAN data), and user review sentiment.

---

## 9. Project Outcome

The completed commercialisation effort will transform an academic cybersecurity FYP into a self-sustaining, publicly accessible consumer mobile utility. For end users, it delivers an easy-to-understand home Wi-Fi safety checkup that respects household privacy. For the developer, it establishes a lean, zero-server software business with low break-even risk and clear expansion potential into iOS and smart-home B2B partnerships.

---

## 10. SWOT Analysis

### Strengths
- **Zero-Cloud Privacy Advantage:** Runs 100% locally on the smartphone (including the 7.3 KB Explainable Random Forest AI), addressing rising consumer distrust of cloud-based network scanners.
- **Bilingual Dual-Mode UX:** Simultaneously serves non-technical families (plain-language checklists, visual summaries) and advanced users (Expert HUD, banner grabber, jitter diagnostics).
- **Near-Zero Marginal Operating Cost:** No cloud servers or paid LLM APIs required to scale from 100 to 100,000 users.
- **Automated Quality Pipeline:** Backed by GitHub Actions static analysis, automated unit/widget tests, and SHA-256 release verification.

### Weaknesses
- **Android-Only Initial Launch:** iOS users cannot install the app until the Swift native discovery bridge is completed.
- **OS Sandboxing Limits:** Modern Android/iOS MAC randomisation and deep Doze sleep modes can hide completely idle devices until they wake.
- **Early Brand Recognition:** As a new independent app, building initial store trust requires clear privacy transparency and early community reviews.

### Opportunities
- **Rapid Smart-Home Growth in Malaysia & ASEAN:** Rising adoption of budget IP cameras, mesh Wi-Fi, and smart appliances creates growing demand for simple home security checks.
- **Privacy-Conscious Shift:** Users frustrated by subscription-heavy, account-gated scanners actively seek lightweight offline alternatives.
- **ISP & Retailer Bundles:** Local broadband providers and smart-home sellers can adopt the tool to help customers self-diagnose Wi-Fi security and DNS issues.

### Threats
- **Established Competitors (Fing, Antivirus Suites):** Large incumbents have larger marketing budgets and built-in router partnerships. *Mitigation:* Differentiate aggressively on 100% offline privacy, zero mandatory accounts, bilingual simplicity, and transparent one-time pricing.
- **Future Android OS Networking Restrictions:** Future Android releases could further restrict background scanning or local socket discovery. *Mitigation:* Rely strictly on sanctioned Android APIs (`ConnectivityManager`, `NsdManager`, `JobScheduler`, `NEARBY_WIFI_DEVICES`) rather than fragile root hacks or `/proc/net/arp`.

---

**Reference:**  
Microsoft Office Business Plan Templates. https://templates.office.com/en-US/Business-Plans

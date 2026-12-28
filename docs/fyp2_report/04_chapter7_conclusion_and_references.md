# Chapter 7: Conclusion and Future Work

## 7.1 Achievement of Project Objectives

This project set out to bridge the gap between complex enterprise network scanners and the everyday security needs of smart-home users. Evolving the four-tier desktop proof-of-concept developed in FYP 1 into the standalone, zero-root, offline-first Android application *Wi-Fi Security Guardian* (`com.ivan.wifi_guardian_app`, `v1.0.0+3`), all four project objectives established in Chapter 1 have been achieved and verified. Table 7.1 maps each objective to its concrete deliverable and verification evidence.

*Table 7.1: Verification of FYP 2 Project Objectives Achievement*

| Objective | Summary of Objective | Achieved Engineering Deliverable | Verification Evidence |
| :---: | :--- | :--- | :--- |
| **Obj. 1** | Investigate residential discovery, Android non-root limits, IoT risks & lightweight AI | Synthesised 29 references (peer-reviewed papers, IETF RFCs, and OWASP standards) and 5 competing tools (Nmap, Wireshark, Shodan, Fing, WiFiman) | Chapter 2 & Table 2.1 |
| **Obj. 2** | Design decoupled 4-tier hybrid mobile architecture with dual-mode UX | 4-tier Flutter + Kotlin (`wifi_guardian/lan` 12-method bridge) design, per-network atomic v2 JSON schema, 3-Tab Family UX + Expert HUD | Chapters 3–4, Figures 3.1–4.2, Table 4.3 |
| **Obj. 3** | Develop standalone zero-root offline mobile audit app with AI & Wi-Fi defence suite | 35 Dart files (`18,985` lines), 4 Kotlin/Android files (`957` lines): 5-stage scanner, 33 audited ports / 29 vuln rules + caps, 20.8 KB RF v2.1 XAI, Gateway/DNS, Wi-Fi WPA3/channels, Guest QR, 274 OUI + Private MAC badge, Watchdog, 4-format privacy-redacted Share Sheet | Chapter 5 & GitHub Release `v1.0.0+3` APK/AAB |
| **Obj. 4** | Test functional accuracy, ML generalisation, security, LAN completeness & accessibility | 14 unit test groups, 8 integration flows, 11/11 ML anti-shortcut tests (`99.29%` Acc, `99.20%` Macro-F1), `360 × 640 dp @ 1.5×` zero-overflow test, live residential LAN trial (`< 15 s`), green GitHub Actions CI | Chapter 6, Tables 6.1–6.10, Figures 6.1–6.3 |

## 7.2 Key Contributions

This work delivers four practical engineering contributions to consumer residential cybersecurity:

1. **Zero-Root Multi-Protocol Android LAN Visibility:** This project demonstrated that an unprivileged Android 11–15 application can reliably uncover firewalled workstations, stealth IoT nodes, and `/22` mesh clients in under 15 seconds without root privileges or `/proc/net/arp` by combining DTIM-paced unprivileged `IPPROTO_ICMP`, a Kernel Layer-2 ARP timing oracle with Proxy-ARP protection, native `NsdManager`, and six local identity protocols.
2. **Privacy-First Debiased On-Device Explainable AI (20.8 KB):** The system embeds a pure-JSON 32-tree Random Forest v2.1 classifier (`99.29%` accuracy, `99.20%` Macro-F1) that runs completely offline in sub-millisecond time without native ML runtime overhead, defeats media-port and low-ratio shortcut learning (`11/11` stress tests), and explains alerts to non-technical families through Leaf-Risk-Weighted Tree-Path attribution.
3. **Human-Centred Bilingual Dual-Mode Security Design:** The interface combines everyday household simplicity (three-tab Family navigation, Warm Mocha palette, interactive fix checklists, Private MAC reassurance, offline Q&A, Wi-Fi channel guidance, and one-tap Guest Wi-Fi QR cards) with technical depth (Expert HUD, custom port sweep, Ping/Jitter, CVSS/CWE tags, and privacy-redacted four-format reports) while passing strict 360 × 640 dp (1.5× scale) accessibility verification.
4. **Store-Ready Offline Security Engineering:** The release pipeline hardens the entire lifecycle with per-network bucketed atomic storage, post-DNS RFC 1918 target locking, CSV/HTML/Markdown injection defence, Play-compliant pre-prompt permission rationales, R8/ProGuard shrinking, and automated APK/AAB + SHA-256 CI delivery.

## 7.3 Limitations

Four technical limitations remain open and are noted transparently. First, devices attached to routers enforcing strict AP Client Isolation, as well as battery-powered sensors remaining in prolonged deep sleep during a scan, cannot answer local discovery probes until they transmit traffic. Second, because Android 11 and later restrict unprivileged access to the kernel ARP table, hardware MAC addresses can only be recovered when advertised over NetBIOS, mDNS TXT records, or Chromecast Eureka; combined with iOS/Android MAC randomisation, certain mobile clients must still rely on homeowner labelling rather than hardware OUI lookup.

Third, although Random Forest v2.1 is systematically debiased across 14,000 structured profiles and verified on 11 edge cases, broader empirical validation across hundreds of diverse real-world residential packet captures would further strengthen long-tail generalisation. Finally, native Kernel L2 ARP probing, `NsdManager`, `WifiManager.scanResults`, and `JobScheduler` Watchdog are currently implemented for Android only, meaning iOS deployment requires equivalent Swift `NWBrowser` and `NEHotspotNetwork` native bridges.

## 7.4 Recommendations for Future Work

Four focused directions can advance *Wi-Fi Security Guardian* beyond FYP 2:

1. **AI v3.0 Temporal Behavioural Profiling and Node-Delta TreeSHAP/Saabas XAI:** Extend the feature vector with cross-scan temporal signals (newly joined host, MAC address change, newly exposed port delta, gateway hijack state), fine-tune on real residential datasets (such as IoT-23 and opt-in user-exported CSV baselines via Code Cell 7 of the Colab notebook), and upgrade path attribution to exact node-delta Saabas/TreeSHAP values.
2. **Externalised Modular Knowledge Packs and Additional Languages:** Extract the 29-port vulnerability registry, expanded 3,000+ IEEE OUI table, and regional ISP DNS whitelists into signed local JSON assets (`assets/knowledge/`) and add Bahasa Melayu (`ms`) localisation for wider Malaysian household adoption.
3. **Optional Read-Only Router Management API Plugins:** Add opt-in local plugins for popular residential routers (OpenWrt, UniFi, ASUS, TP-Link) allowing power users who supply local read-only credentials to inspect per-device 2.4/5/6 GHz band assignment and Mesh node topology with 100% accuracy while keeping the zero-password workflow intact.
4. **Native iOS Port and Local Walk-Test Throughput Diagnostics:** Implement Swift `NWBrowser` and `BGAppRefreshTask` platform adapters for Apple App Store publication, alongside a room-by-room Wi-Fi latency/jitter walk test for everyday troubleshooting.

## 7.5 Concluding Remarks

*Wi-Fi Security Guardian* brings together non-root multi-protocol discovery, anti-dilution security scoring, a 20.8 KB explainable Random Forest model, Wi-Fi channel and Guest QR utilities, and a bilingual Family/Expert interface inside a fully offline Android app. The completed system shows that practical residential IoT security auditing can be made accessible to non-technical families without paid subscriptions or cloud data collection.

---

# References

*(APA 7th Edition — Every reference listed below is cited in Chapters 1–7)*

Alavizadeh, H., Jang-Jaccard, J., Enoch, S. Y., Al-Sahaf, H., Welch, I., Camtepe, S. A., & Kim, D. D. (2022). A survey on cyber situation-awareness systems: Framework, techniques, and insights. *ACM Computing Surveys*, 55(5), 1–37. https://doi.org/10.1145/3530809

Al-Garadi, M. A., Mohamed, A., Al-Ali, A. K., Du, X., Ali, I., & Guizani, M. (2020). A survey of machine and deep learning methods for Internet of Things (IoT) security. *IEEE Communications Surveys & Tutorials*, 22(3), 1646–1685.

Alotaibi, F. M., & Vassilakis, V. G. (2021). SDN-based detection of self-propagating ransomware: The case of BadRabbit. *IEEE Access*, 9, 28039–28055.

Angel, R., Sree, V., & Abinaya, K. (2025). Network traffic analyzer using Wireshark/Scapy. *International Journal of Computer Techniques*, 12(6), 390–395.

Babenko, T., Kolesnikova, K., Abramkina, O., & Vitulyova, Y. (2025). Automated OSINT techniques for digital asset discovery and cyber risk assessment. *Computers*, 14(10), 430.

Breiman, L. (2001). Random forests. *Machine Learning*, 45(1), 5–32.

Chakraborty, A., Islam, M., Shahriyar, F., Islam, S., Zaman, H. U., & Hasan, M. (2023). Smart home system: A comprehensive review. *Journal of Electrical and Computer Engineering*, 2023, 1–30.

Cheshire, S., & Krochmal, M. (2013). *Multicast DNS* (RFC 6762). Internet Engineering Task Force (IETF). https://datatracker.ietf.org/doc/html/rfc6762

Chopra, S., Ahmad, H., Goel, D., & Szabo, C. (2026). ChatNVD: Advancing cybersecurity vulnerability assessment with large language models. *IEEE Access*, 14, 18595–18610.

Cruz, D. B., Almeida, J. R., & Oliveira, J. L. (2023). Open source solutions for vulnerability assessment: A comparative analysis. *IEEE Access*, 11, 100234–100255.

Dhar, S., & Bose, I. (2020). Securing IoT devices using zero trust and blockchain. *Journal of Organizational Computing and Electronic Commerce*, 30(4), 297–319.

Eastlake, D., & Panitz, A. (1999). *Reserved top level DNS names* (RFC 2606). Internet Engineering Task Force (IETF). https://datatracker.ietf.org/doc/html/rfc2606

Ferrag, M. A., Battah, A., Tihanyi, N., Jain, R., Maimuţ, D., Alwahedi, F., Lestable, T., Thandi, N. S., Mechri, A., Debbah, M., & Cordeiro, L. C. (2025). SecureFalcon: Are we there yet in automated software vulnerability detection with LLMs? *IEEE Transactions on Software Engineering*, 51(4), 1248–1265. https://doi.org/10.1109/TSE.2025.3548168

Gallopeni, G., Rodrigues, B., Franco, M., & Stiller, B. (2020). A practical analysis on Mirai botnet traffic. In *2020 IFIP Networking Conference (Networking)* (pp. 667–668). IEEE.

Hayat, M. H., Liaqat, A., Shoaib, L., & Chishti, A. R. (2025). A comprehensive review of IoT vulnerability scanning: Active, passive, and hybrid methodologies. *Journal of Information Security Research*, 6(1), 1–16.

Ho, D. (2021). *Enterprise IoT device visibility* [Bachelor's thesis, Turku University of Applied Sciences].

Jaigirdar, F. T., Tan, B., Rudolph, C., & Bain, C. (2023). Security-aware provenance for transparency in IoT data propagation. *IEEE Access*, 11, 55677–55691.

Khan, H. U., Alomari, M. K., Khan, S., Nazir, S., Gill, A. Q., Al-Maadid, A. A., Abu-Shawish, Z. K., & Hassan, M. K. (2021). Systematic analysis of safety and security risks in smart homes. *Computers, Materials & Continua*, 68(1), 1409–1428.

Kostas, K., Just, M., & Lones, M. A. (2022). IoTDevID: A behavior-based device identification method for the IoT. *IEEE Internet of Things Journal*, 9(23), 23741–23749.

Majumdar, A., Raj, S., & Subbulakshmi, T. (2021). ARP poisoning detection and prevention using Scapy. *Journal of Physics: Conference Series*, 1911, 012022.

OWASP. (2018). *OWASP IoT Top 10*. Open Worldwide Application Security Project. https://owasp.org/www-pdf-archive/OWASP-IoT-Top-10-2018-final.pdf

Pedregosa, F., Varoquaux, G., Gramfort, A., Michel, V., Thirion, B., Grisel, O., Blondel, M., Prettenhofer, P., Weiss, R., Dubourg, V., Vanderplas, J., Passos, A., Cournapeau, D., Brucher, M., Perrot, M., & Duchesnay, É. (2011). Scikit-learn: Machine learning in Python. *Journal of Machine Learning Research*, 12, 2825–2830.

Prümmer, J., van Steen, T., & van den Berg, B. (2025). Assessing the effect of cybersecurity training on end-users: A meta-analysis. *Computers & Security*, 150, 104206.

Shelby, Z., Hartke, K., & Bormann, C. (2014). *The Constrained Application Protocol (CoAP)* (RFC 7252). Internet Engineering Task Force (IETF). https://datatracker.ietf.org/doc/html/rfc7252

Siwakoti, Y. R., Bhurtel, M., Rawat, D. B., Oest, A., & Johnson, R. C. (2023). Advances in IoT security: Vulnerabilities, enabled criminal services, attacks and countermeasures. *IEEE Internet of Things Journal*, 10(13), 11224–11239.

Stolojescu-Crisan, C., Crisan, C., & Butunoi, B.-P. (2021). An IoT-based smart home automation system. *Sensors*, 21(11), 3784.

Sun, H. (2022). Internet of Things network topology discovery algorithm based on wireless sensors. *Wireless Communications and Mobile Computing*, 2022, 6254009.

Zhao, Y., Cheng, G., Duan, Y., Gu, Z., Zhou, Y., & Tang, L. (2021). Secure IoT edge: Threat situation awareness based on network traffic. *Future Generation Computer Systems*, 115, 297–310.

Zhou, I., Makhdoom, I., Shariati, N., Raza, M. A., Keshavarz, R., Lipman, J., Abolhasan, M., & Jamalipour, A. (2021). Internet of Things 2.0: Concepts, applications, and future directions. *IEEE Access*, 9, 70961–71012.

---

# Appendix A: Project Gantt Chart (FYP 1 and FYP 2)

The complete schedule spanning FYP 1 (`CPT6314`, T2610, April–July 2026) and FYP 2 (`CPT6324`, T2630, November 2026 – February 2027, aligned with the 16-week plan established in FYP 1 Figure 5.1) is detailed in Table A.1 and illustrated in Figure A.1.

*Table A.1: Complete FYP 1 and FYP 2 Project Schedule*

| Phase / Activity | FYP Stage | Weeks / Period | Deliverables Completed |
| :--- | :---: | :--- | :--- |
| 1. Proposal Confirmation & Chapter 1 | FYP 1 | Apr 2026 (W1–W3) | Approved scope, objectives, and problem statement (`FYP01-CS-T2610-885`) |
| 2. Literature Review (Chapter 2) | FYP 1 | May 2026 (W4–W6) | 24 academic sources reviewed, comparative tool analysis completed |
| 3. Requirements & System Design (Ch 3–4) | FYP 1 | May–Jun 2026 (W7–W10) | Four-tier model, FR/NFR specs, UML Use Case & Sequence diagrams |
| 4. Python Desktop PoC & Interim Report | FYP 1 | Jun–Jul 2026 (W11–W15) | Tkinter/Scapy PoC, Turnitin (9%), Interim Report & Oral Presentation |
| 5. Project Work Review & Mobile Architecture Update | FYP 2 | Nov 2026 (W1–W2) | Transition to standalone zero-root Flutter + Kotlin architecture |
| 6. Requirement & System Design Update | FYP 2 | Nov 2026 (W2–W4) | Updated FR-01–FR-16, NFR-01–NFR-10, 5-stage pipeline & AI design |
| 7. Core Implementation & Phase A Hardening | FYP 2 | Nov–Dec 2026 (W3–W6) | 6-protocol discovery, L2 ARP oracle, score caps, Colab RF v2.1 (99.29% Acc) |
| 8. Phase B Store Infra & Prototype Review | FYP 2 | Dec 2026 (W5–W7) | `com.ivan.wifi_guardian_app`, atomic v2 storage, R8/ProGuard, APK/AAB CI |
| 9. Phase C & D UX/Radio Expansion & Draft Review | FYP 2 | Dec 2026 – Jan 2027 (W6–W10) | 3-Tab Family UX, bilingual redacted reports, Wi-Fi channels, Guest QR, 274 OUI |
| 10. Automated CI, Live LAN & Accessibility Testing | FYP 2 | Jan 2027 (W9–W11) | 7 CI test suites (`360 dp @ 1.5×`), 11/11 AI stress tests, live LAN trial |
| 11. Finalisation, UAT, Turnitin & Final Report | FYP 2 | Jan–Feb 2027 (W11–W15) | UAT sign-off, Commercialisation Proposal, IEEE Paper, Final Report binding |
| 12. FYP 2 Viva & Final Presentation | FYP 2 | Feb 2027 (W16) | Final demonstration (`v1.0.0+3` APK) and oral defence |

```mermaid
flowchart LR
    M1["FYP 1 (Apr–Jul 2026)<br/>Ch 1–4, Python PoC,<br/>Turnitin 9%, Interim"] --> M2["FYP 2 W1–W4 (Nov)<br/>Review, Req & Design<br/>Update to Mobile"]
    M2 --> M3["FYP 2 W3–W8 (Nov–Dec)<br/>Phase A–C Dev, AI v2.1,<br/>Store CI & Draft Review"]
    M3 --> M4["FYP 2 W8–W12 (Dec–Jan)<br/>Phase D Radio/QR/OUI,<br/>CI & Live LAN Testing"]
    M4 --> M5["FYP 2 W13–W16 (Jan–Feb)<br/>UAT, Final Report,<br/>IEEE Paper & Viva"]
```

*Figure A.1: Complete FYP 1 and FYP 2 Project Gantt Chart*

---

# Appendix B: FYP 1 and FYP 2 Meeting Logs

**Project ID:** `FYP01-CS-T2610-885` | **Student:** Ivan Liew Xin Yu (`251UC250J1`) | **Supervisor:** Mr. Khairil Bin Anuar | **Project Type:** Application-based

## B.1 FYP 1 Signed Meeting Logs (Carried Over from Interim Report — Trimester 2610)

Table B.1 summarises the six signed FYP 1 supervision meetings from the approved Interim Report.

*Table B.1: FYP 1 Signed Meeting Logs (Trimester 2610)*

| Log # | Date | Mode | Work Done | Work To Be Done | Problems & Solutions / Supervisor Remarks | Status |
| :---: | :---: | :---: | :--- | :--- | :--- | :---: |
| **1** | 23/04/2026 | — | Initial research on IoT vulnerabilities & auditing; confirmed proposal, scope, objectives & base requirements. | Deepen literature review on router vulnerabilities & IoT exploits; finalise Chapter 1. | None recorded (initial direction approved). | Satisfactory |
| **2** | 06/05/2026 | — | Finalised Chapter 1; drafted Chapter 2 outline; reviewed 5–7 articles on Wi-Fi/IoT scanning. | Complete Chapter 2; format citations/references; draft pseudocode & DFD. | Focused specifically on residential IoT devices (cameras, routers, TVs, hubs, plugs) and CIA network exposure. | Satisfactory |
| **3** | 06/05/2026 | — | Completed Chapter 2 comparing Nmap, Wireshark, Shodan, and Scapy; refined residential scope. | Expand academic sources; polish Ch 1–2 flow; prepare system architecture & DFD. | Filtered overly enterprise sources; compared tools by home-user usability & practical features. | Satisfactory |
| **4** | 05/06/2026 | In-Person | Drafted Chapter 3 (FR/NFRs, hardware/software environment specifications). | Begin Chapter 4 (architecture diagram, discovery flowchart, UML use cases). | Unsure which Python GUI framework to adopt; agreed with supervisor on PyQt with Tkinter as fallback (Tkinter was ultimately adopted in the FYP 1 prototype). | Satisfactory |
| **5** | 11/06/2026 | Online | Completed Chapter 4 design, vulnerability flowchart, and dashboard UI mockups. | Draft Chapter 5 implementation plan & FYP 2 Gantt chart; compile draft & run Turnitin. | Adapted simplified CVSS severity weights tailored to home 2.4/5 GHz network risks. | Satisfactory |
| **6** | 18/06/2026 | Online | Compiled full Interim Report (Abstract, Ch 1–6, APA References) & Gantt chart; ran Turnitin check. | Apply final formatting/grammar fixes; submit Interim Report & prepare Week 15 presentation. | Initial Turnitin slightly > 20%; paraphrased and properly cited to achieve **9%**. | Satisfactory |

*(Note: Retain scanned copies of the 6 signed FYP 1 meeting log sheets from the Interim Report in the bound Word/PDF submission.)*

## B.2 FYP 2 Meeting Logs (Trimester 2630 — Confirm Exact Dates & Obtain Supervisor Signatures)

*(Note: Replace placeholder dates below with actual meeting dates and obtain supervisor sign-off on each completed meeting—including Log 12 after final UAT and Turnitin review—before final submission.)*

*Table B.2: FYP 2 Meeting Logs (Trimester 2630)*

| Log # | Date | Mode | Work Done | Work To Be Done | Problems & Solutions / Supervisor Remarks | Status |
| :---: | :---: | :---: | :--- | :--- | :--- | :---: |
| **7** | *(DD/MM/2026)* | *(In-Person / Online)* | Reviewed FYP 1 feedback; transitioned architecture from desktop PoC to standalone zero-root Android Flutter + Kotlin app (`Wi-Fi Security Guardian`). | Implement 5-stage non-root discovery (6 protocols, Kotlin `MainActivity.kt`, Kernel L2 ARP oracle) and `/22` mesh CIDR support. | Solved Android 11–15 `/proc/net/arp` restriction via Kernel L2 ARP timing oracle & `NsdManager`. | *(Pending Sign-Off)* |
| **8** | *(DD/MM/2026)* | *(In-Person / Online)* | Completed Phase A engine hardening: Phase-0 UDP harvesting, anti-dilution score caps (`<= 69`/`<= 84`), Demo isolation, and Gateway HTTPS/DNS self-check. | Train and debias on-device Random Forest AI v2.1 in Google Colab (`N = 14,000`) and embed pure-JSON inference. | Resolved v2.0 media-port and low-ratio shortcut learning; achieved `99.29%` accuracy and `11/11` anti-shortcut tests. | *(Pending Sign-Off)* |
| **9** | *(DD/MM/2026)* | *(In-Person / Online)* | Completed Phase B production infrastructure: package `com.ivan.wifi_guardian_app`, R8/ProGuard, atomic per-network v2 JSON storage, Play Location rationale, and GitHub Actions APK/AAB CI. | Redesign Family UI into 3-Tab navigation (`Home`/`Devices`/`Protect`), full EN/中文 localisation, and privacy-redacted reports. | Fixed Ubuntu CI Pillow packaging & adaptive icon foreground transparency. | *(Pending Sign-Off)* |
| **10** | *(DD/MM/2026)* | *(In-Person / Online)* | Completed Phase C (3-Tab Family UX, Expert HUD, bilingual 4-format redacted reports, `360 × 640 dp @ 1.5×` accessibility test). | Implement Phase D: Wi-Fi WPA3/WPA2/WEP & RF channel congestion analyser, offline Guest Wi-Fi QR card, 274 OUI DB + Private MAC badge, and native Android Share Sheet. | Resolved narrow-screen 1.5× font overflows on device tiles and scan ETA card. | *(Pending Sign-Off)* |
| **11** | *(DD/MM/2026)* | *(In-Person / Online)* | Completed Phase D (`v1.0.0+3`), verified all 7 CI test suites green and live residential LAN scan (`< 15 s`); drafted Chapters 5–7, Commercialisation Proposal, and IEEE Paper. | Conduct live UAT sign-off, insert final app screenshots and Colab v2.1 figures, and run FYP 2 Turnitin similarity check. | Fixed RF channel chart height (`152 dp`) for 1.5× font scale before CI release. | *(Pending Sign-Off)* |
| **12** | *(DD/MM/2027)* | *(In-Person / Online)* | Completed UAT evaluation, Turnitin check, final proofreading, and final release APK/AAB verification. | Submit Final Year Project II Report, Commercialisation Proposal, IEEE Paper, and deliver Viva demonstration. | Ready for final submission and oral examination. | *(Pending Sign-Off)* |

---

# Appendix C: Turnitin Similarity Index Report

- **FYP 1 Interim Report Turnitin Record:** `9%` Similarity Index (`3%` Internet Sources | `2%` Publications | `7%` Student Papers).
- **FYP 2 Final Report Turnitin Receipt:**

> *(Insert full-page screenshot or exported PDF page of the official MMU Turnitin Similarity Index Summary for the FYP 2 Final Report here before submission.)*

---

# Appendix D: Technical Documentation and Selected Source Code

## D.1 Production Source Repository Summary
- **Repository:** `https://github.com/IV4N666/Moblie-fyp` (branch `main`)
- **Production Android Package:** `com.ivan.wifi_guardian_app` (`version: 1.0.0+3`)
- **Codebase Composition:** 35 Dart files (`18,985` lines in `lib/`), 4 Android native files (`957` lines in `android/`), 1 automated test suite (`test/smoke_test.dart`, `1,441` lines, 7 test blocks), 1 reproducible Google Colab ML notebook (`ml/train_local_ai_colab.ipynb`, `404` lines), 1 pure-JSON AI model (`assets/models/iot_ai_forest.json`, `20.8 KB`), and 1 GitHub Actions CI/CD workflow (`.github/workflows/build_apk.yml`, `248` lines).

## D.2 Selected Production Source Code Excerpts

### Excerpt D.1: Non-Root Kernel Layer-2 ARP Timing Oracle (`MainActivity.kt`)
```kotlin
private fun probeL2ArpOracle(ip: String, timeoutMs: Int): Int {
    val sock = Socket()
    return try {
        sock.connect(InetSocketAddress(ip, 445), timeoutMs)
        1
    } catch (_: SocketTimeoutException) {
        2
    } catch (_: NoRouteToHostException) {
        0
    } catch (e: ConnectException) {
        val msg = (e.message ?: "").lowercase()
        if (msg.contains("refused") || msg.contains("reset")) 1 else 0
    } catch (_: Exception) {
        0
    } finally {
        try { sock.close() } catch (_: Exception) {}
    }
}
```

### Excerpt D.2: Anti-Dilution Household Network Scoring (`lib/services/security_scoring_service.dart`)
```dart
int networkScore = (sumDeviceScores / devices.length).round();

if (criticalDevicesCount > 0) {
  networkScore -= (criticalDevicesCount * 5).clamp(0, 15);
}

if (unknownUntrustedCount > 3) {
  networkScore -= 8;
}

if (criticalDevicesCount > 0 && networkScore > 69) {
  networkScore = 69;
} else if (highDevicesCount > 0 && networkScore > 84) {
  networkScore = 84;
}

final finalScore = networkScore.clamp(0, 100);
```

### Excerpt D.3: Pure-Dart On-Device Random Forest v2.1 Inference & Leaf-Risk-Weighted Tree-Path XAI (`lib/services/local_ai_service.dart`)
```dart
if (leafRisk >= 0.25) {
  final seenInTree = <int>{};
  for (final (featIdx, wentRight) in pathSplits) {
    if (featIdx == 0 || featIdx == 13 || featIdx == 16) continue;
    final isProtective = featIdx == 7 || featIdx == 17;
    final triggersRisk = isProtective ? !wentRight : wentRight;
    if (triggersRisk && seenInTree.add(featIdx)) {
      driverWeights[featIdx] =
          (driverWeights[featIdx] ?? 0.0) + leafRisk;
    }
  }
}
```

### Excerpt D.4: Standards-Compliant Offline ZXing Guest Wi-Fi QR Builder (`lib/services/wifi_radio_service.dart`)
```dart
static String build({
  required String ssid,
  required String password,
  String security = 'WPA',
  bool hidden = false,
}) {
  final safeSsid = escapeField(ssid.trim());
  final sec = password.isEmpty ? 'nopass' : security;
  final safePass = sec == 'nopass' ? '' : escapeField(password);
  final hiddenPart = hidden ? 'H:true;' : '';
  return 'WIFI:T:$sec;S:$safeSsid;P:$safePass;$hiddenPart;';
}
```

## D.3 Reproducible CI/CD Release Verification Commands
```bash
flutter pub get
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
flutter build apk --release
flutter build appbundle --release
sha256sum build/app/outputs/flutter-apk/app-release.apk
```

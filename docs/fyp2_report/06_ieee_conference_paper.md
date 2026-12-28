<!-- ========================================================================
     IEEE CONFERENCE PAPER — COMPLIANT WITH IEEE_conference-template_word.docx
     Word Transfer Checklist:
       • Paper Size: A4 (do NOT alter template margins, 2-column width, or fonts)
       • Font: Times New Roman throughout; NO page numbers anywhere
       • Title & Abstract: ZERO symbols, special characters, math, or citations
       • Headings: I. SMALL CAPS, A. Italic, 1) Indented Italic
       • Captions: TABLE I. ABOVE table; Fig. 1. BELOW figure (cite as Fig. 1)
       • Component Heads: ACKNOWLEDGMENT (American spelling), REFERENCES
       • Remove all template placeholder text & unused author columns before export
     ======================================================================== -->

# Nonroot Multi-Protocol Residential IoT Auditing with Debiased On-Device Explainable Random Forests

| Author 1 | Author 2 |
| :---: | :---: |
| **Ivan Liew Xin Yu** | **Khairil Bin Anuar** |
| *Faculty of Computing and Informatics* | *Faculty of Computing and Informatics* |
| *Multimedia University* | *Multimedia University* |
| Cyberjaya, Malaysia | Cyberjaya, Malaysia |
| *(insert student MMU email or ORCID)* | *(insert supervisor MMU email or ORCID)* |

---

*Abstract*—Residential Wi-Fi networks host heterogeneous consumer Internet of Things devices that frequently expose unencrypted administrative portals, open surveillance streams, and weak default settings. Enterprise auditing utilities demand command-line proficiency and elevated privileges, whereas commercial mobile scanners rely on cloud telemetry and recurring subscriptions. Modern Android versions from Android 11 through Android 15 prevent unprivileged applications from reading kernel Address Resolution Protocol tables, leaving firewalled laptops and silent mobile devices invisible to conventional sweeps. This paper presents Wi-Fi Security Guardian, a standalone, nonroot, offline mobile security auditing application built with Flutter and native Kotlin. The application runs a five-stage nonroot discovery pipeline combining six local identity protocols, Delivery Traffic Indication Message paced unprivileged Internet Control Message Protocol probing, and a Kernel Layer-2 Address Resolution Protocol timing oracle across residential routers and mesh subnets. Discovered endpoints are audited across 33 service ports and 29 bilingual vulnerability rules using an anti-dilution deterministic health score from zero to 100. To detect subtle cross-port behavioral anomalies offline, we embed a debiased 32-tree pure-JSON Random Forest classifier trained on 14,000 profiles across 18 features, achieving 99.29 percent test accuracy and 99.20 percent Macro-F1 inside a 20.8 KB footprint with Leaf-Risk-Weighted Tree-Path explanations. Wireless encryption grading, channel congestion analysis, offline Guest Wi-Fi QR cards, and privacy-redacted sharing complete the platform. Automated tests and residential trials confirm 11 of 11 adversarial stress checks passing, zero overflow on compact displays at 1.5 times scaling, and complete home discovery in under 15 seconds.

*Keywords*—Internet of Things security, residential Wi-Fi auditing, nonroot Android discovery, explainable machine learning, Random Forest, consumer cybersecurity

---

## I. INTRODUCTION

Consumer households routinely deploy 20 to 30 heterogeneous Internet of Things (IoT) devices across a single residential Wi-Fi router, including IP surveillance cameras, smart televisions, mesh nodes, wireless printers, and smartphones [1]. Driven by aggressive cost targets and plug-and-play convenience, many consumer appliances ship with weak default credentials, unencrypted local protocols, and unmaintained firmware [2], [3]. Once exposed inside a residential local area network (LAN), insecure endpoints enable both external botnet recruitment (exemplified by Mirai's exploitation of Telnet port 23) [4] and internal lateral movement compromising household privacy [5].

Despite this threat surface, nonexpert homeowners lack practical auditing tools. Enterprise utilities such as Nmap and Wireshark require command-line fluency, root privileges, and manual interpretation while risking service disruption on fragile embedded stacks [6], [7]. External Internet scanners such as Shodan cannot inspect private RFC 1918 subnets concealed behind residential Network Address Translation (NAT) [8]. Commercial mobile scanners simplify the interface but lock core auditing alerts behind paid subscriptions and upload private household inventories to remote servers. Meanwhile, Android 11 through Android 15 SELinux restrictions prohibit unprivileged applications from reading `/proc/net/arp` or opening raw packet sockets, causing naive mobile scanners to overlook firewalled workstations and silent smartphones.

To overcome these barriers simultaneously, this paper presents the design, implementation, and evaluation of *Wi-Fi Security Guardian*, a standalone, nonroot, offline-first Android security auditing application. Our main contributions are fourfold:

1. A five-stage nonroot Android discovery engine uniting six local identity protocols, Delivery Traffic Indication Message (DTIM) paced unprivileged Internet Control Message Protocol (ICMP) probing, native Android Network Service Discovery (`NsdManager`), and a Kernel Layer-2 Address Resolution Protocol (ARP) timing oracle with Proxy-ARP false-positive protection across `/24` and `/22` mesh networks.
2. An anti-dilution deterministic 0–100 household scoring framework covering 33 audited service ports and 29 bilingual vulnerability definitions aligned with the Open Worldwide Application Security Project (OWASP) IoT Top 10 [9], paired with gateway HTTPS/DNS-hijack self-checks, Wi-Fi encryption/channel analysis, and offline Guest Wi-Fi Quick Response (QR) isolation cards.
3. A debiased, 20.8 KB pure-JSON 32-tree on-device Random Forest classifier (v2.1) achieving 99.29% test accuracy and 99.20% Macro-F1 across 18 features, defeating media-port and low-ratio shortcut learning (11/11 stress tests) while producing bilingual Leaf-Risk-Weighted Tree-Path explanations completely offline.
4. Comprehensive engineering verification spanning automated unit, integration, security-guard, small-screen accessibility (360 × 640 dp at 1.5× scale), and live residential LAN evaluations.

## II. RELATED WORK

Residential network visibility has been studied across active probing, passive inspection, and behavioral profiling paradigms [10]. Active Layer-2 ARP scanning bypasses host ICMP firewalls reliably on privileged desktops [6], [11], whereas passive capture tools such as Wireshark require monitor-mode radios or switch port mirroring unavailable to typical families [7]. Hybrid mobile methods therefore pair multicast discovery standards, including Multicast DNS (mDNS, RFC 6762) [12], Simple Service Discovery Protocol (SSDP/UPnP), NetBIOS, and Constrained Application Protocol (CoAP, RFC 7252) [13], with careful nonintrusive active probes to avoid crashing low-memory IoT nodes [10], [14].

For behavioral classification, Kostas *et al.* demonstrated in IoTDevID that compact decision-tree ensembles classify IoT device behavior efficiently [15]. Random Forests [16], trained via scikit-learn [17], provide strong accuracy on tabular security features while avoiding the cloud dependency and gigabyte memory footprints of Large Language Model (LLM) vulnerability frameworks [18]. However, consumer security meta-analyses show that technical alerts fail to trigger protective action unless paired with plain-language explanations and low-friction remediation guidance [19]. *Wi-Fi Security Guardian* addresses this gap by combining nonroot mobile visibility, debiased explainable tree ensembles, and bilingual step-by-step family remediation in a strictly offline package.

## III. SYSTEM ARCHITECTURE AND METHODOLOGY

### A. Four-Tier Hybrid Mobile Architecture

The application separates responsibilities across four decoupled tiers: (1) a Flutter Material 3 presentation layer offering a three-tab Family mode (`Home`, `Devices`, `Protect`) and an Expert Technical Heads-Up Display (HUD) in English and Chinese; (2) a processing layer comprising 16 pure-Dart services communicating over a 12-method Flutter `MethodChannel` (`wifi_guardian/lan`) with native Android Kotlin (`MainActivity.kt` and `WifiWatchdogJobService.kt`); (3) an offline local storage and knowledge tier storing per-network bucketed JSON state atomically inside Android's private `Context.getFilesDir()` alongside a 274-entry universal IEEE Organizationally Unique Identifier (OUI) registry and the 20.8 KB AI model; and (4) an output tier generating bilingual, privacy-redacted Markdown, HTML, JSON, and Comma-Separated Values (CSV) reports shared via native Android `Intent.ACTION_SEND`.

### B. Five-Stage Nonroot Discovery and Six-Protocol Identity

To recover firewalled laptops, silent mobile handsets, and `/22` mesh clients (up to 1,022 hosts) without root access, the scanner executes five weighted stages while acquiring an Android `WifiManager.MulticastLock` and binding sockets to direct non-VPN `TRANSPORT_WIFI`:

1. *Stage 1 (Multicast, IoT Broadcasts, and Phase-0 UDP):* Executes two-wave mDNS (25 core services, 360 ms wave spacing crossing DTIM sleep cycles), native `NsdManager` (8 service types safely below the AOSP 10-listener limit), SSDP/UPnP XML, and two-wave local IoT broadcasts (Xiaomi miIO `54321`, TP-Link Kasa `9999`, Tapo `20002`, WiZ `38899`, WS-Discovery `3702`, NetBIOS `137`, CoAP `5683`, and passive Tuya `6666/6667`). Confirmed UDP responders on ports 1900, 5353, and 5683 are harvested directly for Stage 5.
2. *Stage 2 (Native Paced ICMP and UDP Sweep):* A 72-thread Kotlin executor issues unprivileged `IPPROTO_ICMP` datagrams with UDP `:33434` unreachable fallback at 4 ms pacing (~25 packets per 100 ms) to avoid router Content After Beacon (CAB) drops.
3. *Stage 3 (Batched TCP Wake and Reset Confirmation):* Probes 5 to 10 hosts concurrently, treating active TCP Reset (`RST`) packets (`ECONNREFUSED`) as positive liveness confirmation for zero-open-port devices.
4. *Stage 4 (Kernel Layer-2 ARP Timing Oracle):* Remaining quiet IPs are probed in 64-IP waves on TCP `:445` with 13 ms pacing (~7.5 ARP requests per 100 ms) and a 3,650 ms timeout. If a host is absent, the Linux kernel aborts early with `NoRouteToHostException` (`EHOSTUNREACH`) at approximately 3,050 ms after failed ARP retries; if the host resolves Layer-2 ARP and silently drops the TCP SYN at its firewall, the socket reaches `SocketTimeoutException` at 3,650 ms, identifying the stealth host without root. A Proxy-ARP guard discards stealth batches exceeding wave or global thresholds (`> 35` hits).
5. *Stage 5 (Port Audit, Identity Fusion, and OUI/Privacy MAC Check):* Audits 30 TCP ports plus the three Phase-0 UDP services, fuses six identity protocols (direct router DNS-PTR, mDNS/NSD, SSDP/UPnP, NetBIOS, Chromecast Eureka JSON, and HTTP/TLS metadata) while rejecting raw UUIDs and 16-hex tokens, checks the IEEE Locally Administered bit (`firstByte & 0x02 != 0`) to surface a reassuring Private MAC educational badge, and resolves universal hardware MACs against 274 validated OUI prefixes.

### C. Anti-Dilution Scoring, Gateway, and Wireless Radio Checks

Each host starts at 100 points and deducts severity-weighted penalties across 27 risky rules (`-35` Telnet/Mirai, `-30` Redis/MongoDB/Dahua DVR, `-25` FTP, `-20` HTTP/TFTP/UPnP/SNMP/VNC/databases/Hikvision, `-15` SMB/MQTT/RDP/CoAP/HTTP-Alt/RTMP/MJPEG/RTSP-Alt, `-10` RTSP/JetDirect, `-5` mDNS/Tuya), while SSH (22) and HTTPS (443) carry zero penalty. To prevent large households from masking a single critical camera through mean averaging, network scores apply critical-host and unknown-host deductions plus hard anti-dilution ceilings: any Critical host caps the network at `<= 69` (`FAIR`), and any High host caps it at `<= 84` (`GOOD`). Complementary modules verify same-host gateway HTTPS redirects, test RFC 2606 `.invalid` NXDOMAIN DNS hijacking [20], grade Wi-Fi WPA3/WPA2/WEP encryption (API 31+ `WifiInfo.currentSecurityType` with Android 10–11 capability fallback), evaluate 2.4 GHz `±2` adjacent-channel interference to recommend the cleanest channel, and generate offline ZXing Guest Wi-Fi QR cards.

### D. Debiased On-Device Random Forest v2.1 and Explainability

A 32-tree Random Forest (`max_depth = 8`, `min_samples_leaf = 3`, `class_weight = balanced`) was trained in scikit-learn across 18 features capturing device role, open and insecure port ratios, specific protocol flags (Telnet, legacy cleartext, HTTP, HTTPS/SSH, camera streams, IoT, UPnP, workstation, database, printer/media), banner disclosure, peak CVSS score, capped latency, and whitelist trust. During development, stress testing of version 2.0 (`N = 12,000`) revealed two shortcut-learning errors: benign media ports masked critical Redis exposure on a laptop, and five safe ports diluted Telnet exposure below an `insecure_ratio <= 0.167` split on a NAS. Version 2.1 expanded the corpus to `N = 14,000` (4,200 normal, 2,800 low, 3,500 suspicious, 3,500 critical; 80/20 stratified split), injected mixed-benign-plus-critical profiles, equalized latency (`lognormal(2.4, 0.7)`) across all four classes, and exported a 20.8 KB pure-JSON forest.

At inference time, continuous ML risk is computed as $S_{\text{ML}} = \mathrm{clamp}_{[0,1]}(0.25\,p_1 + 0.60\,p_2 + p_3)$ and blended with seven deterministic role baselines $S_{\text{rule}}$ using a Rule-Floor plus ML-Elevation equation:

$$S_{\text{final}} = \mathrm{clamp}_{[0,1]}\!\left(\max\!\left(S_{\text{rule}},\; 0.65\,S_{\text{rule}} + 0.35\,S_{\text{ML}},\; \mathbb{I}(C_{\text{ML}} \ge 0.55)\cdot 0.85\,S_{\text{ML}}\right)\right) \tag{1}$$

where $C_{\text{ML}} = \max_k p_k$ is model confidence and $\mathbb{I}(\cdot)$ is the indicator function. For trees whose leaf risk reaches at least 0.25, Leaf-Risk-Weighted Tree-Path Attribution credits each actionable risk-triggering split feature once per tree (inverting protective HTTPS/SSH and trust flags while excluding nonactionable role, media, and latency features) and normalizes the top three drivers to sum to 1.00.

## IV. IMPLEMENTATION AND SECURITY HARDENING

The production Android package (`com.ivan.wifi_guardian_app`, version `1.0.0+3`) compiles 35 Dart files (18,985 lines) and four Android native files (957 lines) using Flutter 3.22 and only three runtime Dart packages (`network_info_plus`, `permission_handler`, `qr_flutter`). The manifest requests eight minimal permissions (`INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE`, optional `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, and optional `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` gated behind a pre-prompt rationale explaining zero GPS usage) and enforces `android:allowBackup="false"`.

Persistence uses schema-version-2 JSON buckets keyed by `<ssid>|<cidr>` inside `Context.getFilesDir()` via serialized atomic `.tmp`-to-rename writes with automatic corrupt-file recovery and memory-isolated Demo checklists. An optional native Android `JobScheduler` watchdog (`WifiWatchdogJobService.kt`) runs unmetered checks every 6 hours strictly when attached to the saved home CIDR subnet, synchronizing only homeowner-approved `knownSafeIps`. Defensive hardening further enforces post-DNS RFC 1918 local-only targeting (blocking public, decimal/hex integer, octal, IPv6, and URL userinfo bypasses), CSV spreadsheet formula neutralization, HTML/Markdown XSS escaping, R8/ProGuard shrinking, and automated GitHub Actions APK/AAB plus SHA-256 releases.

## V. EXPERIMENTAL EVALUATION

### A. Machine Learning Evaluation and Anti-Shortcut Stress Testing

Table I compares the four candidate classifiers evaluated during v2.0 architectural selection (`N = 12,000`, 5-fold stratified CV Macro-F1 and held-out 20% test split) against the final deployed debiased Random Forest v2.1 (`N = 14,000`, 2,800 held-out test samples). Random Forest v2.1 improves test accuracy to 99.29% and Macro-F1 to 99.20% while shrinking serialized JSON size from 25.2 KB to 20.8 KB (59.9× smaller than HistGradientBoosting). In addition, v2.1 passes all 11 real-world and adversarial stress scenarios (including clean iPhone, benign Cast/AirPlay TV, secured zero-port cloud camera, single-port Mirai `:2323` and Redis `:6379` at zero CVSS, MacBook AirPlay plus Redis [`score >= 0.70`], and NAS five-safe-ports plus Telnet [`score >= 0.75`]) while emitting normalized top-three XAI drivers. Fig. 1 and Fig. 2 show the v2.1 evaluation charts and four-model benchmark.

TABLE I  
MODEL SELECTION BENCHMARK (V2.0) AND DEPLOYED DEBIASED RANDOM FOREST (V2.1)

| Model and Evaluation Stage | Corpus (`N`) | 5-Fold CV F1 (%) | Test Acc. (%) | Macro-F1 (%) | Footprint / Stress Result |
| :--- | :---: | :---: | :---: | :---: | :--- |
| Logistic Regression (v2.0) | 12,000 | 99.10 | 99.29 | 99.20 | 2.1 KB; linear, no tree XAI |
| Decision Tree `d=8` (v2.0) | 12,000 | 97.78 | 97.79 | 97.54 | 3.7 KB; higher variance |
| HistGradientBoosting (v2.0) | 12,000 | 99.64 | 99.75 | 99.72 | 1,246.4 KB (~60× larger) |
| Random Forest `32t, d=8` (v2.0) | 12,000 | 99.00 | 99.08 | 98.97 | 25.2 KB; 2 shortcut gaps |
| **Random Forest v2.1 (Deployed)** | **14,000** | — | **99.29** | **99.20** | **20.8 KB JSON; 11/11 PASS** |

*(Insert 300 DPI Colab v2.1 confusion matrix and feature importance chart exported from Code Cell 4 of `ml/train_local_ai_colab.ipynb` here.)*  
Fig. 1. Confusion matrix and top feature importances of the deployed 32-tree debiased Random Forest v2.1 classifier (20.8 KB pure JSON).

*(Insert 300 DPI Colab 4-model comparison chart exported from Code Cell 6 of `ml/train_local_ai_colab.ipynb` here.)*  
Fig. 2. Accuracy, Macro-F1, and footprint comparison across candidate classifiers leading to the v2.1 Random Forest selection.

### B. Automated Verification, Security Guards, and Accessibility

All seven top-level automated test blocks in `test/smoke_test.dart` (1,441 lines) execute cleanly with zero analyzer warnings on GitHub Actions (`flutter analyze` and `flutter test`). Verification covers 14 unit test cases (anti-dilution caps on 20-host networks, `/22` mesh CIDR math, 6-protocol binary parsers, 274/274 universal unicast OUI invariants [`firstByte & 0x03 == 0`], same-host HTTPS redirect checks, Scan 3 stranger persistence, MAC spoof alerts, atomic per-network bucket isolation, CSV/Markdown sanitization, Wi-Fi channel recommendation, and ZXing QR escaping) plus eight end-to-end widget workflows. Under a strict small-screen accessibility test (`360 × 640` logical dp at `1.5×` font scale), all three Family tabs, `WifiHealthScreen`, `GuestWifiQrScreen`, and live English-to-Chinese switching render with zero `RenderFlex` exceptions.

### C. Live Residential LAN Field Trial

Evaluated on an unprivileged Android smartphone attached to a residential TM Unifi `192.168.0.0/24` Wi-Fi network, the five-stage pipeline completed full discovery and auditing in under 15 seconds with zero device disruptions. It uncovered the Unifi gateway router (following a `/cgi-bin/index2.asp` login redirect), a Skyworth smart television (preferring UPnP `unifi-TV` over a noisy 16-hex Spotify identifier), a Xiaomi miIO appliance on `.98`, a firewalled Windows laptop via the Kernel L2 ARP oracle and `TTL = 128` heuristic, a stealth TP-Link endpoint (`40:3F:8C`), and household Android handsets.

## VI. CONCLUSION AND FUTURE WORK

This paper presented *Wi-Fi Security Guardian*, demonstrating that comprehensive residential IoT vulnerability auditing, firewalled-host discovery, wireless encryption and channel optimization, Guest Wi-Fi QR isolation, and explainable 20.8 KB machine learning anomaly profiling can run reliably on unprivileged Android smartphones with 100% offline privacy. Future work will extend the feature vector with cross-scan temporal signals and node-delta TreeSHAP attribution (AI v3.0), add Bahasa Melayu localization and optional read-only router API plugins, and implement native Swift `NWBrowser` adapters for iOS.

## ACKNOWLEDGMENT

The authors thank the Faculty of Computing and Informatics, Multimedia University, Cyberjaya, Malaysia, for institutional support and infrastructure throughout this project.

## REFERENCES

[1] A. Chakraborty, M. Islam, F. Shahriyar, S. Islam, H. U. Zaman, and M. Hasan, "Smart home system: A comprehensive review," *J. Electr. Comput. Eng.*, vol. 2023, pp. 1–30, 2023.

[2] M. A. Al-Garadi, A. Mohamed, A. K. Al-Ali, X. Du, I. Ali, and M. Guizani, "A survey of machine and deep learning methods for Internet of Things (IoT) security," *IEEE Commun. Surveys Tuts.*, vol. 22, no. 3, pp. 1646–1685, 2020.

[3] H. U. Khan *et al.*, "Systematic analysis of safety and security risks in smart homes," *Comput., Mater. Continua*, vol. 68, no. 1, pp. 1409–1428, 2021.

[4] G. Gallopeni, B. Rodrigues, M. Franco, and B. Stiller, "A practical analysis on Mirai botnet traffic," in *Proc. IFIP Netw. Conf. (Networking)*, 2020, pp. 667–668.

[5] Y. R. Siwakoti, M. Bhurtel, D. B. Rawat, A. Oest, and R. C. Johnson, "Advances in IoT security: Vulnerabilities, enabled criminal services, attacks and countermeasures," *IEEE Internet Things J.*, vol. 10, no. 13, pp. 11224–11239, 2023.

[6] D. B. Cruz, J. R. Almeida, and J. L. Oliveira, "Open source solutions for vulnerability assessment: A comparative analysis," *IEEE Access*, vol. 11, pp. 100234–100255, 2023.

[7] R. Angel, V. Sree, and K. Abinaya, "Network traffic analyzer using Wireshark/Scapy," *Int. J. Comput. Tech.*, vol. 12, no. 6, pp. 390–395, 2025.

[8] T. Babenko, K. Kolesnikova, O. Abramkina, and Y. Vitulyova, "Automated OSINT techniques for digital asset discovery and cyber risk assessment," *Computers*, vol. 14, no. 10, p. 430, 2025.

[9] OWASP, "OWASP IoT Top 10," Open Worldwide Application Security Project, 2018. [Online]. Available: https://owasp.org/www-pdf-archive/OWASP-IoT-Top-10-2018-final.pdf

[10] M. H. Hayat, A. Liaqat, L. Shoaib, and A. R. Chishti, "A comprehensive review of IoT vulnerability scanning: Active, passive, and hybrid methodologies," *J. Inf. Secur. Res.*, vol. 6, no. 1, pp. 1–16, 2025.

[11] A. Majumdar, S. Raj, and T. Subbulakshmi, "ARP poisoning detection and prevention using Scapy," *J. Phys.: Conf. Ser.*, vol. 1911, p. 012022, 2021.

[12] S. Cheshire and M. Krochmal, "Multicast DNS," IETF RFC 6762, Feb. 2013.

[13] Z. Shelby, K. Hartke, and C. Bormann, "The Constrained Application Protocol (CoAP)," IETF RFC 7252, Jun. 2014.

[14] Y. Zhao, G. Cheng, Y. Duan, Z. Gu, Y. Zhou, and L. Tang, "Secure IoT edge: Threat situation awareness based on network traffic," *Future Gener. Comput. Syst.*, vol. 115, pp. 297–310, 2021.

[15] K. Kostas, M. Just, and M. A. Lones, "IoTDevID: A behavior-based device identification method for the IoT," *IEEE Internet Things J.*, vol. 9, no. 23, pp. 23741–23749, 2022.

[16] L. Breiman, "Random forests," *Mach. Learn.*, vol. 45, no. 1, pp. 5–32, 2001.

[17] F. Pedregosa *et al.*, "Scikit-learn: Machine learning in Python," *J. Mach. Learn. Res.*, vol. 12, pp. 2825–2830, 2011.

[18] M. A. Ferrag *et al.*, "SecureFalcon: Are we there yet in automated software vulnerability detection with LLMs?" *IEEE Trans. Softw. Eng.*, vol. 51, no. 4, pp. 1248–1265, Apr. 2025.

[19] J. Prümmer, T. van Steen, and B. van den Berg, "Assessing the effect of cybersecurity training on end-users: A meta-analysis," *Comput. Secur.*, vol. 150, p. 104206, 2025.

[20] D. Eastlake and A. Panitz, "Reserved top level DNS names," IETF RFC 2606, Jun. 1999.

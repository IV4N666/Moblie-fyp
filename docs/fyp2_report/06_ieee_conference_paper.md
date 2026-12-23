# Wi-Fi Security Guardian: A Zero-Root Mobile IoT Security Audit System with On-Device Explainable Random Forest Anomaly Detection

**Ivan Liew Xin Yu**  
Faculty of Computing and Informatics  
Multimedia University  
Cyberjaya, Malaysia  
251UC250J1 (Student ID)

**Khairil Bin Anuar**  
Faculty of Computing and Informatics  
Multimedia University  
Cyberjaya, Malaysia  

---

***Abstract*—Modern residential Wi-Fi networks host diverse Internet of Things (IoT) devices that frequently ship with insecure default settings, unencrypted administrative services, and outdated firmware. Existing network auditing tools such as Nmap and Wireshark are designed for trained security specialists and rely on complex interfaces or aggressive scans that can disrupt fragile consumer hardware. This paper presents *Wi-Fi Security Guardian*, a standalone, zero-root Android mobile application that automates local smart-home security auditing without cloud dependencies. The system combines native Android non-root multi-protocol discovery (`ConnectivityManager`, `NsdManager`, paced in-process ICMP/UDP probes, two-wave IoT broadcasts, and a Kernel Layer 2 ARP oracle) with curated OWASP-aligned port probing and a transparent 0–100 deterministic risk scoring model. To detect abnormal multi-port and single-port device behaviour offline, a compact 32-tree Random Forest classifier (v2.0) trained on 12,000 samples across 18 behavioural features is exported as a 25.2 KB pure-JSON model and executed in pure Dart alongside zero-overhead Tree-Path Feature Attribution. Experimental evaluation across four candidate classifiers shows that the proposed on-device model achieves 99.08% test accuracy and 98.97% Macro F1-score at 0.0081 ms per device—49.5 times smaller than HistGradientBoosting—while providing plain-language bilingual remediation guidance, gateway HTTPS and RFC 2606 DNS hijack checks, and native `JobScheduler` anti-piggybacking alerts.**

***Keywords*—IoT security, home Wi-Fi auditing, non-root Android discovery, on-device machine learning, Random Forest, explainable AI, OWASP IoT Top 10.**

---

## I. INTRODUCTION

The rapid growth of consumer Internet of Things (IoT) hardware—including IP cameras, smart televisions, voice assistants, smart plugs, and home hubs—has turned residential Wi-Fi networks into heterogeneous, multi-vendor environments [1], [2]. Unlike enterprise networks managed by dedicated administrators, smart homes are typically operated by non-technical homeowners who plug devices in and rarely audit their network posture [3]. Empirical studies consistently show that consumer IoT vulnerabilities stem largely from systemic configuration weaknesses such as exposed Telnet (`:23`) and plaintext HTTP (`:80`) administration panels, unencrypted MQTT (`:1883`) or CoAP (`:5683`) messaging, enabled UPnP (`:1900`), and unchanged default credentials [2], [4], [5]. Once compromised, residential IoT endpoints serve both as launchpads for large-scale distributed denial-of-service (DDoS) botnets such as Mirai [4] and as lateral entry points into private household data.

Although mature network security tools exist, they leave a clear gap for everyday homeowners. Command-line scanners like Nmap and deep packet analysers like Wireshark require technical training to operate and interpret, lack plain-language remediation workflows, and can destabilise resource-constrained IoT stacks when run aggressively [6], [7]. External Internet search engines such as Shodan cannot inspect devices hidden behind a home router's Network Address Translation (NAT) boundary [8]. Meanwhile, commercial mobile scanners often require mandatory user accounts and upload private home device inventories to remote cloud servers.

To address these limitations, this paper presents *Wi-Fi Security Guardian*, a standalone, zero-root Android mobile application developed with Flutter, Dart, and native Android Kotlin APIs. The main contributions of this work are:
1. A non-root, multi-protocol Android LAN discovery pipeline that supports `/24` routers and `/22` mesh Wi-Fi subnets and detects silent firewalled hosts via a Kernel Layer 2 ARP oracle.
2. A transparent 0–100 deterministic risk scoring engine paired with a 25.2 KB offline 32-tree Random Forest v2.0 anomaly detector and Tree-Path Explainable AI (XAI) risk drivers that run in pure Dart with zero native machine learning libraries.
3. A privacy-preserving, dual-mode (Family and Expert) mobile platform featuring bilingual guidance, anti-piggybacking baseline tracking, gateway HTTPS and RFC 2606 DNS hijack self-checks, a native `JobScheduler` background watchdog, and an RFC 1918 private-LAN defensive target guard.

---

## II. RELATED WORK

Home network auditing combines host discovery, service probing, manufacturer identification, and behavioural risk analysis. Traditional desktop scanners rely on Layer 2 Address Resolution Protocol (ARP) broadcasts via raw sockets (e.g., Scapy or libpcap), which operate at the kernel frame level and bypass ICMP-blocking host firewalls [6], [9]. However, modern Android versions (API 29–35) restrict direct access to `/proc/net/arp` and raw sockets for non-root applications, motivating hybrid non-root discovery methods that combine multicast service browsing (mDNS/DNS-SD [10], SSDP/UPnP, NetBIOS) with bounded transport probes [11].

For vulnerability assessment, OWASP's IoT Top 10 framework [12] and empirical Mirai analyses [4] highlight that probing a curated catalogue of high-risk ports achieves strong risk coverage while avoiding the denial-of-service overhead of full 65,535-port sweeps [11]. To improve consumer comprehension, deterministic penalty scoring from a 100-point baseline offers immediate transparency [3], while supervised and unsupervised machine learning models—including Random Forests [13] and behaviour-based device profiling [14]—provide stronger sensitivity to unusual multi-port combinations. Yet deploying heavyweight neural or boosting models on mobile devices often introduces large native dependencies or cloud privacy risks. Our work bridges this gap by exporting a compact 32-tree Random Forest into a 25.2 KB pure-JSON ensemble executed directly inside the mobile UI runtime.

---

## III. SYSTEM ARCHITECTURE AND METHODOLOGY

*Wi-Fi Security Guardian* adopts a four-tier local architecture—Presentation Layer, Processing Engine Layer, Local Storage Layer, and Output Layer—running entirely inside the user's Android handset with zero external cloud backend.

### A. Zero-Root Multi-Protocol LAN Discovery
When a homeowner initiates a scan, the Flutter engine invokes a native Kotlin `MethodChannel` (`wifi_guardian/lan`) that acquires a `WifiManager.MulticastLock`, binds process sockets to `TRANSPORT_WIFI`, and reads exact subnet CIDR prefix length, gateway IP, DNS servers, Wi-Fi radio band (`2.4 / 5 / 6 GHz`), and link speed via `ConnectivityManager.getLinkProperties()`. Discovery proceeds in three stages:
1. **Paced In-Process ICMP & UDP-33434 Sweep:** A 72-thread Kotlin pool transmits unprivileged `SOCK_DGRAM IPPROTO_ICMP` echo packets paced at 4 ms intervals (preventing router DTIM drops) alongside connected UDP probes to port `33434` to catch smartphones that drop ICMP but reply with `PortUnreachableException`.
2. **Passive & Two-Wave IoT Broadcast Discovery:** Android `NsdManager` browses 8 high-yield smart-home service types (serialized safely under AOSP's 10-listener cap) while Dart sends non-intrusive LAN multicast/broadcast probes for mDNS (`224.0.0.251:5353`), SSDP/UPnP (`:1900`), NetBIOS (`:137`), Xiaomi miIO (`:54321`), WS-Discovery (`:3702`), TP-Link Kasa XOR (`:9999`), Tapo (`:20002`), Tuya (`:6666/:6667`), WiZ (`:38899`), and CoAP (`:5683`).
3. **Kernel Layer 2 ARP Oracle:** For silent IPs (e.g., Windows laptops with Public Firewall enabled), a bounded TCP connect to port `445` distinguishes offline hosts (`NoRouteToHostException` / `EHOSTUNREACH`) from ARP-responsive silent hosts (`SocketTimeoutException`), protected by a Proxy-ARP guard.

### B. Deterministic Scoring and Gateway Self-Check
Each discovered host is probed non-intrusively against a curated catalogue of high-risk IoT ports (`320 ms` timeout, max 20 parallel sockets). Starting from 100 points, open risky ports deduct CVSS-aligned penalties (e.g., Telnet `:23` `-35`, Redis/MongoDB `-30`, FTP `:21` `-25`, HTTP `:80` `-20`, UPnP `:1900` `-15`) and map each device and overall network into five tiers (`EXCELLENT`, `GOOD`, `FAIR`, `POOR`, `CRITICAL`). In parallel, a read-only Gateway Self-Check verifies whether router admin port `:80` redirects to encrypted HTTPS (`:443`) and performs an RFC 2606 `.invalid` NXDOMAIN lookup [15] to detect DNS hijacking.

### C. On-Device Explainable Random Forest AI
To detect abnormal behavioural profiles offline, each device is mapped to an 18-feature vector covering device category, open port count, insecure port count, insecure ratio, binary flags for Telnet, legacy cleartext services, HTTP, HTTPS/SSH, RTSP camera streams, MQTT/CoAP, UPnP, SMB/RDP, databases, printer/media ports, banner leakage, maximum CVSS score, capped RTT, and trust status.

A 32-tree Random Forest (`max_depth = 8`, `min_samples_leaf = 3`, `max_features = 'sqrt'`, `class_weight = 'balanced'`) is trained offline in Google Colab using `scikit-learn` [16] over 12,000 stratified residential/IoT behavioural samples across four classes (`normal`, `low`, `suspicious`, `critical`) and exported into a 25.2 KB pure-JSON tree array. On the phone, the ML anomaly score is blended with deterministic rule risk using a rule-floor and high-confidence elevation safeguard:

$$S_{\text{final}} = \max\bigl(S_{\text{rule}},\; 0.65\,S_{\text{rule}} + 0.35\,S_{\text{ML}},\; \mathbb{I}(C_{\text{ML}}\ge 0.55)\cdot 0.85\,S_{\text{ML}}\bigr) \tag{1}$$

Equation (1) guarantees that deterministic critical alerts (such as an active Telnet backdoor on a camera) are never diluted downward by statistical predictions. During tree traversal, the inference engine also accumulates risk-weighted split counts along each root-to-leaf path, producing normalized **Tree-Path Feature Attribution** (`topDrivers`) so non-technical users see plain-language reasons for every flagged device.

---

## IV. IMPLEMENTATION AND ETHICAL SAFEGUARDS

The application is implemented in Dart (Flutter 3.22.x) and Kotlin (Android API 21–35) with only two runtime Dart packages (`network_info_plus` and `permission_handler`) and zero extra Android Gradle libraries. All local persistence uses sandboxed JSON files (`guardian_settings.json` and `guardian_history.json`), while periodic background anti-piggybacking checks run via Android's native `JobScheduler` (`WifiWatchdogJobService.kt`) restricted to `NETWORK_TYPE_UNMETERED` Wi-Fi networks.

To prevent misuse and support app-store privacy compliance, three safeguards are enforced in code: (1) a mandatory first-launch *Authorised Home Network Notice*, (2) an RFC 1918 private-LAN target guard [17] (`isAllowedLocalTarget()`) that blocks public IPs and external domains in diagnostic tools, and (3) `NEARBY_WIFI_DEVICES` (`neverForLocation`) permissions with zero cloud telemetry. Every push to GitHub triggers automated CI (`flutter analyze --no-pub --no-fatal-infos`, `flutter test --no-pub`, release APK compilation, and `SHA-256` checksum publication).

---

## V. EXPERIMENTAL EVALUATION

### A. Automated Verification and Live Network Testing
Automated unit and widget tests (`test/smoke_test.dart`) verified all 10 core subsystems—including monotonic scoring, `/22` mesh CIDR math, six-protocol binary/XML parsers (Xiaomi miIO, Kasa XOR, WS-Discovery, UPnP, NetBIOS, mDNS), anti-piggybacking diffs, RFC 1918 target blocking, Gateway HTTPS/DNS classification, RFC 3550 ping jitter [18], and end-to-end Family/Expert UI workflows—with 100% pass rate and zero static analysis warnings. On a live residential Wi-Fi network (`192.168.0.0/24`), the Android APK discovered the gateway router, smartphones, firewalled Windows laptop, Smart TV (`unifi-TV`), Xiaomi miIO device, and a stealth TP-Link endpoint in under 15 seconds without disrupting device operation.

### B. On-Device Machine Learning Evaluation
On the held-out test set (`N = 2,400`), the bundled 32-tree Random Forest v2.0 achieved **99.08% Test Accuracy** and **98.97% Macro F1-Score**, with **1.00 precision and 1.00 recall** on both `normal` (`n = 780`) and `critical` (`n = 540`) classes (Fig. 1), and passed 7/7 real-world edge-case stress scenarios (including single-port zero-CVSS Mirai `:2323` and exposed Redis `:6379`).

*Fig. 1. Confusion matrix and Top 12 behavioural feature importances of the 32-tree on-device Random Forest v2.0 (`fyp_ai_evaluation_charts_v2.png`).*

To evaluate the accuracy-versus-footprint trade-off for mobile deployment, four classifiers were benchmarked under 5-Fold Stratified Cross-Validation and holdout testing (Table I and Fig. 2).

**TABLE I. FOUR-MODEL ABLATION BENCHMARK COMPARISON (`N = 12,000`)**

| Model | 5-Fold CV F1 | Test Acc | Test Macro-F1 | Footprint (KB) | Latency (ms/dev) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Logistic Regression | 0.9910 | 0.9929 | 0.9920 | 2.1 | 0.0024 |
| Decision Tree (`d=8`) | 0.9778 | 0.9779 | 0.9754 | 3.7 | 0.0004 |
| **Random Forest v2.0 (32t, Ours)** | **0.9900** | **0.9908** | **0.9897** | **25.2** | **0.0081** |
| HistGradientBoosting | 0.9964 | 0.9975 | 0.9972 | 1246.4 | 0.0444 |

*Fig. 2. Classification Macro-F1 and serialised storage footprint comparison across four candidate models (`fyp_model_benchmark_v2.png`).*

As shown in Table I, our 32-tree pure-JSON Random Forest v2.0 stays within 0.75% Macro-F1 of `HistGradientBoosting` while reducing model footprint by **49.5×** (`25.2 KB` vs. `1,246.4 KB`) and accelerating inference by **5.5×** (`0.0081 ms` vs. `0.0444 ms` per device), while outperforming a single Decision Tree (`97.54%`) and preserving direct Tree-Path XAI interpretability.

---

## VI. CONCLUSION AND FUTURE WORK

This paper presented *Wi-Fi Security Guardian*, a zero-root, privacy-first Android security audit application designed to make home IoT risk assessment accessible to non-technical families. By uniting native multi-protocol LAN discovery, transparent 0–100 deterministic scoring, a 25.2 KB offline Explainable Random Forest v2.0 model, gateway HTTPS/DNS self-checks, and native background watchdog alerts, the system closes the usability and privacy gaps left by enterprise and cloud-dependent tools. Future work will focus on hybrid fine-tuning with labelled real-world IoT traffic datasets (such as CICIoT2023 and IoT-23), optional read-only router API integration for per-device 2.4/5/6 GHz band mapping, and an iOS port using Apple's `NWBrowser` framework.

---

## ACKNOWLEDGMENT

The authors thank the Faculty of Computing and Informatics, Multimedia University, Malaysia, for supporting this Final Year Project (`FYP01-CS-T2610-885`), as well as the open-source communities behind Flutter, Dart, scikit-learn, and the IEEE OUI registry.

---

## REFERENCES

[1] A. Chakraborty, M. Islam, F. Shahriyar, S. Islam, H. U. Zaman, and M. Hasan, "Smart home system: A comprehensive review," *J. Electr. Comput. Eng.*, vol. 2023, pp. 1–30, 2023.

[2] Y. R. Siwakoti, M. Bhurtel, D. B. Rawat, A. Oest, and R. C. Johnson, "Advances in IoT security: Vulnerabilities, enabled criminal services, attacks and countermeasures," *IEEE Internet Things J.*, 2023.

[3] H. U. Khan et al., "Systematic analysis of safety and security risks in smart homes," *Comput., Mater. Continua*, vol. 68, no. 1, pp. 1409–1428, 2021.

[4] G. Gallopeni, B. Rodrigues, M. Franco, and B. Stiller, "A practical analysis on Mirai botnet traffic," in *Proc. IFIP Netw. Conf. (Networking)*, 2020, pp. 667–668.

[5] Y. Zhao, G. Cheng, Y. Duan, Z. Gu, Y. Zhou, and L. Tang, *Secure IoT Edge: Threat Situation Awareness Based on Network Traffic*. Elsevier, 2021.

[6] D. B. Cruz, J. R. Almeida, and J. L. Oliveira, "Open source solutions for vulnerability assessment: A comparative analysis," *IEEE Access*, vol. 11, pp. 100234–100255, 2023.

[7] R. Angel, V. Sree, and K. Abinaya, "Network traffic analyzer using Wireshark/Scapy," *Int. J. Comput. Tech.*, vol. 12, no. 6, pp. 390–395, 2025.

[8] T. Babenko, K. Kolesnikova, O. Abramkina, and Y. Vitulyova, "Automated OSINT techniques for digital asset discovery and cyber risk assessment," *Computers*, vol. 14, no. 10, p. 430, 2025.

[9] A. Majumdar, S. Raj, and T. Subbulakshmi, "ARP poisoning detection and prevention using Scapy," *J. Phys.: Conf. Ser.*, vol. 1911, p. 012022, 2021.

[10] S. Cheshire and M. Krochmal, *Multicast DNS*, RFC 6762, IETF, Feb. 2013.

[11] M. H. Hayat, A. Liaqat, L. Shoaib, and A. R. Chishti, "A comprehensive review of IoT vulnerability scanning: Active, passive, and hybrid methodologies," *J. Inf. Secur. Res.*, vol. 6, no. 1, pp. 1–16, 2025.

[12] OWASP, *OWASP IoT Top 10*, 2018. [Online]. Available: https://owasp.org/www-pdf-archive/OWASP-IoT-Top-10-2018-final.pdf

[13] L. Breiman, "Random forests," *Mach. Learn.*, vol. 45, no. 1, pp. 5–32, 2001.

[14] K. Kostas, M. Just, and M. A. Lones, "IoTDevID: A behavior-based device identification method for the IoT," *IEEE Internet Things J.*, vol. 9, no. 23, pp. 23741–23749, 2022.

[15] D. Eastlake and A. Panitz, *Reserved Top Level DNS Names*, RFC 2606, IETF, June 1999.

[16] F. Pedregosa et al., "Scikit-learn: Machine learning in Python," *J. Mach. Learn. Res.*, vol. 12, pp. 2825–2830, 2011.

[17] Y. Rekhter, B. Moskowitz, D. Karrenberg, G. J. de Groot, and E. Lear, *Address Allocation for Private Internets*, RFC 1918, IETF, Feb. 1996.

[18] H. Schulzrinne, S. Casner, R. Frederick, and V. Jacobson, *RTP: A Transport Protocol for Real-Time Applications*, RFC 3550, IETF, July 2003.

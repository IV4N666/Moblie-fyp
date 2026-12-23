# Chapter 7: Conclusion and Future Work

## 7.1 Achievement of Project Objectives

This project set out to bridge the gap between enterprise network security scanners and everyday smart-home users who lack the technical background to audit their own Wi-Fi networks. By progressing from the Phase 1 Python desktop proof-of-concept into the Phase 2 standalone Android mobile application (*Wi-Fi Security Guardian*), all four project objectives defined in Chapter 1 were fulfilled:

1. **Objective 1 — Literature Investigation:** A systematic review of ARP/multi-protocol discovery, curated port probing, MAC OUI vendor resolution, OWASP IoT Top 10 threats, and existing tools (Nmap, Wireshark, Shodan) established the three core research gaps (consumer usability barrier, NAT external blind spot, and IoT device fragility) that guided the system design.
2. **Objective 2 — Modular Multi-Tier Architecture:** The four-tier architecture separating presentation, local processing, local storage, and multi-format reporting was preserved and migrated cleanly to Flutter, Dart, and native Android Kotlin APIs via an asynchronous `MethodChannel` bridge, keeping the UI responsive during active subnet sweeps without requiring cloud infrastructure.
3. **Objective 3 — Local Auditing, Scoring, Remediation & On-Device AI:** The completed mobile application performs non-root multi-protocol discovery across `/24` and `/22` mesh Wi-Fi networks, evaluates curated high-risk IoT ports into a transparent 0–100 score and five-tier risk scale, guides homeowners through bilingual fix checklists, and runs a 25.2 KB offline 32-tree Random Forest v2.0 anomaly detector with Tree-Path Explainable AI risk drivers. Additional home-protection features—including Wi-Fi 2.4/5/6 GHz radio telemetry, 5-stage weighted scan progress with live ETA, smart large-network filters, Visual Checkup Summaries, anti-piggybacking and MAC-spoof baseline tracking, Gateway HTTPS and DNS hijack self-checks, and native Android `JobScheduler` background alerts—further strengthen everyday situational awareness.
4. **Objective 4 — Testing and Multi-Environment Evaluation:** Automated unit, cross-audit, widget, and static analysis gates (`flutter analyze` and `flutter test`) passed with zero failures, live home Wi-Fi scans verified multi-vendor discovery across phones, laptops, routers, smart TVs, and IoT gadgets, and Google Colab benchmarking (`N = 12,000`) verified 99.08% test accuracy and 98.97% Macro-F1 across four compared machine learning classifiers.

---

## 7.2 Summary of Contributions

The main practical and technical contributions of this project are summarised below:

- **Zero-Root Consumer Mobile Auditing:** Demonstrates that reliable multi-vendor home LAN discovery—including silent firewalled laptops and smart-home IoT devices—can be achieved on modern Android (API 21–35) without root privileges by combining `ConnectivityManager`, `NsdManager`, in-process ICMP/UDP probes, 2-wave IoT broadcast protocols, and a Kernel Layer 2 ARP Oracle.
- **Privacy-First Offline Explainable AI:** Shows that a compact 32-tree Random Forest v2.0 (`25.2 KB` pure JSON) can deliver near-boosting classification accuracy (`98.97%` Macro-F1, `99.08%` Accuracy) at `0.0081 ms/device` completely offline in pure Dart, while providing human-readable risk explanations and a deterministic rule-floor safeguard that never dilutes critical vulnerability alerts.
- **Dual-Mode Accessibility with Ethical Safeguards:** Combines a warm, bilingual Family Mode (scores, visual summaries, guided fix checklists) with a technical Expert Mode (subnet grid, banner grabber, jitter diagnostics, ML vectors), while enforcing store-ready privacy policies, an authorised home network consent notice, and an RFC 1918 private-LAN-only defensive target guard.

---

## 7.3 Limitations

Although the completed system achieves its design goals, several practical limitations remain:

1. **OS-Level MAC Privacy & Sleeping Devices:** Modern Android and iOS smartphones frequently use randomised MAC addresses and aggressive radio sleep modes (Doze). While the Kernel L2 ARP Oracle and UDP-33434 probes detect most idle phones, deeply sleeping devices with paused Wi-Fi radios may not respond until they wake up or transmit traffic.
2. **Synthetic-to-Real ML Calibration:** The bundled 32-tree Random Forest v2.0 was trained on a 12,000-sample behavioural dataset modelled on OWASP IoT Top 10, Mirai single-port exposures, and benign multi-port consumer hardware patterns. While the Colab notebook already includes a hybrid CSV fine-tuning pipeline, real-world residential networks contain diverse vendor quirks that will benefit from further training on large labelled real-home captures.
3. **Single-Platform Mobile Release:** The native platform channel (`MainActivity.kt` and `WifiWatchdogJobService.kt`) currently targets Android devices only; Apple iOS deployment is not yet included.
4. **Local Scope Only:** By design, the tool inspects only the local RFC 1918 subnet and does not perform external WAN penetration testing or real-time cloud zero-day CVE lookups.

---

## 7.4 Future Work

Building on the foundation established in this project, four directions are recommended for future enhancement:

1. **Hybrid Fine-Tuning with Public IoT Traffic Datasets:** Incorporate extracted behavioural features from public datasets such as CICIoT2023 and IoT-23 together with anonymised real home scans to further harden the on-device Random Forest against novel smart-home malware patterns.
2. **Optional Read-Only Router API Integration:** Add optional support for common router management APIs (such as OpenWrt LuCI, ASUS, UniFi, and UPnP `WLANConfiguration`) for advanced users who wish to view exact per-device 2.4 GHz / 5 GHz / 6 GHz band assignments, Mesh node topology, and real-time bandwidth usage.
3. **iOS Platform Support:** Port the native `NsdManager` and Wi-Fi link inspection bridge to Swift using Apple's `NWBrowser` and `NEHotspotNetwork` APIs with the required `NSLocalNetworkUsageDescription` plist declarations so the Flutter codebase can ship on both Google Play and the Apple App Store.
4. **Google Play Pre-Launch Report & Public Release:** Publish the hosted `PRIVACY_POLICY.md` via GitHub Pages and submit the release build to Google Play Console's automated Pre-Launch Report testing cluster to validate stability across dozens of physical Android models.

---

# References

Alavizadeh, H., Jang-Jaccard, J., Enoch, S. Y., Al-Sahaf, H., Welch, I., Camtepe, S. A., & Kim, D. D. (2022). A survey on cyber situation-awareness systems: Framework, techniques, and insights. *arXiv preprint*.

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

Ferrag, M. A., Battah, A., Tihanyi, N., Jain, R., Maimut, D., Alwahedi, F., ... & Cordeiro, L. C. (2025). SecureFalcon: Are we there yet in automated software vulnerability detection with LLMs? *arXiv preprint arXiv:2307.06616*.

Gallopeni, G., Rodrigues, B., Franco, M., & Stiller, B. (2020). A practical analysis on Mirai botnet traffic. In *2020 IFIP Networking Conference (Networking)* (pp. 667–668). IEEE.

Hayat, M. H., Liaqat, A., Shoaib, L., & Chishti, A. R. (2025). A comprehensive review of IoT vulnerability scanning: Active, passive, and hybrid methodologies. *Journal of Information Security Research*, 6(1), 1–16.

Ho, D. (2021). *Enterprise IoT device visibility* [Bachelor thesis, Turku University of Applied Sciences].

Jaigirdar, F. T., Tan, B., Rudolph, C., & Bain, C. (2023). Security-aware provenance for transparency in IoT data propagation. *IEEE Access*, 11, 55677–55691.

Khan, H. U., Alomari, M. K., Khan, S., Nazir, S., Gill, A. Q., Al-Maadid, A. A., ... & Hassan, M. K. (2021). Systematic analysis of safety and security risks in smart homes. *Computers, Materials & Continua*, 68(1), 1409–1428.

Kostas, K., Just, M., & Lones, M. A. (2022). IoTDevID: A behavior-based device identification method for the IoT. *IEEE Internet of Things Journal*, 9(23), 23741–23749.

Majumdar, A., Raj, S., & Subbulakshmi, T. (2021). ARP poisoning detection and prevention using Scapy. *Journal of Physics: Conference Series*, 1911, 012022.

OWASP. (2018). *OWASP IoT top 10*. https://owasp.org/www-pdf-archive/OWASP-IoT-Top-10-2018-final.pdf

Pedregosa, F., Varoquaux, G., Gramfort, A., Michel, V., Thirion, B., Grisel, O., ... & Duchesnay, É. (2011). Scikit-learn: Machine learning in Python. *Journal of Machine Learning Research*, 12, 2825–2830.

Prümmer, J., van Steen, T., & van den Berg, B. (2025). Assessing the effect of cybersecurity training on end-users: A meta-analysis. *Computers & Security*, 150, 104206.

Rekhter, Y., Moskowitz, B., Karrenberg, D., de Groot, G. J., & Lear, E. (1996). *Address allocation for private internets* (RFC 1918). Internet Engineering Task Force (IETF). https://datatracker.ietf.org/doc/html/rfc1918

Schulzrinne, H., Casner, S., Frederick, R., & Jacobson, V. (2003). *RTP: A transport protocol for real-time applications* (RFC 3550). Internet Engineering Task Force (IETF). https://datatracker.ietf.org/doc/html/rfc3550

Siwakoti, Y. R., Bhurtel, M., Rawat, D. B., Oest, A., & Johnson, R. C. (2023). Advances in IoT security: Vulnerabilities, enabled criminal services, attacks and countermeasures. *IEEE Internet of Things Journal*.

Stolojescu-Crisan, C., Crisan, C., & Butunoi, B.-P. (2021). An IoT-based smart home automation system. *Sensors*, 21(11), 3784.

Sun, H. (2022). Internet of Things network topology discovery algorithm based on wireless sensors. *Wireless Communications and Mobile Computing*, 2022, 6254009.

Zhao, Y., Cheng, G., Duan, Y., Gu, Z., Zhou, Y., & Tang, L. (2021). *Secure IoT edge: Threat situation awareness based on network traffic*. Elsevier.

Zhou, I., Makhdoom, I., Shariati, N., Raza, M. A., Keshavarz, R., Lipman, J., ... & Jamalipour, A. (2021). Internet of Things 2.0: Concepts, applications, and future directions. *IEEE Access*, 9, 70961–71012.

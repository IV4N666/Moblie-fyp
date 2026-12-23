# FYP 2 Final Report — Front Matter & Chapters 1–4 Minimal Sync Guide

> **How to use this file:** Copy the Front Matter sections directly into your official MMU `CPT6324 Project II` Word template. For Chapters 1–4, keep your existing FYP 1 Interim Report text (which already has a 9% Turnitin similarity index and your natural writing style) and only apply the small targeted updates listed at the bottom of this file so the whole report stays consistent from start to finish.

---

## Cover Page (FYP 2)

```text
[MMU | FACULTY OF COMPUTING & INFORMATICS LOGO]

FINAL YEAR PROJECT REPORT

FYP01-CS-T2610-885
IoT Security Audit Tool for Home Wi-Fi Network


251UC250J1
IVAN LIEW XIN YU


BACHELOR OF COMPUTER SCIENCE B.C.S.(HONS) CYBERSECURITY

<SUBMISSION MONTH AND YEAR, e.g., FEBRUARY 2027>
```

---

## Title Page (FYP 2)

```text
FYP01-CS-T2610-885
IoT Security Audit Tool for Home Wi-Fi Network

BY

251UC250J1 IVAN LIEW XIN YU


FINAL YEAR PROJECT REPORT SUBMITTED IN PARTIAL FULFILMENT OF THE
REQUIREMENT FOR THE DEGREE OF
BACHELOR OF COMPUTER SCIENCE B.C.S.(HONS) CYBERSECURITY

in the
Faculty of Computing and Informatics

MULTIMEDIA UNIVERSITY
MALAYSIA

<Submission Month and Year, e.g., February 2027>
```

---

## Copyright (Page iii)

© 2027 Universiti Telekom Sdn. Bhd. ALL RIGHTS RESERVED.

Copyright of this report belongs to Universiti Telekom Sdn. Bhd. as qualified by Regulation 7.2 (c) of the Multimedia University Intellectual Property and Commercialisation Policy. No part of this publication may be reproduced, stored in or introduced into a retrieval system, or transmitted in any form or by any means (electronic, mechanical, photocopying, recording, or otherwise), or for any purpose, without the express written permission of Universiti Telekom Sdn. Bhd. Due acknowledgement shall always be made of the use of any material contained in, or derived from, this report.

---

## Declaration (Page iv)

I hereby declare that the work has been done by myself and no portion of the work contained in this report has been submitted in support of any application for any other degree or qualification of this or any other university or institution of learning.

____________________________  
Name of candidate: Ivan Liew Xin Yu  
Faculty of Computing & Informatics  
Multimedia University  
Date: DD/MM/YYYY

---

## Acknowledgements (Page v)

First of all, I would like to thank my supervisor, Mr. Khairil Bin Anuar, for his constant guidance, feedback, and support throughout both phases of this Final Year Project. His practical advice and constructive comments helped shape the direction of this system from an early desktop prototype into a complete mobile security application. I would also like to express my gratitude to the Faculty of Computing and Informatics, Multimedia University, for providing the academic environment, resources, and technical support needed to complete this project.

Thank you to my family for their continuous support, encouragement, and patience throughout my studies. Their belief in me remained a steady source of motivation during the challenging stages of development and testing. I also appreciate my friends and classmates who took the time to test the application on their own networks, share feedback, and discuss technical ideas with me.

Lastly, I would like to acknowledge the open-source communities behind Flutter, Dart, Android Kotlin APIs, Python, Scapy, scikit-learn, and the IEEE OUI registry, whose tools and libraries made the development and evaluation of the IoT Security Audit Tool possible.

---

## Abstract (Page vi)

Nowadays, many home users are unaware of how many Internet of Things (IoT) devices are connected to their Wi-Fi networks, which creates real security and privacy concerns. Smart home environments often mix devices from different manufacturers, and many of these devices ship with weak default settings, unencrypted management portals, and outdated firmware. Most homeowners have limited visibility into their local network topology and do not have the technical background needed to interpret raw network telemetry. Existing enterprise security tools such as Nmap and Wireshark rely on complex interfaces, steep learning curves, and aggressive scanning behaviour that can disrupt resource-constrained consumer hardware. Therefore, a practical and non-intrusive auditing tool is needed to bridge the gap between technical vulnerability detection and everyday home security awareness.

To address this problem, an application-based IoT Security Audit Tool (*Wi-Fi Security Guardian*) was designed and developed using a four-tier modular architecture. Building on the Python and Scapy proof-of-concept prototype created during Phase 1, the final system was engineered as a standalone, zero-root Android mobile application using Flutter, Dart, and native Android Kotlin APIs. For local device discovery across standard `/24` routers and `/22` mesh networks, the system combines non-root Android `ConnectivityManager` inspection, `NsdManager`, in-process ICMP and UDP probes, a kernel Layer 2 ARP oracle, and passive multi-protocol IoT discovery (mDNS, SSDP/UPnP, NetBIOS, Xiaomi miIO, WS-Discovery, and TP-Link/Tuya broadcasts) together with IEEE MAC OUI vendor lookup. Each discovered endpoint is checked non-intrusively against a curated catalogue of high-risk IoT ports aligned with the OWASP IoT Top 10 framework, and converted into a transparent 0–100 security health score mapped to a five-tier risk scale.

To fulfil the behavioural detection goals planned for Phase 2 without relying on cloud servers or external API keys, a compact 32-tree Random Forest classifier (v2.0) was trained in Google Colab across 12,000 residential and IoT behavioural samples over 18 features and exported as a 25.2 KB pure-JSON model that runs completely offline on the phone. The on-device model achieved 99.08% test accuracy and 98.97% macro F1-score while generating plain-language risk explanations through tree-path feature attribution. In addition, the application provides dual Family and Expert modes, bilingual English and Chinese guidance, a five-stage time-weighted scan progress bar with live estimated time remaining, smart large-network filters, a visual checkup summary with anti-piggybacking and MAC-spoof baseline comparison, a hidden camera privacy checker, a gateway HTTPS and DNS hijack self-check, a native Android `JobScheduler` background watchdog, and multi-format audit reports (HTML, Markdown, CSV, and JSON). Verification through automated unit, widget, static analysis, and real-network testing confirms that the system accurately identifies home devices and exposed services while keeping all inspection data strictly inside the user's private network.

---

## Table of Contents (FYP 2 Structure)

- Copyright ........................................................................... iii
- Declaration ......................................................................... iv
- Acknowledgements .................................................................... v
- Abstract ............................................................................ vi
- Table of Contents ................................................................... vii
- List of Tables ...................................................................... viii
- List of Figures ..................................................................... ix
- List of Abbreviations/Symbols ....................................................... x
- List of Appendices .................................................................. xi
- **Chapter 1: Introduction** (1.1–1.8 — retained from FYP 1 with minor platform alignment)
- **Chapter 2: Literature Review** (2.1–2.7 — retained from FYP 1)
- **Chapter 3: System Requirements and Conceptual Framework** (3.1–3.10 — retained from FYP 1 with mobile/AI evolution note)
- **Chapter 4: System Design and Prototype Implementation** (4.1–4.6 — retained from FYP 1 as Phase 1 design & PoC baseline)
- **Chapter 5: Implementation**
  - 5.1 Deployment
  - 5.2 Development Environment (5.2.1–5.2.5)
  - 5.3 System Configuration and Setup (5.3.1–5.3.3)
  - 5.4 Local Data Storage Implementation (5.4.1–5.4.4)
  - 5.5 Key Modules and Features Developed (5.5.1–5.5.7)
  - 5.6 APIs and Integration (5.6.1–5.6.4)
  - 5.7 Network Configuration (5.7.1–5.7.3)
  - 5.8 Security Measures (5.8.1–5.8.3)
  - 5.9 Challenges Encountered and Solutions (5.9.1–5.9.2)
  - 5.10 Summary
- **Chapter 6: Testing and Evaluation**
  - 6.1 Unit Testing (6.1.1 Test Plan, 6.1.2 Test Data, 6.1.3 Test Results)
  - 6.2 Integration Testing
  - 6.3 System Testing
  - 6.4 Security Testing (6.4.1 Vulnerability Assessment, 6.4.2 Defensive Validation, 6.4.3 Risk Assessment)
  - 6.5 Compliance and Policy Testing
  - 6.6 On-Device Machine Learning Model Evaluation
  - 6.7 Usability and Acceptance Testing
  - 6.8 Summary
- **Chapter 7: Conclusion and Future Work**
  - 7.1 Achievement of Project Objectives
  - 7.2 Summary of Contributions
  - 7.3 Limitations
  - 7.4 Future Work
- **References** (APA 7th Edition)
- **Appendices**
  - Appendix A: Gantt Chart (FYP 1 & FYP 2)
  - Appendix B: FYP 1 and FYP 2 Meeting Logs
  - Appendix C: Turnitin Similarity Index Page
  - Appendix D: Technical Documentation & Selected Source Code

---

## Additional Abbreviations to Add to List of Abbreviations/Symbols (Page x)

Keep all 36 abbreviations from FYP 1, and add the following in alphabetical order:

- **APK** – Android Package Kit
- **CI/CD** – Continuous Integration / Continuous Delivery
- **CoAP** – Constrained Application Protocol
- **CVSS** – Common Vulnerability Scoring System
- **DHCP** – Dynamic Host Configuration Protocol
- **DNS** – Domain Name System
- **ICMP** – Internet Control Message Protocol
- **mDNS** – Multicast Domain Name System
- **ML** – Machine Learning
- **NAT** – Network Address Translation
- **NSD** – Network Service Discovery
- **NXDOMAIN** – Non-Existent Domain
- **RF** – Random Forest
- **RFC** – Request for Comments
- **RSSI** – Received Signal Strength Indicator
- **RTSP** – Real Time Streaming Protocol
- **RTT** – Round-Trip Time
- **SHA-256** – Secure Hash Algorithm 256-bit
- **SMB** – Server Message Block
- **SSDP** – Simple Service Discovery Protocol
- **SSID** – Service Set Identifier
- **TLS** – Transport Layer Security
- **UDP** – User Datagram Protocol
- **UPnP** – Universal Plug and Play
- **XAI** – Explainable Artificial Intelligence

---

## Minimal Sync Guide for Chapters 1–4 (Keep Your FYP 1 Prose Intact)

To keep your writing voice natural and avoid unnecessary rewriting of Chapters 1–4, only make these **four small alignment edits** in your existing Word document:

1. **Chapter 1 (Section 1.3 Objectives, bullet 3 & Section 1.5 Scope):**
   - Change *"interactive desktop dashboard"* to *"interactive consumer dashboard (prototyped on desktop in Phase 1 and delivered as a standalone Android mobile application in Phase 2)"*.
   - In Section 1.5 Scope, add one short paragraph at the end:
     > *"While the initial Phase 1 proof-of-concept was implemented as a Python and Tkinter desktop executable to validate the scanning and scoring logic, Phase 2 extended the final deployment into a standalone Flutter and Kotlin Android application. This mobile transition allows homeowners to audit their home Wi-Fi directly from a smartphone without needing a desktop computer, packet capture drivers, or administrator privileges."*
2. **Chapter 2 (Table 2.2 Existing Tools Comparison Table):**
   - In the last column (`IoT Security Audit Tool`), update `Interface` from `Desktop GUI` to `Android Mobile App (Family & Expert Modes)` and `Usability` from `Low` (which was a small typo in FYP 1—it meant "Low barrier") to `High (Low Barrier for Home Users)`.
3. **Chapter 3 (Sections 3.2, 3.4 & 3.5):**
   - Add a brief **Evolution Note** box or 2 sentences at the end of Section 3.4 explaining that Table 3.3 and Table 3.4 represent the Phase 1 desktop PoC requirements, while the Phase 2 standalone Android mobile environment (Flutter 3.22, Dart 3, Kotlin, Android API 21–35) is detailed in Chapter 5 (Section 5.2).
   - At the end of Section 3.5, add one sentence: *"In Phase 2, this deterministic scoring baseline is complemented by a lightweight offline Random Forest anomaly detector that never lowers deterministic critical findings while highlighting unusual multi-port device behaviour."*
4. **Chapter 4 (Title & Section 4.1):**
   - Keep Chapter 4 as your **Phase 1 System Design and Proof-of-Concept Prototype** (all your existing UML diagrams, Use Case tables, Sequence Diagram, and Tkinter screenshots stay valid as the Phase 1 baseline!). Just add one closing sentence in Section 4.6 Summary: *"Building upon this validated Phase 1 prototype, Chapter 5 details the full Phase 2 implementation as a production-ready standalone Android application with native non-root discovery, offline machine learning anomaly detection, and continuous home monitoring."*

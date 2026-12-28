<!-- ========================================================================
     MMU FCI FINAL YEAR PROJECT II REPORT — FRONT MATTER & CHAPTERS 1 TO 4
     Word Formatting Notes (Per Template_-_Cover_Page_and_Title_Page.docx &
     Template_-_Content.docx):
       • Cover Page: Arial, Regular (not bold), ALL CAPS, centred, unnumbered (i),
         MMU | FCI official logo at top centre. Student ID & Name on separate lines.
       • Title Page: Times New Roman, Regular, centred, unnumbered (ii), no logo.
         Student ID and Name combined on ONE line.
       • Front Matter (Copyright -> List of Appendices): Arial, Roman numerals iii–xiii
         at top-right header; running header "Project ID: FYP01-CS-T2610-885";
         running footer "Prepared by: Ivan Liew Xin Yu | CPT6324 Project II | 2630 Term".
       • Main Chapters (Chapter 1 onwards): Arabic numerals restarting at 1.
       • Table captions ABOVE tables ("Table X.Y: ..."); Figure captions BELOW figures
         ("Figure X.Y: ..."). Left margin 1.5 in, Right/Top/Bottom 1.0 in, 1.5 spacing.
     ======================================================================== -->

<div align="center">

*(Insert official MMU | Faculty of Computing and Informatics logo from `Template_-_Cover_Page_and_Title_Page.docx` here)*

<br>

FINAL YEAR PROJECT REPORT

<br>

FYP01-CS-T2610-885

IOT SECURITY AUDIT TOOL FOR HOME WI-FI NETWORK

<br><br><br>

251UC250J1

IVAN LIEW XIN YU

<br><br><br>

BACHELOR OF COMPUTER SCIENCE (HONS) CYBERSECURITY

<br>

*(INSERT SUBMISSION MONTH AND YEAR IN ALL CAPS, e.g., FEBRUARY 2027)*

</div>

---

<div align="center">

FYP01-CS-T2610-885

IOT SECURITY AUDIT TOOL FOR HOME WI-FI NETWORK

<br><br>

BY

<br>

251UC250J1 IVAN LIEW XIN YU

<br><br>

FINAL YEAR PROJECT REPORT SUBMITTED IN PARTIAL FULFILMENT OF THE

REQUIREMENT FOR THE DEGREE OF

BACHELOR OF COMPUTER SCIENCE (HONS) CYBERSECURITY

<br>

in the

<br>

Faculty of Computing and Informatics

<br><br>

MULTIMEDIA UNIVERSITY

MALAYSIA

<br><br>

*(Insert Submission Month and Year in Title Case, e.g., February 2027)*

</div>

---

## Copyright

*(Page iii — Centred Bold Heading)*

© 2027 Universiti Telekom Sdn. Bhd. ALL RIGHTS RESERVED. *(Update year if submitting in 2026)*

Copyright of this report belongs to Universiti Telekom Sdn. Bhd. as qualified by Regulation 7.2 (c) of the Multimedia University Intellectual Property and Commercialisation Policy. No part of this publication may be reproduced, stored in or introduced into a retrieval system, or transmitted in any form or by any means (electronic, mechanical, photocopying, recording, or otherwise), or for any purpose, without the express written permission of Universiti Telekom Sdn. Bhd. Due acknowledgement shall always be made of the use of any material contained in, or derived from, this report.

---

## Declaration

*(Page iv — Centred Bold Heading)*

I hereby declare that the work has been done by myself and no portion of the work contained in this report has been submitted in support of any application for any other degree or qualification of this or any other university or institution of learning.

<br><br>

____________________  
Name of candidate: Ivan Liew Xin Yu  
Faculty of Computing and Informatics  
Multimedia University  
Date: *(DD/MM/YYYY)*

---

## Acknowledgements

*(Page v — Centred Bold Heading)*

First of all, I would like to thank my supervisor, Mr. Khairil Bin Anuar, for his constant guidance, feedback, and support throughout both Final Year Project I and Final Year Project II. His practical advice and constructive criticism have had a major impact on the direction, technical depth, and quality of this work. I would also like to express my gratitude to the Faculty of Computing and Informatics, Multimedia University, for providing the academic environment, resources, and computing infrastructure that enabled the completion of this project.

Thank you to my family for their patience, encouragement, and support throughout my degree studies. Their belief in me remained a strong source of motivation during the most challenging stages of software engineering and mobile debugging. I also thank my friends and classmates who spared their time to test the application, discuss design trade-offs, and offer candid feedback on user experience.

Finally, I am grateful to the open-source communities behind Flutter, Dart, Android AOSP, scikit-learn, Python, and the IEEE OUI Registry, whose tools and open standards made it possible to build and verify a fully offline consumer security application without proprietary cloud dependencies.

---

## Abstract

*(Page vi — Centred Bold Heading)*

Home users today connect dozens of Internet of Things (IoT) devices to their residential Wi-Fi networks, including smart cameras, televisions, routers, plugs, and smartphones. Many consumer devices ship with weak default settings, unencrypted local services, or outdated firmware, while homeowners rarely possess the technical visibility or command-line skills required to audit their own network. Enterprise tools such as Nmap and Wireshark rely on specialised syntax and elevated administrative privileges, and aggressive probes risk disrupting resource-constrained IoT hardware. Modern Android handsets (Android 11 to Android 15) also prevent unprivileged applications from reading `/proc/net/arp` or opening raw sockets, making consumer mobile network auditing difficult without rooting the device.

To address these problems, this project designed, implemented, and evaluated *Wi-Fi Security Guardian* (`com.ivan.wifi_guardian_app`), a standalone, zero-root, offline-first Android security audit application evolved from the four-tier desktop prototype developed in Final Year Project I. Built with Flutter (Dart) and a native Kotlin Android bridge (`wifi_guardian/lan`), the application runs a five-stage non-root discovery pipeline across `/24` routers and `/22` mesh networks. The pipeline combines six local identity protocols (direct router DNS-PTR, two-wave mDNS/Bonjour with native `NsdManager`, SSDP/UPnP XML, NetBIOS NBSTAT, Chromecast Eureka JSON, and HTTP/TLS metadata) with an unprivileged ICMP/UDP sweep and a Kernel Layer-2 Address Resolution Protocol (ARP) timing oracle to uncover firewalled laptops and silent mobile devices. Discovered hosts are audited against 33 active service ports and a 29-entry bilingual vulnerability catalogue using a deterministic 0–100 penalty scoring engine with anti-dilution severity ceilings (`<= 69` for Critical and `<= 84` for High exposure).

Beyond deterministic rules, the application embeds a pure-JSON 32-tree on-device Random Forest anomaly classifier (v2.1) trained on a debiased 14,000-profile dataset across 18 behavioural features. The model achieves 99.29% test accuracy and 99.20% Macro-F1 inside a 20.8 KB footprint, blends with seven behavioural rule baselines, and generates plain-language Leaf-Risk-Weighted Tree-Path explanations. The system also provides gateway HTTPS and RFC 2606 DNS-hijack checks, an Android `JobScheduler` anti-piggybacking watchdog, Wi-Fi WPA3/WPA2/WEP encryption and 2.4/5/6 GHz channel congestion analysis, an offline Guest Wi-Fi QR card, a 274-entry universal IEEE OUI registry with a Private MAC educational badge, and a three-tab bilingual (English/Chinese) Family interface paired with an Expert HUD and four-format privacy-redacted report sharing. Automated GitHub Actions verification confirmed zero static analysis warnings, seven passing unit, integration, regression, and 360 × 640 dp (1.5× font scale) accessibility test suites, 11/11 anti-shortcut machine learning stress tests passing, and live residential LAN discovery in under 15 seconds with zero cloud transmission.

---

## Table of Contents

*(Page vii — Update page numbers automatically using Microsoft Word "Update Field -> Update Entire Table" after pasting into `Template_-_Content.docx`)*

- Copyright
- Declaration
- Acknowledgements
- Abstract
- Table of Contents
- List of Tables
- List of Figures
- List of Abbreviations/Symbols
- List of Appendices
- **Chapter 1: Introduction**
  - 1.1 Overview
  - 1.2 Problem Statement
  - 1.3 Objectives
  - 1.4 Deliverables and Key Outcomes
  - 1.5 Scope
  - 1.6 Project Limitations
  - 1.7 Methodology Overview
  - 1.8 Summary
- **Chapter 2: Literature Review**
  - 2.1 Overview
  - 2.2 Core Network Discovery and Auditing Concepts
    - 2.2.1 Address Resolution Protocol (ARP) and Non-Root Mobile Liveness Detection
    - 2.2.2 Non-Intrusive Port Probing and Service Banner Inspection
    - 2.2.3 MAC OUI Lookup and Privacy-Randomised MAC Addresses
    - 2.2.4 Local Service Discovery Protocols (mDNS, SSDP/UPnP, NetBIOS, IoT Broadcasts)
  - 2.3 Common Smart-Home IoT Vulnerabilities and Threat Landscape
  - 2.4 On-Device Machine Learning for Home IoT Anomaly Detection
  - 2.5 Existing Tools and Related Work
    - 2.5.1 Nmap
    - 2.5.2 Wireshark
    - 2.5.3 Shodan
    - 2.5.4 Consumer Mobile Scanners (Fing and Ubiquiti WiFiman)
  - 2.6 Comparative Analysis of Existing Solutions
  - 2.7 Research Gap
  - 2.8 Summary
- **Chapter 3: System Requirements and Conceptual Framework**
  - 3.1 Overview
  - 3.2 Evolution from FYP 1 Desktop Prototype to FYP 2 Mobile Application
  - 3.3 Functional Requirements
  - 3.4 Non-Functional Requirements
  - 3.5 System Requirements
    - 3.5.1 Hardware and Testbed Requirements
    - 3.5.2 Software and Dependency Requirements
  - 3.6 Data Collection and Analysis Methodology
  - 3.7 Conceptual Framework and Four-Tier Hybrid Architecture
    - 3.7.1 Presentation Layer (Flutter Material 3 UI)
    - 3.7.2 Processing Engine Layer (Dart Services and Kotlin Native Bridge)
    - 3.7.3 Local Storage and Knowledge Layer
    - 3.7.4 Output and Sharing Layer
  - 3.8 End-to-End Five-Stage Discovery and Audit Pipeline
  - 3.9 Security Scoring Algorithm and Anti-Dilution Ceilings
  - 3.10 Development Methodology
  - 3.11 Summary
- **Chapter 4: System Design**
  - 4.1 System Overview and Modular Decomposition
  - 4.2 Unified Modelling Language (UML) Design
    - 4.2.1 Use Case Diagram and Specifications
    - 4.2.2 Sequence Diagram
  - 4.3 Network Discovery and Multi-Protocol Identity Design
  - 4.4 Security Scoring, Gateway Self-Check, and AI Anomaly Design
  - 4.5 Local Persistence Schema and Per-Network Isolation Design
  - 4.6 User Interface and Dual-Mode Interaction Design
  - 4.7 Summary
- **Chapter 5: Implementation**
  - 5.1 Implementation Overview and Deployment Scope
  - 5.2 Development Environment
    - 5.2.1 Programming Languages Used
    - 5.2.2 Frameworks and Libraries
    - 5.2.3 IDEs and Tools
    - 5.2.4 Version Control System
    - 5.2.5 Operating System Used
  - 5.3 System Configuration and Setup
    - 5.3.1 Native Android and Permission Setup
    - 5.3.2 Frontend and Startup Initialisation Setup
    - 5.3.3 Build Tools and Package Managers
  - 5.4 Local Storage and Database Implementation
    - 5.4.1 Local Storage Schema Design
    - 5.4.2 Persisted Collections and Bundled Reference Registries
    - 5.4.3 Atomic Write Queue and Corruption Recovery
    - 5.4.4 Storage Isolation and Demo Mode Sandbox
  - 5.5 Key Modules and Features Developed
    - 5.5.1 Five-Stage Non-Root Network Discovery and Identity Module
    - 5.5.2 Vulnerability Auditing and Anti-Dilution Scoring Module
    - 5.5.3 On-Device Explainable Random Forest AI v2.1 and Anomaly Module
    - 5.5.4 Gateway HTTPS/DNS Self-Check, Wi-Fi Encryption/Channel Analyser, and Guest QR Module
    - 5.5.5 Background Anti-Piggybacking Watchdog, Dual-Mode UI, and Privacy-Redacted Sharing Module
  - 5.6 APIs and Native Platform Integration
    - 5.6.1 Internal Platform API Architecture
    - 5.6.2 Native MethodChannel Endpoints Implemented
    - 5.6.3 JSON Payload Structures
    - 5.6.4 Permission and Trust Boundary Mechanisms
  - 5.7 Network Configuration and Release Packaging
    - 5.7.1 Subnet Addressing and Mesh Configuration
    - 5.7.2 Port Configuration and Vulnerability Registry
    - 5.7.3 Automated CI/CD Deployment and Release Packaging
  - 5.8 Security Measures
    - 5.8.1 Input Validation, Sanitisation, and Target Guarding
    - 5.8.2 Access Control and Operational Mode Separation
    - 5.8.3 Error Handling and Defensive Resilience
  - 5.9 Challenges Encountered and Solutions
    - 5.9.1 Technical Challenges Encountered
    - 5.9.2 Engineering Solutions Implemented
  - 5.10 Summary
- **Chapter 6: Testing and Evaluation**
  - 6.1 Unit Testing
    - 6.1.1 Unit Test Plan
    - 6.1.2 Unit Test Data
    - 6.1.3 Unit Test Results
  - 6.2 Integration Testing
  - 6.3 System Testing
  - 6.4 Security and Policy Compliance Testing
    - 6.4.1 Application Security Risk Assessment
    - 6.4.2 OWASP IoT Top 10 and Google Play Policy Compliance
  - 6.5 On-Device Machine Learning Model Evaluation
    - 6.5.1 Model Architecture Selection and Debiased v2.1 Performance
    - 6.5.2 Eleven-Scenario Anti-Shortcut Stress Testing and XAI Verification
  - 6.6 Usability and Small-Screen Accessibility Testing
  - 6.7 User Acceptance Testing (UAT)
  - 6.8 Summary
- **Chapter 7: Conclusion and Future Work**
  - 7.1 Achievement of Project Objectives
  - 7.2 Key Contributions
  - 7.3 Limitations
  - 7.4 Recommendations for Future Work
  - 7.5 Concluding Remarks
- **References**
- **Appendix A: Project Gantt Chart (FYP 1 and FYP 2)**
- **Appendix B: FYP 1 and FYP 2 Meeting Logs**
- **Appendix C: Turnitin Similarity Index Report**
- **Appendix D: Technical Documentation and Selected Source Code**
- **Appendix E: Commercialisation Proposal**

---

## List of Tables

- Table 2.1: Comparative Analysis of Existing Network Auditing Tools
- Table 3.1: Functional Requirements Specification (FR-01 to FR-16)
- Table 3.2: Non-Functional Requirements Specification (NFR-01 to NFR-10)
- Table 3.3: Hardware and Testbed Requirements
- Table 3.4: Software Stack and Runtime Dependencies
- Table 3.5: Deterministic Security Scoring Tiers
- Table 4.1: Mapping of Core Application Modules and Responsibilities
- Table 4.2: Use Case Specification Summary (UC1–UC10)
- Table 4.3: Per-Network Local Persistence Schema (Version 2)
- Table 5.1: Implementation Scope Mapping to Project Objectives
- Table 5.2: Android Native MethodChannel API Specification (`wifi_guardian/lan`)
- Table 5.3: Curated High-Risk Service Port and Vulnerability Catalogue Summary
- Table 5.4: On-Device Random Forest v2.1 Feature Vector Definition (18 Features)
- Table 5.5: Key Implementation Challenges and Engineering Solutions
- Table 6.1: Unit Test Plan (`UT-01` to `UT-14`)
- Table 6.2: Unit Test Data Summary
- Table 6.3: Unit Test Results and Evaluation
- Table 6.4: Integration Testing Results (`IT-01` to `IT-08`)
- Table 6.5: System Testing — Requirements vs. Actual Developed Functions
- Table 6.6: Application Security Risk Assessment and Implemented Mitigations
- Table 6.7: OWASP IoT Top 10 and Google Play Policy Compliance Verification
- Table 6.8: Architectural Model Selection Benchmark (v2.0) and Final Debiased Random Forest v2.1 Performance
- Table 6.9: Eleven-Scenario Real-World and Anti-Shortcut ML Stress-Test Results
- Table 6.10: Automated Small-Screen Accessibility (360 × 640 dp at 1.5× Scale) and Residential LAN Performance Verification
- Table 6.11: Usability Testing Protocol Linked to Chapter 3 User Requirements
- Table 6.12: User Acceptance Testing (UAT) Evaluation Form
- Table 7.1: Verification of FYP 2 Project Objectives Achievement
- Table A.1: Complete FYP 1 and FYP 2 Project Schedule
- Table B.1: FYP 1 Signed Meeting Logs (Trimester 2610)
- Table B.2: FYP 2 Meeting Logs (Trimester 2630)
- Table E.1: Competitive Positioning Matrix (Malaysian and Global Market)
- Table E.2: Year 1 Cost Structure and Break-Even Breakdown (MYR)
- Table E.3: Twelve-Month Commercialisation Milestones and KPI Targets

---

## List of Figures

- Figure 1.1: OWASP Top 10 IoT Vulnerabilities Addressed by the Project
- Figure 3.1: Four-Tier Hybrid Mobile System Architecture
- Figure 3.2: End-to-End Five-Stage Non-Root Discovery and Audit Pipeline
- Figure 3.3: Iterative Agile-Waterfall Development Methodology (FYP 1 to FYP 2)
- Figure 4.1: Unified Modelling Language (UML) Use Case Diagram
- Figure 4.2: System Sequence Diagram for Non-Root Scan, AI Profiling, and Report Export
- Figure 5.1: Three-Tab Family Mode Interface (Home Checkup, Devices Inventory, and Protect Tools)
- Figure 5.2: Device Detail Screen Showing Private MAC Educational Badge, Fix Checklist, and Offline Assistant
- Figure 5.3: Wi-Fi Encryption and RF Channel Congestion Analyser and Offline Guest Wi-Fi QR Card
- Figure 5.4: Expert Technical HUD, Gateway/DNS Self-Check, and Privacy-Redacted Report Export Modal
- Figure 6.1: On-Device Random Forest v2.1 Evaluation Charts (Confusion Matrix and Feature Importance)
- Figure 6.2: Four-Model Machine Learning Architecture Comparison (Accuracy, Macro-F1, and Footprint)
- Figure 6.3: GitHub Actions Continuous Integration Pipeline Passing Analysis, Tests, and Release APK/AAB Packaging
- Figure A.1: Complete FYP 1 and FYP 2 Project Gantt Chart

---

## List of Abbreviations/Symbols

| Abbreviation | Full Term |
| :--- | :--- |
| AAB | Android App Bundle |
| AES | Advanced Encryption Standard |
| AI | Artificial Intelligence |
| AOSP | Android Open Source Project |
| AP | Access Point |
| API | Application Programming Interface |
| APK | Android Package Kit |
| ARP | Address Resolution Protocol |
| BSSID | Basic Service Set Identifier |
| CAB | Content After Beacon (Wi-Fi Multicast/Broadcast Queue) |
| CI/CD | Continuous Integration / Continuous Delivery |
| CIDR | Classless Inter-Domain Routing |
| CLI | Command-Line Interface |
| CoAP | Constrained Application Protocol |
| CSPRNG | Cryptographically Secure Pseudo-Random Number Generator |
| CSV | Comma-Separated Values |
| CVSS | Common Vulnerability Scoring System |
| CWE | Common Weakness Enumeration |
| dBm | Decibel-Milliwatts |
| DDoS | Distributed Denial of Service |
| DNS | Domain Name System |
| DNS-PTR | Domain Name System Pointer Record |
| DTIM | Delivery Traffic Indication Message |
| FTP | File Transfer Protocol |
| GUI | Graphical User Interface |
| HTML | Hypertext Markup Language |
| HTTP | Hypertext Transfer Protocol |
| HTTPS | Hypertext Transfer Protocol Secure |
| HUD | Heads-Up Display |
| ICMP | Internet Control Message Protocol |
| IEEE | Institute of Electrical and Electronics Engineers |
| IoT | Internet of Things |
| IP / IPv4 / IPv6 | Internet Protocol / Version 4 / Version 6 |
| ISP | Internet Service Provider |
| JSON | JavaScript Object Notation |
| LAN | Local Area Network |
| MAC | Media Access Control |
| mDNS | Multicast Domain Name System |
| ML | Machine Learning |
| MQTT | Message Queuing Telemetry Transport |
| NAT | Network Address Translation |
| NBSTAT | NetBIOS Node Status |
| NSD | Network Service Discovery (Android `NsdManager`) |
| NXDOMAIN | Non-Existent Domain |
| ONVIF | Open Network Video Interface Forum |
| OS | Operating System |
| OSINT | Open-Source Intelligence |
| OUI | Organizationally Unique Identifier |
| OWASP | Open Worldwide Application Security Project |
| OWE | Opportunistic Wireless Encryption |
| QR | Quick Response (Code) |
| RDP | Remote Desktop Protocol |
| RF | Radio Frequency |
| RFC | Request for Comments |
| RSSI | Received Signal Strength Indicator |
| RST | TCP Reset Packet |
| RTMP | Real-Time Messaging Protocol |
| RTSP | Real-Time Streaming Protocol |
| RTT | Round-Trip Time |
| SHA-256 | Secure Hash Algorithm 256-bit |
| SMB | Server Message Block |
| SNMP | Simple Network Management Protocol |
| SSDP | Simple Service Discovery Protocol |
| SSH | Secure Shell |
| SSID | Service Set Identifier |
| SYN | TCP Synchronise Flag |
| TCP | Transmission Control Protocol |
| TFTP | Trivial File Transfer Protocol |
| TLS | Transport Layer Security |
| TTL | Time To Live |
| UAT | User Acceptance Testing |
| UDP | User Datagram Protocol |
| ULA | Unique Local Address (IPv6 `fc00::/7`) |
| UML | Unified Modelling Language |
| UPnP | Universal Plug and Play |
| UX | User Experience |
| VNC | Virtual Network Computing |
| VPN | Virtual Private Network |
| WEP | Wired Equivalent Privacy |
| WPA / WPA2 / WPA3 | Wi-Fi Protected Access (Versions 1, 2, and 3) |
| WSD | Web Services for Devices (WS-Discovery) |
| XAI | Explainable Artificial Intelligence |
| XML | Extensible Markup Language |

---

## List of Appendices

- **Appendix A:** Project Gantt Chart (FYP 1 and FYP 2)
- **Appendix B:** FYP 1 and FYP 2 Meeting Logs
- **Appendix C:** Turnitin Similarity Index Report
- **Appendix D:** Technical Documentation and Selected Source Code
- **Appendix E:** Commercialisation Proposal

---

# Chapter 1: Introduction

*(Arabic pagination starts at Page 1)*

## 1.1 Overview

Over the past decade, residential Wi-Fi networks have shifted from serving a handful of personal computers to hosting dense, multi-vendor Internet of Things (IoT) ecosystems. A typical household now operates smartphones, laptops, smart televisions, wireless printers, mesh access points, IP security cameras, and smart plugs simultaneously on the same broadcast domain (Chakraborty et al., 2023). Because consumer hardware manufacturers often prioritise low unit cost and rapid plug-and-play setup over defensive engineering, many home IoT products ship with weak default configurations, plaintext administrative services, and infrequent security patches (Al-Garadi et al., 2020; Khan et al., 2021).

Once connected behind a residential router, an insecure IoT endpoint introduces two immediate threats. Externally, compromised devices can be recruited into automated botnets such as Mirai to launch large-scale Distributed Denial of Service (DDoS) attacks (Gallopeni et al., 2020). Internally, an exposed camera or misconfigured gateway acts as a lateral-movement pivot point inside the local area network (LAN), exposing private video streams, unencrypted traffic, and household personal devices (Siwakoti et al., 2023). Despite these risks, most homeowners have little awareness of which devices are actually attached to their Wi-Fi, which network services those devices expose, or how to remediate misconfigurations safely.

In Final Year Project I (FYP 1), this problem was initially explored through a four-tier Python and Tkinter desktop proof-of-concept prototype capable of active ARP scanning, 18-port TCP probing, and deterministic 0–100 security scoring. In Final Year Project II (FYP 2), the system was re-engineered and expanded into *Wi-Fi Security Guardian* (`com.ivan.wifi_guardian_app`), a standalone, zero-root, offline-first mobile security audit application for Android. This transition allows everyday family members to audit their home Wi-Fi directly from a standard smartphone, without installing desktop packet drivers, learning command-line syntax, or uploading private home topology data to third-party cloud servers.

## 1.2 Problem Statement

Homeowners face three main difficulties when attempting to secure their residential Wi-Fi networks.

The primary difficulty is that everyday users lack visibility and cyber-situational awareness regarding the devices on their home network (Alavizadeh et al., 2022; Jaigirdar et al., 2023). Smart-home devices are normally installed once and left running continuously for years without periodic review (Siwakoti et al., 2023). Modern mobile operating systems further complicate identification by enabling privacy-randomised MAC addresses and hiding device hostnames, leaving ordinary users unable to distinguish a family member's smartphone from an unauthorised neighbour piggybacking on the Wi-Fi.

A second issue is that consumer routers and IoT appliances frequently expose insecure network services, outdated management portals, and weak wireless configurations. Unencrypted protocols such as Telnet (port 23), HTTP (port 80), FTP (port 21), unauthenticated RTSP camera streams (port 554), and plaintext MQTT brokers (port 1883) allow credential sniffing and remote takeover (Zhao et al., 2021). As illustrated in Figure 1.1, these exposures directly reflect the OWASP Top 10 IoT Vulnerabilities (OWASP, 2018), particularly Weak, Guessable, or Hardcoded Passwords (I1), Insecure Network Services (I2), Insecure Ecosystem Interfaces (I3), Insecure Data Transfer and Storage (I7), and Insecure Default Settings (I9). Furthermore, household Wi-Fi security is weakened when routers still run legacy WEP/open encryption, expose cleartext HTTP admin panels, or suffer from malicious DNS hijacking.

```mermaid
flowchart LR
    OWASP["OWASP IoT Top 10 (2018)"] --> I1["I1: Weak / Default Passwords<br/>(Telnet 23, DVR 37777, Router HTTP)"]
    OWASP --> I2["I2: Insecure Network Services<br/>(FTP 21, RTSP 554, UPnP 1900, Redis 6379)"]
    OWASP --> I3["I3: Insecure Ecosystem Interfaces<br/>(Cleartext HTTP 80/8080/8888 Admin)"]
    OWASP --> I7["I7: Insecure Data Transfer<br/>(MQTT 1883, CoAP 5683, WEP/Open Wi-Fi)"]
    OWASP --> I9["I9: Insecure Default Settings<br/>(SMB 445, RAW Printer 9100, Unsecured AP)"]
```

*Figure 1.1: OWASP Top 10 IoT Vulnerabilities Addressed by the Project*

Finally, existing security tools create a steep usability and platform barrier. Professional instruments such as Nmap and Wireshark are built for network engineers rather than homeowners; Nmap relies on complex command-line flags and raw terminal logs, while aggressive scans can crash fragile embedded devices (Angel et al., 2025; Cruz et al., 2023). On the other hand, commercial mobile scanners such as Fing lock core security alerts behind recurring paid subscriptions and upload household network inventories to cloud servers. Meanwhile, Android 11 through Android 15 security restrictions block non-root apps from reading `/proc/net/arp` or forging raw packets, causing naive mobile scanners to miss firewalled laptops and sleeping phones. Therefore, a practical consumer solution is required that works without root privileges, preserves 100% local privacy, combines deterministic scoring with explainable on-device AI, and simplifies the workflow into plain actions: scan the home Wi-Fi, inspect an intuitive 0–100 health score, and follow step-by-step remediation guidance.

## 1.3 Objectives

Building upon the foundational objectives established in FYP 1 and extending them to full standalone mobile deployment and intelligent anomaly detection in FYP 2, this project set out to achieve four objectives:

1. **To investigate and analyse** existing residential network discovery methods, Android non-root LAN constraints, consumer IoT vulnerability patterns, and lightweight on-device anomaly detection techniques through a focused review of literature and competing tools.
2. **To design** a decoupled four-tier hybrid mobile architecture separating native Android non-root network discovery, Dart security scoring and explainable AI inference, isolated per-network local persistence, and a dual-mode (Family and Expert) bilingual graphical interface.
3. **To develop and implement** a standalone, zero-root, offline-first mobile IoT security audit application (*Wi-Fi Security Guardian*) incorporating five-stage multi-protocol discovery, 33-port vulnerability auditing with anti-dilution 0–100 scoring, an on-device 32-tree Random Forest anomaly detector with plain-language explanations, gateway HTTPS/DNS and Wi-Fi encryption/channel diagnostics, an offline Guest Wi-Fi QR generator, a background anti-piggybacking watchdog, and privacy-redacted multi-format reporting.
4. **To test and evaluate** the functional accuracy, machine learning generalisation, security hardening, non-intrusiveness, cross-vendor LAN discovery completeness, and small-screen accessibility of the completed application across automated CI pipelines and residential network environments.

## 1.4 Deliverables and Key Outcomes

The completed FYP 2 project delivered six main engineering outcomes:

1. **Multi-Protocol Non-Root Discovery Engine:** A five-stage hybrid scanner (`ScannerService`, `LanIdentityService`, and native Kotlin `MainActivity.kt`) combining six identity protocols, two-wave IoT broadcasts, Android `NsdManager`, unprivileged ICMP/UDP probing, and a Kernel Layer-2 ARP timing oracle across `/24` and `/22` mesh subnets.
2. **Vulnerability Assessment and Anti-Dilution Scoring Engine:** A 33-port active auditor backed by a 29-entry bilingual vulnerability database (`VulnerabilityDatabase`) and deterministic 0–100 penalty scoring (`SecurityScoringService`) with Critical (`<= 69`) and High (`<= 84`) network score ceilings.
3. **On-Device Explainable AI Anomaly Detector (v2.1):** A zero-cloud, pure-JSON 32-tree Random Forest model (`assets/models/iot_ai_forest.json`, 20.8 KB, 99.29% accuracy, 99.20% Macro-F1) trained via a reproducible Google Colab pipeline (`ml/train_local_ai_colab.ipynb`) with Leaf-Risk-Weighted Tree-Path feature attribution blended with seven rule-based behavioural baselines.
4. **Proactive Home Wi-Fi Defence Suite:** Gateway HTTPS and RFC 2606 DNS-hijack self-checks, Wi-Fi WPA3/WPA2/WEP encryption and 2.4/5/6 GHz RF channel congestion analysis, an offline ZXing Guest Wi-Fi QR card generator, a 274-entry universal IEEE OUI database with Private MAC education, and an Android `JobScheduler` background watchdog.
5. **Dual-Mode Bilingual Mobile Application and Reporting Suite:** A three-tab Material 3 Family interface (`Home`, `Devices`, `Protect`) plus an Expert Technical HUD in English and Simplified Chinese, generating bilingual and privacy-redacted Markdown, HTML, JSON, and CSV reports with native Android Share Sheet integration.
6. **Production Release Artefacts and Automated QA Pipeline:** Reproducible GitHub Actions CI/CD packaging production `com.ivan.wifi_guardian_app` release `.apk` and Play Store `.aab` bundles with R8/ProGuard rules, icon tree-shaking, SHA-256 verification, and seven automated unit, integration, regression, and 360 × 640 dp accessibility tests.

## 1.5 Scope

The project scope is defined around practical, lawful, and defensive residential network self-assessment:

- **Target Network Environment:** Authorised private RFC 1918 IPv4 residential Wi-Fi subnets (`192.168.0.0/16`, `10.0.0.0/8`, `172.16.0.0/12`), covering both standard `/24` home routers (254 hosts) and consumer mesh systems up to `/22` (1,022 hosts), while automatically capping larger campus or enterprise subnets to the local `/24` segment and gateway for safety and speed.
- **Target Platform:** Pure standalone offline mobile application focused on Android 5.0 to Android 15 (API 21–35) without root access, with desktop-safe Dart service fallbacks for automated unit and widget testing. Following scope refinement in FYP 2, no external web server, cloud backend, or user account system is included so that 100% local privacy is guaranteed by design.
- **Security Assessment Boundaries:** Read-only, non-intrusive discovery, port exposure auditing, banner reading, gateway HTTPS/DNS checking, Wi-Fi encryption/channel inspection, and behavioural anomaly classification. Active exploitation, password brute-forcing, ARP spoofing, and forced client disconnection ("kicking" users off Wi-Fi) are explicitly excluded for ethical, legal, and app-store compliance reasons.

## 1.6 Project Limitations

Four practical constraints remain inherent to unprivileged consumer mobile auditing. First, battery-powered IoT sensors in deep sleep during the scan window, or endpoints placed on routers with strict AP Client Isolation enabled, cannot answer local network probes until they wake or transmit traffic. Second, because Android 11 and later block unprivileged applications from reading `/proc/net/arp`, hardware MAC addresses are only recovered when devices advertise them over NetBIOS, mDNS TXT records, or Chromecast Eureka JSON; modern iOS and Android handsets also randomise their MAC addresses on Wi-Fi, limiting hardware-OUI brand lookup on those clients.

In addition, operating 100% offline protects household privacy at the cost of relying on the bundled signature catalogue rather than live cloud CVE feeds, and the Random Forest v2.1 classifier is trained primarily on structured domain-engineered profiles (with an optional CSV fine-tuning cell) rather than a large multi-year residential packet capture corpus. Finally, although core LAN discovery and port auditing run with zero Location permission, Android OS policy still requires optional Location permission solely to reveal the connected Wi-Fi SSID name and nearby AP channel interference list.

## 1.7 Methodology Overview

This project followed an Iterative Agile-Waterfall lifecycle across FYP 1 and FYP 2. FYP 1 completed literature synthesis, requirement specification, conceptual modelling, and desktop prototype verification. FYP 2 was then executed in four incremental engineering phases: Phase A focused on core engine hardening, non-root discovery, and debiased AI v2.1 training; Phase B handled production package migration, Play Store compliance, atomic per-network persistence, and R8 CI/CD; Phase C delivered the three-tab Family UX redesign, bilingual localisation, privacy-redacted reports, and small-screen accessibility verification; and Phase D added Wi-Fi encryption/channel analysis, the Guest Wi-Fi QR card, the 274-entry OUI registry with a Private MAC badge, and native Android sharing. Automated regression testing and cross-verification closed every phase.

## 1.8 Summary

This chapter introduced the growing security blind spot inside modern smart-home Wi-Fi networks, outlined the usability, privacy, and non-root Android barriers that motivated *Wi-Fi Security Guardian*, and established the project's objectives, deliverables, scope, and limitations. Chapter 2 reviews the academic literature, networking primitives, on-device machine learning approaches, and competing tools that underpin the system design.

---

# Chapter 2: Literature Review

## 2.1 Overview

Modern residences routinely integrate 20 to 30 heterogeneous connected devices spanning routers, smart televisions, voice assistants, wireless printers, IP cameras, and smartphones (Chakraborty et al., 2023). Because manufacturers compete aggressively on price and convenience, embedded firmware frequently lacks hardened defaults, encrypted local management, or sustained update lifecycles (Siwakoti et al., 2023; Zhou et al., 2021). This chapter reviews four technical areas supporting *Wi-Fi Security Guardian*: core LAN discovery and non-root mobile liveness techniques, common smart-home IoT vulnerabilities, lightweight on-device machine learning for anomaly profiling, and a comparative evaluation of existing professional and consumer auditing tools.

## 2.2 Core Network Discovery and Auditing Concepts

### 2.2.1 Address Resolution Protocol (ARP) and Non-Root Mobile Liveness Detection

At OSI Layer 2, the Address Resolution Protocol (ARP) maps 32-bit IPv4 addresses to 48-bit physical MAC addresses inside a local broadcast domain (Majumdar et al., 2021). In traditional desktop environments with elevated privileges, broadcasting ARP requests across a `/24` subnet offers two well-documented advantages over ICMP ping sweeps: lower packet-processing latency and immunity to host firewalls that silently drop ICMP Echo requests, since any host wishing to communicate on Ethernet or Wi-Fi must resolve ARP (Angel et al., 2025; Cruz et al., 2023).

However, translating ARP-based discovery to modern consumer smartphones introduces a major operating-system restriction. Starting with Android 10 and enforced strictly across Android 11 to Android 15 via SELinux policies, unprivileged applications are forbidden from opening raw `AF_PACKET` sockets or reading `/proc/net/arp`. Consequently, mobile scanners that rely solely on TCP connect probes miss firewalled Windows laptops and silent mobile phones that drop SYN packets without replying. Recent work on hybrid IoT discovery highlights combining passive broadcast listeners with kernel-assisted active probing (Hayat et al., 2025; Sun, 2022). On unprivileged Android devices, issuing a paced TCP connection attempt and distinguishing an early kernel `NoRouteToHostException` (`EHOSTUNREACH` after failed kernel ARP retries at roughly 3 seconds) from a `SocketTimeoutException` (indicating the host answered kernel Layer-2 ARP and then dropped the TCP SYN at its firewall) enables non-root stealth host discovery without violating Android sandboxing.

### 2.2.2 Non-Intrusive Port Probing and Service Banner Inspection

Port scanning evaluates which TCP or UDP service endpoints (ports 0 to 65,535) are listening on a target host, classifying responses as open (handshake completed), closed (TCP `RST` received), or filtered (silently dropped until timeout) (Angel et al., 2025; Cruz et al., 2023). Notably, receiving an active TCP `RST` (`ECONNREFUSED`) on a closed port still confirms host liveness even when a device exposes zero open services.

Scanning all 65,535 ports on every smart-home device is impractical and risky: low-power microcontrollers in smart bulbs and IP cameras have small TCP backlog queues and can freeze or reboot under aggressive bursts (Hayat et al., 2025). Targeting a curated catalogue of high-risk IoT, surveillance, database, and administrative ports cuts audit duration to seconds while preserving service availability (Zhao et al., 2021). Short, bounded protocol banner reads on open services such as FTP, SSH, HTTP, and RTSP further assist in verifying service exposure without performing intrusive exploitation.

### 2.2.3 MAC OUI Lookup and Privacy-Randomised MAC Addresses

Raw IP addresses provide little meaning to non-technical family members; translating hardware identifiers into recognisable vendor labels directly supports user situational awareness (Ho, 2021; Jaigirdar et al., 2023). In standard IEEE 802 addressing, the first 24 bits (three octets) of a 48-bit MAC address form the Organizationally Unique Identifier (OUI) assigned by the IEEE Registration Authority to a specific manufacturer (for example, `1C:61:FB` for TP-Link Technologies or `30:F9:47` for FiberHome Unifi routers) (Babenko et al., 2025; Khan et al., 2021).

An important factor often overlooked by older scanners is **MAC address randomisation**. Modern iOS (iOS 14+) and Android (Android 10+) handsets generate per-network random MAC addresses by setting the IEEE Locally Administered (U/L) bit (`firstByte & 0x02 != 0`) to prevent Wi-Fi tracking. If a scanner blindly treats a randomised MAC as an "unknown vendor" or alerts the user to an "unidentified intruder", homeowners experience unnecessary false alarms. Accurately testing the U/L bit before OUI lookup, and explaining randomised privacy addresses in plain language, is essential for consumer usability.

### 2.2.4 Local Service Discovery Protocols (mDNS, SSDP/UPnP, NetBIOS, IoT Broadcasts)

Because Android restricts ARP MAC visibility and mobile devices hide hostnames, reliable home device identification requires multi-protocol local discovery. Multicast DNS (mDNS / Bonjour, RFC 6762) over `224.0.0.251:5353` allows Apple devices, Google Cast players, smart printers, and Matter accessories to announce human-readable friendly names and model attributes (`fn`, `md`, `ty`) (Cheshire & Krochmal, 2013). Simple Service Discovery Protocol (SSDP) over `239.255.255.250:1900` reveals UPnP XML descriptions containing `<friendlyName>` and `<manufacturer>` for smart TVs and routers. Windows workstations answer NetBIOS Node Status (`UDP:137`) and WS-Discovery (`UDP:3702`), while residential routers often serve local DHCP lease names via direct DNS-PTR (`gateway:53`) even when a smartphone uses encrypted Private DNS. Complementing these with vendor-specific local IoT broadcasts (Xiaomi miIO `UDP:54321`, TP-Link Kasa `UDP:9999`, Tapo `UDP:20002`, WiZ `UDP:38899`, and CoAP `UDP:5683`, RFC 7252) significantly improves residential device visibility (Shelby et al., 2014; Stolojescu-Crisan et al., 2021).

## 2.3 Common Smart-Home IoT Vulnerabilities and Threat Landscape

Academic surveys consistently identify five recurring vulnerability classes in residential IoT deployments (Khan et al., 2021; OWASP, 2018; Siwakoti et al., 2023):

1. **Insecure Legacy Administrative Services:** Telnet (TCP 23 and alternate IoT backdoor TCP 2323) transmits credentials and shell commands in cleartext. The Mirai botnet infected over 600,000 residential IoT devices primarily by probing exposed Telnet ports with a dictionary of 61 factory-default credentials (Gallopeni et al., 2020). Plaintext HTTP router and camera portals (TCP 80, 8080, 8888) and FTP (TCP 21) remain similarly vulnerable to local eavesdropping (Zhao et al., 2021).
2. **Unencrypted IoT and Surveillance Streams:** Smart-home telemetry brokers running MQTT (TCP 1883) without TLS and CoAP endpoints (UDP 5683) without DTLS expose sensor readings and control commands across the LAN (Chakraborty et al., 2023; Siwakoti et al., 2023). Likewise, consumer IP cameras and NVRs frequently expose unauthenticated RTSP (554/8554), MJPEG (8081), Hikvision (8000), or Dahua DVR (37777) ports, raising severe household privacy risks.
3. **Weak Defaults, Unauthenticated Databases, and UPnP Exposure:** Khan et al. (2021) reported that roughly 60% of surveyed consumer IoT appliances operated with unchanged default administrative credentials. Meanwhile, router Universal Plug and Play (UPnP, UDP 1900) enables malware or compromised IoT gadgets to punch inbound NAT port forwards automatically, and accidentally exposed Redis (6379), MongoDB (27017), or SMB (445) services allow rapid LAN compromise (Alotaibi & Vassilakis, 2021).
4. **Weak Wireless Encryption and DNS Hijacking:** Residential Wi-Fi security begins at the radio and gateway layer. Legacy WEP and open wireless networks permit passive decryption and neighbour piggybacking, whereas WPA2-AES and WPA3-SAE resist offline dictionary attacks. Compromised routers can also modify DHCP DNS settings to hijack NXDOMAIN lookups toward phishing servers, which can be tested cleanly using reserved RFC 2606 `.invalid` domains (Eastlake & Panitz, 1999).
5. **Human Awareness Gap and Remediation Friction:** Meta-analytic evidence demonstrates that security alerts fail to change end-user behaviour unless risks are communicated in non-technical language paired with concrete, low-effort corrective actions (Prümmer et al., 2025).

## 2.4 On-Device Machine Learning for Home IoT Anomaly Detection

Deterministic port-penalty rules excel at transparent compliance checking, but static rules alone struggle when subtle combinations of exposed services deviate from a device's expected household role, such as a workstation exposing an unauthenticated Redis cache (port 6379) alongside benign AirPlay ports, or a single-port Mirai Telnet backdoor (port 2323) on an unknown gadget. Behavioural device profiling and machine learning have become useful complements to rule-based auditing (Al-Garadi et al., 2020; Kostas et al., 2022).

In Kostas et al. (2022), *IoTDevID* showed that tree-based classifiers trained on compact packet and protocol features identify IoT behaviour reliably with minimal computational cost. Random Forest ensembles (Breiman, 2001), trained with standard open-source libraries such as scikit-learn (Pedregosa et al., 2011), are particularly attractive for standalone mobile security tools for three reasons: (1) inference requires only deterministic threshold comparisons without requiring heavy native neural-network runtimes, keeping serialised models under 25 KB; (2) tree-path traversal enables transparent feature-level explanations so homeowners understand *why* a device was flagged; and (3) unlike Large Language Model vulnerability tools such as ChatNVD or SecureFalcon (Chopra et al., 2026; Ferrag et al., 2025) that demand gigabytes of memory or external cloud APIs, a compact JSON Random Forest executes in under 1 millisecond completely offline on any Android handset.

At the same time, applied ML security research warns against **shortcut learning** in synthetic or imbalanced datasets, where a classifier memorises incidental correlates such as low latency or the presence of a media port rather than true security exposure. Careful dataset debiasing, equalised latency distributions across classes, and explicit adversarial stress testing (such as verifying a MacBook running both benign AirPlay and critical Redis) are therefore mandatory before deploying an on-device model.

## 2.5 Existing Tools and Related Work

### 2.5.1 Nmap

Nmap is the industry-standard open-source network scanner supporting host discovery, TCP/UDP port scanning, OS fingerprinting, and the Nmap Scripting Engine (Cruz et al., 2023). Although well suited to penetration testers, Nmap is poorly suited for homeowners: effective usage requires memorising CLI syntax (such as `nmap -sS -sV -O 192.168.1.0/24`), administrative privileges for raw SYN/ARP probes, and technical training to interpret raw port tables. Aggressive scans can also crash fragile consumer IoT hardware, and Nmap produces neither a plain-language health score nor guided remediation steps.

### 2.5.2 Wireshark

Wireshark is a deep-packet inspection protocol analyser featuring over 3,000 protocol dissectors (Angel et al., 2025). However, it operates purely passively, requiring monitor-mode Wi-Fi hardware or managed switch port mirroring to inspect traffic from other household devices. Its dense packet stream overwhelms non-experts and provides no automated vulnerability scoring, stranger alerting, or consumer remediation guidance.

### 2.5.3 Shodan

Shodan indexes public Internet banners globally to expose misconfigured routers and cameras (Babenko et al., 2025). Because residential ISPs isolate home devices behind Network Address Translation (NAT) on a single public IPv4 address, Shodan cannot inspect internal RFC 1918 LAN topologies, local camera streams, or unauthorised devices sharing the household Wi-Fi.

### 2.5.4 Consumer Mobile Scanners (Fing and Ubiquiti WiFiman)

On mobile platforms, **Fing** offers broad consumer device fingerprinting and presence alerts, yet locks core security auditing, continuous monitoring, and automated intrusion checks behind recurring subscriptions (approximately RM 15–30/month) while requiring user accounts and uploading home network inventories to cloud servers. **Ubiquiti WiFiman** delivers a clean, free mobile experience for Wi-Fi signal strength and channel interference analysis, but focuses on RF throughput troubleshooting rather than IoT vulnerability auditing, privacy-camera detection, or explainable risk scoring, with advanced features tied to proprietary UniFi hardware.

## 2.6 Comparative Analysis of Existing Solutions

Table 2.1 summarises the functional, privacy, and usability trade-offs between established security tools and the completed *Wi-Fi Security Guardian* application.

*Table 2.1: Comparative Analysis of Existing Network Auditing Tools*

| Parameter | Nmap | Wireshark | Shodan | Fing (Mobile) | Ubiquiti WiFiman | Wi-Fi Security Guardian (This Project) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Target Audience** | Security Professionals | Network Engineers | Security Researchers | General Consumers | Wi-Fi Enthusiasts | Everyday Families & Power Users (Dual Mode) |
| **Platform & Interface** | Desktop CLI | Complex Desktop GUI | Web Search Portal | Mobile / Desktop App | Mobile App | Standalone Android Mobile App (3-Tab + Expert HUD) |
| **Root / Admin Needed** | Yes (SYN / ARP) | Yes (Capture Driver) | No (External) | No | No | No (Zero-Root Kernel L2 ARP Oracle & NSD) |
| **LAN Visibility** | Configurable Subnet | Broadcast Domain | Public IPs Only (Behind NAT Blind) | Private LAN | Private LAN & RF | Private LAN (`/24` & `/22` Mesh) + RF Channels |
| **Cloud / Privacy Model** | Local | Local | Cloud Index | Mandatory Cloud & Account | Partially Local / UniFi Cloud | 100% Offline Local (Zero Cloud Upload) |
| **Risk Scoring & AI** | Manual Only | None | CVE Tags Only | Basic Paid Alerts | None | 0–100 Score (5-Tier + Caps) + 20.8 KB On-Device XAI |
| **Remediation Guidance** | None | None | None | Limited Generic Tips | None | Bilingual Step-by-Step Checklists + Offline Q&A |
| **End-User Usability** | Low (High CLI Barrier) | Low (Protocol Barrier) | Moderate | High (Paywalled) | High (RF Only) | High (Low Barrier, Free, Bilingual EN/中文) |

*(Note: Compared with the FYP 1 interim table, Table 2.1 corrects the inverted "Usability" label from FYP 1 (where "Low" denoted a low barrier) and extends the comparison to commercial mobile benchmarks Fing and WiFiman.)*

## 2.7 Research Gap

Synthesising the literature and tool benchmark exposes four main gaps addressed by this project. First, existing open-source scanners provide raw telemetry without translating port exposures into understandable household risk scores and guided checklists, leaving everyday users unable to act on technical findings (Cruz et al., 2023; Prümmer et al., 2025). Second, existing easy-to-use mobile applications monetise household network visibility through recurring paywalls and cloud telemetry, whereas zero-trust consumer defence requires keeping private home topology strictly on-device (Dhar & Bose, 2020).

A third gap stems from Android 11–15 security sandboxing, which breaks conventional ARP table reads and causes simple mobile scanners to miss firewalled PCs, sleeping smartphones, and `/22` mesh clients. Finally, pure rule engines miss cross-port anomalies, while opaque cloud ML models threaten privacy and suffer from shortcut learning; a compact, debiased, explainable on-device ensemble addresses both limitations.

## 2.8 Summary

This chapter reviewed LAN discovery protocols, non-root Android visibility constraints, residential IoT vulnerabilities, lightweight explainable on-device machine learning, and competing tools. The identified gaps directly drive the system requirements, architectural evolution, and five-stage scanning framework detailed in Chapter 3.

---

# Chapter 3: System Requirements and Conceptual Framework

## 3.1 Overview

This chapter translates the research gaps from Chapter 2 into formal functional, non-functional, hardware, and software specifications. It also documents the architectural evolution from the FYP 1 Python desktop prototype to the completed FYP 2 standalone mobile application, presents the four-tier hybrid mobile framework and five-stage discovery pipeline, defines the anti-dilution security scoring model, and explains the iterative development methodology used across both trimesters.

## 3.2 Evolution from FYP 1 Desktop Prototype to FYP 2 Mobile Application

In FYP 1, a functional proof-of-concept was implemented in Python using Scapy and Tkinter, verifying active ARP discovery, 18-port TCP probing, deterministic 0–100 scoring, and TXT/HTML reporting on a desktop workstation. However, evaluating that prototype against real homeowner behaviour revealed three practical adoption barriers: (1) everyday families rarely install Python, Npcap packet drivers, or run elevated desktop utilities just to check their home Wi-Fi; (2) homeowners naturally expect to check Wi-Fi safety, camera privacy, and guest access directly from their smartphone; and (3) extending the prototype to passive anomaly detection and background stranger monitoring is far more practical on an always-carried Android handset.

Consequently, FYP 2 preserved the proven four-tier architectural separation, five-tier 0–100 scoring philosophy, and OWASP IoT alignment from FYP 1, while re-implementing and substantially expanding the platform into *Wi-Fi Security Guardian* (`com.ivan.wifi_guardian_app`) using Flutter/Dart paired with a native Kotlin Android networking layer. Rather than attempting raw `AF_PACKET` sniffing (impossible without root on Android 11–15), the planned FYP 1 passive-analysis and ML milestones were realised cleanly through multi-protocol passive/multicast listening (`mDNS`, `SSDP`, `NsdManager`, passive Tuya broadcasts), a non-root Kernel L2 ARP timing oracle, a 32-tree on-device Random Forest v2.1 classifier, and an Android `JobScheduler` background watchdog.

## 3.3 Functional Requirements

Table 3.1 lists the complete functional requirements specification, retaining and expanding the original FYP 1 requirements (`FR-01` to `FR-12`) with four new FYP 2 capabilities (`FR-13` to `FR-16`).

*Table 3.1: Functional Requirements Specification (FR-01 to FR-16)*

| ID | Priority | Module | Functional Requirement Description |
| :--- | :--- | :--- | :--- |
| **FR-01** | Critical | Network Discovery | Discover active devices across private IPv4 `/24` routers and `/22` mesh subnets without root privileges using multi-protocol broadcasts, ICMP/UDP wake sweeps, and a Kernel L2 ARP timing oracle. |
| **FR-02** | Critical | Identity & OUI | Resolve device hostnames via six local protocols (DNS-PTR, mDNS/NSD, SSDP/UPnP, NetBIOS, Chromecast Eureka, HTTP/TLS) and match hardware MAC prefixes against a local 274-entry universal IEEE OUI registry while detecting randomised Privacy MACs. |
| **FR-03** | Critical | Security Auditor | Audit each discovered host against 33 actively monitored TCP/UDP service ports (30 TCP probes + 3 Phase-0 UDP ports) and grab bounded service banners on key ports. |
| **FR-04** | Critical | Scoring Engine | Calculate a deterministic 0–100 security health score per device and for the overall network, enforcing anti-dilution severity ceilings (`<= 69` Critical, `<= 84` High). |
| **FR-05** | Critical | Scoring Engine | Classify both individual devices and the overall home network into five intuitive risk tiers: EXCELLENT (90–100), GOOD (75–89), FAIR (60–74), POOR (40–59), and CRITICAL (0–39). |
| **FR-06** | High | Remediation UI | Present plain-language risk explanations, family analogies, interactive per-step fix checklists, one-tap Re-Check verification, and an offline per-device Q&A assistant in English and Chinese. |
| **FR-07** | Critical | Mobile UI | Provide a three-tab Family interface (`Home`, `Devices`, `Protect`) for everyday users plus a toggleable Expert Technical HUD with custom port sweep, Ping/Jitter test, and engine tuning. |
| **FR-08** | High | Device Management | Allow searching by name, IP, brand, MAC, or port, streamlined risk/category filtering, custom family device renaming, and explicit Trusted Family whitelisting isolated per Wi-Fi network. |
| **FR-09** | High | AI Anomaly Engine | Execute an offline 32-tree on-device Random Forest classifier blended with seven behavioural rule baselines to flag anomalous port-role combinations with top-three explainable risk drivers. |
| **FR-10** | High | Report Exporter | Export bilingual audit reports in four formats (Markdown, standalone HTML, JSON v2.1, RFC 4180 CSV) with an optional Privacy Redaction Mode and native Android Share Sheet integration. |
| **FR-11** | High | Camera Privacy | Provide a dedicated Camera and Privacy Sniffer probing surveillance ports (`554, 8554, 8000, 37777, 1935, 8081`) with one-finding-per-host deduplication and non-camera PC false-positive filtering. |
| **FR-12** | High | Async Concurrency | Run all multi-stage network sweeps asynchronously with a real-time five-stage weighted progress bar, live smoothed ETA countdown, and safe mid-scan cancellation preserving discovered hosts. |
| **FR-13** | High | Gateway & DNS | Perform read-only gateway HTTPS admin portal verification (with same-host redirect protection) and RFC 2606 `.invalid` NXDOMAIN DNS-hijack self-checks supporting IPv4 and IPv6 resolvers. |
| **FR-14** | High | Anti-Piggybacking | Track per-network baselines to alert on newly joined untrusted devices and MAC-change spoofing, supported by an optional native Android `JobScheduler` background watchdog. |
| **FR-15** | High | Wi-Fi Radio Health | Evaluate connected Wi-Fi encryption strength (`WPA3`, `WPA2`, `WEP`, `OPEN`) and analyse nearby 2.4/5/6 GHz AP channel congestion to recommend the cleanest wireless channel. |
| **FR-16** | Medium | Guest Isolation | Generate a standards-compliant offline ZXing Guest Wi-Fi QR card with a local CSPRNG 12-character password generator and plain-language IoT isolation guidance. |

## 3.4 Non-Functional Requirements

Table 3.2 defines the quality attributes governing usability, performance, privacy, security, reliability, and maintainability.

*Table 3.2: Non-Functional Requirements Specification (NFR-01 to NFR-10)*

| ID | Category | Non-Functional Requirement Description |
| :--- | :--- | :--- |
| **NFR-01** | Usability | Core home scanning requires a single tap with zero CLI interaction, zero technical jargon in Family Mode, and full English/Chinese switching. |
| **NFR-02** | Accessibility | All core screens and bottom sheets render with zero `RenderFlex` overflow on narrow 360 × 640 dp screens at 1.5× system font scaling, with 48 dp accessible controls. |
| **NFR-03** | Performance | Complete multi-stage `/24` residential Wi-Fi discovery and security auditing finishes within 30 seconds (target `< 15–26` seconds on typical home Wi-Fi) without blocking UI rendering. |
| **NFR-04** | Non-Intrusiveness | Active sweeps pace ICMP (4 ms) and ARP stealth probes (13 ms) within Wi-Fi DTIM limits and avoid crashing resource-constrained smart-home devices. |
| **NFR-05** | Privacy | 100% offline local execution with zero cloud endpoints, zero GPS reading, `android:allowBackup="false"`, and Privacy Mode report redaction. |
| **NFR-06** | Security | Enforce strict post-DNS RFC 1918 local-only targeting across diagnostic tools, CSV formula/Markdown XSS sanitisation, and Play-compliant pre-prompt permission rationales. |
| **NFR-07** | Reliability | Persist settings and per-network history atomically (`.tmp` write then rename) with graceful recovery from corrupt JSON, network drop-outs, and scan cancellations. |
| **NFR-08** | Zero-Root Portability | Operate reliably across unprivileged Android 5.0–15 (API 21–35) devices with clean Dart fallbacks for non-Android automated testing. |
| **NFR-09** | Footprint | Bundle the entire on-device Random Forest AI model in under 30 KB (actual: 20.8 KB) and minimise third-party runtime dependencies (3 external Dart packages total). |
| **NFR-10** | Maintainability | Separate data models, networking, AI, scoring, and UI cleanly with automated CI static analysis (`flutter analyze`) and regression testing (`flutter test`) on every commit. |

## 3.5 System Requirements

### 3.5.1 Hardware and Testbed Requirements

Table 3.3 summarises the minimum and recommended consumer handset and development/testbed hardware specifications.

*Table 3.3: Hardware and Testbed Requirements*

| Component | Target End-User Device (Android) | Development & Verification Workstation |
| :--- | :--- | :--- |
| **Processor / RAM** | ARM64/ARMv7 smartphone, >= 2 GB RAM (4 GB recommended) | Quad-core x64 CPU (Intel i5/Ryzen 5+), >= 8 GB RAM |
| **Storage** | >= 80 MB free storage (APK ~23 MB + local JSON logs) | >= 10 GB free SSD (Flutter SDK, Android SDK, Gradle cache) |
| **Network Interface** | 802.11n/ac/ax (Wi-Fi 4/5/6, 2.4/5/6 GHz) | Dual-band residential Wi-Fi router (e.g., TM Unifi / TP-Link) |
| **Privileges** | Standard unprivileged user (No Root required) | Standard user with Git and CI access |
| **Testbed Devices** | Mixed residential LAN (router, smart TV, Xiaomi IoT, Windows PC, phones) + 8-device sandbox Demo | Google Colab cloud runtime (Python 3 / scikit-learn) for ML training |

### 3.5.2 Software and Dependency Requirements

To minimise supply-chain risk and binary bloat, *Wi-Fi Security Guardian* restricts third-party runtime packages to three focused libraries while handling LAN probing, Wi-Fi spectrum analysis, background scheduling, and Android sharing natively in Kotlin. Table 3.4 details the complete software stack.

*Table 3.4: Software Stack and Runtime Dependencies*

| Layer / Component | Technology / Package | Exact Version | Purpose |
| :--- | :--- | :--- | :--- |
| **Mobile Framework** | Flutter SDK / Dart SDK | Flutter 3.22.x / Dart >=3.0.0 <4.0.0 | Cross-platform Material 3 UI and async network services |
| **Native Android Layer** | Kotlin (Android SDK API 21–35) | Java 17 / `minSdk 21`, `compileSdk 34` | Non-root ICMP/UDP/ARP oracle, NSD, Wi-Fi radio, Watchdog, Share |
| **Runtime Package 1** | `network_info_plus` | `^5.0.1` | Fallback Wi-Fi SSID/IP/gateway/submask retrieval |
| **Runtime Package 2** | `permission_handler` | `^11.3.1` | Optional Location (SSID/channel) and Notification permission prompts |
| **Runtime Package 3** | `qr_flutter` | `^4.1.0` | Offline standards-compliant ZXing Guest Wi-Fi QR rendering |
| **Dev & QA Packages** | `flutter_test`, `flutter_lints`, `flutter_launcher_icons` | SDK / `^3.0.0` / `^0.14.1` | Automated unit/widget tests, linting, adaptive icon generation |
| **ML Training Stack** | Google Colab, Python 3, NumPy, scikit-learn, Matplotlib | Standard Colab runtime | Debiased v2.1 dataset generation, 32-tree RF training, 300 DPI charts |
| **CI/CD Pipeline** | GitHub Actions (`ubuntu-latest`) | `actions/checkout@v4`, `setup-java@v5`, `flutter-action@v2` | Automated analysis, tests, Pillow icon prep, APK/AAB + SHA-256 release |

## 3.6 Data Collection and Analysis Methodology

The system gathers exclusively local, ephemeral network telemetry during an authorised user-initiated scan in two coordinated phases:

1. **Asset Discovery and Enrichment:** Passive multicast/broadcast responses, unprivileged ICMP/UDP liveness replies, Kernel L2 ARP timing outcomes, and six unicast naming protocols populate an in-memory inventory (`List<DiscoveredDevice>`) containing IP, optional MAC, cleaned hostname, OUI/heuristic vendor, inferred hardware category (8 roles), and response latency.
2. **Dual-Engine Risk Analysis:** Open TCP/UDP ports are evaluated first by the deterministic `VulnerabilityDatabase` and `SecurityScoringService` for repeatable, auditable 0–100 scoring, and second by `LocalAiForest` (18-feature Random Forest v2.1) blended with seven rule-based profiles in `AnomalyDetectionService` to catch subtle cross-port or role-mismatch exposures.

No packet payloads, passwords, or device lists ever leave the device. When the user exits the app, only compact per-network metadata (aliases, trusted flags, checklist progress, and historical summary scores capped at 50 entries) is stored inside Android's private `Context.getFilesDir()`.

## 3.7 Conceptual Framework and Four-Tier Hybrid Architecture

Preserving the clean four-tier separation introduced in FYP 1 while adapting it for zero-root Android execution, Figure 3.1 illustrates the production hybrid mobile architecture.

```mermaid
flowchart TB
    subgraph T1["Tier 1: Presentation Layer (Flutter Material 3 — 16 UI Files)"]
        FAM["3-Tab Family UX<br/>(Home / Devices / Protect)"]
        EXP["Expert Technical HUD<br/>(Port Sweep, Ping/Jitter, Data Grid)"]
        SUB["Dedicated Feature Screens<br/>(Device Detail, Wi-Fi Health, Guest QR,<br/>Camera Sniffer, AI Anomalies, Summary)"]
    end

    subgraph T2["Tier 2: Processing Engine Layer (16 Dart Services + Kotlin Native Bridge)"]
        DISC["ScannerService & LanIdentityService<br/>(5-Stage Pipeline + 6 Protocols + CIDR /22)"]
        SEC["SecurityScoringService, VulnerabilityDatabase,<br/>GatewaySecurityService & HiddenCameraService"]
        AI["LocalAiForest (32-Tree RF v2.1, 20.8 KB)<br/>& AnomalyDetectionService (Blended XAI)"]
        RADIO["WifiRadioService & GuestWifiQrPayload<br/>(WPA3/Channels + ZXing QR)"]
        NAT["AndroidLanBridge <-> MainActivity.kt (12 Methods)<br/>(MulticastLock, NSD, ICMP/UDP, L2 ARP Oracle,<br/>Spectrum Scan, Share Sheet) + WifiWatchdogJobService"]
    end

    subgraph T3["Tier 3: Local Storage & Knowledge Layer (100% Offline)"]
        MODEL["Bundled Assets<br/>(iot_ai_forest.json 20.8 KB, 274 OUI Registry,<br/>29-Port Bilingual Vulnerability DB)"]
        STORE["AppStoragePaths (Context.getFilesDir())<br/>Atomic .tmp->rename JSON<br/>(guardian_history.json v2 per-network buckets,<br/>guardian_settings.json)"]
    end

    subgraph T4["Tier 4: Output & Sharing Layer"]
        REP["ReportExportService & ReportModal<br/>(EN/中文 + Privacy Redaction: MD, HTML, JSON, CSV)"]
        SHARE["Native Android Intent.ACTION_SEND Share Sheet<br/>& Local Watchdog Notifications"]
    end

    T1 --> T2
    DISC <--> NAT
    RADIO <--> NAT
    T2 <--> T3
    T2 --> T4
```

*Figure 3.1: Four-Tier Hybrid Mobile System Architecture*

### 3.7.1 Presentation Layer (Flutter Material 3 UI)
The presentation layer separates everyday consumer guidance from power-user diagnostics via a single live toggle (`AppSettingsService`). Family Mode adopts a Warm Mocha (`#6D4C41`) and Cream (`#FAF8F5`) palette defined centrally in `AppTheme` across a three-tab `NavigationBar` (`Home`, `Devices`, `Protect`), avoiding intimidating terminal visuals. Expert Mode reveals an espresso Technical HUD exposing custom port sweeps, Ping/Jitter analysis, engine timeouts, and a sortable subnet data grid.

### 3.7.2 Processing Engine Layer (Dart Services and Kotlin Native Bridge)
Business logic resides in 16 pure-Dart services communicating with `MainActivity.kt` through a single `MethodChannel` (`wifi_guardian/lan`). This split allows protocol parsers, scoring formulas, OUI lookup, AI inference, and report formatting to be verified rapidly on headless CI runners via `flutter test`, while delegating OS-privileged operations (Wi-Fi `MulticastLock`, `TRANSPORT_WIFI` binding, unprivileged `IPPROTO_ICMP`, L2 ARP timing, `NsdManager`, `WifiManager.scanResults`, `JobScheduler`, and `Intent.ACTION_SEND`) to native Kotlin.

### 3.7.3 Local Storage and Knowledge Layer
Static security intelligence is bundled directly inside the APK/AAB: the 20.8 KB `iot_ai_forest.json` Random Forest model, 274 universal IEEE OUI prefixes, and 29 bilingual vulnerability records. Dynamic user state (custom device names, trusted whitelists, fix-step checkboxes, scan baselines, and audit history) is isolated per Wi-Fi network (`networkKey = "<ssid>|<cidr>"`) inside Android's private app storage using serialised atomic `.tmp -> rename` writes.

### 3.7.4 Output and Sharing Layer
`ReportExportService` and `ReportModal` transform any `NetworkAuditResult` into four bilingual formats (Markdown, self-contained inline-CSS HTML, JSON v2.1, and formula-safe RFC 4180 CSV). Users can enable Privacy Mode to redact the SSID, mask the last three MAC octets (`AA:BB:CC:**:**:**`), and hide personal family labels before copying or invoking Android's native Share Sheet.

## 3.8 End-to-End Five-Stage Discovery and Audit Pipeline

Figure 3.2 illustrates the real-time five-stage pipeline executed during a residential Wi-Fi checkup, showing how weighted progress feeds the live ETA countdown while ensuring silent and firewalled devices are uncovered safely.

```mermaid
flowchart LR
    S1["Stage 1 (3–8%)<br/>Multicast & IoT Broadcasts<br/>2-Wave mDNS, SSDP/UPnP,<br/>NsdManager, miIO/Kasa/Tapo/<br/>WiZ/WSD/NetBIOS/CoAP/Tuya<br/>+ Phase-0 UDP Ports"] --> S2["Stage 2 (8–18%)<br/>Native Fast ICMP & UDP<br/>72-Thread Kotlin Pool,<br/>4 ms Pacing, IPPROTO_ICMP<br/>+ UDP :33434 Unreachable"]
    S2 --> S3["Stage 3 (18–52%)<br/>Active Subnet Sweep<br/>5–10 Host Batches,<br/>2-Port ARP Primer +<br/>10 Wake Ports + TCP RST"]
    S3 --> S4["Stage 4 (52–86%)<br/>Kernel L2 ARP Oracle<br/>Remaining Quiet IPs,<br/>13 ms DTIM-Safe Pacing,<br/>3650 ms Timeout vs EHOSTUNREACH<br/>+ Proxy-ARP Guard"]
    S4 --> S5["Stage 5 (86–100%)<br/>Audit, Naming & AI<br/>30 TCP + 3 UDP Ports,<br/>6-Protocol Naming + 274 OUI,<br/>0–100 Score + RF v2.1 XAI<br/>-> Visual Checkup Summary"]
```

*Figure 3.2: End-to-End Five-Stage Non-Root Discovery and Audit Pipeline*

## 3.9 Security Scoring Algorithm and Anti-Dilution Ceilings

Each device begins with a base hygiene score of `100`. Every detected penalty-bearing vulnerability deducts its severity-calibrated penalty (`-35` for Telnet/Mirai, `-30` for unauthenticated Redis/MongoDB/Dahua DVR, `-25` for FTP, `-20` for HTTP/TFTP/UPnP/SNMP/VNC/databases/Hikvision, `-15` for SMB/MQTT/RDP/CoAP/HTTP-Alt/RTMP/MJPEG/RTSP-Alt, `-10` for RTSP/JetDirect RAW, and `-5` for mDNS/Tuya LAN), clamped to `[0, 100]`. Encrypted services (`22` SSH and `443` HTTPS) carry `0` penalty so secure administration is never penalised.

At the household network level, FYP 2 resolved an important mathematical flaw present in simple arithmetic averaging: in a 20-device household where 19 devices score `100` and one smart camera exposes a Critical Telnet backdoor (`score = 65`), a naive mean yields `98/100 (EXCELLENT)`, falsely reassuring the homeowner. `SecurityScoringService.evaluateNetworkHealth()` prevents such dilution through three steps:

1. Compute the mean score across all discovered devices.
2. Deduct `5` points per Critical device (up to `-15`) and `8` points if more than three untrusted unknown hosts exist.
3. Apply hard **anti-dilution severity ceilings**: if any device has a `CRITICAL` vulnerability, the network score is capped at **`<= 69` (`FAIR`)**; if no Critical issue exists but any device has a `HIGH` vulnerability, the network score is capped at **`<= 84` (`GOOD`)**.

Table 3.5 defines the resulting five-tier classification scale used consistently across the score gauge, device headers, summary page, and exported reports.

*Table 3.5: Deterministic Security Scoring Tiers*

| Score Range | Security Tier | Visual Colour Token | Household Interpretation |
| :---: | :---: | :--- | :--- |
| **90 – 100** | **EXCELLENT** | Safe Green (`#2D6A4F`) | Strong home Wi-Fi hygiene; no Critical or High exposures present. |
| **75 – 89** | **GOOD** | Good Sage (`#52796F`) | Generally safe with minor hardening suggestions (cannot contain Critical issues). |
| **60 – 74** | **FAIR** | Fair Honey (`#C88A2E`) | Noticeable risks present (maximum ceiling if any Critical exposure exists). |
| **40 – 59** | **POOR** | Warn Amber (`#D97706`) | Multiple active vulnerabilities requiring prompt user attention. |
| **0 – 39** | **CRITICAL** | Danger Red (`#C53030`) | Severe cleartext or backdoor exposures posing immediate compromise risk. |

## 3.10 Development Methodology

Continuing the Iterative Waterfall lifecycle adopted in FYP 1 and extending it into structured iterative delivery sprints in FYP 2, Figure 3.3 illustrates the end-to-end engineering progression. This hybrid model preserves clear academic milestone gates (requirements, design, implementation, testing, documentation) while permitting targeted feedback loops whenever real Android hardware or ML stress tests uncovered edge cases, such as DTIM packet drops, shortcut learning in AI v2.0, or 360 dp text-scaling overflows.

```mermaid
flowchart LR
    P1["1. FYP 1 Foundation<br/>Lit Review, Requirements,<br/>Python Desktop PoC"] --> P2["2. FYP 2 Mobile Architecture<br/>Flutter + Kotlin Bridge,<br/>5-Stage Non-Root Discovery"]
    P2 --> P3["3. Phase A & B Hardening<br/>AI v2.1 Debiasing, Score Caps,<br/>Atomic Storage, R8 CI/CD"]
    P3 --> P4["4. Phase C & D Expansion<br/>3-Tab Family UX, Bilingual Reports,<br/>Wi-Fi Channels, Guest QR, 274 OUI"]
    P4 --> P5["5. Verification & Closure<br/>7 Automated CI Suites, Live LAN,<br/>UAT & Final Report"]
    P3 -. "Stress-Test & CI Feedback" .-> P2
    P4 -. "360dp UX & Audit Feedback" .-> P3
    P5 -. "Regression Fixes" .-> P4
```

*Figure 3.3: Iterative Agile-Waterfall Development Methodology (FYP 1 to FYP 2)*

## 3.11 Summary

This chapter documented the evolution from the FYP 1 desktop prototype to the FYP 2 zero-root mobile architecture, defined 16 functional and 10 non-functional requirements, presented the four-tier hybrid framework and five-stage discovery pipeline, and formalised the anti-dilution scoring model. Chapter 4 translates these specifications into detailed UML diagrams, module responsibilities, storage schemas, and dual-mode UI designs.

---

# Chapter 4: System Design

## 4.1 System Overview and Modular Decomposition

To keep the codebase testable, maintainable, and strictly offline, the 18,985-line Dart codebase (`lib/`) and 957-line native Android layer (`android/`) are decomposed into cohesive modules with clear boundaries. Data models (`lib/models/`) hold immutable value structures (`DiscoveredDevice`, `PortInfo`, `SecurityVulnerability`, `NetworkAuditResult`), service classes (`lib/services/`) encapsulate pure networking, scoring, AI, and persistence logic, native Kotlin handles Android-specific kernel and system APIs, and UI screens (`lib/ui/`) consume service outputs without embedding raw socket logic. Table 4.1 maps the core production modules to their responsibilities and primary classes.

*Table 4.1: Mapping of Core Application Modules and Responsibilities*

| Subsystem | Source Files | Core Classes | Primary Responsibility |
| :--- | :--- | :--- | :--- |
| **Discovery & Identity** | `scanner_service.dart`, `lan_identity_service.dart`, `network_info_service.dart`, `vendor_lookup_service.dart` | `ScannerService`, `LanIdentityService`, `NetworkInfoService`, `VendorLookupService` | 5-stage non-root scan, 6 identity protocols, `/22` CIDR math, 274 OUI DB, Private MAC detection |
| **Native Android Bridge** | `android_lan_bridge.dart`, `MainActivity.kt`, `WifiWatchdogJobService.kt` | `AndroidLanBridge`, `MainActivity`, `WifiWatchdogJobService` | 12 MethodChannel APIs, MulticastLock, NSD, ICMP/UDP/ARP oracle, spectrum scan, Share Sheet, Watchdog |
| **Security & Gateway Audit** | `vulnerability_db.dart`, `security_scoring_service.dart`, `gateway_security_service.dart`, `hidden_camera_service.dart` | `VulnerabilityDatabase`, `SecurityScoringService`, `GatewaySecurityService`, `HiddenCameraService` | 29-port bilingual vuln DB, anti-dilution 0–100 scoring, HTTPS/DNS hijack check, camera sniffer |
| **On-Device Explainable AI** | `local_ai_service.dart`, `anomaly_detection_service.dart`, `assets/models/iot_ai_forest.json` | `LocalAiForest`, `AnomalyDetectionService` | 32-tree RF v2.1 inference, Leaf-Risk-Weighted Tree-Path XAI, 7 behavioural rule baselines |
| **Wi-Fi Radio & Guest QR** | `wifi_radio_service.dart`, `wifi_health_screen.dart`, `guest_wifi_qr_screen.dart` | `WifiRadioService`, `GuestWifiQrPayload` | WPA3/WPA2/WEP grading, 2.4/5/6 GHz channel congestion analysis, offline ZXing Guest QR |
| **Persistence & Reporting** | `app_settings_service.dart`, `history_service.dart`, `report_export_service.dart`, `report_modal.dart` | `AppStoragePaths`, `AppSettingsService`, `HistoryService`, `ReportExportService` | Atomic per-network v2 JSON storage, Demo isolation, 4-format bilingual privacy-redacted reports |
| **Presentation & UX** | `app_theme.dart`, `app_dialogs.dart`, `dashboard_screen.dart`, `expert_dashboard_view.dart` (+ 7 screens & 2 widgets) | `DashboardScreen`, `ExpertDashboardView`, `DeviceDetailScreen`, `ScanSummaryScreen` | 3-Tab Family UI, Expert HUD, bilingual toggle, guided checklists, offline Q&A |

## 4.2 Unified Modelling Language (UML) Design

### 4.2.1 Use Case Diagram and Specifications

Figure 4.1 illustrates the interaction between two human roles (**Home User** and **Expert User**) and the **Android OS Network & Job Subsystem** across ten core use cases (`UC1`–`UC10`), extending the eight FYP 1 use cases with Wi-Fi radio/Guest QR tools and background anti-piggybacking monitoring.

```mermaid
flowchart LR
    HU(("Home User"))
    EU(("Expert User"))
    OS(("Android OS<br/>Network & Job<br/>Subsystem"))

    subgraph SYS["Wi-Fi Security Guardian (Offline Mobile App)"]
        UC1(["UC1: Run 1-Tap Home Wi-Fi Checkup"])
        UC2(["UC2: View & Label Discovered Devices"])
        UC3(["UC3: Follow Guided Fix Steps & Re-Check"])
        UC4(["UC4: Inspect AI Anomalies & Camera Privacy"])
        UC5(["UC5: Check Wi-Fi Encryption, Channels & Gateway DNS"])
        UC6(["UC6: Generate Offline Guest Wi-Fi QR Card"])
        UC7(["UC7: Export & Share Privacy-Redacted Reports"])
        UC8(["UC8: Run Custom Port Sweep & Ping/Jitter"])
        UC9(["UC9: Execute Non-Root ICMP/ARP/NSD & Spectrum Scan"])
        UC10(["UC10: Schedule Periodic Background Watchdog"])
    end

    HU --> UC1
    HU --> UC2
    HU --> UC3
    HU --> UC4
    HU --> UC5
    HU --> UC6
    HU --> UC7
    EU --> UC1
    EU --> UC7
    EU --> UC8
    UC1 --> UC9
    UC5 --> UC9
    HU --> UC10
    UC10 --> OS
    UC9 --> OS
```

*Figure 4.1: Unified Modelling Language (UML) Use Case Diagram*

Table 4.2 summarises the actors, preconditions, and verified postconditions for each use case.

*Table 4.2: Use Case Specification Summary (UC1–UC10)*

| Use Case ID | Name | Primary Actor(s) | Precondition | Postcondition |
| :---: | :--- | :--- | :--- | :--- |
| **UC1** | Run 1-Tap Home Wi-Fi Checkup | Home / Expert User | Connected to authorised home Wi-Fi (or Demo Mode enabled) | All reachable LAN hosts discovered, scored (0–100), diffed against baseline, and summarised |
| **UC2** | View & Label Discovered Devices | Home User | At least one scan completed | Devices filtered/searched; custom aliases and Trusted flags saved to active network bucket |
| **UC3** | Follow Guided Fix Steps & Re-Check | Home User | Risky device selected in Device Detail | Fix steps persisted (or isolated in Demo), live single-host Re-Check recalculates score |
| **UC4** | Inspect AI Anomalies & Camera Privacy | Home User | Scan completed (or on-demand probe) | Blended RF v2.1 + rule anomalies with XAI drivers and deduplicated camera findings displayed |
| **UC5** | Check Wi-Fi Encryption, Channels & DNS | Home User | Active Wi-Fi connection (Location optional for channels) | WPA3/WPA2/WEP grade, cleanest RF channel, gateway HTTPS, and DNS hijack status displayed |
| **UC6** | Generate Offline Guest Wi-Fi QR Card | Home User | None (fully offline) | Scannable ZXing QR rendered locally with optional 12-char CSPRNG password |
| **UC7** | Export & Share Privacy-Redacted Reports | Home / Expert User | Completed audit result | Bilingual MD/HTML/JSON/CSV generated (optionally redacted) and copied or shared natively |
| **UC8** | Run Custom Port Sweep & Ping/Jitter | Expert User | Expert Mode enabled; valid RFC 1918 local target | Custom port banners or 15-packet latency/jitter stats computed without leaving local LAN |
| **UC9** | Execute Non-Root Discovery & Spectrum | Android OS Subsystem | App bound to direct non-VPN `TRANSPORT_WIFI` | Paced ICMP/UDP/ARP oracle, NSD names, and nearby AP spectrum returned to Dart layer |
| **UC10** | Schedule Periodic Background Watchdog | Home User / Android OS | Watchdog enabled; home subnet & `knownSafeIps` saved | `JobScheduler` runs unmetered Wi-Fi sweep every 6h and notifies on unfamiliar hosts |

### 4.2.2 Sequence Diagram

Figure 4.2 traces the full asynchronous execution sequence from user scan initiation through native lock management, five-stage discovery, deterministic scoring, on-device AI profiling, per-network persistence, and report sharing.

```mermaid
sequenceDiagram
    actor User as Home User
    participant UI as DashboardScreen
    participant Scan as ScannerService
    participant Bridge as AndroidLanBridge / MainActivity.kt
    participant Score as Scoring & LocalAiForest v2.1
    participant Store as HistoryService (AppStoragePaths)
    participant Rep as ReportModal

    User->>UI: Tap "Scan Home Wi-Fi Devices"
    UI->>UI: Verify Authorised Consent & Active Wi-Fi
    UI->>Scan: scanSubnet(networkContext, onProgress)
    Scan->>Bridge: beginLanScan() -> MulticastLock + Wi-Fi Bind + NSD
    Scan->>Scan: Stage 1: 2-Wave mDNS, SSDP, IoT Broadcasts & Phase-0 UDP
    Scan->>Bridge: Stage 2: fastIcmpAndUdpSweep(ips, 4ms pacing)
    Bridge-->>Scan: Alive IPs + RTT map
    Scan->>Scan: Stage 3: Batched TCP Wake & RST Sweep
    Scan->>Bridge: Stage 4: arpStealthSweep(quietIps, 13ms pacing, 3650ms)
    Bridge-->>Scan: Direct + L2 ARP Stealth IPs
    Scan->>Scan: Stage 5: 30 TCP Ports + 6-Protocol Naming + 274 OUI
    Scan->>Bridge: endLanScan(sessionId) -> Release Locks & Unbind
    Scan-->>UI: List<DiscoveredDevice>
    UI->>Score: evaluateNetworkHealth() & LocalAiForest.predict()
    Score-->>UI: NetworkAuditResult (0–100 + Ceilings + XAI Drivers)
    UI->>Store: recordAudit() & evaluateAndUpdateBaseline() [Atomic JSON]
    Store-->>UI: ScanDiffResult (NEW Strangers & Newly Opened Ports)
    UI-->>User: Open Visual Checkup Summary
    User->>Rep: Export / Privacy Mode / Native Android Share
    Rep->>Bridge: shareText(subject, redactedContent)
```

*Figure 4.2: System Sequence Diagram for Non-Root Scan, AI Profiling, and Report Export*

## 4.3 Network Discovery and Multi-Protocol Identity Design

Residential networks exhibit significant heterogeneity: an Apple iPhone may answer only mDNS and TCP `62078` while using a randomised MAC; a Windows 11 laptop on a Public Firewall drops ICMP and TCP SYN packets completely; a Skyworth Unifi TV box broadcasts a noisy 16-hex Spotify Connect ID alongside a clean UPnP `<friendlyName>`; and a TP-Link Deco mesh assigns `/22` addresses spanning `192.168.68.x` to `192.168.71.x`.

To solve these cases deterministically without root access, the identity subsystem was designed around three architectural principles:

1. **Multi-Protocol Evidence Fusion with Priority Hygiene (`HostIdentityHint`):** Rather than overwriting names blindly, `LanIdentityService` ranks explicit service/user names (UPnP `<friendlyName>`, mDNS `fn`/`md`, Eureka `name`, NetBIOS Workstation, DNS-PTR, cleaned HTML `<title>`) above noisy synthetic identifiers, explicitly rejecting raw IPv4 strings, UUIDs, HTTP error titles (`404 Not Found`, `401 Unauthorized`, `Index of /`), and 16-character hexadecimal tokens while stripping trailing Cast UUID suffixes.
2. **DTIM-Safe Pacing and Proxy-ARP Protection:** Wi-Fi access points buffer broadcast and multicast frames inside Content After Beacon (CAB) queues delivered every DTIM interval (typically 100–300 ms). Unthrottled 254-host bursts overflow router buffers and drop responses. Spacing native ICMP probes at 4 ms and L2 ARP stealth probes at 13 ms keeps traffic well below router CAB limits, while a Proxy-ARP guard discards false-positive stealth sweeps on corporate/hotel APs that answer ARP for every unallocated IP.
3. **Privacy-Aware Vendor and Category Resolution:** `VendorLookupService` checks `isRandomizedMac()` before querying its 274-entry universal IEEE OUI map. When a device hides both hostname and vendor OUI, TCP/IP stack TTL heuristics (`65..128` for Windows NT vs. `<= 64` for zero-open-port mobile devices) and port fingerprints (`62078` Apple lockdownd, `54321` Xiaomi miIO, `554/37777` cameras) produce readable fallbacks instead of generic blanks.

## 4.4 Security Scoring, Gateway Self-Check, and AI Anomaly Design

Security analysis combines three complementary layers so that no single blind spot compromises household safety:

- **Deterministic Vulnerability Layer:** Maps each of the 33 audited service ports against 29 bilingual records carrying CVSS v3.1 scores, CWE identifiers, OWASP IoT Top 10 mappings, family analogies, and step-by-step fix instructions, governed by the Critical (`<= 69`) and High (`<= 84`) network score ceilings.
- **Gateway and Wireless Radio Layer:** `GatewaySecurityService` checks whether the router's management portal enforces HTTPS (validating strict same-host redirects to block LAN MITM spoofing) and whether the configured IPv4/IPv6 DNS resolvers hijack reserved RFC 2606 `.invalid` domains. `WifiRadioService` independently grades wireless encryption (`WPA3/OWE` strong, `WPA2` good, `WEP/OPEN` weak) and computes 2.4 GHz `±2` adjacent-channel overlap interference across nearby APs to highlight the cleanest channel.
- **Explainable On-Device ML Layer:** `LocalAiForest` extracts an 18-dimensional numerical vector per device and evaluates 32 decision trees (`max_depth = 8`), producing class probabilities `[normal, low, suspicious, critical]` and a continuous risk score `(0.25 * p[1] + 0.60 * p[2] + p[3])`. To preserve user trust, `AnomalyDetectionService` blends the ML score with seven deterministic role baselines via a Rule-Floor plus ML-Elevation formula (`max(ruleScore, 0.65 * ruleScore + 0.35 * mlScore, mlConfidence >= 0.55 ? 0.85 * mlScore : 0)`) and displays up to three bilingual Leaf-Risk-Weighted Tree-Path drivers explaining the alert.

## 4.5 Local Persistence Schema and Per-Network Isolation Design

A practical privacy and accuracy issue arises in basic mobile scanners when a user scans their home Wi-Fi (`192.168.1.0/24`) and later checks a hotel Wi-Fi that also uses `192.168.1.0/24`: trusting `192.168.1.10` at home would falsely mark a stranger's device at the hotel as trusted. To eliminate cross-network contamination, FYP 2 redesigned local persistence into a version-2 bucketed JSON schema stored inside Android's private `Context.getFilesDir()` (isolated from backups via `allowBackup="false"`). Table 4.3 details the persisted files and schema structure.

*Table 4.3: Per-Network Local Persistence Schema (Version 2)*

| Storage File | Top-Level Schema | Key Fields & Isolation Rules | Durability & Safety Mechanism |
| :--- | :--- | :--- | :--- |
| `guardian_history.json` | `schemaVersion: 2`, `history` (global cap 50), `buckets: Map<String, Bucket>` | Bucket key = `<lowercase_ssid>\|<cidr>` (or `subnet\|<cidr>`). Each bucket stores `aliases`, `trusted` IPs, `completedSteps`, and `knownBaseline` (`ip`, `displayName`, `insecurePorts`, `lastSeen`, optional `macAddress`). | Automatic migration from flat v1 schema; in-memory `_demoCompletedSteps` completely isolates Demo Mode; serialised `.tmp -> rename` atomic writes; corrupt JSON resets cleanly without crashing. |
| `guardian_settings.json` | Flat JSON object | `mode` (`normal`/`expert`), `isChinese`, `portScanTimeoutMs` (`80–1000`), `maxParallelSockets` (`5–25`), `hasAcceptedTerms`, `watchdogEnabled`. | Loaded synchronously at startup after `AppStoragePaths.init()`; serialised atomic `.tmp -> rename` writes; invalid ranges clamped safely. |
| `SharedPreferences` (`wifi_guardian_watchdog`) | Native Android key-value store | `known_ips` (strictly approved `knownSafeIps`), `home_subnet` (`cidrSubnetKey`), `is_zh`. *(Watchdog opt-in state lives in `guardian_settings.json`; interval is scheduled directly in `JobScheduler`.)* | Written only on explicit user opt-in or trust update; prevents `WifiWatchdogJobService` from sweeping foreign networks or suppressing unapproved `NEW` strangers. |

## 4.6 User Interface and Dual-Mode Interaction Design

Human-centred design review in FYP 2 identified that presenting technical metrics (`/24` masks, MHz frequencies, CVSS tables, and custom port inputs) alongside family guidance created cognitive overload on small screens. The final interface therefore enforces strict progressive disclosure:

- **Three-Tab Family Mode (`Home`, `Devices`, `Protect`):**
  - *Home Tab (`首页体检`):* Displays a tappable Wi-Fi status bar (linking straight to `WifiHealthScreen`), an animated 0–100 `ScoreGauge`, one primary scan button with live five-stage ETA card, a single `#1 Top Priority Fix` card after scanning, an anti-piggybacking stranger banner when triggered, and clickable summary stat tiles.
  - *Devices Tab (`家里设备`):* Features a multi-field search bar (name, IP, brand, MAC, port), five high-frequency filter chips (`All`, `Risky`, `New`, `Trusted`, `Safe`) plus a compact `Category` dropdown menu, and overflow-safe device tiles with inline quick-label buttons for unnamed hosts.
  - *Protect Tab (`防护与报告`):* Centralises `Visual Checkup Summary`, `Camera Privacy Sniffer`, `AI Behavior Check`, `Wi-Fi Encryption & Channels`, `Guest Wi-Fi QR Card`, `Gateway & DNS Self-Check`, an inline `Watchdog` switch, `Export Security Audit Report`, and `Home Security Tips`.
- **Streamlined Accessible Header and Settings Sheet:** The AppBar retains only the branded title, an accessible `EN / 中文` pill, and a single `Modes & Settings` button (`48 × 48 dp` hit target) opening a bottom sheet for Expert Mode, Presentation Demo Mode, and Watchdog controls.
- **Expert Technical HUD:** Toggling Expert Mode transforms the dashboard into an espresso technical console with Engine Tuning controls, instant shortcuts to `Camera Sniffer`, `Port & Banner`, `Ping & Jitter`, and `AI Anomalies`, and a sortable Subnet Data Grid.

## 4.7 Summary

This chapter presented the modular software architecture, UML use case and sequence models, multi-protocol non-root discovery strategy, three-layer security and XAI design, per-network atomic persistence schema, and dual-mode UI design. Chapter 5 details the concrete engineering implementation of these designs in Flutter, Dart, Kotlin, and Google Colab.

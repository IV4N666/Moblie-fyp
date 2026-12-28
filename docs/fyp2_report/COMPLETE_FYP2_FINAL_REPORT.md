<!-- ========================================================================
     MMU FCI FINAL YEAR PROJECT II COMPLETE FINAL REPORT (UNIFIED MASTER)
     Project ID: FYP01-CS-T2610-885 | Student: Ivan Liew Xin Yu (251UC250J1)
     Supervisor: Mr. Khairil Bin Anuar | Course: CPT6324 Project II (2630 Term)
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

---

# Chapter 5: Implementation

## 5.1 Implementation Overview and Deployment Scope

This chapter details the software engineering implementation of *Wi-Fi Security Guardian* (`com.ivan.wifi_guardian_app`, version `1.0.0+3`), translating the four-tier hybrid mobile architecture designed in Chapter 4 into a verified, standalone, zero-root Android application. Rather than depending on cloud backends or rooted packet-capture utilities, the production implementation compiles 35 Dart source files (18,985 lines) under `lib/`, four native Android files (957 lines) under `android/`, an embedded 20.8 KB JSON Random Forest classifier under `assets/models/`, and an automated CI/CD release pipeline under `.github/workflows/build_apk.yml`. Table 5.1 maps each implemented subsystem directly to the project objectives established in Chapter 1.

*Table 5.1: Implementation Scope Mapping to Project Objectives*

| Objective | Implemented Subsystems | Primary Source Files |
| :---: | :--- | :--- |
| **Obj. 1 & 2** | Decoupled 4-tier Flutter + Kotlin native architecture with MethodChannel boundary, unified Material 3 theme, and per-network atomic storage | `lib/main.dart`, `lib/ui/theme/app_theme.dart`, `lib/services/android_lan_bridge.dart`, `lib/services/app_settings_service.dart`, `MainActivity.kt` |
| **Obj. 3 (Discovery)** | 5-stage non-root LAN scanner, 6 identity protocols, 2-wave IoT broadcasts, `/22` mesh CIDR support, Kernel L2 ARP oracle, and 274-entry OUI registry with Private MAC badge | `lib/services/scanner_service.dart`, `lib/services/lan_identity_service.dart`, `lib/services/network_info_service.dart`, `lib/services/vendor_lookup_service.dart` |
| **Obj. 3 (Security & AI)** | 33-port active auditor, 29-entry bilingual vulnerability DB, anti-dilution 0–100 scoring, 32-tree on-device RF v2.1 XAI, gateway HTTPS/DNS check, Wi-Fi encryption/channels, Guest QR, Watchdog | `lib/services/vulnerability_db.dart`, `lib/services/security_scoring_service.dart`, `lib/services/local_ai_service.dart`, `lib/services/anomaly_detection_service.dart`, `lib/services/gateway_security_service.dart`, `lib/services/wifi_radio_service.dart`, `WifiWatchdogJobService.kt` |
| **Obj. 3 (UX & Export)** | 3-Tab Family UX, Expert Technical HUD, 100% EN/中文 localisation, 4-format privacy-redacted reports, and native Android `ACTION_SEND` Share Sheet | `lib/ui/screens/dashboard_screen.dart`, `lib/ui/screens/expert_dashboard_view.dart`, `lib/ui/screens/device_detail_screen.dart`, `lib/ui/widgets/report_modal.dart`, `lib/services/report_export_service.dart` |
| **Obj. 4 (QA & Release)** | Automated 7-suite unit/widget/accessibility tests, R8/ProGuard hardening, icon tree-shaking, and GitHub Actions APK/AAB + SHA-256 release packaging | `test/smoke_test.dart`, `android/app/proguard-rules.pro`, `analysis_options.yaml`, `.github/workflows/build_apk.yml` |

## 5.2 Development Environment

### 5.2.1 Programming Languages Used
- **Dart (SDK `>=3.0.0 <4.0.0`):** Implements all cross-platform models, async network discovery parsers, deterministic scoring, pure-Dart Random Forest v2.1 inference, report exporters, and Material 3 user interfaces.
- **Kotlin (JVM target Java 17):** Implements Android-specific native networking (`MainActivity.kt`, 609 lines) and periodic background monitoring (`WifiWatchdogJobService.kt`, 290 lines) targeting Android API 21–35 (`compileSdk 34`).
- **Python 3:** Runs the offline machine learning training, debiased corpus synthesis, 11-scenario stress-test harness, and 300 DPI report figure generation in Google Colab (`ml/train_local_ai_colab.ipynb`), as well as CI adaptive icon foreground transparency processing (`python3-pil`).

### 5.2.2 Frameworks and Libraries
The mobile runtime uses **Flutter 3.22.x (Material 3)** with only **three third-party runtime packages** declared in `pubspec.yaml` to minimise attack surface and binary size: `network_info_plus: ^5.0.1` (fallback Wi-Fi telemetry), `permission_handler: ^11.3.1` (optional Location and Notification prompts), and `qr_flutter: ^4.1.0` (offline ZXing Guest Wi-Fi QR rendering). Development and QA rely on `flutter_test`, `flutter_lints: ^3.0.0`, and `flutter_launcher_icons: ^0.14.1`. Model training uses `scikit-learn`, `numpy`, and `matplotlib`.

### 5.2.3 IDEs and Tools
Development was carried out in Visual Studio Code with Flutter/Dart and Kotlin tooling, paired with Android SDK Platform Tools (`adb`) for physical smartphone verification, Google Colab for reproducible Random Forest training, and GitHub Actions for cloud release builds.

### 5.2.4 Version Control System
Source code, ML training notebooks, documentation, and CI workflows are versioned in Git and hosted on GitHub (`https://github.com/IV4N666/Moblie-fyp`, branch `main`), using structured phase commits and automated workflow verification on every push.

### 5.2.5 Operating System Used
Local engineering and physical Android testing were performed on Windows 11, while clean reproducible CI analysis, unit/widget testing, icon generation, and Android APK/AAB signing executed on `ubuntu-latest` GitHub Actions runners.

## 5.3 System Configuration and Setup

### 5.3.1 Native Android and Permission Setup
Because *Wi-Fi Security Guardian* operates strictly offline without a remote server, the "backend" consists of the native Android platform services registered in `android/app/src/main/AndroidManifest.xml`. Only eight permissions are declared: four standard network permissions (`INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE`), two optional Watchdog permissions (`POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`), and two optional Wi-Fi SSID/channel permissions (`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`). Unused legacy declarations (`NEARBY_WIFI_DEVICES` and `usesCleartextTraffic`) were removed, `android:allowBackup="false"` disables cloud backup extraction of local network history, and `WifiWatchdogJobService` is locked with `android:exported="false"` and `BIND_JOB_SERVICE`.

### 5.3.2 Frontend and Startup Initialisation Setup
In `lib/main.dart`, application startup executes deterministic asynchronous initialisation before mounting `WifiGuardianApp`:
1. `WidgetsFlutterBinding.ensureInitialized()` prepares the platform channel engine.
2. `await AppStoragePaths.init()` queries Android's private `Context.getFilesDir()` via `AndroidLanBridge.getAppFilesDir()` and automatically migrates any legacy `app_flutter/` files.
3. `AppSettingsService().reloadFromDisk()` and `HistoryService().reloadFromDisk()` restore user preferences and per-network whitelists.
4. `await LocalAiForest.load()` preloads the bundled 20.8 KB `assets/models/iot_ai_forest.json` forest into memory so AI inference is immediately ready without first-tap latency.

### 5.3.3 Build Tools and Package Managers
Dart packages are resolved deterministically via `flutter pub get`, while Android release packaging is handled by Gradle (Java 17) with `flutter_lints` enforced through `analysis_options.yaml` (`prefer_const_constructors`, `prefer_const_declarations`, `use_build_context_synchronously`). In CI, a lightweight Python Pillow flood-fill script clears white corners on `assets/icons/app_icon_foreground.png` while preserving the central white Wi-Fi emblem inside the Warm Mocha shield, followed by `flutter_launcher_icons`, `flutter build apk --release`, and `flutter build appbundle --release` with Flutter icon tree-shaking enabled.

## 5.4 Local Storage and Database Implementation

### 5.4.1 Local Storage Schema Design
To keep the footprint minimal and eliminate native SQLite plugin overhead, persistent state is implemented using structured local JSON files managed by `AppStoragePaths`, `AppSettingsService`, and `HistoryService`, supplemented by Android `SharedPreferences` for the background watchdog. As defined in Table 4.3, `guardian_history.json` uses a schema-version-2 per-network bucket map keyed by `NetworkContext.networkKey` (`"<lowercase_ssid>|<cidr>"`, e.g., `home-5g|192.168.1.0/24`), isolating home whitelists from hotel or cafe networks sharing identical `192.168.1.0/24` subnets.

### 5.4.2 Persisted Collections and Bundled Reference Registries
Three static in-app knowledge registries complement the dynamic JSON buckets:
- **Vulnerability Registry (`VulnerabilityDatabase`):** 29 curated bilingual port records (27 penalty-bearing rules plus two zero-penalty encrypted reference entries for SSH 22 and HTTPS 443).
- **Universal IEEE OUI Registry (`VendorLookupService`):** 274 verified universal unicast MA-L prefixes (`(firstByte & 0x03) == 0`) covering routers, mesh nodes, smartphones, laptops, televisions, surveillance cameras, printers, NAS units, and IoT chipsets.
- **Bundled AI Model (`assets/models/iot_ai_forest.json`):** Minified JSON array of 32 trained decision trees (20.8 KB) storing split feature indices, thresholds, left/right child indices, and class-probability leaves.

### 5.4.3 Atomic Write Queue and Corruption Recovery
Instead of synchronous writes that risk jank or half-written files on app termination, `AppStoragePaths.writeJsonAtomic()` serialises concurrent writes per file path through a chained `Future` queue, writes the payload to `<file>.tmp`, and atomically renames `<file>.tmp` onto `<file>`. On startup, any truncated or malformed JSON file is caught cleanly and replaced with safe defaults rather than crashing the application. Legacy flat v1 history files are automatically migrated into the first real Wi-Fi bucket on first scan.

### 5.4.4 Storage Isolation and Demo Mode Sandbox
Demo Mode uses a separate in-memory map (`_demoCompletedSteps`) inside `HistoryService` and never mutates real disk buckets, aliases, or `knownSafeIps`. Toggling Demo Mode invokes `clearDemoState()` so presenter interactions leave household records completely untouched.

## 5.5 Key Modules and Features Developed

Per the FCI implementation guidelines, each major module below documents its functionality and technologies, architectural code/UI artefacts, structured algorithm pseudocode, and inter-module integration.

### 5.5.1 Five-Stage Non-Root Network Discovery and Identity Module
**Functionality and Technologies:** Implemented across `ScannerService` (1,397 lines), `LanIdentityService` (1,341 lines), `NetworkInfoService` (455 lines), `VendorLookupService` (631 lines), and `MainActivity.kt` (609 lines). It solves Android 11–15's `/proc/net/arp` ban by orchestrating five time-weighted stages: (1) two-wave multicast/IoT broadcasts (25 core mDNS services, SSDP/UPnP, miIO, Kasa XOR-0xAB, Tapo TDP v2, WiZ, WS-Discovery with per-wave random UUID, NetBIOS, CoAP RFC 7252, passive Tuya) plus native `NsdManager` (8 service types) and Phase-0 UDP port harvesting (`1900, 5353, 5683`); (2) 72-thread Kotlin unprivileged `IPPROTO_ICMP` + UDP `:33434` sweep with 4 ms pacing; (3) batched TCP wake and RST sweep; (4) Kernel L2 ARP timing oracle (`probeL2ArpOracle` on TCP `:445`, 3,650 ms timeout vs. ~3,050 ms `EHOSTUNREACH` with 13 ms DTIM-safe pacing and a Proxy-ARP false-positive guard); and (5) 30-port TCP security audit, 6-protocol identity naming, 274-entry OUI lookup, and Private MAC detection.

**Code and Architecture Artefact:** The native Kotlin `probeL2ArpOracle` implementation is listed verbatim in Appendix D (Excerpt D.1), and the resulting five-stage data flow is illustrated in Figure 3.2.

**Algorithm Pseudocode (Non-Root 5-Stage Discovery & L2 ARP Oracle):**
```text
BEGIN ScanHomeSubnet(networkContext)
    sessionId <- AndroidLanBridge.beginLanScan()   // MulticastLock + Wi-Fi Bind + NSD
    aliveMap <- {}
    hints <- {}

    // Stage 1: Multicast, IoT Broadcasts & Phase-0 UDP Harvesting
    hints <- RunTwoWaveMdnsSsdpAndIotBroadcasts(networkContext.broadcastIp)
    MERGE AndroidLanBridge.getNsdHosts() AND ReadOsArpCache() INTO hints, aliveMap

    // Stage 2: Native Paced ICMP + UDP Wake (4 ms spacing)
    FOR EACH chunk OF 128 IPs IN remainingIps DO
        IF scanCancelled THEN BREAK
        MERGE AndroidLanBridge.fastIcmpAndUdpSweep(chunk, 520ms) INTO aliveMap
    END FOR

    // Stage 3: Active Batched TCP Wake & RST Confirmation (5–10 hosts/batch)
    ProbeWakePortsAndTreatTcpRstAsAlive(remainingIps, aliveMap)

    // Stage 4: Non-Root Kernel L2 ARP Stealth Oracle (13 ms spacing)
    stealthHits <- {}
    detectedProxyArp <- FALSE
    FOR EACH wave OF 64 IPs IN quietIps DO
        (direct, stealth) <- AndroidLanBridge.arpStealthSweep(wave, 3650ms)
        MERGE direct INTO aliveMap
        IF wave.length >= 6 AND stealth.length >= wave.length - 1 THEN
            detectedProxyArp <- TRUE
            BREAK
        END IF
        MERGE stealth INTO stealthHits
    END FOR
    IF NOT detectedProxyArp AND stealthHits.length <= 35 AND
       (quietIps.length < 6 OR stealthHits.length < quietIps.length - 1) THEN
        MERGE stealthHits INTO aliveMap   // Rejects Proxy-ARP false positives
    END IF

    // Stage 5: 30 TCP Ports + Phase-0 UDP + 6-Protocol Naming + 274 OUI
    devices <- AuditConfirmedHostsInParallel(aliveMap, hints, concurrency = 6)
    AndroidLanBridge.endLanScan(sessionId)
    RETURN devices
END
```

**Integration:** Feeds `List<DiscoveredDevice>` and real-time `ScannerProgress` (stage index, percentage, smoothed ETA, found count) into `DashboardScreen`, `SecurityScoringService`, `HistoryService`, and `ScanSummaryScreen`.

### 5.5.2 Vulnerability Auditing and Anti-Dilution Scoring Module
**Functionality and Technologies:** Implemented in `VulnerabilityDatabase` (1,093 lines) and `SecurityScoringService` (107 lines). Audits 33 actively checked service ports (30 TCP probes plus 3 harvested Phase-0 UDP ports) against 29 bilingual vulnerability definitions containing CVSS v3.1 scores, CWE IDs, OWASP IoT tags, household analogies, and interactive `FixStep` checklists.

**Code and UI Artefact:** The anti-dilution scoring logic is reproduced verbatim in Appendix D (Excerpt D.2). Figure 5.1 illustrates the Home Score Gauge, Top Priority Fix card, Devices inventory, and Protect tools in Family Mode, while Figure 5.2 shows the Device Detail view with the Private MAC educational banner, interactive remediation checklist, and offline assistant.

*(Insert Android screenshot composite showing: (a) Home Tab with Wi-Fi status bar, 0–100 Score Gauge, and Top Priority Fix; (b) Devices Tab with search and 5-chip + Category filter; (c) Protect Tab cards.)*  
*Figure 5.1: Three-Tab Family Mode Interface (Home Checkup, Devices Inventory, and Protect Tools)*

*(Insert Android screenshot showing Device Detail header with "Private MAC / 隐私随机 MAC" educational banner, interactive fix checklist checkboxes, and Offline AI Security Assistant Q&A.)*  
*Figure 5.2: Device Detail Screen Showing Private MAC Educational Badge, Fix Checklist, and Offline Assistant*

**Algorithm Pseudocode (Anti-Dilution Household Scoring):**
```text
BEGIN EvaluateNetworkHealth(devices)
    IF devices IS EMPTY THEN RETURN NetworkAuditResult(score = 100, tier = EXCELLENT)

    totalScore <- 0
    criticalCount <- 0
    highCount <- 0
    unknownUntrustedCount <- 0

    FOR EACH d IN devices DO
        dScore <- CLAMP(100 - SUM(v.penaltyPoints FOR v IN d.vulnerabilities), 0, 100)
        totalScore <- totalScore + dScore
        IF d HAS CRITICAL vulnerability THEN criticalCount <- criticalCount + 1
        ELSE IF d HAS HIGH vulnerability THEN highCount <- highCount + 1
        IF d.category == unknown AND NOT d.isTrusted THEN unknownUntrustedCount++
    END FOR

    netScore <- ROUND(totalScore / devices.length)
    IF criticalCount > 0 THEN netScore <- netScore - MIN(criticalCount * 5, 15)
    IF unknownUntrustedCount > 3 THEN netScore <- netScore - 8

    // Anti-Dilution Severity Ceilings
    IF criticalCount > 0 AND netScore > 69 THEN netScore <- 69
    ELSE IF highCount > 0 AND netScore > 84 THEN netScore <- 84

    RETURN NetworkAuditResult(score = CLAMP(netScore, 0, 100), tier = MapTier(netScore))
END
```

**Integration:** Drives `ScoreGauge`, the Home Tab `#1 Top Priority Fix` card, `DeviceDetailScreen` live Re-Check recalculation, `ScanSummaryScreen` historical score deltas, and all four `ReportExportService` outputs.

### 5.5.3 On-Device Explainable Random Forest AI v2.1 and Anomaly Module
**Functionality and Technologies:** Trained offline in Google Colab (`ml/train_local_ai_colab.ipynb`) using scikit-learn `RandomForestClassifier(n_estimators=32, max_depth=8, min_samples_leaf=3, max_features='sqrt', class_weight='balanced')` on a debiased `N = 14,000` corpus and exported into a 20.8 KB pure-JSON file (`assets/models/iot_ai_forest.json`). At runtime, `LocalAiForest` (271 lines) extracts 18 numerical features per device (detailed in Table 5.4) and computes both the four-class probability distribution and **Leaf-Risk-Weighted Tree-Path Risk Attribution** (excluding non-actionable identifiers `category_id`, `has_printer_or_media`, and `rtt_ms_capped`, and inverting protective features `has_https_or_ssh` and `is_trusted`). `AnomalyDetectionService` (355 lines) blends the ML output with seven role-specific behavioural rule baselines (Baselines 1, 2, 3, 4, 4B, 5, and 6) using a Rule-Floor plus ML-Elevation equation:

$$\text{FinalScore} = \mathrm{clamp}_{[0,1]}\!\left(\max\!\left(S_{\text{rule}},\; 0.65\,S_{\text{rule}} + 0.35\,S_{\text{ML}},\; \mathbb{I}(C_{\text{ML}} \ge 0.55)\cdot 0.85\,S_{\text{ML}}\right)\right)$$

**Code and Evaluation Artefact:** The Dart 3 record-destructuring XAI loop is shown verbatim in Appendix D (Excerpt D.3), the compact JSON array layout is documented in Section 5.6.3, and the v2.1 confusion matrix and feature importances are presented in Figure 6.1.

**Algorithm Pseudocode (Pure-Dart RF v2.1 Compact Node-Array Inference & Tree-Path XAI):**
```text
BEGIN PredictDeviceAnomaly(device)
    x <- Extract18Features(device)
    probSum <- [0.0, 0.0, 0.0, 0.0]
    driverWeights <- {}

    FOR EACH tree IN forest.trees (32 compact node-array trees) DO
        nodeIdx <- 0
        pathSplits <- []
        WHILE tree[nodeIdx][0] != -1 DO
            featIdx <- tree[nodeIdx][0]
            thresh  <- tree[nodeIdx][1]
            wentRight <- (x[featIdx] > thresh)
            APPEND (featIdx, wentRight) TO pathSplits
            nodeIdx <- IF wentRight THEN tree[nodeIdx][3] ELSE tree[nodeIdx][2]
        END WHILE

        // Leaf node format: [-1, p0, p1, p2, p3] scaled in permille (~1000)
        leaf <- NormalisePermille(tree[nodeIdx][1..4])
        probSum <- probSum + leaf
        leafRisk <- 0.25 * leaf[1] + 0.60 * leaf[2] + leaf[3]

        IF leafRisk >= 0.25 THEN
            seenInTree <- {}
            FOR EACH (featIdx, wentRight) IN pathSplits DO
                IF featIdx IN {0, 13, 16} THEN CONTINUE
                triggersRisk <- IF featIdx IN {7, 17} THEN NOT wentRight ELSE wentRight
                IF triggersRisk AND seenInTree.add(featIdx) THEN
                    driverWeights[featIdx] <- driverWeights[featIdx] + leafRisk
                END IF
            END FOR
        END IF
    END FOR

    probs <- probSum / SUM(probSum)
    score <- CLAMP(0.25 * probs[1] + 0.60 * probs[2] + probs[3], 0.0, 1.0)
    topDrivers <- NormaliseTop3Drivers(driverWeights) IF score >= 0.20 ELSE []
    RETURN LocalAiPrediction(score, probs, MAX(probs), topDrivers)
END
```

**Integration:** Consumed by `AnomalyDetectionScreen` (displaying tappable cards with top-three bilingual XAI driver pills and plain-language advice) and `DeviceDetailScreen`'s offline interactive Q&A assistant.

### 5.5.4 Gateway HTTPS/DNS Self-Check, Wi-Fi Encryption/Channel Analyser, and Guest QR Module
**Functionality and Technologies:** Three dedicated defence modules protect the wireless boundary itself:
- **Gateway & DNS Check (`GatewaySecurityService`, 326 lines):** Probes router ports `80/443/8443`, validates HTTPS redirects strictly against the same gateway IP (`isValidGatewayHttpsRedirect`) to block LAN MITM spoofing, executes an RFC 2606 `wg-<nonce>.invalid` lookup to detect DNS hijacking, and classifies IPv4 and IPv6 DNS servers against 21 trusted resolvers and strict RFC 4193 `fc00::/7` ULA rules.
- **Wi-Fi Radio & Channel Analyser (`WifiRadioService`, 370 lines; `WifiHealthScreen`, 766 lines):** Reads `WifiInfo.currentSecurityType` on Android 12+ (`API 31+`) with automatic Android 10–11 fallback parsing `ScanResult.capabilities`, grades `WPA3/OWE/Enterprise` (`strong`), `WPA2` (`good`), and `WEP/WPA/OPEN` (`weak`), scans up to 40 nearby APs across 2.4, 5, and 6 GHz, models `±2` adjacent-channel overlap on 2.4 GHz (exact channel on 5/6 GHz), and renders an interactive bar chart marking the current channel against the cleanest recommended channel (`1/6/11` on 2.4 GHz; `36–48/149–161` on 5 GHz; PSC channels on 6 GHz).
- **Offline Guest Wi-Fi QR Card (`GuestWifiQrPayload`, `GuestWifiQrScreen`, 440 lines):** Builds standard ZXing `WIFI:T:<sec>;S:<ssid>;P:<pass>;[H:true;];` payloads escaping `\ ; , : "`, generates 12-character passwords locally via `Random.secure()`, and guides homeowners to isolate visitors and smart cameras onto Guest Wi-Fi.

**UI and Code Artefact:** Figure 5.3 displays the Wi-Fi Encryption and RF Channel Congestion Analyser alongside the offline Guest Wi-Fi QR card, while the exact ZXing escaping routine is listed in Appendix D (Excerpt D.4).

*(Insert Android screenshot composite showing: (a) Wi-Fi Encryption & RF Channel Congestion Analyser bar chart recommending Channel 11; (b) Offline Guest Wi-Fi QR Card.)*  
*Figure 5.3: Wi-Fi Encryption and RF Channel Congestion Analyser and Offline Guest Wi-Fi QR Card*

**Algorithm Pseudocode (2.4 / 5 / 6 GHz RF Channel Congestion Recommender):**
```text
BEGIN AnalyseWifiChannels(context, nearbyAps)
    protocol <- context.securityType
    IF protocol IS EMPTY THEN protocol <- ParseCapabilitiesForMatchingSsid(nearbyAps, context.ssid)
    grade <- ClassifyEncryption(protocol)

    pool <- IF band == "6 GHz" THEN [5,21,37,53,69,85,101,117]
            ELSE IF band == "5 GHz" THEN [36,40,44,48,149,153,157,161]
            ELSE [1, 6, 11]

    FOR EACH ch IN candidateChannels DO
        score <- 0
        FOR EACH ap IN bandAps DO
            diff <- ABS(ap.channel - ch)
            IF band == "2.4 GHz" THEN
                score <- score + (3 IF diff == 0 ELSE 2 IF diff == 1 ELSE 1 IF diff == 2 ELSE 0)
            ELSE IF diff == 0 THEN score <- score + 3
        END FOR
        RecordChannelLoad(ch, score)
    END FOR

    recommendedCh <- ARGMIN(score FOR ch IN pool)
    congestion <- CROWDED IF overlapping >= 4 ELSE MODERATE IF overlapping >= 2 ELSE CLEAR
    RETURN WifiRadioHealthReport(grade, loads, recommendedCh, congestion)
END
```

**Integration:** Accessible directly from both the tappable Home Tab Wi-Fi status bar and dedicated cards inside the Protect Tab.

### 5.5.5 Background Anti-Piggybacking Watchdog, Dual-Mode UI, and Privacy-Redacted Sharing Module
**Functionality and Technologies:**
- **Native Background Watchdog (`WifiWatchdogJobService.kt`, 290 lines):** Runs via Android `JobScheduler` (`JOB_ID = 9488`, `NETWORK_TYPE_UNMETERED`, default 6-hour period, persisted across reboots). Before sending a single packet, it verifies direct non-VPN `TRANSPORT_WIFI`, RFC 1918 private addressing, and exact match against the saved `home_subnet` (`/22` CIDR key or legacy prefix). A 24-thread paced sweep (`4 ms` spacing) compares discovered IPs against `knownSafeIps` and posts a bilingual Android notification (`NOTIF_ID = 9489`) if unfamiliar hosts appear.
- **Dual-Mode Bilingual UI & Report Sharing (`DashboardScreen`, `DeviceDetailScreen`, `ReportExportService`, `ReportModal`):** Implements the three-tab Family `NavigationBar`, `Modes & Guardian Settings` sheet, Private MAC educational card in `DeviceDetailScreen`, four-format bilingual reports (`Markdown`, `HTML`, `JSON`, `CSV`) with `Privacy Mode` redaction, and native Android `Intent.ACTION_SEND` sharing via `MainActivity.launchShareSheet()`.

**Algorithm Pseudocode (Home-Subnet Guarded Background Watchdog Check):**
```text
BEGIN RunBackgroundWatchdogJob()
    wifiNet <- FindDirectNonVpnWifiNetwork()
    IF wifiNet IS NULL THEN RETURN JOB_COMPLETE

    (localIp, prefixLen) <- ReadIpv4LinkAddress(wifiNet)
    IF NOT IsPrivateRfc1918(localIp) THEN RETURN JOB_COMPLETE

    savedSubnet <- Prefs.getString("home_subnet")
    IF savedSubnet IS NOT EMPTY AND CurrentCidrKey(localIp, prefixLen) != savedSubnet THEN
        RETURN JOB_COMPLETE   // Never sweep hotel or public Wi-Fi
    END IF

    knownSafeIps <- Prefs.getStringSet("known_ips")
    discoveredIps <- Paced24ThreadIcmpUdpSweep(wifiNet, localIp, prefixLen, spacing = 4ms)
    strangers <- discoveredIps MINUS knownSafeIps MINUS {localIp}

    IF strangers IS NOT EMPTY AND HasNotificationPermission() THEN
        PostBilingualStrangerAlert(strangers.size, Prefs.getBoolean("is_zh"))
    END IF
    RETURN JOB_COMPLETE
END
```

**UI Implementation Figure:** As shown in Figure 5.4, switching to Expert Mode reveals the technical HUD, Gateway/DNS self-check sheet, and privacy-redacted report sharing modal with native Copy and Share controls, complementing the Family Mode interface already presented in Figure 5.1 and Figure 5.2.

*(Insert Android screenshot composite showing: (a) Expert Technical HUD & Subnet Data Grid; (b) Gateway HTTPS & DNS Self-Check sheet; (c) Report Export Modal with Privacy Mode toggle and Copy/Share buttons.)*  
*Figure 5.4: Expert Technical HUD, Gateway/DNS Self-Check, and Privacy-Redacted Report Export Modal*

**Integration:** Connects all discovery, scoring, AI, radio, and persistence outputs into one consistent workflow while synchronising `knownSafeIps` automatically to `WifiWatchdogJobService` whenever the homeowner trusts a device.

## 5.6 APIs and Native Platform Integration

### 5.6.1 Internal Platform API Architecture
Because the app is 100% offline with zero third-party cloud APIs, all cross-layer integration flows through a single typed Flutter `MethodChannel` named `wifi_guardian/lan` wrapped by `AndroidLanBridge`. On non-Android platforms (such as Linux CI test runners), `AndroidLanBridge` degrades gracefully with safe default return values so pure-Dart services remain fully testable.

### 5.6.2 Native MethodChannel Endpoints Implemented
Table 5.2 lists all 12 production MethodChannel methods implemented between `AndroidLanBridge` and `MainActivity.kt`.

*Table 5.2: Android Native MethodChannel API Specification (`wifi_guardian/lan`)*

| # | Method Name | Request Arguments | Return Payload | Purpose |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `getAppFilesDir` | None | `String` (absolute path) | Returns Android private `Context.getFilesDir()` for `AppStoragePaths` |
| 2 | `beginLanScan` | None | `Map` (`sessionId`, `localIp`, `gatewayIp`, `prefixLength`, `frequencyMhz`, `linkSpeedMbps`, `rssiDbm`, `securityType`, `dnsServers`, `deviceModel`) | Acquires `MulticastLock`, binds process to non-VPN Wi-Fi, starts 8-type `NsdManager` |
| 3 | `endLanScan` | `sessionId: int` | `bool` | Session-guarded cleanup releasing `MulticastLock`, NSD listeners, and Wi-Fi bind |
| 4 | `cancelLanScan` | None | `bool` | Sets volatile cancellation flag and increments `scanSession` immediately |
| 5 | `getWifiLinkInfo` | None | `Map?` (link telemetry + `securityType` + `deviceModel`) | Reads `ConnectivityManager.LinkProperties` & `WifiInfo` without Location permission |
| 6 | `getNsdHosts` | None | `Map<String, String>` (`ip -> serviceName`) | Returns deduplicated hosts resolved asynchronously by `NsdManager` |
| 7 | `fastIcmpAndUdpSweep` | `ips: List<String>`, `timeoutMs: int` | `Map<String, int>` (`ip -> rttMs`) | 72-thread 4 ms-paced unprivileged `IPPROTO_ICMP` + UDP `:33434` sweep |
| 8 | `arpStealthSweep` | `ips: List<String>`, `timeoutMs: int` | `Map` (`direct: Map`, `stealth: Map`) | 13 ms-paced Kernel L2 ARP timing oracle detecting silent/firewalled hosts |
| 9 | `getWifiSpectrumScan` | None | `List<Map>` (up to 40 APs: `ssid`, `bssid`, `freqMhz`, `levelDbm`, `capabilities`) | Reads deduplicated `WifiManager.scanResults` for RF channel congestion analysis |
| 10 | `shareText` | `subject: String`, `text: String` | `bool` | Launches native Android `Intent.ACTION_SEND` chooser on UI thread |
| 11 | `setWatchdogEnabled` | `enabled`, `intervalHours`, `knownIps`, `homeSubnet`, `isZh` | `bool` | Schedules or cancels `WifiWatchdogJobService` (`JobScheduler`, `JOB_ID = 9488`) |
| 12 | `syncWatchdogBaseline` | `knownIps`, `homeSubnet`, `isZh` | `bool` | Updates Watchdog `SharedPreferences` strictly with approved `knownSafeIps` |

### 5.6.3 JSON Payload Structures
Both the bundled AI v2.1 model (`assets/models/iot_ai_forest.json`) and JSON v2.1 audit reports (`ReportExportService.generateJsonReport`) use compact schemas. To minimise APK footprint to 20.8 KB, each decision tree inside `iot_ai_forest.json` is serialised as a nested list of flat numeric node arrays, where an internal split node has length 4 (`[featureIdx, threshold, leftChildIdx, rightChildIdx]`) and a leaf node has length 5 (`[-1, p0, p1, p2, p3]` scaled in permille summing to ~1,000):

```json
{
  "v": "2.1",
  "source": "Wi-Fi Security Guardian Colab RandomForest v2.1 (32 trees, N=14000, 18 features, debiased)",
  "classes": ["normal", "low", "suspicious", "critical"],
  "trees": [
    [
      [3, 0.071, 1, 2],
      [-1, 1000, 0, 0, 0],
      [5, 0.5, 3, 58]
    ]
  ]
}
```

### 5.6.4 Permission and Trust Boundary Mechanisms
Because there are no user accounts or cloud JWTs, authorisation relies on explicit local trust gates: (1) a one-time Authorised Home Network Consent dialog before the first live scan; (2) a Google Play-compliant pre-prompt Location Rationale dialog clarifying that Location is 100% optional and used strictly for reading the Wi-Fi SSID and nearby channels (never GPS); and (3) a strict RFC 1918 local-only validator (`NetworkInfoService.resolveAllowedLocalTarget`) preventing diagnostic tools from targeting public Internet servers.

## 5.7 Network Configuration and Release Packaging

### 5.7.1 Subnet Addressing and Mesh Configuration
`NetworkContext` reads native Android `LinkProperties` prefix lengths (or validates contiguous subnet masks via `submaskToPrefixLength`), computing exact broadcast addresses (`broadcastIp`) and canonical `cidrSubnetKey` strings. Home mesh deployments up to `/22` (1,022 usable hosts, such as TP-Link Deco `192.168.68.0/22`) are scanned end-to-end, while enterprise `/16` networks are automatically scoped to the local `/24` segment plus the default gateway to guarantee fast, respectful operation.

### 5.7.2 Port Configuration and Vulnerability Registry
Table 5.3 summarises the 33 actively audited service ports (30 TCP probes plus 3 Phase-0 UDP services) and 29 vulnerability entries, while Table 5.4 documents the 18 numerical features extracted for the Random Forest v2.1 classifier.

*Table 5.3: Curated High-Risk Service Port and Vulnerability Catalogue Summary*

| Severity Tier | Rule Count | Audited Ports (Penalty Points / CVSS v3.1) |
| :--- | :---: | :--- |
| **CRITICAL** | 5 | `23` Telnet (-35 / 9.8), `2323` Mirai Telnet (-35 / 9.8), `6379` Redis (-30 / 9.8), `27017` MongoDB (-30 / 9.1), `37777` Dahua DVR (-30 / 9.1) |
| **HIGH** | 8 | `21` FTP (-25 / 7.5), `69` TFTP\* (-20 / 7.5), `161` SNMP\* (-20 / 7.5), `1900` UPnP UDP (-20 / 7.5), `3306` MySQL (-20 / 7.3), `5432` PostgreSQL (-20 / 7.3), `5900` VNC (-20 / 7.8), `8000` Hikvision (-20 / 7.5) |
| **MEDIUM** | 11 | `80` HTTP (-20 / 6.5), `445` SMB (-15 / 6.5), `1883` MQTT (-15 / 6.5), `1935` RTMP (-15 / 5.9), `3389` RDP (-15 / 6.5), `5683` CoAP UDP (-15 / 5.8), `8080` HTTP-Alt (-15 / 5.8), `8081` MJPEG (-15 / 6.1), `8554` RTSP-Alt (-15 / 6.5), `8888` HTTP-Alt (-15 / 5.4), `554` RTSP (-10 / 6.5) |
| **LOW (Penalty)** | 3 | `9100` JetDirect RAW (-10 / 4.3), `5353` mDNS UDP (-5 / 3.1), `6668` Tuya LAN (-5 / 3.7) |
| **LOW (0-Penalty Ref)** | 2 | `22` SSH (0 / 3.1), `443` HTTPS (0 / 0.0) — encrypted reference entries, never penalised |

*\*Ports `69` (TFTP) and `161` (SNMP) reside in `VulnerabilityDatabase` for on-demand evaluation via `CustomPortScanScreen`, while the 33 automated residential scan ports comprise 30 TCP probes (`22` risky + `2` encrypted `22/443` + `6` identification ports `631, 1400, 7000, 8008, 8443, 62078`) plus 3 Phase-0 UDP services (`1900, 5353, 5683`).*

*Table 5.4: On-Device Random Forest v2.1 Feature Vector Definition (18 Features)*

| Index | Feature Name | Type / Range | Role in Anomaly Profiling & XAI |
| :---: | :--- | :--- | :--- |
| 0 | `category_id` | Integer `0–7` | Encodes inferred device role (excluded from actionable XAI drivers) |
| 1–3 | `open_port_count`, `insecure_port_count`, `insecure_ratio` | Count / `[0,1]` | Measures total exposure density and ratio of unencrypted services |
| 4–6 | `has_telnet_backdoor`, `has_legacy_cleartext`, `has_http_plain` | Binary `{0,1}` | Flags Telnet (`23/2323`), legacy cleartext (`21/69/161/5900`), and HTTP (`80/8080/8888`) |
| 7 | `has_https_or_ssh` | Binary `{0,1}` | Protective signal (`443/8443/22`); inverted in XAI attribution |
| 8–12 | `has_camera_stream`, `has_iot_protocol`, `has_upnp_ssdp`, `has_workstation_svc`, `has_db_port` | Binary `{0,1}` | Flags surveillance (`554/8000/8554/37777`), IoT (`1883/5683/6668`), UPnP (`1900`), PC (`135/445/3389`), and DB (`3306/5432/6379/27017`) |
| 13 | `has_printer_or_media` | Binary `{0,1}` | Context indicator (`631/1400/7000/8008/9100/62078`); debiased in v2.1, excluded from XAI |
| 14–16 | `has_banner_leak`, `max_cvss_score`, `rtt_ms_capped` | Binary / `0–10` / `ms` | Service banner disclosure, peak CVSS v3.1 score, and equalised RTT (excluded from XAI) |
| 17 | `is_trusted` | Binary `{0,1}` | Homeowner whitelist state; protective signal inverted in XAI attribution |

### 5.7.3 Automated CI/CD Deployment and Release Packaging
`.github/workflows/build_apk.yml` executes a reproducible release pipeline on every push to `main`: scaffolding the Android project under production package `com.ivan.wifi_guardian_app`, injecting R8/ProGuard rules and optional Play Store keystore credentials from GitHub Secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`), generating transparent adaptive icons via Pillow, running `flutter analyze` and `flutter test`, building both the release `.apk` and Play Store `.aab` with icon tree-shaking enabled, generating `.apk.sha256`, and publishing verified binaries to GitHub Releases.

## 5.8 Security Measures

### 5.8.1 Input Validation, Sanitisation, and Target Guarding
All user-entered hostnames or IP targets in `CustomPortScanScreen` and `PingDiagnosticScreen` pass through `NetworkInfoService.normalizeTargetHost()` and post-DNS `resolveAllowedLocalTarget()`, strictly rejecting public IPv4/IPv6 addresses, decimal/hexadecimal integer IP encodings (`134744072`, `0x08080808`), octal leading zeros (`010.010.010.010`), and URL userinfo spoofs (`http://192.168.0.1@evil.com`). Exported CSV reports neutralise spreadsheet formula/DDE injection (`=`, `+`, `-`, `@`, `|`), while HTML and Markdown reports escape HTML tags, backticks, and pipe delimiters. Gateway HTTPS redirect checks enforce strict same-host IP equality (`isValidGatewayHttpsRedirect`), and DNS decompression enforces a 16-jump pointer loop guard.

### 5.8.2 Access Control and Operational Mode Separation
Rather than multi-tenant RBAC (unnecessary in a local single-user mobile app), access control is enforced at two boundaries: (1) separation between simplified Family Mode and advanced Expert Mode (hiding custom port sweeping and engine tuning from casual household members); and (2) strict anti-piggybacking whitelist governance, where newly discovered hosts remain flagged as `NEW` across repeated scans until explicitly approved by the homeowner, and any MAC address change on a previously trusted IP immediately re-triggers a spoofing alert.

### 5.8.3 Error Handling and Defensive Resilience
Every native Kotlin call wraps `SecurityException`, `SocketTimeoutException`, `NoRouteToHostException`, and `TransactionTooLargeException` cleanly, returning structured empty/false fallbacks rather than crashing the Activity. `MainActivity` uses a bounded 72-thread `ThreadPoolExecutor` with 30-second core thread timeout, `CopyOnWriteArrayList` for concurrent `NsdManager` listeners, and an `AtomicLong` `scanSession` guard preventing stale scans from releasing an active scan's locks.

## 5.9 Challenges Encountered and Solutions

### 5.9.1 Technical Challenges Encountered
Five major engineering challenges surfaced during mobile development and testing:
1. **Android 11–15 Non-Root Discovery Blindness:** SELinux blocked `/proc/net/arp`, leaving firewalled Windows laptops and silent Android/iOS handsets invisible to standard TCP connect sweeps.
2. **Wi-Fi DTIM Buffer Drops and Proxy-ARP False Positives:** Aggressive parallel scanning overflowed router multicast/broadcast CAB queues, while enterprise/hotel Proxy-ARP networks could trigger false stealth hits.
3. **Machine Learning Shortcut Learning in AI v2.0:** Stress testing the initial v2.0 model (`N = 12,000`) revealed two subtle blind spots: a MacBook exposing both AirPlay (`7000`) and critical Redis (`6379`) was downgraded by a `has_printer_or_media` shortcut, and a NAS with five safe ports plus Telnet (`23`) fell below an `insecure_ratio <= 0.167` threshold.
4. **Cross-Network Whitelist Contamination and Demo Pollution:** Devices on identical `192.168.1.0/24` hotel and home subnets previously collided in flat JSON storage, and ticking fix steps in Demo Mode polluted real disk state.
5. **Narrow-Screen High-Font-Scale Overflows:** Under 360 × 640 dp screens at 1.5× accessibility scaling, device-tile badges, scan ETA rows, and the RF channel bar chart overflowed vertically or horizontally.

### 5.9.2 Engineering Solutions Implemented
Table 5.5 pairs each challenge with its verified engineering resolution.

*Table 5.5: Key Implementation Challenges and Engineering Solutions*

| Challenge | Verified Engineering Solution | Affected Module(s) |
| :--- | :--- | :--- |
| Android 11–15 `/proc/net/arp` ban | Built native Kotlin `probeL2ArpOracle` (3,650 ms TCP timeout vs. ~3,050 ms `EHOSTUNREACH`) + unprivileged `IPPROTO_ICMP` + 6-protocol naming + `NsdManager` | `MainActivity.kt`, `ScannerService`, `LanIdentityService` |
| DTIM packet drops & Proxy-ARP | Enforced 4 ms ICMP pacing, 13 ms ARP pacing (~7.5 req/100 ms), 5–10 host TCP batches, and a wave/total Proxy-ARP rejection threshold (`> 35` or `>= wave - 1`) | `MainActivity.kt`, `ScannerService` |
| AI v2.0 shortcut learning & XAI bug | Debiased corpus to v2.1 (`N = 14,000`), injected mixed-benign + critical corner cases, equalised RTT distributions across classes, fixed `seenInTree` order in XAI, and enforced 11/11 stress assertions | `train_local_ai_colab.ipynb`, `LocalAiForest` |
| Cross-network & Demo pollution | Migrated `HistoryService` to schema v2 buckets keyed by `<ssid>\|<cidr>`, added atomic `.tmp -> rename` I/O, and isolated Demo checklists in memory | `HistoryService`, `AppStoragePaths` |
| 360 dp × 1.5× UI overflows | Wrapped rows in `Expanded`/`Flexible`/`Wrap`, moved tile meta-chips into subtitles, expanded channel chart height to `152 dp` with `height: 1.05`, and locked CI with an automated 360 dp × 1.5× widget test | `DashboardScreen`, `WifiHealthScreen`, `DeviceDetailScreen`, `test/smoke_test.dart` |

## 5.10 Summary

This chapter documented the full implementation of *Wi-Fi Security Guardian* across Dart, Kotlin, and Google Colab, following the four-tier design in Chapter 4 while resolving practical non-root Android, machine learning debiasing, atomic persistence, and small-screen UX challenges. Chapter 6 presents the unit, integration, system, security, machine learning, usability, and acceptance evaluation verifying the finished system.

---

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

---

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

---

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

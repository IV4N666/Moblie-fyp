import 'dart:convert';
import '../models/device_model.dart';
import '../models/security_model.dart';
import 'vulnerability_db.dart';

class ReportExportService {
  static String escapeCsvField(String s) {
    final cleaned = s.replaceAll('\r', ' ').replaceAll('\n', ' ');
    final trimmed = cleaned.trimLeft();
    final isFormula = RegExp(r'^[=+\-@|\t\r]').hasMatch(trimmed) &&
        num.tryParse(trimmed) == null;
    final safe = isFormula ? "'$cleaned" : cleaned;
    return '"${safe.replaceAll('"', '""')}"';
  }

  static String _displaySsid(NetworkAuditResult audit, bool isZh, bool redact) {
    if (redact) return isZh ? '[已脱敏 Wi-Fi]' : '[Redacted Wi-Fi]';
    return audit.wifiSsid ?? (isZh ? '家庭 Wi-Fi' : 'Home Wi-Fi');
  }

  static String _displayMac(String? mac, bool redact) {
    if (mac == null || mac.isEmpty) return 'N/A';
    if (!redact) return mac;
    final parts = mac.split(':');
    if (parts.length == 6) {
      return '${parts[0]}:${parts[1]}:${parts[2]}:**:**:**';
    }
    return '**:**:**:**:**:**';
  }

  static String _displayName(
      DiscoveredDevice dev, bool isZh, bool redact) {
    if (!redact) return dev.displayName;
    if (dev.customAlias != null && dev.customAlias!.trim().isNotEmpty) {
      return dev.hostname.isNotEmpty
          ? dev.hostname
          : '${dev.categoryLocalizedName(isZh)} (${dev.ip.split('.').last})';
    }
    return dev.displayName;
  }

  /// Generates a formula-injection-safe RFC 4180 CSV inventory report
  static String generateCsvReport(
    NetworkAuditResult audit, {
    bool isZh = false,
    bool redactPrivacy = false,
  }) {
    final buffer = StringBuffer();
    buffer.writeln(isZh
        ? 'IP地址,MAC地址,设备名称,品牌厂商,设备类型,延迟ms,安全评分,开放端口,安全隐患'
        : 'IP,MAC,Hostname,Vendor,Category,RTT_ms,Score,OpenPorts,Vulnerabilities');
    final devices = audit.devices.cast<DiscoveredDevice>();
    for (final dev in devices) {
      final portsStr =
          dev.openPorts.map((p) => '${p.port}(${p.serviceName})').join(';');
      final vulnsStr = dev.vulnerabilities.map((v) => v.id).join(';');
      buffer.writeln([
        escapeCsvField(dev.ip),
        escapeCsvField(_displayMac(dev.macAddress, redactPrivacy)),
        escapeCsvField(_displayName(dev, isZh, redactPrivacy)),
        escapeCsvField(dev.vendor),
        escapeCsvField(dev.categoryLocalizedName(isZh)),
        '${dev.responseTimeMs}',
        '${dev.securityScore}',
        escapeCsvField(portsStr),
        escapeCsvField(vulnsStr),
      ].join(','));
    }
    return buffer.toString();
  }

  static String escapeMdCell(String s) => s
      .replaceAll('\r', ' ')
      .replaceAll('\n', ' ')
      .replaceAll('|', r'\|')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('`', "'")
      .replaceAll('[', r'\[')
      .replaceAll(']', r'\]');

  /// Generates a bilingual Markdown Network Security Audit Report (with optional privacy redaction)
  static String generateMarkdownReport(
    NetworkAuditResult audit, {
    bool isZh = false,
    bool redactPrivacy = false,
  }) {
    final buffer = StringBuffer();
    final dateStr = audit.scanTimestamp.toLocal().toString().split('.')[0];
    final ssidText = _displaySsid(audit, isZh, redactPrivacy);

    buffer.writeln(isZh
        ? '# 🛡️ 家庭 Wi-Fi 安全卫士 — 网络安全体检报告'
        : '# 🛡️ Wi-Fi Security Guardian — Network Security Audit Report');
    buffer.writeln();
    if (redactPrivacy) {
      buffer.writeln(isZh
          ? '> 🔒 **隐私脱敏模式已开启**：Wi-Fi 名称、设备 MAC 尾号与自定义备注已自动隐藏。'
          : '> 🔒 **Privacy Redaction Active**: Wi-Fi SSID, MAC suffixes, and personal aliases are masked.');
      buffer.writeln();
    }
    buffer.writeln(isZh ? '**生成时间：** $dateStr' : '**Generated on:** $dateStr');
    buffer.writeln(isZh
        ? '**目标网络 (SSID)：** ${escapeMdCell(ssidText)}'
        : '**Target Network (SSID):** ${escapeMdCell(ssidText)}');
    buffer.writeln(isZh
        ? '**网络子网：** ${escapeMdCell(audit.cidrLabel)}'
        : '**Subnet:** ${escapeMdCell(audit.cidrLabel)}');
    buffer.writeln(isZh
        ? '**路由器网关 IP：** ${audit.gatewayIp ?? "N/A"}'
        : '**Gateway Router IP:** ${audit.gatewayIp ?? "N/A"}');
    buffer.writeln(isZh
        ? '**本机检测 IP：** ${audit.localIp}'
        : '**Auditor Device IP:** ${audit.localIp}');
    buffer.writeln();
    buffer.writeln('---');
    buffer.writeln();

    // Executive Summary
    buffer.writeln(isZh ? '## 📊 总体安全概览' : '## 📊 Executive Summary');
    buffer.writeln();
    buffer.writeln(isZh
        ? '- **综合安全评分：** **${audit.overallScore} / 100**'
        : '- **Overall Security Hygiene Score:** **${audit.overallScore} / 100**');
    buffer.writeln(isZh
        ? '- **风险评级：** **${audit.tier.localizedName(true)}**（${audit.tier.localizedDescription(true)}）'
        : '- **Risk Classification:** **${audit.scoreHealthRating}** (${audit.scoreDescription})');
    buffer.writeln(isZh
        ? '- **已扫描联网设备：** ${audit.devices.length} 台'
        : '- **Total Devices Scanned:** ${audit.devices.length}');
    buffer.writeln(isZh
        ? '- **待修复风险设备：** ${audit.devices.where((d) => (d as DiscoveredDevice).hasIssues).length} 台'
        : '- **Vulnerable Devices:** ${audit.devices.where((d) => (d as DiscoveredDevice).hasIssues).length}');
    buffer.writeln(isZh
        ? '- **发现唯一隐患类型：** ${audit.allIssues.length} 项'
        : '- **Unique Vulnerability Types:** ${audit.allIssues.length}');
    buffer.writeln(isZh
        ? '  - 严重高危 (Critical)：${audit.criticalIssueCount}'
        : '  - Critical Risks: ${audit.criticalIssueCount}');
    buffer.writeln(isZh
        ? '  - 高风险 (High)：${audit.highIssueCount}'
        : '  - High Risks: ${audit.highIssueCount}');
    buffer.writeln(isZh
        ? '  - 中风险 (Medium)：${audit.mediumIssueCount}'
        : '  - Medium Risks: ${audit.mediumIssueCount}');
    buffer.writeln(isZh
        ? '  - 低风险 (Low)：${audit.lowIssueCount}'
        : '  - Low Risks: ${audit.lowIssueCount}');
    buffer.writeln();
    buffer.writeln('---');
    buffer.writeln();

    // Device Inventory Table
    buffer.writeln(
        isZh ? '## 📱 联网设备清单' : '## 📱 Device Discovery & Scan Results');
    buffer.writeln();
    buffer.writeln(isZh
        ? '| # | IP 地址 | MAC 地址 | 设备名称 / 厂商 | 自家信任 | 评分 | 安全等级 |'
        : '| # | IP Address | MAC Address | Device / Manufacturer | Trusted | Score | Risk Tier |');
    buffer.writeln('| :--- | :--- | :--- | :--- | :--- | :--- | :--- |');

    int counter = 1;
    for (final dev in audit.devices) {
      final device = dev as DiscoveredDevice;
      final devScore = device.securityScore;
      final tier = SecurityTierExtension.fromScore(devScore);
      final mac = _displayMac(device.macAddress, redactPrivacy);
      final name = _displayName(device, isZh, redactPrivacy);
      final trustedStr =
          device.isTrusted ? (isZh ? '是' : 'Yes') : (isZh ? '否' : 'No');
      buffer.writeln(
          '| $counter | `${device.ip}` | `$mac` | ${escapeMdCell(name)} (${escapeMdCell(device.vendor)}) | $trustedStr | $devScore/100 | **${tier.localizedName(isZh)}** |');
      counter++;
    }
    buffer.writeln();
    buffer.writeln('---');
    buffer.writeln();

    // Detailed Device Assessments
    buffer.writeln(isZh
        ? '## 🔍 风险设备明细与修复指南'
        : '## 🔍 Detailed Vulnerability & Technical Intelligence');
    buffer.writeln();

    final riskyDevices = audit.devices
        .where((d) => (d as DiscoveredDevice).hasIssues)
        .cast<DiscoveredDevice>()
        .toList();

    if (riskyDevices.isEmpty) {
      buffer.writeln(isZh
          ? '🎉 **当前家庭网络未发现未加密服务或明显安全隐患！**'
          : '🎉 **No security risks or unencrypted services were identified on your network!**');
      buffer.writeln();
    } else {
      int itemCounter = 1;
      for (final device in riskyDevices) {
        final devScore = device.securityScore;
        final tier = SecurityTierExtension.fromScore(devScore);
        final name = _displayName(device, isZh, redactPrivacy);
        final mac = _displayMac(device.macAddress, redactPrivacy);

        buffer.writeln(isZh
            ? '### 设备 $itemCounter：${escapeMdCell(name)} (`${device.ip}`)'
            : '### Device $itemCounter: ${escapeMdCell(name)} (`${device.ip}`)');
        buffer.writeln(isZh
            ? '- **设备类型：** ${device.categoryLocalizedName(true)}'
            : '- **Category:** ${device.categoryDisplayName}');
        buffer.writeln(isZh ? '- **MAC 地址：** $mac' : '- **MAC Address:** $mac');
        buffer.writeln(isZh
            ? '- **品牌厂商：** ${escapeMdCell(device.vendor)}'
            : '- **Manufacturer:** ${escapeMdCell(device.vendor)}');
        buffer.writeln(isZh
            ? '- **响应延迟：** ${device.responseTimeMs} ms'
            : '- **Round-Trip Latency:** ${device.responseTimeMs} ms');
        buffer.writeln(isZh
            ? '- **单机安全分：** **$devScore / 100 (${tier.localizedName(true)})**'
            : '- **Device Security Score:** **$devScore / 100 (${tier.displayName})**');
        buffer.writeln();

        buffer.writeln(isZh
            ? '**开放风险端口与专业评级：**'
            : '**Open Ports & Technical Classification:**');
        buffer.writeln(isZh
            ? '| 协议/端口 | 安全隐患 | 风险级别 | CVSS v3.1 | CWE / OWASP IoT | 扣分 |'
            : '| Port | Vulnerability | Risk | CVSS v3.1 | CWE / OWASP IoT | Penalty |');
        buffer.writeln('| :--- | :--- | :--- | :--- | :--- | :--- |');
        for (final vuln in device.vulnerabilities) {
          buffer.writeln(
              '| ${vuln.transportProtocol} | ${escapeMdCell(vuln.localizedTitle(isZh))} | ${vuln.riskLevel.localizedName(isZh)} | ${vuln.cvssScore} | ${vuln.cweId.split(":").first} / ${vuln.owaspIotCategory.split(":").first} | -${vuln.penaltyPoints} |');
        }
        buffer.writeln();

        final banners = device.openPorts
            .where((p) => p.banner != null && p.banner!.isNotEmpty)
            .toList();
        if (banners.isNotEmpty) {
          buffer.writeln(
              isZh ? '**检测到的服务指纹 (Banner)：**' : '**Observed Service Banners:**');
          for (final p in banners) {
            buffer.writeln(
                '  - ${isZh ? "端口" : "Port"} `${p.port}`: `${escapeMdCell(p.banner!)}`');
          }
          buffer.writeln();
        }

        buffer.writeln(
            isZh ? '**傻瓜式分步修复指南：**' : '**Step-by-Step Remediation Guide:**');
        for (final vuln in device.vulnerabilities) {
          for (final step in vuln.howToFixSteps) {
            buffer.writeln(
                '  - **[${isZh ? "端口" : "Port"} ${vuln.affectedPort}] ${step.localizedAction(isZh)}**: ${step.localizedDetails(isZh)}');
          }
        }
        buffer.writeln();
        itemCounter++;
        buffer.writeln('---');
      }
    }

    if (isZh) {
      buffer.writeln('## 🛡️ 家庭 Wi-Fi 通用加固清单');
      buffer.writeln('1. 修改路由器、摄像头与智能家居中枢的出厂默认管理员密码。');
      buffer.writeln('2. 关闭不必要的明文或高危服务（Telnet、纯 HTTP、FTP、UPnP、打印机 9100）。');
      buffer.writeln('3. 将监控摄像头与廉价智能小家电隔离到路由器的“访客 Wi-Fi”。');
      buffer.writeln('4. 优先启用加密通信协议（WPA2-AES/WPA3、HTTPS、SSH、MQTTS）。');
      buffer.writeln('5. 定期升级路由器与智能设备官方固件。');
      buffer.writeln();
      buffer.writeln('*本报告由家庭 Wi-Fi 安全卫士在本地离线生成（0 云端上传）。*');
    } else {
      buffer.writeln('## 🛡️ General Home Network Hardening Checklist');
      buffer.writeln(
          '1. Change default administrative passwords on all routers, cameras, and IoT hubs.');
      buffer.writeln(
          '2. Disable unnecessary cleartext services (Telnet, plain HTTP, FTP, UPnP, RAW 9100).');
      buffer.writeln(
          '3. Isolate smart home appliances and IP cameras onto a separate Guest Wi-Fi / IoT VLAN.');
      buffer.writeln(
          '4. Enforce encrypted protocols (WPA2-AES/WPA3, HTTPS, SSH, SFTP, MQTTS over TLS).');
      buffer.writeln(
          '5. Keep router and smart device firmware updated regularly.');
      buffer.writeln();
      buffer.writeln(
          '*Report generated 100% locally offline by Wi-Fi Security Guardian.*');
    }

    return buffer.toString();
  }

  /// Generates structured JSON export for SIEM / automated compliance workflows
  static String generateJsonReport(
    NetworkAuditResult audit, {
    bool isZh = false,
    bool redactPrivacy = false,
  }) {
    final devices = audit.devices.cast<DiscoveredDevice>().toList();
    final payload = {
      'reportVersion': '2.1',
      'generator': 'Wi-Fi Security Guardian',
      'language': isZh ? 'zh' : 'en',
      'privacyRedacted': redactPrivacy,
      'generatedAt': audit.scanTimestamp.toIso8601String(),
      'network': {
        'ssid': _displaySsid(audit, isZh, redactPrivacy),
        'subnet': audit.cidrLabel,
        'prefixLength': audit.prefixLength,
        'gatewayIp': audit.gatewayIp,
        'auditorIp': audit.localIp,
      },
      'summary': {
        'overallScore': audit.overallScore,
        'tier': audit.scoreHealthRating,
        'tierDescription': audit.tier.localizedDescription(isZh),
        'totalDevices': devices.length,
        'vulnerableDevices': devices.where((d) => d.hasIssues).length,
        'severityCounts': {
          'critical': audit.criticalIssueCount,
          'high': audit.highIssueCount,
          'medium': audit.mediumIssueCount,
          'low': audit.lowIssueCount,
        },
      },
      'devices': devices.map((d) {
        final devScore = d.securityScore;
        return {
          'ip': d.ip,
          'macAddress':
              redactPrivacy ? _displayMac(d.macAddress, true) : d.macAddress,
          'displayName': _displayName(d, isZh, redactPrivacy),
          'hostname': d.hostname,
          'vendor': d.vendor,
          'category': d.category.name,
          'isTrusted': d.isTrusted,
          'responseTimeMs': d.responseTimeMs,
          'securityScore': devScore,
          'riskTier': SecurityTierExtension.fromScore(devScore).displayName,
          'openPorts': d.openPorts
              .map((p) => {
                    'port': p.port,
                    'serviceName': p.serviceName,
                    'isSecure': p.isSecure,
                    if (p.banner != null) 'banner': p.banner,
                  })
              .toList(),
          'vulnerabilities': d.vulnerabilities
              .map((v) => {
                    'id': v.id,
                    'port': v.affectedPort,
                    'protocol': v.transportProtocol,
                    'title': v.localizedTitle(isZh),
                    'riskLevel': v.riskLevel.displayName,
                    'penaltyPoints': v.penaltyPoints,
                    'cvssScore': v.cvssScore,
                    'cvssVector': v.cvssVector,
                    'cwe': v.cweId,
                    'owaspIot': v.owaspIotCategory,
                  })
              .toList(),
        };
      }).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Generates a standalone, bilingual HTML Audit Report with inline CSS and colored risk badges.
  static String generateHtmlReport(
    NetworkAuditResult audit, {
    bool isZh = false,
    bool redactPrivacy = false,
  }) {
    final dateStr = audit.scanTimestamp.toLocal().toString().split('.')[0];
    final devices = audit.devices.cast<DiscoveredDevice>().toList();
    final ssidText = _displaySsid(audit, isZh, redactPrivacy);

    int excellentCount = 0;
    int goodCount = 0;
    int fairCount = 0;
    int poorCount = 0;
    int criticalCount = 0;

    for (final d in devices) {
      final s = d.securityScore;
      if (s >= 90) {
        excellentCount++;
      } else if (s >= 75) {
        goodCount++;
      } else if (s >= 60) {
        fairCount++;
      } else if (s >= 40) {
        poorCount++;
      } else {
        criticalCount++;
      }
    }

    final buffer = StringBuffer();
    buffer.writeln('<!DOCTYPE html>');
    buffer.writeln('<html lang="${isZh ? "zh-Hans" : "en"}">');
    buffer.writeln('<head>');
    buffer.writeln('<meta charset="UTF-8">');
    buffer.writeln(
        '<meta name="viewport" content="width=device-width, initial-scale=1.0">');
    buffer.writeln(isZh
        ? '<title>家庭 Wi-Fi 安全卫士 — 安全体检报告</title>'
        : '<title>Wi-Fi Security Guardian — Audit Report</title>');
    buffer.writeln('<style>');
    buffer.writeln(
        'body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; background-color: #faf8f5; color: #3e2723; margin: 0; padding: 24px; }');
    buffer.writeln(
        '.container { max-width: 920px; margin: 0 auto; background: #fff; border-radius: 18px; box-shadow: 0 4px 20px rgba(109,76,65,0.08); overflow: hidden; border: 1px solid #eae2dc; }');
    buffer.writeln(
        '.header { background: linear-gradient(135deg, #6d4c41 0%, #8d6e63 100%); color: #fff; padding: 28px; text-align: center; }');
    buffer.writeln(
        '.header h1 { margin: 0 0 6px 0; font-size: 24px; letter-spacing: -0.3px; }');
    buffer.writeln('.header p { margin: 0; font-size: 13px; opacity: 0.92; }');
    buffer.writeln('.content { padding: 26px; }');
    buffer.writeln(
        'h2 { font-size: 17px; color: #4e342e; border-bottom: 2px solid #f5efeb; padding-bottom: 8px; margin-top: 24px; }');
    buffer.writeln(
        'table { width: 100%; border-collapse: collapse; margin-top: 12px; margin-bottom: 20px; font-size: 13px; }');
    buffer.writeln(
        'th, td { padding: 10px 12px; text-align: left; border-bottom: 1px solid #eae2dc; }');
    buffer.writeln(
        'th { background-color: #faf8f5; color: #5d4037; font-weight: 600; }');
    buffer.writeln(
        '.badge { display: inline-block; padding: 3px 8px; border-radius: 6px; font-size: 11px; font-weight: bold; color: #fff; }');
    buffer.writeln('.badge-excellent { background-color: #2d6a4f; }');
    buffer.writeln('.badge-good { background-color: #52796f; }');
    buffer.writeln('.badge-fair { background-color: #c88a2e; }');
    buffer.writeln('.badge-poor { background-color: #d97706; }');
    buffer.writeln('.badge-critical { background-color: #991b1b; }');
    buffer.writeln('.badge-low { background-color: #52796f; }');
    buffer.writeln('.badge-medium { background-color: #d97706; }');
    buffer.writeln('.badge-high { background-color: #c53030; }');
    buffer.writeln('.badge-info { background-color: #64748b; }');
    buffer.writeln(
        '.bar-row { display: flex; align-items: center; margin-bottom: 8px; font-size: 12px; }');
    buffer.writeln('.bar-label { width: 140px; font-weight: 600; }');
    buffer.writeln(
        '.bar-track { flex-grow: 1; height: 10px; background: #eae2dc; border-radius: 5px; overflow: hidden; margin: 0 10px; }');
    buffer.writeln('.bar-fill { height: 100%; border-radius: 5px; }');
    buffer.writeln(
        '.device-card { background: #fff; border: 1px solid #eae2dc; border-radius: 14px; padding: 16px; margin-bottom: 16px; }');
    buffer.writeln(
        '.device-title { font-size: 15px; font-weight: bold; color: #4e342e; margin-bottom: 6px; }');
    buffer.writeln(
        '.rec-list { margin: 8px 0 0 16px; padding: 0; font-size: 13px; line-height: 1.5; color: #5d4037; }');
    buffer.writeln(
        '.meta-pill { display: inline-block; background: #faf8f5; border: 1px solid #eae2dc; border-radius: 6px; padding: 2px 6px; font-size: 11px; font-family: monospace; margin-right: 4px; }');
    buffer.writeln('</style>');
    buffer.writeln('</head>');
    buffer.writeln('<body>');
    buffer.writeln('<div class="container">');

    buffer.writeln('<div class="header">');
    buffer.writeln(isZh
        ? '<h1>🛡️ 家庭 Wi-Fi 安全卫士 — 安全体检报告</h1>'
        : '<h1>🛡️ Wi-Fi Security Guardian — Audit Report</h1>');
    buffer.writeln(
        '<p>${isZh ? "生成时间" : "Generated"}: $dateStr | ${isZh ? "网络" : "Network"}: ${_esc(ssidText)} (${_esc(audit.cidrLabel)})</p>');
    buffer.writeln('</div>');

    buffer.writeln('<div class="content">');

    buffer.writeln(isZh ? '<h2>📊 总体安全概览</h2>' : '<h2>📊 Executive Summary</h2>');
    buffer.writeln('<table>');
    buffer.writeln(
        '<tr><td><strong>${isZh ? "已扫描联网设备数" : "Total Devices Scanned"}</strong></td><td>${devices.length}</td></tr>');
    buffer.writeln(
        '<tr><td><strong>${isZh ? "家庭网络安全综合评分" : "Network Security Hygiene Score"}</strong></td><td><strong>${audit.overallScore}/100 — ${_esc(audit.tier.localizedName(isZh))}</strong> (${_esc(audit.tier.localizedDescription(isZh))})</td></tr>');
    buffer.writeln(
        '<tr><td>${isZh ? "极佳 (90–100)" : "Excellent (90–100)"}</td><td>$excellentCount</td></tr>');
    buffer.writeln(
        '<tr><td>${isZh ? "良好 (75–89)" : "Good (75–89)"}</td><td>$goodCount</td></tr>');
    buffer.writeln(
        '<tr><td>${isZh ? "一般 (60–74)" : "Fair (60–74)"}</td><td>$fairCount</td></tr>');
    buffer.writeln(
        '<tr><td>${isZh ? "较差 (40–59)" : "Poor (40–59)"}</td><td>$poorCount</td></tr>');
    buffer.writeln(
        '<tr><td>${isZh ? "高危 (&lt;40)" : "Critical (&lt;40)"}</td><td>$criticalCount</td></tr>');
    buffer.writeln('</table>');

    final totalDevs = devices.isEmpty ? 1 : devices.length;
    buffer.writeln(isZh ? '<h2>📈 设备风险分布</h2>' : '<h2>📈 Risk Level Distribution</h2>');
    buffer.writeln(
        '<div class="bar-row"><span class="bar-label" style="color:#2d6a4f">${isZh ? "极佳 (90-100)" : "Excellent (90-100)"}</span><div class="bar-track"><div class="bar-fill" style="width:${(excellentCount / totalDevs * 100).toInt()}%; background:#2d6a4f"></div></div><span>$excellentCount</span></div>');
    buffer.writeln(
        '<div class="bar-row"><span class="bar-label" style="color:#52796f">${isZh ? "良好 (75-89)" : "Good (75-89)"}</span><div class="bar-track"><div class="bar-fill" style="width:${(goodCount / totalDevs * 100).toInt()}%; background:#52796f"></div></div><span>$goodCount</span></div>');
    buffer.writeln(
        '<div class="bar-row"><span class="bar-label" style="color:#c88a2e">${isZh ? "一般 (60-74)" : "Fair (60-74)"}</span><div class="bar-track"><div class="bar-fill" style="width:${(fairCount / totalDevs * 100).toInt()}%; background:#c88a2e"></div></div><span>$fairCount</span></div>');
    buffer.writeln(
        '<div class="bar-row"><span class="bar-label" style="color:#d97706">${isZh ? "较差 (40-59)" : "Poor (40-59)"}</span><div class="bar-track"><div class="bar-fill" style="width:${(poorCount / totalDevs * 100).toInt()}%; background:#d97706"></div></div><span>$poorCount</span></div>');
    buffer.writeln(
        '<div class="bar-row"><span class="bar-label" style="color:#c53030">${isZh ? "高危 (&lt;40)" : "Critical (&lt;40)"}</span><div class="bar-track"><div class="bar-fill" style="width:${(criticalCount / totalDevs * 100).toInt()}%; background:#c53030"></div></div><span>$criticalCount</span></div>');

    buffer.writeln(isZh
        ? '<h2>📱 联网设备发现清单</h2>'
        : '<h2>📱 Device Discovery & Scan Results</h2>');
    buffer.writeln('<table>');
    buffer.writeln(isZh
        ? '<tr><th>#</th><th>IP 地址</th><th>MAC 地址</th><th>设备 / 厂商</th><th>评分</th><th>风险等级</th></tr>'
        : '<tr><th>#</th><th>IP Address</th><th>MAC Address</th><th>Device / Vendor</th><th>Score</th><th>Risk Level</th></tr>');
    int devIdx = 1;
    for (final dev in devices) {
      final s = dev.securityScore;
      final tier = SecurityTierExtension.fromScore(s);
      final badgeClass = 'badge-${tier.name.toLowerCase()}';
      final name = _displayName(dev, isZh, redactPrivacy);
      final mac = _displayMac(dev.macAddress, redactPrivacy);
      buffer.writeln(
          '<tr><td>$devIdx</td><td><code>${_esc(dev.ip)}</code></td><td>${_esc(mac)}</td><td>${_esc(name)} <small style="color:#6d4c41">(${_esc(dev.vendor)})</small></td><td>$s/100</td><td><span class="badge $badgeClass">${_esc(tier.localizedName(isZh))}</span></td></tr>');
      devIdx++;
    }
    buffer.writeln('</table>');

    buffer.writeln(isZh
        ? '<h2>🔍 单机安全明细与修复建议</h2>'
        : '<h2>🔍 Detailed Device Assessments</h2>');
    for (int i = 0; i < devices.length; i++) {
      final dev = devices[i];
      final s = dev.securityScore;
      final tier = SecurityTierExtension.fromScore(s);
      final badgeClass = 'badge-${tier.name.toLowerCase()}';
      final name = _displayName(dev, isZh, redactPrivacy);
      final mac = _displayMac(dev.macAddress, redactPrivacy);

      buffer.writeln('<div class="device-card">');
      buffer.writeln(
          '<div class="device-title">${isZh ? "设备" : "Device"} ${i + 1}: ${_esc(name)} (${_esc(dev.ip)})</div>');
      buffer.writeln(
          '<p style="margin:4px 0 10px 0; font-size:12px; color:#64748b;">MAC: ${_esc(mac)} | ${isZh ? "厂商" : "Vendor"}: ${_esc(dev.vendor)} | RTT: ${dev.responseTimeMs}ms | ${isZh ? "评分" : "Score"}: <strong>$s/100</strong> <span class="badge $badgeClass" style="margin-left:6px">${_esc(tier.localizedName(isZh))}</span></p>');

      if (dev.openPorts.isNotEmpty) {
        buffer.writeln('<table>');
        buffer.writeln(isZh
            ? '<tr><th>端口</th><th>服务与指纹</th><th>风险 / CVSS</th><th>技术分类说明</th></tr>'
            : '<tr><th>Port</th><th>Service &amp; Banner</th><th>Risk / CVSS</th><th>Technical Classification</th></tr>');
        for (final p in dev.openPorts) {
          final rawVuln = VulnerabilityDatabase.getVulnerabilityForPort(p.port);
          // Only treat entries with penaltyPoints > 0 as security risks (never flag safe 443/22 as LOW!)
          final vuln =
              (rawVuln != null && rawVuln.penaltyPoints > 0) ? rawVuln : null;
          final riskName = vuln != null
              ? vuln.riskLevel.localizedName(isZh)
              : (p.isSecure ? (isZh ? '安全' : 'SAFE') : (isZh ? '常规' : 'INFO'));
          final rBadge = vuln != null
              ? 'badge-${vuln.riskLevel.name.toLowerCase()}'
              : (p.isSecure ? 'badge-excellent' : 'badge-info');
          final cvssText =
              vuln != null && vuln.cvssScore > 0 ? ' (CVSS ${vuln.cvssScore})' : '';
          final bannerHtml = (p.banner != null && p.banner!.isNotEmpty)
              ? '<br><code style="font-size:11px;color:#6d4c41">${_esc(p.banner!)}</code>'
              : '';
          final techRef = vuln != null
              ? '<span class="meta-pill">${_esc(vuln.cweId.split(":").first)}</span><span class="meta-pill">${_esc(vuln.owaspIotCategory.split(":").first)}</span><br>${_esc(p.description)}'
              : _esc(p.description);
          buffer.writeln(
              '<tr><td><strong>${p.port}</strong></td><td>${_esc(p.serviceName)}$bannerHtml</td><td><span class="badge $rBadge">${_esc(riskName)}$cvssText</span></td><td>$techRef</td></tr>');
        }
        buffer.writeln('</table>');
      }

      if (dev.vulnerabilities.isNotEmpty) {
        buffer.writeln(isZh
            ? '<strong>分步修复建议：</strong>'
            : '<strong>Remediation Recommendations:</strong>');
        buffer.writeln('<ul class="rec-list">');
        for (final vuln in dev.vulnerabilities) {
          for (final step in vuln.howToFixSteps) {
            buffer.writeln(
                '<li><strong>${_esc(step.localizedAction(isZh))}:</strong> ${_esc(step.localizedDetails(isZh))}</li>');
          }
        }
        buffer.writeln('</ul>');
      } else {
        buffer.writeln(isZh
            ? '<p style="margin:4px 0 0 0; color:#2e7d32; font-size:12px;">✅ 该设备未发现未加密或存在安全隐患的开放服务。</p>'
            : '<p style="margin:4px 0 0 0; color:#2e7d32; font-size:12px;">✅ No unencrypted or vulnerable services found on this device.</p>');
      }

      buffer.writeln('</div>');
    }

    buffer.writeln('</div>');
    buffer.writeln('</div>');
    buffer.writeln('</body>');
    buffer.writeln('</html>');

    return buffer.toString();
  }

  static String _esc(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }
}

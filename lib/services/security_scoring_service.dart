import '../models/device_model.dart';
import '../models/security_model.dart';

class SecurityScoringService {
  /// Evaluates device-level security score (0 to 100) based on deterministic additive penalties
  static int calculateDeviceScore(DiscoveredDevice device) {
    int score = 100;
    for (final vuln in device.vulnerabilities) {
      score -= vuln.penaltyPoints;
    }
    return score.clamp(0, 100);
  }

  /// Evaluates the complete health and hygiene score (0 to 100) of the network
  /// following Section 3.8 & 4.3 of the FYP specification (mean device hygiene
  /// score weighted by critical exposure and excessive unidentified endpoints).
  static NetworkAuditResult evaluateNetworkHealth({
    required String subnet,
    int prefixLength = 24,
    required String localIp,
    required String gatewayIp,
    required String wifiSsid,
    required List<DiscoveredDevice> devices,
  }) {
    if (devices.isEmpty) {
      return NetworkAuditResult(
        subnet: subnet,
        prefixLength: prefixLength,
        localIp: localIp,
        gatewayIp: gatewayIp,
        wifiSsid: wifiSsid,
        overallScore: 100,
        scanTimestamp: DateTime.now(),
        devices: devices,
        allIssues: [],
      );
    }

    int sumDeviceScores = 0;
    int unknownUntrustedCount = 0;
    int criticalDevicesCount = 0;
    int highDevicesCount = 0;
    final List<SecurityVulnerability> allIssues = [];

    for (final device in devices) {
      final devScore = calculateDeviceScore(device);
      sumDeviceScores += devScore;

      if (device.category == DeviceCategory.unknown && !device.isTrusted) {
        unknownUntrustedCount++;
      }

      if (device.vulnerabilities.any((v) => v.riskLevel == RiskLevel.critical)) {
        criticalDevicesCount++;
      } else if (device.vulnerabilities.any((v) => v.riskLevel == RiskLevel.high)) {
        highDevicesCount++;
      }

      for (final vuln in device.vulnerabilities) {
        if (!allIssues.any((i) => i.id == vuln.id)) {
          allIssues.add(vuln);
        }
      }
    }

    // Sort issues by risk priority (CRITICAL -> HIGH -> MEDIUM -> LOW)
    allIssues.sort((a, b) {
      final cmp = b.riskLevel.priority.compareTo(a.riskLevel.priority);
      if (cmp != 0) return cmp;
      return b.penaltyPoints.compareTo(a.penaltyPoints);
    });

    int networkScore = (sumDeviceScores / devices.length).round();

    // Network-level penalty for active critical threats (e.g., Telnet/Mirai/unprotected DB)
    if (criticalDevicesCount > 0) {
      networkScore -= (criticalDevicesCount * 5).clamp(0, 15);
    }

    // Hygiene penalty for excessive unidentified & untrusted devices on primary Wi-Fi
    if (unknownUntrustedCount > 3) {
      networkScore -= 8;
    }

    // Prevent large-network mean dilution: a network with an active CRITICAL backdoor
    // can never be rated GOOD/EXCELLENT (capped at 69/FAIR), nor EXCELLENT with HIGH risk (84).
    if (criticalDevicesCount > 0 && networkScore > 69) {
      networkScore = 69;
    } else if (highDevicesCount > 0 && networkScore > 84) {
      networkScore = 84;
    }

    final finalScore = networkScore.clamp(0, 100);

    return NetworkAuditResult(
      subnet: subnet,
      prefixLength: prefixLength,
      localIp: localIp,
      gatewayIp: gatewayIp,
      wifiSsid: wifiSsid,
      overallScore: finalScore,
      scanTimestamp: DateTime.now(),
      devices: devices,
      allIssues: allIssues,
    );
  }
}

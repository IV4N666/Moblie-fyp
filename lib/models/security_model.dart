enum RiskLevel {
  low,
  medium,
  high,
  critical,
}

enum SecurityTier {
  excellent, // 90-100
  good,      // 75-89
  fair,      // 60-74
  poor,      // 40-59
  critical,  // 0-39
}

extension SecurityTierExtension on SecurityTier {
  String get displayName {
    switch (this) {
      case SecurityTier.excellent:
        return 'EXCELLENT';
      case SecurityTier.good:
        return 'GOOD';
      case SecurityTier.fair:
        return 'FAIR';
      case SecurityTier.poor:
        return 'POOR';
      case SecurityTier.critical:
        return 'CRITICAL';
    }
  }

  String localizedName(bool isZh) {
    if (!isZh) return displayName;
    switch (this) {
      case SecurityTier.excellent:
        return '极佳 (EXCELLENT)';
      case SecurityTier.good:
        return '良好 (GOOD)';
      case SecurityTier.fair:
        return '一般 (FAIR)';
      case SecurityTier.poor:
        return '较差 (POOR)';
      case SecurityTier.critical:
        return '高危 (CRITICAL)';
    }
  }

  String get description {
    switch (this) {
      case SecurityTier.excellent:
        return 'Protected & Optimal Security';
      case SecurityTier.good:
        return 'Minor Configuration Tweaks Needed';
      case SecurityTier.fair:
        return 'Moderate Risk - Attention Recommended';
      case SecurityTier.poor:
        return 'Elevated Risk - Remediation Required';
      case SecurityTier.critical:
        return 'Critical Threat Exposure - Immediate Action';
    }
  }

  String localizedDescription(bool isZh) {
    if (!isZh) return description;
    switch (this) {
      case SecurityTier.excellent:
        return '家庭网络防护完善，可以放心使用';
      case SecurityTier.good:
        return '整体安全良好，仅有少量设置可优化';
      case SecurityTier.fair:
        return '存在中等安全隐患，建议按下方清单逐步修复';
      case SecurityTier.poor:
        return '风险较高，部分设备暴露不安全服务，建议尽快处理';
      case SecurityTier.critical:
        return '发现严重安全漏洞，请立即按指引关闭高危端口或修改密码';
    }
  }

  static SecurityTier fromScore(int score) {
    if (score >= 90) return SecurityTier.excellent;
    if (score >= 75) return SecurityTier.good;
    if (score >= 60) return SecurityTier.fair;
    if (score >= 40) return SecurityTier.poor;
    return SecurityTier.critical;
  }
}

extension RiskLevelExtension on RiskLevel {
  String get displayName {
    switch (this) {
      case RiskLevel.critical:
        return 'CRITICAL';
      case RiskLevel.high:
        return 'HIGH';
      case RiskLevel.medium:
        return 'MEDIUM';
      case RiskLevel.low:
        return 'LOW';
    }
  }

  String localizedName(bool isZh) {
    if (!isZh) return displayName;
    switch (this) {
      case RiskLevel.critical:
        return '严重高危';
      case RiskLevel.high:
        return '高风险';
      case RiskLevel.medium:
        return '中风险';
      case RiskLevel.low:
        return '低风险';
    }
  }

  int get priority {
    switch (this) {
      case RiskLevel.critical:
        return 4;
      case RiskLevel.high:
        return 3;
      case RiskLevel.medium:
        return 2;
      case RiskLevel.low:
        return 1;
    }
  }
}

class FixStep {
  final int stepNumber;
  final String action;
  final String details;
  final String? actionZh;
  final String? detailsZh;
  final bool isCompleted;

  const FixStep({
    required this.stepNumber,
    required this.action,
    required this.details,
    this.actionZh,
    this.detailsZh,
    this.isCompleted = false,
  });

  String localizedAction(bool isZh) => (isZh && actionZh != null) ? actionZh! : action;
  String localizedDetails(bool isZh) => (isZh && detailsZh != null) ? detailsZh! : details;

  FixStep copyWith({
    int? stepNumber,
    String? action,
    String? details,
    String? actionZh,
    String? detailsZh,
    bool? isCompleted,
  }) {
    return FixStep(
      stepNumber: stepNumber ?? this.stepNumber,
      action: action ?? this.action,
      details: details ?? this.details,
      actionZh: actionZh ?? this.actionZh,
      detailsZh: detailsZh ?? this.detailsZh,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class SecurityVulnerability {
  final String id;
  final String title;
  final String? titleZh;
  final String summary;
  final String plainEnglishWhyDangerous;
  final String? plainChineseWhyDangerous;
  final String? familyAnalogy;
  final String? familyAnalogyZh;
  final RiskLevel riskLevel;
  final int penaltyPoints;
  final int affectedPort;
  final List<FixStep> howToFixSteps;

  // Professional / Expert cybersecurity intelligence metadata
  final String cweId;
  final String owaspIotCategory;
  final double cvssScore;
  final String cvssVector;
  final String transportProtocol;
  final String expertVerificationHint;

  const SecurityVulnerability({
    required this.id,
    required this.title,
    this.titleZh,
    required this.summary,
    required this.plainEnglishWhyDangerous,
    this.plainChineseWhyDangerous,
    this.familyAnalogy,
    this.familyAnalogyZh,
    required this.riskLevel,
    required this.penaltyPoints,
    required this.affectedPort,
    required this.howToFixSteps,
    this.cweId = 'CWE-284: Improper Access Control',
    this.owaspIotCategory = 'OWASP IoT I2: Insecure Network Services',
    this.cvssScore = 5.3,
    this.cvssVector = 'CVSS:3.1/AV:A/AC:L/PR:N/UI:N/S:U/C:L/I:L/A:N',
    this.transportProtocol = 'TCP',
    this.expertVerificationHint = '',
  });

  String localizedTitle(bool isZh) => (isZh && titleZh != null) ? titleZh! : title;

  String localizedWhyDangerous(bool isZh) =>
      (isZh && plainChineseWhyDangerous != null)
          ? plainChineseWhyDangerous!
          : plainEnglishWhyDangerous;

  String? localizedAnalogy(bool isZh) =>
      isZh ? (familyAnalogyZh ?? familyAnalogy) : familyAnalogy;

  SecurityVulnerability copyWith({
    String? id,
    String? title,
    String? titleZh,
    String? summary,
    String? plainEnglishWhyDangerous,
    String? plainChineseWhyDangerous,
    String? familyAnalogy,
    String? familyAnalogyZh,
    RiskLevel? riskLevel,
    int? penaltyPoints,
    int? affectedPort,
    List<FixStep>? howToFixSteps,
    String? cweId,
    String? owaspIotCategory,
    double? cvssScore,
    String? cvssVector,
    String? transportProtocol,
    String? expertVerificationHint,
  }) {
    return SecurityVulnerability(
      id: id ?? this.id,
      title: title ?? this.title,
      titleZh: titleZh ?? this.titleZh,
      summary: summary ?? this.summary,
      plainEnglishWhyDangerous:
          plainEnglishWhyDangerous ?? this.plainEnglishWhyDangerous,
      plainChineseWhyDangerous:
          plainChineseWhyDangerous ?? this.plainChineseWhyDangerous,
      familyAnalogy: familyAnalogy ?? this.familyAnalogy,
      familyAnalogyZh: familyAnalogyZh ?? this.familyAnalogyZh,
      riskLevel: riskLevel ?? this.riskLevel,
      penaltyPoints: penaltyPoints ?? this.penaltyPoints,
      affectedPort: affectedPort ?? this.affectedPort,
      howToFixSteps: howToFixSteps ?? this.howToFixSteps,
      cweId: cweId ?? this.cweId,
      owaspIotCategory: owaspIotCategory ?? this.owaspIotCategory,
      cvssScore: cvssScore ?? this.cvssScore,
      cvssVector: cvssVector ?? this.cvssVector,
      transportProtocol: transportProtocol ?? this.transportProtocol,
      expertVerificationHint:
          expertVerificationHint ?? this.expertVerificationHint,
    );
  }
}

class NetworkAuditResult {
  final String subnet;
  final String localIp;
  final String? gatewayIp;
  final String? wifiSsid;
  final int overallScore;
  final SecurityTier tier;
  final DateTime scanTimestamp;
  final List<dynamic> devices; // DiscoveredDevice instances
  final List<SecurityVulnerability> allIssues;

  NetworkAuditResult({
    required this.subnet,
    required this.localIp,
    this.gatewayIp,
    this.wifiSsid,
    required this.overallScore,
    SecurityTier? tier,
    required this.scanTimestamp,
    required this.devices,
    required this.allIssues,
  }) : tier = tier ?? SecurityTierExtension.fromScore(overallScore);

  String get scoreHealthRating => tier.displayName;
  String get scoreDescription => tier.description;

  int get criticalIssueCount =>
      allIssues.where((i) => i.riskLevel == RiskLevel.critical).length;

  int get highIssueCount =>
      allIssues.where((i) => i.riskLevel == RiskLevel.high).length;

  int get mediumIssueCount =>
      allIssues.where((i) => i.riskLevel == RiskLevel.medium).length;

  int get lowIssueCount =>
      allIssues.where((i) => i.riskLevel == RiskLevel.low).length;
}

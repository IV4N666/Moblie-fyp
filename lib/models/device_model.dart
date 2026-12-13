import 'package:flutter/material.dart';
import 'security_model.dart';

enum DeviceCategory {
  gateway,
  smartCamera,
  iotDevice,
  printer,
  computer,
  phoneOrTablet,
  entertainment,
  unknown;

  IconData get icon {
    switch (this) {
      case DeviceCategory.gateway:
        return Icons.router_outlined;
      case DeviceCategory.smartCamera:
        return Icons.videocam_outlined;
      case DeviceCategory.printer:
        return Icons.print_outlined;
      case DeviceCategory.computer:
        return Icons.laptop_outlined;
      case DeviceCategory.phoneOrTablet:
        return Icons.smartphone_outlined;
      case DeviceCategory.entertainment:
        return Icons.tv_outlined;
      case DeviceCategory.iotDevice:
        return Icons.sensors_outlined;
      case DeviceCategory.unknown:
        return Icons.devices_other_outlined;
    }
  }
}

class PortInfo {
  final int port;
  final String serviceName;
  final bool isSecure;
  final String description;
  final String? banner;

  const PortInfo({
    required this.port,
    required this.serviceName,
    required this.isSecure,
    required this.description,
    this.banner,
  });
}

class DiscoveredDevice {
  final String ip;
  final String? macAddress;
  final String hostname;
  final String? customAlias;
  final String vendor;
  final DeviceCategory category;
  final List<PortInfo> openPorts;
  final List<SecurityVulnerability> vulnerabilities;
  final int responseTimeMs;
  final bool isTrusted;

  const DiscoveredDevice({
    required this.ip,
    this.macAddress,
    this.hostname = 'Unknown Device',
    this.customAlias,
    this.vendor = 'Generic Device',
    this.category = DeviceCategory.unknown,
    required this.openPorts,
    required this.vulnerabilities,
    this.responseTimeMs = 0,
    this.isTrusted = false,
  });

  bool get hasIssues => vulnerabilities.isNotEmpty;

  int get securityScore => (100 - riskScoreDeduction).clamp(0, 100);

  String get displayName {
    if (customAlias != null && customAlias!.trim().isNotEmpty) {
      return customAlias!;
    }
    return hostname.isNotEmpty ? hostname : 'Device at $ip';
  }

  int get riskScoreDeduction =>
      vulnerabilities.fold(0, (sum, item) => sum + item.penaltyPoints);

  String get categoryDisplayName {
    switch (category) {
      case DeviceCategory.gateway:
        return 'Router / Wi-Fi Gateway';
      case DeviceCategory.smartCamera:
        return 'Security Camera / RTSP';
      case DeviceCategory.iotDevice:
        return 'Smart Home (IoT)';
      case DeviceCategory.printer:
        return 'Network Printer';
      case DeviceCategory.computer:
        return 'Computer / Workstation';
      case DeviceCategory.phoneOrTablet:
        return 'Mobile Device';
      case DeviceCategory.entertainment:
        return 'Smart TV / Media Player';
      case DeviceCategory.unknown:
        return 'Unidentified Device';
    }
  }

  String categoryLocalizedName(bool isZh) {
    if (!isZh) return categoryDisplayName;
    switch (category) {
      case DeviceCategory.gateway:
        return '路由器 / 家庭网关';
      case DeviceCategory.smartCamera:
        return '智能摄像头 / 监控';
      case DeviceCategory.iotDevice:
        return '智能家居设备 (IoT)';
      case DeviceCategory.printer:
        return '网络打印机';
      case DeviceCategory.computer:
        return '电脑 / 工作站';
      case DeviceCategory.phoneOrTablet:
        return '手机 / 平板设备';
      case DeviceCategory.entertainment:
        return '智能电视 / 影音盒子';
      case DeviceCategory.unknown:
        return '未识别设备';
    }
  }

  DiscoveredDevice copyWith({
    String? ip,
    String? macAddress,
    String? hostname,
    String? customAlias,
    bool clearCustomAlias = false,
    String? vendor,
    DeviceCategory? category,
    List<PortInfo>? openPorts,
    List<SecurityVulnerability>? vulnerabilities,
    int? responseTimeMs,
    bool? isTrusted,
  }) {
    return DiscoveredDevice(
      ip: ip ?? this.ip,
      macAddress: macAddress ?? this.macAddress,
      hostname: hostname ?? this.hostname,
      customAlias: clearCustomAlias ? null : (customAlias ?? this.customAlias),
      vendor: vendor ?? this.vendor,
      category: category ?? this.category,
      openPorts: openPorts ?? List.from(this.openPorts),
      vulnerabilities: vulnerabilities ?? List.from(this.vulnerabilities),
      responseTimeMs: responseTimeMs ?? this.responseTimeMs,
      isTrusted: isTrusted ?? this.isTrusted,
    );
  }
}

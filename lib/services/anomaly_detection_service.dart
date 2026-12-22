import 'dart:math';
import '../models/device_model.dart';
import 'local_ai_service.dart';

enum AnomalySeverity { normal, low, suspicious, critical }

class AnomalyFinding {
  final String title;
  final String? titleZh;
  final String description;
  final String? descriptionZh;
  final AnomalySeverity severity;
  final double anomalyConfidence; // 0.0 to 1.0

  const AnomalyFinding({
    required this.title,
    this.titleZh,
    required this.description,
    this.descriptionZh,
    required this.severity,
    required this.anomalyConfidence,
  });

  String localizedTitle(bool isZh) => (isZh && titleZh != null) ? titleZh! : title;
  String localizedDescription(bool isZh) =>
      (isZh && descriptionZh != null) ? descriptionZh! : description;
}

class DeviceAnomalyProfile {
  final DiscoveredDevice device;
  final double anomalyScore; // 0.0 (Normal) to 1.0 (Highly Anomalous)
  final List<AnomalyFinding> findings;
  final String featureVectorSummary;
  final double? mlConfidence;
  final bool usedOnDeviceMl;
  final List<AiFeatureContribution> mlTopDrivers;

  const DeviceAnomalyProfile({
    required this.device,
    required this.anomalyScore,
    required this.findings,
    required this.featureVectorSummary,
    this.mlConfidence,
    this.usedOnDeviceMl = false,
    this.mlTopDrivers = const [],
  });

  bool get isAnomalous => anomalyScore >= 0.4;

  String get severityLabel {
    if (anomalyScore >= 0.70) return 'CRITICAL ANOMALY';
    if (anomalyScore >= 0.40) return 'SUSPICIOUS DEVIATION';
    if (anomalyScore >= 0.20) return 'MINOR VARIANCE';
    return 'BASELINE NORMAL';
  }

  /// Plain-language, beginner-safe next action covering all 8 household device roles.
  String recommendedAction(bool isZh) {
    if (anomalyScore < 0.20) {
      return isZh
          ? '状态正常，保持设备系统定期更新即可。'
          : 'Looks normal. Just keep the device software updated.';
    }
    switch (device.category) {
      case DeviceCategory.smartCamera:
        return isZh
            ? '1. 在摄像头官方 App 中关闭远程调试/Telnet 并升级固件；2. 改掉默认密码，尽量连到路由器“访客 Wi-Fi”。'
            : '1. Open the camera app to update firmware and disable Telnet/remote debug; 2. Change the default password and move it to Guest Wi-Fi.';
      case DeviceCategory.gateway:
        return isZh
            ? '1. 浏览器打开路由器后台关闭 UPnP 与外网远程管理；2. 改用强管理员密码并优先使用 HTTPS 登录。'
            : '1. Sign in to your router admin page to disable UPnP and remote WAN admin; 2. Use a strong admin password and HTTPS.';
      case DeviceCategory.iotDevice:
        return isZh
            ? '1. 在品牌官方 App 中检查最新固件；2. 若平时很少用到该智能家电，建议拔电或放进访客 Wi-Fi 隔离。'
            : '1. Check the brand app for a firmware update; 2. If rarely used, unplug it or isolate it on your router Guest Wi-Fi.';
      case DeviceCategory.printer:
        return isZh
            ? '1. 在打印机网页设置中关闭未加密的旧管理口或设置管理员密码；2. 不使用时可关闭电源。'
            : '1. Set an admin password in the printer settings and disable unused legacy ports; 2. Power it off when not needed.';
      case DeviceCategory.computer:
        return isZh
            ? '1. 在电脑系统设置中关闭不需要的“远程桌面 / 文件共享”；2. 确认系统防火墙已开启。'
            : '1. Turn off unused Remote Desktop or file sharing in OS settings; 2. Confirm your computer firewall is turned ON.';
      case DeviceCategory.phoneOrTablet:
        return isZh
            ? '1. 检查手机是否安装了来历不明的远程控制/代理 App；2. 升级到最新手机系统版本。'
            : '1. Check for unfamiliar remote-control or proxy apps on this device; 2. Install the latest OS security update.';
      case DeviceCategory.entertainment:
        return isZh
            ? '1. 在电视/盒子设置中关闭“ADB 调试”或远程管理；2. 更新系统固件并仅安装官方应用。'
            : '1. Turn off developer/ADB debugging in TV settings; 2. Keep firmware updated and install official apps only.';
      case DeviceCategory.unknown:
        return isZh
            ? '先问一下家人是不是新连的手机/电脑；如果确认不认识，立刻修改家庭 Wi-Fi 密码即可将其踢出网络。'
            : 'Ask family members if this is their new device. If nobody recognizes it, change your Wi-Fi password to remove it immediately.';
    }
  }
}

/// Implements Unsupervised Behavioral Anomaly Detection as planned in
/// FYP Phase 1 Report Section 5.2.2 (Machine Learning Anomaly Detection).
class AnomalyDetectionService {
  /// Analyzes a device against baseline expected behavioral profiles
  /// using an Isolation-inspired multi-feature heuristic distance model.
  static DeviceAnomalyProfile analyzeDevice(DiscoveredDevice device) {
    final findings = <AnomalyFinding>[];
    double riskAccumulator = 0.0;

    final openPortNums = device.openPorts.map((p) => p.port).toSet();
    final insecurePorts = device.openPorts.where((p) => !p.isSecure).length;

    // Baseline 1: Low-power IoT / Smart Plug / Hub running terminal or DB services
    if (device.category == DeviceCategory.iotDevice) {
      if (openPortNums.contains(23) || openPortNums.contains(2323)) {
        findings.add(const AnomalyFinding(
          title: 'Terminal Daemon on Constrained IoT Endpoint',
          titleZh: '轻量级智能家电开启了远程命令行后门',
          description:
              'Smart home appliances should communicate via HTTPS or MQTTS. Active Telnet suggests unauthorized remote shell or botnet enlistment.',
          descriptionZh:
              '普通智能插座/传感器不应开放 Telnet 远程终端，可能存在出厂调试后门或已被木马控制。',
          severity: AnomalySeverity.critical,
          anomalyConfidence: 0.94,
        ));
        riskAccumulator += 0.50;
      }

      if (openPortNums.contains(3306) ||
          openPortNums.contains(5432) ||
          openPortNums.contains(6379) ||
          openPortNums.contains(27017)) {
        findings.add(const AnomalyFinding(
          title: 'Database Engine on IoT Hardware',
          titleZh: '智能家居硬件异常运行大型数据库服务',
          description:
              'IoT sensor hardware running full database servers deviates strongly from normal appliance profiles.',
          descriptionZh:
              '智能小家电上运行数据库端口严重偏离正常设备行为基线。',
          severity: AnomalySeverity.critical,
          anomalyConfidence: 0.91,
        ));
        riskAccumulator += 0.45;
      }

      if (openPortNums.contains(1883) && openPortNums.contains(80)) {
        findings.add(const AnomalyFinding(
          title: 'Dual Cleartext Control Plane (HTTP + MQTT)',
          titleZh: '双重明文控制通道暴露 (HTTP + MQTT)',
          description:
              'IoT hub exposes both unencrypted web management and plaintext MQTT messaging simultaneously.',
          descriptionZh:
              '该智能中枢同时开放了未加密的网页后台与明文 MQTT 消息总线，内网嗅探风险较高。',
          severity: AnomalySeverity.suspicious,
          anomalyConfidence: 0.78,
        ));
        riskAccumulator += 0.42;
      }
    }

    // Baseline 2: Security Camera running Telnet, backdoor shells, or PC services
    if (device.category == DeviceCategory.smartCamera) {
      if (openPortNums.contains(23) || openPortNums.contains(2323)) {
        findings.add(const AnomalyFinding(
          title: 'Cleartext Root Shell on Surveillance Camera',
          titleZh: '监控摄像头异常开放明文命令行控制端口',
          description:
              'IP camera exposes Telnet alongside RTSP video streaming — primary exploitation vector for Mirai/Mozi IoT malware.',
          descriptionZh:
              '摄像头在传输监控画面的同时开放了明文 Telnet 远程控制，这是 Mirai 等物联网病毒最常利用的高危特征。',
          severity: AnomalySeverity.critical,
          anomalyConfidence: 0.96,
        ));
        riskAccumulator += 0.75;
      }

      if (openPortNums.contains(445) || openPortNums.contains(3389)) {
        findings.add(const AnomalyFinding(
          title: 'Workstation Services Exposed on Camera',
          titleZh: '摄像头异常开启电脑桌面共享服务',
          description:
              'IP camera is listening on SMB or RDP ports typically exclusive to desktop computers (possible device spoofing).',
          descriptionZh:
              '摄像头开放了通常只有电脑才会使用的 SMB/RDP 端口，可能存在设备伪装或固件异常。',
          severity: AnomalySeverity.suspicious,
          anomalyConfidence: 0.84,
        ));
        riskAccumulator += 0.40;
      }
    }

    // Baseline 3: Gateway Router with legacy / excessive exposed management
    if (device.category == DeviceCategory.gateway) {
      if (openPortNums.contains(23) ||
          openPortNums.contains(2323) ||
          openPortNums.contains(21)) {
        findings.add(const AnomalyFinding(
          title: 'Legacy Cleartext Management on Primary Gateway',
          titleZh: '家庭主路由器开启过时的明文管理服务',
          description:
              'Gateway router allows unencrypted Telnet/FTP access, deviating from modern hardened router baselines.',
          descriptionZh:
              '主路由器允许明文 Telnet 或 FTP 访问，严重偏离现代家用路由器的安全基线。',
          severity: AnomalySeverity.critical,
          anomalyConfidence: 0.89,
        ));
        riskAccumulator += 0.50;
      }
      if (openPortNums.contains(6379) || openPortNums.contains(27017)) {
        findings.add(const AnomalyFinding(
          title: 'Exposed Unauthenticated Database on Gateway',
          titleZh: '路由器异常暴露未授权数据库端口',
          description:
              'Home gateway router should never expose Redis or MongoDB ports to the LAN.',
          descriptionZh:
              '家用路由器不应开放 Redis 或 MongoDB 数据库端口，请排查固件异常。',
          severity: AnomalySeverity.critical,
          anomalyConfidence: 0.92,
        ));
        riskAccumulator += 0.55;
      }
      if (openPortNums.contains(1900)) {
        findings.add(const AnomalyFinding(
          title: 'Automated Firewall Puncture (UPnP) Active',
          titleZh: '主路由器开启自动防火墙打洞 (UPnP)',
          description:
              'UPnP on gateway allows internal gadgets to open external WAN ports automatically without owner approval.',
          descriptionZh:
              '网关开启 UPnP 会允许内网设备绕过人工审核自行在防火墙上映射外网端口。',
          severity: AnomalySeverity.suspicious,
          anomalyConfidence: 0.74,
        ));
        riskAccumulator += 0.25;
      }
      if (openPortNums.contains(80) && openPortNums.contains(8080)) {
        findings.add(const AnomalyFinding(
          title: 'Redundant Unencrypted Admin Portals (80 & 8080)',
          titleZh: '主路由器同时暴露主/备两个未加密管理端口',
          description:
              'Router listens on both primary (80) and alternate (8080) cleartext HTTP management ports.',
          descriptionZh:
              '路由器同时开放 80 与 8080 两个未加密管理入口，扩大了被攻击面。',
          severity: AnomalySeverity.low,
          anomalyConfidence: 0.65,
        ));
        riskAccumulator += 0.25;
      }
    }

    // Baseline 4: Mobile Phone / Smart TV / Printer unexpected server daemons
    if (device.category == DeviceCategory.phoneOrTablet ||
        device.category == DeviceCategory.entertainment ||
        device.category == DeviceCategory.printer) {
      if (openPortNums.contains(23) ||
          openPortNums.contains(2323) ||
          openPortNums.contains(3389) ||
          openPortNums.contains(6379) ||
          openPortNums.contains(27017)) {
        findings.add(const AnomalyFinding(
          title: 'Uncharacteristic Server Daemon for Consumer Role',
          titleZh: '手机/影音/打印设备运行异常服务器端口',
          description:
              'Phones, TVs, and printers should never expose remote shells or database engines on the LAN.',
          descriptionZh:
              '手机、电视或打印机不应开放远程终端或数据库服务，建议排查是否安装了异常软件或被伪装。',
          severity: AnomalySeverity.critical,
          anomalyConfidence: 0.92,
        ));
        riskAccumulator += 0.55;
      }
    }

    // Baseline 4B: Computer exposing Telnet backdoor or unauthenticated LAN database
    if (device.category == DeviceCategory.computer) {
      if (openPortNums.contains(23) ||
          openPortNums.contains(2323) ||
          openPortNums.contains(6379) ||
          openPortNums.contains(27017)) {
        findings.add(const AnomalyFinding(
          title: 'High-Risk Unencrypted Backdoor or Database on PC',
          titleZh: '电脑在局域网中暴露高危明文终端或无密码数据库',
          description:
              'A home computer is listening on Telnet, Redis, or MongoDB across the Wi-Fi LAN instead of binding to localhost.',
          descriptionZh:
              '电脑对整个家庭 Wi-Fi 开放了 Telnet、Redis 或 MongoDB 端口，建议立刻绑定仅本机访问或关闭服务。',
          severity: AnomalySeverity.critical,
          anomalyConfidence: 0.90,
        ));
        riskAccumulator += 0.50;
      }
    }

    // Baseline 5: Unidentified / Untrusted device exposing insecure ports
    if (device.category == DeviceCategory.unknown &&
        !device.isTrusted &&
        insecurePorts > 0) {
      findings.add(const AnomalyFinding(
        title: 'Unidentified Endpoint Exposing Network Services',
        titleZh: '未知陌生设备在家庭网络中开放服务端口',
        description:
            'An unrecognized, untrusted device is actively listening for network connections on your home Wi-Fi.',
        descriptionZh:
            '一台未识别且未标记信任的陌生设备正在你的家庭 Wi-Fi 中监听端口，请核实是否为自家的设备。',
        severity: AnomalySeverity.suspicious,
        anomalyConfidence: 0.76,
      ));
      riskAccumulator += 0.42;
    }

    // Baseline 6: High port-surface outlier across any device
    if (insecurePorts >= 3) {
      findings.add(AnomalyFinding(
        title: 'Excessive Unencrypted Attack Surface ($insecurePorts Ports)',
        titleZh: '单台设备暴露过多未加密端口 ($insecurePorts 个)',
        description:
            'Exposing 3 or more unencrypted services on one host places it in the top outlier percentile of residential endpoints.',
        descriptionZh:
            '单台设备同时暴露 3 个及以上未加密端口，在家庭网络行为模型中属于高风险离群节点。',
        severity: AnomalySeverity.suspicious,
        anomalyConfidence: 0.83,
      ));
      riskAccumulator += 0.20;
    }

    final ruleScore = riskAccumulator.clamp(0.0, 1.0);
    final ml = LocalAiForest.predict(device);
    double finalAnomalyScore = ruleScore;
    if (ml != null) {
      final blended = (ruleScore * 0.65) + (ml.anomalyScore * 0.35);
      final mlElevated = ml.confidence >= 0.55 ? (ml.anomalyScore * 0.85) : 0.0;
      finalAnomalyScore = max(ruleScore, max(blended, mlElevated)).clamp(0.0, 1.0);
    }
    final featureSummary =
        'vec=[role:${device.category.name}, open:${device.openPorts.length}, cleartext:$insecurePorts, rtt:${device.responseTimeMs}ms, trusted:${device.isTrusted ? 1 : 0}]'
        '${ml != null ? " • RF-AI:${(ml.anomalyScore * 100).round()}% (conf ${(ml.confidence * 100).round()}%)" : ""}';

    return DeviceAnomalyProfile(
      device: device,
      anomalyScore: finalAnomalyScore,
      findings: findings,
      featureVectorSummary: featureSummary,
      mlConfidence: ml?.confidence,
      usedOnDeviceMl: ml != null,
      mlTopDrivers: ml?.topDrivers ?? const [],
    );
  }

  /// Evaluates anomaly profiles for an entire network inventory (sorted highest anomaly first)
  static List<DeviceAnomalyProfile> analyzeNetwork(
      List<DiscoveredDevice> devices) {
    final list = devices.map((d) => analyzeDevice(d)).toList();
    list.sort((a, b) => b.anomalyScore.compareTo(a.anomalyScore));
    return list;
  }
}

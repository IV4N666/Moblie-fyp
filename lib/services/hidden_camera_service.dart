import 'dart:io';
import '../models/device_model.dart';

enum CameraRiskLevel { safe, warning, critical }

class DetectedCamera {
  final String ip;
  final String displayName;
  final String vendor;
  final int port;
  final String protocolName;
  final CameraRiskLevel riskLevel;
  final String riskExplanation;
  final String? riskExplanationZh;
  final List<String> remediationSteps;
  final List<String>? remediationStepsZh;

  const DetectedCamera({
    required this.ip,
    required this.displayName,
    required this.vendor,
    required this.port,
    required this.protocolName,
    required this.riskLevel,
    required this.riskExplanation,
    this.riskExplanationZh,
    required this.remediationSteps,
    this.remediationStepsZh,
  });

  String localizedExplanation(bool isZh) =>
      (isZh && riskExplanationZh != null) ? riskExplanationZh! : riskExplanation;

  List<String> localizedSteps(bool isZh) =>
      (isZh && remediationStepsZh != null) ? remediationStepsZh! : remediationSteps;
}

class HiddenCameraScanReport {
  final int totalScanned;
  final List<DetectedCamera> detectedCameras;
  final DateTime timestamp;
  final bool hasHiddenCameras;

  const HiddenCameraScanReport({
    required this.totalScanned,
    required this.detectedCameras,
    required this.timestamp,
    required this.hasHiddenCameras,
  });

  int get streamCount => detectedCameras.length;
}

class HiddenCameraService {
  static const List<int> surveillancePorts = [
    554,   // RTSP Default Video Stream
    8554,  // RTSP Alternative
    8000,  // Hikvision Media Port
    37777, // Dahua Private Video Protocol
    1935,  // RTMP Streaming
    8081,  // Motion JPEG / WebCam Stream
  ];

  /// Analyzes discovered devices (plus any extra probed surveillance ports) to isolate video equipment.
  static HiddenCameraScanReport analyzeFromInventory(
    List<DiscoveredDevice> devices, {
    Map<String, Set<int>>? extraProbedPortsByIp,
  }) {
    final List<DetectedCamera> cameras = [];

    for (final dev in devices) {
      final openPortSet = dev.openPorts.map((p) => p.port).toSet();
      final extra = extraProbedPortsByIp?[dev.ip];
      if (extra != null) {
        openPortSet.addAll(extra);
      }

      // Emit at most 1 highest-severity finding per physical host IP
      final isGenericNonCamRole = dev.category == DeviceCategory.computer ||
          dev.category == DeviceCategory.gateway ||
          dev.category == DeviceCategory.printer;
      DetectedCamera? bestForHost;

      // Check 1: RTSP Default or Alternate stream (Port 554 / 8554)
      if (openPortSet.contains(554) || openPortSet.contains(8554)) {
        final rtspPort = openPortSet.contains(554) ? 554 : 8554;
        bestForHost = DetectedCamera(
          ip: dev.ip,
          displayName: dev.displayName,
          vendor: dev.vendor,
          port: rtspPort,
          protocolName: 'RTSP (Real-Time Streaming Protocol)',
          riskLevel: CameraRiskLevel.critical,
          riskExplanation:
              'Active RTSP live video port ($rtspPort) detected. Many cameras stream live audio and video feeds without strong password authentication.',
          riskExplanationZh:
              '检测到正在开放的 RTSP 实时监控视频流端口 ($rtspPort)。如果未改默认密码，连上同一 Wi-Fi 的人可能直接调取实时画面。',
          remediationSteps: const [
            'Open the camera app or web portal and set a strong unique password on RTSP / Camera Account (or turn off local RTSP if unused).',
            'Move this camera to a separate Guest Wi-Fi so other Wi-Fi devices cannot tap the video feed.',
            'Turn off UPnP on your router so this camera is never exposed to the public Internet.',
          ],
          remediationStepsZh: const [
            '打开摄像头官方 App 或管理页，关闭不用的本地 RTSP 功能，或为摄像头视频流设置独立强密码。',
            '将摄像头连接到独立的“访客 Wi-Fi”，避免与其它联网设备直接互通。',
            '在路由器中关闭 UPnP，防止监控画面意外暴露到公网。',
          ],
        );
      } else if (openPortSet.contains(37777)) {
        // Check 2: Dahua Private Surveillance (Port 37777)
        bestForHost = DetectedCamera(
          ip: dev.ip,
          displayName: dev.displayName,
          vendor: dev.vendor.contains('Generic') || dev.vendor.contains('Network')
              ? 'Dahua Surveillance Technology'
              : dev.vendor,
          port: 37777,
          protocolName: 'Dahua Private DVR/NVR Stream',
          riskLevel: CameraRiskLevel.critical,
          riskExplanation:
              'Proprietary DVR/camera surveillance port (37777) is active. In a hotel or rental room, confirm whether this camera is authorized.',
          riskExplanationZh:
              '检测到专用安防录像机/摄像头协议端口 (37777) 处于活跃状态。若在酒店或民宿发现未知设备，请立即排查室内环境。',
          remediationSteps: const [
            'Verify who owns this camera if staying in a hotel, Airbnb, or shared apartment.',
            'Replace factory default admin credentials immediately if this is your own home DVR.',
            'Block external Internet access on port 37777 in router firewall settings.',
          ],
          remediationStepsZh: const [
            '若在酒店或民宿入住，请核实该监控设备位置是否合规。',
            '若是自家录像机/摄像头，请立即修改默认 admin 密码。',
            '在路由器防火墙中禁止外网访问 37777 端口。',
          ],
        );
      } else if (!isGenericNonCamRole &&
          (openPortSet.contains(1935) || openPortSet.contains(8081))) {
        // Check 3: RTMP / Motion-JPEG WebCam Stream (Port 1935 / 8081)
        final streamPort = openPortSet.contains(8081) ? 8081 : 1935;
        bestForHost = DetectedCamera(
          ip: dev.ip,
          displayName: dev.displayName,
          vendor: dev.vendor,
          port: streamPort,
          protocolName: streamPort == 8081
              ? 'MJPEG Live WebCam Stream'
              : 'RTMP Live Video Stream',
          riskLevel: CameraRiskLevel.critical,
          riskExplanation:
              'DIY webcam or live video stream port ($streamPort) detected (commonly used by MotionEye/ESP32-CAM/IP Webcam apps).',
          riskExplanationZh:
              '检测到 DIY 网页摄像头或推流端口 ($streamPort)，常见于改装微型摄像头（如 ESP32-CAM / 手机改装摄像头）。',
          remediationSteps: streamPort == 8081
              ? const [
                  'Open http://<device-ip>:8081 only if this is your own device, and enable password authentication immediately.',
                  'If unrecognized in a private room, physically inspect power outlets, clocks, and USB chargers nearby.',
                ]
              : const [
                  'Disable unused RTMP streaming (port 1935) or require stream keys/authentication if this is your own device.',
                  'If unrecognized in a private room, physically inspect power outlets, clocks, and USB chargers nearby.',
                ],
          remediationStepsZh: const [
            '如果是自家摄像头，请立即为其开启访问密码并限制局域网访问。',
            '如果是不认识的陌生设备，请仔细排查房间内对着床铺/沙发的插座、摆件或充电头。',
          ],
        );
      } else if (!isGenericNonCamRole && openPortSet.contains(8000)) {
        // Check 4: Hikvision Media Management (Port 8000)
        bestForHost = DetectedCamera(
          ip: dev.ip,
          displayName: dev.displayName,
          vendor: dev.vendor.contains('Generic') || dev.vendor.contains('Network')
              ? 'Hikvision Digital Technology'
              : dev.vendor,
          port: 8000,
          protocolName: 'Hikvision SDK/Media Port',
          riskLevel: CameraRiskLevel.warning,
          riskExplanation:
              'Hikvision media service port (8000) detected. Older unpatched firmware versions have allowed unauthorized snapshot access.',
          riskExplanationZh:
              '检测到海康威视媒体服务端口 (8000)。老旧未升级的摄像头固件可能存在未授权抓拍漏洞。',
          remediationSteps: const [
            'Update camera firmware to the latest security release.',
            'Isolate surveillance equipment onto a dedicated IoT/Guest Wi-Fi.',
          ],
          remediationStepsZh: const [
            '在官方客户端中将摄像头固件升级至最新安全版本。',
            '将监控设备隔离到专门的访客/安防网络中。',
          ],
        );
      } else if (dev.category == DeviceCategory.smartCamera) {
        // Check 5: General Category heuristic or vendor (no fabricated port 80)
        bestForHost = DetectedCamera(
          ip: dev.ip,
          displayName: dev.displayName,
          vendor: dev.vendor,
          port: dev.openPorts.isNotEmpty ? dev.openPorts.first.port : 0,
          protocolName: 'Smart Cloud Camera',
          riskLevel: CameraRiskLevel.warning,
          riskExplanation:
              'Identified as a smart camera via manufacturer signature. Make sure cloud account 2-Factor Authentication (2FA) is turned on.',
          riskExplanationZh:
              '根据厂商特征识别为智能摄像头。虽然未直接开放本地裸视频流，仍建议为云账号开启双重验证 (2FA)。',
          remediationSteps: const [
            'Enable 2-Factor Authentication (2FA) in your camera app (Tapo, Mi Home, Ring, Wyze, Eufy).',
            'Use privacy shutter mode when family members are at home if indoor recording is not needed.',
          ],
          remediationStepsZh: const [
            '在摄像头手机 App（如米家、Tapo、萤石等）中开启账号双重验证 (2FA)。',
            '家人在家休息且无需录像时，可开启摄像头的“物理遮蔽 / 在家休眠”模式。',
          ],
        );
      }

      if (bestForHost != null) {
        cameras.add(bestForHost);
      }
    }

    return HiddenCameraScanReport(
      totalScanned: devices.length,
      detectedCameras: cameras,
      timestamp: DateTime.now(),
      hasHiddenCameras: cameras.isNotEmpty,
    );
  }

  /// Actively probes all discovered hosts across 6 surveillance ports in safe batches of 6 hosts
  static Future<HiddenCameraScanReport> deepScanInventory(
    List<DiscoveredDevice> devices, {
    int timeoutMs = 220,
  }) async {
    final Map<String, Set<int>> extraPorts = {};
    const int hostBatch = 6;

    for (int i = 0; i < devices.length; i += hostBatch) {
      final end = (i + hostBatch > devices.length) ? devices.length : i + hostBatch;
      final chunk = devices.sublist(i, end);
      await Future.wait(chunk.map((dev) async {
        final found = await probeHostForCameraPorts(dev.ip, timeoutMs: timeoutMs);
        if (found.isNotEmpty) {
          extraPorts[dev.ip] = found.toSet();
        }
      }));
    }

    return analyzeFromInventory(devices, extraProbedPortsByIp: extraPorts);
  }

  /// Actively probes a specific IP address across all known camera streaming ports
  static Future<List<int>> probeHostForCameraPorts(
    String ip, {
    int timeoutMs = 200,
  }) async {
    final openSurveillancePorts = <int>[];

    await Future.wait(surveillancePorts.map((port) async {
      try {
        final socket = await Socket.connect(
          ip,
          port,
          timeout: Duration(milliseconds: timeoutMs),
        );
        socket.destroy();
        openSurveillancePorts.add(port);
      } catch (_) {}
    }));

    return openSurveillancePorts;
  }
}

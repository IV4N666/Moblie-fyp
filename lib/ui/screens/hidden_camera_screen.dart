import 'package:flutter/material.dart';
import '../../models/device_model.dart';
import '../../services/app_settings_service.dart';
import '../../services/hidden_camera_service.dart';

class HiddenCameraScreen extends StatefulWidget {
  final List<DiscoveredDevice> currentDevices;
  final bool isDemoMode;

  const HiddenCameraScreen({
    super.key,
    required this.currentDevices,
    this.isDemoMode = false,
  });

  @override
  State<HiddenCameraScreen> createState() => _HiddenCameraScreenState();
}

class _HiddenCameraScreenState extends State<HiddenCameraScreen> {
  late HiddenCameraScanReport _report;
  bool _isScanning = false;
  int _runId = 0;

  static const Color primaryWarm = Color(0xFF6D4C41);
  static const Color backgroundWarm = Color(0xFFFAF8F5);
  static const Color cardWarm = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF3E2723);

  @override
  void initState() {
    super.initState();
    _report = HiddenCameraService.analyzeFromInventory(widget.currentDevices);
  }

  @override
  void dispose() {
    _runId++;
    super.dispose();
  }

  String _shortProtocolBadge(DetectedCamera cam, bool isZh) {
    if (cam.port == 0) return isZh ? '摄像头' : 'Camera';
    if (cam.port == 554 || cam.port == 8554) return 'RTSP';
    if (cam.port == 37777) return 'Dahua';
    if (cam.port == 8000) return 'Hikvision';
    if (cam.port == 1935) return 'RTMP';
    if (cam.port == 8081) return 'MJPEG';
    return cam.protocolName.split(' ').first;
  }

  Future<void> _runDeepCameraScan() async {
    if (_isScanning || widget.currentDevices.isEmpty) return;
    final runId = ++_runId;
    final isZh = AppSettingsService().isChinese;
    setState(() => _isScanning = true);

    try {
      HiddenCameraScanReport freshReport;
      if (widget.isDemoMode) {
        await Future.delayed(const Duration(milliseconds: 550));
        freshReport =
            HiddenCameraService.analyzeFromInventory(widget.currentDevices);
      } else {
        freshReport =
            await HiddenCameraService.deepScanInventory(widget.currentDevices);
      }

      if (mounted && runId == _runId) {
        setState(() {
          _report = freshReport;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_report.hasHiddenCameras
                ? (isZh
                    ? '深度探测发现 ${_report.streamCount} 个摄像头或视频流服务！'
                    : 'Found ${_report.streamCount} active camera/surveillance endpoint(s)!')
                : (isZh
                    ? '深度探测完成：当前 Wi-Fi 未发现可疑监控视频流端口。'
                    : 'Deep probe complete: No exposed RTSP/DVR/MJPEG camera streams found.')),
            backgroundColor:
                _report.hasHiddenCameras ? Colors.red.shade800 : primaryWarm,
          ),
        );
      }
    } finally {
      if (mounted && runId == _runId) {
        setState(() => _isScanning = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isZh = AppSettingsService().isChinese;
    final hasScannedHosts = _report.totalScanned > 0;

    return Scaffold(
      backgroundColor: backgroundWarm,
      appBar: AppBar(
        title: Text(
          isZh ? '摄像头与居家隐私排查' : 'Camera & Privacy Sniffer',
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 18, color: textDark),
        ),
        backgroundColor: backgroundWarm,
        elevation: 0,
        iconTheme: const IconThemeData(color: primaryWarm),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: isZh ? '深度重扫摄像头端口' : 'Deep Re-scan Camera Ports',
            onPressed:
                (_isScanning || !hasScannedHosts) ? null : _runDeepCameraScan,
          )
        ],
      ),
      body: _isScanning
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: primaryWarm),
                    const SizedBox(height: 16),
                    Text(
                      isZh
                          ? '正在深度探测 RTSP / 海康 / 大华 / MJPEG 视频流端口 (554, 8554, 8000, 37777, 1935, 8081)...'
                          : 'Actively probing RTSP, Hikvision, Dahua & MJPEG ports (554, 8554, 8000, 37777, 1935, 8081)...',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: primaryWarm, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                // Status Banner
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: !hasScannedHosts
                        ? const Color(0xFFFFF8E1)
                        : (_report.hasHiddenCameras
                            ? const Color(0xFFFFEBEE)
                            : const Color(0xFFE8F5E9)),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: !hasScannedHosts
                          ? const Color(0xFFF6E0B5)
                          : (_report.hasHiddenCameras
                              ? const Color(0xFFFFCDD2)
                              : const Color(0xFFC8E6C9)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: !hasScannedHosts
                              ? Colors.amber.shade100
                              : (_report.hasHiddenCameras
                                  ? Colors.red.shade100
                                  : Colors.green.shade100),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          !hasScannedHosts
                              ? Icons.wifi_find_rounded
                              : (_report.hasHiddenCameras
                                  ? Icons.videocam_rounded
                                  : Icons.verified_user_rounded),
                          color: !hasScannedHosts
                              ? Colors.amber.shade900
                              : (_report.hasHiddenCameras
                                  ? Colors.red.shade800
                                  : Colors.green.shade800),
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              !hasScannedHosts
                                  ? (isZh
                                      ? '尚未扫描家庭/房间 Wi-Fi'
                                      : 'Scan Wi-Fi Devices First')
                                  : (_report.hasHiddenCameras
                                      ? (isZh
                                          ? '⚠️ 检测到联网监控/摄像头服务'
                                          : '⚠️ Camera / Video Streams Detected')
                                      : (isZh
                                          ? '✅ 当前 Wi-Fi 隐私状态良好'
                                          : '✅ Wi-Fi Privacy Protected')),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: !hasScannedHosts
                                    ? Colors.brown.shade900
                                    : (_report.hasHiddenCameras
                                        ? Colors.red.shade900
                                        : Colors.green.shade900),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              !hasScannedHosts
                                  ? (isZh
                                      ? '当前已检测 0 台设备。请先返回首页运行一次 Wi-Fi 扫描，再执行摄像头排查。'
                                      : '0 hosts checked so far. Return to the main screen and run a Wi-Fi scan first.')
                                  : (_report.hasHiddenCameras
                                      ? (isZh
                                          ? '在当前网络中识别到 ${_report.streamCount} 处摄像头或实时视频端口，请核对是否为自家设备。'
                                          : '${_report.streamCount} camera/video stream endpoint(s) active on this Wi-Fi. Verify you recognize each device.')
                                      : (isZh
                                          ? '已排查 ${_report.totalScanned} 台在线设备，未发现对外暴露的 RTSP、录像机或改装摄像头推流端口。'
                                          : 'Checked ${_report.totalScanned} active host(s): zero exposed RTSP, DVR, or MJPEG webcam feeds found.')),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: !hasScannedHosts
                                    ? Colors.brown.shade800
                                    : (_report.hasHiddenCameras
                                        ? Colors.red.shade800
                                        : Colors.green.shade800),
                              ),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: hasScannedHosts ? _runDeepCameraScan : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: primaryWarm,
                      side: const BorderSide(color: Color(0xFFD7CCC8)),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.radar_rounded, size: 18),
                    label: Text(
                      isZh
                          ? '对所有在线设备执行 6 大视频端口深度探测'
                          : 'Run Deep 6-Port Camera Stream Probe',
                      style: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        isZh
                            ? '识别到的摄像头 (${_report.detectedCameras.length})'
                            : 'Detected Cameras (${_report.detectedCameras.length})',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textDark),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'RTSP / ONVIF / DVR / MJPEG',
                        textAlign: TextAlign.right,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11.5, color: Colors.grey.shade600),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (_report.detectedCameras.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cardWarm,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          !hasScannedHosts
                              ? Icons.wifi_find_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 48,
                          color: !hasScannedHosts
                              ? const Color(0xFFC88A2E)
                              : Colors.green.shade600,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          !hasScannedHosts
                              ? (isZh ? '等待先扫描当前 Wi-Fi 设备' : 'Waiting for Wi-Fi Device Scan')
                              : (isZh ? '未发现隐藏联网摄像头' : 'No Network Cameras Detected'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: textDark),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          !hasScannedHosts
                              ? (isZh
                                  ? '请先返回首页运行一次家庭 Wi-Fi 扫描，再来排查联网摄像头与监控流端口。'
                                  : 'Return to the dashboard and run a Wi-Fi scan first to inspect connected cameras.')
                              : (isZh
                                  ? '已扫描设备均为普通终端（手机、电脑、路由器等），未发现未加密的监控推流服务。'
                                  : 'All discovered devices are normal endpoints without exposed surveillance feeds.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  )
                else
                  ..._report.detectedCameras.map((cam) => Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardWarm,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFFCDD2)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(Icons.videocam_rounded,
                                      color: Colors.red.shade800, size: 24),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cam.displayName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: textDark),
                                      ),
                                      Text(
                                        cam.port > 0
                                            ? '${cam.ip} • Port ${cam.port} (${cam.vendor})'
                                            : '${cam.ip} • ${isZh ? "云端摄像头" : "Cloud Camera"} (${cam.vendor})',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade100,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _shortProtocolBadge(cam, isZh),
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red.shade900),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              cam.localizedExplanation(isZh),
                              style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade800,
                                  height: 1.35),
                            ),
                            const Divider(height: 20),
                            Text(
                              isZh ? '隐私保护与加固建议：' : 'Privacy & Protection Advice:',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: textDark),
                            ),
                            const SizedBox(height: 6),
                            ...cam.localizedSteps(isZh).map(
                                  (s) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text('• ',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: primaryWarm)),
                                        Expanded(
                                          child: Text(s,
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade700,
                                                  height: 1.35)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      )),

                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5EBE6),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          color: primaryWarm, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isZh
                              ? '居家与出行提示：在家中，可借此确认自家智能摄像头是否暴露了未设密码的本地视频流；在酒店或民宿连上 Wi-Fi 后运行此检测，可快速排查局域网内是否有正在推流的联网摄像头。'
                              : 'Home & Travel Tip: At home, use this check to make sure your own cameras require a strong stream password. In hotels or Airbnbs, run it after joining Wi-Fi to spot active RTSP/MJPEG cameras on the shared network.',
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.brown.shade800,
                              height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
    );
  }
}

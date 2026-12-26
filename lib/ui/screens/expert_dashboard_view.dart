import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/device_model.dart';
import '../../models/security_model.dart';
import '../../services/app_settings_service.dart';
import '../../services/network_info_service.dart';
import '../../services/report_export_service.dart';
import '../../services/scanner_service.dart';
import 'hidden_camera_screen.dart';
import 'custom_port_scan_screen.dart';
import 'ping_diagnostic_screen.dart';
import 'anomaly_detection_screen.dart';
import 'device_detail_screen.dart';

class ExpertDashboardView extends StatelessWidget {
  final NetworkContext? networkContext;
  final List<DiscoveredDevice> devices;
  final int overallScore;
  final SecurityTier tier;
  final bool isScanning;
  final double scanProgress;
  final String scanStatusText;
  final int? scanEtaSec;
  final int scanElapsedSec;
  final String scanStageLabel;
  final int scanFoundCount;
  final bool isDemoMode;
  final VoidCallback onReScan;
  final VoidCallback? onStopScan;
  final ValueChanged<DiscoveredDevice>? onDeviceUpdated;

  const ExpertDashboardView({
    super.key,
    required this.networkContext,
    required this.devices,
    required this.overallScore,
    required this.tier,
    required this.onReScan,
    this.isScanning = false,
    this.scanProgress = 0.0,
    this.scanStatusText = '',
    this.scanEtaSec,
    this.scanElapsedSec = 0,
    this.scanStageLabel = '',
    this.scanFoundCount = 0,
    this.isDemoMode = false,
    this.onStopScan,
    this.onDeviceUpdated,
  });

  static const Color primaryWarm = Color(0xFF6D4C41);
  static const Color backgroundWarm = Color(0xFFFAF8F5);
  static const Color cardWarm = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF3E2723);

  void _exportSubnetCsv(BuildContext context, bool isZh) {
    if (devices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(isZh ? '尚未扫描到任何可导出的设备。' : 'No devices scanned to export.')),
      );
      return;
    }

    final buffer = StringBuffer();
    buffer.writeln(isZh
        ? 'IP地址,设备名称,主机名,MAC地址,厂商,类型,已信任,安全评分,开放端口,风险扣分,延迟ms'
        : 'IP Address,Display Name,Hostname,MAC Address,Vendor,Category,Trusted,Security Score,Open Ports,Risk Deduction,Latency (ms)');

    for (final dev in devices) {
      final openPortsStr = dev.openPorts.map((p) => p.port).join(';');
      final esc = ReportExportService.escapeCsvField;
      buffer.writeln(
        '${dev.ip},${esc(dev.displayName)},${esc(dev.hostname)},${esc(dev.macAddress ?? "N/A")},${esc(dev.vendor)},${esc(dev.categoryLocalizedName(isZh))},${dev.isTrusted},${dev.securityScore},${esc(openPortsStr)},-${dev.riskScoreDeduction},${dev.responseTimeMs}',
      );
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isZh
            ? '✅ 子网资产表格已导出为 CSV 并复制到剪贴板！'
            : '✅ Subnet inventory exported to CSV and copied to clipboard!'),
        backgroundColor: primaryWarm,
      ),
    );
  }

  void _showEngineTuningModal(BuildContext context) {
    final settings = AppSettingsService();
    final isZh = settings.isChinese;
    double timeout = settings.portScanTimeoutMs.clamp(80, 800).toDouble();
    double workers = settings.maxParallelSockets.clamp(5, 25).toDouble();

    showModalBottomSheet(
      context: context,
      backgroundColor: backgroundWarm,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune_rounded, color: primaryWarm),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isZh ? '扫描引擎参数调优（专业）' : 'Scanner Engine Tuning (Expert)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                        isZh ? 'TCP 端口连接超时' : 'TCP Socket Connect Timeout',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: textDark)),
                  ),
                  const SizedBox(width: 8),
                  Text('${timeout.toInt()} ms',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: primaryWarm)),
                ],
              ),
              Slider(
                value: timeout,
                min: 80,
                max: 800,
                divisions: 18,
                activeColor: primaryWarm,
                onChanged: (v) => setModalState(() => timeout = v),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                        isZh ? '单批并发扫描主机数' : 'Concurrent Host Worker Batch',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: textDark)),
                  ),
                  const SizedBox(width: 8),
                  Text(isZh ? '${workers.toInt()} 台主机' : '${workers.toInt()} hosts',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: primaryWarm)),
                ],
              ),
              Slider(
                value: workers,
                min: 5,
                max: 25,
                divisions: 4,
                activeColor: primaryWarm,
                onChanged: (v) => setModalState(() => workers = v),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryWarm,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    settings.updateSettings(
                      timeoutMs: timeout.toInt(),
                      maxParallel: workers.toInt(),
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isZh
                            ? '引擎参数已更新：超时 ${timeout.toInt()}ms • 并发 ${workers.toInt()} 线程'
                            : 'Engine updated: ${timeout.toInt()}ms timeout • ${workers.toInt()} parallel workers'),
                        backgroundColor: primaryWarm,
                      ),
                    );
                  },
                  child: Text(isZh ? '应用引擎参数' : 'Apply Engine Parameters',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsService();
    final isZh = settings.isChinese;
    final totalRisky = devices.where((d) => d.hasIssues).length;
    final totalSafe = devices.length - totalRisky;
    final avgLatency = devices.isNotEmpty
        ? (devices.fold(0, (sum, d) => sum + d.responseTimeMs) / devices.length)
            .toStringAsFixed(1)
        : '0';

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // Technical HUD Banner with Live Subnet Sweep Controls
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF3E2723),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.terminal_rounded,
                            color: Color(0xFFFFCCBC), size: 20),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            isZh ? '专业技术诊断面板 (HUD)' : 'EXPERT TECHNICAL HUD',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFFFCCBC),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF5D4037),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${networkContext?.subnetPrefix ?? "192.168.1"}.0/${networkContext?.prefixLength ?? 24}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () => _showEngineTuningModal(context),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF5D4037),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.tune_rounded,
                              size: 15, color: Color(0xFFFFE0B2)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildHudMetric(isZh ? '在线主机' : 'Total Hosts',
                      '${devices.length}', const Color(0xFFFFE0B2)),
                  _buildHudMetric(
                    isZh ? '存在隐患' : 'Vulnerable',
                    '$totalRisky',
                    totalRisky > 0
                        ? const Color(0xFFFF8A80)
                        : const Color(0xFFB9F6CA),
                  ),
                  _buildHudMetric(isZh ? '安全设备' : 'Hardened', '$totalSafe',
                      const Color(0xFFB9F6CA)),
                  _buildHudMetric(isZh ? '平均延迟' : 'Avg RTT', '$avgLatency ms',
                      const Color(0xFFE0E0E0)),
                  _buildHudMetric(isZh ? '安全评分' : 'Hygiene',
                      '$overallScore/100', const Color(0xFFFFD54F)),
                ],
              ),
              const Divider(color: Color(0xFF5D4037), height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${isZh ? "网关" : "GW"}: ${networkContext?.gatewayIp ?? "192.168.1.1"} | ${isZh ? "本机" : "Local"}: ${networkContext?.localIp ?? "192.168.1.105"} | ${settings.portScanTimeoutMs}ms/${settings.maxParallelSockets}w',
                      style: const TextStyle(
                        color: Color(0xFFD7CCC8),
                        fontSize: 10.5,
                        fontFamily: 'monospace',
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isZh
                        ? '评级: ${tier.localizedName(true).split(" ").first}'
                        : 'Tier: ${tier.displayName}',
                    style: const TextStyle(
                      color: Color(0xFFFFCCBC),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isScanning ? null : onReScan,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8D6E63),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: isScanning
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(Icons.radar_rounded, size: 17),
                      label: Text(
                        isScanning
                            ? (isZh
                                ? '正在扫描 /${networkContext?.prefixLength ?? 24} 子网...'
                                : 'Sweeping /${networkContext?.prefixLength ?? 24} Subnet...')
                            : (isDemoMode
                                ? (isZh ? '运行靶场演示扫描' : 'Run Demo Testbed Sweep')
                                : (isZh
                                    ? '执行 /${networkContext?.prefixLength ?? 24} 全子网扫描'
                                    : 'Execute /${networkContext?.prefixLength ?? 24} Subnet Sweep')),
                        style: const TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  if (isScanning && onStopScan != null) ...[
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: onStopScan,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFF8A80),
                        side: const BorderSide(color: Color(0xFFFF8A80)),
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(isZh ? '中止' : 'Abort',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
              ),
              if (isScanning) ...[
                const SizedBox(height: 10),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: scanProgress.clamp(0.0, 1.0)),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  builder: (context, animVal, _) {
                    final pct = (animVal * 100).round();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                scanStageLabel.isNotEmpty
                                    ? scanStageLabel
                                    : (isZh ? '正在执行全网段扫描' : 'Running Subnet Sweep'),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFFFCCBC),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$pct%',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'monospace',
                                color: Color(0xFFFFD54F),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            value: animVal,
                            minHeight: 6,
                            backgroundColor: const Color(0xFF5D4037),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFFFD54F)),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text(
                      ScannerService.formatEta(scanEtaSec, isZh: isZh),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFFFE082),
                      ),
                    ),
                    Text(
                      isZh
                          ? '已用 ${scanElapsedSec}s • 已发现 $scanFoundCount 台'
                          : '${scanElapsedSec}s elapsed • $scanFoundCount hosts',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontFamily: 'monospace',
                        color: Color(0xFFD7CCC8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  scanStatusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontFamily: 'monospace',
                    color: Color(0xFFBCAAA4),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Expert Tools Row
        Text(
          isZh ? '高级网络诊断与协议检测套件' : 'Advanced Diagnostic & Inspection Suite',
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 15, color: textDark),
        ),
        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _buildToolButton(
                context,
                icon: Icons.videocam_rounded,
                title: isZh ? '摄像头嗅探' : 'Camera Sniffer',
                subtitle: 'RTSP / Hikvision / Dahua',
                color: Colors.red.shade700,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HiddenCameraScreen(
                      currentDevices: devices,
                      isDemoMode: isDemoMode,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildToolButton(
                context,
                icon: Icons.manage_search_rounded,
                title: isZh ? '端口与指纹' : 'Port & Banner',
                subtitle: isZh ? '自定义 TCP 探测' : 'Custom TCP Probe',
                color: Colors.blue.shade700,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomPortScanScreen(
                      initialIp: devices.isNotEmpty
                          ? devices.first.ip
                          : (networkContext?.gatewayIp ?? '192.168.1.1'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: _buildToolButton(
                context,
                icon: Icons.network_ping_rounded,
                title: isZh ? '延迟与抖动' : 'Ping & Jitter',
                subtitle: isZh ? '往返延迟稳定性' : 'RFC 3550 Latency',
                color: Colors.purple.shade700,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PingDiagnosticScreen(
                      initialHost:
                          networkContext?.gatewayIp ?? '192.168.1.1',
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildToolButton(
                context,
                icon: Icons.psychology_rounded,
                title: isZh ? 'AI 行为基线' : 'AI Anomalies',
                subtitle: isZh ? '端侧随机森林特征' : 'Baseline Vectors',
                color: Colors.amber.shade900,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AnomalyDetectionScreen(
                      devices: devices,
                      gatewayIp: networkContext?.gatewayIp,
                      localIp: networkContext?.localIp,
                      isDemoMode: isDemoMode,
                      onDeviceUpdated: onDeviceUpdated,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // Subnet Asset Inventory Header with Export CSV
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                isZh
                    ? '子网资产数据表 (${devices.length})'
                    : 'Subnet Data Grid (${devices.length})',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15, color: textDark),
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: primaryWarm,
                backgroundColor: const Color(0xFFEFEBE9),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text(isZh ? '导出 CSV' : 'Export CSV',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              onPressed: () => _exportSubnetCsv(context, isZh),
            ),
          ],
        ),

        const SizedBox(height: 10),

        if (devices.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cardWarm,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEFEBE9)),
            ),
            child: Center(
              child: Text(
                isZh
                    ? '尚未发现任何在线主机。点击上方“执行全子网扫描”（或在右上角设置中开启演示靶场模式）。'
                    : 'No active hosts discovered yet. Tap "Execute Subnet Sweep" above (or enable Demo Testbed in Settings).',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: primaryWarm),
              ),
            ),
          )
        else
          ...devices.map((dev) => _buildHighDensityRow(context, dev, isZh)),
      ],
    );
  }

  Widget _buildHudMetric(String label, String value, Color color) {
    return Expanded(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: color,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(color: Color(0xFFBCAAA4), fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToolButton(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: cardWarm,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEFEBE9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: textDark),
                  ),
                  Text(
                    subtitle,
                    style:
                        TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _buildHighDensityRow(
      BuildContext context, DiscoveredDevice dev, bool isZh) {
    final statusColor =
        dev.hasIssues ? Colors.red.shade700 : Colors.green.shade700;
    final ports = dev.openPorts.map((p) => p.port).toList();
    final firstBanner = dev.openPorts
        .where((p) => p.banner != null && p.banner!.isNotEmpty)
        .map((p) => p.banner!)
        .firstOrNull;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DeviceDetailScreen(
            device: dev,
            gatewayIp: networkContext?.gatewayIp,
            localIp: networkContext?.localIp,
            isDemoMode: isDemoMode,
            onDeviceUpdated: onDeviceUpdated,
          ),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: cardWarm,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: dev.hasIssues
                ? const Color(0xFFFFCDD2)
                : const Color(0xFFEFEBE9),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 42,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          dev.ip,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: textDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: backgroundWarm,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Text(
                          dev.categoryLocalizedName(isZh).split(' ').first,
                          style: TextStyle(
                              fontSize: 10, color: Colors.grey.shade700),
                        ),
                      ),
                      if (dev.isTrusted) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded,
                            size: 13, color: Color(0xFF2D6A4F)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${dev.displayName} • ${dev.vendor}',
                    style:
                        TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (ports.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      '${isZh ? "端口" : "Ports"}: ${ports.join(', ')}${firstBanner != null ? " • $firstBanner" : ""}',
                      style: TextStyle(
                        fontSize: 10,
                        fontFamily: 'monospace',
                        color: Colors.grey.shade800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  dev.hasIssues
                      ? '${dev.securityScore}/100'
                      : (isZh ? '安全 (100)' : 'CLEAN (100)'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: statusColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${dev.responseTimeMs} ms',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                ),
              ],
            ),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 13, color: primaryWarm),
          ],
        ),
      ),
    );
  }
}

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

  void _exportSubnetCsv(BuildContext context) {
    if (devices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No devices scanned to export.')),
      );
      return;
    }

    final buffer = StringBuffer();
    buffer.writeln(
        'IP Address,Display Name,Hostname,MAC Address,Vendor,Category,Trusted,Security Score,Open Ports,Risk Deduction,Latency (ms)');

    for (final dev in devices) {
      final openPortsStr = dev.openPorts.map((p) => p.port).join(';');
      final esc = ReportExportService.escapeCsvField;
      buffer.writeln(
        '${dev.ip},${esc(dev.displayName)},${esc(dev.hostname)},${esc(dev.macAddress ?? "N/A")},${esc(dev.vendor)},${esc(dev.categoryDisplayName)},${dev.isTrusted},${dev.securityScore},${esc(openPortsStr)},-${dev.riskScoreDeduction},${dev.responseTimeMs}',
      );
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('✅ Subnet inventory exported to CSV and copied to clipboard!'),
        backgroundColor: primaryWarm,
      ),
    );
  }

  void _showEngineTuningModal(BuildContext context) {
    final settings = AppSettingsService();
    double timeout = settings.portScanTimeoutMs.clamp(80, 800).toDouble();
    double workers = settings.maxParallelSockets.clamp(5, 25).toDouble();

    showModalBottomSheet(
      context: context,
      backgroundColor: backgroundWarm,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune_rounded, color: primaryWarm),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Scanner Engine Tuning (Expert)',
                      style: TextStyle(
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
                  const Expanded(
                    child: Text('TCP Socket Connect Timeout',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: textDark)),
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
                  const Expanded(
                    child: Text('Concurrent Host Worker Batch',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: textDark)),
                  ),
                  const SizedBox(width: 8),
                  Text('${workers.toInt()} hosts',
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
                        content: Text(
                            'Engine updated: ${timeout.toInt()}ms timeout • ${workers.toInt()} parallel workers'),
                        backgroundColor: primaryWarm,
                      ),
                    );
                  },
                  child: const Text('Apply Engine Parameters',
                      style: TextStyle(fontWeight: FontWeight.bold)),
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
                          '${networkContext?.subnetPrefix ?? "192.168.1"}.0/24',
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
                  _buildHudMetric(
                      'Total Hosts', '${devices.length}', const Color(0xFFFFE0B2)),
                  _buildHudMetric(
                    'Vulnerable',
                    '$totalRisky',
                    totalRisky > 0
                        ? const Color(0xFFFF8A80)
                        : const Color(0xFFB9F6CA),
                  ),
                  _buildHudMetric(
                      'Hardened', '$totalSafe', const Color(0xFFB9F6CA)),
                  _buildHudMetric(
                      'Avg RTT', '$avgLatency ms', const Color(0xFFE0E0E0)),
                  _buildHudMetric('Hygiene', '$overallScore/100',
                      const Color(0xFFFFD54F)),
                ],
              ),
              const Divider(color: Color(0xFF5D4037), height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'GW: ${networkContext?.gatewayIp ?? "192.168.1.1"} | Local: ${networkContext?.localIp ?? "192.168.1.105"} | ${settings.portScanTimeoutMs}ms/${settings.maxParallelSockets}w',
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
                    'Tier: ${tier.displayName}',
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
                            ? (isZh ? '正在扫描 /24 子网...' : 'Sweeping /24 Subnet...')
                            : (isDemoMode
                                ? (isZh ? '运行靶场演示扫描' : 'Run Demo Testbed Sweep')
                                : (isZh ? '执行 /24 全子网扫描' : 'Execute /24 Subnet Sweep')),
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
                      child: const Text('Abort',
                          style: TextStyle(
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
                subtitle: 'Custom TCP Probe',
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
                subtitle: 'RFC 3550 Latency',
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
                subtitle: 'Baseline Vectors',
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
              onPressed: () => _exportSubnetCsv(context),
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
            child: const Center(
              child: Text(
                'No active hosts discovered yet. Tap "Execute /24 Subnet Sweep" above (or enable Demo Testbed icon in top bar).',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: primaryWarm),
              ),
            ),
          )
        else
          ...devices.map((dev) => _buildHighDensityRow(context, dev)),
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

  Widget _buildHighDensityRow(BuildContext context, DiscoveredDevice dev) {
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
                          dev.categoryDisplayName.split(' ').first,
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
                      'Ports: ${ports.join(', ')}${firstBanner != null ? " • $firstBanner" : ""}',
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
                      : 'CLEAN (100)',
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

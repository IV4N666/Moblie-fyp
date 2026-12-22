import 'package:flutter/material.dart';
import '../../models/device_model.dart';
import '../../models/security_model.dart';
import '../../services/scanner_service.dart';
import '../../services/history_service.dart';
import '../../services/app_settings_service.dart';
import '../widgets/vulnerability_card.dart';
import 'custom_port_scan_screen.dart';
import 'ping_diagnostic_screen.dart';

class DeviceDetailScreen extends StatefulWidget {
  final DiscoveredDevice device;
  final String? gatewayIp;
  final bool isDemoMode;
  final ValueChanged<DiscoveredDevice>? onDeviceUpdated;

  const DeviceDetailScreen({
    super.key,
    required this.device,
    this.gatewayIp,
    this.isDemoMode = false,
    this.onDeviceUpdated,
  });

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen> {
  late DiscoveredDevice _currentDevice;
  final HistoryService _historyService = HistoryService();
  final ScannerService _scannerService = ScannerService();
  final AppSettingsService _settingsService = AppSettingsService();
  bool _isRechecking = false;

  static const primaryWarm = Color(0xFF6D4C41);
  static const deepMocha = Color(0xFF4E342E);
  static const softBrown = Color(0xFF8D6E63);
  static const warmCream = Color(0xFFF5EFEB);

  @override
  void initState() {
    super.initState();
    _currentDevice = widget.device;
    _settingsService.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    _settingsService.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  void _notifyParent() {
    widget.onDeviceUpdated?.call(_currentDevice);
  }

  Future<void> _showRenameDialog(bool isZh) async {
    final controller = TextEditingController(text: _currentDevice.displayName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isZh ? '给家庭设备起个好记的名字' : 'Customize Device Name',
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: deepMocha),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isZh ? '例如：客厅摄像头 / 爸妈的电视' : 'e.g. Living Room Camera',
            hintStyle: const TextStyle(fontSize: 13, color: Color(0xFFA1887F)),
            filled: true,
            fillColor: warmCream,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isZh ? '取消' : 'Cancel',
                style: const TextStyle(color: softBrown)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryWarm,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(isZh ? '保存名称' : 'Save Name',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (newName != null) {
      setState(() {
        if (newName.isEmpty) {
          _currentDevice = _currentDevice.copyWith(clearCustomAlias: true);
        } else {
          _currentDevice = _currentDevice.copyWith(customAlias: newName);
        }
      });
      if (!widget.isDemoMode) {
        _historyService.setCustomAlias(_currentDevice.ip, newName);
      }
      _notifyParent();
    }
  }

  void _toggleTrustStatus(bool isZh) {
    final newTrust = !_currentDevice.isTrusted;
    setState(() {
      _currentDevice = _currentDevice.copyWith(isTrusted: newTrust);
    });
    if (!widget.isDemoMode) {
      _historyService.setDeviceTrusted(_currentDevice.ip, newTrust);
    }
    _notifyParent();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(newTrust
            ? (isZh
                ? '已将“${_currentDevice.displayName}”标记为自家信任设备'
                : '${_currentDevice.displayName} marked as a trusted family device.')
            : (isZh
                ? '已取消“${_currentDevice.displayName}”的信任标记'
                : '${_currentDevice.displayName} unmarked as trusted.')),
        duration: const Duration(seconds: 2),
        backgroundColor: primaryWarm,
      ),
    );
  }

  Future<void> _recheckDevice(bool isZh) async {
    if (_isRechecking) return;
    setState(() {
      _isRechecking = true;
    });

    try {
      if (widget.isDemoMode) {
        // Interactive Demo Verification: resolve vulnerabilities whose checklists were completed!
        await Future.delayed(const Duration(milliseconds: 550));
        final remainingVulns = <SecurityVulnerability>[];
        final resolvedPorts = <int>{};

        for (final v in _currentDevice.vulnerabilities) {
          final done = _historyService.isVulnerabilityChecklistComplete(
            _currentDevice.ip,
            v.id,
            v.howToFixSteps.length,
          );
          if (done) {
            resolvedPorts.add(v.affectedPort);
          } else {
            remainingVulns.add(v);
          }
        }

        final remainingPorts = _currentDevice.openPorts
            .where((p) => !resolvedPorts.contains(p.port))
            .toList();

        if (mounted) {
          setState(() {
            _currentDevice = _currentDevice.copyWith(
              openPorts: remainingPorts,
              vulnerabilities: remainingVulns,
            );
            _isRechecking = false;
          });
          _notifyParent();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resolvedPorts.isNotEmpty
                  ? (isZh
                      ? '验证通过！已修复 ${resolvedPorts.length} 项隐患，设备安全分已提升 🎉'
                      : 'Verified! ${resolvedPorts.length} fixed service(s) closed — score updated! 🎉')
                  : (remainingVulns.isEmpty
                      ? (isZh ? '这台设备非常安全！' : 'Device is completely secure!')
                      : (isZh
                          ? '仍有 ${remainingVulns.length} 项待处理（先勾选下方修复步骤再点击验证即可体验修复效果）'
                          : '${remainingVulns.length} risk(s) active (check off fix steps below, then tap Re-Check to verify!).'))),
              backgroundColor: remainingVulns.isEmpty
                  ? const Color(0xFF2D6A4F)
                  : const Color(0xFFD97706),
            ),
          );
        }
        return;
      }

      final updated = await _scannerService.recheckHost(
        ip: _currentDevice.ip,
        mac: _currentDevice.macAddress,
        hostname: _currentDevice.hostname,
        customAlias: _currentDevice.customAlias,
        isTrusted: _currentDevice.isTrusted,
        category: _currentDevice.category,
        vendor: _currentDevice.vendor,
        gatewayIp: widget.gatewayIp ?? '192.168.1.1',
      );

      if (mounted) {
        setState(() {
          _currentDevice = updated;
          _isRechecking = false;
        });
        _notifyParent();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(updated.hasIssues
                ? (isZh
                    ? '复检完成：仍检测到 ${updated.vulnerabilities.length} 项活跃风险'
                    : 'Re-check complete: ${updated.vulnerabilities.length} active risk(s) detected.')
                : (isZh
                    ? '复检完成：所有风险端口均已关闭，设备已安全！🎉'
                    : 'Re-check complete: Device is fully secured! 🎉')),
            backgroundColor: updated.hasIssues
                ? const Color(0xFFD97706)
                : const Color(0xFF2D6A4F),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isZh
                ? '复检失败：设备暂时无响应或网络已切换，请稍后重试。'
                : 'Re-check failed: device unreachable or Wi-Fi changed.'),
            backgroundColor: const Color(0xFFD97706),
          ),
        );
      }
    } finally {
      if (mounted && _isRechecking) {
        setState(() => _isRechecking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isZh = _settingsService.isChinese;
    final isExpert = _settingsService.isExpertMode;
    final device = _currentDevice;
    final devScore = device.securityScore;
    final tier = SecurityTierExtension.fromScore(devScore);

    Color tierColor;
    Color tierBg;
    if (devScore >= 90) {
      tierColor = const Color(0xFF2D6A4F);
      tierBg = const Color(0xFFEAF5EE);
    } else if (devScore >= 75) {
      tierColor = const Color(0xFF52796F);
      tierBg = const Color(0xFFE0F2F1);
    } else if (devScore >= 60) {
      tierColor = const Color(0xFFC88A2E);
      tierBg = const Color(0xFFFFF8E1);
    } else if (devScore >= 40) {
      tierColor = const Color(0xFFD97706);
      tierBg = const Color(0xFFFFF3E0);
    } else {
      tierColor = const Color(0xFFC53030);
      tierBg = const Color(0xFFFFEBEE);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(device.displayName),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              device.isTrusted ? Icons.verified : Icons.verified_outlined,
              color: device.isTrusted ? const Color(0xFF2D6A4F) : softBrown,
            ),
            tooltip: device.isTrusted
                ? (isZh ? '自家信任设备' : 'Trusted Family Device')
                : (isZh ? '标记为自家设备' : 'Mark as Trusted Family Device'),
            onPressed: () => _toggleTrustStatus(isZh),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: isZh ? '修改设备备注名' : 'Rename Device',
            color: softBrown,
            onPressed: () => _showRenameDialog(isZh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Device Header Card
          Card(
            elevation: 0.8,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22)),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: device.hasIssues
                            ? const Color(0xFFFFF3E0)
                            : const Color(0xFFEAF5EE),
                        child: Icon(
                          device.category.icon,
                          size: 30,
                          color: device.hasIssues
                              ? const Color(0xFFD97706)
                              : const Color(0xFF2D6A4F),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    device.displayName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: deepMocha,
                                    ),
                                  ),
                                ),
                                if (device.isTrusted)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEAF5EE),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isZh ? '自家设备' : 'TRUSTED',
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2D6A4F),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${device.categoryLocalizedName(isZh)} • ${device.vendor}',
                              style: TextStyle(
                                  color: Colors.grey.shade700, fontSize: 12.5),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: warmCream,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'IP: ${device.ip} (${device.responseTimeMs}ms)',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                      color: deepMocha,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: tierBg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: tierColor.withOpacity(0.3)),
                                  ),
                                  child: Text(
                                    isZh
                                        ? '安全分: $devScore/100'
                                        : 'Score: $devScore/100 (${tier.displayName})',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: tierColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(color: Color(0xFFEFEBE9)),

                  // Quick Family Management Buttons (Rename + Trust)
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () => _showRenameDialog(isZh),
                          style: TextButton.styleFrom(
                            foregroundColor: primaryWarm,
                            backgroundColor: warmCream,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          label: Text(
                            isZh ? '修改备注名称' : 'Rename Device',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () => _toggleTrustStatus(isZh),
                          style: TextButton.styleFrom(
                            foregroundColor: device.isTrusted
                                ? const Color(0xFF2D6A4F)
                                : primaryWarm,
                            backgroundColor: device.isTrusted
                                ? const Color(0xFFEAF5EE)
                                : warmCream,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: Icon(
                            device.isTrusted
                                ? Icons.verified_rounded
                                : Icons.verified_outlined,
                            size: 15,
                          ),
                          label: Text(
                            device.isTrusted
                                ? (isZh ? '已设为自家设备' : 'Trusted Family')
                                : (isZh ? '设为自家设备' : 'Mark Trusted'),
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Re-test Device Action Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed:
                          _isRechecking ? null : () => _recheckDevice(isZh),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryWarm,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      icon: _isRechecking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation(Colors.white),
                              ),
                            )
                          : const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(
                        _isRechecking
                            ? (isZh ? '正在重新检测设备端口...' : 'Re-probing Device...')
                            : (isZh
                                ? '已完成设置？点击重新检测并验证修复'
                                : 'Re-Check Device Security Now'),
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Expert Diagnostics Card (Only in Expert Mode)
          if (isExpert) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF3E2723),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.terminal_rounded,
                          color: Color(0xFFFFCCBC), size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'EXPERT HOST DIAGNOSTICS & FINGERPRINT',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Color(0xFFFFCCBC),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Target: ${device.ip} | Hostname: ${device.hostname}',
                    style: const TextStyle(
                      color: Color(0xFFD7CCC8),
                      fontSize: 11,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Stack Heuristic: ${device.category == DeviceCategory.computer ? "TTL ≈ 128 (Windows NT SMB/RDP Stack)" : (device.category == DeviceCategory.phoneOrTablet ? "TTL ≈ 64 (Darwin/Android Mobile Stack)" : "TTL ≈ 64 (Embedded Linux / BusyBox / RTOS)")}',
                    style: const TextStyle(
                      color: Color(0xFFBCAAA4),
                      fontSize: 11,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const Divider(color: Color(0xFF5D4037), height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFFFE0B2),
                            side: const BorderSide(color: Color(0xFF8D6E63)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          icon:
                              const Icon(Icons.manage_search_rounded, size: 16),
                          label: const Text('Custom Port Sweep',
                              style: TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.bold)),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CustomPortScanScreen(
                                initialIp: device.ip,
                                initialDeviceName: device.displayName,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFFFE0B2),
                            side: const BorderSide(color: Color(0xFF8D6E63)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          icon:
                              const Icon(Icons.network_ping_rounded, size: 16),
                          label: const Text('Ping / Jitter Test',
                              style: TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.bold)),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  PingDiagnosticScreen(initialHost: device.ip),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          // Security Vulnerabilities Section
          Row(
            children: [
              Icon(
                device.hasIssues
                    ? Icons.warning_amber_rounded
                    : Icons.verified_user_outlined,
                color: device.hasIssues
                    ? const Color(0xFFD97706)
                    : const Color(0xFF2D6A4F),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  device.hasIssues
                      ? (isZh
                          ? '建议处理的家庭安全项 (${device.vulnerabilities.length})'
                          : 'Recommended Actions (${device.vulnerabilities.length})')
                      : (isZh ? '安全状态：非常放心' : 'Security Status: Clean'),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: deepMocha,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (!device.hasIssues)
            Card(
              elevation: 0.6,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEAF5EE),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check,
                          color: Color(0xFF2D6A4F), size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isZh ? '未发现任何高危或明文隐患' : 'No Security Risks Found',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                              color: deepMocha,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isZh
                                ? '这台设备没有暴露未加密的管理后台或危险端口，日常使用非常安全。'
                                : 'This device does not expose unencrypted or vulnerable administration services.',
                            style: TextStyle(
                                fontSize: 11.5, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...device.vulnerabilities.map(
              (v) => VulnerabilityCard(
                vulnerability: v,
                deviceIp: device.ip,
                onChecklistChanged: () => setState(() {}),
              ),
            ),

          const SizedBox(height: 18),

          // Network Technical Information
          Text(
            isZh ? '设备网络信息详情' : 'Technical Hardware Details',
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold, color: deepMocha),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0.6,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildDetailRow(isZh ? '局域网 IP 地址' : 'IP Address', device.ip),
                  const Divider(color: Color(0xFFF5EFEB)),
                  _buildDetailRow(
                    isZh ? '物理网卡 MAC' : 'MAC Address',
                    device.macAddress ??
                        (isZh ? '系统隐私保护隐藏' : 'Unavailable (Hidden by OS)'),
                  ),
                  const Divider(color: Color(0xFFF5EFEB)),
                  _buildDetailRow(
                      isZh ? '品牌 / 制造商' : 'Hardware Vendor', device.vendor),
                  const Divider(color: Color(0xFFF5EFEB)),
                  _buildDetailRow(
                      isZh ? '网络主机名' : 'Network Hostname', device.hostname),
                  const Divider(color: Color(0xFFF5EFEB)),
                  _buildDetailRow(isZh ? '响应延迟' : 'Latency (Ping)',
                      '${device.responseTimeMs} ms'),
                  const Divider(color: Color(0xFFF5EFEB)),
                  _buildDetailRow(
                    isZh ? '家庭网络角色' : 'Role in Network',
                    widget.gatewayIp == device.ip
                        ? (isZh ? '家庭主路由器 (默认网关)' : 'Default Gateway (Router)')
                        : (isZh ? '家庭联网终端' : 'Client Host'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Open Ports Section
          Text(
            isZh
                ? '正在开启的网络服务端口 (${device.openPorts.length})'
                : 'Active Listening Ports (${device.openPorts.length})',
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold, color: deepMocha),
          ),
          const SizedBox(height: 8),
          if (device.openPorts.isEmpty)
            Card(
              elevation: 0.6,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  isZh
                      ? '未检测到对外开放的常见端口，设备处于良好的静默防护状态。'
                      : 'No common services listening. Device appears to operate in stealth mode.',
                  style: const TextStyle(color: softBrown, fontSize: 12),
                ),
              ),
            )
          else
            Card(
              elevation: 0.6,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              child: Column(
                children: device.openPorts.map((port) {
                  return ListTile(
                    dense: true,
                    leading: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: port.isSecure
                            ? const Color(0xFFEAF5EE)
                            : const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${port.port}',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: port.isSecure
                              ? const Color(0xFF2D6A4F)
                              : const Color(0xFFD97706),
                        ),
                      ),
                    ),
                    title: Text(
                      port.serviceName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: deepMocha,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          port.description,
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey.shade600),
                        ),
                        if (port.banner != null && port.banner!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              'Banner: ${port.banner}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontFamily: 'monospace',
                                color: primaryWarm,
                              ),
                            ),
                          ),
                      ],
                    ),
                    trailing: Icon(
                      port.isSecure
                          ? Icons.lock_outline
                          : Icons.lock_open_rounded,
                      size: 17,
                      color: port.isSecure
                          ? const Color(0xFF2D6A4F)
                          : const Color(0xFFD97706),
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: softBrown)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: deepMocha,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

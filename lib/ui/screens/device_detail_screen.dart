import 'package:flutter/material.dart';
import '../../models/device_model.dart';
import '../../models/security_model.dart';
import '../../services/scanner_service.dart';
import '../../services/history_service.dart';
import '../../services/app_settings_service.dart';
import '../../services/local_ai_service.dart';
import '../../services/vendor_lookup_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/vulnerability_card.dart';
import 'custom_port_scan_screen.dart';
import 'ping_diagnostic_screen.dart';

class DeviceDetailScreen extends StatefulWidget {
  final DiscoveredDevice device;
  final String? gatewayIp;
  final String? localIp;
  final bool isDemoMode;
  final ValueChanged<DiscoveredDevice>? onDeviceUpdated;

  const DeviceDetailScreen({
    super.key,
    required this.device,
    this.gatewayIp,
    this.localIp,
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
  int _selectedQaIndex = 0;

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
    final newName = await showDeviceRenameDialog(
      context: context,
      device: _currentDevice,
      isZh: isZh,
    );
    if (!mounted || newName == null) return;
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

  void _toggleTrustStatus(bool isZh) {
    final newTrust = !_currentDevice.isTrusted;
    setState(() {
      _currentDevice = _currentDevice.copyWith(isTrusted: newTrust);
    });
    if (!widget.isDemoMode) {
      _historyService.setDeviceTrusted(
        _currentDevice.ip,
        newTrust,
        macAddress: _currentDevice.macAddress,
      );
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
            isDemo: true,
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
        isLocalPhone: widget.localIp != null &&
            widget.localIp!.isNotEmpty &&
            _currentDevice.ip == widget.localIp,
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
    final isPrivateMac = VendorLookupService.isRandomizedMac(device.macAddress);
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
                                if (isPrivateMac)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.goodSageBg,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.goodSage
                                            .withOpacity(0.35),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.privacy_tip_outlined,
                                          size: 12,
                                          color: AppColors.goodSage,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            isZh ? '隐私随机 MAC' : 'Private MAC',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.goodSage,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (isPrivateMac) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.goodSageBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.goodSage.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline_rounded,
                              size: 16, color: AppColors.goodSage),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isZh
                                  ? '现代 iPhone / Android 连 Wi-Fi 时默认开启「随机隐私 MAC 地址」以防追踪，因此无法通过网卡反查品牌——这是正常安全行为。可点下方「修改备注名称」给家人设备做标记。'
                                  : 'Modern iOS & Android phones use a randomized Private Wi-Fi MAC by default to prevent tracking, which hides the hardware brand — this is completely normal. Tap "Rename Device" below to label it.',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.deepMocha,
                                height: 1.38,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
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
                isDemoMode: widget.isDemoMode,
                onChecklistChanged: () => setState(() {}),
              ),
            ),

          const SizedBox(height: 16),

          // Offline Interactive Device Q&A Assistant Card
          _buildOfflineAssistantCard(device, isZh),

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
                    device.macAddress != null
                        ? (isPrivateMac
                            ? '${device.macAddress} (${isZh ? "隐私随机" : "Private"})'
                            : device.macAddress!)
                        : (isZh ? '系统隐私保护隐藏' : 'Unavailable (Hidden by OS)'),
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

  Widget _buildOfflineAssistantCard(DiscoveredDevice device, bool isZh) {
    final questions = isZh
        ? const [
            '这台设备有啥风险？',
            '修复会影响使用吗？',
            '这个品牌怎么改设置？',
            '要放访客 Wi-Fi 吗？',
            '不认识它怎么办？',
          ]
        : const [
            'What is the risk?',
            'Will fixing break it?',
            'Brand setup guide',
            'Use Guest Wi-Fi?',
            'Unfamiliar device?',
          ];

    final answer = _buildOfflineQaAnswer(device, _selectedQaIndex, isZh);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEAE2DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: warmCream,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.psychology_alt_rounded,
                    color: primaryWarm, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isZh
                          ? '离线 AI 安全顾问（针对这台设备）'
                          : 'Offline Device Security Assistant',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: deepMocha,
                      ),
                    ),
                    Text(
                      isZh
                          ? '100% 本地解答 • 点下方问题立即获取专属建议'
                          : '100% on-device • Tap a question for tailored advice',
                      style: const TextStyle(fontSize: 11, color: softBrown),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(questions.length, (i) {
              final selected = _selectedQaIndex == i;
              return ChoiceChip(
                label: Text(
                  questions[i],
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    color: selected ? Colors.white : deepMocha,
                  ),
                ),
                selected: selected,
                selectedColor: primaryWarm,
                backgroundColor: warmCream,
                side: BorderSide.none,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() => _selectedQaIndex = i),
              );
            }),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF7F4),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFEFEBE9)),
            ),
            child: Text(
              answer,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF4E342E),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _buildOfflineQaAnswer(
      DiscoveredDevice device, int qIndex, bool isZh) {
    final gw = widget.gatewayIp ?? '192.168.1.1';
    final ports = device.openPorts.map((p) => p.port).toSet();
    final vendorLower = '${device.vendor} ${device.displayName}'.toLowerCase();
    final aiPred = LocalAiForest.predict(device);

    switch (qIndex) {
      case 0: // What is the risk?
        if (!device.hasIssues && (aiPred == null || aiPred.anomalyScore < 0.35)) {
          return isZh
              ? '“${device.displayName}”（${device.ip}）目前未发现未加密管理后台或高危端口，安全分 ${device.securityScore}/100。'
                  '${ports.isEmpty ? "它没有对外暴露监听端口，属于非常安全的终端。" : "开放的端口（${ports.join(', ')}）属于常规本地服务，日常使用放心即可。"}'
              : '"${device.displayName}" (${device.ip}) shows no cleartext admin or high-risk ports (Score ${device.securityScore}/100). '
                  '${ports.isEmpty ? "Zero exposed listening ports — very safe." : "Open ports (${ports.join(', ')}) are normal local services."}';
        }
        final topV = device.vulnerabilities.isNotEmpty
            ? device.vulnerabilities.first
            : null;
        final drivers = aiPred != null && aiPred.topDrivers.isNotEmpty
            ? aiPred.topDrivers.map((d) => d.localizedLabel(isZh)).join(isZh ? '、' : ', ')
            : null;
        if (isZh) {
          final buf = StringBuffer()
            ..write('“${device.displayName}”当前安全分 ${device.securityScore}/100');
          if (topV != null) {
            buf.write('，最主要隐患是【${topV.localizedTitle(true)}】（端口 ${topV.affectedPort}）：${topV.localizedWhyDangerous(true)}');
          }
          if (drivers != null) {
            buf.write('\n\n🤖 本地 AI 风险归因：$drivers。');
          }
          return buf.toString();
        } else {
          final buf = StringBuffer()
            ..write('"${device.displayName}" scores ${device.securityScore}/100');
          if (topV != null) {
            buf.write('. Top issue: ${topV.title} (port ${topV.affectedPort}) — ${topV.localizedWhyDangerous(false)}');
          }
          if (drivers != null) {
            buf.write('\n\n🤖 On-Device AI Drivers: $drivers.');
          }
          return buf.toString();
        }

      case 1: // Will fixing break normal use?
        if (device.category == DeviceCategory.smartCamera) {
          return isZh
              ? '不会影响正常看监控！关闭本地 Telnet（23）或未加密 RTSP（554）后，你用手机官方 App（如 Tapo / 米家 / 萤石）远程看实时画面和回放完全不受影响；只有第三方本地 NVR 录像机才需要 RTSP，如确实要用请设置独立强密码。'
              : 'Normal viewing will NOT break! Turning off Telnet (23) or unencrypted local RTSP (554) keeps your official mobile app live view and cloud playback working normally. Only third-party local NVR software uses RTSP — if needed, set a unique strong RTSP password.';
        }
        if (device.category == DeviceCategory.gateway) {
          return isZh
              ? '不会断网！关闭路由器 UPnP（1900）、Telnet（23）或将管理后台改为 HTTPS 后，全家手机和电脑上网速度与连接完全不受影响。只有极少数老式游戏主机联机才会用到 UPnP。'
              : 'Your Wi-Fi will NOT disconnect! Disabling UPnP (1900), Telnet (23), or switching the admin portal to HTTPS keeps normal Internet access unaffected. Only rare legacy game consoles rely on UPnP.';
        }
        if (device.category == DeviceCategory.printer) {
          return isZh
              ? '一般不会影响打印！关闭旧式无密码 RAW 9100 或明文 HTTP 后，手机 AirPrint 和电脑标准 IPP（631）/ 官方驱动依然可以正常打印。'
              : 'Normal printing still works! Turning off unauthenticated RAW 9100 or plain HTTP keeps Apple AirPrint, IPP (631), and official vendor drivers working cleanly.';
        }
        if (device.category == DeviceCategory.computer) {
          return isZh
              ? '日常上网完全不受影响！关闭不必要的远程桌面（3389）、VNC（5900）或局域网共享（445）只会阻止同一 Wi-Fi 下的其他设备远程连接你的电脑，你在本机办公、游戏和上网一切照常。'
              : 'Daily use is unaffected! Turning off unused RDP (3389), VNC (5900), or SMB file sharing (445) only blocks other devices on the Wi-Fi from remotely accessing your PC.';
        }
        return isZh
            ? '关闭未加密的旧协议或开启加密访问后，这台设备的日常正常功能不会受影响；建议改完一项就点上方的“重新检测”实时确认效果。'
            : 'Closing unused cleartext services or enabling encrypted access keeps normal daily features working. Tap "Re-Check Device Security Now" above after each change to verify.';

      case 2: // Brand-specific setup guide
        if (vendorLower.contains('unifi') || vendorLower.contains('fiberhome')) {
          return isZh
              ? 'TM Unifi / FiberHome 路由器设置路径：\n1. 手机浏览器打开 http://$gw 登录后台（默认账号密码通常印在路由器底部贴纸）。\n2. 进入「Security / 安全」关闭 Telnet 与 WAN 远程管理；进入「Network → UPnP」关闭 UPnP。\n3. 建议在「WLAN」里把加密方式设为 WPA2-PSK 或 WPA3。'
              : 'TM Unifi / FiberHome Router Steps:\n1. Open http://$gw in your browser (credentials are on the router bottom label).\n2. Under Security, disable Telnet and Remote WAN Management; under Network → UPnP, disable UPnP.\n3. Under WLAN, ensure WPA2-PSK or WPA3 encryption is enabled.';
        }
        if (vendorLower.contains('tp-link') ||
            vendorLower.contains('tapo') ||
            vendorLower.contains('deco')) {
          return isZh
              ? 'TP-Link / Tapo / Deco 操作指引：\n• 如果是 Tapo 摄像头：打开 Tapo App → 设备设置 → 高级设置 → 摄像头账号（关闭或修改强密码）并更新固件。\n• 如果是 Archer/Deco 路由器：打开 Tether / Deco App → 更多 → 高级 → 关闭 UPnP，并在“访客网络”中为 IoT 开启隔离。'
              : 'TP-Link / Tapo / Deco Steps:\n• For Tapo cameras: Tapo App → Device Settings → Advanced Settings → Camera Account (disable or set a strong password) and update firmware.\n• For Archer/Deco routers: Tether/Deco App → More → Advanced → disable UPnP and enable Guest Network isolation.';
        }
        if (vendorLower.contains('xiaomi') ||
            vendorLower.contains('mijia') ||
            vendorLower.contains('aqara')) {
          return isZh
              ? '小米 / 米家 / Aqara 设备指引：\n1. 打开「米家 App」→ 点进该设备 → 右上角「…」→ 固件更新，保持最新版。\n2. 在设置中关闭不用的“局域网通信/NAS 转存/RTSP”。\n3. 建议把它连到路由器的 2.4GHz 访客 Wi-Fi 与手机电脑隔离。'
              : 'Xiaomi / MiJia / Aqara Steps:\n1. Open Mi Home App → select device → "..." → Firmware Update.\n2. Disable unused local LAN / RTSP features in device settings.\n3. Connect it to your router\'s 2.4 GHz Guest Wi-Fi to isolate it from phones & PCs.';
        }
        if (vendorLower.contains('hikvision') ||
            vendorLower.contains('ezviz') ||
            vendorLower.contains('dahua')) {
          return isZh
              ? '海康威视 / 萤石 / 大华监控指引：\n1. 打开官方 App（萤石云/Hik-Connect/DMSS）或浏览器访问 http://${device.ip}。\n2. 立刻修改默认管理员密码，在「网络 → 高级配置」中关闭 Telnet/SSH 与 UPnP 自动映射。\n3. 强烈建议放入独立的访客 Wi-Fi 或监控 VLAN。'
              : 'Hikvision / Ezviz / Dahua Steps:\n1. Open the official app (Hik-Connect / Ezviz / DMSS) or http://${device.ip}.\n2. Change any default admin password, and disable Telnet & UPnP under Network → Advanced.\n3. Isolate the camera on Guest Wi-Fi.';
        }
        if (vendorLower.contains('asus')) {
          return isZh
              ? '华硕（ASUS）路由器指引：\n1. 打开 ASUS Router App 或访问 https://$gw。\n2. 在「系统管理」中关闭 Telnet、启用 HTTPS 登录；在「外部网络 WAN」中关闭 UPnP。\n3. 开启 AiProtection 家庭防护与独立访客网络。'
              : 'ASUS Router Steps:\n1. Open ASUS Router App or https://$gw.\n2. Under Administration, disable Telnet and enforce HTTPS; under WAN, disable UPnP.\n3. Enable AiProtection and Guest Network isolation.';
        }
        return isZh
            ? '通用安全配置指引（${device.vendor} • ${device.ip}）：\n1. 打开该设备官方手机 App，检查并安装最新固件更新。\n2. 修改出厂默认密码，关闭不用的本地远程访问（Telnet / FTP / UPnP）。\n3. 如需在路由器端管控该设备，请在浏览器打开 http://$gw 进入路由器后台。'
            : 'General Setup Guide (${device.vendor} • ${device.ip}):\n1. Open the vendor\'s official app and install the latest firmware.\n2. Replace any default password and disable unused local remote services (Telnet / FTP / UPnP).\n3. To manage router-level access, open http://$gw.';

      case 3: // Guest Wi-Fi?
        if (device.category == DeviceCategory.smartCamera ||
            device.category == DeviceCategory.iotDevice) {
          return isZh
              ? '✅ 强烈建议移到「访客 Wi-Fi（Guest Wi-Fi）」！\n摄像头和智能插座/灯泡属于高暴露面 IoT 设备，放进访客 Wi-Fi 后：\n• 即使它被攻破，黑客也摸不到你主网里的手机、电脑和网银；\n• 官方 App 走云端中转，远程查看和控制通常完全不受影响。'
              : '✅ Strongly recommended! Moving cameras and smart IoT gadgets onto Guest Wi-Fi isolates them from your family\'s phones and laptops while keeping official cloud apps working normally.';
        }
        if (device.category == DeviceCategory.gateway ||
            device.category == DeviceCategory.printer ||
            device.category == DeviceCategory.computer ||
            device.category == DeviceCategory.phoneOrTablet) {
          return isZh
              ? '不需要放访客 Wi-Fi。路由器、常用手机、办公电脑和共享打印机建议留在「主 Wi-Fi」，确保家庭内部投屏、打印和文件传输顺畅；只把访客设备、监控摄像头和杂牌智能家电放进访客 Wi-Fi 即可。'
              : 'Keep this on your Main Wi-Fi. Phones, laptops, printers, and your router belong on the main network so printing and casting work smoothly — reserve Guest Wi-Fi for visitors, cameras, and IoT gadgets.';
        }
        return isZh
            ? '如果这台设备不需要和手机/电脑局域网互传（比如纯联网智能设备或客人手机），放进访客 Wi-Fi 会更安全；如果是电视投屏设备，则需和手机在同一主 Wi-Fi 下。'
            : 'If it doesn\'t need local LAN casting/sharing with your phone, Guest Wi-Fi is safer. If you cast video/audio to it from your phone, keep both on the Main Wi-Fi.';

      default: // Unfamiliar device?
        return isZh
            ? '不认识 ${device.ip}（${device.vendor}）时，按这 3 步排查最省心：\n1. 先问一下家人有没有新连的手机、平板、电视盒子或智能家电（苹果/安卓新系统会隐藏设备名，可点上方铅笔图标给它加备注）。\n2. 浏览器打开路由器后台 http://$gw，在「已连接设备」里暂时“拉黑/限速”这个 IP 或 MAC，看家里哪台设备断网了就能立刻定位。\n3. 如果确认是隔壁蹭网，立刻修改 Wi-Fi 密码（推荐 WPA2/WPA3，12 位以上字母+数字）并踢下线！'
            : 'Not sure what ${device.ip} (${device.vendor}) is? Follow 3 easy steps:\n1. Ask family members if they connected a new phone, tablet, TV box, or smart plug (modern phones hide hostnames for privacy — tap the edit icon above to label it).\n2. Open your router admin at http://$gw and temporarily pause/block this IP or MAC to see which physical device loses Wi-Fi.\n3. If it\'s an unauthorized neighbor, change your Wi-Fi password (WPA2/WPA3, 12+ characters) immediately.';
    }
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

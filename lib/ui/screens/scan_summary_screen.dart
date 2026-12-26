import 'package:flutter/material.dart';
import '../../models/device_model.dart';
import '../../models/security_model.dart';
import '../../services/app_settings_service.dart';
import '../../services/history_service.dart';
import '../../services/network_info_service.dart';
import '../../services/security_scoring_service.dart';
import '../widgets/report_modal.dart';
import '../widgets/score_gauge.dart';
import 'device_detail_screen.dart';

class ScanSummaryScreen extends StatefulWidget {
  final NetworkAuditResult auditResult;
  final List<DiscoveredDevice> devices;
  final NetworkContext? networkContext;
  final ScanDiffResult? diffResult;
  final int? previousScore;
  final bool isDemoMode;
  final ValueChanged<DiscoveredDevice>? onDeviceUpdated;
  final VoidCallback? onTrustAll;

  const ScanSummaryScreen({
    super.key,
    required this.auditResult,
    required this.devices,
    this.networkContext,
    this.diffResult,
    this.previousScore,
    this.isDemoMode = false,
    this.onDeviceUpdated,
    this.onTrustAll,
  });

  @override
  State<ScanSummaryScreen> createState() => _ScanSummaryScreenState();
}

class _ScanSummaryScreenState extends State<ScanSummaryScreen> {
  static const primaryWarm = Color(0xFF6D4C41);
  static const deepMocha = Color(0xFF4E342E);
  static const softBrown = Color(0xFF8D6E63);
  static const warmCream = Color(0xFFF5EFEB);

  late List<DiscoveredDevice> _devices;
  late NetworkAuditResult _auditResult;
  ScanDiffResult? _diffResult;
  bool _allTrustedConfirmed = false;

  @override
  void initState() {
    super.initState();
    _devices = List<DiscoveredDevice>.from(widget.devices);
    _auditResult = widget.auditResult;
    _diffResult = widget.diffResult;
  }

  void _onLocalDeviceUpdated(DiscoveredDevice updated) {
    final idx = _devices.indexWhere((d) => d.ip == updated.ip);
    if (idx != -1) {
      final nextDevices = List<DiscoveredDevice>.from(_devices);
      nextDevices[idx] = updated;
      final ctx = widget.networkContext;
      final nextAudit = SecurityScoringService.evaluateNetworkHealth(
        subnet: ctx?.subnetPrefix ?? _auditResult.subnet,
        prefixLength: ctx?.prefixLength ?? _auditResult.prefixLength,
        localIp: ctx?.localIp ?? _auditResult.localIp,
        gatewayIp: ctx?.gatewayIp ?? _auditResult.gatewayIp ?? '${_auditResult.subnet}.1',
        wifiSsid: widget.isDemoMode
            ? 'Demo-SmartHome-WiFi'
            : (ctx?.wifiSsid ?? _auditResult.wifiSsid ?? 'Home Wi-Fi'),
        devices: nextDevices,
      );
      ScanDiffResult? nextDiff = _diffResult;
      if (updated.isTrusted &&
          nextDiff != null &&
          nextDiff.newUntrustedIps.contains(updated.ip)) {
        final remaining = Set<String>.from(nextDiff.newUntrustedIps)
          ..remove(updated.ip);
        nextDiff = ScanDiffResult(
          isFirstBaseline: nextDiff.isFirstBaseline,
          newUntrustedIps: remaining,
          offlineDeviceNames: nextDiff.offlineDeviceNames,
          newlyExposedPortAlerts: nextDiff.newlyExposedPortAlerts,
        );
      }
      if (mounted) {
        setState(() {
          _devices = nextDevices;
          _auditResult = nextAudit;
          _diffResult = nextDiff;
        });
      }
    }
    widget.onDeviceUpdated?.call(updated);
  }

  @override
  Widget build(BuildContext context) {
    final isZh = AppSettingsService().isChinese;
    final score = _auditResult.overallScore;
    final tier = _auditResult.tier;
    final total = _devices.length;
    final riskyDevices = _devices.where((d) => d.hasIssues).toList()
      ..sort((a, b) {
        final aMax = a.vulnerabilities
            .map((v) => v.riskLevel.priority)
            .fold<int>(0, (m, v) => v > m ? v : m);
        final bMax = b.vulnerabilities
            .map((v) => v.riskLevel.priority)
            .fold<int>(0, (m, v) => v > m ? v : m);
        if (bMax != aMax) return bMax.compareTo(aMax);
        return b.riskScoreDeduction.compareTo(a.riskScoreDeduction);
      });
    final safeCount = total - riskyDevices.length;
    final diff = _diffResult;
    final newStrangers = diff == null
        ? const <DiscoveredDevice>[]
        : _devices
            .where((d) => diff.newUntrustedIps.contains(d.ip))
            .toList();
    final radioSummary = widget.networkContext?.radioSummaryLabel;

    // Group devices by category for instant visual household headcount
    final counts = <DeviceCategory, int>{};
    for (final d in _devices) {
      counts[d.category] = (counts[d.category] ?? 0) + 1;
    }

    final prev = widget.previousScore;
    final delta = prev != null ? (score - prev) : null;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF8F5),
      appBar: AppBar(
        title: Text(
          isZh ? '本次家庭网络体检总结' : 'Home Wi-Fi Checkup Summary',
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 17, color: deepMocha),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFFFAF8F5),
        elevation: 0,
        iconTheme: const IconThemeData(color: primaryWarm),
        actions: [
          IconButton(
            icon: const Icon(Icons.description_outlined, size: 21),
            tooltip: isZh ? '导出详细报告' : 'Export Full Report',
            onPressed: () => ReportModal.show(context, _auditResult),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // 1. Hero Score & One-Sentence Family Verdict
          Card(
            elevation: 0.8,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                children: [
                  ScoreGauge(score: score, size: 158),
                  const SizedBox(height: 12),
                  Text(
                    riskyDevices.isEmpty
                        ? (isZh
                            ? '太棒了！共发现 $total 台在线设备，全部处于安全状态。'
                            : 'Great news! All $total active device(s) on your Wi-Fi look clean and secure.')
                        : (isZh
                            ? '共发现 $total 台设备：$safeCount 台安全，${riskyDevices.length} 台建议按指引优化。'
                            : 'Found $total devices: $safeCount secure, ${riskyDevices.length} need simple security fixes.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: deepMocha,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tier.localizedDescription(isZh),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: softBrown),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      _buildInfoPill(
                        Icons.wifi_rounded,
                        '${widget.auditResult.wifiSsid ?? "Home Wi-Fi"}${radioSummary != null ? " • $radioSummary" : ""}',
                        warmCream,
                        deepMocha,
                      ),
                      if (delta != null)
                        _buildInfoPill(
                          delta >= 0
                              ? Icons.trending_up_rounded
                              : Icons.trending_down_rounded,
                          delta >= 0
                              ? (isZh ? '较上次 +$delta 分' : '+$delta pts vs last')
                              : (isZh ? '较上次 $delta 分' : '$delta pts vs last'),
                          delta >= 0
                              ? const Color(0xFFEAF5EE)
                              : const Color(0xFFFDF2F2),
                          delta >= 0
                              ? const Color(0xFF2D6A4F)
                              : const Color(0xFFC53030),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Anti-Piggybacking & Network Change Watch Card (防蹭网变动监测)
          _buildDiffCard(context, isZh, diff, newStrangers),
          const SizedBox(height: 14),

          // 3. Visual Device Breakdown (一目了然核对家里设备数量)
          Card(
            elevation: 0.6,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.pie_chart_outline_rounded,
                          size: 19, color: primaryWarm),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isZh
                              ? '家里联网设备构成 ($total 台)'
                              : 'Household Device Breakdown ($total)',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: deepMocha,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: counts.entries.map((entry) {
                      final cat = entry.key;
                      final count = entry.value;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: warmCream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFEAE2DC)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(cat.icon, size: 16, color: primaryWarm),
                            const SizedBox(width: 6),
                            Text(
                              '${_shortCategoryLabel(cat, isZh)} × $count',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: deepMocha,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4. Top Priority Fixes (直达傻瓜式修复步骤)
          if (riskyDevices.isNotEmpty) ...[
            Text(
              isZh
                  ? '优先修复清单 (${riskyDevices.length})'
                  : 'Priority Actions (${riskyDevices.length})',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: deepMocha,
              ),
            ),
            const SizedBox(height: 8),
            ...riskyDevices.take(3).map((dev) {
              final sortedVulns = List<SecurityVulnerability>.from(dev.vulnerabilities)
                ..sort((a, b) => b.riskLevel.priority.compareTo(a.riskLevel.priority));
              final topVuln = sortedVulns.first;
              return Card(
                elevation: 0.6,
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFF3D5B5)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFFFF3E0),
                    child: Icon(dev.category.icon,
                        color: const Color(0xFFD97706), size: 20),
                  ),
                  title: Text(
                    dev.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: deepMocha,
                    ),
                  ),
                  subtitle: Text(
                    '${dev.ip} • ${topVuln.localizedTitle(isZh)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded,
                      size: 14, color: primaryWarm),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DeviceDetailScreen(
                          device: dev,
                          gatewayIp: widget.networkContext?.gatewayIp,
                          localIp: widget.networkContext?.localIp,
                          isDemoMode: widget.isDemoMode,
                          onDeviceUpdated: _onLocalDeviceUpdated,
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
            const SizedBox(height: 10),
          ],

          // 5. Bottom Actions
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryWarm,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.list_alt_rounded, size: 18),
                  label: Text(
                    isZh ? '查看完整设备列表' : 'Full Device List',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () => ReportModal.show(context, _auditResult),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryWarm,
                  side: const BorderSide(color: Color(0xFFD7CCC8)),
                  padding:
                      const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.ios_share_rounded, size: 17),
                label: Text(
                  isZh ? '导出' : 'Export',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDiffCard(
    BuildContext context,
    bool isZh,
    ScanDiffResult? diff,
    List<DiscoveredDevice> newStrangers,
  ) {
    final hasStrangers = newStrangers.isNotEmpty;
    final hasPortAlerts =
        diff != null && diff.newlyExposedPortAlerts.isNotEmpty;
    final isFirst = diff == null || diff.isFirstBaseline;

    final Color bgColor;
    final Color borderColor;
    final Color accentColor;
    final IconData icon;
    final String title;
    final String subtitle;

    if (hasStrangers) {
      bgColor = const Color(0xFFFDF2F2);
      borderColor = const Color(0xFFEF9A9A);
      accentColor = const Color(0xFFC53030);
      icon = Icons.person_add_alt_1_rounded;
      title = isZh
          ? '防蹭网提醒：发现 ${newStrangers.length} 台新接入陌生设备'
          : 'New Device Alert: ${newStrangers.length} Unfamiliar Host(s) Joined';
      subtitle = isZh
          ? '与上次家庭记录相比新出现的设备：${newStrangers.map((d) => "${d.displayName} (${d.ip})").join("、")}。若是自家设备可标记信任。'
          : 'Joined since last baseline: ${newStrangers.map((d) => "${d.displayName} (${d.ip})").join(", ")}. Verify you recognize them.';
    } else if (hasPortAlerts) {
      bgColor = const Color(0xFFFFF8F2);
      borderColor = const Color(0xFFF3D5B5);
      accentColor = const Color(0xFFD97706);
      icon = Icons.notification_important_outlined;
      title = isZh ? '端口变动提醒：老设备新开了风险端口' : 'Port Change Alert on Existing Host';
      subtitle = diff.newlyExposedPortAlerts.join('\n');
    } else if (isFirst) {
      bgColor = const Color(0xFFFFFBF4);
      borderColor = const Color(0xFFEAE2DC);
      accentColor = primaryWarm;
      icon = Icons.verified_user_outlined;
      title = isZh ? '已建立家庭常驻设备基线' : 'Home Device Baseline Created';
      subtitle = isZh
          ? '核对下方设备数量后，点击按钮即可全部设为“自家设备”。以后只要有陌生人蹭网，扫描就会立刻标红预警！'
          : 'If all devices below belong to your home, confirm them once so future unknown guests are immediately flagged as NEW.';
    } else {
      bgColor = const Color(0xFFEAF5EE);
      borderColor = const Color(0xFFC8E6C9);
      accentColor = const Color(0xFF2D6A4F);
      icon = Icons.check_circle_outline_rounded;
      title = isZh ? '防蹭网监测正常：无陌生新设备接入' : 'No New Unfamiliar Devices Detected';
      subtitle = (diff.offlineDeviceNames.isNotEmpty)
          ? (isZh
              ? '相比上次，有 ${diff.offlineDeviceNames.length} 台设备当前处于离线/关机状态。'
              : '${diff.offlineDeviceNames.length} previously seen device(s) are currently offline.')
          : (isZh
              ? '当前在线设备均与您家的常驻基线一致，未发现异常蹭网接入。'
              : 'All active hosts match your known home Wi-Fi baseline.');
    }

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
                fontSize: 12, color: Color(0xFF5D4037), height: 1.4),
          ),
          if ((isFirst || hasStrangers) &&
              widget.onTrustAll != null &&
              !_allTrustedConfirmed) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  widget.onTrustAll?.call();
                  final nextDevices =
                      _devices.map((d) => d.copyWith(isTrusted: true)).toList();
                  final ctx = widget.networkContext;
                  final nextAudit = SecurityScoringService.evaluateNetworkHealth(
                    subnet: ctx?.subnetPrefix ?? _auditResult.subnet,
                    prefixLength: ctx?.prefixLength ?? _auditResult.prefixLength,
                    localIp: ctx?.localIp ?? _auditResult.localIp,
                    gatewayIp: ctx?.gatewayIp ?? _auditResult.gatewayIp ?? '${_auditResult.subnet}.1',
                    wifiSsid: widget.isDemoMode
                        ? 'Demo-SmartHome-WiFi'
                        : (ctx?.wifiSsid ?? _auditResult.wifiSsid ?? 'Home Wi-Fi'),
                    devices: nextDevices,
                  );
                  setState(() {
                    _allTrustedConfirmed = true;
                    _devices = nextDevices;
                    _auditResult = nextAudit;
                    _diffResult = const ScanDiffResult(
                      isFirstBaseline: false,
                      newUntrustedIps: {},
                      offlineDeviceNames: [],
                      newlyExposedPortAlerts: [],
                    );
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isZh
                          ? '✅ 已将当前全部设备加入自家信任白名单！'
                          : '✅ All current devices added to your trusted home whitelist!'),
                      backgroundColor: const Color(0xFF2D6A4F),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2D6A4F),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFA5D6A7)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.verified_rounded, size: 16),
                label: Text(
                  isZh ? '全部确认为自家设备（加入防蹭网白名单）' : 'Confirm All as Trusted Home Devices',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoPill(IconData icon, String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
            ),
          ),
        ],
      ),
    );
  }

  String _shortCategoryLabel(DeviceCategory cat, bool isZh) {
    switch (cat) {
      case DeviceCategory.gateway:
        return isZh ? '路由器' : 'Router';
      case DeviceCategory.phoneOrTablet:
        return isZh ? '手机/平板' : 'Phone';
      case DeviceCategory.computer:
        return isZh ? '电脑' : 'Computer';
      case DeviceCategory.entertainment:
        return isZh ? '电视/影音' : 'TV/Media';
      case DeviceCategory.smartCamera:
        return isZh ? '摄像头' : 'Camera';
      case DeviceCategory.iotDevice:
        return isZh ? '智能家居' : 'Smart IoT';
      case DeviceCategory.printer:
        return isZh ? '打印机' : 'Printer';
      case DeviceCategory.unknown:
        return isZh ? '其他设备' : 'Other';
    }
  }
}

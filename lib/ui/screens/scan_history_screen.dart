import 'package:flutter/material.dart';
import '../../models/security_model.dart';
import '../../services/app_settings_service.dart';
import '../../services/history_service.dart';
import '../theme/app_theme.dart';

class ScanHistoryScreen extends StatefulWidget {
  final bool isDemoMode;

  const ScanHistoryScreen({
    super.key,
    this.isDemoMode = false,
  });

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  final HistoryService _historyService = HistoryService();
  final AppSettingsService _settingsService = AppSettingsService();

  String? _selectedSsidFilter;
  bool _compareMode = false;
  final List<String> _selectedIds = [];

  @override
  void initState() {
    super.initState();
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

  List<AuditHistoryEntry> get _allEntriesNewestFirst {
    final source = widget.isDemoMode
        ? HistoryService.demoHistoryEntries()
        : _historyService.history;
    final list = List<AuditHistoryEntry>.from(source);
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  List<String> _uniqueSsids(List<AuditHistoryEntry> entries) {
    final seen = <String>{};
    final out = <String>[];
    for (final e in entries) {
      final s = e.wifiSsid.trim();
      if (s.isNotEmpty && seen.add(s)) out.add(s);
    }
    return out;
  }

  List<AuditHistoryEntry> _filteredEntries(List<AuditHistoryEntry> all) {
    if (_selectedSsidFilter == null) return all;
    return all.where((e) => e.wifiSsid.trim() == _selectedSsidFilter).toList();
  }

  AuditHistoryEntry? _previousEntryFor(
    AuditHistoryEntry entry,
    List<AuditHistoryEntry> orderedNewestFirst,
  ) {
    final idx = orderedNewestFirst.indexWhere((e) => e.id == entry.id);
    if (idx == -1 || idx + 1 >= orderedNewestFirst.length) return null;
    // Prefer the previous scan on the same Wi-Fi network when available
    for (int i = idx + 1; i < orderedNewestFirst.length; i++) {
      final cand = orderedNewestFirst[i];
      if (entry.networkKey.isNotEmpty && cand.networkKey == entry.networkKey) {
        return cand;
      }
      if (cand.wifiSsid.toLowerCase() == entry.wifiSsid.toLowerCase()) {
        return cand;
      }
    }
    return orderedNewestFirst[idx + 1];
  }

  String _formatDateTime(DateTime dt, {bool compact = false}) {
    final local = dt.toLocal();
    final mm = local.month.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    if (compact) return '$mm/$dd $hh:$min';
    return '${local.year}-$mm-$dd $hh:$min';
  }

  Color _scoreColor(int score) => AppColors.scoreColor(score);

  Color _scoreBg(int score) => AppColors.scoreBgColor(score);

  void _toggleCompareMode() {
    setState(() {
      _compareMode = !_compareMode;
      _selectedIds.clear();
    });
  }

  void _handleCardTap(
    AuditHistoryEntry entry,
    List<AuditHistoryEntry> visibleEntries,
    List<AuditHistoryEntry> allEntries,
  ) {
    if (_compareMode) {
      setState(() {
        if (_selectedIds.contains(entry.id)) {
          _selectedIds.remove(entry.id);
        } else {
          if (_selectedIds.length >= 2) {
            _selectedIds.removeAt(0);
          }
          _selectedIds.add(entry.id);
        }
      });
      if (_selectedIds.length == 2) {
        final first = allEntries.firstWhere((e) => e.id == _selectedIds[0]);
        final second = allEntries.firstWhere((e) => e.id == _selectedIds[1]);
        _openComparisonSheet(HistoryService.compareScans(first, second));
      }
      return;
    }

    final prev = _previousEntryFor(entry, visibleEntries);
    _openScanDetailSheet(entry, prev, allEntries);
  }

  void _openScanDetailSheet(
    AuditHistoryEntry entry,
    AuditHistoryEntry? previousEntry,
    List<AuditHistoryEntry> allEntries,
  ) {
    final diffVsPrev = previousEntry != null
        ? HistoryService.compareScans(previousEntry, entry)
        : null;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceWarm,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final isZh = _settingsService.isChinese;
        final tier = SecurityTierExtension.fromScore(entry.score);
        final accent = _scoreColor(entry.score);
        final accentBg = _scoreBg(entry.score);

        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          expand: false,
          builder: (ctx, scrollController) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppColors.outlineWarm,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: accentBg,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${entry.score}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.wifiSsid,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.deepMocha,
                                ),
                              ),
                              Text(
                                '${_formatDateTime(entry.timestamp)} • ${tier.localizedName(isZh)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.softBrown,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded,
                              color: AppColors.softBrown),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    // Compact Network Metadata Chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _buildMetaChip(
                          Icons.devices_rounded,
                          isZh
                              ? '${entry.totalDevices} 台设备'
                              : '${entry.totalDevices} devices',
                        ),
                        _buildMetaChip(
                          entry.riskyDevices > 0
                              ? Icons.warning_amber_rounded
                              : Icons.verified_outlined,
                          entry.riskyDevices > 0
                              ? (isZh
                                  ? '${entry.riskyDevices} 台有风险'
                                  : '${entry.riskyDevices} risky')
                              : (isZh ? '无高危设备' : 'All clean'),
                          color: entry.riskyDevices > 0
                              ? AppColors.warnAmber
                              : AppColors.safeGreen,
                        ),
                        if (entry.subnet.isNotEmpty)
                          _buildMetaChip(Icons.lan_outlined, entry.subnet),
                        if (entry.wifiBand != null &&
                            entry.wifiBand!.isNotEmpty)
                          _buildMetaChip(
                              Icons.wifi_tethering_rounded, entry.wifiBand!),
                        if (entry.securityType != null &&
                            entry.securityType!.isNotEmpty)
                          _buildMetaChip(
                              Icons.lock_outline_rounded, entry.securityType!),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Automatic Diff vs Previous Scan
                    if (diffVsPrev != null) ...[
                      _buildInlineDiffCard(
                        diff: diffVsPrev,
                        isZh: isZh,
                        onOpenFullDiff: () {
                          Navigator.pop(ctx);
                          _openComparisonSheet(diffVsPrev);
                        },
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Full Device Snapshot List (tap any device to expand ports & risks)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isZh
                                ? '本次扫描设备详情 (${entry.devices.length})'
                                : 'Saved Devices (${entry.devices.length})',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.deepMocha,
                            ),
                          ),
                        ),
                        if (entry.devices.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              isZh ? '点击展开' : 'Tap to expand',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.softBrown,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (entry.devices.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borderWarm),
                        ),
                        child: Text(
                          isZh
                              ? '此记录来自旧版仅摘要存档（无逐设备明细）；之后所有新完成的扫描都会自动保存完整设备与端口快照。'
                              : 'This older record stores summary counts only. All new completed scans automatically save full device and port snapshots.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.softBrown,
                            height: 1.4,
                          ),
                        ),
                      )
                    else
                      ...entry.devices
                          .map((dev) => _buildExpandableDeviceTile(dev, isZh)),

                    const SizedBox(height: 14),
                    // Clean Footer Actions
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (allEntries.length >= 2)
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              setState(() {
                                _selectedSsidFilter = null;
                                _compareMode = true;
                                _selectedIds
                                  ..clear()
                                  ..add(entry.id);
                              });
                            },
                            icon: const Icon(Icons.compare_arrows_rounded,
                                size: 17),
                            label: Text(
                              isZh ? '与其他记录对比' : 'Compare with Another',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        if (!widget.isDemoMode)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.dangerRed,
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _confirmDeleteSingle(entry, isZh);
                            },
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 17),
                            label: Text(
                              isZh ? '删除此记录' : 'Delete Record',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildExpandableDeviceTile(SavedDeviceRecord dev, bool isZh) {
    final accent = _scoreColor(dev.securityScore);
    final accentBg = _scoreBg(dev.securityScore);

    return Card(
      elevation: 0.4,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderWarm),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          leading: CircleAvatar(
            radius: 18,
            backgroundColor: accentBg,
            child: Icon(dev.category.icon, size: 18, color: accent),
          ),
          title: Text(
            dev.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.deepMocha,
            ),
          ),
          subtitle: Text(
            '${dev.ip} • ${dev.vendor}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.softBrown),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: accentBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${dev.securityScore}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ),
          children: [
            const Divider(height: 12, color: AppColors.warmCream),
            if (dev.macAddress != null && dev.macAddress!.isNotEmpty)
              _buildDetailLine(isZh ? 'MAC 地址' : 'MAC', dev.macAddress!),
            _buildDetailLine(
              isZh ? '信任状态' : 'Trust',
              dev.isTrusted
                  ? (isZh ? '自家信任设备' : 'Trusted')
                  : (isZh ? '未标记信任' : 'Untrusted'),
            ),
            _buildDetailLine(
              isZh ? '开放端口' : 'Open Ports',
              dev.openPorts.isEmpty
                  ? (isZh ? '无对外开放端口' : 'None (stealth)')
                  : dev.openPorts.join(', '),
            ),
            if (dev.vulnerabilityTitles.isNotEmpty) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: dev.vulnerabilityTitles
                      .map((title) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.dangerRedBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.dangerRed,
                              ),
                            ),
                          ))
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: const TextStyle(fontSize: 11.5, color: AppColors.softBrown),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.deepMocha,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInlineDiffCard({
    required ScanComparisonResult diff,
    required bool isZh,
    required VoidCallback onOpenFullDiff,
  }) {
    final scorePrefix = diff.scoreDelta > 0 ? '+' : '';
    final scoreBadgeColor = diff.scoreDelta > 0
        ? AppColors.safeGreen
        : (diff.scoreDelta < 0 ? AppColors.dangerRed : AppColors.softBrown);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpenFullDiff,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderWarm),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.compare_arrows_rounded,
                      size: 18, color: AppColors.primaryWarm),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isZh
                          ? '对比上一次扫描 (${_formatDateTime(diff.older.timestamp, compact: true)})'
                          : 'Changes vs Previous (${_formatDateTime(diff.older.timestamp, compact: true)})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.deepMocha,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      size: 18, color: AppColors.softBrown),
                ],
              ),
              const SizedBox(height: 8),
              if (!diff.hasChanges)
                Text(
                  isZh
                      ? '✅ 与上次扫描完全一致，未发现新设备或端口变化。'
                      : '✅ Identical to the previous scan — no network changes.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.safeGreen,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (diff.scoreDelta != 0)
                      _buildDeltaBadge(
                        isZh
                            ? '评分 $scorePrefix${diff.scoreDelta} 分'
                            : 'Score $scorePrefix${diff.scoreDelta}',
                        scoreBadgeColor,
                      ),
                    if (diff.addedDevices.isNotEmpty)
                      _buildDeltaBadge(
                        isZh
                            ? '+${diff.addedDevices.length} 新增设备'
                            : '+${diff.addedDevices.length} joined',
                        AppColors.dangerRed,
                      ),
                    if (diff.removedDevices.isNotEmpty)
                      _buildDeltaBadge(
                        isZh
                            ? '-${diff.removedDevices.length} 已离线'
                            : '-${diff.removedDevices.length} offline',
                        AppColors.softBrown,
                      ),
                    if (diff.changedDevices.isNotEmpty)
                      _buildDeltaBadge(
                        isZh
                            ? '${diff.changedDevices.length} 台端口/风险变动'
                            : '${diff.changedDevices.length} changed',
                        AppColors.warnAmber,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openComparisonSheet(ScanComparisonResult diff) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceWarm,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final isZh = _settingsService.isChinese;
        final scorePrefix = diff.scoreDelta > 0 ? '+' : '';
        final scoreColor = diff.scoreDelta > 0
            ? AppColors.safeGreen
            : (diff.scoreDelta < 0 ? AppColors.dangerRed : AppColors.softBrown);

        return DraggableScrollableSheet(
          initialChildSize: 0.80,
          minChildSize: 0.50,
          maxChildSize: 0.94,
          expand: false,
          builder: (ctx, scrollController) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppColors.outlineWarm,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.compare_arrows_rounded,
                            color: AppColors.primaryWarm, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isZh ? '网络扫描变动对比' : 'Network Scan Comparison',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.deepMocha,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded,
                              color: AppColors.softBrown),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    // Before -> After Score & Device Count Summary Card
                    Card(
                      elevation: 0.6,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: AppColors.borderWarm),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _buildCompareColumn(
                                    label: isZh ? '较早扫描' : 'Earlier',
                                    ssid: diff.older.wifiSsid,
                                    time: _formatDateTime(
                                        diff.older.timestamp,
                                        compact: true),
                                    score: diff.older.score,
                                    devices: diff.older.totalDevices,
                                    isZh: isZh,
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 6),
                                  child: Icon(Icons.arrow_forward_rounded,
                                      color: AppColors.softBrown, size: 20),
                                ),
                                Expanded(
                                  child: _buildCompareColumn(
                                    label: isZh ? '较新扫描' : 'Later',
                                    ssid: diff.newer.wifiSsid,
                                    time: _formatDateTime(
                                        diff.newer.timestamp,
                                        compact: true),
                                    score: diff.newer.score,
                                    devices: diff.newer.totalDevices,
                                    isZh: isZh,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Divider(height: 1, color: AppColors.warmCream),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              children: [
                                _buildDeltaBadge(
                                  diff.scoreDelta == 0
                                      ? (isZh ? '评分持平' : 'Score unchanged')
                                      : (isZh
                                          ? '评分 $scorePrefix${diff.scoreDelta} 分'
                                          : 'Score $scorePrefix${diff.scoreDelta} pts'),
                                  scoreColor,
                                ),
                                _buildDeltaBadge(
                                  diff.riskyCountDelta == 0
                                      ? (isZh ? '风险设备数未变' : 'Risky count unchanged')
                                      : (isZh
                                          ? '风险设备 ${diff.riskyCountDelta > 0 ? "+" : ""}${diff.riskyCountDelta}'
                                          : 'Risky ${diff.riskyCountDelta > 0 ? "+" : ""}${diff.riskyCountDelta}'),
                                  diff.riskyCountDelta < 0
                                      ? AppColors.safeGreen
                                      : (diff.riskyCountDelta > 0
                                          ? AppColors.dangerRed
                                          : AppColors.softBrown),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (!diff.hasDeviceSnapshots)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borderWarm),
                        ),
                        child: Text(
                          isZh
                              ? '这两条旧记录仅保存了总体分数和设备数量；新完成的扫描会自动记录每台设备，届时可对比精确增减设备与端口变化。'
                              : 'These legacy records contain summary counts only. Newer scans store per-device snapshots for exact device and port diffs.',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.softBrown,
                              height: 1.4),
                        ),
                      )
                    else if (!diff.hasChanges)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.safeGreenBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF95D5B2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_outline_rounded,
                                color: AppColors.safeGreen),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                isZh
                                    ? '两次扫描之间网络完全一致：没有新增设备、离线设备或端口变化。'
                                    : 'No differences detected between these two scans — same devices, ports, and scores.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.safeGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      // 1. Joined / New Devices
                      if (diff.addedDevices.isNotEmpty) ...[
                        _buildDiffSectionHeader(
                          icon: Icons.add_circle_outline_rounded,
                          color: AppColors.dangerRed,
                          title: isZh
                              ? '新增连入设备 (${diff.addedDevices.length})'
                              : 'Joined / New Devices (${diff.addedDevices.length})',
                        ),
                        ...diff.addedDevices
                            .map((d) => _buildExpandableDeviceTile(d, isZh)),
                        const SizedBox(height: 10),
                      ],

                      // 2. Offline / Removed Devices
                      if (diff.removedDevices.isNotEmpty) ...[
                        _buildDiffSectionHeader(
                          icon: Icons.remove_circle_outline_rounded,
                          color: AppColors.softBrown,
                          title: isZh
                              ? '已离开 / 离线设备 (${diff.removedDevices.length})'
                              : 'Left / Offline Devices (${diff.removedDevices.length})',
                        ),
                        ...diff.removedDevices
                            .map((d) => _buildExpandableDeviceTile(d, isZh)),
                        const SizedBox(height: 10),
                      ],

                      // 3. Devices with Port, Security, Score, or MAC Changes
                      if (diff.changedDevices.isNotEmpty) ...[
                        _buildDiffSectionHeader(
                          icon: Icons.tune_rounded,
                          color: AppColors.warnAmber,
                          title: isZh
                              ? '端口与安全状态变动 (${diff.changedDevices.length})'
                              : 'Port & Security Changes (${diff.changedDevices.length})',
                        ),
                        ...diff.changedDevices
                            .map((c) => _buildDeviceChangeCard(c, isZh)),
                        const SizedBox(height: 10),
                      ],

                      // 4. Unchanged Devices Count
                      if (diff.unchangedCount > 0)
                        Center(
                          child: Text(
                            isZh
                                ? '另有 ${diff.unchangedCount} 台设备状态与端口完全未变'
                                : '${diff.unchangedCount} other device(s) unchanged',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.softBrown,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCompareColumn({
    required String label,
    required String ssid,
    required String time,
    required int score,
    required int devices,
    required bool isZh,
  }) {
    final accent = _scoreColor(score);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.warmCream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: AppColors.softBrown,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            ssid,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: AppColors.deepMocha,
            ),
          ),
          Text(
            time,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: AppColors.softBrown),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '$score',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
              Text(
                isZh ? '分 • $devices 台' : 'pts • $devices dev',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.deepMocha),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDiffSectionHeader({
    required IconData icon,
    required Color color,
    required String title,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceChangeCard(DeviceDiffChange change, bool isZh) {
    final scorePrefix = change.scoreDelta > 0 ? '+' : '';
    final scoreColor = change.scoreDelta > 0
        ? AppColors.safeGreen
        : (change.scoreDelta < 0 ? AppColors.dangerRed : AppColors.softBrown);

    return Card(
      elevation: 0.5,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderWarm),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(change.after.category.icon,
                    size: 18, color: AppColors.primaryWarm),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        change.after.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.deepMocha,
                        ),
                      ),
                      Text(
                        change.after.ip,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.softBrown),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 5,
              children: [
                if (change.scoreDelta != 0)
                  _buildDeltaBadge(
                    '${change.before.securityScore}→${change.after.securityScore} ($scorePrefix${change.scoreDelta})',
                    scoreColor,
                  ),
                if (change.addedPorts.isNotEmpty)
                  _buildDeltaBadge(
                    isZh
                        ? '新开放端口: ${change.addedPorts.join(", ")}'
                        : '+Ports: ${change.addedPorts.join(", ")}',
                    AppColors.dangerRed,
                  ),
                if (change.closedPorts.isNotEmpty)
                  _buildDeltaBadge(
                    isZh
                        ? '已关闭端口: ${change.closedPorts.join(", ")}'
                        : 'Closed: ${change.closedPorts.join(", ")}',
                    AppColors.safeGreen,
                  ),
                if (change.macChanged)
                  _buildDeltaBadge(
                    isZh ? 'MAC 地址变更' : 'MAC Changed',
                    AppColors.dangerRed,
                  ),
                for (final fixed in change.fixedVulns)
                  _buildDeltaBadge(
                    isZh ? '已修复: $fixed' : 'Fixed: $fixed',
                    AppColors.safeGreen,
                  ),
                for (final nv in change.newVulns)
                  _buildDeltaBadge(
                    isZh ? '新增风险: $nv' : 'New risk: $nv',
                    AppColors.dangerRed,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String label, {Color? color}) {
    final c = color ?? AppColors.deepMocha;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderWarm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: c),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: c,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeltaBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.11),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteSingle(AuditHistoryEntry entry, bool isZh) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          isZh ? '删除这条扫描记录？' : 'Delete this scan record?',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.deepMocha,
          ),
        ),
        content: Text(
          '${entry.wifiSsid} (${_formatDateTime(entry.timestamp)})',
          style: const TextStyle(fontSize: 13, color: AppColors.softBrown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isZh ? '取消' : 'Cancel',
                style: const TextStyle(color: AppColors.softBrown)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isZh ? '删除' : 'Delete',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      _historyService.deleteHistoryEntry(entry.id);
      setState(() => _selectedIds.remove(entry.id));
    }
  }

  Future<void> _confirmClearAll(bool isZh) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          isZh ? '清空所有扫描历史？' : 'Clear all scan history?',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.deepMocha,
          ),
        ),
        content: Text(
          isZh
              ? '这只会清除已保存的扫描记录，不会删除你标记的自家信任设备或备注名称。'
              : 'This clears saved scan snapshots only. Your trusted devices and custom labels stay intact.',
          style: const TextStyle(fontSize: 12.5, color: AppColors.softBrown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isZh ? '取消' : 'Cancel',
                style: const TextStyle(color: AppColors.softBrown)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isZh ? '全部清空' : 'Clear All',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      _historyService.clearHistory();
      setState(() {
        _selectedSsidFilter = null;
        _compareMode = false;
        _selectedIds.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isZh = _settingsService.isChinese;
    final allEntries = _allEntriesNewestFirst;
    final ssids = _uniqueSsids(allEntries);
    if (_selectedSsidFilter != null && !ssids.contains(_selectedSsidFilter)) {
      _selectedSsidFilter = null;
    }
    final entries = _filteredEntries(allEntries);
    final latestDiff = entries.length >= 2
        ? HistoryService.compareScans(entries[1], entries[0])
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isZh ? '扫描历史与网络对比' : 'Scan History & Compare',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (entries.length >= 2 || _compareMode)
            Center(
              child: Padding(
                padding: EdgeInsets.only(
                  right: (!widget.isDemoMode && allEntries.isNotEmpty) ? 2 : 10,
                ),
                child: TextButton.icon(
                  onPressed: _toggleCompareMode,
                  style: TextButton.styleFrom(
                    foregroundColor:
                        _compareMode ? Colors.white : AppColors.primaryWarm,
                    backgroundColor: _compareMode
                        ? AppColors.primaryWarm
                        : AppColors.warmCream,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(44, 34),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    _compareMode
                        ? Icons.close_rounded
                        : Icons.compare_arrows_rounded,
                    size: 16,
                  ),
                  label: Text(
                    _compareMode
                        ? (isZh ? '取消' : 'Done')
                        : (isZh ? '对比' : 'Compare'),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          if (!widget.isDemoMode && allEntries.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined,
                  color: AppColors.softBrown),
              tooltip: isZh ? '清空历史' : 'Clear History',
              onPressed: () => _confirmClearAll(isZh),
            ),
        ],
      ),
      body: allEntries.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: AppColors.warmCream,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.history_rounded,
                          size: 40, color: AppColors.primaryWarm),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isZh ? '还没有保存的成功扫描记录' : 'No Saved Scans Yet',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.deepMocha,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isZh
                          ? '每次成功完成家庭 Wi-Fi 扫描后，结果都会自动保存在这里；你可以随时点开查看设备明细，或选择任意两次记录对比网络变化。'
                          : 'Every completed Wi-Fi scan is automatically saved here. Tap any record for full device details, or compare two scans to spot network changes.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.softBrown,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                if (widget.isDemoMode)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.fairHoneyBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF6E0B5)),
                    ),
                    child: Text(
                      isZh
                          ? '演示模式：展示 2 次模拟家庭扫描记录，点击卡片查看详情或体验一键对比。'
                          : 'Demo preview: showing 2 sample scans. Tap any record for details or compare changes.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.deepMocha,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                // Compare Mode Selection Helper Bar
                if (_compareMode)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primaryWarm),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.touch_app_rounded,
                            size: 18, color: AppColors.primaryWarm),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isZh
                                ? '请点击任意 2 条记录进行对比（已选 ${_selectedIds.length}/2）'
                                : 'Tap any 2 scans to compare (${_selectedIds.length}/2 selected)',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.deepMocha,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Clean Latest-vs-Previous Summary Card
                if (!_compareMode && latestDiff != null) ...[
                  _buildInlineDiffCard(
                    diff: latestDiff,
                    isZh: isZh,
                    onOpenFullDiff: () => _openComparisonSheet(latestDiff),
                  ),
                  const SizedBox(height: 12),
                ],

                // Clean Wi-Fi Filter Chips (shown only when >1 network exists)
                if (ssids.length > 1) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              isZh ? '全部网络 (${allEntries.length})' : 'All (${allEntries.length})',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _selectedSsidFilter == null
                                    ? Colors.white
                                    : AppColors.deepMocha,
                              ),
                            ),
                            selected: _selectedSsidFilter == null,
                            selectedColor: AppColors.primaryWarm,
                            backgroundColor: AppColors.warmCream,
                            side: BorderSide.none,
                            onSelected: (_) =>
                                setState(() => _selectedSsidFilter = null),
                          ),
                        ),
                        ...ssids.map((ssid) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(
                                  ssid,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: _selectedSsidFilter == ssid
                                        ? Colors.white
                                        : AppColors.deepMocha,
                                  ),
                                ),
                                selected: _selectedSsidFilter == ssid,
                                selectedColor: AppColors.primaryWarm,
                                backgroundColor: AppColors.warmCream,
                                side: BorderSide.none,
                                onSelected: (_) =>
                                    setState(() => _selectedSsidFilter = ssid),
                              ),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Section Title
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          isZh
                              ? '全部成功扫描 (${entries.length})'
                              : 'Saved Scans (${entries.length})',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.deepMocha,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _compareMode
                              ? (isZh ? '选 2 条对比' : 'Pick 2')
                              : (isZh ? '点开看详情' : 'Tap details'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11.5, color: AppColors.softBrown),
                        ),
                      ),
                    ],
                  ),
                ),

                // Clean Scan List Cards
                ...List.generate(entries.length, (i) {
                  final entry = entries[i];
                  final prev = _previousEntryFor(entry, entries);
                  final scoreDelta =
                      prev != null ? entry.score - prev.score : null;
                  final accent = _scoreColor(entry.score);
                  final accentBg = _scoreBg(entry.score);
                  final selIndex = _selectedIds.indexOf(entry.id);
                  final isSelected = selIndex != -1;

                  return Card(
                    elevation: isSelected ? 1.2 : 0.5,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primaryWarm
                            : AppColors.borderWarm,
                        width: isSelected ? 1.6 : 1.0,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      onTap: () => _handleCardTap(entry, entries, allEntries),
                      leading: CircleAvatar(
                        radius: 21,
                        backgroundColor: accentBg,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${entry.score}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                      title: Text(
                        entry.wifiSsid,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.deepMocha,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              _formatDateTime(entry.timestamp, compact: true),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.deepMocha,
                              ),
                            ),
                            Text(
                              isZh
                                  ? '• ${entry.totalDevices} 台 • ${entry.riskyDevices > 0 ? "${entry.riskyDevices} 风险" : "安全"}'
                                  : '• ${entry.totalDevices} dev • ${entry.riskyDevices > 0 ? "${entry.riskyDevices} risky" : "clean"}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.softBrown,
                              ),
                            ),
                            if (scoreDelta != null && scoreDelta != 0)
                              _buildDeltaBadge(
                                '${scoreDelta > 0 ? "+" : ""}$scoreDelta',
                                scoreDelta > 0
                                    ? AppColors.safeGreen
                                    : AppColors.dangerRed,
                              ),
                          ],
                        ),
                      ),
                      trailing: _compareMode
                          ? CircleAvatar(
                              radius: 13,
                              backgroundColor: isSelected
                                  ? AppColors.primaryWarm
                                  : AppColors.warmCream,
                              child: Text(
                                isSelected ? (selIndex == 0 ? 'A' : 'B') : '',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.chevron_right_rounded,
                              color: AppColors.softBrown),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

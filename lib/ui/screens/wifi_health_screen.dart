import 'dart:io';
import 'package:flutter/material.dart';
import '../../services/app_settings_service.dart';
import '../../services/network_info_service.dart';
import '../../services/wifi_radio_service.dart';
import '../theme/app_theme.dart';

class WifiHealthScreen extends StatefulWidget {
  final NetworkContext? networkContext;
  final bool isDemoMode;
  final Future<void> Function()? onRequestLocationPermission;

  const WifiHealthScreen({
    super.key,
    required this.networkContext,
    this.isDemoMode = false,
    this.onRequestLocationPermission,
  });

  @override
  State<WifiHealthScreen> createState() => _WifiHealthScreenState();
}

class _WifiHealthScreenState extends State<WifiHealthScreen>
    with WidgetsBindingObserver {
  final AppSettingsService _settingsService = AppSettingsService();
  final NetworkInfoService _netInfoService = NetworkInfoService();
  NetworkContext? _currentContext;
  WifiRadioHealthReport? _report;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settingsService.addListener(_onSettingsChanged);
    _currentContext = widget.networkContext;
    if (widget.isDemoMode) {
      _report = WifiRadioService.demoReport();
      _loading = false;
    } else {
      _loadReport(fromInit: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settingsService.removeListener(_onSettingsChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !widget.isDemoMode && !_loading) {
      _loadReport(refreshContext: true);
    }
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadReport({
    bool refreshContext = false,
    bool fromInit = false,
  }) async {
    if (!fromInit && mounted) setState(() => _loading = true);
    try {
      if (widget.isDemoMode) {
        final demo = WifiRadioService.demoReport();
        if (mounted) {
          setState(() {
            _report = demo;
            _loading = false;
          });
        }
        return;
      }
      final ctx = refreshContext
          ? await _netInfoService.getCurrentNetworkContext()
          : (_currentContext ?? widget.networkContext);
      final report = await WifiRadioService.runLiveCheck(ctx);
      if (mounted) {
        setState(() {
          _currentContext = ctx;
          _report = report;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _report = WifiRadioService.analyze(
            context: widget.networkContext,
            nearbyAps: const [],
          );
          _loading = false;
        });
      }
    }
  }

  Future<void> _handlePermissionAndRefresh() async {
    if (widget.onRequestLocationPermission != null) {
      await widget.onRequestLocationPermission!();
    }
    if (mounted) {
      await _loadReport(refreshContext: true);
    }
  }

  Color _gradeColor(WifiEncryptionGrade grade) {
    switch (grade) {
      case WifiEncryptionGrade.strong:
        return AppColors.safeGreen;
      case WifiEncryptionGrade.good:
        return AppColors.goodSage;
      case WifiEncryptionGrade.weak:
        return AppColors.dangerRed;
      case WifiEncryptionGrade.unknown:
        return AppColors.fairHoney;
    }
  }

  Color _gradeBg(WifiEncryptionGrade grade) {
    switch (grade) {
      case WifiEncryptionGrade.strong:
        return AppColors.safeGreenBg;
      case WifiEncryptionGrade.good:
        return AppColors.goodSageBg;
      case WifiEncryptionGrade.weak:
        return AppColors.dangerRedBg;
      case WifiEncryptionGrade.unknown:
        return AppColors.fairHoneyBg;
    }
  }

  IconData _gradeIcon(WifiEncryptionGrade grade) {
    switch (grade) {
      case WifiEncryptionGrade.strong:
        return Icons.verified_user_rounded;
      case WifiEncryptionGrade.good:
        return Icons.lock_outline_rounded;
      case WifiEncryptionGrade.weak:
        return Icons.no_encryption_gmailerrorred_rounded;
      case WifiEncryptionGrade.unknown:
        return Icons.help_outline_rounded;
    }
  }

  String _signalLabel(int? rssi, bool isZh) {
    if (rssi == null) return isZh ? '未检测' : 'N/A';
    if (rssi >= -55) return isZh ? '信号极佳' : 'Excellent';
    if (rssi >= -67) return isZh ? '信号良好' : 'Good';
    if (rssi >= -77) return isZh ? '信号一般' : 'Fair';
    return isZh ? '信号较弱' : 'Weak';
  }

  Color _congestionColor(ChannelCongestionLevel level) {
    switch (level) {
      case ChannelCongestionLevel.clear:
        return AppColors.safeGreen;
      case ChannelCongestionLevel.moderate:
        return AppColors.fairHoney;
      case ChannelCongestionLevel.crowded:
        return AppColors.dangerRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isZh = _settingsService.isChinese;
    final report = _report;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isZh ? 'Wi-Fi 加密与信道体检' : 'Wi-Fi Encryption & Channels',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: isZh ? '重新检测' : 'Refresh',
            onPressed: _loading ? null : () => _loadReport(refreshContext: true),
          ),
        ],
      ),
      body: _loading || report == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: AppColors.primaryWarm),
                  const SizedBox(height: 12),
                  Text(
                    isZh
                        ? '正在分析无线加密协议与附近信道...'
                        : 'Analyzing Wi-Fi encryption & nearby channels...',
                    style: const TextStyle(
                      color: AppColors.softBrown,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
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
                          ? '演示数据：展示典型小区 2.4 GHz 信道 6 拥挤与 WPA2 加密体检效果'
                          : 'Demo preview: showing a crowded 2.4 GHz Channel 6 apartment scenario',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.deepMocha,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                // 1. Encryption Security Card
                _buildEncryptionCard(report, isZh),
                const SizedBox(height: 12),

                // 2. Live Radio Telemetry Card
                _buildRadioMetricsCard(report, isZh),
                const SizedBox(height: 12),

                // 3. RF Channel Congestion Chart Card
                _buildChannelCard(report, isZh),
                const SizedBox(height: 12),

                // 4. Nearby APs Snapshot
                if (report.nearbyAps.isNotEmpty)
                  _buildNearbyApsCard(report, isZh),
                const SizedBox(height: 20),
              ],
            ),
    );
  }

  Widget _buildEncryptionCard(WifiRadioHealthReport report, bool isZh) {
    final accent = _gradeColor(report.encryptionGrade);
    final bg = _gradeBg(report.encryptionGrade);

    return Card(
      elevation: 0.8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: accent.withOpacity(0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: bg,
                  child: Icon(_gradeIcon(report.encryptionGrade),
                      color: accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.ssid,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.softBrown,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        report.encryptionHeadline(isZh),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceWarm,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderWarm),
              ),
              child: Text(
                report.encryptionAdvice(isZh),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.deepMocha,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadioMetricsCard(WifiRadioHealthReport report, bool isZh) {
    final signalText = report.rssiDbm != null
        ? '${_signalLabel(report.rssiDbm, isZh)} (${report.rssiDbm} dBm)'
        : _signalLabel(null, isZh);

    return Card(
      elevation: 0.6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.borderWarm),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isZh ? '当前无线连接状态' : 'Current Wi-Fi Link Quality',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: AppColors.deepMocha,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    icon: Icons.wifi_tethering_rounded,
                    label: isZh ? '频段' : 'Band',
                    value: report.band ?? '-',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricTile(
                    icon: Icons.tune_rounded,
                    label: isZh ? '当前信道' : 'Channel',
                    value: report.currentChannel != null
                        ? 'Ch ${report.currentChannel}'
                        : '-',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    icon: Icons.signal_wifi_4_bar_rounded,
                    label: isZh ? '信号强度' : 'Signal',
                    value: signalText,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricTile(
                    icon: Icons.speed_rounded,
                    label: isZh ? '协商速率' : 'Link Speed',
                    value: report.linkSpeedMbps != null
                        ? '${report.linkSpeedMbps} Mbps'
                        : '-',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warmCream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.primaryWarm),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 10.5, color: AppColors.softBrown),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.deepMocha,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelCard(WifiRadioHealthReport report, bool isZh) {
    final congColor = report.hasSpectrumData
        ? _congestionColor(report.congestionLevel)
        : AppColors.softBrown;

    final maxScore = report.channelLoads.fold<int>(
      1,
      (m, e) => e.interferenceScore > m ? e.interferenceScore : m,
    );

    return Card(
      elevation: 0.6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.borderWarm),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bar_chart_rounded, color: congColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isZh
                        ? '${report.band ?? "2.4 GHz"} 周边信道拥挤分析'
                        : '${report.band ?? "2.4 GHz"} Channel Congestion',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepMocha,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              report.congestionHeadline(isZh),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: congColor,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            if (!report.hasSpectrumData)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Platform.isIOS
                          ? (isZh
                              ? 'Apple iOS 系统出于隐私政策，禁止第三方 App 扫描周边邻居 Wi-Fi 信道；局域网设备扫描、安全评分、AI 异常检测、历史对比与访客二维码均可在 iPhone 上正常使用。'
                              : 'Apple iOS restricts third-party apps from scanning nearby Wi-Fi channels. LAN device scanning, scoring, on-device AI, scan history & Guest QR all work normally on iPhone.')
                          : (_currentContext?.locationServiceEnabled == false
                              ? (isZh
                                  ? '检测到手机系统的「位置信息 / GPS」总开关已关闭。Android 要求开启系统定位开关 + 精确位置权限，才能读取周围 Wi-Fi 信道与名称（绝不上传定位）。'
                                  : 'Your phone\'s system Location toggle is currently OFF. Android requires system Location ON + Precise Location permission to scan nearby Wi-Fi channels (GPS is never uploaded).')
                              : (isZh
                                  ? 'Android 系统要求开启「精确位置」权限并打开系统定位开关后，才能读取周围邻居 Wi-Fi 的信道分布（绝不读取或上传 GPS 坐标）。'
                                  : 'Android requires "Precise Location" permission and system Location ON to read nearby Wi-Fi channel interference (GPS is never read or uploaded).')),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.deepMocha,
                        height: 1.4,
                      ),
                    ),
                    if (!widget.isDemoMode &&
                        !Platform.isIOS &&
                        widget.onRequestLocationPermission != null) ...[
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: _handlePermissionAndRefresh,
                        icon: const Icon(Icons.wifi_find_rounded, size: 17),
                        label: Text(
                          isZh ? '授权读取周边信道' : 'Allow Channel Scan',
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else ...[
              // Bar chart across channels
              SizedBox(
                height: 152,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: report.channelLoads.map((entry) {
                    final ratio = (entry.interferenceScore / maxScore)
                        .clamp(0.0, 1.0);
                    final barHeight = 8.0 + (ratio * 68.0);
                    final Color barColor;
                    if (entry.isCurrentChannel) {
                      barColor = report.congestionLevel ==
                              ChannelCongestionLevel.crowded
                          ? AppColors.dangerRed
                          : AppColors.primaryWarm;
                    } else if (entry.isRecommended) {
                      barColor = AppColors.safeGreen;
                    } else {
                      barColor = AppColors.outlineWarm;
                    }

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (entry.apCount > 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${entry.apCount}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 1.05,
                                    fontWeight: FontWeight.bold,
                                    color: barColor,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 2),
                            Container(
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: barColor,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${entry.channel}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  height: 1.05,
                                  fontWeight: (entry.isCurrentChannel ||
                                          entry.isRecommended)
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: entry.isCurrentChannel
                                      ? AppColors.deepMocha
                                      : (entry.isRecommended
                                          ? AppColors.safeGreen
                                          : AppColors.softBrown),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _buildLegendDot(
                    color: report.congestionLevel ==
                            ChannelCongestionLevel.crowded
                        ? AppColors.dangerRed
                        : AppColors.primaryWarm,
                    label: isZh
                        ? '当前信道 (${report.currentChannel ?? "-"})'
                        : 'Current (Ch ${report.currentChannel ?? "-"})',
                  ),
                  if (report.recommendedChannel != null)
                    _buildLegendDot(
                      color: AppColors.safeGreen,
                      label: isZh
                          ? '推荐最干净信道 (${report.recommendedChannel})'
                          : 'Cleanest (Ch ${report.recommendedChannel})',
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWarm,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderWarm),
                ),
                child: Text(
                  (report.recommendedChannel != null &&
                          report.recommendedChannel != report.currentChannel &&
                          report.congestionLevel !=
                              ChannelCongestionLevel.clear)
                      ? (isZh
                          ? '💡 提速建议：周围共检测到 ${report.nearbyAps.length} 个 Wi-Fi 信号。登录路由器后台将 ${report.band ?? ""} 无线信道手动改为「信道 ${report.recommendedChannel}」，可明显减少邻居干扰与看视频卡顿。'
                          : '💡 Speed Tip: ${report.nearbyAps.length} nearby Wi-Fi signals detected. Switching your router\'s ${report.band ?? ""} channel to Channel ${report.recommendedChannel} reduces neighbor interference.')
                      : (isZh
                          ? '✅ 当前信道表现良好（周边共检测到 ${report.nearbyAps.length} 个 Wi-Fi 信号），暂时无需手动修改路由器信道。'
                          : '✅ Your current channel looks clean (${report.nearbyAps.length} nearby APs detected) — no channel change needed right now.'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.deepMocha,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLegendDot({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.deepMocha,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyApsCard(WifiRadioHealthReport report, bool isZh) {
    final sorted = List<NearbyWifiAp>.from(report.nearbyAps)
      ..sort((a, b) => b.levelDbm.compareTo(a.levelDbm));
    final top = sorted.take(6).toList();

    return Card(
      elevation: 0.6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.borderWarm),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isZh
                  ? '附近最强 Wi-Fi 信号 (前 ${top.length} 个)'
                  : 'Strongest Nearby Networks (Top ${top.length})',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.deepMocha,
              ),
            ),
            const SizedBox(height: 8),
            ...top.map((ap) {
              final sec =
                  NearbyWifiAp.parseSecurityFromCapabilities(ap.capabilities);
              final apName = ap.ssid.trim().isEmpty
                  ? (isZh ? '<隐藏网络>' : '<Hidden Wi-Fi>')
                  : ap.ssid;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_rounded,
                        size: 16, color: AppColors.softBrown),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            apName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.deepMocha,
                            ),
                          ),
                          Text(
                            '${ap.band ?? ""} • Ch ${ap.channel ?? "-"}${sec.isNotEmpty ? " • $sec" : ""}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.softBrown),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${ap.levelDbm} dBm',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryWarm,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

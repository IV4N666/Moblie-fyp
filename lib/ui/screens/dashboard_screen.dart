import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../models/device_model.dart';
import '../../models/security_model.dart';
import '../../services/android_lan_bridge.dart';
import '../../services/gateway_security_service.dart';
import '../../services/network_info_service.dart';
import '../../services/scanner_service.dart';
import '../../services/security_scoring_service.dart';
import '../../services/history_service.dart';
import '../../services/app_settings_service.dart';
import '../widgets/score_gauge.dart';
import '../widgets/report_modal.dart';
import 'device_detail_screen.dart';
import 'security_tips_screen.dart';
import 'anomaly_detection_screen.dart';
import 'expert_dashboard_view.dart';
import 'hidden_camera_screen.dart';
import 'scan_summary_screen.dart';

enum DeviceFilter {
  all,
  highRisk,
  risky,
  clean,
  newStrangers,
  trusted,
  openPorts,
  gateway,
  cameras,
  iot,
  phones,
  computers,
  printers,
  entertainment,
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final NetworkInfoService _netInfoService = NetworkInfoService();
  final ScannerService _scannerService = ScannerService();
  final HistoryService _historyService = HistoryService();
  final AppSettingsService _settingsService = AppSettingsService();

  NetworkContext? _networkContext;
  bool _isScanning = false;
  bool _isStartingScan = false;
  double _scanProgress = 0.0;
  int? _scanEtaSec;
  int _scanElapsedSec = 0;
  int _scanStageIndex = 1;
  int _scanTotalStages = 5;
  String _scanStageLabel = '';
  int _scanFoundCount = 0;
  Timer? _scanTicker;
  String _scanStatusText = 'Ready to scan your home network';
  int _score = 100;
  List<DiscoveredDevice> _devices = [];
  bool _hasCompletedScan = false;
  bool _isDemoMode = false;
  NetworkAuditResult? _lastAuditResult;
  ScanDiffResult? _lastDiff;

  // Search & Filter
  String _searchQuery = '';
  DeviceFilter _currentFilter = DeviceFilter.all;
  final TextEditingController _searchController = TextEditingController();

  // Warm theme constants
  static const primaryWarm = Color(0xFF6D4C41); // Warm Mocha
  static const deepMocha = Color(0xFF4E342E);   // Deep Espresso
  static const softBrown = Color(0xFF8D6E63);   // Soft Caramel Brown
  static const warmCream = Color(0xFFF5EFEB);   // Soft Warm Cream

  @override
  void initState() {
    super.initState();
    _settingsService.addListener(_onSettingsChanged);
    _loadNetworkContext();
  }

  @override
  void dispose() {
    _stopScanTicker();
    _settingsService.removeListener(_onSettingsChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _startScanTicker() {
    _stopScanTicker();
    _scanTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isScanning) {
        _stopScanTicker();
        return;
      }
      setState(() {
        _scanElapsedSec++;
        if (_scanEtaSec != null && _scanEtaSec! > 1) {
          _scanEtaSec = _scanEtaSec! - 1;
        }
      });
    });
  }

  void _stopScanTicker() {
    _scanTicker?.cancel();
    _scanTicker = null;
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadNetworkContext() async {
    final ctx = await _netInfoService.getCurrentNetworkContext();
    if (ctx.isConnectedToWifi) {
      _historyService.setActiveNetworkKey(ctx.networkKey);
    }
    if (mounted) {
      setState(() {
        _networkContext = ctx;
      });
    }
  }

  Future<bool> _showAuthorizedNetworkConsentDialog(bool isZh) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.verified_user_outlined, color: primaryWarm),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isZh ? '家庭网络安全自检声明' : 'Authorized Home Network Notice',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: deepMocha),
              ),
            ),
          ],
        ),
        content: Text(
          isZh
              ? '本应用仅用于检查您本人拥有或获得授权的私有家庭 Wi-Fi 安全隐患。\n\n• 100% 本地离线运行，绝不上传您的 Wi-Fi、IP 或设备信息；\n• 仅做无害防御自检，绝不执行密码破解或攻击行为。'
              : 'Wi-Fi Security Guardian is a defensive self-check tool intended only for private home Wi-Fi networks you own or have permission to inspect.\n\n• 100% local on-device analysis — zero cloud upload;\n• Safe read-only checks — never performs brute-forcing or exploitation.',
          style: TextStyle(
              fontSize: 12.5, color: Colors.grey.shade800, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isZh ? '取消' : 'Cancel',
                style: const TextStyle(color: softBrown)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryWarm,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isZh ? '我确认并开始体检' : 'I Agree & Scan',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    return res == true;
  }

  Future<void> _requestLocationPermission() async {
    final isZh = _settingsService.isChinese;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.wifi_lock_rounded, color: primaryWarm),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isZh ? '为什么需要位置权限？' : 'Why Does Android Ask for Location?',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: deepMocha),
              ),
            ),
          ],
        ),
        content: Text(
          isZh
              ? 'Android 系统规定，App 必须获得“位置权限”才能读取当前连接的 Wi-Fi 名称（SSID），以便帮你区分家里和酒店网络。\n\n• 我们绝不读取、存储或上传您的 GPS 定位；\n• 此权限完全可选：即使拒绝，扫描家里所有设备与安全检测仍可正常使用。'
              : 'Android requires Location permission solely to display your connected Wi-Fi name (SSID) so your home whitelist stays separate from hotel/public Wi-Fi.\n\n• We NEVER read, store, or upload your GPS location;\n• 100% optional: device scanning and security checks still work if you skip.',
          style: TextStyle(
              fontSize: 12.5, color: Colors.grey.shade800, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isZh ? '暂不开启' : 'Skip',
                style: const TextStyle(color: softBrown)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryWarm,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isZh ? '允许读取 Wi-Fi 名称' : 'Allow Wi-Fi Name',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    final status = await Permission.locationWhenInUse.request();
    if (status.isGranted) {
      await _loadNetworkContext();
    }
  }

  void _handleDeviceUpdated(DiscoveredDevice updated) {
    final idx = _devices.indexWhere((d) => d.ip == updated.ip);
    if (idx == -1) return;

    final nextDevices = List<DiscoveredDevice>.from(_devices);
    nextDevices[idx] = updated;

    final ctx = _networkContext;
    final audit = SecurityScoringService.evaluateNetworkHealth(
      subnet: ctx?.subnetPrefix ?? '192.168.1',
      localIp: ctx?.localIp ?? '192.168.1.105',
      gatewayIp: ctx?.gatewayIp ?? '192.168.1.1',
      wifiSsid: _isDemoMode
          ? 'Demo-SmartHome-WiFi'
          : (ctx?.wifiSsid ?? 'Home Wi-Fi'),
      devices: nextDevices,
    );

    ScanDiffResult? nextDiff = _lastDiff;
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
        _score = audit.overallScore;
        _lastAuditResult = audit;
        _lastDiff = nextDiff;
        if (_currentFilter != DeviceFilter.all &&
            _searchQuery.isEmpty &&
            _filteredDevices.isEmpty) {
          _currentFilter = DeviceFilter.all;
        }
      });
    }
  }

  Future<void> _startNetworkScan() async {
    if (_isScanning || _isStartingScan) return;
    _isStartingScan = true;
    final isZh = _settingsService.isChinese;

    if (_isDemoMode) {
      setState(() {
        _isScanning = true;
        _scanProgress = 0.25;
        _scanEtaSec = 1;
        _scanElapsedSec = 0;
        _scanStageIndex = 2;
        _scanTotalStages = 5;
        _scanStageLabel = isZh ? '模拟扫描家庭智能网络' : 'Simulating Home Wi-Fi Sweep';
        _scanFoundCount = 3;
        _scanStatusText = isZh
            ? '演示模式：正在扫描 192.168.1.1 – 192.168.1.120...'
            : 'Presentation Mode: Sweeping 192.168.1.1 – 192.168.1.120...';
        _devices = [];
        _currentFilter = DeviceFilter.all;
      });

      await Future.delayed(const Duration(milliseconds: 550));
      if (!mounted) {
        _isStartingScan = false;
        return;
      }

      setState(() {
        _scanProgress = 0.78;
        _scanEtaSec = 1;
        _scanElapsedSec = 1;
        _scanStageIndex = 5;
        _scanStageLabel = isZh ? '端口安全体检与本地 AI 分析' : 'Security Audit & Local AI Check';
        _scanFoundCount = 8;
        _scanStatusText = isZh
            ? '正在检测路由器、智能摄像头与家庭设备安全隐患...'
            : 'Auditing smart camera, gateway router, and home appliances...';
      });

      await Future.delayed(const Duration(milliseconds: 550));
      _isStartingScan = false;
      if (!mounted) return;

      final demoDevices = ScannerService.getDemoDevices(
          _networkContext?.subnetPrefix ?? '192.168.1');

      final audit = SecurityScoringService.evaluateNetworkHealth(
        subnet: _networkContext?.subnetPrefix ?? '192.168.1',
        localIp: _networkContext?.localIp ?? '192.168.1.105',
        gatewayIp: _networkContext?.gatewayIp ?? '192.168.1.1',
        wifiSsid: 'Demo-SmartHome-WiFi',
        devices: demoDevices,
      );

      // Keep Demo Mode strictly isolated from real HistoryService / home whitelist
      setState(() {
        _devices = demoDevices;
        _score = audit.overallScore;
        _lastAuditResult = audit;
        _lastDiff = const ScanDiffResult(
          isFirstBaseline: true,
          newUntrustedIps: {},
          offlineDeviceNames: [],
          newlyExposedPortAlerts: [],
        );
        _isScanning = false;
        _scanProgress = 1.0;
        _scanEtaSec = 0;
        _hasCompletedScan = true;
        _scanStatusText = isZh
            ? '体检完成：共发现 ${demoDevices.length} 台联网设备。'
            : 'Audit complete. Found ${demoDevices.length} connected devices.';
      });
      return;
    }

    try {
      if (!_settingsService.hasAcceptedTerms) {
        final agreed = await _showAuthorizedNetworkConsentDialog(isZh);
        if (!agreed || !mounted) return;
        _settingsService.acceptTerms();
      }

      final ctx = await _netInfoService.getCurrentNetworkContext();
      if (!mounted) return;
      if (!ctx.isConnectedToWifi) {
        setState(() => _networkContext = ctx);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isZh
                ? '未检测到活跃的 Wi-Fi 连接，请先连上家庭 Wi-Fi 后再开始扫描。'
                : 'No active Wi-Fi connection detected. Please connect to your home Wi-Fi first.'),
            backgroundColor: const Color(0xFFD97706),
          ),
        );
        return;
      }
      _historyService.setActiveNetworkKey(ctx.networkKey);
      final estInit = ((ctx.hostIpsToScan().length / 254.0).clamp(0.25, 4.0) *
              (Platform.isAndroid ? 26.0 : 18.0))
          .round();
      setState(() {
        _networkContext = ctx;
        _isScanning = true;
        _scanProgress = 0.02;
        _scanEtaSec = estInit;
        _scanElapsedSec = 0;
        _scanStageIndex = 1;
        _scanTotalStages = 5;
        _scanStageLabel = isZh ? '广播发现智能家居与手机' : 'Listening to Wi-Fi Broadcasts';
        _scanFoundCount = 0;
        _scanStatusText = isZh
            ? '正在扫描 ${ctx.wifiSsid} 上的家庭设备...'
            : 'Scanning devices on ${ctx.wifiSsid}...';
        _devices = [];
        _currentFilter = DeviceFilter.all;
        _score = 100;
      });
      _startScanTicker();

      final results = await _scannerService.scanSubnet(
        subnetPrefix: ctx.subnetPrefix,
        localIp: ctx.localIp,
        gatewayIp: ctx.gatewayIp,
        networkContext: ctx,
        onProgress: (progress) {
          if (mounted) {
            final curZh = _settingsService.isChinese;
            setState(() {
              _scanProgress = progress.ratio;
              _scanEtaSec = progress.estimatedRemainingSec ?? _scanEtaSec;
              _scanStageIndex = progress.stageIndex;
              _scanTotalStages = progress.totalStages;
              _scanFoundCount = progress.devicesFound;
              _scanStageLabel = curZh
                  ? (progress.stageLabelZh ?? '正在扫描家庭网络')
                  : (progress.stageLabelEn ?? 'Scanning Home Wi-Fi');
              _scanStatusText = progress.isCancelled
                  ? (curZh
                      ? '已暂停扫描，正在显示已发现的设备...'
                      : 'Scan paused. Displaying discovered devices...')
                  : (curZh
                      ? '正在检查 ${progress.currentScanningIp}'
                      : 'Inspecting ${progress.currentScanningIp}');
            });
          }
        },
      );

      final audit = SecurityScoringService.evaluateNetworkHealth(
        subnet: ctx.subnetPrefix,
        localIp: ctx.localIp,
        gatewayIp: ctx.gatewayIp,
        wifiSsid: ctx.wifiSsid,
        devices: results,
      );

      ScanDiffResult? diff;
      if (results.isNotEmpty) {
        _historyService.recordAudit(
          score: audit.overallScore,
          totalDevices: results.length,
          riskyDevices: results.where((d) => d.hasIssues).length,
          wifiSsid: ctx.wifiSsid,
        );
        diff = _historyService.evaluateAndUpdateBaseline(
          results,
          persistUpdate: true,
        );
        if (_settingsService.watchdogEnabled) {
          AndroidLanBridge.syncWatchdogBaseline(
            _historyService.knownSafeIps.toList(),
            homeSubnet: ctx.cidrSubnetKey,
            isZh: isZh,
          );
        }
      }

      if (mounted) {
        setState(() {
          _devices = results;
          _score = audit.overallScore;
          _lastAuditResult = audit;
          _lastDiff = diff;
          _isScanning = false;
          _hasCompletedScan = true;
          _scanStatusText = isZh
              ? '扫描完成：共发现 ${results.length} 台在线设备。'
              : 'Scan completed. Found ${results.length} active devices.';
        });
        if (!_isDemoMode && results.isNotEmpty) {
          _openScanSummary();
        }
      }
    } finally {
      _stopScanTicker();
      _isStartingScan = false;
      if (mounted && _isScanning) {
        setState(() => _isScanning = false);
      }
    }
  }

  void _trustAllCurrentDevices() {
    if (!_isDemoMode) {
      _historyService.trustAllDevices(_devices);
      if (_settingsService.watchdogEnabled) {
        AndroidLanBridge.syncWatchdogBaseline(
          _historyService.knownSafeIps.toList(),
          homeSubnet: _networkContext?.cidrSubnetKey ?? '',
          isZh: _settingsService.isChinese,
        );
      }
    }
    final updatedList = _devices.map((d) => d.copyWith(isTrusted: true)).toList();
    final ctx = _networkContext;
    final audit = SecurityScoringService.evaluateNetworkHealth(
      subnet: ctx?.subnetPrefix ?? '192.168.1',
      localIp: ctx?.localIp ?? '192.168.1.105',
      gatewayIp: ctx?.gatewayIp ?? '192.168.1.1',
      wifiSsid: _isDemoMode
          ? 'Demo-SmartHome-WiFi'
          : (ctx?.wifiSsid ?? 'Home Wi-Fi'),
      devices: updatedList,
    );
    setState(() {
      _devices = updatedList;
      _score = audit.overallScore;
      _lastAuditResult = audit;
      _lastDiff = const ScanDiffResult(
        isFirstBaseline: false,
        newUntrustedIps: {},
        offlineDeviceNames: [],
        newlyExposedPortAlerts: [],
      );
      if (_currentFilter == DeviceFilter.newStrangers) {
        _currentFilter = DeviceFilter.all;
      }
    });
  }

  void _openScanSummary() {
    final audit = _lastAuditResult;
    if (audit == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScanSummaryScreen(
          auditResult: audit,
          devices: _devices,
          networkContext: _networkContext,
          diffResult: _lastDiff,
          previousScore: _isDemoMode ? null : _historyService.previousAudit?.score,
          isDemoMode: _isDemoMode,
          onDeviceUpdated: _handleDeviceUpdated,
          onTrustAll: _trustAllCurrentDevices,
        ),
      ),
    );
  }

  Future<void> _toggleBackgroundWatchdog() async {
    final isZh = _settingsService.isChinese;
    final next = !_settingsService.watchdogEnabled;

    if (!_isDemoMode && !Platform.isAndroid) {
      if (!next) {
        _settingsService.setWatchdogEnabled(false);
        return;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isZh
              ? '后台定时防蹭网守护仅支持 Android 手机（依赖系统 JobScheduler）。'
              : 'Background Watchdog is only supported on Android devices.'),
          backgroundColor: const Color(0xFFD97706),
        ),
      );
      return;
    }

    if (next && Platform.isAndroid && !_isDemoMode) {
      try {
        await Permission.notification.request();
      } catch (_) {}
    }

    // Never leak simulated Demo Mode IPs or untrusted NEW strangers into Watchdog baseline
    if (!_isDemoMode && Platform.isAndroid) {
      final ok = await AndroidLanBridge.setWatchdogEnabled(
        next,
        intervalHours: 6,
        knownIps: _historyService.knownSafeIps.toList(),
        homeSubnet: _networkContext?.cidrSubnetKey ?? '',
        isZh: isZh,
      );
      if (!ok) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isZh
                ? '系统未能调度后台定时巡检，请检查省电策略或重试。'
                : 'Could not schedule Android Background Watchdog. Check battery restrictions and retry.'),
            backgroundColor: const Color(0xFFC53030),
          ),
        );
        return;
      }
    }

    _settingsService.setWatchdogEnabled(next);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          next
              ? (isZh
                  ? '已开启后台定时防蹭网守护（每 6 小时静默巡检，发现新陌生设备立即通知）'
                  : 'Background Watchdog enabled (quiet Wi-Fi check every 6h with new-device alerts).')
              : (isZh
                  ? '已关闭后台定时防蹭网巡检'
                  : 'Background Watchdog disabled.'),
        ),
        backgroundColor: next ? const Color(0xFF2D6A4F) : primaryWarm,
      ),
    );
  }

  Future<void> _openGatewaySecuritySheet() async {
    final isZh = _settingsService.isChinese;
    final gw = _networkContext?.gatewayIp ?? '192.168.1.1';
    final dns = _networkContext?.dnsServers ?? const <String>[];
    final future = _isDemoMode
        ? Future.value(GatewaySecurityService.demoReport(gw))
        : GatewaySecurityService.runCheck(gatewayIp: gw, dnsServers: dns);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: SingleChildScrollView(
          child: FutureBuilder<GatewaySecurityReport>(
            future: future,
            builder: (context, snap) {
              if (snap.hasError) {
                return SizedBox(
                  height: 140,
                  child: Center(
                    child: Text(
                      isZh
                          ? '无法完成网关自检，请确认手机已连接家庭 Wi-Fi。'
                          : 'Could not complete gateway check. Please verify Wi-Fi connection.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: deepMocha, fontSize: 13),
                    ),
                  ),
                );
              }
              if (!snap.hasData) {
                return SizedBox(
                  height: 150,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(color: primaryWarm),
                      const SizedBox(height: 12),
                      Text(
                        isZh
                            ? '正在检测路由器 HTTPS 加密与 DNS 防劫持...'
                            : 'Checking router HTTPS encryption & DNS hijack...',
                        style: const TextStyle(color: deepMocha, fontSize: 13),
                      ),
                    ],
                  ),
                );
              }
              final r = snap.data!;
              final adminBad =
                  r.adminStatus == GatewayAdminStatus.httpCleartextOnly;
              final dnsBad = r.dnsStatus == DnsSecurityStatus.hijackDetected ||
                  r.dnsStatus == DnsSecurityStatus.unknownExternal;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        r.hasRisk
                            ? Icons.gpp_maybe_outlined
                            : Icons.verified_user_outlined,
                        color: r.hasRisk
                            ? const Color(0xFFD97706)
                            : const Color(0xFF2D6A4F),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isZh
                              ? '网关 HTTPS 与 DNS 防劫持自检'
                              : 'Gateway HTTPS & DNS Self-Check',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: deepMocha,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: softBrown),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      adminBad ? Icons.lock_open_rounded : Icons.lock_outline,
                      color: adminBad
                          ? const Color(0xFFC53030)
                          : const Color(0xFF2D6A4F),
                    ),
                    title: Text(
                      isZh
                          ? '路由器管理后台 (${r.gatewayIp})'
                          : 'Router Admin Portal (${r.gatewayIp})',
                      style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: deepMocha),
                    ),
                    subtitle: Text(
                      r.adminSummary(isZh),
                      style: const TextStyle(fontSize: 12, height: 1.35),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      dnsBad ? Icons.warning_amber_rounded : Icons.dns_outlined,
                      color: dnsBad
                          ? const Color(0xFFC53030)
                          : const Color(0xFF2D6A4F),
                    ),
                    title: Text(
                      isZh ? 'DNS 劫持与解析器自检' : 'DNS Hijack & Resolver Check',
                      style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: deepMocha),
                    ),
                    subtitle: Text(
                      '${r.dnsSummary(isZh)}${r.dnsServers.isNotEmpty ? "\nDNS: ${r.dnsServers.join(', ')}" : ""}',
                      style: const TextStyle(fontSize: 12, height: 1.35),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _cancelCurrentScan() {
    _scannerService.cancelScan();
  }

  void _exportAuditReport() {
    if (_lastAuditResult == null) {
      final ctx = _networkContext;
      _lastAuditResult = SecurityScoringService.evaluateNetworkHealth(
        subnet: ctx?.subnetPrefix ?? '192.168.1',
        localIp: ctx?.localIp ?? '192.168.1.105',
        gatewayIp: ctx?.gatewayIp ?? '192.168.1.1',
        wifiSsid: _isDemoMode
            ? 'Demo-SmartHome-WiFi'
            : (ctx?.wifiSsid ?? 'Home Wi-Fi'),
        devices: _devices,
      );
    }
    ReportModal.show(context, _lastAuditResult!);
  }

  /// Finds the single highest-priority device for non-technical family users to fix first
  DiscoveredDevice? get _topPriorityRiskyDevice {
    final risky = _devices.where((d) => d.hasIssues).toList();
    if (risky.isEmpty) return null;
    risky.sort((a, b) {
      final aMax = a.vulnerabilities
          .map((v) => v.riskLevel.priority)
          .fold<int>(0, (m, v) => v > m ? v : m);
      final bMax = b.vulnerabilities
          .map((v) => v.riskLevel.priority)
          .fold<int>(0, (m, v) => v > m ? v : m);
      if (bMax != aMax) return bMax.compareTo(aMax);
      return b.riskScoreDeduction.compareTo(a.riskScoreDeduction);
    });
    return risky.first;
  }

  List<DiscoveredDevice> get _filteredDevices {
    final newStrangerIps = _lastDiff?.newUntrustedIps ?? const <String>{};
    return _devices.where((device) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesName = device.displayName.toLowerCase().contains(q);
        final matchesIp = device.ip.contains(q);
        final matchesVendor = device.vendor.toLowerCase().contains(q);
        final matchesMac =
            (device.macAddress ?? '').toLowerCase().contains(q);
        final matchesPort = device.openPorts.any(
          (p) =>
              p.port.toString() == q ||
              p.serviceName.toLowerCase().contains(q),
        );
        if (!matchesName &&
            !matchesIp &&
            !matchesVendor &&
            !matchesMac &&
            !matchesPort) {
          return false;
        }
      }

      switch (_currentFilter) {
        case DeviceFilter.all:
          return true;
        case DeviceFilter.highRisk:
          return device.vulnerabilities.any(
            (v) =>
                v.riskLevel == RiskLevel.critical ||
                v.riskLevel == RiskLevel.high,
          );
        case DeviceFilter.risky:
          return device.hasIssues;
        case DeviceFilter.clean:
          return !device.hasIssues;
        case DeviceFilter.newStrangers:
          return newStrangerIps.contains(device.ip);
        case DeviceFilter.trusted:
          return device.isTrusted;
        case DeviceFilter.openPorts:
          return device.openPorts.isNotEmpty;
        case DeviceFilter.gateway:
          return device.category == DeviceCategory.gateway;
        case DeviceFilter.cameras:
          return device.category == DeviceCategory.smartCamera;
        case DeviceFilter.iot:
          return device.category == DeviceCategory.iotDevice;
        case DeviceFilter.phones:
          return device.category == DeviceCategory.phoneOrTablet;
        case DeviceFilter.computers:
          return device.category == DeviceCategory.computer;
        case DeviceFilter.printers:
          return device.category == DeviceCategory.printer;
        case DeviceFilter.entertainment:
          return device.category == DeviceCategory.entertainment;
      }
    }).toList();
  }

  void _openDeviceDetail(DiscoveredDevice device) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DeviceDetailScreen(
          device: device,
          gatewayIp: _networkContext?.gatewayIp,
          localIp: _networkContext?.localIp,
          isDemoMode: _isDemoMode,
          onDeviceUpdated: _handleDeviceUpdated,
        ),
      ),
    );
  }

  Future<void> _quickRenameDevice(DiscoveredDevice device, bool isZh) async {
    final controller = TextEditingController(
      text: device.customAlias ??
          (device.hostname.contains('(.') ? '' : device.displayName),
    );
    final suggestions = isZh
        ? const ['我的手机', '家人的手机', '书房电脑', '客厅电视', '智能插座']
        : const ["My Phone", "Family Phone", "Work Laptop", "Living Room TV", "Smart Plug"];

    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isZh ? '给设备起个好记的名字' : 'Label This Home Device',
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: deepMocha),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isZh
                  ? '苹果/安卓新系统默认开启“Wi-Fi 隐私保护”隐藏真名（${device.ip}），给它加个备注后每次扫描都会自动记住：'
                  : 'Modern phones & PCs hide their hostname on Wi-Fi for privacy (${device.ip}). Add a label once and Wi-Fi Guardian will remember it:',
              style: TextStyle(
                  fontSize: 12, color: Colors.grey.shade700, height: 1.35),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: isZh ? '例如：妈妈的手机 / 书房电脑' : "e.g. Mom's iPhone / Study PC",
                hintStyle:
                    const TextStyle(fontSize: 13, color: Color(0xFFA1887F)),
                filled: true,
                fillColor: warmCream,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: suggestions
                  .map(
                    (label) => ActionChip(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: warmCream,
                      side: BorderSide.none,
                      label: Text(label,
                          style: const TextStyle(
                              fontSize: 11, color: primaryWarm)),
                      onPressed: () => controller.text = label,
                    ),
                  )
                  .toList(),
            ),
          ],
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
            child: Text(isZh ? '保存备注' : 'Save Label',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (!mounted) return;
    if (newName != null) {
      if (!_isDemoMode) {
        _historyService.setCustomAlias(device.ip, newName);
      }
      _handleDeviceUpdated(
        newName.isEmpty
            ? device.copyWith(clearCustomAlias: true)
            : device.copyWith(customAlias: newName),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isZh = _settingsService.isChinese;
    final isExpert = _settingsService.isExpertMode;
    final riskyDevicesCount = _devices.where((d) => d.hasIssues).length;
    final displayDevices = _filteredDevices;
    final previousScore =
        _isDemoMode ? null : _historyService.previousAudit?.score;
    final topPriority = _topPriorityRiskyDevice;
    final tier = SecurityTierExtension.fromScore(_score);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 2,
        title: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: const Color(0xFFD7CCC8), width: 0.8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6.2),
                child: Image.asset(
                  'assets/icons/app_icon.png',
                  width: 22,
                  height: 22,
                  cacheWidth: 66,
                  cacheHeight: 66,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.shield_rounded,
                    size: 18,
                    color: primaryWarm,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  isZh ? '家庭 Wi-Fi 安全卫士' : 'Wi-Fi Guardian',
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        centerTitle: false,
        leadingWidth: 78,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: Center(
            child: InkWell(
              onTap: () {
                _settingsService.toggleMode();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(_settingsService.isExpertMode
                        ? (isZh
                            ? '💻 已切换至专业技术诊断模式 (Expert)'
                            : '💻 Switched to Expert Technical Mode')
                        : (isZh
                            ? '🏡 已切换至家庭简易守护模式 (Family)'
                            : '🏡 Switched to Family Simple Mode')),
                    duration: const Duration(seconds: 1),
                    backgroundColor: primaryWarm,
                  ),
                );
              },
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isExpert ? deepMocha : const Color(0xFFEFEBE9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isExpert ? deepMocha : const Color(0xFFD7CCC8),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isExpert
                            ? Icons.terminal_rounded
                            : Icons.home_rounded,
                        size: 13,
                        color: isExpert ? Colors.white : primaryWarm,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        isExpert
                            ? (isZh ? '专业' : 'Expert')
                            : (isZh ? '家庭' : 'Family'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isExpert ? Colors.white : primaryWarm,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        actions: [
          // EN / 中文 Quick Toggle for Families
          Center(
            child: InkWell(
              onTap: _settingsService.toggleLanguage,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFEBE9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD7CCC8)),
                ),
                child: Text(
                  isZh ? 'EN' : '中文',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: primaryWarm,
                  ),
                ),
              ),
            ),
          ),
          // Presentation Demo Mode toggle
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: Icon(
              _isDemoMode ? Icons.school : Icons.school_outlined,
              color: _isDemoMode ? const Color(0xFFC88A2E) : softBrown,
              size: 20,
            ),
            tooltip: _isDemoMode
                ? (isZh ? '演示模式已开启' : 'Presentation Mode Active')
                : (isZh ? '开启演示测试网络' : 'Presentation Demo Mode'),
            onPressed: () {
              _historyService.clearDemoState();
              setState(() {
                _isDemoMode = !_isDemoMode;
                _devices = [];
                _score = 100;
                _hasCompletedScan = false;
                _lastAuditResult = null;
                _lastDiff = null;
                _currentFilter = DeviceFilter.all;
                _searchQuery = '';
                _searchController.clear();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(_isDemoMode
                      ? (isZh
                          ? '已开启演示网络模式（模拟 8 台典型家庭设备）'
                          : 'Presentation Demo Mode active (8 testbed devices).')
                      : (isZh
                          ? '已恢复真实 Wi-Fi 局域网扫描模式'
                          : 'Live Wi-Fi scanning mode restored.')),
                  duration: const Duration(seconds: 2),
                  backgroundColor: primaryWarm,
                ),
              );
            },
          ),
          if (_hasCompletedScan)
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: const Icon(Icons.description_outlined, size: 20),
              tooltip: isZh ? '导出体检报告' : 'Export Audit Report',
              color: softBrown,
              onPressed: _exportAuditReport,
            ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.only(left: 4, right: 8),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(Icons.lightbulb_outline, size: 20),
            tooltip: isZh ? '家庭防黑小贴士' : 'Home Security Tips',
            color: softBrown,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const SecurityTipsScreen()),
              );
            },
          ),
        ],
      ),
      body: isExpert
          ? ExpertDashboardView(
              networkContext: _networkContext,
              devices: _devices,
              overallScore: _score,
              tier: tier,
              isScanning: _isScanning,
              scanProgress: _scanProgress,
              scanStatusText: _scanStatusText,
              scanEtaSec: _scanEtaSec,
              scanElapsedSec: _scanElapsedSec,
              scanStageLabel: _scanStageLabel.isNotEmpty
                  ? '[$_scanStageIndex/$_scanTotalStages] $_scanStageLabel'
                  : '',
              scanFoundCount: _scanFoundCount,
              isDemoMode: _isDemoMode,
              onReScan: _startNetworkScan,
              onStopScan: _cancelCurrentScan,
              onDeviceUpdated: _handleDeviceUpdated,
            )
          : RefreshIndicator(
              color: primaryWarm,
              onRefresh: _startNetworkScan,
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                children: [
                  // Presentation Banner
                  if (_isDemoMode)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF8EC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF6E0B5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.stars_rounded,
                              color: Color(0xFFC88A2E), size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isZh
                                  ? '演示体验模式：模拟真实家庭智能网络（8 台设备），勾选修复步骤后点“重新检测”可实时提分！'
                                  : 'Demo Mode: Simulating 8 smart-home devices. Check off fix steps on any risky device and tap Re-Check to boost your score!',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF5D4037),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Soft Wi-Fi Status Bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: warmCream,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFEAE2DC)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.wifi_rounded,
                              color: primaryWarm, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      _isDemoMode
                                          ? 'Demo-SmartHome-WiFi'
                                          : (_networkContext?.wifiSsid ??
                                              (isZh
                                                  ? '正在读取当前 Wi-Fi...'
                                                  : 'Checking Wi-Fi...')),
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.bold,
                                        color: deepMocha,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (!_isDemoMode &&
                                      _networkContext?.wifiSsid ==
                                          'Home Wi-Fi') ...[
                                    const SizedBox(width: 6),
                                    InkWell(
                                      onTap: _requestLocationPermission,
                                      child: const Icon(
                                        Icons.info_outline,
                                        size: 15,
                                        color: softBrown,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                (!_isDemoMode &&
                                        _networkContext != null &&
                                        !_networkContext!.isConnectedToWifi)
                                    ? (isZh
                                        ? '未连接 Wi-Fi • 请先连上家庭无线网络'
                                        : 'Not connected to Wi-Fi • Connect to scan')
                                    : (isZh
                                        ? '本机 IP: ${_networkContext?.localIp ?? '...'} • ${_networkContext?.subnetPrefix ?? '...'}.0/${_networkContext?.prefixLength ?? 24}${_networkContext?.radioSummaryLabel != null ? " • ${_networkContext!.radioSummaryLabel}" : ""}'
                                        : 'Your Device: ${_networkContext?.localIp ?? '...'} • ${_networkContext?.subnetPrefix ?? '...'}.0/${_networkContext?.prefixLength ?? 24}${_networkContext?.radioSummaryLabel != null ? " • ${_networkContext!.radioSummaryLabel}" : ""}'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.grey.shade700),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Score Gauge Card
                  Card(
                    elevation: 0.8,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 22),
                      child: Column(
                        children: [
                          ScoreGauge(score: _score),
                          const SizedBox(height: 12),
                          Text(
                            !_hasCompletedScan
                                ? (isZh
                                    ? '点击下方按钮，一键为家里所有联网设备做安全体检'
                                    : 'Tap below for a 1-tap security checkup of your home Wi-Fi')
                                : tier.localizedDescription(isZh),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF5D4037),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (previousScore != null && _hasCompletedScan) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: _score >= previousScore
                                    ? const Color(0xFFEAF5EE)
                                    : const Color(0xFFFDF2F2),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                _score >= previousScore
                                    ? (isZh
                                        ? '🌱 比上次体检提升了 +${_score - previousScore} 分'
                                        : '🌱 Score improved +${_score - previousScore} pts since last check')
                                    : (isZh
                                        ? '⚠️ 比上次体检下降了 -${previousScore - _score} 分'
                                        : '⚠️ Score dropped -${previousScore - _score} pts since last check'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _score >= previousScore
                                      ? const Color(0xFF2D6A4F)
                                      : const Color(0xFFC53030),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Scan Action & Stop Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isScanning ? null : _startNetworkScan,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryWarm,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            elevation: 1,
                          ),
                          icon: _isScanning
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                )
                              : const Icon(Icons.radar_rounded, size: 20),
                          label: Text(
                            _isScanning
                                ? (isZh ? '正在体检家庭网络...' : 'Scanning Home Wi-Fi...')
                                : (_isDemoMode
                                    ? (isZh ? '一键运行家庭演示体检' : 'Run Demo Home Checkup')
                                    : (isZh ? '一键扫描家里联网设备' : 'Scan Home Wi-Fi Devices')),
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      if (_isScanning) ...[
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _cancelCurrentScan,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFC53030),
                            side: const BorderSide(color: Color(0xFFEF9A9A)),
                            padding: const EdgeInsets.symmetric(
                                vertical: 14, horizontal: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                          icon: const Icon(Icons.stop_rounded, size: 18),
                          label: Text(isZh ? '停止' : 'Stop'),
                        ),
                      ],
                    ],
                  ),
                  if (_isScanning) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFEAE2DC)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          end: _scanProgress.clamp(0.0, 1.0),
                        ),
                        duration: const Duration(milliseconds: 360),
                        curve: Curves.easeOutCubic,
                        builder: (context, animVal, _) {
                          final pct = (animVal * 100).round();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: warmCream,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      isZh
                                          ? '步骤 $_scanStageIndex/$_scanTotalStages'
                                          : 'Step $_scanStageIndex/$_scanTotalStages',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        color: primaryWarm,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _scanStageLabel.isNotEmpty
                                          ? _scanStageLabel
                                          : (isZh
                                              ? '正在体检家庭 Wi-Fi'
                                              : 'Checking Home Wi-Fi'),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: deepMocha,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '$pct%',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: primaryWarm,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: double.infinity,
                                  height: 10,
                                  child: Stack(
                                    children: [
                                      Positioned.fill(
                                        child: Container(
                                            color: const Color(0xFFEFEBE9)),
                                      ),
                                      Positioned.fill(
                                        child: FractionallySizedBox(
                                          alignment: Alignment.centerLeft,
                                          widthFactor: animVal.clamp(0.02, 1.0),
                                          heightFactor: 1.0,
                                          child: Container(
                                            decoration: const BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  Color(0xFF8D6E63),
                                                  Color(0xFF6D4C41),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                alignment: WrapAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.schedule_rounded,
                                          size: 13.5, color: softBrown),
                                      const SizedBox(width: 4),
                                      Text(
                                        ScannerService.formatEta(
                                          _scanEtaSec,
                                          isZh: isZh,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: deepMocha,
                                        ),
                                      ),
                                      if (_scanElapsedSec > 0) ...[
                                        Text(
                                          isZh
                                              ? '（已用 ${_scanElapsedSec}s）'
                                              : ' (${_scanElapsedSec}s)',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.devices_rounded,
                                          size: 13.5, color: Color(0xFF2D6A4F)),
                                      const SizedBox(width: 4),
                                      Text(
                                        isZh
                                            ? '已发现 $_scanFoundCount 台设备'
                                            : '$_scanFoundCount devices found',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF2D6A4F),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                _scanStatusText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11, color: softBrown),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  if (!_hasCompletedScan && !_isScanning) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: warmCream,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFEAE2DC)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.tips_and_updates_outlined,
                                  size: 18, color: primaryWarm),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isZh
                                      ? '第一次使用？3 步完成家庭 Wi-Fi 体检'
                                      : 'New here? 3 simple steps to check your Wi-Fi',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: deepMocha,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isZh
                                ? '1. 点击上方「一键扫描」自动找出家里所有联网设备（纯本地，不上传数据）。\n2. 扫描后会自动弹出总结页，标红的设备就是最需要处理的安全隐患或陌生蹭网设备。\n3. 点进任意风险设备，按大白话步骤勾选修复后点「重新检测」，分数立刻上升。'
                                : '1. Tap "Scan Home Wi-Fi Devices" above (100% local on your phone, zero cloud upload).\n2. Review the automatic Visual Checkup Summary to spot risky or new unknown devices.\n3. Tap any flagged device, follow the plain-English checklist, and tap Re-Check to raise your score.',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.45,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // 🏡 FAMILY PRIORITY ACTION PLAN CARD (Plain-Language #1 Recommendation)
                  if (_hasCompletedScan && topPriority != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8F2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: const Color(0xFFF3D5B5), width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEBEE),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                    Icons.priority_high_rounded,
                                    color: Color(0xFFC53030),
                                    size: 18),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  isZh
                                      ? '优先处理建议：先保护这台设备'
                                      : 'Top Priority Fix for Your Home',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: deepMocha,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isZh
                                ? '“${topPriority.displayName}” (${topPriority.ip}) 存在 ${topPriority.vulnerabilities.length} 项安全隐患（最高风险：${topPriority.vulnerabilities.first.localizedTitle(true)}）。我们已为你准备好几步就能搞定的图文步骤！'
                                : '"${topPriority.displayName}" (${topPriority.ip}) has ${topPriority.vulnerabilities.length} issue(s), led by ${topPriority.vulnerabilities.first.title}. Follow our plain-English checklist to fix it in minutes!',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF5D4037),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _openDeviceDetail(topPriority),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFC53030),
                                backgroundColor: Colors.white,
                                side: const BorderSide(
                                    color: Color(0xFFEF9A9A)),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: const Icon(Icons.build_circle_outlined,
                                  size: 17),
                              label: Text(
                                isZh
                                    ? '查看傻瓜式修复步骤 →'
                                    : 'Open Easy Fix Steps →',
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Quick Stats Row & Consumer Security Tools
                  if (_hasCompletedScan) ...[
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatBadge(
                            label: isZh ? '家里联网设备' : 'Connected Devices',
                            value: '${_devices.length}',
                            icon: Icons.devices_rounded,
                            color: const Color(0xFF52796F),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildStatBadge(
                            label: isZh ? '待优化设备' : 'Needs Attention',
                            value: '$riskyDevicesCount',
                            icon: Icons.shield_outlined,
                            color: riskyDevicesCount > 0
                                ? const Color(0xFFD97706)
                                : const Color(0xFF2D6A4F),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Family Quick Protection Tools (Camera Privacy + AI Check + Report)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => HiddenCameraScreen(
                                    currentDevices: _devices,
                                    isDemoMode: _isDemoMode,
                                  ),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryWarm,
                              side: const BorderSide(color: Color(0xFFD7CCC8)),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(Icons.videocam_outlined, size: 16),
                            label: Text(
                              isZh ? '摄像头隐私排查' : 'Camera Privacy',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => AnomalyDetectionScreen(
                                    devices: _devices,
                                    gatewayIp: _networkContext?.gatewayIp,
                                    localIp: _networkContext?.localIp,
                                    isDemoMode: _isDemoMode,
                                    onDeviceUpdated: _handleDeviceUpdated,
                                  ),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF5D4037),
                              side: const BorderSide(color: Color(0xFFD7CCC8)),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(Icons.psychology_outlined,
                                size: 16),
                            label: Text(
                              isZh ? 'AI 异常行为检测' : 'AI Behavior Check',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openGatewaySecuritySheet,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF5D4037),
                              side: const BorderSide(color: Color(0xFFD7CCC8)),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(Icons.dns_outlined, size: 16),
                            label: Text(
                              isZh ? '网关与 DNS 自检' : 'Gateway & DNS',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _toggleBackgroundWatchdog,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _settingsService.watchdogEnabled
                                  ? const Color(0xFF2D6A4F)
                                  : const Color(0xFF5D4037),
                              backgroundColor: _settingsService.watchdogEnabled
                                  ? const Color(0xFFEAF5EE)
                                  : null,
                              side: BorderSide(
                                color: _settingsService.watchdogEnabled
                                    ? const Color(0xFF95D5B2)
                                    : const Color(0xFFD7CCC8),
                              ),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: Icon(
                              _settingsService.watchdogEnabled
                                  ? Icons.notifications_active_outlined
                                  : Icons.notifications_none_outlined,
                              size: 16,
                            ),
                            label: Text(
                              _settingsService.watchdogEnabled
                                  ? (isZh ? '定时防蹭网：开' : 'Watchdog: ON')
                                  : (isZh ? '定时防蹭网：关' : 'Watchdog: OFF'),
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _openScanSummary,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryWarm,
                          backgroundColor: warmCream,
                          side: const BorderSide(color: Color(0xFFD7CCC8)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        icon: const Icon(Icons.summarize_outlined, size: 17),
                        label: Text(
                          isZh
                              ? '查看可视化体检总结与防蹭网变动 →'
                              : 'View Visual Checkup Summary →',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Large / Shared Campus-Office Network Advisory Banner
                  if (_hasCompletedScan &&
                      !_isDemoMode &&
                      ((_networkContext?.prefixLength ?? 24) < 22 ||
                          _devices.length >= 25)) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFFE082)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.apartment_rounded,
                              size: 20, color: Color(0xFFD97706)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isZh
                                  ? '检测到大型多人网络（/${_networkContext?.prefixLength ?? 24} 或 ${_devices.length} 台设备）：已自动限定在您所在的 /24 小网段安全扫描。可直接用下方标签或搜索端口号（如 445、554）快速定位目标。'
                                  : 'Large shared network detected (/${_networkContext?.prefixLength ?? 24}, ${_devices.length} hosts): Active sweep is safely capped to your local /24 segment. Use the filter chips or search by port (e.g. 445, 554) to focus quickly.',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF5D4037),
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Search Bar & Filter Chips
                  if (_devices.isNotEmpty) ...[
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: isZh
                            ? '按设备名、IP、品牌、MAC 或端口号（如 554）搜索...'
                            : 'Search by name, IP, brand, MAC, or port (e.g. 554)...',
                        hintStyle: const TextStyle(
                            fontSize: 12.5, color: Color(0xFFA1887F)),
                        prefixIcon: const Icon(Icons.search_rounded,
                            size: 20, color: primaryWarm),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded,
                                    size: 18, color: softBrown),
                                onPressed: () {
                                  setState(() {
                                    _searchController.clear();
                                    _searchQuery = '';
                                  });
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: warmCream,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val.trim();
                        });
                      },
                    ),
                    const SizedBox(height: 8),

                    Builder(
                      builder: (context) {
                        final highRiskCount = _devices
                            .where((d) => d.vulnerabilities.any(
                                  (v) =>
                                      v.riskLevel == RiskLevel.critical ||
                                      v.riskLevel == RiskLevel.high,
                                ))
                            .length;
                        final newStrangerCount =
                            _lastDiff?.newUntrustedIps.length ?? 0;
                        final trustedCount =
                            _devices.where((d) => d.isTrusted).length;
                        final openPortsCount = _devices
                            .where((d) => d.openPorts.isNotEmpty)
                            .length;
                        final phoneCount = _devices
                            .where((d) =>
                                d.category == DeviceCategory.phoneOrTablet)
                            .length;
                        final pcCount = _devices
                            .where((d) => d.category == DeviceCategory.computer)
                            .length;
                        final tvCount = _devices
                            .where((d) =>
                                d.category == DeviceCategory.entertainment)
                            .length;
                        final printerCount = _devices
                            .where((d) => d.category == DeviceCategory.printer)
                            .length;

                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildFilterChip(
                                isZh
                                    ? '全部 (${_devices.length})'
                                    : 'All (${_devices.length})',
                                DeviceFilter.all,
                              ),
                              if (highRiskCount > 0) ...[
                                const SizedBox(width: 6),
                                _buildFilterChip(
                                  isZh
                                      ? '高危 ($highRiskCount)'
                                      : 'High Risk ($highRiskCount)',
                                  DeviceFilter.highRisk,
                                ),
                              ],
                              const SizedBox(width: 6),
                              _buildFilterChip(
                                isZh
                                    ? '待处理 ($riskyDevicesCount)'
                                    : 'Risky ($riskyDevicesCount)',
                                DeviceFilter.risky,
                              ),
                              const SizedBox(width: 6),
                              _buildFilterChip(
                                isZh
                                    ? '很安全 (${_devices.length - riskyDevicesCount})'
                                    : 'Safe (${_devices.length - riskyDevicesCount})',
                                DeviceFilter.clean,
                              ),
                              if (newStrangerCount > 0) ...[
                                const SizedBox(width: 6),
                                _buildFilterChip(
                                  isZh
                                      ? '新增陌生 ($newStrangerCount)'
                                      : 'New ($newStrangerCount)',
                                  DeviceFilter.newStrangers,
                                ),
                              ],
                              if (trustedCount > 0) ...[
                                const SizedBox(width: 6),
                                _buildFilterChip(
                                  isZh
                                      ? '已信任 ($trustedCount)'
                                      : 'Trusted ($trustedCount)',
                                  DeviceFilter.trusted,
                                ),
                              ],
                              if (openPortsCount > 0) ...[
                                const SizedBox(width: 6),
                                _buildFilterChip(
                                  isZh
                                      ? '开放端口 ($openPortsCount)'
                                      : 'Open Ports ($openPortsCount)',
                                  DeviceFilter.openPorts,
                                ),
                              ],
                              const SizedBox(width: 6),
                              _buildFilterChip(
                                  isZh ? '路由器' : 'Routers', DeviceFilter.gateway),
                              const SizedBox(width: 6),
                              _buildFilterChip(
                                  isZh ? '摄像头' : 'Cameras', DeviceFilter.cameras),
                              if (phoneCount > 0) ...[
                                const SizedBox(width: 6),
                                _buildFilterChip(
                                  isZh
                                      ? '手机/平板 ($phoneCount)'
                                      : 'Phones ($phoneCount)',
                                  DeviceFilter.phones,
                                ),
                              ],
                              if (pcCount > 0) ...[
                                const SizedBox(width: 6),
                                _buildFilterChip(
                                  isZh ? '电脑 ($pcCount)' : 'PCs ($pcCount)',
                                  DeviceFilter.computers,
                                ),
                              ],
                              if (tvCount > 0) ...[
                                const SizedBox(width: 6),
                                _buildFilterChip(
                                  isZh ? '电视/影音 ($tvCount)' : 'TV/Media ($tvCount)',
                                  DeviceFilter.entertainment,
                                ),
                              ],
                              if (printerCount > 0) ...[
                                const SizedBox(width: 6),
                                _buildFilterChip(
                                  isZh
                                      ? '打印机 ($printerCount)'
                                      : 'Printers ($printerCount)',
                                  DeviceFilter.printers,
                                ),
                              ],
                              const SizedBox(width: 6),
                              _buildFilterChip(
                                  isZh ? '智能家电' : 'Smart IoT', DeviceFilter.iot),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Discovered Devices Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          isZh
                              ? '家里的设备清单 (${displayDevices.length})'
                              : 'Home Devices (${displayDevices.length})',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: deepMocha,
                          ),
                        ),
                      ),
                      if (_devices.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            isZh ? '点击设备可改名或查看修复指南' : 'Tap device to manage or fix',
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontSize: 11.5, color: softBrown),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Devices List
                  if (_devices.isEmpty && !_isScanning)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      alignment: Alignment.center,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: const BoxDecoration(
                              color: warmCream,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.wifi_find_rounded,
                                size: 40, color: softBrown),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isZh
                                ? '还没有扫描结果哦。\n点击上方“一键扫描”开始体检（或点右上角 🎓 体验演示网络）。'
                                : 'No scan results yet.\nTap "Scan Home Wi-Fi Devices" (or tap 🎓 top-right to try Demo Mode).',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: softBrown, fontSize: 13, height: 1.4),
                          ),
                        ],
                      ),
                    )
                  else if (displayDevices.isEmpty && _devices.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      alignment: Alignment.center,
                      child: Text(
                        isZh
                            ? '没有匹配当前筛选条件的设备。'
                            : 'No devices match the current filter or search.',
                        style: const TextStyle(color: softBrown),
                      ),
                    )
                  else
                    ...displayDevices.map((device) {
                      return Card(
                        elevation: 0.6,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 4),
                          leading: CircleAvatar(
                            backgroundColor: device.hasIssues
                                ? const Color(0xFFFFF3E0)
                                : const Color(0xFFEAF5EE),
                            child: Icon(
                              device.category.icon,
                              color: device.hasIssues
                                  ? const Color(0xFFD97706)
                                  : const Color(0xFF2D6A4F),
                              size: 22,
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  device.displayName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: deepMocha,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (_lastDiff != null &&
                                  _lastDiff!.newUntrustedIps
                                      .contains(device.ip))
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFDF2F2),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: const Color(0xFFEF9A9A)),
                                  ),
                                  child: Text(
                                    isZh ? '新接入' : 'NEW',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFC53030),
                                    ),
                                  ),
                                ),
                              if (device.isTrusted)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEAF5EE),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isZh ? '自家' : 'TRUSTED',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2D6A4F),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Text(
                            (device.vendor != 'Wi-Fi Connected Device' &&
                                    device.vendor != 'Router / Network Gateway')
                                ? '${device.ip} • ${device.categoryLocalizedName(isZh)} • ${device.vendor}'
                                : '${device.ip} • ${device.categoryLocalizedName(isZh)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11.5, color: Colors.grey.shade700),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (device.customAlias == null &&
                                  device.hostname.contains('(.'))
                                InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () =>
                                      _quickRenameDevice(device, isZh),
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 6),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: warmCream,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: const Color(0xFFD7CCC8)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.edit_outlined,
                                            size: 11, color: primaryWarm),
                                        const SizedBox(width: 3),
                                        Text(
                                          isZh ? '备注' : 'Label',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: primaryWarm,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (device.hasIssues)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFDF2F2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: const Color(0xFFEF9A9A)),
                                  ),
                                  child: Text(
                                    isZh
                                        ? '${device.vulnerabilities.length} 项建议'
                                        : '${device.vulnerabilities.length} Fix${device.vulnerabilities.length > 1 ? 'es' : ''}',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFC53030),
                                    ),
                                  ),
                                )
                              else
                                const Icon(Icons.check_circle_outline,
                                    color: Color(0xFF2D6A4F), size: 20),
                            ],
                          ),
                          onTap: () => _openDeviceDetail(device),
                        ),
                      );
                    }),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildFilterChip(String label, DeviceFilter filter) {
    final isSelected = _currentFilter == filter;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.white : const Color(0xFF5D4037),
        ),
      ),
      selected: isSelected,
      selectedColor: primaryWarm,
      backgroundColor: warmCream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      side: BorderSide.none,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _currentFilter = filter;
          });
        }
      },
    );
  }

  Widget _buildStatBadge({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: warmCream,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: deepMocha,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: softBrown),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../models/device_model.dart';
import '../../models/security_model.dart';
import '../../services/android_lan_bridge.dart';
import '../../services/app_settings_service.dart';
import '../../services/gateway_security_service.dart';
import '../../services/history_service.dart';
import '../../services/network_info_service.dart';
import '../../services/scanner_service.dart';
import '../../services/security_scoring_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/report_modal.dart';
import '../widgets/score_gauge.dart';
import 'anomaly_detection_screen.dart';
import 'device_detail_screen.dart';
import 'expert_dashboard_view.dart';
import 'guest_wifi_qr_screen.dart';
import 'hidden_camera_screen.dart';
import 'scan_history_screen.dart';
import 'scan_summary_screen.dart';
import 'security_tips_screen.dart';
import 'wifi_health_screen.dart';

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

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  final NetworkInfoService _netInfoService = NetworkInfoService();
  final ScannerService _scannerService = ScannerService();
  final HistoryService _historyService = HistoryService();
  final AppSettingsService _settingsService = AppSettingsService();

  NetworkContext? _networkContext;
  int _selectedTab = 0; // 0 = Home, 1 = Devices, 2 = Protect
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settingsService.addListener(_onSettingsChanged);
    _loadNetworkContext();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopScanTicker();
    _settingsService.removeListener(_onSettingsChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_isScanning) {
      _loadNetworkContext();
    }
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
            const Icon(Icons.verified_user_outlined,
                color: AppColors.primaryWarm),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isZh ? '家庭网络安全自检声明' : 'Authorized Home Network Notice',
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.deepMocha),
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
                style: const TextStyle(color: AppColors.softBrown)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryWarm,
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

  Future<void> _showWifiNameFixDialog({
    required bool isZh,
    required IconData icon,
    required String title,
    required String message,
    required String actionLabel,
    required Future<bool> Function() onAction,
  }) async {
    final open = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(icon, color: AppColors.warnAmber),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.deepMocha,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: TextStyle(
              fontSize: 12.5, color: Colors.grey.shade800, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isZh ? '稍后再说' : 'Later',
                style: const TextStyle(color: AppColors.softBrown)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryWarm,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(actionLabel,
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (open == true) {
      await onAction();
    }
  }

  Future<NetworkContext?> _requestLocationPermission() async {
    final isZh = _settingsService.isChinese;

    var ctx = await _netInfoService.getCurrentNetworkContext();
    if (!mounted) return null;
    if (ctx.hasRealWifiSsid) {
      _historyService.setActiveNetworkKey(ctx.networkKey);
      setState(() => _networkContext = ctx);
      return ctx;
    }

    PermissionStatus currentStatus = PermissionStatus.denied;
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        currentStatus = await Permission.locationWhenInUse.status;
      } catch (_) {}
    }
    if (!mounted) return null;

    // Play-Store-compliant rationale before invoking the OS permission dialog
    if (!currentStatus.isGranted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctxDlg) => AlertDialog(
          scrollable: true,
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.wifi_lock_rounded, color: AppColors.primaryWarm),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isZh
                      ? '为什么需要精确位置权限？'
                      : 'Why Does Android Ask for Precise Location?',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepMocha),
                ),
              ),
            ],
          ),
          content: Text(
            isZh
                ? 'Android 系统规定，App 必须同时满足以下 2 个条件才能读取当前 Wi-Fi 名称（SSID）与附近信道：\n\n1. 授予「精确位置」权限（不能仅选“大致位置”）；\n2. 手机下拉栏的「位置信息 / GPS」总开关处于开启状态。\n\n• 我们绝不读取、存储或上传您的 GPS 坐标；\n• 此权限完全可选：即使跳过，扫描家里所有设备与安全检测仍可正常使用。'
                : 'Android requires BOTH of the following solely to read your connected Wi-Fi name (SSID) and nearby channel interference:\n\n1. Grant "Precise Location" (not "Approximate");\n2. Keep your phone\'s system Location toggle turned ON.\n\n• We NEVER read, store, or upload your GPS location;\n• 100% optional: device scanning and security checks still work if you skip.',
            style: TextStyle(
                fontSize: 12.5, color: Colors.grey.shade800, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctxDlg, false),
              child: Text(isZh ? '暂不开启' : 'Skip',
                  style: const TextStyle(color: AppColors.softBrown)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryWarm,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(ctxDlg, true),
              child: Text(isZh ? '允许读取 Wi-Fi 名称' : 'Allow Wi-Fi Name',
                  style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return _networkContext;
    }

    PermissionStatus status = currentStatus;
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        status = await Permission.locationWhenInUse.request();
      } catch (_) {}
    }

    ctx = await _netInfoService.getCurrentNetworkContext();
    if (!mounted) return null;
    if (ctx.isConnectedToWifi) {
      _historyService.setActiveNetworkKey(ctx.networkKey);
    }
    setState(() => _networkContext = ctx);

    if (ctx.hasRealWifiSsid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isZh
              ? '已识别当前 Wi-Fi：${ctx.wifiSsid}'
              : 'Detected Wi-Fi: ${ctx.wifiSsid}'),
          backgroundColor: AppColors.safeGreen,
          duration: const Duration(seconds: 2),
        ),
      );
      return ctx;
    }

    if (ctx.locationServiceEnabled == false) {
      await _showWifiNameFixDialog(
        isZh: isZh,
        icon: Icons.location_off_rounded,
        title: isZh ? '请打开手机系统「定位开关」' : 'Turn On Phone Location Service',
        message: isZh
            ? '应用权限已开启，但您手机下拉栏的「位置信息 / GPS」总开关目前是关闭的。\n\nAndroid 10–15 在系统定位关闭时会强制隐藏 Wi-Fi 名称。点击下方打开系统定位开关后返回本应用，Wi-Fi 名称就会自动显示（不会上传 GPS）。'
            : 'App permission is granted, but your phone\'s system Location toggle is currently OFF.\n\nAndroid 10–15 hides the Wi-Fi name while system Location is OFF. Turn it ON in Settings and return — your Wi-Fi name will appear automatically.',
        actionLabel: isZh ? '打开系统定位开关' : 'Open Location Settings',
        onAction: () => AndroidLanBridge.openLocationSettings(),
      );
    } else if (ctx.hasFineLocation == false ||
        status.isPermanentlyDenied ||
        !status.isGranted) {
      await _showWifiNameFixDialog(
        isZh: isZh,
        icon: Icons.gps_fixed_rounded,
        title: isZh ? '需要开启「精确位置」权限' : 'Precise Location Required',
        message: isZh
            ? 'Android 12 及以上系统要求必须开启「使用精确位置」（仅选择“大致位置”或曾拒绝授权时，系统会返回隐藏名称）。\n\n请点击下方前往应用设置 → 权限 → 位置信息 → 开启「使用精确位置」，返回后即自动识别 Wi-Fi 名称。'
            : 'Android 12+ requires "Precise Location" to expose the Wi-Fi SSID (Approximate Location or denied permissions cause Android to hide it).\n\nTap below → Permissions → Location → enable "Use precise location", then return here.',
        actionLabel: isZh ? '前往应用权限设置' : 'Open App Settings',
        onAction: () => openAppSettings(),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isZh
              ? '系统暂未返回 Wi-Fi 名称（可能为隐藏 SSID 或系统限制），不影响设备扫描与安全体检。'
              : 'Android did not expose the Wi-Fi name (hidden SSID or OS policy). Device scanning still works normally.'),
          backgroundColor: AppColors.warnAmber,
          duration: const Duration(seconds: 3),
        ),
      );
    }
    return ctx;
  }

  void _toggleDemoMode() {
    final isZh = _settingsService.isChinese;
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
      _selectedTab = 0;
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
        backgroundColor: AppColors.primaryWarm,
      ),
    );
  }

  void _openModesAndSettingsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isZh = _settingsService.isChinese;
          final isExpert = _settingsService.isExpertMode;
          final watchdogOn = _settingsService.watchdogEnabled;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppColors.outlineWarm,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    isZh ? '模式与守护设置' : 'Modes & Guardian Settings',
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepMocha,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      isExpert ? Icons.terminal_rounded : Icons.home_rounded,
                      color: AppColors.primaryWarm,
                    ),
                    title: Text(
                      isZh ? '专业技术诊断模式 (Expert)' : 'Expert Technical Mode',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepMocha),
                    ),
                    subtitle: Text(
                      isZh
                          ? '显示端口探测、延迟抖动、CVSS/CWE 详情与子网数据表'
                          : 'Shows custom port probe, Ping/Jitter, CVSS/CWE & data grid',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    value: isExpert,
                    activeColor: AppColors.primaryWarm,
                    onChanged: (_) {
                      _settingsService.toggleMode();
                      setSheetState(() {});
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      _isDemoMode ? Icons.school : Icons.school_outlined,
                      color: _isDemoMode
                          ? AppColors.fairHoney
                          : AppColors.primaryWarm,
                    ),
                    title: Text(
                      isZh ? '演示体验模式 (Demo)' : 'Presentation Demo Mode',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepMocha),
                    ),
                    subtitle: Text(
                      isZh
                          ? '模拟 8 台典型家庭设备，不修改真实自家白名单'
                          : 'Simulates 8 home devices without touching your real whitelist',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    value: _isDemoMode,
                    activeColor: AppColors.fairHoney,
                    onChanged: (_) {
                      Navigator.pop(ctx);
                      _toggleDemoMode();
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      watchdogOn
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_none_outlined,
                      color: watchdogOn
                          ? AppColors.safeGreen
                          : AppColors.primaryWarm,
                    ),
                    title: Text(
                      isZh ? '定时防蹭网守护 (Watchdog)' : 'Background Watchdog',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepMocha),
                    ),
                    subtitle: Text(
                      isZh
                          ? 'Android 每 6 小时静默巡检自家 Wi-Fi 新设备'
                          : 'Quiet Android check every 6h for unfamiliar devices',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    value: watchdogOn,
                    activeColor: AppColors.safeGreen,
                    onChanged: (_) async {
                      await _toggleBackgroundWatchdog();
                      if (ctx.mounted) setSheetState(() {});
                    },
                  ),
                  const Divider(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.history_rounded,
                        color: AppColors.primaryWarm),
                    title: Text(
                      isZh ? '扫描历史与网络对比' : 'Scan History & Compare',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepMocha),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded,
                        color: AppColors.softBrown),
                    onTap: () {
                      Navigator.pop(ctx);
                      _openScanHistoryScreen();
                    },
                  ),
                  if (_hasCompletedScan)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.description_outlined,
                          color: AppColors.primaryWarm),
                      title: Text(
                        isZh ? '导出安全体检报告' : 'Export Audit Report',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.deepMocha),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppColors.softBrown),
                      onTap: () {
                        Navigator.pop(ctx);
                        _exportAuditReport();
                      },
                    ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lightbulb_outline,
                        color: AppColors.primaryWarm),
                    title: Text(
                      isZh ? '家庭防黑小贴士' : 'Home Security Tips',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepMocha),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded,
                        color: AppColors.softBrown),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SecurityTipsScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleDeviceUpdated(DiscoveredDevice updated) {
    final idx = _devices.indexWhere((d) => d.ip == updated.ip);
    if (idx == -1) return;

    final nextDevices = List<DiscoveredDevice>.from(_devices);
    nextDevices[idx] = updated;

    final ctx = _networkContext;
    final audit = SecurityScoringService.evaluateNetworkHealth(
      subnet: ctx?.subnetPrefix ?? '192.168.1',
      prefixLength: ctx?.prefixLength ?? 24,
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
        _scanStageLabel =
            isZh ? '模拟扫描家庭智能网络' : 'Simulating Home Wi-Fi Sweep';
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
        _scanStageLabel =
            isZh ? '端口安全体检与本地 AI 分析' : 'Security Audit & Local AI Check';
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
        prefixLength: 24,
        localIp: _networkContext?.localIp ?? '192.168.1.105',
        gatewayIp: _networkContext?.gatewayIp ?? '192.168.1.1',
        wifiSsid: 'Demo-SmartHome-WiFi',
        devices: demoDevices,
      );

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
            backgroundColor: AppColors.warnAmber,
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
        _scanStageLabel =
            isZh ? '广播发现智能家居与手机' : 'Listening to Wi-Fi Broadcasts';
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
        prefixLength: ctx.prefixLength,
        localIp: ctx.localIp,
        gatewayIp: ctx.gatewayIp,
        wifiSsid: ctx.wifiSsid,
        devices: results,
      );

      ScanDiffResult? diff;
      final bool scanCompletedCleanly =
          results.isNotEmpty && !_scannerService.wasCancelled;
      if (results.isNotEmpty) {
        if (scanCompletedCleanly) {
          _historyService.recordAudit(
            score: audit.overallScore,
            totalDevices: results.length,
            riskyDevices: results.where((d) => d.hasIssues).length,
            wifiSsid: ctx.wifiSsid,
            subnet: ctx.cidrSubnetKey,
            networkKey: ctx.networkKey,
            wifiBand: ctx.wifiBandLabel,
            securityType: ctx.securityType,
            devices: results,
          );
        }
        diff = _historyService.evaluateAndUpdateBaseline(
          results,
          persistUpdate: scanCompletedCleanly,
        );
        if (scanCompletedCleanly && _settingsService.watchdogEnabled) {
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
    final updatedList =
        _devices.map((d) => d.copyWith(isTrusted: true)).toList();
    final ctx = _networkContext;
    final audit = SecurityScoringService.evaluateNetworkHealth(
      subnet: ctx?.subnetPrefix ?? '192.168.1',
      prefixLength: ctx?.prefixLength ?? 24,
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

  void _openWifiHealthScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WifiHealthScreen(
          networkContext: _networkContext,
          isDemoMode: _isDemoMode,
          onRequestLocationPermission: _requestLocationPermission,
        ),
      ),
    );
  }

  void _openGuestWifiQrScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GuestWifiQrScreen(
          initialSsid: _isDemoMode
              ? 'Demo-SmartHome-WiFi'
              : _networkContext?.wifiSsid,
          gatewayIp: _isDemoMode ? '192.168.1.1' : _networkContext?.gatewayIp,
          onDetectWifiName: _isDemoMode
              ? null
              : () async {
                  final ctx = await _requestLocationPermission();
                  return (ctx != null && ctx.hasRealWifiSsid)
                      ? ctx.wifiSsid
                      : null;
                },
        ),
      ),
    );
  }

  Future<void> _openScanHistoryScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScanHistoryScreen(isDemoMode: _isDemoMode),
      ),
    );
    if (mounted) setState(() {});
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
          previousScore:
              _isDemoMode ? null : _historyService.previousAudit?.score,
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
          backgroundColor: AppColors.warnAmber,
        ),
      );
      return;
    }

    if (next && Platform.isAndroid && !_isDemoMode) {
      try {
        await Permission.notification.request();
      } catch (_) {}
    }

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
            backgroundColor: AppColors.dangerRed,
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
        backgroundColor: next ? AppColors.safeGreen : AppColors.primaryWarm,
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
      isScrollControlled: true,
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
                      style: const TextStyle(
                          color: AppColors.deepMocha, fontSize: 13),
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
                      const CircularProgressIndicator(
                          color: AppColors.primaryWarm),
                      const SizedBox(height: 12),
                      Text(
                        isZh
                            ? '正在检测路由器 HTTPS 加密与 DNS 防劫持...'
                            : 'Checking router HTTPS encryption & DNS hijack...',
                        style: const TextStyle(
                            color: AppColors.deepMocha, fontSize: 13),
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
                            ? AppColors.warnAmber
                            : AppColors.safeGreen,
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
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      adminBad ? Icons.lock_open_rounded : Icons.lock_outline,
                      color:
                          adminBad ? AppColors.dangerRed : AppColors.safeGreen,
                    ),
                    title: Text(
                      isZh
                          ? '路由器管理后台 (${r.gatewayIp})'
                          : 'Router Admin Portal (${r.gatewayIp})',
                      style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.deepMocha),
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
                      color: dnsBad ? AppColors.dangerRed : AppColors.safeGreen,
                    ),
                    title: Text(
                      isZh ? 'DNS 劫持与解析器自检' : 'DNS Hijack & Resolver Check',
                      style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.deepMocha),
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
        prefixLength: ctx?.prefixLength ?? 24,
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
        final matchesMac = (device.macAddress ?? '').toLowerCase().contains(q);
        final matchesPort = device.openPorts.any(
          (p) =>
              p.port.toString() == q || p.serviceName.toLowerCase().contains(q),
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
    final newName = await showDeviceRenameDialog(
      context: context,
      device: device,
      isZh: isZh,
    );
    if (!mounted || newName == null) return;
    if (!_isDemoMode) {
      _historyService.setCustomAlias(device.ip, newName);
    }
    _handleDeviceUpdated(
      newName.isEmpty
          ? device.copyWith(clearCustomAlias: true)
          : device.copyWith(customAlias: newName),
    );
  }

  bool get _isCategoryFilterActive =>
      _currentFilter != DeviceFilter.all &&
      _currentFilter != DeviceFilter.risky &&
      _currentFilter != DeviceFilter.clean &&
      _currentFilter != DeviceFilter.newStrangers &&
      _currentFilter != DeviceFilter.trusted;

  String _categoryFilterLabel(DeviceFilter f, bool isZh) {
    switch (f) {
      case DeviceFilter.highRisk:
        return isZh ? '高危设备' : 'High Risk';
      case DeviceFilter.openPorts:
        return isZh ? '开放端口' : 'Open Ports';
      case DeviceFilter.gateway:
        return isZh ? '路由器' : 'Routers';
      case DeviceFilter.cameras:
        return isZh ? '摄像头' : 'Cameras';
      case DeviceFilter.phones:
        return isZh ? '手机/平板' : 'Phones';
      case DeviceFilter.computers:
        return isZh ? '电脑' : 'PCs';
      case DeviceFilter.entertainment:
        return isZh ? '电视/影音' : 'TV/Media';
      case DeviceFilter.printers:
        return isZh ? '打印机' : 'Printers';
      case DeviceFilter.iot:
        return isZh ? '智能家电' : 'Smart IoT';
      default:
        return isZh ? '按类型筛选' : 'Category';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isZh = _settingsService.isChinese;
    final isExpert = _settingsService.isExpertMode;
    final riskyDevicesCount = _devices.where((d) => d.hasIssues).length;
    final tier = SecurityTierExtension.fromScore(_score);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.outlineWarm, width: 0.8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7.2),
                child: Image.asset(
                  'assets/icons/app_icon.png',
                  width: 24,
                  height: 24,
                  cacheWidth: 72,
                  cacheHeight: 72,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.shield_rounded,
                    size: 20,
                    color: AppColors.primaryWarm,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  isZh ? '家庭 Wi-Fi 安全卫士' : 'Wi-Fi Guardian',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (isExpert)
            TextButton.icon(
              onPressed: _settingsService.toggleMode,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: AppColors.deepMocha,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: const Size(44, 36),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              icon: const Icon(Icons.home_rounded, size: 14),
              label: Text(
                isZh ? '家庭' : 'Family',
                style:
                    const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
              ),
            ),
          const SizedBox(width: 4),
          // Accessible EN / 中文 toggle (48dp touch height)
          TextButton(
            onPressed: _settingsService.toggleLanguage,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryWarm,
              backgroundColor: AppColors.warmCream,
              minimumSize: const Size(44, 36),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.outlineWarm),
              ),
            ),
            child: Text(
              isZh ? 'EN' : '中文',
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
            ),
          ),
          // Unified Modes & Settings button (48x48dp accessible hit target)
          IconButton(
            icon: Icon(
              _isDemoMode ? Icons.school : Icons.tune_rounded,
              color: _isDemoMode ? AppColors.fairHoney : AppColors.deepMocha,
            ),
            tooltip: isZh ? '模式与设置' : 'Modes & Settings',
            onPressed: _openModesAndSettingsSheet,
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
          : IndexedStack(
              index: _selectedTab,
              children: [
                _buildHomeTab(isZh, tier, riskyDevicesCount),
                _buildDevicesTab(isZh, riskyDevicesCount),
                _buildProtectTab(isZh),
              ],
            ),
      bottomNavigationBar: isExpert
          ? null
          : NavigationBar(
              selectedIndex: _selectedTab,
              onDestinationSelected: (idx) =>
                  setState(() => _selectedTab = idx),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.shield_outlined),
                  selectedIcon: const Icon(Icons.shield_rounded),
                  label: isZh ? '首页体检' : 'Home',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: _devices.isNotEmpty,
                    backgroundColor: riskyDevicesCount > 0
                        ? AppColors.dangerRed
                        : AppColors.primaryWarm,
                    label: Text('${_devices.length}'),
                    child: const Icon(Icons.devices_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: _devices.isNotEmpty,
                    backgroundColor: riskyDevicesCount > 0
                        ? AppColors.dangerRed
                        : AppColors.primaryWarm,
                    label: Text('${_devices.length}'),
                    child: const Icon(Icons.devices_rounded),
                  ),
                  label: isZh ? '家里设备' : 'Devices',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.verified_user_outlined),
                  selectedIcon: const Icon(Icons.verified_user_rounded),
                  label: isZh ? '防护与报告' : 'Protect',
                ),
              ],
            ),
    );
  }

  Widget _buildHomeTab(bool isZh, SecurityTier tier, int riskyDevicesCount) {
    final previousScore =
        _isDemoMode ? null : _historyService.previousAudit?.score;
    final topPriority = _topPriorityRiskyDevice;
    final ctx = _networkContext;
    final band = ctx?.wifiBandLabel;
    final secLabel = _isDemoMode
        ? 'WPA2'
        : ((ctx?.securityType ?? '').isNotEmpty ? ctx!.securityType! : null);
    final isOffline = !_isDemoMode && ctx != null && !ctx.isConnectedToWifi;
    final showLocationHelper =
        !_isDemoMode && !isOffline && (ctx != null && !ctx.hasRealWifiSsid);
    final newStrangerCount = _lastDiff?.newUntrustedIps.length ?? 0;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        if (_isDemoMode)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF8EC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF6E0B5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.stars_rounded,
                    color: AppColors.fairHoney, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isZh
                        ? '演示体验模式：模拟 8 台典型家庭设备，勾选修复步骤可体验实时提分。'
                        : 'Demo Mode: Simulating 8 home devices. Check off fix steps and tap Re-Check to boost score.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.deepMocha,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _toggleDemoMode,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryWarm,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(44, 32),
                  ),
                  child: Text(isZh ? '退出' : 'Exit',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

        // Friendly Family Wi-Fi Status Bar (tap to inspect WPA3/WPA2 & RF channels)
        Material(
          color: AppColors.warmCream,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: isOffline ? null : _openWifiHealthScreen,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderWarm),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isOffline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
                      color: isOffline
                          ? AppColors.warnAmber
                          : AppColors.primaryWarm,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isDemoMode
                              ? 'Demo-SmartHome-WiFi'
                              : (isOffline
                                  ? (isZh ? '未连接 Wi-Fi' : 'No Wi-Fi Connected')
                                  : (ctx?.wifiSsid ??
                                      (isZh
                                          ? '正在读取当前 Wi-Fi...'
                                          : 'Checking Wi-Fi...'))),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.deepMocha,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isDemoMode
                              ? (isZh
                                  ? 'WPA2 • 2.4 GHz • 点此查看加密与信道'
                                  : 'WPA2 • 2.4 GHz • Tap for Wi-Fi Health')
                              : (isOffline
                                  ? (isZh
                                      ? '请先连上家庭 Wi-Fi 后再一键扫描'
                                      : 'Connect to your home Wi-Fi to start scanning')
                                  : (isZh
                                      ? '${secLabel != null ? "$secLabel • " : ""}${band != null ? "$band • " : ""}点此检测加密与信道'
                                      : '${secLabel != null ? "$secLabel • " : ""}${band != null ? "$band • " : ""}Tap for Wi-Fi Health')),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                  if (showLocationHelper)
                    TextButton(
                      onPressed: _requestLocationPermission,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryWarm,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(44, 36),
                      ),
                      child: Text(
                        isZh ? '显示名称' : 'Show Name',
                        style: const TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    )
                  else if (!isOffline)
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.softBrown, size: 20),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Score Gauge Card
        Card(
          elevation: 0.8,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
                    color: AppColors.deepMocha,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (previousScore != null && _hasCompletedScan) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: _score >= previousScore
                          ? AppColors.safeGreenBg
                          : AppColors.dangerRedBg,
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
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: _score >= previousScore
                            ? AppColors.safeGreen
                            : AppColors.dangerRed,
                      ),
                    ),
                  ),
                ],
                if (_isDemoMode || _historyService.history.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: _openScanHistoryScreen,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryWarm,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      minimumSize: const Size(44, 34),
                    ),
                    icon: const Icon(Icons.history_rounded, size: 16),
                    label: Text(
                      isZh
                          ? '扫描历史与对比 (${_isDemoMode ? 2 : _historyService.history.length}) ›'
                          : 'Scan History (${_isDemoMode ? 2 : _historyService.history.length}) ›',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Primary Scan Action & Stop Buttons
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isScanning ? null : _startNetworkScan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryWarm,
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
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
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
                  foregroundColor: AppColors.dangerRed,
                  side: const BorderSide(color: Color(0xFFEF9A9A)),
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.stop_rounded, size: 18),
                label: Text(isZh ? '停止' : 'Stop'),
              ),
            ],
          ],
        ),

        // Live 5-Stage Progress Card
        if (_isScanning) ...[
          const SizedBox(height: 12),
          _buildScanProgressCard(isZh),
        ],

        const SizedBox(height: 14),

        // Pre-Scan 3-Step Welcome Card
        if (!_hasCompletedScan && !_isScanning)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderWarm),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.tips_and_updates_outlined,
                        size: 18, color: AppColors.primaryWarm),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isZh
                            ? '第一次使用？3 步完成家庭 Wi-Fi 体检'
                            : 'New here? 3 simple steps to check your Wi-Fi',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.deepMocha,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  isZh
                      ? '1. 点上方「一键扫描」找出家里所有联网设备（100% 本地离线）。\n2. 优先处理标红的高危设备或陌生蹭网提醒。\n3. 切换到「家里设备」给家人手机加备注，下次自动识别陌生人。'
                      : '1. Tap "Scan Home Wi-Fi Devices" above (100% offline, zero cloud upload).\n2. Fix the #1 highlighted risk or review unfamiliar devices.\n3. Label family devices in the Devices tab so strangers stand out immediately.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: Colors.grey.shade800,
                  ),
                ),
              ],
            ),
          ),

        // Post-Scan Focused Action Card (#1 Priority Risk)
        if (_hasCompletedScan && topPriority != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8F2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF3D5B5), width: 1.2),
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
                      child: const Icon(Icons.priority_high_rounded,
                          color: AppColors.dangerRed, size: 18),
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
                          color: AppColors.deepMocha,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  isZh
                      ? '“${topPriority.displayName}” (${topPriority.ip}) 存在 ${topPriority.vulnerabilities.length} 项安全隐患（最高风险：${topPriority.vulnerabilities.first.localizedTitle(true)}）。'
                      : '"${topPriority.displayName}" (${topPriority.ip}) has ${topPriority.vulnerabilities.length} issue(s), led by ${topPriority.vulnerabilities.first.title}.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.deepMocha,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _openDeviceDetail(topPriority),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.dangerRed,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFEF9A9A)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.build_circle_outlined, size: 17),
                    label: Text(
                      isZh ? '查看傻瓜式修复步骤 →' : 'Open Easy Fix Steps →',
                      style: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Anti-Piggybacking New Stranger Alert Card (when strangers detected)
        if (_hasCompletedScan && newStrangerCount > 0) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.dangerRedBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFEF9A9A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_add_alt_1_rounded,
                        color: AppColors.dangerRed, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isZh
                            ? '防蹭网提醒：发现 $newStrangerCount 台新接入陌生设备'
                            : '$newStrangerCount New Unfamiliar Device(s) Joined',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.dangerRed,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _currentFilter = DeviceFilter.newStrangers;
                          _selectedTab = 1;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.dangerRed,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFEF9A9A)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text(isZh ? '查看陌生设备' : 'Inspect New',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    OutlinedButton(
                      onPressed: _trustAllCurrentDevices,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.safeGreen,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFA5D6A7)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text(isZh ? '都是自家设备' : 'Trust All',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        // Clickable Quick Stats Cards -> Navigate straight to Tab 1 Devices
        if (_hasCompletedScan) ...[
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    setState(() {
                      _currentFilter = DeviceFilter.all;
                      _selectedTab = 1;
                    });
                  },
                  child: _buildStatBadge(
                    label: isZh ? '家里联网设备' : 'Connected Devices',
                    value: '${_devices.length}',
                    icon: Icons.devices_rounded,
                    color: AppColors.goodSage,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    setState(() {
                      _currentFilter = riskyDevicesCount > 0
                          ? DeviceFilter.risky
                          : DeviceFilter.clean;
                      _selectedTab = 1;
                    });
                  },
                  child: _buildStatBadge(
                    label: isZh ? '待优化设备' : 'Needs Attention',
                    value: '$riskyDevicesCount',
                    icon: Icons.shield_outlined,
                    color: riskyDevicesCount > 0
                        ? AppColors.warnAmber
                        : AppColors.safeGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openScanSummary,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryWarm,
                backgroundColor: AppColors.warmCream,
                side: const BorderSide(color: AppColors.outlineWarm),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              icon: const Icon(Icons.summarize_outlined, size: 17),
              label: Text(
                isZh
                    ? '查看可视化体检总结与防蹭网变动 →'
                    : 'View Visual Checkup Summary →',
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildDevicesTab(bool isZh, int riskyDevicesCount) {
    final displayDevices = _filteredDevices;
    final newStrangerCount = _lastDiff?.newUntrustedIps.length ?? 0;
    final trustedCount = _devices.where((d) => d.isTrusted).length;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // Large / Shared Campus-Office Network Advisory Banner
        if (_hasCompletedScan &&
            !_isDemoMode &&
            ((_networkContext?.prefixLength ?? 24) < 22 ||
                _devices.length >= 25)) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.fairHoneyBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFE082)),
            ),
            child: Row(
              children: [
                const Icon(Icons.apartment_rounded,
                    size: 20, color: AppColors.warnAmber),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isZh
                        ? '检测到大型多人网络（/${_networkContext?.prefixLength ?? 24} 或 ${_devices.length} 台设备）：已安全限定在您所在的 /24 小网段。可直接按分类筛选或搜索端口号（如 554）。'
                        : 'Large shared network detected (/${_networkContext?.prefixLength ?? 24}, ${_devices.length} hosts): Safely capped to your local /24 segment. Use Category filter or search by port (e.g. 554).',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.deepMocha,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (_devices.isNotEmpty) ...[
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: isZh
                  ? '按设备名、IP、品牌、MAC 或端口号搜索...'
                  : 'Search by name, IP, brand, MAC, or port...',
              hintStyle: const TextStyle(
                  fontSize: 12.5, color: AppColors.accentCaramel),
              prefixIcon: const Icon(Icons.search_rounded,
                  size: 20, color: AppColors.primaryWarm),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded,
                          size: 18, color: AppColors.softBrown),
                      onPressed: () {
                        setState(() {
                          _searchController.clear();
                          _searchQuery = '';
                        });
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppColors.warmCream,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (val) => setState(() => _searchQuery = val.trim()),
          ),
          const SizedBox(height: 10),

          // Streamlined 5 High-Frequency Chips + Compact Category Popup Menu
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip(
                  isZh ? '全部 (${_devices.length})' : 'All (${_devices.length})',
                  DeviceFilter.all,
                ),
                const SizedBox(width: 6),
                _buildFilterChip(
                  isZh ? '待处理 ($riskyDevicesCount)' : 'Risky ($riskyDevicesCount)',
                  DeviceFilter.risky,
                ),
                if (newStrangerCount > 0) ...[
                  const SizedBox(width: 6),
                  _buildFilterChip(
                    isZh ? '新发现 ($newStrangerCount)' : 'New ($newStrangerCount)',
                    DeviceFilter.newStrangers,
                  ),
                ],
                if (trustedCount > 0) ...[
                  const SizedBox(width: 6),
                  _buildFilterChip(
                    isZh ? '已信任 ($trustedCount)' : 'Trusted ($trustedCount)',
                    DeviceFilter.trusted,
                  ),
                ],
                const SizedBox(width: 6),
                _buildFilterChip(
                  isZh
                      ? '很安全 (${_devices.length - riskyDevicesCount})'
                      : 'Safe (${_devices.length - riskyDevicesCount})',
                  DeviceFilter.clean,
                ),
                const SizedBox(width: 6),
                PopupMenuButton<DeviceFilter>(
                  initialValue: _isCategoryFilterActive ? _currentFilter : null,
                  onSelected: (f) => setState(() => _currentFilter = f),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: DeviceFilter.highRisk,
                      child: Text(isZh ? '高危设备 (Critical/High)' : 'High Risk'),
                    ),
                    PopupMenuItem(
                      value: DeviceFilter.openPorts,
                      child: Text(isZh ? '有开放端口' : 'Open Ports'),
                    ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: DeviceFilter.gateway,
                      child: Text(isZh ? '路由器 / 网关' : 'Routers'),
                    ),
                    PopupMenuItem(
                      value: DeviceFilter.cameras,
                      child: Text(isZh ? '智能摄像头' : 'Cameras'),
                    ),
                    PopupMenuItem(
                      value: DeviceFilter.phones,
                      child: Text(isZh ? '手机 / 平板' : 'Phones & Tablets'),
                    ),
                    PopupMenuItem(
                      value: DeviceFilter.computers,
                      child: Text(isZh ? '电脑 / 工作站' : 'Computers'),
                    ),
                    PopupMenuItem(
                      value: DeviceFilter.entertainment,
                      child: Text(isZh ? '电视 / 影音' : 'TV & Media'),
                    ),
                    PopupMenuItem(
                      value: DeviceFilter.printers,
                      child: Text(isZh ? '网络打印机' : 'Printers'),
                    ),
                    PopupMenuItem(
                      value: DeviceFilter.iot,
                      child: Text(isZh ? '智能家居 (IoT)' : 'Smart IoT'),
                    ),
                  ],
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      color: _isCategoryFilterActive
                          ? AppColors.primaryWarm
                          : AppColors.warmCream,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _categoryFilterLabel(_currentFilter, isZh),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: _isCategoryFilterActive
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: _isCategoryFilterActive
                                ? Colors.white
                                : AppColors.deepMocha,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          size: 18,
                          color: _isCategoryFilterActive
                              ? Colors.white
                              : AppColors.deepMocha,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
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
                  color: AppColors.deepMocha,
                ),
              ),
            ),
            if (_devices.isNotEmpty) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isZh ? '点击设备改名或修复' : 'Tap to label or fix',
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.softBrown),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),

        if (_devices.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 16),
            alignment: Alignment.center,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppColors.warmCream,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.wifi_find_rounded,
                      size: 40, color: AppColors.softBrown),
                ),
                const SizedBox(height: 14),
                Text(
                  isZh
                      ? '还没有扫描家里联网设备哦。'
                      : 'No devices scanned yet.',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.deepMocha,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isZh
                      ? '点下方按钮立即扫描当前 Wi-Fi（或在右上角设置里体验演示网络）。'
                      : 'Tap below to scan your Wi-Fi (or try Demo Mode in Settings).',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppColors.softBrown, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _selectedTab = 0);
                    _startNetworkScan();
                  },
                  icon: const Icon(Icons.radar_rounded, size: 18),
                  label: Text(isZh ? '立即扫描设备' : 'Scan Home Wi-Fi'),
                ),
              ],
            ),
          )
        else if (displayDevices.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28),
            alignment: Alignment.center,
            child: Column(
              children: [
                Text(
                  isZh
                      ? '没有匹配当前筛选条件的设备。'
                      : 'No devices match the current filter or search.',
                  style: const TextStyle(color: AppColors.softBrown),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _currentFilter = DeviceFilter.all;
                      _searchQuery = '';
                      _searchController.clear();
                    });
                  },
                  child: Text(isZh ? '显示全部设备' : 'Show All Devices'),
                ),
              ],
            ),
          )
        else
          ...displayDevices.map((device) => _buildDeviceTile(device, isZh)),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildProtectTab(bool isZh) {
    final watchdogOn = _settingsService.watchdogEnabled;
    final savedScanCount =
        _isDemoMode ? 2 : _historyService.history.length;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        Text(
          isZh ? '安全防护与体检工具' : 'Protection & Checkup Tools',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.deepMocha,
          ),
        ),
        const SizedBox(height: 10),
        if (_hasCompletedScan)
          _buildProtectCard(
            icon: Icons.summarize_outlined,
            iconColor: AppColors.primaryWarm,
            iconBg: AppColors.warmCream,
            title: isZh ? '可视化体检总结' : 'Visual Checkup Summary',
            subtitle: isZh
                ? '查看分类统计、高危优先修复与防蹭网新设备变动'
                : 'Device breakdown, priority fixes & new-stranger diff',
            onTap: _openScanSummary,
          ),
        _buildProtectCard(
          icon: Icons.history_rounded,
          iconColor: AppColors.primaryWarm,
          iconBg: AppColors.warmCream,
          title: isZh ? '扫描历史与网络对比' : 'Scan History & Compare',
          subtitle: savedScanCount > 0
              ? (isZh
                  ? '已保存 $savedScanCount 次成功扫描 • 点开查看详情或对比变动'
                  : '$savedScanCount saved scan(s) • Tap for details or compare diffs')
              : (isZh
                  ? '自动保存每次成功扫描，支持对比新增设备与端口变化'
                  : 'Saves every completed scan to compare network changes'),
          onTap: _openScanHistoryScreen,
        ),
        _buildProtectCard(
          icon: Icons.videocam_outlined,
          iconColor: AppColors.dangerRed,
          iconBg: AppColors.dangerRedBg,
          title: isZh ? '摄像头与居家隐私排查' : 'Camera Privacy Sniffer',
          subtitle: isZh
              ? '深度探测 RTSP / 海康 / 大华 / MJPEG 监控推流端口'
              : 'Probes RTSP, Hikvision, Dahua & MJPEG camera streams',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => HiddenCameraScreen(
                  currentDevices: _devices,
                  isDemoMode: _isDemoMode,
                ),
              ),
            );
          },
        ),
        _buildProtectCard(
          icon: Icons.psychology_outlined,
          iconColor: AppColors.primaryWarm,
          iconBg: AppColors.warmCream,
          title: isZh ? 'AI 设备异常行为检测' : 'AI Behavior Check',
          subtitle: isZh
              ? '端侧离线 AI 自动识别违背常规的后门端口与风险组合'
              : '100% offline AI flags unusual backdoor ports & risk patterns',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AnomalyDetectionScreen(
                  devices: _devices,
                  gatewayIp: _networkContext?.gatewayIp,
                  localIp: _networkContext?.localIp,
                  isDemoMode: _isDemoMode,
                  onDeviceUpdated: _handleDeviceUpdated,
                ),
              ),
            );
          },
        ),
        _buildProtectCard(
          icon: Icons.wifi_lock_rounded,
          iconColor: AppColors.safeGreen,
          iconBg: AppColors.safeGreenBg,
          title: isZh ? 'Wi-Fi 加密与信道体检' : 'Wi-Fi Encryption & Channels',
          subtitle: isZh
              ? '检查 WPA3/WPA2/WEP 加密强度与周边 2.4G/5G 信道拥挤'
              : 'Checks WPA3/WPA2/WEP encryption & nearby channel interference',
          onTap: _openWifiHealthScreen,
        ),
        _buildProtectCard(
          icon: Icons.qr_code_2_rounded,
          iconColor: AppColors.primaryWarm,
          iconBg: AppColors.warmCream,
          title: isZh ? '访客 Wi-Fi 一键二维码' : 'Guest Wi-Fi QR Card',
          subtitle: isZh
              ? '纯本地生成扫码连网卡，安全隔离亲友与智能家电'
              : 'Offline scannable Wi-Fi QR card to isolate guests & IoT',
          onTap: _openGuestWifiQrScreen,
        ),
        _buildProtectCard(
          icon: Icons.dns_outlined,
          iconColor: AppColors.goodSage,
          iconBg: AppColors.goodSageBg,
          title: isZh ? '路由器 HTTPS 与 DNS 自检' : 'Gateway & DNS Self-Check',
          subtitle: isZh
              ? '检查路由器后台是否加密及是否存在恶意 DNS 劫持'
              : 'Verifies router HTTPS portal & checks for DNS hijacking',
          onTap: _openGatewaySecuritySheet,
        ),
        // Inline Background Watchdog Switch Card
        Card(
          elevation: 0.6,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color:
                  watchdogOn ? const Color(0xFF95D5B2) : AppColors.borderWarm,
            ),
          ),
          child: SwitchListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            secondary: CircleAvatar(
              backgroundColor:
                  watchdogOn ? AppColors.safeGreenBg : AppColors.warmCream,
              child: Icon(
                watchdogOn
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_outlined,
                color: watchdogOn ? AppColors.safeGreen : AppColors.primaryWarm,
                size: 20,
              ),
            ),
            title: Text(
              watchdogOn
                  ? (isZh ? '定时防蹭网守护：已开启' : 'Watchdog: ON')
                  : (isZh ? '定时防蹭网守护：已关闭' : 'Watchdog: OFF'),
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.deepMocha),
            ),
            subtitle: Text(
              isZh
                  ? '每 6 小时静默巡检自家 Wi-Fi，发现新陌生设备立即通知'
                  : 'Quiet background Wi-Fi check every 6h for unfamiliar guests',
              style: const TextStyle(fontSize: 11.5, color: AppColors.softBrown),
            ),
            value: watchdogOn,
            activeColor: AppColors.safeGreen,
            onChanged: (_) => _toggleBackgroundWatchdog(),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isZh ? '报告与安全科普' : 'Reports & Security Guide',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.deepMocha,
          ),
        ),
        const SizedBox(height: 8),
        _buildProtectCard(
          icon: Icons.description_outlined,
          iconColor: AppColors.primaryWarm,
          iconBg: AppColors.warmCream,
          title: isZh ? '导出家庭安全体检报告' : 'Export Security Audit Report',
          subtitle: isZh
              ? '支持中/英 Markdown、HTML、JSON、CSV 及脱敏分享模式'
              : 'Bilingual Markdown, HTML, JSON & CSV with Privacy Mode',
          onTap: _exportAuditReport,
        ),
        _buildProtectCard(
          icon: Icons.lightbulb_outline,
          iconColor: AppColors.fairHoney,
          iconBg: AppColors.fairHoneyBg,
          title: isZh ? '家庭防黑小贴士' : 'Home Security Tips',
          subtitle: isZh
              ? '简单易懂的路由器密码、访客网与智能家电防护指南'
              : 'Plain-language Wi-Fi password, Guest Wi-Fi & IoT guide',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SecurityTipsScreen()),
            );
          },
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildProtectCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0.6,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.borderWarm),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: iconBg,
          child: Icon(icon, color: iconColor, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.deepMocha,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
              fontSize: 11.5, color: AppColors.softBrown, height: 1.3),
        ),
        trailing: const Icon(Icons.chevron_right_rounded,
            color: AppColors.softBrown),
        onTap: onTap,
      ),
    );
  }

  Widget _buildScanProgressCard(bool isZh) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderWarm),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: _scanProgress.clamp(0.0, 1.0)),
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isZh
                          ? '步骤 $_scanStageIndex/$_scanTotalStages'
                          : 'Step $_scanStageIndex/$_scanTotalStages',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryWarm,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _scanStageLabel.isNotEmpty
                          ? _scanStageLabel
                          : (isZh ? '正在体检家庭 Wi-Fi' : 'Checking Home Wi-Fi'),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.deepMocha,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$pct%',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryWarm,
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
                      const Positioned.fill(
                        child: ColoredBox(color: Color(0xFFEFEBE9)),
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
                                  AppColors.softBrown,
                                  AppColors.primaryWarm,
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
                          size: 13.5, color: AppColors.softBrown),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: ScannerService.formatEta(_scanEtaSec,
                                    isZh: isZh),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.deepMocha,
                                ),
                              ),
                              if (_scanElapsedSec > 0)
                                TextSpan(
                                  text: isZh
                                      ? '（已用 ${_scanElapsedSec}s）'
                                      : ' (${_scanElapsedSec}s)',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600),
                                ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.devices_rounded,
                          size: 13.5, color: AppColors.safeGreen),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          isZh
                              ? '已发现 $_scanFoundCount 台设备'
                              : '$_scanFoundCount devices found',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.safeGreen,
                          ),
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
                style:
                    const TextStyle(fontSize: 11, color: AppColors.softBrown),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDeviceTile(DiscoveredDevice device, bool isZh) {
    final isNew =
        _lastDiff != null && _lastDiff!.newUntrustedIps.contains(device.ip);
    final showInlineLabel =
        device.customAlias == null && device.hostname.contains('(.');
    final hasMetaChips = isNew || device.isTrusted || showInlineLabel;

    return Card(
      elevation: 0.6,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: device.hasIssues
              ? AppColors.warnAmberBg
              : AppColors.safeGreenBg,
          child: Icon(
            device.category.icon,
            color: device.hasIssues ? AppColors.warnAmber : AppColors.safeGreen,
            size: 22,
          ),
        ),
        title: Text(
          device.displayName,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppColors.deepMocha,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (device.vendor != 'Wi-Fi Connected Device' &&
                      device.vendor != 'Router / Network Gateway')
                  ? '${device.ip} • ${device.categoryLocalizedName(isZh)} • ${device.vendor}'
                  : '${device.ip} • ${device.categoryLocalizedName(isZh)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
            ),
            if (hasMetaChips) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (isNew)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.dangerRedBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFEF9A9A)),
                      ),
                      child: Text(
                        isZh ? '新接入' : 'NEW',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.dangerRed,
                        ),
                      ),
                    ),
                  if (device.isTrusted)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.safeGreenBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isZh ? '自家' : 'TRUSTED',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.safeGreen,
                        ),
                      ),
                    ),
                  if (showInlineLabel)
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _quickRenameDevice(device, isZh),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.outlineWarm),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.edit_outlined,
                                size: 11, color: AppColors.primaryWarm),
                            const SizedBox(width: 3),
                            Text(
                              isZh ? '备注' : 'Label',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryWarm,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
        trailing: device.hasIssues
            ? Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.dangerRedBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFEF9A9A)),
                ),
                child: Text(
                  isZh
                      ? '${device.vulnerabilities.length} 项建议'
                      : '${device.vulnerabilities.length} Fix${device.vulnerabilities.length > 1 ? 'es' : ''}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.dangerRed,
                  ),
                ),
              )
            : const Icon(Icons.check_circle_outline,
                color: AppColors.safeGreen, size: 20),
        onTap: () => _openDeviceDetail(device),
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
          color: isSelected ? Colors.white : AppColors.deepMocha,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.primaryWarm,
      backgroundColor: AppColors.warmCream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      side: BorderSide.none,
      onSelected: (selected) {
        if (selected) {
          setState(() => _currentFilter = filter);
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
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.warmCream,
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
                    color: AppColors.deepMocha,
                  ),
                ),
                Text(
                  label,
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.softBrown),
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

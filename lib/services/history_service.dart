import 'dart:convert';
import 'dart:io';

class AuditHistoryEntry {
  final int score;
  final DateTime timestamp;
  final int totalDevices;
  final int riskyDevices;
  final String wifiSsid;

  const AuditHistoryEntry({
    required this.score,
    required this.timestamp,
    required this.totalDevices,
    required this.riskyDevices,
    required this.wifiSsid,
  });

  Map<String, dynamic> toJson() => {
        'score': score,
        'timestamp': timestamp.toIso8601String(),
        'totalDevices': totalDevices,
        'riskyDevices': riskyDevices,
        'wifiSsid': wifiSsid,
      };

  factory AuditHistoryEntry.fromJson(Map<String, dynamic> json) =>
      AuditHistoryEntry(
        score: json['score'] as int,
        timestamp: DateTime.parse(json['timestamp'] as String),
        totalDevices: json['totalDevices'] as int,
        riskyDevices: json['riskyDevices'] as int,
        wifiSsid: json['wifiSsid'] as String? ?? 'Home Wi-Fi',
      );
}

class HistoryService {
  static final HistoryService _instance = HistoryService._internal();
  factory HistoryService() => _instance;
  HistoryService._internal() {
    _loadFromDisk();
  }

  final List<AuditHistoryEntry> _history = [];
  final Map<String, String> _customAliases = {};
  final Set<String> _trustedIps = {};
  final Map<String, Set<int>> _completedSteps = {};

  List<AuditHistoryEntry> get history => List.unmodifiable(_history);

  AuditHistoryEntry? get lastAudit =>
      _history.isNotEmpty ? _history.last : null;

  AuditHistoryEntry? get previousAudit =>
      _history.length >= 2 ? _history[_history.length - 2] : null;

  void recordAudit({
    required int score,
    required int totalDevices,
    required int riskyDevices,
    required String wifiSsid,
  }) {
    _history.add(AuditHistoryEntry(
      score: score,
      timestamp: DateTime.now(),
      totalDevices: totalDevices,
      riskyDevices: riskyDevices,
      wifiSsid: wifiSsid,
    ));
    if (_history.length > 50) {
      _history.removeRange(0, _history.length - 50);
    }
    _saveToDisk();
  }

  void setCustomAlias(String ip, String alias) {
    if (alias.trim().isEmpty) {
      _customAliases.remove(ip);
    } else {
      _customAliases[ip] = alias.trim();
    }
    _saveToDisk();
  }

  String? getCustomAlias(String ip) => _customAliases[ip];

  void toggleDeviceTrust(String ip, bool isTrusted) {
    if (isTrusted) {
      _trustedIps.add(ip);
    } else {
      _trustedIps.remove(ip);
    }
    _saveToDisk();
  }

  void setDeviceTrusted(String ip, bool isTrusted) =>
      toggleDeviceTrust(ip, isTrusted);

  bool isDeviceTrusted(String ip) => _trustedIps.contains(ip);

  // Persistent interactive checklist progress per (deviceIp, vulnId)
  String _stepKey(String ip, String vulnId) => '$ip|$vulnId';

  Set<int> getCompletedSteps(String? ip, String vulnId) {
    if (ip == null || ip.isEmpty) return <int>{};
    return Set<int>.from(_completedSteps[_stepKey(ip, vulnId)] ?? const <int>{});
  }

  void toggleFixStep(String? ip, String vulnId, int stepIndex) {
    if (ip == null || ip.isEmpty) return;
    final key = _stepKey(ip, vulnId);
    final current = _completedSteps.putIfAbsent(key, () => <int>{});
    if (current.contains(stepIndex)) {
      current.remove(stepIndex);
    } else {
      current.add(stepIndex);
    }
    _saveToDisk();
  }

  bool isVulnerabilityChecklistComplete(
      String? ip, String vulnId, int totalSteps) {
    if (ip == null || ip.isEmpty || totalSteps <= 0) return false;
    final done = _completedSteps[_stepKey(ip, vulnId)];
    return done != null && done.length >= totalSteps;
  }

  void clearCompletedStepsForDevice(String ip) {
    _completedSteps.removeWhere((k, _) => k.startsWith('$ip|'));
    _saveToDisk();
  }

  File _resolveStorageFile() {
    try {
      final parent = Directory.systemTemp.parent;
      final filesDir = Directory('${parent.path}${Platform.pathSeparator}files');
      if (filesDir.existsSync()) {
        return File('${filesDir.path}${Platform.pathSeparator}guardian_history.json');
      }
    } catch (_) {}
    return File('${Directory.systemTemp.path}${Platform.pathSeparator}guardian_history.json');
  }

  void _loadFromDisk() {
    try {
      final file = _resolveStorageFile();
      if (!file.existsSync()) return;
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

      final histList = data['history'] as List<dynamic>? ?? [];
      _history
        ..clear()
        ..addAll(histList
            .map((e) => AuditHistoryEntry.fromJson(e as Map<String, dynamic>)));

      final aliases = data['aliases'] as Map<String, dynamic>? ?? {};
      _customAliases
        ..clear()
        ..addAll(aliases.map((k, v) => MapEntry(k, v.toString())));

      final trusted = data['trusted'] as List<dynamic>? ?? [];
      _trustedIps
        ..clear()
        ..addAll(trusted.map((e) => e.toString()));

      final steps = data['completedSteps'] as Map<String, dynamic>? ?? {};
      _completedSteps.clear();
      steps.forEach((k, v) {
        if (v is List) {
          _completedSteps[k] =
              v.map((item) => int.tryParse(item.toString())).whereType<int>().toSet();
        }
      });
    } catch (_) {}
  }

  void _saveToDisk() {
    try {
      final file = _resolveStorageFile();
      final stepsJson = <String, List<int>>{};
      _completedSteps.forEach((k, v) {
        if (v.isNotEmpty) stepsJson[k] = v.toList()..sort();
      });

      file.writeAsStringSync(jsonEncode({
        'history': _history.map((e) => e.toJson()).toList(),
        'aliases': _customAliases,
        'trusted': _trustedIps.toList(),
        'completedSteps': stepsJson,
      }));
    } catch (_) {}
  }
}

import 'dart:convert';
import '../models/device_model.dart';
import 'app_settings_service.dart';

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

class KnownDeviceSnapshot {
  final String ip;
  final String displayName;
  final List<int> insecurePorts;
  final DateTime lastSeen;

  const KnownDeviceSnapshot({
    required this.ip,
    required this.displayName,
    required this.insecurePorts,
    required this.lastSeen,
  });

  Map<String, dynamic> toJson() => {
        'ip': ip,
        'displayName': displayName,
        'insecurePorts': insecurePorts,
        'lastSeen': lastSeen.toIso8601String(),
      };

  factory KnownDeviceSnapshot.fromJson(Map<String, dynamic> json) =>
      KnownDeviceSnapshot(
        ip: json['ip'] as String,
        displayName: json['displayName'] as String? ?? 'Device',
        insecurePorts: (json['insecurePorts'] as List<dynamic>? ?? const [])
            .map((e) => int.tryParse(e.toString()))
            .whereType<int>()
            .toList(),
        lastSeen: DateTime.tryParse(json['lastSeen']?.toString() ?? '') ??
            DateTime.now(),
      );
}

/// Anti-piggybacking diff between the current Wi-Fi scan and the saved home device baseline
class ScanDiffResult {
  final bool isFirstBaseline;
  final Set<String> newUntrustedIps;
  final List<String> offlineDeviceNames;
  final List<String> newlyExposedPortAlerts;

  const ScanDiffResult({
    required this.isFirstBaseline,
    required this.newUntrustedIps,
    required this.offlineDeviceNames,
    required this.newlyExposedPortAlerts,
  });

  bool get hasNewStrangers => newUntrustedIps.isNotEmpty;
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
  final Map<String, KnownDeviceSnapshot> _knownBaseline = {};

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

  /// Compares current scan against saved home baseline to flag newly joined strangers & newly opened risky ports
  ScanDiffResult evaluateAndUpdateBaseline(
    List<DiscoveredDevice> currentDevices, {
    bool persistUpdate = true,
  }) {
    final isFirst = _knownBaseline.isEmpty;
    final currentIps = currentDevices.map((d) => d.ip).toSet();
    final newUntrusted = <String>{};
    final offlineNames = <String>[];
    final portAlerts = <String>[];

    if (!isFirst) {
      for (final dev in currentDevices) {
        final prev = _knownBaseline[dev.ip];
        if (prev == null && !dev.isTrusted && !_trustedIps.contains(dev.ip)) {
          newUntrusted.add(dev.ip);
        } else if (prev != null) {
          final currentInsecure =
              dev.openPorts.where((p) => !p.isSecure).map((p) => p.port).toSet();
          final newlyOpened = currentInsecure.difference(prev.insecurePorts.toSet());
          if (newlyOpened.isNotEmpty) {
            portAlerts.add(
              '${dev.displayName} (${dev.ip}): +port ${newlyOpened.join(', ')}',
            );
          }
        }
      }

      for (final entry in _knownBaseline.values) {
        if (!currentIps.contains(entry.ip)) {
          offlineNames.add('${entry.displayName} (${entry.ip})');
        }
      }
    }

    if (persistUpdate && currentDevices.isNotEmpty) {
      final now = DateTime.now();
      for (final dev in currentDevices) {
        _knownBaseline[dev.ip] = KnownDeviceSnapshot(
          ip: dev.ip,
          displayName: dev.displayName,
          insecurePorts:
              dev.openPorts.where((p) => !p.isSecure).map((p) => p.port).toList(),
          lastSeen: now,
        );
      }
      _saveToDisk();
    }

    return ScanDiffResult(
      isFirstBaseline: isFirst,
      newUntrustedIps: newUntrusted,
      offlineDeviceNames: offlineNames,
      newlyExposedPortAlerts: portAlerts,
    );
  }

  void trustAllDevices(List<DiscoveredDevice> devices) {
    final now = DateTime.now();
    for (final dev in devices) {
      _trustedIps.add(dev.ip);
      _knownBaseline[dev.ip] = KnownDeviceSnapshot(
        ip: dev.ip,
        displayName: dev.displayName,
        insecurePorts:
            dev.openPorts.where((p) => !p.isSecure).map((p) => p.port).toList(),
        lastSeen: now,
      );
    }
    _saveToDisk();
  }

  void resetBaselineForTesting() {
    _knownBaseline.clear();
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

  void setDeviceTrusted(String ip, bool isTrusted) {
    if (isTrusted) {
      _trustedIps.add(ip);
    } else {
      _trustedIps.remove(ip);
    }
    _saveToDisk();
  }

  bool isDeviceTrusted(String ip) => _trustedIps.contains(ip);

  String _stepKey(String ip, String vulnId) => '$ip|$vulnId';

  Set<int> getCompletedSteps(String? ip, String vulnId) {
    if (ip == null || ip.isEmpty) return <int>{};
    return Set<int>.from(_completedSteps[_stepKey(ip, vulnId)] ?? const <int>{});
  }

  void toggleFixStep(String? ip, String vulnId, int stepIndex) {
    if (ip == null || ip.isEmpty) return;
    final current = _completedSteps.putIfAbsent(_stepKey(ip, vulnId), () => <int>{});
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

  void _loadFromDisk() {
    try {
      final file = resolveAppStorageFile('guardian_history.json');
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
          _completedSteps[k] = v
              .map((item) => int.tryParse(item.toString()))
              .whereType<int>()
              .toSet();
        }
      });

      final baseline = data['knownBaseline'] as Map<String, dynamic>? ?? {};
      _knownBaseline.clear();
      baseline.forEach((k, v) {
        if (v is Map<String, dynamic>) {
          _knownBaseline[k] = KnownDeviceSnapshot.fromJson(v);
        }
      });
    } catch (_) {}
  }

  void _saveToDisk() {
    try {
      final file = resolveAppStorageFile('guardian_history.json');
      final stepsJson = <String, List<int>>{};
      _completedSteps.forEach((k, v) {
        if (v.isNotEmpty) stepsJson[k] = v.toList()..sort();
      });
      final baselineJson = <String, dynamic>{};
      _knownBaseline.forEach((k, v) {
        baselineJson[k] = v.toJson();
      });

      file.writeAsStringSync(jsonEncode({
        'history': _history.map((e) => e.toJson()).toList(),
        'aliases': _customAliases,
        'trusted': _trustedIps.toList(),
        'completedSteps': stepsJson,
        'knownBaseline': baselineJson,
      }));
    } catch (_) {}
  }
}

import 'dart:convert';
import 'dart:io';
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
        score: (json['score'] as num?)?.toInt() ?? 100,
        timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
            DateTime.now(),
        totalDevices: (json['totalDevices'] as num?)?.toInt() ?? 0,
        riskyDevices: (json['riskyDevices'] as num?)?.toInt() ?? 0,
        wifiSsid: json['wifiSsid']?.toString() ?? 'Home Wi-Fi',
      );
}

class KnownDeviceSnapshot {
  final String ip;
  final String displayName;
  final List<int> insecurePorts;
  final DateTime lastSeen;
  final String? macAddress;

  const KnownDeviceSnapshot({
    required this.ip,
    required this.displayName,
    required this.insecurePorts,
    required this.lastSeen,
    this.macAddress,
  });

  Map<String, dynamic> toJson() => {
        'ip': ip,
        'displayName': displayName,
        'insecurePorts': insecurePorts,
        'lastSeen': lastSeen.toIso8601String(),
        if (macAddress != null && macAddress!.isNotEmpty) 'macAddress': macAddress,
      };

  factory KnownDeviceSnapshot.fromJson(Map<String, dynamic> json) =>
      KnownDeviceSnapshot(
        ip: json['ip']?.toString() ?? '',
        displayName: json['displayName']?.toString() ?? 'Device',
        insecurePorts: (json['insecurePorts'] as List<dynamic>? ?? const [])
            .map((e) => int.tryParse(e.toString()))
            .whereType<int>()
            .toList(),
        lastSeen: DateTime.tryParse(json['lastSeen']?.toString() ?? '') ??
            DateTime.now(),
        macAddress: json['macAddress']?.toString(),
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
  final Map<String, Set<int>> _demoCompletedSteps = {};
  final Map<String, KnownDeviceSnapshot> _knownBaseline = {};

  /// Only explicitly trusted or already-baselined IPs (never untrusted NEW strangers).
  Set<String> get knownSafeIps => {..._trustedIps, ..._knownBaseline.keys};

  void clearDemoState() {
    _demoCompletedSteps.clear();
  }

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
        final isExplicitlyTrusted = dev.isTrusted || _trustedIps.contains(dev.ip);
        final macChanged = prev != null &&
            prev.macAddress != null &&
            prev.macAddress!.isNotEmpty &&
            dev.macAddress != null &&
            dev.macAddress!.isNotEmpty &&
            prev.macAddress!.toUpperCase() != dev.macAddress!.toUpperCase();

        if (macChanged || (prev == null && !isExplicitlyTrusted)) {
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
        // Never auto-promote untrusted strangers into the permanent home baseline
        if (newUntrusted.contains(dev.ip)) continue;
        _knownBaseline[dev.ip] = KnownDeviceSnapshot(
          ip: dev.ip,
          displayName: dev.displayName,
          insecurePorts:
              dev.openPorts.where((p) => !p.isSecure).map((p) => p.port).toList(),
          lastSeen: now,
          macAddress: dev.macAddress ?? _knownBaseline[dev.ip]?.macAddress,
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
        macAddress: dev.macAddress ?? _knownBaseline[dev.ip]?.macAddress,
      );
    }
    _saveToDisk();
  }

  void resetBaselineForTesting() {
    _knownBaseline.clear();
  }

  void setCustomAlias(String ip, String alias) {
    final clean = alias.trim();
    if (clean.isEmpty) {
      _customAliases.remove(ip);
    } else {
      _customAliases[ip] = clean.length > 48 ? clean.substring(0, 48) : clean;
    }
    _saveToDisk();
  }

  String? getCustomAlias(String ip) => _customAliases[ip];

  void setDeviceTrusted(String ip, bool isTrusted, {String? macAddress}) {
    if (isTrusted) {
      _trustedIps.add(ip);
      final prev = _knownBaseline[ip];
      if (prev != null && macAddress != null && macAddress.isNotEmpty) {
        _knownBaseline[ip] = KnownDeviceSnapshot(
          ip: prev.ip,
          displayName: prev.displayName,
          insecurePorts: prev.insecurePorts,
          lastSeen: DateTime.now(),
          macAddress: macAddress,
        );
      }
    } else {
      _trustedIps.remove(ip);
      _knownBaseline.remove(ip);
    }
    _saveToDisk();
  }

  bool isDeviceTrusted(String ip) => _trustedIps.contains(ip);

  String _stepKey(String ip, String vulnId) => '$ip|$vulnId';

  Set<int> getCompletedSteps(String? ip, String vulnId, {bool isDemo = false}) {
    if (ip == null || ip.isEmpty) return <int>{};
    final store = isDemo ? _demoCompletedSteps : _completedSteps;
    return Set<int>.from(store[_stepKey(ip, vulnId)] ?? const <int>{});
  }

  void toggleFixStep(String? ip, String vulnId, int stepIndex,
      {bool isDemo = false}) {
    if (ip == null || ip.isEmpty || stepIndex < 0) return;
    final store = isDemo ? _demoCompletedSteps : _completedSteps;
    final current = store.putIfAbsent(_stepKey(ip, vulnId), () => <int>{});
    if (current.contains(stepIndex)) {
      current.remove(stepIndex);
    } else {
      current.add(stepIndex);
    }
    if (!isDemo) {
      _saveToDisk();
    }
  }

  bool isVulnerabilityChecklistComplete(
      String? ip, String vulnId, int totalSteps,
      {bool isDemo = false}) {
    if (ip == null || ip.isEmpty || totalSteps <= 0) return false;
    final store = isDemo ? _demoCompletedSteps : _completedSteps;
    final done = store[_stepKey(ip, vulnId)];
    if (done == null) return false;
    for (int i = 0; i < totalSteps; i++) {
      if (!done.contains(i)) return false;
    }
    return true;
  }

  void _loadFromDisk() {
    try {
      final file = resolveAppStorageFile('guardian_history.json');
      if (!file.existsSync()) return;
      final data = jsonDecode(file.readAsStringSync());
      if (data is! Map<String, dynamic>) return;

      try {
        final histList = data['history'] as List<dynamic>? ?? [];
        _history.clear();
        for (final e in histList) {
          if (e is Map<String, dynamic>) {
            try {
              _history.add(AuditHistoryEntry.fromJson(e));
            } catch (_) {}
          }
        }
      } catch (_) {}

      try {
        final aliases = data['aliases'] as Map<String, dynamic>? ?? {};
        _customAliases
          ..clear()
          ..addAll(aliases.map((k, v) => MapEntry(k, v.toString())));
      } catch (_) {}

      try {
        final trusted = data['trusted'] as List<dynamic>? ?? [];
        _trustedIps
          ..clear()
          ..addAll(trusted.map((e) => e.toString()));
      } catch (_) {}

      try {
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
      } catch (_) {}

      try {
        final baseline = data['knownBaseline'] as Map<String, dynamic>? ?? {};
        _knownBaseline.clear();
        baseline.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            try {
              final snap = KnownDeviceSnapshot.fromJson(v);
              if (snap.ip.isNotEmpty) _knownBaseline[k] = snap;
            } catch (_) {}
          }
        });
      } catch (_) {}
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

      final payload = jsonEncode({
        'history': _history.map((e) => e.toJson()).toList(),
        'aliases': _customAliases,
        'trusted': _trustedIps.toList(),
        'completedSteps': stepsJson,
        'knownBaseline': baselineJson,
      });
      final tmp = File('${file.path}.tmp');
      tmp.writeAsStringSync(payload, flush: true);
      tmp.renameSync(file.path);
    } catch (_) {}
  }
}

import 'dart:async';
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

class _NetworkBucket {
  final Map<String, String> customAliases = {};
  final Set<String> trustedIps = {};
  final Map<String, Set<int>> completedSteps = {};
  final Map<String, KnownDeviceSnapshot> knownBaseline = {};

  bool get isEmpty =>
      customAliases.isEmpty &&
      trustedIps.isEmpty &&
      completedSteps.isEmpty &&
      knownBaseline.isEmpty;

  Map<String, dynamic> toJson() {
    final stepsJson = <String, List<int>>{};
    completedSteps.forEach((k, v) {
      if (v.isNotEmpty) stepsJson[k] = v.toList()..sort();
    });
    final baselineJson = <String, dynamic>{};
    knownBaseline.forEach((k, v) {
      baselineJson[k] = v.toJson();
    });
    return {
      'aliases': customAliases,
      'trusted': trustedIps.toList(),
      'completedSteps': stepsJson,
      'knownBaseline': baselineJson,
    };
  }

  static _NetworkBucket fromJson(Map<String, dynamic> data) {
    final bucket = _NetworkBucket();
    try {
      final aliases = data['aliases'];
      if (aliases is Map) {
        aliases.forEach((k, v) {
          bucket.customAliases[k.toString()] = v.toString();
        });
      }
    } catch (_) {}

    try {
      final trusted = data['trusted'];
      if (trusted is List) {
        bucket.trustedIps.addAll(trusted.map((e) => e.toString()));
      }
    } catch (_) {}

    try {
      final steps = data['completedSteps'];
      if (steps is Map) {
        steps.forEach((k, v) {
          if (v is List) {
            bucket.completedSteps[k.toString()] = v
                .map((item) => int.tryParse(item.toString()))
                .whereType<int>()
                .toSet();
          }
        });
      }
    } catch (_) {}

    try {
      final baseline = data['knownBaseline'];
      if (baseline is Map) {
        baseline.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            try {
              final snap = KnownDeviceSnapshot.fromJson(v);
              if (snap.ip.isNotEmpty) bucket.knownBaseline[k.toString()] = snap;
            } catch (_) {}
          }
        });
      }
    } catch (_) {}

    return bucket;
  }
}

class HistoryService {
  static final HistoryService _instance = HistoryService._internal();
  factory HistoryService() => _instance;
  HistoryService._internal() {
    _loadFromDisk();
  }

  static const String _storageFile = 'guardian_history.json';
  static const String _defaultBucketKey = 'default';

  final List<AuditHistoryEntry> _history = [];
  final Map<String, _NetworkBucket> _buckets = {};
  final Map<String, Set<int>> _demoCompletedSteps = {};
  String _activeNetworkKey = _defaultBucketKey;

  String get activeNetworkKey => _activeNetworkKey;

  _NetworkBucket get _bucket =>
      _buckets.putIfAbsent(_activeNetworkKey, () => _NetworkBucket());

  /// Switches active isolation bucket (e.g. "home-5g|192.168.0.0/24") so hotel/office
  /// networks sharing 192.168.1.0/24 never inherit or corrupt your home whitelist & aliases.
  void setActiveNetworkKey(String networkKey) {
    final clean = networkKey.trim().toLowerCase();
    final nextKey = clean.isEmpty ? _defaultBucketKey : clean;
    if (nextKey == _activeNetworkKey) return;

    // Seamless v1 -> v2 upgrade: if only a legacy 'default' bucket exists, carry it
    // into the first real Wi-Fi network activated after upgrade.
    if (nextKey != _defaultBucketKey &&
        _buckets.length == 1 &&
        _buckets.containsKey(_defaultBucketKey) &&
        !_buckets[_defaultBucketKey]!.isEmpty) {
      _buckets[nextKey] = _buckets.remove(_defaultBucketKey)!;
      _activeNetworkKey = nextKey;
      _saveToDisk();
      return;
    }

    _activeNetworkKey = nextKey;
    _buckets.putIfAbsent(nextKey, () => _NetworkBucket());
  }

  /// Only explicitly trusted or already-baselined IPs in the active network (never untrusted NEW strangers).
  Set<String> get knownSafeIps =>
      {..._bucket.trustedIps, ..._bucket.knownBaseline.keys};

  void clearDemoState() {
    _demoCompletedSteps.clear();
  }

  void reloadFromDisk() {
    _loadFromDisk();
  }

  Future<void> flushForTesting() => AppStoragePaths.flush(_storageFile);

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

  /// Compares current scan against saved active-network baseline to flag strangers & newly opened risky ports
  ScanDiffResult evaluateAndUpdateBaseline(
    List<DiscoveredDevice> currentDevices, {
    bool persistUpdate = true,
  }) {
    final bucket = _bucket;
    final isFirst = bucket.knownBaseline.isEmpty;
    final currentIps = currentDevices.map((d) => d.ip).toSet();
    final newUntrusted = <String>{};
    final offlineNames = <String>[];
    final portAlerts = <String>[];

    if (!isFirst) {
      for (final dev in currentDevices) {
        final prev = bucket.knownBaseline[dev.ip];
        final isExplicitlyTrusted =
            dev.isTrusted || bucket.trustedIps.contains(dev.ip);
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

      for (final entry in bucket.knownBaseline.values) {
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
        bucket.knownBaseline[dev.ip] = KnownDeviceSnapshot(
          ip: dev.ip,
          displayName: dev.displayName,
          insecurePorts:
              dev.openPorts.where((p) => !p.isSecure).map((p) => p.port).toList(),
          lastSeen: now,
          macAddress: dev.macAddress ?? bucket.knownBaseline[dev.ip]?.macAddress,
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
    final bucket = _bucket;
    final now = DateTime.now();
    for (final dev in devices) {
      bucket.trustedIps.add(dev.ip);
      bucket.knownBaseline[dev.ip] = KnownDeviceSnapshot(
        ip: dev.ip,
        displayName: dev.displayName,
        insecurePorts:
            dev.openPorts.where((p) => !p.isSecure).map((p) => p.port).toList(),
        lastSeen: now,
        macAddress: dev.macAddress ?? bucket.knownBaseline[dev.ip]?.macAddress,
      );
    }
    _saveToDisk();
  }

  void resetBaselineForTesting({bool resetAllBuckets = false}) {
    if (resetAllBuckets) {
      _buckets.clear();
      _history.clear();
      _demoCompletedSteps.clear();
      _activeNetworkKey = _defaultBucketKey;
    } else {
      _bucket.knownBaseline.clear();
    }
  }

  void setCustomAlias(String ip, String alias) {
    final clean = alias.trim();
    if (clean.isEmpty) {
      _bucket.customAliases.remove(ip);
    } else {
      _bucket.customAliases[ip] =
          clean.length > 48 ? clean.substring(0, 48) : clean;
    }
    _saveToDisk();
  }

  String? getCustomAlias(String ip) => _bucket.customAliases[ip];

  void setDeviceTrusted(String ip, bool isTrusted, {String? macAddress}) {
    final bucket = _bucket;
    if (isTrusted) {
      bucket.trustedIps.add(ip);
      final prev = bucket.knownBaseline[ip];
      if (prev != null && macAddress != null && macAddress.isNotEmpty) {
        bucket.knownBaseline[ip] = KnownDeviceSnapshot(
          ip: prev.ip,
          displayName: prev.displayName,
          insecurePorts: prev.insecurePorts,
          lastSeen: DateTime.now(),
          macAddress: macAddress,
        );
      }
    } else {
      bucket.trustedIps.remove(ip);
      bucket.knownBaseline.remove(ip);
    }
    _saveToDisk();
  }

  bool isDeviceTrusted(String ip) => _bucket.trustedIps.contains(ip);

  String _stepKey(String ip, String vulnId) => '$ip|$vulnId';

  Set<int> getCompletedSteps(String? ip, String vulnId, {bool isDemo = false}) {
    if (ip == null || ip.isEmpty) return <int>{};
    final store = isDemo ? _demoCompletedSteps : _bucket.completedSteps;
    return Set<int>.from(store[_stepKey(ip, vulnId)] ?? const <int>{});
  }

  void toggleFixStep(String? ip, String vulnId, int stepIndex,
      {bool isDemo = false}) {
    if (ip == null || ip.isEmpty || stepIndex < 0) return;
    final store = isDemo ? _demoCompletedSteps : _bucket.completedSteps;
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
    final store = isDemo ? _demoCompletedSteps : _bucket.completedSteps;
    final done = store[_stepKey(ip, vulnId)];
    if (done == null) return false;
    for (int i = 0; i < totalSteps; i++) {
      if (!done.contains(i)) return false;
    }
    return true;
  }

  void _loadFromDisk() {
    _history.clear();
    _buckets.clear();
    try {
      final file = AppStoragePaths.fileFor(_storageFile);
      if (!file.existsSync()) return;
      final data = jsonDecode(file.readAsStringSync());
      if (data is! Map<String, dynamic>) return;

      try {
        final histList = data['history'] as List<dynamic>? ?? [];
        for (final e in histList) {
          if (e is Map<String, dynamic>) {
            try {
              _history.add(AuditHistoryEntry.fromJson(e));
            } catch (_) {}
          }
        }
      } catch (_) {}

      final rawBuckets = data['buckets'];
      if (rawBuckets is Map) {
        rawBuckets.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            _buckets[k.toString()] = _NetworkBucket.fromJson(v);
          }
        });
      } else {
        // Legacy v1 flat schema -> load cleanly into default bucket
        final legacy = _NetworkBucket.fromJson(data);
        if (!legacy.isEmpty) {
          _buckets[_defaultBucketKey] = legacy;
        }
      }
    } catch (_) {
      // Corrupt/truncated history JSON resets cleanly in memory instead of crashing
      _history.clear();
      _buckets.clear();
    }
  }

  void _saveToDisk() {
    final bucketsJson = <String, dynamic>{};
    _buckets.forEach((k, v) {
      if (!v.isEmpty) bucketsJson[k] = v.toJson();
    });

    final payload = jsonEncode({
      'schemaVersion': 2,
      'history': _history.map((e) => e.toJson()).toList(),
      'buckets': bucketsJson,
    });
    unawaited(AppStoragePaths.writeJsonAtomic(_storageFile, payload));
  }
}

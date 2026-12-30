import 'dart:async';
import 'dart:convert';
import '../models/device_model.dart';
import 'app_settings_service.dart';

/// Compact, persistent per-device snapshot saved inside each completed scan record
class SavedDeviceRecord {
  final String ip;
  final String displayName;
  final String vendor;
  final String categoryName;
  final String? macAddress;
  final int securityScore;
  final List<int> openPorts;
  final List<int> insecurePorts;
  final List<String> vulnerabilityTitles;
  final bool isTrusted;

  const SavedDeviceRecord({
    required this.ip,
    required this.displayName,
    required this.vendor,
    required this.categoryName,
    this.macAddress,
    required this.securityScore,
    this.openPorts = const [],
    this.insecurePorts = const [],
    this.vulnerabilityTitles = const [],
    this.isTrusted = false,
  });

  DeviceCategory get category {
    for (final c in DeviceCategory.values) {
      if (c.name == categoryName) return c;
    }
    return DeviceCategory.unknown;
  }

  bool get hasIssues => vulnerabilityTitles.isNotEmpty || securityScore < 100;

  factory SavedDeviceRecord.fromDiscoveredDevice(DiscoveredDevice d) {
    final open = d.openPorts.map((p) => p.port).toSet().toList()..sort();
    final insecure =
        d.openPorts.where((p) => !p.isSecure).map((p) => p.port).toSet().toList()
          ..sort();
    return SavedDeviceRecord(
      ip: d.ip,
      displayName: d.displayName,
      vendor: d.vendor,
      categoryName: d.category.name,
      macAddress: d.macAddress,
      securityScore: d.securityScore,
      openPorts: open,
      insecurePorts: insecure,
      vulnerabilityTitles: d.vulnerabilities.map((v) => v.title).toList(),
      isTrusted: d.isTrusted,
    );
  }

  Map<String, dynamic> toJson() => {
        'ip': ip,
        'displayName': displayName,
        'vendor': vendor,
        'categoryName': categoryName,
        if (macAddress != null && macAddress!.isNotEmpty) 'macAddress': macAddress,
        'securityScore': securityScore,
        'openPorts': openPorts,
        'insecurePorts': insecurePorts,
        'vulnerabilityTitles': vulnerabilityTitles,
        'isTrusted': isTrusted,
      };

  factory SavedDeviceRecord.fromJson(Map<String, dynamic> json) =>
      SavedDeviceRecord(
        ip: json['ip']?.toString() ?? '',
        displayName: json['displayName']?.toString() ?? 'Device',
        vendor: json['vendor']?.toString() ?? 'Generic Device',
        categoryName: json['categoryName']?.toString() ?? 'unknown',
        macAddress: json['macAddress']?.toString(),
        securityScore: (json['securityScore'] as num?)?.toInt() ?? 100,
        openPorts: (json['openPorts'] as List<dynamic>? ?? const [])
            .map((e) => int.tryParse(e.toString()))
            .whereType<int>()
            .toList(),
        insecurePorts: (json['insecurePorts'] as List<dynamic>? ?? const [])
            .map((e) => int.tryParse(e.toString()))
            .whereType<int>()
            .toList(),
        vulnerabilityTitles:
            (json['vulnerabilityTitles'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toList(),
        isTrusted: json['isTrusted'] == true,
      );
}

class AuditHistoryEntry {
  final String id;
  final int score;
  final DateTime timestamp;
  final int totalDevices;
  final int riskyDevices;
  final String wifiSsid;
  final String subnet;
  final String networkKey;
  final String? wifiBand;
  final String? securityType;
  final List<SavedDeviceRecord> devices;

  AuditHistoryEntry({
    String? id,
    required this.score,
    required this.timestamp,
    required this.totalDevices,
    required this.riskyDevices,
    required this.wifiSsid,
    this.subnet = '',
    this.networkKey = '',
    this.wifiBand,
    this.securityType,
    this.devices = const [],
  }) : id = (id != null && id.isNotEmpty)
            ? id
            : '${timestamp.microsecondsSinceEpoch}';

  bool get hasDeviceDetails => devices.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'score': score,
        'timestamp': timestamp.toIso8601String(),
        'totalDevices': totalDevices,
        'riskyDevices': riskyDevices,
        'wifiSsid': wifiSsid,
        if (subnet.isNotEmpty) 'subnet': subnet,
        if (networkKey.isNotEmpty) 'networkKey': networkKey,
        if (wifiBand != null && wifiBand!.isNotEmpty) 'wifiBand': wifiBand,
        if (securityType != null && securityType!.isNotEmpty)
          'securityType': securityType,
        if (devices.isNotEmpty)
          'devices': devices.map((d) => d.toJson()).toList(),
      };

  factory AuditHistoryEntry.fromJson(Map<String, dynamic> json) {
    final ts = DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
        DateTime.now();
    final rawDevices = json['devices'] as List<dynamic>? ?? const [];
    final parsedDevices = <SavedDeviceRecord>[];
    for (final item in rawDevices) {
      if (item is Map<String, dynamic>) {
        try {
          final rec = SavedDeviceRecord.fromJson(item);
          if (rec.ip.isNotEmpty) parsedDevices.add(rec);
        } catch (_) {}
      }
    }
    return AuditHistoryEntry(
      id: json['id']?.toString(),
      score: (json['score'] as num?)?.toInt() ?? 100,
      timestamp: ts,
      totalDevices: (json['totalDevices'] as num?)?.toInt() ?? parsedDevices.length,
      riskyDevices: (json['riskyDevices'] as num?)?.toInt() ?? 0,
      wifiSsid: json['wifiSsid']?.toString() ?? 'Home Wi-Fi',
      subnet: json['subnet']?.toString() ?? '',
      networkKey: json['networkKey']?.toString() ?? '',
      wifiBand: json['wifiBand']?.toString(),
      securityType: json['securityType']?.toString(),
      devices: parsedDevices,
    );
  }
}

/// Captures exact port, risk, score, name, or MAC changes for one device between two scans
class DeviceDiffChange {
  final SavedDeviceRecord before;
  final SavedDeviceRecord after;
  final List<int> addedPorts;
  final List<int> closedPorts;
  final List<String> newVulns;
  final List<String> fixedVulns;
  final int scoreDelta;
  final bool macChanged;
  final bool nameChanged;

  const DeviceDiffChange({
    required this.before,
    required this.after,
    this.addedPorts = const [],
    this.closedPorts = const [],
    this.newVulns = const [],
    this.fixedVulns = const [],
    this.scoreDelta = 0,
    this.macChanged = false,
    this.nameChanged = false,
  });

  bool get hasChanges =>
      addedPorts.isNotEmpty ||
      closedPorts.isNotEmpty ||
      newVulns.isNotEmpty ||
      fixedVulns.isNotEmpty ||
      scoreDelta != 0 ||
      macChanged ||
      nameChanged;
}

/// Structured diff between any two saved scans (chronologically ordered: older -> newer)
class ScanComparisonResult {
  final AuditHistoryEntry older;
  final AuditHistoryEntry newer;
  final int scoreDelta;
  final int deviceCountDelta;
  final int riskyCountDelta;
  final List<SavedDeviceRecord> addedDevices;
  final List<SavedDeviceRecord> removedDevices;
  final List<DeviceDiffChange> changedDevices;
  final int unchangedCount;
  final bool hasDeviceSnapshots;

  const ScanComparisonResult({
    required this.older,
    required this.newer,
    required this.scoreDelta,
    required this.deviceCountDelta,
    required this.riskyCountDelta,
    required this.addedDevices,
    required this.removedDevices,
    required this.changedDevices,
    required this.unchangedCount,
    required this.hasDeviceSnapshots,
  });

  bool get hasChanges =>
      scoreDelta != 0 ||
      deviceCountDelta != 0 ||
      riskyCountDelta != 0 ||
      addedDevices.isNotEmpty ||
      removedDevices.isNotEmpty ||
      changedDevices.isNotEmpty;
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
    String subnet = '',
    String networkKey = '',
    String? wifiBand,
    String? securityType,
    List<DiscoveredDevice> devices = const [],
  }) {
    final snapshots = devices
        .map(SavedDeviceRecord.fromDiscoveredDevice)
        .toList(growable: false);
    _history.add(AuditHistoryEntry(
      score: score,
      timestamp: DateTime.now(),
      totalDevices: totalDevices,
      riskyDevices: riskyDevices,
      wifiSsid: wifiSsid,
      subnet: subnet,
      networkKey: networkKey.isNotEmpty ? networkKey : _activeNetworkKey,
      wifiBand: wifiBand,
      securityType: securityType,
      devices: snapshots,
    ));
    if (_history.length > 50) {
      _history.removeRange(0, _history.length - 50);
    }
    _saveToDisk();
  }

  void deleteHistoryEntry(String id) {
    final beforeLen = _history.length;
    _history.removeWhere((e) => e.id == id);
    if (_history.length != beforeLen) {
      _saveToDisk();
    }
  }

  void clearHistory() {
    if (_history.isEmpty) return;
    _history.clear();
    _saveToDisk();
  }

  /// Compares any two saved scans chronologically (automatically orders older -> newer).
  static ScanComparisonResult compareScans(
    AuditHistoryEntry first,
    AuditHistoryEntry second,
  ) {
    final older = first.timestamp.isAfter(second.timestamp) ? second : first;
    final newer = identical(older, first) ? second : first;

    final hasSnapshots = older.devices.isNotEmpty && newer.devices.isNotEmpty;
    final oldMap =
        hasSnapshots ? {for (final d in older.devices) d.ip: d} : const <String, SavedDeviceRecord>{};
    final newMap =
        hasSnapshots ? {for (final d in newer.devices) d.ip: d} : const <String, SavedDeviceRecord>{};

    final added = <SavedDeviceRecord>[];
    final removed = <SavedDeviceRecord>[];
    final changed = <DeviceDiffChange>[];
    int unchanged = 0;

    for (final entry in newMap.entries) {
      final prev = oldMap[entry.key];
      if (prev == null) {
        added.add(entry.value);
      } else {
        final cur = entry.value;
        final prevPorts = prev.openPorts.toSet();
        final curPorts = cur.openPorts.toSet();
        final addedPorts = curPorts.difference(prevPorts).toList()..sort();
        final closedPorts = prevPorts.difference(curPorts).toList()..sort();

        final prevVulns = prev.vulnerabilityTitles.toSet();
        final curVulns = cur.vulnerabilityTitles.toSet();
        final newVulns = curVulns.difference(prevVulns).toList();
        final fixedVulns = prevVulns.difference(curVulns).toList();

        final prevMac = (prev.macAddress ?? '').trim().toUpperCase();
        final curMac = (cur.macAddress ?? '').trim().toUpperCase();
        final macChanged =
            prevMac.isNotEmpty && curMac.isNotEmpty && prevMac != curMac;
        final nameChanged = prev.displayName != cur.displayName;
        final scoreDelta = cur.securityScore - prev.securityScore;

        final diff = DeviceDiffChange(
          before: prev,
          after: cur,
          addedPorts: addedPorts,
          closedPorts: closedPorts,
          newVulns: newVulns,
          fixedVulns: fixedVulns,
          scoreDelta: scoreDelta,
          macChanged: macChanged,
          nameChanged: nameChanged,
        );
        if (diff.hasChanges) {
          changed.add(diff);
        } else {
          unchanged++;
        }
      }
    }

    for (final entry in oldMap.entries) {
      if (!newMap.containsKey(entry.key)) {
        removed.add(entry.value);
      }
    }

    return ScanComparisonResult(
      older: older,
      newer: newer,
      scoreDelta: newer.score - older.score,
      deviceCountDelta: newer.totalDevices - older.totalDevices,
      riskyCountDelta: newer.riskyDevices - older.riskyDevices,
      addedDevices: added,
      removedDevices: removed,
      changedDevices: changed,
      unchangedCount: unchanged,
      hasDeviceSnapshots: hasSnapshots,
    );
  }

  /// Isolated demo scan records for previewing Scan History & Compare without touching real data.
  static List<AuditHistoryEntry> demoHistoryEntries() {
    final now = DateTime.now();
    final olderTime = now.subtract(const Duration(hours: 18));
    final newerTime = now.subtract(const Duration(minutes: 15));

    final older = AuditHistoryEntry(
      id: 'demo_scan_1',
      score: 58,
      timestamp: olderTime,
      totalDevices: 6,
      riskyDevices: 3,
      wifiSsid: 'Demo-SmartHome-WiFi',
      subnet: '192.168.1.0/24',
      networkKey: 'demo-smarthome-wifi|192.168.1.0/24',
      wifiBand: '2.4 GHz',
      securityType: 'WPA2',
      devices: const [
        SavedDeviceRecord(
          ip: '192.168.1.1',
          displayName: 'Home Wi-Fi Router',
          vendor: 'TP-Link Technologies',
          categoryName: 'gateway',
          macAddress: '50:C7:BF:11:22:01',
          securityScore: 60,
          openPorts: [23, 80, 443, 1900],
          insecurePorts: [23, 80, 1900],
          vulnerabilityTitles: [
            'Insecure Telnet Port Exposed',
            'UPnP Automatic Port Forwarding Enabled',
          ],
          isTrusted: true,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.15',
          displayName: 'TP-Link Tapo IP Camera',
          vendor: 'TP-Link Tapo',
          categoryName: 'smartCamera',
          macAddress: 'B0:95:75:33:44:15',
          securityScore: 45,
          openPorts: [23, 80, 554],
          insecurePorts: [23, 80, 554],
          vulnerabilityTitles: [
            'Insecure Telnet Port Exposed',
            'Unencrypted RTSP Camera Stream',
          ],
          isTrusted: true,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.24',
          displayName: 'Xiaomi Smart Plug',
          vendor: 'Xiaomi Communications',
          categoryName: 'iotDevice',
          macAddress: '7C:49:EB:22:33:24',
          securityScore: 78,
          openPorts: [1883],
          insecurePorts: [1883],
          vulnerabilityTitles: ['Unencrypted MQTT IoT Broker'],
          isTrusted: true,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.40',
          displayName: 'Living Room Smart TV',
          vendor: 'Samsung Electronics',
          categoryName: 'entertainment',
          securityScore: 100,
          openPorts: [8008],
          isTrusted: true,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.62',
          displayName: 'Family Work Laptop',
          vendor: 'Apple Inc.',
          categoryName: 'computer',
          securityScore: 100,
          openPorts: [443],
          isTrusted: true,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.105',
          displayName: 'This Mobile Device',
          vendor: 'Android Smartphone',
          categoryName: 'phoneOrTablet',
          securityScore: 100,
          isTrusted: true,
        ),
      ],
    );

    final newer = AuditHistoryEntry(
      id: 'demo_scan_2',
      score: 82,
      timestamp: newerTime,
      totalDevices: 7,
      riskyDevices: 1,
      wifiSsid: 'Demo-SmartHome-WiFi',
      subnet: '192.168.1.0/24',
      networkKey: 'demo-smarthome-wifi|192.168.1.0/24',
      wifiBand: '5 GHz',
      securityType: 'WPA2',
      devices: const [
        SavedDeviceRecord(
          ip: '192.168.1.1',
          displayName: 'Home Wi-Fi Router',
          vendor: 'TP-Link Technologies',
          categoryName: 'gateway',
          macAddress: '50:C7:BF:11:22:01',
          securityScore: 100,
          openPorts: [443],
          isTrusted: true,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.15',
          displayName: 'TP-Link Tapo IP Camera',
          vendor: 'TP-Link Tapo',
          categoryName: 'smartCamera',
          macAddress: 'B0:95:75:33:44:15',
          securityScore: 76,
          openPorts: [554],
          insecurePorts: [554],
          vulnerabilityTitles: ['Unencrypted RTSP Camera Stream'],
          isTrusted: true,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.24',
          displayName: 'Xiaomi Smart Plug',
          vendor: 'Xiaomi Communications',
          categoryName: 'iotDevice',
          macAddress: '7C:49:EB:22:33:24',
          securityScore: 100,
          isTrusted: true,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.40',
          displayName: 'Living Room Smart TV',
          vendor: 'Samsung Electronics',
          categoryName: 'entertainment',
          securityScore: 100,
          openPorts: [8008],
          isTrusted: true,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.88',
          displayName: 'Guest Phone (.88)',
          vendor: 'Private MAC Device',
          categoryName: 'phoneOrTablet',
          macAddress: 'DA:A1:19:44:55:88',
          securityScore: 100,
          isTrusted: false,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.94',
          displayName: 'Office HP Printer',
          vendor: 'HP Inc.',
          categoryName: 'printer',
          securityScore: 100,
          openPorts: [631],
          isTrusted: true,
        ),
        SavedDeviceRecord(
          ip: '192.168.1.105',
          displayName: 'This Mobile Device',
          vendor: 'Android Smartphone',
          categoryName: 'phoneOrTablet',
          securityScore: 100,
          isTrusted: true,
        ),
      ],
    );

    return [older, newer];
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

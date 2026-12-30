import 'dart:io';
import 'package:flutter/services.dart';

/// Bridges to native Android Wi-Fi MulticastLock, TRANSPORT_WIFI binding, NsdManager,
/// LinkProperties CIDR inspection, in-process ICMP/UDP-33434 probes, and Kernel L2 ARP Oracle.
/// Degrades gracefully to no-ops on desktop / widget test environments.
class AndroidLanBridge {
  static const MethodChannel _channel = MethodChannel('wifi_guardian/lan');

  static bool get _isMobileNative => Platform.isAndroid || Platform.isIOS;

  static Future<String?> getAppFilesDir() async {
    if (!_isMobileNative) return null;
    try {
      final res = await _channel
          .invokeMethod<String>('getAppFilesDir')
          .timeout(const Duration(milliseconds: 400));
      return (res != null && res.isNotEmpty) ? res : null;
    } catch (_) {
      return null;
    }
  }

  /// Reads cached Android WifiManager nearby AP spectrum scan (0 extra permissions required;
  /// returns empty list gracefully if Location permission is not granted).
  static Future<List<Map<String, dynamic>>> getWifiSpectrumScan() async {
    if (!Platform.isAndroid) return const [];
    try {
      final res = await _channel
          .invokeMethod<List<Object?>>('getWifiSpectrumScan')
          .timeout(const Duration(milliseconds: 1200));
      if (res == null) return const [];
      final out = <Map<String, dynamic>>[];
      for (final item in res) {
        if (item is Map) {
          out.add(item.map((k, v) => MapEntry(k.toString(), v)));
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// Opens Android System Location Settings so users can turn on GPS/Location toggle for SSID reading.
  static Future<bool> openLocationSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel
          .invokeMethod<bool>('openLocationSettings')
          .timeout(const Duration(milliseconds: 1000));
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens native Android Share Sheet (ACTION_SEND) or iOS UIActivityViewController without extra plugins.
  static Future<bool> shareText({
    required String subject,
    required String text,
  }) async {
    if (!_isMobileNative || text.isEmpty) return false;
    try {
      final res = await _channel.invokeMethod<bool>('shareText', {
        'subject': subject,
        'text': text,
      }).timeout(const Duration(milliseconds: 1500));
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> beginLanScan() async {
    if (!_isMobileNative) return null;
    try {
      final res = await _channel
          .invokeMethod<Map<Object?, Object?>>('beginLanScan')
          .timeout(const Duration(milliseconds: 800));
      return res?.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {
      return null;
    }
  }

  static Future<void> endLanScan({int? sessionId}) async {
    if (!_isMobileNative) return;
    try {
      await _channel
          .invokeMethod('endLanScan', sessionId != null ? {'sessionId': sessionId} : null)
          .timeout(const Duration(milliseconds: 500));
    } catch (_) {}
  }

  static Future<void> cancelLanScan() async {
    if (!_isMobileNative) return;
    try {
      await _channel
          .invokeMethod('cancelLanScan')
          .timeout(const Duration(milliseconds: 300));
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> getWifiLinkInfo() async {
    if (!_isMobileNative) return null;
    try {
      final res = await _channel
          .invokeMethod<Map<Object?, Object?>>('getWifiLinkInfo')
          .timeout(const Duration(milliseconds: 1200));
      return res?.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, String>> getNsdHosts() async {
    if (!_isMobileNative) return const {};
    try {
      final res = await _channel
          .invokeMethod<Map<Object?, Object?>>('getNsdHosts')
          .timeout(const Duration(milliseconds: 500));
      if (res == null) return const {};
      return res.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
    } catch (_) {
      return const {};
    }
  }

  static Future<Map<String, int>> fastIcmpAndUdpSweep(
    List<String> ips, {
    int timeoutMs = 520,
  }) async {
    if (!Platform.isAndroid || ips.isEmpty) return const {};
    try {
      final waves = (ips.length / 72).ceil().clamp(1, 32);
      final waitMs = waves * (timeoutMs + 180) + ips.length * 5 + 3500;
      final res = await _channel.invokeMethod<Map<Object?, Object?>>(
        'fastIcmpAndUdpSweep',
        {'ips': ips, 'timeoutMs': timeoutMs},
      ).timeout(Duration(milliseconds: waitMs), onTimeout: () {
        cancelLanScan();
        return null;
      });
      if (res == null) return const {};
      return res.map(
        (k, v) => MapEntry(k.toString(), (v is num) ? v.toInt() : 5),
      );
    } catch (_) {
      return const {};
    }
  }

  /// Non-root Android 11-15 Kernel L2 ARP Oracle (`EHOSTUNREACH` vs `SocketTimeoutException`).
  /// Returns `{direct: {ip: rttMs}, stealth: {ip: rttMs}}`.
  static Future<({Map<String, int> direct, Map<String, int> stealth})>
      arpStealthSweep(
    List<String> ips, {
    int timeoutMs = 3650,
  }) async {
    if (!Platform.isAndroid || ips.isEmpty) {
      return (direct: const <String, int>{}, stealth: const <String, int>{});
    }
    try {
      final waves = (ips.length / 72).ceil().clamp(1, 32);
      final waitMs = waves * timeoutMs + ips.length * 14 + 5500;
      final res = await _channel.invokeMethod<Map<Object?, Object?>>(
        'arpStealthSweep',
        {'ips': ips, 'timeoutMs': timeoutMs},
      ).timeout(Duration(milliseconds: waitMs), onTimeout: () {
        cancelLanScan();
        return null;
      });
      if (res == null) {
        return (direct: const <String, int>{}, stealth: const <String, int>{});
      }
      Map<String, int> parseMap(Object? raw) {
        if (raw is Map) {
          return raw.map(
            (k, v) => MapEntry(k.toString(), (v is num) ? v.toInt() : 15),
          );
        }
        return const {};
      }

      return (
        direct: parseMap(res['direct']),
        stealth: parseMap(res['stealth']),
      );
    } catch (_) {
      return (direct: const <String, int>{}, stealth: const <String, int>{});
    }
  }

  /// Schedules or cancels the native Android JobScheduler anti-piggybacking watchdog.
  static Future<bool> setWatchdogEnabled(
    bool enabled, {
    int intervalHours = 6,
    List<String> knownIps = const [],
    String homeSubnet = '',
    bool isZh = false,
  }) async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('setWatchdogEnabled', {
        'enabled': enabled,
        'intervalHours': intervalHours,
        'knownIps': knownIps,
        'homeSubnet': homeSubnet,
        'isZh': isZh,
      }).timeout(const Duration(milliseconds: 600));
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Syncs the latest known/trusted household IP baseline for the native background watchdog.
  static Future<void> syncWatchdogBaseline(
    List<String> knownIps, {
    String homeSubnet = '',
    bool isZh = false,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('syncWatchdogBaseline', {
        'knownIps': knownIps,
        'homeSubnet': homeSubnet,
        'isZh': isZh,
      }).timeout(const Duration(milliseconds: 500));
    } catch (_) {}
  }
}

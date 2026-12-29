import 'dart:io';
import 'package:network_info_plus/network_info_plus.dart';
import 'android_lan_bridge.dart';

class NetworkContext {
  final String localIp;
  final String subnetPrefix; // e.g. 192.168.0
  final String gatewayIp;    // e.g. 192.168.0.1
  final String wifiSsid;
  final int prefixLength;    // e.g. 24 (/24), 22 (/22 Deco/Eero mesh), 28 (hotspot)
  final int? frequencyMhz;   // e.g. 2437 (2.4 GHz), 5180 (5 GHz), 6115 (6 GHz)
  final int? linkSpeedMbps;  // e.g. 866 Mbps
  final int? rssiDbm;        // e.g. -52 dBm
  final String? securityType; // e.g. WPA3, WPA2, WEP, OPEN, OWE, WPA-Enterprise
  final List<String> dnsServers;
  final bool isConnectedToWifi;
  final String? localDeviceModel;
  final bool? hasFineLocation;
  final bool? locationServiceEnabled;

  NetworkContext({
    required this.localIp,
    required this.subnetPrefix,
    required this.gatewayIp,
    required this.wifiSsid,
    this.prefixLength = 24,
    this.frequencyMhz,
    this.linkSpeedMbps,
    this.rssiDbm,
    this.securityType,
    this.dnsServers = const [],
    this.isConnectedToWifi = true,
    this.localDeviceModel,
    this.hasFineLocation,
    this.locationServiceEnabled,
  });

  static String? frequencyMhzToBand(int? mhz) {
    if (mhz == null || mhz <= 0) return null;
    if (mhz >= 2400 && mhz <= 2500) return '2.4 GHz';
    if (mhz >= 5150 && mhz <= 5895) return '5 GHz';
    if (mhz >= 5925 && mhz <= 7125) return '6 GHz';
    return null;
  }

  static int? frequencyMhzToChannel(int? mhz) {
    if (mhz == null || mhz <= 0) return null;
    if (mhz == 2484) return 14;
    if (mhz >= 2412 && mhz <= 2472) return (mhz - 2407) ~/ 5;
    if (mhz >= 5160 && mhz <= 5885) return (mhz - 5000) ~/ 5;
    if (mhz >= 5955 && mhz <= 7115) return (mhz - 5950) ~/ 5;
    return null;
  }

  String? get wifiBandLabel => frequencyMhzToBand(frequencyMhz);
  int? get wifiChannel => frequencyMhzToChannel(frequencyMhz);

  String signalQualityLabel(bool isZh) {
    final r = rssiDbm;
    if (r == null) return isZh ? '正常' : 'Good';
    if (r >= -55) return isZh ? '信号极佳' : 'Excellent';
    if (r >= -67) return isZh ? '信号良好' : 'Good';
    if (r >= -77) return isZh ? '信号一般' : 'Fair';
    return isZh ? '信号较弱' : 'Weak';
  }

  String? get radioSummaryLabel {
    final band = wifiBandLabel;
    if (band == null) return null;
    if (linkSpeedMbps != null && linkSpeedMbps! > 0) {
      return '$band • $linkSpeedMbps Mbps';
    }
    return band;
  }

  static int? ipToInt(String ip) {
    final p = ip.split('.');
    if (p.length != 4) return null;
    int acc = 0;
    for (int i = 0; i < 4; i++) {
      final oct = int.tryParse(p[i]);
      if (oct == null || oct < 0 || oct > 255) return null;
      acc = (acc << 8) | oct;
    }
    return acc >>> 0;
  }

  static String intToIp(int val) =>
      '${(val >>> 24) & 0xFF}.${(val >>> 16) & 0xFF}.${(val >>> 8) & 0xFF}.${val & 0xFF}';

  int get _effectivePrefix => prefixLength.clamp(16, 30);

  int get _maskInt =>
      ((0xFFFFFFFF << (32 - _effectivePrefix)) & 0xFFFFFFFF) >>> 0;

  /// True when [ip] is a usable host inside this Wi-Fi CIDR subnet (excludes network & broadcast)
  bool containsIp(String ip) {
    if (ip == gatewayIp) return true;
    final a = ipToInt(localIp);
    final b = ipToInt(ip);
    if (a == null || b == null) return ip.startsWith('$subnetPrefix.');
    final net = (a & _maskInt) >>> 0;
    final bcast = (net | (~_maskInt & 0xFFFFFFFF)) >>> 0;
    return b > net && b < bcast;
  }

  /// Directed subnet broadcast IPv4 (e.g. 192.168.0.255 on /24, 192.168.71.255 on /22)
  String get broadcastIp {
    final a = ipToInt(localIp);
    if (a == null) return '$subnetPrefix.255';
    final bcast = ((a & _maskInt) | (~_maskInt & 0xFFFFFFFF)) >>> 0;
    return intToIp(bcast);
  }

  /// Canonical CIDR subnet identifier for Watchdog home-network matching (e.g. 192.168.68.0/22)
  String get cidrSubnetKey {
    final a = ipToInt(localIp);
    if (a == null) return subnetPrefix;
    final net = (a & _maskInt) >>> 0;
    return '${intToIp(net)}/$_effectivePrefix';
  }

  /// True when [wifiSsid] is an actual router SSID rather than an OS redaction or placeholder.
  bool get hasRealWifiSsid => !NetworkInfoService.isPlaceholderSsid(wifiSsid);

  /// Stable per-network storage bucket key isolating different Wi-Fi networks that share 192.168.1.0/24
  String get networkKey {
    if (hasRealWifiSsid) {
      return '${wifiSsid.trim().toLowerCase()}|$cidrSubnetKey';
    }
    return 'subnet|$cidrSubnetKey';
  }

  /// Enumerates usable host IPs in the Wi-Fi subnet (caps active sweep at /22 = 1022 hosts)
  List<String> hostIpsToScan() {
    final a = ipToInt(localIp);
    if (a == null) {
      return [for (int i = 1; i <= 254; i++) '$subnetPrefix.$i'];
    }
    // Cap active sweep range to /22 (1022 hosts) so corporate /16 networks scan local /24 + gateway fast
    final sweepPrefix = prefixLength < 22 ? 24 : prefixLength.clamp(22, 30);
    final mask = ((0xFFFFFFFF << (32 - sweepPrefix)) & 0xFFFFFFFF) >>> 0;
    final net = (a & mask) >>> 0;
    final bcast = (net | (~mask & 0xFFFFFFFF)) >>> 0;
    final result = <String>[];
    if (NetworkInfoService.isPrivateLanIpv4(gatewayIp)) {
      final gwInt = ipToInt(gatewayIp);
      if (gwInt != null && (gwInt <= net || gwInt >= bcast)) {
        result.add(gatewayIp);
      }
    }
    for (int cur = net + 1; cur < bcast; cur++) {
      result.add(intToIp(cur));
    }
    return result;
  }
}

class NetworkInfoService {
  final NetworkInfo _networkInfo = NetworkInfo();

  static int submaskToPrefixLength(String? mask) {
    if (mask == null || mask.isEmpty) return 24;
    final val = NetworkContext.ipToInt(mask);
    if (val == null || val == 0) return 24;
    int bits = 0;
    bool seenZero = false;
    for (int i = 31; i >= 0; i--) {
      if ((val & (1 << i)) != 0) {
        if (seenZero) return 24; // Reject non-contiguous masks like 255.255.0.255
        bits++;
      } else {
        seenZero = true;
      }
    }
    return (bits >= 16 && bits <= 30) ? bits : 24;
  }

  static String _unwrapSsidQuotes(String raw) {
    final s = raw.trim();
    if (s.length >= 2 && s.startsWith('"') && s.endsWith('"')) {
      return s.substring(1, s.length - 1).trim();
    }
    return s;
  }

  /// Returns true when [raw] is empty, quoted `<unknown ssid>`, `0x`, or an app placeholder.
  static bool isPlaceholderSsid(String? raw) {
    if (raw == null) return true;
    final cleaned = _unwrapSsidQuotes(raw).toLowerCase();
    return cleaned.isEmpty ||
        cleaned == 'home wi-fi' ||
        cleaned == 'no wi-fi' ||
        cleaned == '<unknown ssid>' ||
        cleaned == 'unknown ssid' ||
        cleaned == '<unknown>' ||
        cleaned == '0x';
  }

  Future<NetworkContext> getCurrentNetworkContext() async {
    String? wifiIp;
    String? wifiName;
    String? gatewayIp;
    String? submask;
    int? nativePrefixLen;
    int? freqMhz;
    int? linkSpeed;
    int? rssi;
    String? securityType;
    String? nativeModel;
    bool? hasFineLocation;
    bool? locationServiceEnabled;
    List<String> dnsServers = const [];

    // 1. Prefer Android ConnectivityManager LinkProperties + API 31+ FLAG_INCLUDE_LOCATION_INFO WifiInfo
    final linkInfo = await AndroidLanBridge.getWifiLinkInfo();
    if (linkInfo != null) {
      final lip = linkInfo['localIp']?.toString();
      final gw = linkInfo['gatewayIp']?.toString();
      final plen = linkInfo['prefixLength'];
      final f = linkInfo['frequencyMhz'];
      final ls = linkInfo['linkSpeedMbps'];
      final r = linkInfo['rssiDbm'];
      final sec = linkInfo['securityType']?.toString().trim();
      final rawSsid = linkInfo['wifiSsid']?.toString();
      final fineLoc = linkInfo['hasFineLocation'];
      final locOn = linkInfo['locationEnabled'];
      final rawDns = linkInfo['dnsServers'];
      final dm = linkInfo['deviceModel']?.toString().trim();
      if (lip != null && isPrivateLanIpv4(lip)) wifiIp = lip;
      if (gw != null && isPrivateLanIpv4(gw)) gatewayIp = gw;
      if (plen is int && plen >= 16 && plen <= 30) nativePrefixLen = plen;
      if (f is int && f > 0) freqMhz = f;
      if (ls is int && ls > 0) linkSpeed = ls;
      if (r is int && r < 0 && r > -120) rssi = r;
      if (sec != null && sec.isNotEmpty) securityType = sec;
      if (rawSsid != null && !isPlaceholderSsid(rawSsid)) {
        wifiName = _unwrapSsidQuotes(rawSsid);
      }
      if (fineLoc is bool) hasFineLocation = fineLoc;
      if (locOn is bool) locationServiceEnabled = locOn;
      if (dm != null && dm.isNotEmpty) nativeModel = dm;
      if (rawDns is List) {
        dnsServers = rawDns
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }

    try {
      wifiIp ??= await _networkInfo.getWifiIP();
    } catch (_) {}
    try {
      gatewayIp ??= await _networkInfo.getWifiGatewayIP();
    } catch (_) {}
    if (nativePrefixLen == null) {
      try {
        submask = await _networkInfo.getWifiSubmask();
      } catch (_) {}
    }
    if (wifiName == null) {
      try {
        final fallbackSsid = await _networkInfo.getWifiName();
        if (fallbackSsid != null && !isPlaceholderSsid(fallbackSsid)) {
          wifiName = _unwrapSsidQuotes(fallbackSsid);
        }
      } catch (_) {}
    }

    if (wifiIp != null && (!isPrivateLanIpv4(wifiIp) || wifiIp == '0.0.0.0')) {
      wifiIp = null;
    }

    // Fallback: inspect OS network interfaces, prioritizing wlan/en Wi-Fi over cellular/VPN
    wifiIp ??= await _findLocalInterfaceIp();

    final hasWifi = wifiIp != null && wifiIp.isNotEmpty;
    final finalIp = hasWifi ? wifiIp : '0.0.0.0';
    final parts = finalIp.split('.');
    final prefixLen = nativePrefixLen ?? submaskToPrefixLength(submask);

    String prefix = '192.168.1';
    String resolvedGateway = '';

    if (hasWifi && parts.length == 4) {
      prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
      if (gatewayIp != null &&
          isPrivateLanIpv4(gatewayIp) &&
          gatewayIp != '0.0.0.0') {
        resolvedGateway = gatewayIp;
      } else {
        final ipInt = NetworkContext.ipToInt(finalIp);
        if (ipInt != null) {
          final eff = prefixLen.clamp(16, 30);
          final mask = ((0xFFFFFFFF << (32 - eff)) & 0xFFFFFFFF) >>> 0;
          final netBase = (ipInt & mask) >>> 0;
          resolvedGateway = NetworkContext.intToIp((netBase + 1) >>> 0);
        } else {
          resolvedGateway = '$prefix.1';
        }
      }
    }

    return NetworkContext(
      localIp: finalIp,
      subnetPrefix: prefix,
      gatewayIp: resolvedGateway,
      prefixLength: prefixLen,
      frequencyMhz: freqMhz,
      linkSpeedMbps: linkSpeed,
      rssiDbm: rssi,
      securityType: securityType,
      dnsServers: dnsServers,
      isConnectedToWifi: hasWifi,
      localDeviceModel: nativeModel,
      hasFineLocation: hasFineLocation,
      locationServiceEnabled: locationServiceEnabled,
      wifiSsid: (wifiName != null && !isPlaceholderSsid(wifiName))
          ? wifiName
          : (hasWifi ? 'Home Wi-Fi' : 'No Wi-Fi'),
    );
  }

  static bool isPrivateLanIpv4(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) return false;
    for (final p in parts) {
      if (p.isEmpty || (p.length > 1 && p.startsWith('0'))) return false;
    }
    final a = int.tryParse(parts[0]);
    final b = int.tryParse(parts[1]);
    final c = int.tryParse(parts[2]);
    final d = int.tryParse(parts[3]);
    if (a == null || b == null || c == null || d == null) return false;
    if (a < 0 || a > 255 || b < 0 || b > 255 || c < 0 || c > 255 || d < 0 || d > 255) {
      return false;
    }
    if (a == 192 && b == 168) return true;
    if (a == 10) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
    return false;
  }

  /// Normalizes user-entered IPv4 or hostname (strips http://, path, optional :port;
  /// rejects IPv6 literals, leading-zero octal octets, and decimal/hex integer IPs).
  static String? normalizeTargetHost(String raw) {
    var h = raw.trim().replaceFirst(RegExp(r'^https?://', caseSensitive: false), '');
    h = h.split('/').first.trim();
    if (h.isEmpty || h.contains('[') || h.contains(']') || h.contains('@')) {
      return null;
    }
    final colonCount = ':'.allMatches(h).length;
    if (colonCount > 1) return null; // Reject IPv6 literals instead of silently truncating
    if (colonCount == 1) {
      final parts = h.split(':');
      if (int.tryParse(parts[1]) == null) return null;
      h = parts[0].trim();
    }
    if (h.isEmpty) return null;

    // Reject dotted all-numeric forms unless they are strict canonical IPv4 without octal leading zeros
    if (RegExp(r'^\d+(\.\d+)+$').hasMatch(h)) {
      final octs = h.split('.');
      if (octs.length != 4) return null;
      for (final o in octs) {
        if (o.isEmpty || (o.length > 1 && o.startsWith('0'))) return null;
        final val = int.tryParse(o) ?? 999;
        if (val < 0 || val > 255) return null;
      }
      return h;
    }

    // Reject 32-bit decimal or hexadecimal integer IP encodings (e.g. 134744072, 0x08080808, 0)
    if (RegExp(r'^(\d+|0x[0-9a-f]+)$', caseSensitive: false).hasMatch(h)) {
      return null;
    }

    if (h.startsWith('.') ||
        h.endsWith('.') ||
        h.contains('..') ||
        h.startsWith('-') ||
        h.endsWith('-')) {
      return null;
    }
    return RegExp(r'^[a-zA-Z0-9.-]+$').hasMatch(h) ? h : null;
  }

  /// Defensive Home Policy: permits only RFC 1918 private LAN IPs, loopback, or local mDNS/LAN hostnames
  /// so diagnostic tools cannot be misused against external public Internet servers.
  static bool isAllowedLocalTarget(String host) {
    final normalized = normalizeTargetHost(host);
    if (normalized == null) return false;
    final lower = normalized.toLowerCase();
    if (lower == 'localhost' || lower == '127.0.0.1') return true;
    final isIpv4 = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(lower);
    if (isIpv4) return isPrivateLanIpv4(lower);
    if (lower.endsWith('.local') ||
        lower.endsWith('.lan') ||
        lower.endsWith('.home') ||
        lower.endsWith('.internal')) {
      return true;
    }
    // Single-label local LAN hostnames (e.g. "router", "nas") must start with a letter
    return !lower.contains('.') && RegExp(r'^[a-z][a-z0-9-]*$').hasMatch(lower);
  }

  /// Resolves [raw] to a verified IPv4 [InternetAddress] strictly within RFC 1918 or 127.0.0.1.
  /// Closes DNS rebinding and DHCP search-domain bypasses by binding connections to the validated IP.
  static Future<InternetAddress?> resolveAllowedLocalTarget(String raw) async {
    final normalized = normalizeTargetHost(raw);
    if (normalized == null || !isAllowedLocalTarget(normalized)) return null;
    final parsed = InternetAddress.tryParse(normalized);
    if (parsed != null) {
      if (parsed.type == InternetAddressType.IPv4 &&
          (parsed.address == '127.0.0.1' || isPrivateLanIpv4(parsed.address))) {
        return parsed;
      }
      return null;
    }
    try {
      final addrs = await InternetAddress.lookup(
        normalized,
        type: InternetAddressType.IPv4,
      ).timeout(const Duration(milliseconds: 1200));
      for (final a in addrs) {
        if (a.address == '127.0.0.1' || isPrivateLanIpv4(a.address)) {
          return a;
        }
      }
    } catch (_) {}
    return null;
  }

  static int scoreInterfaceName(String name, String ip) {
    final lower = name.toLowerCase();
    // Deprioritize cellular (rmnet/ccmni/pdp/v4-rmnet/seth_lte/epdg) and VPN/virtual adapters
    if (RegExp(
            r'(^(tun|tap|ppp|pptp|wg|utun|tailscale|zerotier|zt\d|rmnet|ccmni|pdp|clat|seth_lte|epdg|lo|docker|veth|br-|vethernet|vmware|virtualbox)|v4-rmnet|v4-ccmni)',
            caseSensitive: false)
        .hasMatch(lower)) {
      return -100;
    }
    int score = 0;
    if (lower.startsWith('wlan') ||
        lower.startsWith('swlan') ||
        lower.startsWith('en') ||
        lower.contains('wi-fi') ||
        lower.contains('wifi')) {
      score += 50;
    } else if (lower.startsWith('eth') || lower.startsWith('ap')) {
      score += 30;
    }
    if (ip.startsWith('192.168.')) score += 20;
    if (ip.startsWith('172.')) score += 10;
    return score;
  }

  Future<String?> _findLocalInterfaceIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      String? bestIp;
      int bestScore = -50;

      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback && isPrivateLanIpv4(addr.address)) {
            final s = scoreInterfaceName(iface.name, addr.address);
            if (s > bestScore) {
              bestScore = s;
              bestIp = addr.address;
            }
          }
        }
      }
      return bestIp;
    } catch (_) {}
    return null;
  }
}

import 'dart:io';
import 'package:network_info_plus/network_info_plus.dart';
import 'android_lan_bridge.dart';

class NetworkContext {
  final String localIp;
  final String subnetPrefix; // e.g. 192.168.0
  final String gatewayIp;    // e.g. 192.168.0.1
  final String wifiSsid;
  final int prefixLength;    // e.g. 24 (/24), 22 (/22 Deco/Eero mesh), 28 (hotspot)

  NetworkContext({
    required this.localIp,
    required this.subnetPrefix,
    required this.gatewayIp,
    required this.wifiSsid,
    this.prefixLength = 24,
  });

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
      _effectivePrefix == 0 ? 0 : ((0xFFFFFFFF << (32 - _effectivePrefix)) & 0xFFFFFFFF) >>> 0;

  /// True when [ip] belongs to this Wi-Fi CIDR subnet (supports /24, /23, /22 mesh, /28 hotspot)
  bool containsIp(String ip) {
    if (ip == gatewayIp) return true;
    final a = ipToInt(localIp);
    final b = ipToInt(ip);
    if (a == null || b == null) return ip.startsWith('$subnetPrefix.');
    return (a & _maskInt) == (b & _maskInt);
  }

  /// Directed subnet broadcast IPv4 (e.g. 192.168.0.255 on /24, 192.168.71.255 on /22)
  String get broadcastIp {
    final a = ipToInt(localIp);
    if (a == null) return '$subnetPrefix.255';
    final bcast = ((a & _maskInt) | (~_maskInt & 0xFFFFFFFF)) >>> 0;
    return intToIp(bcast);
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
    for (int i = 31; i >= 0; i--) {
      if ((val & (1 << i)) != 0) {
        bits++;
      } else {
        break;
      }
    }
    return (bits >= 16 && bits <= 30) ? bits : 24;
  }

  Future<NetworkContext> getCurrentNetworkContext() async {
    String? wifiIp;
    String? wifiName;
    String? gatewayIp;
    String? submask;
    int? nativePrefixLen;

    // 1. Prefer Android ConnectivityManager LinkProperties (works with ZERO Location permission!)
    final linkInfo = await AndroidLanBridge.getWifiLinkInfo();
    if (linkInfo != null) {
      final lip = linkInfo['localIp']?.toString();
      final gw = linkInfo['gatewayIp']?.toString();
      final plen = linkInfo['prefixLength'];
      if (lip != null && isPrivateLanIpv4(lip)) wifiIp = lip;
      if (gw != null && isPrivateLanIpv4(gw)) gatewayIp = gw;
      if (plen is int && plen >= 16 && plen <= 30) nativePrefixLen = plen;
    }

    try {
      wifiIp ??= await _networkInfo.getWifiIP();
    } catch (_) {}
    try {
      gatewayIp ??= await _networkInfo.getWifiGatewayIP();
    } catch (_) {}
    try {
      submask = await _networkInfo.getWifiSubmask();
    } catch (_) {}
    try {
      wifiName = await _networkInfo.getWifiName();
    } catch (_) {}

    if (wifiIp != null && (!isPrivateLanIpv4(wifiIp) || wifiIp == '0.0.0.0')) {
      wifiIp = null;
    }

    // Fallback: inspect OS network interfaces, prioritizing wlan/en Wi-Fi over cellular/VPN
    wifiIp ??= await _findLocalInterfaceIp();

    final finalIp =
        (wifiIp != null && wifiIp.isNotEmpty) ? wifiIp : '192.168.1.105';
    final parts = finalIp.split('.');
    final prefixLen = nativePrefixLen ?? submaskToPrefixLength(submask);

    String prefix = '192.168.1';
    String resolvedGateway = '192.168.1.1';

    if (parts.length == 4) {
      prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
      resolvedGateway = (gatewayIp != null &&
              isPrivateLanIpv4(gatewayIp) &&
              gatewayIp != '0.0.0.0')
          ? gatewayIp
          : '$prefix.1';
    }

    return NetworkContext(
      localIp: finalIp,
      subnetPrefix: prefix,
      gatewayIp: resolvedGateway,
      prefixLength: prefixLen,
      wifiSsid: (wifiName != null &&
              wifiName.isNotEmpty &&
              wifiName != '<unknown ssid>')
          ? wifiName.replaceAll('"', '')
          : 'Home Wi-Fi',
    );
  }

  static bool isPrivateLanIpv4(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) return false;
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

  /// Normalizes user-entered IPv4 or hostname (strips http://, path, port, and rejects invalid octets)
  static String? normalizeTargetHost(String raw) {
    var h = raw.trim().replaceFirst(RegExp(r'^https?://', caseSensitive: false), '');
    h = h.split('/').first.split(':').first.trim();
    if (h.isEmpty) return null;
    final ipv4 = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$').firstMatch(h);
    if (ipv4 != null) {
      for (int i = 1; i <= 4; i++) {
        final oct = int.tryParse(ipv4.group(i)!) ?? 999;
        if (oct < 0 || oct > 255) return null;
      }
      return h;
    }
    return RegExp(r'^[a-zA-Z0-9.-]+$').hasMatch(h) ? h : null;
  }

  static int scoreInterfaceName(String name, String ip) {
    final lower = name.toLowerCase();
    // Deprioritize cellular (rmnet/ccmni/pdp) and VPN/tunnel (tun/tap/ppp/wg/utun/tailscale)
    if (RegExp(
            r'^(tun|tap|ppp|pptp|wg|utun|tailscale|ZeroTier|rmnet|ccmni|pdp|clat|lo|docker|veth|br-)',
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

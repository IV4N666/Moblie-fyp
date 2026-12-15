import 'dart:io';
import 'package:network_info_plus/network_info_plus.dart';

class NetworkContext {
  final String localIp;
  final String subnetPrefix; // e.g. 192.168.1
  final String gatewayIp;    // e.g. 192.168.1.1
  final String wifiSsid;

  NetworkContext({
    required this.localIp,
    required this.subnetPrefix,
    required this.gatewayIp,
    required this.wifiSsid,
  });
}

class NetworkInfoService {
  final NetworkInfo _networkInfo = NetworkInfo();

  Future<NetworkContext> getCurrentNetworkContext() async {
    String? wifiIp;
    String? wifiName;
    String? gatewayIp;

    try {
      wifiIp = await _networkInfo.getWifiIP();
    } catch (_) {}
    try {
      gatewayIp = await _networkInfo.getWifiGatewayIP();
    } catch (_) {}
    try {
      wifiName = await _networkInfo.getWifiName();
    } catch (_) {}

    // Ignore bogus / non-IPv4 values returned when location permission is denied
    if (wifiIp != null && (!_isValidLanIpv4(wifiIp) || wifiIp == '0.0.0.0')) {
      wifiIp = null;
    }

    // Fallback: inspect OS network interfaces, prioritizing wlan/en Wi-Fi over cellular/VPN
    wifiIp ??= await _findLocalInterfaceIp();

    final finalIp = (wifiIp != null && wifiIp.isNotEmpty) ? wifiIp : '192.168.1.105';
    final parts = finalIp.split('.');

    String prefix = '192.168.1';
    String resolvedGateway = '192.168.1.1';

    if (parts.length == 4) {
      prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
      resolvedGateway = (gatewayIp != null &&
              _isValidLanIpv4(gatewayIp) &&
              gatewayIp != '0.0.0.0')
          ? gatewayIp
          : '$prefix.1';
    }

    return NetworkContext(
      localIp: finalIp,
      subnetPrefix: prefix,
      gatewayIp: resolvedGateway,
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

  bool _isValidLanIpv4(String ip) => isPrivateLanIpv4(ip);

  static int scoreInterfaceName(String name, String ip) {
    final lower = name.toLowerCase();
    // Deprioritize cellular (rmnet/ccmni/pdp) and VPN/tunnel (tun/tap/ppp/wg/utun/tailscale)
    if (RegExp(r'^(tun|tap|ppp|pptp|wg|utun|tailscale|ZeroTier|rmnet|ccmni|pdp|clat|lo|docker|veth|br-)',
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
    // Home Wi-Fi is most commonly 192.168.x.x, whereas mobile CGNAT is often 10.x.x.x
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

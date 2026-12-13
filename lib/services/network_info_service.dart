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

  /// Automatically obtains current network parameters
  Future<NetworkContext> getCurrentNetworkContext() async {
    String? wifiIp;
    String? wifiName;
    String? gatewayIp;

    try {
      wifiIp = await _networkInfo.getWifiIP();
      wifiName = await _networkInfo.getWifiName();
      gatewayIp = await _networkInfo.getWifiGatewayIP();
    } catch (_) {
      // Fallback if platform permission not yet granted
    }

    // Secondary fallback: inspect network interfaces directly
    if (wifiIp == null || wifiIp.isEmpty) {
      wifiIp = await _findLocalInterfaceIp();
    }

    // Default fallback if offline or in simulator
    final finalIp = (wifiIp != null && wifiIp.isNotEmpty) ? wifiIp : '192.168.1.105';
    final parts = finalIp.split('.');

    String prefix = '192.168.1';
    String resolvedGateway = '192.168.1.1';

    if (parts.length == 4) {
      prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
      resolvedGateway = (gatewayIp != null &&
              gatewayIp.isNotEmpty &&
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

  bool _isPrivateLanIpv4(String ip) {
    if (ip.startsWith('192.168.') || ip.startsWith('10.')) return true;
    if (ip.startsWith('172.')) {
      final parts = ip.split('.');
      if (parts.length == 4) {
        final second = int.tryParse(parts[1]) ?? 0;
        return second >= 16 && second <= 31;
      }
    }
    return false;
  }

  Future<String?> _findLocalInterfaceIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback && _isPrivateLanIpv4(addr.address)) {
            return addr.address;
          }
        }
      }
    } catch (_) {}
    return null;
  }
}

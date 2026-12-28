import 'dart:math';
import 'android_lan_bridge.dart';
import 'network_info_service.dart';

enum WifiEncryptionGrade { strong, good, weak, unknown }

enum ChannelCongestionLevel { clear, moderate, crowded }

class NearbyWifiAp {
  final String ssid;
  final String bssid;
  final int frequencyMhz;
  final int levelDbm;
  final String capabilities;

  const NearbyWifiAp({
    required this.ssid,
    required this.bssid,
    required this.frequencyMhz,
    required this.levelDbm,
    required this.capabilities,
  });

  String? get band => NetworkContext.frequencyMhzToBand(frequencyMhz);
  int? get channel => NetworkContext.frequencyMhzToChannel(frequencyMhz);

  /// Parses Android WifiManager capability flags (e.g. [WPA2-PSK-CCMP][SAE][ESS]) into a clean label
  static String parseSecurityFromCapabilities(String capabilities) {
    final up = capabilities.toUpperCase();
    if (up.contains('SAE') || up.contains('WPA3')) return 'WPA3';
    if (up.contains('OWE')) return 'OWE';
    if (up.contains('EAP')) return 'WPA-Enterprise';
    if (up.contains('WPA2') || up.contains('RSN')) return 'WPA2';
    if (up.contains('WPA-')) return 'WPA';
    if (up.contains('WEP')) return 'WEP';
    if (up.isNotEmpty) return 'OPEN';
    return '';
  }
}

class ChannelLoadEntry {
  final int channel;
  final int apCount;
  final int interferenceScore; // includes ±2 overlap on 2.4 GHz
  final bool isCurrentChannel;
  final bool isRecommended;

  const ChannelLoadEntry({
    required this.channel,
    required this.apCount,
    required this.interferenceScore,
    this.isCurrentChannel = false,
    this.isRecommended = false,
  });
}

class WifiRadioHealthReport {
  final String ssid;
  final String securityProtocol; // WPA3, WPA2, WEP, OPEN, Unknown
  final WifiEncryptionGrade encryptionGrade;
  final String? band;
  final int? currentChannel;
  final int? rssiDbm;
  final int? linkSpeedMbps;
  final List<NearbyWifiAp> nearbyAps;
  final List<ChannelLoadEntry> channelLoads;
  final int? recommendedChannel;
  final ChannelCongestionLevel congestionLevel;
  final int overlappingNeighbors;
  final bool hasSpectrumData;

  const WifiRadioHealthReport({
    required this.ssid,
    required this.securityProtocol,
    required this.encryptionGrade,
    this.band,
    this.currentChannel,
    this.rssiDbm,
    this.linkSpeedMbps,
    this.nearbyAps = const [],
    this.channelLoads = const [],
    this.recommendedChannel,
    this.congestionLevel = ChannelCongestionLevel.clear,
    this.overlappingNeighbors = 0,
    this.hasSpectrumData = false,
  });

  String encryptionHeadline(bool isZh) {
    switch (encryptionGrade) {
      case WifiEncryptionGrade.strong:
        return isZh
            ? '加密强度极佳 ($securityProtocol)'
            : 'Strong Encryption ($securityProtocol)';
      case WifiEncryptionGrade.good:
        return isZh
            ? '现代加密标准 ($securityProtocol)'
            : 'Modern Encryption ($securityProtocol)';
      case WifiEncryptionGrade.weak:
        return isZh
            ? '⚠️ 无线加密不安全 ($securityProtocol)'
            : '⚠️ Weak / Unencrypted Wi-Fi ($securityProtocol)';
      case WifiEncryptionGrade.unknown:
        return isZh
            ? '加密类型待检测（可授权读取 Wi-Fi）'
            : 'Encryption Unknown (Grant Wi-Fi Info)';
    }
  }

  String encryptionAdvice(bool isZh) {
    switch (encryptionGrade) {
      case WifiEncryptionGrade.strong:
        return isZh
            ? '当前使用最新一代无线加密协议，可有效抵御离线暴力破解与无线窃听，防护非常到位。'
            : 'Your router uses modern next-gen wireless encryption that resists offline cracking and eavesdropping.';
      case WifiEncryptionGrade.good:
        return isZh
            ? 'WPA2-AES 是目前兼容性最好、安全的家用标准。如路由器支持，可在后台开启「WPA2/WPA3 混合模式」并配合 12 位以上密码。'
            : 'WPA2-AES is safe for everyday home use. If your router supports it, enable WPA2/WPA3 Transitional mode with a 12+ character password.';
      case WifiEncryptionGrade.weak:
        return isZh
            ? '开放网络或旧式 WEP/WPA1 加密极易被附近设备窃听或秒破！请立刻登录路由器后台，将无线加密切换为「WPA2-PSK (AES)」或「WPA3」。'
            : 'Open or legacy WEP/WPA1 Wi-Fi can be eavesdropped or cracked in minutes! Sign into your router admin page and switch to WPA2-AES or WPA3 immediately.';
      case WifiEncryptionGrade.unknown:
        return isZh
            ? '部分 Android 10–11 机型需读取附近 Wi-Fi 列表才能识别加密协议；请确保路由器无线设置为 WPA2-AES 或 WPA3。'
            : 'Some Android 10–11 devices need Wi-Fi scan access to read encryption type. Make sure your router uses WPA2-AES or WPA3.';
    }
  }

  String congestionHeadline(bool isZh) {
    if (!hasSpectrumData) {
      return isZh ? '暂未读取到附近 Wi-Fi 信道' : 'Nearby Channel Scan Unavailable';
    }
    switch (congestionLevel) {
      case ChannelCongestionLevel.clear:
        return isZh ? '当前无线信道通畅（干扰极低）' : 'Wi-Fi Channel Is Clear';
      case ChannelCongestionLevel.moderate:
        return isZh
            ? '当前信道轻度拥挤（$overlappingNeighbors 个同频/邻频信号）'
            : 'Moderate Congestion ($overlappingNeighbors overlapping APs)';
      case ChannelCongestionLevel.crowded:
        return isZh
            ? '⚠️ 当前信道拥挤（$overlappingNeighbors 个邻近干扰，建议切换至信道 $recommendedChannel）'
            : '⚠️ Crowded Channel ($overlappingNeighbors nearby APs — try Ch $recommendedChannel)';
    }
  }
}

/// Pure-Dart Wi-Fi encryption & RF channel congestion analyzer + ZXing WIFI QR payload generator.
class WifiRadioService {
  static WifiEncryptionGrade classifyEncryption(String? protocol) {
    final up = (protocol ?? '').trim().toUpperCase();
    if (up.isEmpty) return WifiEncryptionGrade.unknown;
    if (up.contains('WPA3') || up == 'SAE' || up == 'OWE' || up.contains('ENTERPRISE')) {
      return WifiEncryptionGrade.strong;
    }
    if (up.contains('WPA2') || up == 'WAPI') {
      return WifiEncryptionGrade.good;
    }
    if (up == 'OPEN' || up == 'WEP' || up == 'WPA') {
      return WifiEncryptionGrade.weak;
    }
    return WifiEncryptionGrade.unknown;
  }

  /// Evaluates current Wi-Fi encryption safety and nearby RF channel congestion.
  static WifiRadioHealthReport analyze({
    required NetworkContext? context,
    required List<NearbyWifiAp> nearbyAps,
  }) {
    final ssid = context?.wifiSsid ?? 'Home Wi-Fi';
    final band = context?.wifiBandLabel ?? '2.4 GHz';
    final currentCh = context?.wifiChannel;

    // Prefer native API 31+ securityType; fall back to matching SSID in scanResults (Android 10-11)
    String protocol = (context?.securityType ?? '').trim();
    if (protocol.isEmpty && nearbyAps.isNotEmpty) {
      final matching = nearbyAps.where((ap) =>
          ap.ssid.isNotEmpty &&
          ap.ssid.toLowerCase() == ssid.toLowerCase());
      if (matching.isNotEmpty) {
        protocol = NearbyWifiAp.parseSecurityFromCapabilities(
          matching.first.capabilities,
        );
      }
    }

    final grade = classifyEncryption(protocol);
    final displayProtocol = protocol.isEmpty ? 'Unknown' : protocol;

    final is5G = band == '5 GHz';
    final is6G = band == '6 GHz';
    final bandAps = nearbyAps.where((ap) => ap.band == band).toList();
    final hasSpectrum = nearbyAps.isNotEmpty;

    final candidateChannels = is6G
        ? const [5, 21, 37, 53, 69, 85, 101, 117]
        : (is5G
            ? const [36, 40, 44, 48, 149, 153, 157, 161]
            : const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
    final recommendPool = is6G
        ? const [5, 21, 37, 53, 69, 85, 101, 117]
        : (is5G
            ? const [36, 40, 44, 48, 149, 153, 157, 161]
            : const [1, 6, 11]);

    int interferenceFor(int ch) {
      int score = 0;
      for (final ap in bandAps) {
        final apCh = ap.channel;
        if (apCh == null) continue;
        final diff = (apCh - ch).abs();
        if (is5G || is6G) {
          if (diff == 0) score += 3;
        } else {
          // 2.4 GHz 20MHz channels overlap ±2 channels
          if (diff == 0) {
            score += 3;
          } else if (diff == 1) {
            score += 2;
          } else if (diff == 2) {
            score += 1;
          }
        }
      }
      return score;
    }

    int? bestCh;
    int bestScore = 1 << 30;
    if (hasSpectrum) {
      for (final ch in recommendPool) {
        final s = interferenceFor(ch);
        if (s < bestScore) {
          bestScore = s;
          bestCh = ch;
        }
      }
    }

    final loads = candidateChannels.map((ch) {
      final exactCount = bandAps.where((ap) => ap.channel == ch).length;
      return ChannelLoadEntry(
        channel: ch,
        apCount: exactCount,
        interferenceScore: interferenceFor(ch),
        isCurrentChannel: currentCh == ch,
        isRecommended: bestCh == ch,
      );
    }).toList();

    int overlapping = 0;
    if (currentCh != null && hasSpectrum) {
      for (final ap in bandAps) {
        final apCh = ap.channel;
        if (apCh == null) continue;
        // Exclude own AP if SSID matches and channel is identical (keep other neighbors)
        if (ap.ssid.toLowerCase() == ssid.toLowerCase() && apCh == currentCh) {
          continue;
        }
        final diff = (apCh - currentCh).abs();
        if ((is5G || is6G) ? diff == 0 : diff <= 2) {
          overlapping++;
        }
      }
    }

    ChannelCongestionLevel congestion = ChannelCongestionLevel.clear;
    if (hasSpectrum) {
      if (overlapping >= 4) {
        congestion = ChannelCongestionLevel.crowded;
      } else if (overlapping >= 2) {
        congestion = ChannelCongestionLevel.moderate;
      }
    }

    return WifiRadioHealthReport(
      ssid: ssid,
      securityProtocol: displayProtocol,
      encryptionGrade: grade,
      band: band,
      currentChannel: currentCh,
      rssiDbm: context?.rssiDbm,
      linkSpeedMbps: context?.linkSpeedMbps,
      nearbyAps: nearbyAps,
      channelLoads: loads,
      recommendedChannel: bestCh,
      congestionLevel: congestion,
      overlappingNeighbors: overlapping,
      hasSpectrumData: hasSpectrum,
    );
  }

  static Future<WifiRadioHealthReport> runLiveCheck(
    NetworkContext? context,
  ) async {
    final raw = await AndroidLanBridge.getWifiSpectrumScan();
    final aps = raw
        .map((m) => NearbyWifiAp(
              ssid: m['ssid']?.toString() ?? '',
              bssid: m['bssid']?.toString() ?? '',
              frequencyMhz: (m['freqMhz'] is num) ? (m['freqMhz'] as num).toInt() : 0,
              levelDbm: (m['levelDbm'] is num) ? (m['levelDbm'] as num).toInt() : -90,
              capabilities: m['capabilities']?.toString() ?? '',
            ))
        .where((ap) => ap.frequencyMhz > 0)
        .toList();
    return analyze(context: context, nearbyAps: aps);
  }

  static WifiRadioHealthReport demoReport() {
    final demoCtx = NetworkContext(
      localIp: '192.168.1.105',
      subnetPrefix: '192.168.1',
      gatewayIp: '192.168.1.1',
      wifiSsid: 'Demo-SmartHome-WiFi',
      frequencyMhz: 2437, // Channel 6
      linkSpeedMbps: 300,
      rssiDbm: -54,
      securityType: 'WPA2',
    );
    const demoAps = [
      NearbyWifiAp(ssid: 'Demo-SmartHome-WiFi', bssid: '10:00:00:00:00:01', frequencyMhz: 2437, levelDbm: -54, capabilities: '[WPA2-PSK-CCMP][ESS]'),
      NearbyWifiAp(ssid: 'Neighbor-Unifi-6A', bssid: '10:00:00:00:00:02', frequencyMhz: 2437, levelDbm: -68, capabilities: '[WPA2-PSK-CCMP][ESS]'),
      NearbyWifiAp(ssid: 'Neighbor-Maxis-6B', bssid: '10:00:00:00:00:03', frequencyMhz: 2437, levelDbm: -71, capabilities: '[WPA2-PSK-CCMP][ESS]'),
      NearbyWifiAp(ssid: 'Neighbor-Time-5', bssid: '10:00:00:00:00:04', frequencyMhz: 2432, levelDbm: -74, capabilities: '[WPA2-PSK-CCMP][ESS]'),
      NearbyWifiAp(ssid: 'Neighbor-Deco-7', bssid: '10:00:00:00:00:05', frequencyMhz: 2442, levelDbm: -76, capabilities: '[WPA2-PSK-CCMP][SAE][ESS]'),
      NearbyWifiAp(ssid: 'Apt-12-WiFi', bssid: '10:00:00:00:00:06', frequencyMhz: 2412, levelDbm: -79, capabilities: '[WPA2-PSK-CCMP][ESS]'),
      NearbyWifiAp(ssid: 'Apt-14-WiFi', bssid: '10:00:00:00:00:07', frequencyMhz: 2412, levelDbm: -81, capabilities: '[WPA2-PSK-CCMP][ESS]'),
    ];
    return analyze(context: demoCtx, nearbyAps: demoAps);
  }
}

/// Builds standard Android/iOS camera-scannable WIFI QR payloads per ZXing specification.
class GuestWifiQrPayload {
  static String escapeField(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,')
        .replaceAll(':', r'\:')
        .replaceAll('"', r'\"');
  }

  /// Security values: `'WPA'` (covers WPA2/WPA3), `'WEP'`, or `'nopass'`
  static String build({
    required String ssid,
    required String password,
    String security = 'WPA',
    bool hidden = false,
  }) {
    final safeSsid = escapeField(ssid.trim());
    final sec = password.isEmpty ? 'nopass' : security;
    final safePass = sec == 'nopass' ? '' : escapeField(password);
    final hiddenPart = hidden ? 'H:true;' : '';
    return 'WIFI:T:$sec;S:$safeSsid;P:$safePass;$hiddenPart;';
  }

  /// Generates a strong, human-readable 12-character guest Wi-Fi password locally (0 cloud upload).
  static String generateStrongPassword({int length = 12}) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789@#';
    final rng = Random.secure();
    final buf = StringBuffer();
    for (int i = 0; i < length; i++) {
      buf.write(chars[rng.nextInt(chars.length)]);
    }
    return buf.toString();
  }
}

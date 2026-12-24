import '../models/device_model.dart';

class VendorLookupService {
  // High-frequency IEEE OUI prefixes for home routers, phones, TVs, cameras, and IoT hardware
  static const Map<String, String> _ouiVendors = {
    '70:4F:57': 'TP-Link Technologies',
    '1C:61:FB': 'TP-Link Technologies',
    '50:C7:BF': 'TP-Link Technologies',
    'B0:BE:76': 'TP-Link Technologies',
    '98:DA:C4': 'TP-Link Technologies',
    'E8:48:B8': 'TP-Link Technologies',
    '60:32:B1': 'TP-Link Technologies',
    'C0:3F:0E': 'NETGEAR / Samsung',
    '48:4C:A8': 'Huawei Technologies',
    '00:E0:FC': 'Huawei Technologies',
    '28:6E:D4': 'Huawei Technologies',
    '88:CE:FA': 'Huawei Technologies',
    'D8:6C:02': 'Belkin International',
    '00:1A:A8': 'Apple Inc.',
    '00:03:93': 'Apple Inc.',
    'F0:18:98': 'Apple Inc.',
    '3C:22:FB': 'Apple Inc.',
    'A4:83:E7': 'Apple Inc.',
    'BC:D0:74': 'Apple Inc.',
    'DC:A9:04': 'Apple Inc.',
    'AC:BC:32': 'Apple Inc.',
    '28:CF:E9': 'Apple Inc.',
    '00:1B:A9': 'HP Inc.',
    '3C:D9:2B': 'HP Inc.',
    'B4:2E:99': 'Gigabyte / Workstation PC',
    'B8:27:EB': 'Raspberry Pi Foundation',
    'DC:A6:32': 'Raspberry Pi Foundation',
    'E4:5F:01': 'Raspberry Pi Foundation',
    '24:0A:C4': 'Espressif IoT (ESP32)',
    '30:AE:A4': 'Espressif IoT (ESP32)',
    '84:F3:EB': 'Espressif IoT (ESP8266)',
    'A4:CF:12': 'Espressif IoT',
    'D8:F1:5B': 'Tuya Smart Inc.',
    '10:D5:61': 'Tuya Smart Inc.',
    '7C:F6:66': 'Tuya Smart Inc.',
    'C0:56:E3': 'Hikvision Digital',
    '44:19:B6': 'Hikvision Digital',
    '54:C4:15': 'Hikvision Digital',
    '3C:EF:8C': 'Dahua Technology',
    'E0:50:8B': 'Dahua Technology',
    '00:17:88': 'Philips Hue Smart Lighting',
    'EC:B5:FA': 'Philips Hue Smart Lighting',
    '64:90:C1': 'Xiaomi Communications',
    '28:6C:07': 'Xiaomi Communications',
    '78:11:DC': 'Xiaomi Communications',
    '50:EC:50': 'Xiaomi Communications',
    '04:CF:8C': 'Xiaomi Communications',
    '44:65:0D': 'Amazon Devices',
    'F0:F0:A4': 'Amazon Devices',
    '8C:49:62': 'Samsung Electronics',
    '5C:49:7D': 'Samsung Electronics',
    'D0:87:E2': 'Samsung Electronics',
    '24:FC:E5': 'Samsung Electronics',
    '04:5D:4B': 'Sony Corporation',
    '38:8C:50': 'LG Electronics',
    'A8:23:FE': 'LG Electronics',
    '04:D9:F5': 'ASUS',
    '2C:FD:A1': 'ASUS',
    'F0:79:59': 'ASUS',
    '78:8A:20': 'Ubiquiti Networks',
    'F0:9F:C2': 'Ubiquiti Networks',
    '00:11:32': 'Synology Inc.',
    '24:5E:BE': 'QNAP Systems',
    '5C:AA:FD': 'Sonos Audio',
    '30:F9:47': 'FiberHome (Unifi Router)',
    'BC:9D:4E': 'Skyworth Digital',
    'B8:50:D8': 'Xiaomi Communications',
    '40:3F:8C': 'TP-Link Technologies',
    '54:AF:97': 'TP-Link Technologies',
    '68:FF:7B': 'TP-Link Technologies',
  };

  /// Returns true when the IEEE Locally Administered (U/L) bit is set (modern iOS/Android private MAC).
  static bool isRandomizedMac(String? macAddress) {
    if (macAddress == null || macAddress.length < 2) return false;
    final clean = macAddress.trim().replaceAll('-', ':');
    final firstHex = clean.split(':').first;
    final firstByte = int.tryParse(firstHex, radix: 16);
    if (firstByte == null) return false;
    return (firstByte & 0x02) != 0;
  }

  static const List<String> _pcKeywords = [
    'macbook', 'imac', 'mac-mini', 'pc', 'desktop', 'laptop',
    'workstation', 'thinkpad', 'elitebook', 'pavilion', 'probook',
    'spectre', 'omen', 'envy', 'dell', 'lenovo', 'surface', 'windows',
  ];

  static bool _matchesKeyword(String text, List<String> tokens) {
    for (final token in tokens) {
      final pattern =
          RegExp('(^|[^a-z0-9])${RegExp.escape(token)}([^a-z0-9]|\$)');
      if (pattern.hasMatch(text)) return true;
    }
    return false;
  }

  static DeviceCategory inferCategory({
    required String ip,
    required String? gatewayIp,
    required List<int> openPorts,
    required String hostname,
    String? vendor,
    String? macAddress,
    int? ttl,
  }) {
    final lowerHost = '${hostname.toLowerCase()} ${(vendor ?? '').toLowerCase()}';

    final hasExplicitGateway = gatewayIp != null && gatewayIp.isNotEmpty;
    if ((hasExplicitGateway && ip == gatewayIp) ||
        (!hasExplicitGateway && (ip.endsWith('.1') || ip.endsWith('.254')))) {
      return DeviceCategory.gateway;
    }

    if (openPorts.contains(554) ||
        openPorts.contains(8554) ||
        openPorts.contains(37777) ||
        _matchesKeyword(lowerHost, [
          'cam', 'ipcam', 'camera', 'dahua', 'hikvision',
          'ezviz', 'imou', 'reolink', 'wyze', 'eufy', 'ring', 'nest-cam',
        ]) ||
        (_matchesKeyword(lowerHost, ['tapo']) &&
            (openPorts.contains(8000) ||
                openPorts.contains(2020) ||
                _matchesKeyword(lowerHost, ['c100', 'c200', 'c210', 'c310', 'c320', 'c500', 'cam'])))) {
      return DeviceCategory.smartCamera;
    }

    // Check explicit workstation ports/names before broad printer brand keywords (e.g. HP-Laptop)
    final looksLikePc = openPorts.contains(445) ||
        openPorts.contains(139) ||
        openPorts.contains(3389) ||
        _matchesKeyword(lowerHost, _pcKeywords);

    if (!looksLikePc &&
        (openPorts.contains(515) ||
            openPorts.contains(631) ||
            openPorts.contains(9100) ||
            _matchesKeyword(lowerHost, [
              'printer', 'laserjet', 'officejet', 'deskjet',
              'epson', 'hp', 'canon', 'brother', 'xerox',
            ]))) {
      return DeviceCategory.printer;
    }

    if (openPorts.contains(7000) ||
        openPorts.contains(8008) ||
        openPorts.contains(8009) ||
        openPorts.contains(1400) ||
        _matchesKeyword(lowerHost, [
          'tv', 'smarttv', 'webos', 'tizen', 'roku', 'chromecast',
          'appletv', 'apple-tv', 'bravia', 'shield', 'firetv', 'sonos',
        ])) {
      return DeviceCategory.entertainment;
    }

    if (openPorts.contains(62078) ||
        _matchesKeyword(lowerHost, [
          'iphone', 'ipad', 'android', 'galaxy', 'pixel',
          'oneplus', 'redmi', 'oppo', 'vivo', 'realme', 'honor',
        ])) {
      return DeviceCategory.phoneOrTablet;
    }

    if (looksLikePc || openPorts.contains(22)) {
      return DeviceCategory.computer;
    }

    if (openPorts.contains(1883) ||
        openPorts.contains(8883) ||
        openPorts.contains(5683) ||
        openPorts.contains(6668) ||
        openPorts.contains(1900) ||
        openPorts.contains(80) ||
        openPorts.contains(8080) ||
        _matchesKeyword(lowerHost, [
          'esp', 'esp32', 'esp8266', 'esphome', 'tuya', 'sonoff', 'hue',
          'wemo', 'tasmota', 'raspberry', 'raspberrypi', 'homeassistant',
          'aqara', 'mijia', 'yeelight', 'roborock', 'shelly',
          'miio', 'xiaomi', 'kasa', 'tapo', 'wiz', 'ewelink', 'matter', 'coap',
        ])) {
      return DeviceCategory.iotDevice;
    }

    // TCP/IP Stack TTL heuristic: Windows NT uses default TTL=128 (65..128)
    if (ttl != null && ttl > 64 && ttl <= 128) {
      return DeviceCategory.computer;
    }
    // Zero-open-port TTL<=64 client with hidden services is typically a modern iOS/Android mobile device
    if (ttl != null && ttl > 0 && ttl <= 64 && openPorts.isEmpty) {
      return DeviceCategory.phoneOrTablet;
    }

    return DeviceCategory.unknown;
  }

  static String inferVendor(
    String hostname,
    String ip,
    String? gatewayIp, {
    String? macAddress,
    List<int> openPorts = const [],
    String? hintedVendor,
    int? ttl,
  }) {
    if (hintedVendor != null && hintedVendor.trim().isNotEmpty) {
      return hintedVendor.trim();
    }

    if (macAddress != null && macAddress.length >= 8 && !isRandomizedMac(macAddress)) {
      final prefix =
          macAddress.trim().substring(0, 8).toUpperCase().replaceAll('-', ':');
      final ouiMatch = _ouiVendors[prefix];
      if (ouiMatch != null) return ouiMatch;
    }

    final lower = hostname.toLowerCase();

    if (openPorts.contains(62078) ||
        _matchesKeyword(
            lower, ['apple', 'iphone', 'macbook', 'ipad', 'imac', 'airpods', 'homepod'])) {
      return 'Apple Inc.';
    }
    if (_matchesKeyword(lower, ['samsung', 'galaxy', 'tizen'])) {
      return 'Samsung Electronics';
    }
    if (_matchesKeyword(lower, ['google', 'pixel', 'nest', 'chromecast'])) {
      return 'Google LLC';
    }
    if (_matchesKeyword(lower, ['amazon', 'echo', 'kindle', 'firetv'])) {
      return 'Amazon Devices';
    }
    if (_matchesKeyword(lower, ['tplink', 'tp-link', 'archer', 'tapo', 'deco'])) {
      return 'TP-Link Technologies';
    }
    if (_matchesKeyword(lower, ['asus', 'rt-ax', 'rt-ac', 'zenwifi'])) {
      return 'ASUS';
    }
    if (_matchesKeyword(lower, ['netgear', 'orbi', 'nighthawk'])) {
      return 'NETGEAR';
    }
    if (_matchesKeyword(lower, ['ubiquiti', 'ubnt'])) {
      return 'Ubiquiti Networks';
    }
    if (_matchesKeyword(lower, ['unifi', 'fiberhome'])) {
      return (ip == gatewayIp || ip.endsWith('.1'))
          ? 'TM Unifi / FiberHome'
          : 'Unifi Smart Media';
    }
    if (_matchesKeyword(lower, ['huawei', 'honor', 'hilink'])) {
      return 'Huawei Technologies';
    }
    if (_matchesKeyword(lower, ['belkin', 'wemo', 'linksys'])) {
      return 'Belkin International';
    }
    if (_matchesKeyword(lower, ['synology', 'diskstation', 'qnap'])) {
      return 'NAS Storage System';
    }
    if (openPorts.contains(1400) || _matchesKeyword(lower, ['sonos'])) {
      return 'Sonos Audio';
    }
    if (_matchesKeyword(lower, ['philips', 'hue'])) {
      return 'Philips Hue Smart Lighting';
    }
    if (_matchesKeyword(
        lower, ['xiaomi', 'mijia', 'redmi', 'aqara', 'roborock', 'yeelight'])) {
      return 'Xiaomi Ecosystem';
    }
    if (openPorts.contains(6668) || _matchesKeyword(lower, ['tuya', 'smartlife'])) {
      return 'Tuya Smart';
    }
    if (_matchesKeyword(lower, ['oppo', 'realme', 'oneplus'])) {
      return 'OPPO / OnePlus';
    }
    if (_matchesKeyword(lower, ['vivo', 'iqoo'])) {
      return 'Vivo Mobile';
    }
    if (_matchesKeyword(lower, ['lg', 'webos'])) {
      return 'LG Electronics';
    }
    if (_matchesKeyword(lower, ['skyworth'])) {
      return 'Skyworth Digital';
    }
    if (_matchesKeyword(lower, ['hisense'])) {
      return 'Hisense Visual';
    }
    if (_matchesKeyword(lower, ['tcl', 'roku'])) {
      return 'TCL / Roku Smart TV';
    }
    if (_matchesKeyword(lower, ['sony', 'bravia', 'playstation', 'ps5', 'ps4'])) {
      return 'Sony Corporation';
    }
    if ((openPorts.contains(8000) &&
            (openPorts.contains(554) ||
                _matchesKeyword(lower, ['cam', 'ipcam', 'dvr', 'nvr']))) ||
        _matchesKeyword(lower, ['hikvision', 'ezviz'])) {
      return 'Hikvision Digital';
    }
    if (openPorts.contains(37777) || _matchesKeyword(lower, ['dahua', 'imou'])) {
      return 'Dahua Technology';
    }
    if (_matchesKeyword(lower, ['reolink'])) {
      return 'Reolink Security';
    }
    if (_matchesKeyword(lower, ['wyze'])) {
      return 'Wyze Labs';
    }
    if (_matchesKeyword(lower, ['epson'])) {
      return 'Epson';
    }
    if (_matchesKeyword(lower, ['brother'])) {
      return 'Brother Industries';
    }
    if (_matchesKeyword(lower, ['canon'])) {
      return 'Canon';
    }
    if (_matchesKeyword(lower, ['hp', 'hewlett', 'laserjet', 'officejet'])) {
      return 'HP Inc.';
    }
    if (_matchesKeyword(lower, ['raspberry', 'raspberrypi'])) {
      return 'Raspberry Pi Foundation';
    }
    if (_matchesKeyword(lower, ['esp', 'esp32', 'esp8266', 'espressif', 'esphome'])) {
      return 'Espressif Systems';
    }

    final hasExplicitGw = gatewayIp != null && gatewayIp.isNotEmpty;
    if ((hasExplicitGw && ip == gatewayIp) ||
        (!hasExplicitGw && ip.endsWith('.1'))) {
      return 'Router / Network Gateway';
    }
    if (isRandomizedMac(macAddress)) {
      return 'Privacy-Randomized Device';
    }
    if (ttl != null && ttl > 64 && ttl <= 128) {
      return 'Microsoft Windows PC';
    }
    if (ttl != null && ttl > 0 && ttl <= 64 && openPorts.isEmpty) {
      return 'Privacy-Protected Mobile';
    }

    return 'Wi-Fi Connected Device';
  }

  /// Generates a friendly, non-generic fallback display name when a device hides its hostname
  static String smartFallbackName({
    required String ip,
    required DeviceCategory category,
    required String vendor,
    required bool isLocalPhone,
    required bool isGateway,
    String? model,
    String? localPhoneName,
  }) {
    if (isLocalPhone) {
      return (localPhoneName != null && localPhoneName.trim().isNotEmpty)
          ? '$localPhoneName (This Phone)'
          : 'This Mobile Device';
    }
    if (isGateway) {
      return (vendor != 'Router / Network Gateway' &&
              vendor != 'Wi-Fi Connected Device')
          ? '$vendor Router'
          : 'Wi-Fi Gateway Router';
    }
    if (model != null && model.trim().isNotEmpty && model.length <= 36) {
      return model.trim();
    }
    final lastOctet = ip.split('.').last;
    if (vendor == 'Microsoft Windows PC') {
      return 'Windows PC / Laptop (.$lastOctet)';
    }
    if (vendor == 'Privacy-Protected Mobile') {
      return 'Phone / Private Device (.$lastOctet)';
    }
    final hasKnownBrand = vendor != 'Wi-Fi Connected Device' &&
        vendor != 'Router / Network Gateway' &&
        vendor != 'Generic Device';

    switch (category) {
      case DeviceCategory.smartCamera:
        return hasKnownBrand ? '$vendor Camera (.$lastOctet)' : 'Smart Camera (.$lastOctet)';
      case DeviceCategory.printer:
        return hasKnownBrand ? '$vendor Printer (.$lastOctet)' : 'Network Printer (.$lastOctet)';
      case DeviceCategory.entertainment:
        return hasKnownBrand ? '$vendor TV / Media (.$lastOctet)' : 'Smart TV / Media (.$lastOctet)';
      case DeviceCategory.phoneOrTablet:
        return hasKnownBrand ? '$vendor Mobile (.$lastOctet)' : 'Mobile Device (.$lastOctet)';
      case DeviceCategory.computer:
        return hasKnownBrand ? '$vendor Computer (.$lastOctet)' : 'Computer / PC (.$lastOctet)';
      case DeviceCategory.iotDevice:
        return hasKnownBrand ? '$vendor Smart Device (.$lastOctet)' : 'Smart Home Device (.$lastOctet)';
      case DeviceCategory.gateway:
        return 'Wi-Fi Gateway Router';
      case DeviceCategory.unknown:
        return hasKnownBrand ? '$vendor Device (.$lastOctet)' : 'Wi-Fi Device (.$lastOctet)';
    }
  }
}

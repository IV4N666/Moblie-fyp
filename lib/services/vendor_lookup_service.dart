import '../models/device_model.dart';

class VendorLookupService {
  // Curated high-frequency IEEE OUI prefixes for home routers, cameras, and IoT hardware
  static const Map<String, String> _ouiVendors = {
    '70:4F:57': 'TP-Link Technologies',
    '1C:61:FB': 'TP-Link Technologies',
    '50:C7:BF': 'TP-Link Technologies',
    'B0:BE:76': 'TP-Link Technologies',
    'C0:3F:0E': 'NETGEAR / Samsung',
    '48:4C:A8': 'Huawei Technologies',
    '00:E0:FC': 'Huawei Technologies',
    'D8:6C:02': 'Belkin International',
    '00:1A:A8': 'Apple Inc.',
    '00:03:93': 'Apple Inc.',
    'F0:18:98': 'Apple Inc.',
    '3C:22:FB': 'Apple Inc.',
    '00:1B:A9': 'HP Inc.',
    '3C:D9:2B': 'HP Inc.',
    'B4:2E:99': 'Gigabyte / Workstation PC',
    'B8:27:EB': 'Raspberry Pi Foundation',
    'DC:A6:32': 'Raspberry Pi Foundation',
    '24:0A:C4': 'Espressif IoT (ESP32)',
    '30:AE:A4': 'Espressif IoT (ESP32)',
    '84:F3:EB': 'Espressif IoT (ESP8266)',
    'C0:56:E3': 'Hikvision Digital',
    '44:19:B6': 'Hikvision Digital',
    '3C:EF:8C': 'Dahua Technology',
    'E0:50:8B': 'Dahua Technology',
    '00:17:88': 'Philips Hue Smart Lighting',
    'EC:B5:FA': 'Philips Hue Smart Lighting',
    '64:90:C1': 'Xiaomi Communications',
    '28:6C:07': 'Xiaomi Communications',
    '44:65:0D': 'Amazon Devices',
    'F0:F0:A4': 'Amazon Devices',
  };

  static bool _matchesKeyword(String text, List<String> tokens) {
    for (final token in tokens) {
      final pattern = RegExp('(^|[^a-z0-9])${RegExp.escape(token)}([^a-z0-9]|\$)');
      if (pattern.hasMatch(text)) return true;
    }
    return false;
  }

  /// Heuristically classifies the device and detects brand from IP position, open ports, MAC, and hostnames
  static DeviceCategory inferCategory({
    required String ip,
    required String? gatewayIp,
    required List<int> openPorts,
    required String hostname,
    String? macAddress,
  }) {
    final lowerHost = hostname.toLowerCase();

    // 1. Gateway Detection
    if (ip == gatewayIp || ip.endsWith('.1') || ip.endsWith('.254')) {
      return DeviceCategory.gateway;
    }

    // 2. Smart Cameras
    if (openPorts.contains(554) ||
        openPorts.contains(8554) ||
        openPorts.contains(37777) ||
        openPorts.contains(2323) ||
        _matchesKeyword(lowerHost, [
          'cam',
          'ipcam',
          'camera',
          'tapo',
          'dahua',
          'hikvision',
          'reolink',
          'wyze',
          'eufy',
          'ring',
          'nest-cam',
        ])) {
      return DeviceCategory.smartCamera;
    }

    // 3. Network Printers
    if (openPorts.contains(515) ||
        openPorts.contains(631) ||
        openPorts.contains(9100) ||
        _matchesKeyword(lowerHost, [
          'printer',
          'laserjet',
          'officejet',
          'deskjet',
          'epson',
          'hp',
          'canon',
          'brother',
          'xerox',
        ])) {
      return DeviceCategory.printer;
    }

    // 4. Smart TV / Media streaming
    if (openPorts.contains(7000) ||
        openPorts.contains(8008) ||
        openPorts.contains(8009) ||
        _matchesKeyword(lowerHost, [
          'tv',
          'smarttv',
          'roku',
          'chromecast',
          'appletv',
          'apple-tv',
          'bravia',
          'shield',
          'firetv',
          'sonos',
        ])) {
      return DeviceCategory.entertainment;
    }

    // 5. Workstations / Computers
    if (openPorts.contains(445) ||
        openPorts.contains(3389) ||
        openPorts.contains(22) ||
        _matchesKeyword(lowerHost, [
          'macbook',
          'imac',
          'pc',
          'desktop',
          'laptop',
          'workstation',
          'thinkpad',
          'dell',
          'lenovo',
          'surface',
        ])) {
      return DeviceCategory.computer;
    }

    // 6. Mobile Devices
    if (_matchesKeyword(lowerHost, [
      'iphone',
      'ipad',
      'android',
      'galaxy',
      'pixel',
      'oneplus',
      'redmi',
    ])) {
      return DeviceCategory.phoneOrTablet;
    }

    // 7. Generic IoT / Smart Home
    if (openPorts.contains(1883) ||
        openPorts.contains(8883) ||
        openPorts.contains(5683) ||
        openPorts.contains(1900) ||
        openPorts.contains(80) ||
        openPorts.contains(8080) ||
        _matchesKeyword(lowerHost, [
          'esp',
          'esp32',
          'esp8266',
          'tuya',
          'sonoff',
          'hue',
          'wemo',
          'tasmota',
          'raspberry',
          'raspberrypi',
          'homeassistant',
          'aqara',
          'mijia',
        ])) {
      return DeviceCategory.iotDevice;
    }

    return DeviceCategory.unknown;
  }

  /// Identifies manufacturer name from MAC OUI, hostname cues, and IP
  static String inferVendor(
    String hostname,
    String ip,
    String? gatewayIp, {
    String? macAddress,
  }) {
    if (macAddress != null && macAddress.length >= 8) {
      final prefix = macAddress.substring(0, 8).toUpperCase().replaceAll('-', ':');
      final ouiMatch = _ouiVendors[prefix];
      if (ouiMatch != null) return ouiMatch;
    }

    final lower = hostname.toLowerCase();

    if (_matchesKeyword(lower, ['apple', 'iphone', 'macbook', 'ipad', 'imac', 'airpods'])) {
      return 'Apple Inc.';
    }
    if (_matchesKeyword(lower, ['samsung', 'galaxy'])) {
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
    if (_matchesKeyword(lower, ['asus', 'rt-ax', 'rt-ac'])) {
      return 'ASUS';
    }
    if (_matchesKeyword(lower, ['netgear', 'orbi', 'nighthawk'])) {
      return 'NETGEAR';
    }
    if (_matchesKeyword(lower, ['ubiquiti', 'unifi', 'ubnt'])) {
      return 'Ubiquiti Networks';
    }
    if (_matchesKeyword(lower, ['huawei', 'honor'])) {
      return 'Huawei Technologies';
    }
    if (_matchesKeyword(lower, ['belkin', 'wemo', 'linksys'])) {
      return 'Belkin International';
    }
    if (_matchesKeyword(lower, ['synology', 'diskstation', 'qnap'])) {
      return 'NAS Storage System';
    }
    if (_matchesKeyword(lower, ['sonos'])) {
      return 'Sonos Audio';
    }
    if (_matchesKeyword(lower, ['philips', 'hue'])) {
      return 'Philips Hue Smart Lighting';
    }
    if (_matchesKeyword(lower, ['xiaomi', 'mijia', 'redmi', 'aqara', 'roborock'])) {
      return 'Xiaomi Ecosystem';
    }
    if (_matchesKeyword(lower, ['hikvision', 'ezviz'])) {
      return 'Hikvision Digital';
    }
    if (_matchesKeyword(lower, ['dahua', 'imou'])) {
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
    if (_matchesKeyword(lower, ['esp', 'esp32', 'esp8266', 'espressif'])) {
      return 'Espressif Systems';
    }

    if (ip == gatewayIp || ip.endsWith('.1')) {
      return 'Router / Network Gateway';
    }

    return 'Network Connected Device';
  }
}

import '../models/device_model.dart';

class VendorLookupService {
  // 235+ universal IEEE MA-L OUI prefixes (unicast + global: first byte & 0x03 == 0)
  // covering routers, mesh nodes, phones, PCs, TVs, cameras, printers & smart home IoT.
  static const Map<String, String> _ouiVendors = {
    // --- Routers, Mesh & ISP Gateways (Malaysia / Asia / Global) ---
    '70:4F:57': 'TP-Link Technologies',
    '1C:61:FB': 'TP-Link Technologies',
    '50:C7:BF': 'TP-Link Technologies',
    'B0:BE:76': 'TP-Link Technologies',
    '98:DA:C4': 'TP-Link Technologies',
    'E8:48:B8': 'TP-Link Technologies',
    '60:32:B1': 'TP-Link Technologies',
    '40:3F:8C': 'TP-Link Technologies',
    '54:AF:97': 'TP-Link Technologies',
    '68:FF:7B': 'TP-Link Technologies',
    '14:CC:20': 'TP-Link Technologies',
    'A0:F3:C1': 'TP-Link Technologies',
    'C0:25:E9': 'TP-Link Technologies',
    'F4:F2:6D': 'TP-Link Technologies',
    'AC:84:C6': 'TP-Link Technologies',
    'D8:07:B6': 'TP-Link Technologies',
    '30:B5:C2': 'TP-Link Technologies',
    'EC:08:6B': 'TP-Link Technologies',
    '04:D9:F5': 'ASUS',
    '2C:FD:A1': 'ASUS',
    'F0:79:59': 'ASUS',
    '08:60:6E': 'ASUS',
    '1C:87:2C': 'ASUS',
    '30:5A:3A': 'ASUS',
    '50:46:5D': 'ASUS',
    '74:D0:2B': 'ASUS',
    'B0:6E:BF': 'ASUS',
    'D4:5D:64': 'ASUS',
    'C0:3F:0E': 'NETGEAR',
    '20:4E:7F': 'NETGEAR',
    '28:C6:8E': 'NETGEAR',
    '44:94:FC': 'NETGEAR',
    '84:1B:5E': 'NETGEAR',
    'A0:21:B7': 'NETGEAR',
    'E0:46:9A': 'NETGEAR',
    '78:8A:20': 'Ubiquiti Networks',
    'F0:9F:C2': 'Ubiquiti Networks',
    '04:18:D6': 'Ubiquiti Networks',
    '24:A4:3C': 'Ubiquiti Networks',
    '44:D9:E7': 'Ubiquiti Networks',
    '80:2A:A8': 'Ubiquiti Networks',
    'B4:FB:E4': 'Ubiquiti Networks',
    'FC:EC:DA': 'Ubiquiti Networks',
    'D8:6C:02': 'Belkin International',
    '00:18:F8': 'Linksys / Belkin',
    '20:AA:4B': 'Linksys / Belkin',
    'C0:56:27': 'Linksys / Belkin',
    '14:91:82': 'Belkin International',
    '00:1C:F0': 'D-Link International',
    '1C:7E:E5': 'D-Link International',
    '28:10:7B': 'D-Link International',
    'B0:C5:54': 'D-Link International',
    'C8:BE:19': 'D-Link International',
    'C8:3A:35': 'Tenda Technology',
    '50:2B:73': 'Tenda Technology',
    'CC:2D:21': 'Tenda Technology',
    'D8:32:14': 'Tenda Technology',
    '30:F9:47': 'FiberHome (Unifi Router)',
    '00:0A:C2': 'FiberHome Telecommunication',
    '74:A7:8E': 'FiberHome Telecommunication',
    '00:19:C6': 'ZTE Corporation',
    '34:4B:50': 'ZTE Corporation',
    '54:22:F8': 'ZTE Corporation',
    '9C:D2:4B': 'ZTE Corporation',
    '48:4C:A8': 'Huawei Technologies',
    '00:E0:FC': 'Huawei Technologies',
    '28:6E:D4': 'Huawei Technologies',
    '88:CE:FA': 'Huawei Technologies',
    '04:F9:38': 'Huawei Technologies',
    '20:F3:A3': 'Huawei Technologies',
    '4C:54:99': 'Huawei Technologies',
    '70:72:3C': 'Huawei Technologies',
    'AC:E2:15': 'Huawei Technologies',
    'E0:24:7F': 'Huawei Technologies',
    '4C:5E:0C': 'MikroTik Router',
    '64:D1:54': 'MikroTik Router',
    'CC:2D:E0': 'MikroTik Router',
    'D4:01:C3': 'MikroTik Router',
    '00:1F:F3': 'Apple AirPort',
    '94:9F:3E': 'eero Mesh Wi-Fi',
    '30:FD:38': 'Google Nest Wi-Fi',
    '54:60:09': 'Google Nest / Home',
    'F4:F5:D8': 'Google LLC',
    'D8:EB:46': 'Google LLC',

    // --- Apple (iPhone, iPad, MacBook, Apple TV, HomePod) ---
    '00:1A:A8': 'Apple Inc.',
    '00:03:93': 'Apple Inc.',
    'F0:18:98': 'Apple Inc.',
    '3C:22:FB': 'Apple Inc.',
    'A4:83:E7': 'Apple Inc.',
    'BC:D0:74': 'Apple Inc.',
    'DC:A9:04': 'Apple Inc.',
    'AC:BC:32': 'Apple Inc.',
    '28:CF:E9': 'Apple Inc.',
    '04:0C:CE': 'Apple Inc.',
    '14:10:9F': 'Apple Inc.',
    '24:A0:74': 'Apple Inc.',
    '40:33:1A': 'Apple Inc.',
    '58:55:CA': 'Apple Inc.',
    '68:AB:1E': 'Apple Inc.',
    '78:31:C1': 'Apple Inc.',
    '88:66:5A': 'Apple Inc.',
    '98:01:A7': 'Apple Inc.',
    'A8:66:7F': 'Apple Inc.',
    'C8:2A:14': 'Apple Inc.',
    'D0:81:7A': 'Apple Inc.',
    'E0:B9:BA': 'Apple Inc.',
    'F4:5C:89': 'Apple Inc.',

    // --- Samsung (Phones, Tablets, Smart TVs, Appliances) ---
    '8C:49:62': 'Samsung Electronics',
    '5C:49:7D': 'Samsung Electronics',
    'D0:87:E2': 'Samsung Electronics',
    '24:FC:E5': 'Samsung Electronics',
    '00:16:32': 'Samsung Electronics',
    '10:1D:C0': 'Samsung Electronics',
    '20:13:E0': 'Samsung Electronics',
    '34:23:BA': 'Samsung Electronics',
    '50:01:BB': 'Samsung Electronics',
    '68:27:37': 'Samsung Electronics',
    '84:25:DB': 'Samsung Electronics',
    '94:35:0A': 'Samsung Electronics',
    'AC:5F:3E': 'Samsung Electronics',
    'CC:07:AB': 'Samsung Electronics',
    'F4:42:8F': 'Samsung Electronics',

    // --- Xiaomi / Redmi / Aqara / Roborock / Mijia ---
    '64:90:C1': 'Xiaomi Communications',
    '28:6C:07': 'Xiaomi Communications',
    '78:11:DC': 'Xiaomi Communications',
    '50:EC:50': 'Xiaomi Communications',
    '04:CF:8C': 'Xiaomi Communications',
    'B8:50:D8': 'Xiaomi Communications',
    '0C:1D:AF': 'Xiaomi Communications',
    '14:F6:5A': 'Xiaomi Communications',
    '34:CE:00': 'Xiaomi Communications',
    '58:44:98': 'Xiaomi Communications',
    '7C:1D:D9': 'Xiaomi Communications',
    '8C:BE:BE': 'Xiaomi Communications',
    '9C:99:A0': 'Xiaomi Communications',
    'C4:0B:CB': 'Xiaomi Communications',
    'F0:B4:29': 'Xiaomi Communications',
    '54:48:E6': 'Aqara / Lumi Smart Home',

    // --- OPPO, OnePlus, Realme, Vivo, Motorola ---
    'A0:93:47': 'OPPO Mobile',
    '2C:5B:B8': 'OPPO Mobile',
    '8C:0E:E3': 'OPPO Mobile',
    'C0:EE:FB': 'OnePlus Mobile',
    '94:65:2D': 'OnePlus Mobile',
    'AC:C1:EE': 'Vivo Mobile',
    '1C:48:CE': 'Vivo Mobile',
    '3C:A3:08': 'Vivo Mobile',
    '00:14:9A': 'Motorola Mobility',
    '14:30:C6': 'Motorola Mobility',
    '40:78:6A': 'Motorola Mobility',

    // --- PCs, Laptops, Chipsets & Game Consoles ---
    '00:1B:A9': 'HP Inc.',
    '3C:D9:2B': 'HP Inc.',
    '00:21:5A': 'HP Inc.',
    '10:60:4B': 'HP Inc.',
    '94:57:A5': 'HP Inc.',
    'B4:2E:99': 'Gigabyte / Workstation PC',
    '00:14:22': 'Dell Inc.',
    '18:03:73': 'Dell Inc.',
    '24:B6:FD': 'Dell Inc.',
    '54:BF:64': 'Dell Inc.',
    'D4:BE:D9': 'Dell Inc.',
    '00:21:CC': 'Lenovo',
    '28:D2:44': 'Lenovo',
    '54:EE:75': 'Lenovo',
    '98:FA:9B': 'Lenovo',
    '00:1B:21': 'Intel Corporate (Wi-Fi)',
    '3C:A9:F4': 'Intel Corporate (Wi-Fi)',
    '48:51:B7': 'Intel Corporate (Wi-Fi)',
    '60:57:18': 'Intel Corporate (Wi-Fi)',
    '7C:B0:C2': 'Intel Corporate (Wi-Fi)',
    'A4:C4:94': 'Intel Corporate (Wi-Fi)',
    'D8:FC:93': 'Intel Corporate (Wi-Fi)',
    '00:E0:4C': 'Realtek Semiconductor',
    '54:04:A6': 'ASUS Computer',
    '7C:1E:52': 'Microsoft Corporation',
    '28:18:78': 'Microsoft Surface / Xbox',
    '60:45:BD': 'Microsoft Xbox',
    '00:1F:32': 'Nintendo Co.',
    '7C:BB:8A': 'Nintendo Switch',
    '98:B6:E9': 'Nintendo Switch',
    'B8:27:EB': 'Raspberry Pi Foundation',
    'DC:A6:32': 'Raspberry Pi Foundation',
    'E4:5F:01': 'Raspberry Pi Foundation',
    '2C:CF:67': 'Raspberry Pi Foundation',

    // --- Smart TVs, Streaming Boxes & Home Audio ---
    '04:5D:4B': 'Sony Corporation',
    '00:1D:BA': 'Sony Corporation',
    '28:0D:FC': 'Sony PlayStation',
    '70:9E:29': 'Sony PlayStation',
    'A8:E3:EE': 'Sony Corporation',
    '38:8C:50': 'LG Electronics',
    'A8:23:FE': 'LG Electronics',
    '00:1E:75': 'LG Electronics',
    '10:68:3F': 'LG Electronics',
    '64:99:5D': 'LG Electronics',
    'BC:9D:4E': 'Skyworth Digital',
    '44:65:0D': 'Amazon Devices',
    'F0:F0:A4': 'Amazon Devices',
    '0C:47:C9': 'Amazon Devices',
    '34:D2:70': 'Amazon Echo / Fire TV',
    '74:C2:46': 'Amazon Devices',
    'AC:63:BE': 'Amazon Devices',
    'B0:A7:37': 'Roku Streaming',
    'C8:3A:6B': 'Roku Streaming',
    'DC:3A:5E': 'Roku Streaming',
    '5C:AA:FD': 'Sonos Audio',
    '00:0E:58': 'Sonos Audio',
    '78:28:CA': 'Sonos Audio',
    '94:9F:3F': 'Sonos Audio',
    '04:52:C7': 'Bose Corporation',
    '2C:41:A1': 'Bose Corporation',
    '48:B0:2D': 'NVIDIA Shield TV',
    '28:76:CD': 'Hisense Smart TV',
    '40:8B:07': 'TCL Smart TV',

    // --- Smart Cameras & Home Security ---
    'C0:56:E3': 'Hikvision Digital',
    '44:19:B6': 'Hikvision Digital',
    '54:C4:15': 'Hikvision Digital',
    '18:68:CB': 'Hikvision Digital',
    '28:57:BE': 'Hikvision Digital',
    'BC:AD:28': 'Hikvision Digital',
    'C4:2F:90': 'Hikvision Digital',
    '3C:EF:8C': 'Dahua Technology',
    'E0:50:8B': 'Dahua Technology',
    '14:A7:8B': 'Dahua Technology',
    '4C:11:BF': 'Dahua Technology',
    '90:02:A9': 'Dahua Technology',
    'A0:BD:1D': 'Dahua Technology',
    'EC:71:DB': 'Reolink Security',
    '2C:AA:8E': 'Wyze Labs',
    'D0:3F:27': 'Wyze Labs',
    '34:3E:A4': 'Ring Security',
    '50:14:79': 'Ring Security',
    '9C:76:13': 'Eufy / Anker Security',
    '8C:85:80': 'Eufy / Anker Security',
    '00:40:8C': 'Axis Communications',

    // --- Smart Home IoT Chips, Lights, Plugs & Appliances ---
    '24:0A:C4': 'Espressif IoT (ESP32)',
    '30:AE:A4': 'Espressif IoT (ESP32)',
    '84:F3:EB': 'Espressif IoT (ESP8266)',
    'A4:CF:12': 'Espressif IoT',
    '18:FE:34': 'Espressif IoT (ESP8266)',
    '5C:CF:7F': 'Espressif IoT (ESP8266)',
    '7C:9E:BD': 'Espressif IoT (ESP32)',
    '94:B9:7E': 'Espressif IoT (ESP32)',
    'B4:E6:2D': 'Espressif IoT (ESP32)',
    'C4:4F:33': 'Espressif IoT (ESP32)',
    'D8:A0:1D': 'Espressif IoT (ESP32)',
    'EC:FA:BC': 'Espressif IoT',
    'D8:F1:5B': 'Tuya Smart Inc.',
    '10:D5:61': 'Tuya Smart Inc.',
    '7C:F6:66': 'Tuya Smart Inc.',
    '50:8A:06': 'Tuya Smart Inc.',
    '84:E3:42': 'Tuya Smart Inc.',
    '00:17:88': 'Philips Hue Smart Lighting',
    'EC:B5:FA': 'Philips Hue Smart Lighting',
    'C8:2B:96': 'Shelly Smart Home',
    '48:3F:DA': 'Shelly / Espressif IoT',
    '34:EA:34': 'BroadLink Smart Home',
    '78:0F:77': 'BroadLink Smart Home',
    '48:E1:E9': 'Meross Smart Home',
    'C8:C9:A3': 'Dyson Smart Appliance',
    'D4:A6:51': 'Tuya / Smart Life',

    // --- Printers & NAS Storage ---
    '00:11:32': 'Synology Inc.',
    '90:09:D0': 'Synology Inc.',
    '24:5E:BE': 'QNAP Systems',
    '00:08:9B': 'QNAP Systems',
    '00:90:A9': 'Western Digital NAS',
    '00:1E:8F': 'Canon Printer',
    '18:0C:AC': 'Canon Printer',
    '88:87:17': 'Canon Printer',
    '00:26:AB': 'Epson Printer',
    '44:D2:44': 'Epson Printer',
    '64:EB:8C': 'Epson Printer',
    '00:80:77': 'Brother Industries',
    '30:05:5C': 'Brother Industries',
    '54:27:1E': 'Brother Industries',
    'B4:22:00': 'Brother Industries',
  };

  /// Exposes registered universal IEEE OUI prefixes for diagnostics & regression verification.
  static Iterable<String> get ouiPrefixes => _ouiVendors.keys;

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

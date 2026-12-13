import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../models/device_model.dart';
import '../models/security_model.dart';
import 'app_settings_service.dart';
import 'history_service.dart';
import 'vulnerability_db.dart';
import 'vendor_lookup_service.dart';

class ScannerProgress {
  final int completedHosts;
  final int totalHosts;
  final String currentScanningIp;
  final int devicesFound;
  final bool isCancelled;

  ScannerProgress({
    required this.completedHosts,
    required this.totalHosts,
    required this.currentScanningIp,
    required this.devicesFound,
    this.isCancelled = false,
  });

  double get ratio => totalHosts == 0 ? 0 : completedHosts / totalHosts;
}

class ScannerService {
  static const List<int> probePorts = [
    21, 22, 23, 69, 80, 161, 443, 445, 554, 1883, 1900, 2323,
    3306, 3389, 5353, 5432, 5683, 5900, 6379, 7000, 8008, 8080,
    8888, 9100, 27017,
  ];

  static const Map<int, String> portServiceNames = {
    21: 'FTP (Plaintext File Transfer)',
    22: 'SSH (Encrypted Remote Access)',
    23: 'Telnet (Unencrypted Terminal)',
    25: 'SMTP (Mail Transfer)',
    53: 'DNS (Domain Name Service)',
    69: 'TFTP (Trivial File Transfer)',
    80: 'HTTP (Unencrypted Web Interface)',
    110: 'POP3 (Mail Retrieval)',
    143: 'IMAP (Mail Service)',
    161: 'SNMP v1/v2 (Network Management)',
    443: 'HTTPS (Encrypted Web Interface)',
    445: 'SMB (Windows File Sharing)',
    554: 'RTSP (Camera Video Feed)',
    1883: 'MQTT (IoT Messaging - No TLS)',
    1900: 'UPnP / SSDP (Plug & Play)',
    1935: 'RTMP (Live Video Stream)',
    2323: 'IoT Telnet (Mirai Target)',
    3306: 'MySQL (Relational Database)',
    3389: 'RDP (Remote Desktop)',
    5353: 'mDNS / ZeroConf Discovery',
    5432: 'PostgreSQL (Database Service)',
    5683: 'CoAP (Constrained IoT Protocol)',
    5900: 'VNC (Remote Desktop)',
    6379: 'Redis (In-Memory Database)',
    7000: 'AirPlay (Media Streaming)',
    8000: 'Hikvision / HTTP Media',
    8008: 'Google Cast Service',
    8080: 'HTTP-Alt (Secondary Web Portal)',
    8081: 'MJPEG (WebCam Stream)',
    8443: 'HTTPS-Alt (Encrypted Web)',
    8554: 'RTSP-Alt (Camera Video)',
    8883: 'MQTTS (Encrypted IoT Broker)',
    8888: 'HTTP-Alt (Alternate Web Port)',
    9100: 'RAW JetDirect (Network Printer)',
    27017: 'MongoDB (NoSQL Database)',
    37777: 'Dahua DVR Surveillance',
  };

  static const Map<int, String> _portDescriptions = {
    21: 'Unencrypted file transfer protocol exposing credentials.',
    22: 'Encrypted administrative terminal shell.',
    23: 'Legacy terminal protocol sending cleartext passwords.',
    69: 'Trivial file transfer without authentication.',
    80: 'Standard web management interface without HTTPS.',
    161: 'Simple Network Management Protocol with weak community strings.',
    443: 'TLS encrypted secure web server.',
    445: 'Local network folder and file sharing.',
    554: 'Streaming video protocol commonly used by security cameras.',
    1883: 'IoT telemetry broker without SSL/TLS encryption.',
    1900: 'UPnP service capable of automatically opening router firewall ports.',
    2323: 'Alternate Telnet debug console frequently exploited by IoT botnets.',
    3306: 'Direct SQL database port listening on local network.',
    3389: 'Windows Remote Desktop protocol listening for logons.',
    5353: 'Local service discovery broadcasting device identity metadata.',
    5432: 'Direct PostgreSQL database connection endpoint.',
    5683: 'Constrained Application Protocol IoT messaging service.',
    5900: 'Graphical remote desktop without transport encryption.',
    6379: 'In-memory database server frequently lacking authentication.',
    7000: 'Apple AirPlay audio/video streaming receiver service.',
    8008: 'Chromecast audio/video casting endpoint.',
    8080: 'Secondary web portal or administration interface.',
    8888: 'Secondary development or HTTP proxy port.',
    9100: 'Unauthenticated direct network printing queue.',
    27017: 'Direct NoSQL document database listening on local network.',
  };

  static String serviceNameForPort(int port) =>
      portServiceNames[port] ?? 'Port $port';

  static String shortServiceNameForPort(int port) =>
      (portServiceNames[port] ?? 'TCP Service').split(' (').first;

  bool _isScanCancelled = false;

  void cancelScan() {
    _isScanCancelled = true;
  }

  static int compareIps(String a, String b) {
    final pa = a.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final pb = b.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    for (int i = 0; i < 4 && i < pa.length && i < pb.length; i++) {
      if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
    }
    return a.compareTo(b);
  }

  static DiscoveredDevice _hydrateSavedMetadata(DiscoveredDevice device) {
    final history = HistoryService();
    final savedAlias = history.getCustomAlias(device.ip);
    final savedTrust = history.isDeviceTrusted(device.ip);
    return device.copyWith(
      customAlias: savedAlias ?? device.customAlias,
      isTrusted: savedTrust || device.isTrusted,
    );
  }

  Future<List<DiscoveredDevice>> scanSubnet({
    required String subnetPrefix,
    required String localIp,
    required String gatewayIp,
    Function(ScannerProgress progress)? onProgress,
  }) async {
    _isScanCancelled = false;
    final List<DiscoveredDevice> discovered = [];
    const int totalHosts = 254;
    int completed = 0;

    final settings = AppSettingsService();
    final int batchSize = settings.maxParallelSockets.clamp(5, 25);
    final int timeoutMs = settings.portScanTimeoutMs;

    for (int batchStart = 1; batchStart <= totalHosts; batchStart += batchSize) {
      if (_isScanCancelled) {
        onProgress?.call(ScannerProgress(
          completedHosts: completed,
          totalHosts: totalHosts,
          currentScanningIp: '$subnetPrefix.$completed',
          devicesFound: discovered.length,
          isCancelled: true,
        ));
        break;
      }

      final int batchEnd = (batchStart + batchSize - 1 > totalHosts)
          ? totalHosts
          : batchStart + batchSize - 1;

      final results = await Future.wait([
        for (int i = batchStart; i <= batchEnd; i++)
          _probeHost(
            ip: '$subnetPrefix.$i',
            gatewayIp: gatewayIp,
            isLocalPhone: ('$subnetPrefix.$i' == localIp),
            perPortTimeoutMs: timeoutMs,
          ),
      ]);

      for (final device in results) {
        if (device != null) {
          discovered.add(_hydrateSavedMetadata(device));
        }
      }

      completed += (batchEnd - batchStart + 1);

      onProgress?.call(ScannerProgress(
        completedHosts: completed,
        totalHosts: totalHosts,
        currentScanningIp: '$subnetPrefix.$batchEnd',
        devicesFound: discovered.length,
        isCancelled: _isScanCancelled,
      ));
    }

    discovered.sort((a, b) {
      if (a.category == DeviceCategory.gateway &&
          b.category != DeviceCategory.gateway) return -1;
      if (b.category == DeviceCategory.gateway &&
          a.category != DeviceCategory.gateway) return 1;
      if (a.hasIssues && !b.hasIssues) return -1;
      if (!a.hasIssues && b.hasIssues) return 1;
      if (a.hasIssues &&
          b.hasIssues &&
          a.riskScoreDeduction != b.riskScoreDeduction) {
        return b.riskScoreDeduction.compareTo(a.riskScoreDeduction);
      }
      return compareIps(a.ip, b.ip);
    });

    return discovered;
  }

  Future<DiscoveredDevice> recheckHost({
    required String ip,
    String? mac,
    String? hostname,
    String? customAlias,
    bool isTrusted = false,
    DeviceCategory? category,
    String? vendor,
    String gatewayIp = '192.168.1.1',
    bool isLocalPhone = false,
  }) async {
    final probed = await _probeHost(
      ip: ip,
      gatewayIp: gatewayIp,
      isLocalPhone: isLocalPhone,
      perPortTimeoutMs: 280,
    );
    if (probed != null) {
      return _hydrateSavedMetadata(probed.copyWith(
        macAddress: mac,
        hostname: hostname,
        customAlias: customAlias,
        isTrusted: isTrusted,
        category: category,
        vendor: vendor,
      ));
    }
    return _hydrateSavedMetadata(DiscoveredDevice(
      ip: ip,
      macAddress: mac,
      hostname: hostname ?? 'Unknown Device',
      customAlias: customAlias,
      isTrusted: isTrusted,
      vendor: vendor ?? 'Generic Device',
      category: category ?? DeviceCategory.unknown,
      openPorts: const [],
      vulnerabilities: const [],
      responseTimeMs: 0,
    ));
  }

  static Future<String?> tryGrabBanner(Socket socket, String ip, int port) async {
    try {
      final completer = Completer<String?>();
      final buffer = <int>[];
      late StreamSubscription<List<int>> sub;

      sub = socket.listen(
        (chunk) {
          buffer.addAll(chunk);
          if (buffer.length >= 256 && !completer.isCompleted) {
            completer.complete(_extractCleanBanner(port, buffer));
          }
        },
        onError: (_) {
          if (!completer.isCompleted) completer.complete(null);
        },
        onDone: () {
          if (!completer.isCompleted) {
            completer.complete(
                buffer.isNotEmpty ? _extractCleanBanner(port, buffer) : null);
          }
        },
        cancelOnError: true,
      );

      if (port == 80 || port == 8080 || port == 8888) {
        socket.add(utf8.encode(
            'HEAD / HTTP/1.0\r\nHost: $ip\r\nConnection: close\r\n\r\n'));
      } else if (port == 554) {
        socket.add(
            utf8.encode('OPTIONS rtsp://$ip:$port/ RTSP/1.0\r\nCSeq: 1\r\n\r\n'));
      }

      final result = await completer.future
          .timeout(const Duration(milliseconds: 160), onTimeout: () {
        return buffer.isNotEmpty ? _extractCleanBanner(port, buffer) : null;
      });
      await sub.cancel();
      return result;
    } catch (_) {
      return null;
    }
  }

  static String? _extractCleanBanner(int port, List<int> bytes) {
    final raw = utf8.decode(bytes, allowMalformed: true).replaceAll('\r', '');
    final lines = raw
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;

    if (port == 80 || port == 8080 || port == 8888 || port == 554) {
      for (final l in lines) {
        if (l.toLowerCase().startsWith('server:')) {
          return '${lines.first} • $l';
        }
      }
    }
    final first = lines.first.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim();
    if (first.isEmpty) return null;
    return first.length > 64 ? '${first.substring(0, 64)}...' : first;
  }

  Future<DiscoveredDevice?> _probeHost({
    required String ip,
    required String gatewayIp,
    required bool isLocalPhone,
    int perPortTimeoutMs = 150,
  }) async {
    final stopwatch = Stopwatch()..start();
    final List<PortInfo> openPorts = [];
    final List<SecurityVulnerability> detectedVulns = [];

    // ponytail: 2-wave 13-port cap (~325 FDs max at 25 hosts), switch to global socket semaphore if probePorts >50
    const int portWaveSize = 13;
    for (int w = 0; w < probePorts.length; w += portWaveSize) {
      final waveEnd = (w + portWaveSize > probePorts.length)
          ? probePorts.length
          : w + portWaveSize;
      final wave = probePorts.sublist(w, waveEnd);

      await Future.wait(wave.map((port) async {
        try {
          final socket = await Socket.connect(
            ip,
            port,
            timeout: Duration(milliseconds: perPortTimeoutMs),
          );

          String? banner;
          if (const {21, 22, 80, 554, 8080, 8888}.contains(port)) {
            banner = await tryGrabBanner(socket, ip, port);
          }

          final isSecure = (port == 443 || port == 22 || port == 8443 || port == 8883);
          final vuln = VulnerabilityDatabase.getVulnerabilityForPort(port);
          if (vuln != null && vuln.penaltyPoints > 0) {
            detectedVulns.add(vuln);
          }

          openPorts.add(PortInfo(
            port: port,
            serviceName: serviceNameForPort(port),
            isSecure: isSecure,
            description: _portDescriptions[port] ?? 'Network service.',
            banner: banner,
          ));

          socket.destroy();
        } catch (_) {}
      }));
    }

    stopwatch.stop();

    if (openPorts.isEmpty && !isLocalPhone && ip != gatewayIp) {
      return null;
    }

    openPorts.sort((a, b) => a.port.compareTo(b.port));
    detectedVulns.sort((a, b) => b.penaltyPoints.compareTo(a.penaltyPoints));

    String hostname = 'Unknown Device';
    try {
      final hostLookup = await InternetAddress(ip).reverse().timeout(
            const Duration(milliseconds: 150),
          );
      hostname = hostLookup.host;
    } catch (_) {
      if (isLocalPhone) {
        hostname = 'This Mobile Device';
      } else if (ip == gatewayIp) {
        hostname = 'Wi-Fi Gateway Router';
      }
    }

    final category = isLocalPhone
        ? DeviceCategory.phoneOrTablet
        : VendorLookupService.inferCategory(
            ip: ip,
            gatewayIp: gatewayIp,
            openPorts: openPorts.map((p) => p.port).toList(),
            hostname: hostname,
          );

    final vendor = VendorLookupService.inferVendor(hostname, ip, gatewayIp);

    return DiscoveredDevice(
      ip: ip,
      hostname: hostname,
      vendor: vendor,
      category: category,
      openPorts: openPorts,
      vulnerabilities: detectedVulns,
      responseTimeMs: stopwatch.elapsedMilliseconds,
    );
  }

  static List<SecurityVulnerability> _lookupVulns(List<int> ports) {
    final list = ports
        .map((p) => VulnerabilityDatabase.getVulnerabilityForPort(p))
        .whereType<SecurityVulnerability>()
        .where((v) => v.penaltyPoints > 0)
        .toList();
    list.sort((a, b) => b.penaltyPoints.compareTo(a.penaltyPoints));
    return list;
  }

  static List<DiscoveredDevice> getDemoDevices(String subnetPrefix) {
    final raw = [
      DiscoveredDevice(
        ip: '$subnetPrefix.1',
        macAddress: '70:4F:57:12:34:56',
        hostname: 'TP-Link Archer Router',
        vendor: 'TP-Link Technologies',
        category: DeviceCategory.gateway,
        responseTimeMs: 2,
        openPorts: const [
          PortInfo(
            port: 80,
            serviceName: 'HTTP (Unencrypted Web Interface)',
            isSecure: false,
            description: 'Standard web management interface without HTTPS.',
            banner: 'HTTP/1.1 200 OK • Server: TP-Link HTTPD/2.4',
          ),
          PortInfo(
            port: 8080,
            serviceName: 'HTTP-Alt (Secondary Web Portal)',
            isSecure: false,
            description: 'Secondary web portal or administration interface.',
            banner: 'HTTP/1.1 401 Unauthorized • Server: uhttpd',
          ),
        ],
        vulnerabilities: _lookupVulns([80, 8080]),
      ),
      DiscoveredDevice(
        ip: '$subnetPrefix.100',
        macAddress: '1C:61:FB:AA:BB:CC',
        hostname: 'TP-Link Tapo IP Camera',
        vendor: 'TP-Link Technologies',
        category: DeviceCategory.smartCamera,
        responseTimeMs: 14,
        openPorts: const [
          PortInfo(
            port: 23,
            serviceName: 'Telnet (Unencrypted Terminal)',
            isSecure: false,
            description: 'Legacy terminal protocol sending cleartext passwords.',
            banner: 'BusyBox v1.31.1 built-in shell (login:)',
          ),
          PortInfo(
            port: 80,
            serviceName: 'HTTP (Unencrypted Web Interface)',
            isSecure: false,
            description: 'Standard web management interface without HTTPS.',
            banner: 'HTTP/1.1 200 OK • Server: GoAhead-Webs',
          ),
          PortInfo(
            port: 554,
            serviceName: 'RTSP (Camera Video Feed)',
            isSecure: false,
            description:
                'Streaming video protocol commonly used by security cameras.',
            banner: 'RTSP/1.0 200 OK • Public: OPTIONS, DESCRIBE, SETUP, PLAY',
          ),
        ],
        vulnerabilities: _lookupVulns([23, 80, 554]),
      ),
      DiscoveredDevice(
        ip: '$subnetPrefix.50',
        macAddress: 'C0:3F:0E:DD:EE:FF',
        hostname: 'Samsung Smart TV 65"',
        vendor: 'Samsung Electronics',
        category: DeviceCategory.entertainment,
        responseTimeMs: 11,
        openPorts: const [
          PortInfo(
            port: 443,
            serviceName: 'HTTPS (Encrypted Web Interface)',
            isSecure: true,
            description: 'TLS encrypted secure web server.',
            banner: 'TLSv1.3 Encrypted Endpoint',
          ),
          PortInfo(
            port: 8008,
            serviceName: 'Google Cast Service',
            isSecure: true,
            description: 'Chromecast audio/video casting endpoint.',
          ),
        ],
        vulnerabilities: const [],
        isTrusted: true,
      ),
      DiscoveredDevice(
        ip: '$subnetPrefix.120',
        macAddress: '48:4C:A8:11:22:33',
        hostname: 'Huawei Smart IoT Hub',
        vendor: 'Huawei Technologies',
        category: DeviceCategory.iotDevice,
        responseTimeMs: 8,
        openPorts: const [
          PortInfo(
            port: 80,
            serviceName: 'HTTP (Unencrypted Web Interface)',
            isSecure: false,
            description: 'Standard web management interface without HTTPS.',
            banner: 'HTTP/1.1 200 OK • Server: HiLink-IoT/1.0',
          ),
          PortInfo(
            port: 1883,
            serviceName: 'MQTT (IoT Messaging - No TLS)',
            isSecure: false,
            description: 'IoT telemetry broker without SSL/TLS encryption.',
            banner: 'MQTT v3.1.1 CONNACK (Cleartext Broker)',
          ),
        ],
        vulnerabilities: _lookupVulns([80, 1883]),
      ),
      DiscoveredDevice(
        ip: '$subnetPrefix.75',
        macAddress: 'D8:6C:02:AA:BB:11',
        hostname: 'Belkin WeMo Smart Plug',
        vendor: 'Belkin International',
        category: DeviceCategory.iotDevice,
        responseTimeMs: 7,
        openPorts: const [
          PortInfo(
            port: 80,
            serviceName: 'HTTP (Unencrypted Web Interface)',
            isSecure: false,
            description: 'Standard web management interface without HTTPS.',
            banner: 'HTTP/1.0 200 OK • Server: Unspecified, UPnP/1.0, WeMo',
          ),
        ],
        vulnerabilities: _lookupVulns([80]),
      ),
      DiscoveredDevice(
        ip: '$subnetPrefix.200',
        macAddress: '00:1A:A8:AA:BB:22',
        hostname: 'This Mobile Device (iPhone)',
        vendor: 'Apple Inc.',
        category: DeviceCategory.phoneOrTablet,
        responseTimeMs: 1,
        openPorts: const [
          PortInfo(
            port: 443,
            serviceName: 'HTTPS (Encrypted Web Interface)',
            isSecure: true,
            description: 'TLS encrypted secure web server.',
          ),
        ],
        vulnerabilities: const [],
        isTrusted: true,
      ),
      DiscoveredDevice(
        ip: '$subnetPrefix.101',
        macAddress: 'B4:2E:99:11:22:33',
        hostname: 'Home-Workstation-PC',
        vendor: 'Gigabyte / Workstation PC',
        category: DeviceCategory.computer,
        responseTimeMs: 4,
        openPorts: const [
          PortInfo(
            port: 445,
            serviceName: 'SMB (Windows File Sharing)',
            isSecure: false,
            description: 'Local network folder and file sharing.',
            banner: 'SMB2/3 Dialect Negotiate (Microsoft-DS)',
          ),
          PortInfo(
            port: 3389,
            serviceName: 'RDP (Remote Desktop)',
            isSecure: false,
            description:
                'Windows Remote Desktop protocol listening for logons.',
            banner: 'MS-RDPBCGR Terminal Server Listener',
          ),
        ],
        vulnerabilities: _lookupVulns([445, 3389]),
      ),
      DiscoveredDevice(
        ip: '$subnetPrefix.65',
        macAddress: '00:1B:A9:AA:BB:CC',
        hostname: 'HP LaserJet Network Printer',
        vendor: 'HP Inc.',
        category: DeviceCategory.printer,
        responseTimeMs: 9,
        openPorts: const [
          PortInfo(
            port: 80,
            serviceName: 'HTTP (Unencrypted Web Interface)',
            isSecure: false,
            description: 'Standard web management interface without HTTPS.',
            banner: 'HTTP/1.1 200 OK • Server: HP-ChaiSOE/1.0',
          ),
          PortInfo(
            port: 9100,
            serviceName: 'RAW JetDirect (Network Printer)',
            isSecure: false,
            description: 'Unauthenticated direct network printing queue.',
            banner: 'HP JetDirect PJL/RAW Spooler Ready',
          ),
        ],
        vulnerabilities: _lookupVulns([9100, 80]),
      ),
    ];

    return raw.map(_hydrateSavedMetadata).toList();
  }
}

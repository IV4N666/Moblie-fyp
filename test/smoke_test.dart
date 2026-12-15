import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_guardian_app/main.dart';
import 'package:wifi_guardian_app/models/device_model.dart';
import 'package:wifi_guardian_app/models/security_model.dart';
import 'package:wifi_guardian_app/services/anomaly_detection_service.dart';
import 'package:wifi_guardian_app/services/hidden_camera_service.dart';
import 'package:wifi_guardian_app/services/lan_identity_service.dart';
import 'package:wifi_guardian_app/services/network_info_service.dart';
import 'package:wifi_guardian_app/services/ping_service.dart';
import 'package:wifi_guardian_app/services/report_export_service.dart';
import 'package:wifi_guardian_app/services/scanner_service.dart';
import 'package:wifi_guardian_app/services/security_scoring_service.dart';
import 'package:wifi_guardian_app/services/vendor_lookup_service.dart';

void main() {
  test('core scoring, escaping, vendor, camera, and anomaly invariants', () {
    final demo = ScannerService.getDemoDevices('192.168.1');
    expect(demo.length, 8);

    // Printer vulnerabilities sorted highest penalty first (Port 80 -20 before 9100 -10)
    final printer = demo.firstWhere((d) => d.category == DeviceCategory.printer);
    expect(printer.vulnerabilities.first.affectedPort, 80);

    // Network hygiene score responds monotonically as risks are remediated
    final initial = SecurityScoringService.evaluateNetworkHealth(
      subnet: '192.168.1',
      localIp: '192.168.1.200',
      gatewayIp: '192.168.1.1',
      wifiSsid: 'Test-WiFi',
      devices: demo,
    );
    expect(initial.overallScore, inInclusiveRange(60, 74));
    expect(initial.tier, SecurityTier.fair);

    final afterCameraFixed = demo
        .map((d) => d.category == DeviceCategory.smartCamera
            ? d.copyWith(openPorts: const [], vulnerabilities: const [])
            : d)
        .toList();
    final improved = SecurityScoringService.evaluateNetworkHealth(
      subnet: '192.168.1',
      localIp: '192.168.1.200',
      gatewayIp: '192.168.1.1',
      wifiSsid: 'Test-WiFi',
      devices: afterCameraFixed,
    );
    expect(improved.overallScore, greaterThan(initial.overallScore));
    expect(improved.tier, SecurityTier.good);

    // Boundary-safe vendor matching & MAC OUI lookup
    expect(VendorLookupService.inferVendor('admin-pc', '192.168.1.40', '192.168.1.1'),
        isNot(contains('Xiaomi')));
    expect(VendorLookupService.inferVendor('dhcp-client', '192.168.1.41', '192.168.1.1'),
        isNot(contains('HP')));
    expect(
      VendorLookupService.inferVendor('unknown', '192.168.1.99', '192.168.1.1',
          macAddress: '1C:61:FB:11:22:33'),
      'TP-Link Technologies',
    );

    // RFC 4180 CSV & Markdown pipe escaping (e.g. Samsung Smart TV 65")
    expect(ReportExportService.escapeCsvField('Samsung Smart TV 65"'),
        '"Samsung Smart TV 65"""');
    expect(ReportExportService.escapeMdCell('TV | Living Room'),
        r'TV \| Living Room');
    expect(ReportExportService.generateJsonReport(initial),
        contains('"overallScore"'));

    // Empty vs active camera & anomaly detection
    expect(HiddenCameraService.analyzeFromInventory(const []).totalScanned, 0);
    expect(HiddenCameraService.analyzeFromInventory(demo).hasHiddenCameras, isTrue);
    final anomalies = AnomalyDetectionService.analyzeNetwork(demo);
    expect(anomalies.first.device.category, DeviceCategory.smartCamera);
    expect(anomalies.first.isAnomalous, isTrue);

    // RFC 3550 jitter math
    final now = DateTime.now();
    final stats = PingStatistics.calculate([
      PingSample(sequence: 1, latencyMs: 10, isSuccess: true, status: 'ok', timestamp: now),
      PingSample(sequence: 2, latencyMs: 20, isSuccess: true, status: 'ok', timestamp: now),
      PingSample(sequence: 3, latencyMs: 14, isSuccess: true, status: 'ok', timestamp: now),
    ]);
    expect(stats.jitterMs, 8.0);
    expect(stats.packetLossRate, 0.0);
  });

  test('LAN device liveness, Wi-Fi interface priority, and multi-protocol naming', () {
    // 1. Wi-Fi interface scoring prefers wlan0 192.168.x over cellular CGNAT & VPN tunnels
    expect(
      NetworkInfoService.scoreInterfaceName('wlan0', '192.168.1.25'),
      greaterThan(NetworkInfoService.scoreInterfaceName('rmnet_data0', '10.24.1.9')),
    );
    expect(
      NetworkInfoService.scoreInterfaceName('wlan0', '192.168.1.25'),
      greaterThan(NetworkInfoService.scoreInterfaceName('tun0', '10.8.0.2')),
    );
    expect(NetworkInfoService.isPrivateLanIpv4('192.168.68.1'), isTrue);
    expect(NetworkInfoService.isPrivateLanIpv4('8.8.8.8'), isFalse);

    // 2. Zero-open-port TCP RST (ECONNREFUSED) confirms host alive, whereas timeout does not
    expect(
      ScannerService.isAliveFromSocketError(
        SocketException('Connection refused',
            osError: OSError('Connection refused', 111)),
      ),
      isTrue,
    );
    expect(
      ScannerService.isAliveFromSocketError(
        SocketException('Refused', osError: OSError('', 10061)),
      ),
      isTrue,
    );
    expect(
      ScannerService.isAliveFromSocketError(
        SocketException('Timed out',
            osError: OSError('Connection timed out', 110)),
      ),
      isFalse,
    );

    // 3. RFC 6762 mDNS QU bit & RFC 1035 compressed DNS-PTR response decoding
    final arpa = LanIdentityService.buildReverseArpaName('192.168.1.23')!;
    expect(arpa, '23.1.168.192.in-addr.arpa');
    final mdnsQuery =
        LanIdentityService.buildDnsPtrQuery(arpa, txId: 0, unicastResponse: true);
    expect(mdnsQuery[2], 0x00); // mDNS flags = 0x0000
    expect(mdnsQuery[mdnsQuery.length - 2], 0x80); // QU unicast-response bit

    // Build synthetic DNS PTR answer reusing question offset 0xC00C -> "Ivan-iPhone.local"
    final respBuilder = BytesBuilder()
      ..add([0x47, 0x55, 0x81, 0x80, 0x00, 0x01, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00])
      ..add(mdnsQuery.sublist(12)) // Question section
      ..add([0xC0, 0x0C]) // Answer NAME pointer to question
      ..add([0x00, 0x0C, 0x00, 0x01, 0x00, 0x00, 0x00, 0x78]); // TYPE=PTR, CLASS=IN, TTL=120
    final rdata = <int>[
      11, ...'Ivan-iPhone'.codeUnits,
      5, ...'local'.codeUnits,
      0,
    ];
    respBuilder
      ..add([0x00, rdata.length])
      ..add(rdata);
    final decodedPtr = LanIdentityService.cleanHostname(
      LanIdentityService.parseDnsPtrResponse(respBuilder.toBytes()),
    );
    expect(decodedPtr, 'Ivan-iPhone');

    // 4. UPnP XML <friendlyName> & <manufacturer> extraction
    final upnp = LanIdentityService.parseUpnpXmlBody(
      '<root><device><friendlyName>TP-Link Archer AX55</friendlyName>'
      '<manufacturer>TP-Link Technologies</manufacturer>'
      '<modelName>Archer AX55</modelName></device></root>',
    );
    expect(upnp?.bestName, 'TP-Link Archer AX55');
    expect(upnp?.vendor, 'TP-Link Technologies');

    // 5. NetBIOS NBSTAT response parser (15-byte workstation name + 6-byte hardware MAC)
    final nbPkt = BytesBuilder()
      ..add(List<int>.filled(56, 0)) // Header + question + RR preamble
      ..addByte(1) // 1 NetBIOS name entry
      ..add('DESKTOP-HOME   '.codeUnits) // 15-char padded name
      ..add([0x00, 0x04, 0x00]) // 0x00 Workstation suffix, unique node flag
      ..add([0xB4, 0x2E, 0x99, 0xAA, 0xBB, 0xCC]); // 6-byte unit ID MAC
    final nb = LanIdentityService.parseNetBiosResponse(nbPkt.toBytes());
    expect(nb?.hostname, 'DESKTOP-HOME');
    expect(nb?.macAddress, 'B4:2E:99:AA:BB:CC');

    // 6. HTML <title> & hostname sanitizer + smart brand fallback
    expect(LanIdentityService.extractHtmlTitle('<html><title>Archer AX73</title></html>'),
        'Archer AX73');
    expect(LanIdentityService.extractHtmlTitle('<title>404 Not Found</title>'), isNull);
    expect(
      LanIdentityService.cleanHostname('Living Room TV._googlecast._tcp.local'),
      'Living Room TV',
    );
    expect(LanIdentityService.cleanHostname('192.168.1.55'), isNull);

    final appleVendor = VendorLookupService.inferVendor(
      '',
      '192.168.1.23',
      '192.168.1.1',
      openPorts: const [62078],
    );
    expect(appleVendor, 'Apple Inc.');
    expect(
      VendorLookupService.smartFallbackName(
        ip: '192.168.1.23',
        category: DeviceCategory.phoneOrTablet,
        vendor: appleVendor,
        isLocalPhone: false,
        isGateway: false,
      ),
      'Apple Inc. Mobile (.23)',
    );
  });

  testWidgets('app boots and renders main dashboard', (tester) async {
    await tester.pumpWidget(const WifiGuardianApp());
    expect(find.textContaining('Wi-Fi'), findsWidgets);
  });
}

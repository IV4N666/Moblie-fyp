import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_guardian_app/main.dart';
import 'package:wifi_guardian_app/models/device_model.dart';
import 'package:wifi_guardian_app/models/security_model.dart';
import 'package:wifi_guardian_app/services/anomaly_detection_service.dart';
import 'package:wifi_guardian_app/services/app_settings_service.dart';
import 'package:wifi_guardian_app/services/gateway_security_service.dart';
import 'package:wifi_guardian_app/services/hidden_camera_service.dart';
import 'package:wifi_guardian_app/services/history_service.dart';
import 'package:wifi_guardian_app/services/lan_identity_service.dart';
import 'package:wifi_guardian_app/services/local_ai_service.dart';
import 'package:wifi_guardian_app/services/network_info_service.dart';
import 'package:wifi_guardian_app/services/ping_service.dart';
import 'package:wifi_guardian_app/services/report_export_service.dart';
import 'package:wifi_guardian_app/services/scanner_service.dart';
import 'package:wifi_guardian_app/services/security_scoring_service.dart';
import 'package:wifi_guardian_app/services/vendor_lookup_service.dart';
import 'package:wifi_guardian_app/services/vulnerability_db.dart';
import 'package:wifi_guardian_app/services/wifi_radio_service.dart';

void main() {
  test('core scoring, escaping, vendor, camera, persistence, and anomaly invariants', () {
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
    expect(
      VendorLookupService.inferVendor('unifi-TV', '192.168.0.59', '192.168.0.1',
          hintedVendor: 'SkyworthDigital'),
      'SkyworthDigital',
    );

    // RFC 4180 CSV, Markdown, HTML & JSON report exports
    expect(ReportExportService.escapeCsvField('Samsung Smart TV 65"'),
        '"Samsung Smart TV 65"""');
    expect(ReportExportService.escapeMdCell('TV | Living Room'),
        r'TV \| Living Room');
    expect(ReportExportService.generateJsonReport(initial),
        contains('"overallScore"'));
    expect(ReportExportService.generateHtmlReport(initial),
        contains('<!DOCTYPE html>'));
    expect(ReportExportService.generateMarkdownReport(initial),
        contains('TP-Link Tapo IP Camera'));

    // Empty vs active camera & anomaly detection
    expect(HiddenCameraService.analyzeFromInventory(const []).totalScanned, 0);
    expect(HiddenCameraService.analyzeFromInventory(demo).hasHiddenCameras, isTrue);
    final anomalies = AnomalyDetectionService.analyzeNetwork(demo);
    expect(anomalies.first.device.category, DeviceCategory.smartCamera);
    expect(anomalies.first.isAnomalous, isTrue);

    // HistoryService alias, trust & fix-step checklist state
    final history = HistoryService();
    history.setCustomAlias('192.168.99.88', 'Living Room Plug');
    expect(history.getCustomAlias('192.168.99.88'), 'Living Room Plug');
    history.setCustomAlias('192.168.99.88', '');
    expect(history.getCustomAlias('192.168.99.88'), isNull);
    history.setDeviceTrusted('192.168.99.88', true);
    expect(history.isDeviceTrusted('192.168.99.88'), isTrue);
    history.setDeviceTrusted('192.168.99.88', false);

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

  test('LAN device liveness, Wi-Fi interface priority, MAC cleaning, and 6-protocol naming', () {
    // 1. Wi-Fi interface scoring & host target normalization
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
    expect(NetworkInfoService.normalizeTargetHost('http://192.168.0.1:8080/admin'),
        '192.168.0.1');
    expect(NetworkInfoService.normalizeTargetHost('999.168.0.1'), isNull);

    // 2. MAC address normalization & privacy placeholder rejection (e.g. Chromecast 00:00:00:00:00:00)
    expect(LanIdentityService.cleanMacAddress('00:00:00:00:00:00'), isNull);
    expect(LanIdentityService.cleanMacAddress('ff:ff:ff:ff:ff:ff'), isNull);
    expect(LanIdentityService.cleanMacAddress('b4-2e-99-aa-bb-cc'),
        'B4:2E:99:AA:BB:CC');

    // 3. Zero-open-port TCP RST (ECONNREFUSED) confirms host alive, whereas timeout does not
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

    // 4. RFC 6762 mDNS QU bit & RFC 1035 compressed DNS-PTR response decoding
    final arpa = LanIdentityService.buildReverseArpaName('192.168.1.23')!;
    expect(arpa, '23.1.168.192.in-addr.arpa');
    final mdnsQuery =
        LanIdentityService.buildDnsPtrQuery(arpa, txId: 0, unicastResponse: true);
    expect(mdnsQuery[2], 0x00); // mDNS flags = 0x0000
    expect(mdnsQuery[mdnsQuery.length - 2], 0x80); // QU unicast-response bit

    final respBuilder = BytesBuilder()
      ..add([0x47, 0x55, 0x81, 0x80, 0x00, 0x01, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00])
      ..add(mdnsQuery.sublist(12))
      ..add([0xC0, 0x0C])
      ..add([0x00, 0x0C, 0x00, 0x01, 0x00, 0x00, 0x00, 0x78]);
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

    // 5. Real-world UPnP XML (<friendlyName>unifi-TV</friendlyName>) & NetBIOS NBSTAT
    final upnp = LanIdentityService.parseUpnpXmlBody(
      '<?xml version="1.0"?><root><device>'
      '<friendlyName>unifi-TV</friendlyName>'
      '<manufacturer>SkyworthDigital</manufacturer>'
      '<modelName>unifi-TV</modelName></device></root>',
    );
    expect(upnp?.bestName, 'unifi-TV');
    expect(upnp?.vendor, 'SkyworthDigital');

    final nbPkt = BytesBuilder()
      ..add(List<int>.filled(56, 0))
      ..addByte(1)
      ..add('DESKTOP-HOME   '.codeUnits)
      ..add([0x00, 0x04, 0x00])
      ..add([0xB4, 0x2E, 0x99, 0xAA, 0xBB, 0xCC]);
    final nb = LanIdentityService.parseNetBiosResponse(nbPkt.toBytes());
    expect(nb?.hostname, 'DESKTOP-HOME');
    expect(nb?.macAddress, 'B4:2E:99:AA:BB:CC');

    // 6. HTML <title> error filtering, JS redirect login title & smart brand/TTL fallback
    expect(LanIdentityService.extractHtmlTitle('<html><title>Archer AX73</title></html>'),
        'Archer AX73');
    expect(LanIdentityService.extractHtmlTitle('<TITLE>Unifi Login</TITLE>'), 'Unifi');
    expect(
      LanIdentityService.extractHtmlRedirectPath(
        '<script>top.location.replace("/cgi-bin/index2.asp");</script>',
      ),
      '/cgi-bin/index2.asp',
    );
    expect(LanIdentityService.extractHtmlTitle('<title>404 Not Found</title>'), isNull);
    expect(LanIdentityService.extractHtmlTitle('<title>401 Unauthorized</title>'), isNull);
    expect(LanIdentityService.extractHtmlTitle('<title>Index of /</title>'), isNull);

    // Reject Spotify Connect 16-hex IDs & raw UUIDs while stripping Cast UUID suffixes
    expect(LanIdentityService.cleanHostname('f896da3be1b2525b'), isNull);
    expect(
      LanIdentityService.cleanHostname('4027bd7b-b31f-0ffe-cb3a-8f891d6ec9c7'),
      isNull,
    );
    expect(
      LanIdentityService.cleanHostname(
        'unifi-TV-4027bd7bb31f0ffecb3a8f891d6ec9c7._googlecast._tcp.local',
      ),
      'unifi-TV',
    );
    final tvHint = HostIdentityHint()
      ..friendlyName = 'f896da3be1b2525b'
      ..explicitName = 'unifi-TV';
    expect(tvHint.bestName, 'unifi-TV');

    expect(
      LanIdentityService.cleanHostname('Living Room TV._googlecast._tcp.local'),
      'Living Room TV',
    );
    expect(LanIdentityService.cleanHostname('192.168.1.55'), isNull);

    // ICMP Ping TTL fingerprinting (TTL=128 -> Windows PC, TTL=64 -> Mobile/Private)
    final winPing = LanIdentityService.parsePingOutput(
      'Reply from 192.168.0.98: bytes=32 time=12ms TTL=128',
    );
    expect(winPing.alive, isTrue);
    expect(winPing.ttl, 128);
    expect(
      VendorLookupService.inferCategory(
        ip: '192.168.0.98',
        gatewayIp: '192.168.0.1',
        openPorts: const [],
        hostname: '',
        ttl: winPing.ttl,
      ),
      DeviceCategory.computer,
    );
    final winVendor = VendorLookupService.inferVendor(
      '',
      '192.168.0.98',
      '192.168.0.1',
      ttl: winPing.ttl,
    );
    expect(
      VendorLookupService.smartFallbackName(
        ip: '192.168.0.98',
        category: DeviceCategory.computer,
        vendor: winVendor,
        isLocalPhone: false,
        isGateway: false,
      ),
      'Windows PC / Laptop (.98)',
    );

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

  test('CIDR subnet math, IoT broadcast parsers & missed-device discovery protocols', () {
    // /24 home router
    final home = NetworkContext(
      localIp: '192.168.0.196',
      subnetPrefix: '192.168.0',
      gatewayIp: '192.168.0.1',
      wifiSsid: 'Test',
    );
    expect(home.broadcastIp, '192.168.0.255');
    expect(home.hostIpsToScan().length, 254);
    expect(home.containsIp('192.168.0.208'), isTrue);
    expect(home.containsIp('192.168.1.5'), isFalse);

    // /22 TP-Link Deco / Eero mesh: phone on .70.x must still see devices + router on .68.x
    final mesh = NetworkContext(
      localIp: '192.168.70.15',
      subnetPrefix: '192.168.70',
      gatewayIp: '192.168.68.1',
      wifiSsid: 'Mesh',
      prefixLength: 22,
    );
    expect(mesh.broadcastIp, '192.168.71.255');
    expect(mesh.containsIp('192.168.68.55'), isTrue);
    expect(mesh.hostIpsToScan().length, 1022);
    expect(NetworkInfoService.submaskToPrefixLength('255.255.252.0'), 22);
    expect(NetworkInfoService.submaskToPrefixLength(null), 24);

    // Real Xiaomi miIO :54321 reply captured from 192.168.0.98 on the user's Wi-Fi
    final hex = '21310020000000002c93ff480000dfb1ffffffffffffffffffffffffffffffff';
    final miBytes = Uint8List.fromList([
      for (int i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
    final mi = LanIdentityService.parseMiioResponse(miBytes);
    expect(mi?.vendor, 'Xiaomi Ecosystem');
    expect(mi?.model, contains('2C93FF48'));
    expect(LanIdentityService.miioHelloPacket.length, 32);

    // TP-Link Kasa XOR-autokey query decodes to the exact get_sysinfo JSON
    expect(
      LanIdentityService.decodeTpLinkXor(LanIdentityService.tpLinkKasaQueryPacket),
      '{"system":{"get_sysinfo":{}}}',
    );

    // WS-Discovery: Windows PC vs ONVIF camera
    expect(
      LanIdentityService.parseWsDiscoveryResponse('<soap:Envelope><d:ProbeMatches/></soap:Envelope>')?.vendor,
      'Microsoft Windows PC',
    );
    expect(
      LanIdentityService.parseWsDiscoveryResponse(
        '<ProbeMatches><Scopes>onvif://www.onvif.org/name/Tapo_C200</Scopes></ProbeMatches>',
      )?.model,
      'Tapo_C200',
    );

    // TP-Link OUI from the real stealth device at 192.168.0.208
    expect(
      VendorLookupService.inferVendor('', '192.168.0.208', '192.168.0.1',
          macAddress: '40:3F:8C:F9:17:2D'),
      'TP-Link Technologies',
    );

    // Wi-Fi 2.4 / 5 / 6 GHz band & link speed telemetry formatting
    expect(NetworkContext.frequencyMhzToBand(2437), '2.4 GHz');
    expect(NetworkContext.frequencyMhzToBand(5180), '5 GHz');
    expect(NetworkContext.frequencyMhzToBand(6115), '6 GHz');
    final radioCtx = NetworkContext(
      localIp: '192.168.0.196',
      subnetPrefix: '192.168.0',
      gatewayIp: '192.168.0.1',
      wifiSsid: 'Home-5G',
      frequencyMhz: 5180,
      linkSpeedMbps: 866,
    );
    expect(radioCtx.radioSummaryLabel, '5 GHz • 866 Mbps');

    // Anti-piggybacking baseline diff: flags newly joined untrusted host & newly opened risky port
    final hist = HistoryService()..resetBaselineForTesting();
    final baseDevices = [
      const DiscoveredDevice(
        ip: '192.168.0.1',
        hostname: 'Unifi Router',
        openPorts: [],
        vulnerabilities: [],
      ),
    ];
    final firstDiff = hist.evaluateAndUpdateBaseline(baseDevices);
    expect(firstDiff.isFirstBaseline, isTrue);
    expect(firstDiff.hasNewStrangers, isFalse);

    final secondDiff = hist.evaluateAndUpdateBaseline([
      const DiscoveredDevice(
        ip: '192.168.0.1',
        hostname: 'Unifi Router',
        openPorts: [
          PortInfo(port: 23, serviceName: 'Telnet', isSecure: false, description: 'Telnet'),
        ],
        vulnerabilities: [],
      ),
      const DiscoveredDevice(
        ip: '192.168.0.208',
        hostname: 'Guest Phone',
        openPorts: [],
        vulnerabilities: [],
      ),
    ]);
    expect(secondDiff.isFirstBaseline, isFalse);
    expect(secondDiff.newUntrustedIps, contains('192.168.0.208'));
    expect(secondDiff.newlyExposedPortAlerts.length, 1);
    hist.resetBaselineForTesting();

    // Private-LAN defensive target guard (blocks public Internet IPs/domains)
    expect(NetworkInfoService.isAllowedLocalTarget('192.168.0.1'), isTrue);
    expect(NetworkInfoService.isAllowedLocalTarget('10.0.0.5'), isTrue);
    expect(NetworkInfoService.isAllowedLocalTarget('printer.local'), isTrue);
    expect(NetworkInfoService.isAllowedLocalTarget('8.8.8.8'), isFalse);
    expect(NetworkInfoService.isAllowedLocalTarget('google.com'), isFalse);

    // Standalone On-Device Random Forest AI model v2.0 (loads assets/models/iot_ai_forest.json)
    final modelJson = File('assets/models/iot_ai_forest.json').readAsStringSync();
    LocalAiForest.loadFromJsonString(modelJson);
    expect(LocalAiForest.isLoaded, isTrue);
    expect(LocalAiForest.treeCount, 32);

    final demoDevices = ScannerService.getDemoDevices('192.168.1');
    final phone = demoDevices.firstWhere((d) => d.category == DeviceCategory.phoneOrTablet);
    final cam = demoDevices.firstWhere((d) => d.category == DeviceCategory.smartCamera);
    final phoneVec = LocalAiForest.extractFeatures(phone);
    expect(phoneVec.length, 18);

    final phonePred = LocalAiForest.predict(phone)!;
    final camPred = LocalAiForest.predict(cam)!;
    expect(phonePred.severity, AnomalySeverity.normal);
    expect(phonePred.anomalyScore, lessThan(0.15));
    expect(phonePred.topDrivers, isEmpty);
    expect(camPred.severity, AnomalySeverity.critical);
    expect(camPred.anomalyScore, greaterThanOrEqualTo(0.70));
    expect(camPred.confidence, greaterThanOrEqualTo(0.85));
    expect(camPred.topDrivers, isNotEmpty);
    expect(
      camPred.topDrivers.fold<double>(0.0, (s, d) => s + d.share),
      closeTo(1.0, 0.01),
    );
    expect(camPred.topDrivers.first.localizedLabel(true), isNotEmpty);

    // Blended AnomalyDetectionService preserves camera as highest-risk anomaly + XAI drivers
    final blended = AnomalyDetectionService.analyzeNetwork(demoDevices);
    expect(blended.first.device.category, DeviceCategory.smartCamera);
    expect(blended.first.usedOnDeviceMl, isTrue);
    expect(blended.first.isAnomalous, isTrue);
    expect(blended.first.mlTopDrivers, isNotEmpty);
    expect(blended.first.recommendedAction(false), contains('Guest Wi-Fi'));
    expect(blended.first.recommendedAction(true), contains('访客 Wi-Fi'));

    // Gateway HTTPS Admin & RFC 2606 DNS Hijack self-check evaluation
    final gwBad = GatewaySecurityService.evaluate(
      gatewayIp: '192.168.0.1',
      httpOpen: true,
      httpsOpen: false,
      httpRedirectsToHttps: false,
      dnsServers: const ['192.168.0.1'],
      nxdomainHijacked: true,
    );
    expect(gwBad.adminStatus, GatewayAdminStatus.httpCleartextOnly);
    expect(gwBad.dnsStatus, DnsSecurityStatus.hijackDetected);
    expect(gwBad.hasRisk, isTrue);

    final gwGood = GatewaySecurityService.evaluate(
      gatewayIp: '192.168.0.1',
      httpOpen: true,
      httpsOpen: true,
      httpRedirectsToHttps: true,
      dnsServers: const ['1.1.1.1', '8.8.8.8'],
      nxdomainHijacked: false,
    );
    expect(gwGood.adminStatus, GatewayAdminStatus.httpsEncrypted);
    expect(gwGood.dnsStatus, DnsSecurityStatus.trustedPublic);
    expect(gwGood.hasRisk, isFalse);

    final gwUnknownDns = GatewaySecurityService.classifyDns(
      dnsServers: const ['45.90.28.190'],
      nxdomainHijacked: false,
    );
    expect(gwUnknownDns, DnsSecurityStatus.unknownExternal);

    // Background Watchdog setting persistence toggle
    final settings = AppSettingsService()..resetForTesting();
    expect(settings.watchdogEnabled, isFalse);
    settings.setWatchdogEnabled(true);
    expect(settings.watchdogEnabled, isTrue);
    settings.setWatchdogEnabled(false);
    expect(settings.watchdogEnabled, isFalse);
  });

  test('cross-audit regression suite: security guards, anti-piggybacking, AI, parsers & camera dedup', () {
    // 1. Private-LAN target guard blocks octal, decimal/hex integer IPs, public IPv6 & userinfo bypasses
    expect(NetworkInfoService.isAllowedLocalTarget('134744072'), isFalse);
    expect(NetworkInfoService.isAllowedLocalTarget('0x08080808'), isFalse);
    expect(NetworkInfoService.isAllowedLocalTarget('0'), isFalse);
    expect(NetworkInfoService.isAllowedLocalTarget('010.010.010.010'), isFalse);
    expect(NetworkInfoService.isAllowedLocalTarget('192.168.001.1'), isFalse);
    expect(NetworkInfoService.isAllowedLocalTarget('2001:4860:4860::8888'), isFalse);
    expect(NetworkInfoService.isAllowedLocalTarget('http://192.168.0.1@evil.com'), isFalse);
    expect(NetworkInfoService.isAllowedLocalTarget('127.0.0.1'), isTrue);

    // 2. Report export neutralizes CSV formula/DDE injection & Markdown/HTML script injection
    expect(
      ReportExportService.escapeCsvField('=HYPERLINK("http://evil.com","Click")'),
      startsWith('"\'='),
    );
    expect(ReportExportService.escapeCsvField('+cmd|/C calc!A0'), startsWith('"\'+'));
    expect(ReportExportService.escapeCsvField('@SUM(1+1)'), startsWith('"\'@'));
    expect(ReportExportService.escapeCsvField('|cmd /c calc'), startsWith('"\'|'));
    final safeMd = ReportExportService.escapeMdCell('<script>alert(`x`)</script> | host');
    expect(safeMd, isNot(contains('<script>')));
    expect(safeMd, isNot(contains('`')));
    expect(safeMd, contains(r'\|'));

    // 3. Anti-piggybacking Scan 3 persistence + MAC change detection on trusted IP
    final hist = HistoryService()..resetBaselineForTesting();
    const routerV1 = DiscoveredDevice(
      ip: '192.168.0.1',
      macAddress: 'AA:BB:CC:DD:EE:01',
      hostname: 'Home Router',
      openPorts: [],
      vulnerabilities: [],
    );
    const stranger = DiscoveredDevice(
      ip: '192.168.0.208',
      macAddress: '11:22:33:44:55:66',
      hostname: 'Unknown Guest',
      openPorts: [],
      vulnerabilities: [],
    );
    expect(hist.evaluateAndUpdateBaseline(const [routerV1]).isFirstBaseline, isTrue);
    final scan2 = hist.evaluateAndUpdateBaseline(const [routerV1, stranger]);
    expect(scan2.newUntrustedIps, contains('192.168.0.208'));
    // Scan 3 without user approval MUST still flag the stranger (no silent auto-promotion)
    final scan3 = hist.evaluateAndUpdateBaseline(const [routerV1, stranger]);
    expect(scan3.newUntrustedIps, contains('192.168.0.208'));
    // Explicit trust promotes devices cleanly
    hist.trustAllDevices(const [routerV1, stranger]);
    final scan4 = hist.evaluateAndUpdateBaseline(const [routerV1, stranger]);
    expect(scan4.newUntrustedIps, isEmpty);
    // MAC change on an already-trusted IP must still raise an alert
    final spoofedRouter = routerV1.copyWith(macAddress: 'DE:AD:BE:EF:00:01');
    final scan5 = hist.evaluateAndUpdateBaseline([spoofedRouter, stranger]);
    expect(scan5.newUntrustedIps, contains('192.168.0.1'));
    hist.setDeviceTrusted('192.168.0.1', false);
    hist.setDeviceTrusted('192.168.0.208', false);
    hist.resetBaselineForTesting();

    // 4. Vendor & category inference: HP laptop, /22 mesh .254 client, dev PC on port 8000
    expect(
      VendorLookupService.inferCategory(
        ip: '192.168.0.44',
        gatewayIp: '192.168.0.1',
        openPorts: const [3389, 445],
        hostname: 'HP-Laptop-Ivan',
      ),
      DeviceCategory.computer,
    );
    expect(
      VendorLookupService.inferCategory(
        ip: '192.168.70.254',
        gatewayIp: '192.168.68.1',
        openPorts: const [],
        hostname: 'Guest-Client',
      ),
      isNot(DeviceCategory.gateway),
    );
    expect(
      VendorLookupService.inferVendor(
        'dev-workstation',
        '192.168.0.77',
        '192.168.0.1',
        openPorts: const [8000, 3389],
      ),
      isNot('Hikvision Digital'),
    );

    // 5. Gateway HTTPS redirect on non-443 port & IPv6 DNS classification
    final gwRedirect = GatewaySecurityService.evaluate(
      gatewayIp: '192.168.0.1',
      httpOpen: true,
      httpsOpen: false,
      httpRedirectsToHttps: true,
      dnsServers: const ['2606:4700:4700::1111'],
      nxdomainHijacked: false,
    );
    expect(gwRedirect.adminStatus, GatewayAdminStatus.httpsEncrypted);
    expect(gwRedirect.dnsStatus, DnsSecurityStatus.trustedPublic);
    expect(gwRedirect.hasRisk, isFalse);

    expect(
      GatewaySecurityService.classifyDns(
        dnsServers: const ['2001:db8:cafe::53'],
        nxdomainHijacked: false,
      ),
      DnsSecurityStatus.unknownExternal,
    );
    expect(
      GatewaySecurityService.classifyDns(
        dnsServers: const ['fe80::1'],
        nxdomainHijacked: false,
      ),
      DnsSecurityStatus.localRouter,
    );

    // 6. Binary protocol fixes: CoAP RFC 7252 NON packet, DNS decompression guard & NetBIOS zero-MAC
    expect(LanIdentityService.coapWellKnownPacket.length, 21);
    expect(LanIdentityService.coapWellKnownPacket[0], 0x50); // CoAP v1 NON
    expect(LanIdentityService.coapWellKnownPacket[5], 0x2e); // '.' in ".well-known"
    expect(
      LanIdentityService.decodeDnsName(Uint8List.fromList([3, 97, 98, 99]), 0),
      isNull,
    );
    expect(
      LanIdentityService.decodeDnsName(Uint8List.fromList([0xC0, 0x00]), 0),
      isNull,
    );
    final zeroMacNb = BytesBuilder()
      ..add(List<int>.filled(56, 0))
      ..addByte(1)
      ..add('WORKSTATION    '.codeUnits)
      ..add([0x00, 0x04, 0x00])
      ..add([0x00, 0x00, 0x00, 0x00, 0x00, 0x00]);
    final parsedNb = LanIdentityService.parseNetBiosResponse(zeroMacNb.toBytes());
    expect(parsedNb?.hostname, 'WORKSTATION');
    expect(parsedNb?.macAddress, isNull);

    // 7. Hidden camera deduplication (1 entry per host) & non-camera PC false-positive guard
    const dualPortCam = DiscoveredDevice(
      ip: '192.168.0.60',
      hostname: 'Tapo-Cam',
      category: DeviceCategory.smartCamera,
      openPorts: [
        PortInfo(port: 554, serviceName: 'RTSP', isSecure: false, description: 'RTSP'),
        PortInfo(port: 8000, serviceName: 'Hikvision', isSecure: false, description: 'Media'),
      ],
      vulnerabilities: [],
    );
    const devPc = DiscoveredDevice(
      ip: '192.168.0.61',
      hostname: 'Dev-Laptop',
      category: DeviceCategory.computer,
      openPorts: [
        PortInfo(port: 8000, serviceName: 'HTTP-Alt', isSecure: false, description: 'Dev server'),
        PortInfo(port: 8081, serviceName: 'HTTP-Alt', isSecure: false, description: 'Dev proxy'),
      ],
      vulnerabilities: [],
    );
    final camReport = HiddenCameraService.analyzeFromInventory(const [dualPortCam, devPc]);
    expect(camReport.detectedCameras.length, 1);
    expect(camReport.detectedCameras.first.ip, '192.168.0.60');
    expect(camReport.detectedCameras.first.port, 554);

    // 8. Anomaly detector + v2.0 AI catches single-port Mirai / Redis (even at CVSS=0) without false-flagging benign Smart TV
    const benignTv = DiscoveredDevice(
      ip: '192.168.0.59',
      hostname: 'Living-Room-TV',
      category: DeviceCategory.entertainment,
      isTrusted: true,
      openPorts: [
        PortInfo(port: 7000, serviceName: 'AirPlay', isSecure: true, description: 'AirPlay'),
        PortInfo(port: 8008, serviceName: 'Google Cast', isSecure: true, description: 'Cast'),
      ],
      vulnerabilities: [],
    );
    final tvPred = LocalAiForest.predict(benignTv)!;
    expect(tvPred.severity, AnomalySeverity.normal);
    expect(tvPred.anomalyScore, lessThan(0.15));

    const singlePortMirai = DiscoveredDevice(
      ip: '192.168.0.68',
      hostname: 'Smart-Bulb',
      category: DeviceCategory.iotDevice,
      openPorts: [
        PortInfo(port: 2323, serviceName: 'IoT Telnet', isSecure: false, description: 'Mirai Telnet'),
      ],
      vulnerabilities: [],
    );
    final miraiPred = LocalAiForest.predict(singlePortMirai)!;
    expect(miraiPred.severity, AnomalySeverity.critical);
    expect(miraiPred.anomalyScore, greaterThanOrEqualTo(0.70));

    const redisPc = DiscoveredDevice(
      ip: '192.168.0.70',
      hostname: 'Office-PC',
      category: DeviceCategory.computer,
      openPorts: [
        PortInfo(port: 6379, serviceName: 'Redis', isSecure: false, description: 'Redis'),
      ],
      vulnerabilities: [],
    );
    final redisPred = LocalAiForest.predict(redisPc)!;
    expect(redisPred.severity, AnomalySeverity.critical);
    expect(redisPred.anomalyScore, greaterThanOrEqualTo(0.65));
    final pcAnomaly = AnomalyDetectionService.analyzeNetwork(const [redisPc]).first;
    expect(pcAnomaly.isAnomalous, isTrue);

    // 9. Real-time weighted progress & smoothed ETA calculation
    expect(
      ScannerService.estimateRemainingSeconds(
        ratio: 0.50,
        elapsedMs: 10000,
        priorTotalSec: 26.0,
      ),
      10,
    );
    expect(
      ScannerService.estimateRemainingSeconds(
        ratio: 1.0,
        elapsedMs: 20000,
        priorTotalSec: 26.0,
      ),
      0,
    );
    expect(ScannerService.formatEta(12, isZh: true), '预计剩余约 12 秒');
    expect(ScannerService.formatEta(75, isZh: false), '~1m 15s left');
    expect(ScannerService.formatEta(0, isZh: true), '即将完成');
    final weightedProg = ScannerProgress(
      completedHosts: 10,
      totalHosts: 304,
      currentScanningIp: '192.168.0.64',
      devicesFound: 4,
      weightedRatio: 0.64,
      estimatedRemainingSec: 9,
      stageIndex: 4,
    );
    expect(weightedProg.ratio, closeTo(0.64, 0.001));

    // 10. Phase A hardening invariants: score ceilings, Demo isolation, redirect guard, vuln DB, MAC, CIDR & HTML/CSV
    final criticalVuln = VulnerabilityDatabase.getVulnerabilityForPort(23)!;
    final highVuln = VulnerabilityDatabase.getVulnerabilityForPort(8000)!;
    expect(VulnerabilityDatabase.getVulnerabilityForPort(37777)?.riskLevel, RiskLevel.critical);
    expect(highVuln.riskLevel, RiskLevel.high);
    expect(VulnerabilityDatabase.getVulnerabilityForPort(6668)?.riskLevel, RiskLevel.low);

    final nineteenClean = List.generate(
      19,
      (i) => DiscoveredDevice(
        ip: '192.168.1.${10 + i}',
        hostname: 'Clean-$i',
        openPorts: const [],
        vulnerabilities: const [],
      ),
    );
    final dilutedCritical = SecurityScoringService.evaluateNetworkHealth(
      subnet: '192.168.1',
      localIp: '192.168.1.10',
      gatewayIp: '192.168.1.1',
      wifiSsid: 'LargeHome',
      devices: [
        ...nineteenClean,
        DiscoveredDevice(
          ip: '192.168.1.99',
          hostname: 'Backdoor-Cam',
          openPorts: const [
            PortInfo(port: 23, serviceName: 'Telnet', isSecure: false, description: 'Telnet'),
          ],
          vulnerabilities: [criticalVuln],
        ),
      ],
    );
    expect(dilutedCritical.overallScore, lessThanOrEqualTo(69));
    expect(dilutedCritical.tier, SecurityTier.fair);

    final dilutedHigh = SecurityScoringService.evaluateNetworkHealth(
      subnet: '192.168.1',
      localIp: '192.168.1.10',
      gatewayIp: '192.168.1.1',
      wifiSsid: 'LargeHome',
      devices: [
        ...nineteenClean,
        DiscoveredDevice(
          ip: '192.168.1.98',
          hostname: 'Hikvision-NVR',
          openPorts: const [
            PortInfo(port: 8000, serviceName: 'Hikvision', isSecure: false, description: 'NVR'),
          ],
          vulnerabilities: [highVuln],
        ),
      ],
    );
    expect(dilutedHigh.overallScore, lessThanOrEqualTo(84));

    // Demo Mode checklist isolation & knownSafeIps untrust cleanup
    hist.clearDemoState();
    hist.toggleFixStep('192.168.1.50', 'VULN-23', 0, isDemo: true);
    expect(hist.getCompletedSteps('192.168.1.50', 'VULN-23', isDemo: true), contains(0));
    expect(hist.getCompletedSteps('192.168.1.50', 'VULN-23', isDemo: false), isEmpty);
    hist.clearDemoState();
    expect(hist.getCompletedSteps('192.168.1.50', 'VULN-23', isDemo: true), isEmpty);

    hist.trustAllDevices(const [routerV1]);
    expect(hist.knownSafeIps, contains('192.168.0.1'));
    hist.setDeviceTrusted('192.168.0.1', false);
    expect(hist.knownSafeIps, isNot(contains('192.168.0.1')));
    hist.resetBaselineForTesting();

    // Gateway HTTPS redirect same-host guard & IPv6 ULA classification
    expect(
      GatewaySecurityService.isValidGatewayHttpsRedirect(
        Uri.parse('https://192.168.0.1:8443/login'),
        '192.168.0.1',
      ),
      isTrue,
    );
    expect(
      GatewaySecurityService.isValidGatewayHttpsRedirect(
        Uri.parse('https://192.168.0.99/login'),
        '192.168.0.1',
      ),
      isFalse,
    );
    expect(
      GatewaySecurityService.classifyDns(
        dnsServers: const ['fd12:3456::1'],
        nxdomainHijacked: false,
      ),
      DnsSecurityStatus.localRouter,
    );
    expect(
      GatewaySecurityService.classifyDns(
        dnsServers: const ['f000::1'],
        nxdomainHijacked: false,
      ),
      DnsSecurityStatus.unknownExternal,
    );

    // Randomized MAC IEEE U/L bit, Tapo smart plug vs camera, WSD printer, CIDR bounds & mask validation
    expect(VendorLookupService.isRandomizedMac('FA:8F:E6:11:22:33'), isTrue);
    expect(VendorLookupService.isRandomizedMac('1C:61:FB:11:22:33'), isFalse);
    expect(
      VendorLookupService.inferCategory(
        ip: '192.168.0.50',
        gatewayIp: '192.168.0.1',
        openPorts: const [],
        hostname: 'HP-Pavilion-15',
      ),
      DeviceCategory.computer,
    );
    expect(
      VendorLookupService.inferCategory(
        ip: '192.168.0.51',
        gatewayIp: '192.168.0.1',
        openPorts: const [],
        hostname: 'Tapo-P100',
      ),
      DeviceCategory.iotDevice,
    );
    expect(
      LanIdentityService.parseWsDiscoveryResponse(
        '<ProbeMatches><Types>wprt:PrintDeviceType</Types></ProbeMatches>',
      )?.model,
      'Network WSD Printer',
    );
    final homeCtx = NetworkContext(
      localIp: '192.168.0.196',
      subnetPrefix: '192.168.0',
      gatewayIp: '192.168.0.1',
      wifiSsid: 'Home',
    );
    expect(homeCtx.containsIp('192.168.0.0'), isFalse);
    expect(homeCtx.containsIp('192.168.0.255'), isFalse);
    expect(NetworkInfoService.submaskToPrefixLength('255.255.0.255'), 24);
    final meshCtx = NetworkContext(
      localIp: '192.168.70.15',
      subnetPrefix: '192.168.70',
      gatewayIp: '192.168.68.1',
      wifiSsid: 'Mesh',
      prefixLength: 22,
    );
    expect(meshCtx.cidrSubnetKey, '192.168.68.0/22');

    // HTML report renders HTTPS 443 cleanly (never badge-low) & CSV report exports valid rows
    final safeHttpsAudit = SecurityScoringService.evaluateNetworkHealth(
      subnet: '192.168.0',
      localIp: '192.168.0.10',
      gatewayIp: '192.168.0.1',
      wifiSsid: 'SafeHome',
      devices: const [
        DiscoveredDevice(
          ip: '192.168.0.1',
          hostname: 'Hardened-Router',
          openPorts: [
            PortInfo(port: 443, serviceName: 'HTTPS', isSecure: true, description: 'HTTPS'),
          ],
          vulnerabilities: [],
        ),
      ],
    );
    final safeHtml = ReportExportService.generateHtmlReport(safeHttpsAudit);
    expect(safeHtml, isNot(contains('class="badge badge-low"')));
    expect(safeHtml, contains('class="badge badge-excellent">SAFE'));
    expect(ReportExportService.generateCsvReport(safeHttpsAudit), contains('443(HTTPS)'));

    // AI v2.1 anti-shortcut regressions (MacBook AirPlay+Redis, NAS 5-safe+Telnet, clean cloud camera)
    const macAirplayRedis = DiscoveredDevice(
      ip: '192.168.0.71',
      hostname: 'MacBook-Pro',
      category: DeviceCategory.computer,
      openPorts: [
        PortInfo(port: 7000, serviceName: 'AirPlay', isSecure: true, description: 'AirPlay'),
        PortInfo(port: 6379, serviceName: 'Redis', isSecure: false, description: 'Redis'),
      ],
      vulnerabilities: [],
    );
    final macPred = LocalAiForest.predict(macAirplayRedis)!;
    expect(macPred.severity, AnomalySeverity.critical);
    expect(macPred.anomalyScore, greaterThanOrEqualTo(0.70));

    const nasFiveSafeTelnet = DiscoveredDevice(
      ip: '192.168.0.72',
      hostname: 'Home-NAS',
      category: DeviceCategory.computer,
      openPorts: [
        PortInfo(port: 22, serviceName: 'SSH', isSecure: true, description: 'SSH'),
        PortInfo(port: 443, serviceName: 'HTTPS', isSecure: true, description: 'HTTPS'),
        PortInfo(port: 8443, serviceName: 'HTTPS-Alt', isSecure: true, description: 'HTTPS'),
        PortInfo(port: 631, serviceName: 'IPP', isSecure: true, description: 'IPP'),
        PortInfo(port: 7000, serviceName: 'AirPlay', isSecure: true, description: 'AirPlay'),
        PortInfo(port: 23, serviceName: 'Telnet', isSecure: false, description: 'Telnet'),
      ],
      vulnerabilities: [],
    );
    final nasPred = LocalAiForest.predict(nasFiveSafeTelnet)!;
    expect(nasPred.severity, AnomalySeverity.critical);
    expect(nasPred.anomalyScore, greaterThanOrEqualTo(0.75));

    const securedCloudCam = DiscoveredDevice(
      ip: '192.168.0.73',
      hostname: 'Cloud-Camera',
      category: DeviceCategory.smartCamera,
      isTrusted: true,
      openPorts: [],
      vulnerabilities: [],
    );
    final cleanCamPred = LocalAiForest.predict(securedCloudCam)!;
    expect(cleanCamPred.severity, AnomalySeverity.normal);
    expect(cleanCamPred.anomalyScore, lessThan(0.15));
  });

  test('Phase B: per-network bucket isolation, atomic persistence, v1 migration & corrupt JSON recovery', () async {
    final tmpDir = Directory.systemTemp.createTempSync('wg_phase_b_test_');
    AppStoragePaths.setDirectoryForTesting(tmpDir);
    addTearDown(() async {
      await HistoryService().flushForTesting();
      await AppSettingsService().flushForTesting();
      HistoryService().resetBaselineForTesting(resetAllBuckets: true);
      AppStoragePaths.setDirectoryForTesting(null);
      try {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    // 1. NetworkContext.networkKey isolates SSIDs on identical 192.168.1.0/24 subnets
    final homeNet = NetworkContext(
      localIp: '192.168.1.25',
      subnetPrefix: '192.168.1',
      gatewayIp: '192.168.1.1',
      wifiSsid: 'Home-5G',
    );
    final hotelNet = NetworkContext(
      localIp: '192.168.1.40',
      subnetPrefix: '192.168.1',
      gatewayIp: '192.168.1.1',
      wifiSsid: 'Hotel-Guest',
    );
    final genericNet = NetworkContext(
      localIp: '192.168.0.10',
      subnetPrefix: '192.168.0',
      gatewayIp: '192.168.0.1',
      wifiSsid: 'Home Wi-Fi',
    );
    expect(homeNet.networkKey, 'home-5g|192.168.1.0/24');
    expect(hotelNet.networkKey, 'hotel-guest|192.168.1.0/24');
    expect(genericNet.networkKey, 'subnet|192.168.0.0/24');

    // 2. Per-network isolation prevents hotel 192.168.1.10 from inheriting home alias/trust/baseline
    final hist = HistoryService()..resetBaselineForTesting(resetAllBuckets: true);
    hist.setActiveNetworkKey(homeNet.networkKey);
    hist.setCustomAlias('192.168.1.10', 'Mom Phone');
    hist.setDeviceTrusted('192.168.1.10', true);
    const homeDev = DiscoveredDevice(
      ip: '192.168.1.10',
      hostname: 'iPhone',
      openPorts: [],
      vulnerabilities: [],
    );
    expect(hist.evaluateAndUpdateBaseline(const [homeDev]).isFirstBaseline, isTrue);
    await hist.flushForTesting();

    hist.setActiveNetworkKey(hotelNet.networkKey);
    expect(hist.getCustomAlias('192.168.1.10'), isNull);
    expect(hist.isDeviceTrusted('192.168.1.10'), isFalse);
    expect(hist.knownSafeIps, isEmpty);
    expect(hist.evaluateAndUpdateBaseline(const [homeDev]).isFirstBaseline, isTrue);

    // 3. Reload from atomic disk JSON restores home bucket cleanly
    hist.reloadFromDisk();
    hist.setActiveNetworkKey(homeNet.networkKey);
    expect(hist.getCustomAlias('192.168.1.10'), 'Mom Phone');
    expect(hist.isDeviceTrusted('192.168.1.10'), isTrue);

    // 4. Legacy v1 flat schema seamlessly migrates into first real Wi-Fi network
    final histFile = AppStoragePaths.fileFor('guardian_history.json');
    histFile.writeAsStringSync(
      '{"aliases":{"192.168.0.5":"Living TV"},"trusted":["192.168.0.5"],"history":[]}',
    );
    hist.resetBaselineForTesting(resetAllBuckets: true);
    hist.reloadFromDisk();
    hist.setActiveNetworkKey('family-mesh|192.168.0.0/24');
    expect(hist.getCustomAlias('192.168.0.5'), 'Living TV');
    expect(hist.isDeviceTrusted('192.168.0.5'), isTrue);

    // 5. Corrupt / truncated JSON recovers gracefully without throwing
    histFile.writeAsStringSync('{corrupt truncated json');
    hist.reloadFromDisk();
    expect(hist.history, isEmpty);
    expect(hist.getCustomAlias('192.168.0.5'), isNull);

    final settingsFile = AppStoragePaths.fileFor('guardian_settings.json');
    settingsFile.writeAsStringSync('{not valid json');
    final settings = AppSettingsService()..reloadFromDisk();
    expect(settings.mode, AppOperationMode.normal);
    expect(settings.portScanTimeoutMs, 320);

    // 6. Phase C: Bilingual Chinese reports, /22 CIDR notation & Privacy Redaction across all 4 formats
    final meshAudit = SecurityScoringService.evaluateNetworkHealth(
      subnet: '192.168.68',
      prefixLength: 22,
      localIp: '192.168.70.15',
      gatewayIp: '192.168.68.1',
      wifiSsid: 'Home-Secret-WiFi',
      devices: const [
        DiscoveredDevice(
          ip: '192.168.68.12',
          macAddress: 'AA:BB:CC:DD:EE:FF',
          hostname: 'iPhone',
          customAlias: "Mom's Personal iPhone",
          vendor: 'Apple Inc.',
          category: DeviceCategory.phoneOrTablet,
          openPorts: [],
          vulnerabilities: [],
        ),
      ],
    );
    expect(meshAudit.cidrLabel, '192.168.68.0/22');

    final zhMd = ReportExportService.generateMarkdownReport(meshAudit, isZh: true);
    expect(zhMd, contains('家庭 Wi-Fi 安全卫士'));
    expect(zhMd, contains('192.168.68.0/22'));
    final zhHtml = ReportExportService.generateHtmlReport(meshAudit, isZh: true);
    expect(zhHtml, contains('总体安全概览'));

    final redMd = ReportExportService.generateMarkdownReport(meshAudit, redactPrivacy: true);
    final redHtml = ReportExportService.generateHtmlReport(meshAudit, redactPrivacy: true);
    final redJson = ReportExportService.generateJsonReport(meshAudit, redactPrivacy: true);
    final redCsv = ReportExportService.generateCsvReport(meshAudit, redactPrivacy: true);
    for (final out in [redMd, redHtml, redJson, redCsv]) {
      expect(out, isNot(contains('Home-Secret-WiFi')));
      expect(out, isNot(contains('AA:BB:CC:DD:EE:FF')));
      expect(out, isNot(contains("Mom's Personal iPhone")));
      expect(out, contains('AA:BB:CC:**:**:**'));
    }

    // 7. Phase D: Wi-Fi encryption grading, channel congestion, Guest QR payload & 220+ OUI invariants
    expect(WifiRadioService.classifyEncryption('WPA3'), WifiEncryptionGrade.strong);
    expect(WifiRadioService.classifyEncryption('OWE'), WifiEncryptionGrade.strong);
    expect(WifiRadioService.classifyEncryption('WPA2'), WifiEncryptionGrade.good);
    expect(WifiRadioService.classifyEncryption('WEP'), WifiEncryptionGrade.weak);
    expect(WifiRadioService.classifyEncryption('OPEN'), WifiEncryptionGrade.weak);
    expect(WifiRadioService.classifyEncryption(''), WifiEncryptionGrade.unknown);

    expect(
      NearbyWifiAp.parseSecurityFromCapabilities('[WPA2-PSK-CCMP][RSN-SAE-CCMP][ESS]'),
      'WPA3',
    );
    expect(
      NearbyWifiAp.parseSecurityFromCapabilities('[WPA2-PSK-CCMP][ESS]'),
      'WPA2',
    );
    expect(
      NearbyWifiAp.parseSecurityFromCapabilities('[WEP][ESS]'),
      'WEP',
    );
    expect(
      NearbyWifiAp.parseSecurityFromCapabilities('[ESS]'),
      'OPEN',
    );

    expect(NetworkContext.frequencyMhzToChannel(2412), 1);
    expect(NetworkContext.frequencyMhzToChannel(2437), 6);
    expect(NetworkContext.frequencyMhzToChannel(2462), 11);
    expect(NetworkContext.frequencyMhzToChannel(5180), 36);
    expect(NetworkContext.frequencyMhzToChannel(5745), 149);

    final demoRadio = WifiRadioService.demoReport();
    expect(demoRadio.encryptionGrade, WifiEncryptionGrade.good);
    expect(demoRadio.currentChannel, 6);
    expect(demoRadio.congestionLevel, ChannelCongestionLevel.crowded);
    expect(demoRadio.recommendedChannel, 11);
    expect(demoRadio.hasSpectrumData, isTrue);

    // Android 10-11 fallback reads encryption from matching SSID scanResults when securityType is empty
    final legacyCtx = NetworkContext(
      localIp: '192.168.1.50',
      subnetPrefix: '192.168.1',
      gatewayIp: '192.168.1.1',
      wifiSsid: 'Legacy-Home',
      frequencyMhz: 5180,
    );
    final legacyReport = WifiRadioService.analyze(
      context: legacyCtx,
      nearbyAps: const [
        NearbyWifiAp(
          ssid: 'Legacy-Home',
          bssid: '00:11:22:33:44:55',
          frequencyMhz: 5180,
          levelDbm: -52,
          capabilities: '[WPA2-PSK-CCMP][SAE][ESS]',
        ),
      ],
    );
    expect(legacyReport.securityProtocol, 'WPA3');
    expect(legacyReport.encryptionGrade, WifiEncryptionGrade.strong);

    // ZXing WIFI QR escaping handles \ ; , : " accurately & strong password generator is valid
    expect(
      GuestWifiQrPayload.build(
        ssid: r'Home;Wi:Fi,"1"',
        password: r'P@ss\word;1',
        security: 'WPA',
        hidden: true,
      ),
      r'WIFI:T:WPA;S:Home\;Wi\:Fi\,\"1\";P:P@ss\\word\;1;H:true;;',
    );
    expect(
      GuestWifiQrPayload.build(ssid: 'Cafe', password: '', security: 'WPA'),
      'WIFI:T:nopass;S:Cafe;P:;;',
    );
    final strongPwd = GuestWifiQrPayload.generateStrongPassword();
    expect(strongPwd.length, 12);

    // SSID placeholder & Android <unknown ssid> quote-wrapping sanitization
    expect(NetworkInfoService.isPlaceholderSsid(null), isTrue);
    expect(NetworkInfoService.isPlaceholderSsid(''), isTrue);
    expect(NetworkInfoService.isPlaceholderSsid('<unknown ssid>'), isTrue);
    expect(NetworkInfoService.isPlaceholderSsid('"<unknown ssid>"'), isTrue);
    expect(NetworkInfoService.isPlaceholderSsid('0x'), isTrue);
    expect(NetworkInfoService.isPlaceholderSsid('Home Wi-Fi'), isTrue);
    expect(NetworkInfoService.isPlaceholderSsid('No Wi-Fi'), isTrue);
    expect(NetworkInfoService.isPlaceholderSsid('"IvanHome_5G"'), isFalse);
    expect(NetworkInfoService.isPlaceholderSsid('客厅 WiFi'), isFalse);

    // Scan History snapshot serialization, legacy JSON compatibility & chronological diff engine
    final legacyEntry = AuditHistoryEntry.fromJson({
      'score': 80,
      'timestamp': '2026-12-20T10:00:00.000',
      'totalDevices': 4,
      'riskyDevices': 1,
      'wifiSsid': 'Legacy-WiFi',
    });
    expect(legacyEntry.hasDeviceDetails, isFalse);
    expect(legacyEntry.wifiSsid, 'Legacy-WiFi');

    final demoHist = HistoryService.demoHistoryEntries();
    expect(demoHist.length, 2);
    // Pass in reverse chronological order to verify automatic older->newer ordering
    final diff = HistoryService.compareScans(demoHist[1], demoHist[0]);
    expect(diff.scoreDelta, 24);
    expect(diff.deviceCountDelta, 1);
    expect(diff.riskyCountDelta, -2);
    expect(diff.addedDevices.map((d) => d.ip).toSet(),
        {'192.168.1.88', '192.168.1.94'});
    expect(diff.removedDevices.map((d) => d.ip).toSet(), {'192.168.1.62'});
    final routerDiff =
        diff.changedDevices.firstWhere((c) => c.after.ip == '192.168.1.1');
    expect(routerDiff.closedPorts, containsAll([23, 80, 1900]));
    expect(routerDiff.scoreDelta, 40);
    expect(routerDiff.fixedVulns.length, 2);

    // Round-trip JSON serialization preserves saved device snapshots
    final roundTripped = AuditHistoryEntry.fromJson(demoHist[1].toJson());
    expect(roundTripped.devices.length, demoHist[1].devices.length);
    expect(roundTripped.subnet, '192.168.1.0/24');
    expect(roundTripped.wifiBand, '5 GHz');

    // Expanded OUI database: 220+ entries, 100% universal unicast IEEE prefixes (zero randomized MACs)
    final prefixes = VendorLookupService.ouiPrefixes.toList();
    expect(prefixes.length, greaterThanOrEqualTo(220));
    for (final p in prefixes) {
      expect(p.length, 8, reason: 'OUI $p must be XX:YY:ZZ');
      final firstByte = int.parse(p.substring(0, 2), radix: 16);
      expect(
        firstByte & 0x03,
        0,
        reason: 'OUI $p must be universal unicast (bit 0 & bit 1 == 0)',
      );
      expect(VendorLookupService.isRandomizedMac('$p:11:22:33'), isFalse);
    }
    expect(
      VendorLookupService.inferVendor('', '192.168.1.33', '192.168.1.1',
          macAddress: '00:80:77:AA:BB:CC'),
      'Brother Industries',
    );
    expect(
      VendorLookupService.inferVendor('', '192.168.1.34', '192.168.1.1',
          macAddress: '48:B0:2D:11:22:33'),
      'NVIDIA Shield TV',
    );
  });

  testWidgets('end-to-end 3-Tab Family, Bilingual, Remediation, Report & Expert UI workflows', (tester) async {
    AppSettingsService().resetForTesting(isChinese: false, mode: AppOperationMode.normal);
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const WifiGuardianApp());
    expect(find.text('Wi-Fi Guardian'), findsOneWidget);

    Finder verticalScroll() => find
        .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
        .first;

    Future<void> reveal(Finder target, double delta) async {
      await tester.scrollUntilVisible(target, delta, scrollable: verticalScroll());
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
    }

    // 1. Open Modes & Settings sheet, enable Presentation Demo Mode & run 8-device home checkup
    await tester.tap(find.byTooltip('Modes & Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Presentation Demo Mode'));
    await tester.pumpAndSettle();
    expect(find.text('Run Demo Home Checkup'), findsOneWidget);

    await tester.tap(find.text('Run Demo Home Checkup'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('Top Priority Fix for Your Home'), findsOneWidget);

    // 2. Switch to Devices tab & verify all 8 devices + bilingual toggle (EN -> 中文 -> EN)
    await tester.tap(find.text('Devices'));
    await tester.pumpAndSettle();
    expect(find.text('Home Devices (8)'), findsOneWidget);
    await reveal(find.text('TP-Link Tapo IP Camera'), 180);
    expect(find.text('TP-Link Tapo IP Camera'), findsOneWidget);

    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();
    expect(find.text('家庭 Wi-Fi 安全卫士'), findsOneWidget);
    expect(find.text('家里的设备清单 (8)'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Wi-Fi Guardian'), findsOneWidget);

    // 3. Return to Home tab & open Top Priority Fix (Camera) -> check 3 steps & Re-Check
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await reveal(find.text('Open Easy Fix Steps →'), 180);
    await tester.tap(find.text('Open Easy Fix Steps →'));
    await tester.pumpAndSettle();
    expect(find.text('Recommended Actions (3)'), findsOneWidget);

    for (int i = 0; i < 3; i++) {
      final unchecked = find.byIcon(Icons.check_box_outline_blank_rounded);
      await reveal(unchecked.first, 140);
      await tester.tap(unchecked.first);
      await tester.pumpAndSettle();
    }
    final recheckBtn = find.text('Re-Check Device Security Now');
    await reveal(recheckBtn, -180);
    await tester.tap(recheckBtn);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await reveal(find.text('Recommended Actions (2)'), 120);
    expect(find.text('Recommended Actions (2)'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // 4. Switch to Protect tab -> Scan History & Compare, Gateway & DNS, Wi-Fi Health, Guest QR, Watchdog
    await tester.tap(find.text('Protect'));
    await tester.pumpAndSettle();

    await reveal(find.text('Scan History & Compare'), 120);
    await tester.tap(find.text('Scan History & Compare'));
    await tester.pumpAndSettle();
    expect(find.text('Saved Scans (2)'), findsOneWidget);
    // Tap latest scan card -> opens detail sheet with expandable devices
    await tester.tap(find.text('Demo-SmartHome-WiFi').first);
    await tester.pumpAndSettle();
    expect(find.text('Saved Devices (7)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    // Tap Latest-vs-Previous diff card -> opens full comparison sheet
    await tester.tap(find.textContaining('Changes vs Previous'));
    await tester.pumpAndSettle();
    expect(find.text('Network Scan Comparison'), findsOneWidget);
    expect(find.text('Joined / New Devices (2)'), findsOneWidget);
    expect(find.text('Left / Offline Devices (1)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await reveal(find.text('Gateway & DNS Self-Check'), 140);
    await tester.tap(find.text('Gateway & DNS Self-Check'));
    await tester.pumpAndSettle();
    expect(find.text('Gateway HTTPS & DNS Self-Check'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Phase D: Verify Wi-Fi Encryption & Channels screen + Guest Wi-Fi QR Card screen
    await reveal(find.text('Wi-Fi Encryption & Channels'), -160);
    await tester.tap(find.text('Wi-Fi Encryption & Channels'));
    await tester.pumpAndSettle();
    expect(find.text('Modern Encryption (WPA2)'), findsOneWidget);
    expect(find.text('Cleanest (Ch 11)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await reveal(find.text('Guest Wi-Fi QR Card'), 120);
    await tester.tap(find.text('Guest Wi-Fi QR Card'));
    await tester.pumpAndSettle();
    expect(find.text('Demo-SmartHome-WiFi-Guest'), findsWidgets);
    // Honest default: does not render a fake QR until password is entered or suggested
    expect(find.text('Waiting for real router Wi-Fi details'), findsOneWidget);
    expect(find.text('New Strong Password'), findsOneWidget);
    await tester.tap(find.text('New Strong Password'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Suggested password:'), findsOneWidget);
    expect(find.text('Copy Password'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await reveal(find.text('Watchdog: OFF'), 140);
    await tester.tap(find.text('Watchdog: OFF'));
    await tester.pumpAndSettle();
    expect(find.text('Watchdog: ON'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await reveal(find.text('Visual Checkup Summary'), -180);
    await tester.tap(find.text('Visual Checkup Summary'));
    await tester.pumpAndSettle();
    expect(find.text('Home Wi-Fi Checkup Summary'), findsOneWidget);
    expect(find.text('Household Device Breakdown (8)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 5. Open Export Audit Report Modal, verify Copy + Share buttons, toggle Privacy Mode & formats
    await reveal(find.text('Export Security Audit Report'), 180);
    await tester.tap(find.text('Export Security Audit Report'));
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(
      find.text('Privacy Mode (Hide SSID, MAC suffix & personal labels)'),
      findsOneWidget,
    );
    await tester.tap(
      find.text('Privacy Mode (Hide SSID, MAC suffix & personal labels)'),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('JSON (Technical)'));
    await tester.tap(find.text('JSON (Technical)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('CSV (Excel)'));
    await tester.tap(find.text('CSV (Excel)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Verify Home Security Tips from Protect tab
    await reveal(find.text('Home Security Tips'), 180);
    await tester.tap(find.text('Home Security Tips'));
    await tester.pumpAndSettle();
    expect(find.text('Home Wi-Fi Security Guide'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 6. Switch to Expert Mode via Modes & Settings -> verify HUD + all 4 diagnostic sub-tools
    await tester.tap(find.byTooltip('Modes & Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expert Technical Mode'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('EXPERT TECHNICAL HUD'), findsOneWidget);
    await reveal(find.text('Subnet Data Grid (8)'), 150);
    expect(find.text('Subnet Data Grid (8)'), findsOneWidget);

    await reveal(find.text('Camera Sniffer'), -150);
    await tester.tap(find.text('Camera Sniffer'));
    await tester.pumpAndSettle();
    expect(find.text('Camera & Privacy Sniffer'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Port & Banner'));
    await tester.pumpAndSettle();
    expect(find.text('Probe Ports & Grab Banners'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ping & Jitter'));
    await tester.pumpAndSettle();
    expect(find.text('Ping & Network Jitter Diagnostics'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('AI Anomalies'));
    await tester.pumpAndSettle();
    expect(find.text('Unsupervised Baseline Profiling'), findsOneWidget);
    await reveal(find.text('Key AI Risk Drivers:').first, 180);
    expect(find.text('Key AI Risk Drivers:'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('Phase C: 360dp narrow screen + 1.5x font scale has zero overflow across all 3 tabs', (tester) async {
    AppSettingsService().resetForTesting(isChinese: false, mode: AppOperationMode.normal);
    tester.view.physicalSize = const Size(720, 1280); // 360 x 640 logical dp
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(1.5),
        ),
        child: const WifiGuardianApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Enable Demo Mode & wait for SnackBar to clear before scrolling on 360dp + 1.5x font
    await tester.tap(find.byTooltip('Modes & Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Presentation Demo Mode'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    final verticalScroll = find
        .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
        .first;
    final demoBtn = find.text('Run Demo Home Checkup');
    await tester.scrollUntilVisible(demoBtn, 180, scrollable: verticalScroll);
    await tester.ensureVisible(demoBtn);
    await tester.pumpAndSettle();
    await tester.tap(demoBtn);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Traverse Devices & Protect tabs in both English and Chinese under 1.5x scaling
    await tester.tap(find.text('Devices'));
    await tester.pumpAndSettle();
    expect(find.text('Home Devices (8)'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Protect'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Verify Scan History & Compare screen at 360dp @ 1.5x font scale
    final protectScroll = find
        .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
        .first;
    final historyTile = find.text('Scan History & Compare');
    await tester.scrollUntilVisible(historyTile, 160, scrollable: protectScroll);
    await tester.ensureVisible(historyTile);
    await tester.pumpAndSettle();
    await tester.tap(historyTile);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('Changes vs Previous'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Phase D narrow-screen 1.5x verification on Wi-Fi Health & Guest QR screens
    final wifiHealthTile = find.text('Wi-Fi Encryption & Channels');
    await tester.scrollUntilVisible(wifiHealthTile, 160, scrollable: protectScroll);
    await tester.ensureVisible(wifiHealthTile);
    await tester.pumpAndSettle();
    await tester.tap(wifiHealthTile);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();

    final guestQrTile = find.text('Guest Wi-Fi QR Card');
    await tester.scrollUntilVisible(guestQrTile, 160, scrollable: protectScroll);
    await tester.ensureVisible(guestQrTile);
    await tester.pumpAndSettle();
    await tester.tap(guestQrTile);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('首页体检'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

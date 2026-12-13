import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_guardian_app/main.dart';
import 'package:wifi_guardian_app/models/device_model.dart';
import 'package:wifi_guardian_app/models/security_model.dart';
import 'package:wifi_guardian_app/services/anomaly_detection_service.dart';
import 'package:wifi_guardian_app/services/hidden_camera_service.dart';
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

  testWidgets('app boots and renders main dashboard', (tester) async {
    await tester.pumpWidget(const WifiGuardianApp());
    expect(find.textContaining('Wi-Fi'), findsWidgets);
  });
}

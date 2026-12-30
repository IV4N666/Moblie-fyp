import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../models/device_model.dart';
import '../models/security_model.dart';
import 'android_lan_bridge.dart';
import 'app_settings_service.dart';
import 'history_service.dart';
import 'lan_identity_service.dart';
import 'network_info_service.dart';
import 'vulnerability_db.dart';
import 'vendor_lookup_service.dart';

class ScannerProgress {
  final int completedHosts;
  final int totalHosts;
  final String currentScanningIp;
  final int devicesFound;
  final bool isCancelled;
  final double? weightedRatio;
  final int? estimatedRemainingSec;
  final int stageIndex;
  final int totalStages;
  final String? stageLabelEn;
  final String? stageLabelZh;

  ScannerProgress({
    required this.completedHosts,
    required this.totalHosts,
    required this.currentScanningIp,
    required this.devicesFound,
    this.isCancelled = false,
    this.weightedRatio,
    this.estimatedRemainingSec,
    this.stageIndex = 1,
    this.totalStages = 5,
    this.stageLabelEn,
    this.stageLabelZh,
  });

  double get ratio => (weightedRatio ??
          (totalHosts == 0 ? 0.0 : completedHosts / totalHosts))
      .clamp(0.0, 1.0);
}

class _LivenessResult {
  final String ip;
  final bool isAlive;
  final int rttMs;
  final Set<int> openWakePorts;

  const _LivenessResult({
    required this.ip,
    required this.isAlive,
    required this.rttMs,
    required this.openWakePorts,
  });
}

class ScannerService {
  // Stage-1 primer ports (2 packets max per unresolved IP so Linux unres_qlen never drops!)
  static const List<int> _primerPorts = [80, 62078];

  // Stage-1 secondary wake ports probed once ARP is primed (catches Windows, macOS, Tuya, Cast, RTSP, SSH)
  static const List<int> _wakePorts = [
    443, 445, 135, 6668, 7000, 8008, 8080, 554, 22, 7680,
  ];

  // Full Stage-2 TCP security & device-identification ports probed on confirmed-alive hosts
  // (UDP-only 1900/5353/5683 are harvested directly from Phase-0 UDP replies instead of wasted TCP SYNs!)
  static const List<int> probePorts = [
    21, 22, 23, 80, 443, 445, 554, 631, 1400, 1883, 1935, 2323,
    3306, 3389, 5432, 5900, 6379, 6668, 7000, 8000, 8008, 8080,
    8081, 8443, 8554, 8888, 9100, 27017, 37777, 62078,
  ];

  // Benign encrypted or standard consumer media/printing/OS ports
  static const Set<int> _safePorts = {
    22, 443, 631, 1400, 7000, 7680, 8008, 8443, 62078,
  };

  static const Map<int, String> portServiceNames = {
    21: 'FTP (Plaintext File Transfer)',
    22: 'SSH (Encrypted Remote Access)',
    23: 'Telnet (Unencrypted Terminal)',
    25: 'SMTP (Mail Transfer)',
    53: 'DNS (Domain Name Service)',
    69: 'TFTP (Trivial File Transfer)',
    80: 'HTTP (Unencrypted Web Interface)',
    110: 'POP3 (Mail Retrieval)',
    135: 'MSRPC (Windows RPC Endpoint)',
    143: 'IMAP (Mail Service)',
    161: 'SNMP v1/v2 (Network Management)',
    443: 'HTTPS (Encrypted Web Interface)',
    445: 'SMB (Windows File Sharing)',
    554: 'RTSP (Camera Video Feed)',
    631: 'IPP / AirPrint (Printer Service)',
    1400: 'Sonos Speaker Control',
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
    6668: 'Tuya Smart Home LAN Protocol',
    7000: 'AirPlay (Media Streaming)',
    7680: 'Windows Delivery Optimization',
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
    62078: 'Apple iOS Lockdown / Sync',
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
    631: 'Internet Printing Protocol / AirPrint queue.',
    1400: 'Sonos wireless speaker control endpoint.',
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
    6668: 'Local Tuya smart plug/appliance control channel.',
    7000: 'Apple AirPlay audio/video streaming receiver service.',
    7680: 'Built-in Windows Update LAN peer-delivery service.',
    8000: 'Surveillance camera or media management port.',
    8008: 'Chromecast audio/video casting endpoint.',
    8080: 'Secondary web portal or administration interface.',
    8443: 'TLS encrypted secondary web management portal.',
    8888: 'Secondary development or HTTP proxy port.',
    9100: 'Unauthenticated direct network printing queue.',
    27017: 'Direct NoSQL document database listening on local network.',
    37777: 'Dahua DVR/NVR proprietary video stream port.',
    62078: 'Apple iPhone / iPad Wi-Fi sync & continuity service.',
  };

  static String serviceNameForPort(int port) =>
      portServiceNames[port] ?? 'Port $port';

  static String shortServiceNameForPort(int port) =>
      (portServiceNames[port] ?? 'TCP Service').split(' (').first;

  /// Returns true when a failed TCP connect received an active TCP RST (`ECONNREFUSED` / `ECONNRESET`),
  /// proving a live device answered ARP and rejected the closed port (unlike dead IPs which time out).
  static bool isAliveFromSocketError(Object error) {
    if (error is SocketException) {
      final code = error.osError?.errorCode;
      // Linux/Android: 111=ECONNREFUSED, 104=ECONNRESET
      // macOS/iOS: 61=ECONNREFUSED, 54=ECONNRESET
      // Windows: 10061=WSAECONNREFUSED, 10054=WSAECONNRESET
      if (code == 111 ||
          code == 104 ||
          code == 61 ||
          code == 54 ||
          code == 10061 ||
          code == 10054) {
        return true;
      }
      final msg = '${error.message} ${error.osError?.message ?? ''}'.toLowerCase();
      if (msg.contains('connection refused') ||
          msg.contains('connection reset') ||
          msg.contains('actively refused')) {
        return true;
      }
    }
    return false;
  }

  bool _isScanCancelled = false;

  bool get wasCancelled => _isScanCancelled;

  void cancelScan() {
    _isScanCancelled = true;
    AndroidLanBridge.cancelLanScan();
  }

  static int compareIps(String a, String b) {
    final pa = a.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final pb = b.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    for (int i = 0; i < 4 && i < pa.length && i < pb.length; i++) {
      if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
    }
    return a.compareTo(b);
  }

  /// Computes a smooth, live-calibrated ETA (seconds) blending a subnet-scaled prior
  /// with observed real throughput so early startup jitter never spikes to wild numbers.
  static int estimateRemainingSeconds({
    required double ratio,
    required int elapsedMs,
    required double priorTotalSec,
    int? previousEtaSec,
  }) {
    final r = ratio.clamp(0.0, 1.0);
    if (r >= 0.99) return 0;
    final safePrior = priorTotalSec.clamp(1.0, 600.0);
    if (r <= 0.01 || elapsedMs <= 0) {
      return safePrior.round().clamp(1, 600);
    }
    final elapsedSec = elapsedMs / 1000.0;
    final observedTotal = (elapsedSec / r).clamp(1.0, 600.0);
    final obsWeight = (r / 0.25).clamp(0.0, 1.0);
    final estTotal = safePrior * (1.0 - obsWeight) + observedTotal * obsWeight;
    final rawRem = (estTotal - elapsedSec).ceil().clamp(1, 600);
    if (previousEtaSec != null && previousEtaSec > 0) {
      return (previousEtaSec * 0.35 + rawRem * 0.65).round().clamp(1, 600);
    }
    return rawRem;
  }

  /// Human-friendly bilingual ETA formatter.
  static String formatEta(int? seconds, {required bool isZh}) {
    if (seconds == null) {
      return isZh ? '正在估算剩余时间...' : 'Estimating time...';
    }
    if (seconds <= 0) {
      return isZh ? '即将完成' : 'Finishing...';
    }
    if (seconds < 60) {
      return isZh ? '预计剩余约 $seconds 秒' : '~$seconds s left';
    }
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return isZh ? '预计剩余约 $m 分 $s 秒' : '~${m}m ${s}s left';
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

  /// Two-stage DTIM-safe subnet discovery + multi-protocol identity resolution:
  /// - Phase 0: Multicast SSDP/UPnP + mDNS/Bonjour + ARP cache pre-discovery
  /// - Phase 1: Fast TCP SYN + RST liveness sweep across all 254 IPs (+ mesh gateway)
  /// - Phase 2: Full security port audit, banner grab, and Router-DNS/mDNS/NetBIOS/HTTP naming on live hosts
  Future<List<DiscoveredDevice>> scanSubnet({
    required String subnetPrefix,
    required String localIp,
    required String gatewayIp,
    NetworkContext? networkContext,
    Function(ScannerProgress progress)? onProgress,
  }) async {
    _isScanCancelled = false;
    final ctx = networkContext ??
        NetworkContext(
          localIp: localIp,
          subnetPrefix: subnetPrefix,
          gatewayIp: gatewayIp,
          wifiSsid: 'Home Wi-Fi',
        );
    final settings = AppSettingsService();
    // Cap Phase-1 host slice at 10 IPs so Wi-Fi router 2.4GHz DTIM broadcast buffer never overflows
    final int batchSize = settings.maxParallelSockets.clamp(5, 10);
    final int wakeTimeoutMs =
        settings.portScanTimeoutMs < 460 ? 460 : settings.portScanTimeoutMs;
    final int auditTimeoutMs =
        settings.portScanTimeoutMs < 260 ? 260 : settings.portScanTimeoutMs;

    final targetIps = ctx.hostIpsToScan();
    final int totalSteps = targetIps.length + 50;
    final scanWatch = Stopwatch()..start();
    final double subnetScale = (targetIps.length / 254.0).clamp(0.25, 4.0);
    final double priorTotalSec =
        (Platform.isAndroid ? 26.0 : 18.0) * subnetScale;
    double lastEmittedRatio = 0.0;
    int? lastEtaSec;

    void emitProgress({
      required double ratio,
      required int completedHosts,
      required String currentTarget,
      required int devicesFound,
      required int stageIndex,
      required String stageLabelEn,
      required String stageLabelZh,
      bool isCancelled = false,
    }) {
      final clamped = ratio.clamp(0.0, 1.0);
      if (clamped > lastEmittedRatio) {
        lastEmittedRatio = clamped;
      }
      final eta = isCancelled
          ? 0
          : estimateRemainingSeconds(
              ratio: lastEmittedRatio,
              elapsedMs: scanWatch.elapsedMilliseconds,
              priorTotalSec: priorTotalSec,
              previousEtaSec: lastEtaSec,
            );
      lastEtaSec = eta;
      onProgress?.call(ScannerProgress(
        completedHosts: completedHosts,
        totalHosts: totalSteps,
        currentScanningIp: currentTarget,
        devicesFound: devicesFound,
        isCancelled: isCancelled,
        weightedRatio: lastEmittedRatio,
        estimatedRemainingSec: eta,
        stageIndex: stageIndex,
        totalStages: 5,
        stageLabelEn: stageLabelEn,
        stageLabelZh: stageLabelZh,
      ));
    }

    // Acquire Android WifiManager.MulticastLock, bind TRANSPORT_WIFI, and start privileged NsdManager
    final nativeBegin = await AndroidLanBridge.beginLanScan();
    final nativeSessionId = (nativeBegin?['sessionId'] as num?)?.toInt();
    try {
      emitProgress(
        ratio: 0.03,
        completedHosts: 4,
        currentTarget: 'mDNS, UPnP & IoT Broadcast...',
        devicesFound: 0,
        stageIndex: 1,
        stageLabelEn: 'Listening to Wi-Fi Broadcasts',
        stageLabelZh: '广播发现智能家居与手机',
      );

      // Phase 0: 2-wave mDNS, SSDP/UPnP XML, Xiaomi miIO, Windows/ONVIF WSD, Kasa/Tapo, Tuya, WiZ, CoAP
      final multicastHints =
          await LanIdentityService.discoverMulticastAndNeighbors(
        subnetPrefix: subnetPrefix,
        localIp: localIp,
        broadcastIp: ctx.broadcastIp,
        acceptIp: ctx.containsIp,
      );

      final liveMap = <String, _LivenessResult>{
        localIp: _LivenessResult(
          ip: localIp,
          isAlive: true,
          rttMs: 1,
          openWakePorts: <int>{},
        ),
        if (NetworkInfoService.isPrivateLanIpv4(gatewayIp))
          gatewayIp: _LivenessResult(
            ip: gatewayIp,
            isAlive: true,
            rttMs: 3,
            openWakePorts: <int>{},
          ),
      };
      for (final ip in multicastHints.keys) {
        liveMap.putIfAbsent(
          ip,
          () => _LivenessResult(
            ip: ip,
            isAlive: true,
            rttMs: 8,
            openWakePorts: <int>{},
          ),
        );
      }

      void mergeNsdMap(Map<String, String> nsd) {
        nsd.forEach((ip, svcName) {
          if (!ctx.containsIp(ip)) return;
          liveMap.putIfAbsent(
            ip,
            () => _LivenessResult(
              ip: ip,
              isAlive: true,
              rttMs: 8,
              openWakePorts: <int>{},
            ),
          );
          final cleaned = LanIdentityService.cleanHostname(svcName);
          if (cleaned != null) {
            multicastHints.putIfAbsent(ip, () => HostIdentityHint()).friendlyName ??=
                cleaned;
          }
        });
      }

      mergeNsdMap(await AndroidLanBridge.getNsdHosts());
      emitProgress(
        ratio: 0.08,
        completedHosts: 10,
        currentTarget: 'mDNS / NSD / UPnP Ready',
        devicesFound: liveMap.length,
        stageIndex: 1,
        stageLabelEn: 'Listening to Wi-Fi Broadcasts',
        stageLabelZh: '广播发现智能家居与手机',
      );

      // Phase 1A (Android Native): Chunked in-process IPPROTO_ICMP + UDP:33434 sweep (updates bar smoothly!)
      if (Platform.isAndroid && !_isScanCancelled) {
        const int icmpChunkSize = 128;
        for (int c = 0; c < targetIps.length && !_isScanCancelled; c += icmpChunkSize) {
          final cEnd = (c + icmpChunkSize > targetIps.length)
              ? targetIps.length
              : c + icmpChunkSize;
          final wave = targetIps.sublist(c, cEnd);
          emitProgress(
            ratio: 0.08 + 0.10 * (c / targetIps.length),
            completedHosts: 12,
            currentTarget: 'ICMP/UDP Wake (${wave.first} – ${wave.last})',
            devicesFound: liveMap.length,
            stageIndex: 2,
            stageLabelEn: 'Fast ICMP & UDP Wake Sweep',
            stageLabelZh: '快速唤醒在线设备',
          );
          final fastHits =
              await AndroidLanBridge.fastIcmpAndUdpSweep(wave, timeoutMs: 520);
          fastHits.forEach((ip, rtt) {
            if (ctx.containsIp(ip)) {
              liveMap.putIfAbsent(
                ip,
                () => _LivenessResult(
                  ip: ip,
                  isAlive: true,
                  rttMs: rtt,
                  openWakePorts: <int>{},
                ),
              );
            }
          });
          emitProgress(
            ratio: 0.08 + 0.10 * (cEnd / targetIps.length),
            completedHosts: 14,
            currentTarget: wave.last,
            devicesFound: liveMap.length,
            stageIndex: 2,
            stageLabelEn: 'Fast ICMP & UDP Wake Sweep',
            stageLabelZh: '快速唤醒在线设备',
          );
        }
      }

      // Phase 1B: ARP-paced TCP SYN/RST + shared-socket UDP (:5353 mDNS QU, :137 NetBIOS, :54321 miIO)
      RawDatagramSocket? udpSweepSock;
      try {
        udpSweepSock = await LanIdentityService.bindLanUdpSocket(localIp);
        udpSweepSock.listen((event) {
          if (event != RawSocketEvent.read) return;
          final dg = udpSweepSock?.receive();
          if (dg == null) return;
          final senderIp = dg.address.address;
          if (!ctx.containsIp(senderIp)) return;
          liveMap.putIfAbsent(
            senderIp,
            () => _LivenessResult(
              ip: senderIp,
              isAlive: true,
              rttMs: 6,
              openWakePorts: <int>{},
            ),
          );
          final hint =
              multicastHints.putIfAbsent(senderIp, () => HostIdentityHint());
          if (dg.port == 5353) {
            final ptr = LanIdentityService.cleanHostname(
                LanIdentityService.parseDnsPtrResponse(dg.data));
            if (ptr != null) hint.hostname ??= ptr;
          } else if (dg.port == 137) {
            final nb = LanIdentityService.parseNetBiosResponse(dg.data);
            if (nb != null) hint.mergeFrom(nb);
          } else if (dg.port == 54321) {
            final mi = LanIdentityService.parseMiioResponse(dg.data);
            if (mi != null) hint.mergeFrom(mi);
          }
        });
      } catch (_) {}

      int completed = 16;
      try {
        for (int start = 0; start < targetIps.length; start += batchSize) {
          if (_isScanCancelled) {
            emitProgress(
              ratio: lastEmittedRatio,
              completedHosts: completed,
              currentTarget: targetIps[start],
              devicesFound: liveMap.length,
              stageIndex: 3,
              stageLabelEn: 'Active Subnet Sweep',
              stageLabelZh: '全网段设备深度探测',
              isCancelled: true,
            );
            break;
          }

          final end = (start + batchSize > targetIps.length)
              ? targetIps.length
              : start + batchSize;
          final slice = targetIps.sublist(start, end);

          if (udpSweepSock != null) {
            for (final ip in slice) {
              try {
                final addr = InternetAddress(ip);
                udpSweepSock.send(LanIdentityService.netBiosQueryPacket, addr, 137);
                udpSweepSock.send(LanIdentityService.miioHelloPacket, addr, 54321);
                final arpa = LanIdentityService.buildReverseArpaName(ip);
                if (arpa != null) {
                  udpSweepSock.send(
                    LanIdentityService.buildDnsPtrQuery(
                      arpa,
                      txId: 0,
                      unicastResponse: true,
                    ),
                    addr,
                    5353,
                  );
                }
              } catch (_) {}
            }
          }

          final batchRes = await Future.wait(slice.map((ip) => _checkHostAlive(
                ip: ip,
                isGuaranteedAlive: liveMap.containsKey(ip),
                timeoutMs: wakeTimeoutMs,
              )));

          for (final res in batchRes) {
            if (res.isAlive) {
              final prev = liveMap[res.ip];
              liveMap[res.ip] = _LivenessResult(
                ip: res.ip,
                isAlive: true,
                rttMs: res.rttMs > 0 ? res.rttMs : (prev?.rttMs ?? 5),
                openWakePorts: {...?prev?.openWakePorts, ...res.openWakePorts},
              );
            }
          }

          completed = 16 + end;
          final phase1bFrac = end / (targetIps.isEmpty ? 1 : targetIps.length);
          emitProgress(
            ratio: 0.18 + 0.34 * phase1bFrac,
            completedHosts: completed,
            currentTarget: slice.last,
            devicesFound: liveMap.length,
            stageIndex: 3,
            stageLabelEn: 'Active Subnet Sweep',
            stageLabelZh: '全网段设备深度探测',
            isCancelled: _isScanCancelled,
          );
        }
        await Future.delayed(const Duration(milliseconds: 120));
      } finally {
        udpSweepSock?.close();
      }

      // Harvest OS ARP cache where available (Android <=9 / Linux) + latest NsdManager resolutions
      await LanIdentityService.readArpNeighbors(
        subnetPrefix,
        (ip) {
          liveMap.putIfAbsent(
            ip,
            () => _LivenessResult(
              ip: ip,
              isAlive: true,
              rttMs: 6,
              openWakePorts: <int>{},
            ),
          );
          return multicastHints.putIfAbsent(ip, () => HostIdentityHint());
        },
        acceptIp: ctx.containsIp,
      );
      mergeNsdMap(await AndroidLanBridge.getNsdHosts());

      // Phase 1C: Deep Stealth & DTIM-Sleep Verification on Remaining Quiet In-Subnet IPs
      // Chunked into 64-IP waves (matches native 72-thread pool) for smooth live progress & instant cancel!
      if (!_isScanCancelled) {
        final quietLocalIps = targetIps
            .where((ip) => !liveMap.containsKey(ip) && ctx.containsIp(ip))
            .toList();
        if (Platform.isAndroid && quietLocalIps.isNotEmpty) {
          const int arpWaveSize = 64;
          final allStealth = <String, int>{};
          bool detectedProxyArp = false;
          for (int w = 0;
              w < quietLocalIps.length && !_isScanCancelled;
              w += arpWaveSize) {
            final wEnd = (w + arpWaveSize > quietLocalIps.length)
                ? quietLocalIps.length
                : w + arpWaveSize;
            final wave = quietLocalIps.sublist(w, wEnd);
            emitProgress(
              ratio: 0.52 + 0.34 * (w / quietLocalIps.length),
              completedHosts: targetIps.length + 20,
              currentTarget: 'ARP Stealth (${wave.first} – ${wave.last})',
              devicesFound: liveMap.length,
              stageIndex: 4,
              stageLabelEn: 'Layer-2 Stealth Device Check',
              stageLabelZh: '深度排查休眠与防隐身设备',
            );
            final oracle = await AndroidLanBridge.arpStealthSweep(
              wave,
              timeoutMs: 3650,
            );
            oracle.direct.forEach((ip, rtt) {
              if (!ctx.containsIp(ip)) return;
              liveMap.putIfAbsent(
                ip,
                () => _LivenessResult(
                  ip: ip,
                  isAlive: true,
                  rttMs: rtt,
                  openWakePorts: <int>{},
                ),
              );
            });
            // Early Proxy-ARP short-circuit: if an entire wave answers stealth, skip remaining waves
            if (wave.length >= 6 && oracle.stealth.length >= wave.length - 1) {
              detectedProxyArp = true;
              break;
            }
            allStealth.addAll(oracle.stealth);
            emitProgress(
              ratio: 0.52 + 0.34 * (wEnd / quietLocalIps.length),
              completedHosts: targetIps.length + 24,
              currentTarget: wave.last,
              devicesFound: liveMap.length,
              stageIndex: 4,
              stageLabelEn: 'Layer-2 Stealth Device Check',
              stageLabelZh: '深度排查休眠与防隐身设备',
            );
          }
          // Proxy-ARP / AP-Isolation Guard: reject large absolute floods (>35) or whole-subnet ratio floods
          final looksLikeProxyArp = detectedProxyArp ||
              allStealth.length > 35 ||
              (quietLocalIps.length >= 6 &&
                  allStealth.length >= quietLocalIps.length - 1);
          if (!looksLikeProxyArp) {
            allStealth.forEach((ip, rtt) {
              if (!ctx.containsIp(ip)) return;
              liveMap.putIfAbsent(
                ip,
                () => _LivenessResult(
                  ip: ip,
                  isAlive: true,
                  rttMs: rtt,
                  openWakePorts: <int>{},
                ),
              );
            });
          }
          mergeNsdMap(await AndroidLanBridge.getNsdHosts());
        } else if (!Platform.isAndroid && quietLocalIps.isNotEmpty) {
          // Safe bounded wave size (8) for desktop/non-Android fallback
          const int pingWaveSize = 8;
          for (int p = 0;
              p < quietLocalIps.length && !_isScanCancelled;
              p += pingWaveSize) {
            final pEnd = (p + pingWaveSize > quietLocalIps.length)
                ? quietLocalIps.length
                : p + pingWaveSize;
            final wave = quietLocalIps.sublist(p, pEnd);
            await Future.wait(wave.map((ip) async {
              final ping = await LanIdentityService.probeIcmpPing(ip);
              if (ping.alive) {
                liveMap[ip] = _LivenessResult(
                  ip: ip,
                  isAlive: true,
                  rttMs: ping.rttMs ?? 8,
                  openWakePorts: <int>{},
                );
                if (ping.ttl != null) {
                  multicastHints.putIfAbsent(ip, () => HostIdentityHint()).ttl ??=
                      ping.ttl;
                }
              }
            }));
            emitProgress(
              ratio: 0.52 + 0.34 * (pEnd / quietLocalIps.length),
              completedHosts: targetIps.length + 24,
              currentTarget: wave.last,
              devicesFound: liveMap.length,
              stageIndex: 4,
              stageLabelEn: 'ICMP Stealth Verification',
              stageLabelZh: '深度排查休眠与防隐身设备',
            );
          }
        }
      }

      final localPhoneModel =
          ctx.localDeviceModel ?? await LanIdentityService.getLocalPhoneModel();

      // Phase 2: Deep Security Port Audit & Multi-Protocol Naming on Confirmed Live Hosts
      final List<DiscoveredDevice> discovered = [];
      final liveList = liveMap.values.toList();
      if (_isScanCancelled) {
        // Return lightweight snapshots for already-discovered hosts instead of discarding them!
        for (final live in liveList) {
          final hint = multicastHints[live.ip];
          final ports = <PortInfo>[];
          final vulns = <SecurityVulnerability>[];
          for (final wp in {...live.openWakePorts, ...?hint?.openUdpPorts}) {
            final isSecure = _safePorts.contains(wp);
            final vuln = VulnerabilityDatabase.getVulnerabilityForPort(wp);
            if (vuln != null &&
                vuln.penaltyPoints > 0 &&
                !vulns.any((v) => v.id == vuln.id)) {
              vulns.add(vuln);
            }
            ports.add(PortInfo(
              port: wp,
              serviceName: serviceNameForPort(wp),
              isSecure: isSecure,
              description: _portDescriptions[wp] ?? 'Network service.',
            ));
          }
          ports.sort((a, b) => a.port.compareTo(b.port));
          vulns.sort((a, b) => b.penaltyPoints.compareTo(a.penaltyPoints));
          final openNums = ports.map((p) => p.port).toList();
          final bestName = hint?.bestName;
          final vendor = VendorLookupService.inferVendor(
            bestName ?? '',
            live.ip,
            gatewayIp,
            macAddress: hint?.macAddress,
            openPorts: openNums,
            hintedVendor: hint?.vendor,
            ttl: hint?.ttl,
          );
          final cat = live.ip == localIp
              ? DeviceCategory.phoneOrTablet
              : VendorLookupService.inferCategory(
                  ip: live.ip,
                  gatewayIp: gatewayIp,
                  openPorts: openNums,
                  hostname: bestName ?? '',
                  vendor: vendor,
                  ttl: hint?.ttl,
                );
          final displayHost = bestName ??
              VendorLookupService.smartFallbackName(
                ip: live.ip,
                category: cat,
                vendor: vendor,
                isLocalPhone: live.ip == localIp,
                isGateway: live.ip == gatewayIp,
                model: hint?.model,
                localPhoneName: localPhoneModel,
              );
          discovered.add(_hydrateSavedMetadata(DiscoveredDevice(
            ip: live.ip,
            macAddress: hint?.macAddress,
            hostname: displayHost,
            vendor: vendor,
            category: cat,
            openPorts: ports,
            vulnerabilities: vulns,
            responseTimeMs: live.rttMs,
          )));
        }
      } else {
        const int auditConcurrency = 6;
        emitProgress(
          ratio: 0.86,
          completedHosts: targetIps.length + 30,
          currentTarget: liveList.isNotEmpty ? liveList.first.ip : gatewayIp,
          devicesFound: liveList.length,
          stageIndex: 5,
          stageLabelEn: 'Security Audit & Local AI Check',
          stageLabelZh: '端口安全体检与本地 AI 分析',
        );
        for (int i = 0; i < liveList.length; i += auditConcurrency) {
          if (_isScanCancelled) break;
          final end = (i + auditConcurrency > liveList.length)
              ? liveList.length
              : i + auditConcurrency;
          final chunk = liveList.sublist(i, end);

          final devices = await Future.wait(chunk.map((live) => _auditLiveHost(
                live: live,
                gatewayIp: gatewayIp,
                isLocalPhone: live.ip == localIp,
                localPhoneName: localPhoneModel,
                perPortTimeoutMs: auditTimeoutMs,
                multicastHint: multicastHints[live.ip],
              )));

          for (final dev in devices) {
            discovered.add(_hydrateSavedMetadata(dev));
          }

          final auditFrac = end / (liveList.isEmpty ? 1 : liveList.length);
          emitProgress(
            ratio: 0.86 + 0.13 * auditFrac,
            completedHosts: targetIps.length + 30 + (auditFrac * 20).round(),
            currentTarget: chunk.last.ip,
            devicesFound: liveList.length,
            stageIndex: 5,
            stageLabelEn: 'Security Audit & Local AI Check',
            stageLabelZh: '端口安全体检与本地 AI 分析',
            isCancelled: _isScanCancelled,
          );
        }

        if (!_isScanCancelled) {
          emitProgress(
            ratio: 1.0,
            completedHosts: totalSteps,
            currentTarget: gatewayIp,
            devicesFound: discovered.length,
            stageIndex: 5,
            stageLabelEn: 'Finalizing Report',
            stageLabelZh: '正在生成体检结果',
          );
        }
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
    } finally {
      await AndroidLanBridge.endLanScan(sessionId: nativeSessionId);
    }
  }

  Future<_LivenessResult> _checkHostAlive({
    required String ip,
    required bool isGuaranteedAlive,
    required int timeoutMs,
  }) async {
    bool alive = isGuaranteedAlive;
    int bestRtt = 0;
    final openWake = <int>{};

    Future<void> probePortList(List<int> ports, int limitMs) async {
      await Future.wait(ports.map((port) async {
        final sw = Stopwatch()..start();
        try {
          final socket = await Socket.connect(
            ip,
            port,
            timeout: Duration(milliseconds: limitMs),
          );
          sw.stop();
          socket.destroy();
          alive = true;
          openWake.add(port);
          if (bestRtt == 0 || sw.elapsedMilliseconds < bestRtt) {
            bestRtt = sw.elapsedMilliseconds;
          }
        } catch (e) {
          sw.stop();
          if (isAliveFromSocketError(e)) {
            alive = true;
            if (bestRtt == 0 || sw.elapsedMilliseconds < bestRtt) {
              bestRtt =
                  sw.elapsedMilliseconds < 1 ? 1 : sw.elapsedMilliseconds;
            }
          }
        }
      }));
    }

    // Step 1: 2-port ARP primer (keeps Linux unres_qlen <= 3 packets so SYNs aren't tail-dropped)
    await probePortList(_primerPorts, timeoutMs ~/ 2 < 240 ? 240 : timeoutMs ~/ 2);
    // Step 2: Secondary wake ports (now travels over resolved unicast ARP if host is online)
    if (!alive) {
      await probePortList(_wakePorts, timeoutMs);
    }

    return _LivenessResult(
      ip: ip,
      isAlive: alive,
      rttMs: bestRtt,
      openWakePorts: openWake,
    );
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
    final liveCheck = await _checkHostAlive(
      ip: ip,
      isGuaranteedAlive: true,
      timeoutMs: 380,
    );
    final lastOctet = ip.split('.').last;
    final isPlaceholderName = hostname == null ||
        hostname.contains('(.$lastOctet)') ||
        LanIdentityService.cleanHostname(hostname) == null;
    final existingHint = HostIdentityHint()
      ..hostname = isPlaceholderName ? null : hostname
      ..macAddress = mac
      ..vendor = (vendor == 'Wi-Fi Connected Device' ||
              vendor == 'Router / Network Gateway' ||
              vendor == 'Privacy-Protected Mobile' ||
              vendor == 'Microsoft Windows PC')
          ? null
          : vendor;

    final timeoutMs =
        AppSettingsService().portScanTimeoutMs.clamp(220, 800);
    final localModel =
        isLocalPhone ? await LanIdentityService.getLocalPhoneModel() : null;
    final audited = await _auditLiveHost(
      live: liveCheck,
      gatewayIp: gatewayIp,
      isLocalPhone: isLocalPhone,
      localPhoneName: localModel,
      perPortTimeoutMs: timeoutMs,
      multicastHint: existingHint,
    );

    return _hydrateSavedMetadata(audited.copyWith(
      macAddress: audited.macAddress ?? mac,
      customAlias: customAlias,
      isTrusted: isTrusted,
      category: audited.openPorts.isEmpty && category != null
          ? category
          : audited.category,
    ));
  }

  static Future<String?> tryGrabBanner(Socket socket, String ip, int port) async {
    StreamSubscription<List<int>>? sub;
    try {
      socket.done.catchError((_) {});
      final completer = Completer<String?>();
      final buffer = <int>[];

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

      return await completer.future
          .timeout(const Duration(milliseconds: 180), onTimeout: () {
        return buffer.isNotEmpty ? _extractCleanBanner(port, buffer) : null;
      });
    } catch (_) {
      return null;
    } finally {
      try {
        await sub?.cancel();
      } catch (_) {}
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

    String cleanLine(String s) {
      final cleaned = s.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim();
      return cleaned.length > 64 ? '${cleaned.substring(0, 64)}...' : cleaned;
    }

    if (port == 80 || port == 8080 || port == 8888 || port == 554) {
      for (final l in lines) {
        if (l.toLowerCase().startsWith('server:')) {
          final merged = cleanLine('${lines.first} • $l');
          return merged.isEmpty ? null : merged;
        }
      }
    }
    final first = cleanLine(lines.first);
    return first.isEmpty ? null : first;
  }

  Future<DiscoveredDevice> _auditLiveHost({
    required _LivenessResult live,
    required String gatewayIp,
    required bool isLocalPhone,
    required int perPortTimeoutMs,
    String? localPhoneName,
    HostIdentityHint? multicastHint,
  }) async {
    final ip = live.ip;
    final stopwatch = Stopwatch()..start();
    final List<PortInfo> openPorts = [];
    final List<SecurityVulnerability> detectedVulns = [];

    // ponytail: 2-wave 16-port cap (~96 FDs max across 6 concurrent live hosts), switch to semaphore if probePorts >50
    const int portWaveSize = 16;
    for (int w = 0; w < probePorts.length; w += portWaveSize) {
      final waveEnd = (w + portWaveSize > probePorts.length)
          ? probePorts.length
          : w + portWaveSize;
      final wave = probePorts.sublist(w, waveEnd);

      await Future.wait(wave.map((port) async {
        Socket? socket;
        try {
          socket = await Socket.connect(
            ip,
            port,
            timeout: Duration(milliseconds: perPortTimeoutMs),
          );

          String? banner;
          if (const {21, 22, 80, 554, 8080, 8888}.contains(port)) {
            banner = await tryGrabBanner(socket, ip, port);
          }

          final isSecure = _safePorts.contains(port);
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
        } catch (_) {
        } finally {
          socket?.destroy();
        }
      }));
    }

    // Merge Stage-1 open wake ports AND Phase-0 confirmed UDP open ports (1900 UPnP, 5353 mDNS, 5683 CoAP)
    final extraPorts = <int>{...live.openWakePorts, ...?multicastHint?.openUdpPorts};
    for (final wp in extraPorts) {
      if (!openPorts.any((p) => p.port == wp)) {
        final isSecure = _safePorts.contains(wp);
        final vuln = VulnerabilityDatabase.getVulnerabilityForPort(wp);
        if (vuln != null &&
            vuln.penaltyPoints > 0 &&
            !detectedVulns.any((v) => v.id == vuln.id)) {
          detectedVulns.add(vuln);
        }
        openPorts.add(PortInfo(
          port: wp,
          serviceName: serviceNameForPort(wp),
          isSecure: isSecure,
          description: _portDescriptions[wp] ?? 'Network service.',
        ));
      }
    }

    openPorts.sort((a, b) => a.port.compareTo(b.port));
    detectedVulns.sort((a, b) => b.penaltyPoints.compareTo(a.penaltyPoints));
    final openPortNums = openPorts.map((p) => p.port).toList();

    // Multi-protocol identity resolution (Router DNS-PTR, unicast mDNS, NetBIOS+MAC, Chromecast JSON, HTTP <title>)
    final identity = await LanIdentityService.resolveUnicastIdentity(
      ip: ip,
      gatewayIp: gatewayIp,
      openPorts: openPortNums,
      existing: multicastHint,
    );

    stopwatch.stop();

    final resolvedName = identity.bestName;
    final category = isLocalPhone
        ? DeviceCategory.phoneOrTablet
        : VendorLookupService.inferCategory(
            ip: ip,
            gatewayIp: gatewayIp,
            openPorts: openPortNums,
            hostname: resolvedName ?? identity.model ?? '',
            vendor: identity.vendor,
            macAddress: identity.macAddress,
            ttl: identity.ttl,
          );

    final vendor = isLocalPhone && localPhoneName != null
        ? localPhoneName.split(' ').first
        : VendorLookupService.inferVendor(
            resolvedName ?? identity.model ?? '',
            ip,
            gatewayIp,
            macAddress: identity.macAddress,
            openPorts: openPortNums,
            hintedVendor: identity.vendor,
            ttl: identity.ttl,
          );

    String? decoratedResolved = resolvedName;
    if (ip == gatewayIp &&
        decoratedResolved != null &&
        !decoratedResolved.toLowerCase().contains('router') &&
        !decoratedResolved.toLowerCase().contains('gateway')) {
      decoratedResolved = '$decoratedResolved Router';
    }

    final finalHostname = decoratedResolved ??
        VendorLookupService.smartFallbackName(
          ip: ip,
          category: category,
          vendor: vendor,
          isLocalPhone: isLocalPhone,
          isGateway: ip == gatewayIp,
          model: identity.model,
          localPhoneName: localPhoneName,
        );

    return DiscoveredDevice(
      ip: ip,
      macAddress: identity.macAddress,
      hostname: finalHostname,
      vendor: vendor,
      category: category,
      openPorts: openPorts,
      vulnerabilities: detectedVulns,
      responseTimeMs:
          live.rttMs > 0 ? live.rttMs : stopwatch.elapsedMilliseconds,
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

    // Keep Demo Mode strictly isolated from real HistoryService saved aliases/trust
    return raw;
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'network_info_service.dart';

class HostIdentityHint {
  String? explicitName; // Human-set names: UPnP <friendlyName>, Cast eureka, mDNS TXT fn=, Web <title>
  String? friendlyName; // mDNS PTR service instance name
  String? hostname;     // Router DNS-PTR, NetBIOS, mDNS SRV, OS reverse DNS
  String? vendor;
  String? model;
  String? macAddress;
  int? ttl;             // ICMP IP TTL (65..128 = Windows NT, <=64 = iOS/Android/Linux/macOS)
  final Set<int> openUdpPorts = <int>{}; // Real UDP ports confirmed open in Phase 0 (1900, 5353, 5683)

  String? get bestName {
    for (final candidate in [explicitName, friendlyName, hostname, model]) {
      final cleaned = LanIdentityService.cleanHostname(candidate);
      if (cleaned != null) return cleaned;
    }
    return null;
  }

  void mergeFrom(HostIdentityHint other) {
    explicitName ??= LanIdentityService.cleanHostname(other.explicitName);
    friendlyName ??= LanIdentityService.cleanHostname(other.friendlyName);
    hostname ??= LanIdentityService.cleanHostname(other.hostname);
    vendor ??= other.vendor;
    model ??= other.model;
    macAddress ??= other.macAddress;
    ttl ??= other.ttl;
    openUdpPorts.addAll(other.openUdpPorts);
  }
}

/// Pure-Dart multi-protocol LAN device & name discovery (zero external packages, zero root).
/// Combines SSDP/UPnP XML, mDNS/Bonjour DNS-SD, Direct Router DNS-PTR, NetBIOS NBSTAT,
/// Chromecast Eureka JSON, HTTP <title>, and opportunistic OS ARP neighbor cache.
class LanIdentityService {
  static const List<String> _mdnsServices = [
    '_services._dns-sd._udp.local',
    '_device-info._tcp.local',
    '_workstation._tcp.local',
    '_googlecast._tcp.local',
    '_androidtvremote2._tcp.local',
    '_adb-tls-connect._tcp.local',
    '_airplay._tcp.local',
    '_raop._tcp.local',
    '_companion-link._tcp.local',
    '_rdlink._tcp.local',
    '_remoted._tcp.local',
    '_sleep-proxy._udp.local',
    '_hap._tcp.local',
    '_matter._tcp.local',
    '_matterc._udp.local',
    '_shelly._tcp.local',
    '_ewelink._tcp.local',
    '_hue._tcp.local',
    '_ipp._tcp.local',
    '_printer._tcp.local',
    '_http._tcp.local',
    '_smb._tcp.local',
    '_miio._udp.local',
    '_esphomelib._tcp.local',
    '_spotify-connect._tcp.local',
  ];

  /// Sanitizes raw DNS/mDNS/NetBIOS names and rejects bare IP addresses or generic junk
  static String? cleanHostname(String? raw) {
    if (raw == null) return null;
    var s = raw.trim();
    if (s.isEmpty) return null;

    // Strip mDNS service suffixes & trailing .local / .lan / .home
    final dotIdx = s.indexOf('._');
    if (dotIdx > 0) s = s.substring(0, dotIdx);
    s = s.replaceFirst(
        RegExp(r'\.(local|lan|home|arpa|internal|localdomain)\.?$',
            caseSensitive: false),
        '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
    s = s.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '').trim();

    // Strip trailing Chromecast / mDNS hex UUID suffix (e.g. "unifi-TV-4027bd7bb31f0ffecb3a8f891d6ec9c7" -> "unifi-TV")
    s = s.replaceFirst(RegExp(r'-[0-9a-f]{16,36}$', caseSensitive: false), '').trim();

    if (s.isEmpty || s.length < 2) return null;
    // Reject bare IPv4 strings returned by reverse lookup
    if (RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(s)) return null;
    // Reject raw machine hex IDs (e.g. Spotify Connect "f896da3be1b2525b") & raw UUIDs ("4027bd7b-b31f-...")
    if (RegExp(r'^[0-9a-f]{12,36}$', caseSensitive: false).hasMatch(s)) {
      return null;
    }
    if (RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
            caseSensitive: false)
        .hasMatch(s)) {
      return null;
    }
    if (RegExp(r'^(localhost|unknown|unknown device|generic|android)$',
            caseSensitive: false)
        .hasMatch(s)) {
      return null;
    }
    return s;
  }

  /// Normalizes a 6-byte hardware MAC address and rejects privacy zeroed/broadcast placeholders
  static String? cleanMacAddress(String? raw) {
    if (raw == null) return null;
    final norm = raw.trim().toUpperCase().replaceAll('-', ':');
    if (!RegExp(r'^([0-9A-F]{2}:){5}[0-9A-F]{2}$').hasMatch(norm)) return null;
    if (norm == '00:00:00:00:00:00' || norm == 'FF:FF:FF:FF:FF:FF') return null;
    return norm;
  }

  /// Binds a UDP socket explicitly to [localIp] with SO_BROADCAST & multicastHops configured
  static Future<RawDatagramSocket> bindLanUdpSocket(
    String? localIp, {
    int port = 0,
    bool reuseAddress = false,
    int multicastHops = 255,
  }) async {
    RawDatagramSocket? sock;
    if (localIp != null && localIp.isNotEmpty) {
      try {
        sock = await RawDatagramSocket.bind(
          InternetAddress(localIp),
          port,
          reuseAddress: reuseAddress,
        );
      } catch (_) {}
    }
    sock ??= await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      port,
      reuseAddress: reuseAddress,
    );
    try {
      sock.broadcastEnabled = true;
    } catch (_) {}
    try {
      sock.multicastHops = multicastHops;
    } catch (_) {}
    return sock;
  }

  static Future<NetworkInterface?> _findInterfaceForIp(String? localIp) async {
    if (localIp == null || localIp.isEmpty) return null;
    try {
      final list = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in list) {
        if (iface.addresses.any((a) => a.address == localIp)) return iface;
      }
    } catch (_) {}
    return null;
  }

  /// Phase 0 passive/multicast/broadcast sweep (~1.1s): discovers SSDP/UPnP, 2-wave mDNS,
  /// Xiaomi miIO, Windows/ONVIF WS-Discovery, TP-Link Kasa/Tapo, Tuya, WiZ, CoAP, and ARP neighbors
  static Future<Map<String, HostIdentityHint>> discoverMulticastAndNeighbors({
    required String subnetPrefix,
    String? localIp,
    String? broadcastIp,
    bool Function(String ip)? acceptIp,
  }) async {
    final Map<String, HostIdentityHint> map = {};
    final isAllowed = acceptIp ?? ((String ip) => ip.startsWith('$subnetPrefix.'));
    final bcast = broadcastIp ?? '$subnetPrefix.255';

    HostIdentityHint ensure(String ip) =>
        map.putIfAbsent(ip, () => HostIdentityHint());

    await Future.wait([
      _discoverSsdp(isAllowed, localIp, ensure),
      _discoverMdnsMulticast(isAllowed, localIp, ensure),
      _discoverIotAndWindowsBroadcasts(isAllowed, localIp, bcast, ensure),
      readArpNeighbors(subnetPrefix, ensure, acceptIp: isAllowed),
    ]);

    return map;
  }

  /// Resolves a single confirmed-live host's name/MAC/vendor via fast unicast protocols (~350ms max)
  static Future<HostIdentityHint> resolveUnicastIdentity({
    required String ip,
    required String gatewayIp,
    required List<int> openPorts,
    HostIdentityHint? existing,
  }) async {
    final hint = existing ?? HostIdentityHint();

    await Future.wait([
      // 1. Direct Router DNS PTR (bypasses Android Private DNS 8.8.8.8 to read router DHCP table!)
      if (hint.bestName == null)
        queryDnsPtr(ip, serverIp: gatewayIp, port: 53).then((name) {
          if (name != null) hint.hostname ??= name;
        }),
      // 2. Unicast mDNS PTR directly to device port 5353 (iPhones, Macs, Linux, Printers)
      if (hint.bestName == null)
        queryDnsPtr(ip, serverIp: ip, port: 5353).then((name) {
          if (name != null) hint.hostname ??= name;
        }),
      // 3. NetBIOS Node Status (UDP 137) -> Windows/Samba PC name + 6-byte hardware MAC!
      queryNetBios(ip).then((nb) {
        if (nb != null) hint.mergeFrom(nb);
      }),
      // 4. Chromecast / Google Home / Android TV eureka_info JSON on port 8008 or HTTPS 8443
      if ((openPorts.contains(8008) || openPorts.contains(8443)) &&
          hint.explicitName == null)
        _fetchEurekaName(ip, preferHttps: !openPorts.contains(8008)).then((eu) {
          if (eu != null) hint.mergeFrom(eu);
        }),
      // 5. HTTP HTML <title> (with 1-hop JS/meta login redirect support) on web management ports
      if (hint.explicitName == null &&
          (openPorts.contains(80) ||
              openPorts.contains(8080) ||
              openPorts.contains(8888)))
        _fetchHttpTitle(
                ip,
                openPorts.contains(80)
                    ? 80
                    : (openPorts.contains(8080) ? 8080 : 8888))
            .then((title) {
          if (title != null) hint.explicitName ??= cleanHostname(title);
        }),
      // 6. TLS X.509 Certificate Subject CN/O on HTTPS 443 / 8443
      if ((openPorts.contains(443) || openPorts.contains(8443)) &&
          (hint.model == null || hint.vendor == null))
        _fetchTlsCertInfo(ip, openPorts.contains(8443) ? 8443 : 443).then((tls) {
          if (tls != null) hint.mergeFrom(tls);
        }),
      // 7. ICMP Echo Ping -> measures IP stack TTL (TTL=128 Windows PC vs TTL=64 Mobile/Linux)
      if (hint.ttl == null)
        probeIcmpPing(ip).then((ping) {
          if (ping.ttl != null) hint.ttl = ping.ttl;
        }),
      // 8. OS reverse lookup fallback
      if (hint.bestName == null)
        InternetAddress(ip)
            .reverse()
            .timeout(const Duration(milliseconds: 220))
            .then((rev) {
          final cleaned = cleanHostname(rev.host);
          if (cleaned != null) hint.hostname ??= cleaned;
        }).catchError((_) {}),
    ]);

    return hint;
  }

  // ────────────────── 1. DNS / mDNS Packet Builder & RFC 1035 Parser ──────────────────

  static String? buildReverseArpaName(String ipv4) {
    final parts = ipv4.split('.');
    if (parts.length != 4) return null;
    return '${parts[3]}.${parts[2]}.${parts[1]}.${parts[0]}.in-addr.arpa';
  }

  static Uint8List buildDnsPtrQuery(
    String qname, {
    int txId = 0x1234,
    bool unicastResponse = false,
  }) {
    final builder = BytesBuilder();
    // mDNS (RFC 6762) uses flags 0x0000; standard unicast DNS uses 0x0100 (RD=1)
    builder.add([
      (txId >> 8) & 0xFF,
      txId & 0xFF,
      unicastResponse ? 0x00 : 0x01,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
    ]);
    for (final label in qname.split('.')) {
      if (label.isEmpty) continue;
      final bytes = utf8.encode(label);
      builder.addByte(bytes.length);
      builder.add(bytes);
    }
    builder.addByte(0x00);
    // QTYPE = PTR (12), QCLASS = IN (1) | RFC 6762 QU unicast-response bit (0x8000)
    builder.add([0x00, 0x0C, unicastResponse ? 0x80 : 0x00, 0x01]);
    return builder.toBytes();
  }

  /// Decodes an RFC 1035 DNS compressed domain name starting at [offset].
  /// Returns `(decodedName, nextOffsetAfterField)` or `null` if malformed.
  static (String, int)? decodeDnsName(Uint8List packet, int offset) {
    if (offset < 0 || offset >= packet.length) return null;
    final labels = <String>[];
    int pos = offset;
    int? nextOffset;
    int jumps = 0;
    bool terminated = false;

    while (pos < packet.length && jumps < 16) {
      final len = packet[pos];
      if (len == 0) {
        pos += 1;
        nextOffset ??= pos;
        terminated = true;
        break;
      }
      // Compression pointer (top 2 bits 11 -> 0xC0)
      if ((len & 0xC0) == 0xC0) {
        if (pos + 1 >= packet.length) return null;
        final target = ((len & 0x3F) << 8) | packet[pos + 1];
        if (target >= packet.length) return null;
        nextOffset ??= pos + 2;
        pos = target;
        jumps++;
        continue;
      }
      // Reject reserved label length prefixes (01 / 10)
      if ((len & 0xC0) != 0) return null;
      if (pos + 1 + len > packet.length) return null;
      labels.add(
          utf8.decode(packet.sublist(pos + 1, pos + 1 + len), allowMalformed: true));
      pos += 1 + len;
    }

    if (!terminated || nextOffset == null) return null;
    return (labels.join('.'), nextOffset);
  }

  /// Queries a DNS server (`gatewayIp:53` or unicast mDNS `ip:5353`) for reverse IPv4 PTR
  static Future<String?> queryDnsPtr(
    String targetIp, {
    required String serverIp,
    required int port,
    int timeoutMs = 280,
  }) async {
    final arpa = buildReverseArpaName(targetIp);
    if (arpa == null) return null;
    final isMdns = port == 5353;
    final query = buildDnsPtrQuery(
      arpa,
      txId: isMdns ? 0x0000 : 0x4755,
      unicastResponse: isMdns,
    );

    RawDatagramSocket? sock;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      final completer = Completer<String?>();
      sock.listen(
        (event) {
          try {
            if (event == RawSocketEvent.read && !completer.isCompleted) {
              final dg = sock?.receive();
              if (dg != null) {
                final parsed = parseDnsPtrResponse(dg.data);
                if (parsed != null && !completer.isCompleted) {
                  completer.complete(cleanHostname(parsed));
                }
              }
            }
          } catch (_) {}
        },
        onError: (_) {
          if (!completer.isCompleted) completer.complete(null);
        },
      );
      sock.send(query, InternetAddress(serverIp), port);
      return await completer.future
          .timeout(Duration(milliseconds: timeoutMs), onTimeout: () => null);
    } catch (_) {
      return null;
    } finally {
      sock?.close();
    }
  }

  static String? parseDnsPtrResponse(Uint8List data) {
    if (data.length < 12) return null;
    if ((data[2] & 0x80) == 0) return null; // Ignore DNS/mDNS queries (QR bit must be 1)
    final qdCount = (data[4] << 8) | data[5];
    final anCount = (data[6] << 8) | data[7];
    if (anCount == 0) return null;

    int offset = 12;
    for (int q = 0; q < qdCount; q++) {
      final qn = decodeDnsName(data, offset);
      if (qn == null || qn.$2 + 4 > data.length) return null;
      offset = qn.$2 + 4;
    }

    for (int a = 0; a < anCount; a++) {
      final an = decodeDnsName(data, offset);
      if (an == null || an.$2 + 10 > data.length) return null;
      offset = an.$2;
      final rtype = (data[offset] << 8) | data[offset + 1];
      final rdLen = (data[offset + 8] << 8) | data[offset + 9];
      offset += 10;
      if (offset + rdLen > data.length) return null;
      if (rtype == 12) {
        // PTR record
        final target = decodeDnsName(data, offset);
        if (target != null && target.$1.isNotEmpty) return target.$1;
      }
      offset += rdLen;
    }
    return null;
  }

  static Future<void> _discoverMdnsMulticast(
    bool Function(String ip) acceptIp,
    String? localIp,
    HostIdentityHint Function(String ip) ensure,
  ) async {
    RawDatagramSocket? querySock;
    RawDatagramSocket? mcastSock;
    final queriedServices = <String>{..._mdnsServices};
    final mcast = InternetAddress('224.0.0.251');

    void handleDatagram(Datagram? dg) {
      if (dg == null) return;
      final senderIp = dg.address.address;
      if (!acceptIp(senderIp)) return;
      final newSvcs = _extractMdnsMetadata(dg.data, ensure(senderIp));
      for (final svc in newSvcs) {
        if (queriedServices.length < 48 && queriedServices.add(svc)) {
          try {
            querySock?.send(
              buildDnsPtrQuery(svc, txId: 0, unicastResponse: true),
              mcast,
              5353,
            );
          } catch (_) {}
        }
      }
    }

    try {
      querySock = await bindLanUdpSocket(localIp, reuseAddress: true);
      querySock.listen((event) {
        if (event == RawSocketEvent.read) handleDatagram(querySock?.receive());
      });

      // Bind multicast :5353 (trying reusePort on Android/Linux so we coexist with system mdnsd)
      final wifiIface = await _findInterfaceForIp(localIp);
      try {
        mcastSock = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          5353,
          reuseAddress: true,
          reusePort: !Platform.isWindows,
        );
      } catch (_) {
        try {
          mcastSock = await RawDatagramSocket.bind(
            InternetAddress.anyIPv4,
            5353,
            reuseAddress: true,
          );
        } catch (_) {}
      }
      if (mcastSock != null) {
        try {
          mcastSock.joinMulticast(mcast, wifiIface);
        } catch (_) {}
        mcastSock.listen((event) {
          if (event == RawSocketEvent.read) handleDatagram(mcastSock?.receive());
        });
      }

      // Wave 1 (QU unicast-response) + Wave 2 after 360ms (crosses DTIM=3 beacon sleep cycle!)
      for (final svc in _mdnsServices) {
        querySock.send(
          buildDnsPtrQuery(svc, txId: 0, unicastResponse: true),
          mcast,
          5353,
        );
      }
      await Future.delayed(const Duration(milliseconds: 360));
      for (final svc in _mdnsServices) {
        querySock.send(
          buildDnsPtrQuery(svc, txId: 0, unicastResponse: false),
          mcast,
          5353,
        );
      }
      await Future.delayed(const Duration(milliseconds: 520));
    } catch (_) {
    } finally {
      querySock?.close();
      mcastSock?.close();
    }
  }

  static List<String> _extractMdnsMetadata(Uint8List data, HostIdentityHint hint) {
    final discoveredServiceTypes = <String>[];
    if (data.length < 12) return discoveredServiceTypes;
    if ((data[2] & 0x80) == 0) return discoveredServiceTypes; // Only parse responses (QR == 1)
    final qdCount = (data[4] << 8) | data[5];
    final totalRr = ((data[6] << 8) | data[7]) +
        ((data[8] << 8) | data[9]) +
        ((data[10] << 8) | data[11]);
    if (totalRr > 0) {
      hint.openUdpPorts.add(5353);
    }

    int offset = 12;
    for (int q = 0; q < qdCount; q++) {
      final qn = decodeDnsName(data, offset);
      if (qn == null || qn.$2 + 4 > data.length) return discoveredServiceTypes;
      offset = qn.$2 + 4;
    }

    for (int r = 0; r < totalRr && offset < data.length; r++) {
      final rn = decodeDnsName(data, offset);
      if (rn == null || rn.$2 + 10 > data.length) return discoveredServiceTypes;
      offset = rn.$2;
      final rtype = (data[offset] << 8) | data[offset + 1];
      final rdLen = (data[offset + 8] << 8) | data[offset + 9];
      offset += 10;
      if (offset + rdLen > data.length) return discoveredServiceTypes;

      if (rtype == 12) {
        // PTR -> Either Service Type (_sonos._tcp.local) or Service Instance (Living Room TV._googlecast._tcp.local)
        final ptr = decodeDnsName(data, offset);
        if (ptr != null) {
          if (ptr.$1.startsWith('_')) {
            discoveredServiceTypes.add(ptr.$1);
          } else {
            hint.friendlyName ??= cleanHostname(ptr.$1);
          }
        }
      } else if (rtype == 33 && rdLen > 6) {
        // SRV -> target host e.g. "Ivan-MacBook.local"
        final srvTarget = decodeDnsName(data, offset + 6);
        if (srvTarget != null) {
          hint.hostname ??= cleanHostname(srvTarget.$1);
        }
      } else if (rtype == 16) {
        // TXT key=value pairs (fn=Friendly Name, md=Model, ty=Printer Type)
        int p = offset;
        final end = offset + rdLen;
        while (p < end) {
          final l = data[p];
          p++;
          if (l == 0 || p + l > end) break;
          final kv = utf8.decode(data.sublist(p, p + l), allowMalformed: true);
          p += l;
          final eq = kv.indexOf('=');
          if (eq > 0) {
            final k = kv.substring(0, eq).toLowerCase();
            final v = kv.substring(eq + 1).trim();
            if (v.isNotEmpty) {
              if (k == 'fn' || k == 'n') {
                hint.explicitName ??= cleanHostname(v);
              } else if (k == 'ty') {
                hint.friendlyName ??= cleanHostname(v);
              }
              if (k == 'md' || k == 'model' || k == 'am') hint.model ??= v;
              if (k == 'deviceid' || k == 'mac' || k == 'id') {
                final mac = cleanMacAddress(v);
                if (mac != null) hint.macAddress ??= mac;
              }
            }
          }
        }
      }
      offset += rdLen;
    }
    return discoveredServiceTypes;
  }

  // ────────────────── 2. SSDP / UPnP Multicast & XML FriendlyName ──────────────────

  static Future<void> _discoverSsdp(
    bool Function(String ip) acceptIp,
    String? localIp,
    HostIdentityHint Function(String ip) ensure,
  ) async {
    RawDatagramSocket? sock;
    final xmlLocations = <String, String>{};

    try {
      sock = await bindLanUdpSocket(localIp, multicastHops: 4);
      sock.listen(
        (event) {
          try {
            if (event != RawSocketEvent.read) return;
            final dg = sock?.receive();
            if (dg == null) return;
            final ip = dg.address.address;
            if (!acceptIp(ip)) return;

            final hint = ensure(ip);
            hint.openUdpPorts.add(1900);
            final text = utf8.decode(dg.data, allowMalformed: true);
            for (final line in text.split(RegExp(r'\r?\n'))) {
              final lower = line.toLowerCase();
              if (lower.startsWith('location:') && !xmlLocations.containsKey(ip)) {
                xmlLocations[ip] = line.substring(9).trim();
              } else if (lower.startsWith('server:')) {
                final srv = line.substring(7).trim();
                if (srv.isNotEmpty) hint.model ??= srv.split(',').last.trim();
              }
            }
          } catch (_) {}
        },
        onError: (_) {},
      );

      const mSearch = 'M-SEARCH * HTTP/1.1\r\n'
          'HOST: 239.255.255.250:1900\r\n'
          'MAN: "ssdp:discover"\r\n'
          'MX: 1\r\n'
          'ST: ssdp:all\r\n\r\n';
      final payload = utf8.encode(mSearch);
      final target = InternetAddress('239.255.255.250');
      sock.send(payload, target, 1900);
      await Future.delayed(const Duration(milliseconds: 120));
      sock.send(payload, target, 1900);
      await Future.delayed(const Duration(milliseconds: 650));
    } catch (_) {
    } finally {
      sock?.close();
    }

    // Fetch UPnP XML descriptions in parallel for exact <friendlyName> & <manufacturer>
    await Future.wait(xmlLocations.entries.take(16).map((e) async {
      final xmlInfo = await _fetchUpnpXml(e.value, expectedHost: e.key);
      if (xmlInfo != null) {
        ensure(e.key).mergeFrom(xmlInfo);
      }
    }));
  }

  static HostIdentityHint? parseUpnpXmlBody(String xml) {
    String? tag(String name) {
      final m = RegExp('<$name[^>]*>([^<]+)</$name>', caseSensitive: false)
          .firstMatch(xml);
      return m?.group(1)?.trim();
    }

    final friendly = tag('friendlyName');
    final manufacturer = tag('manufacturer');
    final modelName = tag('modelName');
    if (friendly == null && manufacturer == null && modelName == null) {
      return null;
    }
    return HostIdentityHint()
      ..explicitName = cleanHostname(friendly)
      ..vendor = manufacturer
      ..model = modelName;
  }

  static Future<HostIdentityHint?> _fetchUpnpXml(
    String url, {
    String? expectedHost,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    if (expectedHost != null &&
        uri.host != expectedHost &&
        !NetworkInfoService.isPrivateLanIpv4(uri.host)) {
      return null;
    }
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 450);
    try {
      final req = await client
          .getUrl(uri)
          .timeout(const Duration(milliseconds: 450));
      req.followRedirects = false;
      final resp =
          await req.close().timeout(const Duration(milliseconds: 500));
      final bytes = <int>[];
      await for (final chunk in resp.timeout(const Duration(milliseconds: 450))) {
        bytes.addAll(chunk);
        if (bytes.length > 8192) break;
      }
      return parseUpnpXmlBody(utf8.decode(bytes, allowMalformed: true));
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  // ────────────────── 3. NetBIOS Node Status (UDP 137) Name + MAC ──────────────────

  static final Uint8List netBiosQueryPacket = Uint8List.fromList([
    0x82, 0x28, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x20, 0x43, 0x4B, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41,
    0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41,
    0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x00,
    0x00, 0x21, 0x00, 0x01,
  ]);

  static HostIdentityHint? parseNetBiosResponse(Uint8List data) {
    // Header (12) + Question (38) + Answer header (10) + NumNames (1) = 61 minimum
    if (data.length < 57) return null;
    int numNamesOffset = 56;
    if (numNamesOffset >= data.length) return null;
    final count = data[numNamesOffset];
    if (count == 0 || numNamesOffset + 1 + count * 18 > data.length) return null;

    String? workstationName;
    int pos = numNamesOffset + 1;
    for (int i = 0; i < count; i++) {
      final rawName =
          ascii.decode(data.sublist(pos, pos + 15), allowInvalid: true).trim();
      final suffix = data[pos + 15];
      final flags = (data[pos + 16] << 8) | data[pos + 17];
      final isGroup = (flags & 0x8000) != 0;
      // Unique Workstation (0x00) or File Server (0x20) name
      if (!isGroup && (suffix == 0x00 || suffix == 0x20) && rawName.isNotEmpty) {
        workstationName ??= rawName;
      }
      pos += 18;
    }

    String? mac;
    if (pos + 6 <= data.length) {
      final macBytes = data.sublist(pos, pos + 6);
      if (macBytes.any((b) => b != 0)) {
        mac = macBytes
            .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
            .join(':');
      }
    }

    if (workstationName == null && mac == null) return null;
    return HostIdentityHint()
      ..hostname = cleanHostname(workstationName)
      ..macAddress = cleanMacAddress(mac);
  }

  static Future<HostIdentityHint?> queryNetBios(
    String ip, {
    int timeoutMs = 240,
  }) async {
    RawDatagramSocket? sock;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      final completer = Completer<HostIdentityHint?>();
      sock.listen(
        (event) {
          try {
            if (event == RawSocketEvent.read && !completer.isCompleted) {
              final dg = sock?.receive();
              if (dg != null) {
                completer.complete(parseNetBiosResponse(dg.data));
              }
            }
          } catch (_) {}
        },
        onError: (_) {
          if (!completer.isCompleted) completer.complete(null);
        },
      );
      sock.send(netBiosQueryPacket, InternetAddress(ip), 137);
      return await completer.future
          .timeout(Duration(milliseconds: timeoutMs), onTimeout: () => null);
    } catch (_) {
      return null;
    } finally {
      sock?.close();
    }
  }

  // ────────────────── 4. HTTP <title>, Chromecast JSON & OS ARP ──────────────────

  static Future<HostIdentityHint?> _fetchEurekaName(
    String ip, {
    bool preferHttps = false,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 300)
      ..badCertificateCallback = (_, __, ___) => true;
    try {
      final uri = preferHttps
          ? Uri.parse('https://$ip:8443/setup/eureka_info')
          : Uri.parse('http://$ip:8008/setup/eureka_info');
      final req =
          await client.getUrl(uri).timeout(const Duration(milliseconds: 300));
      final resp = await req.close().timeout(const Duration(milliseconds: 350));
      final bytes = <int>[];
      await for (final chunk in resp.timeout(const Duration(milliseconds: 350))) {
        bytes.addAll(chunk);
        if (bytes.length > 8192) break;
      }
      final body = utf8.decode(bytes, allowMalformed: true);
      final map = jsonDecode(body) as Map<String, dynamic>;
      final name = cleanHostname(map['name']?.toString());
      final mac = cleanMacAddress(map['mac_address']?.toString());
      if (name == null && mac == null) return null;
      return HostIdentityHint()
        ..explicitName = name
        ..macAddress = mac;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static String? extractHtmlTitle(String html) {
    final m = RegExp(r'<title[^>]*>([^<]{2,64})</title>', caseSensitive: false)
        .firstMatch(html);
    if (m == null) return null;
    var title = m
        .group(1)!
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&ndash;', '-')
        .trim();
    // Strip trailing generic login/portal words when preceded by a real brand ("Unifi Login" -> "Unifi")
    final stripped = title
        .replaceFirst(
          RegExp(r'\s*[-–|:]?\s*(login|sign\s*in|web\s*ui|admin|portal|management)$',
              caseSensitive: false),
          '',
        )
        .trim();
    if (stripped.length >= 3) title = stripped;

    // Filter HTTP status error pages ("404 Not Found", "401 Unauthorized", "Index of /") & generic placeholders
    if (RegExp(
          r'^((30[1278]|40[0134]|50[023])\b|index of\b)|'
          r'(not found|forbidden|unauthorized|bad gateway|bad request|internal server error|moved permanently)|'
          r'^(error|redirect|redirecting\.*|welcome|login|sign in|router|web server|untitled|document|system)$',
          caseSensitive: false,
        ).hasMatch(title)) {
      return null;
    }
    return title;
  }

  /// Extracts a local JS or meta-refresh login redirect path (e.g. top.location.replace("/cgi-bin/index2.asp"))
  static String? extractHtmlRedirectPath(String html) {
    final jsMatch = RegExp(
      r'''location(?:\.href|\.(?:replace|assign))?\s*(?:=|\()\s*['"]([^'"]+)['"]''',
      caseSensitive: false,
    ).firstMatch(html);
    final metaMatch = RegExp(
      r'''http-equiv=['"]?refresh['"]?[^>]*url=([^'">\s]+)''',
      caseSensitive: false,
    ).firstMatch(html);
    final raw = (jsMatch?.group(1) ?? metaMatch?.group(1))?.trim();
    if (raw == null || raw.isEmpty || raw.startsWith('javascript:')) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      final uri = Uri.tryParse(raw);
      return uri?.path;
    }
    return raw.startsWith('/') ? raw : '/$raw';
  }

  static Future<String?> _fetchHttpPageBody(
      HttpClient client, Uri uri) async {
    final req =
        await client.getUrl(uri).timeout(const Duration(milliseconds: 320));
    req.followRedirects = false;
    final resp = await req.close().timeout(const Duration(milliseconds: 350));
    final bytes = <int>[];
    await for (final chunk in resp.timeout(const Duration(milliseconds: 350))) {
      bytes.addAll(chunk);
      if (bytes.length > 4096) break;
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  static Future<String?> _fetchHttpTitle(String ip, int port) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 320);
    try {
      final html =
          await _fetchHttpPageBody(client, Uri.parse('http://$ip:$port/'));
      if (html == null) return null;
      final direct = extractHtmlTitle(html);
      if (direct != null) return direct;

      // Follow 1 local JS/meta redirect hop (common on FiberHome/Unifi/ZTE/TP-Link routers)
      final nextPath = extractHtmlRedirectPath(html);
      if (nextPath != null && nextPath != '/') {
        final html2 = await _fetchHttpPageBody(
            client, Uri.parse('http://$ip:$port$nextPath'));
        if (html2 != null) return extractHtmlTitle(html2);
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Extracts device model/vendor from X.509 TLS certificate subject on :443 / :8443
  static Future<HostIdentityHint?> _fetchTlsCertInfo(String ip, int port) async {
    SecureSocket? sock;
    try {
      sock = await SecureSocket.connect(
        ip,
        port,
        timeout: const Duration(milliseconds: 340),
        onBadCertificate: (_) => true,
      );
      final subject = sock.peerCertificate?.subject ?? '';
      if (subject.isEmpty) return null;
      final cn = RegExp(r'(?:^|[/,])\s*CN=([^/,]+)')
          .firstMatch(subject)
          ?.group(1)
          ?.trim();
      final org = RegExp(r'(?:^|[/,])\s*O=([^/,]+)')
          .firstMatch(subject)
          ?.group(1)
          ?.trim();
      String? validModel;
      if (cn != null &&
          !cn.startsWith('*') &&
          cleanHostname(cn) != null &&
          !RegExp(r'^(ca|root|cast|mediacert|localhost)$', caseSensitive: false)
              .hasMatch(cn)) {
        validModel = cn.length > 34 ? cn.substring(0, 34).trim() : cn;
      }
      String? validOrg;
      if (org != null &&
          org.length >= 2 &&
          !RegExp(r'^(Widevine|Google Inc|Internet Widgits)',
                  caseSensitive: false)
              .hasMatch(org)) {
        validOrg = org;
      }
      if (validModel == null && validOrg == null) return null;
      return HostIdentityHint()
        ..model = validModel
        ..vendor = validOrg;
    } catch (_) {
      return null;
    } finally {
      sock?.destroy();
    }
  }

  /// Parses ICMP ping stdout for liveness, IP stack TTL (128=Windows, 64=Mobile/Linux), and RTT
  static ({bool alive, int? ttl, int? rttMs}) parsePingOutput(String stdout) {
    final ttlMatch =
        RegExp(r'ttl[=:]\s*(\d+)', caseSensitive: false).firstMatch(stdout);
    if (ttlMatch == null) return (alive: false, ttl: null, rttMs: null);
    final ttl = int.tryParse(ttlMatch.group(1)!);
    final timeMatch = RegExp(r'time[=<]\s*([\d.]+)', caseSensitive: false)
        .firstMatch(stdout);
    final rtt = timeMatch != null
        ? (double.tryParse(timeMatch.group(1)!)?.round() ?? 1)
        : 1;
    return (alive: true, ttl: ttl, rttMs: rtt < 1 ? 1 : rtt);
  }

  static Future<({bool alive, int? ttl, int? rttMs})> probeIcmpPing(
    String ip,
  ) async {
    Process? proc;
    try {
      final args = Platform.isWindows
          ? ['-n', '1', '-w', '350', ip]
          : (Platform.isMacOS ? ['-c', '1', '-W', '1000', ip] : ['-c', '1', '-W', '1', ip]);
      proc = await Process.start('ping', args);
      proc.stderr.drain<void>().catchError((_) {});
      final outFuture = proc.stdout
          .transform(const Utf8Decoder(allowMalformed: true))
          .join()
          .catchError((_) => '');
      await proc.exitCode.timeout(const Duration(milliseconds: 1100));
      final out =
          await outFuture.timeout(const Duration(milliseconds: 200), onTimeout: () => '');
      return parsePingOutput(out);
    } catch (_) {
      try {
        proc?.kill();
      } catch (_) {}
      return (alive: false, ttl: null, rttMs: null);
    }
  }

  static String? _cachedLocalPhoneModel;
  static bool _checkedLocalPhoneModel = false;

  /// Reads non-sensitive Android device marketing/model name via `getprop` (no permissions needed)
  static Future<String?> getLocalPhoneModel() async {
    if (_checkedLocalPhoneModel) return _cachedLocalPhoneModel;
    _checkedLocalPhoneModel = true;
    if (!Platform.isAndroid) return null;
    try {
      Future<String> prop(String key) async {
        final r = await Process.run('getprop', [key])
            .timeout(const Duration(milliseconds: 180));
        return r.stdout.toString().trim();
      }

      final market = await prop('ro.product.marketname');
      if (market.isNotEmpty) {
        _cachedLocalPhoneModel = market;
        return market;
      }
      final brand = await prop('ro.product.brand');
      final model = await prop('ro.product.model');
      if (model.isNotEmpty) {
        final capBrand = brand.isNotEmpty
            ? '${brand[0].toUpperCase()}${brand.substring(1)}'
            : '';
        _cachedLocalPhoneModel =
            model.toLowerCase().startsWith(brand.toLowerCase()) ||
                    capBrand.isEmpty
                ? model
                : '$capBrand $model';
      }
    } catch (_) {}
    return _cachedLocalPhoneModel;
  }

  static Future<void> readArpNeighbors(
    String subnetPrefix,
    HostIdentityHint Function(String ip) ensure, {
    bool Function(String ip)? acceptIp,
  }) async {
    final isAllowed = acceptIp ?? ((String ip) => ip.startsWith('$subnetPrefix.'));
    try {
      final arpFile = File('/proc/net/arp');
      if (arpFile.existsSync()) {
        for (final line in arpFile.readAsLinesSync().skip(1)) {
          final cols = line.trim().split(RegExp(r'\s+'));
          if (cols.length >= 4 && isAllowed(cols[0])) {
            final mac = cleanMacAddress(cols[3]);
            if (mac != null) ensure(cols[0]).macAddress ??= mac;
          }
        }
      }
    } catch (_) {}

    if (!Platform.isAndroid) {
      try {
        final res = await Process.run('ip', ['neigh'])
            .timeout(const Duration(milliseconds: 250));
        if (res.exitCode == 0) {
          for (final line in res.stdout.toString().split('\n')) {
            final m = RegExp(
                    r'^(\d+\.\d+\.\d+\.\d+)\s+.*lladdr\s+([0-9a-fA-F:-]{17})')
                .firstMatch(line.trim());
            if (m != null && isAllowed(m.group(1)!)) {
              final mac = cleanMacAddress(m.group(2));
              if (mac != null) ensure(m.group(1)!).macAddress ??= mac;
            }
          }
        }
      } catch (_) {}
    }
  }

  // ────────── 5. Smart Home IoT & Windows Broadcast/Multicast Discovery ──────────

  /// Xiaomi / Aqara / Roborock / Yeelight 32-byte miIO UDP :54321 Hello
  static final Uint8List miioHelloPacket = Uint8List.fromList([
    0x21, 0x31, 0x00, 0x20,
    for (int i = 0; i < 28; i++) 0xFF,
  ]);

  /// TP-Link Kasa 29-byte XOR-0xAB `{"system":{"get_sysinfo":{}}}` UDP :9999 query
  static final Uint8List tpLinkKasaQueryPacket = Uint8List.fromList([
    0xd0, 0xf2, 0x81, 0xf8, 0x8b, 0xff, 0x9a, 0xf7,
    0xd5, 0xef, 0x94, 0xb6, 0xd1, 0xb4, 0xc0, 0x9f,
    0xec, 0x95, 0xe6, 0x8f, 0xe1, 0x87, 0xe8, 0xca,
    0xf0, 0x8b, 0xf6, 0x8b, 0xf6,
  ]);

  /// TP-Link Tapo 16-byte TDP v2 broadcast header UDP :20002
  static final Uint8List tpLinkTapoQueryPacket = Uint8List.fromList([
    0x02, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x46, 0x3c, 0xb5, 0xd3,
  ]);

  /// CoAP All-Nodes NON `GET /.well-known/core` (RFC 7252 §8.1) UDP 224.0.1.187:5683
  static final Uint8List coapWellKnownPacket = Uint8List.fromList([
    0x50, 0x01, 0xbb, 0x77, 0xbb, 0x2e, 0x77, 0x65, 0x6c, 0x6c,
    0x2d, 0x6b, 0x6e, 0x6f, 0x77, 0x6e, 0x04, 0x63, 0x6f, 0x72, 0x65,
  ]);

  static String buildWsDiscoveryProbeXml() {
    final rng = Random();
    String hex(int n) => List.generate(
            n, (_) => rng.nextInt(16).toRadixString(16))
        .join();
    final msgId = 'uuid:${hex(8)}-${hex(4)}-4${hex(3)}-a${hex(3)}-${hex(12)}';
    return '<?xml version="1.0" encoding="utf-8"?>'
        '<Envelope xmlns:tds="http://www.onvif.org/ver10/device/wsdl" '
        'xmlns="http://www.w3.org/2003/05/soap-envelope">'
        '<Header>'
        '<wsa:MessageID xmlns:wsa="http://schemas.xmlsoap.org/ws/2004/08/addressing">'
        '$msgId</wsa:MessageID>'
        '<wsa:To xmlns:wsa="http://schemas.xmlsoap.org/ws/2004/08/addressing">'
        'urn:schemas-xmlsoap-org:ws:2005:04:discovery</wsa:To>'
        '<wsa:Action xmlns:wsa="http://schemas.xmlsoap.org/ws/2004/08/addressing">'
        'http://schemas.xmlsoap.org/ws/2005/04/discovery/Probe</wsa:Action>'
        '</Header><Body>'
        '<Probe xmlns="http://schemas.xmlsoap.org/ws/2005/04/discovery"><Types /></Probe>'
        '</Body></Envelope>';
  }

  static HostIdentityHint? parseMiioResponse(Uint8List data) {
    if (data.length < 32 || data[0] != 0x21 || data[1] != 0x31) return null;
    final devId = data
        .sublist(8, 12)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
    return HostIdentityHint()
      ..vendor = 'Xiaomi Ecosystem'
      ..model =
          devId == 'FFFFFFFF' ? 'Xiaomi Smart Home (miIO)' : 'Xiaomi Smart Home ($devId)';
  }

  static String decodeTpLinkXor(Uint8List data) {
    int key = 0xAB;
    final out = Uint8List(data.length);
    for (int i = 0; i < data.length; i++) {
      final b = data[i];
      out[i] = b ^ key;
      key = b;
    }
    return utf8.decode(out, allowMalformed: true);
  }

  static HostIdentityHint? parseTpLinkKasaResponse(Uint8List data) {
    if (data.length < 8) return null;
    try {
      final jsonStr = decodeTpLinkXor(data);
      final root = jsonDecode(jsonStr) as Map<String, dynamic>;
      final sys = (root['system'] as Map<String, dynamic>?)?['get_sysinfo']
          as Map<String, dynamic>?;
      if (sys == null) return null;
      return HostIdentityHint()
        ..explicitName = cleanHostname(sys['alias']?.toString())
        ..model = sys['model']?.toString()
        ..macAddress = cleanMacAddress(sys['mac']?.toString())
        ..vendor = 'TP-Link Technologies';
    } catch (_) {
      return null;
    }
  }

  static HostIdentityHint? parseWsDiscoveryResponse(String xml) {
    if (!xml.contains('ProbeMatch') && !xml.contains('ResolveMatch')) {
      return null;
    }
    if (xml.toLowerCase().contains('onvif.org')) {
      final nameMatch =
          RegExp(r'onvif://www\.onvif\.org/name/([^<\s]+)', caseSensitive: false)
              .firstMatch(xml);
      String? name;
      if (nameMatch != null) {
        final rawName = nameMatch.group(1)!;
        try {
          name = cleanHostname(Uri.decodeComponent(rawName));
        } catch (_) {
          name = cleanHostname(rawName);
        }
      }
      return HostIdentityHint()
        ..explicitName = name
        ..model = name ?? 'ONVIF IP Camera';
    }
    final lowerXml = xml.toLowerCase();
    if (lowerXml.contains('printdevicetype') ||
        lowerXml.contains('wprt:') ||
        lowerXml.contains(':printer')) {
      return HostIdentityHint()..model = 'Network WSD Printer';
    }
    return HostIdentityHint()
      ..vendor = 'Microsoft Windows PC'
      ..model = 'Windows PC / WSD Host';
  }

  static Future<void> _discoverIotAndWindowsBroadcasts(
    bool Function(String ip) acceptIp,
    String? localIp,
    String broadcastIp,
    HostIdentityHint Function(String ip) ensure,
  ) async {
    RawDatagramSocket? sock;
    RawDatagramSocket? tuya6666;
    RawDatagramSocket? tuya6667;

    void onTuyaPacket(Datagram? dg) {
      if (dg == null || dg.data.length < 16) return;
      final ip = dg.address.address;
      if (!acceptIp(ip)) return;
      final d = dg.data;
      final isTuyaMagic = (d[0] == 0x00 &&
              d[1] == 0x00 &&
              ((d[2] == 0x55 && d[3] == 0xAA) ||
                  (d[2] == 0x66 && d[3] == 0x99)));
      if (isTuyaMagic) {
        ensure(ip)
          ..vendor ??= 'Tuya Smart'
          ..model ??= 'Tuya Smart Home Device';
      }
    }

    try {
      sock = await bindLanUdpSocket(localIp, reuseAddress: true);
      sock.listen(
        (event) {
          try {
            if (event != RawSocketEvent.read) return;
            final dg = sock?.receive();
            if (dg == null) return;
            final ip = dg.address.address;
            if (!acceptIp(ip)) return;
            final hint = ensure(ip);
            final p = dg.port;

            if (p == 54321) {
              final mi = parseMiioResponse(dg.data);
              if (mi != null) hint.mergeFrom(mi);
            } else if (p == 9999) {
              final kasa = parseTpLinkKasaResponse(dg.data);
              if (kasa != null) hint.mergeFrom(kasa);
            } else if (p == 20002) {
              hint.vendor ??= 'TP-Link Technologies';
              final txt = utf8.decode(dg.data, allowMalformed: true);
              final mod = RegExp(r'"device_model"\s*:\s*"([^"]+)"')
                  .firstMatch(txt)
                  ?.group(1);
              hint.model ??= mod != null ? 'TP-Link Tapo $mod' : 'TP-Link Tapo Device';
            } else if (p == 3702) {
              final wsd = parseWsDiscoveryResponse(
                  utf8.decode(dg.data, allowMalformed: true));
              if (wsd != null) hint.mergeFrom(wsd);
            } else if (p == 38899) {
              hint.vendor ??= 'WiZ Smart Lighting';
              final txt = utf8.decode(dg.data, allowMalformed: true);
              final mac = RegExp(r'"mac"\s*:\s*"([0-9a-fA-F]{12})"')
                  .firstMatch(txt)
                  ?.group(1);
              if (mac != null) {
                final colons = [
                  for (int i = 0; i < 12; i += 2) mac.substring(i, i + 2)
                ].join(':');
                hint.macAddress ??= cleanMacAddress(colons);
              }
              hint.model ??= 'WiZ Smart Bulb';
            } else if (p == 137) {
              final nb = parseNetBiosResponse(dg.data);
              if (nb != null) hint.mergeFrom(nb);
            } else if (p == 5683 && dg.data.length >= 4 && ((dg.data[0] >> 6) & 0x03) == 1) {
              hint.openUdpPorts.add(5683);
              hint.model ??= 'CoAP IoT Device';
            }
          } catch (_) {}
        },
        onError: (_) {},
      );

      // Passive Tuya heartbeat listeners (:6666 & :6667)
      try {
        tuya6666 = await RawDatagramSocket.bind(
            InternetAddress.anyIPv4, 6666,
            reuseAddress: true);
        tuya6666.broadcastEnabled = true;
        tuya6666.listen(
          (e) {
            try {
              if (e == RawSocketEvent.read) onTuyaPacket(tuya6666?.receive());
            } catch (_) {}
          },
          onError: (_) {},
        );
      } catch (_) {}
      try {
        tuya6667 = await RawDatagramSocket.bind(
            InternetAddress.anyIPv4, 6667,
            reuseAddress: true);
        tuya6667.broadcastEnabled = true;
        tuya6667.listen(
          (e) {
            try {
              if (e == RawSocketEvent.read) onTuyaPacket(tuya6667?.receive());
            } catch (_) {}
          },
          onError: (_) {},
        );
      } catch (_) {}

      final subnetBcast = InternetAddress(broadcastIp);
      final globalBcast = InternetAddress('255.255.255.255');
      final wsdMcast = InternetAddress('239.255.255.250');
      final coapMcast = InternetAddress('224.0.1.187');
      final wizBytes =
          utf8.encode('{"method":"getSystemConfig","params":{}}');

      void sendAllProbes() {
        // Fresh random MessageID per wave so compliant Windows/ONVIF stacks don't deduplicate Wave 2
        final wsdBytes = utf8.encode(buildWsDiscoveryProbeXml());
        for (final target in [subnetBcast, globalBcast]) {
          try {
            sock?.send(miioHelloPacket, target, 54321);
            sock?.send(tpLinkKasaQueryPacket, target, 9999);
            sock?.send(tpLinkTapoQueryPacket, target, 20002);
            sock?.send(wizBytes, target, 38899);
            sock?.send(wsdBytes, target, 3702);
          } catch (_) {}
        }
        try {
          sock?.send(netBiosQueryPacket, subnetBcast, 137);
          sock?.send(wsdBytes, wsdMcast, 3702);
          sock?.send(coapWellKnownPacket, coapMcast, 5683);
        } catch (_) {}
      }

      // Send 2 waves separated by 330ms to cross DTIM=3 sleeping IoT & laptop wake windows
      sendAllProbes();
      await Future.delayed(const Duration(milliseconds: 330));
      sendAllProbes();
      await Future.delayed(const Duration(milliseconds: 520));
    } catch (_) {
    } finally {
      sock?.close();
      tuya6666?.close();
      tuya6667?.close();
    }
  }
}

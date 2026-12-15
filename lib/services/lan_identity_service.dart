import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class HostIdentityHint {
  String? explicitName; // Human-set names: UPnP <friendlyName>, Cast eureka, mDNS TXT fn=, Web <title>
  String? friendlyName; // mDNS PTR service instance name
  String? hostname;     // Router DNS-PTR, NetBIOS, mDNS SRV, OS reverse DNS
  String? vendor;
  String? model;
  String? macAddress;
  int? ttl;             // ICMP IP TTL (65..128 = Windows NT, <=64 = iOS/Android/Linux/macOS)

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
    '_airplay._tcp.local',
    '_raop._tcp.local',
    '_companion-link._tcp.local',
    '_hap._tcp.local',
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

  /// Binds a UDP socket explicitly to [localIp] so multicast/broadcast egresses via Wi-Fi (not 4G/VPN)
  static Future<RawDatagramSocket> bindLanUdpSocket(
    String? localIp, {
    int port = 0,
    bool reuseAddress = false,
  }) async {
    if (localIp != null && localIp.isNotEmpty) {
      try {
        return await RawDatagramSocket.bind(
          InternetAddress(localIp),
          port,
          reuseAddress: reuseAddress,
        );
      } catch (_) {}
    }
    return RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      port,
      reuseAddress: reuseAddress,
    );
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

  /// Phase 0 passive/multicast sweep (~900ms): discovers SSDP/UPnP, mDNS, and ARP neighbors
  static Future<Map<String, HostIdentityHint>> discoverMulticastAndNeighbors({
    required String subnetPrefix,
    String? localIp,
  }) async {
    final Map<String, HostIdentityHint> map = {};

    HostIdentityHint ensure(String ip) =>
        map.putIfAbsent(ip, () => HostIdentityHint());

    await Future.wait([
      _discoverSsdp(subnetPrefix, localIp, ensure),
      _discoverMdnsMulticast(subnetPrefix, localIp, ensure),
      readArpNeighbors(subnetPrefix, ensure),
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
    final labels = <String>[];
    int pos = offset;
    int? nextOffset;
    int jumps = 0;

    while (pos < packet.length && jumps < 16) {
      final len = packet[pos];
      if (len == 0) {
        pos += 1;
        nextOffset ??= pos;
        break;
      }
      // Compression pointer (top 2 bits 11 -> 0xC0)
      if ((len & 0xC0) == 0xC0) {
        if (pos + 1 >= packet.length) return null;
        nextOffset ??= pos + 2;
        pos = ((len & 0x3F) << 8) | packet[pos + 1];
        jumps++;
        continue;
      }
      if (pos + 1 + len > packet.length) return null;
      labels.add(
          utf8.decode(packet.sublist(pos + 1, pos + 1 + len), allowMalformed: true));
      pos += 1 + len;
    }

    if (nextOffset == null) return null;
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
      sock.listen((event) {
        if (event == RawSocketEvent.read && !completer.isCompleted) {
          final dg = sock?.receive();
          if (dg != null) {
            final parsed = parseDnsPtrResponse(dg.data);
            if (parsed != null && !completer.isCompleted) {
              completer.complete(cleanHostname(parsed));
            }
          }
        }
      });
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
    String subnetPrefix,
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
      if (!senderIp.startsWith('$subnetPrefix.')) return;
      final newSvcs = _extractMdnsMetadata(dg.data, ensure(senderIp));
      // Follow up any newly enumerated DNS-SD service types (Sonos, Matter, Hue, HomeKit, etc.)
      for (final svc in newSvcs) {
        if (queriedServices.length < 40 && queriedServices.add(svc)) {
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

      // Also listen on multicast :5353 on the Wi-Fi interface when OS allows shared port binding
      try {
        final wifiIface = await _findInterfaceForIp(localIp);
        mcastSock = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          5353,
          reuseAddress: true,
        );
        mcastSock.joinMulticast(mcast, wifiIface);
        mcastSock.listen((event) {
          if (event == RawSocketEvent.read) handleDatagram(mcastSock?.receive());
        });
      } catch (_) {}

      for (final svc in _mdnsServices) {
        querySock.send(
          buildDnsPtrQuery(svc, txId: 0, unicastResponse: true),
          mcast,
          5353,
        );
      }

      await Future.delayed(const Duration(milliseconds: 780));
    } catch (_) {
    } finally {
      querySock?.close();
      mcastSock?.close();
    }
  }

  static List<String> _extractMdnsMetadata(Uint8List data, HostIdentityHint hint) {
    final discoveredServiceTypes = <String>[];
    if (data.length < 12) return discoveredServiceTypes;
    final qdCount = (data[4] << 8) | data[5];
    final totalRr = ((data[6] << 8) | data[7]) +
        ((data[8] << 8) | data[9]) +
        ((data[10] << 8) | data[11]);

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
    String subnetPrefix,
    String? localIp,
    HostIdentityHint Function(String ip) ensure,
  ) async {
    RawDatagramSocket? sock;
    final xmlLocations = <String, String>{};

    try {
      sock = await bindLanUdpSocket(localIp);
      sock.listen((event) {
        if (event != RawSocketEvent.read) return;
        final dg = sock?.receive();
        if (dg == null) return;
        final ip = dg.address.address;
        if (!ip.startsWith('$subnetPrefix.')) return;

        final hint = ensure(ip);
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
      });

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
      final xmlInfo = await _fetchUpnpXml(e.value);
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

  static Future<HostIdentityHint?> _fetchUpnpXml(String url) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 450);
    try {
      final req = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(milliseconds: 450));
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
      ..macAddress = mac;
  }

  static Future<HostIdentityHint?> queryNetBios(
    String ip, {
    int timeoutMs = 240,
  }) async {
    RawDatagramSocket? sock;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      final completer = Completer<HostIdentityHint?>();
      sock.listen((event) {
        if (event == RawSocketEvent.read && !completer.isCompleted) {
          final dg = sock?.receive();
          if (dg != null) {
            completer.complete(parseNetBiosResponse(dg.data));
          }
        }
      });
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
      final body = await resp
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(milliseconds: 350));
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
      ..connectionTimeout = const Duration(milliseconds: 320)
      ..badCertificateCallback = (_, __, ___) => true;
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
      final cn = RegExp(r'CN=([^/,]+)').firstMatch(subject)?.group(1)?.trim();
      final org = RegExp(r'O=([^/,]+)').firstMatch(subject)?.group(1)?.trim();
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
    try {
      final args = Platform.isWindows
          ? ['-n', '1', '-w', '350', ip]
          : ['-c', '1', '-W', '1', ip];
      final res = await Process.run('ping', args)
          .timeout(const Duration(milliseconds: 1150));
      return parsePingOutput(res.stdout.toString());
    } catch (_) {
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
    HostIdentityHint Function(String ip) ensure,
  ) async {
    try {
      final arpFile = File('/proc/net/arp');
      if (arpFile.existsSync()) {
        for (final line in arpFile.readAsLinesSync().skip(1)) {
          final cols = line.trim().split(RegExp(r'\s+'));
          if (cols.length >= 4 && cols[0].startsWith('$subnetPrefix.')) {
            final mac = cleanMacAddress(cols[3]);
            if (mac != null) ensure(cols[0]).macAddress ??= mac;
          }
        }
      }
    } catch (_) {}

    try {
      final res = await Process.run('ip', ['neigh'])
          .timeout(const Duration(milliseconds: 250));
      if (res.exitCode == 0) {
        for (final line in res.stdout.toString().split('\n')) {
          final m = RegExp(r'^(\d+\.\d+\.\d+\.\d+)\s+.*lladdr\s+([0-9a-fA-F:-]{17})')
              .firstMatch(line.trim());
          if (m != null && m.group(1)!.startsWith('$subnetPrefix.')) {
            final mac = cleanMacAddress(m.group(2));
            if (mac != null) ensure(m.group(1)!).macAddress ??= mac;
          }
        }
      }
    } catch (_) {}
  }
}

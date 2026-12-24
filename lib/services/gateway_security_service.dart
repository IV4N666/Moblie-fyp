import 'dart:io';
import 'dart:math';
import 'network_info_service.dart';

enum GatewayAdminStatus {
  hardened,
  httpsEncrypted,
  httpAndHttps,
  httpCleartextOnly,
}

enum DnsSecurityStatus {
  trustedPublic,
  localRouter,
  unknownExternal,
  hijackDetected,
}

class GatewaySecurityReport {
  final String gatewayIp;
  final bool httpOpen;
  final bool httpsOpen;
  final bool httpRedirectsToHttps;
  final GatewayAdminStatus adminStatus;
  final List<String> dnsServers;
  final bool nxdomainHijacked;
  final DnsSecurityStatus dnsStatus;
  final DateTime checkedAt;

  const GatewaySecurityReport({
    required this.gatewayIp,
    required this.httpOpen,
    required this.httpsOpen,
    required this.httpRedirectsToHttps,
    required this.adminStatus,
    required this.dnsServers,
    required this.nxdomainHijacked,
    required this.dnsStatus,
    required this.checkedAt,
  });

  bool get hasRisk =>
      adminStatus == GatewayAdminStatus.httpCleartextOnly ||
      dnsStatus == DnsSecurityStatus.hijackDetected ||
      dnsStatus == DnsSecurityStatus.unknownExternal;

  String adminSummary(bool isZh) {
    switch (adminStatus) {
      case GatewayAdminStatus.hardened:
        return isZh
            ? '路由器未在常规端口暴露管理后台（防护良好）'
            : 'Router admin ports are closed or filtered (hardened)';
      case GatewayAdminStatus.httpsEncrypted:
        return isZh
            ? '路由器管理后台已启用 HTTPS 加密访问'
            : 'Router admin portal enforces encrypted HTTPS';
      case GatewayAdminStatus.httpAndHttps:
        return isZh
            ? '同时开放 HTTP 与 HTTPS：建议优先使用 HTTPS 登录后台'
            : 'Both HTTP & HTTPS open — prefer HTTPS when signing in';
      case GatewayAdminStatus.httpCleartextOnly:
        return isZh
            ? '路由器后台仅支持明文 HTTP：局域网内输入密码有窃听风险'
            : 'Router admin uses cleartext HTTP only — passwords are not encrypted on LAN';
    }
  }

  String dnsSummary(bool isZh) {
    switch (dnsStatus) {
      case DnsSecurityStatus.hijackDetected:
        return isZh
            ? '检测到异常 DNS 劫持/重定向：非法域名被强行解析到了 IP'
            : 'DNS hijacking / sinkhole detected: invalid domain resolved to an IP';
      case DnsSecurityStatus.trustedPublic:
        return isZh
            ? '已使用可信公共 DNS（未发现 DNS 劫持）'
            : 'Using trusted public DNS resolver (NXDOMAIN check passed)';
      case DnsSecurityStatus.localRouter:
        return isZh
            ? '使用家庭路由器默认 DNS（NXDOMAIN 防劫持自检通过）'
            : 'Using local router DNS (NXDOMAIN hijack check passed)';
      case DnsSecurityStatus.unknownExternal:
        return isZh
            ? '检测到未知第三方外部 DNS，建议核实路由器 DNS 设置'
            : 'Unrecognized external DNS server detected — verify router DNS settings';
    }
  }
}

/// Read-only, non-intrusive Gateway Admin HTTPS & DNS Hijack self-check service.
class GatewaySecurityService {
  static const Set<String> _trustedDnsIps = {
    '1.1.1.1',
    '1.0.0.1',
    '8.8.8.8',
    '8.8.4.4',
    '9.9.9.9',
    '149.112.112.112',
    '94.140.14.14',
    '94.140.15.15',
    '208.67.222.222',
    '208.67.220.220',
    '223.5.5.5',
    '223.6.6.6',
    '119.29.29.29',
    '2606:4700:4700::1111',
    '2606:4700:4700::1001',
    '2001:4860:4860::8888',
    '2001:4860:4860::8844',
    '2620:fe::fe',
    '2620:fe::9',
    '2a10:50c0::ad1:ff',
    '2a10:50c0::ad2:ff',
  };

  /// Pure evaluation helper for deterministic unit testing and live probes.
  static GatewaySecurityReport evaluate({
    required String gatewayIp,
    required bool httpOpen,
    required bool httpsOpen,
    required bool httpRedirectsToHttps,
    required List<String> dnsServers,
    required bool nxdomainHijacked,
  }) {
    final GatewayAdminStatus adminStatus;
    if (!httpOpen && !httpsOpen) {
      adminStatus = GatewayAdminStatus.hardened;
    } else if (httpRedirectsToHttps || (httpsOpen && !httpOpen)) {
      adminStatus = GatewayAdminStatus.httpsEncrypted;
    } else if (httpOpen && httpsOpen) {
      adminStatus = GatewayAdminStatus.httpAndHttps;
    } else {
      adminStatus = GatewayAdminStatus.httpCleartextOnly;
    }

    final DnsSecurityStatus dnsStatus = classifyDns(
      dnsServers: dnsServers,
      nxdomainHijacked: nxdomainHijacked,
    );

    return GatewaySecurityReport(
      gatewayIp: gatewayIp,
      httpOpen: httpOpen,
      httpsOpen: httpsOpen,
      httpRedirectsToHttps: httpRedirectsToHttps,
      adminStatus: adminStatus,
      dnsServers: dnsServers,
      nxdomainHijacked: nxdomainHijacked,
      dnsStatus: dnsStatus,
      checkedAt: DateTime.now(),
    );
  }

  static bool _isLocalIpv6(String addr) {
    final lower = addr.toLowerCase();
    if (lower == '::1' || lower == '0:0:0:0:0:0:0:1') return true;
    if (lower.startsWith('fe80:')) return true;
    // Strict RFC 4193 ULA fc00::/7 requires a full 4-hex-digit first hextet (fc00..fdff)
    if (RegExp(r'^f[cd][0-9a-f]{2}:').hasMatch(lower)) return true;
    // IPv4-mapped IPv6 (e.g. ::ffff:192.168.1.1)
    if (lower.startsWith('::ffff:')) {
      final mapped = lower.substring(7);
      return mapped == '127.0.0.1' || NetworkInfoService.isPrivateLanIpv4(mapped);
    }
    return false;
  }

  static DnsSecurityStatus classifyDns({
    required List<String> dnsServers,
    required bool nxdomainHijacked,
  }) {
    if (nxdomainHijacked) return DnsSecurityStatus.hijackDetected;
    if (dnsServers.isEmpty) return DnsSecurityStatus.localRouter;

    final parsed = <InternetAddress>[];
    for (final raw in dnsServers) {
      final clean = raw.split('%').first.trim();
      final addr = InternetAddress.tryParse(clean);
      if (addr != null) parsed.add(addr);
    }
    if (parsed.isEmpty) return DnsSecurityStatus.localRouter;

    bool isTrusted(InternetAddress a) =>
        _trustedDnsIps.contains(a.address.toLowerCase());
    bool isLocal(InternetAddress a) => a.type == InternetAddressType.IPv4
        ? (a.address == '127.0.0.1' || NetworkInfoService.isPrivateLanIpv4(a.address))
        : _isLocalIpv6(a.address);

    if (parsed.every(isTrusted)) return DnsSecurityStatus.trustedPublic;
    if (parsed.every((a) => isLocal(a) || isTrusted(a))) {
      return DnsSecurityStatus.localRouter;
    }
    return DnsSecurityStatus.unknownExternal;
  }

  static GatewaySecurityReport demoReport(String gatewayIp) {
    return evaluate(
      gatewayIp: gatewayIp,
      httpOpen: true,
      httpsOpen: false,
      httpRedirectsToHttps: false,
      dnsServers: [gatewayIp, '1.1.1.1'],
      nxdomainHijacked: false,
    );
  }

  /// Runs live non-intrusive gateway HTTPS (443/8443) + RFC 2606 `.invalid` NXDOMAIN hijack check.
  static Future<GatewaySecurityReport> runCheck({
    required String gatewayIp,
    List<String> dnsServers = const [],
  }) async {
    if (!NetworkInfoService.isPrivateLanIpv4(gatewayIp)) {
      return evaluate(
        gatewayIp: gatewayIp,
        httpOpen: false,
        httpsOpen: false,
        httpRedirectsToHttps: false,
        dnsServers: dnsServers,
        nxdomainHijacked: false,
      );
    }
    final results = await Future.wait([
      _isPortOpen(gatewayIp, 80),
      _isPortOpen(gatewayIp, 443),
      _isPortOpen(gatewayIp, 8443),
      _checkNxdomainHijack(),
    ]);
    final httpOpen = results[0];
    final httpsOpen = results[1] || results[2];
    final nxHijacked = results[3];

    bool redirectsToHttps = false;
    if (httpOpen) {
      redirectsToHttps = await _checkHttpRedirectsToHttps(gatewayIp);
    }

    return evaluate(
      gatewayIp: gatewayIp,
      httpOpen: httpOpen,
      httpsOpen: httpsOpen,
      httpRedirectsToHttps: redirectsToHttps,
      dnsServers: dnsServers,
      nxdomainHijacked: nxHijacked,
    );
  }

  static Future<bool> _isPortOpen(String host, int port) async {
    try {
      final sock = await Socket.connect(
        host,
        port,
        timeout: const Duration(milliseconds: 550),
      );
      sock.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Pure helper validating that an HTTP->HTTPS redirect stays strictly on [gatewayIp]
  /// (blocks MITM redirects to arbitrary third-party or other LAN host IPs).
  static bool isValidGatewayHttpsRedirect(Uri redirectTarget, String gatewayIp) {
    if (redirectTarget.scheme.toLowerCase() != 'https') return false;
    return redirectTarget.host.toLowerCase() == gatewayIp.toLowerCase();
  }

  static Future<bool> _checkHttpRedirectsToHttps(String gatewayIp) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 650);
    const redirectCodes = {301, 302, 303, 307, 308};
    try {
      var uri = Uri.parse('http://$gatewayIp/');
      for (int hop = 0; hop < 2; hop++) {
        final req = await client
            .getUrl(uri)
            .timeout(const Duration(milliseconds: 700));
        req.followRedirects = false;
        final resp =
            await req.close().timeout(const Duration(milliseconds: 700));
        if (!redirectCodes.contains(resp.statusCode)) return false;
        final loc = resp.headers.value(HttpHeaders.locationHeader)?.trim() ?? '';
        if (loc.isEmpty) return false;
        final next = uri.resolve(loc);
        if (next.scheme.toLowerCase() == 'https') {
          if (isValidGatewayHttpsRedirect(next, gatewayIp)) {
            final targetPort = next.hasPort ? next.port : 443;
            return await _isPortOpen(gatewayIp, targetPort);
          }
          // Allow router friendly hostname only if it resolves strictly back to gatewayIp
          if (InternetAddress.tryParse(next.host) == null) {
            final resolved = await InternetAddress.lookup(
              next.host,
              type: InternetAddressType.IPv4,
            ).timeout(const Duration(milliseconds: 600));
            if (resolved.any((a) => a.address == gatewayIp)) {
              final targetPort = next.hasPort ? next.port : 443;
              return await _isPortOpen(gatewayIp, targetPort);
            }
          }
          return false;
        }
        if (next.host.toLowerCase() != gatewayIp.toLowerCase()) return false;
        uri = next;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// RFC 2606 `.invalid` TLD must never resolve; random nonce avoids stale OS DNS caches.
  static Future<bool> _checkNxdomainHijack() async {
    try {
      final nonce = Random().nextInt(1 << 30).toRadixString(36);
      final addrs = await InternetAddress.lookup(
        'wg-$nonce.invalid',
      ).timeout(const Duration(milliseconds: 1100));
      return addrs.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}

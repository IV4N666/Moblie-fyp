import 'dart:io';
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
    } else if (httpsOpen && (!httpOpen || httpRedirectsToHttps)) {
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

  static DnsSecurityStatus classifyDns({
    required List<String> dnsServers,
    required bool nxdomainHijacked,
  }) {
    if (nxdomainHijacked) return DnsSecurityStatus.hijackDetected;
    if (dnsServers.isEmpty) return DnsSecurityStatus.localRouter;

    final ipv4Dns = dnsServers
        .where((s) => RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(s))
        .toList();
    if (ipv4Dns.isEmpty) return DnsSecurityStatus.localRouter;

    final allTrusted = ipv4Dns.every((ip) => _trustedDnsIps.contains(ip));
    if (allTrusted) return DnsSecurityStatus.trustedPublic;

    final allLocalOrTrusted = ipv4Dns.every(
      (ip) =>
          NetworkInfoService.isPrivateLanIpv4(ip) ||
          _trustedDnsIps.contains(ip),
    );
    if (allLocalOrTrusted) return DnsSecurityStatus.localRouter;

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

  /// Runs live non-intrusive gateway HTTPS + RFC 2606 `.invalid` NXDOMAIN hijack check.
  static Future<GatewaySecurityReport> runCheck({
    required String gatewayIp,
    List<String> dnsServers = const [],
  }) async {
    final results = await Future.wait([
      _isPortOpen(gatewayIp, 80),
      _isPortOpen(gatewayIp, 443),
      _checkNxdomainHijack(),
    ]);
    final httpOpen = results[0];
    final httpsOpen = results[1];
    final nxHijacked = results[2];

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

  static Future<bool> _checkHttpRedirectsToHttps(String gatewayIp) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 650);
    try {
      final req = await client
          .getUrl(Uri.parse('http://$gatewayIp/'))
          .timeout(const Duration(milliseconds: 700));
      req.followRedirects = false;
      final resp = await req.close().timeout(const Duration(milliseconds: 700));
      final loc = resp.headers.value(HttpHeaders.locationHeader) ?? '';
      return resp.statusCode >= 300 &&
          resp.statusCode < 400 &&
          loc.toLowerCase().startsWith('https://');
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// RFC 2606 `.invalid` TLD must never resolve; receiving an IP signals DNS hijacking.
  static Future<bool> _checkNxdomainHijack() async {
    try {
      final addrs = await InternetAddress.lookup(
        'wifi-guardian-nxcheck-9488.invalid',
      ).timeout(const Duration(milliseconds: 1100));
      return addrs.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}

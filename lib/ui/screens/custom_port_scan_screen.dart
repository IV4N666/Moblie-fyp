import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/security_model.dart';
import '../../services/app_settings_service.dart';
import '../../services/network_info_service.dart';
import '../../services/scanner_service.dart';
import '../../services/vulnerability_db.dart';

class CustomPortResult {
  final int port;
  final String service;
  final bool isOpen;
  final int latencyMs;
  final String? banner;
  final SecurityVulnerability? vulnerability;

  const CustomPortResult({
    required this.port,
    required this.service,
    required this.isOpen,
    required this.latencyMs,
    this.banner,
    this.vulnerability,
  });
}

class CustomPortScanScreen extends StatefulWidget {
  final String initialIp;
  final String? initialDeviceName;

  const CustomPortScanScreen({
    super.key,
    required this.initialIp,
    this.initialDeviceName,
  });

  @override
  State<CustomPortScanScreen> createState() => _CustomPortScanScreenState();
}

class _CustomPortScanScreenState extends State<CustomPortScanScreen> {
  late TextEditingController _ipController;
  late TextEditingController _portsController;

  bool _isScanning = false;
  int _runId = 0;
  int _scannedCount = 0;
  int _totalPorts = 0;
  int? _etaSec;
  double _timeoutMs = 220.0;

  final List<CustomPortResult> _results = [];

  static const Color primaryWarm = Color(0xFF6D4C41);
  static const Color backgroundWarm = Color(0xFFFAF8F5);
  static const Color cardWarm = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF3E2723);

  @override
  void initState() {
    super.initState();
    _ipController = TextEditingController(text: widget.initialIp);
    _portsController = TextEditingController(
        text: '21, 22, 23, 80, 443, 554, 1883, 3389, 8080, 9100');
  }

  @override
  void dispose() {
    _runId++;
    _ipController.dispose();
    _portsController.dispose();
    super.dispose();
  }

  void _applyPreset(String ports) {
    setState(() {
      _portsController.text = ports;
    });
  }

  List<int> _parsePorts(String text) {
    final Set<int> ports = {};
    final chunks = text.split(',');
    const int maxTotalPorts = 500;

    for (var chunk in chunks) {
      if (ports.length >= maxTotalPorts) break;
      chunk = chunk.trim();
      if (chunk.isEmpty) continue;

      if (chunk.contains('-')) {
        final rangeParts = chunk.split('-');
        if (rangeParts.length == 2) {
          final start = int.tryParse(rangeParts[0].trim());
          final end = int.tryParse(rangeParts[1].trim());
          if (start != null &&
              end != null &&
              start <= end &&
              start >= 1 &&
              end <= 65535) {
            for (int p = start; p <= end && ports.length < maxTotalPorts; p++) {
              ports.add(p);
            }
          }
        }
      } else {
        final p = int.tryParse(chunk);
        if (p != null && p >= 1 && p <= 65535) {
          ports.add(p);
        }
      }
    }
    return ports.toList()..sort();
  }

  Future<void> _startScan() async {
    final isZh = AppSettingsService().isChinese;
    final targetIp = NetworkInfoService.normalizeTargetHost(_ipController.text);
    if (targetIp == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isZh
              ? '请输入有效的 IPv4 地址或主机名（如 192.168.0.1）'
              : 'Please enter a valid IPv4 address or hostname.'),
        ),
      );
      return;
    }
    if (!NetworkInfoService.isAllowedLocalTarget(targetIp)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isZh
              ? '合规安全限制：仅允许检测私有家庭局域网 IP（192.168.x.x / 10.x.x.x / .local），禁止扫描公网服务器。'
              : 'Defensive Home Policy: Only private local Wi-Fi IPs (192.168.x.x / 10.x.x.x / .local) are permitted.'),
          backgroundColor: Colors.red.shade800,
        ),
      );
      return;
    }
    final resolvedAddr =
        await NetworkInfoService.resolveAllowedLocalTarget(targetIp);
    if (!mounted) return;
    if (resolvedAddr == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isZh
              ? '无法解析为合法的私有局域网 IP，已拒绝外部目标连接。'
              : 'Target did not resolve to a private LAN IPv4 address and was blocked.'),
          backgroundColor: Colors.red.shade800,
        ),
      );
      return;
    }
    _ipController.text = targetIp;

    final ports = _parsePorts(_portsController.text);
    if (ports.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isZh
              ? '请输入有效的端口或范围（如 80, 443 或 1-100）'
              : 'Please specify valid ports (e.g., 80, 443 or 1-100).'),
        ),
      );
      return;
    }

    final runId = ++_runId;
    const int batchSize = 15;
    final swTotal = Stopwatch()..start();
    final priorSec =
        ((ports.length / batchSize).ceil() * (_timeoutMs / 1000.0)).clamp(1.0, 120.0);
    setState(() {
      _isScanning = true;
      _results.clear();
      _scannedCount = 0;
      _totalPorts = ports.length;
      _etaSec = priorSec.round();
    });

    for (int i = 0; i < ports.length; i += batchSize) {
      if (!mounted || runId != _runId) break;

      final batch = ports.sublist(
          i, (i + batchSize > ports.length) ? ports.length : i + batchSize);
      final batchResults = await Future.wait(batch.map((port) async {
        final sw = Stopwatch()..start();
        bool isOpen = false;
        String? banner;
        Socket? socket;
        try {
          socket = await Socket.connect(
            resolvedAddr,
            port,
            timeout: Duration(milliseconds: _timeoutMs.toInt()),
          );
          sw.stop();
          isOpen = true;
          banner = await ScannerService.tryGrabBanner(
              socket, resolvedAddr.address, port);
        } catch (_) {
          sw.stop();
        } finally {
          socket?.destroy();
        }

        return CustomPortResult(
          port: port,
          service: ScannerService.shortServiceNameForPort(port),
          isOpen: isOpen,
          latencyMs: sw.elapsedMilliseconds,
          banner: banner,
          vulnerability:
              isOpen ? VulnerabilityDatabase.getVulnerabilityForPort(port) : null,
        );
      }));

      if (!mounted || runId != _runId) break;
      final nextCount = _results.length + batchResults.length;
      final ratio = _totalPorts == 0 ? 1.0 : nextCount / _totalPorts;
      setState(() {
        _results.addAll(batchResults);
        _scannedCount = _results.length;
        _etaSec = ScannerService.estimateRemainingSeconds(
          ratio: ratio,
          elapsedMs: swTotal.elapsedMilliseconds,
          priorTotalSec: priorSec,
          previousEtaSec: _etaSec,
        );
      });
    }

    if (mounted && runId == _runId) {
      setState(() {
        _isScanning = false;
      });
      final openCount = _results.where((r) => r.isOpen).length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isZh
              ? '端口与指纹探测完成：共检查 $_scannedCount 个端口，发现 $openCount 个开放'
              : 'Port & banner probe finished: $openCount open port(s) out of $_scannedCount checked.'),
          backgroundColor: primaryWarm,
        ),
      );
    }
  }

  void _stopScan() {
    _runId++;
    setState(() {
      _isScanning = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isZh = AppSettingsService().isChinese;
    final openPorts = _results.where((r) => r.isOpen).toList();
    final closedPorts = _results.where((r) => !r.isOpen).toList();

    return Scaffold(
      backgroundColor: backgroundWarm,
      appBar: AppBar(
        title: Text(
          widget.initialDeviceName != null
              ? '${isZh ? "端口探测" : "Port Probe"} • ${widget.initialDeviceName}'
              : (isZh ? '自定义端口与指纹扫描' : 'Custom Port & Banner Scanner'),
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 17, color: textDark),
        ),
        backgroundColor: backgroundWarm,
        elevation: 0,
        iconTheme: const IconThemeData(color: primaryWarm),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardWarm,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFEFEBE9)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isZh ? '目标主机 IPv4 / 域名' : 'Target Host IPv4',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14, color: textDark),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _ipController,
                  enabled: !_isScanning,
                  decoration: InputDecoration(
                    hintText: 'e.g. 192.168.0.1',
                    prefixIcon:
                        const Icon(Icons.computer_rounded, color: primaryWarm),
                    filled: true,
                    fillColor: backgroundWarm,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 14),

                Text(
                  isZh
                      ? '端口列表或区间（逗号分隔，单次区间上限 500）'
                      : 'Ports or Range (Comma-separated or Range up to 500)',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14, color: textDark),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _portsController,
                  enabled: !_isScanning,
                  decoration: InputDecoration(
                    hintText: 'e.g. 80, 443, 8080 or 1-100',
                    prefixIcon:
                        const Icon(Icons.numbers_rounded, color: primaryWarm),
                    filled: true,
                    fillColor: backgroundWarm,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                  ),
                ),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildPresetChip('Web & SSH', '22, 80, 443, 8080, 8443'),
                    _buildPresetChip('Databases', '3306, 5432, 6379, 27017'),
                    _buildPresetChip(
                        'IoT & Cameras', '554, 1883, 1900, 2323, 8000, 8081, 37777'),
                    _buildPresetChip('Remote Admin', '22, 23, 445, 3389, 5900'),
                    _buildPresetChip('Top 1-100', '1-100'),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(isZh ? '单端口连接超时：' : 'Socket Connect Timeout:',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: textDark)),
                    ),
                    const SizedBox(width: 8),
                    Text('${_timeoutMs.toInt()} ms',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, color: primaryWarm)),
                  ],
                ),
                Slider(
                  value: _timeoutMs,
                  min: 50,
                  max: 1000,
                  divisions: 19,
                  activeColor: primaryWarm,
                  inactiveColor: Colors.grey.shade300,
                  onChanged:
                      _isScanning ? null : (v) => setState(() => _timeoutMs = v),
                ),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _isScanning ? Colors.red.shade700 : primaryWarm,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _isScanning ? _stopScan : _startScan,
                    icon: Icon(
                        _isScanning ? Icons.stop_rounded : Icons.radar_rounded),
                    label: Text(
                      _isScanning
                          ? (isZh
                              ? '停止探测 ($_scannedCount / $_totalPorts)'
                              : 'Stop Scan ($_scannedCount / $_totalPorts)')
                          : (isZh
                              ? '开始端口与服务指纹探测'
                              : 'Probe Ports & Grab Banners'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ),
                if (_isScanning && _totalPorts > 0) ...[
                  const SizedBox(height: 12),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      end: (_scannedCount / _totalPorts).clamp(0.0, 1.0),
                    ),
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    builder: (context, animVal, _) {
                      final pct = (animVal * 100).round();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  ScannerService.formatEta(_etaSec, isZh: isZh),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: primaryWarm,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '$pct% ($_scannedCount/$_totalPorts)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: textDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: animVal,
                              minHeight: 7,
                              backgroundColor: const Color(0xFFEFEBE9),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  primaryWarm),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (_results.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Results (${openPorts.length} Open, ${closedPorts.length} Closed)',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15, color: textDark),
                  ),
                ),
                if (_isScanning)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: primaryWarm),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            if (openPorts.isNotEmpty)
              ...openPorts.map((r) {
                final vuln = r.vulnerability;
                final isRisky = vuln != null && vuln.penaltyPoints > 0;
                final borderColor = isRisky
                    ? const Color(0xFFF3D5B5)
                    : const Color(0xFFC8E6C9);
                final bgColor = isRisky
                    ? const Color(0xFFFFF8F2)
                    : const Color(0xFFE8F5E9);

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isRisky
                                ? Icons.warning_amber_rounded
                                : Icons.lock_outline_rounded,
                            color: isRisky
                                ? const Color(0xFFD97706)
                                : Colors.green.shade700,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Port ${r.port} (${r.service})',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (isRisky)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFC53030),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${vuln.riskLevel.displayName} • CVSS ${vuln.cvssScore}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isRisky
                                  ? const Color(0xFFD97706)
                                  : Colors.green.shade700,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'OPEN • ${r.latencyMs}ms',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (r.banner != null && r.banner!.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          'Banner: ${r.banner}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: primaryWarm,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),

            if (closedPorts.isNotEmpty)
              ExpansionTile(
                title: Text(
                  '${closedPorts.length} Closed / Filtered Ports',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                initiallyExpanded: false,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cardWarm,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: closedPorts
                          .map((r) => Chip(
                                visualDensity: VisualDensity.compact,
                                backgroundColor: backgroundWarm,
                                label: Text('Port ${r.port} (closed)',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600)),
                              ))
                          .toList(),
                    ),
                  )
                ],
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildPresetChip(String label, String ports) {
    final isSelected = _portsController.text == ports;
    return ActionChip(
      label: Text(label,
          style: TextStyle(
              fontSize: 12, color: isSelected ? Colors.white : textDark)),
      backgroundColor: isSelected ? primaryWarm : backgroundWarm,
      elevation: 0,
      side: BorderSide(
          color: isSelected ? primaryWarm : const Color(0xFFD7CCC8)),
      onPressed: _isScanning ? null : () => _applyPreset(ports),
    );
  }
}

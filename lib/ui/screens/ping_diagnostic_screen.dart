import 'dart:math';
import 'package:flutter/material.dart';
import '../../services/app_settings_service.dart';
import '../../services/ping_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dialogs.dart';

class PingDiagnosticScreen extends StatefulWidget {
  final String initialHost;

  const PingDiagnosticScreen({super.key, required this.initialHost});

  @override
  State<PingDiagnosticScreen> createState() => _PingDiagnosticScreenState();
}

class _PingDiagnosticScreenState extends State<PingDiagnosticScreen> {
  late TextEditingController _hostController;
  int _targetPort = 80;
  final int _totalCount = 15;
  bool _isRunning = false;
  int _runId = 0;

  final List<PingSample> _samples = [];
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(
      text: widget.initialHost.isNotEmpty ? widget.initialHost : '192.168.1.1',
    );
  }

  @override
  void dispose() {
    _runId++;
    _hostController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _startPing() async {
    if (_isRunning) return;
    final isZh = AppSettingsService().isChinese;

    final runId = ++_runId;
    setState(() {
      _isRunning = true;
      _samples.clear();
    });

    final target = await validateAndResolveLanTarget(
      context: context,
      rawInput: _hostController.text,
      isZh: isZh,
    );
    if (!mounted || runId != _runId) return;
    if (target == null) {
      setState(() => _isRunning = false);
      return;
    }
    _hostController.text = target.host;
    final resolvedAddr = target.address;

    for (int i = 1; i <= _totalCount; i++) {
      if (!mounted || runId != _runId) break;

      final sample = await PingDiagnosticService.singleProbe(
        host: resolvedAddr.address,
        resolvedAddress: resolvedAddr,
        port: _targetPort,
        sequence: i,
        timeoutMs: 1200,
      );

      if (!mounted || runId != _runId) break;
      setState(() {
        _samples.add(sample);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });

      await Future.delayed(const Duration(milliseconds: 300));
    }

    if (mounted && runId == _runId) {
      setState(() {
        _isRunning = false;
      });
    }
  }

  void _stopPing() {
    _runId++;
    setState(() {
      _isRunning = false;
    });
  }

  String _localizedSampleStatus(PingSample s, bool isZh) {
    if (!isZh) return s.status;
    if (s.isSuccess) return '响应正常 (TCP)';
    final lower = s.status.toLowerCase();
    if (lower.contains('timeout') || lower.contains('timed out')) {
      return '请求超时';
    }
    if (lower.contains('refused') || lower.contains('reset')) {
      return '端口关闭（主机在线）';
    }
    return '连接失败';
  }

  @override
  Widget build(BuildContext context) {
    final isZh = AppSettingsService().isChinese;
    final stats = PingStatistics.calculate(_samples);

    return Scaffold(
      backgroundColor: AppColors.surfaceWarm,
      appBar: AppBar(
        title: Text(
          isZh
              ? '网络延迟与抖动诊断 (Ping / Jitter)'
              : 'Ping & Network Jitter Diagnostics',
          style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 17,
              color: AppColors.darkEspresso),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final logHeight = max(200.0, constraints.maxHeight - 280.0);
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              children: [
                // Controls Card (stacks cleanly on narrow 360dp screens!)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.cardWhite,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderWarm),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _hostController,
                        enabled: !_isRunning,
                        decoration: InputDecoration(
                          labelText: isZh ? '目标 IP / 域名' : 'Host / IP Address',
                          prefixIcon: const Icon(Icons.network_ping_rounded,
                              color: AppColors.primaryWarm),
                          filled: true,
                          fillColor: AppColors.surfaceWarm,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            isZh ? '探测端口：' : 'Probe Port:',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.deepMocha),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonHideUnderline(
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceWarm,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: DropdownButton<int>(
                                  isExpanded: true,
                                  value: _targetPort,
                                  dropdownColor: AppColors.cardWhite,
                                  onChanged: _isRunning
                                      ? null
                                      : (v) =>
                                          setState(() => _targetPort = v ?? 80),
                                  items: const [
                                    DropdownMenuItem(
                                        value: 80, child: Text('80 · HTTP')),
                                    DropdownMenuItem(
                                        value: 443, child: Text('443 · HTTPS')),
                                    DropdownMenuItem(
                                        value: 53, child: Text('53 · DNS')),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isRunning
                                ? AppColors.dangerRed
                                : AppColors.primaryWarm,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isRunning ? _stopPing : _startPing,
                          icon: Icon(_isRunning
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded),
                          label: Text(_isRunning
                              ? (isZh ? '停止延迟测试' : 'Stop Ping Test')
                              : (isZh
                                  ? '开始连续延迟与抖动测试 ($_totalCount 次)'
                                  : 'Run Ping Diagnostic ($_totalCount Packets)')),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Statistics Grid
                if (_samples.isNotEmpty) ...[
                  Row(
                    children: [
                      _buildStatCard(isZh ? '平均延迟' : 'Avg Latency',
                          '${stats.avgLatencyMs} ms', Icons.speed_rounded,
                          AppColors.goodSage),
                      const SizedBox(width: 8),
                      _buildStatCard(isZh ? '网络抖动' : 'Jitter',
                          '${stats.jitterMs} ms', Icons.waves_rounded,
                          AppColors.primaryWarm),
                      const SizedBox(width: 8),
                      _buildStatCard(
                          isZh ? '最小/最大' : 'Min / Max',
                          '${stats.minLatencyMs} / ${stats.maxLatencyMs}',
                          Icons.swap_vert_rounded,
                          AppColors.warnAmber),
                      const SizedBox(width: 8),
                      _buildStatCard(
                          isZh ? '丢包率' : 'Loss Rate',
                          '${stats.packetLossRate}%',
                          Icons.signal_cellular_connected_no_internet_4_bar_rounded,
                          stats.packetLossRate > 0
                              ? AppColors.dangerRed
                              : AppColors.safeGreen),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],

                // Live Log Stream
                SizedBox(
                  height: logHeight,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderWarm),
                    ),
                    child: _samples.isEmpty
                        ? Center(
                            child: Text(
                              isZh
                                  ? '点击上方按钮开始测试路由器或设备的响应延迟、网络抖动与稳定性。'
                                  : 'Press "Run Ping Diagnostic" to probe round-trip latency and stability.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.grey.shade600, fontSize: 13),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            itemCount: _samples.length,
                            itemBuilder: (ctx, idx) {
                              final s = _samples[idx];
                              final latColor = s.isSuccess
                                  ? (s.latencyMs < 30
                                      ? AppColors.safeGreen
                                      : (s.latencyMs < 100
                                          ? AppColors.warnAmber
                                          : AppColors.dangerRed))
                                  : AppColors.dangerRed;

                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          s.isSuccess
                                              ? Icons.check_circle_rounded
                                              : Icons.cancel_rounded,
                                          size: 16,
                                          color: latColor,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          isZh
                                              ? '第 #${s.sequence} 次'
                                              : 'Seq #${s.sequence}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: AppColors.darkEspresso),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _localizedSampleStatus(s, isZh),
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade700),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: latColor.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${s.latencyMs} ms',
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: latColor),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13, color: color)),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade700)),
            ),
          ],
        ),
      ),
    );
  }
}

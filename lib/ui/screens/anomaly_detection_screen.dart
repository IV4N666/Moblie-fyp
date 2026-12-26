import 'package:flutter/material.dart';
import '../../models/device_model.dart';
import '../../services/anomaly_detection_service.dart';
import '../../services/app_settings_service.dart';
import '../../services/local_ai_service.dart';
import 'device_detail_screen.dart';

class AnomalyDetectionScreen extends StatelessWidget {
  final List<DiscoveredDevice> devices;
  final String? gatewayIp;
  final String? localIp;
  final bool isDemoMode;
  final ValueChanged<DiscoveredDevice>? onDeviceUpdated;

  const AnomalyDetectionScreen({
    super.key,
    required this.devices,
    this.gatewayIp,
    this.localIp,
    this.isDemoMode = false,
    this.onDeviceUpdated,
  });

  static const primaryWarm = Color(0xFF6D4C41);
  static const deepMocha = Color(0xFF4E342E);
  static const softBrown = Color(0xFF8D6E63);
  static const warmCream = Color(0xFFF5EFEB);

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsService();
    final isZh = settings.isChinese;
    final isExpert = settings.isExpertMode;
    final profiles = AnomalyDetectionService.analyzeNetwork(devices);
    final anomalousCount = profiles.where((p) => p.isAnomalous).length;
    final hasDevices = devices.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(isZh ? 'AI 设备异常行为检测' : 'AI Behavioral Anomaly Detector'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6D4C41), Color(0xFF8D6E63)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x206D4C41),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.psychology_outlined,
                          color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isExpert
                                ? (isZh
                                    ? '无监督设备行为基线分析'
                                    : 'Unsupervised Baseline Profiling')
                                : (isZh
                                    ? '智能设备异常行为体检'
                                    : 'Smart Behavior Check'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            isZh
                                ? '识别“伪装设备”与不合常理的后门服务'
                                : 'Detects uncharacteristic ports & compromised IoT behavior',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  isZh
                      ? '自动对比每类家电的正常行为特征（例如：智能插座或摄像头不应该开启黑客常用的远程命令行或大型数据库），帮你揪出可能中毒或留有后门的设备。'
                      : 'Compares each device against expected smart-home behavioral baselines (for example, flagging a camera or smart plug that exposes root shell daemons or database engines).',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.92),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                if (isExpert && LocalAiForest.isLoaded) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isZh
                          ? '🤖 端侧离线随机森林 AI 已启用（${LocalAiForest.treeCount} 棵决策树 • 0 云端上传）'
                          : '🤖 On-Device Random Forest AI Active (${LocalAiForest.treeCount} trees • 100% Offline)',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          Card(
            elevation: 0.8,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: !hasDevices
                        ? const Color(0xFFFFF8E1)
                        : (anomalousCount > 0
                            ? const Color(0xFFFFF3E0)
                            : const Color(0xFFEAF5EE)),
                    child: Icon(
                      !hasDevices
                          ? Icons.wifi_find_rounded
                          : (anomalousCount > 0
                              ? Icons.warning_amber_rounded
                              : Icons.verified_user_outlined),
                      color: !hasDevices
                          ? const Color(0xFFC88A2E)
                          : (anomalousCount > 0
                              ? const Color(0xFFD97706)
                              : const Color(0xFF2D6A4F)),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          !hasDevices
                              ? (isZh
                                  ? '尚未扫描设备（已分析 0 台）'
                                  : 'No Devices Scanned Yet (0 Checked)')
                              : (anomalousCount > 0
                                  ? (isZh
                                      ? '发现 $anomalousCount 台设备偏离正常行为基线'
                                      : '$anomalousCount Device(s) Deviate From Baseline')
                                  : (isZh
                                      ? '所有设备均符合正常家庭行为特征'
                                      : 'All Devices Match Normal Baselines')),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: deepMocha,
                          ),
                        ),
                        Text(
                          !hasDevices
                              ? (isZh
                                  ? '请先返回首页运行一次网络扫描，再查看 AI 行为基线评估。'
                                  : 'Return to the dashboard and run a Wi-Fi scan first to evaluate device baselines.')
                              : (anomalousCount > 0
                                  ? (isZh
                                      ? '检测到与该类家电日常用途不符的可疑后台端口。'
                                      : 'Unusual service ports detected that deviate from standard device roles.')
                                  : (isZh
                                      ? '未检测到反常后台服务或木马后门特征。'
                                      : 'No irregular communication channels or uncharacteristic open services detected.')),
                          style: TextStyle(
                              fontSize: 11.5, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            isZh ? '各设备行为偏离度分析' : 'Device Baseline Analysis',
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.bold,
              color: deepMocha,
            ),
          ),
          const SizedBox(height: 8),

          ...profiles.map((profile) {
            final devScorePct = (profile.anomalyScore * 100).toInt();
            Color statusColor;
            Color statusBg;

            if (profile.anomalyScore >= 0.70) {
              statusColor = const Color(0xFFC53030);
              statusBg = const Color(0xFFFDF2F2);
            } else if (profile.anomalyScore >= 0.40) {
              statusColor = const Color(0xFFD97706);
              statusBg = const Color(0xFFFFFBEB);
            } else {
              statusColor = const Color(0xFF2D6A4F);
              statusBg = const Color(0xFFEAF5EE);
            }

            return Card(
              elevation: 0.6,
              margin: const EdgeInsets.symmetric(vertical: 5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DeviceDetailScreen(
                      device: profile.device,
                      gatewayIp: gatewayIp,
                      localIp: localIp,
                      isDemoMode: isDemoMode,
                      onDeviceUpdated: onDeviceUpdated,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.device.displayName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                    color: deepMocha,
                                  ),
                                ),
                                Text(
                                  '${profile.device.ip} • ${profile.device.categoryLocalizedName(isZh)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: statusColor.withOpacity(0.3)),
                            ),
                            child: Text(
                              isZh
                                  ? '异常度 $devScorePct%'
                                  : '$devScorePct% Anomaly',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: statusColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded,
                              size: 18, color: Colors.grey.shade400),
                        ],
                      ),
                    if (isExpert) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${profile.severityLabel} • ${profile.featureVectorSummary}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontFamily: 'monospace',
                          color: primaryWarm,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: profile.anomalyScore,
                        minHeight: 6,
                        backgroundColor: const Color(0xFFEFEBE9),
                        valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                      ),
                    ),
                    if (profile.mlTopDrivers.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        isZh ? 'AI 判分关键诱因：' : 'Key AI Risk Drivers:',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: softBrown,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: profile.mlTopDrivers.map((d) {
                          final pct = (d.share * 100).round();
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: statusColor.withOpacity(0.28)),
                            ),
                            child: Text(
                              isExpert
                                  ? '${d.localizedLabel(isZh)} ($pct%)'
                                  : d.localizedLabel(isZh),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: statusColor,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 10),

                    if (profile.findings.isNotEmpty) ...[
                      ...profile.findings.map((f) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  profile.isAnomalous
                                      ? Icons.warning_amber_rounded
                                      : Icons.info_outline,
                                  size: 16,
                                  color: statusColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text.rich(
                                    TextSpan(
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 1.4,
                                        color: profile.isAnomalous
                                            ? const Color(0xFF5D4037)
                                            : Colors.grey.shade700,
                                      ),
                                      children: [
                                        TextSpan(
                                          text:
                                              '${f.localizedTitle(isZh)}${isExpert ? " [conf ${(f.anomalyConfidence * 100).toInt()}%]" : ""}: ',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold),
                                        ),
                                        TextSpan(
                                            text: f.localizedDescription(isZh)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )),
                    ] else if (profile.isAnomalous)
                      Padding(
                        padding: const EdgeInsets.only(top: 2.0),
                        child: Text(
                          isZh
                              ? '⚠️ 本地 AI 检测到异常端口或风险特征组合，点击卡片查看详情与修复建议。'
                              : '⚠️ Local AI flagged an unusual port/risk profile. Tap card to inspect and harden.',
                          style: TextStyle(
                            fontSize: 12,
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: 2.0),
                        child: Text(
                          isZh
                              ? '✅ 设备通信特征完全符合该类家庭设备的正常基线。'
                              : '✅ Behavior aligns with expected baseline profile.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF2D6A4F),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    if (profile.anomalyScore >= 0.20) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: warmCream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFEAE2DC)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.lightbulb_outline_rounded,
                                size: 16, color: primaryWarm),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${isZh ? "推荐处理步骤：" : "What to do now: "}${profile.recommendedAction(isZh)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  height: 1.4,
                                  color: deepMocha,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ),
            );
          }),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

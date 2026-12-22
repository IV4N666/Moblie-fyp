import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;
import '../models/device_model.dart';
import 'anomaly_detection_service.dart';

class AiFeatureContribution {
  final int featureIndex;
  final String featureName;
  final String labelEn;
  final String labelZh;
  final double share; // 0.0 .. 1.0 normalized share among top drivers

  const AiFeatureContribution({
    required this.featureIndex,
    required this.featureName,
    required this.labelEn,
    required this.labelZh,
    required this.share,
  });

  String localizedLabel(bool isZh) => isZh ? labelZh : labelEn;
}

class LocalAiPrediction {
  final AnomalySeverity severity;
  final double anomalyScore; // 0.0 (normal) .. 1.0 (critical)
  final double confidence;   // winning class probability 0.0 .. 1.0
  final List<double> classProbs; // [normal, low, suspicious, critical]
  final List<AiFeatureContribution> topDrivers;

  const LocalAiPrediction({
    required this.severity,
    required this.anomalyScore,
    required this.confidence,
    required this.classProbs,
    this.topDrivers = const [],
  });
}

/// 100% offline standalone Random Forest inference engine (0 native .so libs, 0 cloud API keys).
/// Loads compact decision trees trained in `ml/train_local_ai_colab.ipynb` and exported to
/// `assets/models/iot_ai_forest.json`.
class LocalAiForest {
  static List<List<List<num>>>? _trees;

  static bool get isLoaded => _trees != null && _trees!.isNotEmpty;
  static int get treeCount => _trees?.length ?? 0;

  static Future<void> load([
    String assetPath = 'assets/models/iot_ai_forest.json',
  ]) async {
    if (isLoaded) return;
    try {
      final raw = await rootBundle.loadString(assetPath);
      loadFromJsonString(raw);
    } catch (_) {}
  }

  static void loadFromJsonString(String jsonStr) {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    final rawTrees = decoded['trees'] as List<dynamic>? ?? const [];
    final parsedTrees = <List<List<num>>>[];
    for (final t in rawTrees) {
      if (t is! List<dynamic>) continue;
      final nodes = <List<num>>[];
      for (final n in t) {
        if (n is! List<dynamic>) continue;
        nodes.add(n.map((e) => e as num).toList());
      }
      if (nodes.isNotEmpty) parsedTrees.add(nodes);
    }
    _trees = parsedTrees;
  }

  /// Extracts the exact 18-feature behavioral vector aligned with `ml/train_local_ai_colab.ipynb`
  static List<double> extractFeatures(DiscoveredDevice d) {
    final ports = d.openPorts.map((e) => e.port).toSet();
    final openCount = d.openPorts.length;
    final insecureCount = d.openPorts.where((e) => !e.isSecure).length;
    double flag(bool cond) => cond ? 1.0 : 0.0;
    final maxCvss =
        d.vulnerabilities.fold<double>(0.0, (m, v) => max(m, v.cvssScore));

    return [
      d.category.index.toDouble(),
      openCount.toDouble(),
      insecureCount.toDouble(),
      openCount == 0 ? 0.0 : insecureCount / openCount,
      flag(ports.contains(23) || ports.contains(2323)),
      flag(ports.any((p) => p == 21 || p == 69 || p == 161 || p == 5900)),
      flag(ports.any((p) => p == 80 || p == 8080 || p == 8888)),
      flag(ports.any((p) => p == 22 || p == 443 || p == 8443)),
      flag(ports.any((p) => p == 554 || p == 8000 || p == 8554 || p == 37777)),
      flag(ports.any((p) => p == 1883 || p == 5683 || p == 6668)),
      flag(ports.contains(1900)),
      flag(ports.any((p) => p == 135 || p == 445 || p == 3389)),
      flag(ports.any((p) => p == 3306 || p == 5432 || p == 6379 || p == 27017)),
      flag(ports.any((p) =>
          p == 631 ||
          p == 1400 ||
          p == 7000 ||
          p == 8008 ||
          p == 9100 ||
          p == 62078)),
      flag(d.openPorts.any((p) => p.banner != null && p.banner!.isNotEmpty)),
      maxCvss,
      d.responseTimeMs.clamp(0, 500).toDouble(),
      flag(d.isTrusted),
    ];
  }

  static const List<String> featureNames = [
    'category_id',
    'open_port_count',
    'insecure_port_count',
    'insecure_ratio',
    'has_telnet_backdoor',
    'has_legacy_cleartext',
    'has_http_plain',
    'has_https_or_ssh',
    'has_camera_stream',
    'has_iot_protocol',
    'has_upnp_ssdp',
    'has_workstation_svc',
    'has_db_port',
    'has_printer_or_media',
    'has_banner_leak',
    'max_cvss_score',
    'rtt_ms_capped',
    'is_trusted',
  ];

  static (String, String) _describeFeature(int idx, double val) {
    switch (idx) {
      case 1:
        return ('${val.round()} open ports exposed', '同时开放 ${val.round()} 个端口');
      case 2:
        return ('${val.round()} unencrypted service(s)', '暴露 ${val.round()} 个未加密端口');
      case 3:
        return (
          '${(val * 100).round()}% cleartext port ratio',
          '未加密端口占比 ${(val * 100).round()}%'
        );
      case 4:
        return ('Telnet backdoor port (23/2323)', '开放 Telnet 远程后门端口');
      case 5:
        return ('Legacy cleartext protocol (FTP/VNC/SNMP)', '过时明文协议 (FTP/VNC/SNMP)');
      case 6:
        return ('Unencrypted HTTP admin portal', '未加密 HTTP 管理后台');
      case 7:
        return ('No encrypted HTTPS/SSH channel', '缺少 HTTPS/SSH 加密通道');
      case 8:
        return ('Camera video stream port (RTSP)', '开放摄像头监控流端口 (RTSP)');
      case 9:
        return ('Plaintext IoT control (MQTT/CoAP)', '明文物联网控制协议 (MQTT/CoAP)');
      case 10:
        return ('UPnP auto port-forwarding active', '开启 UPnP 自动端口映射');
      case 11:
        return ('Desktop sharing port (SMB/RDP)', '桌面共享/远程端口 (SMB/RDP)');
      case 12:
        return ('LAN database port exposed', '内网暴露数据库服务端口');
      case 14:
        return ('Service banner exposes firmware info', '端口响应泄露固件版本信息');
      case 15:
        final sevEn = val >= 7.0 ? 'High' : (val >= 4.0 ? 'Medium' : 'Low');
        final sevZh = val >= 7.0 ? '高危' : (val >= 4.0 ? '中危' : '低危');
        return (
          '$sevEn vulnerability score (CVSS ${val.toStringAsFixed(1)})',
          '$sevZh漏洞评分 (CVSS ${val.toStringAsFixed(1)})'
        );
      case 17:
        return ('Device not in trusted whitelist', '设备未加入家庭信任白名单');
      default:
        return (featureNames[idx], featureNames[idx]);
    }
  }

  /// Runs millisecond-latency offline Random Forest inference + Tree-Path XAI attribution
  static LocalAiPrediction? predict(DiscoveredDevice device) {
    final trees = _trees;
    if (trees == null || trees.isEmpty) return null;
    final x = extractFeatures(device);
    final acc = [0.0, 0.0, 0.0, 0.0];
    final driverWeights = <int, double>{};

    for (final tree in trees) {
      var idx = 0;
      var steps = 0;
      final pathSplits = <(int, bool)>[];
      while (idx >= 0 &&
          idx < tree.length &&
          tree[idx].isNotEmpty &&
          tree[idx][0] >= 0 &&
          steps < tree.length) {
        if (tree[idx].length < 4) break;
        final featIdx = tree[idx][0].toInt();
        if (featIdx < 0 || featIdx >= x.length) break;
        final thresh = tree[idx][1].toDouble();
        final wentRight = x[featIdx] > thresh;
        pathSplits.add((featIdx, wentRight));
        idx = (wentRight ? tree[idx][3] : tree[idx][2]).toInt();
        steps++;
      }
      if (idx >= 0 && idx < tree.length && tree[idx].length >= 5) {
        final leafSum = tree[idx][1].toDouble() +
            tree[idx][2].toDouble() +
            tree[idx][3].toDouble() +
            tree[idx][4].toDouble();
        for (var c = 0; c < 4; c++) {
          acc[c] += tree[idx][c + 1].toDouble();
        }
        if (leafSum > 0) {
          final leafRisk = (0.25 * tree[idx][2].toDouble() +
                  0.60 * tree[idx][3].toDouble() +
                  tree[idx][4].toDouble()) /
              leafSum;
          if (leafRisk >= 0.25) {
            final seenInTree = <int>{};
            for (final (featIdx, wentRight) in pathSplits) {
              if (featIdx == 0 || featIdx == 13 || featIdx == 16) continue;
              if (!seenInTree.add(featIdx)) continue;
              final isProtective = featIdx == 7 || featIdx == 17;
              final triggersRisk = isProtective ? !wentRight : wentRight;
              if (triggersRisk) {
                driverWeights[featIdx] =
                    (driverWeights[featIdx] ?? 0.0) + leafRisk;
              }
            }
          }
        }
      }
    }

    final total = acc.fold(0.0, (a, b) => a + b);
    final probs = total > 0
        ? acc.map((v) => v / total).toList()
        : const [1.0, 0.0, 0.0, 0.0];
    var best = 0;
    for (var c = 1; c < 4; c++) {
      if (probs[c] > probs[best]) best = c;
    }
    final score =
        (0.25 * probs[1] + 0.60 * probs[2] + probs[3]).clamp(0.0, 1.0);

    final topDrivers = <AiFeatureContribution>[];
    if (score >= 0.20 && driverWeights.isNotEmpty) {
      final ranked = driverWeights.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final top = ranked.take(3).toList();
      final weightSum = top.fold(0.0, (s, e) => s + e.value);
      for (final entry in top) {
        final (en, zh) = _describeFeature(entry.key, x[entry.key]);
        topDrivers.add(AiFeatureContribution(
          featureIndex: entry.key,
          featureName: featureNames[entry.key],
          labelEn: en,
          labelZh: zh,
          share: weightSum > 0 ? entry.value / weightSum : 0.0,
        ));
      }
    }

    return LocalAiPrediction(
      severity: AnomalySeverity.values[best],
      anomalyScore: score,
      confidence: probs[best],
      classProbs: probs,
      topDrivers: topDrivers,
    );
  }
}

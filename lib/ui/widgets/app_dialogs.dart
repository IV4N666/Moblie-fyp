import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/device_model.dart';
import '../../services/network_info_service.dart';
import '../theme/app_theme.dart';

/// Shared scrollable device-labeling dialog with safe TextEditingController disposal.
/// Returns the trimmed alias (empty string clears alias), or null if cancelled.
Future<String?> showDeviceRenameDialog({
  required BuildContext context,
  required DiscoveredDevice device,
  required bool isZh,
}) async {
  final controller = TextEditingController(
    text: device.customAlias ??
        (device.hostname.contains('(.') ? '' : device.displayName),
  );
  final suggestions = isZh
      ? const ['我的手机', '家人的手机', '书房电脑', '客厅电视', '智能插座']
      : const [
          'My Phone',
          'Family Phone',
          'Work Laptop',
          'Living Room TV',
          'Smart Plug'
        ];

  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        isZh ? '给设备起个好记的名字' : 'Label This Home Device',
        style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.deepMocha),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isZh
                ? '苹果/安卓新系统默认开启“Wi-Fi 隐私保护”隐藏真名（${device.ip}），给它加个备注后每次扫描都会自动记住：'
                : 'Modern phones & PCs hide their hostname on Wi-Fi for privacy (${device.ip}). Add a label once and Wi-Fi Guardian will remember it:',
            style: TextStyle(
                fontSize: 12, color: Colors.grey.shade700, height: 1.35),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            autofocus: true,
            maxLength: 48,
            decoration: InputDecoration(
              counterText: '',
              hintText: isZh
                  ? '例如：妈妈的手机 / 书房电脑'
                  : "e.g. Mom's iPhone / Study PC",
              hintStyle:
                  const TextStyle(fontSize: 13, color: AppColors.accentCaramel),
              filled: true,
              fillColor: AppColors.warmCream,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: suggestions
                .map(
                  (label) => ActionChip(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: AppColors.warmCream,
                    side: BorderSide.none,
                    label: Text(label,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.primaryWarm)),
                    onPressed: () => controller.text = label,
                  ),
                )
                .toList(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(isZh ? '取消' : 'Cancel',
              style: const TextStyle(color: AppColors.softBrown)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryWarm,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: Text(isZh ? '保存备注' : 'Save Label',
              style: const TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  return result;
}

/// Shared defensive private-LAN target validator & DNS resolver for diagnostic tools.
/// Shows localized SnackBar errors and returns `(normalizedHost, resolvedAddress)` or `null`.
Future<({String host, InternetAddress address})?> validateAndResolveLanTarget({
  required BuildContext context,
  required String rawInput,
  required bool isZh,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final host = NetworkInfoService.normalizeTargetHost(rawInput);
  if (host == null) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(isZh
            ? '请输入有效的 IPv4 地址或域名（如 192.168.0.1）'
            : 'Please enter a valid IPv4 address or hostname.'),
      ),
    );
    return null;
  }
  if (!NetworkInfoService.isAllowedLocalTarget(host)) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(isZh
            ? '合规安全限制：仅允许检测私有家庭局域网 IP（192.168.x.x / 10.x.x.x / .local），禁止扫描公网服务器。'
            : 'Defensive Home Policy: Only private local Wi-Fi hosts (192.168.x.x / 10.x.x.x / .local) are permitted.'),
        backgroundColor: AppColors.dangerRed,
      ),
    );
    return null;
  }
  final resolved = await NetworkInfoService.resolveAllowedLocalTarget(host);
  if (!context.mounted) return null;
  if (resolved == null) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(isZh
            ? '无法解析为合法的私有局域网 IP，已拒绝外部目标连接。'
            : 'Target did not resolve to a private LAN IPv4 address and was blocked.'),
        backgroundColor: AppColors.dangerRed,
      ),
    );
    return null;
  }
  return (host: host, address: resolved);
}

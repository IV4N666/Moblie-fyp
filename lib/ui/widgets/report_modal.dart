import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/security_model.dart';
import '../../services/android_lan_bridge.dart';
import '../../services/app_settings_service.dart';
import '../../services/report_export_service.dart';
import '../theme/app_theme.dart';

enum ReportFormat { markdown, html, json, csv }

class ReportModal extends StatefulWidget {
  final NetworkAuditResult auditResult;

  const ReportModal({super.key, required this.auditResult});

  static void show(BuildContext context, NetworkAuditResult result) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWarm,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => ReportModal(auditResult: result),
    );
  }

  @override
  State<ReportModal> createState() => _ReportModalState();
}

class _ReportModalState extends State<ReportModal> {
  ReportFormat _selectedFormat = ReportFormat.markdown;
  bool _redactPrivacy = false;
  bool _copied = false;
  Timer? _copiedTimer;
  final Map<String, String> _reportCache = {};

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  String _getReportContent(bool isZh) {
    final key = '${_selectedFormat.name}|$isZh|$_redactPrivacy';
    return _reportCache.putIfAbsent(key, () {
      switch (_selectedFormat) {
        case ReportFormat.markdown:
          return ReportExportService.generateMarkdownReport(
            widget.auditResult,
            isZh: isZh,
            redactPrivacy: _redactPrivacy,
          );
        case ReportFormat.html:
          return ReportExportService.generateHtmlReport(
            widget.auditResult,
            isZh: isZh,
            redactPrivacy: _redactPrivacy,
          );
        case ReportFormat.json:
          return ReportExportService.generateJsonReport(
            widget.auditResult,
            isZh: isZh,
            redactPrivacy: _redactPrivacy,
          );
        case ReportFormat.csv:
          return ReportExportService.generateCsvReport(
            widget.auditResult,
            isZh: isZh,
            redactPrivacy: _redactPrivacy,
          );
      }
    });
  }

  void _copyToClipboard(bool isZh) {
    Clipboard.setData(ClipboardData(text: _getReportContent(isZh)));
    setState(() {
      _copied = true;
    });
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _copied = false;
        });
      }
    });
  }

  Future<void> _shareReport(bool isZh) async {
    final content = _getReportContent(isZh);
    final subject = isZh
        ? '家庭 Wi-Fi 安全卫士体检报告 (${widget.auditResult.overallScore}/100)'
        : 'Wi-Fi Security Guardian Report (${widget.auditResult.overallScore}/100)';
    final ok = await AndroidLanBridge.shareText(subject: subject, text: content);
    if (!ok && mounted) {
      _copyToClipboard(isZh);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isZh
                ? '当前平台无系统分享面板，已复制到剪贴板可直接粘贴发送'
                : 'System share unavailable here — report copied to clipboard.',
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.primaryWarm,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isZh = AppSettingsService().isChinese;
    final content = _getReportContent(isZh);

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.50,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollController) {
        return Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineWarm,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.description_outlined,
                        color: AppColors.primaryWarm, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isZh
                              ? '导出家庭网络安全体检报告'
                              : 'Export Security Audit Report',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.deepMocha,
                          ),
                        ),
                        Text(
                          isZh
                              ? '支持中文/英文 Markdown、网页 HTML、JSON 与 CSV'
                              : 'Bilingual Markdown, Standalone HTML, JSON & CSV',
                          style: const TextStyle(
                              fontSize: 11.5, color: AppColors.softBrown),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.softBrown),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            // Privacy Redaction Toggle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _redactPrivacy = !_redactPrivacy),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _redactPrivacy
                        ? AppColors.safeGreenBg
                        : AppColors.warmCream,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _redactPrivacy
                          ? const Color(0xFF95D5B2)
                          : AppColors.borderWarm,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _redactPrivacy
                            ? Icons.privacy_tip_rounded
                            : Icons.privacy_tip_outlined,
                        size: 17,
                        color: _redactPrivacy
                            ? AppColors.safeGreen
                            : AppColors.primaryWarm,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isZh
                              ? '脱敏分享模式（隐藏 Wi-Fi 名、MAC 尾号与备注）'
                              : 'Privacy Mode (Hide SSID, MAC suffix & personal labels)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _redactPrivacy
                                ? AppColors.safeGreen
                                : AppColors.deepMocha,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: _redactPrivacy,
                        activeColor: AppColors.safeGreen,
                        onChanged: (v) => setState(() => _redactPrivacy = v),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildFormatChip('Markdown / Text', ReportFormat.markdown),
                    _buildFormatChip('HTML Report', ReportFormat.html),
                    _buildFormatChip('JSON (Technical)', ReportFormat.json),
                    _buildFormatChip('CSV (Excel)', ReportFormat.csv),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderWarm),
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: SelectableText(
                    content,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      color: AppColors.darkEspresso,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _copyToClipboard(isZh),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _copied
                            ? AppColors.safeGreen
                            : AppColors.primaryWarm,
                        side: BorderSide(
                          color: _copied
                              ? AppColors.safeGreen
                              : AppColors.outlineWarm,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(
                        _copied ? Icons.check_rounded : Icons.copy_rounded,
                        size: 18,
                      ),
                      label: Text(
                        _copied
                            ? (isZh ? '已复制' : 'Copied')
                            : (isZh ? '复制报告' : 'Copy'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _shareReport(isZh),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryWarm,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 1,
                      ),
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: Text(
                        isZh ? '系统分享' : 'Share',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFormatChip(String label, ReportFormat format) {
    final selected = _selectedFormat == format;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      selectedColor: AppColors.primaryWarm,
      backgroundColor: AppColors.warmCream,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.deepMocha,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      side: BorderSide.none,
      onSelected: (val) {
        if (val) setState(() => _selectedFormat = format);
      },
    );
  }
}

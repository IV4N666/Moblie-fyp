import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/security_model.dart';
import '../../services/app_settings_service.dart';
import '../../services/report_export_service.dart';

enum ReportFormat { markdown, html, json, csv }

class ReportModal extends StatefulWidget {
  final NetworkAuditResult auditResult;

  const ReportModal({super.key, required this.auditResult});

  static void show(BuildContext context, NetworkAuditResult result) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFAF8F5),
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
  bool _copied = false;
  Timer? _copiedTimer;
  final Map<ReportFormat, String> _reportCache = {};

  static const primaryWarm = Color(0xFF6D4C41);
  static const deepMocha = Color(0xFF4E342E);
  static const softBrown = Color(0xFF8D6E63);
  static const warmCream = Color(0xFFF5EFEB);

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  String get _currentReportContent {
    return _reportCache.putIfAbsent(_selectedFormat, () {
      switch (_selectedFormat) {
        case ReportFormat.markdown:
          return ReportExportService.generateMarkdownReport(widget.auditResult);
        case ReportFormat.html:
          return ReportExportService.generateHtmlReport(widget.auditResult);
        case ReportFormat.json:
          return ReportExportService.generateJsonReport(widget.auditResult);
        case ReportFormat.csv:
          return ReportExportService.generateCsvReport(widget.auditResult);
      }
    });
  }

  void _copyToClipboard(bool isZh) {
    Clipboard.setData(ClipboardData(text: _currentReportContent));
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isZh
              ? '安全报告已复制到剪贴板！'
              : 'Security audit report copied to clipboard!',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: primaryWarm,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isZh = AppSettingsService().isChinese;
    final content = _currentReportContent;

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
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
                color: const Color(0xFFD7CCC8),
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
                      color: warmCream,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.description_outlined,
                        color: primaryWarm, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isZh ? '导出家庭网络安全体检报告' : 'Export Security Audit Report',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: deepMocha,
                          ),
                        ),
                        Text(
                          isZh
                              ? '支持 Markdown、独立网页 HTML、JSON 与 CSV 格式'
                              : 'Markdown, Standalone HTML, JSON & CSV formats',
                          style: const TextStyle(fontSize: 11.5, color: softBrown),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: softBrown),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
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
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFEAE2DC)),
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: SelectableText(
                    content,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      color: Color(0xFF3E2723),
                      height: 1.45,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _copyToClipboard(isZh),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _copied ? const Color(0xFF2D6A4F) : primaryWarm,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 1,
                  ),
                  icon: Icon(
                      _copied ? Icons.check_rounded : Icons.copy_rounded,
                      size: 18),
                  label: Text(
                    _copied
                        ? (isZh ? '已复制到剪贴板！' : 'Copied to Clipboard!')
                        : (isZh ? '一键复制当前报告' : 'Copy Current Report'),
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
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
      selectedColor: primaryWarm,
      backgroundColor: warmCream,
      labelStyle: TextStyle(
        color: selected ? Colors.white : deepMocha,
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

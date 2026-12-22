import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

enum AppOperationMode { normal, expert }

File resolveAppStorageFile(String filename) {
  try {
    final sep = Platform.pathSeparator;
    final parent = Directory.systemTemp.parent;
    final appFlutter = Directory('${parent.path}${sep}app_flutter');
    if (appFlutter.existsSync()) {
      return File('${appFlutter.path}$sep$filename');
    }
    final filesDir = Directory('${parent.path}${sep}files');
    if (filesDir.existsSync()) {
      return File('${filesDir.path}$sep$filename');
    }
    if (parent.path.contains('/data/')) {
      filesDir.createSync(recursive: true);
      return File('${filesDir.path}$sep$filename');
    }
  } catch (_) {}
  return File('${Directory.systemTemp.path}${Platform.pathSeparator}$filename');
}

class AppSettingsService extends ChangeNotifier {
  static final AppSettingsService _instance = AppSettingsService._internal();
  factory AppSettingsService() => _instance;
  AppSettingsService._internal() {
    _isChinese =
        PlatformDispatcher.instance.locale.languageCode.toLowerCase() == 'zh';
    _loadFromDisk();
  }

  AppOperationMode _mode = AppOperationMode.normal;
  bool _isChinese = false;
  bool _hasAcceptedTerms = false;
  bool _watchdogEnabled = false;
  int _portScanTimeoutMs = 320;
  int _maxParallelSockets = 20;

  AppOperationMode get mode => _mode;
  bool get isExpertMode => _mode == AppOperationMode.expert;
  bool get isChinese => _isChinese;
  bool get hasAcceptedTerms => _hasAcceptedTerms;
  bool get watchdogEnabled => _watchdogEnabled;
  int get portScanTimeoutMs => _portScanTimeoutMs;
  int get maxParallelSockets => _maxParallelSockets;

  void acceptTerms() {
    if (_hasAcceptedTerms) return;
    _hasAcceptedTerms = true;
    _saveToDisk();
    notifyListeners();
  }

  void setWatchdogEnabled(bool enabled) {
    if (_watchdogEnabled == enabled) return;
    _watchdogEnabled = enabled;
    _saveToDisk();
    notifyListeners();
  }

  void toggleMode() {
    _mode = _mode == AppOperationMode.normal
        ? AppOperationMode.expert
        : AppOperationMode.normal;
    _saveToDisk();
    notifyListeners();
  }

  void toggleLanguage() {
    _isChinese = !_isChinese;
    _saveToDisk();
    notifyListeners();
  }

  void updateSettings({int? timeoutMs, int? maxParallel}) {
    if (timeoutMs != null) _portScanTimeoutMs = timeoutMs.clamp(80, 1000);
    if (maxParallel != null) _maxParallelSockets = maxParallel.clamp(5, 25);
    _saveToDisk();
    notifyListeners();
  }

  void resetForTesting({
    bool isChinese = false,
    AppOperationMode mode = AppOperationMode.normal,
    bool hasAcceptedTerms = true,
  }) {
    _isChinese = isChinese;
    _mode = mode;
    _hasAcceptedTerms = hasAcceptedTerms;
    _watchdogEnabled = false;
    _portScanTimeoutMs = 320;
    _maxParallelSockets = 20;
    notifyListeners();
  }

  void _loadFromDisk() {
    try {
      final file = resolveAppStorageFile('guardian_settings.json');
      if (!file.existsSync()) return;
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      _mode = (data['mode'] == 'expert')
          ? AppOperationMode.expert
          : AppOperationMode.normal;
      _isChinese = data['isChinese'] as bool? ?? false;
      _hasAcceptedTerms = data['hasAcceptedTerms'] as bool? ?? false;
      _watchdogEnabled = data['watchdogEnabled'] as bool? ?? false;
      _portScanTimeoutMs =
          (data['portScanTimeoutMs'] as int? ?? 320).clamp(80, 1000);
      _maxParallelSockets =
          (data['maxParallelSockets'] as int? ?? 20).clamp(5, 25);
    } catch (_) {}
  }

  void _saveToDisk() {
    try {
      final file = resolveAppStorageFile('guardian_settings.json');
      file.writeAsStringSync(jsonEncode({
        'mode': _mode == AppOperationMode.expert ? 'expert' : 'normal',
        'isChinese': _isChinese,
        'hasAcceptedTerms': _hasAcceptedTerms,
        'watchdogEnabled': _watchdogEnabled,
        'portScanTimeoutMs': _portScanTimeoutMs,
        'maxParallelSockets': _maxParallelSockets,
      }));
    } catch (_) {}
  }
}

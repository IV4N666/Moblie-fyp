import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

enum AppOperationMode {
  normal, // Consumer / Family User-Friendly
  expert, // Technical / Security Engineer & Advanced Diagnostics
}

class AppSettingsService extends ChangeNotifier {
  static final AppSettingsService _instance = AppSettingsService._internal();
  factory AppSettingsService() => _instance;
  AppSettingsService._internal() {
    _loadFromDisk();
  }

  AppOperationMode _mode = AppOperationMode.normal;
  bool _isChinese = false;
  int _portScanTimeoutMs = 150;
  int _maxParallelSockets = 25;
  bool _enableVibration = true;

  AppOperationMode get mode => _mode;
  bool get isExpertMode => _mode == AppOperationMode.expert;
  bool get isChinese => _isChinese;
  int get portScanTimeoutMs => _portScanTimeoutMs;
  int get maxParallelSockets => _maxParallelSockets;
  bool get enableVibration => _enableVibration;

  void setMode(AppOperationMode newMode) {
    if (_mode != newMode) {
      _mode = newMode;
      _saveToDisk();
      notifyListeners();
    }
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

  void setChinese(bool value) {
    if (_isChinese != value) {
      _isChinese = value;
      _saveToDisk();
      notifyListeners();
    }
  }

  void updateSettings({
    int? timeoutMs,
    int? maxParallel,
    bool? vibration,
  }) {
    if (timeoutMs != null) _portScanTimeoutMs = timeoutMs.clamp(50, 1500);
    if (maxParallel != null) _maxParallelSockets = maxParallel.clamp(5, 64);
    if (vibration != null) _enableVibration = vibration;
    _saveToDisk();
    notifyListeners();
  }

  File _resolveStorageFile() {
    try {
      final parent = Directory.systemTemp.parent;
      final filesDir = Directory('${parent.path}${Platform.pathSeparator}files');
      if (filesDir.existsSync()) {
        return File('${filesDir.path}${Platform.pathSeparator}guardian_settings.json');
      }
    } catch (_) {}
    return File('${Directory.systemTemp.path}${Platform.pathSeparator}guardian_settings.json');
  }

  void _loadFromDisk() {
    try {
      final file = _resolveStorageFile();
      if (!file.existsSync()) return;
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      _mode = (data['mode'] == 'expert')
          ? AppOperationMode.expert
          : AppOperationMode.normal;
      _isChinese = data['isChinese'] as bool? ?? false;
      _portScanTimeoutMs = (data['portScanTimeoutMs'] as int? ?? 150).clamp(50, 1500);
      _maxParallelSockets = (data['maxParallelSockets'] as int? ?? 25).clamp(5, 64);
      _enableVibration = data['enableVibration'] as bool? ?? true;
    } catch (_) {}
  }

  void _saveToDisk() {
    try {
      final file = _resolveStorageFile();
      file.writeAsStringSync(jsonEncode({
        'mode': _mode == AppOperationMode.expert ? 'expert' : 'normal',
        'isChinese': _isChinese,
        'portScanTimeoutMs': _portScanTimeoutMs,
        'maxParallelSockets': _maxParallelSockets,
        'enableVibration': _enableVibration,
      }));
    } catch (_) {}
  }
}

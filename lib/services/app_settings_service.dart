import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'android_lan_bridge.dart';

enum AppOperationMode { normal, expert }

/// Reliable, zero-dependency persistent storage path & atomic async JSON writer.
/// - Android: uses official Context.getFilesDir() via AndroidLanBridge (migrates legacy app_flutter/ files).
/// - Desktop: uses user-private application data folder (never world-readable /tmp).
/// - Tests: supports isolated temporary directory override via setDirectoryForTesting().
class AppStoragePaths {
  static Directory? _resolvedDir;
  static Directory? _testOverrideDir;
  static final Map<String, Future<void>> _writeQueues = {};

  static bool get _isFlutterTest =>
      Platform.environment.containsKey('FLUTTER_TEST');

  static Future<void> init() async {
    if (_testOverrideDir != null) return;
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final nativeDir = await AndroidLanBridge.getAppFilesDir();
        if (nativeDir != null && nativeDir.isNotEmpty) {
          final targetDir = Directory(nativeDir);
          if (!targetDir.existsSync()) {
            targetDir.createSync(recursive: true);
          }
          if (Platform.isAndroid) {
            _migrateLegacyAndroidFiles(targetDir);
          }
          _resolvedDir = targetDir;
          return;
        }
      }
      final dir = _resolvePrivateFallbackDir();
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      _resolvedDir = dir;
    } catch (_) {}
  }

  static void _migrateLegacyAndroidFiles(Directory targetDir) {
    try {
      final sep = Platform.pathSeparator;
      final legacyDir = Directory('${targetDir.parent.path}${sep}app_flutter');
      if (!legacyDir.existsSync() || legacyDir.path == targetDir.path) return;
      for (final name in const ['guardian_settings.json', 'guardian_history.json']) {
        final oldFile = File('${legacyDir.path}$sep$name');
        final newFile = File('${targetDir.path}$sep$name');
        if (oldFile.existsSync() && !newFile.existsSync()) {
          oldFile.copySync(newFile.path);
        }
      }
    } catch (_) {}
  }

  static Directory _resolvePrivateFallbackDir() {
    final sep = Platform.pathSeparator;
    if (_isFlutterTest) {
      return Directory('${Directory.systemTemp.path}${sep}wifi_guardian_test');
    }
    if (Platform.isAndroid) {
      final parent = Directory.systemTemp.parent;
      final filesDir = Directory('${parent.path}${sep}files');
      if (filesDir.existsSync()) return filesDir;
      final appFlutter = Directory('${parent.path}${sep}app_flutter');
      if (appFlutter.existsSync()) return appFlutter;
      if (parent.path.contains('/data/')) return filesDir;
    } else if (Platform.isWindows) {
      final base = Platform.environment['LOCALAPPDATA'] ??
          Platform.environment['APPDATA'];
      if (base != null && base.isNotEmpty) {
        return Directory('$base${sep}WifiSecurityGuardian');
      }
    } else if (Platform.isMacOS) {
      final home = Platform.environment['HOME'];
      if (home != null && home.isNotEmpty) {
        return Directory(
            '$home/Library/Application Support/WifiSecurityGuardian');
      }
    } else if (Platform.isLinux) {
      final xdg = Platform.environment['XDG_DATA_HOME'];
      final home = Platform.environment['HOME'];
      if (xdg != null && xdg.isNotEmpty) {
        return Directory('$xdg/wifi_security_guardian');
      }
      if (home != null && home.isNotEmpty) {
        return Directory('$home/.local/share/wifi_security_guardian');
      }
    }
    return Directory('${Directory.systemTemp.path}${sep}wifi_security_guardian');
  }

  static void setDirectoryForTesting(Directory? dir) {
    _testOverrideDir = dir;
  }

  static File fileFor(String filename) {
    final sep = Platform.pathSeparator;
    final dir = _testOverrideDir ?? _resolvedDir ?? _resolvePrivateFallbackDir();
    try {
      if (!dir.existsSync()) dir.createSync(recursive: true);
    } catch (_) {}
    return File('${dir.path}$sep$filename');
  }

  /// Serialized, off-UI-thread atomic write (.tmp -> rename) per filename.
  static Future<void> writeJsonAtomic(String filename, String payload) {
    // Capture destination path synchronously so later test dir switches cannot redirect queued writes
    final file = fileFor(filename);
    final prev = _writeQueues[filename] ?? Future<void>.value();
    final next = prev.catchError((_) {}).then((_) async {
      try {
        final tmp = File('${file.path}.tmp');
        await tmp.writeAsString(payload, flush: true);
        await tmp.rename(file.path);
      } catch (_) {}
    });
    _writeQueues[filename] = next;
    return next;
  }

  static Future<void> flush(String filename) async {
    await (_writeQueues[filename] ?? Future<void>.value());
  }
}

File resolveAppStorageFile(String filename) => AppStoragePaths.fileFor(filename);

class AppSettingsService extends ChangeNotifier {
  static final AppSettingsService _instance = AppSettingsService._internal();
  factory AppSettingsService() => _instance;
  AppSettingsService._internal() {
    _isChinese =
        PlatformDispatcher.instance.locale.languageCode.toLowerCase() == 'zh';
    _loadFromDisk();
  }

  static const String _storageFile = 'guardian_settings.json';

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

  void reloadFromDisk() {
    _loadFromDisk();
    notifyListeners();
  }

  Future<void> flushForTesting() => AppStoragePaths.flush(_storageFile);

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
      final file = AppStoragePaths.fileFor(_storageFile);
      if (!file.existsSync()) return;
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map<String, dynamic>) return;
      _mode = (decoded['mode'] == 'expert')
          ? AppOperationMode.expert
          : AppOperationMode.normal;
      _isChinese = decoded['isChinese'] as bool? ?? false;
      _hasAcceptedTerms = decoded['hasAcceptedTerms'] as bool? ?? false;
      _watchdogEnabled = decoded['watchdogEnabled'] as bool? ?? false;
      _portScanTimeoutMs =
          ((decoded['portScanTimeoutMs'] as num?)?.toInt() ?? 320)
              .clamp(80, 1000);
      _maxParallelSockets =
          ((decoded['maxParallelSockets'] as num?)?.toInt() ?? 20)
              .clamp(5, 25);
    } catch (_) {
      // Corrupt/truncated JSON recovers safely to sensible defaults without crashing
      _mode = AppOperationMode.normal;
      _hasAcceptedTerms = false;
      _watchdogEnabled = false;
      _portScanTimeoutMs = 320;
      _maxParallelSockets = 20;
    }
  }

  void _saveToDisk() {
    final payload = jsonEncode({
      'mode': _mode == AppOperationMode.expert ? 'expert' : 'normal',
      'isChinese': _isChinese,
      'hasAcceptedTerms': _hasAcceptedTerms,
      'watchdogEnabled': _watchdogEnabled,
      'portScanTimeoutMs': _portScanTimeoutMs,
      'maxParallelSockets': _maxParallelSockets,
    });
    unawaited(AppStoragePaths.writeJsonAtomic(_storageFile, payload));
  }
}

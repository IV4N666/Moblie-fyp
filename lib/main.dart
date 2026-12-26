import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/app_settings_service.dart';
import 'services/history_service.dart';
import 'services/local_ai_service.dart';
import 'ui/screens/dashboard_screen.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStoragePaths.init();
  AppSettingsService().reloadFromDisk();
  HistoryService().reloadFromDisk();
  await LocalAiForest.load();

  // Clean, soft status bar
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const WifiGuardianApp());
}

class WifiGuardianApp extends StatelessWidget {
  const WifiGuardianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wi-Fi Security Guardian',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const DashboardScreen(),
    );
  }
}

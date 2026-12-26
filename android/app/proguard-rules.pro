# Keep Flutter embedding & Android manifest components for R8 release builds
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Wi-Fi Security Guardian Activity & Background Watchdog JobService
-keep class com.ivan.wifi_guardian_app.MainActivity { *; }
-keep class com.ivan.wifi_guardian_app.WifiWatchdogJobService { *; }

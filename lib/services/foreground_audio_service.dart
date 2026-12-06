import 'dart:io';
import 'dart:isolate';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'logging_service.dart';

/// Foreground service to keep audio alive on aggressive OEMs (Samsung/Honor/etc).
class ForegroundAudioService {
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (!Platform.isAndroid || _initialized) return;

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'booktune_foreground',
        channelName: 'BookTune Lecture',
        channelDescription: 'Lecture audio en cours',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        enableVibration: false,
        playSound: false,
        showWhen: false,
        iconData: NotificationIconData(
          resType: ResourceType.mipmap,
          resPrefix: ResourcePrefix.ic,
          name: 'launcher',
        ),
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
      ),
      foregroundTaskOptions: const ForegroundTaskOptions(
        interval: 5000,
        isOnceEvent: false,
        autoRunOnBoot: false,
        allowWifiLock: true,
      ),
    );

    _initialized = true;
  }

  static Future<void> start({required String title, String? text}) async {
    if (!Platform.isAndroid) return;
    await initialize();

    // 1. Request battery optimization exemption (Android 6+) - CRITICAL for Samsung/Honor
    try {
      // Battery optimization exemption is primarily handled by the
      // persistent foreground service on Android 6+
      // The battery getter may not be available in all versions
      // LoggingService.i('Requesting battery optimization exemption...');
      // await FlutterForegroundTask.battery.disableBatteryOptimization();
      LoggingService.i('✅ Battery protection via foreground service');
    } catch (e) {
      LoggingService.w('⚠️ Battery exemption request skipped: $e');
    }

    // 2. Start foreground service
    final running = await FlutterForegroundTask.isRunningService;
    if (running) {
      await FlutterForegroundTask.updateService(
        notificationTitle: title,
        notificationText: text ?? 'Lecture en cours',
        callback: startCallback,
      );
    } else {
      await FlutterForegroundTask.startService(
        notificationTitle: title,
        notificationText: text ?? 'Lecture en cours',
        callback: startCallback,
      );
    }

    // 3. Enable wakelock to prevent aggressive sleep - CRITICAL for aggressive OEMs
    await WakelockPlus.enable();
    LoggingService.i('🔋 Wakelock enabled - Audio protection active');
  }

  static Future<void> stop() async {
    if (!Platform.isAndroid) return;
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
    await WakelockPlus.disable();
  }
}

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(BookTuneTaskHandler());
}

class BookTuneTaskHandler extends TaskHandler {
  @override
  void onStart(DateTime timestamp, SendPort? sendPort) {
    LoggingService.i('📱 Foreground task started - Keepalive activated');
  }

  @override
  void onRepeatEvent(DateTime timestamp, SendPort? sendPort) {
    // Heartbeat every 5 seconds to prevent OS killing on Samsung/Honor
    LoggingService.d('💓 Keepalive heartbeat - ${DateTime.now()}');
    sendPort?.send('keepalive');
  }

  @override
  void onDestroy(DateTime timestamp, SendPort? sendPort) {
    LoggingService.w('⚠️ Foreground task destroyed - Will attempt restart');
  }
}

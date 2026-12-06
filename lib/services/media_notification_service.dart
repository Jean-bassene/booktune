import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/audiobook.dart';
import '../models/librivox_book.dart';
import '../providers/player_provider.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static PlayerProvider? _playerProvider;
  static int _currentNotificationId = 0;

  static void setPlayerProvider(PlayerProvider provider) {
    _playerProvider = provider;
  }

  static Future<void> initialize() async {
    // Configuration Android
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // Configuration iOS (si nécessaire plus tard)
    const iosSettings = DarwinInitializationSettings();

    // Initialisation - une seule callback pour les deux state (foreground + background)
    await _localNotifications.initialize(
      InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );

    // Créer les canaux de notification
    await _createNotificationChannels();
  }

  static Future<void> _createNotificationChannels() async {
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin != null) {
      // Canal pour les notifications de lecture
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'booktune_playback',
          'Lecture audio BookTune',
          description: 'Notifications de contrôle de lecture audio',
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
          showBadge: false,
        ),
      );

      // Canal pour les notifications importantes
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'booktune_important',
          'Notifications importantes',
          description: 'Notifications importantes de BookTune',
          importance: Importance.high,
        ),
      );
    }
  }

  static Future<void> showPlaybackNotification(
    Audiobook audiobook, {
    String? chapterTitle,
    bool isPlaying = true,
  }) async {
    final title = chapterTitle ?? audiobook.title;
    final subtitle = 'par ${audiobook.author}';

    // Préparer la couverture si disponible
    final bigPictureStyleInformation = audiobook.coverArtPath != null
        ? BigPictureStyleInformation(
            FilePathAndroidBitmap(audiobook.coverArtPath!),
            largeIcon: FilePathAndroidBitmap(audiobook.coverArtPath!),
            contentTitle: title,
            summaryText: subtitle,
          )
        : null;

    final androidDetails = AndroidNotificationDetails(
      'booktune_playback',
      'Lecture audio BookTune',
      channelDescription: 'Notifications de contrôle de lecture audio',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      playSound: false,
      enableVibration: false,
      showProgress: true,
      maxProgress: 100,
      progress: 0, // Sera mis à jour séparément
      styleInformation: bigPictureStyleInformation,
      actions: [
        AndroidNotificationAction(
          isPlaying ? 'pause' : 'play',
          isPlaying ? 'Pause' : 'Play',
          showsUserInterface: false,
        ),
        const AndroidNotificationAction(
          'next',
          'Suivant',
          showsUserInterface: false,
        ),
        const AndroidNotificationAction(
          'stop',
          'Stop',
          showsUserInterface: false,
        ),
      ],
    );

    final notificationDetails = NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      _currentNotificationId,
      title,
      subtitle,
      notificationDetails,
    );
  }

  static Future<void> showPlaybackNotificationFromLibrivox(
    LibrivoxBook book,
    String chapterTitle, {
    bool isPlaying = true,
  }) async {
    final title = chapterTitle;
    final subtitle = 'par ${book.author} • LibriVox';

    // Support pour couverture depuis URL LibriVox
    final androidDetails = AndroidNotificationDetails(
      'booktune_playback',
      'Lecture audio BookTune',
      channelDescription: 'Notifications de contrôle de lecture audio',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      playSound: false,
      enableVibration: false,
      actions: [
        AndroidNotificationAction(
          isPlaying ? 'pause' : 'play',
          isPlaying ? 'Pause' : 'Play',
          showsUserInterface: false,
        ),
        const AndroidNotificationAction(
          'next',
          'Chapitre suivant',
          showsUserInterface: false,
        ),
        const AndroidNotificationAction(
          'stop',
          'Stop',
          showsUserInterface: false,
        ),
      ],
    );

    final notificationDetails = NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      _currentNotificationId,
      title,
      subtitle,
      notificationDetails,
    );
  }

  static Future<void> updatePlaybackProgress(int progress) async {
    final androidDetails = AndroidNotificationDetails(
      'booktune_playback',
      'Lecture audio BookTune',
      channelDescription: 'Notifications de contrôle de lecture audio',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      playSound: false,
      enableVibration: false,
      showProgress: true,
      maxProgress: 100,
      progress: progress,
    );

    await _localNotifications.show(
      _currentNotificationId,
      null, // Garde le titre actuel
      null, // Garde le sous-titre actuel
      NotificationDetails(android: androidDetails),
    );
  }

  static Future<void> hidePlaybackNotification() async {
    await _localNotifications.cancel(_currentNotificationId);
  }

  /// Callback UNIQUE pour les taps et actions de notification (foreground + background)
  /// IMPORTANT: Ne doit PAS être async - c'est une callback synchrone
  static void _handleNotificationResponse(NotificationResponse response) {
    // Déleguer le traitement à une méthode async
    _handleNotificationActionAsync(response.actionId);
  }

  /// Traite les actions de notification de manière asynchrone
  static Future<void> _handleNotificationActionAsync(String? actionId) async {
    // Si pas d'actionId, c'est un tap simple sur la notification - on ne fait rien
    if (actionId == null) {
      return;
    }

    // DEBUG: Log tous les clics
    print('🔔 Notification action reçue: $actionId');
    print('🔔 PlayerProvider disponible: ${_playerProvider != null}');

    // Si PlayerProvider pas disponible, on abandonne
    if (_playerProvider == null) {
      print('❌ PlayerProvider est null - impossible d\'exécuter l\'action');
      return;
    }

    try {
      print('🔔 Exécution action: $actionId');
      switch (actionId) {
        case 'play':
        case 'pause':
          // Toggle entre play et pause
          print('▶️ Appel togglePlayPause()');
          await _playerProvider!.togglePlayPause();
          print('✅ togglePlayPause() complété');
          break;
        case 'next':
          // Chapitre suivant
          print('⏭️ Appel playNextChapter()');
          await _playerProvider!.playNextChapter();
          print('✅ playNextChapter() complété');
          break;
        case 'stop':
          // Arrêter et masquer la notification
          print('⏹️ Appel togglePlayPause() pour arrêter');
          await _playerProvider!.togglePlayPause();
          await Future.delayed(const Duration(milliseconds: 100));
          await hidePlaybackNotification();
          print('✅ Stop complété');
          break;
      }
      print('✅ Action $actionId exécutée avec succès');
    } catch (e) {
      // Log l'erreur au lieu de la silence ignorer
      print('❌ ERREUR lors de l\'exécution de l\'action $actionId: $e');
      print('❌ Stack trace: ${StackTrace.current}');
    }
  }

  static Future<void> showWelcomeNotification() async {
    const androidDetails = AndroidNotificationDetails(
      'booktune_important',
      'Notifications importantes',
      channelDescription: 'Notifications importantes de BookTune',
      importance: Importance.high,
      priority: Priority.high,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      999,
      'Bienvenue sur BookTune !',
      'Votre lecteur audio avec musique d\'ambiance',
      notificationDetails,
    );
  }
}

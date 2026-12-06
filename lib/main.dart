import 'package:booktune/services/librivox_service.dart';
import 'package:booktune/services/android_permissions_service.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'providers/audiobook_provider.dart';
import 'providers/player_provider.dart';
import 'providers/downloaded_books_provider.dart';
import 'services/audio_handler.dart';
import 'services/download_service.dart';
import 'services/premium_service.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Ces appels ne bloquent pas le démarrage.
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // On affiche l'UI immédiatement. L'initialisation audio et les permissions
  // sont faites ensuite : un `await` avant runApp() provoquait un splash infini
  // (notamment la demande MANAGE_EXTERNAL_STORAGE qui attend un écran système).
  runApp(const BootstrapApp());
}

/// Écran de démarrage : initialise le moteur audio puis lance l'application.
class BootstrapApp extends StatefulWidget {
  const BootstrapApp({super.key});

  @override
  State<BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<BootstrapApp> {
  BookTuneAudioHandler? _audioHandler;

  /// AudioService.init ne doit être appelé qu'une seule fois par processus :
  /// on mémorise le Future pour survivre aux reconstructions d'activité.
  static Future<BookTuneAudioHandler>? _audioInit;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    BookTuneAudioHandler handler;

    try {
      // AudioService.init ne doit jamais bloquer l'affichage : timeout + mode
      // dégradé si le service Android ne répond pas.
      handler = await (_audioInit ??=
          AudioService.init<BookTuneAudioHandler>(
        builder: () => BookTuneAudioHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.booktune.app.channel.audio',
          androidNotificationChannelName: 'Lecture audio',
          androidNotificationChannelDescription:
              'Contrôles de lecture BookTune en arrière-plan',
          androidNotificationIcon: 'drawable/ic_stat_booktune',
          androidNotificationOngoing: false,
          androidStopForegroundOnPause: false,
        ),
      )).timeout(const Duration(seconds: 8));
    } catch (e, st) {
      _audioInit = null;
      debugPrint('AudioService.init a échoué, mode dégradé: $e\n$st');
      handler = BookTuneAudioHandler();
    }

    if (!mounted) return;
    setState(() => _audioHandler = handler);

    // Permissions et préférences : APRÈS l'affichage de l'interface.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await AndroidPermissionsService.requestStartupPermissions();
      } catch (e) {
        debugPrint('Erreur permissions au démarrage: $e');
      }

      try {
        await premiumService.initialize();
      } catch (e) {
        debugPrint('Erreur initialisation premium: $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final handler = _audioHandler;

    if (handler == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(),
        home: const Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: CircularProgressIndicator(color: Colors.blue),
          ),
        ),
      );
    }

    return MyApp(audioHandler: handler);
  }
}

ThemeData _buildTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.blue,
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: Colors.black,
  );
}

class MyApp extends StatelessWidget {
  final BookTuneAudioHandler audioHandler;

  const MyApp({Key? key, required this.audioHandler}) : super(key: key);

  // Le Builder ci-dessous est au-dessus du MaterialApp : son context n'a pas
  // de Navigator (showDialog plantait avec "Null check operator used on a
  // null value"). On passe par la clé du Navigator de l'app.
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<http.Client>(create: (_) => http.Client()),
        ProxyProvider<http.Client, LibrivoxService>(
          update: (context, client, __) => LibrivoxService(httpClient: client),
        ),
        Provider<DownloadService>(
          create: (_) => DownloadService(),
        ),
        ChangeNotifierProvider(create: (_) => AudiobookProvider()),
        ChangeNotifierProvider(create: (_) => PlayerProvider(audioHandler)),
        ChangeNotifierProvider(create: (_) => DownloadedBooksProvider()),
      ],
      child: Builder(
        builder: (context) {
          // Initialiser la connexion entre PlayerProvider et AudiobookProvider
          final playerProvider = context.read<PlayerProvider>();
          final audiobookProvider = context.read<AudiobookProvider>();
          playerProvider.setAudiobookProvider(audiobookProvider);

          // La notification média et la gestion du focus audio sont
          // désormais assurées par AudioService + AudioSession.

          // Afficher le dialogue d'optimisation batterie si nécessaire.
          // On attend que le Navigator soit monté et on utilise son context
          // (celui du Builder n'en a pas).
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final navContext = navigatorKey.currentContext;
            if (navContext == null) return;
            AndroidPermissionsService.showBatteryOptimizationDialog(navContext);
          });

          return MaterialApp(
            title: 'Booktune',
            navigatorKey: navigatorKey,
            debugShowCheckedModeBanner: false,
            theme: _buildTheme(),
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}

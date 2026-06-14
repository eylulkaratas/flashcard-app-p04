import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'app_theme.dart';
import 'models/deck.dart';
import 'screens/deck_list_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/auth/login_screen.dart';

final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await Hive.initFlutter();
  Hive.registerAdapter(DeckAdapter());
  Hive.registerAdapter(CardItemAdapter());
  await Hive.openBox<Deck>('decks');
  await Hive.openBox('settings');
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    FirebaseAuth.instance.authStateChanges().listen((_) {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, themeMode, _) {
        final settings = Hive.box('settings');
        final onboardingDone =
            settings.get('onboarding_done', defaultValue: false);
        final user = FirebaseAuth.instance.currentUser;
        return MaterialApp(
          title: 'Flashcard Study App',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.theme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: !onboardingDone
              ? const OnboardingScreen()
              : user != null
                  ? const DeckListScreen()
                  : const LoginScreen(),
        );
      },
    );
  }
}
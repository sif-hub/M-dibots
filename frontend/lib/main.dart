import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'config/lang_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'screens/symptom_screen.dart';
import 'screens/result_screen.dart';
import 'screens/history_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/data_consent_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final lp = LangProvider();
  await lp.load();
  runApp(ChangeNotifierProvider.value(value: lp, child: const MediBotApp()));
}

class C {
  static const primary   = Color(0xFF0057B8);
  static const secondary = Color(0xFF00A878);
  static const danger    = Color(0xFFE63946);
  static const warning   = Color(0xFFF4A261);
  static const bg        = Color(0xFFF5F7FA);
  static const surface   = Colors.white;
  static const dark      = Color(0xFF1A1A2E);
  static const grey      = Color(0xFF6B7280);
  static const border    = Color(0xFFE5E7EB);
}

class MediBotApp extends StatelessWidget {
  const MediBotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MédiBot Cameroun',
      debugShowCheckedModeBanner: false,
      // Support des locales pour le DatePicker
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fr'), Locale('en'),
      ],
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: C.bg,
        colorScheme: ColorScheme.fromSeed(seedColor: C.primary)
            .copyWith(primary: C.primary, secondary: C.secondary),
        appBarTheme: const AppBarTheme(
          backgroundColor: C.surface, foregroundColor: C.dark, elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(color: C.dark, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: C.primary, foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.primary, width: 2)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        cardTheme: CardThemeData(color: C.surface, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      ),
      initialRoute: '/',
      routes: {
        '/':         (_) => const SplashScreen(),
        '/login':    (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/home':     (_) => const HomeScreen(),
        '/symptoms': (_) => const SymptomScreen(),
        '/history':  (_) => const HistoryScreen(),
        '/profile':  (_) => const ProfileScreen(),
      },
    );
  }
}

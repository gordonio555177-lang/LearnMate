import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'pages/login_screen.dart';
import 'services/account_seeder.dart';
import 'services/theme_notifier.dart';

/// Global theme notifier — toggle dark/light from anywhere via appTheme.toggle()
final AppThemeNotifier appTheme = AppThemeNotifier();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AccountSeeder.seed();
  runApp(const LearnMateApp());
}

class LearnMateApp extends StatefulWidget {
  const LearnMateApp({super.key});

  @override
  State<LearnMateApp> createState() => _LearnMateAppState();
}

class _LearnMateAppState extends State<LearnMateApp> {
  static final ThemeData _light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primaryColor: const Color(0xFF5D4037),
    scaffoldBackgroundColor: const Color(0xFFF5EFE6),
    cardColor: Colors.white,
    dividerColor: const Color(0xFFF0EAE6),
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF5D4037),
      brightness: Brightness.light,
      surface: Colors.white,
      onSurface: const Color(0xFF1A1A1A),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF5D4037),
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFFAF7F5),
      labelStyle: const TextStyle(color: Color(0xFF8D6E63)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE0D5CF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE0D5CF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF5D4037), width: 1.8),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF4E342E),
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: Color(0xFF1A1A1A)),
      bodyMedium: TextStyle(color: Color(0xFF1A1A1A)),
      titleLarge: TextStyle(color: Color(0xFF3E2723), fontWeight: FontWeight.w700),
    ),
  );

  static final ThemeData _dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: const Color(0xFF8D6E63),
    scaffoldBackgroundColor: const Color(0xFF121212),
    cardColor: const Color(0xFF1E1E1E),
    dividerColor: const Color(0xFF2E2E2E),
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF8D6E63),
      brightness: Brightness.dark,
      surface: const Color(0xFF1E1E1E),
      onSurface: const Color(0xFFEEE8E5),
      primary: const Color(0xFF8D6E63),
      onPrimary: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1A1A1A),
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: Color(0xFF1A0F0A),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF2A2A2A),
      labelStyle: const TextStyle(color: Color(0xFF9E8880)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF3A3A3A)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF3A3A3A)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF8D6E63), width: 1.8),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF6D4C41),
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: Color(0xFFEEE8E5)),
      bodyMedium: TextStyle(color: Color(0xFFEEE8E5)),
      titleLarge: TextStyle(color: Color(0xFFF0E6DF), fontWeight: FontWeight.w700),
    ),
    listTileTheme: const ListTileThemeData(
      textColor: Color(0xFFEEE8E5),
      iconColor: Color(0xFFB0A09A),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(const Color(0xFF8D6E63)),
      trackColor: WidgetStateProperty.all(const Color(0xFF3A3A3A)),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.all(const Color(0xFF8D6E63)),
    ),
    dropdownMenuTheme: const DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(Color(0xFF1E1E1E)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Color(0xFF1E1E1E),
      titleTextStyle: TextStyle(
          color: Color(0xFFF0E6DF),
          fontSize: 18,
          fontWeight: FontWeight.w700),
      contentTextStyle: TextStyle(color: Color(0xFFEEE8E5)),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Color(0xFF2A2A2A),
      contentTextStyle: TextStyle(color: Color(0xFFEEE8E5)),
    ),
  );

  @override
  void initState() {
    super.initState();
    appTheme.addListener(_onThemeChange);
  }

  @override
  void dispose() {
    appTheme.removeListener(_onThemeChange);
    super.dispose();
  }

  void _onThemeChange() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return AppThemeProvider(
      notifier: appTheme,
      child: MaterialApp(
        title: 'LearnMate',
        debugShowCheckedModeBanner: false,
        theme: _light,
        darkTheme: _dark,
        themeMode: appTheme.isDark ? ThemeMode.dark : ThemeMode.light,
        home: const LoginScreen(),
      ),
    );
  }
}

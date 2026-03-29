import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/fake_call_router.dart';

class FakeCallApp extends StatelessWidget {
  const FakeCallApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0B6E79),
      brightness: Brightness.light,
      primary: const Color(0xFF0B6E79),
      secondary: const Color(0xFFF2A65A),
      surface: Colors.white,
    );

    return MaterialApp(
      navigatorKey: FakeCallRouter.navigatorKey,
      title: 'PushCall',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7F3),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.6),
          titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4),
          titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          bodyLarge: TextStyle(fontSize: 16, height: 1.45),
          bodyMedium: TextStyle(fontSize: 14, height: 1.45),
          labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        cardTheme: CardTheme(
          elevation: 0,
          color: Colors.white,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFFCFDFD),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22),
            borderSide: const BorderSide(color: Color(0xFFD9E6E3)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22),
            borderSide: const BorderSide(color: Color(0xFFD9E6E3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22),
            borderSide: const BorderSide(color: Color(0xFF0B6E79), width: 1.4),
          ),
          labelStyle: const TextStyle(color: Color(0xFF5F6F73)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            primary: const Color(0xFF0B6E79),
            onPrimary: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            primary: const Color(0xFF0B6E79),
            side: const BorderSide(color: Color(0xFFBED4D0)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFFF2F7F6),
          selectedColor: const Color(0xFFDCF1EE),
          secondarySelectedColor: const Color(0xFFDCF1EE),
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1C4348)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
            side: const BorderSide(color: Color(0xFFD4E4E2)),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

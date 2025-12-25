import 'package:microfinsoft_flutter/models/Service/themeprovider.dart';
import 'package:microfinsoft_flutter/models/printer_service.dart';
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:microfinsoft_flutter/staff/theme.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// 🔑 Global navigator key for dialogs/navigation from anywhere
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  // ⭐ CRITICAL: Detect ZCS Printer before your app starts
 await PrinterService.detectZcsPrinter(); // 🔥 REQUIRED FIX

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('en'),
        Locale('ta'),
        Locale('hi'),
        Locale('ml'),
        Locale('kn'),
        Locale('te'),
      ],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            navigatorKey: navigatorKey,
            debugShowCheckedModeBanner: false,
            title: 'Microfinsoft Flutter',
            themeMode: themeProvider.themeMode,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,

            // 🔑 This auto-redirects user based on login status
            home: const AuthCheck(),
          );
        },
      ),
    );
  }
}

import 'package:microfinsoft_flutter/models/Service/themeprovider.dart';
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:microfinsoft_flutter/staff/theme.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

// ✅ Global navigator key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  // ✅ Prevent GoogleFonts from fetching from the internet
  GoogleFonts.config.allowRuntimeFetching = false;

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('en'), // English
        Locale('ta'), // Tamil
        Locale('hi'), // Hindi
        Locale('ml'), // Malayalam
        Locale('kn'), // Kannada
        Locale('te'), // Telugu
      ],
      path: 'assets/translations', // Folder for JSON files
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
            title: 'ChitSoft',
            // theme: lightTheme,
            // darkTheme: darkTheme,
            themeMode: themeProvider.themeMode,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: const AuthCheck(),
          );
        },
      ),
    );
  }
}

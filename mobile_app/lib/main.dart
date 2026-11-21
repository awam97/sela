import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/splash_screen.dart';
import 'services/app_titles.dart';
import 'services/api_v1.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize dynamic titles caching system
  await AppTitles.init();
  
  // Signed in only with a session of the live site's API (v1). A session saved by an older
  // build of the app (the old /api) is cleared, so the person signs in again.
  final prefs = await SharedPreferences.getInstance();
  await ApiV1.init();
  final bool isLoggedIn = await ApiV1.hasSession();
  if (!isLoggedIn && (prefs.getString('api_token') ?? '').isNotEmpty) {
    await prefs.clear();
  }

  runApp(SelaMobileApp(isLoggedIn: isLoggedIn));
}

class SelaMobileApp extends StatelessWidget {
  final bool isLoggedIn;

  const SelaMobileApp({Key? key, required this.isLoggedIn}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'صلة - إدارة المدارس والجمعيات',
      debugShowCheckedModeBanner: false,
      
      // Enforce Global RTL directionality at the very root of Sela
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      
      // Strict Arabic RTL Localization Configurations
      locale: const Locale('ar', 'AE'),
      supportedLocales: const [
        Locale('ar', 'AE'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // Sela Premium Modern Design System (Brand Teal #0F5161 & Gold #B49C27 on #EEF3F2)
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: const Color(0xff0F5161),
        scaffoldBackgroundColor: const Color(0xffEEF3F2), // Premium soft white background
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff0F5161),
          primary: const Color(0xff0F5161),
          secondary: const Color(0xffB49C27),
          surface: Colors.white,
          background: const Color(0xffEEF3F2),
        ),
        
        // IBM Plex Sans Arabic: brand typeface for the Arabic UI
        textTheme: GoogleFonts.ibmPlexSansArabicTextTheme(
          Theme.of(context).textTheme,
        ).apply(
          bodyColor: const Color(0xff334155), // Slate dark
          displayColor: const Color(0xff0F5161),
        ),
        
        // Modern Transparent AppBars (iOS Luxury Style)
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: const Color(0xff0F5161),
          elevation: 0,
          centerTitle: true,
          iconTheme: const IconThemeData(color: Color(0xff0F5161)),
          titleTextStyle: GoogleFonts.ibmPlexSansArabic(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: const Color(0xff0F5161),
          ),
        ),

        // Premium Form Fields with soft filled backgrounds & glowing focus indicators
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xffE5EDEB),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0xffDCE6E4), width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0xff0F5161), width: 2),
          ),
          labelStyle: GoogleFonts.ibmPlexSansArabic(color: const Color(0xff64748b), fontSize: 13),
          hintStyle: GoogleFonts.ibmPlexSansArabic(color: const Color(0xff94a3b8), fontSize: 13),
        ),
        
        // Luxury Flat Buttons
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xff0F5161),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            elevation: 3,
            shadowColor: const Color(0xff0F5161).withOpacity(0.3),
            textStyle: GoogleFonts.ibmPlexSansArabic(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      
      home: SplashScreen(isLoggedIn: isLoggedIn),
    );
  }
}

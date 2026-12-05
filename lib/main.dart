import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/app_colors.dart';
import 'screens/intro/intro_screen.dart';
import 'screens/main_shell.dart';
import 'services/notification_service.dart';
import 'services/supabase_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Luxury White & Rose Gold status & navigation bars
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.navBackground,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Start rendering the pink MDRS intro immediately without blocking first frame
  runApp(const MdrsApp());

  // Initialize Supabase and Push Notifications in parallel during intro
  unawaited(SupabaseService.initialize());
  unawaited(NotificationService.initialize(navigatorKey: MdrsApp.navigatorKey));
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class MdrsApp extends StatefulWidget {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  const MdrsApp({super.key});

  @override
  State<MdrsApp> createState() => _MdrsAppState();
}

class _MdrsAppState extends State<MdrsApp> {
  bool _showIntro = true;

  void _completeIntro() {
    if (!mounted || !_showIntro) return;
    setState(() => _showIntro = false);
    unawaited(NotificationService.onAppReady());
  }

  Widget _wrapResponsiveShell(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // If running on a wide desktop browser, render inside an elegant Rose Gold smartphone bezel
        if (constraints.maxWidth > 550) {
          return Scaffold(
            backgroundColor: const Color(0xFFF5EBE6),
            body: Center(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 20),
                width: 412,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(44),
                  border: Border.all(
                      color: AppColors.roseGold.withAlpha(160), width: 8),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withAlpha(45),
                      blurRadius: 40,
                      spreadRadius: 4,
                      offset: const Offset(0, 16),
                    ),
                    BoxShadow(
                      color: Colors.black.withAlpha(20),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(36),
                  child: Stack(
                    children: [
                      child,
                      // Mobile speaker notch at top
                      Positioned(
                        top: 8,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: 72,
                            height: 5,
                            decoration: BoxDecoration(
                              color: AppColors.roseGold.withAlpha(120),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        // Real mobile device: take full native screen
        return child;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: MdrsApp.navigatorKey,
      title: 'MDRS',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.background,
        primaryColor: AppColors.primary,
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          },
        ),
        colorScheme: const ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.roseGold,
          surface: AppColors.surface,
          surfaceTint: Colors.transparent,
        ),
        textTheme: GoogleFonts.poppinsTextTheme(
          ThemeData(brightness: Brightness.light).textTheme,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.primary,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: GoogleFonts.playfairDisplay(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 2,
          shadowColor: AppColors.cardShadow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.cardBorder, width: 0.8),
          ),
        ),
      ),
      builder: (context, child) {
        final navChild = child ?? const SizedBox();
        final content = !_showIntro
            ? navChild
            : Stack(
                children: [
                  navChild,
                  Positioned.fill(
                    child: IntroScreen(
                      onCompleted: _completeIntro,
                    ),
                  ),
                ],
              );
        return _wrapResponsiveShell(content);
      },
      home: const MainShell(),
    );
  }
}

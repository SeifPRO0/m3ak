import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/splash_screen.dart';
import 'services/app_state.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  await AppState.instance.load();
  runApp(const Ma3akApp());
}

class Ma3akApp extends StatelessWidget {
  const Ma3akApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        return MaterialApp(
          title: 'SANAD',
          debugShowCheckedModeBanner: false,
          theme: state.highContrast
              ? AppTheme.highContrastTheme
              : AppTheme.lightTheme,
          locale: const Locale('ar', 'SA'),
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final currentScale = media.textScaler.scale(1.0);
            final targetScale = state.largeText
                ? (currentScale * 1.15).clamp(1.0, 1.32)
                : currentScale.clamp(0.9, 1.15);
            return MediaQuery(
              data: media.copyWith(textScaler: TextScaler.linear(targetScale)),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: child!,
              ),
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}

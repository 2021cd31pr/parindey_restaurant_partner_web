import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/partner_provider.dart';
import 'services/notification_buzzer_service.dart';
import 'services/firebase_messaging_service.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationBuzzerService.init();
  await FirebaseMessagingService.init();
  runApp(const ParindeyPartnerApp());
}

class ParindeyPartnerApp extends StatelessWidget {
  const ParindeyPartnerApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PartnerProvider()),
      ],
      child: MaterialApp(
        title: 'Parindey Partner',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        themeMode: ThemeMode.light,
        home: Consumer<PartnerProvider>(
          builder: (context, provider, _) {
            if (provider.isInitializingSession) {
              return Scaffold(
                backgroundColor: AppColors.pureWhite,
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'assets/images/app_logo.png',
                          height: 110,
                          fit: BoxFit.contain,
                          errorBuilder: (ctx, err, stack) => Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.subtleSurface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Icon(
                              Icons.storefront_rounded,
                              size: 56,
                              color: AppColors.pureBlack,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Parindey Partner',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.pureBlack,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.pureBlack,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            } else if (provider.isLoggedIn) {
              return const MainScreen();
            } else {
              return const LoginScreen();
            }
          },
        ),
      ),
    );
  }
}
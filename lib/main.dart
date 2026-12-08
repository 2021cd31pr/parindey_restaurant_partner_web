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
        theme: AppTheme.darkTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        home: Consumer<PartnerProvider>(
          builder: (context, provider, _) {
            if (provider.isInitializingSession) {
              return Scaffold(
                backgroundColor: const Color(0xFF121212),
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'assets/images/app_logo.png',
                          height: 120,
                          fit: BoxFit.contain,
                          errorBuilder: (ctx, err, stack) => const Icon(
                            Icons.local_fire_department_rounded,
                            size: 64,
                            color: AppColors.primaryOrange,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Parindey Partner',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 24),
                      const CircularProgressIndicator(color: AppColors.primaryOrange),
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

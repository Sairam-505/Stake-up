import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'utils/theme.dart';
import 'services/api_service.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/home_screen.dart';
import 'screens/create_task_screen.dart';
import 'screens/session_screen.dart';
import 'screens/wallet_screen.dart';
import 'screens/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const StakeUpApp());
}

class StakeUpApp extends StatelessWidget {
  const StakeUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Provider<ApiService>(
      create: (_) => ApiService(),
      child: MaterialApp(
        title: 'StakeUp',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        initialRoute: '/splash',
        routes: {
          '/splash': (_) => const SplashScreen(),
          '/onboarding': (_) => const OnboardingScreen(),
          '/home': (_) => const HomeScreen(),
          '/create': (_) => const CreateTaskScreen(),
          '/wallet': (_) => const WalletScreen(),
          '/profile': (_) => const ProfileScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/session') {
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(builder: (_) => SessionScreen(taskData: args));
          }
          return null;
        },
      ),
    );
  }
}

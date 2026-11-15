import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart'; // 👈 1. Tambahkan import provider
import 'package:firebase_auth/firebase_auth.dart';
import 'providers/scan_provider.dart'; // 👈 2. Tambahkan import ScanProvider
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_nav.dart';
import 'screens/onboarding_screen.dart';
import 'services/profile_service.dart';
import 'services/notification_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await initializeDateFormatting('id_ID', null);
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Inisialisasi Notification Service (FCM & Local Reminders)
  await NotificationService().initialize();
  
  // 👈 3. Bungkus MyApp dengan MultiProvider
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => ScanProvider()),
        // Jika nanti ada provider lain (misal UserProvider), bisa ditambahkan di sini
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kalorin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        
        if (snapshot.hasData) {
          final user = snapshot.data!;
          // Setup Notifikasi Pengguna & FCM Token
          NotificationService().setupUserNotifications(user.uid);

          return FutureBuilder<bool>(
            future: ProfileService().hasCompletedOnboarding(user.uid),
            builder: (context, profileSnap) {
              if (profileSnap.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator(color: Colors.green)),
                );
              }
              if (profileSnap.data == true) {
                return const MainNav();
              } else {
                return const OnboardingScreen();
              }
            },
          );
        }
        
        return const LoginScreen();
      },
    );
  }
}
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_theme.dart';
import 'firebase_options.dart'; // created by: flutterfire configure
import 'providers/auth_provider.dart';
import 'providers/children_provider.dart';
import 'providers/problems_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/tutor_provider.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/db_service.dart';
import 'services/tutor_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const UmufashaApp());
}

class UmufashaApp extends StatelessWidget {
  const UmufashaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<DbService>(create: (_) => DbService()),
        Provider<TutorService>(create: (_) => TutorService()),
        ChangeNotifierProvider<AuthProvider>(create: (c) => AuthProvider(c.read<DbService>())),
        ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>(
          create: (c) => ProfileProvider(c.read<DbService>()),
          update: (_, auth, p) {
            p!.bind(auth.user?.uid);
            return p;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, ChildrenProvider>(
          create: (c) => ChildrenProvider(c.read<DbService>()),
          update: (_, auth, p) {
            p!.bind(auth.user?.uid);
            return p;
          },
        ),
        ChangeNotifierProvider<ProblemsProvider>(create: (c) => ProblemsProvider(c.read<DbService>())),
        ChangeNotifierProvider<TutorProvider>(
            create: (c) => TutorProvider(c.read<DbService>(), c.read<TutorService>())),
      ],
      child: MaterialApp(
        title: 'Umufasha',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const AuthGate(),
      ),
    );
  }
}

/// Shows login or the app, depending on whether a user is signed in.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.initializing) {
      return const Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.lightbulb, size: 72, color: AppColors.accent),
            SizedBox(height: 12),
            Text('Umufasha', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primary)),
            SizedBox(height: 4),
            Text('Help your child learn, not copy.', style: TextStyle(color: AppColors.muted)),
            SizedBox(height: 24),
            CircularProgressIndicator(),
          ]),
        ),
      );
    }
    return auth.user == null ? const LoginScreen() : const HomeShell();
  }
}

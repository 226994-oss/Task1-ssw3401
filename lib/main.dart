import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'auth_page.dart';
import 'home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? initError;
  try {
    await Firebase.initializeApp();
  } catch (e) {
    initError = e.toString();
  }

  runApp(MyApp(initError: initError));
}

class MyApp extends StatelessWidget {
  final String? initError;
  final Widget? homeOverride;

  const MyApp({
    super.key,
    this.initError,
    this.homeOverride,
  });

  @override
  Widget build(BuildContext context) {
    Widget home;
    if (homeOverride != null) {
      home = homeOverride!;
    } else if (initError != null) {
      home = _InitErrorPage(message: initError!);
    } else {
      home = const AuthGate();
    }

    return MaterialApp(
      title: 'SSW3401 Lab 2',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: home,
    );
  }
}

// Switch between AuthPage and HomeShell automatically when auth state changes.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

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

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Authentication error: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const AuthPage();
        }
        return HomeShell(user: user);
      },
    );
  }
}

class _InitErrorPage extends StatelessWidget {
  final String message;

  const _InitErrorPage({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Firebase Setup Required')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Could not initialize Firebase.\n'
            'Make sure google-services.json is placed in android/app/.\n\n'
            '$message',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../data/services/auth_api.dart';
import 'get_started.dart';
import 'page1.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    // Show splash for at least 2 seconds
    await Future.delayed(const Duration(seconds: 2));

    // Check if user is already logged in
    final isLoggedIn = await AuthApi.initialize();

    if (!mounted) return;

    if (isLoggedIn) {
      // User is logged in, navigate to home page
      print('✅ Auto-login successful');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const Page1()),
      );
    } else {
      // User not logged in, show get started screen
      print('ℹ️ No saved login, showing get started');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const GetStarted()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App logo
            Image.asset('assets/images/app_icon.png', width: 150, height: 150),
            const SizedBox(height: 24),

            // App name
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                children: [
                  TextSpan(text: 'Just', style: TextStyle(color: Colors.black)),
                  TextSpan(
                    text: 'Park',
                    style: TextStyle(color: Color(0xFF4CAF50)),
                  ),
                  TextSpan(text: '.lk', style: TextStyle(color: Colors.black)),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Loading indicator
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
            ),
            const SizedBox(height: 16),
            const Text(
              'Loading...',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

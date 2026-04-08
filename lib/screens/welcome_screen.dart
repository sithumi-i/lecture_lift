import 'package:flutter/material.dart';
import 'package:lecture_lift/screens/login_screen.dart';
import 'package:lecture_lift/utils/theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              children: [
                const SizedBox(height: 180),
                // Using a Stack to overlap the text on the bottom white space of the logo
                Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Image.asset(
                      'assets/logo.png',
                      height: 300, // Reduced from 550 to move the button up
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 400,
                          width: 400,
                          decoration: BoxDecoration(
                            color: AppTheme.secondaryPurple,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.school_rounded,
                            size: 300,
                            color: AppTheme.primaryPurple,
                          ),
                        );
                      },
                    ),
                    const Positioned(
                      bottom: 100, // Moved down from 200 to bring it closer to the button
                      child: Text(
                        'Elevate Your Learning Experience',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 0), // Removed the gap between Stack and button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginScreen()),
                      );
                    },
                    child: const Text('Get Started'),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

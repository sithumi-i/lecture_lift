import 'package:flutter/material.dart';
import 'package:lecture_lift/screens/student_register_screen.dart';
import 'package:lecture_lift/screens/admin_register_screen.dart';
import 'package:lecture_lift/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'package:lecture_lift/screens/navigation_handler.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isAdminPortal = false;

  final String _secretAdminCode = "Lift2026";

  void _forgotPassword() async {
    if (_emailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email first.')),
      );
      return;
    }

    final authService = Provider.of<AuthService>(context, listen: false);
    try {
      await authService.sendPasswordResetEmail(_emailController.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset link sent! Check your inbox.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<bool> _promptAdminCode() async {
    final codeController = TextEditingController();
    bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Admin Verification'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please enter the specialized admin access code to proceed.'),
            const SizedBox(height: 16),
            TextField(
              controller: codeController,
              decoration: const InputDecoration(
                labelText: 'Access Code',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (codeController.text == _secretAdminCode) {
                Navigator.pop(context, true);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invalid Access Code')),
                );
              }
            },
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _signIn() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    
    final userCredential = await authService.signIn(_emailController.text, _passwordController.text);
    
    if (userCredential != null) {
      final snapshot = await authService.getUserData(userCredential.user!.uid);
      final userData = snapshot.value as Map?;
      final String role = userData?['role'] ?? 'student';

      if (mounted) {
        if (_isAdminPortal && role != 'admin') {
          await authService.signOut();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Access Denied: You do not have admin privileges.')),
          );
        } else if (!_isAdminPortal && role == 'admin') {
          await authService.signOut();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Admins must use the Admin Portal.')),
          );
        } else if (_isAdminPortal && role == 'admin') {
          bool isVerified = await _promptAdminCode();
          if (isVerified) {
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const NavigationHandler()),
              );
            }
          } else {
            await authService.signOut();
          }
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const NavigationHandler()),
          );
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login Failed. Please check your credentials.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isAdminPortal ? 'Admin Portal' : 'Login')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const SizedBox(height: 40),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _forgotPassword,
                child: const Text('Forgot Password?'),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Admin Portal'),
                Switch(
                  value: _isAdminPortal,
                  onChanged: (val) => setState(() => _isAdminPortal = val),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _signIn,
                child: const Text('Sign In'),
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () {
                if (_isAdminPortal) {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminRegisterScreen()));
                } else {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const StudentRegisterScreen()));
                }
              },
              child: Text(_isAdminPortal ? 'Register as Admin' : 'Register as Student'),
            ),
          ],
        ),
      ),
    );
  }
}

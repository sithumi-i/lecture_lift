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

  void _signIn() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    
    // Attempt standard sign-in first
    final userCredential = await authService.signIn(_emailController.text, _passwordController.text);
    
    if (userCredential != null) {
      // Fetch the role from database to verify portal access
      final snapshot = await authService.getUserData(userCredential.user!.uid);
      final userData = snapshot.value as Map?;
      final String role = userData?['role'] ?? 'student';

      if (mounted) {
        if (_isAdminPortal && role != 'admin') {
          // User is trying to access admin portal but is a student
          await authService.signOut();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Access Denied: You do not have admin privileges.')),
          );
        } else if (!_isAdminPortal && role == 'admin') {
          // Admin is trying to access student portal
          await authService.signOut();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Admins must use the Admin Portal.')),
          );
        } else {
          // Role matches the portal type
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
                onPressed: () {},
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

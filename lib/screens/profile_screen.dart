import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:lecture_lift/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'package:lecture_lift/screens/login_screen.dart';
import 'package:lecture_lift/utils/theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final user = FirebaseAuth.instance.currentUser;

  void _showEditNameDialog(String currentFirstName, String currentLastName) {
    final firstNameController = TextEditingController(text: currentFirstName);
    final lastNameController = TextEditingController(text: currentLastName);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: firstNameController,
              decoration: const InputDecoration(labelText: 'First Name'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: lastNameController,
              decoration: const InputDecoration(labelText: 'Last Name'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final fName = firstNameController.text.trim();
              final lName = lastNameController.text.trim();
              
              if (fName.isNotEmpty && lName.isNotEmpty) {
                await FirebaseDatabase.instance
                    .ref()
                    .child('users')
                    .child(user?.uid ?? '')
                    .update({
                  'firstName': fName,
                  'lastName': lName,
                  'name': '$fName $lName',
                });
                if (mounted) {
                  Navigator.pop(context);
                  setState(() {}); // Refresh UI
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Name updated successfully')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Profile'),
        automaticallyImplyLeading: false,
      ),
      body: FutureBuilder<DataSnapshot>(
        future: FirebaseDatabase.instance.ref().child('users').child(user?.uid ?? '').get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.value == null) {
            return const Center(child: Text('User data not found.'));
          }

          var userData = Map<String, dynamic>.from(snapshot.data!.value as Map);
          
          // Handle existing users who might only have 'name'
          String firstName = userData['firstName'] ?? (userData['name']?.split(' ').first ?? '');
          String lastName = userData['lastName'] ?? (userData['name']?.split(' ').skip(1).join(' ') ?? '');

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: CircleAvatar(
                    radius: 50,
                    child: Icon(Icons.person, size: 50),
                  ),
                ),
                const SizedBox(height: 24),
                _buildProfileItem(
                  'First Name',
                  firstName,
                  onEdit: () => _showEditNameDialog(firstName, lastName),
                ),
                _buildProfileItem(
                  'Last Name',
                  lastName,
                  onEdit: () => _showEditNameDialog(firstName, lastName),
                ),
                _buildProfileItem('Email', userData['email']),
                _buildProfileItem('Role', userData['role']?.toString().toUpperCase()),
                _buildProfileItem('Faculty', userData['faculty']),
                if (userData['role'] == 'student') ...[
                  _buildProfileItem('Degree', userData['degree']),
                  _buildProfileItem('Batch', userData['batch']),
                  _buildProfileItem('Student ID', userData['studentId']),
                ] else ...[
                  _buildProfileItem('Lecturer ID', userData['lecturerId']),
                ],
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                    onPressed: () async {
                      await Provider.of<AuthService>(context, listen: false).signOut();
                      if (context.mounted) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (context) => const LoginScreen()),
                          (route) => false,
                        );
                      }
                    },
                    child: const Text('Logout'),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileItem(String label, String? value, {VoidCallback? onEdit}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 14, color: Colors.grey)),
              if (onEdit != null)
                IconButton(
                  icon: const Icon(Icons.edit, size: 18, color: AppTheme.primaryPurple),
                  onPressed: onEdit,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),
          Text(value ?? 'N/A', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Divider(),
        ],
      ),
    );
  }
}

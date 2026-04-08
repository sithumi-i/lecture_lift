import 'package:flutter/material.dart';
import 'package:lecture_lift/services/auth_service.dart';
import 'package:provider/provider.dart';

class StudentRegisterScreen extends StatefulWidget {
  const StudentRegisterScreen({super.key});

  @override
  State<StudentRegisterScreen> createState() => _StudentRegisterScreenState();
}

class _StudentRegisterScreenState extends State<StudentRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  String? _selectedFaculty;
  String? _selectedDegree;
  final _batchController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final List<String> _faculties = [
    'Faculty of Business',
    'Faculty of Computing',
    'Faculty of Engineering',
    'Faculty of Science',
  ];

  final Map<String, List<String>> _facultyToDegrees = {
    'Faculty of Business': [
      'BSc (Hons) Operations and Logistics Management',
      'BSc (Hons) Marketing Management',
      'BSc (Hons) Accounting and Finance',
      'BSc (Hons) International Management and Business',
    ],
    'Faculty of Computing': [
      'BSc (Hons) Technology Management',
      'BSc (Hons) Computer Science',
      'BSc (Hons) Computer Networks',
      'BSc (Hons) Computer Security',
      'BSc (Hons) Software Engineering',
      'BSc (Hons) in Data Science',
      'BSc (Hons) Artificial Intelligence',
    ],
    'Faculty of Engineering': [
      'BSc (Hons) Quantity Surveying',
      'BSc (Hons) Quantity Surveying Top-Up Degree',
      'BA (Hons) in Interior Design',
      'BEng (Hons) Electrical, Electronics, and Communication Engineering',
      'BEng (Hons) Civil and Structural Engineering',
      'BEng (Hons) Mechanical and Mechatronics',
    ],
    'Faculty of Science': [
      'BSc (Hons) Psychology',
      'BSc (Hons) Nursing',
      'BSc (Hons) Biomedical Science',
      'BSc (Hons) Nursing – Top up',
    ],
  };

  void _register() async {
    if (_formKey.currentState!.validate()) {
      if (_passwordController.text != _confirmPasswordController.text) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
        }
        return;
      }

      final authService = Provider.of<AuthService>(context, listen: false);
      final res = await authService.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        userData: {
          'firstName': _firstNameController.text.trim(),
          'lastName': _lastNameController.text.trim(),
          'name': '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}',
          'faculty': _selectedFaculty,
          'degree': _selectedDegree,
          'batch': _batchController.text.trim(),
          'studentId': _studentIdController.text.trim(),
          'role': 'student',
        },
      );

      if (res != null && mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student Registration')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                        controller: _firstNameController,
                        decoration: const InputDecoration(labelText: 'First Name'),
                        validator: (v) => v!.isEmpty ? 'Required' : null),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                        controller: _lastNameController,
                        decoration: const InputDecoration(labelText: 'Last Name'),
                        validator: (v) => v!.isEmpty ? 'Required' : null),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) => (v != null && v.contains('@')) ? null : 'Enter a valid email',
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedFaculty,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Faculty'),
                items: _faculties.map((String faculty) {
                  return DropdownMenuItem<String>(
                    value: faculty,
                    child: Text(faculty),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedFaculty = newValue;
                    _selectedDegree = null; // Reset degree when faculty changes
                  });
                },
                validator: (v) => v == null ? 'Please select a faculty' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedDegree,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Degree'),
                items: _selectedFaculty == null
                    ? []
                    : _facultyToDegrees[_selectedFaculty]!.map((String degree) {
                        return DropdownMenuItem<String>(
                          value: degree,
                          child: Text(degree),
                        );
                      }).toList(),
                onChanged: _selectedFaculty == null
                    ? null
                    : (String? newValue) {
                        setState(() {
                          _selectedDegree = newValue;
                        });
                      },
                validator: (v) => v == null ? 'Please select a degree' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                  controller: _batchController,
                  decoration: const InputDecoration(labelText: 'Batch Number'),
                  validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 16),
              TextFormField(
                  controller: _studentIdController,
                  decoration: const InputDecoration(labelText: 'Student ID'),
                  validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 16),
              TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: 'Password'),
                  obscureText: true,
                  validator: (v) => v!.length < 6 ? 'Min 6 chars' : null),
              const SizedBox(height: 16),
              TextFormField(
                  controller: _confirmPasswordController,
                  decoration: const InputDecoration(labelText: 'Confirm Password'),
                  obscureText: true),
              const SizedBox(height: 30),
              SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(onPressed: _register, child: const Text('Register'))),
            ],
          ),
        ),
      ),
    );
  }
}

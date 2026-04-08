import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddSessionScreen extends StatefulWidget {
  final String? sessionId;
  final Map? sessionData;
  const AddSessionScreen({super.key, this.sessionId, this.sessionData});

  @override
  State<AddSessionScreen> createState() => _AddSessionScreenState();
}

class _AddSessionScreenState extends State<AddSessionScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _moduleController;
  late TextEditingController _batchController;
  String? _selectedDegree;
  bool _isLive = false;
  late int _timestamp;
  String? _adminFaculty;
  String? _currentUserId;
  bool _isLoading = true;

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

  @override
  void initState() {
    super.initState();
    _moduleController = TextEditingController(text: widget.sessionData?['moduleName'] ?? '');
    _batchController = TextEditingController(text: widget.sessionData?['batch'] ?? '');
    _selectedDegree = widget.sessionData?['degree'];
    _isLive = widget.sessionData?['isLive'] ?? false;
    _timestamp = widget.sessionData?['timestamp'] ?? DateTime.now().millisecondsSinceEpoch;
    _loadAdminData();
  }

  void _loadAdminData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _currentUserId = user.uid;
      final snapshot = await FirebaseDatabase.instance.ref().child('users').child(user.uid).get();
      if (snapshot.exists) {
        final data = snapshot.value as Map?;
        setState(() {
          _adminFaculty = data?['faculty'];
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectDateTime(BuildContext context) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.fromMillisecondsSinceEpoch(_timestamp),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(_timestamp)),
      );

      if (pickedTime != null) {
        setState(() {
          _timestamp = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          ).millisecondsSinceEpoch;
        });
      }
    }
  }

  void _saveSession() async {
    if (_formKey.currentState!.validate()) {
      final data = {
        'moduleName': _moduleController.text,
        'degree': _selectedDegree,
        'batch': _batchController.text,
        'isLive': _isLive,
        'timestamp': _timestamp,
        'faculty': _adminFaculty,
        'adminID': _currentUserId, // Store the ID of the creator
      };

      if (widget.sessionId == null) {
        await FirebaseDatabase.instance.ref().child('sessions').push().set(data);
      } else {
        await FirebaseDatabase.instance.ref().child('sessions').child(widget.sessionId!).update(data);
      }
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final List<String> availableDegrees = _facultyToDegrees[_adminFaculty] ?? [];
    final DateTime displayDate = DateTime.fromMillisecondsSinceEpoch(_timestamp);

    return Scaffold(
      appBar: AppBar(title: Text(widget.sessionId == null ? 'Add Session' : 'Edit Session')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(controller: _moduleController, decoration: const InputDecoration(labelText: 'Module Name'), validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedDegree,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Degree'),
                items: availableDegrees.map((String degree) {
                  return DropdownMenuItem<String>(
                    value: degree,
                    child: Text(degree, style: const TextStyle(fontSize: 14)),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedDegree = newValue;
                  });
                },
                validator: (v) => v == null ? 'Please select a degree' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(controller: _batchController, decoration: const InputDecoration(labelText: 'Batch'), validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Scheduled Date & Time'),
                subtitle: Text("${displayDate.toLocal()}".split('.')[0]),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectDateTime(context),
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Is Live Now?'),
                value: _isLive,
                onChanged: (val) => setState(() => _isLive = val),
              ),
              const SizedBox(height: 30),
              SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _saveSession, child: const Text('Save Session'))),
            ],
          ),
        ),
      ),
    );
  }
}

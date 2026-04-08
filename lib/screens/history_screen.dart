import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:lecture_lift/utils/theme.dart';
import 'package:lecture_lift/screens/session_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String? _userDegree;
  String? _userBatch;
  String? _userRole;
  String? _userFaculty;
  bool _isLoadingUser = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final snapshot = await FirebaseDatabase.instance.ref().child('users').child(user.uid).get();
      if (snapshot.exists) {
        final data = snapshot.value as Map?;
        setState(() {
          _userRole = data?['role'];
          _userDegree = data?['degree'];
          _userBatch = data?['batch'];
          _userFaculty = data?['faculty'];
          _isLoadingUser = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingUser) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session History'),
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder(
        stream: FirebaseDatabase.instance.ref().child('sessions').onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(child: Text('No past sessions found.'));
          }

          Map<dynamic, dynamic> sessionsMap = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
          final now = DateTime.now().millisecondsSinceEpoch;

          List<MapEntry<dynamic, dynamic>> historySessions = sessionsMap.entries.where((entry) {
            final session = entry.value as Map;
            final bool isLive = session['isLive'] ?? false;
            final int timestamp = session['timestamp'] ?? 0;

            // Define History: Not Live AND (Timestamp has passed)
            bool isPast = !isLive && timestamp < now;

            if (!isPast) return false;

            // Role-based filtering
            if (_userRole == 'student') {
              return session['degree'] == _userDegree && session['batch'] == _userBatch;
            } else if (_userRole == 'admin') {
              return session['faculty'] == _userFaculty;
            }
            return false;
          }).toList();

          // Sort by date (newest first)
          historySessions.sort((a, b) => (b.value['timestamp'] as int).compareTo(a.value['timestamp'] as int));

          if (historySessions.isEmpty) {
            return const Center(child: Text('No past sessions found.'));
          }

          return ListView.builder(
            itemCount: historySessions.length,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemBuilder: (context, index) {
              var session = historySessions[index].value as Map;
              String sessionId = historySessions[index].key;
              DateTime scheduledDate = DateTime.fromMillisecondsSinceEpoch(session['timestamp'] as int);
              
              String formattedDate = DateFormat('EEEE, MMMM d').format(scheduledDate);
              String daySuffix = 'th';
              int day = scheduledDate.day;
              if (day == 1 || day == 21 || day == 31) {
                daySuffix = 'st';
              } else if (day == 2 || day == 22) daySuffix = 'nd';
              else if (day == 3 || day == 23) daySuffix = 'rd';
              formattedDate += daySuffix;

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  title: Text(
                    formattedDate,
                    style: const TextStyle(color: AppTheme.primaryPurple, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        session['moduleName'],
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black87),
                      ),
                      Text(
                        session['degree'] ?? 'N/A',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black54),
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right, color: AppTheme.primaryPurple),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SessionDetailScreen(sessionId: sessionId, moduleName: session['moduleName']),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

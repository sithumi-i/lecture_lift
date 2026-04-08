import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lecture_lift/screens/add_session_screen.dart';
import 'package:lecture_lift/screens/session_detail_screen.dart';
import 'package:lecture_lift/utils/theme.dart';
import 'package:intl/intl.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _adminFirstName;
  String? _adminFaculty;
  String? _currentUserId;
  late Stream<DatabaseEvent> _sessionsStream;
  Map<dynamic, dynamic>? _cachedSessions;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Optimization: Single broadcast stream for multiple tab listeners
    _sessionsStream = FirebaseDatabase.instance.ref().child('sessions').onValue.asBroadcastStream();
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
          // Greet using First Name
          _adminFirstName = data?['firstName'] ?? (data?['name']?.split(' ').first);
          _adminFaculty = data?['faculty'];
        });
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Hello, ${_adminFirstName ?? "Admin"}'),
        automaticallyImplyLeading: false, // No back arrow on dashboard
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Upcoming'),
            Tab(text: 'Ongoing'),
          ],
        ),
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: _sessionsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && _cachedSessions == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          
          if (snapshot.hasData) {
            if (snapshot.data!.snapshot.value != null) {
              _cachedSessions = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
            } else {
              _cachedSessions = {}; // Node is empty
            }
          }

          if (_cachedSessions == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildFilteredList('all'),
              _buildFilteredList('upcoming'),
              _buildFilteredList('ongoing'),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AddSessionScreen()));
        },
        backgroundColor: AppTheme.primaryPurple,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildFilteredList(String filter) {
    if (_cachedSessions!.isEmpty) return const Center(child: Text("No sessions found."));

    final now = DateTime.now().millisecondsSinceEpoch;

    List<MapEntry<dynamic, dynamic>> sessions = _cachedSessions!.entries.where((entry) {
      final session = entry.value as Map;
      
      // 1. Privacy Check: Only see sessions created by this admin
      if (session['adminID'] != _currentUserId) return false;

      // 2. Faculty Check: Only see sessions from admin's faculty
      if (session['faculty'] != _adminFaculty) return false;

      final int timestamp = session['timestamp'] ?? 0;
      final bool isLive = session['isLive'] ?? false;

      // 3. History Filter: Hide past sessions from dashboard tabs
      if (!isLive && timestamp < now) return false;

      if (filter == 'upcoming') {
        return timestamp >= now && !isLive;
      } else if (filter == 'ongoing') {
        return isLive;
      }
      return true;
    }).toList();

    if (sessions.isEmpty) return const Center(child: Text("No sessions found in this category."));

    // Sort: Newest scheduled first
    sessions.sort((a, b) => (b.value['timestamp'] as int).compareTo(a.value['timestamp'] as int));

    return ListView.builder(
      itemCount: sessions.length,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemBuilder: (context, index) {
        var session = sessions[index].value as Map;
        String sessionId = sessions[index].key;
        DateTime scheduledDate = DateTime.fromMillisecondsSinceEpoch(session['timestamp'] as int);
        
        // High-Fidelity Date Formatting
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
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 2,
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SessionDetailScreen(sessionId: sessionId, moduleName: session['moduleName']),
                ),
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      color: AppTheme.primaryPurple,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    session['moduleName'],
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    session['degree'] ?? 'N/A',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: AppTheme.primaryPurple, size: 20),
                            onPressed: () => _editSession(sessionId, session),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          const SizedBox(width: 15),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                            onPressed: () => _deleteSession(sessionId),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                      Text(
                        session['batch'] ?? 'N/A',
                        style: const TextStyle(
                          color: AppTheme.primaryPurple,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _editSession(String id, Map sessionData) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => AddSessionScreen(sessionId: id, sessionData: sessionData)));
  }

  void _deleteSession(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Session'),
        content: const Text('Are you sure you want to delete this session? This will also remove all questions.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              // Complete Cleanup: Metadata + Questions
              await FirebaseDatabase.instance.ref().child('sessions').child(id).remove();
              await FirebaseDatabase.instance.ref().child('questions').child(id).remove();
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

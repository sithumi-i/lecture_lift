import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lecture_lift/screens/session_detail_screen.dart';
import 'package:intl/intl.dart';
import 'package:lecture_lift/utils/theme.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _firstName;
  String? _userBatch;
  String? _userDegree;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  late Stream<DatabaseEvent> _sessionsStream;
  Map<dynamic, dynamic>? _cachedSessions;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _sessionsStream = FirebaseDatabase.instance.ref().child('sessions').onValue.asBroadcastStream();
    _loadUserData();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final snapshot = await FirebaseDatabase.instance.ref().child('users').child(user.uid).get();
      if (snapshot.exists) {
        final data = snapshot.value as Map?;
        setState(() {
          _firstName = data?['firstName'] ?? (data?['name']?.split(' ').first);
          _userBatch = data?['batch'];
          _userDegree = data?['degree'];
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Hello, ${_firstName ?? "Student"}'),
        automaticallyImplyLeading: false,
        actions: [IconButton(icon: const Icon(Icons.notifications_none), onPressed: () {})],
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search for lecture slots...',
                prefixIcon: const Icon(Icons.search),
                fillColor: Colors.grey[100],
                suffixIcon: _searchQuery.isNotEmpty 
                  ? IconButton(
                      icon: const Icon(Icons.clear), 
                      onPressed: () => _searchController.clear()
                    ) 
                  : null,
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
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
                    _cachedSessions = {};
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
          ),
        ],
      ),
    );
  }

  Widget _buildFilteredList(String filter) {
    final now = DateTime.now().millisecondsSinceEpoch;

    List<MapEntry<dynamic, dynamic>> sessions = _cachedSessions!.entries.where((entry) {
      final session = entry.value as Map;
      bool matchesUser = session['degree'] == _userDegree && session['batch'] == _userBatch;
      
      if (!matchesUser) return false;

      final int timestamp = session['timestamp'] ?? 0;
      final bool isLive = session['isLive'] ?? false;

      // HIDE PAST SESSIONS: Not live and scheduled time is in the past
      if (!isLive && timestamp < now) return false;

      // Category filtering
      if (filter == 'upcoming') {
        if (timestamp < now || isLive) return false;
      } else if (filter == 'ongoing') {
        if (!isLive) return false;
      }

      // Search query filtering
      if (_searchQuery.isNotEmpty) {
        String moduleName = (session['moduleName'] ?? "").toString().toLowerCase();
        String degree = (session['degree'] ?? "").toString().toLowerCase();
        return moduleName.contains(_searchQuery) || degree.contains(_searchQuery);
      }

      return true;
    }).toList();

    if (sessions.isEmpty) {
      return Center(
        child: Text(_searchQuery.isEmpty 
          ? 'No sessions found in this category.' 
          : 'No results found for "$_searchQuery"'),
      );
    }

    return ListView.builder(
      itemCount: sessions.length,
      padding: const EdgeInsets.only(bottom: 16),
      itemBuilder: (context, index) {
        var session = sessions[index].value as Map;
        String sessionId = sessions[index].key;
        bool isLive = session['isLive'] ?? false;
        DateTime scheduledDate = DateTime.fromMillisecondsSinceEpoch(session['timestamp'] as int);
        String formattedDate = DateFormat('EEEE, MMMM d').format(scheduledDate);
        int day = scheduledDate.day;
        String daySuffix = 'th';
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          color: AppTheme.primaryPurple,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (isLive) const PulseIcon(),
                    ],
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
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Text(
                      session['batch'] ?? 'N/A',
                      style: const TextStyle(
                        color: AppTheme.primaryPurple,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class PulseIcon extends StatefulWidget {
  const PulseIcon({super.key});

  @override
  State<PulseIcon> createState() => _PulseIconState();
}

class _PulseIconState extends State<PulseIcon> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: const Icon(Icons.circle, color: Colors.red, size: 12),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lecture_lift/utils/theme.dart';

class SessionDetailScreen extends StatefulWidget {
  final String sessionId;
  final String moduleName;

  const SessionDetailScreen({super.key, required this.sessionId, required this.moduleName});

  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen> {
  String? _userRole;
  String? _currentUserId;
  bool _isLoadingRole = true;

  @override
  void initState() {
    super.initState();
    _fetchUserInfo();
  }

  void _fetchUserInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _currentUserId = user.uid;
      final snapshot = await FirebaseDatabase.instance.ref().child('users').child(user.uid).child('role').get();
      if (mounted) {
        setState(() {
          _userRole = snapshot.value as String?;
          _isLoadingRole = false;
        });
      }
    }
  }

  void _endSession() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Session'),
        content: const Text('Are you sure you want to end this live session?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await FirebaseDatabase.instance
                  .ref()
                  .child('sessions')
                  .child(widget.sessionId)
                  .update({
                'isLive': false,
                'hasEnded': true, // NEW: Mark that this session was ended by admin
              });
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Session ended successfully')),
                );
              }
            },
            child: const Text('End Session', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseDatabase.instance.ref().child('sessions').child(widget.sessionId).onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        var sessionData = snapshot.data!.snapshot.value as Map;
        bool isLive = sessionData['isLive'] ?? false;
        bool hasEnded = sessionData['hasEnded'] ?? false; // Check the new flag

        return Scaffold(
          appBar: AppBar(
            title: Text(widget.moduleName),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Icon(
                  isLive ? Icons.live_tv : Icons.offline_bolt_outlined,
                  color: isLive ? Colors.red : Colors.white70,
                ),
              ),
            ],
          ),
          // Show questions ONLY if it is Live OR it was specifically marked as Ended (History)
          body: (isLive || hasEnded) ? _buildQuestionList(isLive) : _buildEmptyState(),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
          floatingActionButton: (isLive && !_isLoadingRole)
              ? (_userRole == 'student'
                  ? FloatingActionButton.extended(
                      onPressed: () => _showAskQuestionSheet(context),
                      label: const Text('Ask a Question'),
                      icon: const Icon(Icons.question_answer),
                    )
                  : _userRole == 'admin'
                      ? FloatingActionButton.extended(
                          onPressed: _endSession,
                          label: const Text('End Live Session'),
                          icon: const Icon(Icons.stop_circle),
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        )
                      : null)
              : null,
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.timer_outlined, size: 80, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            "The session has not been started yet.",
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionList(bool isLive) {
    return StreamBuilder(
      stream: FirebaseDatabase.instance
          .ref()
          .child('questions')
          .child(widget.sessionId)
          .onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return const Center(child: Text("No questions asked yet."));
        }

        Map<dynamic, dynamic> questionsMap = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
        List<MapEntry<dynamic, dynamic>> questions = questionsMap.entries.toList();
        questions.sort((a, b) => (b.value['timestamp'] as int).compareTo(a.value['timestamp'] as int));

        return ListView.builder(
          itemCount: questions.length,
          padding: const EdgeInsets.all(12),
          itemBuilder: (context, index) {
            var questionData = questions[index].value as Map;
            String questionId = questions[index].key;
            bool isMyQuestion = questionData['studentID'] == _currentUserId;
            bool isRead = questionData['isRead'] ?? false;
            
            final int questionTimestamp = questionData['timestamp'] ?? 0;
            final int now = DateTime.now().millisecondsSinceEpoch;
            bool isWithinEditWindow = (now - questionTimestamp) < 600000;

            return FutureBuilder<DataSnapshot>(
              future: FirebaseDatabase.instance.ref().child('users').child(questionData['studentID']).child('name').get(),
              builder: (context, nameSnapshot) {
                String displayName = isMyQuestion ? "You" : (nameSnapshot.data?.value as String? ?? "Loading...");

                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isRead ? Colors.grey.shade50 : Colors.white,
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
                  child: Opacity(
                    opacity: isRead ? 0.6 : 1.0,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isRead ? Icons.check_circle : Icons.help_outline,
                            color: isRead ? Colors.green : AppTheme.primaryPurple,
                            size: 40,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: TextStyle(
                                    color: isRead ? Colors.grey : AppTheme.primaryPurple,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  questionData['text'],
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.black87,
                                    decoration: isRead ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_userRole == 'admin' && isLive)
                            IconButton(
                              icon: Icon(
                                isRead ? Icons.check_circle : Icons.check_circle_outline,
                                color: isRead ? Colors.green : Colors.grey,
                              ),
                              onPressed: () {
                                FirebaseDatabase.instance
                                    .ref()
                                    .child('questions')
                                    .child(widget.sessionId)
                                    .child(questionId)
                                    .update({'isRead': !isRead});
                              },
                            ),
                          if (isMyQuestion && isLive)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isWithinEditWindow)
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 18, color: Colors.grey),
                                    onPressed: () => _showAskQuestionSheet(context, existingQuestion: questionData['text'], questionId: questionId),
                                  ),
                                IconButton(
                                  icon: const Icon(Icons.delete, size: 18, color: Colors.redAccent),
                                  onPressed: () => _deleteQuestion(questionId),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }
            );
          },
        );
      },
    );
  }

  void _deleteQuestion(String questionId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Question'),
        content: const Text('Are you sure you want to delete this question?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await FirebaseDatabase.instance
                  .ref()
                  .child('questions')
                  .child(widget.sessionId)
                  .child(questionId)
                  .remove();
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAskQuestionSheet(BuildContext context, {String? existingQuestion, String? questionId}) {
    final controller = TextEditingController(text: existingQuestion);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 16, right: 16, top: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(hintText: 'Type your question here...'),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (controller.text.isNotEmpty) {
                    DatabaseReference ref = FirebaseDatabase.instance
                        .ref()
                        .child('questions')
                        .child(widget.sessionId);
                    
                    if (questionId == null) {
                      // Add new
                      await ref.push().set({
                        'text': controller.text,
                        'timestamp': ServerValue.timestamp,
                        'studentID': _currentUserId,
                        'isRead': false, // Initialize as unread
                      });
                    } else {
                      // Update existing
                      await ref.child(questionId).update({
                        'text': controller.text,
                      });
                    }
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                child: Text(questionId == null ? 'Submit' : 'Update'),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

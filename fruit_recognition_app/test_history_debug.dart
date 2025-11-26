import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const HistoryDebugApp());
}

class HistoryDebugApp extends StatelessWidget {
  const HistoryDebugApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('History Debug')),
        body: const HistoryDebugScreen(),
      ),
    );
  }
}

class HistoryDebugScreen extends StatefulWidget {
  const HistoryDebugScreen({super.key});

  @override
  State<HistoryDebugScreen> createState() => _HistoryDebugScreenState();
}

class _HistoryDebugScreenState extends State<HistoryDebugScreen> {
  String _log = '';

  @override
  void initState() {
    super.initState();
    _runTests();
  }

  void _addLog(String message) {
    setState(() {
      _log += '$message\n';
    });
    print(message);
  }

  Future<void> _runTests() async {
    _addLog('🔍 Starting History Debug Tests...\n');

    // Test 1: Check Firebase Auth
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _addLog('❌ No user logged in!');
      return;
    }
    _addLog('✅ User logged in: ${user.uid}');
    _addLog('   Email: ${user.email}');

    // Test 2: Check Firestore connection
    try {
      final db = FirebaseFirestore.instance;
      _addLog('\n🔍 Testing Firestore connection...');
      
      // Test 3: Count all documents in history collection
      final allDocs = await db.collection('history').get();
      _addLog('✅ Total documents in history: ${allDocs.docs.length}');
      
      // Test 4: Count user's documents
      final userDocs = await db
          .collection('history')
          .where('userId', isEqualTo: user.uid)
          .get();
      _addLog('✅ User documents in history: ${userDocs.docs.length}');
      
      // Test 5: Show all user documents
      if (userDocs.docs.isNotEmpty) {
        _addLog('\n📄 User History Documents:');
        for (var doc in userDocs.docs) {
          final data = doc.data();
          _addLog('  - ID: ${doc.id}');
          _addLog('    Fruit: ${data['fruitType']} - ${data['variety']}');
          _addLog('    Confidence: ${data['confidence']}%');
          _addLog('    Timestamp: ${data['timestamp']}');
        }
      } else {
        _addLog('⚠️ No documents found for this user');
        
        // Check if there are any documents with different userId
        if (allDocs.docs.isNotEmpty) {
          _addLog('\n🔍 Found documents with different userIds:');
          for (var doc in allDocs.docs) {
            final data = doc.data();
            _addLog('  - Doc userId: ${data['userId']}');
            _addLog('    Current user: ${user.uid}');
            _addLog('    Match: ${data['userId'] == user.uid}');
          }
        }
      }
      
      // Test 6: Try to listen to stream
      _addLog('\n🔍 Testing real-time stream...');
      db.collection('history')
          .where('userId', isEqualTo: user.uid)
          .snapshots()
          .listen(
            (snapshot) {
              _addLog('✅ Stream update: ${snapshot.docs.length} documents');
            },
            onError: (error) {
              _addLog('❌ Stream error: $error');
            },
          );
      
    } catch (e, stack) {
      _addLog('❌ Error: $e');
      _addLog('Stack: $stack');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'History Debug Log',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _log.isEmpty ? 'Running tests...' : _log,
              style: const TextStyle(
                fontFamily: 'monospace',
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _log = '';
              });
              _runTests();
            },
            child: const Text('Run Tests Again'),
          ),
        ],
      ),
    );
  }
}

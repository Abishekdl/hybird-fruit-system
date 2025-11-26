// Quick test to verify history is working
// Run: flutter run -t verify_history.dart

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const VerifyHistoryApp());
}

class VerifyHistoryApp extends StatelessWidget {
  const VerifyHistoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Verify History')),
        body: const VerifyHistoryScreen(),
      ),
    );
  }
}

class VerifyHistoryScreen extends StatelessWidget {
  const VerifyHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    if (user == null) {
      return const Center(
        child: Text('Not logged in. Please login first.'),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('history')
          .where('userId', isEqualTo: user.uid)
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 60, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.green[100],
              child: Column(
                children: [
                  const Icon(Icons.check_circle, size: 60, color: Colors.green),
                  const SizedBox(height: 8),
                  const Text(
                    '✅ History Query Working!',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('Found ${docs.length} scans'),
                  Text('User ID: ${user.uid}'),
                ],
              ),
            ),
            Expanded(
              child: docs.isEmpty
                  ? const Center(
                      child: Text('No scans yet. Take a photo to create one!'),
                    )
                  : ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        return ListTile(
                          leading: Text(
                            data['fruitType'] == 'apple' ? '🍎' : '🍏',
                            style: const TextStyle(fontSize: 30),
                          ),
                          title: Text(data['variety'] ?? 'Unknown'),
                          subtitle: Text(
                            'Confidence: ${data['confidence']}%\n'
                            'Time: ${data['timestamp']?.toDate() ?? "Unknown"}',
                          ),
                          isThreeLine: true,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

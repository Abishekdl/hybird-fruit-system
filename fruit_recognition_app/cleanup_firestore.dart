// Cleanup script to delete all Firestore data
// Run: flutter run -t cleanup_firestore.dart

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const CleanupApp());
}

class CleanupApp extends StatelessWidget {
  const CleanupApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Firestore Cleanup'),
          backgroundColor: Colors.red,
        ),
        body: const CleanupScreen(),
      ),
    );
  }
}

class CleanupScreen extends StatefulWidget {
  const CleanupScreen({super.key});

  @override
  State<CleanupScreen> createState() => _CleanupScreenState();
}

class _CleanupScreenState extends State<CleanupScreen> {
  String _log = '';
  bool _isProcessing = false;

  void _addLog(String message) {
    setState(() {
      _log += '$message\n';
    });
    print(message);
  }

  Future<void> _deleteCollection(String collectionName) async {
    try {
      _addLog('\n🗑️ Deleting $collectionName collection...');
      
      final db = FirebaseFirestore.instance;
      final snapshot = await db.collection(collectionName).get();
      
      _addLog('   Found ${snapshot.docs.length} documents');
      
      if (snapshot.docs.isEmpty) {
        _addLog('   ✅ Collection is already empty');
        return;
      }
      
      // Delete in batches of 500 (Firestore limit)
      final batch = db.batch();
      int count = 0;
      
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
        count++;
        
        // Commit batch every 500 documents
        if (count % 500 == 0) {
          await batch.commit();
          _addLog('   Deleted $count documents...');
        }
      }
      
      // Commit remaining documents
      if (count % 500 != 0) {
        await batch.commit();
      }
      
      _addLog('   ✅ Deleted $count documents from $collectionName');
    } catch (e) {
      _addLog('   ❌ Error deleting $collectionName: $e');
    }
  }

  Future<void> _resetUserScans() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _addLog('\n⚠️ No user logged in, skipping user reset');
        return;
      }
      
      _addLog('\n🔄 Resetting user scan count...');
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'totalScans': 0,
        'lastScanAt': FieldValue.delete(),
      });
      
      _addLog('   ✅ Reset totalScans to 0 for user: ${user.uid}');
    } catch (e) {
      _addLog('   ❌ Error resetting user: $e');
    }
  }

  Future<void> _cleanupAll() async {
    if (_isProcessing) return;
    
    setState(() {
      _isProcessing = true;
      _log = '';
    });
    
    _addLog('🧹 Starting Firestore Cleanup...\n');
    
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _addLog('👤 Current User: ${user.email}');
      _addLog('   User ID: ${user.uid}\n');
    } else {
      _addLog('⚠️ Not logged in - will delete all data\n');
    }
    
    // Delete collections
    await _deleteCollection('history');
    await _deleteCollection('scans');
    await _deleteCollection('chats');
    
    // Reset user data
    await _resetUserScans();
    
    _addLog('\n✅ Cleanup Complete!');
    _addLog('\n📊 Summary:');
    _addLog('   - All history deleted');
    _addLog('   - All scans deleted');
    _addLog('   - All chats deleted');
    _addLog('   - User scan count reset to 0');
    _addLog('\n🔄 Restart your app to see changes');
    
    setState(() {
      _isProcessing = false;
    });
  }

  Future<void> _deleteUserDataOnly() async {
    if (_isProcessing) return;
    
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _addLog('❌ Please login first');
      return;
    }
    
    setState(() {
      _isProcessing = true;
      _log = '';
    });
    
    _addLog('🧹 Deleting data for current user only...\n');
    _addLog('👤 User: ${user.email}');
    _addLog('   User ID: ${user.uid}\n');
    
    try {
      final db = FirebaseFirestore.instance;
      
      // Delete user's history
      _addLog('🗑️ Deleting user history...');
      final historySnapshot = await db
          .collection('history')
          .where('userId', isEqualTo: user.uid)
          .get();
      
      for (var doc in historySnapshot.docs) {
        await doc.reference.delete();
      }
      _addLog('   ✅ Deleted ${historySnapshot.docs.length} history items');
      
      // Delete user's scans
      _addLog('🗑️ Deleting user scans...');
      final scansSnapshot = await db
          .collection('scans')
          .where('userId', isEqualTo: user.uid)
          .get();
      
      for (var doc in scansSnapshot.docs) {
        await doc.reference.delete();
      }
      _addLog('   ✅ Deleted ${scansSnapshot.docs.length} scans');
      
      // Delete user's chats
      _addLog('🗑️ Deleting user chats...');
      final chatsSnapshot = await db
          .collection('chats')
          .where('userId', isEqualTo: user.uid)
          .get();
      
      for (var doc in chatsSnapshot.docs) {
        await doc.reference.delete();
      }
      _addLog('   ✅ Deleted ${chatsSnapshot.docs.length} chats');
      
      // Reset user scan count
      await _resetUserScans();
      
      _addLog('\n✅ User data cleanup complete!');
      _addLog('🔄 Restart your app to see changes');
      
    } catch (e) {
      _addLog('❌ Error: $e');
    }
    
    setState(() {
      _isProcessing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '⚠️ Warning: This will delete data!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          
          ElevatedButton.icon(
            onPressed: _isProcessing ? null : _deleteUserDataOnly,
            icon: const Icon(Icons.person_remove),
            label: const Text('Delete My Data Only'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(16),
            ),
          ),
          const SizedBox(height: 12),
          
          ElevatedButton.icon(
            onPressed: _isProcessing ? null : _cleanupAll,
            icon: const Icon(Icons.delete_forever),
            label: const Text('Delete ALL Data (All Users)'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(16),
            ),
          ),
          const SizedBox(height: 20),
          
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                child: Text(
                  _log.isEmpty ? 'Click a button to start cleanup...' : _log,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

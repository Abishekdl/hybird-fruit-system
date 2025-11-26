import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Save user data
  Future<void> saveUser(String userId, Map<String, dynamic> userData) async {
    try {
      await _db.collection('users').doc(userId).set({
        ...userData,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Error saving user: $e');
      rethrow;
    }
  }

  // Get user data
  Future<DocumentSnapshot> getUser(String userId) async {
    try {
      return await _db.collection('users').doc(userId).get();
    } catch (e) {
      print('Error getting user: $e');
      rethrow;
    }
  }

  // Update user data
  Future<void> updateUser(String userId, Map<String, dynamic> updates) async {
    try {
      await _db.collection('users').doc(userId).update({
        ...updates,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating user: $e');
      rethrow;
    }
  }

  // Save scan history
  Future<String> saveScan(String userId, Map<String, dynamic> scanData) async {
    try {
      final docRef = await _db.collection('history').add({
        'userId': userId,
        'timestamp': FieldValue.serverTimestamp(),
        ...scanData,
      });
      
      // Update user's total scans
      await _db.collection('users').doc(userId).update({
        'totalScans': FieldValue.increment(1),
        'lastScanAt': FieldValue.serverTimestamp(),
      });
      
      return docRef.id;
    } catch (e) {
      print('Error saving scan: $e');
      rethrow;
    }
  }

  // Get scan history (sorted by timestamp, newest first)
  Stream<QuerySnapshot> getScanHistory(String userId, {int limit = 50}) {
    print('🔍 Getting scan history for user: $userId');
    return _db
        .collection('history')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots();
  }

  // Get single scan
  Future<DocumentSnapshot> getScan(String scanId) async {
    try {
      return await _db.collection('history').doc(scanId).get();
    } catch (e) {
      print('Error getting scan: $e');
      rethrow;
    }
  }

  // Update scan
  Future<void> updateScan(String scanId, Map<String, dynamic> updates) async {
    try {
      await _db.collection('history').doc(scanId).update({
        ...updates,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating scan: $e');
      rethrow;
    }
  }

  // Delete scan
  Future<void> deleteScan(String scanId, String userId) async {
    try {
      await _db.collection('history').doc(scanId).delete();
      
      // Decrement user's total scans
      await _db.collection('users').doc(userId).update({
        'totalScans': FieldValue.increment(-1),
      });
    } catch (e) {
      print('Error deleting scan: $e');
      rethrow;
    }
  }

  // Save chat message
  Future<String> saveChatMessage(
    String userId,
    String message,
    String response,
  ) async {
    try {
      final docRef = await _db.collection('chats').add({
        'userId': userId,
        'message': message,
        'response': response,
        'timestamp': FieldValue.serverTimestamp(),
      });
      return docRef.id;
    } catch (e) {
      print('Error saving chat message: $e');
      rethrow;
    }
  }

  // Get chat history
  Stream<QuerySnapshot> getChatHistory(String userId, {int limit = 100}) {
    return _db
        .collection('chats')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: false)
        .limit(limit)
        .snapshots();
  }

  // Clear chat history
  Future<void> clearChatHistory(String userId) async {
    try {
      final batch = _db.batch();
      final chats = await _db
          .collection('chats')
          .where('userId', isEqualTo: userId)
          .get();

      for (var doc in chats.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      print('Error clearing chat history: $e');
      rethrow;
    }
  }

  // Get user statistics
  Future<Map<String, dynamic>> getUserStats(String userId) async {
    try {
      final scans = await _db
          .collection('scans')
          .where('userId', isEqualTo: userId)
          .get();

      int totalScans = scans.docs.length;
      double avgConfidence = 0.0;

      if (totalScans > 0) {
        double totalConfidence = 0.0;
        for (var doc in scans.docs) {
          final data = doc.data();
          totalConfidence += (data['confidence'] ?? 0.0);
        }
        avgConfidence = totalConfidence / totalScans;
      }

      return {
        'totalScans': totalScans,
        'avgConfidence': avgConfidence,
        'grade': _calculateGrade(avgConfidence),
      };
    } catch (e) {
      print('Error getting user stats: $e');
      return {
        'totalScans': 0,
        'avgConfidence': 0.0,
        'grade': 'N/A',
      };
    }
  }

  // Calculate grade based on confidence
  String _calculateGrade(double confidence) {
    if (confidence >= 95) return 'A+';
    if (confidence >= 90) return 'A';
    if (confidence >= 85) return 'B+';
    if (confidence >= 80) return 'B';
    if (confidence >= 75) return 'C+';
    if (confidence >= 70) return 'C';
    return 'D';
  }

  // Save user preferences
  Future<void> savePreferences(
    String userId,
    Map<String, dynamic> preferences,
  ) async {
    try {
      await _db.collection('users').doc(userId).update({
        'preferences': preferences,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error saving preferences: $e');
      rethrow;
    }
  }

  // Get user preferences
  Future<Map<String, dynamic>?> getPreferences(String userId) async {
    try {
      final doc = await _db.collection('users').doc(userId).get();
      return doc.data()?['preferences'] as Map<String, dynamic>?;
    } catch (e) {
      print('Error getting preferences: $e');
      return null;
    }
  }
}

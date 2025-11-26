import 'package:cloud_firestore/cloud_firestore.dart';

class FruitDataService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Get fruit by ID
  Future<DocumentSnapshot?> getFruit(String fruitId) async {
    try {
      return await _db.collection('fruits').doc(fruitId).get();
    } catch (e) {
      print('Error getting fruit: $e');
      return null;
    }
  }

  // Get all fruits
  Future<QuerySnapshot> getAllFruits() async {
    try {
      return await _db.collection('fruits').get();
    } catch (e) {
      print('Error getting all fruits: $e');
      rethrow;
    }
  }

  // Get fruits by type (Apple, Banana, Grape, Mango)
  Future<QuerySnapshot> getFruitsByType(String type) async {
    try {
      return await _db
          .collection('fruits')
          .where('type', isEqualTo: type)
          .get();
    } catch (e) {
      print('Error getting fruits by type: $e');
      rethrow;
    }
  }

  // Get fruit varieties for comparison dropdown
  Future<List<Map<String, dynamic>>> getFruitVarietiesForComparison() async {
    try {
      final snapshot = await _db.collection('fruits').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'] ?? '',
          'type': data['type'] ?? '',
          'variety': data['variety'] ?? '',
          'description': data['description'] ?? '',
          'nutrition': data['nutrition'] ?? {},
        };
      }).toList();
    } catch (e) {
      print('Error getting fruit varieties: $e');
      return [];
    }
  }

  // Get nutrition data for a specific fruit
  Future<Map<String, dynamic>?> getNutritionData(String fruitId) async {
    try {
      final doc = await _db.collection('fruits').doc(fruitId).get();
      if (doc.exists) {
        return doc.data()?['nutrition'] as Map<String, dynamic>?;
      }
      return null;
    } catch (e) {
      print('Error getting nutrition data: $e');
      return null;
    }
  }

  // Search fruits by name
  Stream<QuerySnapshot> searchFruits(String searchTerm) {
    return _db
        .collection('fruits')
        .where('name', isGreaterThanOrEqualTo: searchTerm)
        .where('name', isLessThanOrEqualTo: '$searchTerm\uf8ff')
        .snapshots();
  }

  // Get fruit types (unique list)
  Future<List<String>> getFruitTypes() async {
    try {
      final snapshot = await _db.collection('fruits').get();
      final types = snapshot.docs
          .map((doc) => doc.data()['type'] as String?)
          .where((type) => type != null)
          .toSet()
          .toList();
      return types.cast<String>();
    } catch (e) {
      print('Error getting fruit types: $e');
      return [];
    }
  }

  // Compare two fruits
  Future<Map<String, dynamic>> compareFruits(
    String fruitId1,
    String fruitId2,
  ) async {
    try {
      final fruit1 = await getFruit(fruitId1);
      final fruit2 = await getFruit(fruitId2);

      if (fruit1 == null || fruit2 == null) {
        throw Exception('One or both fruits not found');
      }

      final data1 = fruit1.data() as Map<String, dynamic>;
      final data2 = fruit2.data() as Map<String, dynamic>;

      return {
        'fruit1': {
          'name': data1['name'],
          'variety': data1['variety'],
          'description': data1['description'],
          'nutrition': data1['nutrition'],
        },
        'fruit2': {
          'name': data2['name'],
          'variety': data2['variety'],
          'description': data2['description'],
          'nutrition': data2['nutrition'],
        },
      };
    } catch (e) {
      print('Error comparing fruits: $e');
      rethrow;
    }
  }

  // Get fruit recommendations based on type
  Future<List<Map<String, dynamic>>> getRecommendations(String type) async {
    try {
      final snapshot = await _db
          .collection('fruits')
          .where('type', isEqualTo: type)
          .limit(3)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'],
          'variety': data['variety'],
          'description': data['description'],
        };
      }).toList();
    } catch (e) {
      print('Error getting recommendations: $e');
      return [];
    }
  }
}

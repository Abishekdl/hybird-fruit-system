import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/detection_result.dart';
import '../services/api_service.dart';
import '../services/firestore_service.dart';

class DetectionProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final FirestoreService _firestoreService = FirestoreService();
  
  DetectionResponse? _currentDetection;
  bool _isLoading = false;
  String? _error;
  int _totalScans = 0;

  DetectionResponse? get currentDetection => _currentDetection;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get totalScans => _totalScans;

  // Load total scans from Firestore
  Future<void> loadTotalScans() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        
        if (userDoc.exists) {
          _totalScans = userDoc.data()?['totalScans'] ?? 0;
          notifyListeners();
        }
      }
    } catch (e) {
      print('Error loading total scans: $e');
    }
  }

  Future<void> detectFruit(File imageFile) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _currentDetection = await _apiService.detectFruit(imageFile);
      if (_currentDetection != null && _currentDetection!.success) {
        // Save to Firestore immediately
        await _saveDetectionToFirestore(_currentDetection!);
        // Update local count
        _totalScans++;
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveDetectionToFirestore(DetectionResponse detection) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Save each detected fruit to history
      for (var result in detection.results) {
        await _firestoreService.saveScan(user.uid, {
          'fruitType': result.fruitType,
          'variety': result.variety,
          'confidence': result.confidence,
          'detectionConfidence': result.detectionConfidence,
          'classificationConfidence': result.classificationConfidence,
          'isLowConfidence': result.isLowConfidence,
          'detectionMethod': 'YOLO + Swin',
          'totalDetected': detection.totalDetected,
          'processingTime': detection.processingTime,
        });
      }
    } catch (e) {
      print('Error saving detection to Firestore: $e');
    }
  }

  void clearDetection() {
    _currentDetection = null;
    _error = null;
    notifyListeners();
  }
}

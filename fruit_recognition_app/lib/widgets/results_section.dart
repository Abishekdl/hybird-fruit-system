import 'package:flutter/material.dart';
import 'dart:convert';
import '../models/detection_result.dart';
import '../services/fruit_data_service.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class ResultsSection extends StatefulWidget {
  final DetectionResponse detection;
  final VoidCallback onReset;

  const ResultsSection({
    super.key,
    required this.detection,
    required this.onReset,
  });

  @override
  State<ResultsSection> createState() => _ResultsSectionState();
}

class _ResultsSectionState extends State<ResultsSection> {
  final FruitDataService _fruitService = FruitDataService();
  Map<String, dynamic>? _nutritionData;
  bool _loadingNutrition = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _loadNutritionData();
    // History is now saved automatically in DetectionProvider
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _loadNutritionData() async {
    if (_disposed || !mounted || widget.detection.results.isEmpty) return;
    
    if (mounted && !_disposed) {
      setState(() => _loadingNutrition = true);
    }
    
    try {
      // Get the first detected fruit
      final firstResult = widget.detection.results.first;
      
      // Try multiple ID formats to find the fruit
      final possibleIds = _generatePossibleFruitIds(
        firstResult.fruitType,
        firstResult.variety,
      );
      
      Map<String, dynamic>? nutrition;
      
      // Try each possible ID format
      for (final fruitId in possibleIds) {
        print('Trying fruit ID: $fruitId');
        nutrition = await _fruitService.getNutritionData(fruitId);
        if (nutrition != null) {
          print('Found nutrition data with ID: $fruitId');
          break;
        }
      }
      
      if (nutrition == null) {
        print('No nutrition data found for: ${firstResult.fruitType} - ${firstResult.variety}');
        print('Tried IDs: $possibleIds');
      }
      
      if (mounted && !_disposed) {
        setState(() {
          _nutritionData = nutrition;
          _loadingNutrition = false;
        });
      }
    } catch (e) {
      print('Error loading nutrition: $e');
      if (mounted && !_disposed) {
        setState(() => _loadingNutrition = false);
      }
    }
  }

  Future<void> _saveToHistory() async {
    if (widget.detection.results.isEmpty) return;
    
    try {
      // Get current user ID (you'll need to import auth service)
      final authService = AuthService();
      final userId = authService.currentUser?.uid;
      
      if (userId == null) return;
      
      final firestoreService = FirestoreService();
      
      // Save each detected fruit to history
      for (var result in widget.detection.results) {
        await firestoreService.saveScan(userId, {
          'fruitType': result.fruitType,
          'variety': result.variety,
          'confidence': result.confidence,
          'detectionMethod': 'YOLO + Swin',
          'totalDetected': widget.detection.totalDetected,
        });
      }
    } catch (e) {
      print('Error saving to history: $e');
    }
  }

  List<String> _generatePossibleFruitIds(String fruitType, String variety) {
    // Generate multiple possible ID formats
    final type = fruitType.toLowerCase().trim();
    final var_ = variety.toLowerCase().trim();
    
    return [
      // Format 1: "apple_granny_smith"
      '${type.replaceAll(' ', '_')}_${var_.replaceAll(' ', '_')}',
      // Format 2: "apple-granny-smith"
      '${type.replaceAll(' ', '-')}-${var_.replaceAll(' ', '-')}',
      // Format 3: "apple_grannysmith" (no space in variety)
      '${type.replaceAll(' ', '_')}_${var_.replaceAll(' ', '')}',
      // Format 4: "applegranny_smith" (no space in type)
      '${type.replaceAll(' ', '')}${var_.replaceAll(' ', '_')}',
      // Format 5: Just variety with underscores
      var_.replaceAll(' ', '_'),
      // Format 6: Just variety with dashes
      var_.replaceAll(' ', '-'),
      // Format 7: Type only
      type.replaceAll(' ', '_'),
      // Format 8: Variety only (no spaces)
      var_.replaceAll(' ', '').toLowerCase(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Image display
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              base64Decode(widget.detection.image.split(',')[1]),
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(height: 16),
        
        // Stats Card
        _buildStats(),
        const SizedBox(height: 16),
        
        // Results list
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6C5CE7).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.check_circle_outline,
                      color: Color(0xFF6C5CE7),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Detection Results',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D3436),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              
              // Results items
              if (widget.detection.results.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDCB6E).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFFDCB6E).withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.search_off,
                        size: 48,
                        color: Color(0xFFFDCB6E),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No fruits detected',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D3436),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Try another image with clear fruit',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ...widget.detection.results.map((result) => _buildResultItem(result)),
            ],
          ),
        ),
        
        // Nutrition Data Section
        if (_nutritionData != null) ...[
          const SizedBox(height: 16),
          _buildNutritionSection(),
        ],
        
        if (_loadingNutrition) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Center(
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Loading nutrition data...'),
                ],
              ),
            ),
          ),
        ],
        
        const SizedBox(height: 16),
        
        // Reset button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: widget.onReset,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C5CE7),
              foregroundColor: Colors.white,
              elevation: 2,
              shadowColor: const Color(0xFF6C5CE7).withOpacity(0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.refresh, size: 22),
                SizedBox(width: 12),
                Text(
                  'Scan Another Fruit',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultItem(DetectionResult result) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF6C5CE7).withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C5CE7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  result.fruitType.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3436),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _getConfidenceColor(result.confidence).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${result.confidence.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _getConfidenceColor(result.confidence),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoRow(Icons.category_outlined, 'Variety', result.variety),
          const SizedBox(height: 12),
          
          // Confidence bar
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: result.confidence / 100,
              minHeight: 6,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(
                _getConfidenceColor(result.confidence),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence >= 80) return const Color(0xFF00B894);
    if (confidence >= 60) return const Color(0xFFFDCB6E);
    return const Color(0xFFD63031);
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[600],
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2D3436),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNutritionSection() {
    final per100g = _nutritionData!['per_100g'] as Map<String, dynamic>?;
    final perServing = _nutritionData!['per_serving'] as Map<String, dynamic>?;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C5CE7).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.restaurant_menu,
                  color: Color(0xFF6C5CE7),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Nutrition Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D3436),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          if (per100g != null) ...[
            Text(
              'Per 100g',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 12),
            _buildNutritionRow('Calories', '${per100g['calories']} kcal'),
            _buildNutritionRow('Carbohydrates', '${per100g['carbohydrates']}g'),
            _buildNutritionRow('Sugar', '${per100g['sugar']}g'),
            _buildNutritionRow('Fiber', '${per100g['fiber']}g'),
            _buildNutritionRow('Protein', '${per100g['protein']}g'),
            _buildNutritionRow('Fat', '${per100g['fat']}g'),
            _buildNutritionRow('Water Content', '${per100g['water_content']}'),
          ],
          
          if (perServing != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F9FA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF6C5CE7).withOpacity(0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Per Serving (${perServing['size_description']})',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D3436),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${perServing['calories']} kcal',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6C5CE7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNutritionRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D3436),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    final avgConfidence = widget.detection.results.isEmpty
        ? 0.0
        : widget.detection.results
                .map((r) => r.confidence)
                .reduce((a, b) => a + b) /
            widget.detection.results.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            Icons.check_circle_outline,
            widget.detection.totalDetected.toString(),
            'Detected',
            const Color(0xFF6C5CE7),
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.grey[300],
          ),
          _buildStatItem(
            Icons.timer_outlined,
            '${widget.detection.processingTime.toStringAsFixed(2)}s',
            'Time',
            const Color(0xFF00B894),
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.grey[300],
          ),
          _buildStatItem(
            Icons.analytics_outlined,
            '${avgConfidence.toStringAsFixed(0)}%',
            'Avg Score',
            const Color(0xFFFDCB6E),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

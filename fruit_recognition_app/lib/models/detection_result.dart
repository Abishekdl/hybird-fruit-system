class DetectionResult {
  final int index;
  final String fruitType;
  final String variety;
  final double confidence;
  final double detectionConfidence;
  final double classificationConfidence;
  final bool isLowConfidence;

  DetectionResult({
    required this.index,
    required this.fruitType,
    required this.variety,
    required this.confidence,
    required this.detectionConfidence,
    required this.classificationConfidence,
    required this.isLowConfidence,
  });

  factory DetectionResult.fromJson(Map<String, dynamic> json) {
    return DetectionResult(
      index: json['index'] ?? 0,
      fruitType: json['fruit_type'] ?? 'unknown',
      variety: json['variety'] ?? 'Unknown variety',
      confidence: (json['confidence'] ?? 0).toDouble(),
      detectionConfidence: (json['detection_confidence'] ?? 0).toDouble(),
      classificationConfidence: (json['classification_confidence'] ?? 0).toDouble(),
      isLowConfidence: json['is_low_confidence'] ?? false,
    );
  }
}

class DetectionResponse {
  final bool success;
  final String image;
  final List<DetectionResult> results;
  final int totalDetected;
  final double processingTime;

  DetectionResponse({
    required this.success,
    required this.image,
    required this.results,
    required this.totalDetected,
    required this.processingTime,
  });

  factory DetectionResponse.fromJson(Map<String, dynamic> json) {
    return DetectionResponse(
      success: json['success'] ?? false,
      image: json['image'] ?? '',
      results: (json['results'] as List?)
              ?.map((r) => DetectionResult.fromJson(r))
              .toList() ??
          [],
      totalDetected: json['total_detected'] ?? 0,
      processingTime: (json['processing_time'] ?? 0).toDouble(),
    );
  }
}

import 'dart:io';
import 'package:dio/dio.dart';
import '../models/detection_result.dart';

class ApiService {
  // Backend URL - Using Dev Tunnel for remote access
  static const String baseUrl = 'https://zhgkq02n-8000.inc1.devtunnels.ms';
  
  final Dio _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
    sendTimeout: const Duration(seconds: 60),
  ));

  // Detect fruits in image
  Future<DetectionResponse> detectFruit(File imageFile) async {
    try {
      String fileName = imageFile.path.split('/').last;
      FormData formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: fileName,
        ),
      });

      final response = await _dio.post('/api/detect', data: formData);
      return DetectionResponse.fromJson(response.data);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw Exception('Server is taking too long to respond. Please check if the server is running and try again.');
      } else if (e.type == DioExceptionType.connectionError) {
        throw Exception('Cannot connect to server. Please check your internet connection and verify the server is running.');
      }
      throw Exception('Failed to detect fruit: ${e.message}');
    } catch (e) {
      throw Exception('Failed to detect fruit: $e');
    }
  }

  // Send chat message
  Future<Map<String, dynamic>> sendChatMessage(String message) async {
    try {
      final response = await _dio.post(
        '/api/chat',
        data: {'message': message},
      );
      return response.data;
    } catch (e) {
      throw Exception('Failed to send message: $e');
    }
  }

  // Health check
  Future<Map<String, dynamic>> healthCheck() async {
    try {
      final response = await _dio.get('/api/health');
      return response.data;
    } catch (e) {
      throw Exception('Failed to check health: $e');
    }
  }

  // Clear context
  Future<void> clearContext() async {
    try {
      await _dio.post('/api/clear_context');
    } catch (e) {
      throw Exception('Failed to clear context: $e');
    }
  }
}

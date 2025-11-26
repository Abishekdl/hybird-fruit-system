import 'package:dio/dio.dart';

/// Quick test script to verify server connection
/// Run with: dart run test_server_connection.dart
void main() async {
  final dio = Dio(BaseOptions(
    baseUrl: 'https://zhgkq02n-8000.inc1.devtunnels.ms',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  print('🔍 Testing FruitAI Server Connection...\n');
  print('Server: https://zhgkq02n-8000.inc1.devtunnels.ms\n');

  // Test 1: Health Check
  print('Test 1: Health Check');
  print('─' * 50);
  try {
    final response = await dio.get('/api/health');
    print('✅ Status: ${response.statusCode}');
    print('✅ Response: ${response.data}');
    print('✅ Health check passed!\n');
  } catch (e) {
    print('❌ Health check failed: $e\n');
  }

  // Test 2: Chat Endpoint
  print('Test 2: Chat Endpoint');
  print('─' * 50);
  try {
    final response = await dio.post(
      '/api/chat',
      data: {'message': 'Hello, tell me about apples'},
    );
    print('✅ Status: ${response.statusCode}');
    print('✅ Response: ${response.data}');
    print('✅ Chat endpoint working!\n');
  } catch (e) {
    print('❌ Chat test failed: $e\n');
  }

  print('─' * 50);
  print('Testing complete!');
  print('\nNote: Detection endpoint requires image upload,');
  print('test it from the app by taking a photo.');
}

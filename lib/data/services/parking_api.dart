import 'dart:convert';
import 'package:http/http.dart' as http;

class ParkingApi {
  // For Android Emulator: use 10.0.2.2
  // For iOS Simulator: use localhost
  // For Physical Device: use your computer's IP address (e.g., 192.168.1.x)
  static const String baseUrl = 'http://10.0.2.2:5000/api';

  /// Search for parking spaces by area/location
  /// Endpoint: GET /api/parking/search?area=...
  static Future<Map<String, dynamic>> searchParking({
    required String area,
    String? date,
    String? fromTime,
    String? toTime,
  }) async {
    try {
      // Build query parameters
      final queryParams = {
        'area': area,
        if (date != null) 'date': date,
        if (fromTime != null) 'fromTime': fromTime,
        if (toTime != null) 'toTime': toTime,
      };

      final uri = Uri.parse(
        '$baseUrl/parking/search',
      ).replace(queryParameters: queryParams);

      print('🔵 Search parking request to: $uri');

      final res = await http.get(uri);

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return {
          'success': true,
          'data': data['data'] ?? [],
          'count': data['count'] ?? 0,
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to search parking',
        'data': [],
      };
    } catch (e) {
      print('❌ Search parking error: $e');
      return {'success': false, 'message': 'Connection error: $e', 'data': []};
    }
  }

  /// Get all active parking spaces
  /// Endpoint: GET /api/parking
  static Future<Map<String, dynamic>> getAllParking() async {
    try {
      final uri = Uri.parse('$baseUrl/parking');

      print('🔵 Get all parking request to: $uri');

      final res = await http.get(uri);

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return {
          'success': true,
          'data': data['data'] ?? [],
          'count': data['count'] ?? 0,
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to fetch parking',
        'data': [],
      };
    } catch (e) {
      print('❌ Get all parking error: $e');
      return {'success': false, 'message': 'Connection error: $e', 'data': []};
    }
  }

  /// Get parking details by ID
  /// Endpoint: GET /api/parking/:parkingId
  static Future<Map<String, dynamic>> getParkingById(int parkingId) async {
    try {
      final uri = Uri.parse('$baseUrl/parking/$parkingId');

      print('🔵 Get parking by ID request to: $uri');

      final res = await http.get(uri);

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return {'success': true, 'data': data['data']};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to fetch parking details',
      };
    } catch (e) {
      print('❌ Get parking by ID error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  /// Check availability of a parking space
  /// Endpoint: POST /api/parking/check-availability
  static Future<Map<String, dynamic>> checkAvailability(int parkingId) async {
    try {
      final uri = Uri.parse('$baseUrl/parking/check-availability');

      print('🔵 Check availability request to: $uri');

      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'parking_id': parkingId}),
      );

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return {
          'success': true,
          'available': data['available'] ?? false,
          'availableSlots': data['availableSlots'] ?? 0,
          'message': data['message'] ?? '',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to check availability',
      };
    } catch (e) {
      print('❌ Check availability error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Map<String, dynamic> _tryDecode(String body) {
    try {
      if (body.isEmpty) return {};
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'value': decoded};
    } catch (e) {
      return {'raw': body};
    }
  }
}

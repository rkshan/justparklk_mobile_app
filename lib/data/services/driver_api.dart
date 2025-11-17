import 'dart:convert';
import 'package:http/http.dart' as http;

class DriverApi {
  // Base URL for Android emulator - 10.0.2.2 is the special alias to localhost
  static const String baseUrl = 'http://10.0.2.2:5000/api/driver';

  /// Gets all bookings for the authenticated driver
  /// GET /api/driver/bookings
  /// Requires authentication token and driver role
  /// Returns active bookings and booking history
  static Future<Map<String, dynamic>> getDriverBookings({
    required String token,
  }) async {
    try {
      print('📋 Fetching driver bookings...');

      final response = await http.get(
        Uri.parse('$baseUrl/bookings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        print('✅ Driver bookings fetched successfully');
        print('Active bookings: ${(data['activeBookings'] as List).length}');
        print('Booking history: ${(data['bookingHistory'] as List).length}');

        return {
          'success': true,
          'activeBookings': data['activeBookings'] as List<dynamic>,
          'bookingHistory': data['bookingHistory'] as List<dynamic>,
        };
      } else if (response.statusCode == 401) {
        print('❌ Unauthorized - invalid or missing token');
        return {
          'success': false,
          'message': 'Please login to view your bookings',
          'requiresAuth': true,
          'activeBookings': [],
          'bookingHistory': [],
        };
      } else if (response.statusCode == 403) {
        print('❌ Forbidden - not a driver account');
        return {
          'success': false,
          'message': 'This feature is only available for drivers',
          'activeBookings': [],
          'bookingHistory': [],
        };
      } else {
        print('❌ Failed to fetch driver bookings: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch bookings',
          'activeBookings': [],
          'bookingHistory': [],
        };
      }
    } catch (e) {
      print('❌ Exception fetching driver bookings: $e');
      return {
        'success': false,
        'message': 'Connection error: Unable to fetch bookings',
        'activeBookings': [],
        'bookingHistory': [],
      };
    }
  }

  /// Gets driver dashboard statistics
  /// GET /api/driver/stats
  /// Requires authentication token and driver role
  /// Returns total bookings, active bookings, completed bookings, and total spent
  static Future<Map<String, dynamic>> getDriverStats({
    required String token,
  }) async {
    try {
      print('📊 Fetching driver statistics...');

      final response = await http.get(
        Uri.parse('$baseUrl/stats'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        print('✅ Driver stats fetched successfully');
        final stats = data['stats'] as Map<String, dynamic>;
        print('Total bookings: ${stats['totalBookings']}');
        print('Active bookings: ${stats['activeBookings']}');
        print('Completed bookings: ${stats['completedBookings']}');
        print('Total spent: Rs. ${stats['totalSpent']}');

        return {'success': true, 'stats': stats};
      } else if (response.statusCode == 401) {
        print('❌ Unauthorized - invalid or missing token');
        return {
          'success': false,
          'message': 'Please login to view statistics',
          'requiresAuth': true,
        };
      } else if (response.statusCode == 403) {
        print('❌ Forbidden - not a driver account');
        return {
          'success': false,
          'message': 'This feature is only available for drivers',
        };
      } else {
        print('❌ Failed to fetch driver stats: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch statistics',
        };
      }
    } catch (e) {
      print('❌ Exception fetching driver stats: $e');
      return {
        'success': false,
        'message': 'Connection error: Unable to fetch statistics',
      };
    }
  }

  /// Helper method to check if user is authenticated
  static bool isAuthenticated(String? token) {
    return token != null && token.isNotEmpty;
  }
}

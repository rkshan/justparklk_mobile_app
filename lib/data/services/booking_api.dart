import 'dart:convert';
import 'package:http/http.dart' as http;

class BookingApi {
  // Base URL for Android emulator - 10.0.2.2 is the special alias to localhost
  static const String baseUrl = 'http://10.0.2.2:5000/api/booking';

  /// Creates a new booking
  /// POST /api/booking/create
  /// Requires authentication token
  static Future<Map<String, dynamic>> createBooking({
    required int driverId,
    required int parkingId,
    required int slotNumber,
    required String date,
    required String startTime,
    required String endTime,
    required double totalPrice,
    String? token,
  }) async {
    try {
      print('📝 Creating booking...');
      print('Driver ID: $driverId');
      print('Parking ID: $parkingId');
      print('Slot Number: $slotNumber');
      print('Date: $date');
      print('Time: $startTime - $endTime');
      print('Total Price: Rs. $totalPrice');

      final headers = {'Content-Type': 'application/json'};

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.post(
        Uri.parse('$baseUrl/create'),
        headers: headers,
        body: jsonEncode({
          'driver_id': driverId,
          'parking_id': parkingId,
          'slot_number': slotNumber,
          'date': date,
          'start_time': startTime,
          'end_time': endTime,
          'total_price': totalPrice,
        }),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ Booking created successfully');
        return {
          'success': true,
          'bookingId': data['bookingId'],
          'message': data['message'] ?? 'Booking created successfully',
        };
      } else {
        print('❌ Booking creation failed: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to create booking',
        };
      }
    } catch (e) {
      print('❌ Exception creating booking: $e');
      return {'success': false, 'message': 'Error creating booking: $e'};
    }
  }

  /// Gets booking details by booking ID
  /// GET /api/booking/:bookingId
  /// Requires authentication token
  static Future<Map<String, dynamic>> getBooking({
    required String bookingId,
    String? token,
  }) async {
    try {
      print('🔍 Fetching booking details for ID: $bookingId');

      final headers = <String, String>{'Content-Type': 'application/json'};

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(
        Uri.parse('$baseUrl/$bookingId'),
        headers: headers,
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        print('✅ Booking details fetched successfully');
        return {'success': true, 'data': data['data']};
      } else {
        print('❌ Failed to fetch booking: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch booking',
        };
      }
    } catch (e) {
      print('❌ Exception fetching booking: $e');
      return {'success': false, 'message': 'Error fetching booking: $e'};
    }
  }

  /// Gets all bookings for a user
  /// GET /api/booking/user/:userId
  /// Requires authentication token
  static Future<Map<String, dynamic>> getUserBookings({
    required int userId,
    String? token,
  }) async {
    try {
      print('📋 Fetching bookings for user ID: $userId');

      final headers = <String, String>{'Content-Type': 'application/json'};

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(
        Uri.parse('$baseUrl/user/$userId'),
        headers: headers,
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        print('✅ User bookings fetched successfully');
        return {
          'success': true,
          'data': data['data'] as List<dynamic>,
          'count': data['count'],
        };
      } else {
        print('❌ Failed to fetch user bookings: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch bookings',
          'data': [],
        };
      }
    } catch (e) {
      print('❌ Exception fetching user bookings: $e');
      return {
        'success': false,
        'message': 'Error fetching bookings: $e',
        'data': [],
      };
    }
  }

  /// Updates booking status
  /// PATCH /api/booking/:bookingId/status
  /// Requires authentication token
  static Future<Map<String, dynamic>> updateBookingStatus({
    required String bookingId,
    required String status, // 'pending', 'confirmed', 'cancelled', 'completed'
    String? token,
  }) async {
    try {
      print('🔄 Updating booking $bookingId status to: $status');

      final headers = {'Content-Type': 'application/json'};

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.patch(
        Uri.parse('$baseUrl/$bookingId/status'),
        headers: headers,
        body: jsonEncode({'status': status}),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        print('✅ Booking status updated successfully');
        return {
          'success': true,
          'message': data['message'] ?? 'Status updated successfully',
        };
      } else {
        print('❌ Failed to update status: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to update status',
        };
      }
    } catch (e) {
      print('❌ Exception updating booking status: $e');
      return {'success': false, 'message': 'Error updating status: $e'};
    }
  }

  /// Cancels a booking
  /// PATCH /api/booking/:bookingId/cancel
  /// Requires authentication token and driver role
  static Future<Map<String, dynamic>> cancelBooking({
    required String bookingId,
    String? token,
  }) async {
    try {
      print('❌ Cancelling booking: $bookingId');

      final headers = {'Content-Type': 'application/json'};

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.patch(
        Uri.parse('$baseUrl/$bookingId/cancel'),
        headers: headers,
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        print('✅ Booking cancelled successfully');
        return {
          'success': true,
          'message': data['message'] ?? 'Booking cancelled successfully',
        };
      } else {
        print('❌ Failed to cancel booking: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to cancel booking',
        };
      }
    } catch (e) {
      print('❌ Exception cancelling booking: $e');
      return {'success': false, 'message': 'Error cancelling booking: $e'};
    }
  }

  /// Extends a booking by adding hours
  /// PATCH /api/booking/:bookingId/extend
  /// Requires authentication token and driver role
  static Future<Map<String, dynamic>> extendBooking({
    required String bookingId,
    required int additionalHours,
    String? token,
  }) async {
    try {
      print('⏰ Extending booking $bookingId by $additionalHours hours');

      final headers = {'Content-Type': 'application/json'};

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.patch(
        Uri.parse('$baseUrl/$bookingId/extend'),
        headers: headers,
        body: jsonEncode({'additionalHours': additionalHours}),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        print('✅ Booking extended successfully');
        return {
          'success': true,
          'message': data['message'] ?? 'Booking extended successfully',
          'data': data['data'],
        };
      } else {
        print('❌ Failed to extend booking: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to extend booking',
        };
      }
    } catch (e) {
      print('❌ Exception extending booking: $e');
      return {'success': false, 'message': 'Error extending booking: $e'};
    }
  }
}

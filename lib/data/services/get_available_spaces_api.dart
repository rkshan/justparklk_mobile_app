import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_api.dart';

/// API Service for getting available parking spaces from the backend
///
/// This service communicates with:
/// - parkingcontroller.js: for parking search, details, and availability
/// - spotmanagmentcontroller.js: for spot management, slot status, and bookings
class GetAvailableSpacesApi {
  // Base URL - matches the backend server
  static const String baseUrl = 'http://10.0.2.2:5000/api';

  // ============================================================================
  // PARKING CONTROLLER METHODS (from parkingcontroller.js)
  // ============================================================================

  /// Search for available parking spaces in a specific area
  ///
  /// Endpoint: GET /api/parking/search?area=...&date=...&fromTime=...&toTime=...
  /// No authentication required
  ///
  /// Returns list of active parking spots with available slots
  static Future<Map<String, dynamic>> searchParking({
    required String area,
    String? date,
    String? fromTime,
    String? toTime,
  }) async {
    try {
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

      if (res.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'], // Array of parking spots
          'count': data['count'],
          'searchParams': data['searchParams'],
        };
      }

      if (res.statusCode == 400) {
        return {
          'success': false,
          'message': data['message'] ?? 'Invalid search parameters',
        };
      }

      return {
        'success': false,
        'message':
            data['message'] ??
            res.reasonPhrase ??
            'Failed to search parking spaces',
      };
    } catch (e) {
      print('❌ Search parking error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  /// Get all active parking spaces
  ///
  /// Endpoint: GET /api/parking/all
  /// No authentication required
  static Future<Map<String, dynamic>> getAllParking() async {
    try {
      final uri = Uri.parse('$baseUrl/parking/all');

      print('🔵 Get all parking request to: $uri');

      final res = await http.get(uri);

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      if (res.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data'], 'count': data['count']};
      }

      return {
        'success': false,
        'message':
            data['message'] ??
            res.reasonPhrase ??
            'Failed to fetch parking spaces',
      };
    } catch (e) {
      print('❌ Get all parking error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  /// Get a specific parking spot by ID
  ///
  /// Endpoint: GET /api/parking/:parkingId
  /// No authentication required
  ///
  /// Returns parking details including:
  /// - id, title, location, latitude, longitude
  /// - available_slots, total_slots, price_per_hour
  /// - contact_name, contact_number, status
  static Future<Map<String, dynamic>> getParkingById({
    required String parkingId,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/parking/$parkingId');

      print('🔵 Get parking by ID request to: $uri');
      print('🔵 Parking ID: $parkingId');

      final res = await http.get(uri);

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      if (res.statusCode == 200 && data['success'] == true) {
        print('✅ Parking data fetched successfully');
        print('📊 Parking ID: ${data['data']['id']}');
        print('📊 Title: ${data['data']['title']}');
        print('📊 Location: ${data['data']['location']}');
        print('📊 Total Slots: ${data['data']['total_slots']}');
        print('📊 Available Slots: ${data['data']['available_slots']}');
        print('📊 Price/Hour: ${data['data']['price_per_hour']}');

        return {
          'success': true,
          'data': data['data'], // Parking spot details
        };
      }

      if (res.statusCode == 404) {
        print('❌ Parking not found (404)');
        return {
          'success': false,
          'message':
              data['message'] ?? 'Parking space not found or not available',
        };
      }

      if (res.statusCode == 400) {
        print('❌ Invalid parking ID (400)');
        return {
          'success': false,
          'message': data['message'] ?? 'Invalid parking ID',
        };
      }

      print('❌ Failed with status: ${res.statusCode}');
      return {
        'success': false,
        'message':
            data['message'] ??
            res.reasonPhrase ??
            'Failed to fetch parking details',
      };
    } catch (e) {
      print('❌ Get parking by ID error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  /// Check availability of a parking spot
  ///
  /// Endpoint: POST /api/parking/check-availability
  /// No authentication required
  static Future<Map<String, dynamic>> checkAvailability({
    required String parkingId,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/parking/check-availability');
      final body = jsonEncode({'parking_id': parkingId});

      print('🔵 Check availability request to: $uri');
      print('🔵 Request body: $body');

      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      if (res.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'available': data['available'],
          'availableSlots': data['availableSlots'],
          'message': data['message'],
        };
      }

      if (res.statusCode == 404) {
        return {
          'success': false,
          'message':
              data['message'] ?? 'Parking space not found or not available',
        };
      }

      if (res.statusCode == 400) {
        return {
          'success': false,
          'message': data['message'] ?? 'Invalid parking ID',
        };
      }

      return {
        'success': false,
        'message':
            data['message'] ??
            res.reasonPhrase ??
            'Failed to check availability',
      };
    } catch (e) {
      print('❌ Check availability error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // ============================================================================
  // SPOT MANAGEMENT CONTROLLER METHODS (from spotmanagmentcontroller.js)
  // ============================================================================

  /// Get spot management data for a specific parking spot
  ///
  /// Endpoint: GET /api/landowner/parking/spot-management/:parkingId
  /// Requires authentication token
  ///
  /// Returns:
  /// - parkingDetails: {id, title, location, totalSlots, availableSlots, occupiedSlots}
  /// - spots: Array of individual slot data with status
  /// - todayBookings: Array of bookings for today
  static Future<Map<String, dynamic>> getSpotManagement({
    required String parkingId,
  }) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/landowner/parking/spot-management/$parkingId',
      );

      print('🔵 Get spot management request to: $uri');
      print('🔵 Parking ID: $parkingId');
      print('🔵 Auth headers: ${AuthApi.getAuthHeaders()}');

      final res = await http.get(uri, headers: AuthApi.getAuthHeaders());

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      if (res.statusCode == 200 && data['success'] == true) {
        print('✅ Spot management data fetched successfully');
        print('📊 Parking Details: ${data['parkingDetails']}');
        print('📊 Number of spots: ${data['spots']?.length ?? 0}');
        print('📊 Today\'s bookings: ${data['todayBookings']?.length ?? 0}');

        if (data['spots'] != null && data['spots'].isNotEmpty) {
          print('📍 Sample spot data: ${data['spots'][0]}');
        }

        return {
          'success': true,
          'parkingDetails': data['parkingDetails'],
          'spots':
              data['spots'], // Array of {id, status, location, timeSlot, customer}
          'todayBookings': data['todayBookings'] ?? [],
        };
      }

      if (res.statusCode == 404) {
        print('❌ Spot management failed: Parking spot not found (404)');
        return {
          'success': false,
          'message': data['message'] ?? 'Parking spot not found',
        };
      }

      if (res.statusCode == 401) {
        print('⚠️ Spot management failed: Unauthorized (401) - Auth required');
        return {
          'success': false,
          'message': 'Unauthorized. Please login again.',
          'requiresAuth': true,
        };
      }

      print('❌ Spot management failed with status: ${res.statusCode}');
      return {
        'success': false,
        'message':
            data['message'] ??
            res.reasonPhrase ??
            'Failed to fetch spot management data',
      };
    } catch (e) {
      print('❌ Get spot management error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  /// Get available spaces for a specific parking spot
  ///
  /// Uses parkingcontroller.js getParkingById endpoint
  /// Returns simplified data with total slots and available/occupied counts
  static Future<Map<String, dynamic>> getAvailableSpaces({
    required String parkingId,
  }) async {
    try {
      print('🔍 Getting available spaces for parking ID: $parkingId');

      // Use getParkingById from parkingcontroller.js (no auth required)
      final result = await getParkingById(parkingId: parkingId);

      if (!result['success']) {
        print('❌ Failed to get parking data');
        return result;
      }

      print('✅ Processing parking data...');
      final parkingData = result['data'] as Map<String, dynamic>;

      final parkingSpotId = parkingData['id'].toString();
      final parkingSpotName = parkingData['title'] ?? 'Unknown Parking';
      final totalSlots = parkingData['total_slots'] ?? 0;
      final availableSlots = parkingData['available_slots'] ?? 0;
      final occupiedSlots = totalSlots - availableSlots;

      print('📊 Parking ID: $parkingSpotId');
      print('📊 Parking Name: $parkingSpotName');
      print('📊 Total Slots: $totalSlots');
      print('📊 Available Slots: $availableSlots');
      print('📊 Occupied Slots: $occupiedSlots');

      // Since parkingcontroller.js doesn't return specific slot statuses,
      // we'll mark the last N slots as occupied for visual representation
      final bookedSpaceNumbers = <int>[];
      for (int i = totalSlots - occupiedSlots + 1; i <= totalSlots; i++) {
        bookedSpaceNumbers.add(i);
      }

      print('✅ Processing complete!');
      print('� Booked spaces (visual representation): $bookedSpaceNumbers');

      return {
        'success': true,
        'parkingSpotId': parkingSpotId,
        'parkingSpotName': parkingSpotName,
        'totalSpaces': totalSlots,
        'availableSlots': availableSlots,
        'occupiedSlots': occupiedSlots,
        'bookedSpaceNumbers': bookedSpaceNumbers,
        'availableSpaceNumbers': List.generate(
          availableSlots,
          (index) => index + 1,
        ),
      };
    } catch (e) {
      print('❌ Get available spaces error: $e');
      return {'success': false, 'message': 'Error processing spaces data: $e'};
    }
  }

  /// Update spot status (Available, Booked, Closed)
  ///
  /// Endpoint: POST/PUT /api/landowner/parking/spot-status
  /// Requires authentication token
  static Future<Map<String, dynamic>> updateSpotStatus({
    required String parkingId,
    required String slotId,
    required String status, // "Available", "Booked", or "Closed"
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/landowner/parking/spot-status');
      final body = jsonEncode({
        'parkingId': parkingId,
        'slotId': slotId,
        'status': status,
      });

      print('🔵 Update spot status request to: $uri');
      print('🔵 Request body: $body');

      final res = await http.post(
        uri,
        headers: AuthApi.getAuthHeaders(),
        body: body,
      );

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      if (res.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Spot status updated successfully',
        };
      }

      if (res.statusCode == 400) {
        return {
          'success': false,
          'message': data['message'] ?? 'Invalid request',
        };
      }

      if (res.statusCode == 404) {
        return {
          'success': false,
          'message':
              data['message'] ?? 'Parking spot not found or access denied',
        };
      }

      return {
        'success': false,
        'message':
            data['message'] ??
            res.reasonPhrase ??
            'Failed to update spot status',
      };
    } catch (e) {
      print('❌ Update spot status error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  /// Get revenue analytics for landowner
  ///
  /// Endpoint: GET /api/landowner/revenue-analytics?timeframe=30
  /// Requires authentication token
  static Future<Map<String, dynamic>> getRevenueAnalytics({
    int timeframeDays = 30,
  }) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/landowner/revenue-analytics?timeframe=$timeframeDays',
      );

      print('🔵 Get revenue analytics request to: $uri');

      final res = await http.get(uri, headers: AuthApi.getAuthHeaders());

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      if (res.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'analytics': data['analytics']};
      }

      return {
        'success': false,
        'message':
            data['message'] ??
            res.reasonPhrase ??
            'Failed to fetch revenue analytics',
      };
    } catch (e) {
      print('❌ Get revenue analytics error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  /// Helper method to decode JSON response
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

// ============================================================================
// FIREBASE IMPLEMENTATION (KEPT AS REFERENCE - NOT USED)
// ============================================================================
/*
import 'package:cloud_firestore/cloud_firestore.dart';

/// Old Firebase-based implementation
/// This code is kept for reference but is no longer used
class FirebaseAvailableSpacesService {
  /// Get a stream of reserved space numbers from Firestore
  static Stream<Set<int>> reservedSpacesStream(String parkingSpotId) {
    return FirebaseFirestore.instance
        .collection('bookings')
        .where('parkingSpotId', isEqualTo: parkingSpotId)
        .snapshots()
        .map((snapshot) {
          final reserved = snapshot.docs
              .where((doc) => doc.data()['status'] == 'reserved')
              .map((doc) => (doc.data()['spaceNumber'] ?? 0) as int)
              .toSet();
          return reserved;
        });
  }

  /// Get reserved spaces as a Future (one-time fetch)
  static Future<Set<int>> getReservedSpaces(String parkingSpotId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('bookings')
        .where('parkingSpotId', isEqualTo: parkingSpotId)
        .where('status', isEqualTo: 'reserved')
        .get();

    return snapshot.docs
        .map((doc) => (doc.data()['spaceNumber'] ?? 0) as int)
        .toSet();
  }

  /// Create a booking in Firebase
  static Future<void> createBooking({
    required String parkingSpotId,
    required int spaceNumber,
    required String userId,
    required Map<String, dynamic> bookingData,
  }) async {
    await FirebaseFirestore.instance.collection('bookings').add({
      'parkingSpotId': parkingSpotId,
      'spaceNumber': spaceNumber,
      'userId': userId,
      'status': 'reserved',
      'createdAt': FieldValue.serverTimestamp(),
      ...bookingData,
    });
  }

  /// Update booking status
  static Future<void> updateBookingStatus({
    required String bookingId,
    required String status,
  }) async {
    await FirebaseFirestore.instance
        .collection('bookings')
        .doc(bookingId)
        .update({
          'status': status,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }
}
*/

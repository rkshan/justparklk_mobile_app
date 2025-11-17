import 'dart:convert';
import 'package:http/http.dart' as http;

/// IoT API Service for real-time parking slot status management
/// Connects to backend iotcontroller.js endpoints
class IotApi {
  // Base URL for Android emulator (10.0.2.2 maps to host machine's localhost)
  static const String _baseUrl = 'http://10.0.2.2:5000/api';

  /// Gets current status of all slots for a parking spot
  ///
  /// Endpoint: GET /slots/status/:parkingId
  ///
  /// Returns:
  /// ```json
  /// {
  ///   "success": true,
  ///   "data": {
  ///     "id": 1,
  ///     "title": "City Mall Parking",
  ///     "location": "Colombo 03",
  ///     "total_slots": 50,
  ///     "available_slots": 30,
  ///     "occupied_slots": 20
  ///   }
  /// }
  /// ```
  static Future<Map<String, dynamic>> getSlotStatus({
    required String parkingId,
  }) async {
    try {
      print('📡 IoT API: Fetching slot status for parking ID: $parkingId');

      final url = Uri.parse('$_baseUrl/slots/status/$parkingId');
      print('🌐 Request URL: $url');

      final response = await http.get(
        url,
        headers: {'Content-Type': 'application/json'},
      );

      print('📊 Response status: ${response.statusCode}');
      print('📊 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          print('✅ Slot status fetched successfully');
          return {'success': true, 'data': data['data']};
        } else {
          print('❌ API returned success: false');
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to fetch slot status',
          };
        }
      } else if (response.statusCode == 404) {
        print('❌ Parking spot not found');
        return {'success': false, 'message': 'Parking spot not found'};
      } else {
        print('❌ Error: ${response.statusCode} - ${response.body}');
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } catch (e) {
      print('❌ Exception in getSlotStatus: $e');
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// Gets slot history logs for a parking spot
  ///
  /// Endpoint: GET /slots/history/:parkingId?limit=50
  ///
  /// Parameters:
  /// - [parkingId]: The parking spot ID
  /// - [limit]: Maximum number of history records (default: 50)
  ///
  /// Returns:
  /// ```json
  /// {
  ///   "success": true,
  ///   "history": [
  ///     {
  ///       "slot_number": 5,
  ///       "status": "occupied",
  ///       "timestamp": "2025-10-25T10:30:00.000Z"
  ///     }
  ///   ]
  /// }
  /// ```
  static Future<Map<String, dynamic>> getSlotHistory({
    required String parkingId,
    int limit = 50,
  }) async {
    try {
      print(
        '📡 IoT API: Fetching slot history for parking ID: $parkingId (limit: $limit)',
      );

      final url = Uri.parse('$_baseUrl/slots/history/$parkingId?limit=$limit');
      print('🌐 Request URL: $url');

      final response = await http.get(
        url,
        headers: {'Content-Type': 'application/json'},
      );

      print('📊 Response status: ${response.statusCode}');
      print('📊 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          print('✅ Slot history fetched successfully');
          return {'success': true, 'history': data['history']};
        } else {
          print('❌ API returned success: false');
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to fetch slot history',
            'history': [],
          };
        }
      } else if (response.statusCode == 404) {
        print('❌ Parking spot not found');
        return {
          'success': false,
          'message': 'Parking spot not found',
          'history': [],
        };
      } else {
        print('❌ Error: ${response.statusCode} - ${response.body}');
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
          'history': [],
        };
      }
    } catch (e) {
      print('❌ Exception in getSlotHistory: $e');
      return {'success': false, 'message': 'Network error: $e', 'history': []};
    }
  }

  /// Updates individual slot status from IoT device
  ///
  /// Endpoint: POST /slots/update
  ///
  /// Body:
  /// ```json
  /// {
  ///   "parkingId": 1,
  ///   "slotNumber": 5,
  ///   "status": "occupied" // or "available"
  /// }
  /// ```
  ///
  /// Returns:
  /// ```json
  /// {
  ///   "success": true,
  ///   "message": "Slot 5 status updated to occupied",
  ///   "data": {
  ///     "parkingId": 1,
  ///     "slotNumber": 5,
  ///     "status": "occupied",
  ///     "availableSlots": 29,
  ///     "totalSlots": 50,
  ///     "occupiedSlots": 21
  ///   }
  /// }
  /// ```
  ///
  /// Note: This is typically called by IoT devices, not mobile apps.
  /// Included here for completeness.
  static Future<Map<String, dynamic>> updateSlotFromIoT({
    required int parkingId,
    required int slotNumber,
    required String status, // 'available' or 'occupied'
  }) async {
    try {
      print('📡 IoT API: Updating slot status');
      print('   Parking ID: $parkingId');
      print('   Slot Number: $slotNumber');
      print('   Status: $status');

      if (!['available', 'occupied'].contains(status)) {
        print('❌ Invalid status: $status (must be "available" or "occupied")');
        return {
          'success': false,
          'message': 'Status must be "available" or "occupied"',
        };
      }

      final url = Uri.parse('$_baseUrl/slots/update');
      print('🌐 Request URL: $url');

      final body = json.encode({
        'parkingId': parkingId,
        'slotNumber': slotNumber,
        'status': status,
      });
      print('📤 Request body: $body');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      print('📊 Response status: ${response.statusCode}');
      print('📊 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          print('✅ Slot status updated successfully');
          return {
            'success': true,
            'message': data['message'],
            'data': data['data'],
          };
        } else {
          print('❌ API returned success: false');
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to update slot status',
          };
        }
      } else if (response.statusCode == 400) {
        final data = json.decode(response.body);
        print('❌ Bad request: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Invalid request',
        };
      } else if (response.statusCode == 404) {
        print('❌ Parking spot not found');
        return {
          'success': false,
          'message': 'Parking spot not found or not active',
        };
      } else {
        print('❌ Error: ${response.statusCode} - ${response.body}');
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } catch (e) {
      print('❌ Exception in updateSlotFromIoT: $e');
      return {'success': false, 'message': 'Network error: $e'};
    }
  }
}

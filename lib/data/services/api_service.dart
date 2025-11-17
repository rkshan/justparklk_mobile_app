import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl =
      'http://10.0.2.2:5000/api'; // Adjust for Android emulator

  // Store JWT token after login
  static String? _jwtToken;

  // Helper to get headers with JWT
  static Map<String, String> _getHeaders() {
    return {
      'Content-Type': 'application/json',
      if (_jwtToken != null) 'Authorization': 'Bearer $_jwtToken',
    };
  }

  // Add landowner to backend
  static Future<void> addLandowner({
    required String name,
    required String email,
    required String phone,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/landowners'),
      headers: _getHeaders(),
      body: jsonEncode({'name': name, 'email': email, 'phone': phone}),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to add landowner: ${response.body}');
    }
  }

  // Add parking spot to backend
  static Future<void> addParkingSpot({
    required String name,
    required String location,
    required int price,
    required String landownerId,
    required int availableSpaces,
    int totalSpaces = 1,
    String? imageUrl,
    String status = "Available",
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/parking-spots'),
      headers: _getHeaders(),
      body: jsonEncode({
        'name': name,
        'location': location,
        'price': price,
        'landownerId': landownerId,
        'availableSpaces': availableSpaces,
        'totalSpaces': totalSpaces,
        'imageUrl': imageUrl,
        'status': status,
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to add parking spot: ${response.body}');
    }
  }

  // Save booking to backend
  static Future<void> saveBooking({
    required String name,
    required String carNumber,
    required int spaceNumber,
    required DateTime startTime,
    required DateTime endTime,
    required String parkingSpotId,
    String status = 'reserved',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/bookings'),
      headers: _getHeaders(),
      body: jsonEncode({
        'name': name,
        'carNumber': carNumber,
        'spaceNumber': spaceNumber,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'parkingSpotId': parkingSpotId,
        'status': status,
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to save booking: ${response.body}');
    }
  }

  // Fetch parking spots by location
  static Future<List<Map<String, dynamic>>> fetchParkingSpots(
    String query,
  ) async {
    final response = await http.get(
      Uri.parse('$baseUrl/parking-spots/search?location=$query'),
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((e) => e as Map<String, dynamic>).toList();
    } else {
      throw Exception('Failed to fetch parking spots: ${response.body}');
    }
  }

  // Fetch reserved spaces
  static Future<Set<int>> fetchReservedSpaces() async {
    final response = await http.get(
      Uri.parse('$baseUrl/bookings/reserved-spaces'),
      headers: _getHeaders(),
    );

    if (response.statusCode == 200) {
      final Set data = jsonDecode(response.body);
      return data.map((e) => e as int).toSet();
    } else {
      throw Exception('Failed to fetch reserved spaces: ${response.body}');
    }
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;

class PaymentApi {
  // Base URL for Android emulator (10.0.2.2 maps to localhost)
  static const String baseUrl = 'http://10.0.2.2:5000/api';

  /// Process payment for a booking
  ///
  /// Parameters:
  /// - bookingId: ID of the booking to pay for
  /// - amount: Total payment amount
  /// - method: Payment method ('card', 'cash', etc.)
  /// - cardNumber: Card number (required for card payment)
  /// - cvv: Card CVV (required for card payment)
  /// - phone: Phone number in format +94XXXXXXXXX
  /// - carNumberPlate: Car number plate (e.g., ABC1234)
  /// - token: JWT authentication token
  ///
  /// Returns:
  /// - Map with success status, paymentId, bookingId, and message
  static Future<Map<String, dynamic>> processPayment({
    required int bookingId,
    required double amount,
    required String method,
    String? cardNumber,
    String? cvv,
    required String phone,
    required String carNumberPlate,
    required String? token,
  }) async {
    try {
      print('💳 Processing payment for booking $bookingId');
      print('  Amount: Rs. $amount');
      print('  Method: $method');
      print('  Phone: $phone');
      print('  Car: $carNumberPlate');

      final url = Uri.parse('$baseUrl/payment/process');

      final body = {
        'booking_id': bookingId,
        'amount': amount,
        'method': method,
        'phone': phone,
        'carNumberPlate': carNumberPlate,
      };

      // Add card details if card payment
      if (method == 'card' && cardNumber != null && cvv != null) {
        body['cardNumber'] = cardNumber.replaceAll(' ', ''); // Remove spaces
        body['cvv'] = cvv;
      }

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      print('📥 Payment response status: ${response.statusCode}');
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        print('✅ Payment processed successfully');
        print('  Payment ID: ${data['paymentId']}');
        return {
          'success': true,
          'paymentId': data['paymentId'],
          'bookingId': data['bookingId'],
          'amount': data['amount'],
          'method': data['method'],
          'message': data['message'] ?? 'Payment processed successfully',
        };
      } else {
        print('❌ Payment failed: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Payment processing failed',
        };
      }
    } catch (e) {
      print('❌ Exception processing payment: $e');
      return {'success': false, 'message': 'Error processing payment: $e'};
    }
  }

  /// Get payment details by payment ID
  ///
  /// Parameters:
  /// - paymentId: ID of the payment to fetch
  /// - token: JWT authentication token
  ///
  /// Returns:
  /// - Map with success status and payment data
  static Future<Map<String, dynamic>> getPayment({
    required int paymentId,
    required String? token,
  }) async {
    try {
      print('📄 Fetching payment details for payment $paymentId');

      final url = Uri.parse('$baseUrl/payment/$paymentId');

      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      print('📥 Response status: ${response.statusCode}');
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        print('✅ Payment details fetched successfully');
        return {'success': true, 'payment': data['data']};
      } else {
        print('❌ Failed to fetch payment: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Payment not found',
        };
      }
    } catch (e) {
      print('❌ Exception fetching payment: $e');
      return {'success': false, 'message': 'Error fetching payment: $e'};
    }
  }

  /// Get payment details by booking ID
  ///
  /// Parameters:
  /// - bookingId: ID of the booking to fetch payment for
  /// - token: JWT authentication token
  ///
  /// Returns:
  /// - Map with success status and payment data
  static Future<Map<String, dynamic>> getPaymentByBooking({
    required int bookingId,
    required String? token,
  }) async {
    try {
      print('🔍 Fetching payment for booking $bookingId');

      final url = Uri.parse('$baseUrl/payment/booking/$bookingId');

      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      print('📥 Response status: ${response.statusCode}');
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        print('✅ Payment found for booking');
        return {'success': true, 'payment': data['data']};
      } else if (response.statusCode == 404) {
        print('⚠️ No payment found for booking $bookingId');
        return {
          'success': false,
          'message': data['message'] ?? 'Payment not found for this booking',
        };
      } else {
        print('❌ Failed to fetch payment: ${data['message']}');
        return {
          'success': false,
          'message': data['message'] ?? 'Error fetching payment',
        };
      }
    } catch (e) {
      print('❌ Exception fetching payment by booking: $e');
      return {'success': false, 'message': 'Error fetching payment: $e'};
    }
  }

  /// Confirm payment (alternative method name for compatibility)
  ///
  /// This is an alias for processPayment to match backend endpoint naming
  static Future<Map<String, dynamic>> confirmPayment({
    required int bookingId,
    required double amount,
    required String method,
    String? cardNumber,
    String? cvv,
    required String phone,
    required String carNumberPlate,
    required String? token,
  }) async {
    return processPayment(
      bookingId: bookingId,
      amount: amount,
      method: method,
      cardNumber: cardNumber,
      cvv: cvv,
      phone: phone,
      carNumberPlate: carNumberPlate,
      token: token,
    );
  }
}

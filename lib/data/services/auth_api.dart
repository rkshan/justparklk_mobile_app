import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthApi {
  // For Android Emulator: use 10.0.2.2
  // For iOS Simulator: use localhost
  // For Physical Device: use your computer's IP address (e.g., 192.168.1.x)
  // Backend server runs on port 5000
  static const String baseUrl = 'http://10.0.2.2:5000/api';

  static String? jwtToken;
  static Map<String, dynamic>? currentUser;

  // Storage keys
  static const String _tokenKey = 'jwt_token';
  static const String _userKey = 'current_user';
  static const String _emailKey = 'user_email';
  static const String _rememberMeKey = 'remember_me';
  static const String _savedEmailKey = 'saved_email';
  static const String _savedPasswordKey = 'saved_password';

  /// Initialize auth - load saved credentials
  static Future<bool> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      jwtToken = prefs.getString(_tokenKey);
      final userJson = prefs.getString(_userKey);

      if (userJson != null) {
        currentUser = jsonDecode(userJson);
      }

      if (jwtToken != null && currentUser != null) {
        print('✅ Restored session for: ${currentUser!['email']}');
        return true;
      }

      print('ℹ️ No saved session found');
      return false;
    } catch (e) {
      print('❌ Error initializing auth: $e');
      return false;
    }
  }

  /// Save authentication data to persistent storage
  static Future<void> _saveAuthData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (jwtToken != null) {
        await prefs.setString(_tokenKey, jwtToken!);
      }
      if (currentUser != null) {
        await prefs.setString(_userKey, jsonEncode(currentUser));
        await prefs.setString(_emailKey, currentUser!['email']);
      }
      print('💾 Auth data saved to storage');
    } catch (e) {
      print('❌ Error saving auth data: $e');
    }
  }

  /// Clear authentication data from storage
  static Future<void> _clearAuthData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_userKey);
      await prefs.remove(_emailKey);
      print('🗑️ Auth data cleared from storage');
    } catch (e) {
      print('❌ Error clearing auth data: $e');
    }
  }

  /// Save "Remember Me" credentials
  static Future<void> saveRememberMe({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_rememberMeKey, rememberMe);

      if (rememberMe) {
        await prefs.setString(_savedEmailKey, email);
        await prefs.setString(_savedPasswordKey, password);
        print('💾 Remember Me credentials saved');
      } else {
        await prefs.remove(_savedEmailKey);
        await prefs.remove(_savedPasswordKey);
        print('🗑️ Remember Me credentials cleared');
      }
    } catch (e) {
      print('❌ Error saving Remember Me: $e');
    }
  }

  /// Load saved "Remember Me" credentials
  static Future<Map<String, dynamic>> loadRememberMe() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rememberMe = prefs.getBool(_rememberMeKey) ?? false;
      final email = prefs.getString(_savedEmailKey) ?? '';
      final password = prefs.getString(_savedPasswordKey) ?? '';

      return {'rememberMe': rememberMe, 'email': email, 'password': password};
    } catch (e) {
      print('❌ Error loading Remember Me: $e');
      return {'rememberMe': false, 'email': '', 'password': ''};
    }
  }

  /// Clear only Remember Me data (not session)
  static Future<void> clearRememberMe() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_rememberMeKey);
      await prefs.remove(_savedEmailKey);
      await prefs.remove(_savedPasswordKey);
      print('🗑️ Remember Me data cleared');
    } catch (e) {
      print('❌ Error clearing Remember Me: $e');
    }
  }

  // Register user
  // Expects: full_name, email, nic, phone_number, user_type, password, confirm_password
  // Returns: success message with requiresVerification flag
  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String nic,
    required String phoneNumber,
    required String userType,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/auth/register');
      final body = jsonEncode({
        'full_name': fullName,
        'email': email,
        'nic': nic,
        'phone_number': phoneNumber,
        'user_type': userType,
        'password': password,
        'confirm_password': confirmPassword,
      });

      print('🔵 Register request to: $uri');
      print('🔵 Request body: $body');

      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      // Backend returns 200 for successful registration
      if (res.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Registration successful',
          'requiresVerification': data['requiresVerification'] ?? true,
        };
      }

      // Handle error responses (400, 500, etc.)
      return {
        'success': false,
        'message': data['message'] ?? res.reasonPhrase ?? 'Registration failed',
      };
    } catch (e) {
      print('❌ Registration error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Login user
  // Expects: email, password
  // Returns: token, user data, and dashboardUrl on success
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/auth/login');
      final body = jsonEncode({'email': email, 'password': password});

      print('🔵 Login request to: $uri');
      print('🔵 Request body: $body');

      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      print('🔵 Response status: ${res.statusCode}');
      print('🔵 Response body: ${res.body}');

      final Map<String, dynamic> data = _tryDecode(res.body);

      // Backend returns 200 for successful login
      if (res.statusCode == 200 && data['success'] == true) {
        // Store token and user data
        jwtToken = data['token'];
        currentUser = data['user'];

        // Save to persistent storage
        await _saveAuthData();

        return {
          'success': true,
          'message': data['message'] ?? 'Login successful',
          'token': data['token'],
          'dashboardUrl': data['dashboardUrl'],
          'user': data['user'], // Contains: id, full_name, email, user_type
        };
      }

      // Handle specific error cases
      if (res.statusCode == 401) {
        return {
          'success': false,
          'message': data['message'] ?? 'Invalid email or password',
        };
      }

      if (res.statusCode == 403) {
        return {
          'success': false,
          'message':
              data['message'] ?? 'Please verify your email before logging in',
          'requiresVerification': true,
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? res.reasonPhrase ?? 'Login failed',
      };
    } catch (e) {
      print('❌ Login error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Verify email (called via email link with token)
  // This method helps construct the verification URL or handle verification status
  static String getVerificationUrl(String token, String email) {
    return '$baseUrl/auth/verify-email?token=${Uri.encodeComponent(token)}&email=${Uri.encodeComponent(email)}';
  }

  // Clear authentication data (logout)
  static Future<void> logout() async {
    jwtToken = null;
    currentUser = null;
    await _clearAuthData();
    print('🔵 User logged out');
  }

  // Check if user is authenticated
  static bool isAuthenticated() {
    return jwtToken != null;
  }

  // Get authorization header for authenticated requests
  static Map<String, String> getAuthHeaders() {
    if (jwtToken != null) {
      return {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $jwtToken',
      };
    }
    return {'Content-Type': 'application/json'};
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

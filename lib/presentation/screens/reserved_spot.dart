import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'page1.dart';
import '../../data/services/driver_api.dart';
import '../../data/services/auth_api.dart';
import '../../data/services/booking_api.dart';

class ReservedSpotsScreen extends StatefulWidget {
  const ReservedSpotsScreen({super.key});

  @override
  State<ReservedSpotsScreen> createState() => _ReservedSpotsScreenState();
}

class _ReservedSpotsScreenState extends State<ReservedSpotsScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _allBookings = [];

  @override
  void initState() {
    super.initState();
    _loadUserBookings();
  }

  /// Fetch driver bookings from backend
  Future<void> _loadUserBookings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Check if user is authenticated
      if (!AuthApi.isAuthenticated() || AuthApi.jwtToken == null) {
        print('❌ No authentication token found');
        setState(() {
          _isLoading = false;
          _errorMessage = 'Please login to view your reservations';
        });
        return;
      }

      print('✅ Token found, fetching bookings...');
      final result = await DriverApi.getDriverBookings(
        token: AuthApi.jwtToken!,
      );

      if (result['success']) {
        print('✅ Bookings loaded successfully');

        // Merge active and history bookings into one list
        List<Map<String, dynamic>> activeBookings =
            List<Map<String, dynamic>>.from(result['activeBookings'] ?? []);
        List<Map<String, dynamic>> historyBookings =
            List<Map<String, dynamic>>.from(result['bookingHistory'] ?? []);

        setState(() {
          _allBookings = [...activeBookings, ...historyBookings];
          _isLoading = false;
        });
      } else {
        print('❌ Failed to load bookings: ${result['message']}');
        setState(() {
          _errorMessage = result['message'] ?? 'Failed to load reservations';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Exception loading bookings: $e');
      setState(() {
        _errorMessage = 'Error loading reservations: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Reservations',
          style: TextStyle(color: Colors.white, fontSize: 22),
        ),
        centerTitle: true,
        backgroundColor: Colors.green,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const Page1()),
            );
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadUserBookings,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.green),
                    SizedBox(height: 16),
                    Text('Loading your reservations...'),
                  ],
                ),
              )
              : _errorMessage != null
              ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.orange[300],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _loadUserBookings,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              : _buildBookingsList(_allBookings),
    );
  }

  /// Builds the bookings list view
  Widget _buildBookingsList(List<Map<String, dynamic>> bookings) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              'No reservations yet',
              style: TextStyle(
                fontSize: 18,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Book a parking spot to get started!',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadUserBookings,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: bookings.length,
        itemBuilder: (context, index) {
          final booking = bookings[index];
          return _buildBookingCard(booking);
        },
      ),
    );
  }

  /// Builds a single booking card
  Widget _buildBookingCard(Map<String, dynamic> booking) {
    final bookingId = booking['id']?.toString() ?? '';
    final parkingName = booking['parkingName'] ?? 'Unknown Parking';
    final location = booking['location'] ?? 'Unknown Location';
    final date = booking['date'] ?? '';
    final startTime = booking['startTime'] ?? '';
    final endTime = booking['endTime'] ?? '';
    final status = booking['status'] ?? 'unknown';

    // Parse price - handle both String and number from backend
    final priceValue = booking['price'];
    final double price =
        priceValue is String
            ? double.tryParse(priceValue) ?? 0.0
            : (priceValue is num ? priceValue.toDouble() : 0.0);

    final vehicleType = booking['vehicleType'] ?? '';

    // Format date
    String formattedDate = date;
    try {
      if (date.isNotEmpty) {
        final dateTime = DateTime.parse(date);
        formattedDate = DateFormat('MMM dd, yyyy').format(dateTime);
      }
    } catch (e) {
      print('Date parsing error: $e');
    }

    // Check if booking is currently ongoing
    bool isOngoing = false;
    if (date.isNotEmpty && startTime.isNotEmpty && endTime.isNotEmpty) {
      try {
        final now = DateTime.now();
        final bookingDate = DateTime.parse(date);
        final startParts = startTime.split(':');
        final endParts = endTime.split(':');

        final bookingStart = DateTime(
          bookingDate.year,
          bookingDate.month,
          bookingDate.day,
          int.parse(startParts[0]),
          int.parse(startParts[1]),
        );

        final bookingEnd = DateTime(
          bookingDate.year,
          bookingDate.month,
          bookingDate.day,
          int.parse(endParts[0]),
          int.parse(endParts[1]),
        );

        isOngoing = now.isAfter(bookingStart) && now.isBefore(bookingEnd);
      } catch (e) {
        print('Error checking if booking is ongoing: $e');
      }
    }

    // Status color
    Color statusColor;
    IconData statusIcon;
    switch (status.toLowerCase()) {
      case 'confirmed':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'pending':
        statusColor = Colors.orange;
        statusIcon = Icons.pending;
        break;
      case 'cancelled':
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        break;
      case 'completed':
        statusColor = Colors.blue;
        statusIcon = Icons.done_all;
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.info;
    }

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          // TODO: Navigate to booking details screen
          _showBookingDetails(booking);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with parking name and status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      parkingName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // "ACTIVE NOW" badge for ongoing bookings
                      if (isOngoing) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                'ACTIVE NOW',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      // Status badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, size: 16, color: statusColor),
                            const SizedBox(width: 4),
                            Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Location
              Row(
                children: [
                  Icon(Icons.location_on, size: 18, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      location,
                      style: TextStyle(fontSize: 15, color: Colors.grey[700]),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Date and Time
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 18, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Text(
                    formattedDate,
                    style: TextStyle(fontSize: 15, color: Colors.grey[700]),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Row(
                children: [
                  Icon(Icons.access_time, size: 18, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Text(
                    '$startTime - $endTime',
                    style: TextStyle(fontSize: 15, color: Colors.grey[700]),
                  ),
                ],
              ),

              // Vehicle type (if available)
              if (vehicleType.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.directions_car,
                      size: 18,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 8),
                    Text(
                      vehicleType,
                      style: TextStyle(fontSize: 15, color: Colors.grey[700]),
                    ),
                  ],
                ),
              ],

              const Divider(height: 24),

              // Price and action button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Price
                  Row(
                    children: [
                      const Icon(Icons.payments, color: Colors.green, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Rs. ${price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),

                  // Action button - show cancel option for confirmed/pending bookings
                  if (status.toLowerCase() == 'confirmed' ||
                      status.toLowerCase() == 'pending')
                    TextButton.icon(
                      onPressed: () {
                        _showCancelDialog(bookingId);
                      },
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Cancel'),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Show booking details in a dialog
  void _showBookingDetails(Map<String, dynamic> booking) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(booking['parkingName'] ?? 'Booking Details'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDetailRow(
                    'Booking ID',
                    booking['id']?.toString() ?? 'N/A',
                  ),
                  _buildDetailRow('Location', booking['location'] ?? 'N/A'),
                  _buildDetailRow('Date', booking['date'] ?? 'N/A'),
                  _buildDetailRow('Start Time', booking['startTime'] ?? 'N/A'),
                  _buildDetailRow('End Time', booking['endTime'] ?? 'N/A'),
                  _buildDetailRow('Status', booking['status'] ?? 'N/A'),
                  _buildDetailRow('Price', 'Rs. ${booking['price'] ?? 0}'),
                  if (booking['vehicleType'] != null &&
                      booking['vehicleType'] != '')
                    _buildDetailRow('Vehicle Type', booking['vehicleType']),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: TextStyle(color: Colors.grey[700])),
          ),
        ],
      ),
    );
  }

  /// Show cancel booking confirmation dialog
  void _showCancelDialog(String bookingId) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Cancel Booking'),
            content: const Text(
              'Are you sure you want to cancel this booking? This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('No, Keep It'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _cancelBooking(bookingId);
                },
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Yes, Cancel'),
              ),
            ],
          ),
    );
  }

  /// Cancel booking via API
  Future<void> _cancelBooking(String bookingId) async {
    if (!AuthApi.isAuthenticated() || AuthApi.jwtToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to cancel bookings'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final result = await BookingApi.cancelBooking(
        bookingId: bookingId,
        token: AuthApi.jwtToken,
      );

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      if (result['success']) {
        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Booking cancelled successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
        // Reload bookings
        _loadUserBookings();
      } else {
        // Show error message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Failed to cancel booking'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}

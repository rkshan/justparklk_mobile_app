import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'payment.dart';
import '../../data/services/auth_api.dart';
import '../../data/services/parking_api.dart';

class BookSpaceScreen extends StatefulWidget {
  final int selectedSpaceNumber;
  final String parkingSpotId;

  const BookSpaceScreen({
    super.key,
    required this.selectedSpaceNumber,
    required this.parkingSpotId,
  });

  @override
  State<BookSpaceScreen> createState() => _BookSpaceScreenState();
}

class _BookSpaceScreenState extends State<BookSpaceScreen> {
  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  bool _isLoading = false;
  double _pricePerHour = 0.0;
  double _totalPrice = 0.0;
  Map<String, dynamic>? _parkingDetails;

  @override
  void initState() {
    super.initState();
    _loadParkingDetails();
    // Set default date to today
    _selectedDate = DateTime.now();
  }

  /// Load parking details to get price per hour
  Future<void> _loadParkingDetails() async {
    try {
      final parkingId = int.tryParse(widget.parkingSpotId);
      if (parkingId == null) {
        print('❌ Invalid parking ID: ${widget.parkingSpotId}');
        return;
      }

      final result = await ParkingApi.getParkingById(parkingId);

      if (result['success']) {
        final parkingData = result['data'] as Map<String, dynamic>;
        setState(() {
          _parkingDetails = parkingData;

          // Parse price_per_hour - handle both String and number from backend
          final priceValue = parkingData['price_per_hour'];
          _pricePerHour =
              priceValue is String
                  ? double.tryParse(priceValue) ?? 0.0
                  : (priceValue is num ? priceValue.toDouble() : 0.0);
        });
        print('✅ Parking details loaded: Price = Rs. $_pricePerHour/hour');
      } else {
        print('❌ Failed to load parking details');
      }
    } catch (e) {
      print('❌ Error loading parking details: $e');
    }
  }

  /// Calculate duration in hours (decimal)
  double _calculateDurationInHours() {
    if (_startTime == null || _endTime == null) return 0.0;

    final startMinutes = _startTime!.hour * 60 + _startTime!.minute;
    final endMinutes = _endTime!.hour * 60 + _endTime!.minute;

    int totalMinutes;
    if (endMinutes < startMinutes) {
      // Overnight booking
      totalMinutes = endMinutes + 1440 - startMinutes;
    } else {
      totalMinutes = endMinutes - startMinutes;
    }

    return totalMinutes / 60.0;
  }

  /// Calculate total price based on duration and hourly rate
  void _calculateTotalPrice() {
    final hours = _calculateDurationInHours();
    setState(() {
      _totalPrice = hours * _pricePerHour;
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _bookSpace() async {
    // Validation
    if (_selectedDate == null) {
      _showErrorSnackBar('Please select a date');
      return;
    }
    if (_startTime == null || _endTime == null) {
      _showErrorSnackBar('Please select start and end times');
      return;
    }

    // Check if user is authenticated
    if (!AuthApi.isAuthenticated() || AuthApi.currentUser == null) {
      _showErrorSnackBar('Please login to create a booking');
      return;
    }

    try {
      setState(() => _isLoading = true);

      // Calculate total price synchronously
      final hours = _calculateDurationInHours();
      final calculatedPrice = hours * _pricePerHour;

      // Validate price
      if (calculatedPrice <= 0) {
        _showErrorSnackBar(
          'Invalid booking: Duration must be greater than 0 or price not loaded',
        );
        setState(() => _isLoading = false);
        return;
      }

      // Format date and times
      final formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate!);
      final startTimeStr =
          '${_startTime!.hour.toString().padLeft(2, '0')}:${_startTime!.minute.toString().padLeft(2, '0')}';
      final endTimeStr =
          '${_endTime!.hour.toString().padLeft(2, '0')}:${_endTime!.minute.toString().padLeft(2, '0')}';

      print('📝 Booking details:');
      print('  Parking ID: ${widget.parkingSpotId}');
      print('  Slot Number: ${widget.selectedSpaceNumber}');
      print('  Date: $formattedDate');
      print('  Time: $startTimeStr - $endTimeStr');
      print('  Duration: $hours hours');
      print('  Price per hour: Rs. $_pricePerHour');
      print('  Total Price: Rs. $calculatedPrice');

      // Navigate to payment screen with all booking details
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (context) => PaymentDetailsScreen(
                  parkingId: int.parse(widget.parkingSpotId),
                  driverId: AuthApi.currentUser!['id'] as int,
                  selectedSpaceNumber: widget.selectedSpaceNumber,
                  date: formattedDate,
                  startTime: startTimeStr,
                  endTime: endTimeStr,
                  totalPrice: calculatedPrice,
                  parkingName: _parkingDetails?['title'] ?? 'Parking Spot',
                  parkingLocation: _parkingDetails?['location'] ?? '',
                ),
          ),
        );
      }
    } catch (e) {
      _showErrorSnackBar('Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.green,
        elevation: 2,
        centerTitle: true,
        title: const Text(
          'Book Your Space',
          style: TextStyle(color: Colors.white, fontSize: 22),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(radius: 18, backgroundColor: Colors.white),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const SizedBox(height: 40),
              Image.asset(
                'assets/images/space.png',
                width: 300,
                height: 200,
                fit: BoxFit.cover,
              ),
              const SizedBox(height: 50),

              // --- Parking Info ---
              if (_parkingDetails != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _parkingDetails!['title'] ?? 'Parking Spot',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 16,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _parkingDetails!['location'] ?? '',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Space #${widget.selectedSpaceNumber}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
              ],

              // --- Date Picker ---
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate ?? DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                  );
                  if (picked != null) {
                    setState(() {
                      _selectedDate = picked;
                      _calculateTotalPrice();
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today, color: Colors.grey[700]),
                      const SizedBox(width: 12),
                      Text(
                        _selectedDate != null
                            ? DateFormat('MMM dd, yyyy').format(_selectedDate!)
                            : 'Select Date',
                        style: TextStyle(
                          fontSize: 16,
                          color:
                              _selectedDate != null
                                  ? Colors.black87
                                  : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // --- Time Pickers ---
              Row(
                children: [
                  Expanded(
                    child: _timeButton(
                      label:
                          _startTime != null
                              ? 'Start: ${_startTime!.format(context)}'
                              : 'Select Start Time',
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _startTime ?? TimeOfDay.now(),
                        );
                        if (picked != null) {
                          setState(() {
                            _startTime = picked;
                            _calculateTotalPrice();
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _timeButton(
                      label:
                          _endTime != null
                              ? 'End: ${_endTime!.format(context)}'
                              : 'Select End Time',
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _endTime ?? TimeOfDay.now(),
                        );
                        if (picked != null) {
                          setState(() {
                            _endTime = picked;
                            _calculateTotalPrice();
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // --- Duration and Price Info ---
              if (_startTime != null && _endTime != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Duration:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            '${_calculateDurationInHours().toStringAsFixed(1)} hours',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      if (_pricePerHour > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Rate:',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                            Text(
                              'Rs. ${_pricePerHour.toStringAsFixed(2)}/hour',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Divider(),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total:',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            Text(
                              'Rs. ${_totalPrice.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              const SizedBox(height: 20),

              // --- Pay Now Button ---
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _bookSpace,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 3,
                  ),
                  child:
                      _isLoading
                          ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                          : const Text(
                            'Pay Now',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                ),
              ),

              const SizedBox(height: 40),

              // --- Footer ---
              RichText(
                text: const TextSpan(
                  style: TextStyle(fontSize: 12),
                  children: [
                    TextSpan(
                      text: 'Powered by ',
                      style: TextStyle(color: Colors.black54),
                    ),
                    TextSpan(
                      text: 'Just',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextSpan(
                      text: 'Park',
                      style: TextStyle(
                        color: Color(0xFF4CAF50),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextSpan(
                      text: '.lk',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // 🔹 Reusable Time Picker Button
  Widget _timeButton({required String label, required VoidCallback onPressed}) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 14)),
    );
  }
}

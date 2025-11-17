import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'available_spaces.dart';
import '../../data/services/parking_api.dart';
import '../../data/services/booking_api.dart';

class ParkingSpotScreen extends StatefulWidget {
  final Map<String, dynamic> spot;
  const ParkingSpotScreen({super.key, required this.spot});

  @override
  State<ParkingSpotScreen> createState() => _ParkingSpotScreenState();
}

class _ParkingSpotScreenState extends State<ParkingSpotScreen> {
  late GoogleMapController mapController;
  final Set<Marker> _markers = {};
  bool _isLoading = false;
  Map<String, dynamic>? _parkingDetails;

  @override
  void initState() {
    super.initState();
    _loadParkingDetails();
  }

  /// Load detailed parking information from backend
  Future<void> _loadParkingDetails() async {
    setState(() {
      _isLoading = true;
    });

    try {
      print('🔍 Loading parking details for ID: ${widget.spot['id']}');

      // Get parking ID - handle both int and String types
      final parkingId = widget.spot['id'];
      final parkingIdInt =
          parkingId is int ? parkingId : int.tryParse(parkingId.toString());

      if (parkingIdInt == null) {
        print('❌ Invalid parking ID: $parkingId');
        setState(() {
          _isLoading = false;
        });
        _setMarkers();
        return;
      }

      // Fetch parking details from backend
      final result = await ParkingApi.getParkingById(parkingIdInt);

      if (result['success']) {
        final parkingData = result['data'] as Map<String, dynamic>;
        print('✅ Parking details loaded: $parkingData');

        setState(() {
          _parkingDetails = parkingData;
          _isLoading = false;
        });

        // Set marker with fetched coordinates
        _setMarkers();
      } else {
        print('❌ Failed to load parking details: ${result['message']}');
        setState(() {
          _isLoading = false;
        });
        // Use spot data passed from previous screen
        _setMarkers();
      }
    } catch (e) {
      print('❌ Exception loading parking details: $e');
      setState(() {
        _isLoading = false;
      });
      // Use spot data passed from previous screen
      _setMarkers();
    }
  }

  void _setMarkers() {
    // Use detailed parking data if available, otherwise use spot data
    final data = _parkingDetails ?? widget.spot;
    final lat =
        (data['latitude'] as num?)?.toDouble() ??
        6.9271; // Default to Colombo, Sri Lanka
    final lng = (data['longitude'] as num?)?.toDouble() ?? 79.8612;
    final name = data['title'] ?? data['name'] ?? 'Parking Spot';

    print('📍 Setting marker at: $lat, $lng for $name');

    final marker = Marker(
      markerId: MarkerId(data['id']?.toString() ?? 'spot'),
      position: LatLng(lat, lng),
      infoWindow: InfoWindow(title: name, snippet: data['location'] ?? ''),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
    );

    setState(() {
      _markers.clear();
      _markers.add(marker);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Use detailed parking data if available, otherwise use spot data
    final displayData = _parkingDetails ?? widget.spot;
    final spotId = displayData['id']?.toString() ?? '';
    final totalSpaces =
        displayData['total_slots'] ?? displayData['totalSpaces'] ?? 0;
    final availableSpaces =
        displayData['available_slots'] ?? displayData['availableSpaces'] ?? 0;
    final name = displayData['title'] ?? displayData['name'] ?? 'Unnamed Spot';
    final location = displayData['location'] ?? '';
    final price = displayData['price_per_hour'] ?? displayData['price'] ?? 0;
    final contactName = displayData['contact_name'] ?? '';
    final contactNumber = displayData['contact_number'] ?? '';

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.green,
        elevation: 2,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Parking Spot Details',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () {
                // Navigate to profile or user settings
              },
              child: const CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                child: Icon(Icons.person, color: Colors.grey, size: 20),
              ),
            ),
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: Colors.green),
              )
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Google Map with enhanced marker
                    Container(
                      height: 250,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: LatLng(
                              (displayData['latitude'] as num?)?.toDouble() ??
                                  6.9271,
                              (displayData['longitude'] as num?)?.toDouble() ??
                                  79.8612,
                            ),
                            zoom: 15,
                          ),
                          markers: _markers,
                          onMapCreated: (GoogleMapController controller) {
                            mapController = controller;
                          },
                          myLocationButtonEnabled: true,
                          zoomControlsEnabled: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Location Name & Address
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    size: 18,
                                    color: Colors.grey[600],
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      location,
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Favorite button
                        IconButton(
                          onPressed: () {
                            // Toggle favorite logic
                          },
                          icon: const Icon(
                            Icons.favorite_border,
                            color: Colors.red,
                            size: 28,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Availability Card
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Availability',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _buildInfoChip(
                                  Icons.local_parking,
                                  'Available: $availableSpaces',
                                  Colors.green,
                                ),
                                const SizedBox(width: 8),
                                _buildInfoChip(
                                  Icons.grid_view,
                                  'Total: $totalSpaces',
                                  Colors.blue,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value:
                                  totalSpaces > 0
                                      ? availableSpaces / totalSpaces
                                      : 0,
                              backgroundColor: Colors.grey[300],
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.green,
                              ),
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Pricing Card
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      color: Colors.green.withValues(alpha: 0.05),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.attach_money,
                                color: Colors.green,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Parking Rate',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Rs. ${price}/hour',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Contact Information (if available)
                    if (contactName.isNotEmpty || contactNumber.isNotEmpty)
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Contact Information',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (contactName.isNotEmpty)
                                Row(
                                  children: [
                                    Icon(
                                      Icons.person,
                                      size: 20,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      contactName,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ],
                                ),
                              if (contactNumber.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.phone,
                                      size: 20,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      contactNumber,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                    const SizedBox(height: 24),

                    // Park Here Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed:
                            availableSpaces > 0
                                ? () {
                                  if (mounted) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (context) => AvailableSpacesScreen(
                                              parkingSpotId: spotId,
                                              parkingSpotName: name,
                                              totalSpaces: totalSpaces as int,
                                            ),
                                      ),
                                    );
                                  }
                                }
                                : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CAF50),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 3,
                          shadowColor: Colors.green.withValues(alpha: 0.3),
                          disabledBackgroundColor: Colors.grey[300],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.local_parking, size: 22),
                            const SizedBox(width: 10),
                            Text(
                              availableSpaces > 0
                                  ? 'Book a Space'
                                  : 'No Spaces Available',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
// import 'package:cloud_firestore/cloud_firestore.dart'; // Firebase - kept as reference
import 'book_spaces.dart';
import '../../data/services/get_available_spaces_api.dart';
import '../../data/services/iot_api.dart';

class AvailableSpacesScreen extends StatefulWidget {
  final String parkingSpotId;
  final String parkingSpotName;
  final int totalSpaces;

  const AvailableSpacesScreen({
    super.key,
    required this.parkingSpotId,
    required this.parkingSpotName,
    required this.totalSpaces,
  });

  @override
  State<AvailableSpacesScreen> createState() => _AvailableSpacesScreenState();
}

class _AvailableSpacesScreenState extends State<AvailableSpacesScreen> {
  int? selectedSpace;
  bool _isLoading = true;
  String? _errorMessage;
  Set<int> _reservedSpaces = {};
  List<ParkingSpace> _parkingSpaces = [];

  @override
  void initState() {
    super.initState();
    _loadAvailableSpaces();
  }

  /// Load available spaces from backend API
  /// First tries IoT real-time data, then spot management, finally parking details
  Future<void> _loadAvailableSpaces() async {
    print('🚀 Starting to load available spaces...');
    print('📍 Parking Spot ID: ${widget.parkingSpotId}');
    print('📍 Parking Spot Name: ${widget.parkingSpotName}');
    print('📍 Total Spaces (from widget): ${widget.totalSpaces}');

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. First try to get real-time IoT slot status
      print('🔄 Attempting to fetch real-time IoT slot status...');
      var iotResult = await IotApi.getSlotStatus(
        parkingId: widget.parkingSpotId,
      );

      if (iotResult['success']) {
        print('✅ IoT slot status received');
        final iotData = iotResult['data'] as Map<String, dynamic>;
        print('📊 IoT Data: $iotData');

        final totalSlots = iotData['total_slots'] ?? widget.totalSpaces;
        final availableSlots = iotData['available_slots'] ?? totalSlots;
        final occupiedSlots =
            iotData['occupied_slots'] ?? (totalSlots - availableSlots);

        print('📊 Total Slots: $totalSlots');
        print('📊 Available Slots: $availableSlots');
        print('📊 Occupied Slots: $occupiedSlots');

        // Generate spaces based on total slots
        // Mark slots as occupied for visual representation
        print('🔨 Generating parking spaces with IoT data...');
        final List<int> occupiedSlotNumbers = [];

        // If we have occupied slots, mark last N slots as occupied
        // (In real implementation, IoT would tell us exactly which slots)
        if (occupiedSlots > 0) {
          for (int i = 0; i < occupiedSlots && i < totalSlots; i++) {
            occupiedSlotNumbers.add(totalSlots - i);
          }
        }

        setState(() {
          _parkingSpaces = List.generate(
            totalSlots,
            (index) => ParkingSpace(number: index + 1, isAvailable: true),
          );
          _reservedSpaces = Set.from(occupiedSlotNumbers);
          _isLoading = false;
        });

        print(
          '✅ Generated ${_parkingSpaces.length} parking spaces from IoT data',
        );
        print('🔴 Occupied spaces: $_reservedSpaces');
        return;
      }

      // 2. If IoT fails, try spot management data
      print('⚠️ IoT data not available, trying spot management...');
      print('🔄 Attempting to fetch spot management data...');
      // Try to get detailed spot management data first (requires auth)
      var result = await GetAvailableSpacesApi.getSpotManagement(
        parkingId: widget.parkingSpotId,
      );

      // If spot management fails (e.g., not authenticated), fall back to basic parking info
      if (!result['success'] || result['requiresAuth'] == true) {
        print('⚠️ Spot management failed or requires auth');
        print('� Falling back to basic parking info...');

        result = await GetAvailableSpacesApi.getParkingById(
          parkingId: widget.parkingSpotId,
        );

        if (result['success']) {
          print('✅ Basic parking data received');
          final parkingData = result['data'] as Map<String, dynamic>;
          print('📊 Parking Data: $parkingData');

          final totalSlots = parkingData['total_slots'] ?? widget.totalSpaces;
          final availableSlots = parkingData['available_slots'] ?? totalSlots;
          final occupiedSlots = totalSlots - availableSlots;

          print('📊 Total Slots: $totalSlots');
          print('📊 Available Slots: $availableSlots');
          print('📊 Occupied Slots: $occupiedSlots');

          // Generate spaces based on total slots
          // Mark occupied slots as reserved (we don't know which specific ones)
          print('🔨 Generating parking spaces...');
          setState(() {
            _parkingSpaces = List.generate(
              totalSlots,
              (index) => ParkingSpace(number: index + 1, isAvailable: true),
            );
            // Mark last N slots as reserved for visual representation
            _reservedSpaces = Set.from(
              List.generate(occupiedSlots, (index) => totalSlots - index),
            );
            _isLoading = false;
          });

          print('✅ Generated ${_parkingSpaces.length} parking spaces');
          print('🔴 Reserved spaces: $_reservedSpaces');
          return;
        }
      }

      // If we have detailed spot management data
      if (result['success'] && result['spots'] != null) {
        print('✅ Detailed spot management data received');
        final spots = result['spots'] as List<dynamic>;
        final parkingDetails = result['parkingDetails'] as Map<String, dynamic>;
        final totalSpaces = parkingDetails['totalSlots'] ?? widget.totalSpaces;

        print('📊 Parking Details: $parkingDetails');
        print('📊 Total Spaces: $totalSpaces');
        print('📊 Number of spots: ${spots.length}');

        // Process spots to get available/booked status
        print('🔨 Processing spot statuses...');
        final bookedSpaceNumbers = <int>[];
        final closedSpaceNumbers = <int>[];

        for (var spot in spots) {
          final slotId = spot['id'] as String; // e.g., "A-001"
          final status =
              spot['status'] as String; // "Available", "Booked", "Closed"

          print('  🅿️ Slot: $slotId - Status: $status');

          // Extract number from slot ID (A-001 -> 1)
          final numberMatch = RegExp(r'\d+').firstMatch(slotId);
          if (numberMatch != null) {
            final spaceNumber = int.parse(numberMatch.group(0)!);

            if (status == 'Booked') {
              bookedSpaceNumbers.add(spaceNumber);
            } else if (status == 'Closed') {
              closedSpaceNumbers.add(spaceNumber);
            }
          }
        }

        print('🟢 Booked spaces: $bookedSpaceNumbers');
        print('⚫ Closed spaces: $closedSpaceNumbers');

        setState(() {
          _reservedSpaces = {...bookedSpaceNumbers, ...closedSpaceNumbers};
          _parkingSpaces = List.generate(
            totalSpaces,
            (index) => ParkingSpace(number: index + 1, isAvailable: true),
          );
          _isLoading = false;
        });

        print('✅ Successfully loaded ${_parkingSpaces.length} spaces');
        print('🔴 Total reserved: ${_reservedSpaces.length}');
        print('✅ Successfully loaded ${_parkingSpaces.length} spaces');
        print('🔴 Total reserved: ${_reservedSpaces.length}');
      } else {
        print('❌ Failed to load parking data');
        setState(() {
          _errorMessage = result['message'] ?? 'Failed to load spaces';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Exception while loading spaces: $e');
      print('❌ Stack trace: ${StackTrace.current}');
      setState(() {
        _errorMessage = 'Error loading spaces: $e';
        _isLoading = false;
      });
    }
  }

  // ============================================================================
  // FIREBASE IMPLEMENTATION (KEPT AS REFERENCE - NOT USED)
  // ============================================================================
  /*
  // Get a stream of reserved space numbers from Firestore
  Stream<Set<int>> reservedSpacesStream(String parkingSpotId) {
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
  */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.green,
        elevation: 2,
        centerTitle: true,
        title: Text(
          'Available Spaces',
          style: const TextStyle(color: Colors.white, fontSize: 22),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(radius: 18, backgroundColor: Colors.white),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text(
              widget.parkingSpotName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Select a Space You Want to Book',
              style: TextStyle(
                fontSize: 16,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 40),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child:
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _errorMessage != null
                        ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 64,
                                color: Colors.red[300],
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
                                onPressed: _loadAvailableSpaces,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Retry'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        )
                        : GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 20,
                                mainAxisSpacing: 20,
                                childAspectRatio: 1.0,
                              ),
                          itemCount: _parkingSpaces.length,
                          itemBuilder: (context, index) {
                            final space = _parkingSpaces[index];
                            final isReserved = _reservedSpaces.contains(
                              space.number,
                            );

                            return ParkingSpaceCard(
                              space: space,
                              isSelected: selectedSpace == space.number,
                              isReserved: isReserved,
                              onTap: () {
                                if (isReserved) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Space ${space.number} is already reserved!',
                                      ),
                                      backgroundColor: Colors.red,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  return;
                                }

                                setState(() {
                                  selectedSpace = space.number;
                                });
                                HapticFeedback.selectionClick();

                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => BookSpaceScreen(
                                          selectedSpaceNumber: space.number,
                                          parkingSpotId: widget.parkingSpotId,
                                        ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: RichText(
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
            ),
          ],
        ),
      ),
    );

    // ============================================================================
    // FIREBASE IMPLEMENTATION (KEPT AS REFERENCE - NOT USED)
    // ============================================================================
    /*
    // Old implementation using StreamBuilder with Firebase
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.green,
        elevation: 2,
        centerTitle: true,
        title: Text(
          'Available Spaces',
          style: const TextStyle(color: Colors.white, fontSize: 22),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(radius: 18, backgroundColor: Colors.white),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text(
              widget.parkingSpotName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Select a Space You Want to Book',
              style: TextStyle(
                fontSize: 16,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 40),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: StreamBuilder<Set<int>>(
                  stream: reservedSpacesStream(widget.parkingSpotId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final reservedSpaces = snapshot.data ?? {};

                    return GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 20,
                            mainAxisSpacing: 20,
                            childAspectRatio: 1.0,
                          ),
                      itemCount: parkingSpaces.length,
                      itemBuilder: (context, index) {
                        final space = parkingSpaces[index];
                        final isReserved = reservedSpaces.contains(
                          space.number,
                        );

                        return ParkingSpaceCard(
                          space: space,
                          isSelected: selectedSpace == space.number,
                          isReserved: isReserved,
                          onTap: () {
                            if (isReserved) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Space ${space.number} is already reserved!',
                                  ),
                                  backgroundColor: Colors.red,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }

                            setState(() {
                              selectedSpace = space.number;
                            });
                            HapticFeedback.selectionClick();

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => BookSpaceScreen(
                                      selectedSpaceNumber: space.number,
                                      parkingSpotId: widget.parkingSpotId,
                                    ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: RichText(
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
            ),
          ],
        ),
      ),
    );
    */
  }
}

class ParkingSpace {
  final int number;
  final bool isAvailable;

  ParkingSpace({required this.number, required this.isAvailable});
}

class ParkingSpaceCard extends StatelessWidget {
  final ParkingSpace space;
  final bool isSelected;
  final bool isReserved;
  final VoidCallback onTap;

  const ParkingSpaceCard({
    super.key,
    required this.space,
    required this.isSelected,
    required this.isReserved,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: _getBackgroundColor(),
          borderRadius: BorderRadius.circular(24),
          border:
              isSelected && !isReserved
                  ? Border.all(color: const Color(0xFF4CAF50), width: 3)
                  : null,
          boxShadow: [
            BoxShadow(
              color:
                  isSelected && !isReserved
                      ? const Color(0xFF4CAF50).withValues(alpha: 0.3)
                      : Colors.black.withValues(alpha: 0.1),
              blurRadius: isSelected && !isReserved ? 12 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Center(
              child: Text(
                '${space.number}',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: _getTextColor(),
                ),
              ),
            ),
            if (isReserved)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 16),
                ),
              ),
            if (!isReserved && isSelected)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: Color(0xFF4CAF50),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 16),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _getBackgroundColor() {
    if (isReserved) return Colors.red[100]!;
    if (isSelected) return const Color(0xFFE8F5E8);
    return const Color(0xFFC8E6C9);
  }

  Color _getTextColor() {
    if (isReserved) return Colors.red[600]!;
    return const Color(0xFF4CAF50);
  }
}

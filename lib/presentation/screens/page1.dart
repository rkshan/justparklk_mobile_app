import 'package:flutter/material.dart';
import 'dart:async';
import 'parking_spots_list.dart'; // Import parking spots list screen
import 'reserved_spot.dart'; // Import reserved spots screen
import 'login.dart'; // Import login screen
import '../../data/services/auth_api.dart';
import '../../data/services/parking_api.dart';

class Page1 extends StatefulWidget {
  const Page1({super.key});

  @override
  State<Page1> createState() => _Page1State();
}

class _Page1State extends State<Page1> {
  final TextEditingController _searchController = TextEditingController();
  bool isMonthlySelected = true; // Default to Hourly/Daily selected
  String selectedDate = "Select Date";
  Timer? _cleanupTimer;
  bool _isSearching = false; // Loading state for search

  // List of Sri Lankan locations for suggestions
  final List<String> sriLankanLocations = [
    'colombo',
    'makubura',
    'Kandy',
    'Galle',
    'Jaffna',
    'Anuradhapura',
    'Negombo',
    'Trincomalee',
    'Batticaloa',
    'Matara',
    'Kurunegala',
    'Ratnapura',
    'Badulla',
    'Hambantota',
    'Kalutara',
  ];

  @override
  void initState() {
    super.initState();
    // Removed Firestore test spot creation and cleanup
  }

  @override
  void dispose() {
    _cleanupTimer?.cancel();
    super.dispose();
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
          'JustPark.LK',
          style: TextStyle(color: Colors.white, fontSize: 22),
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'signout') {
                // Clear JWT token
                AuthApi.jwtToken = null;
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const Login()),
                );
              }
            },
            itemBuilder:
                (BuildContext context) => [
                  const PopupMenuItem<String>(
                    value: 'profile',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Text('Profile'), Text('User Profile')],
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: 'signout',
                    child: Text('Sign Out'),
                  ),
                ],
            child: const Padding(
              padding: EdgeInsets.only(right: 16),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                child: Icon(Icons.person, color: Colors.green),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),

                // Main title
                RichText(
                  text: const TextSpan(
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                    children: [
                      TextSpan(
                        text: 'Find ',
                        style: TextStyle(color: Colors.green),
                      ),
                      TextSpan(
                        text: 'and ',
                        style: TextStyle(color: Colors.black),
                      ),
                      TextSpan(
                        text: 'book ',
                        style: TextStyle(color: Colors.green),
                      ),
                      TextSpan(
                        text: 'parking\nin seconds.',
                        style: TextStyle(color: Colors.black),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Main container
                Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 20,
                        spreadRadius: 0,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Toggle buttons
                      Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    isMonthlySelected = true;
                                  });
                                },
                                child: Container(
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color:
                                        isMonthlySelected
                                            ? Colors.green
                                            : Colors.transparent,
                                    borderRadius: BorderRadius.circular(25),
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Hourly/Daily',
                                      style: TextStyle(
                                        color:
                                            isMonthlySelected
                                                ? Colors.white
                                                : Colors.black,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    isMonthlySelected = false;
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Monthly booking is a future update!',
                                      ),
                                      backgroundColor: Colors.orange,
                                    ),
                                  );
                                },
                                child: Container(
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color:
                                        !isMonthlySelected
                                            ? Colors.green
                                            : Colors.transparent,
                                    borderRadius: BorderRadius.circular(25),
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Monthly',
                                      style: TextStyle(
                                        color:
                                            !isMonthlySelected
                                                ? Colors.white
                                                : Colors.black,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 25),

                      const Text(
                        'Book a parking space on a one-off basis.\nStarting from half an hour.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Location search
                      Container(
                        width: double.infinity,
                        height: 55,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 15),
                            Icon(
                              Icons.person,
                              color: Colors.grey[600],
                              size: 20,
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Autocomplete<String>(
                                optionsBuilder: (
                                  TextEditingValue textEditingValue,
                                ) {
                                  if (textEditingValue.text == '') {
                                    return const Iterable<String>.empty();
                                  }
                                  return sriLankanLocations.where((
                                    String option,
                                  ) {
                                    return option.toLowerCase().contains(
                                      textEditingValue.text.toLowerCase(),
                                    );
                                  });
                                },
                                onSelected: (String selection) {
                                  _searchController.text = selection;
                                },
                                fieldViewBuilder: (
                                  BuildContext context,
                                  TextEditingController
                                  fieldTextEditingController,
                                  FocusNode fieldFocusNode,
                                  VoidCallback onFieldSubmitted,
                                ) {
                                  // Sync the controllers
                                  fieldTextEditingController.text =
                                      _searchController.text;
                                  fieldTextEditingController.addListener(() {
                                    _searchController.text =
                                        fieldTextEditingController.text;
                                  });
                                  return TextField(
                                    controller: fieldTextEditingController,
                                    focusNode: fieldFocusNode,
                                    decoration: const InputDecoration(
                                      hintText: 'Where would you like to Park?',
                                      hintStyle: TextStyle(
                                        color: Colors.black87,
                                        fontSize: 16,
                                      ),
                                      border: InputBorder.none,
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 5),
                            Icon(
                              Icons.my_location,
                              color: Colors.green,
                              size: 20,
                            ),
                            const SizedBox(width: 20),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Date selector
                      GestureDetector(
                        onTap: () {
                          _showDatePicker(context);
                        },
                        child: Container(
                          width: double.infinity,
                          height: 55,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.green, width: 2),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 15),
                              Expanded(
                                child: Text(
                                  selectedDate,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down,
                                color: Colors.grey[600],
                                size: 20,
                              ),
                              const SizedBox(width: 15),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Search button
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: _isSearching ? null : _performSearch,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            elevation: 0,
                          ),
                          child:
                              _isSearching
                                  ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                  : const Text(
                                    'Search the best parking deals',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      // Reserved Spots button
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: () {
                            if (mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) => const ReservedSpotsScreen(),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'My Reservations',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 60),

                // Footer
                Center(
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(fontSize: 14),
                      children: [
                        TextSpan(
                          text: 'Powered by ',
                          style: TextStyle(color: Colors.black54),
                        ),
                        TextSpan(
                          text: 'JustPark.lk',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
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
        ),
      ),
    );
  }

  void _showDatePicker(BuildContext context) async {
    DateTime initialDate = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        selectedDate =
            "${picked.year}/${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  Future<void> _performSearch() async {
    if (_searchController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a location to search'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (selectedDate == "Select Date") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a date'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSearching = true;
    });

    try {
      // Call backend API to fetch parking spots
      final result = await ParkingApi.searchParking(
        area: _searchController.text.trim().toLowerCase(),
        date: selectedDate != "Select Date" ? selectedDate : null,
      );

      if (!mounted) return;

      setState(() {
        _isSearching = false;
      });

      if (result['success'] == true && result['data'] != null) {
        final spots = result['data'] as List;

        if (spots.isNotEmpty) {
          // Convert backend data to the format expected by ParkingSpotsListScreen
          final formattedSpots =
              spots.map((spot) {
                return {
                  'id': spot['id'],
                  'name': spot['title'] ?? 'Unnamed Parking',
                  'location': spot['location'] ?? 'Unknown Location',
                  'price': spot['price_per_hour'] ?? 0,
                  'available_slots': spot['available_slots'] ?? 0,
                  'total_slots': spot['total_slots'] ?? 0,
                  'contact_name': spot['contact_name'] ?? '',
                  'contact_number': spot['contact_number'] ?? '',
                  'latitude': spot['latitude'],
                  'longitude': spot['longitude'],
                };
              }).toList();

          // Navigate to parking spots list screen with the search results
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => ParkingSpotsListScreen(spots: formattedSpots),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No parking spots found for this location'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to search parking'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to fetch parking spots'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }
}

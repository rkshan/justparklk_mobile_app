import 'package:flutter/material.dart';
import 'parking_spot.dart';

class ParkingSpotsListScreen extends StatelessWidget {
  final List<Map<String, dynamic>> spots;

  const ParkingSpotsListScreen({super.key, required this.spots});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.green,
        elevation: 2,
        centerTitle: true,
        title: const Text(
          'Available Parking Spots',
          style: TextStyle(color: Colors.white, fontSize: 22),
        ),
      ),
      body:
          spots.isEmpty
              ? const Center(
                child: Text(
                  'No parking spots found for this location.',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              )
              : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: spots.length,
                itemBuilder: (context, index) {
                  final spot = spots[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: const Icon(
                        Icons.local_parking,
                        color: Colors.green,
                        size: 32,
                      ),
                      title: Text(
                        spot['name'] ?? 'Unnamed Spot',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            spot['location'] ?? '',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 4),
                          if (spot['contact_name'] != null &&
                              spot['contact_name'] != '')
                            Text(
                              'Contact: ${spot['contact_name']} ${spot['contact_number'] ?? ''}',
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 14,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                'Rs${spot['price'] ?? 0}/hr',
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Text(
                                'Available: ${spot['available_slots'] ?? 0}/${spot['total_slots'] ?? 0}',
                                style: TextStyle(
                                  color: Colors.blue[700],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios,
                        color: Colors.grey,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ParkingSpotScreen(spot: spot),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
    );
  }
}

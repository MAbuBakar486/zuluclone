import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../app_constants.dart';

class LocationSharingScreen extends StatefulWidget {
  const LocationSharingScreen({super.key});

  @override
  State<LocationSharingScreen> createState() => _LocationSharingScreenState();
}

class _LocationSharingScreenState extends State<LocationSharingScreen> {
  Position? _currentPosition;
  bool _isLoading = true;
  String _errorMsg = '';
  GoogleMapController? _mapController;
  
  // List of nearby places loaded dynamically once GPS is obtained
  List<Map<String, dynamic>> _nearbyPlaces = [];

  @override
  void initState() {
    super.initState();
    _getLocation();
  }

  Future<void> _getLocation() async {
    setState(() {
      _isLoading = true;
      _errorMsg = '';
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied.');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied.');
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
        _isLoading = false;
        _buildNearbyPlaces(position.latitude, position.longitude);
        _mapController?.animateCamera(
          CameraUpdate.newLatLng(LatLng(position.latitude, position.longitude)),
        );
      });
    } catch (e) {
      setState(() {
        // Fallback mock coordinates if GPS fails/permission denied (e.g., London)
        _currentPosition = Position(
          latitude: 51.5074,
          longitude: -0.1278,
          timestamp: DateTime.now(),
          accuracy: 15.0,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );
        _isLoading = false;
        _errorMsg = e.toString();
        _buildNearbyPlaces(51.5074, -0.1278);
      });
    }
  }

  void _buildNearbyPlaces(double lat, double lng) {
    _nearbyPlaces = [
      {
        'name': 'Zulu Cafe & Bistro',
        'address': '12 Main Street, City Centre',
        'latitude': lat + 0.0012,
        'longitude': lng - 0.0008,
      },
      {
        'name': 'Tech Hub Coworking Space',
        'address': 'Block 4B, Innovation District',
        'latitude': lat - 0.0007,
        'longitude': lng + 0.0015,
      },
      {
        'name': 'Central Railway Station',
        'address': 'Station Plaza, Central Terminal',
        'latitude': lat + 0.0031,
        'longitude': lng - 0.0024,
      },
      {
        'name': 'Greenwood Public Park',
        'address': 'Park Avenue & West Boulevard',
        'latitude': lat - 0.0025,
        'longitude': lng - 0.0019,
      },
      {
        'name': 'City General Hospital',
        'address': '🏥 45 Healthcare Lane',
        'latitude': lat + 0.0022,
        'longitude': lng + 0.0028,
      },
    ];
  }

  void _shareLiveLocation() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Share Live Location',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Participants in this chat will see your location in real-time. You can stop sharing at any time.',
                style: TextStyle(color: zuluappGrey, fontSize: 13),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildLiveDurationOption('15 Min', const Duration(minutes: 15)),
                  _buildLiveDurationOption('1 Hour', const Duration(hours: 1)),
                  _buildLiveDurationOption('8 Hours', const Duration(hours: 8)),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLiveDurationOption(String label, Duration duration) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: zuluappPRIMARYcolor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: () {
        Navigator.pop(context); // Close sheet
        Navigator.pop(context, {
          'latitude': _currentPosition?.latitude,
          'longitude': _currentPosition?.longitude,
          'isLive': true,
          'duration': duration,
          'name': 'Live Location',
        });
      },
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? zuluappWhite : zuluappBlack;

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
        foregroundColor: Colors.white,
        title: const Text('Share Location'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _getLocation,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Real Google Map View
                SizedBox(
                  height: 250,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: LatLng(
                            _currentPosition?.latitude ?? 51.5074,
                            _currentPosition?.longitude ?? -0.1278,
                          ),
                          zoom: 15,
                        ),
                        onMapCreated: (controller) {
                          _mapController = controller;
                          if (isDark) {
                            _mapController?.setMapStyle(_darkMapStyle);
                          }
                        },
                        myLocationEnabled: true,
                        myLocationButtonEnabled: false,
                        markers: {
                          Marker(
                            markerId: const MarkerId('current_pos'),
                            position: LatLng(
                              _currentPosition?.latitude ?? 51.5074,
                              _currentPosition?.longitude ?? -0.1278,
                            ),
                          ),
                        },
                      ),
                      // Calibration / GPS Button Overlay
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: FloatingActionButton.small(
                          heroTag: 'gps_btn',
                          backgroundColor: isDark ? Colors.grey[800] : Colors.white,
                          child: Icon(Icons.my_location, color: zuluappPRIMARYcolor),
                          onPressed: _getLocation,
                        ),
                      ),
                      if (_errorMsg.isNotEmpty)
                        Positioned(
                          top: 12,
                          left: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.warning_amber, size: 16),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'GPS error. Showing fallback location.',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Main options
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: zuluappPRIMARYcolor.withOpacity(0.1),
                    child: Icon(Icons.share_location, color: zuluappPRIMARYcolor),
                  ),
                  title: Text(
                    'Share Live Location',
                    style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
                  ),
                  subtitle: Text('Updates your position in real-time', style: TextStyle(color: zuluappGrey, fontSize: 12)),
                  onTap: _shareLiveLocation,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green.withOpacity(0.1),
                    child: const Icon(Icons.my_location, color: Colors.green),
                  ),
                  title: Text(
                    'Send Your Current Location',
                    style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
                  ),
                  subtitle: Text(
                    'Accurate to ${_currentPosition?.accuracy.toStringAsFixed(1) ?? "10"} meters',
                    style: TextStyle(color: zuluappGrey, fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(context, {
                      'latitude': _currentPosition?.latitude,
                      'longitude': _currentPosition?.longitude,
                      'isLive': false,
                      'name': 'Current Location',
                    });
                  },
                ),

                // Nearby places header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: isDark ? Colors.white10 : Colors.black.withOpacity(0.03),
                  child: Text(
                    'NEARBY PLACES',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: zuluappGrey,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),

                // Nearby places list
                Expanded(
                  child: ListView.builder(
                    itemCount: _nearbyPlaces.length,
                    itemBuilder: (context, index) {
                      final place = _nearbyPlaces[index];
                      return ListTile(
                        leading: const Icon(Icons.place, color: Colors.blue),
                        title: Text(
                          place['name'],
                          style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                        ),
                        subtitle: Text(
                          place['address'],
                          style: TextStyle(color: zuluappGrey, fontSize: 12),
                        ),
                        onTap: () {
                          Navigator.pop(context, {
                            'latitude': place['latitude'],
                            'longitude': place['longitude'],
                            'isLive': false,
                            'name': place['name'],
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  // Dark Map Style JSON
  static const String _darkMapStyle = '''
[
  {
    "elementType": "geometry",
    "stylers": [
      {
        "color": "#212121"
      }
    ]
  },
  {
    "elementType": "labels.icon",
    "stylers": [
      {
        "visibility": "off"
      }
    ]
  },
  {
    "elementType": "labels.text.fill",
    "stylers": [
      {
        "color": "#757575"
      }
    ]
  },
  {
    "elementType": "labels.text.stroke",
    "stylers": [
      {
        "color": "#212121"
      }
    ]
  },
  {
    "featureType": "administrative",
    "elementType": "geometry",
    "stylers": [
      {
        "color": "#757575"
      }
    ]
  },
  {
    "featureType": "administrative.country",
    "elementType": "labels.text.fill",
    "stylers": [
      {
        "color": "#9e9e9e"
      }
    ]
  },
  {
    "featureType": "administrative.land_parcel",
    "stylers": [
      {
        "visibility": "off"
      }
    ]
  },
  {
    "featureType": "administrative.locality",
    "elementType": "labels.text.fill",
    "stylers": [
      {
        "color": "#bdbdbd"
      }
    ]
  },
  {
    "featureType": "poi",
    "elementType": "labels.text.fill",
    "stylers": [
      {
        "color": "#757575"
      }
    ]
  },
  {
    "featureType": "poi.park",
    "elementType": "geometry",
    "stylers": [
      {
        "color": "#181818"
      }
    ]
  },
  {
    "featureType": "poi.park",
    "elementType": "labels.text.fill",
    "stylers": [
      {
        "color": "#616161"
      }
    ]
  },
  {
    "featureType": "poi.park",
    "elementType": "labels.text.stroke",
    "stylers": [
      {
        "color": "#1b1b1b"
      }
    ]
  },
  {
    "featureType": "road",
    "elementType": "geometry.fill",
    "stylers": [
      {
        "color": "#2c2c2c"
      }
    ]
  },
  {
    "featureType": "road",
    "elementType": "labels.text.fill",
    "stylers": [
      {
        "color": "#8a8a8a"
      }
    ]
  },
  {
    "featureType": "road.arterial",
    "elementType": "geometry",
    "stylers": [
      {
        "color": "#373737"
      }
    ]
  },
  {
    "featureType": "road.highway",
    "elementType": "geometry",
    "stylers": [
      {
        "color": "#3c3c3c"
      }
    ]
  },
  {
    "featureType": "road.highway.controlled_access",
    "elementType": "geometry",
    "stylers": [
      {
        "color": "#4e4e4e"
      }
    ]
  },
  {
    "featureType": "road.local",
    "elementType": "labels.text.fill",
    "stylers": [
      {
        "color": "#616161"
      }
    ]
  },
  {
    "featureType": "transit",
    "elementType": "labels.text.fill",
    "stylers": [
      {
        "color": "#757575"
      }
    ]
  },
  {
    "featureType": "water",
    "elementType": "geometry",
    "stylers": [
      {
        "color": "#000000"
      }
    ]
  },
  {
    "featureType": "water",
    "elementType": "labels.text.fill",
    "stylers": [
      {
        "color": "#3d3d3d"
      }
    ]
  }
]
''';
}

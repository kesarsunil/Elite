import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class StudentLocation {
  final double latitude;
  final double longitude;
  final double? accuracy;
  final String mapsUrl;
  final String source; // 'gps' or 'network_ip'
  final String? addressDescription;

  const StudentLocation({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    required this.mapsUrl,
    required this.source,
    this.addressDescription,
  });

  Map<String, dynamic> toMap() => {
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
        'mapsUrl': mapsUrl,
        'source': source,
        'addressDescription': addressDescription,
      };

  factory StudentLocation.fromMap(Map<String, dynamic> map) {
    final lat = (map['latitude'] as num?)?.toDouble() ?? 0.0;
    final lng = (map['longitude'] as num?)?.toDouble() ?? 0.0;
    return StudentLocation(
      latitude: lat,
      longitude: lng,
      accuracy: (map['accuracy'] as num?)?.toDouble(),
      mapsUrl: map['mapsUrl']?.toString() ??
          'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
      source: map['source']?.toString() ?? 'unknown',
      addressDescription: map['addressDescription']?.toString(),
    );
  }
}

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  /// Fetch the student's accurate live location
  Future<StudentLocation?> getCurrentLocation() async {
    try {
      // 1. Check if location services are enabled on device
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (kDebugMode) {
          print('⚠️ Location services disabled on device, checking fallback...');
        }
      }

      // 2. Check and request location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        try {
          final position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 10),
            ),
          );

          final mapsUrl =
              'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}';

          return StudentLocation(
            latitude: position.latitude,
            longitude: position.longitude,
            accuracy: position.accuracy,
            mapsUrl: mapsUrl,
            source: 'gps',
            addressDescription:
                'Accurate GPS (${position.accuracy.toStringAsFixed(1)}m precision)',
          );
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Failed to get live GPS position: $e, trying last known...');
          }

          // Fallback to last known position
          final lastKnown = await Geolocator.getLastKnownPosition();
          if (lastKnown != null) {
            final mapsUrl =
                'https://www.google.com/maps/search/?api=1&query=${lastKnown.latitude},${lastKnown.longitude}';
            return StudentLocation(
              latitude: lastKnown.latitude,
              longitude: lastKnown.longitude,
              accuracy: lastKnown.accuracy,
              mapsUrl: mapsUrl,
              source: 'gps_cached',
              addressDescription: 'Last known GPS position',
            );
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Location service error: $e');
      }
    }

    // 3. Fallback: IP-based approximate location if GPS is unavailable
    try {
      final res = await http
          .get(Uri.parse('https://ipapi.co/json/'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as Map<String, dynamic>;
        final lat = (data['latitude'] as num?)?.toDouble();
        final lng = (data['longitude'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          final city = data['city'] ?? '';
          final region = data['region'] ?? '';
          final mapsUrl =
              'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
          return StudentLocation(
            latitude: lat,
            longitude: lng,
            accuracy: 1000.0,
            mapsUrl: mapsUrl,
            source: 'network_ip',
            addressDescription: '$city, $region (Network approximate)',
          );
        }
      }
    } catch (_) {}

    return null;
  }

  /// Open external Google Maps app or browser to view coordinates and navigate
  Future<bool> openMap(double latitude, double longitude) async {
    if (latitude == 0.0 && longitude == 0.0) {
      if (kDebugMode) {
        print('⚠️ Cannot open map: coordinates are (0,0)');
      }
      return false;
    }

    final webUrl = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude');
    final geoUri = Uri.parse('geo:$latitude,$longitude?q=$latitude,$longitude');
    final navUri = Uri.parse('google.navigation:q=$latitude,$longitude');

    // Attempt 1: Google Navigation Intent (launches Google Maps in navigation mode)
    try {
      if (await canLaunchUrl(navUri)) {
        final ok =
            await launchUrl(navUri, mode: LaunchMode.externalApplication);
        if (ok) return true;
      }
    } catch (_) {}

    // Attempt 2: Standard geo URI (opens native map app)
    try {
      if (await canLaunchUrl(geoUri)) {
        final ok =
            await launchUrl(geoUri, mode: LaunchMode.externalApplication);
        if (ok) return true;
      }
    } catch (_) {}

    // Attempt 3: Google Maps Web Search in external app (opens Google Maps app if installed, or browser)
    try {
      final ok =
          await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      if (ok) return true;
    } catch (_) {}

    // Attempt 4: Launch web URL directly without externalApplication flag
    try {
      final ok = await launchUrl(webUrl, mode: LaunchMode.platformDefault);
      if (ok) return true;
    } catch (_) {}

    // Attempt 5: Fallback in-app browser view
    try {
      return await launchUrl(webUrl, mode: LaunchMode.inAppWebView);
    } catch (e) {
      if (kDebugMode) {
        print('❌ All map launch attempts failed: $e');
      }
      return false;
    }
  }

  /// Start streaming real-time live location updates
  StreamSubscription<Position>? startLiveTracking({
    required Function(Position position) onLocationUpdate,
  }) {
    try {
      return Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5, // update every 5 meters moved
        ),
      ).listen(onLocationUpdate);
    } catch (e) {
      if (kDebugMode) {
        print('Error starting position stream: $e');
      }
      return null;
    }
  }
}


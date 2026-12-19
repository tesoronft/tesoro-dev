import 'dart:async';
import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

typedef NavigationLocationCallback = FutureOr<void> Function(LatLng current);

class NavigationLiveTrackingService {
  StreamSubscription<Position>? _positionStream;

  bool get isTracking => _positionStream != null;

  Future<void> startTracking({
    required NavigationLocationCallback onLocation,
  }) async {
    await stopTracking();

    final locationSettings = Platform.isAndroid
        ? AndroidSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            distanceFilter: 8,
            intervalDuration: const Duration(seconds: 3),
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: 'Tesoro treasure navigation',
              notificationText:
                  'Tesoro is checking your arrival at the treasure location.',
              notificationChannelName: 'Treasure navigation',
              enableWakeLock: true,
              setOngoing: true,
            ),
          )
        : Platform.isIOS
            ? AppleSettings(
                accuracy: LocationAccuracy.bestForNavigation,
                activityType: ActivityType.automotiveNavigation,
                distanceFilter: 8,
                pauseLocationUpdatesAutomatically: false,
                allowBackgroundLocationUpdates: true,
                showBackgroundLocationIndicator: true,
              )
            : const LocationSettings(
                accuracy: LocationAccuracy.bestForNavigation,
                distanceFilter: 8,
              );

    _positionStream = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((position) {
      Future.sync(
        () => onLocation(LatLng(position.latitude, position.longitude)),
      );
    });
  }

  Future<void> stopTracking() async {
    final stream = _positionStream;
    _positionStream = null;
    await stream?.cancel();
  }

  Future<void> dispose() async {
    await stopTracking();
  }
}

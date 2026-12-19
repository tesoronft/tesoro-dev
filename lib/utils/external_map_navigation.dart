import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

enum ExternalMapProvider { apple, google, waze }

class ExternalMapNavigation {
  static Future<bool> openDirections({
    required ExternalMapProvider provider,
    required double latitude,
    required double longitude,
  }) async {
    final destination = '$latitude,$longitude';
    late final Uri uri;

    switch (provider) {
      case ExternalMapProvider.apple:
        uri = Uri.parse(
          'https://maps.apple.com/?daddr=$destination&dirflg=d',
        );
        break;
      case ExternalMapProvider.google:
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
          final appUri = Uri.parse(
            'comgooglemaps://?daddr=$destination&directionsmode=driving',
          );
          if (await canLaunchUrl(appUri)) {
            return launchUrl(appUri, mode: LaunchMode.externalApplication);
          }
        }
        uri = Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': destination,
          'travelmode': 'driving',
        });
        break;
      case ExternalMapProvider.waze:
        final appUri = Uri.parse('waze://?ll=$destination&navigate=yes');
        if (await canLaunchUrl(appUri)) {
          return launchUrl(appUri, mode: LaunchMode.externalApplication);
        }
        uri = Uri.https('waze.com', '/ul', {
          'll': destination,
          'navigate': 'yes',
        });
        break;
    }

    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

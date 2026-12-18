import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openGoogleMapsRoute(
  BuildContext context, {
  required double destinationLat,
  required double destinationLng,
  double? originLat,
  double? originLng,
  bool transit = true,
}) async {
  final url = Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '$destinationLat,$destinationLng',
    if (originLat != null && originLng != null)
      'origin': '$originLat,$originLng',
    'travelmode': transit ? 'transit' : 'walking',
  });
  try {
    if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
  } catch (_) {
    // Show launch failure below.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tidak bisa membuka Google Maps.')),
    );
  }
}

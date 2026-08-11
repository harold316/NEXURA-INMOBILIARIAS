import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:map_launcher/map_launcher.dart';

import '../core/errors/app_failure.dart';

/// Helpers de integración externa (WhatsApp, teléfono, mapas, compartir).
class ContactHelper {
  ContactHelper._();

  static Future<void> openWhatsApp({
    required String phone,
    String message = 'Hola, me interesa una propiedad en NEXURA.',
  }) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse(
      'https://wa.me/$clean?text=${Uri.encodeComponent(message)}',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw const NetworkFailure('No se pudo abrir WhatsApp.');
    }
  }

  static Future<void> callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (!await launchUrl(uri)) {
      throw const NetworkFailure('No se pudo iniciar la llamada.');
    }
  }

  static Future<void> sendEmail({
    required String email,
    required String subject,
    required String body,
  }) async {
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': subject, 'body': body},
    );
    if (!await launchUrl(uri)) {
      throw const NetworkFailure('No se pudo abrir el correo.');
    }
  }

  static Future<void> shareProperty({
    required String title,
    required String price,
    required String propertyId,
  }) async {
    await Share.share(
      'Mira esta propiedad en NEXURA:\n$title\n$price\nID: $propertyId',
      subject: title,
    );
  }

  static Future<void> openDirections({
    required double latitude,
    required double longitude,
    String title = 'Propiedad',
  }) async {
    final available = await MapLauncher.installedMaps;
    if (available.isEmpty) {
      final uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude',
      );
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    await available.first.showDirections(
      destination: Coords(latitude, longitude),
      destinationTitle: title,
    );
  }

  static Future<void> openMap({
    required double latitude,
    required double longitude,
    String title = 'Propiedad',
  }) async {
    final available = await MapLauncher.installedMaps;
    if (available.isEmpty) {
      final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
      );
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    await available.first.showMarker(
      coords: Coords(latitude, longitude),
      title: title,
    );
  }
}

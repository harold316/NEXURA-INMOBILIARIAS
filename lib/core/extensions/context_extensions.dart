import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/enums.dart';

/// Extensiones de utilidad sobre String.
extension StringX on String {
  String get capitalize {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }

  String get digitsOnly => replaceAll(RegExp(r'[^0-9+]'), '');

  bool get isValidEmail {
    return RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$').hasMatch(this);
  }

  bool get isValidPhone => digitsOnly.length >= 8;
}

/// Extensiones de DateTime.
extension DateTimeX on DateTime {
  String get shortDate => DateFormat('dd/MM/yyyy').format(this);
  String get longDate => DateFormat("d 'de' MMMM yyyy", 'es').format(this);
  String get relative {
    final diff = DateTime.now().difference(this);
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inHours < 1) return 'Hace ${diff.inMinutes} min';
    if (diff.inDays < 1) return 'Hace ${diff.inHours} h';
    if (diff.inDays < 7) return 'Hace ${diff.inDays} d';
    return shortDate;
  }
}

/// Extensiones de BuildContext.
extension ContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => theme.colorScheme;
  TextTheme get texts => theme.textTheme;
  MediaQueryData get mq => MediaQuery.of(this);
  bool get isWide => mq.size.width >= 700;

  void showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(this).hideCurrentSnackBar();
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? colors.error : null,
      ),
    );
  }
}

/// Mapeo de PropertyType a IconData.
extension PropertyTypeIcon on PropertyType {
  IconData get icon {
    switch (this) {
      case PropertyType.casa:
        return Icons.home_rounded;
      case PropertyType.departamento:
        return Icons.apartment_rounded;
      case PropertyType.terreno:
        return Icons.terrain_rounded;
      case PropertyType.oficina:
        return Icons.business_center_rounded;
      case PropertyType.localComercial:
        return Icons.storefront_rounded;
      case PropertyType.quinta:
        return Icons.villa_rounded;
      case PropertyType.galpon:
        return Icons.warehouse_rounded;
    }
  }
}

/// Color según estado de propiedad.
extension PropertyStatusColor on PropertyStatus {
  Color color(ColorScheme scheme) {
    switch (this) {
      case PropertyStatus.disponible:
        return const Color(0xFF2E7D4F);
      case PropertyStatus.vendido:
        return const Color(0xFFB91C1C);
      case PropertyStatus.alquilado:
        return const Color(0xFF1D4ED8);
      case PropertyStatus.reservado:
        return const Color(0xFFD97706);
      case PropertyStatus.pendiente:
        return scheme.outline;
      case PropertyStatus.rechazado:
        return scheme.error;
    }
  }
}

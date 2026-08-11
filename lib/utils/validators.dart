import '../models/enums.dart';

/// Validadores reutilizables para formularios.
class Validators {
  Validators._();

  static String? required(String? value, [String field = 'Campo']) {
    if (value == null || value.trim().isEmpty) {
      return '$field es obligatorio';
    }
    return null;
  }

  static String? email(String? value) {
    final base = required(value, 'Correo');
    if (base != null) return base;
    final emailRegex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(value!.trim())) {
      return 'Correo no válido';
    }
    return null;
  }

  static String? password(String? value, {int min = 6}) {
    final base = required(value, 'Contraseña');
    if (base != null) return base;
    if (value!.length < min) {
      return 'Mínimo $min caracteres';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final base = required(value, 'Confirmación');
    if (base != null) return base;
    if (value != original) return 'Las contraseñas no coinciden';
    return null;
  }

  static String? phone(String? value) {
    final base = required(value, 'Teléfono');
    if (base != null) return base;
    final digits = value!.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.length < 8) return 'Teléfono no válido';
    return null;
  }

  static String? price(String? value) {
    final base = required(value, 'Precio');
    if (base != null) return base;
    final parsed = double.tryParse(value!.replaceAll(',', '.'));
    if (parsed == null || parsed < 0) return 'Precio inválido';
    return null;
  }

  static String? positiveNumber(String? value, [String field = 'Valor']) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = double.tryParse(value.replaceAll(',', '.'));
    if (parsed == null || parsed < 0) return '$field inválido';
    return null;
  }

  static String? coordinate(String? value, [String field = 'Coordenada']) {
    final base = required(value, field);
    if (base != null) return base;
    final parsed = double.tryParse(value!.replaceAll(',', '.'));
    if (parsed == null) return '$field inválida';
    return null;
  }
}

/// Helpers de formato.
class Formatters {
  Formatters._();

  static String money(double amount, Currency currency) {
    final fixed = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
    return '${currency.symbol} $fixed';
  }

  static String area(double value) {
    if (value <= 0) return '—';
    return '${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 1)} m²';
  }
}

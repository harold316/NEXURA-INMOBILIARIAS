/// Mensajes de error centralizados y tipados.
sealed class AppFailure implements Exception {
  const AppFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class AuthFailure extends AppFailure {
  const AuthFailure(super.message, {super.code});

  factory AuthFailure.fromCode(String code) {
    switch (code) {
      case 'user-not-found':
        return AuthFailure('No existe una cuenta con este correo.', code: code);
      case 'wrong-password':
      case 'invalid-credential':
        return AuthFailure('Correo o contraseña incorrectos.', code: code);
      case 'email-already-in-use':
        return AuthFailure('Este correo ya está registrado.', code: code);
      case 'weak-password':
        return AuthFailure(
          'La contraseña debe tener al menos 6 caracteres.',
          code: code,
        );
      case 'invalid-email':
        return AuthFailure('El correo no es válido.', code: code);
      case 'user-disabled':
        return AuthFailure('Esta cuenta ha sido deshabilitada.', code: code);
      case 'too-many-requests':
        return AuthFailure('Demasiados intentos. Intenta más tarde.', code: code);
      case 'network-request-failed':
        return AuthFailure('Sin conexión a internet.', code: code);
      default:
        return AuthFailure('Error de autenticación: $code', code: code);
    }
  }
}

class FirestoreFailure extends AppFailure {
  const FirestoreFailure(super.message, {super.code});
}

class StorageFailure extends AppFailure {
  const StorageFailure(super.message, {super.code});
}

class NetworkFailure extends AppFailure {
  const NetworkFailure([super.message = 'Sin conexión a internet.']);
}

class PermissionFailure extends AppFailure {
  const PermissionFailure([super.message = 'No tienes permisos para esta acción.']);
}

class NotFoundFailure extends AppFailure {
  const NotFoundFailure([super.message = 'Recurso no encontrado.']);
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

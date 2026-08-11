/// Roles de usuario de la plataforma.
enum UserRole {
  admin,
  agent,
  user;

  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Administrador';
      case UserRole.agent:
        return 'Agente';
      case UserRole.user:
        return 'Usuario';
    }
  }

  static UserRole fromString(String? value) {
    return UserRole.values.firstWhere(
      (e) => e.name == value,
      orElse: () => UserRole.user,
    );
  }

  bool get canManageUsers => this == UserRole.admin;
  bool get canApproveProperties => this == UserRole.admin;
  bool get canDeleteAnyProperty => this == UserRole.admin;
  bool get canCreateProperty => this == UserRole.admin || this == UserRole.agent;
}

/// Tipo de inmueble.
enum PropertyType {
  casa,
  departamento,
  terreno,
  oficina,
  localComercial,
  quinta,
  galpon;

  String get label {
    switch (this) {
      case PropertyType.casa:
        return 'Casa';
      case PropertyType.departamento:
        return 'Departamento';
      case PropertyType.terreno:
        return 'Terreno';
      case PropertyType.oficina:
        return 'Oficina';
      case PropertyType.localComercial:
        return 'Local Comercial';
      case PropertyType.quinta:
        return 'Quinta';
      case PropertyType.galpon:
        return 'Galpón';
    }
  }

  IconDataProxy get iconName {
    switch (this) {
      case PropertyType.casa:
        return IconDataProxy.home;
      case PropertyType.departamento:
        return IconDataProxy.apartment;
      case PropertyType.terreno:
        return IconDataProxy.terrain;
      case PropertyType.oficina:
        return IconDataProxy.office;
      case PropertyType.localComercial:
        return IconDataProxy.store;
      case PropertyType.quinta:
        return IconDataProxy.villa;
      case PropertyType.galpon:
        return IconDataProxy.warehouse;
    }
  }

  static PropertyType fromString(String? value) {
    return PropertyType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PropertyType.casa,
    );
  }
}

/// Proxy ligero para nombres de iconos (evita importar Flutter en enums puros).
enum IconDataProxy { home, apartment, terrain, office, store, villa, warehouse }

/// Operación comercial.
enum PropertyOperation {
  venta,
  alquiler;

  String get label => this == PropertyOperation.venta ? 'Venta' : 'Alquiler';

  static PropertyOperation fromString(String? value) {
    return PropertyOperation.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PropertyOperation.venta,
    );
  }
}

/// Moneda.
enum Currency {
  usd,
  bs;

  String get symbol => this == Currency.usd ? 'USD' : 'Bs';
  String get label => this == Currency.usd ? 'Dólares (USD)' : 'Bolivianos (Bs)';

  static Currency fromString(String? value) {
    return Currency.values.firstWhere(
      (e) => e.name == value,
      orElse: () => Currency.usd,
    );
  }
}

/// Estado de publicación / comercialización.
enum PropertyStatus {
  pendiente,
  disponible,
  vendido,
  alquilado,
  reservado,
  rechazado;

  String get label {
    switch (this) {
      case PropertyStatus.pendiente:
        return 'Pendiente';
      case PropertyStatus.disponible:
        return 'Disponible';
      case PropertyStatus.vendido:
        return 'Vendido';
      case PropertyStatus.alquilado:
        return 'Alquilado';
      case PropertyStatus.reservado:
        return 'Reservado';
      case PropertyStatus.rechazado:
        return 'Rechazado';
    }
  }

  static PropertyStatus fromString(String? value) {
    return PropertyStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PropertyStatus.pendiente,
    );
  }

  bool get isPublic =>
      this == PropertyStatus.disponible || this == PropertyStatus.reservado;
}

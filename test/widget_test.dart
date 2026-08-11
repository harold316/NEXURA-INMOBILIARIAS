import 'package:flutter_test/flutter_test.dart';

import 'package:nexura/models/enums.dart';
import 'package:nexura/models/property_model.dart';
import 'package:nexura/utils/validators.dart';

void main() {
  group('Validators', () {
    test('email válido', () {
      expect(Validators.email('demo@nexura.com'), isNull);
      expect(Validators.email('malo'), isNotNull);
    });

    test('password mínima', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });
  });

  group('Property model', () {
    test('fromMap / formattedPrice', () {
      final property = Property.fromMap({
        'title': 'Casa en Equipetrol',
        'description': 'Hermosa casa',
        'type': 'casa',
        'operation': 'venta',
        'price': 185000,
        'currency': 'usd',
        'city': 'Santa Cruz',
        'zone': 'Equipetrol',
        'address': 'Calle 1',
        'latitude': -17.78,
        'longitude': -63.18,
        'agentId': 'a1',
        'status': 'disponible',
        'isApproved': true,
        'photos': <String>[],
      }, 'p1');

      expect(property.id, 'p1');
      expect(property.type, PropertyType.casa);
      expect(property.formattedPrice, 'USD 185000');
      expect(property.isVisibleToPublic, isTrue);
    });
  });

  group('UserRole permissions', () {
    test('admin puede administrar usuarios', () {
      expect(UserRole.admin.canManageUsers, isTrue);
      expect(UserRole.agent.canManageUsers, isFalse);
      expect(UserRole.user.canCreateProperty, isFalse);
      expect(UserRole.agent.canCreateProperty, isTrue);
    });
  });
}

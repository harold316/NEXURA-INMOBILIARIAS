import 'package:firebase_auth/firebase_auth.dart';

import '../core/errors/app_failure.dart';
import '../models/enums.dart';
import '../models/user_model.dart';
import 'firestore_service.dart';

/// Servicio de autenticación con Firebase Auth.
class AuthService {
  AuthService({
    FirebaseAuth? auth,
    required FirestoreService firestoreService,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestoreService;

  final FirebaseAuth _auth;
  final FirestoreService _firestore;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentFirebaseUser => _auth.currentUser;

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null) {
        throw const AuthFailure('No se pudo iniciar sesión.');
      }
      final user = await _firestore.getUser(uid);
      if (user == null) {
        throw const AuthFailure('Perfil de usuario no encontrado.');
      }
      if (!user.isActive) {
        await _auth.signOut();
        throw const AuthFailure('Tu cuenta está deshabilitada.');
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code);
    }
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    UserRole role = UserRole.user,
    String whatsapp = '',
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null) {
        throw const AuthFailure('No se pudo crear la cuenta.');
      }
      await credential.user!.updateDisplayName(name.trim());

      final user = AppUser(
        id: uid,
        email: email.trim(),
        name: name.trim(),
        role: role,
        phone: phone.trim(),
        whatsapp: whatsapp.trim().isEmpty ? phone.trim() : whatsapp.trim(),
        createdAt: DateTime.now(),
      );
      await _firestore.createUser(user);
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code);
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code);
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> updatePassword(String newPassword) async {
    try {
      await _auth.currentUser?.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code);
    }
  }
}

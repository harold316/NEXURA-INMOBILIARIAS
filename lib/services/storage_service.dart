import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_failure.dart';

/// Resultado de subida con progreso.
typedef UploadProgress = void Function(double progress);

/// Servicio de Firebase Storage para imágenes y videos.
class StorageService {
  StorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;
  final _uuid = const Uuid();

  Future<String> uploadPropertyImage({
    required File file,
    required String propertyId,
    UploadProgress? onProgress,
  }) async {
    try {
      final name = '${_uuid.v4()}.jpg';
      final ref = _storage
          .ref()
          .child(AppConstants.propertyImagesPath)
          .child(propertyId)
          .child(name);

      final uploadTask = ref.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      uploadTask.snapshotEvents.listen((event) {
        if (event.totalBytes > 0) {
          onProgress?.call(event.bytesTransferred / event.totalBytes);
        }
      });

      final snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw StorageFailure('Error al subir imagen: $e');
    }
  }

  Future<List<String>> uploadPropertyImages({
    required List<File> files,
    required String propertyId,
    UploadProgress? onProgress,
  }) async {
    final urls = <String>[];
    for (var i = 0; i < files.length; i++) {
      final url = await uploadPropertyImage(
        file: files[i],
        propertyId: propertyId,
        onProgress: (p) {
          final overall = (i + p) / files.length;
          onProgress?.call(overall);
        },
      );
      urls.add(url);
    }
    return urls;
  }

  Future<String> uploadPropertyVideo({
    required File file,
    required String propertyId,
    UploadProgress? onProgress,
  }) async {
    try {
      final name = '${_uuid.v4()}.mp4';
      final ref = _storage
          .ref()
          .child(AppConstants.propertyVideosPath)
          .child(propertyId)
          .child(name);

      final uploadTask = ref.putFile(
        file,
        SettableMetadata(contentType: 'video/mp4'),
      );

      uploadTask.snapshotEvents.listen((event) {
        if (event.totalBytes > 0) {
          onProgress?.call(event.bytesTransferred / event.totalBytes);
        }
      });

      final snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw StorageFailure('Error al subir video: $e');
    }
  }

  Future<String> uploadAvatar({
    required File file,
    required String userId,
  }) async {
    try {
      final ref = _storage
          .ref()
          .child(AppConstants.userAvatarsPath)
          .child('$userId.jpg');
      await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
      return await ref.getDownloadURL();
    } catch (e) {
      throw StorageFailure('Error al subir avatar: $e');
    }
  }

  Future<void> deleteByUrl(String url) async {
    try {
      if (url.isEmpty) return;
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      // No bloquear si el archivo ya no existe
      debugPrint('Storage delete warning: $e');
    }
  }

  Future<void> deleteMany(List<String> urls) async {
    for (final url in urls) {
      await deleteByUrl(url);
    }
  }
}

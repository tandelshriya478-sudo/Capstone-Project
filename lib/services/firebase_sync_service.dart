import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Safe wrapper over Firebase Core, Auth, Firestore, Storage, and FCM.
///
/// Gracefully stays inactive when Firebase platform config files (e.g.,
/// `firebase_options.dart` or `google-services.json`) are not present so tests
/// and offline builds never fail on startup.
class FirebaseSyncService {
  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static Future<bool> tryInitialize({FirebaseOptions? options}) async {
    try {
      if (Firebase.apps.isNotEmpty) {
        _initialized = true;
        return true;
      }
      if (options != null) {
        await Firebase.initializeApp(options: options);
      } else {
        await Firebase.initializeApp();
      }
      _initialized = true;
      return true;
    } catch (_) {
      _initialized = false;
      return false;
    }
  }

  bool get isAvailable => _initialized;

  Future<String?> getCurrentIdToken({bool forceRefresh = false}) async {
    if (!_initialized) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return user.getIdToken(forceRefresh);
  }

  Future<String?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (!_initialized) return null;
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred.user?.getIdToken();
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    await FirebaseAuth.instance.signOut();
  }

  Stream<List<Map<String, dynamic>>> watchSocietyCollection({
    required String collection,
    required String societyId,
  }) {
    if (!_initialized) {
      return const Stream.empty();
    }
    return FirebaseFirestore.instance
        .collection(collection)
        .where('societyId', isEqualTo: societyId)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => <String, dynamic>{...doc.data(), 'id': doc.id})
              .toList(),
        );
  }

  Future<String?> uploadAttachment({
    required String folder,
    required String societyId,
    required String recordId,
    required String fileName,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    if (!_initialized) return null;
    final ref = FirebaseStorage.instance
        .ref()
        .child('$folder$societyId/$recordId/$fileName');
    await ref.putData(bytes, SettableMetadata(contentType: contentType));
    return ref.getDownloadURL();
  }

  Future<Stream<String>?> registerForPushNotifications() async {
    if (!_initialized) return null;
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    await messaging.register();
    return messaging.onRegistered;
  }
}

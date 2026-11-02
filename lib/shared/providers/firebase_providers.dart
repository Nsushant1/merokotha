import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'firebase_providers.g.dart';

@riverpod
FirebaseAuth firebaseAuth(Ref ref) => FirebaseAuth.instance;

@riverpod
FirebaseFirestore firebaseFirestore(Ref ref) {
  final firestore = FirebaseFirestore.instance;
  // Settings may only be applied before the instance is used; the provider
  // can rebuild, so never let a repeat assignment crash the app.
  try {
    firestore.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (_) {
    // Already configured — keep the existing instance.
  }
  return firestore;
}

@riverpod
FirebaseStorage firebaseStorage(Ref ref) => FirebaseStorage.instance;

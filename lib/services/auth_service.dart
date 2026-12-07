import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  FirebaseAuth get auth => _auth;
  FirebaseFirestore get firestore => _firestore;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Checks if the user has admin privileges.
  /// Primary: checks custom claims token `admin: true`.
  /// Fallback: checks the Firestore `users/{uid}` document `role` field.
  /// The fallback is needed because custom claims require Cloud Functions or
  /// Firebase Admin SDK to set, and this project runs on the Spark plan.
  /// NOTE: The Firestore fallback only affects app-level routing.
  /// Firestore Security Rules still require the custom claim for admin-only
  /// operations. See production actions in the report.
  Future<bool> checkIsAdmin([User? user]) async {
    final targetUser = user ?? _auth.currentUser;
    if (targetUser == null) return false;

    // Primary: custom claims
    try {
      final idTokenResult = await targetUser.getIdTokenResult(true);
      if (idTokenResult.claims?['admin'] == true) {
        return true;
      }
    } catch (_) {}

    // Fallback: Firestore role field
    try {
      final doc = await _firestore
          .collection('users')
          .doc(targetUser.uid)
          .get();
      if (doc.exists && doc.data() != null) {
        final role = doc.data()?['role'];
        if (role == 'admin') return true;
      }
    } catch (_) {}

    return false;
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    // Firebase Auth menyimpan email dalam huruf kecil. Normalisasi yang sama
    // dipakai untuk Auth dan profil Firestore agar nilai `email` konsisten
    // dengan `request.auth.token.email` pada Security Rules.
    final normalizedEmail = email.trim().toLowerCase();

    final credential = await _auth.signInWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final user = credential.user!;
    final isAdmin = await checkIsAdmin(user);

    // Try to read the existing Firestore profile
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        return AppUser.fromMap(
          doc.data()!,
          uid: user.uid,
          email: user.email ?? normalizedEmail,
          isAdmin: isAdmin,
        );
      }
    } catch (_) {}

    // If no Firestore profile exists (e.g. registration failed mid-way),
    // attempt to create one so the user isn't permanently stuck.
    try {
      await _ensureUserProfile(user);
    } catch (_) {}

    return AppUser(
      uid: user.uid,
      email: user.email ?? normalizedEmail,
      name: user.displayName ?? '',
      phoneNumber: user.phoneNumber,
      role: isAdmin ? 'admin' : 'customer',
      createdAt: user.metadata.creationTime,
    );
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    // Sama seperti signIn: Firebase Auth menormalkan email ke huruf kecil,
    // sehingga payload Firestore wajib memakai bentuk yang sama. Tanpa ini,
    // rule `data.email == request.auth.token.email` menolak pembuatan profil.
    final normalizedEmail = email.trim().toLowerCase();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final user = credential.user!;

    try {
      await user.updateDisplayName(name.trim());
    } catch (_) {}

    final now = DateTime.now();
    final userData = <String, dynamic>{
      'uid': user.uid,
      'name': name.trim(),
      'fullName': name.trim(),
      'email': normalizedEmail,
      'phoneNumber': phoneNumber?.trim() ?? '',
      'phone': phoneNumber?.trim() ?? '',
      'role': 'customer',
      'createdAt': FieldValue.serverTimestamp(),
    };

    try {
      await _writeUserProfileWithRetry(user.uid, userData);
    } catch (e) {
      // Profil Firestore gagal dibuat. Akun Authentication tetap ada dan akan
      // memblokir percobaan registrasi ulang dengan email yang sama
      // (`email-already-in-use`). Karena user baru saja membuat akun, client
      // boleh menghapus akunnya sendiri; ini mengembalikan email agar bisa
      // dicoba lagi dan tidak meninggalkan akun tanpa profil.
      try {
        await user.delete();
      } catch (_) {
        // Jika penghapusan juga gagal (mis. sesi sudah tidak valid), biarkan
        // akun tetap ada; login berikutnya akan mencoba membuat profil lewat
        // _ensureUserProfile.
      }
      rethrow;
    }

    return AppUser(
      uid: user.uid,
      email: normalizedEmail,
      name: name.trim(),
      phoneNumber: phoneNumber?.trim(),
      role: 'customer',
      createdAt: now,
    );
  }

  /// Menulis dokumen profil user dengan retry singkat.
  /// Retry hanya untuk kegagalan sementara (network/unavailable);
  /// `permission-denied` tidak akan berubah dengan diulang sehingga langsung dilempar.
  Future<void> _writeUserProfileWithRetry(
    String uid,
    Map<String, dynamic> data, {
    int attempts = 3,
  }) async {
    final docRef = _firestore.collection('users').doc(uid);
    Object? lastError;

    for (var attempt = 0; attempt < attempts; attempt++) {
      try {
        await docRef.set(data);
        return;
      } catch (e) {
        lastError = e;
        if (e is FirebaseException && e.code == 'permission-denied') {
          rethrow;
        }
        if (attempt < attempts - 1) {
          await Future.delayed(Duration(milliseconds: 300 * (attempt + 1)));
        }
      }
    }

    throw lastError!;
  }

  /// Memperbarui nama tampilan pada profil Firestore.
  /// Field yang boleh diubah dibatasi oleh Security Rules (`name`, `fullName`).
  Future<void> updateProfileName({
    required String uid,
    required String name,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama tidak boleh kosong.');
    }

    await _firestore.collection('users').doc(uid).update({
      'name': trimmed,
      'fullName': trimmed,
    });

    try {
      await _auth.currentUser?.updateDisplayName(trimmed);
    } catch (_) {}
  }

  /// Ensures a Firestore profile document exists for the given user.
  /// Used to recover from a registration that created the Auth account
  /// but failed to write the Firestore profile.
  Future<void> _ensureUserProfile(User user) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final doc = await docRef.get();
    if (doc.exists) return; // Already has a profile

    final userData = <String, dynamic>{
      'uid': user.uid,
      'name': user.displayName ?? '',
      'fullName': user.displayName ?? '',
      'email': user.email ?? '',
      'phoneNumber': user.phoneNumber ?? '',
      'phone': user.phoneNumber ?? '',
      'role': 'customer',
      'createdAt': FieldValue.serverTimestamp(),
    };

    await docRef.set(userData);
  }

  Future<AppUser?> getCurrentUserData([User? user]) async {
    final targetUser = user ?? _auth.currentUser;
    if (targetUser == null) return null;

    final isAdmin = await checkIsAdmin(targetUser);

    try {
      final doc = await _firestore
          .collection('users')
          .doc(targetUser.uid)
          .get();
      if (doc.exists && doc.data() != null) {
        return AppUser.fromMap(
          doc.data()!,
          uid: targetUser.uid,
          email: targetUser.email ?? '',
          isAdmin: isAdmin,
        );
      }
    } catch (_) {}

    // No Firestore profile found — try to create one
    try {
      await _ensureUserProfile(targetUser);
    } catch (_) {}

    return AppUser(
      uid: targetUser.uid,
      email: targetUser.email ?? '',
      name: targetUser.displayName ?? '',
      phoneNumber: targetUser.phoneNumber,
      role: isAdmin ? 'admin' : 'customer',
      createdAt: targetUser.metadata.creationTime,
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}

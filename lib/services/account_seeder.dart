import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// Creates Admin + 3 Teacher accounts on first run.
///
/// KEY FIX: Firestore is written using FirebaseFirestore.instanceFor(app:
/// secondaryApp) so the authenticated user on the secondary app has permission
/// to write its own document. The main app session is never touched.
class AccountSeeder {
  static const List<Map<String, String>> _accounts = [
    {
      'schoolId': 'ADMIN-001',
      'name': 'Administrator',
      'email': 'admin@learnmate.edu.ph',
      'password': 'admin123456',
      'phone': '',
      'role': 'Admin',
      'subject': '',
    },
    {
      'schoolId': 'TCH-001',
      'name': 'MICHAEL JORDAN',
      'email': 'teacher.michaeljordan@learnmate.edu.ph',
      'password': 'learnmate123',
      'phone': '',
      'role': 'Teacher',
      'subject': 'CCE106L(3450)',
    },
    {
      'schoolId': 'TCH-002',
      'name': 'LEBRON JAMES',
      'email': 'teacher.lebronjames@learnmate.edu.ph',
      'password': 'learnmate123',
      'phone': '',
      'role': 'Teacher',
      'subject': 'IT12(5104)',
    },
    {
      'schoolId': 'TCH-003',
      'name': 'STEPHEN CURRY',
      'email': 'teacher.stephencurry@learnmate.edu.ph',
      'password': 'learnmate123',
      'phone': '',
      'role': 'Teacher',
      'subject': 'IT13(3449)',
    },
  ];

  static Future<void> seed() async {
    for (final account in _accounts) {
      await _seedOne(account);
    }
  }

  static Future<void> _seedOne(Map<String, String> account) async {
    final appName = 'seed_${account['schoolId']}';
    FirebaseApp? app;

    try {
      // Initialise (or reuse) a secondary app for this account
      try {
        app = Firebase.app(appName);
      } catch (_) {
        app = await Firebase.initializeApp(
          name: appName,
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }

      final auth = FirebaseAuth.instanceFor(app: app);
      // Use Firestore tied to the SAME secondary app so the signed-in
      // user has permission to write its own document.
      final db = FirebaseFirestore.instanceFor(app: app);

      String uid;

      try {
        // Try creating — will throw if account already exists
        final cred = await auth.createUserWithEmailAndPassword(
          email: account['email']!,
          password: account['password']!,
        );
        uid = cred.user!.uid;
        debugPrint('[Seeder] CREATED ${account['name']}  uid=$uid');
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use' ||
            e.code == 'account-exists-with-different-credential') {
          // Sign in to retrieve the UID
          final cred = await auth.signInWithEmailAndPassword(
            email: account['email']!,
            password: account['password']!,
          );
          uid = cred.user!.uid;
          debugPrint('[Seeder] EXISTS  ${account['name']}  uid=$uid');
        } else {
          debugPrint(
              '[Seeder] Auth error for ${account['name']}: ${e.code} — ${e.message}');
          return;
        }
      }

      // Write Firestore doc using the secondary-app-bound Firestore instance
      await db.collection('users').doc(uid).set({
        'id': uid,
        'schoolId': account['schoolId'],
        'name': account['name'],
        'phone': account['phone'],
        'email': account['email'],
        'role': account['role'],
        'subject': account['subject'],
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint('[Seeder] Firestore OK  ${account['name']}');

      // Sign out of secondary app
      await auth.signOut();
    } catch (e) {
      debugPrint('[Seeder] Unexpected error for ${account['name']}: $e');
    } finally {
      try {
        await app?.delete();
      } catch (_) {}
    }
  }
}

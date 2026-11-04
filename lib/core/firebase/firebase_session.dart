import '../../features/account/application/account_store.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Minimal demo authentication; no email or Google sign-in is implied.
class FirebaseSession {
  Future<void> signOut() => FirebaseAuth.instance.signOut();

  Future<void> signIn() async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user!;
    await AccountStore.instance.load(user.uid);
    final profile = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);
    final existing = await profile.get().timeout(const Duration(seconds: 20));
    if (!existing.exists) {
      await profile
          .set({
            'displayName': 'Sinh viên ReLoop',
            'university': '',
            'createdAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 20));
    }
  }
}

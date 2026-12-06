import '../../features/account/application/account_store.dart';
import '../../features/account/data/firebase_account_profile_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Minimal demo authentication; no email or Google sign-in is implied.
class FirebaseSession {
  Future<void> signOut() => FirebaseAuth.instance.signOut();

  Future<void> signIn() async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user!;
    await AccountStore.instance.load(
      user.uid,
      profileRepository: FirebaseAccountProfileRepository(),
    );
  }
}

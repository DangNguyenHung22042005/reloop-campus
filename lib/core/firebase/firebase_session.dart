import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../features/account/application/account_store.dart';
import '../../features/account/data/account_documents.dart';
import '../../features/account/data/firebase_account_profile_repository.dart';

class FirebaseSession {
  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<void> signOut() async {
    await _auth.signOut();
    AccountStore.instance.clearSession();
  }

  Future<String> signIn() async {
    final user = _auth.currentUser ?? (await _auth.signInAnonymously()).user!;
    return _load(user);
  }

  Future<String> signInWithEmail(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return _load(result.user!);
  }

  Future<String> register(String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return _load(result.user!);
  }

  Future<void> linkGuest(String email, String password) async {
    final guest = _auth.currentUser;
    if (guest == null || !guest.isAnonymous) {
      throw StateError('This session is not an anonymous account.');
    }
    final result = await guest.linkWithCredential(
      EmailAuthProvider.credential(email: email, password: password),
    );
    AccountStore.instance.setEmail(result.user!.email);
  }

  Future<void> resetPassword(String email) async {
    await _auth.setLanguageCode('vi');
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<String> _load(User user) async {
    final lock = await FirebaseFirestore.instance
        .collection('suspensions')
        .doc(user.uid)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    if (lock.data()?['locked'] == true) {
      await signOut();
      throw FirebaseAuthException(code: 'suspended');
    }
    final repository = FirebaseAccountProfileRepository();
    await AccountStore.instance.load(
      user.uid,
      email: user.isAnonymous ? null : user.email,
      profileRepository: repository,
      documents: AccountDocuments(user.uid),
      ensurePublic: (profile) => repository.ensurePublic(user.uid, profile),
    );
    return user.uid;
  }

  static String errorMessage(Object error) {
    if (error is! FirebaseAuthException) {
      return 'Chưa hoàn tất được. Hãy thử lại.';
    }
    return switch (error.code) {
      'suspended' => 'Tài khoản đã bị tạm khóa. Hãy liên hệ nhóm quản trị.',
      'invalid-email' => 'Nhập địa chỉ email hợp lệ.',
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => 'Email hoặc mật khẩu chưa đúng.',
      'email-already-in-use' ||
      'credential-already-in-use' ||
      'account-exists-with-different-credential' => 'Email này đã thuộc tài khoản khác. Hãy dùng email khác để liên kết hoặc đăng nhập vào tài khoản email đó.',
      'weak-password' => 'Mật khẩu chưa đáp ứng yêu cầu bảo mật.',
      'network-request-failed' =>
        'Không kết nối được. Kiểm tra mạng và thử lại.',
      'too-many-requests' => 'Đã có quá nhiều lần thử. Vui lòng thử lại sau.',
      'operation-not-allowed' =>
        'Phương thức đăng nhập chưa được bật trên Firebase.',
      _ => 'Firebase chưa hoàn tất yêu cầu. Hãy thử lại.',
    };
  }
}

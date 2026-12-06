import 'account_profile.dart';

abstract interface class AccountProfileRepository {
  Future<AccountProfile?> load(String uid);

  Future<void> save(String uid, AccountProfile profile);

  Future<String> uploadAvatar(String uid, String localPath);
}

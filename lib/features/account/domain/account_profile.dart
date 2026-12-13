class AccountProfile {
  const AccountProfile({
    required this.displayName,
    required this.university,
    required this.dorm,
    required this.bio,
    required this.avatarUrl,
    this.showName = true,
    this.showSchool = false,
    this.showAvatar = true,
  });

  final String displayName;
  final String university;
  final String dorm;
  final String bio;
  final String avatarUrl;
  final bool showName;
  final bool showSchool;
  final bool showAvatar;

  PublicAccountProfile publicProfile({bool studentVerified = false}) =>
      PublicAccountProfile(
        displayName: showName ? displayName : 'Thành viên ReLoop',
        avatarUrl: showAvatar ? avatarUrl : '',
        university: showSchool ? university : '',
        studentVerified: studentVerified,
      );
}

class PublicAccountProfile {
  const PublicAccountProfile({
    required this.displayName,
    this.avatarUrl = '',
    this.university = '',
    this.studentVerified = false,
  });

  final String displayName;
  final String avatarUrl;
  final String university;
  final bool studentVerified;
}

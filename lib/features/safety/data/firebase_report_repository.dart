import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/report_models.dart';
import '../domain/report_repository.dart';

class FirebaseReportRepository implements ReportRepository {
  @override
  Future<void> save(SafetyReport report) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Bạn cần đăng nhập trước khi báo cáo.');
    if (report.attachmentPaths.isNotEmpty) {
      throw StateError('Bản demo hiện chỉ hỗ trợ báo cáo văn bản.');
    }
    await FirebaseFirestore.instance
        .collection('reports')
        .doc(report.id)
        .set({
          'reporterId': uid,
          'targetType': report.targetType.name,
          'targetId': report.targetId,
          'reason': report.reason.name,
          'details': report.details,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        })
        .timeout(const Duration(seconds: 20));
  }
}

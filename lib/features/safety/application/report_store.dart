import 'package:flutter/foundation.dart';

import '../domain/report_models.dart';
import '../domain/report_repository.dart';

class ReportStore extends ChangeNotifier {
  ReportStore({this.repository});
  final ReportRepository? repository;
  bool get supportsAttachments => repository == null;

  final List<SafetyReport> _reports = [];

  List<SafetyReport> get reports => List.unmodifiable(_reports);

  Future<SafetyReport> submit({
    required ReportTargetType targetType,
    required String targetId,
    required ReportReason reason,
    required String details,
    required List<String> attachmentPaths,
  }) async {
    final now = DateTime.now();
    final report = SafetyReport(
      id: 'report-${now.microsecondsSinceEpoch}',
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      details: details.trim(),
      attachmentPaths: List.unmodifiable(attachmentPaths),
      submittedAt: now,
    );
    await repository?.save(report);
    _reports.insert(0, report);
    notifyListeners();
    return report;
  }
}

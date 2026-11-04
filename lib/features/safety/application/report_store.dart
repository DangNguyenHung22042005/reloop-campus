import 'package:flutter/foundation.dart';

import '../domain/report_models.dart';

class ReportStore extends ChangeNotifier {
  final List<SafetyReport> _reports = [];

  List<SafetyReport> get reports => List.unmodifiable(_reports);

  SafetyReport submit({
    required ReportTargetType targetType,
    required String targetId,
    required ReportReason reason,
    required String details,
    required List<String> attachmentPaths,
  }) {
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
    _reports.insert(0, report);
    notifyListeners();
    return report;
  }
}

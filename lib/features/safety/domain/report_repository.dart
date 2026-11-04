import 'report_models.dart';

abstract interface class ReportRepository {
  Future<void> save(SafetyReport report);
}

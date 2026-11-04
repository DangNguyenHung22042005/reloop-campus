import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/features/safety/application/report_store.dart';
import 'package:reloop_campus/features/safety/domain/report_models.dart';
import 'package:reloop_campus/features/safety/domain/report_repository.dart';

class RejectingRepository implements ReportRepository {
  @override
  Future<void> save(SafetyReport report) async => throw StateError('offline');
}

void main() {
  test('failed cloud write never reports local success', () async {
    final store = ReportStore(repository: RejectingRepository());
    var notifications = 0;
    store.addListener(() => notifications++);
    await expectLater(
      store.submit(
        targetType: ReportTargetType.listing,
        targetId: 'example',
        reason: ReportReason.other,
        details: 'Test failure',
        attachmentPaths: [],
      ),
      throwsStateError,
    );
    expect(store.reports, isEmpty);
    expect(notifications, 0);
    store.dispose();
  });
}

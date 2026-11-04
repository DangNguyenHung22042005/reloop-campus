import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/app/app.dart';

void main() {
  testWidgets('opens the ReLoop onboarding flow', (tester) async {
    await tester.pumpWidget(const ReLoopCampusApp());

    expect(find.text('ReLoop'), findsOneWidget);
    expect(find.text('Campus'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Biến đồ cũ thành'), findsOneWidget);
    expect(find.text('Bắt đầu'), findsOneWidget);
  });
}

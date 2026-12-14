// Run on Android/iOS with flutter run -t tool/check_listing_ai.dart.
// Does not initialize Firebase or publish anything.
import 'package:flutter/material.dart';
import 'package:reloop_campus/features/listing/application/listing_ai.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: CircularProgressIndicator())),
    ),
  );
  final report = <String>[];
  for (final sample in ['lamp', 'chair', 'bike', 'books']) {
    try {
      final ideas = await analyzeListingPhoto('assets/v2/$sample.webp');
      report.add(
        '$sample · ${ideas.options.map((p) => p.name).join(", ")} · ${ideas.uncertain ? "review" : "suggest"} · ${ideas.tone?.name}',
      );
    } catch (e, stack) {
      report.add('$sample · ERROR $e');
      debugPrint('AI_CHECK $stack');
    }
    debugPrint('AI_CHECK ${report.last}');
  }
  runApp(
    MaterialApp(
      home: Scaffold(body: Center(child: Text(report.join('\n')))),
    ),
  );
}

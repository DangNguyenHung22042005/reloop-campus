import 'core/theme/appearance.dart';

import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/firebase/firebase_environment.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    FirebaseEnvironment.initialize(),
    Appearance.current.restore(),
  ]);
  runApp(const ReLoopCampusApp());
}

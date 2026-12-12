import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/crash_reporting.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CrashReporting.init();
  runApp(const App());
}

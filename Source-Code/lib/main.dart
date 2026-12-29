import 'package:flutter/widgets.dart';

import 'app.dart';
import 'services/firebase_service.dart';
import 'services/local_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.initialize();
  await LocalNotificationService.instance.initialize();
  runApp(const BreakfastHabitStreakApp());
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/notifications/personal_debt_reminder_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the status bar (transparent) so the app uses the full screen.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await PersonalDebtReminderService.initialize();

  runApp(
    const ProviderScope(
      child: FinBalanceApp(),
    ),
  );
}

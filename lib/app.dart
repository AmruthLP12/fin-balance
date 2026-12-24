import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_constants.dart';
import 'core/providers/database_provider.dart';
import 'core/providers/nav_auto_refresh.dart';
import 'core/providers/text_style_provider.dart';
import 'core/providers/theme_provider.dart';
import 'core/theme/app_theme.dart';
import 'features/navigation/screens/main_scaffold.dart';
import 'features/profile/screens/profile_selection_screen.dart';

/// Root application widget for FinBalance.
class FinBalanceApp extends ConsumerWidget {
  const FinBalanceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Start loading the saved profile at launch, not on first use.
    ref.read(activeProfileIdProvider);
    final themeMode = ref.watch(themeModeProvider);
    final text = ref.watch(textStyleProvider);
    final hasSelectedProfile = ref.watch(hasSelectedInitialProfileProvider);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: withFont(AppTheme.lightTheme, text.family),
      darkTheme: withFont(AppTheme.darkTheme, text.family),
      themeMode: themeMode,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
                MediaQuery.textScalerOf(context).scale(1) * text.scale)),
        child: NavAutoRefresh(child: child!),
      ),
      home: hasSelectedProfile
          ? const MainScaffold()
          : const ProfileSelectionScreen(),
    );
  }
}

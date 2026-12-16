import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_state_provider.dart';
import 'main_shell.dart';

class PaisaTrackApp extends StatelessWidget {
  final AppStateProvider? providerOverride;

  const PaisaTrackApp({super.key, this.providerOverride});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppStateProvider>(
      create: (_) {
        final provider = providerOverride ?? AppStateProvider();
        provider.initialize();
        return provider;
      },
      child: Consumer<AppStateProvider>(
        builder: (context, state, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: state.themeMode,
            home: const MainShell(),
          );
        },
      ),
    );
  }
}

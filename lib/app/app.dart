import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/app/router.dart';
import 'package:trading_app/app/theme/app_theme.dart';

/// Root application widget configuring the dark terminal theme and router.
class TradingApp extends StatefulWidget {
  const TradingApp({this.router, super.key});

  final GoRouter? router;

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> {
  late final GoRouter _router = widget.router ?? createAppRouter();

  @override
  void dispose() {
    if (widget.router == null) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '021 Trade',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: _router,
    );
  }
}

import 'package:flutter/material.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/pos_repository.dart';
import 'features/shell/pos_shell.dart';

class SupermarketPosApp extends StatelessWidget {
  const SupermarketPosApp({
    super.key,
    required this.repository,
    required this.config,
  });

  final PosRepository repository;
  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FreshMart POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: PosShell(repository: repository, config: config),
    );
  }
}

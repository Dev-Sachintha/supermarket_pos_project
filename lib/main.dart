import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'data/local/app_database.dart';
import 'data/repositories/pos_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
  if (config.hasSupabaseConfig) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      anonKey: config.supabaseAnonKey,
    );
  }

  final database = AppDatabase();
  await database.open();
  final repository = PosRepository(database: database);
  await repository.seedDemoProducts();

  runApp(SupermarketPosApp(repository: repository, config: config));
}

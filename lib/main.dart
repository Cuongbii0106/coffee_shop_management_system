import 'package:flutter/material.dart';
import 'core/database/app_database.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Warm up the database so tables and seed data are ready
  // before AuthGate tries to read the session.
  await AppDatabase.instance.database;

  runApp(const BrewMateApp());
}

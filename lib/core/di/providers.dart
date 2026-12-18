import 'package:contact_manager/feature/contact/data/local/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(); // 1. open the database
  ref.onDispose(db.close); // 2. "when this provider dies, call db.close"
  return db; // 3. hand the database to whenever asked
});

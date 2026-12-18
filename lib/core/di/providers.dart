import 'package:contact_manager/feature/contact/data/local/app_database.dart';
import 'package:contact_manager/feature/contact/data/remote/contact_remote_data_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(); // 1. open the database
  ref.onDispose(db.close); // 2. "when this provider dies, call db.close"
  return db; // 3. hand the database to whenever asked
});
final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: 'https://dummyjson.com',
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );
});

final remoteDataSourceProvider = Provider<ContactsRemoteDataSource>((ref) {
  return DioContactsRemoteDataSource(ref.watch(dioProvider));
});

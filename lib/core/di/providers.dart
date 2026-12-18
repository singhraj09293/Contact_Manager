import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:contact_manager/feature/contact/data/local/app_database.dart';
import 'package:contact_manager/feature/contact/data/local/contact_local_data_source.dart';
import 'package:contact_manager/feature/contact/data/remote/contact_remote_data_source.dart';
import 'package:contact_manager/feature/contact/data/repository/contact_repository_imp.dart';
import 'package:contact_manager/feature/contact/data/sync/sync_engine.dart';
import 'package:contact_manager/feature/contact/domain/entities/contact.dart';
import 'package:contact_manager/feature/contact/domain/repository/contact_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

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

final localDataSourceProvider = Provider<ContactsLocalDataSource>((ref) {
  return ContactsLocalDataSource(ref.watch(databaseProvider));
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    local: ref.watch(localDataSourceProvider),
    remote: ref.watch(remoteDataSourceProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});

final contactRepositoryProvider = Provider<ContactRepository>((ref) {
  return ContactRepositoryImpl(
    local: ref.watch(localDataSourceProvider),
    remote: ref.watch(remoteDataSourceProvider),
    sync: ref.watch(syncEngineProvider),
  );
});

/// Internet wapas aaye toh queue flush karo.
final connectivitySyncProvider = Provider<void>((ref) {
  final engine = ref.watch(syncEngineProvider);
  final sub = Connectivity().onConnectivityChanged.listen((results) {
    if (!results.contains(ConnectivityResult.none)) engine.sync();
  });
  ref.onDispose(sub.cancel);
  engine.sync(); // app khulte hi bhi ek baar
});

final searchQueryProvider = StateProvider<String>((ref) => '');

final contactsStreamProvider = StreamProvider<List<Contact>>((ref) {
  final query = ref.watch(searchQueryProvider);
  return ref.watch(contactRepositoryProvider).watchContacts(query: query);
});
final isRefreshingProvider = StateProvider<bool>((ref) => false);
final loadErrorProvider = StateProvider<String?>((ref) => null);
final isLoadingMoreProvider = StateProvider<bool>((ref) => false);
final contactProvider = StreamProvider.family<Contact?, String>((ref, localId) {
  return ref.watch(contactRepositoryProvider).watchContact(localId);
});

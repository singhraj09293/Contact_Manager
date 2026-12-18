import 'dart:async';

import 'package:contact_manager/feature/contact/data/local/contact_local_data_source.dart';
import 'package:contact_manager/feature/contact/data/remote/contact_remote_data_source.dart';
import 'package:contact_manager/feature/contact/data/sync/sync_engine.dart';
import 'package:contact_manager/feature/contact/domain/repository/contact_repository.dart';
import '../../domain/entities/contact.dart';

class ContactRepositoryImpl implements ContactRepository {
  ContactRepositoryImpl({
    required this._local,
    required this._remote,
    required this._sync,
  });

  final ContactsLocalDataSource _local;
  final ContactsRemoteDataSource _remote;
  final SyncEngine _sync;

  @override
  Stream<List<Contact>> watchContacts({String query = ''}) =>
      _local.watchAll(query: query);

  @override
  Stream<Contact?> watchContact(String localId) => _local.watchOne(localId);

  @override
  Future<int> refreshPage({required int skip, required int limit}) async {
    final page = await _remote.fetchPage(limit: limit, skip: skip);
    await _local.upsertFromServer(page.contacts);
    return page.total;
  }

  @override
  Future<void> refreshSearch(String query) async {
    if (query.trim().isEmpty) return;
    final results = await _remote.search(query.trim());
    await _local.upsertFromServer(results);
  }

  @override
  Future<void> create(Contact contact) async {
    await _local.create(contact);
    unawaited(_sync.sync());
  }

  @override
  Future<void> update(Contact contact) async {
    await _local.update(contact.copyWith(updatedAt: DateTime.now()));
    unawaited(_sync.sync());
  }

  @override
  Future<void> delete(String localId) async {
    await _local.delete(localId);
    unawaited(_sync.sync());
  }
}

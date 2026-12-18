import 'package:contact_manager/core/error/app_exception.dart';
import 'package:contact_manager/feature/contact/data/local/app_database.dart';
import 'package:contact_manager/feature/contact/data/local/contact_local_data_source.dart';
import 'package:contact_manager/feature/contact/data/remote/contact_dto.dart';
import 'package:contact_manager/feature/contact/data/remote/contact_remote_data_source.dart';
import 'package:contact_manager/feature/contact/data/repository/contact_repository_imp.dart';
import 'package:contact_manager/feature/contact/data/sync/sync_engine.dart';
import 'package:contact_manager/feature/contact/domain/entities/contact.dart';
import 'package:contact_manager/feature/contact/domain/entities/sync_status.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockRemote extends Mock implements ContactsRemoteDataSource {}

void main() {
  registerFallbackValue(
    Contact(
      localId: 'x',
      name: '',
      email: '',
      phone: '',
      updatedAt: DateTime(2026),
    ),
  );
  late AppDatabase db;
  late MockRemote remote;
  late ContactRepositoryImpl repo;

  ContactDto dto(int id, String name) => ContactDto(
    id: id,
    name: name,
    email: '$id@mail.com',
    phone: '12345',
    avatarUrl: '',
  );

  void serverReturns(List<ContactDto> users) {
    when(
      () => remote.fetchPage(limit: 30, skip: 0),
    ).thenAnswer((_) async => RemotePage(contacts: users, total: users.length));
  }

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    remote = MockRemote();
    final local = ContactsLocalDataSource(db);
    repo = ContactRepositoryImpl(
      local: local,
      remote: remote,
      sync: SyncEngine(local: local, remote: remote),
    );
    when(
      () => remote.update(any(), any()),
    ).thenAnswer((_) async => throw const NetworkException());
    when(
      () => remote.delete(any()),
    ).thenAnswer((_) async => throw const NetworkException());
  });

  tearDown(() => db.close());

  test('refresh saves server contacts locally as synced', () async {
    serverReturns([dto(1, 'Emily Johnson')]);

    await repo.refreshPage(skip: 0, limit: 30);

    final list = await repo.watchContacts().first;
    expect(list.single.name, 'Emily Johnson');
    expect(list.single.syncStatus, SyncStatus.sync);
  });

  test('refresh does not overwrite a pending local edit', () async {
    serverReturns([dto(1, 'Emily Johnson')]);
    await repo.refreshPage(skip: 0, limit: 30);
    final saved = (await repo.watchContacts().first).single;

    await repo.update(saved.copyWith(name: 'Edited Name'));
    await repo.refreshPage(skip: 0, limit: 30);

    final list = await repo.watchContacts().first;
    expect(list.single.name, 'Edited Name');
    expect(list.single.syncStatus, SyncStatus.pending);
  });

  test('refresh does not bring back a deleted contact', () async {
    serverReturns([dto(1, 'Emily Johnson')]);
    await repo.refreshPage(skip: 0, limit: 30);
    final saved = (await repo.watchContacts().first).single;

    await repo.delete(saved.localId);
    await repo.refreshPage(skip: 0, limit: 30);

    expect(await repo.watchContacts().first, isEmpty);
  });

  test('create then delete while offline leaves an empty queue', () async {
    final contact = Contact(
      localId: 'local-1',
      name: 'New Person',
      email: 'new@mail.com',
      phone: '555',
      updatedAt: DateTime(2026),
    );

    await repo.create(contact);
    expect(await db.select(db.syncQueue).get(), hasLength(1));

    await repo.delete('local-1');

    expect(await db.select(db.syncQueue).get(), isEmpty);
    expect(await repo.watchContacts().first, isEmpty);
  });

  test('offline refresh throws but keeps local data', () async {
    serverReturns([dto(1, 'Emily Johnson')]);
    await repo.refreshPage(skip: 0, limit: 30);

    when(
      () => remote.fetchPage(limit: 30, skip: 0),
    ).thenAnswer((_) async => throw const NetworkException());

    await expectLater(
      repo.refreshPage(skip: 0, limit: 30),
      throwsA(isA<NetworkException>()),
    );
    expect(await repo.watchContacts().first, hasLength(1));
  });
}

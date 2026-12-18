import 'package:contact_manager/core/error/app_exception.dart';
import 'package:contact_manager/feature/contact/data/local/app_database.dart';
import 'package:contact_manager/feature/contact/data/local/contact_local_data_source.dart';
import 'package:contact_manager/feature/contact/data/remote/contact_dto.dart';
import 'package:contact_manager/feature/contact/data/remote/contact_remote_data_source.dart';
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
  late ContactsLocalDataSource local;
  late SyncEngine engine;

  Contact newContact() => Contact(
    localId: 'local-1',
    name: 'New Person',
    email: 'new@mail.com',
    phone: '5551234',
    updatedAt: DateTime(2026),
  );

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    remote = MockRemote();
    local = ContactsLocalDataSource(db);
    engine = SyncEngine(local: local, remote: remote);
  });

  tearDown(() async {
    engine.dispose();
    await db.close();
  });

  test(
    'online: create is sent, queue empties, contact becomes synced',
    () async {
      when(() => remote.create(any())).thenAnswer(
        (_) async => const ContactDto(
          id: 101,
          name: 'New Person',
          email: 'new@mail.com',
          phone: '5551234',
        ),
      );
      await local.create(newContact());

      await engine.sync();

      final saved = (await local.getContact('local-1'))!;
      expect(saved.syncStatus, SyncStatus.sync);
      expect(saved.serverId, 101);
      expect(await local.hasPendingJobs(), isFalse);
    },
  );

  test('offline: job stays queued and attempts are NOT counted', () async {
    when(
      () => remote.create(any()),
    ).thenAnswer((_) async => throw const NetworkException());
    await local.create(newContact());

    await engine.sync();

    final jobs = await db.select(db.syncQueue).get();
    expect(jobs, hasLength(1));
    expect(jobs.single.attempts, 0);
    expect((await local.getContact('local-1'))!.syncStatus, SyncStatus.pending);
  });

  test('server error: attempts go up and a retry time is set', () async {
    when(
      () => remote.create(any()),
    ).thenAnswer((_) async => throw const ServerException(500));
    await local.create(newContact());

    await engine.sync();

    final job = (await db.select(db.syncQueue).get()).single;
    expect(job.attempts, 1);
    expect(job.nextAttemptAt, isNotNull);
  });

  test('after max attempts the contact is marked failed', () async {
    when(
      () => remote.create(any()),
    ).thenAnswer((_) async => throw const ServerException(500));
    await local.create(newContact());

    for (var i = 0; i < SyncEngine.maxAttempts; i++) {
      final job = (await db.select(db.syncQueue).get()).single;
      await local.markAttemptFailed(
        job,
        error: 'boom',
        backoff: Duration.zero,
        maxAttempts: SyncEngine.maxAttempts,
      );
    }

    expect((await local.getContact('local-1'))!.syncStatus, SyncStatus.fail);
  });

  test(
    'delete of a contact the server no longer has (404) counts as done',
    () async {
      await local.upsertFromServer([
        const ContactDto(
          id: 7,
          name: 'Old',
          email: 'o@m.com',
          phone: '1234567',
        ),
      ]);
      final saved = (await local.watchAll().first).single;
      when(
        () => remote.delete(7),
      ).thenAnswer((_) async => throw const NotFoundException());

      await local.delete(saved.localId);
      await engine.sync();

      expect(await local.hasPendingJobs(), isFalse);
      expect(await local.getContact(saved.localId), isNull);
    },
  );

  test('backoff doubles: 4s, 8s, 16s', () {
    expect(SyncEngine.backoffFor(1), const Duration(seconds: 4));
    expect(SyncEngine.backoffFor(2), const Duration(seconds: 8));
    expect(SyncEngine.backoffFor(3), const Duration(seconds: 16));
  });
}
